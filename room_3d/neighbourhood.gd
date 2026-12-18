extends RefCounted
## One survey feeds the model transforms, pedestrian access, planting, map,
## sound and the baked paving. Positions in this file are metres on X,Z.
const HOME_SIZE := Vector3(8.1,6.3,6.4)
const WALK_RADIUS := 1.08 # two people with outdoor capsules can pass
const SHOP_RADIUS := 1.55
# A continuous apron across the florist and tailor. The smith and the
# workshop get their own pavement, flush with both corners of the facade.
const PROMENADES := [
	[Vector2(78.2,4.92),Vector2(97.85,5.92),1.91],
	[Vector2(101.8,-11.09),Vector2(108.5,-11.09),1.61],
	[Vector2(82.35,-16.15),Vector2(95.72,-16.15),1.71]
]
const REACH := 14.0
const TEST_STEP := .8
const OVERLAP := .35
const CURVE_SAMPLES := 8
const MAX_BOW := .71
const LONG_YARDS := [Vector2(-102,59), Vector2(-92,57), Vector2(-100,-22),
	Vector2(-92,-30), Vector2(-99,-44), Vector2(-65,110), Vector2(-55,110),
	Vector2(-123,57), Vector2(-123,67)]
# Facing south, north, east and west. Three houses share the roofline
# on each side of the north ridge, south of it and along the east edge.
const ROWS := {
	0.0:[
		Vector2(-100,-22),Vector2(-74,-31),Vector2(-54,-45),Vector2(-44,-45),
		Vector2(-34,-45),Vector2(-51,-12),Vector2(-83,0),Vector2(-73,0),Vector2(-15,-27),Vector2(-5,-27),Vector2(5,-27),
		Vector2(24,-26),Vector2(53,-15),Vector2(63,-15),Vector2(71,-47),Vector2(102,-43),
		Vector2(124,-58),Vector2(134,-58),Vector2(144,-58),Vector2(-102,59),
		Vector2(-83,65),Vector2(-25,59),Vector2(-15,59),Vector2(-5,59),
		Vector2(5,59),Vector2(-69,93),Vector2(-57,92),Vector2(41,91),Vector2(51,91)
	],
	PI:[
		Vector2(-99,-44),Vector2(-57.5,-58),Vector2(-47.5,-58),Vector2(-37.5,-58),Vector2(-54,-21),
		Vector2(40,-28),Vector2(52,-52),Vector2(68,-26),Vector2(102,-25),Vector2(122,1),
		Vector2(57,19),Vector2(-92,57),Vector2(-109,86),Vector2(-87,87),
		Vector2(-65,110),Vector2(-55,110),Vector2(34,110),Vector2(44,110),Vector2(54,110),
		Vector2(64,110)
	],
	PI*.5:[
		Vector2(-92,-30),Vector2(-74,-41),Vector2(-48,71),Vector2(52,-43),Vector2(69,-56),
		Vector2(-123,57),Vector2(-123,67),Vector2(-49,80),Vector2(-85,111),Vector2(21,86)
	],
	-PI*.5:[
		Vector2(-103,-33),Vector2(22,-41),Vector2(108,-62),Vector2(128,-37),Vector2(-33,100)
	]
}

# Outlying shop pavement beyond the continuous central concourse.
const APRONS := {
	Vector2(82,6):Vector2.UP, Vector2(94,7):Vector2.UP, Vector2(105,-12):Vector2.DOWN,
	Vector2(89,-17):Vector2.DOWN, Vector2(61,91):Vector2.UP
}
var cottages: Array[Dictionary] = []
var paths: Array[PackedVector2Array] = []
var aprons: Array[PackedVector2Array] = []

func survey(plan) -> void:
	for yaw: float in ROWS:
		var normal := Vector2(sin(yaw),cos(yaw)).round()
		for centre: Vector2 in ROWS[yaw]:
			var front := centre+normal*HOME_SIZE.z*.5
			var length := _reach(plan,front,normal)
			var garden := centre in LONG_YARDS
			var bend := minf(MAX_BOW,maxf(0,length-3)*.156)
			if (floori(centre.x/10.0)+floori(centre.y/10.0))%2==0:
				bend *= -1
			var trail := PackedVector2Array()
			for i in CURVE_SAMPLES+1:
				var distance := length*i/CURVE_SAMPLES
				# Leave the two posts of the gated gardens on a straight line.
				var t := smoothstep(2.75 if garden else 0.0,length,distance) if length>2.75 or not garden else 0.0
				trail.append(front+distance*normal+normal.orthogonal()*bend*sin(PI*t))
			cottages.append({centre=centre,normal=normal,yaw=yaw,garden=garden,trail=trail,length=length})
			paths.append(trail)
	for start: Vector2 in APRONS:
		var facing: Vector2 = APRONS[start]
		aprons.append(PackedVector2Array([start,start+facing*maxf(3.0,_reach(plan,start,facing))]))

func _reach(plan, front: Vector2, normal: Vector2) -> float:
	# Stop just inside the street. No dependence on the draw distance or
	# on a texture readback, so this works before the road mask is baked.
	var distance := TEST_STEP
	while distance<REACH:
		var point := front+normal*distance
		if plan.CENTRE.has_point(point):
			return distance
		for at: Vector2 in plan.PLAZAS:
			if point.distance_to(at)<=plan.PLAZAS[at]-OVERLAP:
				return distance
		for route: PackedVector2Array in plan.roads:
			for i in range(1,route.size()):
				var kerb := Geometry2D.get_closest_point_to_segment(point,route[i-1],route[i])
				if point.distance_to(kerb)<=plan.ROAD_WIDTH*.5-OVERLAP:
					return distance
		distance += TEST_STEP
	return REACH

static func farm(point: Vector2) -> bool:
	return point.x < -85 and point.y < -9
