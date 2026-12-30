extends Control
## Live readings, no input focus, pausing or time dilation. The full description
## is held open by the same modifier used to cast or browse.
const Book := preload("res://room_3d/armoury/catalogue.gd")
const INK := Color("17142cef")
const CREAM := Color("fff1d7")
const SILVER := Color("c9c8df")
const DIM := Color("9898b9")
const HONEY := Color("f9cd7a")
const PAD := ["A","X","Y"]
const KEY := ["8","9","0"]
const BADGE := [Color("93edbd"),Color("99d5ff"),Color("ffda88")]
const EDGE := 22.
const SLIM := 297.
const CHORD_OFFSET := 36.
const WIDE := 407.
const LINGER := .14
const TAP := .28
var frame := StyleBoxFlat.new()
var label := StyleBoxFlat.new()
var owner_ref:WeakRef
var opened := 0.
var gamepad := false
var bottom := 26.
var pier := false
var tutorial := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.bg_color = INK
	frame.set_corner_radius_all(14)
	frame.set_border_width_all(1)
	frame.shadow_color = Color(0,0,0,.19)
	frame.shadow_size = 5
	frame.shadow_offset = Vector2(0,2)
	label.set_corner_radius_all(5)
	hide()

func display(f,pad:bool,expanded:bool,dt:float,base:=26.,dock:=false) -> void:
	bottom = base
	pier = dock
	gamepad = pad
	tutorial = not f or f.variant==0
	opened = minf(TAP,opened+dt) if expanded else 0.
	visible = f!=null and f.gear>=0 and (not tutorial or opened>=LINGER)
	if visible:
		if not owner_ref or owner_ref.get_ref()!=f:
			owner_ref = weakref(f)
		queue_redraw()

func _line(words:String,p:Vector2,w:float,tint:Color,pt:=15,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var face := get_theme_default_font()
	while pt>11 and face.get_string_size(words,align,-1,pt).x>w:
		pt -= 1
	draw_string(face,p,words,align,w,pt,tint)

func _diamond(p:Vector2,r:float,c:Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),c)

func _draw() -> void:
	var f = owner_ref.get_ref() if owner_ref else null
	if not f or not f.arts or f.gear<0:
		return
	var arts = f.arts
	var weapon:int = arts.weapon
	var info := opened>=LINGER
	var tint := Book.colour(weapon)
	var width := minf(WIDE if info else SLIM,size.x-EDGE*2.)
	var height := 221. if info else 138.
	if weapon<0 or pier:
		height = 70.
		width = minf(332.,size.x-EDGE*2.)
	var o := Vector2(size.x-width-EDGE,size.y-height-bottom)
	frame.border_color = Color(tint,.57)
	draw_style_box(frame,Rect2(o,Vector2(width,height)))
	if weapon<0:
		var first:int = f.gear*3
		var names:String = "   /   ".join(Book.WEAPONS.slice(first,first+3))
		_line("LB + Right   ·   Change weapon" if gamepad else "[   ]   ·   Change weapon",o+Vector2(16,26),width-32,HONEY,16)
		_line(names,o+Vector2(16,51),width-32,CREAM,15)
		return
	_diamond(o+Vector2(19,21),6.,tint)
	_line(Book.WEAPONS[weapon],o+Vector2(32,27),width-135,CREAM,19)
	if pier:
		_line("LB + Right   ·   Change design" if gamepad else "[   ]   ·   Change design",o+Vector2(15,53),width-29,tint)
		return
	if weapon==8 and arts.mark==Book.Move.CHART:
		var clock:float = fposmod(arts.SPAN-arts.life,arts.ORBIT)/arts.ORBIT*TAU
		var p := o+Vector2(width-27,21)
		draw_arc(p,10.,0.,TAU,24,tint,1.,true)
		_diamond(p+Vector2.UP*10.,3.5,CREAM)
		draw_circle(p+Vector2.UP.rotated(clock)*10.,3.9,HONEY,true,-1.,true)
		_line("Eclipse" if arts.ring_ready() else "%.1fs"%arts.life,o+Vector2(width-101,26),49,tint,13,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_line(Book.POSTURE[weapon],o+Vector2(width-119,26),58,SILVER,13,HORIZONTAL_ALIGNMENT_RIGHT)
		for i in Book.CELLS:
			_diamond(o+Vector2(width-47+i*14,21),5.4,tint if i<arts.cells else Color("4c4966"))
	draw_line(o+Vector2(15,36),o+Vector2(width-15,36),Color(tint,.19),1.)
	for i in Book.CHOICES:
		var id := weapon*Book.CHOICES+i
		var wait:float = arts.cooldown[id]
		var text := Book.TITLES[id] as String
		var p := o+Vector2(14,56+i*(50 if info else 23))
		var color:Color = BADGE[i] if gamepad else tint
		if wait>0.:
			color = DIM
		var key_offset := CHORD_OFFSET if gamepad else 0.
		if gamepad:
			_line("LB +",p,CHORD_OFFSET-2,SILVER if wait>0. else CREAM,13)
		label.bg_color = color
		draw_style_box(label,Rect2(p+Vector2(key_offset,-14),Vector2(19,18)))
		_line(PAD[i] if gamepad else KEY[i],p+Vector2(key_offset,0),19,INK,13,HORIZONTAL_ALIGNMENT_CENTER)
		_line(text,p+Vector2(27+key_offset,0),width-107-key_offset,tint if arts.action==id else CREAM if wait<=0. else SILVER,15)
		if wait>0.:
			_line("%.1fs"%wait,p+Vector2(width-82,0),51,tint,14,HORIZONTAL_ALIGNMENT_RIGHT)
			draw_line(p+Vector2(width-77,4),p+Vector2(width-77+46*(1.-wait/Book.RELOAD[id]),4),tint,1.6)
		else:
			_diamond(p+Vector2(width-36,-5),3.2,tint)
		if info:
			_line(Book.DESCRIPTIONS[id],p+Vector2(0,19),width-30,SILVER,14)
	var tail := "Hold LB for details   ·   LB + →  Switch" if gamepad else "Hold \\   for moves     [   ]   Switch"
	if info:
		tail = "LB + Right   Next     LB + Down   Previous" if gamepad else "Press 8, 9 or 0 to cast    ·    [   ]   Switch"
	if arts.note_time>0.:
		tail = arts.note
	_line(tail,o+Vector2(14,height-12),width-28,HONEY,13,HORIZONTAL_ALIGNMENT_CENTER)
