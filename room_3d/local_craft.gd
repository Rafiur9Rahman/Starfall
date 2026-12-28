extends "res://room_3d/public_craft.gd"
## Shared sign shop and joinery for the road towns. All distances are
## local to the public door. No local artist owns a gameplay service.
const Sites := preload("res://room_3d/branch_sites.gd")
const HONEY := Color("f5ac3c")
const PAPER := Color("ffedc4")
const TWINE := Color("c78b52")
const GREEN := Color("418355")
const RED := Color("ba3c37")
const STONE := Color("71647b")
const GRAIN := Color("8b4f36")
const BLEACHED := Color("ffdeab")
const DARK := Color("342337")
const GUILD := "ADVENTURERS’ GUILD"
var id:String
var name:String
var kitchen:bool
var site:Dictionary
var span:float
var x:float
var center:Vector3
var plaster:Color
var stone:Color
var walls:Color
var rug:Color
var braid:Color
var apron := PAPER
var dish:String
var fire_sign:String

func start(place,address:String) -> void:
	use(place)
	id = address
	name = town.Shops.NAMES[id]
	kitchen = id in Sites.KITCHENS
	site = Sites.SITES[id]
	span = site.left+site.right
	x = (site.right-site.left)*.5
	center = Vector3(x,site.height,-site.depth*.5)
	stone = STONE
	_style()

func _style() -> void:
	pass

# A crest high enough to see over the market crowd, a name above the
# lintel and warm lamps at handle level are common to all Guild offices.
func guild_sign(root:Node3D,y:float,colour:Color,radius:=.86,z:=.253) -> void:
	board(root,Vector3(x,y,z),name.to_upper(),span-.35,.857)
	board(root,Vector3(x,y-.69,z+.051),GUILD,span-1.12,.539,colour)
	shield(root,Vector3(x,y+radius*1.6+.54,z+.064),radius)

func food_sign(root:Node3D,y:float,colour:Color,z:=.24) -> void:
	board(root,Vector3(x,y,z),name.to_upper(),span-2.,.926,colour)
	bowl(root,Vector3(-site.left+.56,y,z+.029),.668)
	board(root,Vector3(0,3.083,.258),"DINE IN",1.59,.374)

func poles(root:Node3D,at:Vector3,height:float,paint:Color,size:=.277) -> void:
	k.box(root,at+Vector3.UP*height*.5,Vector3(size,height,size),paint,.026)
	for y:float in [.13,.64,height-.19]:
		k.box(root,at+Vector3.UP*y,Vector3(size*1.23,.163,size*1.23),BRONZE,.028)
	k.box(root,at+Vector3.UP*.373,Vector3(size*1.26,.683,size*1.26),stone,.048)

func pennants(root:Node3D,a:Vector3,b:Vector3,dip:float,colours:Array,n:int) -> void:
	var last := a
	for i in n:
		var t := (i+1.)/n
		var tip := a.lerp(b,t)-Vector3.UP*dip*sin(t*PI)
		k.rod(root,last,tip,.021,PINE,5)
		var flag := k.group(root,"Festival cloth",last.lerp(tip,.5))
		flag.rotation.y = -atan2(tip.z-last.z,tip.x-last.x)
		var width := minf(.66,tip.distance_to(last)*.74)
		var cloth:Color = colours[i%colours.size()]
		k.box(flag,Vector3.DOWN*.232,Vector3(width,.477,.047),cloth)
		k.box(flag,Vector3.DOWN*.462,Vector3(width*.691,width*.691,.039),cloth).rotation.z = PI*.25
		k.star(flag,Vector3(0,-.257,.033),width*.24,BUTTER)
		last = tip

# An open account, with the last line ruled through and a wax token.
func book(parent:Node3D,p:Vector3,colour:Color,scale:=1.,turn:=0.) -> void:
	var root := k.group(parent,"Ledger",p)
	root.rotation.y = turn
	root.scale = Vector3.ONE*scale
	k.box(root,Vector3.UP*.038,Vector3(1.37,.076,.912),colour,.029)
	for s:float in [-1.,1.]:
		var page := k.group(root,"Paper",Vector3(.308*s,.128,0))
		page.rotation.z = s*.093
		k.box(page,Vector3.ZERO,Vector3(.62,.116,.823),PAPER,.022)
		for line in 5:
			k.box(page,Vector3(-.034,.061,(line-2.4)*.123),Vector3(.422 if line<4 else .196,.008,.029),GRAIN)
	k.cyl(root,Vector3(.52,.243,.27),.082,.082,.045,RED,8)

func pennon(root:Node3D,p:Vector3,color:Color,h:=1.74) -> void:
	k.rod(root,p+Vector3(-.77,h*.5,0),p+Vector3(.77,h*.5,0),.056,GOLD,7)
	k.box(root,p,Vector3(1.08,h,.091),color)
	for s:float in [-1.,1.]:
		k.box(root,p+Vector3(.457*s,0,.059),Vector3(.047,h-.07,.029),GOLD)
	k.star(root,p+Vector3.BACK*.059,.363,GOLD)

func arch(root:Node3D,at:Vector3,r:float,paint:Color,thickness:float,depth:float) -> void:
	const JOINTS := 13
	for i in JOINTS:
		var a := (i+.5)*PI/JOINTS
		var key := i==JOINTS/2
		var p := at+Vector3(cos(a),sin(a),0)*r
		var width := 2.*(r+thickness*.41)*sin(.5*PI/JOINTS)
		k.box(root,p,Vector3(width,thickness*(1.21 if key else 1.),depth+(.06 if key else 0.)),GOLD if key else paint,.019).rotation.z = a+PI*.5

# Bind the notice and service faces to the permanent, tested fixtures.
# Small mechanical details in a visited room can use the same local clock.
# The larder stays in its 3.74 × 1 m collision footprint. Its top is
# also the local display shelf, 2.953 m above the floor.
const RACK_TOP := 2.953
func shelf(root:Node3D,level:float,stain:Color,span:=3.713) -> void:
	k.box(root,Vector3(0,level-.064,0),Vector3(span,.128,.954),stain,.02)

func rack(root:Node3D,p:Vector3) -> void:
	for i in 3:
		var label := p+Vector3.RIGHT*(i-1)*.86
		k.cyl(root,label+Vector3.UP*.137,.209,.238,.274,TWINE,7)
		k.cyl(root,label+Vector3.UP*.258,.213,.219,.095,rug,7)

# Boundary props do not have to be loaded for collisions. All furniture
# in a court uses the orientation of its public door, not the desk.
func survey(_base:Vector3,_basis:Basis) -> void:
	pass

func solid(base:Vector3,basis:Basis,foot:Vector3,size:Vector3) -> void:
	var body:StaticBody3D = town._block(town,size)
	body.position = base+basis*foot
	body.set_meta(&"resume_at",Sites.step(id))

func court(_root:Node3D) -> void:
	pass

func flooring(inn,root:Node3D,_mat:ShaderMaterial) -> void:
	inn._rug(root,Vector3.BACK*.82,Vector2(3.39,11.86),rug)

func advance(_seconds:float) -> void:
	pass
