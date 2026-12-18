extends RefCounted
## A temporary appointment borrows the real walker and collision body.
## The normal circuit resumes at its interrupted stop. No duplicate models.
const Walker := preload("res://room_3d/pedestrian.gd")
const Routes := preload("res://room_3d/town_routes.gd")
const ARRIVE := .18
const SPEED := 1.84
const ACCEL := 7.4
const TURN := 8.4
const WAIT := .68
const PASS := 1.3
const PROBE := 1.14
const REPATH := 2.0
var walker: Walker
var home := Vector3.ZERO
var target := Vector3.INF
var points := PackedVector3Array()
var cursor := 0
var returning := false
var stalled := 0.0
var bypass := Vector3.ZERO
var side := 1.0
var routes

func _init(body: Walker, atlas, destination: Vector3) -> void:
	walker = body
	routes = atlas
	home = body.npc.position
	start(destination)

func start(destination: Vector3) -> void:
	target = destination
	var here := walker.npc.position
	points.clear()
	cursor = 0
	bypass = Vector3.ZERO
	stalled = 0.0
	var path: PackedVector2Array = routes.route(Routes.flat(here),Routes.flat(target))
	# Keep corners. A straight run of grid samples only needs its end.
	for i in path.size():
		if i>0 and i+1<path.size() and path[i]-path[i-1]==path[i+1]-path[i]:
			continue
		var at := Vector3(path[i].x,0,path[i].y)
		if at.distance_to(target)>ARRIVE and (i>0 or at.distance_to(here)>ARRIVE):
			points.append(at)
	points.append(target)
	if "performing" in walker.model:
		walker.model.performing = false
	walker._offset = Vector3.ZERO

func arrived() -> bool:
	return walker.npc.position.distance_to(target)<ARRIVE

func _passer(direction: Vector3) -> void:
	var npc := walker.npc
	var across := direction.cross(Vector3.UP)
	for sign_x in [side,-side]:
		var slip: Vector3 = across*sign_x*PASS
		if npc.test_move(npc.global_transform,slip):
			continue
		if npc.test_move(npc.global_transform.translated(slip),direction*PROBE):
			continue
		bypass = npc.position+slip
		side = -sign_x
		return

func advance(dt: float, talking: bool, face: Vector3, busy := false) -> void:
	var npc := walker.npc
	if arrived() or talking:
		npc.velocity = Vector3.ZERO
		var to := face-npc.position
		walker.model.rotation.y = lerp_angle(walker.model.rotation.y,atan2(to.x,to.z),1.0-exp(-TURN*dt))
		if "performing" in walker.model:
			walker.model.performing = busy and not talking
		walker.model.pose(dt,0,talking)
		return
	var before := npc.position
	if bypass!=Vector3.ZERO and bypass.distance_to(before)<ARRIVE:
		bypass = Vector3.ZERO
	while cursor<points.size()-1 and before.distance_to(points[cursor])<ARRIVE:
		cursor += 1
	var gap := (bypass if bypass!=Vector3.ZERO else points[cursor])-before
	var desired := gap.limit_length(SPEED*dt)/dt
	npc.velocity = npc.velocity.move_toward(desired,ACCEL*dt)
	npc.move_and_slide()
	var motion := npc.position-before
	var speed := motion.length()/dt
	if speed<Walker.WAIT_SPEED:
		stalled += dt
		if stalled>=REPATH:
			start(target)
		elif stalled>WAIT and bypass==Vector3.ZERO and gap.length()>.48:
			_passer(gap.normalized())
	else:
		stalled = 0
		walker.model.rotation.y = lerp_angle(walker.model.rotation.y,atan2(motion.x,motion.z),1.0-exp(-TURN*dt))
	walker.model.pose(dt,speed,false)
