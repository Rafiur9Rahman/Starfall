extends "res://room_3d/pedestrian.gd"
## Travel uses the market's physical walker. At an activity the resident
## can yield, wait and return to the same spot without losing their turn.
const DistrictResident := preload("res://room_3d/district_resident.gd")
const Routines := preload("res://room_3d/routines.gd")
const Makers := preload("res://room_3d/harbour_artist.gd")
const Gardeners := preload("res://room_3d/grower_keeper.gd")
const Performers := preload("res://room_3d/drummer_astronomer.gd")
const MODELS := {
	"juno": Makers, "kit": Makers, "bram": Gardeners,
	"zella": Performers, "otis": Gardeners, "lyra": Performers
}
const STEP_ASIDE_SPEED := 2.1
const IDLE_LOOK_AHEAD := .96
const FACE_TOLERANCE := .24
const DELAY_BEFORE_RETURN := .45
const MAX_WAIT_FOR_SPOT := 5.0
const QUEUE_MARGIN := .15

var visits: Array
var actor: DistrictResident
var on_duty := true
var _aside := Vector3.ZERO
var _wait := 0.0
var _blocked_time := 0.0

func _init(who: String, stops: Array, town, player_radius: float, variant: int) -> void:
	visits = stops
	var route := []
	for visit: Routines.Stop in stops:
		route.append(visit.position)
	actor = MODELS[who].new()
	super(route,town.STREET,town.STREET_PLAYER,player_radius,actor)
	npc.name = who.capitalize()
	town.add_child(npc)
	actor.build(town.kit,who,variant)
	actor.rotation.y = visits[0].facing
	pause = visits[0].seconds

func step(delta: float, player: CharacterBody3D) -> void:
	if pause > 0.0:
		_visit(delta,player)
		return
	actor.performing = false
	# A person standing on the destination is different from someone
	# passing through the middle of the lane. Leave the occupied spot
	# alone instead of passing it, turning around and walking into them.
	if _wait_for_destination(delta,player):
		return
	var next := index
	super.step(delta,player)
	if index != next:
		# The base walker advances its target on arrival. A turn in the
		# pavement takes no time. Only a visit stops for an activity.
		pause = visits[next].seconds
		if pause>0.0:
			_offset = Vector3.ZERO
			_blocked = 0.0

func _wait_for_destination(delta: float, player: CharacterBody3D) -> bool:
	var destination: Vector3 = path[index]
	if player.velocity.length()>WAIT_SPEED or player.position.distance_to(destination)>clearance:
		return false
	var gap := npc.position.distance_to(player.position)-clearance-QUEUE_MARGIN
	if gap>WALK*LOOK_AHEAD:
		return false
	_offset = Vector3.ZERO
	_blocked = 0.0
	var direction := npc.position.direction_to(destination)
	var before := npc.position
	var pace := minf(WALK,maxf(0.0,gap)/PASS_LEAD*WALK)
	npc.velocity = npc.velocity.move_toward(direction*pace,ACCELERATION*delta)
	npc.move_and_slide()
	actor.rotation.y = lerp_angle(actor.rotation.y,atan2(direction.x,direction.z),1.-exp(-TURN_RESPONSE*delta))
	actor.pose(delta,npc.position.distance_to(before)/delta,false)
	return true

func _visit(delta: float, player: CharacterBody3D) -> void:
	var stop: Routines.Stop = visits[index-1]
	var home := stop.position
	var approach := home-player.position
	_wait = maxf(0.0,_wait-delta)
	var speed := player.velocity.length()
	if speed>WAIT_SPEED:
		var forward := player.velocity/speed
		var distance := approach.dot(forward)
		if distance>0.0 and distance<speed*IDLE_LOOK_AHEAD:
			var crossing := player.position+forward*distance
			if crossing.distance_to(home)<clearance:
				if _aside.is_zero_approx():
					_aside = _sidestep(home,forward,crossing)
				_wait = DELAY_BEFORE_RETURN

	# Keep the selected side while the path is occupied. If a player
	# parks on this stop indefinitely, skip this activity for one loop.
	if not _aside.is_zero_approx() or npc.position.distance_to(home)>ARRIVAL:
		_blocked_time += delta
		if _blocked_time>MAX_WAIT_FOR_SPOT:
			pause = 0.0
		if _aside.is_zero_approx() and approach.length()<clearance:
			_aside = npc.position-home
		if _wait<=0.0 and approach.length()>CLEAR_DISTANCE:
			_aside = Vector3.ZERO
		var goal := home+_aside
		var before := npc.position
		npc.velocity = (goal-before).limit_length(STEP_ASIDE_SPEED*delta)/delta
		npc.move_and_slide()
		var movement := npc.position-before
		var walk_speed := movement.length()/delta
		if walk_speed>WAIT_SPEED:
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(movement.x,movement.z),1.-exp(-TURN_RESPONSE*delta))
		actor.performing = false
		actor.pose(delta,walk_speed,false)
		if pause==0.0:
			_aside = Vector3.ZERO
			_wait = 0.0
			_blocked_time = 0.0
		return

	_blocked_time = 0.0
	npc.velocity = Vector3.ZERO
	actor.rotation.y = lerp_angle(actor.rotation.y,stop.facing,1.-exp(-TURN_RESPONSE*delta))
	var facing := absf(angle_difference(actor.rotation.y,stop.facing)) < FACE_TOLERANCE
	actor.performing = on_duty and facing
	if facing:
		pause = maxf(0.0,pause-delta)
	actor.pose(delta,0.0,false)

func _sidestep(home: Vector3, forward: Vector3, crossing: Vector3) -> Vector3:
	var right := forward.cross(Vector3.UP)
	var offset := (crossing-home).dot(right)
	var side := -1.0 if offset>0 else 1.0
	for direction: float in [side,-side]:
		var shift := right*(offset+direction*clearance)
		if not npc.test_move(npc.global_transform,home+shift-npc.position):
			return shift
	return Vector3.ZERO
