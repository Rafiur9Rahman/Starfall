extends RefCounted
## The town survey and colliders are fixed. Only the local player's graphics
## are streamed. A chunk owns its GPU instance buffers, never a physics body.
const CELL_METRES := 32.0
const FAR_METRES := [64.0,104.0,220.0]
const DEFAULT := 1
const RESCAN_METRES := 4.0
const PREFETCH_METRES := 8.0
const RETAIN_METRES := 12.0
const MAX_LOADS := 2
const MAX_RELEASES := 3
const BUILD_BUDGET_USEC := 850
const INDOOR_GRACE := 2.0
const MIST_START := .24
const MIST_CURVE := 2.1
const MIST_END := .95
const HORIZON_FADE := .16
const SAMPLE_SIZE := Vector2i(32,32)
const SAMPLE_SCALE := .25
const Fade := preload("res://room_3d/life_fade.gd")
static var warmed := false
# Compatibility releases unused shader variants when the last walker
# finishes fading. Keep only three sample paints, never a model or a town.
static var _fade_samples: Array[StandardMaterial3D] = []

class Detail:
	var at: Vector2
	var label: String
	var builder: Callable
	var prepare: Callable
	var part: Node3D
	var step := 0
	var loaded := false
	var order: int

class Chunk:
	var details: Array[Detail] = []
	var by_style := {} # prototype ID -> transforms in world coordinates
	var count := 0
	var bounds: Rect2

var distance := DEFAULT
var catalog := {}
var active := {}
var loaded_count := 0
var total_count := 0
var _meshes: Array[ArrayMesh] = []
var _cottages: Dictionary[int,TriangleMesh] = {}
# Each lowland verge has one tree of each variety in its cell.
# The lantern and its fruit sign use separate meshes at the same point.
# These only need a visibility check while their local batch is live.
var cutaways: Dictionary[Vector3,AABB] = {}
var detail_count := 0
var loaded_details := 0
var built_detail := false
# Enabled only by the crossing benchmark.
var profile_jobs := false
var job_times := {}
var profiled_jobs := 0
var _details: Array[Detail] = []
var _anchor := Vector2.ZERO
var _dirty := true
var _pending_view: Callable
var _indoors := 0.0
var _preview := false
var _load: Array[Vector2i] = []
var _release: Array[Vector2i] = []

func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at/CELL_METRES).floor())

func _chunk(at: Vector2) -> Chunk:
	var key := _cell(at)
	if not catalog.has(key):
		var chunk := Chunk.new()
		chunk.bounds = Rect2(Vector2(key)*CELL_METRES,Vector2.ONE*CELL_METRES)
		catalog[key] = chunk
	return catalog[key]

# Record only the recipe for a one-off building or attraction. Its root has
# the town's transform so builders can use the original survey coordinates.
# Optional preparation returns true after each layer, false to finish now.
# Partial assemblies are children of this cell and retire with it.
func detail(at: Vector2, label: String, builder: Callable, prepare_layer := Callable()) -> void:
	var job := Detail.new()
	job.at = at
	job.order = detail_count
	job.label = label.validate_node_name()
	job.builder = builder
	job.prepare = prepare_layer
	_chunk(at).details.append(job)
	detail_count += 1

func prepare(kit, prototype: Node3D, poses: Array, cottages := false) -> void:
	var mesh: ArrayMesh = kit.town_mesh(prototype)
	prototype.free()
	var style := _meshes.size()
	_meshes.append(mesh)
	if cottages:
		# Index each of the nine shared designs beside its mesh. Building
		# the first thatch index during a camera turn cost up to 11 ms.
		_cottages[style] = mesh.generate_triangle_mesh()
	for pose: Transform3D in poses:
		var pos := Vector2(pose.origin.x,pose.origin.z)
		var chunk := _chunk(pos)
		if not chunk.by_style.has(style):
			chunk.by_style[style] = []
		chunk.by_style[style].append(pose)
		chunk.count += 1
		total_count += 1

# Draw a tiny isolated sample once during startup. The Compatibility
# renderer otherwise compiles the outdoor materials on the first crossing.
func warm_materials(town, sky: Environment, paving: Material, water: Material, glint: ArrayMesh) -> void:
	if warmed or DisplayServer.get_name() == "headless":
		return
	warmed = true
	var sample := SubViewport.new()
	sample.size = SAMPLE_SIZE
	sample.own_world_3d = true
	sample.msaa_3d = town.get_viewport().msaa_3d
	sample.render_target_update_mode = SubViewport.UPDATE_ONCE
	town.add_child(sample)
	# The round minimap is the first clipped canvas in play. An opaque
	# colour inside the same kind of mask primes it without copying the map.
	var mask := Node2D.new()
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	sample.add_child(mask)
	var centre := Vector2(SAMPLE_SIZE)*.5
	mask.draw.connect(func(): mask.draw_circle(centre,centre.x,Color.WHITE))
	var face := Node2D.new()
	mask.add_child(face)
	face.draw.connect(func(): face.draw_rect(Rect2(Vector2.ZERO,SAMPLE_SIZE),Color.WHITE))
	var lens := Camera3D.new()
	lens.position = Vector3(0,0,3)
	lens.environment = sky
	sample.add_child(lens)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sample.add_child(sun)
	sample.add_child(OmniLight3D.new())
	# A player can jump straight to the yard from the pause menu. Include
	# the valley ground and the town square's animated water in this draw.
	var surfaces: Array[Material] = [paving,water,town.valley.paint]
	# Draw the same translucent vertex colours, solid paint and glowing
	# trim as a traveller, under both lighting setups in this viewport.
	for source in [town.kit.town_paint(),town.kit.mat(Color.WHITE),town.kit.mat(Color.WHITE,0.,1.)]:
		_fade_samples.append(Fade.translucent(source))
	surfaces.append_array(_fade_samples)
	for shader in [preload("res://room_3d/fountain.gdshader"),preload("res://room_3d/foothills.gdshader"),
			preload("res://room_3d/skyline.gdshader")]:
		var paint := ShaderMaterial.new()
		paint.shader = shader
		surfaces.append(paint)
	for material: Material in surfaces:
		var patch := MeshInstance3D.new()
		patch.mesh = QuadMesh.new()
		patch.position.x = -1.0 if material == paving else 1.0
		patch.material_override = material
		sample.add_child(patch)
	# The pickup glint uses an unshaded billboard. A plain glowing wall
	# cannot warm that variant, so reuse the same tiny mesh as the baskets.
	var star := MeshInstance3D.new()
	star.mesh = glint
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sample.add_child(star)
	var effects := preload("res://room_3d/combat_flourish.gd").new()
	sample.add_child(effects)
	effects.prime(town.kit)
	var rack := Node3D.new()
	sample.add_child(rack)
	var umbrella := preload("res://room_3d/rain_umbrella.gd").new()
	var canopy := MeshInstance3D.new()
	canopy.mesh = umbrella.prepare(rack,town.kit)
	sample.add_child(canopy)
	# Match the rain MultiMesh layout but only draw a single drop.
	var shower := MultiMeshInstance3D.new()
	shower.multimesh = MultiMesh.new()
	shower.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	shower.multimesh.mesh = town.weather._shower.multimesh.mesh
	shower.multimesh.instance_count = 1
	shower.multimesh.set_instance_transform(0,Transform3D.IDENTITY)
	shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shower.material_override = town.weather._rain_material
	sample.add_child(shower)
	# The first map pin reveals an unlit, vertex-coloured MultiMesh.
	# Draw one lozenge facing the sample camera before the first trip.
	var marker := preload("res://room_3d/town_routes.gd").make_markers(1)
	marker.multimesh.set_instance_transform(0,Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3.ZERO))
	sample.add_child(marker)
	# Reuse the one startup sample. One coloured instance and one warning
	# plane prepare the lift shaders without generating any actual floors.
	const Stone := preload("res://room_3d/deep_stone.gd")
	var block := MultiMesh.new()
	block.transform_format = MultiMesh.TRANSFORM_3D
	block.mesh = BoxMesh.new()
	block.use_colors = true
	block.instance_count = 1
	block.set_instance_transform(0,Transform3D.IDENTITY)
	block.set_instance_color(0,Color.WHITE)
	for unlit in [true,false]:
		var stone := MultiMeshInstance3D.new()
		stone.multimesh = block
		stone.material_override = Stone.mineral(unlit)
		if unlit:
			stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sample.add_child(stone)
	var outline := ShaderMaterial.new()
	outline.shader = preload("res://room_3d/deep_echo.gdshader")
	outline.set_shader_parameter(&"extent",Stone.Floor.DISC)
	var disc := MeshInstance3D.new()
	disc.mesh = PlaneMesh.new()
	disc.rotation.x = PI*.5
	disc.material_override = outline
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sample.add_child(disc)
	# Both sign types and the emissive trim need different shader variants.
	var signs := Node3D.new()
	sample.add_child(signs)
	for billboard in [false,true]:
		town._text(signs,"Market",Vector3.ZERO,.0056,billboard)
	town.light._halo(signs,Vector3.UP,1.0,Color.WHITE)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = MultiMesh.new()
	instance.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	# Pick a prototype with both glowing and matte surfaces.
	var prototype := _meshes.front() as ArrayMesh
	for model in _meshes:
		if model.get_surface_count() > prototype.get_surface_count():
			prototype = model
	instance.multimesh.mesh = prototype
	instance.multimesh.instance_count = 1
	instance.multimesh.set_instance_transform(0,Transform3D(Basis.from_scale(Vector3.ONE*SAMPLE_SCALE),Vector3.ZERO))
	sample.add_child(instance)
	# Only submit one small instance of each shader. Reuse the existing
	# sample mesh so warming up never draws the full fields or flocks.
	for source in [town.meadow.turf,town.meadow.loose,town.wildlife.butterflies,town.wildlife.fireflies]:
		var piece := MultiMeshInstance3D.new()
		piece.multimesh = instance.multimesh
		piece.material_override = source.material_override
		piece.cast_shadow = source.cast_shadow
		sample.add_child(piece)
	# A canopy can be a single tree or a batch of trees. A street facade
	# also has a non-instanced version of the prototype's paint.
	for material in [town.meadow.canopy,town.meadow.slopes,town.kit.mat(Color.WHITE),town.kit.mat(Color.WHITE,0.,1.)]:
		var patch := MeshInstance3D.new()
		patch.mesh = QuadMesh.new()
		patch.material_override = material
		sample.add_child(patch)
	var facade := MeshInstance3D.new()
	facade.mesh = prototype
	facade.scale = Vector3.ONE*SAMPLE_SCALE
	sample.add_child(facade)
	var grove := MultiMeshInstance3D.new()
	grove.multimesh = instance.multimesh
	grove.material_override = town.meadow.canopy
	sample.add_child(grove)
	# Near objects receive light from a lamp. The same materials further
	# down the street receive only sunlight. Compile both in one pass.
	const LAMP_LAYER := 1
	const SUN_ONLY_LAYER := 1 << 1
	for child in sample.get_children():
		if child is OmniLight3D:
			child.light_cull_mask = LAMP_LAYER
		elif child is GeometryInstance3D:
			var far_piece := child.duplicate(0) as GeometryInstance3D
			far_piece.layers = SUN_ONLY_LAYER
			sample.add_child(far_piece)
	RenderingServer.frame_post_draw.connect(sample.queue_free,CONNECT_ONE_SHOT)

func configure(index: int, camera: Camera3D, sky: Environment, mist: float) -> void:
	distance = index
	_dirty = true
	_pending_view = Callable()
	# Hold the shorter view while its new outer ring is being built. A
	# second change supersedes the first even when work is still queued.
	if not active.is_empty() and camera.far < FAR_METRES[index]:
		_pending_view = _apply_view.bind(camera,sky,mist)
	else:
		_apply_view(camera,sky,mist)

func _apply_view(camera: Camera3D, sky: Environment, mist: float) -> void:
	camera.far = FAR_METRES[distance]
	# Let the original long view keep its dusk haze. For shorter distances
	# blend towards the horizon before the far plane clips the next street.
	var full_range := distance == FAR_METRES.size()-1
	var dusk := sky.sky.sky_material as ShaderMaterial
	dusk.set_shader_parameter("horizon_fade",0.0 if full_range else HORIZON_FADE)
	dusk.set_shader_parameter("horizon_colour",sky.fog_light_color)
	if full_range:
		sky.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		sky.fog_density = mist
	else:
		sky.fog_mode = Environment.FOG_MODE_DEPTH
		sky.fog_density = 1.0
		sky.fog_depth_begin = camera.far*MIST_START
		sky.fog_depth_end = camera.far*MIST_END
		sky.fog_depth_curve = MIST_CURVE

func tick(town: Node3D, player: Vector3, delta: float, preview := false) -> void:
	built_detail = false
	if not town.visible and not preview:
		_indoors += delta
		if _indoors >= INDOOR_GRACE and not active.is_empty():
			_dirty = true
			_load.clear()
			_details.clear()
			if _release.is_empty():
				_release.assign(active.keys())
			_retire()
		return
	_indoors = 0.0
	var here := Vector2(player.x,player.z)
	if _preview != preview:
		_preview = preview
		_dirty = true
	if _dirty or _anchor.distance_squared_to(here) >= RESCAN_METRES*RESCAN_METRES:
		_plan(here)
	_retire()
	var started := Time.get_ticks_usec()
	for i in MAX_LOADS:
		# Cell bounds are always at least as close as any of their details.
		# Load the nearest work first, breaking equal distances in favour
		# of the parent cell. A single complex builder may exceed the budget.
		if not _load.is_empty() and (_details.is_empty() or
				_distance_sq(_load.back()) <= _detail_distance_sq(_details.back())):
			_spawn(town,_load.pop_back())
		elif not _details.is_empty():
			var job: Detail = _details.pop_back()
			var root := job.part
			if not root:
				root = Node3D.new()
				root.name = job.label
				active[_cell(job.at)].add_child(root)
			var start_us := Time.get_ticks_usec() if profile_jobs else 0
			if job.prepare.is_valid() and job.prepare.call(root,job.step):
				job.part = root
				job.step += 1
				_details.push_back(job)
			else:
				job.builder.call(root)
				job.part = null
				job.loaded = true
				loaded_details += 1
			if profile_jobs:
				profiled_jobs += 1
				if not job_times.has(job.label):
					job_times[job.label] = PackedFloat64Array()
				job_times[job.label].append(Time.get_ticks_usec()-start_us)
			built_detail = true
		else:
			break
		if Time.get_ticks_usec()-started >= BUILD_BUDGET_USEC:
			break

	if not _preview and _pending_view.is_valid() and settled():
		_pending_view.call()
		_pending_view = Callable()

func _detail_distance_sq(job: Detail) -> float:
	return _anchor.distance_squared_to(job.at)

func _distance_sq(key: Vector2i) -> float:
	var bounds: Rect2 = catalog[key].bounds
	return _anchor.distance_squared_to(_anchor.clamp(bounds.position,bounds.end))

func _plan(here: Vector2) -> void:
	_dirty = false
	_anchor = here
	_load.clear()
	_details.clear()
	_release.clear()
	# Prepare one cell radius while the hinge swings. Keep any existing
	# outer cells during a quick return through the doorway.
	var radius: float = CELL_METRES if _preview else FAR_METRES[distance]+PREFETCH_METRES
	var keep := radius+RETAIN_METRES
	for key: Vector2i in active:
		if not _preview and _distance_sq(key) > keep*keep:
			_release.append(key)
	# Enumerate a bounded neighbourhood even when new regions extend the map.
	var lo := Vector2i(((here-Vector2.ONE*radius)/CELL_METRES).floor())
	var hi := Vector2i(((here+Vector2.ONE*radius)/CELL_METRES).floor())
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			var key := Vector2i(x,y)
			if not catalog.has(key) or _distance_sq(key) > radius*radius:
				continue
			if not active.has(key):
				_load.append(key)
			for job in catalog[key].details:
				if not job.loaded and (not _preview or _detail_distance_sq(job) <= radius*radius):
					_details.append(job)
	# pop_back takes the first registered part at a shared position, so
	# the café walls are present before its roof or tea service.
	_details.sort_custom(func(a,b):
		var da := _detail_distance_sq(a)
		var db := _detail_distance_sq(b)
		return a.order > b.order if da == db else da > db)
	_load.sort_custom(func(a,b): return _distance_sq(a)>_distance_sq(b))

func _spawn(town: Node3D, key: Vector2i) -> void:
	var chunk: Chunk = catalog[key]
	var root := Node3D.new()
	root.name = "Scenery_%d_%d"%[key.x,key.y]
	for style in chunk.by_style:
		var poses: Array = chunk.by_style[style]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = _meshes[style]
		instances.instance_count = poses.size()
		for i in poses.size():
			instances.set_instance_transform(i,poses[i])
		var model := MultiMeshInstance3D.new()
		model.multimesh = instances
		root.add_child(model)
		if _cottages.has(style):
			town.valley.roadside.register_row(model,poses,_cottages[style])
		elif poses.size()==1 and cutaways.has(poses[0].origin):
			town.valley.roadside.register_cover(model,cutaways[poses[0].origin])
	town.add_child(root)
	active[key] = root
	loaded_count += chunk.count

func _retire() -> void:
	for i in mini(MAX_RELEASES,_release.size()):
		var key: Vector2i = _release.pop_back()
		for job in catalog[key].details:
			job.part = null
			job.step = 0
			if job.loaded:
				job.loaded = false
				loaded_details -= 1
		active[key].queue_free()
		active.erase(key)
		loaded_count -= catalog[key].count

func settled() -> bool:
	return not _dirty and _load.is_empty() and _details.is_empty() and _release.is_empty()
