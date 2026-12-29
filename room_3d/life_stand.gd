extends RefCounted
## A single vehicle between moving and parked service. A physical dock
## remains solid even if nobody is drawing the horse. The small park code
## rides with nearby poses, so changing shifts cannot produce a second cart.
const Actor := preload("res://room_3d/life_actor.gd")
const Coach := Actor.Coach
const Paths := Actor.Paths
const Diary := Actor.Diary
const DRIVER := Actor.Plan.DRIVER
const TURN_SPEED := 1.41
const PROBE_STEP := PI/12. # Under a horse length between clearance probes.
const TRY_AGAIN := .25
const DOCK_EPS := .001
const GUEST_CATCH_UP := 1.5
const TURN_START := .16 # Fraction of the climb before turning into the seat.
# Soft silhouettes around the roof and the team. Work in the turning
# vehicle's coordinates. Fading never affects the solid dock.
const CABIN := Vector3(0,1.32,0)
const CABIN_RADII := Vector3(.81,1.25,1.15)
const HORSE := Coach.SHAFT+Vector3.UP*.96
const HORSE_RADII := Vector3(.51,.96,1.12)
enum Dock { AWAY, BRIDGE, STILE }
var town
var cart:Coach
var body := StaticBody3D.new()
var dock := Dock.AWAY
var heading := 0.
var _shown := false
var _probe := PhysicsShapeQueryParameters3D.new()
var _arc := 0.
var _retry := 0.
var _aim := 0.
var _berth := Vector3.ZERO
var _fade := Actor.Fade.new()

func _shape(offset:Vector3,radius:float) -> void:
	var capsule := CapsuleShape3D.new()
	capsule.height = Actor.Walker.HEIGHT
	capsule.radius = radius
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position = offset+Vector3.UP*Actor.Walker.HEIGHT*.5
	body.add_child(shape)

func build(scene) -> void:
	town = scene
	body.name = "Mail coach at rest"
	body.collision_layer = 0
	body.collision_mask = 0
	_shape(Vector3.ZERO,Actor.WAGON_RADIUS)
	_shape(Coach.SHAFT,Actor.TEAM_RADIUS)
	town.add_child(body)
	_probe.shape = body.get_child(1).shape
	_probe.margin = Actor.Walker.PASS_MARGIN
	_probe.collision_mask = town.STREET | town.STREET_PLAYER
	_probe.exclude = [body.get_rid()]
	# Both stops share one coach for the whole session. Build it alongside
	# the dock so the first approach never has to assemble a horse and cart.
	# It stays hidden with no pose updates until present() finds a nearby viewer.
	cart = Coach.new()
	cart.name = "North Bridge coach"
	cart.hide()
	town.add_child(cart)
	cart.build(town.kit)

static func where(d:Diary) -> Dock:
	if d.driving():
		return Dock.AWAY
	return Dock.STILE if d.city==Paths.SUN else Dock.BRIDGE

func reopen(d:Diary) -> void:
	park(Dock.AWAY)
	park(where(d))
	if dock!=Dock.AWAY and is_finite(d.team_yaw):
		heading = d.team_yaw
		body.rotation.y = heading

func park(value:Dock) -> void:
	if dock==value:
		return
	_arc = 0.
	_retry = 0.
	dock = value
	body.collision_layer = 0
	if dock==Dock.AWAY:
		return
	var at := Paths.STILE+Paths.DRAW_ASIDE if dock==Dock.STILE else Paths.COACH_BOX
	_berth = Paths.Layout.base(at)
	body.position = _berth
	heading = _facing()
	body.rotation.y = heading
	body.collision_layer = town.STREET

func _facing() -> float:
	return PI if dock==Dock.BRIDGE else 0.

# The horse must finish turning on the host even if only a guest can
# see it. Budget a short sweep on arrival, then one probe per moving
# tick here. A day at rest needs neither scenery nor any more sweeps.
func _clear(angle:float) -> bool:
	var at := body.global_position+Coach.SHAFT.rotated(Vector3.UP,angle)
	_probe.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*Actor.Walker.HEIGHT*.5)
	return body.get_world_3d().direct_space_state.intersect_shape(_probe,1).is_empty()

func _room(start:float,arc:float) -> bool:
	var steps := ceili(absf(arc)/PROBE_STEP)
	for i in range(1,steps+1):
		if not _clear(start+arc*i/steps):
			return false
	return true

func _swing(angle:float,dt:float) -> float:
	_retry -= dt
	if _retry>0. or dt<=0.:
		return angle
	var remaining := angle_difference(angle,_facing())
	if is_zero_approx(remaining):
		return INF
	if _arc==0.:
		_arc = remaining
		if not _room(angle,_arc):
			_arc -= signf(_arc)*TAU
			if not _room(angle,_arc):
				_retry = TRY_AGAIN
				_arc = 0.
				return angle
	var step := clampf(_arc,-TURN_SPEED*dt,TURN_SPEED*dt)
	if not _clear(angle+step):
		_retry = TRY_AGAIN
		_arc = 0.
		return angle
	_arc -= step
	return wrapf(angle+step,-PI,PI) if _arc!=0. else INF

func settle(d:Diary,actors:Dictionary,dt:float) -> void:
	if dock==Dock.AWAY:
		return
	if not is_finite(d.team_yaw) and d.stage!=Diary.ALIGHT:
		# Rest can skip an entire service and end at the same dock.
		if heading!=_facing():
			heading = _facing()
			body.rotation.y = heading
			_arc = 0.
			_retry = 0.
		return
	var driver:Actor = actors.get(DRIVER)
	var post:Actor = actors.get(Actor.Plan.POST)
	if d.stage==Diary.ALIGHT:
		if not is_finite(d.team_yaw):
			var arrival := 0. if d.city==Paths.STAR or d.choice=="rain" else PI
			d.team_yaw = wrapf(driver.heading,-PI,PI) if driver else arrival
	elif not post or post.stage!=Diary.ALIGHT:
		d.team_yaw = _swing(d.team_yaw,dt) if _watched() else INF
	heading = d.team_yaw if is_finite(d.team_yaw) else _facing()
	body.rotation.y = heading

func _watched() -> bool:
	if town.party_active:
		for visitor in town.visitors:
			if body.position.distance_to(visitor.position)<Actor.Motion.Walk.SLEEP:
				return true
		return false
	return town.visible and body.position.distance_to(town.player.position)<Actor.Motion.Walk.SLEEP

func receive(value:Dock,angle:float) -> void:
	var changed := value!=dock
	var approaching := dock==Dock.AWAY and _shown
	park(value)
	if dock!=Dock.AWAY:
		_aim = angle if is_finite(angle) else _facing()
		if approaching and _berth.distance_to(town.player.position)<Actor.DRAW[town.stream.distance]:
			# The packet can arrive half a metre ahead of a guest's
			# picture. Start the dock at that same pivot and ease in.
			body.position = cart.position
			heading = cart.rotation.y
			body.rotation.y = heading
		elif not _shown or changed:
			heading = _aim
			body.rotation.y = heading

func _foreground() -> float:
	var lens:Camera3D = town.get_viewport().get_camera_3d()
	if not lens:
		return 0.
	var eye := cart.to_local(lens.global_position)
	var aim := cart.to_local(Actor.Fade.aim(town))
	var obstruction := maxf(Actor.Fade.cover(eye,aim,CABIN,CABIN_RADII),Actor.Fade.cover(eye,aim,HORSE,HORSE_RADII))
	return obstruction*(1.-town.life.room.orbit.FADE_ALPHA)

func present(actors:Dictionary,dt:float) -> void:
	var driver:Actor = actors.get(DRIVER)
	var moving := dock==Dock.AWAY
	if not moving and town.party_guest and body.position!=_berth:
		var gap := body.position.distance_to(_berth)
		var step := Actor.follow_step(gap,Actor.Plan.STREET_PACE,dt)
		body.position = body.position.move_toward(_berth,step) if _shown and gap>DOCK_EPS else _berth
	var at := body.position
	var speed := 0.
	if moving and driver and driver.seated:
		if actors.has(Actor.Plan.POST):
			actors[Actor.Plan.POST].share_seat(driver)
		at = driver.npc.position
		speed = driver.speed
	var radius:float = Actor.DRAW[town.stream.distance]
	var dist:float = town.player.position.distance_to(at)
	if not town.visible or dist>=radius or (moving and (not driver or not driver.seated)):
		cart.hide()
		_shown = false
		return
	if moving:
		heading = driver.heading
	elif town.party_guest:
		heading = rotate_toward(heading,_aim,TURN_SPEED*GUEST_CATCH_UP*dt)
		body.rotation.y = heading
	cart.show()
	cart.position = at
	cart.rotation.y = heading
	if not _shown:
		cart.reset_physics_interpolation()
	_shown = true
	cart.pose(dt,speed)
	# Only this viewer's seated models belong to the cutaway. Rue can
	# also be walking *behind* Paz and must stay fully visible then.
	var amount := maxf(_foreground(),smoothstep(radius-Actor.FADE,radius,dist))
	_fade.apply(cart,amount)
	for id in [DRIVER,Actor.Plan.POST]:
		var rider:Actor = actors.get(id)
		if not rider or not rider.npc.visible:
			continue
		if rider.seated:
			rider.fade.apply(rider.npc,amount)
		elif id==Actor.Plan.POST and rider.stage in Actor.EMBARK:
			# Rue walks across the coach, but the step stays on the
			# same side of the bench while he turns to face forwards.
			var model := rider.walker.model
			model.rotation.y = lerp_angle(rider.heading,heading,smoothstep(TURN_START,1.-TURN_START,rider.blend))
			model.position = Coach.SEAT.rotated(Vector3.UP,heading)*rider.blend
