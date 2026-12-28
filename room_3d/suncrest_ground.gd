extends RefCounted
## Stone and earth share the same continuous survey. Stone wins at the
## junction so the safe route never disappears under a branch.
const Road := preload("res://room_3d/suncrest_route.gd")
const Ground := preload("res://room_3d/town_ground.gd")
const SCALE := Ground.TEXELS_PER_METRE
const PATCH := Vector2i(21,16)
const KERB := .84
const PAVED := .5
const RAIL_HEIGHT := 1.14
const BANK_WALL := .34
const POOL_LIFT := .10
const REST := Vector2(24.8,-289)
const LIGHTS := [Vector2(31.8,-125),Vector2(51.6,-156),Vector2(39.4,-189),Vector2(34,-213),
	Vector2(30.,-239),Vector2(55.6,-266),Vector2(17.5,-268),Vector2(25.3,-294),
	Vector2(56.7,-300),Vector2(31.4,-329),Vector2(20.7,-894),Vector2(35.1,-923),
	Vector2(47.5,-958),Vector2(37,-971),Vector2(49.4,-973),Vector2(37.2,-992.5)]
var stations := preload("res://room_3d/waystations.gd").new()
var trails := preload("res://room_3d/wild_trails.gd").new()
var yard := preload("res://room_3d/training_yard.gd").new()
var roadside := preload("res://room_3d/suncrest_roadside.gd").new()
var village := preload("res://room_3d/suncrest_village.gd").new()
var windmill := preload("res://room_3d/suncrest_mill.gd").new()
var perches := PackedVector3Array()
var mask: Image
var paving: Image
var paint := ShaderMaterial.new()

func fixtures(town) -> void:
	# Prepare the same seats and lanterns once for both maps. None of these
	# lamps use a slot in the capital river's reflection table.
	town._bench(REST,-PI*.5)
	stations.build(town)
	village.verges(town)
	for at: Vector2 in LIGHTS:
		town._lamp(Road.ground(at),town.LAMP_DIAMETER,false)

func build(town, ground: Ground) -> void:
	var survey: Road = town.layout.suncrest
	mask = Image.create(int(Road.LAND.size.x*SCALE),int(Road.LAND.size.y*SCALE),false,Image.FORMAT_R8)
	for lane in survey.paths.size():
		var path := survey.paths[lane]
		var radius:float = Road.WIDTHS[lane]
		for j in range(1,path.size()):
			ground._paint(mask,path[j-1],path[j],radius,Road.LAND.position,KERB)
	ground._paint(mask,Road.COURT,Road.COURT,Road.COURT_RADIUS,Road.LAND.position)
	village.footways(ground,mask)
	# The northern valley predates the highroad texture. Paint only its
	# three verge paths, on the same mask that the grass and boots read.
	town.watch.valley_paths(ground,mask)
	yard.paint_entry(ground,mask)
	paving = mask.duplicate()
	yard.paint(ground,mask)
	trails.paint(ground,mask)
	var extent := Vector4(Road.LAND.position.x,Road.LAND.position.y,Road.LAND.size.x,Road.LAND.size.y)
	var trail := ImageTexture.create_from_image(mask)
	paint.shader = preload("res://room_3d/suncrest.gdshader")
	paint.set_shader_parameter("bounds",extent)
	paint.set_shader_parameter("roads",trail)
	paint.set_shader_parameter("highway",ImageTexture.create_from_image(paving))
	paint.set_shader_parameter("meadow_noise",ground.paving.get_shader_parameter("meadow_noise"))
	paint.set_shader_parameter("stile",Road.STILE.y)
	paint.set_shader_parameter("trough",Road.CROSSROADS.y)
	# One sample per row, rather than another valley-sized height map.
	var profile := Image.create(1,int(Road.LAND.size.y)+1,false,Image.FORMAT_RF)
	for i in profile.get_height():
		profile.set_pixel(0,i,Color(Road.height(Road.LIMIT+i),0,0))
	var grass: ShaderMaterial = town.meadow.grass
	grass.set_shader_parameter("valley",extent)
	grass.set_shader_parameter("trail",trail)
	grass.set_shader_parameter("hillside",ImageTexture.create_from_image(profile))
	grass.set_shader_parameter("grain_band",Vector2(Road.STILE.y,Road.CROSSROADS.y-8.))
	grass.set_shader_parameter("pond",Vector4(Road.POOL.x,Road.POOL.y,Road.POOL_SIZE.x*.5,Road.POOL_SIZE.y*.5))
	town.meadow.turf.extra_cull_margin = Road.RISE
	_strip(town)
	_limits(town)
	_pool(town,ground.river)
	preload("res://room_3d/suncrest_pastures.gd").new().build(town)
	roadside.build(town)
	yard.build(town)
	trails.build(town)
	windmill.build(town)
	village.build(town)

func stone(at: Vector2) -> bool:
	return Road.LAND.has_point(at) and paving.get_pixelv(Vector2i((at-Road.LAND.position)*SCALE)).r>=PAVED

func weight(at: Vector2) -> float:
	if not Road.LAND.has_point(at):
		return 0.
	return mask.get_pixelv(Vector2i((at-Road.LAND.position)*SCALE)).r

func _strip(town) -> void:
	# Compact, independent patches let the renderer cull the road behind us
	# and choose lights near the oven without lighting half the valley.
	var root: Node3D = town.kit.group(town,"Suncrest fields")
	for x in range(int(Road.LAND.position.x),int(Road.LAND.end.x),PATCH.x):
		for z in range(int(Road.LIMIT),int(Road.LANDING.y),PATCH.y):
			var soil := SurfaceTool.new()
			soil.begin(Mesh.PRIMITIVE_TRIANGLES)
			for row in range(z,mini(z+PATCH.y,int(Road.LANDING.y))):
				var a := Road.ground(Vector2(x,row))
				var b := Road.ground(Vector2(x,row+1))
				var width := Vector3.RIGHT*minf(PATCH.x,Road.LAND.end.x-x)
				town.kit._facet(soil,[a,a+width,b+width,b],Vector3.UP)
			var patch: MeshInstance3D = town.kit._piece(root,Vector3.ZERO,soil.commit(),paint)
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _limits(town) -> void:
	# Fence the pastures and the mill. The collider follows each rise
	# even when the local viewer has put away every hedge and fence.
	const RUN := 6
	for side: int in [-1,1]:
		var edge := Road.MOUTH.x+Road.HALF_VALLEY*side
		for z in range(int(Road.LIMIT),int(Road.LANDING.y),RUN):
			if Road.open_side(z+RUN*.5):
				continue
			var a := Road.height(z)
			var b := Road.height(z+RUN)
			var wall: StaticBody3D = town._block(town,Vector3(BANK_WALL,RAIL_HEIGHT+absf(b-a),RUN+.1))
			wall.position = Vector3(edge,minf(a,b),z+RUN*.5)
		var width := Road.HALF_VALLEY-Road.HALF_DECK
		var low: StaticBody3D = town._block(town,Vector3(width+.1,RAIL_HEIGHT,BANK_WALL))
		low.position = Vector3(edge-side*width*.5,0,Road.LANDING.y)
	var end: StaticBody3D = town._block(town,Vector3(Road.LAND.size.x,RAIL_HEIGHT,BANK_WALL))
	end.position = Vector3(Road.MOUTH.x,Road.RISE,Road.LIMIT)

func _pool(town, river: ShaderMaterial) -> void:
	# A stone-edged watering pond on the level west terrace. Reuse the
	# town's live reflections, rain rings and reduced-motion switch.
	var centre := Road.ground(Road.POOL)
	town._block(town,Vector3(Road.POOL_SIZE.x,.65,Road.POOL_SIZE.y)).position = centre
	var half := Road.POOL_SIZE*.5
	var pool := SurfaceTool.new()
	pool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-int(half.y),int(half.y)):
		for x in range(-int(half.x),int(half.x)):
			for delta: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var p := Vector2(x,z)+delta
				pool.set_uv(half-p.abs())
				pool.set_normal(Vector3.UP)
				pool.add_vertex(Vector3(p.x,POOL_LIFT,p.y))
	town.kit._piece(town,centre,pool.commit(),river).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
