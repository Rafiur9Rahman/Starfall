extends SceneTree
## Run with --script res://room_3d/dialogue_check.gd in an isolated test profile.
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failed += 1

func _pad(button: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _run() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		push_error("Use a StarfallChecks- temporary profile.")
		quit(2)
		return
	var room = load("res://room_3d/room.tscn").instantiate()
	root.add_child(room)
	room.set_physics_process(false)
	var hud = room.hud
	room.hints.using_pad = false
	room.update_prompts()
	hud._process(6.0)
	check(hud.balance.is_visible_in_tree() and hud.coin_icon.is_visible_in_tree() and
			hud.balance.text==room.Story.Money.wallet(room.story.coins),"Wallet stays visible beyond four seconds")
	hud.notify("A new message")
	room.hints.hide()
	hud.show_page("board",{"line":"Welcome back!","options":[["stay","Take the key"],
			["","Maybe later"],["find_guild","Where’s the guild?"]]})
	check(not hud.top.visible and not hud.toast.visible and not hud.clock_label.visible and
			not hud.bag_hint.visible and hud.balance.is_visible_in_tree(),"Keep only Coin during a conversation")
	check(hud.choices[1].get_node("Shortcut").text == "2","Keyboard reply numbers")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	check(root.gui_get_focus_owner() == hud.choices[1],"Preserve focus on device switch")
	check(hud.cancel.text.begins_with("B") and not hud.choices[0].get_node("Shortcut").visible,
			"Only show the pad prompt on the selected reply")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	check(root.gui_get_focus_owner() == hud.choices[0],"Wrap to first reply")
	await _pad(JOY_BUTTON_B)
	check(not hud.panel.visible and hud.top.visible and hud.wallet.visible and hud.clock_label.visible,"Cancel restores HUD")
	room.story.coins = 0
	room._refresh()
	check(hud.balance.text=="0g  0s  0c" and hud.balance.is_visible_in_tree(),"Empty wallet still has a balance")
	room.hints.hide()
	hud.show_page("mara",{"line":"Guild order   ·   3/5 apples delivered. Look for the basket east of the lodge.\nMorning, did you notice the clerk? See that shuttered stall? It was Mum’s. The ink’s washed off my permit and the bell’s due any minute. Could you help me get a fresh copy?",
			"options":[["order","Give apples",false],["accept","Take the tip   +1 Coin"],
			["gift","Help her for free without asking any money for your trouble"]]})
	check(root.gui_get_focus_owner() == hud.choices[1],"Focus the first enabled reply")
	await _pad(JOY_BUTTON_DPAD_UP)
	check(root.gui_get_focus_owner() == hud.choices[2],"Skip unavailable reply")
	for scale in [1.5,1.0,0.8]:
		root.content_scale_factor = scale
		for frame in 5:
			await process_frame
		check(root.get_visible_rect().encloses(hud.panel.get_global_rect()),"Fit at scale %s"%scale)
		check(hud.balance.is_visible_in_tree() and root.get_visible_rect().encloses(hud.wallet.get_global_rect())
				and not hud.wallet.get_global_rect().intersects(hud.panel.get_global_rect())
				and not hud.weather_label.visible,"Keep balance clear of priced replies at scale %s"%scale)
		check(not hud.speech.get_global_rect().intersects(hud.options.get_global_rect()),
				"Keep long replies clear of dialogue at scale %s"%scale)
	print("Dialogue checks failed: ",failed)
	quit(1 if failed else 0)
