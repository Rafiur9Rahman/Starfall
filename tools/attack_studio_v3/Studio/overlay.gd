extends Control
## The timeline is a real seek bar. Its four-point markers are impact frames.
const Score:=preload("res://score.gd")
const GOLD:=Color("ffdf97")
const TEXT:=Color("fff4df")
const MUTED:=Color("c5c2de")
const INK:=Color("100d23")
const HUES:=[Color("ffb672"),Color("8cf2d1"),Color("ddbbff")]
const VIEWS:=["Directed","Three-quarter","From behind","Close","Side"]
const W:=1600.
const H:=900.
const MARGIN:=48.
const WIDTH:=W-2.*MARGIN
const SEEK_Y:=820.
const STYLES:=["I","II","III"]
var demo_steps:=0
var demo_frame:=0
var steps:=3
var equipment:=0
var guarding:=false
const Sparring:=preload("res://sparring.gd")
var running:=false
var can_link:=false
var box:=false
var locked:=false
var comparison:=false
var k:=0
var t:=0.
var view:=0
var rate:=1.
var menu:=false
var still:=false
var pad:=false
var effects:=true
var muted:=false
var film:=false
var sequence:=true
var info:=""
var loop_mode:=""
var normal:Font
var bold:FontVariation
var caption:FontVariation
var header_tint:Color

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	normal=ThemeDB.fallback_font
	bold=FontVariation.new()
	bold.base_font=normal
	bold.variation_embolden=.53
	caption=FontVariation.new()
	caption.base_font=normal
	caption.spacing_glyph=2

func _text(face:Font,pos:Vector2,label:String,pt:int,hue:Color,align:=0) -> void:
	var x:=pos.x
	if align!=0:
		x-=face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*(1. if align==1 else .5)
	var origin:=Vector2(roundf(x),pos.y)
	draw_string(face,origin+Vector2(0,2),label,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Color(INK,.8))
	draw_string(face,origin,label,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,hue)

func _star(at:Vector2,r:float,col:Color) -> void:
	var points:=PackedVector2Array()
	for i in 8:
		points.append(at+Vector2.UP.rotated(i*PI*.25)*r*(.36 if i%2 else 1.))
	draw_colored_polygon(points,col)

func _gradient(start:float,depth:float,opacity:float) -> void:
	var pts:=PackedVector2Array([Vector2(0,start),Vector2(W,start),Vector2(W,start+depth),Vector2(0,start+depth)])
	draw_polygon(pts,PackedColorArray([Color(INK,opacity),Color(INK,opacity),Color(INK,0.),Color(INK,0.)]))

func _hints() -> String:
	if menu and k==0 and equipment==Sparring.DEFEND:
		if pad:return "RT   Cue a cut      LT   Block combo      LB / RB   Weapon      X   View      Y   Speed      R   Turn      B   Watch"
		return "Space   Cue a cut      Shift   Block combo      1 – 3   Weapon      F   View      S   Speed      M   Sound      Tab   Watch"
	if pad:
		if menu:
			return "RT   Attack        LB / RB   Weapon        X   View        Y   Speed        R   Turn        "+(("View   Call / store        " if box else "View   Sling        ") if k==1 else "")+"B   Watch"
		return "A   Play / pause       LB / RB   Weapon       X   View       Y   Speed       R   Turn       Start   Try it       B   Exit"
	if menu:
		return ("Tap Space   Attack      " if k==0 else "Hold Space   Attack      ")+"1 – 3   Weapon      "+(("E   Call / store      " if box else "E   Sling bow      ") if k==1 else "")+"F   View      S   Speed      V   Effects      M   Sound      Tab   Watch"
	return "1 – 3   Weapon      0   All      Space   Play / pause      Tab   Try it      F   View      S   Speed      V   Effects      M   Sound      Esc   Exit"

static func option(i:int) -> Rect2:
	return Rect2(602.+i*204.,25.,192.,49.)

static func combo_option(i:int) -> Rect2:
	return Rect2(505.+i*200.,25.,190.,49.)

static func loadout(index:int) -> Rect2:
	return Rect2(48.,144.+index*50.,204.,43.)

func _sword_menu() -> void:
	for i in Sparring.BUTTONS.size():
		var rect:=loadout(i)
		var on:=equipment==i
		draw_rect(rect,Color("533022") if on else Color("1b142eed"))
		draw_rect(rect,GOLD if on else Color("4e4464"),false,2.)
		if on:_star(Vector2(rect.position.x+17.,rect.get_center().y),7.,GOLD)
		_text(bold if on else normal,Vector2(rect.get_center().x+5.,rect.get_center().y+7.),Sparring.BUTTONS[i],18,GOLD if on else TEXT,2)
	_text(normal,Vector2(150.,365.),"View   Switch" if pad else "G   Switch",16,MUTED,2)
	var count:=0
	for impact in Score.CONTACTS[0]:
		if running and t>=impact and count<steps:count+=1
	for i in 3:
		var bounds:=combo_option(i)
		var selected:=i+1==steps if not menu else running and i<steps
		var done:=menu and i<count
		var ink:=GOLD if selected else Color("5d526b")
		var bg:=Color("51302a") if selected else Color("211932")
		if done:bg=Color("98522b")
		draw_rect(bounds,bg)
		draw_rect(bounds,ink,false,2.)
		if selected:_star(Vector2(bounds.position.x+18.,49.),7.,TEXT if done else GOLD)
		var label:String=["One cut","Two cuts","Full combo"][i]
		if menu:label=(["Left","Right","Overhead"] if equipment==3 else ["Right","Left","Overhead"])[i]
		_text(bold if selected else normal,Vector2(bounds.get_center().x+4,57),label,20,TEXT if done else (GOLD if selected else MUTED),2)
	var input:="RT" if pad else "Space"
	var prompt:="LT   Change sequence" if pad else "Q   Change sequence"
	if menu:
		if not running:prompt="Tap "+input+" once per cut"
		elif can_link:prompt="Tap "+input+" to add "+("the left cut" if steps==1 else "the finisher")
		elif count<steps:prompt="Finisher queued"
		elif count==3:prompt="Full combo"
		else:prompt="Returning to guard"
	if menu and equipment==3:
		prompt=("LT   Block combo" if pad else "Shift   Block combo") if not running else ("Incoming cut" if count==0 else "Guarding")
	elif menu and equipment and not running:
		prompt="Release to attack" if guarding else ("Hold LT to guard" if pad else "Hold Shift to guard")
	_text(normal,Vector2(800.,99.),prompt,18,MUTED,2)

func _selector() -> void:
	for i in 2:
		var bounds:=option(i)
		var selected:bool=i==int(box)
		var ink:Color=HUES[1] if selected else Color("504763")
		var bg:=Color("164540") if selected else Color("221c34")
		draw_rect(bounds,bg)
		draw_rect(bounds,ink,false,2.)
		if selected:_star(Vector2(bounds.position.x+20.,50.),6.,ink)
		_text(bold if selected else normal,Vector2(bounds.get_center().x+3.,57.),"Item Box" if i else "Back carry",20,ink if selected else MUTED,2)
	var prompt:="LT   Change carry" if pad else "Q   Change carry"
	_text(normal,Vector2(800.,98.),"Finish the action to switch" if locked else prompt,16,MUTED,2)

func _pair() -> void:
	var hue:Color=HUES[1] if box else GOLD
	_gradient(0.,149.,.93)
	_gradient(H,-126.,.95)
	_text(caption,Vector2(800,46.),"WILLOWBANK     /     "+("FULL SPEED" if rate==1. else "HALF SPEED"),18,hue,2)
	_text(bold,Vector2(800,94.),"Item Box" if box else "Back carry",37,TEXT,2)
	_text(bold,Vector2(800,838.),info,23,TEXT,2)
	var y:=866.
	var pos:=448.+704.*clampf(t/Score.LENGTH[1],0.,1.)
	draw_line(Vector2(448.,y),Vector2(1152.,y),Color("665c79"),3.)
	draw_line(Vector2(448.,y),Vector2(pos,y),hue,3.)
	_star(Vector2(pos,y),9.,hue)
	draw_rect(Rect2(1198.,0.,2.,H),Color("483f61"))
	draw_rect(Rect2(400.,0.,2.,H),Color("221f34"))

func _draw() -> void:
	if comparison:
		_pair()
		return
	var hue:Color=HUES[k]
	_gradient(0.,138.,.9)
	_gradient(H,-(112. if film else 168.),.95)
	_star(Vector2(MARGIN+10,42),12.,hue)
	_text(caption,Vector2(MARGIN+35,49),"STARFALL     /     "+Score.ARMS[k].to_upper(),17,hue)
	var title:String=Score.TITLES[k]
	if k==0 and not menu:title=["First cut","Crosscut","Overhead finish"][steps-1]
	if k==0 and equipment>0:title=["","Sword + shield","Shield test","Block drill"][equipment]
	if demo_steps:title=["One tap","Two taps","Three taps"][demo_steps-1]
	_text(bold,Vector2(MARGIN-1,93),title,32 if k==0 else 35,TEXT)
	var rate_name:String=("1×" if rate==1. else ("½×" if rate==.5 else "¼×"))
	if not film:
		if k==1:_selector()
		if k==0:_sword_menu()
		var mode: String="PRACTICE" if menu else ("ALL WEAPONS" if sequence else "LOOP")
		_text(caption,Vector2(W-MARGIN,49),mode+"     /     "+rate_name,18,hue,1)
		var settings: String=VIEWS[view]+("    ·    Muted" if muted else "")+("    ·    Effects off" if not effects else "")
		_text(normal,Vector2(W-MARGIN,82),settings,20,MUTED,1)
	else:
		_text(caption,Vector2(W-MARGIN,49),("FULL SPEED" if rate==1. else "HALF SPEED")+"     /     "+STYLES[k],17,TEXT,1)
	if demo_steps:
		for i in demo_steps:
			var at:=Vector2(W*.5+(float(i)-.5*(demo_steps-1))*130.,57.)
			var age:float=demo_frame-[17.,44.,80.][i]
			var pulse:=maxf(0.,1.-age/11.) if age>=0. else 0.
			var ink:=GOLD if age>=0. else MUTED
			draw_circle(at,32.+pulse*9.,Color(INK,.96))
			draw_arc(at,32.+pulse*9.,0.,TAU,64,ink,2.+3.*pulse,true)
			_text(bold,at+Vector2(0.,8.),"RT",22,ink,2)
	var y:=H-36. if film else SEEK_Y
	var duration:=Score.duration(k,demo_steps if demo_steps else steps)
	var playhead:=t
	var display_info:=info
	if menu and k==0 and not demo_steps:
		duration=Score.LENGTH[0]
		playhead=0. if not running else t
	if demo_steps:
		playhead=demo_frame
		if not running:display_info="Ready" if demo_frame<17 else "Guard"
	var on_line:=MARGIN+WIDTH*clampf(playhead/duration,0.,1.)
	draw_line(Vector2(MARGIN,y),Vector2(W-MARGIN,y),Color("625a79"),3.)
	draw_line(Vector2(MARGIN,y),Vector2(on_line,y),hue,3.)
	for i in Score.CONTACTS[k].size():
		if k==0 and i>=(demo_steps if demo_steps else steps):break
		var when:float=Score.CONTACTS[k][i]
		var at:=Vector2(MARGIN+WIDTH*when/duration,y)
		_star(at,10.,TEXT if when<=playhead else Color("ac9dba"))
	draw_circle(Vector2(on_line,y),5.,TEXT)
	_text(bold,Vector2(MARGIN,y-21.),display_info,22,TEXT)
	if not film:
		_text(normal,Vector2(W-MARGIN,y-21.),("Tap once per cut" if not running else str(steps)+(" cut" if steps==1 else " cuts")) if menu and k==0 else ("Paused     " if still else "")+"%05.2f s   /   %.2f s"%[t/60.,duration/60.],18,MUTED,1)
		_text(normal,Vector2(.5*W,H-29),_hints(),21,TEXT,2)
	else:
		_text(caption,Vector2(W-MARGIN,y-21.),(["S1","CINDERBELL","YOU ATTACK","YOU BLOCK"][equipment] if k==0 else ("NIGHTFALL" if k==2 else (("ITEM BOX" if box else "B5") if t<44 or t>224 else ("B4" if t>95 and t<186 else "B1b")))),16,hue,1)
