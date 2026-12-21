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
enum Dock { AWAY, BRIDGE, STILE }
var town
var cart:Coach
var body := StaticBody3D.new()
var dock := Dock.AWAY
var heading := 0.
var _shown := false
var _meshes := []
var _opacity := 0.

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
		if cart:
			cart.hide()
		_shown = false
		return
	if not cart:
		cart = Coach.new()
		cart.name = "North Bridge coach"
		town.add_child(cart)
		cart.build(town.kit)
		_meshes = cart.find_children("*","MeshInstance3D",true,false)
	var alpha := smoothstep(radius-Actor.FADE,radius,dist)
	if not is_equal_approx(_opacity,alpha):
		_opacity = alpha
		for item:MeshInstance3D in _meshes:
			item.transparency = alpha
	if moving:
		heading = driver.heading
	elif not _shown:
		heading = _facing()
	elif not driver or driver.stage!=Diary.ALIGHT:
		heading = rotate_toward(heading,_facing(),TURN_SPEED*dt)
	cart.show()
	cart.position = at
	cart.rotation.y = heading
	if not _shown:
		cart.reset_physics_interpolation()
	_shown = true
	cart.pose(dt,speed)
