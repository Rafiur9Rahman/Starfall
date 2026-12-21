extends RefCounted
## The host walks the horse along a short trail left by its owner. Missing
## the trail never warps it through walls. The whistle still works at range.
const Layout := preload("res://room_3d/town_layout.gd")
const SAMPLE := .62
const MAX_MARKS := 48
const START := 2.32
const STOP := 1.78
const CATCH_UP := 10.5
const TURN := 5.8
const SLOW := 3.1
const PASS_RADIUS := .72
const CLEAR_HEIGHT := 2.12
const PAUSE := .22
const ARRIVAL := .18
const CALL_RANGE := 1.85
const CALL_DIRECTIONS := [PI,PI*.5,-PI*.5,0.,PI*.75,-PI*.75,PI*.25,-PI*.25]
var marks := PackedVector3Array()
var running := false
var cooldown := 0.
var _footprint := BoxShape3D.new()
var _capsule := CapsuleShape3D.new()
var query := PhysicsShapeQueryParameters3D.new()

func _init() -> void:
	var shape := _capsule
	shape.height = CLEAR_HEIGHT
	shape.radius = PASS_RADIUS
	query.shape = shape

func reset() -> void:
	marks.clear()
	running = false
	cooldown = 0.

func _watch(body, i: int) -> void:
	if _footprint.size!=body.town.stable.POST_SIZE:
		_footprint.size = body.town.stable.POST_SIZE
	query.collision_mask = body.town.STREET|body.town.STREET_PLAYER
	query.exclude = [body.actor.get_rid(),body.town.stable.posts[i].get_rid()]

func _clear(space: PhysicsDirectSpaceState3D, start: Vector3, goal: Vector3) -> bool:
	query.transform.origin = start+Vector3.UP*(CLEAR_HEIGHT*.5)
	query.motion = goal-start
	if space.cast_motion(query)[0]<1.:
		return false
	query.transform.origin += query.motion
	query.motion = Vector3.ZERO
	return space.intersect_shape(query,1).is_empty()

func clearing(body, i: int) -> Vector3:
	var at: Vector3 = body.actor.position
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	_watch(body,i)
	for angle in CALL_DIRECTIONS:
		var p: Vector3 = at+body.actor.basis.z.rotated(Vector3.UP,angle)*CALL_RANGE
		p.y = Layout.street_y(p)
		if body.ride.near_door(body,p) or not _clear(space,at,p):
			continue
		if body.ride._fits(body,p,true,i):
			return p
	return Vector3.INF

func advance(body, dt: float) -> void:
	var ride = body.ride
	var lead: Vector3 = body.actor.position
	var p: Vector3 = ride.tied
	var distance := lead.distance_to(p)
	if distance<=STOP+.01 or (not running and distance<START):
		reset()
		return
	if not marks.size() or marks[-1].distance_to(lead)>=SAMPLE:
		if marks.size()>=MAX_MARKS:
			marks.remove_at(0)
		marks.append(lead)
	cooldown = maxf(0,cooldown-dt)
	if cooldown>0:
		return
	running = true
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	_watch(body,ride.index)
	# Skip passed marks. Look ahead around bends only with real clearance.
	while not marks.is_empty() and p.distance_to(marks[0])<ARRIVAL:
		marks.remove_at(0)
	var target := lead
	if not _clear(space,p,lead):
		target = Vector3.INF
		for n in range(mini(4,marks.size())-1,-1,-1):
			if _clear(space,p,marks[n]):
				target = marks[n]
				for j in n:
					marks.remove_at(0)
				break
		if target==Vector3.INF:
			cooldown = PAUSE
			return
	else:
		marks.clear()
		marks.append(lead)
	var walk := p.direction_to(target)
	var amount := minf(CATCH_UP,(distance-STOP)*SLOW)*dt
	var point := p.move_toward(target,amount)
	point.y = Layout.street_y(point)
	var heading := rotate_toward(ride.yaw,atan2(walk.x,walk.z),TURN*dt)
	# Check the actual oriented horse as well as the swept centre, including
	# its head and tail at the end of the turn.
	query.shape = _footprint
	query.transform = Transform3D(Basis(Vector3.UP,heading),point+Vector3.UP*_footprint.size.y*.5)
	var blocked := not space.intersect_shape(query,1).is_empty()
	query.transform = Transform3D.IDENTITY
	query.shape = _capsule
	if blocked or not Layout.can_stand(Vector2(point.x,point.z),PASS_RADIUS):
		cooldown = PAUSE
		return
	ride.tied = point
	ride.yaw = heading
	body.town.stable.move_post(ride.index,point,heading)
