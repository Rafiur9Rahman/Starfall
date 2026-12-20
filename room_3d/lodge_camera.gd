extends RefCounted
## Only the camera and input reference change here. The latch action owns body facing.
## Observe the replicated latch as well as the solo one, so another guest
## opening their own door cannot steer this player's camera.
const Inn := preload("res://room_3d/lodge_set.gd")
enum Zone { AWAY, BEDROOM, HALL, LANDING, STEPS, COMMON }
const DISTANCE := 5.4
const ROOM_TILT := 16.0
const HALL_TILT := 13.0
const UP_TILT := 10.0
const DOWN_TILT := 41.0
const COMMON_TILT := 18.0
const MANUAL_SECONDS := 1.35
const LANDING_INSET := .26
const SILL_CLEARANCE := .54
const STEP_CLEARANCE := .21
const TO_STAIRS := -PI*.5
const ACROSS_HALL := PI*.5
const DOOR_AIM_AHEAD := .55
const DOOR_DEAD_BAND := .18
var returning := false
var _zone := Zone.AWAY
var _open := -1
var _manual := 0.0
var _through_yaw := INF

func take_control() -> void:
	_manual = MANUAL_SECONDS
	_through_yaw = INF

func _area(room, p: Vector3) -> Zone:
	if room.outside or room.in_guild or room.in_tavern or room.shop_id:
		return Zone.AWAY
	if room.lodge.bedroom(p)>=0:
		return Zone.BEDROOM
	if room.lodge.upstairs(p):
		# The collision capsule must be clear of the jamb before a forward
		# stick can safely turn with the view.
		if _zone==Zone.BEDROOM and absf(p.z-Inn.HALL_Z)>Inn.HALL_DEPTH*.5-SILL_CLEARANCE:
			return Zone.BEDROOM
		return Zone.LANDING if p.x>=Inn.STAIR_LEFT+LANDING_INSET else Zone.HALL
	# A replicated correction between floors can have intermediate heights
	# anywhere. Only the actual stairwell should cue a turn at reception.
	# The full strip on the east wall belongs to the stairs. At a landing
	# a smoothed guest can cross the height and Z boundaries on different ticks.
	if p.x>Inn.STAIR_LEFT:
		if p.y>0 or (_zone==Zone.STEPS and p.z<Inn.FOOT+STEP_CLEARANCE):
			return Zone.STEPS
	return Zone.COMMON

func start(room) -> void:
	var orbit = room.orbit
	returning = false
	_zone = Zone.AWAY
	_zone = _area(room,room.actor.position)
	_open = room.open_room
	_manual = 0.0
	_through_yaw = INF
	orbit.pan_time = orbit.PAN_TIME
	orbit.reveal = false
	match _zone:
		Zone.BEDROOM:
			orbit.yaw = door_heading(room.actor.position,room.lodge.house.doors[room.story.room_id])
			orbit.pitch = deg_to_rad(ROOM_TILT)
		Zone.HALL:
			orbit.yaw = TO_STAIRS
			orbit.pitch = deg_to_rad(HALL_TILT)
		Zone.LANDING,Zone.STEPS:
			orbit.yaw = PI
			orbit.pitch = deg_to_rad(DOWN_TILT)
		_:
			orbit.yaw = deg_to_rad(orbit.START_YAW)
			orbit.pitch = deg_to_rad(orbit.START_PITCH)
	orbit.distance = orbit.START_DISTANCE if _zone==Zone.COMMON else DISTANCE
	orbit.desired_distance = orbit.distance

static func door_heading(p: Vector3, door: Vector3) -> float:
	return atan2(p.x-door.x,p.z-door.z)

func walk_yaw(room, current: float) -> float:
	if _open<0 or _open!=room.open_room or not is_finite(_through_yaw):
		return current
	# Forward during the opening means through the door, even if the old
	# view is still side-on. Centre an off-axis approach until the sill.
	var offset: Vector3 = room.actor.position-room.lodge.house.doors[_open]
	var forward := Vector3.FORWARD.rotated(Vector3.UP,_through_yaw)
	if offset.dot(forward)<0 and absf(offset.x)>DOOR_DEAD_BAND:
		var aim := forward*DOOR_AIM_AHEAD-Vector3.RIGHT*offset.x
		return atan2(-aim.x,-aim.z)
	return _through_yaw

func advance(room, delta: float) -> void:
	_manual = maxf(0.0,_manual-delta)
	var p: Vector3 = room.actor.position
	var previous := _zone
	_zone = _area(room,p)
	if _zone==Zone.STEPS and previous==Zone.COMMON:
		returning = true
	elif _zone in [Zone.COMMON,Zone.BEDROOM,Zone.AWAY] or (_zone==Zone.LANDING and previous==Zone.HALL):
		returning = false
	var opened: bool = room.open_room>=0 and room.open_room!=_open
	_open = room.open_room
	if previous!=_zone or _open<0:
		_through_yaw = INF
	if not room.orbit.guide_entries:
		_through_yaw = INF
		return
	if _zone==Zone.AWAY or room.occupied or room.rest_left>0 or room.passage.crossing:
		return
	var orbit = room.orbit
	if opened:
		# Opening a door is an explicit new request. A simultaneous manual
		# look is processed afterwards and always wins.
		_manual = 0.0
		var north_bank: bool = room.lodge.house.doors[_open].z<Inn.HALL_Z
		_through_yaw = PI if north_bank==(_zone==Zone.BEDROOM) else 0.0
		orbit._pan_to(_through_yaw,deg_to_rad(ROOM_TILT))
		return
	# Consume turns even while the user is looking around. Never play a
	# delayed correction when they put the stick back to neutral.
	if _manual>0 or previous==_zone or previous==Zone.AWAY:
		return
	if previous==Zone.BEDROOM and _zone==Zone.HALL:
		orbit._pan_to(TO_STAIRS,deg_to_rad(HALL_TILT))
	elif previous==Zone.HALL and _zone==Zone.LANDING:
		orbit._pan_to(PI,deg_to_rad(DOWN_TILT))
	elif previous==Zone.STEPS and _zone==Zone.COMMON:
		orbit._pan_to(ACROSS_HALL,deg_to_rad(COMMON_TILT))
	elif previous==Zone.COMMON and _zone==Zone.STEPS:
		orbit._pan_to(0.0,deg_to_rad(UP_TILT))
	elif previous==Zone.STEPS and _zone==Zone.LANDING:
		orbit._pan_to(ACROSS_HALL,deg_to_rad(HALL_TILT))
