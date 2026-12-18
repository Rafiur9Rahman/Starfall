extends RefCounted
## All motion is local scenery. Plants use a separate seed so decorating the
## ground never changes a building, tree position, NPC route or save.
const Layout := preload("res://room_3d/town_layout.gd")
const PLANT_SEED := 8372
const WIND_CLEAR := .88
const WIND_CLOUD := .21
const WIND_RAIN := .60
const FIELD_RESOLUTION := 256
const MASK_SCALE := 2 # texels per metre
const ORIGIN := Vector2(Layout.WEST,Layout.NORTH)
const EXTENT := Vector2(Layout.EAST,Layout.SOUTH)-ORIGIN
const TILE := 8.0
const RINGS := 3
const TUFTS := 342
const BLADES := 5
const HEIGHT := Vector2(.17,.49)
const WIDTH := .068
const FLOWER_PATCHES := 3
const PETALS := 5
const BLOOMS := [Color("fff3ba"),Color("ffbd40"),Color("c591ff")]
const LEAVES_PER_TREE := 6
const DRIFT_MARGIN := 4.0

var crowns := PackedVector3Array()
var spreads := PackedFloat32Array()
var perches := PackedVector3Array()
var clearings: Array[Rect2] = []
var canopy := ShaderMaterial.new()
var slopes: ShaderMaterial
var grass := ShaderMaterial.new()
var leaves := ShaderMaterial.new()
var loose: MultiMeshInstance3D
var turf: MultiMeshInstance3D
var clock := 0.0
var _tile := Vector2.INF
var _sources := PackedVector3Array()
var _colours := PackedColorArray()
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	canopy.shader = preload("res://room_3d/canopy.gdshader")
	grass.shader = preload("res://room_3d/grass.gdshader")
	leaves.shader = preload("res://room_3d/falling_leaves.gdshader")
	_rng.seed = PLANT_SEED

func source(at: Vector3, height: float, radius: float, tint: Color) -> void:
	perches.append(at+Vector3.UP*height)
	crowns.append(at+Vector3.UP*height)
	spreads.append(radius*1.11)
	for i in LEAVES_PER_TREE:
		var angle := TAU*(i+_rng.randf())/LEAVES_PER_TREE
		var offset := Vector3(cos(angle)*radius,height,sin(angle)*radius)
		_sources.append(at+offset)
		# Stagger ages to avoid bursts and long gaps below a single crown.
		_colours.append(Color(tint.r,tint.g,tint.b,(i+_rng.randf())/LEAVES_PER_TREE))

func build(town, paving: ShaderMaterial) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = PLANT_SEED
	noise.frequency = .033
	noise.fractal_octaves = 3
	var texture := ImageTexture.create_from_image(noise.get_seamless_image(FIELD_RESOLUTION,FIELD_RESOLUTION))
	paving.set_shader_parameter("meadow_noise",texture)
	for key in ["meadow_noise","roads","bounds"]:
		grass.set_shader_parameter(key,paving.get_shader_parameter(key))
	grass.set_shader_parameter("clearings",ImageTexture.create_from_image(_mask(town.layout)))
	grass.set_shader_parameter("reach",TILE*RINGS)
	var span := 2*RINGS+1
	turf = _patch(town,"Wild grass",_tile_mesh(),grass,span*span)
	for x in span:
		for z in span:
			var offset := Vector3(x-RINGS,0,z-RINGS)*TILE
			turf.multimesh.set_instance_transform(x*span+z,Transform3D(Basis.IDENTITY,offset))
	loose = _patch(town,"Leaf drift",_leaf_mesh(),leaves,_sources.size())
	loose.extra_cull_margin = DRIFT_MARGIN
	for i in _sources.size():
		loose.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,_sources[i]))
		loose.multimesh.set_instance_custom_data(i,_colours[i])
	_sources.clear()
	_colours.clear()

func _patch(town, label: String, mesh: Mesh, paint: ShaderMaterial, count: int) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = paint == leaves
	batch.mesh = mesh
	batch.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = batch
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.add_child(node)
	return node

func weather(cloud: float, rain: float, still: bool) -> void:
	var strength := 0.0 if still else WIND_CLEAR+cloud*WIND_CLOUD+rain*WIND_RAIN
	for paint in [canopy,grass,leaves]:
		paint.set_shader_parameter("breeze",strength)
	grass.set_shader_parameter("rain",rain)
	slopes.set_shader_parameter("rain",rain)
	loose.visible = not still

func advance(delta: float, here: Vector2) -> void:
	# Snap only by whole tiles beyond the shader fade. The field stays
	# planted through turns, teleports and Reduced Motion.
	var center := here.snapped(Vector2.ONE*TILE)
	if center != _tile:
		turf.position = Vector3(center.x,0,center.y)
		turf.reset_physics_interpolation()
		_tile = center
	grass.set_shader_parameter("field_center",here)
	if loose.visible:
		clock += delta
		for paint in [canopy,grass,leaves]:
			paint.set_shader_parameter("wind_clock",clock)

func _mask(plan: Layout) -> Image:
	var image := Image.create(int(EXTENT.x*MASK_SCALE),int(EXTENT.y*MASK_SCALE),false,Image.FORMAT_R8)
	var interior := Rect2i(Vector2i.ZERO,image.get_size()).grow(-1)
	image.fill_rect(interior,Color.WHITE)
	for area: Rect2 in plan.buildings + clearings + [Layout.CENTRE]:
		var start := Vector2i(((area.position-ORIGIN)*MASK_SCALE).floor())
		var end := Vector2i(((area.end-ORIGIN)*MASK_SCALE).ceil())
		var rect := Rect2i(start,end-start).intersection(interior)
		if rect.has_area():
			image.fill_rect(rect,Color.BLACK)
	for column in image.get_width():
		var x := ORIGIN.x+(column+.5)/MASK_SCALE
		var top := floori((_bank(plan.north_bank,x)-ORIGIN.y)*MASK_SCALE)
		var bottom := ceili((_bank(plan.south_bank,x)-ORIGIN.y)*MASK_SCALE)
		image.fill_rect(Rect2i(column,top,1,mini(bottom,image.get_height())-top),Color.BLACK)
	return image

func _bank(points: PackedVector2Array, x: float) -> float:
	for i in range(1,points.size()):
		if points[i].x >= x:
			var a := points[i-1]
			var b := points[i]
			return remap(x,a.x,b.x,a.y,b.y)
	return points[-1].y

func _leaf_mesh() -> Mesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0,1.0]:
		s.set_normal(Vector3.UP)
		s.add_vertex(Vector3(0,0,-.12))
		s.add_vertex(Vector3(.074*side,.029,-.022))
		s.add_vertex(Vector3(0,0,.12))
	return s.commit()

func _tile_mesh() -> Mesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in TUFTS:
		var root := _point()
		var size := _rng.randf()
		var height := lerpf(HEIGHT.x,HEIGHT.y,size)
		var direction := _rng.randf()*TAU
		for blade in BLADES:
			var out := Vector2.from_angle(direction+blade*TAU/BLADES)
			var foot := out*_rng.randf_range(.0,.11)
			var side := out.orthogonal()*WIDTH*_rng.randf_range(.55,1.2)
			var tip := foot+out*_rng.randf_range(.04,.19)
			_vertex(s,root,foot-side,0,size,0)
			_vertex(s,root,foot+side,0,size,0)
			_vertex(s,root,tip,height*_rng.randf_range(.68,1.2),size,1)
	for i in FLOWER_PATCHES:
		var center := _point()
		for j in _rng.randi_range(3,7):
			var offset := Vector2.from_angle(_rng.randf()*TAU)*_rng.randf_range(0,.85)
			_flower(s,center+offset,BLOOMS[i%BLOOMS.size()])
	return s.commit()

func _point() -> Vector2:
	return (Vector2(_rng.randf(),_rng.randf())-Vector2.ONE*.5)*TILE

func _flower(s: SurfaceTool, root: Vector2, color: Color) -> void:
	var height := _rng.randf_range(.39,.61)
	var stem := Vector2.from_angle(_rng.randf()*TAU)*.024
	var radius := _rng.randf_range(.085,.133)
	_vertex(s,root,stem,0,1,0)
	_vertex(s,root,-stem,0,1,0)
	_vertex(s,root,Vector2.ZERO,height,1,1)
	for i in PETALS:
		var ray := Vector2.from_angle(i*TAU/PETALS)*radius
		var edge := ray.orthogonal()*.55
		_vertex(s,root,Vector2.ZERO,height,1,1,Color("ff9927"))
		_vertex(s,root,ray-edge,height+radius*.52,1,1,color)
		_vertex(s,root,ray+edge,height+radius*.63,1,1,color)

# UV holds the horizontal offset, UV2 the tuft vigour and bend weight.
func _vertex(s: SurfaceTool, root: Vector2, offset: Vector2, y: float, size: float, bend: float, tint := Color.TRANSPARENT) -> void:
	s.set_normal(Vector3.UP)
	s.set_color(tint)
	s.set_uv(offset)
	s.set_uv2(Vector2(size,bend))
	s.add_vertex(Vector3(root.x+offset.x,y,root.y+offset.y))
