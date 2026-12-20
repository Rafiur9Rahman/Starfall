extends RefCounted
## One market resident. The body owns translation, the model owns the pose.
## A route is a loop of straight pavement segments in town coordinates.
const Resident := preload("res://room_3d/resident.gd")
const PlayerModel := preload("res://room_3d/oracle_model.gd")
const RADIUS := 0.45
const HEIGHT := 1.6
const WALK := 1.33
const ACCELERATION := 10.5
const TURN_RESPONSE := 9.0
const STOP_SECONDS := 1.55
const ARRIVAL := 0.045
const LOOK_AHEAD := 1.38
const PERSONAL_SPACE := 0.24
const PASS_LEAD := 0.245
const OVERTAKE_ALIGNMENT := .95
const YIELD_LEAD := .13
const YIELD_ACCELERATION := 19.0
const PASS_MARGIN := .06
const RETURN_LEAD := 1.12
const CLEAR_DISTANCE := 1.55
const CROSSING_DOT := 0.56
const WAIT_SPEED := 0.08
const BLOCKED_SECONDS := 0.32

var npc := CharacterBody3D.new()
var model: Resident
var path: Array
var index := 1
var pause := 0.0
var clearance: float
var _offset := Vector3.ZERO
var _blocked := 0.0

func _init(route: Array, street_layer: int, player_layer: int, player_radius: float, puppet: Resident = null) -> void:
	model = puppet if puppet else Resident.new()
	path = route
	clearance = player_radius + RADIUS + PERSONAL_SPACE
	npc.position = path[0]
	npc.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	npc.axis_lock_linear_y = true
	npc.collision_layer = street_layer
	npc.collision_mask = street_layer | player_layer
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = HEIGHT * 0.5
	npc.add_child(shape)
	npc.add_child(model)

func overtake_limit(from: Vector3, heading: Vector3, speed: float) -> float:
	# If a walker is already making room in our lane, leave just enough
	# time for the last part of the sidestep instead of sliding off them.
	if _offset.is_zero_approx():
		return speed
	var ahead := npc.position-from
	var distance := ahead.dot(heading)
	var origin: Vector3 = path[index-1]
	if distance <= 0.0 or heading.dot(origin.direction_to(path[index])) < OVERTAKE_ALIGNMENT:
		return speed
	var missing := clearance-PERSONAL_SPACE+PASS_MARGIN-ahead.slide(heading).length()
	if missing <= 0.0:
		return speed
	return minf(speed,maxf(PlayerModel.WALK,distance*WALK/missing))

func step(delta: float, player: CharacterBody3D) -> void:
	var dest: Vector3 = path[index]
	var origin: Vector3 = path[index-1]
	var forward := origin.direction_to(dest)
	# A detour on a corner may leave us just behind the new segment.
	# Extend its line back so a sidestep doesn't cut across the corner.
	var remaining := maxf(0.0,(dest-npc.position).dot(forward))
	var lane := dest - forward * remaining
	pause = maxf(0.0,pause-delta)
	var pace := WALK if pause == 0.0 else 0.0
	var ahead := player.position - npc.position
	# Look through the sprint ramp when approached directly from behind.
	# The walker turns into the sidestep sooner but never exceeds WALK.
	var approach := player.velocity
	var overtaking := (ahead.dot(forward)<0.0 and approach.length()>PlayerModel.WALK+WAIT_SPEED
			and approach.normalized().dot(forward)>OVERTAKE_ALIGNMENT)
	if overtaking:
		approach = approach.normalized()*PlayerModel.RUN
	var relative := forward * pace - approach
	var closing := ahead.dot(relative)
	if not _offset.is_zero_approx():
		# Hold the same side until the two have passed, even when the player
		# slows down. Selecting a side on every tick causes a left-right dance.
		if (closing <= 0.0 and ahead.length() > CLEAR_DISTANCE) or _blocked > BLOCKED_SECONDS:
			_offset = Vector3.ZERO
			_blocked = 0.0
	elif closing > 0.0:
		var t := closing / relative.length_squared()
		var gap := ahead - relative * t
		if t < LOOK_AHEAD and gap.length() < clearance:
			var crossing := absf(player.velocity.normalized().dot(forward)) < CROSSING_DOT
			if crossing and player.velocity.length() > WAIT_SPEED:
				# Wait before the crossing. If already in it, keep clearing it.
				if ahead.dot(forward) > clearance:
					pace = 0.0
			else:
				_offset = _passing_lane(lane,forward,player.position+approach*t,remaining)
				if _offset.is_zero_approx():
					pace = 0.0

	var detour := not _offset.is_zero_approx()
	var urgent := detour and overtaking
	var pass_lead := YIELD_LEAD if urgent else PASS_LEAD
	var lead := pass_lead if detour else RETURN_LEAD
	var target := lane + _offset + forward * minf(remaining,lead)
	if pace == 0.0:
		target = lane + _offset if detour else npc.position
	target.y = npc.position.y
	var goal := ((target - npc.position) * (WALK / pass_lead)).limit_length(WALK)
	npc.velocity = npc.velocity.move_toward(goal,(YIELD_ACCELERATION if urgent else ACCELERATION) * delta)
	var before := npc.position
	npc.move_and_slide()
	var motion := npc.position - before
	var speed := motion.length()/delta
	_blocked = _blocked+delta if detour and pace > 0.0 and speed < WAIT_SPEED else 0.0
	if speed > WAIT_SPEED:
		model.rotation.y = lerp_angle(model.rotation.y,atan2(motion.x,motion.z),1.0-exp(-TURN_RESPONSE*delta))
	model.pose(delta,speed,false)
	dest.y = npc.position.y
	if pause == 0.0 and npc.position.distance_to(dest + _offset) < ARRIVAL:
		index = (index+1)%path.size()
		pause = STOP_SECONDS
		npc.velocity = Vector3.ZERO
		# Keep the lateral clearance at a U-turn until we pass the player.
		if not dest.direction_to(path[index]).is_equal_approx(-forward):
			_offset = Vector3.ZERO

func _passing_lane(lane: Vector3, forward: Vector3, encounter: Vector3, remaining: float) -> Vector3:
	# Try the nearer clear side first. Sweep the same capsule as the
	# actual move so a wall, bench or another walker can veto a detour.
	var across := forward.cross(Vector3.UP)
	var lateral := (encounter - lane).dot(across)
	var direction := -1.0 if lateral > 0.0 else 1.0
	var distance := minf(remaining,maxf(PASS_LEAD,(encounter-lane).dot(forward)+CLEAR_DISTANCE))
	for side: float in [direction,-direction]:
		var shift := across * (lateral + side * clearance)
		var motion := lane + shift - npc.position
		motion.y = 0.
		if npc.test_move(npc.global_transform,motion):
			continue
		# Room for the sidestep alone can lead straight into a lamp or tree.
		var beside := npc.global_transform.translated(motion)
		if not npc.test_move(beside,forward*distance):
			return shift
	return Vector3.ZERO
