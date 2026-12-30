extends Control

const R=preload("res://room_3d/expeditions/bay/roster.gd")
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
	fade.offsets=[0.,.269,.343,.387,.464,1.]
	fade.colors=[Color("081829ff"),Color("0a1a2eff"),Color("0c1c31e7"),Color("0e1b3282"),Color("06172a06"),Color("08142600")]
	cover.gradient=fade
	cover.fill_from=Vector2.ZERO
	cover.fill_to=Vector2.RIGHT
	cover.width=1024
	cover.height=8
	var base=Gradient.new()
	base.offsets=[.0,.435,.76,1.]
	base.colors=[Color("08142600"),Color("0814266e"),Color("0b0c20f7"),Color("0b0c20ff")]
	footing.gradient=base
	footing.fill_from=Vector2.ZERO
	footing.fill_to=Vector2.DOWN
	footing.width=8
	footing.height=256
	var shade=Gradient.new()
	shade.offsets=[0.,.37,.64,1.]
	shade.colors=[Color("080b22ed"),Color("090b1ee6"),Color("0b0d21a4"),Color("08142600")]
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

func _opening():
	draw_rect(Rect2(0,0,w,h),Color("091729"))
	var cy=h*.47
	var mark=Vector2(mid,cy-71.)
	draw_arc(mark,24.,-.66,4.53,42,GOLD,2.,true)
	star(mark,17.,GOLD)
	star(mark+Vector2(16.,-16.),7.,LIGHT)
	center("S T A R F A L L",mid,cy,22,GOLD,title)
	center("Whistle Pier",mid,cy+59,45,CREAM,title)
	for i in 11:jewel(Vector2(mid+(i-5)*17.,cy+111.),4.5,WATER if i<g.prime_step else Color("455477"))
	center("Preparing the bay",mid,cy+152.,16,MUTED)

func _action(x,y,width,cmd,binding,label,primary=false):
	var box=Rect2(x,y,width,48)
	targets[cmd]=box
	var hot=box.has_point(mouse) and not g.pad.using_pad
	panel(box,LIGHT if primary and hot else GOLD if primary else Color("324564") if hot else Color("11223bed"),Color.TRANSPARENT if primary else Color("657896"),10)
	var bw=button(x+14,y+30,binding,CREAM,primary)
	txt(label,x+bw+24,y+30,18,INK if primary else CREAM,bold)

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

func _back(x,y,text):
	var width=hint(x,y,"B" if g.pad.using_pad else "Esc",text,MUTED)
	targets.back=Rect2(x-6.,y-27.,width+16.,39.)

func _choice(x,y,width,label,j):
	var r=Rect2(x,y,width,39.)
	targets[str(j)]=r
	if g.menu==j:
		panel(r,GOLD,Color.TRANSPARENT,8)
		star(r.position+Vector2(22,19.5),8.,INK)
		center(label,x+width*.5,y+26,17,INK,bold)
		star(r.position+Vector2(width-22,19.5),8.,INK)
	else:
		if not g.pad.using_pad and r.has_point(mouse):panel(r,Color("30324d"),Color.TRANSPARENT,8)
		center(label,x+width*.5,y+26,17,MUTED,bold)

func _shade():
	draw_rect(Rect2(0,0,w,h),Color("08081fb5"))


func _draw():
	targets.clear()
	if g==null or g.hide_ui:return
	w=size.x
	h=size.y
	mid=.5*w
	mouse=get_local_mouse_position()
	accent=R.COLORS[g.chosen]
	var m=g.mode
	if g.preparing:
		_opening()
		return
	if m==g.Mode.GALLERY:_gallery()
	elif m==g.Mode.PIER:_pier()
	elif m in [g.Mode.READY,g.Mode.BATTLE]:_play()
	else:
		if m in [g.Mode.GUIDE,g.Mode.DRILLS,g.Mode.LEAVE] and g.list_return==g.Mode.GALLERY:
			_gallery()
		targets.clear()
		_shade()
		if m==g.Mode.GUIDE:_guide()
		else:_overlay()

func pad_text(button_name,key):
	return button_name if g.pad.using_pad else key

func sigil(p,r,n,c):
	var light=Color(c,.6)
	match n:
		0:
			# Paired fins curl around the central scale.
			for side in [-1.,1.]:
				var a=Vector2(r*side,r)
				stroke([p+Vector2(.02,.23)*a,p+Vector2(.43,.0)*a,p+Vector2(.84,-.64)*a,p+Vector2(.17,-.34)*a,p],c,2.3)
				stroke([p+Vector2(.15,.4)*a,p+Vector2(.52,.21)*a,p+Vector2(.4,.54)*a],light,2.1)
			jewel(p+Vector2.UP*r*.49,r*.29,c)
			jewel(p+Vector2.DOWN*r*.58,r*.22,c)
		1:
			for i in 2:
				draw_arc(p+Vector2(r*.024,r*(-.65 if i else -.264)),r*(.78 if i else .86),.44 if i==0 else .09,PI-(.44 if i==0 else .09),28,c,2.,true)
			star(p+Vector2.UP*r*.404,r*.37,c)
			star(p+Vector2.DOWN*r*.84,r*.17,light)
		2:
			for s in [-1.,1.]:
				var a=Vector2(s*r,r)
				stroke([p+Vector2(.05,.52)*a,p+Vector2(.36,.11)*a,p+Vector2(.47,-.66)*a,p+Vector2(.2,-.41)*a],c,2.)
				stroke([p+Vector2(.27,.45)*a,p+Vector2(.63,.14)*a,p+Vector2(.79,-.28)*a],light,2.)
			star(p+Vector2.UP*r*.22,r*.36,c)
			jewel(p+Vector2.DOWN*r*.73,r*.15,c)

func _monster_sigil(p:Vector2,r:float,id:int,c:Color):
	for side in [-1.,1.]:
		var a=Vector2(side*r,r)
		match id:
			0:
				stroke([p+a*Vector2(0.,-.48),p+a*Vector2(.85,-.04),p+a*Vector2(.61,.57),p+a*Vector2(0.,.82)],c,2.2)
				stroke([p+a*Vector2(.62,-.1),p+a*Vector2(.44,.3),p+a*Vector2(.18,.02),p+Vector2.DOWN*r*.39],c,1.75)
				stroke([p+a*Vector2(.34,-.39),p+a*Vector2(.56,-.87),p+a*Vector2(.03,-.55)],c,1.8)
			1:
				stroke([p+a*Vector2(.19,-.26),p+a*Vector2(1.04,-.67),p+a*Vector2(.7,.1),p+a*Vector2(.28,.28)],c,2.1)
				stroke([p+a*Vector2(.79,-.18),p+a*Vector2(.47,.56)],Color(c,.72),1.66)
			2:
				stroke([p+a*Vector2(.43,.13),p+a*Vector2(1.,-.14),p+a*Vector2(.96,-.77),p+a*Vector2(.67,-.39),p+a*Vector2(.47,-.68),p+a*Vector2(.4,-.13)],c,1.9)
				for k in 2:
					stroke([p+a*Vector2(.32,.22+.21*k),p+a*Vector2(.7-.15*k,.33+.22*k),p+a*Vector2(.85-.15*k,.6+.23*k)],c,1.76)
	if id==1:
		stroke([p+Vector2(.19,-.79)*r,p+Vector2(-.16,.03)*r,p+Vector2(.12,.03)*r,p+Vector2(-.11,.83)*r],c,2.32)
	elif id==2:jewel(p+Vector2.DOWN*.21*r,.46*r,c)

func _selector(x,y,foes):
	var names=R.NAMES if foes else R.MOUNTS
	var colors=R.ACCENTS if foes else R.COLORS
	var index=g.opponent if foes else g.chosen
	txt("SEA MONSTER" if foes else "MOUNT",x,y,14,MUTED,bold)
	var control="↑   ↓" if foes else "←   →"
	if not g.pad.using_pad:control=("W  S    /    " if foes else "A  D    /    ")+control
	txt(control,x+409,y,15,CREAM,bold,2)
	for i in names.size():
		var chosen=i==index
		var color=colors[i]
		var r=Rect2(x+i*140,y+12,131,65)
		targets[("foe" if foes else "")+str(i)]=r
		var hot=r.has_point(mouse) and not g.pad.using_pad
		panel(r,Color(color,.153) if chosen else Color("253e57") if hot else Color("172c43ed"),color if chosen else Color("3a5269"),11,2 if chosen else 1)
		var p=r.get_center()-Vector2(0.,11.)
		var paint=color if chosen or hot else MUTED
		if foes:_monster_sigil(p,14.,i,paint)
		else:sigil(p,15.,i,paint)
		center(names[i],r.get_center().x,r.end.y-11.,15,color if chosen else CREAM,bold)
		if chosen:jewel(r.get_center()+Vector2.DOWN*32.,5.,color)

func _gallery():
	var j=g.chosen
	var m=g.opponent
	var x=54.+maxf(.0,(w-1280.)*.128)
	var y=(h-720.)*.47
	var foe=g.preview_enemy
	draw_texture_rect(cover,Rect2(0,0,1280.+2.95*(x-54.),h),false)
	var p=Vector2(x+14,y+45)
	draw_arc(p,16.,-.82,4.19,32,GOLD,1.55,true)
	star(p+Vector2(1.,1.),10.,GOLD)
	star(p+Vector2(12.,-12.),4.5,LIGHT)
	txt("S T A R F A L L",x+44,y+52,19,GOLD,title)
	var origin=x+213
	draw_line(Vector2(origin,y+37),Vector2(origin,y+55),Color("607381"),1.5)
	txt("WHISTLE PIER    /    SEA TRIALS",origin+16,y+52,14,MUTED,bold)
	_selector(x,y+94,false)
	_selector(x,y+207,true)
	draw_line(Vector2(x,y+310),Vector2(x+411,y+310),Color("394f63"),1.)
	var color=R.ACCENTS[m] if foe else accent
	var subtitle=R.SITES[m]+"    /    "+str(int(R.LIFE[m]))+" HP" if foe else R.CLASS[j]+"    /    "+R.SIGNATURE[j]
	star(Vector2(x+8,y+334),8.,color)
	txt(subtitle.to_upper(),x+26,y+340,14,color,bold)
	txt(R.NAMES[m] if foe else R.MOUNTS[j],x-2,y+397,49,CREAM,title)
	var tips=R.GAUNTLET_TIP[m] if foe else [
		["Jump twice. Hold jump to float down.","Land Sunburst close to send out a wave."],
		["Dive deep. Hold jump to float down.","Moonveil slips through blows and hits back."],
		["Hold jump to fly. Release to cruise.","Aim your water jet from the air."]][j]
	txt(tips[0],x,y+431,18,CREAM)
	txt(tips[1],x,y+458,18,MUTED)
	_action(x,y+488,222,"hunt",pad_text("X","Ctrl"),"Hunt "+R.NAMES[m],true)
	_action(x+234,y+488,177,"safe",pad_text("Y","F"),"Practice")
	_action(x,y+547,222,"swim",pad_text("A","Enter"),"Free swim")
	_action(x+234,y+547,177,"pier",pad_text("LB","Q"),"Whistle Pier")
	var pair=R.match_id(m,j)
	if g.wins.has(pair):txt("Best   "+R.MOUNTS[j]+"   /   "+R.NAMES[m]+"     "+duration(g.wins[pair]),x,y+625,15,GOLD,bold)
	else:txt("At sea    "+pad_text("LB + →","[   ]")+"    Change weapon design",x,y+625,15,WATER,bold)
	var a=hint(x,y+669,pad_text("View","H"),"Controls",CREAM)
	targets["help"]=Rect2(x,y+642,a,44)
	var b=hint(x+a+16,y+669,pad_text("RB","T"),"Attack drills",CREAM)
	targets["drills"]=Rect2(x+16+a,y+642,b,44)
	_back(x+a+b+33,y+669,"Back")
	var label="←  →   Mount       ↑  ↓   Monster       "+pad_text("Right stick","Drag")+"   Rotate"
	var ww=bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+46
	panel(Rect2(w-35-ww,h-67,ww,37),Color("0a192ed7"),Color("62869c73"),19)
	center(label,w-35-ww*.5,h-43,14,CREAM,bold)

func _overlay():
	var m=g.mode
	var pause=m==g.Mode.PAUSED
	var result=m in [g.Mode.WIN,g.Mode.LOSS]
	var drills=m==g.Mode.DRILLS
	var heading="Tide break" if pause else "Leave the bay?"
	var note=R.MOUNTS[g.chosen]
	if result:
		heading=R.NAMES[g.opponent]+" defeated" if m==g.Mode.WIN else "Swept ashore"
		if m!=g.Mode.WIN:note+="   ·   "+R.NAMES[g.opponent]
		note+="   ·   "+duration(g.elapsed)+"   ·   "+str(g.hero.landed_hits)+" shots hit"
		if g.practice:note+="   ·   Practice"
	elif pause:
		heading="Paused"
		note+="   ·   "+("Free swim" if g.training else R.NAMES[g.opponent]+("   ·   Drill" if g.drill>=0 else ("   ·   Practice" if g.practice else "")))
	elif drills:
		heading="Attack drills"
		note=R.NAMES[g.opponent]+"   ·   Health resets after each round."
	else:note="Best times last until you leave the bay."
	var rows=g.rows()
	var height=44.*rows.size()+129.
	var y=(h-height)*.5
	var x=mid-248
	panel(Rect2(x,y,496,height),Color("0c192eff"),Color("546a7e"),20)
	center(heading,mid,y+48,30,CREAM,title)
	center(note,mid,y+78,16,MUTED)
	for j in rows.size():_choice(x+32.,y+99.+j*44.,432,rows[j],j)

func _guide():
	var x=mid-470.
	var y=.5*(h-636.)
	panel(Rect2(x,y,940,636),Color("0d1c31"),Color("546a7e"),24)
	txt("Riding the tides",x+40.,y+62,35,CREAM,title)
	_back(x+797.,y+58,"Return")
	draw_line(Vector2(x+40.,y+88),Vector2(x+896.,y+88),Color("3c5167"))
	var moves=[
		["Left stick","W A S D","Swim and steer"],["Right stick","Mouse","Turn the camera"],
		["A","Space","Jump twice   /   Hold to float or fly"],
		["B","Shift","Hold to dive   /   Tap to land"],
		["RB","E","Boost underwater, surface to leap"],
		["X","Ctrl","Use your mount’s skill"],
		["Y","F","Change mount   /   Drink tonic in a hunt"],
		["LT","Right click","Circle a foe with the stick at rest"],
		["RB + stick","E + move","Boost on the surface"],
		["RT","Left click","Hold to aim   ·   Release to shoot"],
		["↑   /   →","2   /   3","Bow   /   Staff"],
		["↓","Tab","Swap weapons"],
		["Tap LB","Q","Toggle automatic circling"],
		["R stick press","R","Recenter view"],
		["L stick press","V","Change camera distance"],
		["Start","Esc","Pause   /   Settings"]]
	for j in moves.size():
		var px=x+40+(447 if j>=8 else 0)
		var py=y+124+(j%8)*38
		var bind=moves[j][0 if g.pad.using_pad else 1]
		button(px,py,bind,WATER)
		txt(moves[j][2],px+111.,py,16,CREAM)
	draw_line(Vector2(x+40.,y+428),Vector2(x+896.,y+428),Color("3c5167"))
	txt("Weapons",x+40.,y+467,22,WATER,title)
	txt("LB + D-pad   →   /   ↓",x+40,y+499,17,WATER,bold)
	txt("]   or   [",x+321,y+499,17,CREAM,bold)
	txt("Change weapon design",x+505,y+499,17,CREAM)
	txt("Hold LB",x+40,y+529,17,WATER,bold)
	txt("Hold backslash",x+321,y+529,17,CREAM,bold)
	txt("Read the equipped weapon’s moves",x+505,y+529,17,CREAM)
	txt("LB + A   /   X   /   Y",x+40,y+559,17,WATER,bold)
	txt("8   /   9   /   0",x+321,y+559,17,CREAM,bold)
	txt("Use a special on a new design",x+505,y+559,17,CREAM)
	txt(pad_text("In Free Swim, hold RB and tap ↓ Ripplefin, → Moonray or ↑ Azure Drake.  ← Honey at the pier.","In Free Swim, hold E and tap 1 Ripplefin, 2 Moonray or 3 Azure Drake.  4 Honey at the pier."),x+40,y+604,16,WATER)

func _marker(point:Vector3,c:Color,visible_target:bool,arrow_only=false):
	var behind=g.cam.is_position_behind(point)
	var v=g.cam.unproject_position(point)
	if behind:
		var toward=R.flat(point-g.hero.position)
		v=Vector2(mid,h*.5)+Vector2(toward.dot(g.cam.global_basis.x),toward.dot(R.direction(g.camera_yaw))).normalized()*max(w,h)*1.2
	var p=v.clamp(Vector2(36.,83.),Vector2(w-36.,h-132.))
	if behind or v.distance_to(p)>19.:
		var d=(v-p).normalized()
		var s=d.orthogonal()
		draw_circle(p,18.,GLASS)
		draw_colored_polygon([p+d*11,p-d*6+s*8,p-d*3,p-d*6-s*8],c)
	elif not arrow_only and visible_target:
		var z=14.+.8*cos(g.time*4.)
		var shape=[p+Vector2(-z,-4.),p+Vector2(.0,6.),p+Vector2(z,-4.)]
		stroke(shape,DEEP,6.)
		stroke(shape,c,3.)
		star(p-Vector2(0.,6.),6.5,c)

func _play():
	var hero=g.hero
	var m=hero.motion
	var j=g.chosen
	var enemy=g.boss
	var course=g.route
	var action=g.mode==g.Mode.BATTLE
	if g.flash>.04:
		draw_rect(Rect2(0,0,w,h),Color(CORAL,.13*g.flash/.29))
	if g.training and g.route_on:
		var c=course.COLORS[course.kind]
		_marker(course.target+Vector3.UP*1.62,c,true,true)
		panel(Rect2(24,22,265,80),Color("091a30e4"),Color("88c9df4f"),16)
		# The eight beads mirror the course, with the current gate enlarged.
		for i in course.POINTS.size():
			jewel(Vector2(46.+i*14.,44),6.8 if course.index==i else 4.2,c if course.index==i else WATER if i<course.index else Color("5a6377"))
		txt("GATE   "+str(course.index+1)+" / "+str(course.POINTS.size()),267,49,13,MUTED,bold,2)
		txt(course.NAMES[course.kind],41,82,22,CREAM,title)
		var dist=R.flat(hero.position-course.target).length()
		txt(str(ceili(dist))+" m",270,82,16,c,bold,2)
		if course.laps:ink("Best lap   %.1f s"%course.record,32.,130.,17,CREAM,bold)
	elif not g.training:
		var occupied=g.has_target()
		var line="Staggered" if enemy.stunned else "Submerged" if enemy.immune else ""
		if enemy.coaching:line=enemy.caption if action else "The hunt begins"
		var col=GOLD if enemy.stunned else CORAL
		panel(Rect2(24,22,307,88),Color("091a30ed"),Color("93cfe549"),16)
		txt(R.NAMES[enemy.id],41,56,24,CREAM,title)
		txt(line,313,55,15,col if not enemy.immune else WATER,bold,2)
		_bar(41,69,273,8,enemy.hp/enemy.max_hp,col)
		txt("DRILL" if g.drill>=0 else "PRACTICE" if g.practice else "HUNT",41,98,13,MUTED,bold)
		txt(str(ceili(enemy.hp))+" / "+str(int(enemy.max_hp)),313,98,13,CREAM,bold,2)
		if enemy.coaching and action:
			var t=enemy.tip
			var extent=bold.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+30.
			panel(Rect2(24.,116.,extent,35.),Color("08162cdf"),Color.TRANSPARENT,9)
			txt(t,39,139,16,CREAM,bold)
		if action:
			_marker(enemy.attack_target()+Vector3.UP*1.44,WATER if occupied else MUTED,occupied)
		elif g.countdown>0.:
			_plaque("Get ready",h*.30,24,CREAM)
	if g.toast_time>0. and action:_plaque(g.toast,h-66.,17,GOLD)
	elif g.help and action:
		if m.flying and not m.folding:
			if not g.training and m.stamina<21.:_plaque("Low stamina   ·   Land soon",h-66.,16,CORAL)
			else:_plaque("Flying   ·   %.1f m"%m.air,h-66.,16,accent)
		elif m.state==m.State.DIVE:
			if m.breach_ready:
				var launch="Launch!" if m.age>=m.ascent_at or not g.pad.pressed("step") else "Release "+pad_text("B","Shift")+" to launch"
				_plaque(launch,h-66.,16,GOLD)
			elif m.depth>.86 and m.stamina>=m.SCOOP_COST and m.age<m.ascent_at:
				_plaque("Hold "+pad_text("RB","E")+" for a high leap",h-66.,16,WATER)
		elif m.gliding:
			if not g.training:_plaque("Floating   ·   %.1f m"%m.air,h-66.,16,accent)
		elif m.pilot_landing and not m.flight_dive and m.air>1.:_plaque("Hold "+pad_text("A","Space")+" to float",h-66.,16,accent)
		elif hero.sun_armed:_plaque("Sunburst",h-66.,16,GOLD)
		elif m.can_double and m.age>.095:_plaque(pad_text("A","Space")+"   Double jump",h-66.,16,accent)
		elif j!=2 and m.double and m.air>1. and not g.pad.pressed("jump") and m.tuck==.0:_plaque("Hold "+pad_text("A","Space")+" to float",h-66.,16,accent)
		elif m.tidal:_plaque("High leap",h-66.,16,WATER)
	if g.popups.size()>0:
		for item in g.popups:
			if g.cam.is_position_behind(item.p):continue
			var p=g.cam.unproject_position(item.p+Vector3.UP*(.65+1.73*item.age))
			var alpha=1.-smoothstep(.43,.79,item.age)
			center(item.text,p.x+1,p.y+2,23,Color(INK,alpha),bold)
			center(item.text,p.x,p.y,23,Color(item.color,alpha),bold)
	# Low corners keep the waterline and both actors clear.
	var y=h-24.
	var l=24.
	panel(Rect2(l,y-85.,296,85),Color("091a30ec"),Color("93cfe549"),15)
	sigil(Vector2(l+35.,y-44.),25.,j,accent)
	txt(R.MOUNTS[j],l+69.,y-52.,21,CREAM,title)
	if g.training:
		txt("%d m/s"%roundi(hero.velocity.length()),l+276,y-53.,15,accent,bold,2)
	else:txt(str(ceili(hero.hp))+" HP",l+276,y-53.,15,CREAM,bold,2)
	if not g.training:
		_bar(l+69,y-40,207.,8,hero.hp/hero.HEALTH,Color("fa9184"))
		_bar(l+69,y-23,207.,6,m.stamina*.01,WATER)
	else:
		_bar(l+69,y-40,207.,7,m.stamina*.01,WATER)
		var status_line="Stamina"
		if m.air>.15:status_line=("Double leap" if m.double else "Airborne")+"   ·   %.1f m"%m.air
		if m.flying:status_line="Landing" if m.folding else "Flight"
		if m.gliding:status_line="Floating   ·   %.1f m"%m.air
		if m.state==m.State.DIVE:status_line="Surfacing" if m.age>=m.ascent_at else "Ready to breach" if m.breach_ready else "Diving"
		txt(status_line,l+69,y-13,13,MUTED,bold)
	if g.help:
		panel(Rect2(l,y-126,284,35),Color("081628a1"),Color.TRANSPARENT,10)
		var hot=hint(l+11,y-103,pad_text("Y","F"),"Next mount" if g.training else "Tonic  ×"+str(hero.tonic),CREAM)
		hint(l+24+hot,y-103,pad_text("View","H"),"Controls",CREAM)
	var status="%.1f s"%hero.special_delay if hero.special_delay>.0 else "Ready" if hero.skill_ready() else "Diving" if m.state==m.State.DIVE else "Rising" if hero.rising_leap else "Tired"
	if hero.fighter.variant>0:
		var row_y=y-149 if g.help else y-108
		panel(Rect2(l,row_y-23,296,38),Color("091a30ec"),Color("93cfe549"),10)
		button(l+11,row_y+2,pad_text("X","Ctrl"),accent)
		txt(R.SIGNATURE[j],l+69.,row_y+2,17,accent if hero.skill_ready() else MUTED,bold)
		txt(status,l+276.,row_y+2,14,accent,bold,2)
	else:
		var right=w-24.-285.
		panel(Rect2(right,y-85.,285.,85),Color("091a30ec"),Color("93cfe549"),15)
		button(right+16,y-55,pad_text("RT","J"))
		var is_arrow=hero.fighter.gear==hero.BOW
		txt("Bow" if is_arrow else "Staff",right+65.,y-55.,17,CREAM,bold)
		txt("↓   Swap" if g.pad.using_pad else "Tab   Swap",right+268.,y-55.,14,MUTED,bold,2)
		button(right+16,y-21,pad_text("X","Ctrl"),accent)
		txt(R.SIGNATURE[j],right+65.,y-21.,17,accent if hero.skill_ready() else MUTED,bold)
		txt(status,right+268.,y-21.,14,accent,bold,2)
		if g.help:
			panel(Rect2(right-6,y-126,297,35),Color("081628a1"),Color.TRANSPARENT,10)
			var pos=right+2.
			var action_a="Climb" if m.flying else ("Fly" if j==2 else "Leap")
			var action_b="Land" if m.flying and not m.folding else "Dive"
			if m.state==m.State.DIVE:action_a="Rise"
			elif m.can_double:action_a="Jump"
			elif (j!=2 and m.double) or m.pilot_landing:action_a="Float"
			for row in [[pad_text("A","Space"),action_a],[pad_text("B","Shift"),action_b],[pad_text("RB","E"),"Boost"]]:
				pos+=hint(pos,y-103,row[0],row[1],CREAM)+4
	if g.training:_whistle_bar()
	if m.orbit:_plaque("Circling",60.,15,WATER)
	if g.training and R.flat(hero.position).length()>R.TRAIN_RADIUS-1.12:_plaque("Turn back into the bay",h*.26,16,CREAM)

func _plaque(message,y,sz,col):
	var total=bold.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x+44.
	panel(Rect2(mid-total*.5,y-13.-sz*.5,total,sz+24.),Color("0a182ee7"),Color("93cfe528"),17)
	center(message,mid,y+.31*sz,sz,col,bold)

func _pier():
	var wh=g.wh
	var on_pad=g.pad.using_pad
	var n=wh.walker
	var hue=wh.weaves[maxi(0,n)].INKS[n] if n>=0 else GOLD
	var key=g.hero.fighter.gear
	var x=26.
	var top=24.
	var riding=wh.aboard or wh.hop>0.
	var no_mount=n<0
	var seated=wh.aboard
	var zoomed=wh.inspect and not riding
	var title_text="Whistle Pier"
	var lead="Call a companion"
	if n>=0:
		title_text=wh.MATES[n]
		lead="Orchard Stables" if n==3 else R.CLASS[n]
	if zoomed:
		title_text=g.arms.Book.title(key,g.hero.fighter.variant) if g.hero.fighter.variant else wh.ARMS[key]
		lead="From the Item Box"
	panel(Rect2(x,top,272.,82.),Color("0c1c31ef"),Color("73c9c268"),17)
	if n in [0,1,2] and not zoomed:sigil(Vector2(x+41,top+41),26,n,hue)
	else:
		draw_arc(Vector2(x+41.,top+41.),22.,-.5,5.1,38,hue,1.8,true)
		star(Vector2(x+41,top+41),16,hue)
		star(Vector2(x+59,top+26),6,CREAM)
	txt(title_text,x+80.,top+37.,25,CREAM,title)
	txt(lead,x+80.,top+62.,15,hue,bold)
	var wide=143. if riding else 311.
	panel(Rect2(w-26-wide,top,wide,43.),Color("0b192eee"),Color("8aaad449"),12)
	if not riding:
		targets["close"]=Rect2(w-26-wide,top,158.,43.)
		hint(w-11-wide,top+28,pad_text("LS","V"),"Wide view" if zoomed else "Inspect gear",WATER)
	targets.back=Rect2(w-151.,top,125.,43.)
	hint(w-135,top+28,pad_text("B","Esc"),"Dismount" if seated else "Back",CREAM)
	var y=h-23.
	if not riding:
		var start=24.
		panel(Rect2(start,y-107.,503,107.),Color("091a30f5"),Color("8acac365"),16)
		var bind=pad_text("RB","E")
		txt("Hold",start+19.,y-72.,16,GOLD,bold)
		var length=button(start+64.,y-72.,bind,GOLD,true)
		txt("+  "+("D-pad" if on_pad else "1–4")+"   ·   "+("Whistle" if n<0 else "Call again to send back"),start+74.+length,y-72.,16,GOLD,bold)
		var sx=start+12.
		for i in 4:
			var id=[3,2,1,0][i] if on_pad else i
			var shade=wh.weaves[id].INKS[id]
			var dx=[115.,121.,143.,98.][id]
			var cell=Rect2(sx,y-56.,dx,43)
			targets["call"+str(id)]=cell
			var marked=id==n or (cell.has_point(mouse) and not on_pad)
			if marked:panel(cell,Color("2b4057"),shade,9)
			hint(sx+7.,y-28.,pad_text(["↓","→","↑","←"][id],str(id+1)),"Drake" if id==2 else wh.MATES[id],shade if marked else CREAM)
			sx+=dx
		var px=w-24.-365.
		panel(Rect2(px,y-107.,365.,107.),Color("091a30f5"),Color("8acac365"),16)
		txt("Item Box",px+20,y-72,19,WATER,title)
		txt("Tap to draw again",px+345,y-72,14,MUTED,reg,2)
		for i in 3:
			var dx=px+11.+i*115.
			var cell=Rect2(dx,y-56.,112.,43.)
			targets["item"+str(i)]=cell
			if key==i or (cell.has_point(mouse) and not on_pad):panel(cell,Color("254859"),WATER,9)
			hint(dx+10.,y-28.,pad_text(["←","↑","→"][i],str(i+1)),["Sword","Bow","Staff"][i],WATER if key==i else CREAM)
	var ht=y-79. if not riding else y-60.
	var cx=mid+69. if not riding else mid
	if wh.notice>0.:
		panel(Rect2(cx-158.,ht,316.,48.),Color("0b1931ef"),Color("a87e45"),12)
		center(wh.hint,cx,ht+30.,16,GOLD,bold)
	elif wh.hop<=.0:
		if no_mount:
			_action(cx-123.,ht,246.,"ride",pad_text("A","Space"),"Call "+R.MOUNTS[g.chosen],true)
		elif wh.phase>=.999:
			if n==3:_action(cx-111.,ht,222.,"ride",pad_text("A","Space"),"Dismount" if seated else "Ride Honey",true)
			else:
				_action(cx-134.,y-107.,268.,"ride",pad_text("A","Space"),"Free swim",true)
				_action(cx-134.,y-48.,268.,"go",pad_text("X","Ctrl"),"Hunt "+R.NAMES[g.opponent])
	if wh.hop>.702 and wh.riding and n!=3:
		draw_rect(Rect2(0.,0.,w,h),Color(DEEP,smoothstep(.702,.918,wh.hop)))

func _whistle_bar():
	var wh=g.wh
	if wh.incoming>=0:
		_plaque("Calling "+R.MOUNTS[wh.incoming],h-64,16,R.COLORS[wh.incoming])
	elif wh.panel_time>0.:
		var p=mid-260.
		panel(Rect2(p,h-95,520,60),Color("091a30f4"),Color("8acac365"),16)
		var sx=p+14.
		for j in 3:
			sx+=hint(sx,h-59.,pad_text("RB + "+["↓","→","↑"][j],"E + "+str(j+1)),R.MOUNTS[j],R.COLORS[j])+14.
	elif g.help and g.hero.motion.state==g.hero.motion.State.SWIM and g.elapsed<10. and g.toast_time<.01:
		_plaque(pad_text("RB + D-pad","E + 1 – 3")+"   ·   Whistle",h-55,15,WATER)
