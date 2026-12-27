extends RefCounted
## One piecewise-linear walk, expressed in metres and world seconds.
## Both doorways share a crossing time. A cancellation reverses the
## travelled part of the path, including when Willa is still outside.
const Clock := preload("res://room_3d/world_time.gd")
const ID := "quay"
const NAME := "Quay Stores"
const PIN := "Quay Stores  ·  Trade"
const ADDRESS := Vector3(13,0,136)
const SHED := Vector3(2,0,136)
const DOOR := ADDRESS+Vector3.BACK*3.2
const LOFT := SHED+Vector3.BACK*3.2
const ORIGIN := Vector3(-528,0,0)
const SIZE := Vector2(12,10)
const EXIT := Vector3.BACK*SIZE.y*.5
const ENTRY := EXIT+Vector3.FORWARD*2.24
const DESK := Vector3(0,0,-.73)
const SHELF := Vector3(3.24,0,-.90)
const RACK := Vector3(-3.24,0,-.90)
const POINTS := {"street":EXIT,"register":DESK,"dry":RACK,"browse":SHELF}
const SIDEWALK := 144.75
const SIDE := .41
const MAT := DOOR+Vector3.RIGHT*SIDE
const LANDING := EXIT+Vector3.RIGHT*SIDE
const BROWSE := Vector3(1.87,0,.74)
const SPACE := 1.10
const BROWSE_STEPS := [0.,SPACE,-SPACE,SPACE*2.,-SPACE*2.]
const LANE := SPACE
const LANE_CLEARANCE := 1.0 # Keep right on small changes around the centre.
const AISLE := ENTRY+Vector3.RIGHT
const AISLE_TURN := 2.50 # Metres along SHOP, level with the entry mat.
const FAR_TURN := 3.12 # Clear the mat before crossing from the opposite leaf.
const SHED_SILL := 1.48
const STREET := [LOFT+Vector3.FORWARD*SHED_SILL,Vector3(LOFT.x,0,SIDEWALK-1.35),
	Vector3(LOFT.x+1.35,0,SIDEWALK),Vector3(MAT.x-1.34,0,SIDEWALK),
	Vector3(MAT.x,0,SIDEWALK-1.34),MAT]
const SHOP := [LANDING,LANDING+Vector3.FORWARD*1.27,Vector3(BROWSE.x,0,1.32),BROWSE]
const FAIR_PACE := 1.78
const RAIN_PACE := 1.40
const SWING := 2.28
const SILL := 1.14
const FADE_START := .66
const DUE := "due"
const WALK := "walk"
const WAIT := "wait"
const BACK := "back"
const STAGES := [DUE,WALK,WAIT,BACK]

static func length(path: Array) -> float:
	var metres := 0.
	for i in range(1,path.size()):
		metres += path[i-1].distance_to(path[i])
	return metres

static var outside_metres := length(STREET)
static var distance := outside_metres+length(SHOP)

static func duration(wet: bool) -> int:
	return ceili(distance*Clock.SPEED/(RAIN_PACE if wet else FAIR_PACE))

static func arrival(order: Dictionary) -> int:
	return order.depart+duration(order.wet)

static func returned(order: Dictionary) -> int:
	return order.back+mini(order.back-order.depart,duration(order.wet))

static func metres(order: Dictionary, now: float) -> float:
	var t := duration(order.wet)
	var travelled: float = now-order.depart
	if order.stage==BACK and now>=order.back:
		travelled = minf(order.back-order.depart,t)-(now-order.back)
	return distance*clampf(travelled/t,0.,1.)

static func point(m: float) -> Vector3:
	var interior := m>=outside_metres
	var path := SHOP if interior else STREET
	var along := m-outside_metres if interior else m
	var origin := ORIGIN if interior else Vector3.ZERO
	for i in range(1,path.size()):
		var segment: float = path[i].distance_to(path[i-1])
		if along<=segment:
			return origin+path[i-1].move_toward(path[i],along)
		along -= segment
	return origin+path.back()

# Both public doors have a real entry recess. Keep walking into the
# recess on the observer's side as the other room takes over. Project
# just the last metre and a half, never a second actor or a second clock.
static func seen(m: float, inside: bool) -> Vector3:
	if inside and m<outside_metres:
		return ORIGIN+LANDING+Vector3.BACK*(outside_metres-m)
	if not inside and m>outside_metres:
		return MAT+Vector3.FORWARD*(m-outside_metres)
	return point(m)

static func depth(m: float, inside: bool) -> float:
	return outside_metres-m if inside else maxf(SHED_SILL-m,m-outside_metres)

# Lateral room at the sill, along the aisle and by the shelf.
# These small presentation offsets never change the host clock or sale.
static func _step(clear: Vector3, steps: Array, people: PackedVector3Array) -> float:
	var best := -1.
	var chosen := 0.
	for dx: float in steps:
		var at := clear+Vector3.RIGHT*dx
		var space := SPACE*SPACE
		for p in people:
			space = minf(space,p.distance_squared_to(at))
		if space>best:
			chosen = dx
			best = space
			if best>=SPACE*SPACE:
				break
	return chosen

# Prefer the right leaf when it is free. Score the whole length of
# the aisle, so someone standing between samples still gets space.
static func _lane(people: PackedVector3Array) -> float:
	var best := -1.
	var lane := LANE
	for x: float in [LANE,-LANE]:
		var space := LANE_CLEARANCE*LANE_CLEARANCE
		for p in people:
			var q := Vector3(x,0,clampf(p.z,ENTRY.z,EXIT.z+SILL))
			space = minf(space,p.distance_squared_to(q))
		if space>best:
			lane = x
			best = space
			if best>=LANE_CLEARANCE*LANE_CLEARANCE:
				break
	return lane

static func room_to_pass(m: float, people: PackedVector3Array) -> float:
	var inward := m-outside_metres
	var lane := _lane(people)
	if inward<=0:
		return (lane-SIDE)*(1.-smoothstep(SILL,SWING,-inward))
	# Keep the original metres and crossing time of a saved visit.
	var x := point(m).x-ORIGIN.x
	var turn := FAR_TURN if lane<0 else AISLE_TURN
	if inward<turn:
		return lane-x
	var shelf := BROWSE.x+_step(BROWSE,BROWSE_STEPS,people)
	return lerpf(lane,shelf,smoothstep(turn,distance-outside_metres,inward))-x

static func facing(m: float, back: bool) -> float:
	var other := m+.05 if m<distance-.05 else m-.05
	if (m>=outside_metres)!=(other>=outside_metres):
		other = m-.05
	var v := point(other)-point(m)
	if (other<m)!=back:
		v = -v
	return atan2(v.x,v.z)

static func swing(m: float) -> float:
	return 1.-smoothstep(SILL,SWING,absf(outside_metres-m))
