extends "res://room_3d/public_craft.gd"
## No roof or beam across a lane. The shelter looks onto it from one
## shoulder. Keep the middle of the gallery open to see the archer.
const Plan := preload("res://room_3d/watch_plan.gd")
const Style := Plan.Style
const STONE := Color("897486")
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

func base(root:Node3D,post:Plan.Post) -> void:
	root.transform = post.rise
	var colour:Color = PAINT[post.style][0]
	var stone := STONE if post.style!=Style.HARBOUR else Color("f7cd95")
	k.box(root,Vector3.UP*(MID-DROP)*.5,Vector3(SIDE*2.,MID+DROP,SIDE*2.),stone,.15)
	k.box(root,Vector3.UP*(MID+DECK)*.5,Vector3(4.46,DECK-MID,4.46),CHALK,.075)
	for h:float in [.343,MID,DECK-.429]:
		k.box(root,Vector3.UP*h,Vector3(4.8,.237,4.8),BEAM if h>1. else JOINT,.063)
		k.box(root,Vector3.UP*(h+.157),Vector3(4.89,.094,4.89),GOLD if h>1. else CAP)
	for side:float in [-1.,1.]:
		for half:float in [-1.,1.]:
			var p := Vector3(side*2.091,0,half*2.091)
			k.box(root,p+Vector3.UP*4.61,Vector3(.447,2.66,.447),PINE,.035)
			for i in 5:
				k.box(root,p+Vector3.UP*(.333+.667*i),Vector3(.552,.609,.552),CAP if i%2 else stone,.048)
	for n in 4:
		var wall := k.group(root,"Arrow slit")
		wall.rotation.y = n*PI*.5
		# The water-side watch repeats the light's blue and ivory bands.
		if post.style==Style.HARBOUR:
			k.box(wall,Vector3(0,1.71,SIDE),Vector3(3.77,1.03,.058),colour)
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
	k.batch_town(root)

func _pennant(root:Node3D,p:Vector3,colour:Color) -> void:
	k.rod(root,p-Vector3.RIGHT*.641,p+Vector3.RIGHT*.641,.062,BRONZE,7)
	k.box(root,p-Vector3.UP*1.325,Vector3(1.,2.62,.063),colour)
	for s:float in [-1.,1.]:
		k.box(root,p+Vector3(s*.433,-1.32,.039),Vector3(.052,2.61,.017),GOLD)
		k.box(root,p+Vector3(s*.245,-2.61,.024),Vector3(.589,.512,.088),colour).rotation.z = PI*.25
	k.star(root,p+Vector3(0,-.75,.063),.38,GOLD)
	k.rod(root,p+Vector3(0,-1.25,.053),p+Vector3(0,-2.27,.053),.027,BUTTER,5)

func gallery(root:Node3D,post:Plan.Post) -> void:
	root.transform = post.rise
	var tint:Color = PAINT[post.style][0]
	k.box(root,Vector3.UP*(DECK-.165),Vector3(5.84,.33,5.84),PINE,.094)
	k.box(root,Vector3.UP*(DECK-.132),Vector3(5.9,.12,5.9),GOLD)
	for s:float in [-1.,1.]:
		for e:float in [-1.,1.]:
			var p := Vector3(s*RAIL,0,e*RAIL)
			k.box(root,p+Vector3.UP*(DECK+1.62),Vector3(.31,3.53,.31),BEAM,.043)
			k.box(root,p+Vector3.UP*(DECK+2.976),Vector3(.544,.278,.544),GOLD,.044)
			lantern(root,p+Vector3.UP*(DECK+2.315)+Vector3(.25*s,0,.25*e),1.08)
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
	_cap(root,post)
	k.batch_town(root)

func _cap(root:Node3D,post:Plan.Post) -> void:
	var r := k.group(root,"Beacon roof",Vector3.UP*Plan.ROOF)
	var paint:Color = PAINT[post.style][2]
	k.box(r,Vector3.ZERO,Vector3(6.38,.29,6.38),PINE,.053)
	k.box(r,Vector3.UP*.15,Vector3(6.41,.091,6.41),GOLD)
	var rise := 2.63 if post.style==Style.CAPITAL else 1.93
	var octagonal := post.style==Style.HARBOUR
	var faces := 8 if octagonal else 4
	var size := 3.77 if octagonal else 4.785
	for i in 3:
		var broad := size-(size-.68)*i/3.
		var apex := size-(size-.68)*(i+1)/3.
		var y := .218+rise*i/3.
		var skin := k.cyl(r,Vector3.UP*(y+rise/6.),broad,apex,rise/3.+.027,paint.lightened(i*.052),faces)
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
	var tip := Vector3.UP*(rise+.928)
	lantern(r,tip,2.11)
	town._halo(r,tip,4.27,FLAME)
	k.cyl(r,tip+Vector3.UP*1.051,.051,.048,1.58,BRONZE,8)
	k.ball(r,tip+Vector3.UP*1.84,Vector3.ONE*.15,GOLD,8)
	for i in 4:
		var at := tip+Vector3(-.231-.419*i,1.48-i*.083,.062*sin(i*2.))
		k.box(r,at,Vector3(.446,.71-.085*i,.107),CORAL if i%2==0 else PAINT[post.style][0])
		k.box(r,at+Vector3.DOWN*(.316-.043*i),Vector3(.448,.052,.121),GOLD)
	k.star(r,tip+Vector3(-.455,1.44,.113),.241,GOLD)

func shelter(root:Node3D,post:Plan.Post) -> void:
	root.transform = post.rise
	var paint:Color = PAINT[post.style][0]
	var shade := k.group(root,"Shelter",Plan.PORCH)
	shade.rotation.x = .18
	k.box(shade,Vector3.ZERO,Plan.SHADE,BEAM,.041)
	for j in range(-6,7):
		k.box(shade,Vector3(j*.453,.18,.005),Vector3(.447,.204,2.454),paint if j%2 else paint.lightened(.09),.032)
	k.box(shade,Vector3(0,.083,1.258),Vector3(5.95,.097,.091),GOLD)
	for s:float in [-1.,1.]:
		var p := Vector3(s*2.39,0,3.96)
		k.box(root,p+Vector3.UP,Vector3(.279,4.536,.279),PINE,.031)
		for y in [.37,2.76,3.13]:
			k.box(root,p+Vector3.UP*y,Vector3(.374,.138,.372),GOLD)
		k.rod(root,p+Vector3.UP*2.442,p+Vector3(-s*.678,3.166,0),.113,BEAM)
		k.rod(root,p+Vector3.UP*2.854,p+Vector3(-s*.664,2.854,0),.053,PINE)
		var at := Vector3(Plan.LIGHT.x*s,Plan.LIGHT.y,p.z)
		lantern(root,at,1.16)
		town._halo(root,at,2.81,FLAME)
	# Supply cupboard is part of the solid wall. No false door handle.
	k.box(root,Vector3(0,1.451,SIDE+.035),Vector3(3.54,2.91,.084),BEAM)
	for j in range(-6,7):
		k.box(root,Vector3(.263*j,1.42,SIDE+.091),Vector3(.248,2.79,.083),PINE if j%4==0 else BRONZE)
	for h in [.193,1.104,2.58]:
		k.box(root,Vector3(0,h,SIDE+.146),Vector3(3.693,.12,.103),PINE)
	k.star(root,Vector3(0,1.79,SIDE+.17),.611,BUTTER)
	board(root,Vector3(0,3.159,4.723),post.title.to_upper(),4.35,.731,paint)
	k.batch_town(root)
