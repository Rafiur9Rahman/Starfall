extends Control
## Replaces the dialogue contents for a board, keeping a single modal,
## mouse capture and authoritative answer path for quests and parties.
const Postings := preload("res://room_3d/town_postings.gd")
const Icon := preload("res://room_3d/goods_icon.gd")
const Letter := preload("res://room_3d/guild_letter.gd")
var letter := Letter.new()
const Directory := preload("res://room_3d/guild_directory.gd")
var desk := Directory.new()
var _date := -1

func open_desk(city:String) -> void:
	for child in icons:
		child.queue_free()
	icons.clear()
	room.fx.play("paper")
	_date = room.world_time.day
	desk.open(self,city)
	hud.wallet.hide()
	set_process(true)

func _process(_delta:float) -> void:
	if visible and desk.active and _date!=room.world_time.day:
		_date = room.world_time.day
		desk.refresh(self)
const SERIF := preload("res://data/theme/shop_serif.tres")
const DESK := Vector2(1280,720)
const FRAME := Rect2(60,94,1160,532)
const ORIGIN := Vector2(92,121)
const PAPER := Vector2(350,224)
const STEP := Vector2(373,251)
const ANCHOR := Vector2(229,123)
const SHEET := Rect2(229,123,822,477)
const ACTION := Rect2(272,511,329,58)
const ROUTE := Rect2(622,511,386,58)
const MARKETS := Rect2(409,26,196,54)
const OUTINGS := Rect2(613,26,224,54)
const RETURN := Rect2(1001,648,211,47)
const ROTATIONS := [-.018,.016,-.024,.021,-.014,.014]
const COLUMNS := 3
const INK := Color("342539")
const BLACK := Color("482f30")
const RUBY := Color("9d3130")
const TEAL := Color("195653")
const PAPER_INK := Color("765136")
const THREAD := Color("bb9564")
const GOLD := Color("ffd68c")
const BONE := Color("f7e5b6")
const EDGE := Color("b47748")
const LINEN := Color("fff2ce")
const SHADE := Color("1b1226dc")
const LEAF := Color("82e1bc")
const TAGS := [RUBY,TEAL,Color("773e4b"),Color("33546b"),Color("75512a"),Color("534579")]
const LIGHT := Color("ffd25e")
var hud
var room
var cards := []
var selected := 0
var detail := false
var choice := 0
var guild := false
var around := false
var _saved := [0,0]
var ready_action := false
var icons: Array[Control] = []
var _pad := false
var _press := -1

func build(root_hud) -> void:
	set_process(false)
	hud = root_hud
	room = hud.get_parent()
	hud.panel.add_child(self)
	custom_minimum_size = DESK
	focus_mode = FOCUS_ALL
	mouse_filter = MOUSE_FILTER_STOP
	hide()

func update_posting() -> void:
	if visible and guild:
		if desk.active:
			desk.refresh(self)
		if letter.active:
			letter.sync(room.story.order.tin)
		queue_redraw()

func pin_up(in_guild: bool, suncrest:=false) -> void:
	desk.close()
	hud.wallet.show()
	guild = in_guild
	letter.active = false
	if suncrest:
		letter.open(true,room.story.order.tin)
	around = false
	_saved.fill(0)
	cards = Postings.guild(room.story) if guild else Postings.market(room.story)
	detail = false
	selected = 0
	_press = -1
	show()
	hud.panel.show()
	resize_to_fit()
	_arrange()
	grab_focus()

func open_letter(opening:bool) -> void:
	_press = -1
	if opening:
		letter.open(false,room.story.order.tin)
	else:
		letter.active = false
	room.fx.play("paper")
	_arrange()

func _switch_page(second: bool) -> void:
	if guild or detail or around==second:
		return
	_saved[int(around)] = selected
	around = second
	cards = Postings.around(room.story,room.world_time.hour()) if around else Postings.market(room.story)
	selected = _saved[int(around)]
	_press = -1
	room.fx.play("paper")
	_arrange()

func put_away() -> void:
	if not visible:
		return
	set_process(false)
	desk.close()
	hud.wallet.show()
	hide()
	hud.panel.scale = Vector2.ONE
	hud.panel.reset_size()

func resize_to_fit() -> void:
	var view := get_viewport_rect().size
	var scale_ratio := minf(view.x/DESK.x,view.y/DESK.y)
	hud.panel.size = DESK
	hud.panel.scale = Vector2.ONE*scale_ratio
	hud.panel.position = ((view-DESK*scale_ratio)*.5).round()

func _rect(index: int) -> Rect2:
	var slot := Vector2(index%COLUMNS,floori(float(index)/COLUMNS))
	return Rect2(ORIGIN+STEP*slot,PAPER)

func _arrange() -> void:
	hud.wallet.visible = not desk.active
	for icon in icons:
		icon.queue_free()
	icons.clear()
	if letter.active:
		queue_redraw()
		return
	if detail:
		var action: Array = cards[selected].action
		ready_action = not action.is_empty() and (action.size()<3 or action[2])
		choice = 0 if ready_action else 1
		icons.append(Icon.place(self,cards[selected].icon,Rect2(891,150,107,107)))
	else:
		for i in cards.size():
			var pos := _rect(i).position+Vector2(253,34)
			icons.append(Icon.place(self,cards[i].icon,Rect2(pos,Vector2.ONE*76)))
	queue_redraw()

func _choose() -> void:
	if not detail:
		detail = true
		room.fx.play("paper")
		_arrange()
		return
	var page: Dictionary = cards[selected]
	if choice==1:
		var title: String = page.place
		hud.chosen.emit("")
		if room.atlas.mark(room.atlas.places[title],title):
			room.hud.notify("Route marked   ·   "+title)
		else:
			room.hud.notify("No clear path to "+title)
	elif ready_action:
		hud.chosen.emit(page.action[0])

func _back() -> void:
	if detail:
		detail = false
		room.fx.play("paper")
		_arrange()
	else:
		hud.chosen.emit("")

func device(pad: bool) -> void:
	_pad = pad
	if visible:
		queue_redraw()

func _over(p: Vector2) -> int:
	if guild and not detail and Letter.FEATURE.has_point(p):
		return cards.size()+1
	if RETURN.has_point(p):
		return cards.size()
	if detail:
		if ACTION.has_point(p):
			return 0 if ready_action else -1
		if ROUTE.has_point(p):
			return 1
		return -1
	if not guild:
		if MARKETS.has_point(p):
			return cards.size()+1
		if OUTINGS.has_point(p):
			return cards.size()+2
	for i in cards.size():
		if _rect(i).has_point(p):
			return i
	return -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		if desk.active:
			desk.mouse(self,event)
			return
		if guild and not detail and (Directory.TOP if letter.active else Directory.BUTTON).has_point(event.position):
			mouse_default_cursor_shape = CURSOR_POINTING_HAND
			if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
				accept_event()
				if event.pressed:
					_press = -2
				elif _press==-2:
					_press = -1
					open_desk(Directory.Orders.SUN if letter.active and letter.suncrest else Directory.Orders.CAPITAL)
			return
		if letter.active:
			letter.mouse(self,event)
			return
		var idx := _over(event.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if idx>=0 else CURSOR_ARROW
		if event is InputEventMouseMotion and idx>=0 and idx<cards.size():
			if detail:
				choice = idx
			else:
				selected = idx
			queue_redraw()
		elif event is InputEventMouseButton:
			accept_event()
			if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
				_back()
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if event.pressed:
					_press = idx
				elif idx==_press and idx>=0:
					_press = -1
					if guild and idx>cards.size():
						open_letter(true)
					elif idx>cards.size():
						_switch_page(idx==cards.size()+2)
					elif idx==cards.size():
						_back()
					else:
						if detail:
							choice = idx
						else:
							selected = idx
						_choose()
		return
	if handle(event):
		accept_event()

func handle(event: InputEvent) -> bool:
	if event is InputEventKey and event.echo:
		return true
	var key := int(event.keycode) if event is InputEventKey and event.pressed else -1
	var pad := int(event.button_index) if event is InputEventJoypadButton and event.pressed else -1
	if desk.active:
		return desk.handle(self,key,pad)
	if guild and not detail and (key==KEY_G or pad==JOY_BUTTON_Y):
		open_desk(Directory.Orders.SUN if letter.active and letter.suncrest else Directory.Orders.CAPITAL)
		return true
	if letter.active:
		return letter.handle(self,key,pad)
	if guild and not detail and (key==KEY_TAB or pad in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]):
		open_letter(true)
		return true
	if key==KEY_ESCAPE or pad==JOY_BUTTON_B:
		_back()
	elif key in [KEY_ENTER,KEY_SPACE,KEY_E] or pad==JOY_BUTTON_A:
		_choose()
	elif not guild and not detail and (key==KEY_TAB or pad in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]):
		_switch_page(not around)
	elif not detail and key>=KEY_1 and key<KEY_1+cards.size():
		selected = key-KEY_1
		_choose()
	elif detail and (key==KEY_M or pad==JOY_BUTTON_X):
		choice = 1
		_choose()
	else:
		var offset := 0
		if key in [KEY_LEFT,KEY_A] or pad==JOY_BUTTON_DPAD_LEFT:
			offset = -1
		elif key in [KEY_RIGHT,KEY_D] or pad==JOY_BUTTON_DPAD_RIGHT:
			offset = 1
		elif key in [KEY_UP,KEY_W] or pad==JOY_BUTTON_DPAD_UP:
			offset = -COLUMNS
		elif key in [KEY_DOWN,KEY_S] or pad==JOY_BUTTON_DPAD_DOWN:
			offset = COLUMNS
		if offset==0:
			return false
		if detail:
			choice = 1-choice if ready_action else 1
		else:
			selected = wrapi(selected+offset,0,cards.size())
		queue_redraw()
	return true

func _tile(rect: Rect2, fill: Color, edge: Color, radius := 4, border := 1) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(radius)
	draw_style_box(box,rect)

func _text(pos: Vector2, line: String, fs: int, c: Color, max_width := -1.0, serif := false, centre := false) -> void:
	draw_string(SERIF if serif else get_theme_default_font(),pos,line,HORIZONTAL_ALIGNMENT_CENTER if centre else HORIZONTAL_ALIGNMENT_LEFT,max_width,fs,c)

func _stamp(pos: Vector2, tint: Color) -> void:
	draw_circle(pos+Vector2(2,3),10,Color("50270b85"),true,-1,true)
	draw_circle(pos,9.2,BLACK,true,-1,true)
	draw_circle(pos+Vector2.UP,8,tint,true,-1,true)
	draw_arc(pos+Vector2.UP,6,.08*PI,PI*1.67,32,Color("eeac70"),1.25,true)
	draw_circle(pos-Vector2(2,3),2.45,GOLD,true,-1,true)

func _sheet(rect: Rect2, lit: bool, tint: Color, paper: Color) -> void:
	var p := rect.position
	draw_rect(Rect2(p+Vector2(4,6),rect.size),Color("230f18a6"))
	if lit:
		_tile(rect.grow(5),INK,LIGHT,5,3)
	_tile(rect,paper,Color("9d613d"),2)
	draw_rect(rect.grow(-8),THREAD,false,1)
	var corner := rect.end-Vector2.ONE
	var fold := PackedVector2Array([corner+Vector2.UP*26,corner+Vector2.LEFT*26,corner-Vector2.ONE*26])
	draw_colored_polygon(fold,Color("dcbb77"))
	draw_line(fold[0],fold[1],EDGE,1.3,true)
	_stamp(p+Vector2(rect.size.x*.5,10),tint)

func _draw() -> void:
	draw_rect(Rect2(-2000,-2000,5280,4720),SHADE)
	if desk.active:
		desk.draw(self,_pad)
		return
	if letter.active:
		letter.draw(self,_pad)
		Directory.button(self,_pad,true)
		return
	_text(Vector2(70,64),"Guild requests" if guild else "Market notices",36,LINEN,-1,true)
	if guild and not detail:
		letter.tab(self,_pad)
		Directory.button(self,_pad,false)
	elif detail:
		_text(Vector2(484,59),"G U I L D   H A L L" if guild else "A R O U N D    T O W N" if around else "L A N T E R N    M A R K E T",15,GOLD)
	else:
		for tab in [MARKETS,OUTINGS]:
			var focus: bool = (tab==OUTINGS)==around
			_tile(tab,BONE if focus else INK,LIGHT if focus else EDGE,13,2)
			_text(tab.position+Vector2(0,34),"Around town" if tab==OUTINGS else "Town news",20,INK if focus else LINEN,tab.size.x,true,true)
		_text(Vector2(862,59),"LB / RB    Switch" if _pad else "Tab    Switch",17,GOLD)
	_tile(FRAME,Color("523035"),Color("c48b51"),15,3)
	for j in 6:
		var plank := Rect2(75,110+j*83,1130,82)
		_tile(plank,Color("73402f") if j%2 else Color("673832"),Color("422731"),3)
		for k in 13:
			var at := plank.position+Vector2((43*j+k*73)%760,(17*j+k*21)%78+2)
			draw_line(at,at+Vector2(110+k*16,0),Color("e6a65820"),1.4)
	for p in [Vector2(76,110),Vector2(1204,110),Vector2(76,610),Vector2(1204,610)]:
		_stamp(p,EDGE)
	if detail:
		_read()
	else:
		for i in cards.size():
			_preview(i)
	var guide := "D-pad   Move      A   Read notice" if _pad else "Arrow keys   Move      Enter   Read notice      1 – 6   Pick a paper"
	if detail:
		guide = "D-pad   Move      A   Choose      X   Mark on map" if _pad else "Arrow keys   Move      Enter   Choose      M   Mark on map"
	_text(Vector2(73,678),guide,18,LINEN)
	_tile(RETURN,INK,EDGE,18)
	_text(RETURN.position+Vector2(0,30),("B    " if _pad else "Esc    ")+("Back" if detail else "Close"),18,LINEN,RETURN.size.x,false,true)

func _preview(i: int) -> void:
	var card: Dictionary = cards[i]
	var lit := i==selected
	var rect := _rect(i)
	var tint: Color = TAGS[i]
	var pivot := PAPER*.5
	var turn: float = 0.0 if lit else ROTATIONS[i]
	draw_set_transform(rect.position+pivot-pivot.rotated(turn),turn)
	_sheet(Rect2(Vector2.ZERO,PAPER),lit,tint,LINEN if lit else BONE)
	draw_set_transform(rect.position+Vector2.DOWN*roundf(turn*150),0.0)
	var id := "0"+str(i+1)
	_text(Vector2(23,45),id+"    /    "+card.tag.to_upper(),15,tint,246)
	var title: String = card.title
	var fs := 25
	while SERIF.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>232 and fs>18:
		fs -= 1
	_text(Vector2(23,89),title,fs,INK,238,true)
	var teaser_size := 19
	while teaser_size>16 and get_theme_default_font().get_string_size(card.teaser,HORIZONTAL_ALIGNMENT_LEFT,-1,teaser_size).x>304:
		teaser_size -= 1
	_text(Vector2(23,132),card.teaser,teaser_size,BLACK,304)
	draw_line(Vector2(23,151),Vector2(325,151),THREAD)
	_text(Vector2(23,190),card.foot,16,tint,300,true)
	draw_set_transform(Vector2.ZERO)

func _read() -> void:
	var page: Dictionary = cards[selected]
	var tone: Color = TAGS[selected]
	_sheet(SHEET,false,tone,LINEN)
	_text(ANCHOR+Vector2(42,54),page.tag.to_upper(),18,tone)
	_text(ANCHOR+Vector2(42,110),page.title,36,INK,603,true)
	draw_line(Vector2(271,263),Vector2(1009,263),THREAD)
	var font := get_theme_default_font()
	var fs := 22
	while fs>16 and font.get_multiline_string_size(page.body,HORIZONTAL_ALIGNMENT_LEFT,735,fs).y>171:
		fs -= 1
	draw_multiline_string(font,Vector2(272,300),page.body,HORIZONTAL_ALIGNMENT_LEFT,735,fs,-1,BLACK)
	_text(Vector2(272,487),"—  "+page.by,20,tone,724,true)
	if not page.action.is_empty():
		var lit := choice==0
		_tile(ACTION,TEAL if ready_action else PAPER_INK,INK if lit else THREAD,12,3 if lit else 1)
		_text(ACTION.position+Vector2(0,36),("›   " if lit else "")+page.action[1],18,LINEN,ACTION.size.x,false,true)
	else:
		_text(ACTION.position+Vector2(0,36),page.foot,18,tone,ACTION.size.x,true)
	_tile(ROUTE,TEAL if choice==1 else BONE,INK if choice==1 else THREAD,12,3 if choice==1 else 1)
	_text(ROUTE.position+Vector2(0,36),("›   " if choice==1 else "")+"Mark "+page.place,18,LINEN if choice==1 else TEAL,ROUTE.size.x,false,true)
