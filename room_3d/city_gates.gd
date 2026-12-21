extends RefCounted
## Paired waymarks leave the centre open even for a high chase camera.
## The same city emblem appears at each of its entrances.
const Kit := preload("res://room_3d/kit.gd")
const K := preload("res://room_3d/kingdom.gd")
const STATION := 43.
const OFFSET := 10.3
const FOOT := Vector3(2.6,8.2,2.6)
const STONE := Color("685a6b")
const IVORY := Color("fde1b6")
const DARK := Color("3a283a")
const BLUE := Color("9addf2")
const LEAF := Color("468651")
const GLOW := Color("ffcb66")
const POST_TOP := 5.42
var k:Kit
var _poses := {}

func place(town,title:String,end:Vector2,outward:Vector2) -> void:
	if not _poses.has(title):
		_poses[title] = []
	var right := outward.orthogonal()
	for side:float in [-1.,1.]:
		var p := end + outward*STATION + right*side*OFFSET
		var at := K.ground(p)
		town._block(town,FOOT,true).position = at
		# Local +X faces across the road for both halves of the gateway.
		var across := -right*side
		_poses[title].append(Transform3D(Basis(Vector3.UP,-across.angle()),at))

func build(town,palettes:Dictionary) -> void:
	k = town.kit
	for title in _poses:
		var model := k.group(town,title+" gate")
		var colors:Array = palettes[title]
		_plinth(model,colors[1],colors[2])
		match title:
			"Mossbell": _bells(model)
			"Cinderstep": _chimney(model)
			"Cairnwatch": _ice(model)
			"Crownmere": _crown(model)
			"Tideglass": _light(model)
			"Driftlight": _moon(model)
		town.stream.prepare(k,model,_poses[title])

func _plinth(post:Node3D,stone:Color,paint:Color) -> void:
	k.cyl(post,Vector3.UP*.32,1.39,1.21,1.12,STONE,8)
	k.cyl(post,Vector3.UP*1.08,1.2,1.01,.56,IVORY,8)
	k.cyl(post,Vector3.UP*3.21,.98,.77,4.02,stone,8)
	k.cyl(post,Vector3.UP*5.1,.85,1.18,.48,IVORY,8)
	for y in [1.37,4.86,5.39]:
		k.cyl(post,Vector3.UP*y,1.13,1.13,.16,Kit.BRASS,8)
	# A side banner is visible both ways without obscuring the name board.
	k.rod(post,Vector3(.5,4.63,0),Vector3(3.2,4.63,0),.097,DARK,7)
	k.rod(post,Vector3(.6,3.24,0),Vector3(1.64,4.63,0),.102,DARK,6)
	k.ball(post,Vector3(3.27,4.63,0),Vector3.ONE*.19,Kit.GOLD,8)
	k.box(post,Vector3(2.23,3.47,0),Vector3(1.38,2.35,.096),paint)
	for x in [1.57,2.91]:
		k.box(post,Vector3(x,3.47,0),Vector3(.07,2.35,.109),Kit.GOLD)
	for y in [2.39,4.3]:
		k.box(post,Vector3(2.23,y,0),Vector3(1.4,.091,.12),Kit.GOLD)
	for side:float in [-1.,1.]:
		k.star(post,Vector3(2.24,3.46,.062*side),.52,IVORY)
	k.cyl(post,Vector3.UP*POST_TOP,1.25,1.21,.18,stone,8)

func _bells(post:Node3D) -> void:
	for side in [-.88,.88]:
		k.cyl(post,Vector3(side,6.28,0),.15,.15,1.75,Kit.WOOD,7)
	k.box(post,Vector3.UP*7.13,Vector3(2.72,.25,1.17),DARK,.06)
	for y in [7.24,7.75]:
		k.cyl(post,Vector3.UP*y,1.68 if y<7.5 else 1.2,.44,.91,LEAF,7)
	k.rod(post,Vector3.UP*7.1,Vector3.UP*6.52,.095,Kit.BRASS)
	k.cyl(post,Vector3.UP*6.34,.53,.29,.84,Kit.GOLD,9)
	k.cyl(post,Vector3.UP*5.96,.68,.54,.17,Kit.BRASS,9)
	k.ball(post,Vector3.UP*5.8,Vector3.ONE*.17,k.lantern(GLOW,1.4),8)

func _chimney(post:Node3D) -> void:
	for i in 3:
		var p := Vector3((i-1)*.64,POST_TOP,0)
		var height := 3.46 if i==1 else 2.45
		k.cyl(post,p+Vector3.UP*height*.5,.38,.285,height,DARK,7)
		for t in [.31,.88,1.]:
			k.cyl(post,p+Vector3.UP*height*t,.37,.37,.16,Kit.BRASS,8)
		k.cyl(post,p+Vector3.UP*(height+.08),.268,.26,.12,k.lantern(Color("ff772f"),1.4),7)

func _ice(post:Node3D) -> void:
	k.cyl(post,Vector3.UP*5.6,1.47,1.14,.39,Color("e1f4ff"),7)
	for i in 3:
		var peak := k.group(post,"Crystal",Vector3((i-1)*.36,5.51,0))
		peak.rotation.z = (1-i)*.42
		var size := 1.55 if i==1 else 1.03
		k.cyl(peak,Vector3.UP*size*.52,.19,.46,size*1.04,BLUE,5)
		k.cyl(peak,Vector3.UP*size*1.5,.46,.018,size*.92,k.lantern(BLUE,.86),5)

func _crown(post:Node3D) -> void:
	k.cyl(post,Vector3.UP*5.81,.91,1.26,.72,Kit.GOLD,8)
	for i in 8:
		var a := TAU*i/8.
		var p := Vector3(cos(a),6.67,sin(a))
		k.cyl(post,p,.39,.036,1.13,Kit.GOLD,5)
		k.ball(post,p+Vector3.UP*.55,Vector3.ONE*.102,k.lantern(IVORY,1.3),7)
	k.ball(post,Vector3.UP*6.62,Vector3(.66,1.33,.66),Kit.PURPLE,9)

func _light(post:Node3D) -> void:
	k.cyl(post,Vector3.UP*6.45,.83,.8,2.04,k.lantern(IVORY,1.3),8)
	for i in 6:
		var p := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/6.)*.85
		k.cyl(post,p+Vector3.UP*6.44,.081,.081,2.1,DARK,6)
	k.cyl(post,Vector3.UP*7.53,1.24,1.22,.21,Kit.BRASS,8)
	k.cyl(post,Vector3.UP*8.2,1.29,.046,1.25,Kit.INDIGO,8)
	k.ball(post,Vector3.UP*8.91,Vector3.ONE*.19,Kit.GOLD,6)

func _moon(post:Node3D) -> void:
	var p := Vector3.UP*7.04
	var tip := Vector3.DOWN*1.48
	for i in range(1,17):
		var other := Vector3.DOWN.rotated(Vector3.BACK,TAU*i/16.)*1.48
		k.rod(post,p+tip,p+other,.106,Kit.GOLD,6)
		tip = other
	k.star(post,p,1.06,k.lantern(GLOW,1.2),6)
	k.ball(post,p,Vector3.ONE*.32,Kit.INDIGO,8)
