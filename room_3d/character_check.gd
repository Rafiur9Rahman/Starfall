extends Node
## Run in a fresh StarfallChecks- temporary profile only.
const Room := preload("res://room_3d/room.tscn")
const Motion := preload("res://room_3d/character_motion_check.gd")
const Looks := preload("res://room_3d/character_look.gd")
var failed := false
var room
var menu
var capture := false

func verify(ok: bool, message: String) -> void:
	print("PASS " if ok else "FAIL ", message)
	failed = failed or not ok

func _ready() -> void:
	var folder := ProjectSettings.globalize_path("user://")
	if not folder.contains("/StarfallChecks-") or FileAccess.file_exists(Looks.FILE):
		print("Use a clean, temporary StarfallChecks- profile.")
		get_tree().quit(2)
		return
	print("Output ",folder)
	capture = "--capture" in OS.get_cmdline_user_args()
	room = Room.instantiate()
	add_child(room)
	await get_tree().physics_frame
	if not capture:
		await Motion.run(room,verify)
	room.lodge.frame_title()
	room.setup_menu()
	menu = room.party.menu
	await _title()
	await pad(JOY_BUTTON_A)
	verify(menu.creator != null,"controller opened creator")
	if not menu.creator:
		get_tree().quit(1)
		return
	var editor = menu.creator
	var tile:Vector2i = editor.stage.TILE
	verify(editor.find_children("*","SubViewport",true,false).size()==1 and editor.stage.cards.get_size()==Vector2(tile.x*Looks.PRESETS.size(),tile.y),"one live studio and a portrait for each preset")
	verify(editor.draft == Looks.fallback(0),"first launch keeps original Nightfall")
	await shot("nightfall")
	for i in Looks.PRESETS.size():
		await click(editor._cards[i])
		verify(editor.draft == Looks.preset(i) and Looks.valid(editor.draft),"quick pick "+Looks.PRESETS[i])
		await shot("preset"+str(i))
	editor._cards[0].pressed.emit()
	editor._cards[0].grab_focus()
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_A)
	verify(editor.draft == Looks.preset(1),"D-pad selects Tidekeeper")
	await pad(JOY_BUTTON_DPAD_UP)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_A)
	verify(editor._custom.visible,"controller opened Customise")
	for i in 3:
		await pad(JOY_BUTTON_DPAD_LEFT)
	verify(editor.draft.outfit == 6,"controller equipped hoodie")
	await shot("hoodie")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	verify(editor.draft.outfit == 7,"controller equipped armour")
	for i in range(1,editor.ROWS.size()):
		var key: String = editor.ROWS[i]
		var old: int = editor.draft[key]
		await pad(JOY_BUTTON_DPAD_DOWN)
		await pad(JOY_BUTTON_DPAD_RIGHT)
		verify(editor.draft[key] == (old+1)%Looks.OPTIONS[key].size(),"changed "+key)
	await shot("armour")
	var angle: float = editor.stage.yaw
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	await pad(JOY_BUTTON_X)
	await pad(JOY_BUTTON_X)
	verify(editor.stage.yaw > angle and editor.stage.pose == 2,"turn and run preview")
	await shot("running")
	await pad(JOY_BUTTON_B)
	verify(editor._picks.visible,"B returns to starting looks")
	await pad(JOY_BUTTON_B)
	verify(not menu.creator and not FileAccess.file_exists(Looks.FILE) and room.look == Looks.fallback(0),"cancel discards edits")
	await _edit_coop()
	editor = menu.creator
	await click(editor._cards[4])
	await click(editor._name)
	await key(KEY_R,82)
	await key(KEY_O,111)
	await key(KEY_ENTER)
	verify(editor.draft.name == "Ro" and not editor._keyboard,"type a name and confirm with Enter")
	await click(editor._save)
	verify(menu.creator == null and room.look.preset == 4 and room.look.name == "Ro" and
			room.look == Looks.load_player(),"save directly from a starting card")
	verify(menu._page==menu.Page.SETTINGS and menu._coop_look.has_focus(),"co-op look returns one layer to settings")
	await pad(JOY_BUTTON_B)
	verify(menu._page==menu.Page.HOME,"settings back goes home")
	await _edit_coop()
	editor = menu.creator
	await pad(JOY_BUTTON_DPAD_UP)
	await pad(JOY_BUTTON_DPAD_UP)
	await pad(JOY_BUTTON_DPAD_UP)
	await pad(JOY_BUTTON_A)
	verify(editor._keyboard != null,"opened name pad")
	await shot("keyboard")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_A)
	for i in 4:
		await pad(JOY_BUTTON_DPAD_DOWN)
	for i in 4:
		await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_A)
	verify(not editor._keyboard and editor.draft.name == "Ab","named with gamepad")
	if editor._keyboard:
		editor.back()
	editor._cards[3].pressed.emit()
	verify(editor.draft.name == "Ab","preset keeps a chosen name")
	editor._switch(true)
	for i in 3:
		editor._step(0,1)
	var chosen: Dictionary = editor.draft.duplicate()
	for i in 5:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	verify(menu.creator == null and room.look == chosen and Looks.load_player() == chosen,"saved and applied hoodie")
	await _settle_menu()
	verify(room.actor.position.is_equal_approx(room.lodge.TITLE_MARK) and room.model.is_visible_in_tree(),
			"new outfit returns to a live portrait")
	await shot("new-look")
	verify(Looks.save(Looks.preset(4)) == OK and Looks.load_player() == Looks.preset(4),"replace existing profile")
	var bad := Looks.preset(1)
	bad.dye = -1
	verify(Looks.save(bad) != OK and Looks.load_player() == Looks.preset(4),"bad input leaves previous profile intact")
	var invalid := ConfigFile.new()
	invalid.set_value("character","version",Looks.VERSION)
	invalid.set_value("character","look",bad)
	invalid.save(Looks.FILE)
	verify(Looks.load_player() == Looks.fallback(0),"corrupt catalogue ID falls back to Nightfall")
	verify(not Looks.valid_name("bad\nname") and not Looks.valid_name("[]") and not Looks.valid_name("   "),"reject unsafe names")
	verify(Looks.valid_name("Amélie") and Looks.valid_name("نور") and not Looks.valid_name("A".repeat(Looks.MAX_NAME+1)),"name alphabet and length")
	print("CHARACTER failures: ",int(failed))
	get_tree().quit(int(failed))

func _edit_coop() -> void:
	for step in 3:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	for step in 4:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	verify(get_viewport().gui_get_focus_owner()==menu._coop_look,"settings offer a separate co-op look")
	await pad(JOY_BUTTON_A)

func _title() -> void:
	var clock: float = room.world_time.seconds
	await _settle_menu()
	var solo := get_viewport().gui_get_focus_owner() as Button
	verify(solo!=null and solo.text=="New Game" and "Create a character" in solo.get_child(0).text,
			"new local player sees the lodge invitation")
	var lens: Camera3D = room.orbit.lens
	var face := lens.unproject_position(room.actor.position+Vector3.UP*room.orbit.HEAD)
	verify(face.x > menu._column.get_global_rect().end.x and get_viewport().get_visible_rect().has_point(face),
			"traveller is beside the title buttons")
	await shot("home")
	await _title_options()
	var window := get_window()
	var scale := window.content_scale_factor
	window.content_scale_factor = 1.5
	await _settle_menu()
	menu.set_saved_world(true,"192.168.1.17",true)
	menu.show_home("Couldn't read the co-op world or its backup. Both files have been preserved.")
	await _settle_menu()
	solo = get_viewport().gui_get_focus_owner() as Button
	verify(solo.text=="Continue Game" and "Choose" in solo.get_child(0).text,
			"returning solo sees Continue even with a hosting warning")
	_menu_fits("return and connection message")
	await shot("return-large")
	await _title_options()
	window.content_scale_factor = scale
	await _settle_menu()
	menu.set_saved_world(false,"",false)
	menu.show_home()
	await _settle_menu()
	verify(room.world_time.seconds==clock and not FileAccess.file_exists(room.Story.SAVE),
			"the title neither advances time nor writes a game")

func _settle_menu() -> void:
	for frame in 4:
		await get_tree().process_frame

func _menu_fits(label: String) -> void:
	verify(get_viewport().get_visible_rect().grow(1).encloses(menu._column.get_global_rect()),label+" fits")

func _title_options() -> void:
	for step in (4 if menu._has_solo else 3):
		await pad(JOY_BUTTON_DPAD_DOWN)
	var focus := get_viewport().gui_get_focus_owner() as Button
	verify(focus.text=="Settings","D-pad down keeps Quit out of the join path")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	verify(get_viewport().gui_get_focus_owner().text=="About Starfall","right reaches About on the title")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	verify(get_viewport().gui_get_focus_owner().text=="Quit","right selects Quit on the title")
	await pad(JOY_BUTTON_DPAD_LEFT)
	await pad(JOY_BUTTON_DPAD_LEFT)
	await pad(JOY_BUTTON_A)
	await _settle_menu()
	_menu_fits("view and sound")
	for step in 3:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	verify(get_viewport().gui_get_focus_owner()==menu._display,"pad reaches fullscreen")
	if capture:
		var size := get_window().size
		await pad(JOY_BUTTON_A)
		await _settle_menu()
		verify(get_window().mode==Window.MODE_FULLSCREEN and Settings.fullscreen and menu._display.text.ends_with("On"),
				"controller enters fullscreen")
		await shot("settings-full")
		await key(KEY_F11,0)
		await _settle_menu()
		verify(get_window().mode==Window.MODE_WINDOWED and get_window().size==size and not Settings.fullscreen and
				menu._display.text.ends_with("Off"),"F11 restores the original window and updates the button")
	await pad(JOY_BUTTON_DPAD_LEFT)
	await pad(JOY_BUTTON_DPAD_DOWN)
	verify(get_viewport().gui_get_focus_owner()==menu._motion,"pad reaches Reduce motion")
	await pad(JOY_BUTTON_A)
	verify(Settings.reduced_motion and room.town.weather._river.get_shader_parameter("flow")==0.0,
			"turning on Reduce motion updates the paused town")
	await pad(JOY_BUTTON_A)
	verify(not Settings.reduced_motion and room.town.weather._river.get_shader_parameter("flow")==1.0,
			"turning motion back on restores water")
	await pad(JOY_BUTTON_B)
	await _settle_menu()

func click(button: Button) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.pressed = down
		get_viewport().push_input(event,true)
		await get_tree().process_frame

func key(code: Key, unicode := 0) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.unicode = unicode
		event.pressed = down
		get_viewport().push_input(event,true)
		await get_tree().process_frame

func pad(button: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame

func shot(id: String) -> void:
	if not capture:
		return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	verify(image.save_png("user://"+id+".png") == OK,"captured "+id)
