extends "res://room_3d/public_craft.gd"
## No roof or beam across a lane. The shelter looks onto it from one
## shoulder. Keep the middle of the gallery open to see the archer.
const Plan := preload("res://room_3d/watch_plan.gd")
const Style := Plan.Style
const STONE := Color("897486")
# Keep the same player clearance at every shelter. Above it, roofs and
# masonry follow the route. The civic dome and the steeper alpine watch
# rise above the same open shooting gallery.
const SURFACE := [
	STONE, STONE, Color("f7cd95"), Color("a97847"), Color("654457"),
	Color("716d83"), Color("f1c493"), Color("a86d43"), Color("aa5441")
]
const RISE := [2.63,1.93,1.93,2.367,1.05,3.68,2.25,1.326,2.048]
const SNOW := Color("fcf3f8")
const LEAF := Color("41834d")
const STACK := Color("473243")
const CAP := Color("c7a181")
const JOINT := Color("5b485b")
const BEAM := Color("884027")
const CHALK := Color("fff1cc")
const TILE := Color("3d384d")
const PAINT := [
	[Color("394792"),Color("9f2952"),Color("9164b0")],
	[Color("107565"),Color("b54326"),Color("c75738")],
	[Color("154197"),Color("146472"),Color("1c779c")],
	[Color("24614a"),Color("994747"),Color("256049")],
	[Color("953141"),Color("b66b30"),Color("5b3945")],
	[Color("5d4c7e"),Color("2378a3"),Color("373450")],
	[Color("a72c70"),Color("773587"),Color("73478b")],
	[Color("126697"),Color("a93746"),Color("ce483c")],
	[Color("a23824"),Color("357358"),Color("b6412c")]
]
const EAVE := 3.12
const RAIL := 2.62
const SIDE := Plan.FOOT.x*.5
const MID := 3.37
const DROP := 2.16
const DECK := Plan.PLATFORM

# The road can be travelled in both directions. A small LRU holds
# just the carved geometry of a few recent styles, never a scenery
# cell, sentry, light, halo or sign. Each new cell still owns those.
const RECENT_STYLES := 3
const TIP := .928
var patterns := {}
var _recent:Array[int] = []

# Make the first pattern in short passes. The cell owns the hidden work.
# Only the final baked mesh can enter the cache or appear on the road.
const PATTERN := "Watch pattern"

class Pattern extends Node3D:
	var layers := {}

enum Section { KEEP, GALLERY, SHELTER }
var _layers := {
	Section.KEEP: [_masonry,_corners,_windows.bind(0),_windows.bind(2)],
	Section.GALLERY: [_deck,_rails,_cap],
	Section.SHELTER: [_shade,_store]
}

func _lay(root:Node3D,step:int,post:Plan.Post,section:Section) -> bool:
	var layers:Array = _layers[section]
	if step>=layers.size() or patterns.get(post.style,{}).has(section):
		return false
	var part := root.get_node_or_null(PATTERN) as Pattern
	if not part:
		root.transform = post.rise
		part = Pattern.new()
		part.name = PATTERN
		part.hide()
		root.add_child(part)
	layers[step].call(part,post)
	k.add_town_layer(part,part.layers)
	return true

func lay_base(root:Node3D,step:int,post:Plan.Post) -> bool:
	return _lay(root,step,post,Section.KEEP)

func lay_gallery(root:Node3D,step:int,post:Plan.Post) -> bool:
	return _lay(root,step,post,Section.GALLERY)

func lay_shelter(root:Node3D,step:int,post:Plan.Post) -> bool:
	return _lay(root,step,post,Section.SHELTER)

func _piece(root:Node3D,post:Plan.Post,section:Section) -> void:
	root.transform = post.rise
	var style := post.style
	_recent.erase(style)
	_recent.append(style)
	if _recent.size()>RECENT_STYLES:
		patterns.erase(_recent.pop_front())
	if not patterns.has(style):
		patterns[style] = {}
	var models:Dictionary = patterns[style]
	var part := root.get_node_or_null(PATTERN) as Pattern
	if not models.has(section):
		# A direct build outside the stream follows the same recipe.
		if not part:
			for step in _layers[section].size():
				_lay(root,step,post,section)
			part = root.get_node(PATTERN)
		models[section] = k.finish_town(part.layers)
	if part:
		part.free()
	k._piece(root,Vector3.ZERO,models[section],null)

# At full manual zoom the lens can pass through the gallery across
# from a fruit tree. The archer uses the same bounds as that gallery.
# Keep the sentry and any unobstructed parts of the tower in place.
const MASONRY := AABB(Vector3(-2.45,-DROP,-2.45),Vector3(4.9,DECK+DROP,4.9))
const LOFT := AABB(Vector3(-EAVE,DECK-.55,-EAVE),Vector3(2.*EAVE,6.,2.*EAVE))
const SHELTER := AABB(Vector3(-2.92,2.65,2.),Vector3(5.84,1.29,2.83))

func upper_view(model:Node3D,post:Plan.Post) -> void:
	town.valley.roadside.register_cover(model,post.rise*MASONRY,post.rise*LOFT)

func base(root:Node3D,post:Plan.Post) -> void:
	_piece(root,post,Section.KEEP)
	town.valley.roadside.register_cover(root,post.rise*MASONRY)

func _masonry(root:Node3D,post:Plan.Post) -> void:
	var stone:Color = SURFACE[post.style]
	k.box(root,Vector3.UP*(MID-DROP)*.5,Vector3(SIDE*2.,MID+DROP,SIDE*2.),stone,.15)
	k.box(root,Vector3.UP*(MID+DECK)*.5,Vector3(4.46,DECK-MID,4.46),CHALK,.075)
	for h:float in [.343,MID,DECK-.429]:
		k.box(root,Vector3.UP*h,Vector3(4.8,.237,4.8),BEAM if h>1. else JOINT,.063)
		k.box(root,Vector3.UP*(h+.157),Vector3(4.89,.094,4.89),GOLD if h>1. else CAP)

func _corners(root:Node3D,post:Plan.Post) -> void:
	var stone:Color = SURFACE[post.style]
	for side:float in [-1.,1.]:
		for half:float in [-1.,1.]:
			var p := Vector3(side*2.091,0,half*2.091)
			k.box(root,p+Vector3.UP*4.61,Vector3(.447,2.66,.447),PINE,.035)
			for i in 5:
				k.box(root,p+Vector3.UP*(.333+.667*i),Vector3(.552,.609,.552),CAP if i%2 else stone,.048)

# Two adjoining faces per pass, preserving the original winding.
func _windows(root:Node3D,post:Plan.Post,start:int) -> void:
	var colour:Color = PAINT[post.style][0]
	for n in range(start,start+2):
		var wall := k.group(root,"Arrow slit")
		wall.rotation.y = n*PI*.5
		# The water-side watch repeats the light's blue and ivory bands.
		if post.style==Style.HARBOUR:
			k.box(wall,Vector3(0,1.71,SIDE),Vector3(3.77,1.03,.058),colour)
		if n and post.style>=Style.GROVE:
			_detail(wall,post.style,colour)
		if n:
			k.box(wall,Vector3(0,1.91,SIDE),Vector3(.384,1.46,.114),PINE,.05)
			k.box(wall,Vector3(0,1.91,SIDE+.061),Vector3(.117,1.22,.035),k.lantern(FLAME,.76,true))
		for edge:float in [-1.,1.]:
			k.rod(wall,Vector3(edge*1.965,5.72,2.23),Vector3(edge*.571,3.455,2.23),.137,BEAM,6)
		k.box(wall,Vector3(0,4.65,2.247),Vector3(.937,1.722,.122),PINE,.08)
		k.box(wall,Vector3(0,4.65,2.329),Vector3(.733,1.472,.058),k.lantern(FLAME,.81,true),.048)
		k.box(wall,Vector3(0,4.65,2.378),Vector3(.098,1.496,.087),PINE)
		k.box(wall,Vector3(0,4.78,2.38),Vector3(.769,.115,.081),PINE)
		if n%2==1:
			_pennant(wall,Vector3(1.148,5.577,2.59),colour)

func _pennant(root:Node3D,p:Vector3,colour:Color) -> void:
	k.rod(root,p-Vector3.RIGHT*.641,p+Vector3.RIGHT*.641,.062,BRONZE,7)
	k.box(root,p-Vector3.UP*1.325,Vector3(1.,2.62,.063),colour)
	for s:float in [-1.,1.]:
		k.box(root,p+Vector3(s*.433,-1.32,.039),Vector3(.052,2.61,.017),GOLD)
		k.box(root,p+Vector3(s*.245,-2.61,.024),Vector3(.589,.512,.088),colour).rotation.z = PI*.25
	k.star(root,p+Vector3(0,-.75,.063),.38,GOLD)
	k.rod(root,p+Vector3(0,-1.25,.053),p+Vector3(0,-2.27,.053),.027,BUTTER,5)

func gallery(root:Node3D,post:Plan.Post) -> void:
	_piece(root,post,Section.GALLERY)
	upper_view(root,post)
	var rise:float = RISE[post.style]
	town._halo(root,Vector3.UP*(Plan.ROOF+rise+TIP),4.27,FLAME)

func _deck(root:Node3D,_post:Plan.Post) -> void:
	k.box(root,Vector3.UP*(DECK-.165),Vector3(5.84,.33,5.84),PINE,.094)
	k.box(root,Vector3.UP*(DECK-.132),Vector3(5.9,.12,5.9),GOLD)
	for s:float in [-1.,1.]:
		for e:float in [-1.,1.]:
			var p := Vector3(s*RAIL,0,e*RAIL)
			k.box(root,p+Vector3.UP*(DECK+1.62),Vector3(.31,3.53,.31),BEAM,.043)
			k.box(root,p+Vector3.UP*(DECK+2.976),Vector3(.544,.278,.544),GOLD,.044)
			lantern(root,p+Vector3.UP*(DECK+2.315)+Vector3(.25*s,0,.25*e),1.08)

func _rails(root:Node3D,post:Plan.Post) -> void:
	var tint:Color = PAINT[post.style][0]
	for i in 4:
		var rail := k.group(root,"Gallery",Vector3.UP*DECK)
		rail.rotation.y = i*PI*.5
		for s:float in [-1.,1.]:
			var half := 2.62 if i else 1.64
			var x := s*(RAIL-half*.5)
			k.box(rail,Vector3(x,.464,RAIL),Vector3(half,.747,.124),tint)
			k.box(rail,Vector3(x,.891,RAIL),Vector3(half+.048,.157,.236),PINE,.043)
			k.box(rail,Vector3(x,.197,RAIL+.086),Vector3(half,.061,.052),GOLD)
			k.star(rail,Vector3(x,.498,RAIL+.106),.196,GOLD)
			k.rod(rail,Vector3(s*2.638,2.172,RAIL),Vector3(s*1.65,3.054,RAIL),.126,BEAM,6)
		if not i:
			k.box(rail,Vector3(0,.367,RAIL),Vector3(2.02,.144,.162),BRONZE)

func _cap(root:Node3D,post:Plan.Post) -> void:
	var r := k.group(root,"Beacon roof",Vector3.UP*Plan.ROOF)
	var paint:Color = PAINT[post.style][2]
	k.box(r,Vector3.ZERO,Vector3(6.38,.29,6.38),PINE,.053)
	k.box(r,Vector3.UP*.15,Vector3(6.41,.091,6.41),GOLD)
	var rise:float = RISE[post.style]
	var octagonal := post.style in [Style.HARBOUR,Style.CIVIC,Style.GROVE]
	var faces := 8 if octagonal else 4
	var size := 3.77 if octagonal else 4.785
	for i in 3:
		var broad := size-(size-.68)*i/3.
		var apex := size-(size-.68)*(i+1)/3.
		var y := .218+rise*i/3.
		var surface := SNOW if post.style==Style.PASS and i>0 else paint.lightened(i*.052)
		var skin := k.cyl(r,Vector3.UP*(y+rise/6.),broad,apex,rise/3.+.027,surface,faces)
		var rim := k.cyl(r,Vector3.UP*y,broad+.04,broad+.045,.073,TILE,faces)
		skin.rotation.y = PI/faces
		rim.rotation.y = PI/faces
	if octagonal:
		for i in 8:
			var v := Vector3.BACK.rotated(Vector3.UP,i*PI*.25+PI*.125)
			k.rod(r,v*.617+Vector3.UP*(rise+.2),v*3.8+Vector3.UP*.217,.071,TILE)
	else:
		for s:float in [-1.,1.]:
			for t:float in [-1.,1.]:
				k.rod(r,Vector3(.48*s,rise+.22,.48*t),Vector3(s*3.391,.22,t*3.391),.084,TILE)
	_regional(r,post.style,rise,paint)
	var tip := Vector3.UP*(rise+TIP)
	lantern(r,tip,2.11)
	k.cyl(r,tip+Vector3.UP*1.051,.051,.048,1.58,BRONZE,8)
	k.ball(r,tip+Vector3.UP*1.84,Vector3.ONE*.15,GOLD,8)
	for i in 4:
		var at := tip+Vector3(-.231-.419*i,1.48-i*.083,.062*sin(i*2.))
		k.box(r,at,Vector3(.446,.71-.085*i,.107),CORAL if i%2==0 else PAINT[post.style][0])
		k.box(r,at+Vector3.DOWN*(.316-.043*i),Vector3(.448,.052,.121),GOLD)
	k.star(r,tip+Vector3(-.455,1.44,.113),.241,GOLD)

func shelter(root:Node3D,post:Plan.Post) -> void:
	_piece(root,post,Section.SHELTER)
	town.valley.roadside.register_cover(root,post.rise*MASONRY,post.rise*SHELTER)
	for s:float in [-1.,1.]:
		town._halo(root,_sconce(s),2.81,FLAME)
	board(root,Vector3(0,3.159,4.723),post.title.to_upper(),4.35,.731,PAINT[post.style][0])
	k.batch_town(root)

func _sconce(side:float) -> Vector3:
	return Vector3(Plan.LIGHT.x*side,Plan.LIGHT.y,3.96)

func _shade(root:Node3D,post:Plan.Post) -> void:
	var paint:Color = PAINT[post.style][0]
	var shade := k.group(root,"Shelter",Plan.PORCH)
	shade.rotation.x = .18
	k.box(shade,Vector3.ZERO,Plan.SHADE,BEAM,.041)
	for j in range(-6,7):
		k.box(shade,Vector3(j*.453,.18,.005),Vector3(.447,.204,2.454),paint if j%2 else paint.lightened(.09),.032)
	k.box(shade,Vector3(0,.083,1.258),Vector3(5.95,.097,.091),GOLD)

func _store(root:Node3D,_post:Plan.Post) -> void:
	for s:float in [-1.,1.]:
		var p := Vector3(s*2.39,0,3.96)
		k.box(root,p+Vector3.UP,Vector3(.279,4.536,.279),PINE,.031)
		for y in [.37,2.76,3.13]:
			k.box(root,p+Vector3.UP*y,Vector3(.374,.138,.372),GOLD)
		k.rod(root,p+Vector3.UP*2.442,p+Vector3(-s*.678,3.166,0),.113,BEAM)
		k.rod(root,p+Vector3.UP*2.854,p+Vector3(-s*.664,2.854,0),.053,PINE)
		lantern(root,_sconce(s),1.16)
	# Supply cupboard is part of the solid wall. No false door handle.
	k.box(root,Vector3(0,1.451,SIDE+.035),Vector3(3.54,2.91,.084),BEAM)
	for j in range(-6,7):
		k.box(root,Vector3(.263*j,1.42,SIDE+.091),Vector3(.248,2.79,.083),PINE if j%4==0 else BRONZE)
	for h in [.193,1.104,2.58]:
		k.box(root,Vector3(0,h,SIDE+.146),Vector3(3.693,.12,.103),PINE)
	k.star(root,Vector3(0,1.79,SIDE+.17),.611,BUTTER)

func _detail(wall:Node3D,style:int,paint:Color) -> void:
	for s:float in [-1.,1.]:
		var p := Vector3(s*1.071,1.754,SIDE+.059)
		match style:
			Style.GROVE:
				# Timber shoes rise to curved brass braces at the gallery.
				for dx in [-.226,.226]:
					k.box(wall,p+Vector3.RIGHT*dx,Vector3(.171,3.11,.17),BEAM,.022)
				k.box(wall,p,Vector3(.861,.327,.232),PINE,.042)
			Style.FOUNDRY:
				k.box(wall,p,Vector3(.742,3.017,.141),TILE)
				for j in 6:
					k.ball(wall,p+Vector3(0,(j-2.5)*.462,.064),Vector3.ONE*.115,BRONZE,7)
			Style.PASS:
				k.box(wall,p,Vector3(.889,2.38,.105),paint)
				k.star(wall,p+Vector3.BACK*.093,.389,SNOW,6)
			Style.CIVIC:
				k.cyl(wall,p,.216,.183,3.096,CHALK,9)
				for h in [-1.33,1.26]:
					k.cyl(wall,p+Vector3.UP*h,.326,.332,.192,BRONZE,9)
			Style.ISLES:
				k.rod(wall,p+Vector3.DOWN*1.83,p+Vector3.UP*1.762,.209,BEAM)
				for h in [-1.36,1.36]:
					k.cyl(wall,p+Vector3.UP*h,.24,.243,.281,BUTTER,8)
			Style.GRAIN:
				k.rod(wall,p+Vector3.DOWN*1.265,p+Vector3.UP*1.376,.048,GOLD,6)
				for i in 6:
					var side := 1. if i%2 else -1.
					var grain := p+Vector3(.112*side,-.496+i*.296,0)
					k.ball(wall,grain,Vector3(.116,.26,.077),BUTTER,8).rotation.z = -.653*side

func _regional(r:Node3D,style:int,rise:float,paint:Color) -> void:
	match style:
		Style.GROVE:
			# Little bell cages mark the nursery road.
			for s:float in [-1.,1.]:
				var c := Vector3(s*2.523,.106,2.542)
				for d:float in [-1.,1.]:
					k.rod(r,c+Vector3.RIGHT*(d*.464),c+Vector3(d*.464,1.938,0),.087,BEAM)
				k.cyl(r,c+Vector3.UP*2.074,.801,.064,.71,LEAF,8)
				k.cyl(r,c+Vector3.UP,.489,.251,.729,GOLD,10)
				k.cyl(r,c+Vector3.UP*.61,.517,.504,.137,BRONZE,10)
				k.ball(r,c+Vector3.UP*.421,Vector3.ONE*.145,TILE,8)
				k.rod(r,c+Vector3.UP*1.343,c+Vector3.UP*1.889,.055,BEAM)
		Style.FOUNDRY:
			# A copper flue on each side with stout black iron hoops.
			for s:float in [-1.,1.]:
				var p := Vector3(2.356*s,0,-1.847)
				var h := 2.84+.642*s
				k.cyl(r,p+Vector3.UP*h*.5,.616,.501,h,BRONZE,8)
				for i in 4:
					var w := .703-i*.031
					k.cyl(r,p+Vector3.UP*(h*.34+i*h*.211),w,w,.17,STACK,8)
				k.cyl(r,p+Vector3.UP*h,.426,.429,.154,STACK,8)
				k.cyl(r,p+Vector3.UP*(h+.303),.797,.561,.358,BRONZE,8)
				k.rod(r,p+Vector3.UP*h,p+Vector3.UP*(h+.29),.123,STACK)
		Style.PASS:
			for n in 4:
				var edge := k.group(r,"Snow guard")
				edge.rotation.y = n*PI*.5
				k.box(edge,Vector3(0,.327,3.36),Vector3(6.847,.192,.261),SNOW,.051)
				for i in 6:
					var h := .27+.491*absf(sin(i*1.33))
					var p := Vector3(i*1.067-2.69,.281-h*.5,3.396)
					k.cyl(edge,p,.029,.156,h,SNOW,6)
		Style.CIVIC:
			k.ball(r,Vector3.UP*.264,Vector3(3.316,rise+.28,3.316),paint,16)
			k.cyl(r,Vector3.UP*.738,3.44,3.427,.163,GOLD,16)
			for i in 8:
				var p := Vector3.BACK.rotated(Vector3.UP,i*PI*.25)*2.739
				k.rod(r,p+Vector3.UP*1.76,p*.46+Vector3.UP*2.797,.073,GOLD)
			k.cyl(r,Vector3.UP*2.647,1.11,1.059,.196,BRONZE,12)
		Style.ISLES:
			for s:float in [-1.,1.]:
				var mast := Vector3(2.519*s,0.,-.338)
				var top := mast+Vector3.UP*3.916
				k.rod(r,mast,top,.092,PINE)
				k.ball(r,top,Vector3.ONE*.198,GOLD,8)
				k.rod(r,top,mast+Vector3.BACK*3.407,.041,BUTTER,6)
				k.rod(r,top,mast+Vector3.FORWARD*2.811,.041,BUTTER,6)
				for i in 9:
					var w := (9-i)*.154
					var at := mast+Vector3(-s*w*.5,1.323+.253*i,.138*sin(i*.393))
					k.box(r,at,Vector3(w,.261,.088),CHALK if i%3 else paint)
		Style.GRAIN:
			for s:float in [-1.,1.]:
				var hip := Vector3(2.434*s,.368,2.562)
				var crown := hip+Vector3.UP*1.338
				k.cyl(r,hip+Vector3.UP*.58,.57,.57,1.308,CHALK,8)
				k.cyl(r,crown,.687,.062,.662,paint,8)
				k.cyl(r,crown+Vector3.DOWN*.346,.719,.719,.108,BRONZE,8)
				k.ball(r,crown+Vector3.UP*.361,Vector3.ONE*.114,GOLD,8)
