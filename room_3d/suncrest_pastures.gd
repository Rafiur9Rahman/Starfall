extends RefCounted
## A few reusable models arranged in the same cells as the town trees.
## Keep the long view up the middle open from the bridge to the sails.
const Road := preload("res://room_3d/suncrest_route.gd")
const Sites := preload("res://room_3d/wild_sites.gd")
const Groves := preload("res://room_3d/town_scenery.gd")
const Kit := preload("res://room_3d/kit.gd")
const SEED := 28091
const CAMERA_MARGIN := 14. # Full starting orbit around the practice boundary.
const RAIL := 3
const HARVEST_FROM := 990
const HARVEST_TO := 1056
const SWATH := 3
const AWNS := [Color("ffcd53"),Color("ed8c28"),Color("ffea9f")]
const FENCE := Color("9e5137")
const BARK := Color("6b3331")
const STONE := [Color("766276"),Color("9986a1"),Color("b49a90")]
const LEAF := [Color("30614b"),Color("599133"),Color("9eba47")]
# The sheep gate has two open leaves on the lane. Gaps between the other
# rails leave the fields accessible on foot and on horseback.
const HURDLES := [
	[Road.GATE-Vector2.RIGHT*Road.GATE_HALF,Vector2(4,-159)],
	[Road.GATE+Vector2.RIGHT*Road.GATE_HALF,Vector2(68,-159)],
	[Road.GATE-Vector2.RIGHT*Road.GATE_HALF,Road.GATE+Vector2(-Road.GATE_HALF-.6,-3.4)],
	[Road.GATE+Vector2.RIGHT*Road.GATE_HALF,Road.GATE+Vector2(Road.GATE_HALF+.6,-3.4)],
	[Vector2(36,-141),Vector2(30,-125)],
	[Vector2(49,-138),Vector2(50.4,-149)],
	[Vector2(33,-180),Vector2(26.2,-193)],
	[Vector2(35,-210),Vector2(36,-224)],
	[Vector2(43,-241),Vector2(51,-251)],
	[Vector2(60,-280),Vector2(58,-299)],
	[Vector2(30,-292),Vector2(34,-303)],
	[Vector2(39,-882),Vector2(31,-899)],
	[Vector2(19.8,-897),Vector2(19.8,-912)],
	[Vector2(21,-922),Vector2(29,-940)],
	[Vector2(39,-929),Vector2(47,-944)],
	[Vector2(35,-951),Vector2(34,-963)],
	[Vector2(49,-951),Vector2(50,-963)]
]
# x, z and height multiplier. The rest of the trees form a drifting
# windbreak along the horizon, with clearings around the water.
const SENTINELS := [
	Vector3(56,-112,1.94),Vector3(48,-113,1.8),Vector3(61,-121,1.29),
	Vector3(51,-119,1.46),Vector3(55,-132,1.34),Vector3(49,-136,1.42),
	Vector3(17,-157,1.18),Vector3(56,-153,1.33),Vector3(28,-163,1.19),
	Vector3(52,-177,1.68),Vector3(24,-183,1.67),Vector3(51,-190,1.52),
	Vector3(19,-201,1.57),Vector3(20,-211,1.83),Vector3(50,-217,1.56),
	Vector3(20,-226,1.92),Vector3(51,-231,1.59),Vector3(22,-244,1.67),
	Vector3(54,-245,1.4),Vector3(32.8,-259,1.31),Vector3(58,-263,1.95),
	Vector3(14,-262,1.81),Vector3(29,-275,1.82),Vector3(42,-276,1.71),
	Vector3(27,-289,1.29),Vector3(39,-297,1.38),Vector3(60,-298,1.53),
	Vector3(15,-305,1.62),Vector3(31,-310,1.25),Vector3(52,-316,1.79),
	Vector3(21,-325,1.61),Vector3(48,-334,1.32),Vector3(19,-339,1.68),
	Vector3(16,-921,1.58),Vector3(24,-946,1.46),Vector3(55,-951,1.87),
	Vector3(32,-958,1.47),Vector3(58.7,-961,1.42),Vector3(20,-964,1.37),
	Vector3(29,-1001,1.8),Vector3(56,-995,1.78),Vector3(35,-1004,1.63),
	Vector3(49,-1007,1.88)
]
var k: Kit
var _rng := RandomNumberGenerator.new()

func build(town) -> void:
	k = town.kit
	_rng.seed = SEED
	_fences(town)
	_groves(town)
	_borders(town)
	_grain(town)

# A few taller ears above the wind-blown field. One repeated patch, two
# sides of the climb. No colliders, ticking plants or larger grass grid.
func _grain(town) -> void:
	var stand := k.group(town,"Ripe grain")
	for i in 12:
		var corner := Vector3(_rng.randf_range(-.57,.57),-.13,_rng.randf_range(-1.21,1.21))
		var tip := corner+Vector3(_rng.randf_range(-.12,.12),_rng.randf_range(.89,1.36),.06)
		var lean := Vector3(.075,.244,.038)
		k.rod(stand,corner,tip,.019,Color("b27422"),4)
		k.rod(stand,tip,tip+lean,.054,AWNS[i%AWNS.size()],5)
		k.rod(stand,tip+lean,tip+lean*1.37,.015,AWNS[2],4)
	var poses := []
	for metre in range(HARVEST_FROM,HARVEST_TO,SWATH):
		var at: Vector3 = town.layout.suncrest.journey.position_at(metre)
		for side: float in [-1.,1.]:
			for row in [6.4,9.8,14.3]:
				var p := Vector2(at.x+side*row,at.z)+Vector2.from_angle(_rng.randf()*TAU)*.55
				var tilt := Basis(Vector3.UP,_rng.randf_range(-.64,.64))
				poses.append(Transform3D(Road.slope(p.y)*tilt,Road.ground(p)))
	town.stream.prepare(k,stand,poses)

func _rail(poses: Array, a: Vector2, b: Vector2) -> void:
	var bays := ceili(a.distance_to(b)/RAIL)
	for i in bays:
		var low := Road.ground(a.lerp(b,float(i)/bays))
		var high := Road.ground(a.lerp(b,float(i+1)/bays))
		var run := high-low
		var depth := run.normalized().cross(Vector3.UP)
		# Shear just the crosspieces with the gradient. Posts stay plumb.
		var frame := Basis(run/RAIL,Vector3.UP,depth.normalized())
		poses.append(Transform3D(frame,(low+high)*.5))

func _fences(town) -> void:
	var poses := []
	for side: int in [-1,1]:
		var x := Road.MOUTH.x+Road.HALF_VALLEY*side
		var start := Vector2(x,Road.LANDING.y)
		_rail(poses,start,Vector2(x,Road.OPEN_SOUTH))
		_rail(poses,Vector2(x,Road.OPEN_NORTH),Vector2(x,Road.LIMIT))
		_rail(poses,start,Road.LANDING+Vector2.RIGHT*Road.HALF_DECK*side)
	_rail(poses,Road.LAND.position,Vector2(Road.LAND.end.x,Road.LIMIT))
	for pair in HURDLES:
		var a: Vector2 = pair[0]
		var b: Vector2 = pair[1]
		_rail(poses,a,b)
		var centre := (a+b)*.5
		var rise := absf(Road.height(a.y)-Road.height(b.y))
		var body: StaticBody3D = town._block(town,Vector3(a.distance_to(b)+.1,rise+1.18,.19))
		body.position = Road.ground(centre)-Vector3.UP*rise*.5
		body.rotation.y = -(b-a).angle()
		body.collision_layer = town.STREET
	var rail := k.group(town,"Split rail")
	for x in [-1.5,1.5]:
		k.box(rail,Vector3(x,.56,0),Vector3(.153,1.25,.145),BARK)
		k.box(rail,Vector3(x,1.18,0),Vector3(.168,.087,.157),FENCE,.016)
	for y in [.42,.92]:
		k.box(rail,Vector3(0,y,0),Vector3(RAIL,.155,.085),FENCE)
		k.box(rail,Vector3(0,y+.074,0),Vector3(RAIL,.031,.085),Color("db8b4d"))
	town.stream.prepare(k,rail,poses)

func _groves(town) -> void:
	var trees := Groves.new()
	trees.k = k
	var groups := [[],[],[]]
	for i in SENTINELS.size():
		var v: Vector3 = SENTINELS[i]
		var style := Groves.MAPLE if i%5==0 else (Groves.PINE if i%4==3 else Groves.LINDEN)
		_tree(town,groups[style],Vector2(v.x,v.y),v.z)
	for side: float in [-1.,1.]:
		for z in range(-116,int(Road.LIMIT)+2,-9):
			if Road.open_side(z,-4.) or (side<0 and z>=-302 and z<=-265):
				continue
			var edge := Road.MOUTH.x+side*(Road.HALF_VALLEY-_rng.randf_range(1.35,5.1))
			var type := _rng.randi_range(0,2)
			_tree(town,groups[type],Vector2(edge,z+_rng.randf_range(-2,2)),_rng.randf_range(.9,1.95))
	for i in groups.size():
		var model := k.group(town,"Road tree")
		trees._tree(model,i)
		town.stream.prepare(k,model,groups[i])

func _tree(town, poses: Array, p: Vector2, size: float) -> void:
	var base := Road.ground(p)
	var frame := Basis(Vector3.UP,_rng.randf()*TAU).scaled(Vector3.ONE*size)
	# Consume the random angle before excluding a windbreak tree. Other
	# trees, their collisions and the grass verge stay in their old places.
	var yard:Rect2 = town.valley.yard.LIMIT
	if yard.grow(CAMERA_MARGIN).has_point(p) or Sites.reserved(p) or town.watch.reserve_tree(base):
		return
	poses.append(Transform3D(frame,base-Vector3.UP*.07))
	var width := Groves.TREE_RADIUS*size*2
	town._block(town,Vector3(width,3.7*size,width),true).position = base
	town.sight.crown(town,base+Vector3.UP*3.77*size,1.91*size)
	town.valley.perches.append(base+Vector3.UP*Groves.GROVE_HEIGHT*size)

func _borders(town) -> void:
	for style in 2:
		var model := k.group(town,"Pasture verge")
		var palette := STONE if style==0 else LEAF
		for i in 6:
			var centre := Vector3(_rng.randf_range(-.53,.53),.11+i*.073,_rng.randf_range(-.54,.54))
			var scale := Vector3(.67,.61,.73)*(1.0-.068*i)
			k.ball(model,centre,scale,palette[i>>1],7).rotation.y = i*1.3
		var poses := []
		for side: float in [-1.,1.]:
			for z in range(int(Road.LIMIT),int(Road.LANDING.y),3):
				if _rng.randf()>.72 or Road.open_side(z,-2.):
					continue
				var edge := Road.MOUTH.x+side*(Road.HALF_VALLEY+_rng.randf_range(.36,1.4))
				var size := _rng.randf_range(.94,2.17)
				poses.append(Transform3D(Basis(Vector3.UP,_rng.randf()*TAU).scaled(Vector3.ONE*size),
						Road.ground(Vector2(edge,z))))
		for v: Vector3 in SENTINELS:
			var p := Vector2(v.x,v.y)+Vector2.from_angle(_rng.randf()*TAU)*.57
			poses.append(Transform3D(Basis(Vector3.UP,_rng.randf()*TAU).scaled(Vector3.ONE*.74),Road.ground(p)))
		town.stream.prepare(k,model,poses)
