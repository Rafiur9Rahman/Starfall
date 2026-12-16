extends CanvasLayer
## The ledger: a parchment overlay with the five diegetic tabs, hosting the
## existing management panels unchanged. Opened by walking to a shop object.
## Holds a &"menu" movement lock while open; frees itself on close.

const APPOINTMENTS_PANEL := preload("res://scenes/appointment/appointments_panel.tscn")
const PROPHECIES_PANEL := preload("res://scenes/prophecy_builder/prophecies_panel.tscn")
const PROPHECY_BUILDER := preload("res://scenes/prophecy_builder/prophecy_builder_panel.tscn")
const READING_THEME := preload("res://data/theme/reading_theme.tres")
const READING_INSET := Vector2(0.025, 0.035)
const OPERATIONS_PANEL := preload("res://scenes/operations/operations_panel.tscn")
const COMPANY_PANEL := preload("res://scenes/company/company_panel.tscn")
const ARCHIVE_PANEL := preload("res://scenes/archive/archive_panel.tscn")
const TABS: Array[StringName] = [&"appointments", &"prophecies", &"city", &"company", &"archive"]

var _open := false
var _ledger_inset: Vector2

func _ready() -> void:
	_ledger_inset = $Root/Frame.position
	%Root.resized.connect(_fit_reading)
	for t in TABS:
		_tab_button(t).pressed.connect(_show_tab.bind(t))
	%CloseButton.pressed.connect(close)
	Fx.fade_in(%Root, 0.12)

func open(route: StringName) -> void:
	_lock()
	_show_tab(route if TABS.has(route) else &"appointments")

func open_builder(client_id: StringName) -> void:
	_lock()
	_open_builder(client_id)

func _lock() -> void:
	if not _open:
		_open = true
		ExplorationSystem.push_lock(&"menu")

func close() -> void:
	if _open:
		_open = false
		ExplorationSystem.pop_lock(&"menu")
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause_menu"):
		close()
		get_viewport().set_input_as_handled()

func _tab_button(t: StringName) -> Button:
	return get_node("%" + String(t).capitalize() + "Tab")

func _show_tab(t: StringName) -> void:
	if $Root/Frame.theme == READING_THEME:
		$Root/Frame.theme = null
		%Title.theme_type_variation = &""
		_set_inset(_ledger_inset)
	for child in %ContextArea.get_children():
		child.queue_free()
	var panel: Control
	match t:
		&"appointments": panel = APPOINTMENTS_PANEL.instantiate()
		&"prophecies": panel = PROPHECIES_PANEL.instantiate()
		&"city": panel = OPERATIONS_PANEL.instantiate()
		&"company": panel = COMPANY_PANEL.instantiate()
		&"archive": panel = ARCHIVE_PANEL.instantiate()
	%ContextArea.add_child(panel)
	%Title.text = String(t).capitalize()
	for tab in TABS:
		_tab_button(tab).button_pressed = (tab == t)
	# Opening/replacing a panel destroys its focused control. Give keyboard and
	# controller navigation a stable starting point in the new view.
	_tab_button(t).grab_focus()

func _open_builder(client_id: StringName) -> void:
	$Root/Frame.theme = READING_THEME
	%Title.theme_type_variation = &"ReadingTitle"
	_fit_reading()
	for child in %ContextArea.get_children():
		child.queue_free()
	for tab in TABS:
		_tab_button(tab).button_pressed = false
	var builder := PROPHECY_BUILDER.instantiate()
	%ContextArea.add_child(builder)
	builder.setup(client_id)
	builder.get_node("%TemplateOption").grab_focus()
	%Title.text = "The reading"
	builder.finished.connect(func() -> void: _show_tab(&"prophecies"))

func _fit_reading() -> void:
	# The reading needs three columns even at the largest interface scale.
	if $Root/Frame.theme == READING_THEME:
		_set_inset((%Root.size * READING_INSET).round())

func _set_inset(inset: Vector2) -> void:
	var frame := $Root/Frame as PanelContainer
	frame.offset_left = inset.x
	frame.offset_right = -inset.x
	frame.offset_top = inset.y
	frame.offset_bottom = -inset.y
