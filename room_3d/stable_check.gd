extends "res://room_3d/town_check.gd"
const Stables := preload("res://room_3d/orchard_stables.gd")
const Horse := preload("res://room_3d/trail_horse.gd")
const Yard := Stables.YARD
const STEP := 1.0/60.0
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(12)
	room._travel(true,false)
	room.actor.position = Yard+Vector3.FORWARD*7.52
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = PI
	room.set_view_distance(0,false)
	await frames(114)
	var stable = room.town.stable
	verify(room.atlas.places["Orchard Stables"]==Stables.PIN,"stables connected to the west road")
	verify(stable.horses.size()==4 and not stable.horses.has(null),"four horses")
	if capture:
		await view(180,14,10.4,"stable_front")
		room.actor.position = stable.tie(1)+Vector3(-1.11,0,-1.346)
		room.actor.reset_physics_interpolation()
		await frames(6)
		await view(151,16,4.74,"honey")
		room.actor.position = stable.tie(3)+Vector3(-1.104,0,-1.073)
		room.actor.reset_physics_interpolation()
		await view(123,16,3.72,"ink")
	for i in stable.horses.size():
		var horse: Horse = stable.horses[i]
		verify(horse.visible and horse.position==Stables.tie(i),"tied "+Horse.NAMES[i])
		for velocity in [0.0,Horse.TROT,Horse.GALLOP]:
			var floor_y := INF
			var reach := 0.0
			var clearance := 0.0
			for frame in 95:
				horse.pose(STEP,velocity,.2)
				for boot in horse.hoof:
					var foot := horse.to_local(boot.global_position)
					floor_y = minf(floor_y,foot.y)
					reach = maxf(reach,absf(foot.z))
					clearance = maxf(clearance,foot.y)
			verify(floor_y>=Horse.HEEL-.002 and floor_y<.125 and reach<.99 and (velocity==0 or clearance>.162),
				"%s stride %.2f   low %.3f high %.3f reach %.3f"%[Horse.NAMES[i],velocity,floor_y,clearance,reach])
	await _ride()
	await finish_audio_check()
	print("STABLE failures: ",errors)
	get_tree().quit(int(errors>0))

func _ride_bridge() -> void:
	const Plan := Town.Layout
	const TIMEOUT := 180
	var start := Vector3(Plan.WILLOW_X,0,Plan.SOUTH_QUAY+2.)
	room.actor.position = start
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = PI
	room.orbit.yaw = 0.
	room.actor.reset_physics_interpolation()
	room.orbit.desired_distance = 11.
	room.orbit._frame(1.)
	await frames(5)
	Input.action_press(&"move_up")
	await pad_button(JOY_BUTTON_B,true)
	var peak := 0.
	var worst := 0.
	var match_floor := true
	var rig: Node3D = room.ride.rig
	var before: Vector3 = room.actor.position
	for i in TIMEOUT:
		await frames(1)
		var p: Vector3 = room.actor.position
		worst = maxf(worst,absf(p.y-before.y))
		peak = maxf(peak,p.y)
		match_floor = match_floor and rig.global_basis.y.dot(Plan.bank(p).y)>.9999 and absf(p.y-Plan.street_y(p))<EPS
		before = p
		if p.z<Plan.QUAY-.1:
			break
	Input.action_release(&"move_up")
	await pad_button(JOY_BUTTON_B,false)
	await frames(30)
	verify(is_equal_approx(peak,Plan.WILLOW_RISE) and room.actor.position.z<Plan.QUAY,"gallop over the crown")
	verify(match_floor and worst<.073,"horse follows grade, max rise per tick %.3f m"%worst)
	verify(room.actor.position.y==0 and rig.basis.is_equal_approx(Basis.IDENTITY),"horse settles on level ground")
	var mark := Vector3(Plan.WILLOW_X,0,Plan.QUAY+Plan.WILLOW_RUN*.5)
	mark.y = Plan.street_y(mark)
	room.actor.position = mark
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = 0.
	room.actor.reset_physics_interpolation()
	await frames(5)
	if capture:
		await view(74,17,6.75,"ascent")
	await tap(JOY_BUTTON_A)
	await frames(40)
	var post: Node3D = room.town.stable.posts[1]
	verify(not room.ride.mounted and post.position.distance_to(mark)<EPS and rig.global_basis.y.dot(Plan.bank(mark).y)>.9999,
			"horse waits on the slope without levitating")
	verify(absf(room.actor.position.y-Plan.street_y(room.actor.position))<EPS and room.model.basis.is_equal_approx(Basis.IDENTITY),
			"dismount upright at walking height")
	await tap(JOY_BUTTON_A)
	await frames(40)
	verify(room.ride.mounted and room.actor.position.distance_to(mark)<EPS,"remount on the slope")
	room.orbit.yaw = 0.

func tap(button: JoyButton) -> void:
	await pad_button(button,true)
	await pad_button(button,false)

func _ride() -> void:
	var ride = room.ride
	var stable = room.town.stable
	var initial: int = room.story.coins
	var cues := []
	room.fx.played.connect(func(cue): cues.append(cue))
	room.town.sound.enabled = true
	room.actor.position = stable.tie(1)+Vector3.FORWARD*1.74
	room.actor.reset_physics_interpolation()
	await frames(6)
	verify("Ride Honey" in room.hints.text.text,"named prompt")
	await tap(JOY_BUTTON_A)
	await frames(38)
	verify(ride.mounted and ride.index==1 and room.body_shape.radius>1.1 and stable.posts[1].collision_layer==0,"pad mounts Honey")
	if not ride.mounted:
		print("FAILED mount ",room.hud.toast.text," ",room.hints.text.text)
		return
	verify(ride.rig.get_parent()==room.actor and ride.blend==1,"move as one")
	verify(room.actor.position.distance_to(stable.tie(1))<.05,"settled at the saddle")
	if capture:
		await view(127,17,4.23,"in_saddle")
		await view(95,13,3.98,"rider")
	room.orbit.yaw = 0
	room.orbit._frame(1)
	Input.action_press(&"move_up")
	await frames(56)
	Input.action_release(&"move_up")
	await frames(11)
	verify(absf(room.actor.position.z+26)<.97 and cues.has("turf"),"trot onto earth with soft footfalls")
	room.orbit.yaw = 0
	Input.action_press(&"move_right")
	await pad_button(JOY_BUTTON_B,true)
	await frames(53)
	verify(room.actor.velocity.length()>Horse.GALLOP-.05,"hold B to gallop")
	if capture:
		await view(0,12,5.35,"gallop")
		await frames(8)
		await shot("gallop_2")
	await pad_button(JOY_BUTTON_B,false)
	Input.action_release(&"move_right")
	await frames(31)
	verify(room.actor.velocity.length()<.1 and not room.model.umbrella.open,"slow and stop")
	var standing: Vector3 = room.actor.position
	await tap(JOY_BUTTON_A)
	await frames(41)
	verify(not ride.mounted and room.body_shape.radius<.5 and room.actor.position.distance_to(standing)<1.6 and room._free(room.actor.position),"land beside the horse")
	verify(stable.posts[1].position.distance_to(standing)<.05 and stable.horses[1].get_parent()==room.town,"horse waits")
	verify("Return" in room.hints.text.text,"tether prompt")
	await press(KEY_M)
	verify(room.atlas.visible and "Honey" in room.atlas.titles[0],"find the borrowed horse")
	if capture:
		await shot("tether")
	await press(KEY_M)
	await press(KEY_E)
	await frames(38)
	verify(ride.mounted and ride.index==1,"remount with E")
	await _ride_bridge()
	room.actor.position = Vector3(-2.7,0,1.21)
	room.actor.rotation.y = PI
	room.actor.reset_physics_interpolation()
	room.town.apply_weather(20.75,1,1)
	cues.clear()
	Input.action_press(&"move_up")
	await pad_button(JOY_BUTTON_B,true)
	await frames(33)
	await pad_button(JOY_BUTTON_B,false)
	Input.action_release(&"move_up")
	await frames(22)
	verify(room.actor.position.z>room.town.DOOR.z+1.14 and room._free(room.actor.position),"no nose through the inn wall")
	verify(cues.has("clop") and not room.model.umbrella.open,"stone hoof sound and clear reins")
	room.actor.position = room.town.OUTSIDE
	await frames(3)
	await tap(JOY_BUTTON_A)
	verify(ride.mounted and "clear" in room.hud.toast.text,"keep the threshold clear")
	room.actor.position = Vector3(0,0,1)
	room.actor.reset_physics_interpolation()
	await frames(4)
	await tap(JOY_BUTTON_A)
	await frames(33)
	verify(not ride.mounted and room.actor.position.distance_to(Vector3(0,0,1))<1.62,"dismount in town")
	await tap(JOY_BUTTON_X)
	verify(ride.index==-1 and stable.posts[1].position==stable.tie(1) and stable.borrowers[1]==null,"return on X")
	verify(room.story.coins==initial and room.model._thighs[0].rotation.z==0,"free trip and standing gait restored")
