extends RefCounted
## Only a saved bond lets a character mount, call or dismiss a horse.
const Layout := preload("res://room_3d/town_layout.gd")
const Horse := preload("res://room_3d/trail_horse.gd")
const MOUNTED := "@mounted"
const NONE := -1
const RADIUS := 1.22
const HEIGHT := 2.56
const TAG_LIFT := .68
const CAMERA_LIFT := .595
const REACH := 1.934
const STEP_TIME := .395
const ARC := .216
const ACCEL := 23.5
const BRAKE := 38.8
const TURN_RATE := 6.7
const POST_GAP := 1.13
const ENTRANCE_GAP := 3.28
const JUST_OUT := 1.51
const TROT := Horse.TROT
const GALLOP := Horse.GALLOP
var index := NONE
var mounted := false
var tied := Vector3.ZERO
var yaw := 0.0
var grace := 0.0
var offset := Vector3.ZERO
var blend := 0.0
var rig: Horse
var trail := preload("res://room_3d/horse_follow.gd").new()
var destination := Vector3.ZERO
var heading := 0.
const REINS_RATE := 19.
var _side := 1.0
var _transition := false

static func nearby(body) -> int:
	if not body.outside or body.occupied or body.passage.crossing or body.portal.opening:
		return NONE
	var stable = body.town.stable
	var selected := NONE
	var reach := REACH
	for i in stable.posts.size():
		if i>=stable.STALLS and not stable.borrowers[i]:
			continue
		if stable.borrowers[i] and stable.borrowers[i].ride.mounted:
			continue
		var at: Vector3 = stable.posts[i].position
		var dist: float = body.actor.position.distance_to(at)
		if dist<reach:
			reach = dist
			selected = i
	# A following horse settles just inside REACH. At a regional
	# handle the latch takes A, even if a friend left their horse
	# behind us. The whistle still works away from the door.
	if selected!=NONE and body.town.Shops.Branch.entrance(body.actor.position):
		return NONE
	return selected

static func horse_at(i: int) -> String:
	return Horse.NAMES[i%Horse.NAMES.size()]

func mount_name() -> String:
	return horse_at(index) if index!=NONE else ""

func prompt(body, pad: bool) -> String:
	if mounted:
		return "Dismount %s    ·    %s   Gallop"%[mount_name(),"B" if pad else "Shift"]
	var i := nearby(body)
	if i==NONE:
		return ""
	var other = body.town.stable.borrowers[i]
	if other and other!=body:
		return horse_at(i)+" is waiting for "+str(other.look.name)
	if body.story.horse=="":
		var cost: String = "Included" if body.story.Whistle.included(body.story) else body.story.Money.amount(body.story.Whistle.PRICE)
		return "Meet "+horse_at(i)+"    ·    "+cost
	if body.story.horse!=horse_at(i):
		return "Your horse is "+body.story.horse+"   ·   Whistle in your Item Box"
	var words := "Ride "+horse_at(i)
	if index==i:
		words += "    ·    %s   Recall"%("X" if pad else "F")
	return words

func _body(body, active: bool) -> void:
	if mounted==active:
		return
	mounted = active
	var shape: CapsuleShape3D = body.body_shape
	shape.radius = RADIUS if active else body.FOOT_RADIUS
	shape.height = HEIGHT if active else body.BODY_HEIGHT
	body.collider.position.y = shape.height*.5
	body.actor.velocity = Vector3.ZERO
	var tag: Label3D = body.actor.get_node_or_null("PlayerTag")
	if tag:
		tag.position.y += TAG_LIFT if active else -TAG_LIFT
	body.rain_gear()
	body.model.dining = false
	body.model.position = Vector3.ZERO
	body.model.rotation = Vector3.ZERO

func _settle(body, start: Vector3, point: Vector3, facing: float) -> void:
	body.actor.position = point
	body.actor.rotation.y = facing
	body.actor.reset_physics_interpolation()
	_side = signf((start-point).dot(body.actor.basis.x))
	if is_zero_approx(_side):
		_side = 1.0
	grace = 0.0 if Settings.reduced_motion or start.distance_to(point)>REACH+.2 else STEP_TIME
	offset = body.actor.basis.inverse()*(start-point) if grace>0 else Vector3.ZERO

func _fits(body, at: Vector3, big: bool, ignore: int) -> bool:
	if not Layout.can_stand(Vector2(at.x,at.z),RADIUS if big else body.FOOT_RADIUS):
		return false
	var test := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS if big else body.FOOT_RADIUS
	capsule.height = HEIGHT if big else body.BODY_HEIGHT
	test.shape = capsule
	test.transform.origin = at+Vector3.UP*capsule.height*.5
	test.collision_mask = body.town.STREET
	test.exclude = [body.actor.get_rid(),body.town.stable.posts[ignore].get_rid()]
	return body.get_world_3d().direct_space_state.intersect_shape(test,1).is_empty()

func _landing(body) -> Vector3:
	# Search the flanks before either end. All of the candidate centres
	# lie inside, or just beside, the already cleared rider footprint.
	for side in [_side,-_side]:
		for along in [0.0,.61,-.61]:
			var step: Vector3 = body.actor.basis*Vector3(POST_GAP*side,0,along)
			var result: Vector3 = body.actor.position+step
			result.y = Layout.street_y(result)
			if _fits(body,result,false,index):
				return result
	for direction in [-1,1]:
		var result: Vector3 = body.actor.position+body.actor.basis.z*JUST_OUT*direction
		result.y = Layout.street_y(result)
		if _fits(body,result,false,index):
			return result
	return Vector3.INF

func near_door(body, p: Vector3) -> bool:
	if p.distance_to(body.town.OUTSIDE)<ENTRANCE_GAP:
		return true
	for id in body.town.entries.outside:
		var at: Vector3 = body.town.entries.outside[id].at
		if at.distance_to(p)<ENTRANCE_GAP:
			return true
	return false

func interact(body, story) -> String:
	if not body.outside or body.occupied or body.passage.crossing:
		return ""
	if grace>0:
		return "Steady…"
	if mounted:
		var point := _landing(body)
		if not point.is_finite():
			return "Find a little more room on either side."
		if near_door(body,body.actor.position):
			return "Keep the entrance clear. Ride a few steps away to dismount."
		var previous: Vector3 = body.actor.position
		trail.reset()
		tied = previous
		yaw = body.actor.rotation.y
		body.town.stable.tether(index,tied,yaw)
		_body(body,false)
		_settle(body,previous,point,yaw)
		body.town.stable.greet(tied,index)
		return mount_name()+" will follow you   ·   Whistle to recall"
	var i := nearby(body)
	if i==NONE:
		return ""
	var stable = body.town.stable
	var other = stable.borrowers[i]
	if other and other!=body:
		return horse_at(i)+" is already out with someone."
	if story.horse!=horse_at(i) or (index!=NONE and i!=index):
		return "Only your own horse will answer. Use the whistle in your Item Box."
	var post: StaticBody3D = stable.posts[i]
	if not _fits(body,post.position,true,i):
		return "Give "+horse_at(i)+" a little space."
	trail.reset()
	index = i
	_body(body,true)
	_settle(body,body.actor.position,post.position,post.rotation.y)
	tied = post.position
	yaw = post.rotation.y
	stable.led(body,i)
	rig = stable.horses[i]
	return MOUNTED

func call_horse(body, style: int) -> String:
	if index!=NONE or style<0 or style>=Horse.NAMES.size():
		return "Your horse is already out."
	var stable = body.town.stable
	var i: int = stable.available(style)
	if i==NONE:
		return "No stall is free right now."
	var point := trail.clearing(body,i)
	if not point.is_finite():
		return "Whistle in an open patch away from doors and walls."
	trail.reset()
	index = i
	tied = point
	yaw = body.actor.rotation.y
	stable.borrowers[i] = body
	rig = stable.model(i)
	stable.tether(i,tied,yaw)
	rig.show()
	stable.shimmer(tied,false)
	return mount_name()+" heard your whistle"

func give_back(body) -> String:
	if mounted or index==NONE or grace>0.0:
		return ""
	body.town.stable.shimmer(tied,true)
	var message := mount_name()+" returns to the whistle"
	release(body)
	return message

func release(body) -> void:
	if index==NONE:
		return
	_body(body,false)
	trail.reset()
	body.town.stable.return_home(body,index)
	index = NONE
	rig = null
	grace = 0.0
	blend = 0
	offset = Vector3.ZERO
	body.model.position = Vector3.ZERO

func walk_with(body, dt: float) -> void:
	if index==NONE or mounted:
		return
	if not body.outside or body.passage.crossing:
		release(body)
		return
	if grace<=0.0:
		trail.advance(body,dt)

func smooth(body, dt: float) -> void:
	if mounted or index==NONE:
		return
	var t := 1.-exp(-REINS_RATE*dt)
	var point := tied.lerp(destination,t)
	point.y = Layout.street_y(point)
	tied = point
	yaw = lerp_angle(yaw,heading,t)
	body.town.stable.move_post(index,tied,yaw)

func sync(body, id: int, riding: bool, parked: Vector3, direction: float, at: Vector3, facing: float, snap: bool) -> bool:
	# Guests interpolate the host's lead. They never decide a path.
	if id<NONE or id>=body.town.stable.MAX_HORSES or (riding and (id==NONE or not body.outside)):
		return false
	parked.y = Layout.street_y(parked)
	destination = parked
	heading = direction
	if index==id and riding==mounted and not snap:
		return false
	var was := mounted
	if not snap and not was and not riding and index!=id:
		body.town.stable.shimmer(tied if id==NONE else parked,id==NONE)
	if index!=id:
		release(body)
	index = id
	if id==NONE:
		return was
	tied = parked
	yaw = direction
	var stable = body.town.stable
	stable.reserve(id)
	if stable.borrowers[id] and stable.borrowers[id]!=body:
		stable.borrowers[id].ride.release(stable.borrowers[id])
	stable.borrowers[id] = body
	if riding:
		stable.led(body,id)
	else:
		stable.model(id)
		stable.tether(id,tied,yaw)
	_body(body,riding)
	rig = stable.horses[id]
	if was!=riding and not snap:
		if was:
			stable.greet(tied,id)
		_settle(body,body.actor.position,at,facing)
	elif snap:
		blend = float(riding)
		grace = 0.0
	return was!=riding

func travel(body, dt: float, axis: Vector3, fast: bool) -> float:
	var actor: CharacterBody3D = body.actor
	if grace>0:
		actor.velocity = Vector3.ZERO
		return 0
	var move:Vector3 = axis*(GALLOP if fast else body.match_pace(axis,TROT))
	if not axis.is_zero_approx():
		var forward := actor.basis.z
		var angle := forward.signed_angle_to(axis.normalized(),Vector3.UP)
		var turn := TURN_RATE*dt*lerpf(1.0,.61,actor.velocity.length()/GALLOP)
		actor.rotate_y(clampf(angle,-turn,turn))
		# Lead with the head and brake before changing ends.
		var pace := move.length()*smoothstep(-.31,.83,actor.basis.z.dot(axis.normalized()))
		for walker in body.town.walkers:
			pace = walker.overtake_limit(actor.position,actor.basis.z,pace)
		move = actor.basis.z*pace
	var brake := move.length_squared()<actor.velocity.length_squared() or actor.velocity.dot(move)<0
	actor.velocity = actor.velocity.move_toward(move,dt*(BRAKE if brake else ACCEL))
	var previous := actor.position
	actor.move_and_slide()
	Layout.shore(previous,actor)
	return previous.distance_to(actor.position)/dt

func pose(body, dt: float, speed: float, seated: float, steering: float) -> void:
	grace = maxf(0.0,grace-dt)
	if not mounted and is_zero_approx(grace) and _transition:
		body.model.leave_saddle()
		_transition = false
	var weight := smoothstep(0,STEP_TIME,grace)
	blend = (1.0-weight) if mounted else weight
	if mounted and rig:
		var axes: Basis = body.actor.basis
		var slope := Layout.bank(body.actor.position)
		rig.basis = (axes.transposed()*slope*axes) if slope!=Basis.IDENTITY else Basis.IDENTITY
		body.model.basis = rig.basis
		rig.pose(dt,speed,clampf(steering*body.TURN_RATE/TURN_RATE,-1,1))
	if blend>0 and rig:
		_transition = true
		var step := sin(PI*blend) if not Settings.reduced_motion else 0.0
		body.model.ride_pose(dt,rig,blend,offset*weight+Vector3.UP*step*ARC,_side)
	else:
		body.model.pose(dt,speed,seated,steering)
