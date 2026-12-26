extends RefCounted
## One live letter inside the existing NoticeBoard modal. The three courier
## tabs explain the outcomes. Reading a tab never moves the consignment.
const Art := preload("res://room_3d/guild_art.gd")
const Tin := preload("res://room_3d/blue_tin.gd")
const Money := Tin.Money
const FRAME := Rect2(182,23,916,674)
const FEATURE := Rect2(445,17,513,66)
const PRIMARY := Rect2(226,606,326,56)
const PIN := Rect2(566,606,305,56)
const CLOSE := Rect2(885,606,168,56)
const TABS := [Rect2(578,434,115,46),Rect2(701,434,213,46),Rect2(922,434,135,46)]
const CHOICES := ["You","You & a friend","Rue"]
const PAPER := Color("fff2d3")
const INK := Color("2b2239")
const HEADER := Color("21192f")
const GILT := Color("ffdc8c")
const EDGE := Color("b68748")
const RULE := Color("896a60")
const PLUM := Color("443645")
const APRICOT := Color("ffc7a0")
const MINT := Color("a3e7c9")
const GUIDE := Color("eadfef")
const SUBTLE := Color("c8b6be")
const HALTS := [Tin.QUILL,Tin.MEETING,Tin.OVEN]
const MARK := "pin"
const BACK := "back"
const RETURN := "return"
enum Courier { SELF, FRIEND, MAIL }
enum Target { SELF, FRIEND, MAIL, SUBMIT, PIN, CLOSE }
var active := false
var suncrest := false
var courier := Courier.SELF
var returning := false
var _pressed := -1
var _routes := CHOICES.size()

func open(village:bool,tin:Tin) -> void:
	active = true
	suncrest = village
	returning = false
	_pressed = -1
	courier = Courier.SELF
	sync(tin)

func sync(tin:Tin) -> void:
	# A reader can have the notice open while the mail leaves or friends
	# decide a handoff. Only present choices that are still available.
	_routes = CHOICES.size() if tin.stage==Tin.Stage.OPEN else 2 if tin.stage<Tin.Stage.RELAY else 1
	if tin.stage!=Tin.Stage.RESERVED:
		returning = false
	if tin.receiver:
		courier = Courier.FRIEND
	elif tin.stage>=Tin.Stage.POST and not tin.sender:
		courier = Courier.MAIL
	elif courier>=_routes:
		courier = Courier.SELF

func _stamp(c,rect:Rect2,text:String,lit:=false,fs:=18) -> void:
	c._tile(rect,GILT if lit else INK,GILT if lit else EDGE,11,1)
	c._text(rect.position+Vector2(0,rect.size.y*.5+6.),text,fs,HEADER if lit else PAPER,rect.size.x,false,true)

func tab(c,pad:bool) -> void:
	var tin:Tin = c.room.story.order.tin
	c._tile(FEATURE,HEADER,BRASS_EDGE,14,2)
	Art.tin(c,FEATURE.position+Vector2(55,33),.403,false)
	c._text(FEATURE.position+Vector2(104,29),Tin.TITLE,21,GILT,283,true)
	var state := "Open" if tin.stage==Tin.Stage.OPEN else "Returned" if tin.stage>=Tin.Stage.RETURNED else "Under way"
	c._text(FEATURE.position+Vector2(104,51),"Northern Road   ·   "+state,15,PAPER)
	_stamp(c,Rect2(FEATURE.end.x-117,29,99,41),"LB / RB" if pad else "Tab",true,16)

const BRASS_EDGE := Color("dfa650")

func _pin(tin:Tin) -> String:
	if tin.stage==Tin.Stage.OUTBOUND and (courier==Courier.FRIEND or not tin.carrying()):
		return Tin.MEETING
	if tin.stage<=Tin.Stage.RESERVED and courier!=Courier.MAIL:
		return Tin.QUILL
	return Tin.OVEN

func _offer(c,tin:Tin) -> Array:
	var s = c.room.story
	if tin.amount_due():
		if s.coins>Money.MAXIMUM-tin.amount_due():
			return [BACK,"Make room for payment"]
		return [Tin.CLAIM,"Collect "+Money.amount(tin.amount_due())]
	if suncrest and not s.order.member and (tin.stage!=Tin.Stage.OPEN or courier!=Courier.MAIL):
		if s.coins<s.order.FEE:
			return [BACK,"Need "+Money.amount(s.order.FEE)+" for a card"]
		return [Tin.JOIN,"Join the guild   −"+Money.amount(s.order.FEE)]
	if tin.stage==Tin.Stage.OPEN:
		if courier==Courier.MAIL:
			return [BACK,"Leave it on the board"]
		if not s.order.member:
			return [BACK,"See Nell at reception"]
		if courier==Courier.FRIEND and not c.room.town.party_active:
			return [BACK,"Available in co-op"]
		return [Tin.SIGN,"Accept delivery"]
	if tin.role==Tin.Role.FIRST and tin.stage==Tin.Stage.RESERVED:
		return [Tin.RELEASE,"Confirm return"] if returning else [RETURN,"Give up request"]
	return [BACK,"Close letter"]

func _copy(c,tin:Tin) -> Array:
	var line := tin.status()
	var note := tin.receipt()
	if tin.stage==Tin.Stage.OPEN:
		match courier:
			Courier.SELF:
				line = "Earn 1 Gold when Bess gets her tin"
				note = "Carry it all the way. Four extra fruit loaves go on sale at her next bake."
			Courier.FRIEND:
				line = "Earn 5 Silver each on delivery"
				note = "Both need cards. Offer the tin at the blue post in Bluebell Hollow. Your friend accepts there."
			Courier.MAIL:
				line = "Rue leaves on Day %d, from 08:15   ·   No player reward"%(tin.posted+1)
				note = "If nobody signs, Rue takes the tin with the morning letters. Rain can delay him."
		if courier!=Courier.MAIL and not c.room.story.order.member:
			note = ("One card covers both towns. Register here for 1 Silver, then sign the notice." if suncrest
				else "Ask Nell at reception for a card. It costs 1 Silver once and covers both towns.")
	elif tin.stage==Tin.Stage.RESERVED:
		note = "The tin is waiting in Starfall. It stays reserved until the courier picks it up or gives up the job."
		if returning:
			line = "Reopen the request for other couriers?"
			note = "The tin will stay at Ink & Quill. Your guild card is yours to keep."
	elif tin.stage==Tin.Stage.OUTBOUND:
		note = ("Both couriers must stand at the blue post. Offer the tin and wait for your friend to accept."
			if courier==Courier.FRIEND else "Stay on stone past North Bridge. Look for Bess beside the oven in Suncrest.")
		if not tin.carrying():
			note = ("Read the relay post after the carrier offers you the tin. Each of you earns 5 Silver on delivery."
				if c.room.story.order.member else "Join the guild before meeting the carrier at the relay post. Each of you earns 5 Silver on delivery.")
	elif tin.stage==Tin.Stage.RELAY:
		note = "Deliver to Bess for 5 Silver each. A friend who leaves early still gets paid."
	elif tin.stage==Tin.Stage.POST:
		note = "The job closes when Rue visits Bess. Look for her next batch on the counter."
	return [line,note]

func draw(c,pad:bool) -> void:
	var tin:Tin = c.room.story.order.tin
	c._tile(FRAME,HEADER,EDGE,18,2)
	c._tile(FRAME.grow(-6),HEADER,Color("816041"),14)
	c.draw_rect(Rect2(190,108,900,307),PLUM)
	for y in [108,415,585]:
		c.draw_line(Vector2(190,y),Vector2(1090,y),RULE)
	Art.crest(c,Vector2(247,68))
	c._text(Vector2(290,63),"Adventurers’ Guild",26,PAPER,-1,true)
	c._text(Vector2(290,88),"STARFALL  &  SUNCREST",15,GILT)
	c._text(Vector2(640,79),"SUNCREST   /   GUILD OFFICE" if suncrest else "STARFALL   /   GUILD HALL",16,GUIDE,351,false,true)
	c._text(Vector2(228,142),"NORTHERN ROAD     /     DELIVERY",15,APRICOT)
	c._text(Vector2(227,186),Tin.TITLE,40,PAPER,-1,true)
	Art.tin(c,Vector2(900,199),1.062)
	var copy := ["Toma’s sent three lovely thank-you notes for the buns.",
		"Could someone bring back my blue tin as well?",
		"I’ve a second batch waiting to go in."]
	for i in copy.size():
		c._text(Vector2(229,222+i*27),copy[i],19,PAPER,-1,true)
	c._text(Vector2(229,307),"Bess, at the Suncrest oven",18,APRICOT,-1,true)
	var reward := "Morning post    /    No fee" if courier==Courier.MAIL else "Safe on stone    /    1 Gold in total"
	c._text(Vector2(732,307),reward,17,GILT,336,false,true)
	c.draw_line(Vector2(227,325),Vector2(1053,325),RULE)
	var steps := ["Toma or Orin","Keep the tin","Give it to Bess"]
	if courier==Courier.FRIEND:
		steps = ["Pick up the tin","Agree to hand it over","Friend delivers"]
	elif courier==Courier.MAIL:
		steps = ["Rue collects","Morning post","Rue delivers"]
	for i in HALTS.size():
		var point := Vector2(231+i*289,368)
		var reached := tin.stage>=Tin.Stage.RETURNED or (i==0 and tin.stage>=Tin.Stage.OUTBOUND) or (i==1 and tin.receiver!="")
		Art.halt(c,point+Vector2(15,0),i,MINT if reached else APRICOT)
		c._text(point+Vector2(46,-2),HALTS[i],18,PAPER,-1,true)
		c._text(point+Vector2(46,22),steps[i],16,MINT if reached else GUIDE)
		if i<2:
			c.draw_dashed_line(point+Vector2(226,0),point+Vector2(267,0),EDGE,1.6,3.)
			c.draw_polyline(PackedVector2Array([point+Vector2(263,-4),point+Vector2(268,0),point+Vector2(263,4)]),GILT,1.5,true)
	c._text(Vector2(228,465),"Who brings it back?" if tin.stage==Tin.Stage.OPEN else "Delivery record",24,PAPER,-1,true)
	if _routes==1:
		var mode := ["Direct delivery","Two couriers","Morning post"][courier] as String
		c._text(Vector2(715,464),mode,18,MINT,335,false,true)
	else:
		for i in _routes:
			_stamp(c,TABS[i],("◆  " if i==courier else "")+CHOICES[i],i==courier,17)
	var copy_detail := _copy(c,tin)
	c.draw_line(Vector2(229,498),Vector2(229,567),EDGE,2.)
	var fs := 19
	while fs>14 and c.SERIF.get_string_size(copy_detail[0],HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>811.:
		fs -= 1
	c._text(Vector2(246,517),copy_detail[0],fs,GILT,811,true)
	c.draw_multiline_string(c.get_theme_default_font(),Vector2(246,544),copy_detail[1],HORIZONTAL_ALIGNMENT_LEFT,802,17,2,GUIDE)
	_stamp(c,PRIMARY,("A     " if pad else "Enter    ")+_offer(c,tin)[1],true)
	_stamp(c,PIN,("X    " if pad else "M    ")+"Mark "+_pin(tin))
	_stamp(c,CLOSE,("B    " if pad else "Esc    ")+("Close" if suncrest and not returning else "Back"))
	var hint := "D-pad   Compare routes" if pad else "Left / Right   Compare routes"
	var footer := "Accepted at either branch" if tin.stage==Tin.Stage.OPEN else "The same record at both desks"
	c._text(Vector2(352,685),hint+"      ·      "+footer if _routes>1 else footer,14,SUBTLE,576,false,true)

func _back(c) -> void:
	if returning:
		returning = false
		c.queue_redraw()
	elif suncrest:
		c.hud.chosen.emit("")
	else:
		c.open_letter(false)

func _choose(c,button:int) -> void:
	if button<0:
		return
	if button<TABS.size():
		if button>=_routes or _routes==1:
			return
		returning = false
		courier = button as Courier
		c.queue_redraw()
		return
	var tin:Tin = c.room.story.order.tin
	if button==Target.SUBMIT:
		var action:String = _offer(c,tin)[0]
		match action:
			RETURN:
				returning = true
				c.queue_redraw()
			BACK:
				c.hud.chosen.emit("")
			_:
				c.hud.chosen.emit(action)
	elif button==Target.PIN:
		var site := _pin(tin)
		c.hud.chosen.emit("")
		if c.room.atlas.mark(c.room.atlas.places[site],site):
			c.hud.notify("Route marked   ·   "+site)
		else:
			c.hud.notify("No clear path to "+site)
	else:
		_back(c)

func _hit(p:Vector2) -> int:
	for i in _routes:
		if _routes>1 and TABS[i].has_point(p):
			return i
	if PRIMARY.has_point(p):
		return Target.SUBMIT
	if PIN.has_point(p):
		return Target.PIN
	if CLOSE.has_point(p):
		return Target.CLOSE
	return -1

func mouse(c,event:InputEventMouse) -> void:
	var target := _hit(event.position)
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if target>=0 else Control.CURSOR_ARROW
	if event is InputEventMouseButton:
		c.accept_event()
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			_back(c)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pressed = target
			else:
				if target==_pressed:
					_choose(c,target)
				_pressed = -1

func handle(c,key:int,pad:int) -> bool:
	if key==KEY_ESCAPE or pad==JOY_BUTTON_B:
		_back(c)
	elif key in [KEY_ENTER,KEY_SPACE,KEY_E] or pad==JOY_BUTTON_A:
		_choose(c,Target.SUBMIT)
	elif key==KEY_M or pad==JOY_BUTTON_X:
		_choose(c,Target.PIN)
	elif key in [KEY_LEFT,KEY_A] or pad==JOY_BUTTON_DPAD_LEFT:
		_choose(c,wrapi(courier-1,0,_routes))
	elif key in [KEY_RIGHT,KEY_D] or pad==JOY_BUTTON_DPAD_RIGHT:
		_choose(c,wrapi(courier+1,0,_routes))
	elif key==KEY_TAB or pad in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		_back(c)
	else:
		return false
	return true
