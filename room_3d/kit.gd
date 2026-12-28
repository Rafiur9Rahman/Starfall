extends RefCounted
## The whole room uses metres. Geometry shared by the building, props and
## character keeps a common palette and consistent edge highlights.
const GOLD := Color("f6bd56")
const BRASS := Color("bf7941")
const WOOD := Color("814032")
const DARK := Color("402336")
const WINE := Color("a22b49")
const INDIGO := Color("252155")
const PURPLE := Color("553385")
const CREAM := Color("ffe6ae")
const BEVEL_LIMIT := 0.49
const STAR_THICKNESS := 0.012
var canopy_paint: ShaderMaterial
var _town_paint: StandardMaterial3D
var _materials := {}
var _boxes := {}
var _round := {}
var _glass := {}
var _lamp_power := 1.0

# Distinct from the indoor glass and character materials even if the tint
# matches. A newly streamed district inherits the lights already in use.
func lantern(color: Color, glow: float, window := false) -> StandardMaterial3D:
	var key := [color,glow,window]
	if not _glass.has(key):
		var pane := StandardMaterial3D.new()
		pane.emission_enabled = true
		pane.emission = color
		_glass[key] = pane
		_light_glass(key,pane)
	return _glass[key]

func dim_lanterns(power: float) -> void:
	_lamp_power = power
	for key in _glass:
		_light_glass(key,_glass[key])

func _light_glass(key: Array, pane: StandardMaterial3D) -> void:
	const DAY_GLASS := Color("7099ad")
	var color: Color = key[0]
	pane.albedo_color = DAY_GLASS.lerp(color,_lamp_power) if key[2] else color
	pane.emission_energy_multiplier = key[1]*_lamp_power

func group(parent: Node3D, label: String, position := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = position
	parent.add_child(node)
	return node

func mat(color: Color, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := [color, metal, glow]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.metallic = metal
		material.roughness = lerpf(0.84, 0.31, metal)
		if glow > 0:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = glow
		_materials[key] = material
	return _materials[key]

func _piece(parent: Node3D, location: Vector3, mesh: Mesh, color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat(color) if color is Color else color
	instance.position = location
	parent.add_child(instance)
	return instance

func box(parent: Node3D, position: Vector3, size: Vector3, color, bevel := 0.0) -> MeshInstance3D:
	var key := [size,bevel]
	if not _boxes.has(key):
		if bevel > 0:
			_boxes[key] = _chamfer(size, minf(bevel, size[size.min_axis_index()] * BEVEL_LIMIT))
		else:
			var cube := BoxMesh.new()
			cube.size = size
			_boxes[key] = cube
	return _piece(parent, position, _boxes[key], color)

func cyl(parent: Node3D, position: Vector3, bottom_radius: float, top_radius: float, height: float, color, sides := 12) -> MeshInstance3D:
	var key := [bottom_radius, top_radius, height, sides]
	if not _round.has(key):
		var cylinder := CylinderMesh.new()
		cylinder.bottom_radius = bottom_radius
		cylinder.top_radius = top_radius
		cylinder.height = height
		cylinder.radial_segments = sides
		cylinder.rings = 0
		_round[key] = cylinder
	return _piece(parent, position, _round[key], color)

func ball(parent: Node3D, position: Vector3, radii: Vector3, color, segments := 12) -> MeshInstance3D:
	if not _round.has(segments):
		var sphere := SphereMesh.new()
		sphere.radius = 1
		sphere.height = 2
		sphere.radial_segments = segments
		sphere.rings = maxi(4, segments / 2)
		_round[segments] = sphere
	var piece := _piece(parent, position, _round[segments], color)
	piece.scale = radii
	return piece

func rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, color, sides := 8) -> MeshInstance3D:
	var stick := cyl(parent,(a+b)*0.5,radius,radius,a.distance_to(b),color,sides)
	stick.quaternion = Quaternion(Vector3.UP, (b-a).normalized())
	return stick

func star(parent: Node3D, position: Vector3, radius: float, color, tips := 4) -> MeshInstance3D:
	var key := [radius,tips]
	if not _round.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var profile := []
		for i in tips * 2:
			var a := PI * i / tips
			var r := radius * (1.0 if i % 2 == 0 else 0.32)
			profile.append(Vector3(sin(a),cos(a),0) * r)
		for i in profile.size():
			var a: Vector3 = profile[i]
			var b: Vector3 = profile[(i+1) % profile.size()]
			var lift := Vector3.BACK * minf(radius*0.24, STAR_THICKNESS)
			_facet(st, [a,b,lift], Vector3.BACK)
			_facet(st, [a,b,-lift], Vector3.FORWARD)
		_round[key] = st.commit()
	return _piece(parent,position,_round[key],color)

func _facet(st: SurfaceTool, ring: Array, outward: Vector3) -> void:
	var n: Vector3 = (ring[1]-ring[0]).cross(ring[2]-ring[0]).normalized()
	if n.dot(outward) > 0:
		ring.reverse()
	else:
		n = -n
	for i in range(1,ring.size()-1):
		for j in [0,i,i+1]:
			st.set_normal(n)
			st.add_vertex(ring[j])

func _chamfer(size: Vector3, bevel: float) -> ArrayMesh:
	# Six panels, twelve bevels and eight small corner facets. Flat normals
	# leave crisp gold highlights visible even at the room overview distance.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var core := size / 2 - Vector3.ONE * bevel
	var axes := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	for i in 3:
		var u: Vector3 = axes[i]
		var v: Vector3 = axes[(i+1)%3]
		var w: Vector3 = axes[(i+2)%3]
		for side in [-1,1]:
			var a: Vector3 = u * side
			var c: Vector3 = a * size / 2
			var b := v * core
			var d := w * core
			_facet(st, [c+b+d,c+b-d,c-b-d,c-b+d], a)
			for other in [-1,1]:
				var e: Vector3 = v * other
				var f := (a+e) * core
				_facet(st, [f+d+a*bevel,f+d+e*bevel,f-d+e*bevel,f-d+a*bevel], a+e)
				if i == 0:
					for last in [-1,1]:
						var g: Vector3 = w * last
						var h := (a+e+g) * core
						_facet(st,[h+a*bevel,h+e*bevel,h+g*bevel], a+e+g)
	return st.commit()

## Group static surfaces by material per fixture. A shelf of books still
## disappears as one piece when it is between the camera and the player.
func batch(parent: Node3D) -> void:
	var buckets := {}
	_collect(parent,buckets)
	var inverse := parent.global_transform.affine_inverse()
	for key in buckets:
		var pieces: Array = buckets[key]
		if pieces.size() < 2:
			continue
		var st := SurfaceTool.new()
		for item: MeshInstance3D in pieces:
			st.append_from(item.mesh,0,inverse * item.global_transform)
			item.free()
		var combined := _piece(parent,Vector3.ZERO,st.commit(),key[0])
		combined.cast_shadow = key[2]

func town_paint() -> StandardMaterial3D:
	if not _town_paint:
		_town_paint = mat(Color.WHITE).duplicate()
		_town_paint.vertex_color_use_as_albedo = true
		_town_paint.vertex_color_is_srgb = true
	return _town_paint

# Combine matte paint colours without losing the separate materials for
# lit windows and polished trim. Never mix indexed primitives with the
# unindexed triangles from the kit's hand-built bevels and stars.
func town_mesh(parent: Node3D) -> ArrayMesh:
	var layers := {}
	add_town_layer(parent,layers)
	return finish_town(layers)

class TownSurface:
	var surface := SurfaceTool.new()
	var colours := PackedColorArray()

# Keep surface order across construction steps. A staged building can
# release each set of temporary pieces before starting the next one.
func add_town_layer(parent: Node3D, layers: Dictionary) -> void:
	var matte := town_paint()
	var groups := {}
	_collect(parent,groups,true)
	var inverse := parent.global_transform.affine_inverse()
	for key in groups:
		if not layers.has(key):
			layers[key] = TownSurface.new()
		var layer: TownSurface = layers[key]
		for piece: MeshInstance3D in groups[key]:
			layer.surface.append_from(piece.mesh,0,inverse*piece.global_transform)
			if key[0] == matte or key[0] == canopy_paint:
				var tint := PackedColorArray()
				tint.resize(_vertex_count(piece.mesh))
				tint.fill(piece.material_override.albedo_color)
				layer.colours.append_array(tint)
			piece.free()

func finish_town(layers: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for key in layers:
		var layer: TownSurface = layers[key]
		var arrays := layer.surface.commit_to_arrays()
		if not layer.colours.is_empty():
			arrays[Mesh.ARRAY_COLOR] = layer.colours
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,key[0])
	return mesh

func _vertex_count(mesh: Mesh) -> int:
	if mesh is ArrayMesh:
		return mesh.surface_get_array_len(0)
	# The kit's primitive meshes are immutable. Reading their full arrays
	# for every repeated pole and pane would copy the same data twice.
	if not mesh.has_meta(&"kit_vertices"):
		mesh.set_meta(&"kit_vertices",mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size())
	return mesh.get_meta(&"kit_vertices")

func batch_town(parent: Node3D) -> void:
	var mesh := town_mesh(parent)
	if mesh.get_surface_count() > 0:
		_piece(parent,Vector3.ZERO,mesh,null)

func _collect(container: Node3D, buckets: Dictionary, town := false) -> void:
	for item in container.get_children():
		if not item is Node3D or item.has_meta(&"animated"):
			continue
		if item is MeshInstance3D and item.get_child_count() == 0 and item.mesh.get_surface_count() == 1 and item.material_override is StandardMaterial3D:
			var key := [item.material_override, item.mesh.get_class(), item.cast_shadow]
			if town:
				var material: StandardMaterial3D = item.material_override
				if item.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					continue
				if not material.emission_enabled and material.metallic == 0.0 and not material.albedo_texture:
					key[0] = canopy_paint if canopy_paint and item.has_meta(&"wind") else _town_paint
				key[1] = item.mesh is ArrayMesh and (item.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_INDEX) == 0
			if not buckets.has(key):
				buckets[key] = []
			buckets[key].append(item)
		else:
			_collect(item,buckets,town)
