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
const SUMMIT_SETBACK := 35.0
const PINE := 0
const MAPLE := 1
const LINDEN := 2
const Foliage := preload("res://room_3d/tree_foliage.gd")
const AUTUMN := [Color("ac3743"),Color("de5033"),Color("f58132"),Color("ffb943")]
const LIME := [Color("185344"),Color("287748"),Color("64a736"),Color("abce49")]
const GROVE_SPREAD := 2.32
const GROVE_HEIGHT := 3.38
var rng := RandomNumberGenerator.new()
var k: Kit

func build(town) -> void:
	rng.seed = SEED
	k = town.kit
	_homes(town)
	_hills(town)
	_groves(town)

func _homes(town) -> void:
	var poses := [[],[],[]]
	# Rows are ordered by frontage, by district. The clear lanes between
	# them are deliberate links between the parallel streets.
	var rows := {
		0.0:[
			Vector2(-100,-22),Vector2(-91,-30),Vector2(-74,-31),Vector2(-54,-46),Vector2(-44,-45),
			Vector2(-34,-42),Vector2(-51,-12),Vector2(-73,0),Vector2(-15,-27),Vector2(-5,-27),
			Vector2(24,-26),Vector2(53,-15),Vector2(63,-15),Vector2(71,-47),Vector2(102,-43),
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
			# Replaced by real shops. Keep the seeded decorations downstream stable.
			var style := rng.randi_range(0,HOUSE_STYLES-1)
			if pos in [Vector2(82,9),Vector2(94,10)]:
				continue
			poses[style].append(Transform3D(basis,place))
			var extents := Vector2(size.x,size.z)
			town.layout.buildings.append(Rect2(pos-extents*.5,extents))
			var body: StaticBody3D = town._block(town,size)
			body.position = place
	for style in HOUSE_STYLES:
		var root := k.group(town,"Cottage")
		Cottage.new().build(k,root,style)
		town.stream.prepare(k,root,poses[style])

func _hills(town) -> void:
	var ridges := k.group(town,"Valley rim")
	var tones := [Color("514265"),Color("564767"),Color("3b3f60")]
	for j in 4:
		var north_south := j%2==0
		var low := Layout.WEST if north_south else Layout.NORTH
		var high := Layout.EAST if north_south else Layout.SOUTH
		for offset in range(int(low)-FAR_EDGE,int(high)+FAR_EDGE,HILL_STEP):
			var dist := rng.randf_range(FAR_EDGE,FAR_EDGE*1.7)
			var setback := dist+SUMMIT_SETBACK
			var x: float = offset if north_south else (Layout.WEST-setback if j==1 else Layout.EAST+setback)
			var z: float = (Layout.NORTH-setback if j==0 else Layout.SOUTH+setback) if north_south else offset
			# Set the ridgeline back far enough to see the opposite bank.
			if j==0 and absf(x-Layout.NORTH_END.x)<FAR_EDGE+HILL_STEP:
				z -= FAR_EDGE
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
			if type == PINE:
				town.meadow.perches.append(at+Vector3.UP*GROVE_HEIGHT*size)
			else:
				town.meadow.source(at,3.9*size,1.78*size,AUTUMN[2] if type==MAPLE else LIME[3])
			var diameter := TREE_RADIUS*size*2
			var trunk: StaticBody3D = town._block(town,Vector3(diameter,3,diameter),true)
			trunk.position = at
	for type in poses.size():
		var root := k.group(town,"Grove")
		_tree(root,type)
		town.stream.prepare(k,root,poses[type])

func _tree(root: Node3D, type: int) -> void:
	var tree := Foliage.new()
	if type==PINE:
		tree.pine()
	else:
		var maple := type==MAPLE
		tree.trunk(TREE_RADIUS,3.87,Vector3(.13,0,.08))
		tree.broadleaf(AUTUMN if maple else LIME,1.79,GROVE_SPREAD,GROVE_HEIGHT if maple else GROVE_HEIGHT*1.025,.42 if maple else 1.8)
		tree.ground(TREE_RADIUS,Color("ffad49") if maple else Color("ffe8aa"))
	tree.plant(k,root)
