extends "res://room_3d/local_craft.gd"
## Crownmere's public arcade. The market starts at the pie hatch and
## opens to the square. The reading room is under the violet cupola.
const IVORY := Color("ffedcb")
const MASON := Color("d59973")
const TILE := Color("403b86")
const INLAY := Color("9e5b96")
const IRIS := Color("843e79")
const INK_BLUE := Color("343167")
const JADE := Color("247563")
const TERRACOTTA := Color("ce6d37")
const VINE := Color("539848")
const WATER := Color("479eb6")
const COURT_PILLARS := [-4.783,-1.961,1.961,3.795]
const MARKET_PILLARS := [-2.068,1.685]
const APSE := 2.399
const MARKET := 1.628
const PIER := Vector3(.597,3.676,.597)
var type_head:Node3D
var sign:Node3D

func _style() -> void:
	plaster = IVORY
	stone = MASON
	walls = Color("e0a978") if kitchen else Color("965d73")
	rug = IRIS if kitchen else INK_BLUE
	braid = Color("ffc953") if kitchen else INLAY
	apron = IRIS
	fire_sign = "BAKE AT NOON"

func survey(base:Vector3,basis:Basis) -> void:
	var distance := MARKET if kitchen else APSE
	for spot:float in (MARKET_PILLARS if kitchen else COURT_PILLARS):
		solid(base,basis,Vector3(spot,0,distance),PIER)
	var roof := base+basis*Vector3(x,4.154,distance*.5)
	town.sight.box(town,roof,Vector3(span,.83,distance+.339))

func _column(root:Node3D,p:Vector3,height:float) -> void:
	k.cyl(root,p+Vector3.UP*height*.5,.253,.221,height,IVORY,10)
	for y:float in [.172,.49,height-.561,height-.301]:
		k.cyl(root,p+Vector3.UP*y,.346,.345,.183,IVORY if y>.31 else MASON,10)
		k.cyl(root,p+Vector3.UP*(y+.106),.351,.345,.043,GOLD,10)
	k.box(root,p+Vector3.UP*(height-.065),Vector3(.746,.173,.735),MASON,.037)

func _ivy(root:Node3D,p:Vector3,run:int) -> void:
	for j in run:
		var at := p+Vector3(.117*sin(3.*j+.433),-.234*j,.046)
		k.ball(root,at,Vector3(.262,.18,.211),JADE if j%3 else VINE,7).rotation.z = sin(j)
		if j%2 or j+1==run:
			for tip in 3:
				var q := at+Vector3(.059*tip,-.156-.128*tip,.116)
				k.ball(root,q,Vector3(.097,.159,.104),INLAY if tip<2 else IRIS,7)

func roof(front,root:Node3D) -> void:
	# Arcade over a vaulted bakery, terraced roof on the opposite side.
	var cornice := Vector3(span+.821,.285,site.depth+.617)
	k.box(root,center,cornice,MASON,.062)
	k.box(root,center+Vector3.UP*.221,cornice+Vector3(.186,0,.184),IVORY,.044)
	for i in 13:
		var p := center+Vector3((i-6)*span/12.,-.221,site.depth*.5+.131)
		k.box(root,p,Vector3(.214,.352,.329),IVORY,.049)
	if kitchen:
		var ridge := k.group(root,"Blue tile",center)
		ridge.rotation.y = PI*.5
		front._gable(ridge,Vector2(site.depth,span),2.424,TILE)
		# Three small round dormers.
		for i in 3:
			var p := Vector3(x+(i-1)*2.123,site.height+.774,-.781)
			k.cyl(root,p,.642,.642,1.384,IVORY,13).rotation.x = PI*.5
			k.cyl(root,p+Vector3.BACK*.684,.482,.482,.079,k.lantern(GLASS,1.506,true),12).rotation.x = PI*.5
			k.star(root,p+Vector3.BACK*.74,.384,IRIS,5)
		for d:float in [-1.,1.]:
			var p := Vector3(x+3.141*d,site.height+.413,.061)
			k.box(root,p,Vector3(.806,.464,.842),TERRACOTTA,.042)
			for i in [-1,0,1]:
				k.ball(root,p+Vector3(.162*i,.527,0),Vector3(.226,.561,.327),JADE if i%2 else GREEN,7).rotation.z = -.42*i
			_ivy(root,p+Vector3.BACK*.413,4)
	else:
		var dome := k.group(root,"Dome",center+Vector3.UP*.238)
		k.cyl(dome,Vector3.UP*.638,2.431,2.311,1.276,IVORY,16)
		k.cyl(dome,Vector3.UP*1.267,2.669,2.64,.284,GOLD,16)
		for i in 12:
			var p := Vector3.BACK.rotated(Vector3.UP,i*PI/6.)*2.384
			k.box(dome,p+Vector3.UP*.681,Vector3(.739,.89,.154),INK_BLUE).rotation.y = i*PI/6.
			var start := p+Vector3.UP*1.412
			for j in 5:
				var a := PI*.1*(j+1)
				var end := p*cos(a)+Vector3.UP*(1.411+sin(a)*2.36)
				k.rod(dome,start,end,.069,GOLD,7)
				start = end
		k.ball(dome,Vector3.UP*1.349,Vector3(2.396,2.4,2.396),TILE,18)
		k.cyl(dome,Vector3.UP*4.127,.304,.031,1.367,GOLD,8)
		k.star(dome,Vector3.UP*4.84,.591,k.lantern(GLASS,1.38),6)
		for d:float in [-1.,1.]:
			# Lift the row of blue windows above the walk.
			var edge:float = -site.left if d<0 else site.right
			var p := Vector3(edge*.719,site.height-.975,.269)
			front._window(root,p,1.005,1.388)
			arch(root,p+Vector3.UP*.43,.615,MASON,.174,.327)

func facade(front,root:Node3D) -> void:
	var row := MARKET_PILLARS if kitchen else COURT_PILLARS
	var height := 4.443 if kitchen else 4.647
	var z := MARKET if kitchen else APSE
	for i in row.size():
		var foot := Vector3(row[i],0,z)
		_column(root,foot,3.132)
		if i==0:
			continue
		var radius:float = (row[i]-row[i-1])*.5
		arch(root,foot+Vector3(-radius,height-radius,.01),radius,IVORY,.297,.526)
	# An open arcade with no beam in the coach or camera lane.
	for i in 3:
		var at := Vector3(x,height+(i-1)*.197,z*.5+.23)
		k.box(root,at,Vector3(span+.447-.098*i,.224,z+.609),[MASON,IVORY,TILE][i],.039)
	for d:float in [-1.,1.]:
		var edge:float = row[0] if d<0 else row[-1]
		_ivy(root,Vector3(edge,height+(.17 if kitchen else -.752),z+.529),5)
		lantern(root,Vector3(edge,2.281,z+.447))
	if kitchen:
		food_sign(root,height+.699,IRIS,z+.467)
		_pie(root,Vector3(site.right-.417,height+.684,z+.693),.653)
		front._window(root,Vector3(3.073,2.015,.077),2.42,1.773)
	else:
		guild_sign(root,height+.416,INK_BLUE,.836,z+.463)
		for d:float in [-1.,1.]:
			front._window(root,Vector3(d*3.086,2.183,.029),1.674,2.193)
			pennon(root,Vector3(d*3.1,3.436,.31),IRIS,1.827)

func _pie(root:Node3D,p:Vector3,r:float) -> void:
	var pie := k.group(root,"Crimped tart",p)
	pie.scale = Vector3.ONE*r
	k.cyl(pie,Vector3.ZERO,.811,.786,.177,BRONZE,14).rotation.x = PI*.5
	k.cyl(pie,Vector3.BACK*.099,.636,.639,.076,GOLD,14).rotation.x = PI*.5
	for i in 12:
		var around := Vector3.UP.rotated(Vector3.BACK,i*PI/6.)
		k.ball(pie,around*.708+Vector3.BACK*.133,Vector3(.187,.167,.106),HONEY,8)
		k.ball(pie,around*.407+Vector3.BACK*.161,Vector3(.097,.117,.059),JADE if i%2 else BUTTER,8)
	k.star(pie,Vector3.BACK*.193,.296,PAPER)

func court(root:Node3D) -> void:
	# A book points towards the door along the paved street.
	if not kitchen:
		var post := Vector3(site.right,3.716,1.282)
		k.rod(root,post,post+Vector3.FORWARD*1.271,.073,PINE)
		var bracket := k.group(root,"Books",post)
		bracket.rotation.y = PI*.5
		k.rod(bracket,Vector3.LEFT*.76,Vector3.RIGHT*.76,.073,PINE)
		pennon(bracket,Vector3.DOWN*.939,INK_BLUE,1.749)

# Bind one row per builder step and reuse it in the side and rear bays.
# Starting 45 unique bevelled spines on the first wall dominated the
# approach to Crownmere. Only the cover height and colour need to vary.
const ROWS := 5
const VOLUMES := 9
const HEIGHT := .408
const PITCH := .579
var folios:Array[Mesh] = []

func workshop(room:Node3D) -> Array[Callable]:
	var steps:Array[Callable] = []
	if not kitchen:
		for i in ROWS:
			steps.append(_bind_row.bind(room,i))
	return steps

func _bind_row(room:Node3D,i:int) -> void:
	var row := k.group(room,"Binder") as Node3D
	for j in VOLUMES:
		var paint:Color = [IRIS,JADE,GRAIN,TILE,TERRACOTTA][(i*2+j)%5]
		var height := HEIGHT+sin(7.*j+3.*i)*.087
		var spine := Vector3((j-4)*.241,height*.5+.047,.037)
		k.box(row,spine,Vector3(.228,HEIGHT,.411),paint,.012).scale.y = height/HEIGHT
		k.box(row,spine+Vector3(0,height*.139,.211),Vector3(.174,.033,.013),GOLD)
	folios.append(k.town_mesh(row))
	row.free()

func _shelf(root:Node3D,p:Vector3,n:int) -> void:
	var bookcase := k.group(root,"Books",p)
	var height := n*PITCH
	k.box(bookcase,Vector3.ZERO,Vector3(2.411,height,.181),PINE)
	for i in n:
		var beam := Vector3(0,i*PITCH-height*.5+.047,.277)
		k.box(bookcase,beam,Vector3(2.491,.087,.581),HAZEL,.017)
		k._piece(bookcase,beam,folios[i],null)
	for s:float in [-1.,1.]:
		k.box(bookcase,Vector3(1.196*s,0,.217),Vector3(.147,n*.583,.631),GRAIN)
	k.box(bookcase,Vector3(0,height*.5,.226),Vector3(2.716,.103,.708),HAZEL,.021)

const HAZEL := Color("884137")

func counter(root:Node3D,edge:float,height:float) -> void:
	# Twin arches carry the shop sign. The centre corbel stops at the
	# inscription so the cook and clerk have an uninterrupted view.
	var spring := height-.181
	var radius := edge*.5
	for side:float in [-1.,1.]:
		var pillar := k.group(root,"Arcade",Vector3(side*edge,1.,.167))
		pillar.scale = Vector3(.529,1.,.542)
		_column(pillar,Vector3.ZERO,spring-1.)
		arch(root,Vector3(side*radius,spring,-.177),radius,IVORY,.205,.311)
		k.box(root,Vector3(side*radius,spring+.375,-.223),Vector3(.849,.443,.162),INK_BLUE)
		k.star(root,Vector3(side*radius,spring+.585,-.031),.176,GOLD)
	k.box(root,Vector3(0,spring+.416,-.163),Vector3(.267,.496,.284),MASON)
	k.cyl(root,Vector3(0,spring+.537,-.167),.196,.19,.089,GOLD,9)

func rear(parent:Node3D) -> void:
	if kitchen:
		for s:float in [-1.,1.]:
			_pie(parent,Vector3(s*3.87,2.576,.312),.731)
		var pin := Vector3(0,2.161,.341)
		k.rod(parent,pin+Vector3.LEFT*1.573,pin+Vector3.RIGHT*1.573,.156,GRAIN)
		k.rod(parent,pin+Vector3.LEFT*1.083,pin+Vector3.RIGHT*1.083,.252,TWINE,11)
	else:
		# Ansel's folios in open bays below the name of the hall.
		_shelf(parent,Vector3(0,2.026,.109),4)
		for side:float in [-1.,1.]:
			var x := Sites.LIBRARY.x+side*Sites.LIBRARY.y*.25
			_shelf(parent,Vector3(x,2.242,.109),ROWS)
		for s:float in [-1.,1.]:
			_column(parent,Vector3(1.745*s,0,.294),3.43)

func return_wall(parent:Node3D,width:float,rear:bool) -> void:
	if not kitchen and rear:
		_shelf(parent,Vector3(0,2.965,.084),3)
	else:
		for s:float in [-1.,1.]:
			_column(parent,Vector3(s*(width*.5-.73),0,.06),4.211)
		if kitchen:
			_pie(parent,Vector3(0,2.586,.234),.96)
		else:
			shield(parent,Vector3(0,2.543,.174),.684)

func wall(parent:Node3D,side:float) -> void:
	if kitchen:
		if side<0:
			var rail := Vector3(0,3.865,.284)
			k.rod(parent,rail+Vector3.LEFT*1.277,rail+Vector3.RIGHT*1.277,.081,HAZEL)
			sign = k.group(parent,"Cake plate",rail)
			sign.set_meta(&"animated",true)
			for d:float in [-1.,1.]:
				k.rod(sign,Vector3.RIGHT*d*.513,Vector3(d*.464,-1.039,.01),.032,TWINE,6)
			_pie(sign,Vector3.DOWN*1.551,1.219)
			k.batch_town(sign)
		else:
			for j in 3:
				var p := Vector3(0,1.157+j*.911,.264)
				k.box(parent,p,Vector3(2.577,.163,.561),HAZEL,.019)
				for i in range(-1,2):
					_tart(parent,p+Vector3(i*.829,.093,.116),.741)
	else:
		_shelf(parent,Vector3(0,2.24,.114),ROWS)
		board(parent,Vector3(0,3.837,.387),"COASTAL CHARTS" if side<0 else "FIELD NOTES",2.66,.483,rug)
		for s:float in [-1.,1.]:
			_column(parent,Vector3(s*1.591,0,.197),3.891)

func _tart(parent:Node3D,p:Vector3,m:float) -> void:
	var tin := k.group(parent,"Tart",p)
	tin.scale = Vector3.ONE*m
	k.cyl(tin,Vector3.UP*.108,.36,.439,.217,ROCK,12)
	k.cyl(tin,Vector3.UP*.257,.438,.395,.123,HONEY,12)
	k.ball(tin,Vector3.UP*.32,Vector3(.413,.121,.413),BUTTER,9)
	for i in range(-1,2):
		k.box(tin,Vector3(i*.182,.436-.031*abs(i),.011),Vector3(.066,.024,.322),TERRACOTTA).rotation.y = .348

const ROCK := Color("534356")

func chart(top:Node3D) -> void:
	k.box(top,Vector3.UP*.031,Vector3(1.752,.065,3.498),IVORY)
	for i in range(-1,2):
		var p := Vector3(i*.497,.094,-.277)
		k.box(top,p,Vector3(.327,.032,2.857),WATER if i==0 else MASON)
		for j in 4:
			if i:
				k.box(top,p+Vector3(.107*signf(i),.091,j*.656-.919),Vector3(.27,.168,.376),IVORY)
				k.box(top,p+Vector3(.107*signf(i),.179,j*.656-.919),Vector3(.292,.054,.426),TILE)
	for z:float in [-.914,.452]:
		arch(top,Vector3(0,.084,z),.436,TERRACOTTA,.082,.237)
		k.box(top,Vector3(0,.603,z),Vector3(1.151,.102,.26),INK_BLUE)
	k.star(top,Vector3(0,.137,1.297),.211,TILE,6).rotation.x = PI*.5
	board(top,Vector3(0,-.27,1.976),"OLD COURT",1.67,.457)

func crew(top:Node3D) -> void:
	var press := k.group(top,"Printing frame",Vector3.FORWARD*1.019)
	k.box(press,Vector3.UP*.107,Vector3(1.45,.214,1.47),HAZEL,.073)
	k.box(press,Vector3.UP*.257,Vector3(1.064,.109,.947),PAPER)
	for d:float in [-1.,1.]:
		k.box(press,Vector3(d*.694,.791,0),Vector3(.154,1.582,.231),PINE)
	k.box(press,Vector3.UP*1.438,Vector3(1.656,.229,.29),HAZEL)
	type_head = k.group(press,"Platen",Vector3.UP*.814)
	type_head.set_meta(&"animated",true)
	k.cyl(type_head,Vector3.UP*.54,.118,.118,1.066,BRONZE,7)
	k.rod(type_head,Vector3(-.496,1.031,0),Vector3(.496,1.031,0),.059,PINE,6)
	k.box(type_head,Vector3.ZERO,Vector3(1.174,.122,1.054),INK_BLUE,.036)
	k.batch_town(type_head)
	book(top,Vector3(0,0,.66),INK_BLUE,1.195,-.226)
	for i in range(-1,2):
		var p := Vector3(0,.111,1.623+i*.246)
		k.rod(top,p+Vector3.LEFT*.729,p+Vector3.RIGHT*.729,.113,PAPER,9)
		k.rod(top,p+Vector3.LEFT*.141,p+Vector3.RIGHT*.141,.124,IRIS,9)

func stores(root:Node3D) -> void:
	k.box(root,Vector3(0,.673,-.008),Vector3(3.472,1.346,.892),IRIS,.044)
	for s:float in [-1.,1.]:
		k.box(root,Vector3(.815*s,.748,.445),Vector3(1.529,.956,.076),TERRACOTTA,.026)
		k.star(root,Vector3(.815*s,.716,.516),.288,INLAY)
		var post := Vector3(s*1.721,0,.203)
		k.cyl(root,post+Vector3.UP*1.44,.148,.122,2.88,IVORY,9)
		for h in [.21,1.209,2.76]:
			k.cyl(root,post+Vector3.UP*h,.193,.19,.127,INLAY,10)
	for h in [1.303,2.079]:
		shelf(root,h,INLAY)
		for i in range(-1,2):
			_tart(root,Vector3(i*.948,h,0),1.01)
	shelf(root,RACK_TOP,IVORY)

func rack(root:Node3D,p:Vector3) -> void:
	for i in range(-1,2):
		_tart(root,p+Vector3.RIGHT*i*1.011,1.139)

func hearth(parent:Node3D,baking:Node3D) -> void:
	arch(parent,Vector3(0,2.681,.481),.889,MASON,.237,.417)
	k.cyl(parent,Vector3(0,2.653,.486),.817,.817,.135,INK,16).rotation.x = PI*.5
	for i in range(-1,2):
		_tart(baking,Vector3(i*.513,2.332,.729),.574)
	board(parent,Vector3(0,3.76,.471),"PIE ROOM",2.326,.454,rug)

func flooring(inn,root:Node3D,mat:ShaderMaterial) -> void:
	mat.set_shader_parameter("oak",Color("c9886a") if kitchen else Color("a26a69"))
	mat.set_shader_parameter("course",.702)
	mat.set_shader_parameter("length_m",.701)
	inn._rug(root,Vector3.BACK*1.143,Vector2(3.613,10.632),rug)
	if kitchen:
		inn._rug(root,Vector3(-5.046,0,.366),Vector2(5.933,9.363),braid)
		inn._rug(root,Vector3(7.361,0,.366),Vector2(7.562,9.363),braid)

func advance(seconds:float) -> void:
	if type_head:
		type_head.position.y = .387+.421*pow(.5+.5*sin(seconds*1.688),.727)
	if sign:
		sign.rotation.z = .082*sin(seconds*1.644)
