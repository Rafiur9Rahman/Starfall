extends RefCounted
## Shared by the opening menu and the paused, disposable room. Only the
## latter exposes “Equip & resume”. Back always discards pending edits.
const Tour := preload("res://room_3d/expeditions/dungeon_tour.gd")
const BUTTON_GAP := 5
const EDGE := 48
var menu
var editing := {}
var running := false
var _title:Label
var _hint:Label
var rows:Array[Button] = []
var commit:Button
var equip:Button
var quit:Button
var cancel:Button

func open(owner,active:Dictionary) -> void:
	menu = owner
	running = not active.is_empty()
	editing = (active if running else Tour.FIRST).duplicate()
	menu._screen(menu.Page.TOUR,"P L A Y T E S T     /     N O   S A V E S","Dungeon travel")
	_title = menu._label("",16,menu.MINT)
	rows.clear()
	for i in Tour.FIELDS.size():
		var strip := HBoxContainer.new()
		menu._column.add_child(strip)
		strip.add_theme_constant_override("separation",BUTTON_GAP)
		_arrow(strip,i,-1)
		var primary:Button = menu._button(strip,"",_cycle.bind(i,1))
		primary.gui_input.connect(_navigate.bind(i,primary))
		primary.focus_neighbor_left = NodePath(".")
		primary.focus_neighbor_right = NodePath(".")
		rows.append(primary)
		_arrow(strip,i,1)
	_hint = menu._label("",16,menu.PAPER)
	commit = menu._button(menu._column,"Teleport & reset" if running else "Teleport",_submit.bind(true))
	_tint(commit)
	equip = null
	quit = null
	var actions := HBoxContainer.new()
	menu._column.add_child(actions)
	if running:
		equip = menu._button(actions,"Equip & resume",_submit.bind(false))
		quit = menu._button(actions,"End test",menu.leave_requested.emit)
	cancel = menu._button(actions,"Back",menu.back)
	# Godot’s geometric fallback otherwise prefers the centred End test.
	var below:Button = equip if running else cancel
	commit.focus_neighbor_bottom = commit.get_path_to(below)
	for button:Button in actions.get_children():
		button.focus_neighbor_top = button.get_path_to(commit)
		button.focus_neighbor_bottom = button.get_path_to(rows[0])
	rows[0].focus_neighbor_top = rows[0].get_path_to(below)
	menu._label("←  →   Change     ·     Start / Esc   Travel     ·     No saves",14,menu.MUTED)
	_refresh()
	rows[0].grab_focus()

func _tint(button:Button) -> void:
	var fill = menu._box(Color("29524e"),Color("459c90"),14,8)
	button.add_theme_stylebox_override("normal",fill)
	button.add_theme_color_override("font_color",menu.PAPER)

func _arrow(strip:HBoxContainer,i:int,step:int) -> void:
	var b:Button = menu._button(strip,"‹" if step<0 else "›",_cycle.bind(i,step))
	b.custom_minimum_size.x = EDGE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = ("Previous " if step<0 else "Next ")+Tour.CAPTIONS[i].to_lower()

func _navigate(event:InputEvent,i:int,b:Button) -> void:
	var step := int(event.is_action_pressed("ui_right"))-int(event.is_action_pressed("ui_left"))
	if event is InputEventJoypadButton and event.pressed:
		step = int(event.button_index==JOY_BUTTON_DPAD_RIGHT)-int(event.button_index==JOY_BUTTON_DPAD_LEFT)
	if step:
		b.accept_event()
		_cycle(i,step)

func _cycle(row:int,step:int) -> void:
	Tour.cycle(editing,row,step)
	_refresh()
	rows[row].grab_focus()

func _refresh() -> void:
	_title.text = Tour.describe(editing)
	_title.add_theme_color_override("font_color",Tour.Map.PAINT[editing.site])
	for row in rows.size():
		rows[row].text = Tour.CAPTIONS[row]+"   ·   "+Tour.choice(editing,row)
	_hint.text = Tour.preview(editing)

func _submit(reset:bool) -> void:
	if menu._page==menu.Page.TOUR and menu.is_open() and Tour.allowed(editing):
		menu.tour_requested.emit(editing.duplicate(),reset)
