extends RefCounted
## A silhouette for each trade. Only the parcel comes off at a handover.
const Plan := preload("res://room_3d/life_plan.gd")
const Diary := preload("res://room_3d/life_diary.gd")
const GOLD := Color("ffc55c")
const BLUE := Color("175589")
const SEA := Color("2db397")
const SUN := Color("ff7c38")
const STONE := Color("47516b")
const CREAM := Color("fff1c9")
const WOOD := Color("783e38")
const LIGHT := Color("99e767")
const PURPLE := Color("9a5089")
const BACK := Vector3(0,.084,-.27)
const TRAVELLING := [Diary.COMMUTE,Diary.WORK,Diary.DEPART,Diary.OUT,Diary.WALK_IN,Diary.WAIT,
		Diary.CHECK_IN,Diary.CHECK_OUT,Diary.BREAK]
var pack:Node3D
var parcel := false

func build(id:String,model,k) -> void:
	pack = k.group(model._torso,"Tools",BACK)
	parcel = id in Plan.PACKS or id in [Plan.NURSERY,"ansel","nima"]
	match id:
		"ena","kip":
			k.ball(pack,Vector3.ZERO,Vector3(.306,.325,.217),CREAM)
			k.cyl(pack,Vector3.UP*.31,.068,.13,.114,GOLD,8)
			k.cyl(pack,Vector3.UP*.276,.137,.114,.055,WOOD,8)
			if id=="kip":
				for i in 6:
					k.ball(pack,Vector3(.213*cos(i),.166*sin(i),-.124),Vector3.ONE*.118,CREAM,8)
		"bryn","una","miri":
			k.cyl(pack,Vector3.ZERO,.258,.263,.106,STONE).rotation.x = PI*.5
			k.cyl(pack,Vector3.ZERO,.271,.271,.064,SUN if id=="una" else GOLD).rotation.x = PI*.5
			k.rod(pack,Vector3(-.12,.15,0),Vector3(-.37,.45,0),.049,WOOD)
			if id=="miri":
				k.box(pack,Vector3(-.37,.45,0),Vector3(.245,.12,.104),STONE,.027).rotation.z = .66
		"orla":
			k.cyl(pack,Vector3.ZERO,.235,.275,.43,WOOD,10)
			for dy in [-.14,.04,.183]:
				k.cyl(pack,Vector3.UP*dy,.274,.28,.039,GOLD,10)
			for i in 3:
				var stem := Vector3((i-1)*.195,.34+.128*(i%2),-.03)
				k.rod(pack,Vector3.ZERO,stem,.022,WOOD)
				for s in [-1.,1.]:
					k.ball(pack,stem+Vector3(.073*s,0,0),Vector3(.076,.153,.069),LIGHT if s>0 else SEA,8).rotation.z = -.84*s
		"tess","lark","elsie","corin":
			for i in 3:
				var roll := Vector3(0,.152*(i-1),0)
				k.cyl(pack,roll,.089,.089,.54,[SEA,GOLD,PURPLE][i],10).rotation.z = PI*.5
				k.cyl(pack,roll,.098,.098,.071,CREAM,10).rotation.z = PI*.5
		"nima","ansel":
			k.cyl(pack,Vector3.ZERO,.104,.104,.707,WOOD).rotation.z = .825
			for s in [-1.,1.]:
				var cap := Vector3(-.25*s,.235*s,0)
				k.ball(pack,cap,Vector3.ONE*.115,GOLD)
				k.ball(pack,cap*.83,Vector3.ONE*.112,CREAM)
		"senn","keir":
			k.cyl(pack,Vector3.ZERO,.325,.304,.119,GOLD,8).rotation.x = PI*.5
			k.cyl(pack,Vector3(0,0,-.045),.277,.277,.089,BLUE,8).rotation.x = PI*.5
			k.box(pack,Vector3(0,0,-.099),Vector3(.21,.21,.04),GOLD).rotation.z = PI*.25
			var badge:Node3D = k.group(model._torso,"Watch star",Vector3(-.14,.19,.19))
			k.box(badge,Vector3.ZERO,Vector3(.113,.113,.05),GOLD,.008).rotation.z = PI*.25
		"fenn":
			k.rod(pack,Vector3(-.23,.24,0),Vector3(.24,.24,0),.031,WOOD)
			for dx in [-.136,.136]:
				k.cyl(pack,Vector3(dx,.128,0),.124,.064,.227,GOLD)
				k.ball(pack,Vector3(dx,-.011,0),Vector3.ONE*.05,WOOD,8)
	k.batch_town(pack)

func state(stage:String) -> void:
	if pack:
		pack.visible = not parcel or stage in TRAVELLING
