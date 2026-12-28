extends Control
## The profile stays untouched until Save. Each preset is a complete, editable look.
signal saved(look: Dictionary)
signal cancelled

const Money := preload("res://room_3d/money.gd")
const Looks := preload("res://room_3d/character_look.gd")
const Stage := preload("res://room_3d/character_stage.gd")
const SERIF := preload("res://data/theme/shop_serif.tres")
const GOLD := Color("ffd289")
const PAPER := Color("fff3dd")
const MINT := Color("89eadc")
const MUTED := Color("c2b8d0")
const PLUM := Color("2a233e")
const EDGE := Color("554361")
const INK := Color("1b162b")
const ROWS := ["outfit","dye","hair","hair_colour","skin"]
const ROW_LABELS := ["Outfit","Fabric dye","Hair & hood","Hair colour","Skin tone"]
const CARDS_PER_ROW := 3
const CARD_SIZE := Vector2(176,160)
const CARD_ORIGIN := Vector2(660,207)
const GAP := 12
const ROW_PITCH := 65
const NAME_KEYS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890"
const KEYS_PER_ROW := 9
const TURN_STEP := PI/4

var draft: Dictionary
var stage := Stage.new()
var _panel := Control.new()
var _editor := Control.new()
var _review: Control
var _review_name: Label
var _confirm: Button
var _picks := Control.new()
var _custom := Control.new()
var _title: Label
var _name: Button
var _tabs: Array[Button] = []
var _cards: Array[Button] = []
var _badges: Array[Label] = []
var _rows: Array[Button] = []
var _values: Array[Label] = []
var _swatches := {}
var _hint: Label
var _pose: Button
var profile := true
var new_journey := false
var _save: Button
var _back: Button
var _keyboard: Panel
var _typed: Label
var _fresh := true
var _named := false
var _error: Label

func build(look: Dictionary) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	draft = look.duplicate()
	_named = draft.name != Looks.PRESETS[draft.preset]
	add_child(_panel)
	_panel.size = Stage.CANVAS
	resized.connect(_resize)
	_resize()
	_panel.add_child(stage)
	_label(_panel,Rect2(0,28,630,22),"S T A R F A L L",15,GOLD)
	_title = _label(_panel,Rect2(0,52,630,54),"",40,PAPER,true)
	_pose = _button(_panel,Rect2(222,610,186,43),"",_next_pose)
	_label(_panel,Rect2(0,661,630,27),"Drag or use the right stick to turn    ·    X changes pose",15,MUTED)
	var surface := Panel.new()
	_panel.add_child(surface)
	surface.position = Vector2(618,26)
	surface.size = Vector2(636,668)
	surface.add_theme_stylebox_override("panel",_box(Color("1e192ffb"),Color("8c695b"),1,22))
	_panel.add_child(_editor)
	_label(_editor,Rect2(660,52,255,50),"New Game" if new_journey else "Character",32,PAPER,true,HORIZONTAL_ALIGNMENT_LEFT)
	_name = _button(_editor,Rect2(900,56,312,47),"",_edit_name)
	_name.clip_text = true
	_tabs.append(_button(_editor,Rect2(660,126,270,54),"Starting looks",_switch.bind(false)))
	_tabs.append(_button(_editor,Rect2(942,126,270,54),"Customise",_switch.bind(true)))
	_editor.add_child(_picks)
	_editor.add_child(_custom)
	_build_cards()
	_build_rows()
	_hint = _label(_editor,Rect2(654,548,564,45),"",16,MUTED)
	_back = _button(_editor,Rect2(660,610,158,55),"Back",back)
	_save = _button(_editor,Rect2(830,610,382,55),"Review character" if new_journey else "Save character",_commit,true)
	_error = _label(_panel,Rect2(652,664,570,26),"",15,Color("ffa29e"))
	if new_journey:
		_build_review()
	_switch(false)
	_refresh()

# Review shares the dressed traveller and the live draft. Stepping back
# preserves the tab, edits, chosen name and pose without opening a slot.
func _build_review() -> void:
	_review = Control.new()
	_panel.add_child(_review)
	_review.hide()
	_label(_review,Rect2(660,64,552,30),"N E W   G A M E      /      S O L O",16,MINT)
	_review_name = _label(_review,Rect2(660,103,552,68),"",40,PAPER,true)
	_review_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_label(_review,Rect2(660,171,552,36),"Adventurer",22,GOLD)
	var ticket := _label(_review,Rect2(660,239,552,106),
			"The Sleeping Stag     ·     Oak\nDay 1     ·     07:00     ·     "+Money.amount(Money.START),23,PAPER,true)
	ticket.add_theme_stylebox_override("normal",_box(PLUM,EDGE))
	_label(_review,Rect2(660,366,552,81),
			"Your key is in your pocket. There’s a roll by the fire\nuntil 11:00. Take your whistle to Orchard Stables\nwhen you’re ready to pick a horse.",18,PAPER)
	_label(_review,Rect2(660,474,552,33),"Explore at your own pace. Jobs can wait.",17,MINT)
	_label(_review,Rect2(660,548,552,40),"Starting creates a separate solo save.",16,MUTED)
	var previous := _button(_review,Rect2(660,610,158,55),"Back",back)
	_confirm = _button(_review,Rect2(830,610,382,55),"Confirm & start",_start,true)
	previous.focus_neighbor_right = previous.get_path_to(_confirm)
	_confirm.focus_neighbor_left = _confirm.get_path_to(previous)

func _start() -> void:
	if new_journey and _review.is_visible_in_tree():
		_review.hide()
		saved.emit(draft)

func _resize() -> void:
	_panel.scale = Vector2.ONE * minf(size.x/Stage.CANVAS.x,size.y/Stage.CANVAS.y)
	_panel.position = (size-_panel.size*_panel.scale)*.5
	if _keyboard:
		_keyboard.scale = _panel.scale
		_keyboard.position = _panel.position

func _box(bg: Color, edge: Color, width := 1, radius := 11) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	return style

func _label(parent: Control, rect: Rect2, words: String, height: int, colour: Color, serif := false,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	parent.add_child(label)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.position = rect.position
	label.size = rect.size
	label.text = words
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",height)
	label.add_theme_color_override("font_color",colour)
	if serif:
		label.add_theme_font_override("font",SERIF)
	return label

func _button(parent: Control, rect: Rect2, words: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	parent.add_child(button)
	button.text = words
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.pressed.connect(action)
	button.gui_input.connect(_accept.bind(button))
	button.add_theme_font_size_override("font_size",19 if primary else 17)
	for state in ["normal","hover","pressed","focus"]:
		var lit: bool = state != "normal"
		var bg := Color("3c3050") if lit else PLUM
		if primary:
			bg = Color("ffe3af") if lit else GOLD
		var box := _box(bg,GOLD if lit or primary else EDGE)
		if state == "focus":
			box.draw_center = false
			box.border_color = MINT
			box.set_border_width_all(2)
			box.set_expand_margin_all(3)
		button.add_theme_stylebox_override(state,box)
		button.add_theme_color_override("font_"+("" if state == "normal" else state+"_")+"color",INK if primary else PAPER)
	return button

func _accept(event: InputEvent, button: Button) -> void:
	if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_A and event.pressed:
		button.accept_event()
		button.pressed.emit()

func _build_cards() -> void:
	for i in Looks.PRESETS.size():
		var look := Looks.preset(i)
		var origin := CARD_ORIGIN + Vector2(i%CARDS_PER_ROW,floori(float(i)/CARDS_PER_ROW))*(CARD_SIZE+Vector2.ONE*GAP)
		var card := _button(_picks,Rect2(origin,CARD_SIZE),"",_pick.bind(i))
		stage.portrait(card,i)
		_label(card,Rect2(0,121,176,35),look.name,18,PAPER,true)
		var tick := _label(card,Rect2(139,10,26,26),"✓",17,INK)
		tick.add_theme_stylebox_override("normal",_box(GOLD,GOLD,1,13))
		_badges.append(tick)
		_cards.append(card)

func _build_rows() -> void:
	for i in ROWS.size():
		var key: String = ROWS[i]
		var button := _button(_custom,Rect2(660,208+i*ROW_PITCH,552,55),"",_step.bind(i,1))
		_rows.append(button)
		_label(button,Rect2(20,0,175,55),ROW_LABELS[i],17,MUTED,false,HORIZONTAL_ALIGNMENT_LEFT)
		_values.append(_label(button,Rect2(234,0,253,55),"",18,PAPER,true))
		if key in ["skin","hair_colour","dye"]:
			var swatch := Panel.new()
			swatch.mouse_filter = MOUSE_FILTER_IGNORE
			swatch.position = Vector2(241,16)
			swatch.size = Vector2(23,23)
			button.add_child(swatch)
			_swatches[key] = swatch
		for direction in [-1,1]:
			var arrow := _button(button,Rect2(166 if direction < 0 else 493,5,52,45),
					"‹" if direction < 0 else "›",_step.bind(i,direction))
			arrow.focus_mode = FOCUS_NONE
			arrow.add_theme_font_size_override("font_size",28)
			arrow.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			arrow.add_theme_color_override("font_color",GOLD)
		button.gui_input.connect(_row_input.bind(i))

func _row_input(event: InputEvent, i: int) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_rows[i].accept_event()
		_step(i,-1 if event.is_action_pressed("ui_left") else 1)

func _step(i: int, direction: int) -> void:
	var key: String = ROWS[i]
	draft[key] = wrapi(draft[key]+direction,0,Looks.OPTIONS[key].size())
	_rows[i].grab_focus()
	_refresh()

func _pick(i: int) -> void:
	var previous: String = draft.name
	draft = Looks.preset(i)
	if _named:
		draft.name = previous
	stage.yaw = Stage.START_YAW
	_refresh()

func _select(button: Button, active: bool, tint := PLUM) -> void:
	var bg := PLUM.lerp(tint,.30)
	button.add_theme_stylebox_override("normal",_box(bg,GOLD if active else EDGE,2 if active else 1))
	button.add_theme_stylebox_override("hover",_box(bg.lightened(.09),GOLD,2 if active else 1))
	button.add_theme_color_override("font_color",GOLD if active else PAPER)

func _refresh() -> void:
	_title.text = Looks.PRESETS[draft.preset]
	_name.text = "Name   ·   "+draft.name
	stage.dress(draft)
	_pose.text = "Pose   ·   " + Stage.POSES[stage.pose]
	for i in _cards.size():
		_select(_cards[i],i == draft.preset,Looks.DYES[i].cloth)
		_badges[i].visible = i == draft.preset
	for i in ROWS.size():
		var key: String = ROWS[i]
		_values[i].text = Looks.OPTIONS[key][draft[key]]
	_swatches.skin.add_theme_stylebox_override("panel",_box(Looks.SKIN[draft.skin],PAPER,1,12))
	_swatches.hair_colour.add_theme_stylebox_override("panel",_box(Looks.HAIR_COLOURS[draft.hair_colour],PAPER,1,12))
	_swatches.dye.add_theme_stylebox_override("panel",_box(Looks.DYES[draft.dye].cloth,PAPER,1,12))
	_update_hint()

func _update_hint() -> void:
	if _picks.visible:
		_hint.text = "Pick a look, change your name or customise your outfit." if new_journey else "Save a look or customise it with a hoodie, armour and more."
	elif draft.hair == Looks.HOOD:
		_hint.text = "Change Hair & hood to reveal your face and hair."
	else:
		_hint.text = "Use left and right to change each option."

func _switch(custom: bool) -> void:
	_picks.visible = not custom
	_custom.visible = custom
	_select(_tabs[0],not custom,Color("a67548") if not custom else PLUM)
	_select(_tabs[1],custom,Color("a67548") if custom else PLUM)
	var first := _rows[0] if custom else _cards[draft.preset]
	for tab in _tabs:
		tab.focus_neighbor_bottom = tab.get_path_to(first)
		tab.focus_neighbor_top = tab.get_path_to(_name)
	_name.focus_neighbor_bottom = _name.get_path_to(_tabs[int(custom)])
	var items := _rows if custom else _cards
	var columns := 1 if custom else CARDS_PER_ROW
	for i in items.size():
		var up := items[i-columns] if i >= columns else _tabs[int(custom)]
		var down := items[i+columns] if i+columns < items.size() else _save
		items[i].focus_neighbor_top = items[i].get_path_to(up)
		items[i].focus_neighbor_bottom = items[i].get_path_to(down)
	_save.focus_neighbor_top = _save.get_path_to(items.back())
	_back.focus_neighbor_top = _back.get_path_to(items[items.size()-columns])
	first.grab_focus()
	_update_hint()

func _next_pose() -> void:
	stage.pose = (stage.pose+1)%Stage.POSES.size()
	_pose.text = "Pose   ·   "+Stage.POSES[stage.pose]

func _commit() -> void:
	if new_journey:
		_editor.hide()
		_review_name.text = draft.name
		_review.show()
		_confirm.grab_focus()
		return
	if profile and Looks.save(draft) != OK:
		_error.text = "Couldn’t save your character. Check your storage and try again."
		return
	saved.emit(draft)

func back() -> void:
	if _keyboard:
		_close_name()
	elif new_journey and _review.is_visible_in_tree():
		_review.hide()
		_editor.show()
		_save.grab_focus()
	elif _custom.visible:
		_switch(false)
	else:
		cancelled.emit()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed():
		return
	if event is InputEventKey and event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE,KEY_SPACE]:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		if not _keyboard and event.button_index == JOY_BUTTON_X:
			get_viewport().set_input_as_handled()
			_next_pose()
		elif not _keyboard and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			get_viewport().set_input_as_handled()
			stage.yaw += TURN_STEP * (-1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
	elif not _keyboard and event is InputEventKey and event.keycode == KEY_X and not event.echo:
		get_viewport().set_input_as_handled()
		_next_pose()
	elif _keyboard and event is InputEventKey:
		match event.keycode:
			KEY_BACKSPACE: _key("Delete")
			KEY_ENTER, KEY_KP_ENTER: _accept_name()
			KEY_ESCAPE: _close_name()
			_:
				if event.unicode < 32 or event.ctrl_pressed or event.alt_pressed:
					return
				_key(String.chr(event.unicode),true)
		get_viewport().set_input_as_handled()

func _edit_name() -> void:
	_panel.hide()
	_fresh = true
	_keyboard = Panel.new()
	add_child(_keyboard)
	_keyboard.size = Stage.CANVAS
	_keyboard.scale = _panel.scale
	_keyboard.position = _panel.position
	_keyboard.add_theme_stylebox_override("panel",_box(INK,INK))
	_label(_keyboard,Rect2(0,74,1280,60),"Your name",39,PAPER,true)
	_label(_keyboard,Rect2(0,136,1280,32),"Type or choose letters   ·   Up to %d characters"%Looks.MAX_NAME,17,MUTED)
	_typed = _label(_keyboard,Rect2(303,192,674,65),draft.name,27,GOLD)
	_typed.add_theme_stylebox_override("normal",_box(PLUM,GOLD))
	for i in NAME_KEYS.length():
		var column := i%KEYS_PER_ROW
		var row := floori(float(i)/KEYS_PER_ROW)
		var key := _button(_keyboard,Rect2(303+76*column,280+64*row,66,54),NAME_KEYS[i],_key.bind(NAME_KEYS[i]))
		if i == 0:
			key.grab_focus()
	_button(_keyboard,Rect2(303,544,144,52),"Back",_close_name)
	_button(_keyboard,Rect2(457,544,155,52),"Space",_key.bind(" "))
	_button(_keyboard,Rect2(622,544,160,52),"Delete",_key.bind("Delete"))
	_button(_keyboard,Rect2(792,544,185,52),"Done",_accept_name,true)

func _key(value: String, physical := false) -> void:
	var current := "" if _fresh and value != "Delete" else _typed.text
	if value == "Delete":
		current = current.left(-1)
	elif current.length() >= Looks.MAX_NAME or not Looks.valid_name("A"+value+"A"):
		return
	else:
		current += value if physical or current.is_empty() or current.ends_with(" ") else value.to_lower()
	_typed.text = current
	_fresh = false

func _accept_name() -> void:
	var name_input := _typed.text.strip_edges()
	if not Looks.valid_name(name_input):
		_typed.text = draft.name
		_fresh = true
		return
	draft.name = name_input
	_named = true
	_name.text = "Name   ·   "+draft.name
	_close_name()

func _close_name() -> void:
	_keyboard.hide()
	_keyboard.queue_free()
	_keyboard = null
	_panel.show()
	_name.grab_focus()
