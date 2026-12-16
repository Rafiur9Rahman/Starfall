extends RefCounted
## Repeated exteriors and planting. Each model is built once.
## Only street-level objects need physics, the distant hills are scenery.
const Layout := preload("res://room_3d/town_layout.gd")
const Kit := preload("res://room_3d/kit.gd")
const Cottage := preload("res://room_3d/cottage.gd")
const SEED := 1793
const TREE_RADIUS := .43
const TREE_PITCH := 6.5
const ROAD_MARGIN := 1.5
const CANOPY_CLEARANCE := 2.0
const HOME_SIZE := Vector3(8.1,6.3,6.4)
const HOUSE_STYLES := 3
const HILL_STEP := 15
const FAR_EDGE := 26
const PINE := 0
const MAPLE := 1
const LINDEN := 2
const BARK := Color("673838")
const LEAVES := [
	[Color("164959"),Color("206463"),Color("429480")],
	[Color("9c3443"),Color("d85834"),Color("ff9c43")],
	[Color("204755"),Color("287363"),Color("61a96e")]
]
var rng := RandomNumberGenerator.new()
var k: Kit

func build(town) -> void:
	rng.seed = SEED
	k = town.kit
	_homes(town)
	_hills(town)
	_groves(town)

func _scatter(root: Node3D, poses: Array) -> void:
	# Group the model by material, then repeat each surface with the same
	# list of transforms. There is no copy of the mesh per house or tree.
	if poses.is_empty():
		root.free()
		return
	k.batch(root)
	var buckets := {}
	k._collect(root,buckets)
	for pieces in buckets.values():
		for source: MeshInstance3D in pieces:
			var local := root.global_transform.affine_inverse()*source.global_transform
			var instances := MultiMesh.new()
			instances.transform_format = MultiMesh.TRANSFORM_3D
			instances.mesh = source.mesh
			instances.instance_count = poses.size()
			for i in poses.size():
				instances.set_instance_transform(i,poses[i]*local)
			var model := MultiMeshInstance3D.new()
			model.multimesh = instances
			model.material_override = source.material_override
			root.get_parent().add_child(model)
	root.free()

func _homes(town) -> void:
	var poses := [[],[],[]]
	# Rows are ordered by frontage, by district. The clear lanes between
	# them are deliberate links between the parallel streets.
	var rows := {
		0.0:[
			Vector2(-100,-22),Vector2(-91,-30),Vector2(-74,-31),Vector2(-54,-46),Vector2(-44,-45),
			Vector2(-34,-42),Vector2(-51,-12),Vector2(-73,0),Vector2(-15,-27),Vector2(-5,-27),
			Vector2(30,-26),Vector2(53,-15),Vector2(63,-15),Vector2(71,-47),Vector2(102,-43),
			Vector2(134,-28),Vector2(139,-20),Vector2(126,-60),Vector2(-102,59),Vector2(-92,57),
			Vector2(-83,65),Vector2(-48,71),Vector2(-25,59),Vector2(-15,59),Vector2(-5,59),
			Vector2(5,59),Vector2(-69,93),Vector2(-57,92),Vector2(41,91),Vector2(51,91)
		],
		PI:[
			Vector2(-99,-44),Vector2(-58,-57),Vector2(-48,-60),Vector2(-38,-60),Vector2(-54,-21),
			Vector2(40,-28),Vector2(52,-52),Vector2(68,-26),Vector2(102,-25),Vector2(122,1),
			Vector2(82,9),Vector2(94,10),Vector2(57,19),Vector2(-109,86),Vector2(-87,87),
			Vector2(-65,110),Vector2(-55,110),Vector2(34,110),Vector2(44,110),Vector2(54,110),
			Vector2(64,110)
		],
		PI*.5:[
			Vector2(-82,-1),Vector2(-74,-41),Vector2(7,-30),Vector2(52,-43),Vector2(69,-56),
			Vector2(-123,57),Vector2(-123,67),Vector2(-49,80),Vector2(-85,111),Vector2(21,86)
		],
		-PI*.5:[
			Vector2(-103,-33),Vector2(22,-41),Vector2(108,-62),Vector2(128,-37),Vector2(-33,100)
		]
	}
	for yaw: float in rows:
		var size := HOME_SIZE
		if absf(sin(yaw))>.5:
			size = Vector3(size.z,size.y,size.x)
		for pos: Vector2 in rows[yaw]:
			var place := Vector3(pos.x,0,pos.y)
			var scale_y := rng.randf_range(.86,1.14)
			var basis := Basis(Vector3.UP,yaw).scaled(Vector3(1,scale_y,1))
			poses[rng.randi_range(0,HOUSE_STYLES-1)].append(Transform3D(basis,place))
			var extents := Vector2(size.x,size.z)
			town.layout.buildings.append(Rect2(pos-extents*.5,extents))
			var body: StaticBody3D = town._block(town,size)
			body.position = place
	for style in HOUSE_STYLES:
		var root := k.group(town,"Cottage")
		Cottage.new().build(k,root,style)
		_scatter(root,poses[style])

func _hills(town) -> void:
	var ridges := k.group(town,"Valley rim")
	var tones := [Color("514265"),Color("564767"),Color("3b3f60")]
	for j in 4:
		var north_south := j%2==0
		var low := Layout.WEST if north_south else Layout.NORTH
		var high := Layout.EAST if north_south else Layout.SOUTH
		for offset in range(int(low)-FAR_EDGE,int(high)+FAR_EDGE,HILL_STEP):
			var dist := rng.randf_range(FAR_EDGE,FAR_EDGE*1.7)
			var x: float = offset if north_south else (Layout.WEST-dist if j==1 else Layout.EAST+dist)
			var z: float = (Layout.NORTH-dist if j==0 else Layout.SOUTH+dist) if north_south else offset
			var h := rng.randf_range(14.,39.) if j!=3 else rng.randf_range(7.,16.)
			var shade: Color = tones[rng.randi_range(0,tones.size()-1)]
			k.cyl(ridges,Vector3(x,h*.5-2,z),dist*.84,1.3,h,shade,7)
			if h>30.:
				k.cyl(ridges,Vector3(x,h*.9-2,z),dist*.19,.25,h*.27,Color("c89fb3"),7)
	k.batch(ridges)

func _clear(plan: Layout, p: Vector2) -> bool:
	if Layout.CENTRE.grow(1).has_point(p) or Rect2(-142,-62,21,32).has_point(p):
		return false
	for b in plan.buildings:
		if b.grow(CANOPY_CLEARANCE).has_point(p):
			return false
	for centre: Vector2 in Layout.PLAZAS:
		if p.distance_to(centre) < Layout.PLAZAS[centre]+ROAD_MARGIN:
			return false
	for road in plan.roads:
		for i in range(1,road.size()):
			var nearest := Geometry2D.get_closest_point_to_segment(p,road[i-1],road[i])
			if p.distance_to(nearest)<Layout.ROAD_WIDTH*.5+ROAD_MARGIN:
				return false
	return true

func _reserved(plots: Array[Rect2], point: Vector2) -> bool:
	for plot in plots:
		if plot.has_point(point):
			return true
	return false

func _groves(town) -> void:
	var plan: Layout = town.layout
	var poses := [[],[],[]]
	var water := plan.north_bank.duplicate()
	var south := plan.south_bank.duplicate()
	south.reverse()
	water.append_array(south)
	# More trees at the edge, with scattered orchard trees in the town.
	# Seeding before the pass keeps the same colliders after reloading.
	for ix in ceili((Layout.EAST-Layout.WEST)/TREE_PITCH):
		for iz in ceili((Layout.SOUTH-Layout.NORTH)/TREE_PITCH):
			var x := Layout.WEST+TREE_PITCH*(ix+rng.randf_range(.18,.82))
			var z := Layout.NORTH+TREE_PITCH*(iz+rng.randf_range(.18,.82))
			var p := Vector2(x,z)
			var forest := x<Layout.WEST+16 or x>Layout.EAST-13 or z<Layout.NORTH+18 or z>Layout.SOUTH-14
			if not forest and rng.randf()>.55:
				continue
			if Geometry2D.is_point_in_polygon(p,water) or not _clear(plan,p):
				continue
			var type := PINE if forest else (MAPLE if rng.randf()<.42 else LINDEN)
			var size := rng.randf_range(.85,1.33)
			var at := Vector3(x,0,z)
			var pose := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),at)
			# Consume the same random draws even when a planted garden replaces
			# this tree. Moving a bench should not reshuffle the rest of town.
			if _reserved(town.reserved_plots,p):
				continue
			poses[type].append(pose)
			var diameter := TREE_RADIUS*size*2
			var trunk: StaticBody3D = town._block(town,Vector3(diameter,3,diameter),true)
			trunk.position = at
	for type in poses.size():
		var root := k.group(town,"Grove")
		_tree(root,type)
		_scatter(root,poses[type])

func _tree(root: Node3D, type: int) -> void:
	var palette: Array = LEAVES[type]
	k.cyl(root,Vector3.UP*1.92,.36,.22,3.84,BARK,8)
	k.cyl(root,Vector3.UP*.18,TREE_RADIUS,.36,.36,BARK,8)
	if type==PINE:
		for i in 3:
			k.cyl(root,Vector3.UP*(3.55+i*1.76),2.18-i*.28,.07,3.54,palette[i],8)
	else:
		for i in 3:
			var axis := Vector3.BACK.rotated(Vector3.UP,TAU*i/3)
			k.rod(root,Vector3.UP*1.75,axis*1.14+Vector3.UP*3.53,.14,BARK,6)
			k.ball(root,axis*1.04+Vector3.UP*(3.6+.25*i),Vector3(1.52,1.31,1.52),palette[i%2],8)
		k.ball(root,Vector3.UP*5.08,Vector3(1.86,1.47,1.86),palette[2],8)
