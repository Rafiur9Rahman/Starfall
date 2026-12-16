extends "res://tools/room_audit.gd"
## Staged layout review only. The continuous input walkthrough remains in
## opening_loop_audit. All scale and motion changes are local to this run.
const UI_SCALES := [1.0, 1.5, 0.8, 1.25]
const SETTLE_FRAMES := 28
const INTRO_FRAMES := 175
const MARA := &"mara_venn"

func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	ContentDB.ensure_loaded()
	Settings.reduced_motion = OS.get_cmdline_user_args().has("--reduced-motion")
	var menu: Control = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	for scale_factor in UI_SCALES:
		await _scale_to(scale_factor)
		_check_bounds(menu.get_node("Center/Column"), "menu")
		_expect("new game focused", menu.get_node("%NewGameButton").has_focus(), "focus lost")
		await _snap("title")
	menu.queue_free()
	await _frames(2)
	get_window().content_scale_factor = 1.0
	GameState.new_game(11)
	_root = load("res://scenes/world/game_root.tscn").instantiate()
	add_child(_root)
	await _frames(SETTLE_FRAMES)
	await _snap("arrival")
	await _frames(INTRO_FRAMES)
	await _snap("shop")
	var client := ContentDB.client(MARA)
	var lines := PackedStringArray([client.public_request])
	EventBus.dialogue_requested.emit(lines, client.display_name)
	for scale_factor in UI_SCALES:
		await _scale_to(scale_factor)
		_check_bounds(_root.get_node("Overlays/DialogueBox/Frame"), "dialogue")
		await _snap("dialogue")
	_root.get_node("Overlays/DialogueBox")._advance()
	AppointmentSystem.accept(GameState.campaign, MARA)
	EventBus.build_prophecy_requested.emit(MARA)
	var ledger := _root.get_node("LedgerOverlay")
	for scale_factor in UI_SCALES:
		await _scale_to(scale_factor)
		_check_bounds(ledger.get_node("Root/Frame"), "reading")
		await _snap("reading")
	_report()

func _scale_to(factor: float) -> void:
	get_window().content_scale_factor = factor
	await _frames(SETTLE_FRAMES)

func _check_bounds(node: Control, label: String) -> void:
	var viewport_rect := get_viewport().get_visible_rect()
	_expect("%s fits at %.2f" % [label, get_window().content_scale_factor],
		viewport_rect.encloses(node.get_global_rect()), str(node.get_global_rect()))

func _snap(label: String) -> void:
	await _capture("%s_%d" % [label, roundi(get_window().content_scale_factor * 100)])
