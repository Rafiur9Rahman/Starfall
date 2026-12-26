extends RefCounted
## Interaction silhouettes. Copper shuttles return to daylight, a chain goes
## down, split bells are private until the entire party can see both lit.
const Stone := preload("res://room_3d/deep_stone.gd")
const Kit := Stone.Kit
const Floor := Stone.Floor
const Map := Stone.Map
const BRASS := Stone.METAL
const GOLD := Stone.GILT
const SHADE := Stone.DETAIL
const DARK := Stone.COAL
const STONE := Stone.WALL
const TIMBER := Color("803f38")
const RED := Color("a2383e")
const CREAM := Color("ffe2a1")
const WHITE := Color("d7ffe8")
const BLUE := Color("389290")
const WICK := Color("ffb343")
const HEIGHT := 3.6
const SPACING := 4.7
const SIDE := Vector3.RIGHT
const UP := Vector3.UP
const FRONT := Vector3.BACK
var k:Kit
var glow
var ember
var fire
var lit
var hue:Color
var light

func paint(room,site:int) -> void:
	k = room.kit
	hue = Map.PAINT[site]
	glow = k.mat(hue,0.,.72)
	ember = k.mat(WICK,0.,.75)
	fire = k.mat(CREAM,0.,.72)
	lit = k.mat(WHITE,0.,.72)
	light = room.light

func _jewel(root:Node3D,p:Vector3,size:float,color) -> void:
	k.cyl(root,p+UP*size*.405,size*.51,0.,size*.81,color,5)
	k.cyl(root,p-UP*size*.405,0.,size*.51,size*.81,color,5)

func circle(root:Node3D,p:Vector3,r:float,width:float,ink,segments:=24,from:=0.,end:=TAU) -> void:
	var arc := (end-from)/segments
	for i in segments:
		var a := from+arc*(i+.5)
		var at := p+Vector3(sin(a),0.,cos(a))*r
		k.box(root,at,Vector3(2.*r*tan(arc*.5)+width*.18,width*.52,width),ink).rotation.y = a

func _pedestal(root:Node3D,r:float) -> void:
	k.cyl(root,UP*.033,r,r-.05,.104,DARK,12)
	k.cyl(root,UP*.097,r*.89,r*.83,.055,BRASS,12)
	k.cyl(root,UP*.13,r*.79,r*.79,.038,STONE,12)
	circle(root,UP*.158,r*.66,.034,GOLD,12)
	k.star(root,UP*.168,r*.52,GOLD,8).rotation.x = -PI*.5

func _arch(root:Node3D,r:float,h:float,ink) -> void:
	for i in range(-5,6):
		var angle := i*PI/11.
		var p := Vector3(sin(angle)*r,h+cos(angle)*r,0.)
		var block := k.box(root,p,Vector3(r*.305,.38 if i else .53,.48 if i else .61),ink if i else GOLD,.047)
		block.rotation.z = -angle
	for side in [-1.,1.]:
		var pos:Vector3 = SIDE*side*r
		k.box(root,pos+UP*h*.5,Vector3(.39,h,.49),ink,.04)
		for y in [.22,h-.05]:
			k.box(root,pos+UP*y,Vector3(.54,.25,.64),BRASS,.04)
		k.box(root,pos+UP*h*.5+FRONT*.254,Vector3(.06,h*.56,.04),GOLD)
		k.cyl(root,pos+UP*.16,.48,.36,.36,DARK,8)

func _arrow(root:Node3D,y:float,direction:float) -> void:
	for s in [-1.,1.]:
		var v := Vector3(.29*s,-.18*direction,0.)
		k.rod(root,Vector3(0,y+.09*direction,0),Vector3(0,y,0)+v,.062,lit,6)

func lift(base:Node3D,where:Vector2,up:bool,smaller:=false) -> Node3D:
	var root := k.group(base,"ReturnLift" if up else "Descent",Floor.plane(where))
	# Keep the plate and its direction visible when the tall part would
	# otherwise stand directly in front of the local player's face.
	var plate := k.group(base,"LiftPlate",root.position)
	root.set_meta("plate",plate)
	_pedestal(plate,1.63)
	for step in [-.66,.66]:
		for side in [-1.,1.]:
			k.rod(plate,Vector3(-.27,.16,step+.16*side),Vector3(0,.16,step),.035,ember if up else glow)
	k.batch_town(plate)
	_arch(root,1.18,1.76,BRASS if up else Stone.PIER)
	k.box(root,UP*2.11,Vector3(1.97,.17,.22),SHADE,.038)
	for s in [-1.,1.]:
		k.rod(root,Vector3(.57*s,2.12,0),Vector3(.57*s,.76,0),.045,BRASS)
		k.cyl(root,Vector3(.57*s,.74,0),.12,.12,.36,GOLD,7)
	k.cyl(root,Vector3(0,1.43,-.04),.61,.61,.08,BLUE if up else RED,12).rotation.x = PI*.5
	for i in [-1.,1.]:
		_arrow(root,1.45+i*.15,1. if up else -1.)
	k.star(root,Vector3(0,2.92,.33),.24,ember if up else glow)
	k.batch_town(root)
	if smaller:
		root.scale = Vector3.ONE*.72
		plate.scale = root.scale
	return root

func bell(base:Node3D,where:Vector2,i:int) -> Node3D:
	var root := k.group(base,"HangingBell"+str(i),Floor.plane(where))
	var plate := k.group(base,"BellPlate",root.position)
	_pedestal(plate,1.51)
	k.batch_town(plate)
	_arch(root,1.18,1.87,Stone.PIER)
	k.rod(root,Vector3(-1.3,2.52,0),Vector3(1.3,2.52,0),.104,BRASS)
	k.cyl(root,UP*2.31,.073,.072,.41,GOLD,8)
	k.star(root,Vector3(0,3.04,.329),.24,ember)
	k.batch_town(root)
	var bronze := k.group(root,"Bronze",UP*2.18)
	k.cyl(bronze,UP*-.16,.52,.2,.32,GOLD,12)
	k.cyl(bronze,UP*-.57,.66,.49,.56,BRASS,12)
	k.cyl(bronze,UP*-.9,.79,.66,.21,GOLD,12)
	k.cyl(bronze,UP*-1.01,.78,.79,.074,DARK,12)
	k.cyl(bronze,UP*-.76,.677,.64,.089,GOLD,12)
	k.rod(bronze,Vector3.ZERO,UP*-1.23,.046,BRASS)
	k.ball(bronze,UP*-1.19,Vector3.ONE*.17,ember,10)
	for side in [-1.,1.]:
		k.star(bronze,Vector3(0,-.54,.58*side),.2,fire,4)
	k.batch_town(bronze)
	var ring := k.group(root,"Rung")
	circle(ring,UP*.18,1.45,.103,glow,24)
	_jewel(ring,UP*3.65,.43,glow)
	light._halo(ring,UP*2.16,3.9,hue)
	k.batch_town(ring)
	return root

func gate(base:Node3D) -> Node3D:
	var root := k.group(base,"TwinBellGate",Vector3(0,0,Map.DOOR_Z))
	for s in [-1.,1.]:
		var post:Vector3 = SIDE*s*5.64
		k.box(root,post+UP*2.,Vector3(.97,4.,1.27),STONE,.09)
		k.box(root,post+UP*.65,Vector3(1.46,1.25,1.54),DARK,.083)
		k.box(root,post+UP*1.24,Vector3(1.54,.18,1.59),BRASS,.05)
		k.box(root,post+UP*3.88,Vector3(1.28,.49,1.42),BRASS,.064)
		k.box(root,post+UP*3.58,Vector3(1.12,.12,1.36),GOLD,.01)
		k.cyl(root,post+UP*4.5,.92,.12,.9,STONE,4).rotation.y = PI*.25
		k.cyl(root,post+UP*5.,.18,0.,.65,GOLD,6)
		k.box(root,post+UP*2.5+FRONT*.66,Vector3(.63,1.49,.18),RED,.05)
		k.star(root,post+UP*2.56+FRONT*.773,.31,GOLD,6)
		k.box(root,post+SIDE*s*2.1+UP*1.48,Vector3(4.,3.,1.14),STONE,.11)
		k.box(root,post+SIDE*s*2.1+UP*2.95,Vector3(4.,.15,1.21),BRASS,.04)
	circle(root,Vector3(0,.044,1.62),1.29,.058,GOLD,12)
	k.batch_town(root)
	var port := k.group(root,"Bars")
	for x in range(-8,9):
		var p := SIDE*x*.62
		k.box(port,p+UP*1.66,Vector3(.17,3.36,.23),SHADE,.034)
		k.cyl(port,p+UP*3.55,.23,.02,.58,GOLD,4)
		k.cyl(port,p+UP*.22,.09,.16,.45,BRASS,4)
	for y in [.34,1.79,3.13]:
		k.box(port,UP*y,Vector3(10.8,.235,.28),BRASS,.041)
	for s in [-1.,1.]:
		k.rod(port,SIDE*s*4.8+UP*.41+FRONT*.21,UP*2.+FRONT*.21,.092,GOLD)
		k.rod(port,SIDE*s*4.8+UP*3.21+FRONT*.19,UP*2.+FRONT*.19,.072,BRASS)
		k.cyl(port,Vector3(s*1.41,1.95,.32),.72,.72,.32,STONE,8).rotation.x = PI*.5
		k.cyl(port,Vector3(s*1.41,1.95,.5),.54,.54,.05,BRASS,8).rotation.x = PI*.5
		k.star(port,Vector3(s*1.41,1.95,.56),.37,SHADE,4)
	k.batch_town(port)
	for i in Map.GUARD:
		var s := i*2.-1.
		var seal := k.group(port,"Seal"+str(i))
		k.star(seal,Vector3(s*1.41,1.95,.59),.4,glow)
		light._halo(seal,Vector3(s*1.41,1.95,.62),2.25,hue)
	return root

func chest(base:Node3D) -> Node3D:
	var root := k.group(base,"Strongbox",Floor.plane(Map.CACHE))
	_pedestal(root,1.64)
	k.box(root,UP*.57,Vector3(1.73,.8,.97),TIMBER,.062)
	for y in [.24,.89]:
		k.box(root,UP*y,Vector3(1.87,.14,1.08),BRASS,.024)
	for x in [-.67,.67]:
		k.box(root,Vector3(x,.58,0),Vector3(.16,.88,1.04),GOLD,.029)
	k.box(root,UP*.943,Vector3(1.48,.08,.82),SHADE,.021)
	k.box(root,Vector3(0,.82,.58),Vector3(.36,.39,.08),GOLD,.02)
	_jewel(root,Vector3(0,.82,.65),.143,glow)
	k.batch_town(root)
	var lid := k.group(root,"Lid",Vector3(0,.98,-.5))
	k.box(lid,Vector3(0,.156,.5),Vector3(1.82,.364,1.07),TIMBER,.13)
	for x in [-.67,0.,.67]:
		k.box(lid,Vector3(x,.16,.5),Vector3(.14,.394,1.10),GOLD,.049)
	k.batch_town(lid)
	var gleam := k.group(root,"Treasure")
	for j in 3:
		_jewel(gleam,Vector3((j-1)*.31,1.09,.08),.24 if j!=1 else .38,glow if j==1 else ember)
	k.star(gleam,UP*2.15,.33,fire,6)
	light._halo(gleam,UP*1.33,3.5,hue)
	k.batch_town(gleam)
	return root

func entrance(parent:Node3D) -> Node3D:
	var base := k.group(parent,"BellCut")
	k.cyl(base,UP*.036,1.83,1.58,.19,STONE,10)
	for sign_x in [-1.,1.]:
		for i in 3:
			var p := Vector3(sign_x*(1.92+.39*i),.21,-.42+.43*i)
			var h := 2.1-.48*i
			k.cyl(base,p+UP*(h*.23),.81,.54,h,STONE if i%2 else Stone.PIER,5).rotation.z = sign_x*.13
			_jewel(base,p+UP*h*.75,.65-.1*i,glow)
	_arch(base,1.34,1.96,STONE)
	k.cyl(base,Vector3(0,1.87,-.18),1.31,1.33,.15,DARK,12).rotation.x = PI*.5
	k.box(base,Vector3(0,.99,-.2),Vector3(2.47,1.98,.16),DARK)
	k.star(base,Vector3(0,3.27,.36),.34,ember,4)
	for side in [-1.,1.]:
		k.box(base,Vector3(side*.54,2.125,.13),Vector3(.784,.022,.045),GOLD)
		k.box(base,Vector3(side*.54,2.593,.13),Vector3(.784,.022,.045),GOLD)
		k.box(base,Vector3(0,2.36+side*.234,.134),Vector3(.105,.105,.052),glow).rotation.z = PI*.25
	for j in 3:
		_arrow(base,.92+.38*j,-1.)
	for j in 3:
		k.box(base,Vector3(0,.17-j*.049,.49+.38*j),Vector3(2.24,.115,.41),Stone.EDGE,.023)
	circle(base,UP*.122,1.44,.09,glow,20)
	k.batch_town(base)
	light._halo(base,UP*1.19+FRONT*.11,3.88,hue)
	return base
