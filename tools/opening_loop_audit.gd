extends "res://tools/room_audit.gd"
## Continuous opening-room walkthrough. Reuses the room audit's input-driven
## walker, but never stages/teleports actors or calls gameplay interactions.
## UI buttons are reached with ui_focus_next and activated with ui_accept.
const CLIENT_WAIT_FRAMES := 900
const TRANSITION_FRAMES := 90
const FOCUS_STEPS := 80
const PRESENTATION_FRAMES := 20

func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	ContentDB.ensure_loaded()
	GameState.new_game(11)
	GameState.campaign.flags["shop_open"] = false
	_root = load("res://scenes/world/game_root.tscn").instantiate()
	get_tree().root.add_child.call_deferred(_root)
	await _frames(25)
	_player = _root.get_node("Stage/World/Player")
	_room = _root.get_node("Stage/World").get_child(0)
	await _opening()
	_report()

func _opening() -> void:
	var sign: Interactable
	for child in _room.get_children():
		if child is Interactable and child.kind == "toggle_shop":
			sign = child
	if sign == null:
		_fail("opening: sign exists", "missing toggle_shop")
		return
	if not await _walk_check(sign.position + Vector2(0, -16), "opening: walk to sign"):
		return
	await _face(&"move_down")
	_expect("opening: probe names the sign", _player.current_target() == sign,
		"found %s" % _describe(_player.current_target()))
	await _key(&"interact")
	_expect("opening: input opens shop", bool(GameState.campaign.flags["shop_open"]), "sign did not open")
	var hint: Label = _root.get_node("Overlays/InteractionPrompt").find_child("Label", true, false)
	_expect("opening: sign hint updates without moving", hint.text.contains("CLOSED"), hint.text)
	await _capture("loop_01_shop_open")
	var mara: ClientActor
	for child in _room.get_children():
		if child is ClientActor and child.client_id == &"mara_venn":
			mara = child
	if mara == null:
		_fail("opening: Mara arrives", "no Mara after sign interaction")
		return
	if not await _wait_client(mara, ClientActor.St.WAITING):
		return
	if not await _walk_check(mara.position + Vector2(0, 22), "opening: walk to waiting Mara"):
		return
	await _face(&"move_up")
	var target: Node = _player.current_target()
	_expect("opening: occupied chair offers conversation", target != null and
		_describe(target) == "Speak to Mara Venn", "found %s" % _describe(target))
	await _key(&"interact")
	var dialogue: Control = _root.get_node("Overlays/DialogueBox")
	_expect("opening: input greets Mara", dialogue.visible, "dialogue did not open")
	await _frames(PRESENTATION_FRAMES)
	await _capture("loop_02_greeting")
	if not dialogue.visible:
		return
	await _key(&"interact")
	if not await _wait_client(mara, ClientActor.St.CONSULTING):
		return
	var ledger: Node = _root.get_node_or_null("LedgerOverlay")
	_expect("opening: reading opens", ledger != null, "no reading overlay")
	if ledger == null:
		return
	await _key(&"pause_menu")
	_expect("opening: closing reading frees movement", not ExplorationSystem.is_locked(), "lock remained")
	var seat := _seat_at(_room.ORACLE_DESK_SEAT)
	if not await _walk_check(seat.position + seat.exit_offset, "opening: reach owner chair during visit"):
		return
	await _face(&"move_right")
	await _key(&"interact")
	_expect("opening: input sits at owner desk", _player.is_seated(), "did not sit")
	await _capture("loop_03_oracle_and_client")
	_expect("desk work: seated hint advertises work", hint.text.contains("Work at desk"), hint.text)
	await _key(&"desk_work")
	ledger = _root.get_node_or_null("LedgerOverlay")
	_expect("desk work: opens reading ledger", ledger != null and _button_text(ledger, "Read the cards") != null,
		"no accepted reading in seated ledger")
	_expect("desk work: player remains in chair", _player.is_seated(), "work action stood player up")
	await _capture("loop_07_seated_work")
	if ledger != null:
		await _key(&"pause_menu")
	_expect("desk work: close restores seated control", _player.is_seated() and not ExplorationSystem.is_locked(),
		"closing work lost seat or retained lock")
	await _key(&"interact")
	_expect("opening: input stands from owner desk", not _player.is_seated(), "remained seated")
	# Resume the accepted reading through the appointment book, not a system call.
	if not await _walk_check(Vector2(200, 122), "opening: reach appointment book"):
		return
	await _face(&"move_up")
	await _key(&"interact")
	ledger = _root.get_node_or_null("LedgerOverlay")
	_expect("opening: appointment book opens", ledger != null, "no appointment ledger")
	if ledger == null:
		return
	await _capture("loop_04_resume_reading")
	_expect("opening: ledger hides world hint", not hint.visible, "hint visible behind menu")
	await _key(&"pause_menu")
	_expect("opening: closing ledger restores hint without moving",
		hint.visible and hint.text.contains("appointment book"), hint.text)
	await _key(&"interact")
	ledger = _root.get_node_or_null("LedgerOverlay")
	if ledger == null:
		_fail("opening: appointment book reopens", "no ledger after second interaction")
		return
	await _button(ledger.get_node("%PropheciesTab"))
	var read_button := _button_text(ledger, "Read the cards")
	if read_button == null:
		_fail("opening: resume reading offered", "missing Read the cards button")
		return
	await _button(read_button)
	var builder: Node = ledger.find_child("ProphecyBuilderPanel", true, false)
	if builder == null:
		_fail("opening: reading resumes", "no builder panel")
		return
	await _button(builder.get_node("%DeadlineRow").get_child(0))
	await _button(builder.get_node("%ConfidenceRow").get_child(0))
	var seal: Button = builder.get_node("%SealButton")
	_expect("opening: chosen reading can be sealed", not seal.disabled, "seal disabled")
	await _capture("loop_08_ready_to_seal")
	await _button(seal)
	_expect("opening: UI seals one prophecy", GameState.campaign.prophecies.size() == 1, "prophecy not recorded")
	_expect("opening: client reaction is not covered by ledger",
		dialogue.visible and _root.get_node_or_null("LedgerOverlay") == null,
		"reaction missing or hidden behind ledger")
	await _frames(PRESENTATION_FRAMES)
	await _capture("loop_05_sealed_reading")
	if dialogue.visible:
		await _key(&"interact")
	if _root.get_node_or_null("LedgerOverlay") != null:
		await _key(&"pause_menu")
	for tick in CLIENT_WAIT_FRAMES:
		if not is_instance_valid(mara):
			break
		await _physics(1)
	_expect("opening: Mara leaves after reading", not is_instance_valid(mara), "client did not leave")
	_expect("opening: visit leaves no movement lock", not ExplorationSystem.is_locked(), "lock remained")
	await _door_round_trips()

func _door_round_trips() -> void:
	if not await _walk_check(_room.back_room_door_world() + Vector2(0, 18), "doors: walk to archive threshold"):
		return
	await _face(&"move_up")
	await _key(&"interact")
	await _frames(TRANSITION_FRAMES)
	_expect("doors: archive entered", ExplorationSystem.current_location == &"back_room", "wrong room")
	_expect("doors: shop depth cleared in archive", _player.get_node("Sprite2D").z_index == 0, "shop depth leaked")
	if ExplorationSystem.current_location != &"back_room":
		return
	await _face(&"move_right")
	await _key(&"interact")
	await _frames(TRANSITION_FRAMES)
	_expect("doors: returned from archive", ExplorationSystem.current_location == ROOM, "wrong room")
	if ExplorationSystem.current_location != ROOM:
		return
	_room = _root.get_node("Stage/World").get_child(0)
	_expect("doors: shop depth restored", _player.get_node("Sprite2D").z_index > 0, "depth missing")
	if not await _walk_check(Vector2(168, 194), "doors: walk to front threshold"):
		return
	await _face(&"move_down")
	await _key(&"interact")
	await _frames(TRANSITION_FRAMES)
	_expect("doors: market threshold entered", ExplorationSystem.current_location == &"lantern_market", "wrong room")
	_expect("doors: shop depth cleared outside", _player.get_node("Sprite2D").z_index == 0, "shop depth leaked")
	if ExplorationSystem.current_location != &"lantern_market":
		return
	await _face(&"move_up")
	await _key(&"interact")
	await _frames(TRANSITION_FRAMES)
	_expect("doors: returned through front door", ExplorationSystem.current_location == ROOM, "wrong room")
	_expect("doors: return leaves movement free", not ExplorationSystem.is_locked(), "lock remained")
	await _capture("loop_06_returned_to_shop")

func _button(button: Button) -> void:
	# Do not assign focus in the audit: the runtime must establish it and normal
	# keyboard traversal must reach every control used in the opening visit.
	for step in FOCUS_STEPS:
		if get_viewport().gui_get_focus_owner() == button:
			await _key(&"ui_accept")
			await _frames(4)
			return
		await _key(&"ui_focus_next")
	_fail("keyboard: reach %s" % button.text, "focus traversal could not reach button")

func _button_text(parent: Node, label: String) -> Button:
	for button in parent.find_children("", "Button", true, false):
		if button.text == label:
			return button
	return null

func _walk_check(point: Vector2, label: String) -> bool:
	var result := await _walk_to(point)
	_expect(label, result["ok"], result["why"])
	return result["ok"]

func _wait_client(client: ClientActor, state: int) -> bool:
	for tick in CLIENT_WAIT_FRAMES:
		if client.state == state:
			_expect("opening: Mara reaches %s" % ClientActor.NAMES[state], true, "")
			return true
		await _physics(1)
	_fail("opening: Mara reaches %s" % ClientActor.NAMES[state], "stopped at %s" % client.position)
	return false

func _face(action: StringName) -> void:
	Input.action_press(action)
	await _physics(2)
	Input.action_release(action)
	await _physics(3)

func _key(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)
	event = InputEventAction.new()
	event.action = action
	event.pressed = false
	Input.parse_input_event(event)
	await _physics(4)
