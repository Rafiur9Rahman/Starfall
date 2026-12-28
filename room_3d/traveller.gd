extends Node3D
## One physical traveller. The room supplies input and a camera only for the
## local player. The host runs the same movement and seats for each visitor.
signal seat_notice(message: String)

const Kit := preload("res://room_3d/kit.gd")
const Furniture := preload("res://room_3d/furniture.gd")
const Model := preload("res://room_3d/oracle_model.gd")
const Looks := preload("res://room_3d/character_look.gd")
const Accessories := preload("res://room_3d/accessories.gd")
const Town := preload("res://room_3d/town.gd")
const Passage := preload("res://room_3d/passage.gd")
const Cavern := preload("res://room_3d/deep_survey.gd")
const SPAWN := Vector3(0,0,2.83)
## Allow for the 0.90 m hood and its small lateral sway. The loose cape
## can trail behind, without making the character too wide for the aisles.
const FOOT_RADIUS := Furniture.FOOT_RADIUS
const INDOOR_PLAYER := 1
const BODY_HEIGHT := 1.53
const WALK_ACCELERATION := 25.0
const WALK_BRAKING := 36.0
# Keep the time to reach full stride and take a corner as sprint speed changes.
const ACCELERATION := WALK_ACCELERATION * Model.RUN_MULTIPLIER
const BRAKING := WALK_BRAKING * Model.RUN_MULTIPLIER
const TURN_RATE := 15.5
const TURN_LEAD_SECONDS := 0.032
const TURN_RESPONSE := 36.0
const MIN_SLIDE_DISTANCE_SQ := 0.000001
const REACH := 1.56
const SIT_TIME := .43
const LIFT := .17
const APPROACH_SPEED := 2.95
const SEAT_CLEARANCE := Furniture.SEAT_CLEARANCE
const BENCH_SIZE := Vector3(2.8,1.16,1.0)
const PERIMETER_LAYER := 2
const FURNITURE_LAYER := 1

# The road companion sets these for the current host step only. The
# player still steers and can stop, sprint, or peel off in any direction.
const ALONGSIDE_DOT := .77
var escort_direction := Vector3.ZERO
var escort_pace := 0.
var town: Town
var kit := Kit.new()
var actor := CharacterBody3D.new()
var ride := preload("res://room_3d/riding.gd").new()
var collider := CollisionShape3D.new()
var body_shape := CapsuleShape3D.new()
var passage := Passage.new()
var portal := preload("res://room_3d/public_door.gd").new()
var model := Model.new()
var training_gear := false:
	set(value):
		if training_gear!=value:
			training_gear = value
			_accessories.clear_back(value)
var training_lock := false
var look: Dictionary
var worn := ""
var _accessories := Accessories.new()
# A newly connected player gets a new body, even if their party slot is reused.
var gather_until_ms: Dictionary = {}
var chairs: Array[Node3D] = []
var nearby: Node3D
var occupied: Node3D
var standing_point: Vector3
var sit_amount := 0.0
var sitting := false
var approach := PackedVector3Array()
var path_index := 0
var outside := false:
	set(value):
		outside = value
		# Outdoors the street sampler owns Y. A physics axis lock would
		# leave the server's capsule on the lodge floor on high ground.
		actor.axis_lock_linear_y = not outside
var in_guild := false
var in_tavern := false
var shop_id := ""
var open_room := -1
var room_swing_left := 0.0
var _door_facing := INF
var rest_left := 0.0
var rest_origin := Vector3.ZERO
var welcomed := false

func _player(slot := 0, appearance: Dictionary = {}) -> void:
	look = appearance.duplicate() if Looks.valid(appearance) else Looks.fallback(slot)
	actor.name = "Oracle"
	add_child(actor)
	actor.position = SPAWN
	actor.collision_mask = FURNITURE_LAYER | PERIMETER_LAYER
	actor.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	actor.axis_lock_linear_y = not outside
	body_shape.height = BODY_HEIGHT
	body_shape.radius = FOOT_RADIUS
	collider.position.y = BODY_HEIGHT*.5
	collider.shape = body_shape
	actor.add_child(collider)
	actor.add_child(model)
	model.landed.connect(_footfall)
	model.build(kit,slot,look)
	_accessories.mount(kit,model,worn)
	model.pose(0.0,0.0,0.0)

func rain_gear() -> void:
	var wet := outside and Cavern.at(actor.position)<0 and not training_gear and not ride.mounted and town.raining and not sitting and sit_amount==0 and not passage.crossing
	if wet==model.umbrella.open:
		return
	model.umbrella.set_open(model,kit,wet,look.dye)
	var tag := actor.get_node_or_null("PlayerTag")
	if tag:
		tag.position.y += Town.UMBRELLA_LABEL_LIFT if wet else -Town.UMBRELLA_LABEL_LIFT

func _footfall(boot: Node3D, speed: float) -> void:
	if town:
		town.sound.footfall(self,boot,speed)

func wear(item: String) -> void:
	if item == worn or item not in Accessories.ITEMS:
		return
	worn = item
	if model.get_parent() == actor:
		_accessories.mount(kit,model,worn)

func apply_look(appearance: Dictionary) -> void:
	if not Looks.valid(appearance) or appearance == look:
		return
	look = appearance.duplicate()
	# Keep the same physics body, capsule and seat ownership across changes.
	model.hide()
	model.queue_free()
	model = Model.new()
	actor.add_child(model)
	model.landed.connect(_footfall)
	model.build(kit,0,look)
	_accessories.mount(kit,model,worn)
	model.pose(0.0,0.0,smoothstep(0.0,1.0,sit_amount))

# Only the guest who opened the door turns with it. The host evaluates
# the same short turn for guests as for solo. A step cancels it at once.
func face_door(door_z: float) -> void:
	_door_facing = 0.0 if door_z>actor.position.z else PI

func match_pace(motion:Vector3,normal:float) -> float:
	if outside and escort_pace>0. and motion.normalized().dot(escort_direction)>ALONGSIDE_DOT:
		return escort_pace
	return normal

func move_body(delta: float, motion: Vector3, run: bool) -> float:
	if ride.mounted:
		var pace := ride.travel(self,delta,motion,run)
		actor.position.y = Town.Layout.street_y(actor.position)
		return pace
	if ride.grace>0.0:
		return 0.0
	if portal.opening:
		motion = portal.guide(self,motion)
	elif passage.opening:
		motion = passage.through_door(self,motion)
	var target := motion * (Model.RUN if run else match_pace(motion,Model.WALK))
	if outside and run and target.length() > Model.WALK:
		var heading := target.normalized()
		var speed := target.length()
		for walker in town.walkers:
			speed = walker.overtake_limit(actor.position,heading,speed)
		target = heading*speed
	var reversing := actor.velocity.dot(target) < 0.0
	var slowing := target.length_squared() < actor.velocity.length_squared()
	var speed_before := actor.velocity.length()
	var sprint := run or (speed_before > Model.WALK and not is_equal_approx(speed_before,Model.WALK))
	var acceleration := ACCELERATION if sprint else WALK_ACCELERATION
	var braking := BRAKING if sprint else WALK_BRAKING
	actor.velocity = actor.velocity.move_toward(target,(braking if slowing or reversing else acceleration)*delta)
	var before := actor.position
	actor.move_and_slide()
	if outside and Cavern.at(before)>=0:
		actor.position.y = Cavern.Y
		actor.velocity.y = 0.
	elif outside:
		Town.Layout.shore(before,actor)
		actor.position.y = Town.Layout.street_y(actor.position)
		actor.velocity.y = 0.
	var moved := actor.position-before
	if not motion.is_zero_approx():
		_door_facing = INF
		if not training_lock:
			_face_travel(delta, moved, target, acceleration)
	elif is_finite(_door_facing):
		if open_room<0 and not passage.opening and not portal.opening:
			_door_facing = INF
		else:
			actor.rotation.y = rotate_toward(actor.rotation.y,_door_facing,TURN_RATE*delta)
			if is_zero_approx(angle_difference(actor.rotation.y,_door_facing)):
				_door_facing = INF
	# Use distance on the floor, never the requested speed, for foot contact.
	return moved.length()/delta

func _face_travel(delta: float, moved: Vector3, target: Vector3, acceleration: float) -> void:
	# A sharp turn traces an arc while velocity catches up to the stick.
	# Lead that arc slightly, but follow the actual slide along a wall.
	# During a reversal keep turning even while braking to zero.
	var yaw := actor.rotation.y
	var turn := angle_difference(yaw, atan2(target.x,target.z))
	if moved.length_squared() > MIN_SLIDE_DISTANCE_SQ and moved.dot(target) > 0.0:
		if actor.get_slide_collision_count():
			turn = angle_difference(yaw, atan2(moved.x,moved.z))
		else:
			var lead := actor.velocity.move_toward(target, acceleration * TURN_LEAD_SECONDS)
			var ahead := angle_difference(yaw, atan2(lead.x,lead.z))
			# On leaving a reversal, don't swivel back toward the old heading.
			if ahead * turn > 0.0 and absf(ahead) < absf(turn):
				turn = ahead
	var eased := turn * (1.0 - exp(-TURN_RESPONSE * delta))
	actor.rotation.y = yaw + clampf(eased, -TURN_RATE * delta, TURN_RATE * delta)

func nearest_chair() -> Node3D:
	var best: Node3D
	var reach := REACH
	for chair in (town.benches if outside else chairs):
		if chair.get_meta(&"reserved",false):
			continue
		if outside and chair.to_local(actor.position).z < Town.BENCH_APPROACH_Z:
			continue
		var d := actor.position.distance_to(chair.global_position)
		if d < reach:
			reach = d
			best = chair
	return best

func _seat_size() -> Vector3:
	if outside:
		return Town.BENCH
	if occupied.has_meta(&"lodge_chair"):
		return Furniture.READING_SIZE
	if occupied == chairs.back():
		return BENCH_SIZE
	return Furniture.READING_SIZE if occupied in [chairs[0],chairs[1]] else Furniture.LOUNGE_SIZE

func street_checkpoint(point: Vector3) -> Vector3:
	const STALL_CLEARANCE := 1.34
	const AISLE := 1.76
	if passage.crossing:
		point = passage.landing(point.x,true)
	# A horse is stored in its whistle across a restart. The owner returns
	# on foot, just outside the pen if they logged off in a stall.
	for i in town.stable.STALLS:
		if point.distance_to(town.stable.tie(i))<STALL_CLEARANCE:
			return town.stable.tie(i)+Vector3.FORWARD*AISLE
	return point

func restore_street(point: Vector3, party_slot := -1) -> bool:
	var p := Vector2(point.x,point.z)
	var rural := Town.Layout.Region.outer(p)
	if not outside or not point.is_finite() or not Town.Layout.can_stand(p,FOOT_RADIUS):
		return false
	# Travellers log back in unarmed. Put them on the waymarked verge
	# if their last saved position is now inside a defended clearing.
	const Sites := preload("res://room_3d/wild_sites.gd")
	var site := Sites.zone(point)
	if Sites.within(site,point):
		var trail:Vector2 = Sites.landing(site,party_slot) if party_slot>=0 else Sites.ENTRY[site]
		point = Town.Layout.Region.ground(trail)
	var north := town.meadow._bank(town.layout.north_bank,point.x)
	var south := town.meadow._bank(town.layout.south_bank,point.x)
	if not rural and point.z>north and point.z<south:
		var deck := false
		for x in Town.Layout.BRIDGE_X:
			if absf(point.x-x)<Town.Layout.BRIDGE_WIDTH*.5-FOOT_RADIUS:
				deck = true
		if not deck:
			return false
	point.y = Town.Layout.street_y(point)
	if not _free(point):
		var landing := _new_plot(point,party_slot)
		point = landing if landing.is_finite() else town.valley.yard.recover_checkpoint(self,point)
		if not point.is_finite():
			return false
	actor.position = point
	actor.velocity = Vector3.ZERO
	actor.reset_physics_interpolation()
	return true

# A street saved before the public room or watch was built may pass
# through a new wall. Only colliders with an explicit nearby landing
# qualify. Do not turn arbitrary bad coordinates into valid positions.
const RESUME_GAP := 1.22
const STREET_SPOTS := [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2(-1,1),Vector2(1,1)]

func _new_plot(point:Vector3,slot:int) -> Vector3:
	var query := _feet_at(point)
	for hit in get_world_3d().direct_space_state.intersect_shape(query):
		var wall:Node3D = hit.collider
		if not wall or not wall.has_meta(&"resume_at"):
			continue
		# Count only clear places across the step and out towards the
		# street. A guard at the edge must not push two guests onto one spot.
		var mat:Transform2D = wall.get_meta(&"resume_at")
		var skip := maxi(slot,0)
		for offset:Vector2 in STREET_SPOTS:
			var candidate := mat*(offset*RESUME_GAP)
			var ground := Town.Layout.base(candidate)
			if Town.Layout.can_stand(candidate,FOOT_RADIUS) and _free(ground):
				if skip==0:
					return ground
				skip -= 1
	return Vector3.INF

func _feet_at(point:Vector3) -> PhysicsShapeQueryParameters3D:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body_shape
	query.transform.origin = point+Vector3.UP*BODY_HEIGHT*.5
	query.collision_mask = actor.collision_mask
	query.exclude = [actor.get_rid()]
	return query

func _free(point: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_shape(_feet_at(point),1).is_empty()

func _seat_floor(local:Vector3) -> Vector3:
	# A level bench can be on a hill. Start and finish the animation on
	# the same ground the next movement tick will use.
	var at := occupied.to_global(local)
	if outside:
		at.y = Town.Layout.street_y(at)
	return at

func _seat_exits() -> Array[Vector3]:
	# The reading chairs face a desk. Check the actual floor at the
	# front and either arm rather than assuming the front is clear.
	var steps: Array = occupied.get_meta(&"cottage_exits") if occupied.has_meta(&"cottage_exits") else Furniture.seat_steps(_seat_size(),true)
	var exits: Array[Vector3] = []
	for local: Vector3 in steps:
		var spot := _seat_floor(local)
		if outside and not Town.Layout.can_stand(Vector2(spot.x,spot.z),FOOT_RADIUS):
			continue
		if _free(spot):
			exits.append(spot)
	return exits

func _clear_step(start: Vector3, finish: Vector3) -> bool:
	return start.is_equal_approx(finish) or not actor.test_move(Transform3D(actor.global_basis,start),finish-start)

# A furnished room may have no path around the chair back. Sweep the
# actual capsule along each candidate instead of crossing a blocked arm.
func _approach_chair(exits: Array[Vector3]) -> bool:
	var origin := actor.position
	var local := occupied.to_local(origin)
	var depth := _seat_size().z*.5+FOOT_RADIUS+SEAT_CLEARANCE
	var best := INF
	for end in exits:
		var length := origin.distance_to(end)
		if length>=best:
			continue
		if _clear_step(origin,end):
			approach = PackedVector3Array([origin,end])
			best = length
			continue
		var goal := occupied.to_local(end)
		if is_zero_approx(goal.x):
			continue
		var corner := _seat_floor(Vector3(goal.x,0,-depth if local.z<0 else depth))
		length = origin.distance_to(corner)+corner.distance_to(end)
		if length<best and _free(corner) and _clear_step(origin,corner) and _clear_step(corner,end):
			approach = PackedVector3Array([origin,corner,end])
			best = length
	return is_finite(best)

func _plan_approach() -> void:
	var exits := _seat_exits()
	if exits.is_empty():
		occupied = null
		sitting = false
		seat_notice.emit("There’s no room to sit down here.")
		return
	approach = PackedVector3Array([actor.position])
	path_index = 0
	if occupied.has_meta(&"cottage_seat") or occupied.has_meta(&"public_seat"):
		if not _approach_chair(exits):
			occupied = null
			sitting = false
			seat_notice.emit("Step around to the open side of the chair.")
		return
	var entry := exits[0]
	for pos in exits:
		if pos.distance_squared_to(actor.position)<entry.distance_squared_to(actor.position):
			entry = pos
	var local := occupied.to_local(actor.position)
	var goal := occupied.to_local(entry)
	var extent := _seat_size()*.5
	var margin := FOOT_RADIUS+SEAT_CLEARANCE
	# Round the corner of a tall back on the way in. Leaving never
	# retraces these waypoints.
	if local.z < 0 and absf(goal.x) > extent.x:
		var corner := _seat_floor(Vector3(goal.x,0,-extent.z-margin))
		if _free(corner) and absf(local.x)<extent.x+FOOT_RADIUS:
			approach.append(corner)
	elif local.z > extent.z and absf(goal.x)>extent.x:
		var corner := _seat_floor(Vector3(goal.x,0,extent.z+margin))
		if _free(corner):
			approach.append(corner)
	approach.append(entry)

func _stand() -> void:
	var exits := _seat_exits()
	if exits.is_empty():
		seat_notice.emit("The way out is blocked.")
		return
	standing_point = exits[0]
	# A seat may be nearly a kilometre from the world origin. Rounding
	# can make its two arms appear unequal. Reuse the actual arrival
	# point if it is still clear. A server may now be on that side.
	if occupied.has_meta(&"public_seat") and not approach.is_empty():
		for point in exits:
			if point.is_equal_approx(approach[-1]):
				standing_point = point
				break
	elif exits.size()>1 and is_equal_approx(exits[0].distance_to(actor.position),exits[1].distance_to(actor.position)):
		if exits[1].distance_to(approach[-1])<exits[0].distance_to(approach[-1]):
			standing_point = exits[1]
	sitting = false

func _seat_step(delta: float) -> float:
	if sitting and path_index < approach.size()-1:
		var dest := approach[path_index+1]
		var to := dest-actor.position
		var movement := minf(to.length(),delta*APPROACH_SPEED)
		actor.position = actor.position.move_toward(dest,movement)
		actor.rotation.y = rotate_toward(actor.rotation.y,atan2(to.x,to.z),TURN_RATE*delta)
		if actor.position.is_equal_approx(dest):
			path_index += 1
		return movement/delta
	sit_amount = move_toward(sit_amount,1.0 if sitting else 0.0,delta/SIT_TIME)
	var t := smoothstep(0,1,sit_amount)
	var floor_point := approach[-1] if sitting else standing_point
	actor.position = floor_point.lerp(occupied.global_position,t)
	model.position.y = sin(t*PI)*LIFT if not Settings.reduced_motion else 0.0
	var heading := occupied.global_rotation.y
	if not sitting:
		var away := floor_point-occupied.global_position
		heading = lerp_angle(atan2(away.x,away.z),heading,t)
	actor.rotation.y = rotate_toward(actor.rotation.y,heading,TURN_RATE*delta)
	if not sitting and sit_amount == 0.0:
		occupied = null
		nearby = nearest_chair()
	return 0.0
