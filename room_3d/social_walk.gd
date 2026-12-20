extends RefCounted
## A temporary appointment borrows the real walker and collision body.
## The normal circuit resumes at its interrupted stop. No duplicate models.
const Walker := preload("res://room_3d/pedestrian.gd")
const Routes := preload("res://room_3d/town_routes.gd")
const Clock := preload("res://room_3d/route_clock.gd")
const Day := preload("res://room_3d/world_time.gd")
const WAKE := 55.0
const SLEEP := 72.0
const SAMPLE_SECONDS := .18
var clock: Clock
var clock_cursors := PackedInt32Array()
var progress_at := Vector3.INF
const MIN_PROGRESS := .13
var next_sample := 0.0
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
	home = _level(body.npc.position)
	start(destination)

# Route distances, steering and avoidance are planar. The body and its
# collider stay at the actual street height throughout move_and_slide.
static func _level(p: Vector3) -> Vector3:
	return Vector3(p.x,0.,p.z)

func start(destination: Vector3) -> void:
	clock = null
	progress_at = Vector3.INF
	target = _level(destination)
	var here := _level(walker.npc.position)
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

# Use a distance clock between observations. Only the host makes this
# decision. A friend in a different district can keep the walker active.
# Visible but distant walkers sample the same clock for presentation.
func from_clock(town, dt: float) -> bool:
	var room = town.get_parent()
	if not town.party_active and not room._solo_running:
		return false
	var npc := walker.npc
	var wake: bool = town.bakery._street_busy(npc.position,WAKE if clock else SLEEP)
	if wake and not clock:
		return false
	var now: float = room.world_time.elapsed_seconds()
	if not clock or now+Day.SPEED<next_sample:
		var lane := PackedVector3Array([_level(npc.position)])
		clock_cursors = PackedInt32Array([cursor])
		var metres := 0.0
		for i in range(cursor,points.size()):
			var step := lane[-1].distance_to(points[i])
			if step>Clock.MIN_STEP:
				metres += step
				lane.append(points[i])
				clock_cursors.append(i)
		clock = Clock.new()
		if not clock.begin("town",lane,now,metres*Day.SPEED/SPEED):
			clock = null
			return false
		next_sample = now
	# Empty streets only check progress at a few points per second.
	if not wake and now<next_sample:
		return true
	var before := _level(npc.position)
	npc.position = clock.position(now)
	var motion := _level(npc.position)-before
	var observer: bool = town.visible and town.player.position.distance_to(npc.position)<town.stream.FAR_METRES[town.stream.distance]
	next_sample = now if observer else now+SAMPLE_SECONDS*Day.SPEED
	if motion.length_squared()>.000001:
		var heading := motion.normalized()
		npc.velocity = heading*SPEED
		walker.model.rotation.y = atan2(heading.x,heading.z)
		if observer:
			walker.model.pose(dt,SPEED,false)
	if wake:
		# Begin the new physical segment at the predicted point, without
		# backtracking to the original start or walking two steps this frame.
		cursor = clock_cursors[clock.next_index(now)]
		clock = null
		progress_at = Vector3.INF
		bypass = Vector3.ZERO
		stalled = 0.0
	return true

func arrived() -> bool:
	return _level(walker.npc.position).distance_to(target)<ARRIVE

func _passer(direction: Vector3) -> void:
	var npc := walker.npc
	var across := direction.cross(Vector3.UP)
	for sign_x in [side,-side]:
		var slip: Vector3 = across*sign_x*PASS
		if npc.test_move(npc.global_transform,slip):
			continue
		if npc.test_move(npc.global_transform.translated(slip),direction*PROBE):
			continue
		bypass = _level(npc.position)+slip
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
	var before := _level(npc.position)
	if bypass!=Vector3.ZERO and bypass.distance_to(before)<ARRIVE:
		bypass = Vector3.ZERO
	while cursor<points.size()-1 and before.distance_to(points[cursor])<ARRIVE:
		cursor += 1
	var gap := (bypass if bypass!=Vector3.ZERO else points[cursor])-before
	var desired := gap.limit_length(SPEED*dt)/dt
	npc.velocity = npc.velocity.move_toward(desired,ACCEL*dt)
	npc.move_and_slide()
	var motion := _level(npc.position)-before
	var speed := motion.length()/dt
	# Two bodies pressing for the same turning point may vibrate with
	# a high instantaneous speed despite making no forward progress.
	if before.distance_to(progress_at)>MIN_PROGRESS:
		stalled = 0
		progress_at = before
	else:
		stalled += dt
		if stalled>=REPATH:
			start(target)
		elif stalled>WAIT and bypass==Vector3.ZERO and gap.length()>ARRIVE:
			_passer(gap.normalized())
	if speed>Walker.WAIT_SPEED:
		walker.model.rotation.y = lerp_angle(walker.model.rotation.y,atan2(motion.x,motion.z),1.0-exp(-TURN*dt))
	walker.model.pose(dt,speed,false)
