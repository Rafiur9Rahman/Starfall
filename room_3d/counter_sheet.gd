extends "res://room_3d/bag_panel.gd"
## Deliberate choices use the Item Box type, focus and wallet conventions.
## Moving the preview is local. Only an explicit Place sends coordinates.
const Floor := preload("res://room_3d/cottage_board.gd")
const Plan := Floor.Plan
const ROW_HEIGHT := 55
const PREVIEW_REFRESH := .2
const BACK := -1
const EXIT := -2
var ticket := 0
var waiting := false
var options: Array[Button] = []
var floorplan: Floor
var item := ""
var preview_id := ""
var cursor := Vector3i.ZERO
var place_button: Button
var page_name := ""
var _check_again := 0.
var _occupants := []
var _in_use := false
var _overview: Panel
var _caption: Label

func _fit() -> void:
	super._fit()
	if _overview and page:
		_overview.scale = page.scale
		_overview.position = page.position+Vector2(230,632)*page.scale

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and _overview and _overview.visible:
		_look(false)

func _look(held: bool) -> void:
	if _overview.visible==held:
		return
	room.housing.view.look_down(held)
	_overview.visible = held
	page.visible = not held

func present(data: Dictionary) -> void:
	waiting = false
	set_process(false)
	if item:
		_overview.hide()
		_overview.queue_free()
		_overview = null
		room.housing.view.preview("",[],true)
	item = ""
	options.clear()
	page_name = data.get("name","")
	if not data.has("ticket"):
		if is_open():
			close()
		if data.get("notice",""):
			room.hud.notify(data.notice)
		return
	ticket = data.ticket
	sheet(data.section,data.title,data.get("foot",""))
	veil.color = Color("100b21ac")
	room.fx.play("paper")
	if data.has("edit"):
		_editor(data)
		return
	# A two-column board leaves room for complete terms and balances,
	# including the longer Gold/Silver/Copper labels at 720p.
	panel(page,Rect2(144,177,468,379),PLUM,EDGE,14)
	label(page,Rect2(172,200,414,30),data.get("sub",""),18,GOLD,true)
	var details := label(page,Rect2(172,246,412,266),data.line,19,PAPER)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	details.add_theme_constant_override("line_spacing",5)
	if data.get("icon",""):
		Icon.place(page,data.icon,Rect2(531,189,52,52))
	var rows: Array = data.rows
	for i in rows.size():
		var row: Array = rows[i]
		var tone := DISABLED if not row[1] else PRIMARY if data.get("confirm",false) and i==0 else 0
		var choice := button(page,Rect2(647,179+i*ROW_HEIGHT,486,44),row[0],_submit.bind(i),tone)
		options.append(choice)
	label(page,Rect2(147,546,700,41),"D-pad / ↑ ↓   Choose      A / E   Select      B / Esc   Back",15,MUTED)
	var back := button(page,Rect2(978,585,155,43),"Back",_submit.bind(BACK))
	options.append(back)
	var enabled := options.filter(func(b): return not b.disabled)
	for j in enabled.size():
		link(enabled[j],SIDE_TOP,enabled[wrapi(j-1,0,enabled.size())])
		link(enabled[j],SIDE_BOTTOM,enabled[(j+1)%enabled.size()])
	var index: int = data.get("focus",0)
	var target := options[clampi(index,0,options.size()-1)]
	if target.disabled:
		target = enabled.front()
	target.grab_focus()

func _submit(index: int) -> void:
	if waiting or not is_open():
		return
	waiting = true
	room.desk.request(ticket,index,cursor if item else Vector3i.ZERO)

func _editor(data: Dictionary) -> void:
	# Keep the world and the real preview visible beside the plan.
	for child in page.get_children():
		child.hide()
	veil.color = Color("100b210f")
	item = data.edit
	preview_id = data.id
	cursor = data.cell
	panel(page,Rect2(26,20,432,679),INK,Color("b4885e"),16)
	label(page,Rect2(50,37,386,28),"CLOVER ROW    /    ARRANGE",14,MINT)
	label(page,Rect2(50,66,386,39),Plan.PIECES[item].name,28,PAPER,true)
	floorplan = Floor.new()
	floorplan.position = Vector2(50,120)
	floorplan.size = Plan.SIZE*Floor.UNIT
	floorplan.layout = data.layout
	floorplan.current = item
	page.add_child(floorplan)
	floorplan.gui_input.connect(_point)
	status = label(page,Rect2(50,445,385,54),"",17,MINT)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(page,Rect2(50,501,396,33),"D-pad / WASD   Move     ·     Click to position",16,MUTED)
	place_button = button(page,Rect2(50,550,188,45),"A / E    Place",_submit.bind(0),PRIMARY)
	button(page,Rect2(248,550,186,45),"X / R    Rotate",_rotate)
	button(page,Rect2(50,606,188,45),"Y / T    Store",_submit.bind(1),0 if data.rows[1][1] else DISABLED)
	button(page,Rect2(248,606,186,45),"B / Esc    Back",_submit.bind(BACK))
	label(page,Rect2(50,655,385,28),"Front edge glows   ·   Hold LB / Tab / RMB for room",14,MUTED)
	_overview = panel(veil,Rect2(0,0,820,74),INK,Color("b4885e"),16)
	_overview.hide()
	_caption = label(_overview,Rect2(12,6,796,31),"",18,MINT,false,HORIZONTAL_ALIGNMENT_CENTER)
	label(_overview,Rect2(12,39,796,25),"D-pad / WASD   Move      X / R   Rotate      Release to return to the plan",16,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
	_fit()
	_preview()
	set_process(true)

func _process(delta: float) -> void:
	if not item or waiting:
		return
	_check_again -= delta
	if _check_again<=0:
		_check_again = PREVIEW_REFRESH
		if _occupants!=room.housing.people(preview_id) or _in_use!=(item in room.housing.seats(preview_id)):
			_preview()

func _point(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var next := floorplan.pick(event.position)
		cursor.x = next.x
		cursor.y = next.y
		_preview()

func _rotate() -> void:
	cursor.z = (cursor.z+1)%Plan.TURNS
	_preview()

func _preview() -> void:
	cursor.x = clampi(cursor.x,-Plan.LIMIT.x,Plan.LIMIT.x)
	cursor.y = clampi(cursor.y,-Plan.LIMIT.y,Plan.LIMIT.y)
	var cell := [cursor.x,cursor.y,cursor.z]
	var proposed := floorplan.layout.duplicate()
	proposed[item] = cell
	_occupants = room.housing.people(preview_id)
	_in_use = item in room.housing.seats(preview_id)
	floorplan.people = _occupants
	var trouble := Plan.obstruction(proposed,_occupants)
	if not trouble and proposed==floorplan.layout:
		trouble = "Move or rotate to try a new spot"
	if _in_use:
		trouble = "Someone’s using that chair"
	floorplan.problem = trouble
	floorplan.trial = cell
	floorplan.queue_redraw()
	status.text = trouble if trouble else "Clear   ·   Place to save the change"
	status.add_theme_color_override("font_color",ROSE if trouble else MINT)
	place_button.disabled = not trouble.is_empty()
	_caption.text = Plan.PIECES[item].name+"    ·    "+(trouble if trouble else "Clear")
	_caption.add_theme_color_override("font_color",ROSE if trouble else MINT)
	room.housing.view.preview(item,cell,trouble.is_empty(),_in_use)

func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if item and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		_look(event.is_pressed())
		return
	# Consume before ui_accept can reach a focused purchase button.
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	var key: int = event.keycode if event is InputEventKey else -1
	var pad: int = event.button_index if event is InputEventJoypadButton else -1
	if item and (key==KEY_TAB or pad==JOY_BUTTON_LEFT_SHOULDER):
		_look(event.is_pressed())
		return
	if not event.is_pressed() or waiting:
		return
	var step := Vector2i.ZERO
	if key in [KEY_UP,KEY_W] or pad==JOY_BUTTON_DPAD_UP:
		step.y = -1
	elif key in [KEY_DOWN,KEY_S] or pad==JOY_BUTTON_DPAD_DOWN:
		step.y = 1
	elif key in [KEY_LEFT,KEY_A] or pad==JOY_BUTTON_DPAD_LEFT:
		step.x = -1
	elif key in [KEY_RIGHT,KEY_D] or pad==JOY_BUTTON_DPAD_RIGHT:
		step.x = 1
	if step:
		if item:
			cursor.x += step.x
			cursor.y += step.y
			_preview()
		else:
			_move_focus(step.x+step.y)
		return
	if event.is_echo():
		return
	if key==KEY_ESCAPE or pad==JOY_BUTTON_B:
		_submit(BACK)
	elif key==KEY_F2 or pad==JOY_BUTTON_START:
		_submit(EXIT)
	elif key==KEY_F11:
		room.orbit.fullscreen()
	elif item and (key==KEY_R or pad==JOY_BUTTON_X):
		_rotate()
	elif item and _overview.visible:
		return # Release to see the placement controls before committing.
	elif item and (key==KEY_T or pad==JOY_BUTTON_Y):
		if floorplan.layout.has(item):
			_submit(1)
	elif key in [KEY_E,KEY_ENTER,KEY_SPACE] or pad==JOY_BUTTON_A:
		if item:
			if not place_button.disabled:
				_submit(0)
			return
		var current := get_viewport().gui_get_focus_owner()
		if current in options and not current.disabled:
			current.pressed.emit()

func _move_focus(step: int) -> void:
	var enabled := options.filter(func(b): return not b.disabled)
	var at := enabled.find(get_viewport().gui_get_focus_owner())
	enabled[wrapi(at+step,0,enabled.size())].grab_focus()
