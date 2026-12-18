extends RefCounted
## The little quilt hangs over the front lip of the real dining table.
## The chair rails, food trays, path to the hearth and tabletop stay free.
const Cloth := preload("res://room_3d/apron_cloth.gd")
const HALF := .154
const DROP := Vector3(0,-.335,1.627)
const DEPTH := .022
const WINE := Color("80344a")
const STITCH := Color("ffe4a7")
const NEEDLES := 13
var squares := {}
var fringe: Node3D

func build(k,table: Node3D) -> void:
	var frame: Node3D = k.group(table,"Apron cloth",DROP)
	k.box(frame,Vector3.ZERO,Vector3(.742,.702,.025),WINE,.009)
	k.box(frame,Vector3(0,.339,-.125),Vector3(.742,.024,.249),WINE,.008)
	for s in [-1,1]:
		k.box(frame,Vector3(.344*s,0,.013),Vector3(.015,.679,.008),STITCH)
		k.box(frame,Vector3(0,.327*s,.013),Vector3(.676,.015,.008),STITCH)
		for j in NEEDLES:
			var x := (j-6)*.048
			k.box(frame,Vector3(x,.29*s,.014),Vector3(.026,.008,.007),STITCH)
			k.box(frame,Vector3(.296*s,x,.014),Vector3(.008,.026,.007),STITCH)
	for i in Cloth.IDS.size():
		var centre := Vector3(HALF*(-1 if i%2==0 else 1),HALF*(1 if i<2 else -1),DEPTH)
		k.star(frame,centre,.05,STITCH)
		var square: Node3D = k.group(frame,"Hem "+Cloth.IDS[i],centre)
		squares[Cloth.IDS[i]] = square
		square.set_meta(&"animated",true)
		k.box(square,Vector3.ZERO,Vector3(.295,.288,.012),Cloth.TINTS[i],.003)
		_emblem(k,square,i)
		k.batch_town(square)
		square.hide()
	fringe = k.group(frame,"Gold fringe",Vector3.DOWN*.35)
	fringe.set_meta(&"animated",true)
	for i in NEEDLES:
		var x := (i-6)*.054
		k.cyl(fringe,Vector3(x,-.05,0),.021,.006,.076,STITCH if i%2 else k.GOLD,6)
		k.ball(fringe,Vector3(x,-.013,0),Vector3.ONE*.017,k.BRASS,6)
	k.batch_town(fringe)
	fringe.hide()
	k.batch_town(frame)

func _emblem(k,patch: Node3D,i: int) -> void:
	match Cloth.IDS[i]:
		"wick":
			k.box(patch,Vector3(0,-.021,.014),Vector3(.11,.136,.012),k.GOLD)
			k.box(patch,Vector3(0,-.021,.023),Vector3(.078,.117,.012),Color("5bc4f4"))
			k.box(patch,Vector3(0,.049,.02),Vector3(.116,.116,.012),k.GOLD).rotation.z = PI*.25
			k.star(patch,Vector3(0,-.022,.038),.047,STITCH)
		"honey":
			var cookie: Node3D = k.cyl(patch,Vector3(0,0,.016),.108,.108,.026,k.GOLD,12)
			cookie.rotation.x = PI*.5
			k.star(patch,Vector3(0,0,.034),.072,STITCH)
			for j in 8:
				var angle := TAU*j/8
				k.ball(patch,Vector3(.083*cos(angle),.083*sin(angle),.03),Vector3.ONE*.011,k.BRASS,6)
		"parcel":
			k.box(patch,Vector3(0,-.02,.021),Vector3(.205,.142,.014),k.BRASS)
			k.box(patch,Vector3(0,-.02,.035),Vector3(.205,.021,.009),STITCH)
			k.box(patch,Vector3(0,-.02,.036),Vector3(.026,.149,.009),STITCH)
			for s in [-1,1]:
				k.box(patch,Vector3(.041*s,.073,.03),Vector3(.089,.037,.01),k.GOLD).rotation.z = s*.34
		"sky":
			var points := [Vector3(-.108,.03,.02),Vector3(-.047,.082,.02),Vector3(.03,-.061,.02),Vector3(.094,-.024,.02)]
			for n in points.size():
				k.star(patch,points[n],.037,STITCH)
				if n>0:
					k.rod(patch,points[n-1],points[n],.005,k.GOLD,5)

func refresh(cloth) -> void:
	for id in squares:
		squares[id].visible = id in cloth.patches
	if fringe:
		fringe.visible = cloth.patches.size()==Cloth.IDS.size()
