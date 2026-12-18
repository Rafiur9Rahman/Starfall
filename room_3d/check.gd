extends Node
const SCENE := preload("res://room_3d/room.tscn")
const SEAT_TICKS := 108
const EPS := .025
const SOLE_TOLERANCE := .002
const CYCLE_SAMPLES := 160
const BLEND_SAMPLES := 20
const SETTLE_TICKS := 12
var room := SCENE.instantiate()
var errors := 0

func _ready() -> void:
	add_child(room)
	await frames(10)
	if "--capture" in OS.get_cmdline_user_args():
		await visuals()
	else:
		await exercise()
	print("AUDIT failures: ",errors)
	get_tree().quit(int(errors>0))

func frames(ticks: int) -> void:
	for i in ticks:
		await get_tree().process_frame

# The headless tests run at a fixed simulation rate, sometimes completing
# hundreds of ticks between real audio mixes. Tests that play sounds
# directly also need time to release their final playback references.
func finish_audio_check() -> void:
	const MIX_BLOCK_MS := 16
	room.town.sound.enabled = false
	room.queue_free()
	for i in SETTLE_TICKS:
		await get_tree().process_frame
		OS.delay_msec(MIX_BLOCK_MS)

func verify(condition: bool,label: String) -> void:
	if condition:
		print("PASS ",label)
	else:
		push_error(label)
		errors += 1

func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	verify(img.save_png("user://"+label+".png")==OK,"saved "+label+" "+str(img.get_size()))

func press(key: Key) -> void:
	for down in [true,false]:
		key_event(key,down)
		await frames(2)

func key_event(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.pressed = down
	event.keycode = key
	event.physical_keycode = key
	Input.parse_input_event(event)

func wheel(button: MouseButton, factor := 1.0) -> void:
	var event := InputEventMouseButton.new()
	event.pressed = true
	event.button_index = button
	event.factor = factor
	Input.parse_input_event(event)
	await frames(2)

func pad_button(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)
	await frames(2)

func right_stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	await frames(2)

func test_camera_pad() -> void:
	const HOLD_TICKS := 200
	const TURN_TICKS := 16
	var orbit = room.orbit
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,true)
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,false)
	var chosen: float = orbit.desired_distance
	verify(is_equal_approx(chosen,orbit.START_DISTANCE*orbit.WHEEL_FACTOR),"LB tap gives one zoom notch")
	await frames(SETTLE_TICKS)
	verify(orbit.desired_distance==chosen,"LB release stops zoom")
	await pad_button(JOY_BUTTON_RIGHT_SHOULDER,true)
	verify(is_equal_approx(orbit.desired_distance,orbit.START_DISTANCE),"RB tap reverses LB")
	await frames(HOLD_TICKS)
	await pad_button(JOY_BUTTON_RIGHT_SHOULDER,false)
	verify(orbit.desired_distance==orbit.MIN_DISTANCE,"hold RB reaches close limit")
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,true)
	await frames(HOLD_TICKS)
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,false)
	verify(orbit.desired_distance==orbit.MAX_DISTANCE,"hold LB reaches overview")
	orbit.reset()
	orbit.zoom(orbit.WHEEL_FACTOR)
	chosen = orbit.desired_distance
	var start: float = orbit.yaw
	await right_stick(JOY_AXIS_RIGHT_X,orbit.STICK_DEADZONE*.9)
	await frames(TURN_TICKS)
	verify(orbit.yaw==start,"stick drift ignored")
	await right_stick(JOY_AXIS_RIGHT_X,orbit.STICK_DEADZONE+.1)
	await frames(TURN_TICKS)
	var fine := angle_difference(orbit.yaw,start)
	verify(fine>0.0 and fine<deg_to_rad(3.0),"small stick tilt makes a fine adjustment")
	start = orbit.yaw
	await right_stick(JOY_AXIS_RIGHT_X,1.0)
	var first_rate: float = orbit.stick_velocity.x
	await frames(TURN_TICKS)
	verify(orbit.stick_velocity.x>first_rate and angle_difference(orbit.yaw,start)>deg_to_rad(20.0),
		"full stick accelerates into a fast orbit")
	await right_stick(JOY_AXIS_RIGHT_X,0.0)
	start = orbit.yaw
	await frames(SETTLE_TICKS)
	verify(orbit.yaw==start,"stick release stops without drift")
	await right_stick(JOY_AXIS_RIGHT_Y,1.0)
	await frames(TURN_TICKS)
	await right_stick(JOY_AXIS_RIGHT_Y,0.0)
	verify(orbit.pitch>deg_to_rad(orbit.START_PITCH),"stick down looks down")
	room.actor.rotation.y = PI*.5
	await pad_button(JOY_BUTTON_RIGHT_STICK,true)
	await pad_button(JOY_BUTTON_RIGHT_STICK,false)
	await frames(ceili(orbit.PAN_TIME*Engine.physics_ticks_per_second))
	verify(absf(angle_difference(orbit.yaw,room.actor.rotation.y+PI))<EPS and
		is_equal_approx(orbit.pitch,deg_to_rad(orbit.START_PITCH)) and orbit.desired_distance==chosen,
		"R3 centres behind character and preserves zoom")
	var reduced: bool = Settings.reduced_motion
	Settings.reduced_motion = true
	room.actor.rotation.y = 0.0
	await pad_button(JOY_BUTTON_RIGHT_STICK,true)
	await pad_button(JOY_BUTTON_RIGHT_STICK,false)
	verify(absf(angle_difference(orbit.yaw,PI))<EPS,"reduced motion centres instantly")
	Settings.reduced_motion = reduced
	orbit.reset()

func foot_contact() -> void:
	# Sample the actual transformed heel and toe. The IK solver may clamp an
	# unreachable target, so checking the input positions alone is insufficient.
	var puppet = room.model
	var contact_error := 0.0
	var slip := 0.0
	var flight := 0.0
	var ground := 0.0
	var level_hem := true
	var independent := [false,false]
	for index in BLEND_SAMPLES+1:
		var mix_ratio := float(index)/BLEND_SAMPLES
		var stance := lerpf(puppet.WALK_STANCE,puppet.RUN_STANCE,mix_ratio)
		var reach := lerpf(puppet.WALK_REACH,puppet.RUN_REACH,mix_ratio)
		puppet._run_mix = mix_ratio
		puppet._movement = 1.0
		for tick in CYCLE_SAMPLES:
			var phase := float(tick)/CYCLE_SAMPLES
			puppet._stride = phase
			puppet.pose(0.0,puppet.RUN,0.0)
			for i in 2:
				var tail: Node3D = puppet._tails[i]
				# A forward tilt used to expose the underside on every stride.
				level_hem = level_hem and tail.basis.y.is_equal_approx(Vector3.UP)
				if index == BLEND_SAMPLES and absf(tail.rotation.y) > puppet.COAT_OPEN * 0.5:
					if absf(puppet._tails[1-i].rotation.y) < EPS:
						independent[i] = true
			var boot: Node3D = puppet._boots[0]
			var heel: Vector3 = puppet.to_local(boot.to_global(Vector3(0,-puppet.SOLE,puppet.HEEL)))
			var toe: Vector3 = puppet.to_local(boot.to_global(Vector3(0,-puppet.SOLE,puppet.TOE)))
			var clearance := minf(heel.y,toe.y)
			ground = minf(ground,clearance)
			if phase < stance:
				contact_error = maxf(contact_error,absf(clearance))
				var anchor: float = toe.z-puppet.TOE if toe.y<heel.y else heel.z-puppet.HEEL
				var expected := lerpf(reach,-reach,phase/stance)
				slip = maxf(slip,absf(anchor-expected))
			elif index == BLEND_SAMPLES:
				flight = maxf(flight,clearance)
	verify(contact_error<SOLE_TOLERANCE,"stance vertical error %.4f m"%contact_error)
	verify(slip<SOLE_TOLERANCE,"stance horizontal error %.4f m"%slip)
	verify(ground > -SOLE_TOLERANCE and flight>.16,"swing clears ground, peak %.3f m"%flight)
	verify(level_hem and independent.all(func(open): return open),"coat opens independently without tipping up")
	puppet._movement = 0.0
	puppet._run_mix = 0.0
	puppet._stride = 0.0
	puppet.pose(0.0,0.0,0.0)

func test_gaits() -> void:
	# Count landings from the moving meshes, independently of the stride
	# clock. A walk faster than the run used to pass the individual contact tests.
	const SECONDS := 6
	const WARMUP_TICKS := 24
	const LIGHT_STICK := 0.25
	const MIN_ELBOW_SWING := 0.35
	var dt := 1.0 / Engine.physics_ticks_per_second
	var puppet = room.model
	var last_count := 0
	for speed: float in [puppet.WALK * LIGHT_STICK, puppet.WALK, puppet.RUN]:
		for tick in WARMUP_TICKS:
			puppet.pose(dt,speed,0.0)
		var lifted := [false,false]
		var landings := 0
		var airborne := 0
		var flex_min := INF
		var flex_max := -INF
		for tick in SECONDS * Engine.physics_ticks_per_second:
			puppet.pose(dt,speed,0.0)
			var elbow: float = puppet._elbows[0].rotation.x
			flex_min = minf(flex_min,elbow)
			flex_max = maxf(flex_max,elbow)
			for foot in 2:
				var boot: Node3D = puppet._boots[foot]
				var heel: Vector3 = puppet.to_local(boot.to_global(Vector3(0,-puppet.SOLE,puppet.HEEL)))
				var toe: Vector3 = puppet.to_local(boot.to_global(Vector3(0,-puppet.SOLE,puppet.TOE)))
				var raised := minf(heel.y,toe.y) > SOLE_TOLERANCE
				if lifted[foot] and not raised:
					landings += 1
				lifted[foot] = raised
			if lifted[0] and lifted[1]:
				airborne += 1
		verify(landings > last_count,"cadence at %.2f m/s is %.2f steps/s" % [speed,float(landings)/SECONDS])
		last_count = landings
		if speed <= puppet.WALK:
			verify(airborne == 0,"walk always has a supporting foot at %.2f m/s" % speed)
		else:
			verify(airborne > 0,"both boots clear the ground during a run")
			verify(flex_max-flex_min > MIN_ELBOW_SWING,"elbows flex through the running stride")
	for tick in SETTLE_TICKS:
		puppet.pose(dt,0.0,0.0)

func test_corner() -> void:
	const APPROACH_TICKS := 26
	const CORNER_TICKS := 22
	const MAX_FACING_ERROR := 0.25
	var worst := 0.0
	var bank := 0.0
	room.actor.position = Vector3(-2,0,3.6)
	room.orbit.yaw = 0.0
	await pad_button(JOY_BUTTON_B,true)
	Input.action_press(&"move_right")
	await frames(APPROACH_TICKS)
	Input.action_release(&"move_right")
	Input.action_press(&"move_up")
	for tick in CORNER_TICKS:
		await frames(1)
		var v: Vector3 = room.actor.velocity
		worst = maxf(worst,absf(angle_difference(room.actor.rotation.y,atan2(v.x,v.z))))
		bank = maxf(bank,room.model._turn)
	verify(worst < MAX_FACING_ERROR,"running corner follows travel within %.1f degrees" % rad_to_deg(worst))
	verify(bank > 0 and absf(angle_difference(room.actor.rotation.y,PI)) < EPS,"turn finishes on heading")
	Input.action_release(&"move_up")
	await pad_button(JOY_BUTTON_B,false)
	await frames(SETTLE_TICKS)
	verify(absf(room.model._turn) < EPS,"turn settles after stick release")

func test_running() -> void:
	const RUN_TICKS := 16
	room.actor.position = Vector3(-1,0,3.6)
	room.orbit.yaw = 0
	key_event(KEY_SHIFT,true)
	await frames(2)
	Input.action_press(&"move_right")
	await frames(4)
	verify(room.actor.velocity.x>0 and room.actor.velocity.x < room.Model.WALK,"accelerates from rest")
	await frames(12)
	var start: Vector3 = room.actor.position
	await frames(RUN_TICKS)
	var end: Vector3 = room.actor.position
	var expected: float = room.Model.RUN*RUN_TICKS/Engine.physics_ticks_per_second
	verify(absf(end.x-start.x-expected)<EPS and room.model._run_mix>.99,"Shift runs at full speed")
	key_event(KEY_SHIFT,false)
	await frames(16)
	verify(room.model._run_mix<.01 and room.model._movement>.99,"run blends back to walk")
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	await frames(2)
	verify(room.actor.velocity.x>0.0 and absf(room.actor.rotation.y-PI*.5)<1,"brakes before reversing")
	await frames(16)
	verify(room.actor.velocity.x<0 and absf(angle_difference(room.actor.rotation.y,-PI*.5))<EPS,"smooth half turn")
	Input.action_release(&"move_left")
	await frames(SETTLE_TICKS)
	verify(room.model._movement == 0 and room.actor.velocity.is_zero_approx(),"feet settle after stopping")
	room.actor.position = room.SPAWN

func hold(action: StringName, ticks: int) -> void:
	Input.action_press(action)
	await frames(ticks)
	Input.action_release(action)
	await frames(SETTLE_TICKS)

func seat_cycle(idx: int, point: Vector3) -> void:
	room.actor.position = point
	await frames(4)
	verify(room.nearby == room.chairs[idx], "approach seat "+str(idx))
	await press(KEY_E)
	await frames(SEAT_TICKS)
	verify(room.occupied == room.chairs[idx] and room.sit_amount == 1.0 and
		room.actor.position.distance_to(room.chairs[idx].global_position)<EPS,"sat down "+str(idx))
	var lowest := INF
	for cloth in [room.model._tails[0],room.model._tails[1],room.model._cape]:
		var panel: MeshInstance3D = cloth.get_child(0)
		var bounds := panel.get_aabb()
		for corner in 8:
			var point_on_cloth := panel.to_global(bounds.get_endpoint(corner))
			lowest = minf(lowest,room.chairs[idx].to_local(point_on_cloth).y)
	verify(lowest >= room.Furniture.SEAT_HEIGHT,"coat and cape clear cushion "+str(idx))
	await hold(&"move_left",8)
	verify(room.actor.position.distance_to(room.chairs[idx].global_position)<EPS,"held seat "+str(idx))
	await press(KEY_E)
	await frames(SEAT_TICKS)
	var at: Vector3 = room.actor.position
	verify(room.occupied == null and room._free(at) and at.distance_to(room.chairs[idx].global_position)<room.REACH,
		"feet clear beside seat "+str(idx))
	verify(at.is_equal_approx(room.standing_point) and at.distance_to(point)>EPS,"no retracing "+str(idx))
	await frames(12)
	verify(room.actor.position==at,"no drift after standing "+str(idx))

func exercise() -> void:
	room.lodge.place(room,room.story,room.SPAWN)
	foot_contact()
	test_gaits()
	await test_corner()
	await test_running()
	room.actor.position = Vector3(2,0,2.83)
	await press(KEY_E)
	verify(room.occupied == null and not room.outside, "no distant interaction")
	room.actor.position = Vector3(room.chairs[2].position.x,0,room.SPAWN.z)
	room.orbit.yaw = 0
	await hold(&"move_up",70)
	var expected: float = room.chairs[2].position.z+room.Furniture.READING_SIZE.x*.5+room.FOOT_RADIUS
	verify(absf(room.actor.position.z-expected)<EPS,"chair stops feet")
	await seat_cycle(2,room.actor.position)
	for i in [0,1,3]:
		await seat_cycle(i,room.chairs[i].position+Vector3.BACK*(1.2 if i==3 else -1.2))
	await seat_cycle(4,room.lodge.house.rooms[0].to_global(Vector3(1,0,.45)))
	room.orbit.yaw = PI*.5
	room.actor.position = room.SPAWN
	await hold(&"move_up",24)
	verify(room.actor.position.x < -1 and absf(room.actor.position.z-room.SPAWN.z)<EPS,"camera-relative movement")
	room.orbit.yaw = 0
	# The old empty wall bay is now Bea's kitchen counter. Check its
	# front edge independently of the clear bay to the right of the hearth.
	var counter: Vector3 = room.dining.staff.inn.set_piece.COUNTER
	room.actor.position = Vector3(-3.45,0,-3.51)
	await hold(&"move_up",73)
	var counter_face: float = counter.z+room.dining.staff.inn.set_piece.COUNTER_SIZE.z*.5
	verify(absf(room.actor.position.z-counter_face-room.FOOT_RADIUS)<EPS,"kitchen stops feet")
	for dir in [[&"move_up",Vector3(2.13,0,-4.25),2,-1],[&"move_down",Vector3(0,0,4),2,1],
			[&"move_right",Vector3(5,0,4.1),0,1],[&"move_left",Vector3(-5,0,3.6),0,-1]]:
		room.actor.position = dir[1]
		await hold(dir[0],73)
		var span: float = room.Building.WIDTH if dir[2]==0 else room.Building.DEPTH
		var depth: float = room.Passage.HANDLE_REACH if dir[0]==&"move_down" else room.Lodging.Inn.WALL_INSET
		var limit: float = span*.5-depth-room.FOOT_RADIUS
		verify(absf(room.actor.position[dir[2]]*dir[3]-limit)<EPS, "wall "+str(dir[0]))
	room.actor.position = Vector3(0,0,1.8)
	room.orbit.yaw = 0
	room.orbit.turn(Vector2(TAU,0))
	verify(absf(room.orbit.yaw)<EPS,"360 degree wrap")
	var initial: float = room.orbit.desired_distance
	verify(is_equal_approx(initial,13.0) and room.orbit.MAX_DISTANCE==22.0,"wider default and overview")
	await wheel(MOUSE_BUTTON_WHEEL_UP,.5)
	verify(room.orbit.desired_distance < initial,"wheel zooms in")
	await wheel(MOUSE_BUTTON_WHEEL_DOWN)
	verify(room.orbit.desired_distance > initial,"wheel zooms out")
	await wheel(MOUSE_BUTTON_WHEEL_DOWN,30.0)
	verify(room.orbit.desired_distance==room.orbit.MAX_DISTANCE,"zoom out limit")
	await frames(30)
	verify(absf(room.orbit.distance-room.orbit.MAX_DISTANCE)<EPS,"lens reaches overview")
	room.orbit.turn(Vector2(0,PI))
	room.orbit._frame(1.0)
	var highest: float = room.orbit.lens.position.y
	room.orbit.turn(Vector2(0,-deg_to_rad(1.0)))
	room.orbit._frame(1.0)
	verify(room.orbit.lens.position.y<highest,"tilt responds at full zoom out")
	await wheel(MOUSE_BUTTON_WHEEL_UP,30.0)
	verify(room.orbit.desired_distance==room.orbit.MIN_DISTANCE,"zoom in limit")
	await frames(30)
	verify(absf(room.orbit.distance-room.orbit.MIN_DISTANCE)<EPS,"lens reaches close view")
	await press(KEY_HOME)
	await frames(30)
	verify(absf(room.orbit.distance-room.orbit.START_DISTANCE)<EPS and
		is_equal_approx(room.orbit.pitch,deg_to_rad(room.orbit.START_PITCH)) and
		is_equal_approx(room.orbit.yaw,deg_to_rad(room.orbit.START_YAW)),"reset lens")
	await test_camera_pad()

func view(degrees: float,pitch: float,dist:float, label:String) -> void:
	room.orbit.reveal = false
	room.orbit.yaw = deg_to_rad(degrees)
	room.orbit.pitch = deg_to_rad(pitch)
	room.orbit.desired_distance = dist
	room.orbit._frame(1.0)
	await frames(3)
	await shot(label)

func visuals() -> void:
	room.lodge.place(room,room.story,room.SPAWN)
	await frames(3)
	await shot("start")
	var size := get_window().size
	await press(KEY_F11)
	await frames(18)
	verify(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN,"fullscreen")
	await shot("full")
	await press(KEY_F11)
	await frames(18)
	verify(get_window().mode==Window.MODE_WINDOWED and get_window().size==size,"restore window")
	print("AUDIT draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	room.hints.hide()
	await view(room.orbit.START_YAW,room.orbit.START_PITCH,room.orbit.MAX_DISTANCE,"overview")
	await view(room.orbit.START_YAW,room.orbit.START_PITCH,room.orbit.MIN_DISTANCE,"closest")
	await view(-35,29,6,"right")
	await view(180,26,5,"door")
	await view(0,49,9.2,"plan")
	await view(-90,25,5.22,"east")
	room.actor.position = Vector3(1.8,0,.86)
	await frames(2)
	room.interact()
	await frames(SEAT_TICKS)
	await view(-122,23,4.3,"guest")
	await view(0,29,4.65,"back")
	room.interact()
	await frames(84)
	room.actor.position = Vector3(-1.36,0,.86)
	await frames(2)
	room.interact()
	await frames(84)
	await view(58,21,3.75,"tea")
	room.interact()
	await frames(84)
	room.actor.position = Vector3(3.4,0,-2.63)
	await view(-18,14,4.6,"fire")
	room.actor.position = Vector3(4.89,0,0)
	await frames(2)
	room.interact()
	await frames(64)
	await view(-58,15,3.7,"bench")
	await view(70,41,5.6,"bench_rear")
