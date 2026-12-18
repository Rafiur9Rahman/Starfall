extends RefCounted
## Free stable loans. One horse per player, one rider per horse. A trip
## lasts until the player returns the horse or leaves the session.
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
var _side := 1.0
var _transition := false

static func nearby(body) -> int:
	if not body.outside or body.occupied or body.passage.crossing or body.portal.opening:
		return NONE
	var stable = body.town.stable
	var selected := NONE
	var reach := REACH
	for i in stable.posts.size():
		if stable.borrowers[i] and stable.borrowers[i].ride.mounted:
			continue
		var at: Vector3 = stable.posts[i].position
		var dist: float = body.actor.position.distance_to(at)
		if dist<reach:
			reach = dist
			selected = i
	return selected

func prompt(body, pad: bool) -> String:
	if mounted:
		return "Dismount %s    ·    %s   Gallop"%[Horse.NAMES[index],"B" if pad else "Shift"]
	var i := nearby(body)
	if i==NONE:
		return ""
	var other = body.town.stable.borrowers[i]
	if other and other!=body:
		return Horse.NAMES[i]+" is waiting for "+str(other.look.name)
	var words: String = "Ride "+Horse.NAMES[i]+("   ·   Free loan" if index!=i else "")
	if index==i:
		words += "    ·    %s   Return to stables"%("X" if pad else "F")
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

func _threshold(body) -> bool:
	var p: Vector3 = body.actor.position
	if p.distance_to(body.town.OUTSIDE)<ENTRANCE_GAP:
		return true
	for id in body.town.entries.outside:
		var at: Vector3 = body.town.entries.outside[id].at
		if at.distance_to(p)<ENTRANCE_GAP:
			return true
	return false

func interact(body) -> String:
	if not body.outside or body.occupied or body.passage.crossing:
		return ""
	if grace>0:
		return "Steady…"
	if mounted:
		var point := _landing(body)
		if not point.is_finite():
			return "Find a little more room on either side."
		if _threshold(body):
			return "Keep the entrance clear. Ride a few steps away to dismount."
		var previous: Vector3 = body.actor.position
		tied = previous
		yaw = body.actor.rotation.y
		body.town.stable.tether(index,tied,yaw)
		_body(body,false)
		_settle(body,previous,point,yaw)
		return Horse.NAMES[index]+" will wait here   ·   Marked on your map"
	var i := nearby(body)
	if i==NONE:
		return ""
	var stable = body.town.stable
	var other = stable.borrowers[i]
	if other and other!=body:
		return Horse.NAMES[i]+" is already out with someone."
	var post: StaticBody3D = stable.posts[i]
	if not _fits(body,post.position,true,i):
		return "Give "+Horse.NAMES[i]+" a little space."
	if index!=NONE and i!=index:
		release(body)
	index = i
	_body(body,true)
	_settle(body,body.actor.position,post.position,post.rotation.y)
	tied = post.position
	yaw = post.rotation.y
	stable.led(body,i)
	rig = stable.horses[i]
	return MOUNTED

func give_back(body) -> String:
	if mounted or index==NONE or nearby(body)!=index or grace>0.0:
		return ""
	var message: String = Horse.NAMES[index]+" is back at Orchard Stables."
	release(body)
	return message

func release(body) -> void:
	if index==NONE:
		return
	_body(body,false)
	body.town.stable.return_loan(body,index)
	index = NONE
	rig = null
	grace = 0.0
	blend = 0
	offset = Vector3.ZERO
	body.model.position = Vector3.ZERO

func sync(body, id: int, riding: bool, parked: Vector3, direction: float, at: Vector3, facing: float, snap: bool) -> bool:
	# Snapshot contains the rendezvous point even when the owner is in a
	# shop. Positions of moving horses come solely from the rider's frame.
	if id<NONE or id>=Horse.NAMES.size() or (riding and (id==NONE or not body.outside)):
		return false
	parked.y = Layout.street_y(parked)
	if index==id and riding==mounted and (id==NONE or riding or tied==parked and yaw==direction):
		return false
	var was := mounted
	if index!=id:
		release(body)
	index = id
	if id==NONE:
		return was
	tied = parked
	yaw = direction
	var stable = body.town.stable
	if stable.borrowers[id] and stable.borrowers[id]!=body:
		stable.borrowers[id].ride.release(stable.borrowers[id])
	stable.borrowers[id] = body
	if riding:
		stable.led(body,id)
	else:
		stable.tether(id,tied,yaw)
	_body(body,riding)
	rig = stable.horses[id]
	if was!=riding and not snap:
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
	var move := axis*(GALLOP if fast else TROT)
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
