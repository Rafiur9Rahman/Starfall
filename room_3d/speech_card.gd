extends Control
## An ivory sheet, a two-stroke pointer and a separate name tab. The
## words are a native Control, independent of the selectable reply list.
const Words := preload("res://room_3d/dialogue_words.gd")
const INK := Color("2d1e35")
const LINEN := Color("fff0cb")
const LEATHER := Color("19132a")
const BRASS := Color("cb9359")
const GOLD := Color("ffcf78")
const SERIF := preload("res://data/theme/shop_serif.tres")
const INSET := 20.
const LINE_TOP := 23.
const LINE_BOTTOM := 7.
const GREETING_PAD := 10.
const SLIM_GREETING := 166.
const ABOVE_NAME := 20.
const TAIL := 12.
const TAIL_WIDTH := 10.
const SAFE := 18.
const PAGE_BAR := 37.
const PAGE_BUTTON := Vector2(71,31)
const FILL := 0
const LEFT := 1
const RIGHT := 2
const BELOW := 3
const AT_TABLE := 4
const CHAT_SIZE := Vector2(43,23)
const CHAT_POINT := 8.
const RADIUS := 17
var nameplate:Label
var role:Label
var speech:Words
var _badge := PanelContainer.new()
var _icon := preload("res://room_3d/speaker_mark.gd").new()
var _box:StyleBoxFlat
var _inner:StyleBoxFlat
var _tip := Vector2.ZERO
var _side := FILL
var _ambient := false
var _counter := Label.new()
var _prev := Button.new()
var _next := Button.new()
var _pad := false

func build(hud,title:Label,trade:Label,words:Words,ambient:=false) -> void:
	_ambient = ambient
	mouse_filter = MOUSE_FILTER_IGNORE if ambient else MOUSE_FILTER_STOP
	_box = hud._frame(LINEN,INK,0,0,RADIUS)
	_box.set_border_width_all(2)
	_box.shadow_size = 7
	_box.shadow_color = Color("1409205a")
	_box.shadow_offset = Vector2(1,4)
	_inner = hud._frame(Color.TRANSPARENT,BRASS,0,0,RADIUS-4)
	_inner.shadow_size = 0
	_inner.draw_center = false
	nameplate = title
	role = trade
	speech = words
	add_child(_badge)
	_badge.mouse_filter = MOUSE_FILTER_IGNORE
	_badge.add_theme_stylebox_override("panel",hud._frame(LEATHER,BRASS,13,6,11))
	var row := HBoxContainer.new()
	_badge.add_child(row)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",9)
	row.add_child(_icon)
	_icon.mouse_filter = MOUSE_FILTER_IGNORE
	_icon.custom_minimum_size = Vector2(22,23)
	hud._label(row,nameplate,19,GOLD,true)
	nameplate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud._label(row,role,15,LINEN)
	role.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(speech)
	hud._label(self,_counter,15,Words.EMPHASIS)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for button:Button in [_prev,_next]:
		add_child(button)
		button.focus_mode = FOCUS_NONE
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size",15)
		for state in ["normal","hover","pressed","disabled"]:
			var fill := LEATHER if state=="normal" else Words.EMPHASIS
			var frame:StyleBoxFlat = hud._frame(fill if state!="disabled" else Color("806957"),INK,4,2,9)
			frame.shadow_size = 0
			button.add_theme_stylebox_override(state,frame)
			button.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",LINEN)
		button.pressed.connect(turn.bind(-1 if button==_prev else 1))
	_prev.accessibility_name = "Previous page"
	_next.accessibility_name = "Next page"
	_badge.visible = not _ambient
	hide()

func _inset(width:float) -> float:
	return GREETING_PAD if _ambient and width<SLIM_GREETING else INSET

func natural(width:float,px:int) -> float:
	var extra := GREETING_PAD*2. if _ambient else LINE_TOP+LINE_BOTTOM
	return speech.prepare(width-2.*_inset(width),px)+extra

func measure(width:float,px:int,limit:=INF,person:=true) -> void:
	var extent := natural(width,px)
	var top := GREETING_PAD if _ambient else LINE_TOP
	var bottom := GREETING_PAD if _ambient else LINE_BOTTOM
	var pages := not _ambient and extent>limit
	var capacity := speech.lines.size()
	if pages:
		capacity = maxi(1,floori((limit-top-bottom-PAGE_BAR)/speech.line_height))
	speech.position = Vector2(_inset(width),top)
	speech.fit(capacity)
	size = Vector2(width,top+speech.size.y+bottom+(PAGE_BAR if pages else 0.))
	if not _ambient:
		_tab(person)
		_page_controls()
	else:
		_counter.hide()
		_prev.hide()
		_next.hide()
	queue_redraw()

func _tab(person:bool) -> void:
	var limit := size.x-2.*SAFE
	var title_size := 19
	var title_width := SERIF.get_string_size(nameplate.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x
	while title_width+64.>limit and title_size>15:
		title_size -= 1
		title_width = SERIF.get_string_size(nameplate.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x
	nameplate.add_theme_font_size_override("font_size",title_size)
	nameplate.clip_text = title_width+64.>limit
	nameplate.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nameplate.custom_minimum_size.x = minf(limit-64.,ceilf(title_width)+1.)
	role.visible = not person and role.text!="" and title_width+role.get_minimum_size().x+82.<=limit
	_badge.accessibility_name = nameplate.text+" "+role.text
	_badge.position = Vector2(SAFE,-ABOVE_NAME)
	_badge.reset_size()
	_icon.identify(nameplate.text,role.text,person)

func device(controller:bool) -> void:
	_pad = controller
	_page_controls()

func _page_controls() -> void:
	var more := speech.pages>1
	_counter.visible = more
	_prev.visible = more
	_next.visible = more
	if not more:
		return
	_counter.text = "%d / %d"%[speech.page+1,speech.pages]
	_prev.disabled = speech.page==0
	_next.disabled = speech.page+1==speech.pages
	_prev.text = "‹  LB" if _pad else "‹ PgUp"
	_next.text = "RB  ›" if _pad else "PgDn ›"
	var y := size.y-LINE_BOTTOM-PAGE_BAR+2.
	_prev.position = Vector2(INSET,y)
	_next.position = Vector2(size.x-INSET-PAGE_BUTTON.x,y)
	_prev.size = PAGE_BUTTON
	_next.size = PAGE_BUTTON
	_counter.position = Vector2(0,y)
	_counter.size = Vector2(size.x,PAGE_BUTTON.y)

func turn(step:int) -> void:
	speech.turn(step)
	_page_controls()

func _gui_input(event:InputEvent) -> void:
	if speech.pages<2 or not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		turn(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		accept_event()

func set_place(at:Vector2,side:=FILL,tip:=Vector2.ZERO) -> void:
	position = at.round()
	var end := tip.round()
	if _side!=side or _tip!=end:
		_side = side
		_tip = end
		queue_redraw()
	show()

func point_from(anchor:Vector2,at:Vector2) -> void:
	var right := at.x+size.x<anchor.x
	var y := clampf(anchor.y-at.y,25.,maxf(25.,size.y-25.))
	var x := size.x if right else 0.
	set_place(at,RIGHT if right else LEFT,Vector2(x,y))

func above(anchor:Vector2,view:Vector2) -> void:
	var x := clampf(anchor.x-size.x*.5,SAFE,view.x-size.x-SAFE)
	var y := anchor.y-TAIL-size.y
	set_place(Vector2(x,y),BELOW,Vector2(clampf(anchor.x-x,30.,size.x-30.),size.y))

# At the supper table a floating speech mark follows the current speaker.
func at_table(anchor:Vector2,at:Vector2) -> void:
	var point := Vector2(anchor.x,maxf(CHAT_SIZE.y+CHAT_POINT+SAFE,anchor.y))
	set_place(at,AT_TABLE,point-at)

func _chat_mark() -> void:
	var centre := _tip-Vector2.DOWN*(CHAT_POINT+CHAT_SIZE.y*.5)
	var stem := PackedVector2Array([_tip+Vector2(-7,-CHAT_POINT-2),_tip,_tip+Vector2(7,-CHAT_POINT-2)])
	draw_style_box(_box,Rect2(centre-CHAT_SIZE*.5,CHAT_SIZE))
	draw_colored_polygon(stem,LINEN)
	draw_polyline(stem,_box.border_color,2.,true)
	for i in [-1,0,1]:
		draw_circle(centre+Vector2.RIGHT*9*i,2.3,INK,true,-1,true)

func _draw() -> void:
	if not _box:
		return
	draw_style_box(_box,Rect2(Vector2.ZERO,size))
	draw_style_box(_inner,Rect2(Vector2.ZERO,size).grow(-4.))
	if _side==AT_TABLE:
		_chat_mark()
	elif _side!=FILL:
		var d := Vector2.DOWN if _side==BELOW else Vector2.LEFT if _side==LEFT else Vector2.RIGHT
		var edge := d.orthogonal()*TAIL_WIDTH
		var tri := PackedVector2Array([_tip-edge-d*2,_tip+d*TAIL,_tip+edge-d*2])
		draw_colored_polygon(tri,LINEN)
		draw_polyline(tri,INK,2.,true)
