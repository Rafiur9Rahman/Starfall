extends Node
## Real pad events, fixed 120 Hz render against 60 Hz physics. A route holds
## the left stick forward. It must not re-steer to world coordinates per tick.
const Scene := preload("res://room_3d/room.tscn")
const Inn := preload("res://room_3d/lodge_set.gd")
const Guide := preload("res://room_3d/lodge_camera.gd")
const Story := preload("res://room_3d/market_story.gd")
const ANGLE_ERROR := .015
const DISTANCE_ERROR := .001
const TEST_ZOOM := 6.1
const WALK_LIMIT := 10.5
const RUN_LIMIT := 5.0
const SPRINT_SETTLE := .55
const STEP_ERROR := .0002
const TEST_OFFSET := .36
const HANDLE_Z := .91
const SETTLE := .22
const CORNER_TIME := .65
const ARRIVAL_SPACE := 1.2
var room = Scene.instantiate()
var failures := 0
signal viewed

func _process(_delta: float) -> void:
	# The actor and lens must be sampled in the same frame after Orbit.
	viewed.emit()

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	process_priority = room.orbit.process_priority+2
	add_child(room)
	room.setup_menu()
	room.save_path = ""
	await _wait(SETTLE)
	await _press(JOY_BUTTON_A)
	var editor = room.party.menu.creator
	if editor:
		await _press(JOY_BUTTON_DPAD_DOWN)
		await _press(JOY_BUTTON_DPAD_DOWN)
		await _press(JOY_BUTTON_A)
	var ready:bool = editor and editor._confirm.has_focus() and not room.party.menu.journal
	_check(ready and editor._review.find_children("*","Label",true,false).any(func(label):
		return "Sleeping Stag" in label.text and "5 Gold" in label.text and "Oak" in label.text),
		"new solo review states the starting balance and lodge")
	if ready:
		await _press(JOY_BUTTON_A)
	await _wait(SETTLE)
	_check(not room.party.menu.is_open() and room.story.coins==Story.START_COIN,"free start")
	_check(room.story.arrival and not room.orbit.assist_outdoors and room.story.room_key==Story.KeyState.CARRIED,
			"manual outdoor camera and first bedroom unlocked")
	await _wallet()
	for id in Story.ROOMS:
		for sprint in [false,true]:
			await _down(id,sprint)
	for sprint in [false,true]:
		await _up(sprint)
	await _guest_landing()
	await _door_alignment()
	await _manual()
	await _stride()
	room.queue_free()
	await _wait(SETTLE)
	print("CAMERA failures: ",failures)
	get_tree().quit(int(failures>0))

func _check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		failures += 1

func _wait(seconds: float) -> void:
	while seconds>0:
		await viewed
		seconds -= get_process_delta_time()

func _button(index: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = index
	e.pressed = down
	Input.parse_input_event(e)

func _press(index: JoyButton) -> void:
	_button(index,true)
	await viewed
	await viewed
	_button(index,false)
	await viewed
	await viewed

func _axis(index: JoyAxis, amount: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = index
	e.axis_value = amount
	Input.parse_input_event(e)

func _wallet() -> void:
	var hud = room.hud
	for scale in [1.0,1.5,.8]:
		get_window().content_scale_factor = scale
		await _wait(.05)
		_check(hud.balance.is_visible_in_tree() and hud.balance.text==Story.Money.wallet(room.story.coins) and
				get_viewport().get_visible_rect().encloses(hud.wallet.get_global_rect()) and
				not hud.wallet.get_global_rect().intersects(hud.top.get_global_rect()),"distinct wallet at scale "+str(scale))
	get_window().content_scale_factor = 1.5
	var saved: int = room.story.coins
	for coins: int in [Story.Goods.MAX_COIN,0]:
		room.story.coins = coins
		room._refresh()
		await _wait(SETTLE)
		_check(hud.balance.text==Story.Money.wallet(coins) and hud.balance.is_visible_in_tree()
				and not hud.wallet.get_global_rect().intersects(hud.top.get_global_rect())
				and (coins!=0 or hud.day_label.visible),"full compact wallet and clear objective at "+str(coins))
	room.story.coins = saved
	room._refresh()
	get_window().content_scale_factor = 1.0
	room.lodge.show_page("desk")
	await _wait(.05)
	_check(hud.balance.is_visible_in_tree() and hud.clock_label.is_visible_in_tree() and hud.top.visible
			and hud.food.is_visible_in_tree() and not hud.wallet.get_global_rect().intersects(hud.panel.get_global_rect()),
			"both panels remain clear of an unpriced innkeeper reply")
	await _press(JOY_BUTTON_B)
	_check(hud.clock_label.visible and not hud.panel.visible,"cancel restores exploration")

func _place_at_door(id: int) -> void:
	var door: Vector3 = room.lodge.house.doors[id]
	var side := 1.0 if door.z<Inn.HALL_Z else -1.0
	room.story.room_id = id
	room.story.room_key = Story.KeyState.CARRIED
	room.actor.velocity = Vector3.ZERO
	room.lodge.place(room,room.story,door+side*Vector3(TEST_OFFSET,0,-HANDLE_Z))
	room.orbit.desired_distance = TEST_ZOOM
	room.orbit._frame(1.0)
	await _wait(.08)

func _down(id: int, sprint: bool) -> void:
	await _place_at_door(id)
	var orbit = room.orbit
	_check(absf(angle_difference(orbit.yaw,room.actor.rotation.y+PI))<ANGLE_ERROR,"initial rear view "+str(id))
	orbit.yaw = PI*.35
	await _press(JOY_BUTTON_A)
	_check(room.open_room==id,"local pad opens bedroom "+str(id))
	_button(JOY_BUTTON_B,sprint)
	_axis(JOY_AXIS_LEFT_Y,-1.0)
	var hall := false
	var stairs := false
	var stable := true
	var timer := 0.0
	while timer<(RUN_LIMIT if sprint else WALK_LIMIT):
		await viewed
		timer += get_process_delta_time()
		var p: Vector3 = room.actor.position
		stable = stable and absf(orbit.distance-TEST_ZOOM)<DISTANCE_ERROR
		if room.lodge.upstairs(p) and room.lodge.bedroom(p)<0 and absf(angle_difference(orbit.yaw,Guide.TO_STAIRS))<ANGLE_ERROR:
			hall = true
		if p.y>0 and p.y<Inn.RISE and absf(angle_difference(orbit.yaw,PI))<ANGLE_ERROR:
			stairs = true
		if stairs and is_zero_approx(p.y) and p.z>Inn.FOOT and absf(angle_difference(orbit.yaw,Guide.ACROSS_HALL))<ANGLE_ERROR:
			break
	_axis(JOY_AXIS_LEFT_Y,0.0)
	_button(JOY_BUTTON_B,false)
	await _wait(SETTLE)
	_check(hall and stairs and is_zero_approx(room.actor.position.y) and room.actor.position.x<Inn.STAIR_X
			and room.actor.position.z>Inn.FOOT and stable and room.hud.balance.is_visible_in_tree(),
			"one forward hold through room %d and down to reception, sprint %s"%[id,sprint])

func _up(sprint: bool) -> void:
	room.actor.velocity = Vector3.ZERO
	room.lodge.place(room,room.story,Vector3(Inn.STAIR_X,0,Inn.FOOT+ARRIVAL_SPACE))
	room.orbit.yaw = 0.0
	room.orbit.desired_distance = TEST_ZOOM
	room.orbit._frame(1)
	_button(JOY_BUTTON_B,sprint)
	_axis(JOY_AXIS_LEFT_Y,-1.0)
	var timer := 0.0
	while timer<RUN_LIMIT:
		await viewed
		timer += get_process_delta_time()
		if room.actor.position.x<Inn.STAIR_LEFT:
			break
	_axis(JOY_AXIS_LEFT_Y,0)
	_button(JOY_BUTTON_B,false)
	await _wait(SETTLE)
	_check(room.lodge.upstairs(room.actor.position) and room.orbit.lodge_camera.returning
			and absf(angle_difference(room.orbit.yaw,Guide.ACROSS_HALL))<ANGLE_ERROR
			and absf(room.orbit.distance-TEST_ZOOM)<DISTANCE_ERROR and "Your room" in room.hud.goal.text,
			"return view and own room hint, sprint "+str(sprint))

func _guest_landing() -> void:
	# Feed the same easing path as a client receiving the last stair update.
	var play := preload("res://room_3d/party_play.gd").new()
	var guest := play.Member.new()
	play.room = room
	play.members[0] = guest
	guest.body = room
	guest.received = true
	var guide = room.orbit.lodge_camera
	var upper := Vector3(Inn.STAIR_X,Inn.RISE,Inn.TOP-Guide.LANDING_INSET)
	room.actor.position = upper
	guide.start(room)
	# A guest can begin losing height slightly before reaching the first
	# step in Z, and keep gaining it just past that same step on return.
	room.actor.position = upper-Vector3.UP*Guide.STEP_CLEARANCE
	guide.advance(room,1.0/Engine.physics_ticks_per_second)
	_check(guide._zone==Guide.Zone.STEPS and not guide.returning,
			"a guest sprint over the upper lip cannot turn back up the stairs")
	guest.position = Vector3(Inn.STAIR_X,0,Inn.FOOT+ARRIVAL_SPACE)
	room.actor.position = Vector3(Inn.STAIR_X,Inn.RISE*.5,(Inn.TOP+Inn.FOOT)*.5)
	room.actor.reset_physics_interpolation()
	room.orbit.lodge_camera.start(room)
	var dt := 1.0/Engine.physics_ticks_per_second
	for tick in ceili(SETTLE/dt):
		play.follow(dt)
		room.orbit.lodge_camera.advance(room,dt)
	_check(room.actor.position.y==0 and absf(angle_difference(room.orbit.pan_goal.x,Guide.ACROSS_HALL))<ANGLE_ERROR,
			"a network guest clears the last stair without waiting for floating-point decay")
	# Corrections between two floors that never pass the staircase should
	# not redirect a guest's next input toward the west wall.
	room.actor.position = Inn.BEDROOM
	room.orbit.lodge_camera.start(room)
	guest.position = Inn.DESK
	for tick in ceili(SETTLE/dt):
		play.follow(dt)
		room.orbit.lodge_camera.advance(room,dt)
	_check(room.orbit.pan_time==room.orbit.PAN_TIME,"a room correction away from the stairs does not trigger the landing turn")
	room.actor.velocity = Vector3.ZERO

func _door_alignment() -> void:
	# A friend's open street door must not consume the upstairs cue.
	await _place_at_door(0)
	room.actor.rotation.y = PI
	room.orbit.yaw = 0
	var before: Vector3 = room.actor.position
	room.passage.opening = true
	await _press(JOY_BUTTON_A)
	await _wait(CORNER_TIME)
	_check(absf(angle_difference(room.actor.rotation.y,0))<ANGLE_ERROR and
			absf(angle_difference(room.orbit.yaw,PI))<ANGLE_ERROR and room.actor.position.is_equal_approx(before),
			"open the bedroom from behind without auto-walking")
	room.passage.opening = false
	room.open_room = -1
	room.actor.position = room.Passage.INSIDE-Vector3.BACK*ARRIVAL_SPACE
	room.actor.rotation.y = PI
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0
	room.orbit._frame(1.0)
	await _wait(SETTLE)
	before = room.actor.position
	await _press(JOY_BUTTON_A)
	await _wait(CORNER_TIME)
	_check(room.passage.opening and absf(angle_difference(room.actor.rotation.y,0))<ANGLE_ERROR
			and absf(angle_difference(room.orbit.yaw,PI))<ANGLE_ERROR and room.actor.position.is_equal_approx(before),
			"see the character's back and the market door swing before walking")
	_axis(JOY_AXIS_LEFT_Y,1.0)
	await _wait(CORNER_TIME)
	_axis(JOY_AXIS_LEFT_Y,0.0)
	await _wait(SETTLE)
	_check(not room.outside and room.actor.position.z<before.z and absf(angle_difference(room.actor.rotation.y,PI))<ANGLE_ERROR,
			"one backward step can leave the open door")
	room.passage.opening = false

func _manual() -> void:
	await _place_at_door(0)
	room.orbit.yaw = PI*.5
	await _press(JOY_BUTTON_A)
	await _wait(.08)
	_axis(JOY_AXIS_RIGHT_X,.91)
	await _wait(.10)
	_axis(JOY_AXIS_RIGHT_X,0.0)
	await _wait(.04)
	var manual: float = room.orbit.yaw
	room.actor.position = Vector3(Inn.FIRST_X,Inn.RISE,Inn.HALL_Z)
	room.actor.reset_physics_interpolation()
	await _wait(Guide.MANUAL_SECONDS+CORNER_TIME)
	_check(absf(angle_difference(manual,room.orbit.yaw))<ANGLE_ERROR,"stick cancels cue without a delayed turn")
	room.orbit._pan_to(PI,deg_to_rad(Guide.DOWN_TILT))
	room.orbit.turn(Vector2(.15,-.06))
	manual = room.orbit.yaw
	await _wait(CORNER_TIME)
	_check(absf(angle_difference(manual,room.orbit.yaw))<ANGLE_ERROR,"mouse cancels a pan")
	var prior := Settings.reduced_motion
	Settings.reduced_motion = true
	await _place_at_door(2)
	await _press(JOY_BUTTON_A)
	_check(is_zero_approx(room.orbit.yaw) and room.orbit.pan_time==room.orbit.PAN_TIME,"reduced motion skips pan")
	Settings.reduced_motion = prior
	room.open_room = -1

func _stride() -> void:
	room._travel(true,false)
	room.actor.position = Vector3(1.5,0,0)
	room.actor.rotation.y = PI*.5
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = -PI*.5
	room.orbit._frame(1)
	_axis(JOY_AXIS_LEFT_Y,-1)
	_button(JOY_BUTTON_B,true)
	await _wait(SPRINT_SETTLE)
	var last: float = room.orbit.lens.position.x
	var last_body: float = room.actor.get_global_transform_interpolated().origin.x
	var peak := 0.0
	var timer := 0.0
	while timer<1.0:
		await viewed
		var dt := get_process_delta_time()
		timer += dt
		var lens: float = room.orbit.lens.position.x
		var body: float = room.actor.get_global_transform_interpolated().origin.x
		var expected: float = room.Model.RUN*dt
		peak = maxf(peak,maxf(absf(lens-last-expected),absf(body-last_body-expected)))
		last = lens
		last_body = body
	_axis(JOY_AXIS_LEFT_Y,0)
	_button(JOY_BUTTON_B,false)
	_check(peak<STEP_ERROR and get_tree().is_physics_interpolation_enabled(),
			"constant sprint, maximum render step error %.3f mm"%(peak*1000.0))
