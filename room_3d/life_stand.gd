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
const TURN_START := .16 # Fraction of the climb before turning into the seat.
# Soft silhouettes around the roof and the team. Work in the turning
# vehicle's coordinates. The solid dock and motion sweeps never change.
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

func park(value:Dock) -> void:
	if dock==value:
		return
	dock = value
	body.collision_layer = 0
	if dock==Dock.AWAY:
		return
	var at := Paths.STILE+Paths.DRAW_ASIDE if dock==Dock.STILE else Paths.COACH_BOX
	body.position = Paths.Layout.base(at)
	body.rotation.y = _facing()
	body.collision_layer = town.STREET

func _facing() -> float:
	return PI if dock==Dock.BRIDGE else 0.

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
	elif not _shown:
		# A new viewer can arrive before Paz has stepped down and turned the team.
		heading = driver.heading if driver and driver.stage==Diary.ALIGHT else _facing()
	elif not driver or driver.stage!=Diary.ALIGHT:
		heading = rotate_toward(heading,_facing(),TURN_SPEED*dt)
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
