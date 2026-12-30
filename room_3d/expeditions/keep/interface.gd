extends Control
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")

const R=preload("res://room_3d/expeditions/keep/roster.gd")
const Arms=preload("res://room_3d/armoury/catalogue.gd")
const INK=Color("111227")
const GLASS=Color("14152bed")
const GOLD=Color("ffd382")
const CREAM=Color("fff6de")
const WATER=Color("91efe0")
const MUTED=Color("c2c4dd")
const SILT=Color("8886a5")
const CORAL=Color("fc7d78")
const DEEP=Color("090b1c")
const LIGHT=Color("ffecb3")
const FONT_SIZE=16
var g
var reg=SystemFont.new()
var bold=SystemFont.new()
var serif=SystemFont.new()
var title=SystemFont.new()
var boxes={}
var targets={}
var cover=GradientTexture2D.new()
var footing=GradientTexture2D.new()
var accent=GOLD
var vignette=GradientTexture2D.new()
var lower_glow=GradientTexture2D.new()
var w=1280.
var h=720.
var mid=640.
var icons=[Color("8bf7ad"),Color("ff928d"),Color("89ceff"),Color("ffde7e")]
var mouse=Vector2.ZERO
var last_pad=true

func build(game):
	g=game
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for font in [reg,bold]:
		font.font_names=PackedStringArray(["Segoe UI","Inter","Noto Sans","DejaVu Sans"])
	for font in [serif,title]:
		font.font_names=PackedStringArray(["Georgia","Cambria","Palatino Linotype","DejaVu Serif"])
	bold.font_weight=650
	title.font_weight=700
	var fade=Gradient.new()
	fade.offsets=[0.,.26,.37,.524,.675,1.]
	fade.colors=[Color("0b0d21ff"),Color("101126fe"),Color("101126e9"),Color("10112689"),Color("0c0d210c"),Color("0c0d2100")]
	cover.gradient=fade
	cover.fill_from=Vector2.ZERO
	cover.fill_to=Vector2.RIGHT
	cover.width=1024
	cover.height=8
	var base=Gradient.new()
	base.offsets=[.0,.435,.76,1.]
	base.colors=[Color("0c0d2100"),Color("0c0d216e"),Color("0b0c20f7"),Color("0b0c20ff")]
	footing.gradient=base
	footing.fill_from=Vector2.ZERO
	footing.fill_to=Vector2.DOWN
	footing.width=8
	footing.height=256
	var shade=Gradient.new()
	shade.offsets=[0.,.31,.57,1.]
	shade.colors=[Color("080b22ed"),Color("090b1edc"),Color("0b0d2184"),Color("0c0d2100")]
	vignette.gradient=shade
	vignette.fill=GradientTexture2D.FILL_RADIAL
	vignette.fill_from=Vector2.ZERO
	vignette.fill_to=Vector2.RIGHT
	vignette.width=256
	vignette.height=128
	lower_glow.gradient=shade
	lower_glow.fill=GradientTexture2D.FILL_RADIAL
	lower_glow.fill_from=Vector2(0.,1.)
	lower_glow.fill_to=Vector2.ONE
	lower_glow.width=256
	lower_glow.height=128

func click_at(p):
	for key in targets:
		if targets[key].has_point(p):return key
	return ""

func txt(s,x,y,sz=FONT_SIZE,c=CREAM,f=null,align=0):
	if f==null:f=reg
	var width=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var px=x-width*(.5 if align==1 else (1. if align==2 else 0.))
	draw_string(f,Vector2(round(px),round(y)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
	return width

func center(s,x,y,sz=FONT_SIZE,c=CREAM,f=null):
	return txt(s,x,y,sz,c,f,1)

func panel(r:Rect2,bg:Color=GLASS,border:Color=Color.TRANSPARENT,radius:int=12,edge:int=1):
	var key=[bg,border,radius,edge]
	if not boxes.has(key):
		var sb=StyleBoxFlat.new()
		sb.bg_color=bg
		sb.set_corner_radius_all(radius)
		sb.set_border_width_all(0 if border.a<.01 else edge)
		sb.border_color=border
		sb.corner_detail=8
		sb.anti_aliasing=true
		boxes[key]=sb
	draw_style_box(boxes[key],r)

func jewel(p:Vector2,r:float,c:Color):
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*.77,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.77]),c)

func star(p:Vector2,r:float,c:Color):
	var points=PackedVector2Array()
	for i in 8:
		var v=Vector2.from_angle(i*PI/4.)
		v.x*=.849
		points.append(p+v*r*(1. if i%2==0 else .262))
	draw_colored_polygon(points,c)

func stroke(points:Array,color:Color,width=2.):
	draw_polyline(PackedVector2Array(points),color,width,true)

func emblem(p:Vector2,r:float,which:int,c:Color):
	var path=[]
	var ink=INK
	match which:
		0:
			for s in [-1.,1.]:
				path=[]
				for dot in [Vector2(0,.94),Vector2(.44,.476),Vector2(.94,.035),Vector2(.585,.043),Vector2(.694,-.913),Vector2(.303,-.464),Vector2(0,-.336)]:
					path.append(p+dot*Vector2(r*s,r))
				stroke(path,c,2.2)
				stroke([p+Vector2(s*.483*r,.099*r),p+Vector2(s*.143*r,.297*r)],c,2.6)
			jewel(p+Vector2.DOWN*r*.581,2.5,c)
		1:
			for s in [-1.,1.]:
				path=[]
				for dot in [Vector2(0,.669),Vector2(.246,.478),Vector2(.873,.419),Vector2(.873,-.702),Vector2(.404,-.631),Vector2(0,-.412),Vector2(0,.65)]:
					path.append(p+dot*r*Vector2(s,1))
				stroke(path,c,2.)
				stroke([p+Vector2(s*.248*r,-.213*r),p+Vector2(s*.619*r,-.297*r)],c,1.64)
			star(p+Vector2.UP*r*.85,r*.29,c)
		2:
			for dot in [Vector2(.06,-1.036),Vector2(.657,-.277),Vector2(.718,.352),Vector2(.44,.776),Vector2(0,.953),Vector2(-.53,.729),Vector2(-.741,.174),Vector2(-.644,-.432),Vector2(-.38,-.046),Vector2(.06,-1.036)]:
				path.append(p+dot*r)
			stroke(path,c,2.)
			jewel(p+Vector2.DOWN*r*.309,r*.452,c)
		3:
			draw_arc(p-Vector2.DOWN*r*.493,r*.279,0,TAU,20,c,2.,true)
			stroke([p+Vector2.UP*.279*r,p+Vector2.DOWN*.812*r],c,2.2)
			stroke([p-Vector2.RIGHT*.525*r,p+Vector2.RIGHT*.525*r],c,2.)
			for s in [-1.,1.]:
				stroke([p+Vector2(s*.5*r,.213*r),p+Vector2(s*.886*r,.133*r),p+Vector2(s*.662*r,.64*r),p+Vector2(0,.819*r)],c,2.)
		4:
			for dot in [Vector2(0,-.773),Vector2(.664,-.341),Vector2(.479,.555),Vector2(0,.827),Vector2(-.479,.555),Vector2(-.664,-.341),Vector2(0,-.773)]:
				path.append(p+dot*r)
			stroke(path,c,2.)
			jewel(p,r*.358,c)
			draw_arc(p+Vector2.UP*.753*r,r*.222,PI,TAU,12,c,1.8,true)
		5:
			draw_arc(p,r*.842,0,TAU,32,c,2.,true)
			stroke([p+Vector2.UP*.58*r,p,p+Vector2(.35,.333)*r],c,2.3)
			for i in 4:jewel(p+Vector2.from_angle(i*PI/2)*r*.882,2.96,c)

func button(x,y,key:String,tint:Color=CREAM,fill=false):
	var width=maxf(25.,bold.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+14.)
	var round_key=key in ["A","B","X","Y"]
	var color=icons[["A","B","X","Y"].find(key)] if round_key else tint
	if round_key: width=25.
	panel(Rect2(x,y-18,width,24),color if fill else Color("20213b"),color,12 if round_key else 6)
	center(key,x+.5*width,y-1,13,INK if fill else color,bold)
	return width

func hint(x,y,bind:String,label:String,col=CREAM):
	var offset=button(x,y,bind,col)
	return offset+txt(label,x+offset+8.,y,15,col,bold)+8.

func _draw():
	if g==null or g.hide_ui:return
	targets.clear()
	w=size.x
	h=size.y
	mid=w*.5
	accent=R.ACCENTS[g.chosen]
	mouse=get_local_mouse_position()
	var m=g.mode
	if m==g.Mode.GALLERY:_gallery()
	elif m==g.Mode.GUIDE:
		if g.guide_return==g.Mode.GALLERY:_gallery()
		_guide()
	elif m==g.Mode.PAUSED:_pause()
	elif m in [g.Mode.DRILLS,g.Mode.LEAVE]:
		if g.list_return==g.Mode.GALLERY:_gallery()
		_drills()
	elif m in [g.Mode.WIN,g.Mode.LOSS]:_result()
	else:_play()

func _gallery():
	var id=g.chosen
	var pad=g.pad.using_pad
	var offset=maxf(0.,(w-1490.)*.189)
	var x=54.+offset
	var y=maxf(0.,(h-720.)*.46)
	draw_texture_rect(cover,Rect2(0,0,w,h),false)
	draw_texture_rect(footing,Rect2(0,h-231,w,231),false)
	var p=Vector2(x+18.,51.+y)
	draw_arc(p,18.5,-.7,4.563,38,GOLD,1.74,true)
	star(p,13.4,GOLD)
	star(p+Vector2(13.6,-13.5),6.,LIGHT)
	txt("S T A R F A L L",x+49,y+58,20,GOLD,title)
	draw_line(Vector2(x+235,y+39),Vector2(x+235,y+62),Color("716280"),1.)
	txt("KEEPER ARENA",x+255,y+57,15,CREAM,bold)
	draw_line(Vector2(x,y+96),Vector2(x+414,y+96),Color("554963"),1.)
	jewel(Vector2(x+415,y+96),4.6,GOLD)
	txt("0"+str(id+1)+"   /   06",x,y+140,16,accent,bold)
	txt(R.PLACES[id].to_upper()+"    ·    "+R.SITES[id].to_upper(),x+113,y+140,14,MUTED,bold)
	txt(R.NAMES[id],x-2,y+222,77,CREAM,title)
	txt(R.TITLES[id],x+2,y+262,29,accent,serif)
	var copy=R.TIPS[id].split("\n")
	txt(copy[0],x+2,y+311,19,CREAM)
	txt(copy[1],x+2,y+340,19,CREAM)
	var q=x+4
	for text in R.SKILLS[id]:
		var width=bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+25
		panel(Rect2(q,y+367,width,31),Color("23243c"),Color("474561"),8)
		txt(text,q+12,y+388,14,MUTED,bold)
		q+=width+9.
	var go=Rect2(x,y+434,230,55)
	targets.choose=go
	panel(go,Color("ffe1a3") if go.has_point(mouse) else GOLD,Color("ffeba6"),11)
	button(x+18,y+468,"A" if pad else "Enter",CREAM)
	txt("Begin trial",x+(66 if pad else 84),y+469,20,INK,bold)
	var safe=Rect2(x+245,y+434,210,55)
	targets.safe=safe
	panel(safe,Color("394052") if safe.has_point(mouse) else GLASS,Color("837f96"),11)
	button(x+262,y+468,"Y" if pad else "F",WATER)
	txt("No defeat",x+303,y+469,19,CREAM,bold)
	txt("No defeat keeps you at 1 HP.",x+246,y+516,14,WATER,bold)
	if g.wins.has(id):
		txt("Best clear   "+duration(g.wins[id]),x,y+516,16,GOLD,bold)
	if g.help:
		_rune(Vector2(x+10,y+551),2,Color("83ddff"))
		var label="In battle    LB + →    Change weapon design" if pad else "In battle    [   ]    Change weapon design"
		txt(label,x+33,y+557,16,Color("aaebff"),bold)
	if g.transition>0. and not TrialPrefs.reduced_motion:draw_rect(Rect2(w*.55,0,w*.45,h),Color(1,1,1,.139*g.transition/.19))
	var left=43.+offset
	var gap=10.
	var cw=(w-2*left-gap*5.)/6.
	for i in 6:
		var selected=id==i
		var item=Rect2(left+i*(cw+gap),h-136,cw,66.)
		var c=R.ACCENTS[i]
		var selected_color=c if selected else Color("504d6b")
		targets["keeper"+str(i)]=item
		panel(item,Color("2c2f48") if selected or item.has_point(mouse) else GLASS,selected_color,12,2 if selected else 1)
		var a=item.position
		var centerp=a+Vector2(33.,33.)
		if selected:
			draw_line(a+Vector2(29.,0),a+Vector2(cw-29,0),c,2.5)
			jewel(a+Vector2(.5*cw,0),6.,c)
		emblem(centerp,16.,i,c)
		txt(R.NAMES[i],a.x+62,a.y+40,20,CREAM if selected else MUTED,title)
		if g.wins.has(i):star(a+Vector2(cw-13.,13.),6.,GOLD)
	hint(left,h-27,"‹  ›" if pad else "←  →","Choose keeper",MUTED)
	var width=hint(left+247,h-27,"X" if pad else "Ctrl","Free practice",WATER)
	targets.floor=Rect2(left+241,h-52,width+15,42)
	width=hint(left+493,h-27,"View" if pad else "H","Controls",MUTED)
	targets.guide=Rect2(left+483,h-52,width+21,42)
	width=hint(left+686,h-27,"Start" if pad else "T","Attack drills",MUTED)
	targets.drills=Rect2(left+676,h-53,width+22,42)
	width=hint(w-left-107,h-27,"B" if pad else "Esc","Back",MUTED)
	targets.leave=Rect2(w-left-121,h-53,width+26,42)

func duration(s):
	return "%02d:%02d"%[int(s/60.),int(s)%60]

func _bar(x,y,width,height,f,c):
	var value=clampf(f,0.,1.)
	panel(Rect2(x,y,width,height),Color("383952"),Color.TRANSPARENT,5)
	if value>.003:
		panel(Rect2(x,y,maxf(2.,width*value),height),c,Color.TRANSPARENT,4)
		if height>=8:
			draw_line(Vector2(x+3.,y+1.6),Vector2(x+max(3.,width*value-3.),y+1.6),Color(1,1,1,.38),1.)

# The studies kept the eye on the character. Fade the HUD into the two
# left corners while retaining current health, tells and the target marker.
func ink(s,x,y,sz,col,f):
	txt(s,x+1.,y+1.6,sz,Color(INK,.95),f)
	return txt(s,x,y,sz,col,f)

func _compact_header(e):
	var x=30.
	draw_texture_rect(vignette,Rect2(0.,0.,594.,245.),false)
	jewel(Vector2(x+5.,28.),4.5,accent)
	ink(R.PLACES[g.chosen].to_upper()+"    /    "+R.SITES[g.chosen].to_upper(),x+18,32,12,accent,bold)
	var span=ink(R.NAMES[g.chosen],x,66,30,CREAM,title)
	var hp="WARD" if e.immune else str(int(e.hp))+" / "+str(int(e.max_hp))
	ink(hp,x+span+18,64,15,accent if e.immune else MUTED,bold)
	_bar(x,77,248.,6.,e.hp/e.max_hp,accent if e.immune else CORAL)
	if not e.active:return
	if e.coaching:
		jewel(Vector2(x+4.,102.),3.4,accent)
		ink(e.caption,x+16,109,17,WATER if e.interlude else LIGHT,bold)
		ink(e.tip,x,133,16,CREAM,reg)
	elif e.stun_left>0.:
		ink("Stunned",x,109,17,GOLD,bold)
	_offscreen(g.target() if g.has_target() else e.attack_target(),accent if not e.ward else GOLD)
	_target_mark()
	_hero_marker()

func _play():
	var e=g.boss
	var hero=g.hero
	var pad=g.pad.using_pad
	var fontcolor=accent
	var dark=hero.storm.dim()
	var shine=hero.storm.flash()
	if dark>0.:draw_rect(Rect2(0,0,w,h),Color(.011,.019,.162,dark))
	if shine>0.:draw_rect(Rect2(0,0,w,h),Color(.884,.953,1.,shine))
	if g.flash>.0:
		if not TrialPrefs.reduced_motion:draw_rect(Rect2(0,0,w,h),Color(.861,.088,.151,.213*g.flash))
		draw_rect(Rect2(0,0,w,h),Color(.928,.23,.217,g.flash),false,12.)
	if not g.dojo and g.compact:
		_compact_header(e)
	elif not g.dojo:
		var bx=23.
		panel(Rect2(bx,19,340,63),GLASS,Color("726584"),13)
		emblem(Vector2(bx+30.,49.),16.,g.chosen,fontcolor)
		txt(R.NAMES[g.chosen],bx+61,47,21,CREAM,title)
		if e.immune:txt("WARD",bx+320,46,13,accent,bold,2)
		else:txt(str(int(e.hp))+" / "+str(int(e.max_hp)),bx+320,46,15,MUTED,bold,2)
		_bar(bx+61.,57,259,9,e.hp/e.max_hp,accent if e.immune else CORAL)
		if e.active:
			if e.coaching:
				var primary=e.caption
				var detail=e.tip
				var color=WATER if e.interlude else LIGHT
				var width=maxf(174.,reg.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+35.)
				var x=bx
				var bottom=153. if detail!="" else 125.
				panel(Rect2(x,89,width,bottom-89),Color("11132bdc"),Color.TRANSPARENT,10)
				txt(primary,x+16,113,17,color,bold)
				if detail!="":txt(detail,x+16,139,16,CREAM)
				if not e.interlude:
					draw_line(Vector2(x+11.,bottom-1.),Vector2(x+11.+(width-22.)*clampf(e.age/e.length,0.,1.),bottom-1.),Color(accent,.938),1.6)
			elif e.stun_left>0.:
				ink("Stunned",bx+14,109,17,GOLD,bold)
			_offscreen(g.target() if g.has_target() else e.attack_target(),accent if not e.ward else GOLD)
			_target_mark()
			_hero_marker()
	else:
		panel(Rect2(mid-226,18,452,66),GLASS,Color("726584"),14)
		center("Free practice",mid,45,21,CREAM,title)
		center("Jumps   %d      ·      Dodges   %d      ·      Rolls   %d"%[hero.count[1],hero.count[2],hero.count[3]],mid,69,15,WATER,bold)
	if g.mode==g.Mode.READY:
		var a=1.-smoothstep(.86,1.36,g.mode_age)
		center("Get ready",mid,h*.495,41,Color(CREAM,a),title)
	_panel_life()
	var hints=g.help and (g.dojo or not g.compact or (g.elapsed<5.5 and g.round_total==1) or hero.fighter.focused())
	if hero.fighter.variant==0:
		if hero.fighter.has_grozabrand() and not hero.unarmed:
			_grozabrand(pad,hints)
			if hints:_movement_hint()
		elif hints:_equipment()
	if g.toast_time>.01:
		var span=bold.get_string_size(g.toast,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+36.
		panel(Rect2(mid-span/2,h-117,span,39),GLASS,Color("575776"),12)
		center(g.toast,mid,h-91,17,CREAM,bold)
	for p in g.popups:
		if g.cam.is_position_behind(p.p):continue
		var point=g.cam.unproject_position(p.p+Vector3.UP*(.68+p.age*1.243))
		var col=Color(p.color,clampf((.732-p.age)*4.,0,1))
		var sz=22 if TrialPrefs.reduced_motion else 22+int(8.*smoothstep(.114,.0,p.age))
		center(p.text,point.x+1.,point.y+2.,sz,Color(INK,col.a),bold)
		center(p.text,point.x,point.y,sz,col,bold)
	var time_text=duration(g.elapsed)
	if g.practice and not g.dojo:time_text="No defeat   ·   "+time_text
	if g.drill>=0:time_text="Drill "+str(e.cycle+1)+"   ·   "+duration(g.elapsed)
	var tw=bold.get_string_size(time_text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+28.
	panel(Rect2(w-tw-21.,21.,tw,32.),GLASS,Color.TRANSPARENT,9)
	txt(time_text,w-35,43,14,WATER if g.practice else CREAM,bold,2)
	var rw=124. if pad else 109.
	var ro=Rect2(w-tw-rw-28.,21.,rw,32.)
	panel(ro,GLASS,Color.TRANSPARENT,9)
	hint(ro.position.x+6,43,"Start" if pad else "Esc","Pause",MUTED)

func _target_mark():
	var e=g.boss
	var unit=g.aim_unit
	var any=false
	for o in e.summons:
		if not o.visible:continue
		any=true
		var p=o.target()+Vector3.UP*(1.138 if o.canine else .92)
		if not g.cam.is_position_in_frustum(p):continue
		var here=g.cam.unproject_position(p)
		_bar(here.x-22,here.y,44,5,o.hp/o.hp_max,WATER if o==unit else CORAL)
	if any and g.toast_time<=.01 and g.help:
		var prompt=("Down" if g.pad.using_pad else "Tab")+"   Switch target"
		panel(Rect2(mid-84,h-106,168,31),GLASS,Color("575775"),9)
		center(prompt,mid,h-85,15,WATER,bold)
	if not g.has_target():return
	var p=g.target()
	if not g.cam.is_position_in_frustum(p):return
	var q=g.cam.unproject_position(p)
	var color=GOLD if g.pinned or e.ward else WATER
	var aiming=g.hero.fighter.focused() or g.hero.face_time>0.
	var size=13. if aiming else 16.
	if g.hit_timer>0.:color=CREAM
	for i in 4:
		var a=i*PI*.5
		var d=Vector2.from_angle(a+PI*.25)
		var tip=q+d*(size-1.)
		var path=PackedVector2Array([tip+Vector2.from_angle(a)*7.,tip,tip+Vector2.from_angle(a+PI*.5)*7.])
		draw_polyline(path,Color(INK,.85),4.,true)
		draw_polyline(path,color,1.91,true)
	draw_circle(q,3.1,INK,true,-1.,true)
	draw_circle(q,1.9,color,true,-1.,true)
	if any or e.ward:
		var label=g.target_title()
		var span=bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+23.
		panel(Rect2(mid-span*.5,18.,span,30.),GLASS,Color.TRANSPARENT,10)
		center(label,mid,39.,14,color,bold)

func _hero_marker():
	var p=g.hero.position+Vector3.UP*.961
	if not g.cam.is_position_in_frustum(p):return
	var target=g.cam.unproject_position(p)
	var behind=false
	var d=g.cam.unproject_position(g.boss.pos+Vector3.UP*g.boss.aim_y)
	if g.boss.pos.distance_to(g.cam.position)<g.hero.position.distance_to(g.cam.position):
		var margin=[.94,1.16*g.boss.wings,1.43,1.46,1.,1.09][g.chosen]
		# A long wing can cross the player when the centre is off to one
		# side. Mark the player's position through that brief occlusion.
		behind=d.distance_to(target)<161.*margin
		if g.chosen==1 and g.boss.wings>1.1 and absf(d.y-target.y)<143.:
			behind=behind or absf(target.x-d.x)<241.*g.boss.wings
	if not behind:
		for other in g.boss.summons:
			if not other.visible or g.cam.is_position_behind(other.target()):continue
			if other.target().distance_to(g.cam.position)<p.distance_to(g.cam.position) and g.cam.unproject_position(other.target()).distance_to(target)<73.:
				behind=true
				break
	if behind:
		draw_arc(target,23.,0,TAU,32,Color(INK,.85),4.,true)
		draw_arc(target,23.,0,TAU,32,WATER,2.,true)
		jewel(target+Vector2.UP*28.,6.,CREAM)
	if g.hero.slow>0:
		var stamp="SLOW   %.1f"%g.hero.slow
		var at=target+Vector2(0,-48)
		panel(Rect2(at.x-54.,at.y-14.,108.,28.),GLASS,Color.TRANSPARENT,12)
		var dial=at+Vector2(-39,0)
		draw_arc(dial,8,-PI*.5,TAU*g.hero.slow/g.hero.CHILL_SECONDS-PI*.5,24,WATER,2,true)
		draw_polyline(PackedVector2Array([dial+Vector2(-3,-7),dial+Vector2(1,-1),dial+Vector2(-2,1),dial+Vector2(3,6)]),GOLD,1.5,true)
		center(stamp,at.x+8,at.y+5,14,WATER,bold)

func _offscreen(point,c):
	var v=g.cam.unproject_position(point)
	if g.cam.is_position_behind(point):v=Vector2(w,h)-v
	var p=v.clamp(Vector2(43.,58.),Vector2(w-43.,h-157.))
	if v.distance_to(p)<48.:return
	var d=(v-p).normalized()
	var s=d.orthogonal()
	draw_circle(p,17.,GLASS)
	draw_colored_polygon([p+d*11,p-d*6+s*8,p-d*3,p-d*6-s*8],c)

func _panel_life():
	var a=g.hero
	var x=26.
	var y=h-117.
	if g.compact and not g.dojo:
		draw_texture_rect(lower_glow,Rect2(0.,h-183.,480.,183.),false)
	else:panel(Rect2(x,y,297.,92.),GLASS,Color("78647b"),14)
	# Heart and stamina bolt are drawn at native resolution.
	var p=Vector2(x+25,y+27)
	draw_circle(p+Vector2(-4.,-2.),5.4,CORAL)
	draw_circle(p+Vector2(4.,-2.),5.4,CORAL)
	draw_colored_polygon([p+Vector2(-9.,0),p+Vector2(9.,0),p+Vector2(0,9.)],CORAL)
	_bar(x+46,y+21,180,12,a.hp/a.HEALTH,CORAL)
	txt(str(int(a.hp)),x+273,y+33,16,CREAM,bold,2)
	p+=Vector2(0,23)
	draw_colored_polygon([p+Vector2(3.,-9.),p+Vector2(-6.,1),p,p+Vector2(-2.,8.),p+Vector2(6.,-1),p+Vector2(1.,-1.)],WATER)
	_bar(x+46,y+47,180,8,a.stamina/100.,WATER if a.stamina>=28. else GOLD)
	txt(str(int(a.stamina)),x+273,y+56,14,WATER,bold,2)
	var ready=clampf(a.evade_readiness(),.001,1.)
	if ready<1. or a.stamina<a.STEP_COST:
		draw_arc(p,12,-PI/2,3*PI/2,22,INK,3.,true)
		draw_arc(p,12,-PI/2,-PI/2+TAU*ready,22,GOLD,2.,true)
	var weapon="Hands free"
	if not a.unarmed:
		if a.fighter.variant>0:weapon=Arms.title(a.fighter.gear,a.fighter.variant)
		else:weapon=["Grozabrand" if a.fighter.has_grozabrand() else "Cinderbell","Willowbank bow","Nightfall staff"][a.fighter.gear]
	txt(weapon,x+18,y+79,15,GOLD,bold)
	txt("Tonic   ×"+str(a.tonic),x+273,y+79,14,CREAM,bold,2)

func _equipment():
	var pad=g.pad.using_pad
	var x=w-326.
	var y=h-117.
	panel(Rect2(x,y,300,92.),GLASS,Color("726584"),14)
	hint(x+16,y+32,"RT" if pad else "LMB","Attack" if g.hero.fighter.gear==0 else "Shoot")
	hint(x+157,y+32,"LT" if pad else "RMB","Guard" if g.hero.fighter.gear==0 else "Aim")
	hint(x+16,y+63,"D-pad" if pad else "1–3","Equip",MUTED)
	if (pad and not g.pad.left_bumper.is_empty()) or (not pad and g.hero.fighter.gear==0) or g.hero.unarmed:
		var label=""
		if g.hero.unarmed:
			label="↓   Draw weapon" if pad else "Tab   Draw weapon"
		else:label=("LB + ←" if pad else "7")+"   Equip Grozabrand"
		panel(Rect2(x,y-37.,300,32.),GLASS,Color.TRANSPARENT,10)
		center(label,x+150.,y-15.,15,Color("9eeaff"),bold)
	hint(x+157,y+63,"Y" if pad else "F","Tonic",MUTED)
	_movement_hint()

func _movement_hint():
	var pad=g.pad.using_pad
	var wide=379 if not pad else 321
	var l=mid-wide*.5
	panel(Rect2(l,h-67,wide,42.),GLASS,Color("625976"),13)
	var xx=l+16
	for key in [["A","Space","Jump"],["B","Shift","Dodge"],["X","Ctrl","Roll"]]:
		xx+=hint(xx,h-40,key[0] if pad else key[1],key[2])+15

# Three distinct silhouettes for a quick glance during a fight.
func _rune(p,i,c):
	if i==0:
		stroke([p+Vector2(-7,-3),p+Vector2(-5,-8),p+Vector2(-1,-10),p+Vector2(4,-8),p+Vector2(7,-5)],c,1.73)
		stroke([p+Vector2(2,-3),p+Vector2(-1,3),p+Vector2(4,1),p+Vector2(0,10)],c,2.21)
		stroke([p+Vector2(-9,8),p+Vector2(-4,8)],c,1.5)
		stroke([p+Vector2(5,8),p+Vector2(9,8)],c,1.5)
	elif i==1:
		var leaf=PackedVector2Array()
		for j in 15:
			var a=PI*(float(j)/14.-.5)
			leaf.append(p+Vector2(11.*sin(a),8.-17.*cos(a)).rotated(.26))
		for j in 15:
			var a=PI*(.5-float(j)/14.)
			leaf.append(p+Vector2(11.*sin(a),8.-12.*cos(a)).rotated(.26))
		draw_colored_polygon(leaf,c)
		star(p+Vector2(3.,3.),3.2,c)
	else:
		draw_colored_polygon([p+Vector2(5,-12),p+Vector2(-7,2),p+Vector2(-1,2),p+Vector2(-4,12),p+Vector2(7,-2),p+Vector2(1,-2)],c)
		star(p+Vector2(8.,6.),3.,c)
		star(p+Vector2(-7.,-6.),2.6,c)

func _grozabrand(pad,hints):
	var s=g.hero.storm
	var hold=pad and not g.pad.left_bumper.is_empty()
	var x=w-326.
	var y=h-112.
	if hold:
		var ys=h-183.
		panel(Rect2(x,ys,300,158),GLASS,Color("7794c1"),13)
		txt("Grozabrand",x+16,ys+27,19,Color("9eeaff"),title)
		txt("←   Swap blade",x+283,ys+26,14,MUTED,bold,2)
		for i in 3:
			var line=ys+59+i*37
			var c=GOLD if i==2 else Color("97e9ff")
			button(x+14,line,["A","X","Y"][i],c,s.action==i)
			txt(["Jump & strike","Thunder Slash","Lightning Strike"][i],x+53,line,16,c if s.action==i else CREAM,bold)
			txt(s.ready_label(i),x+282,line,14,c if s.cooling[i]<=0 else MUTED,bold,2)
		return
	panel(Rect2(x,y,300,87),Color("0d1129e3"),Color("4d5b86"),14)
	for i in 3:
		var col=[Color("80e4ff"),Color("91bcff"),Color("e1afff")][i]
		var ready=s.cooling[i]<=.001
		var hot=s.action==i
		var p=Vector2(x+50.+100.*i,y+31)
		if i:draw_line(p+Vector2(-50,-16),p+Vector2(-50,40),Color("353958"))
		draw_circle(p,20.,Color("323357") if hot else Color("191c36"))
		draw_arc(p,20.,0.,TAU,36,Color("414361"),2.,true)
		var duration=s.CD_FLOOR if g.dojo else s.COOLDOWN[i]
		var r=clampf(1.-s.cooling[i]/duration,.0,1.)
		draw_arc(p,20.,-PI*.5,TAU*r-PI*.5,38,GOLD if hot else col,2.1,true)
		if ready or hot:_rune(p,i,GOLD if hot else col)
		else:center("%.1f"%s.cooling[i],p.x,p.y+5.,14,MUTED,bold)
		var bind="LB+"+["A","X","Y"][i] if pad else str(i+4)
		var short_label=["Leap","Slash","Ult"][i]
		center(bind+"  "+short_label,p.x,p.y+40.,13,CREAM if ready or hot else MUTED,bold)
	if hints:
		panel(Rect2(x,y-37.,300,32.),GLASS,Color.TRANSPARENT,10)
		center("RT  Attack     LT  Guard     Y  Tonic" if pad else "LMB  Hit   RMB  Guard   F  Tonic   7  Swap",x+150,y-16.,14,MUTED,bold)

func _pause():
	_shade()
	var rows=g.pause_rows()
	var y=h*.5-327.
	panel(Rect2(mid-259.,y,518.,654.),GLASS,Color("947553"),18)
	center("Trials paused",mid,y+58.,35,CREAM,title)
	center(R.NAMES[g.chosen]+"    ·    "+duration(g.elapsed) if not g.dojo else "FREE PRACTICE",mid,y+87.,16,accent,bold)
	for j in rows.size():
		_choice(mid-214,y+102.+j*41.,428.,rows[j],j)
	_back(mid-91.,y+630.,"Resume")

func _back(x,y,text):
	var width=hint(x,y,"B" if g.pad.using_pad else "Esc",text,MUTED)
	targets.back=Rect2(x-6.,y-27.,width+16.,39.)

func _choice(x,y,width,label,j):
	var r=Rect2(x,y,width,39.)
	targets["row"+str(j)]=r
	if g.menu==j:
		panel(r,GOLD,Color.TRANSPARENT,8)
		star(r.position+Vector2(22,19.5),8.,INK)
		center(label,x+width*.5,y+26,17,INK,bold)
		star(r.position+Vector2(width-22,19.5),8.,INK)
	else:
		if r.has_point(mouse):panel(r,Color("30324d"),Color.TRANSPARENT,8)
		center(label,x+width*.5,y+26,17,MUTED,bold)

func _shade():
	draw_rect(Rect2(0,0,w,h),Color("08081fb5"))

func _result():
	_shade()
	var won=g.mode==g.Mode.WIN
	var y=h*.5-226.
	panel(Rect2(mid-287,y,574,452),GLASS,Color("966b40"),17)
	emblem(Vector2(mid,y+50.),23.,g.chosen,accent)
	center("Trial cleared" if won else "Fallen in battle",mid,y+118,39,GOLD if won else CREAM,title)
	center(R.NAMES[g.chosen]+"   ·   "+duration(g.elapsed)+("   ·   No defeat" if g.practice else ""),mid,y+151,18,accent,bold)
	center("%d jumps     ·     %d dodges     ·     %d rolls"%[g.hero.count[1],g.hero.count[2],g.hero.count[3]],mid,y+189,16,MUTED,bold)
	center("Damage taken   %d      •      Defended   %d"%[int(g.hero.received),g.hero.deflected],mid,y+216,15,CREAM)
	var labels=["Try again","Practise an attack","Return to vault"] if g.vault_entry else ["Try again","Next keeper","Choose keeper"]
	for i in 3: _choice(mid-204,y+244.+46*i,408.,labels[i],i)
	_back(mid-78,y+419,"Back to vault" if g.vault_entry else "All keepers")

func _guide():
	targets.clear()
	_shade()
	var x=mid-441.
	var y=h*.5-308.
	panel(Rect2(x,y,882,616),Color("111329fb"),Color("ae9061"),18)
	txt("Controls",x+45,y+64,38,CREAM,title)
	txt("CONTROLLER",x+388,y+63,15,WATER,bold)
	txt("KEYBOARD   /   MOUSE",x+622,y+63,15,WATER,bold)
	draw_line(Vector2(x+47,y+86),Vector2(x+834,y+86),Color("585676"))
	var rows=[["Move   ·   tilt to walk","Left stick","W A S D"],["Look around","Right stick","Mouse or arrows"],["Centre view   /   zoom","Click RS   /   click LS","R   /   wheel or V"],["Jump","A","Space"],["Quick dodge","B","Shift or Q"],["Shoulder roll","X","Ctrl or E"],["Hold to slash   /   release to shoot","RT or RB","Left click or J"],["Guard with shield   /   aim","LT or LB","Right click or K"],["Sword    /    bow    /    staff","D-pad   ←   ↑   →","1    /    2    /    3"],["Switch target   /   cycle weapon","D-pad down","Tab"],["Drink a tonic   ·   +42 health","Y","F"],["Swap to Grozabrand","LB + D-pad left","7"],["Change weapon design","LB + D-pad   →   /   ↓","]    or    ["],["Read weapon moves","Hold LB","Hold backslash"],["Specials on new designs","LB + A    /    X    /    Y","8    /    9    /    0"],["Pause    /    controls","Start   /   View","Esc   /   H"]]
	for j in rows.size():
		var a=y+111.+j*24.62
		var row=rows[j]
		txt(row[0],x+46,a,17,CREAM,reg)
		txt(row[1],x+388,a,17,WATER,bold)
		txt(row[2],x+622,a,17,MUTED,bold)
	draw_line(Vector2(x+47,y+495),Vector2(x+834,y+495),Color("585676"))
	center("Grozabrand    ·    LB + A   or   4   Jump and Lightning Strike    ·    LB + X   or   5   Thunder Slash",mid,y+523,16,LIGHT)
	center("LB + Y   or   6   Lightning Strike",mid,y+551,15,MUTED)
	_back(mid-50.,y+592.,"Back")

func _drills():
	targets.clear()
	_shade()
	var select=g.mode==g.Mode.DRILLS
	var data=g.Duel.drill_choices(g.chosen)
	var rows=data.size() if select else 2
	var height=260.+rows*47.
	var y=.5*(h-height)
	panel(Rect2(mid-300.,y,600.,height),Color("111329fa"),Color("ae9061"),18)
	center(R.NAMES[g.chosen]+"   ·   Drills" if select else "Leave the arena?",mid,y+58.,32,CREAM,title)
	if select:
		center("Repeat one attack with no defeat. Health resets each round.",mid,y+94.,17,MUTED)
		center(data[g.menu][2],mid,y+132.,18,accent,bold)
	else:
		center("The main adventure and your saves are separate.",mid,y+103.,17,MUTED)
	for i in rows:
		var name=data[i][0] if select else ["Stay here","Return to Starfall"][i]
		_choice(mid-234,y+160.+47.*i,468.,name,i)
	_back(mid-45,y+height-40.,"Back")
