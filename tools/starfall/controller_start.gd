extends SceneTree
## No fixture placements. Open the project's actual title, play through
## a free visit using only controller events, then restart with Continue.
const PAD := 1 # A replacement controller need not have device number zero.
const STARTUP_TICKS := 12
const MENU_TICKS := 15
const ARRIVAL_TICKS := 26
const EQUIP_TICKS := 51
const FORWARD_TICKS := 180
const STOP_LEAD := .1
const STOP_EPS := .12
const TAP_PAUSE := 14
const REMAINING_AFTER_COMBO := 26
const TRIGGER_PRESS := .89
const MENU_STEPS := 5
const FIRST_VISIT := "Check out & visit the training yard"
const BUTTON_TICKS := 2
const DRAW_TICKS := 112
const RELEASE_TICKS := 120
const FINISH_TICKS := 180
var failures := 0
var scene

func _initialize() -> void:
	call_deferred("_start")

func _tick(count:int) -> void:
	for i in count:
		await process_frame

func _test(ok:bool,what:String) -> bool:
	if ok:
		print("PASS ",what)
	else:
		failures += 1
		push_error("Controller start: "+what)
	return ok

func _button(id:JoyButton) -> void:
	for down in [true,false]:
		var e := InputEventJoypadButton.new()
		e.device = PAD
		e.button_index = id
		e.pressed = down
		Input.parse_input_event(e)
		await _tick(BUTTON_TICKS)

func _axis(id:JoyAxis,value:float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = id
	e.device = PAD
	e.axis_value = value
	Input.parse_input_event(e)
	await _tick(BUTTON_TICKS)

func _start() -> void:
	var data := OS.get_user_data_dir().replace("\\","/")
	if not data.contains("/StarfallChecks-") or not data.ends_with("/Starfall North Bridge playtest"):
		push_error("Use a temporary private playtest profile.")
		quit(2)
		return
	var resume := "--resume" in OS.get_cmdline_user_args()
	var main:String = ProjectSettings.get_setting("application/run/main_scene")
	if change_scene_to_file(main)!=OK:
		quit(2)
		return
	await scene_changed
	scene = current_scene
	await _tick(STARTUP_TICKS)
	await _play(resume)
	print("CONTROLLER START failures: ",failures)
	quit(int(failures!=0))

func _play(resume:bool) -> void:
	var home := root.gui_get_focus_owner()
	var title := "Continue Saved Game" if resume else "New Game"
	if not _test(scene.scene_file_path=="res://room_3d/room.tscn" and home is Button and title in home.text,
			"actual main scene focused "+title):
		return
	await _button(JOY_BUTTON_A)
	if resume:
		await _button(JOY_BUTTON_A)
	else:
		if not _test(scene.party.menu.creator!=null and not scene._solo_running,"New Game opens character"):
			return
		await _button(JOY_BUTTON_DPAD_DOWN)
		await _button(JOY_BUTTON_DPAD_DOWN)
		await _button(JOY_BUTTON_A)
		if not _test(scene.party.menu.journal!=null and not scene._solo_running,"origin preview"):
			return
		await _button(JOY_BUTTON_A)
		await _button(JOY_BUTTON_A)
	await _tick(MENU_TICKS)
	if not _test(scene._solo_running and not scene.party.menu.is_open(),"controller reaches solo play"):
		return
	var game = scene.training
	if resume:
		var f = game.mine()
		if not _test(scene.outside and f and f.gear==game.Fighter.NONE and game.prefer_box,
				"real Continue restored yard and preference with no loan"):
			return
		await _button(JOY_BUTTON_DPAD_RIGHT)
		await _tick(EQUIP_TICKS)
		_test(f.gear==game.Fighter.BOW and f.item_box,"chosen bow carry loaded automatically")
		return
	await _button(JOY_BUTTON_START)
	for i in MENU_STEPS:
		await _button(JOY_BUTTON_DPAD_DOWN)
	var focus := root.gui_get_focus_owner()
	if not _test(focus is Button and FIRST_VISIT in focus.text,"five steps to the shortcut with a checkout warning"):
		return
	await _button(JOY_BUTTON_A)
	await _tick(ARRIVAL_TICKS)
	if not _test(scene.outside and game.mine()!=null and game.panel.visible,"arrived from the title and register"):
		return
	_test(scene.story.room_key==scene.lodge.KEY.RETURNED and not scene.story.checkout_due,"shortcut returned the first room key")
	var field = game.field
	for key in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN]:
		await _button(key)
		await _tick(EQUIP_TICKS)
		await _axis(JOY_AXIS_TRIGGER_LEFT,TRIGGER_PRESS)
		await _axis(JOY_AXIS_TRIGGER_RIGHT,TRIGGER_PRESS)
		await _tick(DRAW_TICKS)
		var hits:int = field.hits
		await _axis(JOY_AXIS_TRIGGER_RIGHT,0.)
		await _tick(RELEASE_TICKS)
		await _axis(JOY_AXIS_TRIGGER_LEFT,0.)
		_test(field.hits==hits+1 and field.last.subject==game.Field.POST and field.last.kind==game.mine().gear,
				"aimed at red from arrival and landed "+("arrow" if key==JOY_BUTTON_DPAD_RIGHT else "bolt"))
	await _button(JOY_BUTTON_X)
	await _button(JOY_BUTTON_DPAD_UP)
	var mark:float = game.Yard.POSTS[0].y+game.Yard.LINE
	await _axis(JOY_AXIS_LEFT_Y,-1.)
	for i in FORWARD_TICKS:
		if scene.actor.position.z<=mark+STOP_LEAD:
			break
		await _tick(1)
	await _axis(JOY_AXIS_LEFT_Y,0.)
	await _tick(MENU_TICKS)
	_test(absf(scene.actor.position.z-mark)<STOP_EPS,"walked onto the white mark")
	var before:int = field.hits
	for i in 3:
		await _axis(JOY_AXIS_TRIGGER_RIGHT,TRIGGER_PRESS)
		await _axis(JOY_AXIS_TRIGGER_RIGHT,0.)
		await _tick(TAP_PAUSE)
	await _tick(FINISH_TICKS)
	_test(field.hits==before+3 and field.yard.hp[0]==REMAINING_AFTER_COMBO,"three taps gave three real contacts")
	await _button(JOY_BUTTON_DPAD_RIGHT)
	await _tick(EQUIP_TICKS)
	await _button(JOY_BUTTON_DPAD_RIGHT)
	await _tick(EQUIP_TICKS)
	_test(game.prefer_box and game.mine().item_box,"changed bow carry on the pad")
