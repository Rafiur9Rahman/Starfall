extends RefCounted
## Cosmetics only. All dimensions are metres in the puppet's local frames.
## The two sides of a skirt or apron ride on the same independent pivots
## as the original split coat. A lifted knee can move one without the other.

const Kit := preload("res://room_3d/kit.gd")
enum { WAYFARER, TIDEKEEPER, EMBER, BRIAR, SKYLARK, NIGHTFALL, HOODIE, PLATE }
const LINEN := Color("ffe6c7")
const FOLD := Color("dba882")
const HIDE := Color("67322a")
const CHESTNUT := Color("a05430")
const TAN := Color("c67b42")
const OXBLOOD := Color("452331")
const SASH := Color("d54c41")
const SASH_DARK := Color("9a2b38")
const STEEL := Color("bacadb")
const SLATE := Color("485779")
const PLATE_METAL := 0.62
const CUTS := {
	# Half width, drop and half depth at the lower hem. Keep the longest
	# drop under 0.32 m so the seated pose still clears the chair cushion.
	WAYFARER: Vector3(0.298, 0.225, 0.232),
	TIDEKEEPER: Vector3(0.255, 0.076, 0.202),
	EMBER: Vector3(0.308, 0.265, 0.254),
	BRIAR: Vector3(0.354, 0.305, 0.275),
	SKYLARK: Vector3(0.348, 0.316, 0.278),
	HOODIE: Vector3(0.253, 0.074, 0.201),
	PLATE: Vector3(0.298, 0.197, 0.225),
}

var k: Kit
var style: int
var dye: Dictionary
var skin: Color
var gold: StandardMaterial3D
var fabric: Color
var lining: Color
var edging: StandardMaterial3D
var top_front := 0.19
var top_back := 0.55
var hem_front := 0.57
var hem_back := 0.62
var trailing_back: bool


func _init(kit: Kit, choice: int, palette: Dictionary, tone: Color, trim: StandardMaterial3D) -> void:
	k = kit
	style = choice
	dye = palette
	skin = tone
	gold = trim
	fabric = dye.cloth
	lining = dye.lining
	edging = gold
	# Scarves, capes and the sailor flap can lift away from the torso.
	# A stitched yoke, apron straps and a folded hood stay against the back.
	trailing_back = style in [WAYFARER, TIDEKEEPER, BRIAR, NIGHTFALL, PLATE]
	if style in [WAYFARER, TIDEKEEPER, SKYLARK, HOODIE]:
		top_back = 0.0
		hem_back = 0.08
	match style:
		WAYFARER:
			hem_front = 0.32
		TIDEKEEPER, HOODIE:
			top_front = 0.0
			hem_front = 0.0
			fabric = SASH if style == TIDEKEEPER else dye.mantle
			edging = k.mat(fabric)
		EMBER:
			fabric = HIDE
			lining = OXBLOOD
			edging = k.mat(CHESTNUT)
			top_front = 0.0
			hem_front = 0.04
			top_back = PI * 0.5
			hem_back = PI * 0.47
		BRIAR:
			hem_front = 0.23
			edging = k.mat(dye.scarf)
		SKYLARK:
			lining = dye.silk
		PLATE:
			fabric = dye.mantle


func cut(default_cut: Vector3) -> Vector3:
	return CUTS.get(style, default_cut)


func dress(body: Node3D, hips: Node3D, cape: Node3D) -> void:
	var chest := k.group(body, "Jacket")
	var belt := k.group(hips, "Waist")
	var shirt: Color = LINEN if style == BRIAR else dye.cloth
	k.ball(chest, Vector3.UP * 0.126, Vector3(0.23,0.228,0.173), shirt, 16)
	k.cyl(chest, Vector3.UP * 0.118, 0.214,0.233,0.202,shirt,16).scale.z = 0.8
	if style not in [TIDEKEEPER, HOODIE]:
		k.cyl(belt, Vector3.UP * 0.022, 0.247,0.233,0.078,HIDE,20).scale.z = 0.81
		_buckle(belt, Vector3(0,0.024,0.205), 1.0)
	match style:
		WAYFARER: _wayfarer(chest, belt, cape)
		TIDEKEEPER: _tidekeeper(chest, belt, cape)
		EMBER: _ember(chest, cape)
		BRIAR: _briar(chest)
		SKYLARK: _skylark(chest, cape)
		HOODIE: _hoodie(chest, belt, cape)
		PLATE: _plate(chest)
	# Merge only the fixed pieces belonging to each pivot. Never bake a
	# sleeve, the head, or a trailing scarf into the jacket.
	if body.is_inside_tree():
		k.batch_town(chest)
		k.batch_town(belt)
		k.batch_town(cape)


func _buckle(parent: Node3D, p: Vector3, size: float) -> void:
	k.box(parent, p, Vector3(0.105,0.077,0.026)*size, gold, 0.012)
	k.box(parent, p + Vector3.BACK * (0.015*size), Vector3(0.071,0.044,0.012)*size, OXBLOOD, 0.005)


func _pocket(parent: Node3D, size: float) -> void:
	k.box(parent, Vector3.ZERO, Vector3(0.17,0.16,0.075)*size, HIDE, 0.023)
	k.box(parent, Vector3(0,0.035,0.04)*size, Vector3(0.175,0.081,0.032)*size, CHESTNUT, 0.014)
	k.box(parent, Vector3(0,-0.008,0.058)*size, Vector3(0.041,0.075,0.019)*size, TAN, 0.009)
	k.ball(parent, Vector3(0,0.004,0.07)*size, Vector3.ONE * (0.016*size), gold, 8)


func _wayfarer(chest: Node3D, belt: Node3D, cape: Node3D) -> void:
	for side in [-1,1]:
		var strap := k.box(chest, Vector3(0,0.146,side*0.18), Vector3(0.059,0.432,0.028), HIDE, 0.009)
		strap.rotation.z = 0.91
	_buckle(chest, Vector3(-0.045,0.175,0.203), 0.67)
	var bag := k.group(belt, "Satchel", Vector3(0.181,-0.054,0.19))
	bag.rotation = Vector3(-0.1,0.52,0.14)
	_pocket(bag, 1.06)
	k.ball(chest, Vector3(0,0.275,0), Vector3(0.289,0.078,0.223), dye.scarf, 16).rotation.z = -0.14
	k.ball(chest, Vector3(0,0.237,0.06), Vector3(0.266,0.066,0.178), dye.scarf, 16).rotation.z = 0.18
	k.rod(chest, Vector3(-0.197,0.248,0.161), Vector3(0.062,0.186,0.225), 0.013, dye.silk)
	k.box(chest, Vector3(0.109,0.189,0.189), Vector3(0.093,0.132,0.031), dye.scarf, 0.01)
	for i in [-1,0,1]:
		k.box(chest, Vector3(0.109+i*0.031,0.108,0.19), Vector3(0.017,0.044,0.02), dye.silk)
	for side in [-1,1]:
		k.box(cape, Vector3(side*0.067,-0.081,-0.136), Vector3(0.112,0.226,0.043), dye.scarf, 0.016).rotation.z = side*0.31
		k.box(cape, Vector3(side*0.093,-0.165,-0.159), Vector3(0.108,0.023,0.012), dye.silk).rotation.z = side*0.31


func _tidekeeper(chest: Node3D, belt: Node3D, cape: Node3D) -> void:
	k.box(cape, Vector3(0,-0.022,-0.121), Vector3(0.397,0.198,0.053), LINEN, 0.021)
	k.box(cape, Vector3(0,-0.084,-0.151), Vector3(0.394,0.018,0.01), dye.mantle)
	k.cyl(belt, Vector3.UP*0.022, 0.251,0.232,0.089,SASH_DARK,16).scale.z = 0.82
	var fold := k.cyl(belt, Vector3.UP*0.027, 0.254,0.244,0.053,SASH,16)
	fold.scale.z = 0.82
	fold.rotation.z = 0.077
	for side in [-1,1]:
		var collar := k.box(chest, Vector3(side*0.128,0.236,0.137), Vector3(0.303,0.103,0.102), LINEN, 0.025)
		collar.rotation = Vector3(0,side*0.38,side*0.4)
		k.rod(chest, Vector3(0,0.161,0.215),Vector3(side*0.246,0.257,0.152),0.011,TAN)
		for y in [0.083,0.143]:
			k.ball(chest, Vector3(side*0.072,y,0.175), Vector3.ONE*0.025, gold, 10)


func _ember(chest: Node3D, cape: Node3D) -> void:
	k.box(chest,Vector3(0,0.104,0.147),Vector3(0.294,0.14,0.088),HIDE,0.039)
	k.box(chest,Vector3(0,0.165,0.193),Vector3(0.27,0.017,0.012),CHESTNUT)
	for side in [-1,1]:
		k.box(chest,Vector3(side*0.126,0.207,0.133),Vector3(0.057,0.17,0.067),HIDE,0.012).rotation.z = -side*0.16
		_buckle(chest, Vector3(side*0.12,0.2,0.182), 0.63)
		k.box(chest,Vector3(side*0.072,0.262,0.136),Vector3(0.13,0.077,0.052),dye.shoulder,0.013).rotation.z = side*0.64
		k.box(cape,Vector3(0,-0.068,-0.123),Vector3(0.06,0.355,0.037),HIDE,0.011).rotation.z = side*0.8
	k.ball(cape, Vector3(0,-0.068,-0.15), Vector3.ONE*0.028, gold, 8)


func _briar(chest: Node3D) -> void:
	k.cyl(chest,Vector3.UP*0.237,0.327,0.188,0.165,dye.mantle,16).scale.z = 0.72
	for side in [-1,1]:
		for petal in 3:
			var a := (petal+0.5)*PI/6.0
			var p := Vector3(side*sin(a)*0.264,0.185,cos(a)*0.18)
			var tilt := Vector3(0,side*a,-side*0.24)
			k.ball(chest, p-Vector3.UP*0.016,Vector3(0.116,0.075,0.06), dye.scarf).rotation = tilt
			k.ball(chest, p,Vector3(0.123,0.08,0.063),dye.mantle).rotation = tilt
	_flower(chest, Vector3(0,0.225,0.247), 0.068)


func _flower(parent: Node3D, center: Vector3, radius: float) -> void:
	const PETALS := 5
	for i in PETALS:
		var angle := TAU*i/PETALS
		var radial := Vector3.UP.rotated(Vector3.BACK, angle)
		k.ball(parent, center + radial*radius*0.55, Vector3(0.25,0.54,0.2)*radius, gold, 8).rotation.z = angle
	k.ball(parent, center + Vector3.BACK*radius*0.19, Vector3.ONE*radius*0.34, dye.silk, 8)


func _skylark(chest: Node3D, cape: Node3D) -> void:
	k.cyl(chest,Vector3.UP*0.263,0.193,0.293,0.101,dye.mantle,12).scale.z = 0.62
	k.cyl(chest,Vector3.UP*0.314,0.292,0.301,0.014,gold,12).scale.z = 0.63
	k.rod(chest,Vector3(0,0.05,0.18),Vector3(0,0.247,0.195),0.014,gold)
	for side in [-1,1]:
		k.rod(chest,Vector3(0,0.229,0.19),Vector3(side*0.262,0.314,0.097),0.012,gold)
	for y in [0.084,0.149,0.214]:
		k.box(chest,Vector3(0,y,0.201),Vector3(0.151,0.025,0.026),gold,0.01)
		for side in [-1,1]:
			k.box(chest,Vector3(side*0.068,y,0.202),Vector3.ONE*0.039,gold,0.008).rotation.z = PI/4
	k.box(cape,Vector3(0,-0.038,-0.12),Vector3(0.235,0.191,0.035),dye.mantle,0.014)
	k.star(cape, Vector3(0,-0.047,-0.146),0.084,gold).rotation.y = PI


func _hoodie(chest: Node3D, belt: Node3D, cape: Node3D) -> void:
	k.ball(chest, Vector3.UP*0.095, Vector3(0.251,0.187,0.196), dye.cloth, 16)
	k.cyl(belt, Vector3.UP*0.008,0.248,0.253,0.086,dye.mantle,16).scale.z = 0.81
	k.ball(chest,Vector3(0,0.266,-0.022),Vector3(0.272,0.075,0.222),dye.shoulder,16)
	k.ball(cape, Vector3(0,-0.047,-0.155),Vector3(0.221,0.159,0.114),dye.cloth,16)
	k.ball(cape, Vector3(0,0.016,-0.189),Vector3(0.209,0.082,0.098),dye.shoulder,16)
	k.ball(cape, Vector3(0,0.046,-0.19),Vector3(0.159,0.064,0.082),dye.lining,16)
	k.box(chest,Vector3(0,0.066,0.177),Vector3(0.288,0.119,0.084),dye.mantle,0.04)
	for side in [-1,1]:
		k.rod(chest,Vector3(side*0.092,0.115,0.212),Vector3(side*0.144,0.05,0.198),0.011,dye.shoulder)
		var start := Vector3(side*0.067,0.247,0.198)
		var end := Vector3(side*0.054,0.159+side*0.017,0.223)
		k.ball(chest,start,Vector3.ONE*0.017,gold,8)
		k.rod(chest,start,end,0.009,LINEN)
		k.cyl(chest,end,0.012,0.012,0.025,gold,8)


func _plate(chest: Node3D) -> void:
	var steel := k.mat(STEEL, PLATE_METAL)
	var dark := k.mat(SLATE, PLATE_METAL)
	k.cyl(chest,Vector3.UP*0.098,0.222,0.255,0.112,dark,10).scale.z = 0.81
	k.cyl(chest,Vector3.UP*0.18,0.245,0.268,0.139,steel,10).scale.z = 0.83
	k.cyl(chest,Vector3.UP*0.265,0.249,0.195,0.063,dark,10).scale.z = 0.78
	for side in [-1,1]:
		k.rod(chest,Vector3(0,0.069,0.204),Vector3(side*0.204,0.16,0.136),0.017,gold)
	k.box(chest,Vector3(0,0.18,0.219),Vector3(0.124,0.124,0.041),gold,0.018).rotation.z = PI/4
	k.box(chest,Vector3(0,0.18,0.244),Vector3(0.089,0.089,0.021),dye.cloth,0.01).rotation.z = PI/4
	k.star(chest,Vector3(0,0.18,0.258),0.049,gold)


func crest(cape: Node3D) -> void:
	var pin := k.group(cape, "Embroidery", Vector3(0,-0.282,-0.249))
	pin.rotation = Vector3(-0.23,PI,0)
	if style == BRIAR:
		_flower(pin, Vector3.ZERO, 0.091)
	else:
		k.box(pin,Vector3.ZERO,Vector3(0.165,0.165,0.02),gold,0.008).rotation.z = PI/4
		k.box(pin,Vector3.BACK*0.012,Vector3(0.134,0.134,0.02),dye.cloth,0.008).rotation.z = PI/4
		k.star(pin,Vector3.BACK*0.025,0.07,gold)


func trim_panel(panel: Node3D, side: float) -> void:
	match style:
		EMBER:
			var bag := k.group(panel, "Tools", Vector3(side*0.107,-0.085,0.202))
			bag.rotation = Vector3(-0.278,side*0.4,0)
			_pocket(bag, 0.74 if side < 0 else 0.56)
		BRIAR:
			_flower(panel,Vector3(side*0.158,-0.16,0.218),0.042)
		TIDEKEEPER:
			if side > 0:
				for i in 2:
					k.box(panel,Vector3(0.174+i*0.033,-0.117,0.19-i*0.045),Vector3(0.081,0.225+i*0.063,0.046),SASH if i == 0 else SASH_DARK,0.014).rotation.z = i*0.29
				k.ball(panel,Vector3(0.168,0,0.163),Vector3.ONE*0.059,SASH)


func sleeve(arm: Node3D, elbow: Node3D, side: float) -> void:
	var puff := style in [WAYFARER, BRIAR]
	var base: Color = LINEN if puff else dye.cloth
	k.ball(arm, Vector3.ZERO, Vector3(0.099,0.089,0.098), base)
	k.cyl(arm, Vector3.DOWN*0.062,0.09,0.099,0.128,base)
	k.ball(elbow, Vector3.ZERO, Vector3.ONE*0.092, base)
	if style == WAYFARER:
		k.cyl(arm,Vector3.DOWN*0.016,0.126,0.092,0.123,dye.cloth,10)
		k.cyl(arm,Vector3.DOWN*0.078,0.127,0.121,0.015,dye.mantle,10)
	match style:
		WAYFARER, BRIAR, HOODIE:
			k.ball(elbow,Vector3.DOWN*0.03,Vector3(0.106,0.111,0.107),base)
			k.cyl(elbow,Vector3.DOWN*0.118,0.08,0.092,0.057,FOLD if puff else dye.mantle)
		TIDEKEEPER, SKYLARK:
			k.cyl(elbow,Vector3.DOWN*0.043,0.111,0.091,0.089,base)
			var cuff: Color = LINEN if style == TIDEKEEPER else dye.mantle
			k.cyl(elbow,Vector3.DOWN*0.083,0.099,0.128,0.083,cuff)
			k.cyl(elbow,Vector3.DOWN*0.043,0.127,0.128,0.016,k.mat(FOLD) if style == TIDEKEEPER else gold)
			k.cyl(elbow,Vector3.DOWN*0.129,0.084,0.092,0.04,LINEN)
			k.ball(elbow,Vector3(side*0.064,-0.083,0.09),Vector3.ONE*0.024,gold,8)
		EMBER:
			k.cyl(elbow,Vector3.DOWN*0.087,0.064,0.076,0.155,skin)
			k.cyl(elbow,Vector3.DOWN*0.016,0.102,0.113,0.077,LINEN)
			k.cyl(elbow,Vector3.DOWN*0.052,0.097,0.108,0.023,FOLD)
		PLATE:
			var steel := k.mat(STEEL, PLATE_METAL)
			k.ball(arm,Vector3(side*0.031,0.008,0),Vector3(0.129,0.113,0.14),steel,10)
			k.cyl(arm,Vector3(side*0.03,-0.044,0),0.143,0.128,0.048,k.mat(dye.cloth,PLATE_METAL),10)
			k.cyl(arm,Vector3(side*0.03,-0.072,0),0.143,0.142,0.02,gold,10)
			k.cyl(elbow,Vector3.DOWN*0.079,0.087,0.11,0.128,steel,10)
			k.cyl(elbow,Vector3.DOWN*0.134,0.093,0.093,0.024,gold,10)


func leg(thigh: Node3D, shin: Node3D) -> void:
	if style == TIDEKEEPER:
		k.ball(thigh,Vector3.DOWN*0.224,Vector3(0.128,0.166,0.129),Color("302f51"),10)
	elif style == PLATE:
		var steel := k.mat(STEEL, PLATE_METAL)
		k.cyl(shin,Vector3.DOWN*0.114,0.097,0.112,0.189,steel,10)
		k.box(shin,Vector3(0,-0.018,0.083),Vector3(0.153,0.153,0.084),steel,0.039).rotation.z = PI/4
		k.star(shin,Vector3(0,-0.018,0.13),0.053,gold)
