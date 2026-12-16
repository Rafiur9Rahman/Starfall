extends Control
## Main menu. New Game seeds a fresh campaign; Continue restores the newest save.

const SERIF := preload("res://data/theme/shop_serif.tres")
const BRASS := Color("#daaa64")
const IVORY := Color("#ffedc2")
const HIGHLIGHT := Color("#492241c7")
const REFERENCE_HEIGHT := 720.0
const TITLE_SIZE := 82
const EMBLEM_HEIGHT := 100
const TITLE_GAP := 30
const ACTION_HEIGHT := 49
const ACTION_FONT := 24
const INC_SIZE := 24
const MIN_TYPE_SCALE := 0.82
const EDGE_GAP := 0.17
const DIAMOND := 5.0

@onready var _actions: Array[Button] = [%NewGameButton, %ContinueButton, %SettingsButton, %QuitButton]

func _ready() -> void:
	%NewGameButton.pressed.connect(_on_new_game)
	%ContinueButton.pressed.connect(_on_continue)
	%SettingsButton.pressed.connect(_on_settings)
	%QuitButton.pressed.connect(_on_quit)

	%ContinueButton.disabled = not SaveManager.has_any_save()
	%SettingsNote.visible = false
	_style_menu()
	resized.connect(_fit_menu)
	_fit_menu()
	Fx.fade_in(self)
	%NewGameButton.grab_focus()

func _style_menu() -> void:
	var empty := StyleBoxEmpty.new()
	var selected := StyleBoxFlat.new()
	selected.bg_color = HIGHLIGHT
	selected.border_color = BRASS
	selected.border_width_top = 1
	selected.border_width_bottom = 1
	for button in _actions:
		button.add_theme_font_override("font", SERIF)
		button.add_theme_color_override("font_color", IVORY)
		button.add_theme_color_override("font_disabled_color", Color("#948294"))
		for state in ["focus", "hover", "pressed"]:
			button.add_theme_color_override("font_" + state + "_color", Color("#ffe099"))
			button.add_theme_stylebox_override(state, selected)
		for state in ["normal", "disabled"]:
			button.add_theme_stylebox_override(state, empty)
		button.draw.connect(_draw_trim.bind(button))
	%Subtitle.draw.connect(_draw_trim.bind(%Subtitle))

func _fit_menu() -> void:
	# Allow type to grow with the accessibility scale, then reclaim ornamental
	# space before it can push the last menu item below the screen.
	var fit := minf(1.0, size.y / REFERENCE_HEIGHT)
	var type_fit := maxf(fit, MIN_TYPE_SCALE)
	%Title.label_settings.font_size = roundi(TITLE_SIZE * fit)
	%Emblem.custom_minimum_size.y = EMBLEM_HEIGHT * fit
	%Gap.custom_minimum_size.y = TITLE_GAP * fit
	%Subtitle.add_theme_font_size_override("font_size", roundi(INC_SIZE * type_fit))
	for button in _actions:
		button.custom_minimum_size.y = ACTION_HEIGHT * type_fit
		button.add_theme_font_size_override("font_size", roundi(ACTION_FONT * type_fit))

func _draw_trim(item: Control) -> void:
	if item is Button and (item.disabled or not (item.has_focus() or item.is_hovered())):
		return
	var middle := (item.size * 0.5).floor()
	var reach := middle.x * (1.0 - EDGE_GAP)
	for side in [-1, 1]:
		var tip := middle + Vector2(side * reach, 0)
		if item == %Subtitle:
			item.draw_line(middle + Vector2(side * middle.x * 0.35, 0), tip, BRASS)
		var swatch := PackedVector2Array()
		for axis in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			swatch.append(tip + axis * DIAMOND)
		item.draw_colored_polygon(swatch, BRASS)

func _on_new_game() -> void:
	GameState.new_game(_fresh_seed())
	if not GameState.active:
		%SettingsNote.text = "Could not start — content failed to load. See console."
		%SettingsNote.visible = true
		return
	EventBus.game_started.emit(GameState.seed_value)
	get_tree().change_scene_to_file("res://scenes/world/game_root.tscn")

func _on_continue() -> void:
	var slot := SaveManager.newest_slot()
	if String(slot).is_empty():
		return
	var save_data := SaveManager.read(slot)
	if save_data.is_empty():
		push_warning("Continue: newest save could not be read.")
		return
	GameState.from_dict(save_data)
	if GameState.campaign == null:
		push_warning("Continue: save had no campaign.")
		return
	GameState.active = true
	EventBus.game_loaded.emit(slot)
	get_tree().change_scene_to_file("res://scenes/world/game_root.tscn")

func _on_settings() -> void:
	SettingsScreen.return_to = "res://scenes/main_menu/main_menu.tscn"
	get_tree().change_scene_to_file("res://scenes/settings/settings_screen.tscn")

func _on_quit() -> void:
	get_tree().quit()

func _fresh_seed() -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return int(rng.randi()) | (int(rng.randi()) << 32)
