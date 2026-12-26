extends RefCounted
## Guild office view inside the same board and input capture. Both pointer
## and controller commit the exact token printed on the selected slip.
const Offers := preload("res://room_3d/guild_offers.gd")
const Orders := Offers.Orders
const History := preload("res://room_3d/guild_history.gd")
const Art := preload("res://room_3d/guild_art.gd")
const Icon := preload("res://room_3d/goods_icon.gd")
const Survey := preload("res://room_3d/deep_bulletin.gd")
const TABS := ["Requests","Escorts","Monster desk","Standing","Underways"]
const BUTTON := Rect2(714,646,258,51)
const TOP := Rect2(636,51,386,42)
const WINDOW := Rect2(90,31,1100,658)
const PAPER := Rect2(518,178,638,393)
const ACCEPT := Rect2(520,590,324,54)
const PIN := Rect2(857,590,299,54)
const BACK := Rect2(122,590,368,54)
const CHOICES := Rect2(546,491,582,47)
const VISIBLE := 5
const PANEL := Color("181529")
const NIGHT := Color("282039")
const VIOLET := Color("44344e")
const EDGE := Color("856446")
const GOLD := Color("ffd789")
const CREAM := Color("fff3d7")
const INK := Color("35273b")
const TYPE := Color("523840")
const PAPER_TINT := Color("f7e6c3")
const RULE := Color("c9a476")
const MINT := Color("a2e9d3")
const GREEN := Color("165959")
const GRAY := Color("c1b3ba")
const RUST := Color("9f3f33")
const FORWARD := 100
const PREVIOUS := 101
const DO := 102
const MAP := 103
const LEAVE := 104
const FIRST_TAB := 110
var active := false
var city := ""
var tab := 0
var current := 0
var first := 0
var choice := 0
var rows := []
var pending := ""
var pressed := -1
var icon:Control

func open(c,branch:String) -> void:
	active = true
	city = branch
	tab = 0
	_select(c,0,true)

func _select(c,index:int,load_rows:=false) -> void:
	if load_rows:
		first = 0
		match tab:
			0: rows = Offers.request_rows(c.room,city)
			1: rows = Offers.escort_rows(c.room,city)
			2: rows = Offers.counter_rows(c.room)
			3: rows = History.rows(c.room)
			4: rows = Survey.rows(c.room,city)
	current = clampi(index,0,rows.size()-1)
	first = clampi(first,maxi(0,current-VISIBLE+1),current)
	pending = ""
	pressed = -1
	choice = 0
	if not is_instance_valid(icon):
		icon = Icon.place(c,rows[current].icon,Rect2(1032,202,88,88))
	icon.item = rows[current].icon
	icon.grade = rows[current].get("seal",0)
	icon.queue_redraw()
	c.queue_redraw()

func refresh(c) -> void:
	var id:String = rows[current].key
	var before := pending
	var pick := choice
	_select(c,current,true)
	for i in rows.size():
		if rows[i].key==id:
			_select(c,i)
			choice = mini(pick,maxi(0,rows[i].options.size()-1))
			if offer().action==before:
				pending = before
			break

func close() -> void:
	active = false
	pending = ""
	pressed = -1
	if is_instance_valid(icon):
		icon.hide()
		icon.queue_free()
		icon = null

func offer() -> Dictionary:
	var r:Dictionary = rows[current]
	if not r.options.is_empty():
		return r.options[choice]
	return r

func _back(c) -> void:
	if pending:
		pending = ""
		c.queue_redraw()
	elif city in [Orders.CAPITAL,Orders.SUN]:
		close()
		c.set_process(false)
		c._arrange()
	else:
		c.hud.chosen.emit("")

func _turn(c,direction:int) -> void:
	tab = wrapi(tab+direction,0,TABS.size())
	_select(c,0,true)
	c.room.fx.play("paper")

func _choose(c,target:int) -> void:
	var sheet := offer()
	if target==LEAVE:
		_back(c)
	elif target==DO:
		if sheet.has("jump"):
			if sheet.jump<0:
				_turn(c,-tab)
			else:
				_select(c,sheet.jump)
				c.room.fx.play("paper")
			return
		if not sheet.action:
			return
		if sheet.confirm and sheet.action!=pending:
			pending = sheet.action
			c.room.fx.play("paper")
			c.queue_redraw()
			return
		c.hud.chosen.emit(sheet.action)
	elif target==MAP and sheet.pin:
		c.hud.chosen.emit("")
		Offers.pin(c.room,sheet)
	elif target in [FORWARD,PREVIOUS]:
		var count:int = rows[current].options.size()
		if count>1:
			choice = wrapi(choice+(1 if target==FORWARD else -1),0,count)
			pending = ""
			c.room.fx.play("paper")
			c.queue_redraw()
	elif target>=FIRST_TAB:
		_turn(c,target-FIRST_TAB-tab)
	elif target>=0 and target<rows.size():
		_select(c,target)

func handle(c,key:int,pad:int) -> bool:
	if key in [KEY_ESCAPE,KEY_G] or pad==JOY_BUTTON_B:
		_back(c)
	elif key in [KEY_ENTER,KEY_SPACE,KEY_E] or pad==JOY_BUTTON_A:
		_choose(c,DO)
	elif key==KEY_M or pad==JOY_BUTTON_X:
		_choose(c,MAP)
	elif key in [KEY_UP,KEY_W] or pad==JOY_BUTTON_DPAD_UP:
		_select(c,wrapi(current-1,0,rows.size()))
	elif key in [KEY_DOWN,KEY_S] or pad==JOY_BUTTON_DPAD_DOWN:
		_select(c,wrapi(current+1,0,rows.size()))
	elif key in [KEY_LEFT,KEY_A] or pad==JOY_BUTTON_DPAD_LEFT:
		_choose(c,PREVIOUS)
	elif key in [KEY_RIGHT,KEY_D] or pad==JOY_BUTTON_DPAD_RIGHT:
		_choose(c,FORWARD)
	elif key in [KEY_PAGEUP,KEY_Q] or pad==JOY_BUTTON_LEFT_SHOULDER:
		_turn(c,-1)
	elif key in [KEY_TAB,KEY_PAGEDOWN] or pad==JOY_BUTTON_RIGHT_SHOULDER:
		_turn(c,1)
	return true

func _tab(i:int) -> Rect2:
	return Rect2(122+207*i,113,204,49)

func _row(i:int) -> Rect2:
	return Rect2(122,178+80*(i-first),368,73)

func _hit(p:Vector2) -> int:
	for i in TABS.size():
		if _tab(i).has_point(p):
			return FIRST_TAB+i
	for i in range(first,mini(rows.size(),first+VISIBLE)):
		if _row(i).has_point(p):
			return i
	if CHOICES.has_point(p) and rows[current].options.size()>1:
		return FORWARD if p.x>CHOICES.get_center().x else PREVIOUS
	if ACCEPT.has_point(p):
		return DO
	if PIN.has_point(p) and offer().pin:
		return MAP
	if BACK.has_point(p):
		return LEAVE
	return -1

func mouse(c,event:InputEventMouse) -> void:
	var target := _hit(event.position)
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if target>=0 else Control.CURSOR_ARROW
	if not event is InputEventMouseButton:
		return
	c.accept_event()
	if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		_select(c,current+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1))
	elif event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		_back(c)
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed = target
		else:
			if target==pressed and target>=0:
				_choose(c,target)
			pressed = -1

static func button(c,pad:bool,inside:bool) -> void:
	var rect := TOP if inside else BUTTON
	c._tile(rect,GREEN,MINT,11,2)
	c._text(rect.position+Vector2(0,27 if inside else 32),("Y" if pad else "G")+"    Guild desk",20,CREAM,rect.size.x,true,true)

func _line(c,p:Vector2,text:String,fs:int,tint:Color,width:float,serif:=false,centre:=false) -> void:
	var font:Font = c.SERIF if serif else c.get_theme_default_font()
	while fs>14 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>width-2:
		fs -= 1
	c._text(p,text,fs,tint,width,serif,centre)

func _paragraph(c,p:Vector2,text:String,width:int,height:int,fs:int,tint:Color) -> void:
	var font:Font = c.get_theme_default_font()
	while fs>15 and font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,width,fs).y>height:
		fs -= 1
	c.draw_multiline_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,width,fs,-1,tint)

func _button(c,rect:Rect2,caption:String,fill:Color,color:Color,edge:Color) -> void:
	c._tile(rect,fill,edge,10,2)
	_line(c,rect.position+Vector2(10,34),caption,18,color,rect.size.x-20,false,true)

func draw(c,pad:bool) -> void:
	var s = c.room.story
	var r := offer()
	c._tile(WINDOW,PANEL,GOLD,18,2)
	c._tile(WINDOW.grow(-6),PANEL,EDGE,13,1)
	Art.crest(c,Vector2(144,74))
	_line(c,Vector2(186,84),city+" Guild",31,CREAM,441,true)
	_line(c,Vector2(623,78),Offers.Standing.title(s.order),17,MINT,172)
	_line(c,Vector2(806,78),Offers.Money.amount(s.coins),18,GOLD,338,false,true)
	for i in TABS.size():
		var rect := _tab(i)
		var hot := i==tab
		c._tile(rect,GREEN if hot else NIGHT,MINT if hot else VIOLET,8,1)
		_line(c,rect.position+Vector2(0,32),TABS[i],19,CREAM if hot else GRAY,rect.size.x,true,true)
	for i in range(first,mini(rows.size(),first+VISIBLE)):
		var entry:Dictionary = rows[i]
		var lit := i==current
		var rect := _row(i)
		var p := rect.position
		c._tile(rect,VIOLET if lit else NIGHT,GOLD if lit else VIOLET,10,2 if lit else 1)
		if lit:
			c.draw_rect(Rect2(p+Vector2(1,12),Vector2(5,49)),GOLD)
		_line(c,p+Vector2(18,27),entry.get("caption",entry.title),19,CREAM if lit else Color("eedfce"),332,true)
		_line(c,p+Vector2(18,54),entry.section,15,MINT if lit else GRAY,161)
		_line(c,p+Vector2(185,54),entry.price,15,GOLD,172,false,true)
	c._tile(PAPER,PAPER_TINT,GOLD,12,2)
	c.draw_rect(PAPER.grow(-9),RULE,false,1)
	_line(c,Vector2(548,212),r.by.to_upper(),16,GREEN,481)
	_line(c,Vector2(548,256),r.title,30,INK,471,true)
	c.draw_line(Vector2(548,279),Vector2(1020,279),RULE)
	_paragraph(c,Vector2(548,309),r.body,577,99,20,TYPE)
	_line(c,Vector2(548,408),r.status,19,GREEN,576,true)
	_paragraph(c,Vector2(548,441),r.tip,576,54,17,TYPE)
	if r.has("progress"):
		_progress(c,r)
	elif rows[current].options.size()>1:
		c._tile(CHOICES,INK,VIOLET,9)
		_line(c,Vector2(553,521),"‹     "+r.get("option","")+"     ›",18,CREAM,566,false,true)
	else:
		c.draw_line(Vector2(548,490),Vector2(1125,490),RULE)
		var footer:String = r.get("footer","Shared across the Guild   ·   One payment per notice each day")
		_line(c,Vector2(550,527),footer,16,TYPE,575)
	var ready:bool = not r.action.is_empty() or r.has("jump")
	var submit:String = ("A    " if pad else "Enter    ") if ready else ""
	_button(c,ACCEPT,submit+("Confirm" if pending else r.label),RUST if pending else GOLD if ready else NIGHT,CREAM if pending else INK if ready else GRAY,GOLD if ready else VIOLET)
	if r.pin:
		_button(c,PIN,("X   " if pad else "M   ")+"Mark "+r.pin,GREEN,CREAM,MINT)
	elif pending:
		_line(c,Vector2(857,623),"Check your selection",17,GOLD,300,false,true)
	else:
		_line(c,Vector2(857,623),r.price,18,GOLD,300,false,true)
	_button(c,BACK,("B     " if pad else "Esc     ")+("Cancel" if pending else "Back"),NIGHT,CREAM,EDGE)
	var help := "D-pad   Choose     ·     LB / RB   Sections" if pad else "Arrows / scroll   Choose     ·     Tab / PgUp   Sections"
	if rows[current].options.size()>1:
		help = ("D-pad left / right   Change cut" if pad else "Left / right   Change cut")+"     ·     "+("LB / RB" if pad else "Tab")+"   Sections"
	_line(c,Vector2(130,671),"%d / %d     ·     "%[current+1,rows.size()]+help,15,GRAY,994)

func _progress(c,r:Dictionary) -> void:
	const START := 552.
	const Y := 528.
	const W := 568.
	const PIN := Color("cbae80")
	const S := Offers.Standing
	var step := W/(S.RANKS.size()-1)
	for i in S.RANKS.size():
		var x := START+i*step
		if i>0:
			var bar := Rect2(x-step,Y-3,step,6)
			c.draw_rect(bar,PIN)
			bar.size.x *= 1. if i<=r.seal else float(r.progress) if i==r.seal+1 else 0.
			c.draw_rect(bar,GREEN)
	for i in S.RANKS.size():
		var x := START+i*step
		var tint := GREEN if i<=r.seal else INK
		if i==r.seal:
			c.draw_circle(Vector2(x,Y),12,INK)
		c.draw_circle(Vector2(x,Y),8,GREEN if i<=r.seal else PIN)
		c.draw_circle(Vector2(x,Y),4,GOLD if i==r.seal else PAPER_TINT)
		_line(c,Vector2(x-24,Y-17),S.RANKS[i],18,tint,48,true,true)
