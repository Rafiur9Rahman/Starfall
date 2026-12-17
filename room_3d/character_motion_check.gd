extends RefCounted
## Run on a fresh indoor room before setup_menu(). No input events or saves.
const Looks := preload("res://room_3d/character_look.gd")
const RUN_START := Vector3(-1.36,0,5.0) # Clear aisle from the front door to the guest chair.
const GUEST_CHAIR := 2
const RUN_TIMEOUT := 1.0
const SEAT_TIMEOUT := 2.0
const STOP_TOLERANCE := .025

static func run(room, verify: Callable) -> void:
	var actor: CharacterBody3D = room.actor
	var capsule: CapsuleShape3D = room.body_shape
	var initial_pose := actor.transform
	var original: Dictionary = room.look
	var automatic: bool = room.is_physics_processing()
	var camera: bool = room.orbit.is_processing()
	var reveal: bool = room.orbit.reveal
	var delta := 1.0 / Engine.physics_ticks_per_second
	var chair: Node3D = room.chairs[GUEST_CHAIR]
	var stop_z: float = chair.position.z + room.Furniture.READING_SIZE.x*.5 + room.FOOT_RADIUS
	# Only the test drives the actor. Each move_and_slide still gets a real
	# physics tick, and the camera cannot reframe between identical trials.
	room.set_physics_process(false)
	room.orbit.set_process(false)
	for index in Looks.OUTFITS.size():
		var look := Looks.preset(index % Looks.PRESETS.size())
		look.outfit = index
		look.hair = index % Looks.HAIR.size()
		var label := "%s / %s "%[Looks.OUTFITS[index],Looks.HAIR[look.hair]]
		room.apply_look(look)
		verify.call(room.look == look and room.model._garment.style == index and
				room.actor == actor and room.body_shape == capsule and
				is_equal_approx(capsule.radius,room.FOOT_RADIUS) and is_equal_approx(capsule.height,room.BODY_HEIGHT),
				label+"keeps the original body and capsule")
		actor.position = RUN_START
		actor.rotation.y = PI
		actor.velocity = Vector3.ZERO
		var reached_run := false
		for tick in ceili(RUN_TIMEOUT/delta):
			await room.get_tree().physics_frame
			var speed: float = room.move_body(delta,Vector3.FORWARD,true)
			room.model.pose(delta,speed,0.0)
			if is_equal_approx(speed,room.Model.RUN) and is_equal_approx(room.model._run_mix,1.0):
				reached_run = true
			if actor.get_slide_collision_count() > 0:
				break
		verify.call(reached_run and absf(actor.position.z-stop_z) < STOP_TOLERANCE and
				room.nearest_chair() == chair,label+"runs and stops at the chair")
		_seat_transition(room,delta)
		var seated: bool = room.occupied == chair and room.sit_amount == 1.0 and actor.position.is_equal_approx(chair.position)
		verify.call(seated and _cloth_clears(room,chair),label+"sits with cloth above the cushion")
		if seated:
			_seat_transition(room,delta)
		verify.call(room.occupied == null and room.sit_amount == 0.0 and room._free(actor.position) and
				actor.position.is_equal_approx(room.standing_point) and actor.position.distance_to(chair.position) < room.REACH,
				label+"stands clear beside the chair")
		if room.occupied:
			break
	actor.transform = initial_pose
	actor.velocity = Vector3.ZERO
	actor.reset_physics_interpolation()
	room.nearby = room.nearest_chair()
	room.apply_look(original)
	room.orbit.reveal = reveal
	room.orbit.set_process(camera)
	room.set_physics_process(automatic)

static func _seat_transition(room, delta: float) -> void:
	room.interact()
	# The scripted approach and lift use elapsed time, with no slide calls.
	for tick in ceili(SEAT_TIMEOUT/delta):
		if not room.occupied or (room.sitting and room.sit_amount == 1.0):
			break
		var speed: float = room._seat_step(delta)
		room.model.pose(delta,speed,smoothstep(0.0,1.0,room.sit_amount))

static func _cloth_clears(room, chair: Node3D) -> bool:
	for pivot in [room.model._tails[0],room.model._tails[1],room.model._cape]:
		var panels: Array[Node] = pivot.find_children("*","MeshInstance3D",true,false)
		if panels.is_empty():
			return false
		for panel: MeshInstance3D in panels:
			var bounds := panel.get_aabb()
			for corner in 8:
				var point := panel.to_global(bounds.get_endpoint(corner))
				if chair.to_local(point).y < room.Furniture.SEAT_HEIGHT:
					return false
	return true
