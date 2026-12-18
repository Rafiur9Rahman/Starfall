extends Control
## Player-operated brass planisphere. Rotation is local. A completed chart
## goes through the same host-side station and duplicate checks as a craft.
const Chart := preload("res://room_3d/bent_oar.gd")
const Ward := preload("res://room_3d/window_story.gd")
const SERIF := preload("res://data/theme/shop_serif.tres")
const DESK := Vector2(1280,720)
const ORIGIN := Vector2(367,361)
const FRAME := Rect2(52,66,1176,592)
const LEFT := 716
const ROW := Vector2(437,64)
const COLUMN := ["Inner ring","Middle ring","Outer ring"]
const ROWS := [270,346,422]
const CONFIRM := Rect2(716,512,437,60)
const RETURN := Rect2(978,587,175,49)
const GOLD := Color("f4c578")
const INK := Color("151632")
const SLATE := Color("302a54")
const MIST := Color("c7c7ec")
const MINT := Color("91f6da")
const CREAM := Color("fff0d1")
const BRASS := Color("af794a")
const WASH := Color("110e20cb")
const RESPONSE := 22.0
const HIT_RETURN := 10
const HIT_CONFIRM := 9
const STICKS := .68
const RELAX := .32
var hud
var selected := 0
var ticks := []
var angle := []
var recorded := false
var _pad := false
var _down := -1
var _stick := Vector2.ZERO
var _hover := -1

func build(root_hud) -> void:
	hud = root_hud
	hud.panel.add_child(self)
	custom_minimum_size = DESK
	focus_mode = FOCUS_ALL
	mouse_filter = MOUSE_FILTER_STOP
	hide()
	set_process(false)

func begin(already: bool) -> void:
	selected = 0
	_down = -1
	_hover = -1
	_stick = Vector2.ZERO
	recorded = already
	ticks = [0,0,0] if already else Chart.SEED.duplicate()
	angle = ticks.map(func(n): return Chart.ANGLE*n)
	show()
	hud.panel.show()
	resize_to_fit()
	grab_focus()
	queue_redraw()
	hud.get_parent().fx.play("keys",.76,.35)

func put_away() -> void:
	if visible:
		set_process(false)
		hide()
		hud.panel.scale = Vector2.ONE
		hud.panel.reset_size()

func resize_to_fit() -> void:
	var view := get_viewport_rect().size
	var factor := minf(view.x/DESK.x,view.y/DESK.y)
	hud.panel.size = DESK
	hud.panel.scale = Vector2.ONE*factor
	hud.panel.position = ((view-DESK*factor)*.5).round()

func device(pad: bool) -> void:
	_pad = pad
	if visible:
		queue_redraw()

func _aligned(i: int) -> bool:
	return posmod(ticks[i],Chart.STEPS)==0

func solved() -> bool:
	return _aligned(0) and _aligned(1) and _aligned(2)

func _twist(direction: int) -> void:
	if recorded:
		return
	ticks[selected] += direction
	if Settings.reduced_motion:
		angle[selected] = ticks[selected]*Chart.ANGLE
	else:
		set_process(true)
	if _aligned(selected):
		hud.get_parent().fx.play("bell",[.85,1.07,1.275][selected],.78)
	else:
		hud.get_parent().fx.play("keys",.98,.23)
	queue_redraw()

func _process(delta: float) -> void:
	var sliding := false
	for i in angle.size():
		var goal: float = ticks[i]*Chart.ANGLE
		angle[i] = lerpf(angle[i],goal,1.0-exp(-RESPONSE*delta))
		if absf(goal-angle[i])<.002:
			angle[i] = goal
		else:
			sliding = true
	set_process(sliding)
	queue_redraw()

func _accept() -> void:
	if recorded:
		hud.chosen.emit("")
	elif solved():
		hud.get_parent().fx.play("paper")
		hud.chosen.emit(Ward.CHART)
	else:
		for step in COLUMN.size():
			selected = (selected+1)%COLUMN.size()
			if not _aligned(selected):
				break
		queue_redraw()

func _step(axis: int, direction: int) -> void:
	if axis==0:
		_twist(direction)
	else:
		selected = wrapi(selected+direction,0,COLUMN.size())
		queue_redraw()

func handle(event: InputEvent) -> bool:
	if event is InputEventKey and event.echo:
		return true
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var axis: int = event.axis
		if absf(event.axis_value)<RELAX:
			_stick[axis] = 0.0
		elif absf(event.axis_value)>STICKS and _stick[axis]==0.0:
			_stick[axis] = signf(event.axis_value)
			if _stick[1-axis]==0:
				_step(axis,int(_stick[axis]))
		return true
	var key := int(event.keycode) if event is InputEventKey and event.pressed else -1
	var pad := int(event.button_index) if event is InputEventJoypadButton and event.pressed else -1
	if key==KEY_ESCAPE or pad==JOY_BUTTON_B:
		hud.chosen.emit("")
	elif key in [KEY_ENTER,KEY_SPACE,KEY_E] or pad==JOY_BUTTON_A:
		_accept()
	elif key in [KEY_LEFT,KEY_A] or pad==JOY_BUTTON_DPAD_LEFT:
		_step(0,-1)
	elif key in [KEY_RIGHT,KEY_D] or pad==JOY_BUTTON_DPAD_RIGHT:
		_step(0,1)
	elif key in [KEY_UP,KEY_W] or pad==JOY_BUTTON_DPAD_UP:
		_step(1,-1)
	elif key in [KEY_DOWN,KEY_S] or pad==JOY_BUTTON_DPAD_DOWN:
		_step(1,1)
	elif key==KEY_TAB:
		_step(1,-1 if event.shift_pressed else 1)
	else:
		return false
	return true

func _hit(p: Vector2) -> int:
	if CONFIRM.has_point(p):
		return HIT_CONFIRM
	if RETURN.has_point(p):
		return HIT_RETURN
	for i in ROWS.size():
		if Rect2(Vector2(LEFT,ROWS[i]),ROW).has_point(p):
			return i*3+(0 if p.x<LEFT+69 else 2 if p.x>LEFT+ROW.x-69 else 1)
		if absf(p.distance_to(ORIGIN)-Chart.RADIUS[i])<=28:
			return i*3+1
	return -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var at := _hit(event.position)
		if at!=_hover:
			_hover = at
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if at>=0 else CURSOR_ARROW
			queue_redraw()
		if event is InputEventMouseButton:
			accept_event()
			if event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
				hud.chosen.emit("")
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				if at>=0 and at<HIT_CONFIRM:
					selected = floori(at/3.0)
				_twist(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if event.pressed:
					_down = at
				elif at>=0 and at==_down:
					_down = -1
					if at==HIT_CONFIRM:
						_accept()
					elif at==HIT_RETURN:
						hud.chosen.emit("")
					else:
						selected = floori(at/3.0)
						if at%3!=1:
							_twist(at%3-1)
						queue_redraw()
		return
	if handle(event):
		accept_event()

func _tile(rect: Rect2, fill: Color, edge: Color, radius := 10, outline := 2) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(outline)
	box.set_corner_radius_all(radius)
	draw_style_box(box,rect)

func _text(x: float, baseline: float, line: String, fs: int, tint: Color, serif := false, width := -1.0) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(SERIF if serif else get_theme_default_font(),Vector2(x,baseline),line,align,width,fs,tint)

func _point(pos: Vector2, r: float, c: Color) -> void:
	var tips := PackedVector2Array()
	for i in 8:
		tips.append(pos+Vector2.UP.rotated(i*PI*.25)*(r*.36 if i%2 else r))
	draw_colored_polygon(tips,c)

func _dial() -> void:
	draw_circle(ORIGIN,267,Color("0a1025"),true,-1,true)
	for ring in [[268,BRASS,3],[262,GOLD,1],[239,BRASS,1],[229,Color("465377"),1]]:
		draw_circle(ORIGIN,ring[0],ring[1],false,ring[2],true)
	for i in 96:
		var p := Vector2.UP.rotated(i*TAU/96)
		var large := i%8==0
		draw_line(ORIGIN+p*(241 if large else 249),ORIGIN+p*258,GOLD if large else BRASS,2.7 if large else 1.0,true)
		if large:
			_point(ORIGIN+p*233,6.5 if i%24==0 else 3.8,GOLD)
	for i in 103:
		var p := Vector2.UP.rotated(i*2.399964)*sqrt(i/103.0)*226
		draw_circle(ORIGIN+p,.85 if i%4 else 1.6,Color("a0b5d874"),true,-1,true)
	for i in COLUMN.size():
		var active := i==selected and not solved()
		var radius: float = Chart.RADIUS[i]
		var tint := MINT if _aligned(i) else GOLD if active else Color("637293")
		if active:
			draw_circle(ORIGIN,radius,Color("edb75e24"),false,27,true)
		draw_circle(ORIGIN,radius,tint,false,2.35 if active else 1.15,true)
		for slot in Chart.STEPS:
			var mark := ORIGIN+Vector2.UP.rotated(slot*Chart.ANGLE)*radius
			draw_circle(mark,2.45,tint,true,-1,true)
		var socket: Vector2 = ORIGIN+Chart.STARS[Chart.GUIDE[i]]
		draw_circle(socket,15.0,INK,true,-1,true)
		draw_circle(socket,15.0,tint,false,2.6,true)
		draw_circle(socket,10.7,tint,false,1.0,true)
	var stars := PackedVector2Array()
	for i in Chart.STARS.size():
		var ring: int = Chart.RINGS[i]
		var offset: Vector2 = Chart.STARS[i]
		stars.append(ORIGIN+(offset.rotated(angle[ring]) if ring>=0 else offset))
	for line in Chart.LINES:
		var both := true
		for i in line:
			if Chart.RINGS[i]>=0 and not _aligned(Chart.RINGS[i]):
				both = false
		if both or Chart.RINGS[line[0]]==Chart.RINGS[line[1]]:
			draw_line(stars[line[0]],stars[line[1]],MINT if both else Color("788fba"),2.58,true)
	for i in stars.size():
		var anchor := i in Chart.GUIDE
		var r := 13.6 if anchor else 7.9
		var tint := GOLD if anchor and not _aligned(Chart.RINGS[i]) else CREAM
		draw_circle(stars[i],r*1.1,Color("e2efff22"),true,-1,true)
		_point(stars[i],r,tint)

func _draw() -> void:
	draw_rect(Rect2(Vector2(-2400,-1600),Vector2(6100,3900)),WASH)
	_tile(FRAME,INK,BRASS,24,3)
	_tile(FRAME.grow(-8),Color.TRANSPARENT,GOLD,19,1)
	_dial()
	draw_line(Vector2(668,122),Vector2(668,600),Color("795c58"),1,true)
	for y in [121,361,601]:
		_point(Vector2(668,y),7,GOLD)
	_text(LEFT,126,"O B S E R V A T O R Y     M U S E U M",16,GOLD)
	_text(LEFT,179,"The Bent Oar",37,CREAM,true)
	if solved():
		_text(LEFT,218,"The last ferry’s guide through the fog.",20,MINT)
		_text(LEFT,245,"Show the chart to Nico at the hospital.",20,MIST)
	else:
		_text(LEFT,218,"Turn each ring until its gold star",21,MIST)
		_text(LEFT,245,"fits the empty circle.",21,MIST)
	for i in ROWS.size():
		var y: int = ROWS[i]
		var active := selected==i and not solved()
		var edge := GOLD if active else Color("625779")
		_tile(Rect2(Vector2(LEFT,y),ROW),Color("403355") if active else SLATE,edge,14,2 if active else 1)
		_text(LEFT+71,y+40,COLUMN[i],20,CREAM,true)
		if _aligned(i):
			_text(LEFT+252,y+39,"Aligned",19,MINT)
		else:
			_text(LEFT+252,y+39,"%02d / %d"%[posmod(ticks[i],Chart.STEPS)+1,Chart.STEPS],18,MIST)
		for side in [-1,1]:
			var x := LEFT+33 if side<0 else LEFT+405
			var p := Vector2(x,y+32)
			var hot: bool = _hover==3*i+1+side
			draw_circle(p,21,GOLD if hot else INK,true,-1,true)
			var chevron := PackedVector2Array([p+Vector2(-4*side,-8),p+Vector2(4*side,0),p+Vector2(-4*side,8)])
			draw_polyline(chevron,INK if hot else GOLD,3.2,true)
	var action := "Return to the gallery" if recorded else "Take the chart" if solved() else "Next ring"
	var mark := "A" if _pad else "E"
	_tile(CONFIRM,MINT if solved() else GOLD,CREAM if _hover==HIT_CONFIRM else BRASS,15)
	_text(LEFT,549,mark+"    "+action,22,INK,true,CONFIRM.size.x)
	_text(LEFT,619,"D-pad   Select & turn" if _pad else "Arrows   Select & turn",17,MIST)
	_text(1004,619,"B    Back" if _pad else "Esc    Back",18,GOLD if _hover==HIT_RETURN else CREAM)
