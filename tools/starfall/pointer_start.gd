extends "controller_start.gd"
## Companion to the headless pad route. Mouse capture needs a window.
## The inherited launch checks for a disposable playtest directory and
## enters the real main scene. No simulated character placements.
const GUARD_TICKS := 42
const OVERLAY_TICKS := 35

func _key(id:Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = id
		event.physical_keycode = id
		event.pressed = pressed
		Input.parse_input_event(event)
		await _tick(BUTTON_TICKS)

func _mouse(id:MouseButton,pressed:bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = id
	event.pressed = pressed
	event.position = root.get_visible_rect().get_center()
	event.global_position = event.position
	Input.parse_input_event(event)
	await _tick(BUTTON_TICKS)

func _play(_resume:bool) -> void:
	if not _test(DisplayServer.get_name()!="headless" and scene.scene_file_path==OPENING and scene.menu==null,
			"graphical main scene in extracted game data"):
		return
	await _mouse(MOUSE_BUTTON_LEFT,true)
	await _mouse(MOUSE_BUTTON_LEFT,false)
	if not _test(scene.menu!=null and scene.menu.creator==null,"click dismisses only the film"):
		return
	await _key(KEY_ENTER)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	if not _test(scene.menu.creator!=null and scene.menu.creator._save.has_focus(),"Escape returns to the character"):
		return
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	if not await _await_room():
		return
	if not _test(scene._solo_running and not scene.hud.panel.visible,"keyboard confirms Adventurer"):
		return
	await _key(KEY_F2)
	for i in MENU_STEPS:
		await _key(KEY_DOWN)
	var focus := root.gui_get_focus_owner()
	if not _test(focus is Button and FIRST_VISIT in focus.text,"keyboard reaches shortcut without checkout"):
		return
	await _key(KEY_ENTER)
	await _tick(ARRIVAL_TICKS)
	var game = scene.training
	var f = game.mine()
	if not _test(scene.outside and f!=null and game.panel.visible,"keyboard visit to the yard"):
		return
	var field = game.field
	var hits:int = field.hits
	await _key(KEY_3)
	await _tick(EQUIP_TICKS)
	await _key(KEY_ESCAPE)
	_test(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE and scene.party.menu.is_open(),"Escape pauses and unlocks the mouse")
	await _mouse(MOUSE_BUTTON_LEFT,true)
	await _mouse(MOUSE_BUTTON_LEFT,false)
	await _tick(DRAW_TICKS)
	_test(scene.party.menu.is_open() and not f.held and field.hits==hits,"click over the dimmed world stays in the menu")
	await _key(KEY_ESCAPE)
	_test(not scene.party.menu.is_open() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not f.held and f.shot.is_empty()
			and field.hits==hits and f.state==game.Fighter.State.REST,"capture click is harmless")
	await _mouse(MOUSE_BUTTON_RIGHT,true)
	await _mouse(MOUSE_BUTTON_LEFT,true)
	await _tick(DRAW_TICKS)
	_test(f.state==game.Fighter.State.HELD and f.aiming and not scene.hints.using_pad,
			"keyboard guide, captured right aim and held left charge")
	await _mouse(MOUSE_BUTTON_LEFT,false)
	await _mouse(MOUSE_BUTTON_RIGHT,false)
	await _tick(RELEASE_TICKS)
	_test(field.hits==hits+1 and f.shot.is_empty() and field.last.subject==game.Field.POST,
			"mouse release casts once into the red target")
	await _key(KEY_1)
	await _tick(EQUIP_TICKS)
	await _mouse(MOUSE_BUTTON_RIGHT,true)
	await _tick(GUARD_TICKS)
	_test(f.guarded(),"captured right button raises the shield")
	await _mouse(MOUSE_BUTTON_RIGHT,false)
	await _tick(GUARD_TICKS)
	_test(not f.guarded(),"releasing right drops the guard")
	await _key(KEY_M)
	await _tick(OVERLAY_TICKS)
	_test(scene.atlas.visible,"M opens the map")
	await _mouse(MOUSE_BUTTON_LEFT,true)
	await _mouse(MOUSE_BUTTON_LEFT,false)
	await _key(KEY_ESCAPE)
	await _tick(OVERLAY_TICKS)
	_test(not scene.atlas.visible and f.state==game.Fighter.State.REST and not f.held,
			"map click never attacks")
	await _key(KEY_I)
	await _tick(OVERLAY_TICKS)
	_test(scene.bag.is_open(),"I opens Item Box")
	await _mouse(MOUSE_BUTTON_RIGHT,true)
	await _mouse(MOUSE_BUTTON_RIGHT,false)
	await _key(KEY_ESCAPE)
	await _tick(OVERLAY_TICKS)
	_test(not scene.bag.is_open() and not f.aiming and not f.guarded(),
			"Item Box mouse events cannot guard")
