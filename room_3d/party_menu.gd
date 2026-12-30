extends CanvasLayer
## Local controls only. The session decides when it is safe to enter or leave.

signal solo_requested(number: int)
signal tour_requested(plan:Dictionary,reset:bool)
signal camera_selected(enabled: bool)
signal guidance_selected(enabled: bool)
signal preview_requested(look: Dictionary)
signal host_requested
signal join_requested(address: String)
signal leave_requested
signal resume_requested
signal training_requested
signal mark_requested(point:Vector2, title:String)
signal cancel_requested
signal display_requested
signal distance_selected(index: int)
signal ambience_selected(level: int)
signal effects_selected(level: int)
signal music_selected(level: int)
signal start_requested(look: Dictionary)
signal character_saved(look: Dictionary)
signal journal_requested
signal journal_decided(action: String)

var road_day
var road_reader:Callable
var _road_page := 0
const Tour := preload("res://room_3d/expeditions/dungeon_tour.gd")
var tour_page := preload("res://room_3d/expeditions/tour_page.gd").new()
var _tour_entry:Button
const Trial := preload("res://room_3d/expeditions/trial_visit.gd")
var trial_host:Node
var _trial_visit:Trial
var _trial_return:Callable
var _trials:Button
var _new_slot:Button

const Slots := preload("res://room_3d/save_index.gd")
const Kit := preload("res://room_3d/kit.gd")
const Note := preload("res://room_3d/welcome_note.gd")
const PORT := 24736
const CAPACITY := 4
const COLOURS := [Color("ffcf78"),Color("78f0d6"),Color("ff9aab"),Color("a4caff")]
const SERIF := preload("res://data/theme/shop_serif.tres")
const PAPER := Color("fff1cf")
const GOLD := COLOURS[0]
const MINT := COLOURS[1]
const INK := Color("19132af5")
const MUTED := Color("cec4dc")
const PARTY_GAP := 10
const ADDRESS_DIVIDER := "  /  "
const ADDRESS_STEP := 36.
const MENU_WIDTH := 400
const LEFT_INSET := .085
const HOME_INSET := .065
const PAGE_MARGIN := 28.
const PAGE_GAP := 48.
const TIGHT_INSET := 18.
const SMALL_LAYOUT := 1100.
const GRADIENT_END := .635
const GRADIENT_MIN_WIDTH := 90.
const SHADE := Color("110e24fb")
const HOME_BRAND := "PLAYTEST   ·   "
const ROW_GAP := 12
const COMPACT_HEIGHT := 610
const READING_WIDTH := 566
const INTERFACE_STEPS := [.8,1.,1.25,1.5]
const COMPACT_ROW_GAP := 4
const WARNING_ROW_GAP := 2
const IP_MAX_LENGTH := 15
const LOOPBACK := "127.0.0.1"
const PAD_KEYS := ["1","2","3","4","5","6","7","8","9",".","0","Del"]
const Preferences := preload("res://room_3d/local_view.gd")
const DISTANCES := Preferences.DISTANCES
const DISTANCE_DETAILS := ["64 m   ·   Keep nearby scenery","104 m   ·   Balance detail and performance","220 m   ·   See farther across town"]
const DEFAULT_DISTANCE := Preferences.DEFAULT_DISTANCE
const AMBIENCE := ["Off","Soft","Normal","Loud"]
const DEFAULT_AMBIENCE := Preferences.DEFAULT_SOUND
var ambience := DEFAULT_AMBIENCE
var _sound: Button
var _effects: Button
var _music: Button
var music_level := DEFAULT_AMBIENCE
var effects := DEFAULT_AMBIENCE
enum Page { HOME, JOIN, CONNECTING, PAUSE, SETTINGS, CHARACTER, JOURNAL, SAVES, ROADS, ABOUT, INTERFACE, TRIALS, TOUR }

var character: Dictionary
var creator
var journal
var _page := Page.HOME
var _veil := MarginContainer.new()
var _chip := Label.new()
var _field_hud
var _column: VBoxContainer
var _welcome:Note
var _about:Button
var _home_rows:Array[Button] = []
var _rejoin:Button
var _return_focus:Button
var _party_size: Label
var _host_address:Label
var _address_caption:Label
var _adapters := PackedStringArray()
var _adapter := 0
var _count := 0
var _settings_return: Callable
var _distance := DEFAULT_DISTANCE
var _distance_buttons: Array[Button] = []
var _has_world := false
var _has_solo := false
var visit_checks_out := false
enum Edit { PROFILE, SLOT, NEW }
var _edit := Edit.PROFILE
var _preview_kit: Kit
var _coop_look: Button
var _display: Button
var assist_outdoors := true
var guide_entries := true
var _guidance: Button
var _camera: Button
var _motion: Button
var _interface: Button
var _reading_return: Callable
var _contrast_button: Button
var _sizes:Array[Button] = []
var _last_host := ""
var _address := LOOPBACK
var _field: LineEdit
var _error: Label
var _fresh_address := true
var _held := {}

func build(kit: Kit, corners = null) -> void:
	# Reuse the game’s immutable meshes and dyes for the live traveller.
	_preview_kit = kit
	layer = 6
	# Keep the party count just above the shared needs and wallet panel.
	if corners:
		corners.add_party_chip(_chip)
		_field_hud = corners.hud
		_field_hud.save_warning.visibility_changed.connect(_alert_margin)
	else:
		add_child(_chip)
	_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_chip.offset_bottom = -PARTY_GAP
	_chip.offset_top = _chip.offset_bottom
	_chip.add_theme_font_size_override("font_size",15)
	_chip.add_theme_stylebox_override("normal",_box(INK,Color("ad7448"),13,7))
	clear_party()
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.draw.connect(_backdrop)
	_veil.resized.connect(_resize)
	get_window().size_changed.connect(_sync_display)
	get_window().focus_exited.connect(func(): _held.clear())
	Input.joy_connection_changed.connect(_pad_changed)
	get_window().size_changed.connect(_alert_margin)
	_alert_margin()
	_resize()
	_veil.hide()

func _alert_margin() -> void:
	if is_instance_valid(_field_hud) and _veil.is_inside_tree():
		_veil.add_theme_constant_override("margin_bottom",ceili(_field_hud.alert_height()))

func _left() -> int:
	if _page!=Page.HOME:
		return roundi(_veil.size.x*LEFT_INSET)
	return roundi(_veil.size.x*HOME_INSET if _veil.size.x>=SMALL_LAYOUT else TIGHT_INSET)

func _resize() -> void:
	_veil.add_theme_constant_override("margin_left",_left())
	_veil.queue_redraw()
	if _welcome:
		_layout_note.call_deferred()

func _backdrop() -> void:
	# The left side stays legible while the room remains visible on the right.
	var size := _veil.size
	if _page==Page.ABOUT or _column and not _column.visible:
		_veil.draw_rect(Rect2(Vector2.ZERO,size),Color("110e24bd"))
		return
	var widest:float = maxf(MENU_WIDTH,_column.size.x) if _column else MENU_WIDTH
	var edge := minf(_left()+widest,size.x)
	_veil.draw_rect(Rect2(0,0,edge,size.y),SHADE)
	if edge >= size.x:
		return
	# Fall away before the character's face, even with larger interface text.
	var end := minf(size.x,maxf(size.x*GRADIENT_END,edge+GRADIENT_MIN_WIDTH))
	var clear := Color(SHADE,0.)
	_veil.draw_polygon(PackedVector2Array([Vector2(edge,0),Vector2(end,0),Vector2(end,size.y),Vector2(edge,size.y)]),
			PackedColorArray([SHADE,clear,clear,SHADE]))

func _box(bg: Color, rim: Color, x: int, y: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = rim
	box.set_border_width_all(1)
	box.set_corner_radius_all(9)
	box.content_margin_left = x
	box.content_margin_right = x
	box.content_margin_top = y
	box.content_margin_bottom = y
	return box

func _label(words: String, height: int, colour: Color) -> Label:
	var label := Label.new()
	_column.add_child(label)
	label.text = words
	label.add_theme_font_size_override("font_size",height)
	label.add_theme_color_override("font_color",colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _spark(canvas: Control, centre: Vector2, radius: float, colour: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(centre+Vector2.UP.rotated(TAU*i/8.)*radius*(.28 if i%2 else 1.0))
	canvas.draw_colored_polygon(points,colour)

func _crest(canvas: Control) -> void:
	var star := Vector2(23,19)
	for offset in [-7,0,7]:
		var tail := star+Vector2(58+offset,offset-13)
		canvas.draw_line(star,tail,Color("be9368"),1.25,true)
	canvas.draw_circle(star,17,Color("171029"),true,-1,true)
	_spark(canvas,star,18,GOLD)
	_spark(canvas,star+Vector2(23,9),6,MINT)
	_spark(canvas,star+Vector2(52,1),4,PAPER)

func _screen(page: Page, caption: String, title: String, warning := false) -> void:
	_dismiss_note()
	_home_rows.clear()
	_rejoin = null
	_page = page
	_resize()
	_distance_buttons.clear()
	_chip.hide()
	_veil.show()
	if _column:
		_column.hide()
		_column.queue_free()
	_column = VBoxContainer.new()
	_veil.add_child(_column)
	_column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_column.custom_minimum_size.x = MENU_WIDTH
	_column.resized.connect(_veil.queue_redraw)
	# Leave room for a two-line connection error above the home buttons.
	var compact := get_viewport().get_visible_rect().size.y < COMPACT_HEIGHT
	if compact and page==Page.ROADS:
		# Give the longer personal margin notes room to wrap even at 150%.
		_column.custom_minimum_size.x = READING_WIDTH
	var gap := WARNING_ROW_GAP if warning else COMPACT_ROW_GAP
	_column.add_theme_constant_override("separation",gap if compact else ROW_GAP)
	var brand := _label(caption,14,MINT)
	brand.autowrap_mode = TextServer.AUTOWRAP_OFF
	brand.custom_minimum_size.y = 38
	var mark := _box(Color.TRANSPARENT,Color.TRANSPARENT,97,0)
	mark.content_margin_right = 0.
	brand.add_theme_stylebox_override("normal",mark)
	brand.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	brand.draw.connect(_crest.bind(brand))
	brand.visible = not compact or (not warning and page not in [Page.SETTINGS,Page.JOIN,Page.SAVES,Page.PAUSE,Page.TOUR])
	var heading := _label(title,61 if page == Page.HOME and not compact else 39,PAPER)
	heading.add_theme_font_override("font",SERIF)

func _button(parent: Container, words: String, action: Callable, detail := "") -> Button:
	var button := Button.new()
	parent.add_child(button)
	button.text = words
	button.pressed.connect(action)
	button.gui_input.connect(_gamepad_select.bind(button))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size",18 if detail.is_empty() else 22)
	button.add_theme_color_override("font_color",PAPER)
	button.add_theme_color_override("font_focus_color",GOLD)
	button.add_theme_color_override("font_hover_color",GOLD)
	if not detail.is_empty():
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_override("font",SERIF)
		var sub := Label.new()
		button.add_child(sub)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub.text = detail
		sub.clip_text = true
		sub.add_theme_color_override("font_color",PAPER if Settings.high_contrast else MUTED)
		sub.add_theme_font_size_override("font_size",15)
		sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		sub.offset_right = -44
		sub.offset_left = 20
		sub.offset_top = -35
		sub.offset_bottom = -11
		button.draw.connect(func(): _spark(button,Vector2(button.size.x-31,button.size.y*.5),8,GOLD))
	for state in ["normal","hover","pressed","focus"]:
		var lit: bool = state != "normal"
		var bg := Color("423353") if lit else Color("2a213de8")
		var box := _box(bg,GOLD if lit else Color("705369"),14 if detail.is_empty() else 20,8)
		if not detail.is_empty():
			box.content_margin_bottom = 35
		if state == "focus":
			box.draw_center = false
			box.set_border_width_all(3 if Settings.high_contrast else 2)
			box.border_color = Color.WHITE if Settings.high_contrast else GOLD
		button.add_theme_stylebox_override(state,box)
	return button

func _pad_changed(device: int, _connected: bool) -> void:
	for key: Vector2i in _held.keys():
		if key.x==device:
			_held.erase(key)

# Consume a second report of the same down edge before the newly focused
# control can see it. Movement (including B to sprint) stays with the room.
func _input(event: InputEvent) -> void:
	if not event is InputEventJoypadButton or event.button_index not in [JOY_BUTTON_A,JOY_BUTTON_START,JOY_BUTTON_B]:
		return
	var key := Vector2i(event.device,event.button_index)
	if not event.pressed:
		_held.erase(key)
	elif _held.has(key):
		get_viewport().set_input_as_handled()
	elif is_open() or event.button_index==JOY_BUTTON_START:
		_held[key] = true

func _gamepad_select(event: InputEvent, button: Button) -> void:
	# In this project ui_accept has keyboard bindings only. Keep the extra
	# binding local to this menu so it cannot double-trigger dialogue options.
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
		button.accept_event()
		button.pressed.emit()

func set_saved_world(has_world: bool, last_address: String, has_solo: bool) -> void:
	_has_solo = has_solo
	_has_world = has_world
	_last_host = last_address if last_address.is_valid_ip_address() and not last_address.contains(":") else ""
	_address = _last_host if not _last_host.is_empty() else LOOPBACK

func show_home(message: String = "") -> void:
	if _page == Page.SAVES:
		preview_requested.emit(character)
	var version := str(ProjectSettings.get_setting("application/config/version"))
	_screen(Page.HOME,HOME_BRAND+version,"Starfall",not message.is_empty())
	if not message.is_empty():
		_label(message,16,COLOURS[2])
	if _has_solo:
		_home_rows.append(_button(_column,"Continue Game",_show_saves,"Choose a solo save"))
	var solo := HBoxContainer.new()
	_column.add_child(solo)
	_new_slot = _button(solo,"New Game",_new_game,"" if _has_solo else "Create a character")
	_new_slot.size_flags_stretch_ratio = 1.36
	_home_rows.append(_new_slot)
	_trials = _button(solo,"Trials",_show_trials.bind(show_home.bind(message)),"" if _has_solo else "Solo practice")
	_new_slot.focus_neighbor_right = _new_slot.get_path_to(_trials)
	_trials.focus_neighbor_left = _trials.get_path_to(_new_slot)
	_trials.focus_entered.connect(_remember.bind(_trials))
	if _has_solo:
		_trials.focus_neighbor_top = _trials.get_path_to(_home_rows[0])
	var host_detail := "Resume your town" if _has_world else "Start a shared town"
	var host := _button(_column,"Continue hosting" if _has_world else "Host a game",host_requested.emit,
			host_detail+"   ·   Up to %d players"%CAPACITY)
	_home_rows.append(host)
	_trials.focus_neighbor_bottom = _trials.get_path_to(host)
	var join: Button
	var other: Button
	if _last_host.is_empty():
		join = _button(_column,"Join a game",_join_screen,"Enter the host’s private address")
	else:
		var hosts := HBoxContainer.new()
		_column.add_child(hosts)
		join = _button(hosts,"Rejoin last host",join_requested.emit.bind(_last_host),"Use the saved address")
		_rejoin = join
		join.size_flags_stretch_ratio = 2.
		other = _button(hosts,"Other host",_join_screen)
		join.focus_neighbor_right = join.get_path_to(other)
	_home_rows.append(join)
	var actions := HBoxContainer.new()
	_column.add_child(actions)
	var settings := _button(actions,"Settings",_show_settings.bind(show_home.bind(message)))
	_about = _button(actions,"About Starfall",_home_about)
	var leave := _button(actions,"Quit",_quit)
	# Preserve the vertical path to Settings. Quit always requires a turn.
	for i in _home_rows.size():
		var row := _home_rows[i]
		var next := _home_rows[i+1] if i+1<_home_rows.size() else settings
		row.focus_neighbor_bottom = row.get_path_to(next)
		next.focus_neighbor_top = next.get_path_to(row)
		row.focus_entered.connect(_remember.bind(row))
	if other:
		_home_rows.append(other)
		other.focus_neighbor_bottom = other.get_path_to(_about)
		other.focus_entered.connect(_remember.bind(other))
	_about.focus_neighbor_top = _about.get_path_to(join)
	leave.focus_neighbor_top = leave.get_path_to(join)
	leave.focus_neighbor_right = leave.get_path_to(leave)
	leave.focus_neighbor_left = leave.get_path_to(_about)
	settings.focus_neighbor_right = settings.get_path_to(_about)
	_about.focus_neighbor_left = _about.get_path_to(settings)
	_about.focus_neighbor_right = _about.get_path_to(leave)
	_label("Co-op   ·   Trusted network only. The host saves.",15,MUTED)
	if get_viewport().get_visible_rect().size.y>=COMPACT_HEIGHT:
		_label("F2  /  Start    ·    Game menu",15,MUTED)
	else:
		_label("Technical preview   ·   "+version,15,MINT).visible = not _column.get_child(0).visible
	_home_rows.append(_trials)
	_return_focus = _home_rows.front()
	_column.resized.connect(_layout_note)
	_return_focus.grab_focus()
	if not Settings.welcome_hidden:
		_open_note()

func _remember(row:Button) -> void:
	_return_focus = row
	if _welcome:
		_link_note()

func _pause_about(reopen:Callable) -> void:
	_settings_return = reopen
	_screen(Page.ABOUT,"","")
	_column.hide()
	_open_note()
	_welcome.opt_out.grab_focus()

func _home_about() -> void:
	if not _welcome:
		_open_note()
	_return_focus = _about
	if _welcome.leaf!=Note.Leaf.WELCOME:
		_welcome.back()
	_link_note()
	_welcome.opt_out.grab_focus()

func _open_note() -> void:
	_welcome = Note.new()
	add_child(_welcome)
	_welcome.closed.connect(_close_note)
	_welcome.navigation_changed.connect(_layout_note)
	_layout_note()

func _close_note() -> void:
	if _page==Page.ABOUT:
		_settings_return.call()
		_about.grab_focus()
	else:
		if Settings.welcome_hidden:
			_dismiss_note()
		_return_focus.grab_focus()

func _dismiss_note() -> void:
	if not _welcome:
		return
	_welcome.hide()
	_welcome.queue_free()
	_welcome = null
	for row in _home_rows:
		if row!=_rejoin and row!=_new_slot:
			row.focus_neighbor_right = NodePath()

func _layout_note() -> void:
	if not _welcome:
		return
	var area := get_viewport().get_visible_rect()
	var tight := area.size.x<SMALL_LAYOUT or area.size.y<COMPACT_HEIGHT
	var modal := _page==Page.ABOUT or tight and _welcome.leaf!=Note.Leaf.WELCOME
	_column.visible = not modal
	_veil.queue_redraw()
	var space := area.grow(-TIGHT_INSET if tight else -PAGE_MARGIN)
	if not modal:
		var left := _left()+maxf(_column.size.x,MENU_WIDTH)+(TIGHT_INSET if tight else PAGE_GAP)
		space = Rect2(Vector2(left,space.position.y),Vector2(space.end.x-left,space.size.y))
	_welcome.locate(space,modal)
	_link_note()

func _link_note() -> void:
	if _welcome._modal or _welcome.items.is_empty():
		return
	var first := _welcome.items.front() as Button
	for row in _home_rows:
		if row!=_rejoin and row!=_new_slot:
			row.focus_neighbor_right = row.get_path_to(first)
	first.focus_neighbor_left = first.get_path_to(_return_focus)

func _show_saves(page: int = 0, select: int = 0) -> void:
	var ids := Slots.numbers()
	if ids.is_empty():
		_has_solo = false
		show_home("No solo saves found.")
		return
	var pages := ceili(float(ids.size()) / Slots.PER_PAGE)
	page = clampi(page,0,pages-1)
	var heading := "S O L O    ·    %d  /  %d" % [page+1,pages] if pages>1 else "S O L O"
	_screen(Page.SAVES,heading,"Saved games")
	var descriptions = load("res://room_3d/solo_slots.gd")
	var first := page * Slots.PER_PAGE
	var focus: Button
	for i in range(first,mini(ids.size(),first+Slots.PER_PAGE)):
		var id := ids[i]
		var info:Dictionary = descriptions.describe(id,character)
		var open := solo_requested.emit.bind(id)
		if info.locked:
			open = show_home.bind("Save %d is unavailable. Its files are untouched." % id)
		var row := _button(_column,info.title,open,info.detail)
		row.clip_text = true
		row.focus_entered.connect(_preview_slot.bind(info))
		row.mouse_entered.connect(_preview_slot.bind(info))
		if info.locked:
			row.add_theme_color_override("font_color",COLOURS[2])
		if focus == null or id == select:
			focus = row
	var actions := HBoxContainer.new()
	_column.add_child(actions)
	if page > 0:
		_button(actions,"Previous",_show_saves.bind(page-1))
	_button(actions,"Back",back)
	if page+1 < pages:
		_button(actions,"Next",_show_saves.bind(page+1))
	focus.grab_focus()

func _preview_slot(info: Dictionary) -> void:
	if _page != Page.SAVES:
		return
	preview_requested.emit(character if info.locked else info.look)

func _quit() -> void:
	# Only the title can quit. The pause page always saves or leaves first.
	if _page == Page.HOME and _veil.visible:
		get_tree().quit()

func _new_game() -> void:
	_open_character(Edit.NEW)

func _open_character(mode: Edit) -> void:
	_dismiss_note()
	_edit = mode
	_page = Page.CHARACTER
	_veil.hide()
	creator = load("res://room_3d/character_creator.gd").new()
	creator.stage.kit = _preview_kit
	add_child(creator)
	creator.saved.connect(_save_character)
	creator.cancelled.connect(_finish_character)
	creator.profile = mode == Edit.PROFILE
	creator.new_journey = mode == Edit.NEW
	creator.build(character)

func _save_character(look: Dictionary) -> void:
	if _edit == Edit.NEW:
		_discard_creator()
		start_requested.emit(look)
		return
	character = look.duplicate()
	character_saved.emit(character)
	_finish_character()

func _discard_creator() -> void:
	creator.hide()
	creator.queue_free()
	creator = null

func _finish_character() -> void:
	_discard_creator()
	match _edit:
		Edit.SLOT: show_pause(false,"",0)
		Edit.PROFILE:
			_show_settings(_settings_return,true)
			_coop_look.grab_focus()
		Edit.NEW: show_home()

func _join_screen() -> void:
	_screen(Page.JOIN,"S T A R F A L L","Join a game")
	_label("Join friends on a trusted network only.",16,MINT)
	_label("Host’s private IPv4 address   ·   F2 / Start on host",16,MUTED)
	_field = LineEdit.new()
	_column.add_child(_field)
	_field.text = "" if _last_host.is_empty() and _address==LOOPBACK else _address
	_field.placeholder_text = "Host’s private address"
	_field.max_length = IP_MAX_LENGTH
	_field.clear_button_enabled = true
	_field.add_theme_font_size_override("font_size",21)
	_field.add_theme_color_override("font_color",PAPER)
	_field.add_theme_stylebox_override("normal",_box(INK,Color("705369"),13,9))
	var focus := _box(Color.TRANSPARENT,GOLD,13,9)
	focus.set_border_width_all(2)
	_field.add_theme_stylebox_override("focus",focus)
	_field.text_submitted.connect(func(_text): _connect_address())
	_field.text_changed.connect(func(_text): _fresh_address = false)
	_fresh_address = true
	# The number pad also lets gamepad users join without a physical keyboard.
	var pad := GridContainer.new()
	pad.columns = 3
	_column.add_child(pad)
	for key in PAD_KEYS:
		_button(pad,key,_key.bind(key))
	_field.focus_neighbor_bottom = _field.get_path_to(pad.get_child(0))
	_error = _label("Enter the four numbers separated by dots.",15,COLOURS[2])
	_error.hide()
	var row := HBoxContainer.new()
	_column.add_child(row)
	var connect_button := _button(row,"Connect",_connect_address)
	_field.gui_input.connect(_gamepad_select.bind(connect_button))
	_button(row,"Back",show_home)
	# A second press of A rejoins. The pad and editable field remain available.
	if _address == _last_host:
		connect_button.grab_focus()
	elif Input.get_connected_joypads().is_empty():
		_field.grab_focus()
		_field.select_all()
	else:
		pad.get_child(0).grab_focus()

func _key(key: String) -> void:
	if _fresh_address:
		_field.clear()
		_fresh_address = false
	if key == "Del":
		_field.text = _field.text.left(-1)
	else:
		_field.text += key
	_field.caret_column = _field.text.length()

func _connect_address() -> void:
	var address := _field.text.strip_edges()
	if not address.is_valid_ip_address() or address.contains(":"):
		_error.show()
		return
	_address = address
	join_requested.emit(address)

func show_connecting(message: String) -> void:
	_screen(Page.CONNECTING,"S T A R F A L L","Connecting…")
	_label(message,18,MUTED)
	_button(_column,"Cancel",cancel_requested.emit).grab_focus()

# One row even with a LAN, private network and several virtual adapters.
# The shoulder and page keys don't change focus on the pause buttons.
func _private_address() -> void:
	_address_caption = _label("Private host address   ·   Share only with friends",15,MUTED)
	_host_address = _label(_adapters[0],21,GOLD)
	if _adapters.size()==1:
		return
	var row := HBoxContainer.new()
	_column.add_child(row)
	_arrow(row,-1)
	_host_address.reparent(row,false)
	_host_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host_address.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arrow(row,1)
	_adapter = 0
	_address_page(0)

func _arrow(row:HBoxContainer,direction:int) -> void:
	var step := Button.new()
	row.add_child(step)
	step.focus_mode = Control.FOCUS_NONE
	step.custom_minimum_size.x = ADDRESS_STEP
	step.text = "‹" if direction<0 else "›"
	step.accessibility_name = "Previous private address" if direction<0 else "Next private address"
	step.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	step.add_theme_font_size_override("font_size",19)
	step.add_theme_stylebox_override("normal",_box(INK,MUTED,1,0))
	step.add_theme_stylebox_override("hover",_box(INK,GOLD,1,0))
	step.add_theme_stylebox_override("pressed",_box(INK,MINT,1,0))
	step.pressed.connect(_address_page.bind(direction))

func _address_page(step:int) -> void:
	_adapter = posmod(_adapter+step,_adapters.size())
	_address_caption.text = "Private host address   %d / %d   ·   LB / RB or PgUp / PgDn"%[_adapter+1,_adapters.size()]
	_host_address.text = _adapters[_adapter]

func show_pause(is_host: bool, address: String, count: int) -> void:
	_count = count
	var solo := count == 0
	_screen(Page.PAUSE,"S T A R F A L L","Solo game" if solo else "Your party")
	_party_size = null
	_adapters = address.split(ADDRESS_DIVIDER,false) if not solo else PackedStringArray()
	if not solo:
		_party_size = _label(_count_text(count),18,MINT)
		if not _adapters.is_empty():
			_private_address()
		_label("The town keeps moving while this menu is open.",16,MUTED)
		_label("When you stop hosting, the town saves and pauses for everyone." if is_host
				else "The host saves your progress. Rejoin while they’re hosting.",16,MUTED)
	var resume := _button(_column,"Resume",resume_requested.emit)
	resume.grab_focus()
	var books := HBoxContainer.new()
	_column.add_child(books)
	var journal_button := _button(books,"Journal",journal_requested.emit)
	resume.focus_neighbor_bottom = resume.get_path_to(journal_button)
	var browse := func():
		open_roads(0,func(): show_pause(is_host,address,_count))
	_button(books,"Road book",browse)
	var leave := "Main menu" if solo else "Leave game"
	var exit := _button(_column,"Save and stop hosting" if is_host else leave,leave_requested.emit)
	# Friends can arrive or leave while Settings is open. Read the live count on return.
	var reopen := func(): show_pause(is_host,address,_count)
	var options := HBoxContainer.new()
	_column.add_child(options)
	var settings := _button(options,"Settings",_show_settings.bind(reopen))
	_about = _button(options,"About Starfall",_pause_about.bind(reopen))
	exit.focus_neighbor_bottom = exit.get_path_to(settings)
	if solo:
		var extras := HBoxContainer.new()
		_column.add_child(extras)
		var edit := _button(extras,"Character   ·   "+character.name,_open_character.bind(Edit.SLOT))
		edit.size_flags_stretch_ratio = 1.8
		edit.clip_text = true
		_trials = _button(extras,"Trials",_show_trials.bind(reopen))
		edit.focus_neighbor_right = edit.get_path_to(_trials)
		_trials.focus_neighbor_left = _trials.get_path_to(edit)
		settings.focus_neighbor_bottom = settings.get_path_to(edit)
		_about.focus_neighbor_bottom = _about.get_path_to(_trials)
	var visit := "Visit North Bridge training yard"
	_button(_column,"Check out & visit the training yard" if visit_checks_out else visit,training_requested.emit)

func _show_trials(reopen:Callable) -> void:
	_trial_return = reopen
	_screen(Page.TRIALS,"S O L O    /    P R A C T I C E","Trials")
	var keeper := _button(_column,"Keeper Arena",_enter_trial.bind(0),"Six keepers, combat drills and Grozabrand")
	_button(_column,"Whistle Pier",_enter_trial.bind(1),"Three sea hunts and three mounts")
	if not _field_hud and Tour.available():
		_tour_entry = _button(_column,"Dungeon travel",open_tour,"Eight dungeons   ·   Quick gear   ·   No saves")
	_button(_column,"Back",_leave_trials)
	_label("Try any weapon here. Your adventure and inventory stay as you left them.",16,MUTED)
	keeper.grab_focus()

func open_tour(active:Dictionary = {}) -> void:
	if Tour.available():
		if not _trial_return.is_valid():
			_trial_return = show_home
		tour_page.open(self,active)

func _tour_back() -> void:
	if tour_page.running:
		resume_requested.emit()
	else:
		_show_trials(_trial_return)
		_tour_entry.grab_focus()

func _enter_trial(index:int) -> void:
	if _page!=Page.TRIALS or not is_instance_valid(trial_host) or _trial_visit:
		return
	var button := get_viewport().gui_get_focus_owner() as Button
	if button: button.release_focus()
	_held.clear()
	_trial_visit = Trial.new()
	_trial_visit.finished.connect(_trial_finished.bind(button),CONNECT_ONE_SHOT)
	_trial_visit.visit(trial_host,index,character)

func _trial_finished(message:String,button:Button) -> void:
	_trial_visit = null
	_held.clear()
	if message: _label(message,16,COLOURS[2])
	if is_instance_valid(button): button.grab_focus()

func _leave_trials() -> void:
	_trial_return.call()
	if is_instance_valid(_trials): _trials.grab_focus()

func turn_page(event:InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var step := 0
	if event is InputEventJoypadButton:
		step = int(event.button_index==JOY_BUTTON_RIGHT_SHOULDER)-int(event.button_index==JOY_BUTTON_LEFT_SHOULDER)
	elif event is InputEventKey:
		step = int(event.keycode==KEY_PAGEDOWN)-int(event.keycode==KEY_PAGEUP)
	if step==0:
		return
	if _page==Page.ROADS:
		_show_roads(_road_page+step)
	elif _page==Page.PAUSE and _adapters.size()>1:
		_address_page(step)

func open_roads(index:int,return_to:Callable) -> void:
	_settings_return = return_to
	_show_roads(index)

func _show_roads(index:int) -> void:
	var book = load("res://room_3d/life_book.gd")
	var n := posmod(index,book.PAGES.size())
	_road_page = n
	var entry:Array = book.PAGES[n]
	_screen(Page.ROADS,book.heading(road_day)+"      %d / %d"%[n+1,book.PAGES.size()],entry[0])
	_label(entry[1],18,GOLD)
	_label(entry[2],18,PAPER)
	_label(entry[3],17,MINT)
	_label(book.notice(road_day),15,MUTED)
	if road_reader.is_valid():
		var note:String = book.margin(n,road_reader.call())
		if note:
			_label(note,16,GOLD)
	for mark in entry[4]:
		var pin := _button(_column,"Mark   ·   "+mark[0],mark_requested.emit.bind(mark[1],mark[0]))
		if mark==entry[4].front():
			pin.grab_focus()
	var strip := HBoxContainer.new()
	_column.add_child(strip)
	_button(strip,"LB   Prev",_show_roads.bind(n-1))
	_button(strip,"RB   Next",_show_roads.bind(n+1))
	_button(strip,"Back",back)

func _show_settings(return_to: Callable,from_title:=false) -> void:
	var from_home := from_title or _page==Page.HOME
	_settings_return = return_to
	_screen(Page.SETTINGS,"S E T T I N G S","View & sound")
	var camera_row := HBoxContainer.new()
	_column.add_child(camera_row)
	_camera = _button(camera_row,"",_toggle_camera)
	_guidance = _button(camera_row,"",_toggle_guidance)
	_camera_label()
	for i in DISTANCES.size():
		var option := _button(_column,DISTANCES[i],_select_distance.bind(i),DISTANCE_DETAILS[i])
		_distance_buttons.append(option)
	var row := HBoxContainer.new()
	_column.add_child(row)
	_sound = _button(row,"Ambience   ·   "+AMBIENCE[ambience],_cycle_ambience)
	_effects = _button(row,"Effects   ·   "+AMBIENCE[effects],_cycle_effects)
	# Always move down from High to the left-hand sound control.
	_distance_buttons.front().focus_neighbor_top = _distance_buttons.front().get_path_to(_camera)
	_distance_buttons.back().focus_neighbor_bottom = _distance_buttons.back().get_path_to(_sound)
	var bottom := HBoxContainer.new()
	_column.add_child(bottom)
	_music = _button(bottom,"Music   ·   "+AMBIENCE[music_level],_cycle_music)
	_display = _button(bottom,"Fullscreen",_toggle_display)
	_sync_display()
	var actions := HBoxContainer.new()
	_column.add_child(actions)
	_motion = _button(actions,_motion_label(),_toggle_motion)
	if from_home:
		_coop_look = _button(actions,"Co-op look",_open_character.bind(Edit.PROFILE))
	_interface = _button(actions,"Interface",_show_interface.bind(from_home))
	_button(actions,"Back",back)
	_music.focus_neighbor_bottom = _music.get_path_to(_motion)
	_effects.focus_neighbor_bottom = _effects.get_path_to(_music)
	set_distance(_distance)
	_distance_buttons[_distance].grab_focus()

func _show_interface(from_home:bool) -> void:
	# Keep the same settings return path, even in another player's town.
	_reading_return = func():
		_show_settings(_settings_return,from_home)
		_interface.grab_focus()
	_screen(Page.INTERFACE,"S E T T I N G S","Interface")
	_label("Menu and conversation size",18,GOLD)
	var sizes := HBoxContainer.new()
	_column.add_child(sizes)
	_sizes.clear()
	var nearest := 0
	for i in INTERFACE_STEPS.size():
		var value:float = INTERFACE_STEPS[i]
		_sizes.append(_button(sizes,"",_set_size.bind(value)))
		if absf(value-Settings.interface_scale)<absf(INTERFACE_STEPS[nearest]-Settings.interface_scale):
			nearest = i
	_contrast_button = _button(_column,"",_toggle_contrast)
	_label("These choices stay on this device. The map keeps its own scale.",16,MUTED)
	_button(_column,"Back",back)
	_refresh_interface()
	_sizes[nearest].grab_focus()

func _refresh_interface() -> void:
	for i in _sizes.size():
		var scale_factor:float = INTERFACE_STEPS[i]
		var active := is_equal_approx(Settings.interface_scale,scale_factor)
		_sizes[i].text = ("•  " if active else "")+str(roundi(scale_factor*100.))+"%"
		_sizes[i].accessibility_name = str(roundi(scale_factor*100.))+" percent"+(", selected" if active else "")
	for control:Button in _column.find_children("*","Button",true,false):
		var focus := control.get_theme_stylebox("focus") as StyleBoxFlat
		focus.set_border_width_all(3 if Settings.high_contrast else 2)
		focus.border_color = Color.WHITE if Settings.high_contrast else GOLD
	_contrast_button.text = "High contrast   ·   "+("On" if Settings.high_contrast else "Off")

func _set_size(value:float) -> void:
	Settings.set_interface_scale(value)
	_refresh_interface()

func _toggle_contrast() -> void:
	Settings.set_high_contrast(not Settings.high_contrast)
	_refresh_interface()

func _sync_display() -> void:
	if _page == Page.SETTINGS and is_instance_valid(_display):
		var active := get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
		_display.text = "Fullscreen   ·   "+("On" if active else "Off")

func _toggle_display() -> void:
	display_requested.emit()
	_sync_display()

func _toggle_guidance() -> void:
	guide_entries = not guide_entries
	guidance_selected.emit(guide_entries)
	_camera_label()

func _camera_label() -> void:
	_guidance.text = "Doors & stairs   ·   "+("On" if guide_entries else "Off")
	_guidance.tooltip_text = "Guide the view as you open doors and approach the lodge stairs."
	_camera.text = "Camera style   ·   "+("Assisted" if assist_outdoors else "Manual")
	_camera.tooltip_text = ("Moves closer when trees or buildings hide you." if assist_outdoors
			else "Keeps your outdoor angle and zoom behind trees and buildings.")

func _toggle_camera() -> void:
	assist_outdoors = not assist_outdoors
	camera_selected.emit(assist_outdoors)
	_camera_label()

func _motion_label() -> String:
	return "Reduce motion   ·   "+("On" if Settings.reduced_motion else "Off")

func _toggle_motion() -> void:
	Settings.set_reduced_motion(not Settings.reduced_motion)
	_motion.text = _motion_label()

func _cycle_music() -> void:
	music_level = (music_level+1)%AMBIENCE.size()
	_music.text = "Music   ·   "+AMBIENCE[music_level]
	music_selected.emit(music_level)

func _cycle_effects() -> void:
	effects = (effects+1)%AMBIENCE.size()
	_effects.text = "Effects   ·   "+AMBIENCE[effects]
	effects_selected.emit(effects)

func _cycle_ambience() -> void:
	ambience = (ambience+1)%AMBIENCE.size()
	_sound.text = "Ambience   ·   "+AMBIENCE[ambience]
	ambience_selected.emit(ambience)

func set_distance(index: int) -> void:
	_distance = index if index >= 0 and index < DISTANCES.size() else DEFAULT_DISTANCE
	for i in _distance_buttons.size():
		var active := i == _distance
		_distance_buttons[i].text = DISTANCES[i]+("   ·   Active" if active else "")
		_distance_buttons[i].add_theme_color_override("font_color",MINT if active else PAPER)

func _select_distance(index: int) -> void:
	if index != _distance:
		set_distance(index)
		distance_selected.emit(index)

func _count_text(count: int) -> String:
	return "%d of %d players"%[count,CAPACITY]

func set_party(slot: int, count: int, is_host: bool) -> void:
	_count = count
	_chip.text = "P%d  ·  %s  ·  %d/%d     F2 / Start"%[slot+1,"Host" if is_host else "Guest",count,CAPACITY]
	_chip.add_theme_color_override("font_color",COLOURS[slot])
	_chip.visible = not is_open()
	if is_open() and _page == Page.PAUSE and is_instance_valid(_party_size):
		_party_size.text = _count_text(count)

func clear_party() -> void:
	_chip.hide()
	_chip.text = ""

func show_journal(look: Dictionary, story, bedroom: String) -> void:
	if journal:
		return
	_dismiss_note()
	_veil.hide()
	_chip.hide()
	_page = Page.JOURNAL
	journal = load("res://room_3d/first_evening_view.gd").new()
	journal.stage.kit = _preview_kit
	add_child(journal)
	journal.decided.connect(journal_decided.emit)
	journal.build(look,story,bedroom)

func close_menu() -> void:
	_dismiss_note()
	if journal:
		journal.hide()
		journal.queue_free()
		journal = null
	_veil.hide()
	_chip.visible = not _chip.text.is_empty()

func is_open() -> bool:
	return _veil.visible or creator != null or journal != null

func back() -> void:
	if _welcome and (_page==Page.ABOUT or _welcome.leaf!=Note.Leaf.WELCOME or _welcome.items.has(get_viewport().gui_get_focus_owner())):
		_welcome.back()
		return
	match _page:
		Page.JOIN, Page.SAVES: show_home()
		Page.CONNECTING: cancel_requested.emit()
		Page.PAUSE: resume_requested.emit()
		Page.TRIALS: _leave_trials()
		Page.TOUR: _tour_back()
		Page.SETTINGS, Page.ROADS: _settings_return.call()
		Page.INTERFACE: _reading_return.call()
		Page.CHARACTER: creator.back()
		Page.JOURNAL: journal.back()
