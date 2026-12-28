extends RefCounted
## A shared vocabulary for hand-painted signs, navigation marks and lamps.
## Positive Z is the readable face. Keep lettering off the batched walls.
const Kit := preload("res://room_3d/kit.gd")
const PINE := Color("492938")
const GOLD := Kit.GOLD
const BUTTER := Color("fff0be")
const TEAL := Color("13787d")
const NAVY := Color("172648")
const CORAL := Color("dc5133")
const BRONZE := Color("b66b40")
const FLAME := Color("ffc15c")
const GLASS := Color("ffe395")
const INK := Color("142336")
const PIXEL := .0086
var town
var k:Kit

func use(place) -> void:
	town = place
	k = town.kit

func board(root:Node3D,p:Vector3,text:String,width:float,h:=.59,tint:=NAVY) -> Label3D:
	k.box(root,p,Vector3(width,h,.148),PINE,.044)
	k.box(root,p+Vector3.BACK*.055,Vector3(width-.046,h-.047,.09),GOLD,.033)
	k.box(root,p+Vector3.BACK*.108,Vector3(width-.12,h-.118,.05),tint,.018)
	var tag:Label3D = town._text(root,text,p+Vector3.BACK*.143,PIXEL,false)
	_fit(tag,text,width,h)
	tag.shaded = false
	tag.modulate = BUTTER
	tag.outline_modulate = INK
	for side:float in [-1.,1.]:
		k.ball(root,p+Vector3(side*(width*.5-.116),0,.14),Vector3.ONE*.035,GOLD,6)
	return tag

func _fit(tag:Label3D,text:String,width:float,height:float) -> void:
	var letters := tag.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,tag.font_size)
	tag.pixel_size = minf((height-.14)/letters.y,(width-.37)/(letters.x+8.))
	tag.text = text

func lantern(root:Node3D,p:Vector3,scale:=1.,interior:=false) -> void:
	var glass := k.mat(GLASS,0,1.32) if interior else k.lantern(FLAME,2.7)
	k.cyl(root,p,.166*scale,.206*scale,.452*scale,glass,8)
	for i in 4:
		var radial := Vector3.BACK.rotated(Vector3.UP,i*PI*.5+PI*.25)
		k.rod(root,p+(radial*.161-Vector3.UP*.229)*scale,p+(radial*.204+Vector3.UP*.228)*scale,.018*scale,PINE,6)
	for side:float in [-1.,1.]:
		k.cyl(root,p+Vector3.UP*side*.241*scale,.226*scale,.227*scale,.093*scale,PINE,8)
		k.cyl(root,p+Vector3.UP*side*.191*scale,.211*scale,.202*scale,.033*scale,GOLD,8)
	k.cyl(root,p+Vector3.UP*.353*scale,.273*scale,.051*scale,.173*scale,BRONZE,8)
	k.ball(root,p+Vector3.DOWN*.314*scale,Vector3.ONE*.061*scale,GOLD,6)

func shield(root:Node3D,p:Vector3,r:float) -> void:
	# The registrar's compass rose. The lower two tails distinguish a
	# branch from an ordinary star, even in silhouette.
	for side:float in [-1.,1.]:
		k.box(root,p+Vector3(side*.34,-.79,0)*r,Vector3(.55,1.42,.075)*r,CORAL).rotation.z = side*.26
		k.box(root,p+Vector3(side*.47,-1.22,.054)*r,Vector3(.58,.097,.07)*r,GOLD).rotation.z = side*.26
	for spec in [[1.,0.,PINE],[.93,.061,GOLD],[.841,.122,NAVY]]:
		k.cyl(root,p+Vector3.BACK*spec[1]*r,r*spec[0],r*spec[0],r*.1,spec[2],8).rotation.x = PI*.5
	k.star(root,p+Vector3.BACK*.194*r,.76*r,GOLD)
	k.star(root,p+Vector3.BACK*.245*r,.49*r,BUTTER)
	for i in 4:
		k.ball(root,p+Vector3(.44,.44,.19).rotated(Vector3.BACK,i*PI*.5)*r,Vector3.ONE*.04*r,GOLD,6)

func bowl(root:Node3D,p:Vector3,r:float) -> void:
	k.cyl(root,p,.98*r,.98*r,.104*r,GOLD,16).rotation.x = PI*.5
	k.cyl(root,p+Vector3.BACK*.049*r,.89*r,.89*r,.104*r,TEAL,16).rotation.x = PI*.5
	var dish := k.cyl(root,p+Vector3(0,-.21,.144)*r,.282*r,.62*r,.38*r,BUTTER,10)
	dish.scale.z = .1
	k.box(root,p+Vector3(0,-.49,.149)*r,Vector3(.67,.072,.066)*r,GOLD)
	k.box(root,p+Vector3.BACK*.163*r,Vector3(1.35,.106,.069)*r,GOLD)
	for i in [-1,0,1]:
		for turn:float in [-1.,1.]:
			k.box(root,p+Vector3(i*.229,.33+.087*turn-abs(i)*.062,.161)*r,Vector3(.067,.228,.038)*r,BUTTER).rotation.z = turn*.45

func fish(root:Node3D,p:Vector3,scale:=1.,paint:=TEAL) -> void:
	k.ball(root,p,Vector3(.478,.215,.085)*scale,paint,12)
	k.ball(root,p+Vector3(-.018,-.116,.058)*scale,Vector3(.35,.071,.047)*scale,BUTTER,8)
	k.ball(root,p+Vector3(-.244,.05,.076)*scale,Vector3.ONE*.053*scale,INK,8)
	for s:float in [-1.,1.]:
		k.ball(root,p+Vector3(.463,.091*s,0)*scale,Vector3(.203,.079,.054)*scale,paint,8).rotation.z = s*.62
	for i in 3:
		k.box(root,p+Vector3(.028+.1*i,.048,.085)*scale,Vector3(.037,.169,.024)*scale,GOLD).rotation.z = .45

func wheel(root:Node3D,p:Vector3,r:float) -> void:
	for i in 12:
		var a := Vector3.UP.rotated(Vector3.BACK,i*PI/6.)
		var b := Vector3.UP.rotated(Vector3.BACK,(i+1)*PI/6.)
		k.rod(root,p+a*r*.81,p+b*r*.81,r*.083,BRONZE,6)
		if i%2==0:
			k.rod(root,p,p+a*r*1.1,r*.051,PINE,6)
			k.ball(root,p+a*r*1.1,Vector3.ONE*r*.089,GOLD,6)
	k.cyl(root,p,.221*r,.221*r,.16*r,GOLD,10).rotation.x = PI*.5
	k.star(root,p+Vector3.BACK*.097*r,.172*r,NAVY)
