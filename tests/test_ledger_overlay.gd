extends RefCounted
## M12: the ledger overlay opens the right panel per route, holds a menu lock,
## and restores control on close. Runs in the scene tree (needs nodes).

var failures: Array[String] = []

func run() -> Array[String]:
	failures.clear()
	ContentDB.ensure_loaded()
	GameState.new_game(1)
	ExplorationSystem.reset()
	await _each_route_opens_its_panel()
	await _close_restores_control()
	await _reading_starts_with_keyboard_focus()
	GameState.reset()
	return failures

func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)

func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _mount() -> CanvasLayer:
	var o: CanvasLayer = load("res://scenes/shared/ledger_overlay.tscn").instantiate()
	# The first suite call can still be inside the runner's _ready(). Mount at
	# idle and await real readiness so assertions cannot pass on an orphan panel.
	_tree().root.add_child.call_deferred(o)
	await o.ready
	_check(o.is_inside_tree(), "ledger test fixture failed to mount")
	return o

func _panel_name(o: CanvasLayer) -> String:
	var area := o.get_node("Root/Frame/Column/ContextArea")
	return area.get_child(0).name if area.get_child_count() > 0 else ""

func _each_route_opens_its_panel() -> void:
	var expected := {
		&"appointments": "AppointmentsPanel",
		&"prophecies": "PropheciesPanel",
		&"city": "OperationsPanel",
		&"company": "CompanyPanel",
		&"archive": "ArchivePanel",
	}
	for route in expected:
		ExplorationSystem.reset()
		var o := await _mount()
		o.open(route)
		await _tree().process_frame
		_check(_panel_name(o) == expected[route],
			"route %s opened '%s', expected %s" % [route, _panel_name(o), expected[route]])
		_check(ExplorationSystem.held_tags().has(&"menu"), "route %s did not hold a menu lock" % route)
		_check(_tree().root.gui_get_focus_owner() == o.get_node("%" + String(route).capitalize() + "Tab"),
			"route %s did not establish keyboard focus" % route)
		o.close()
		await _tree().process_frame

func _close_restores_control() -> void:
	ExplorationSystem.reset()
	var o := await _mount()
	o.open(&"company")
	await _tree().process_frame
	_check(ExplorationSystem.is_locked(), "ledger should lock movement while open")
	o.close()
	await _tree().process_frame
	_check(not ExplorationSystem.is_locked(), "closing the ledger must restore control")
	_check(not is_instance_valid(o) or o.is_queued_for_deletion(), "ledger overlay should free itself on close")

func _reading_starts_with_keyboard_focus() -> void:
	var overlay := await _mount()
	overlay.open_builder(&"mara_venn")
	await _tree().process_frame
	var builder := overlay.find_child("ProphecyBuilderPanel", true, false)
	_check(builder != null, "reading panel did not mount")
	if builder != null:
		_check(_tree().root.gui_get_focus_owner() == builder.get_node("%TemplateOption"),
			"reading did not focus its template control")
	overlay.close()
	await _tree().process_frame
