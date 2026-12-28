extends "res://room_3d/local_craft.gd"
## Star Pier. Work from the tied corners of the canvas rather than
## stretching a gable over the stage. The porch lanterns follow the
## village lamps. The festival canopy still belongs to Lark and Elsie.
const SAPPHIRE := Color("23408a")
const SEA := Color("0c7f95")
const SHALLOW := Color("46c7be")
const REEF := Color("ca375b")
const SUNSET := Color("ff7339")
const LIME := Color("aed647")
const SAND := Color("f6d59b")
const DECK := Color("9e5540")
const ROPE := Color("d9a967")
const FABRIC := Color("fff3d9")
const PALM := Color("196351")
const PORTS := [-2.531,2.484]
const EDGE := Vector3(.342,3.611,.342)
const PORCH := 1.936
const STAGE := 2.198
const LIFT := 2.976
const YARDARM := 3.571
const MAST_HEIGHT := 6.067
var vane:Node3D
var jewel:Node3D

func _style() -> void:
	plaster = SHALLOW if kitchen else SAPPHIRE
	stone = DECK
	walls = SEA if kitchen else Color("265071")
	rug = REEF if kitchen else SEA
	braid = SAND if kitchen else SUNSET
	apron = SUNSET
	fire_sign = "LIME & SEA SALT"

func survey(base:Vector3,basis:Basis) -> void:
	var d := STAGE if kitchen else PORCH
	for side:float in PORTS:
		solid(base,basis,Vector3(side,0,d),EDGE)
	town.sight.box(town,base+basis*Vector3(x,3.726,d*.57),Vector3(span+.367,1.053,d+.551))

# A little slack between each rib leaves a separate shadow on each seam.
func _cloth(root:Node3D,a:Vector3,b:Vector3,w:float,paint:Color) -> void:
	var panel := k.box(root,(a+b)*.5,Vector3(a.distance_to(b)+.028,.097,w),paint)
	panel.rotation.z = atan2(b.y-a.y,b.x-a.x)

func _lateen(root:Node3D,base:Vector3,scale:float,hue:Color) -> void:
	var sail := k.group(root,"Lateen",base)
	sail.scale = Vector3.ONE*scale
	k.rod(sail,Vector3.DOWN*.65,Vector3.UP*3.267,.089,PINE)
	var luff := Vector3(1.637,.338,.082)
	var peak := Vector3(-.393,3.357,.082)
	k.rod(sail,luff,peak,.066,ROPE)
	var clew := Vector3(-1.94,.056,.082)
	k.rod(sail,luff,clew,.068,PINE)
	for i in 11:
		var t := (i+.5)/11.
		var p := peak.lerp(clew,t)
		var q := peak.lerp(luff,t)
		var mid := (p+q)*.5+Vector3.BACK*(.063+.154*sin(t*PI))
		var slat := k.box(sail,mid,Vector3(p.distance_to(q)+.041,.312,.078),hue if i in [3,4,9] else FABRIC)
		slat.rotation.z = atan2(q.y-p.y,q.x-p.x)
	k.star(sail,Vector3(-.337,1.022,.37),.47,hue,5)
	k.ball(sail,peak,Vector3.ONE*.137,GOLD,8)

func roof(_front,root:Node3D) -> void:
	var top := k.group(root,"Weather deck",center+Vector3.UP*.121)
	var depth:float = site.depth+.918
	var length := span+1.029
	var end := depth*.5
	k.box(top,Vector3.ZERO,Vector3(length,.268,depth),GRAIN,.036)
	for z:float in [-end,end]:
		k.box(top,Vector3.BACK*z+Vector3.UP*.036,Vector3(length+.068,.252,.113),GOLD,.026)
		for side:float in [-1.,1.]:
			var p := Vector3((length*.5-.397)*side,0,z)
			var h := YARDARM if kitchen else 1.127
			k.rod(top,p,p+Vector3.UP*h,.107,PINE)
			k.ball(top,p+Vector3.UP*h,Vector3.ONE*.163,GOLD,8)
	if kitchen:
		# Tall square rig over the players' entrance, lower at the rear.
		for edge:float in [-1.,1.]:
			var width := (length-.779)*.5
			var last := Vector3(0,.511,.0)
			for i in 6:
				var t := float(i+1)/6.
				var p := Vector3(edge*t*width,LIFT*t*t+.511,0.)
				_cloth(top,last,p,depth,FABRIC if i%3 else SUNSET)
				for z:float in [-end,end]:
					var edge_z := Vector3.BACK*z
					k.rod(top,last+edge_z,p+edge_z,.057,REEF)
				last = p
			var pole := Vector3(width*edge,3.464,0.)
			k.rod(top,pole+Vector3.FORWARD*end,pole+Vector3.BACK*end,.086,PINE)
			k.rod(top,Vector3.ZERO,pole+Vector3.BACK*end,.04,ROPE)
		_lateen(top,Vector3(0,1.452,.67),1.226,REEF)
		for i in 2:
			var side := 1. if i else -1.
			k.rod(top,Vector3(0,4.811,.68),Vector3(side*length*.45,3.444,-end),.049,ROPE,6)
	else:
		# A light cupola with a telescope deck and two small side sails.
		var deck := k.group(top,"Observatory",Vector3.UP*.232)
		for side:float in [-1.,1.]:
			var little := k.group(top,"Gaff",Vector3(side*2.941,.928,.682))
			little.rotation.y = side*PI*.345
			_lateen(little,Vector3.ZERO,.964,SHALLOW if side>0 else SUNSET)
			k.rod(top,Vector3(-length*.446,.816,side*end),Vector3(length*.446,.816,side*end),.062,ROPE)
		k.cyl(deck,Vector3.UP*.411,2.134,1.898,1.134,DECK,12)
		k.cyl(deck,Vector3.UP*.964,2.143,2.143,.188,GOLD,12)
		k.cyl(deck,Vector3.UP*1.921,1.789,1.657,1.972,k.lantern(GLASS,1.05,true),12)
		for i in 12:
			var bearing := Vector3.BACK.rotated(Vector3.UP,i*PI/6.)
			k.rod(deck,bearing*1.842+Vector3.UP,bearing*1.763+Vector3.UP*3.029,.126,PINE,7)
		k.cyl(deck,Vector3.UP*3.019,2.061,2.061,.223,INK,12)
		k.cyl(deck,Vector3.UP*3.576,2.361,1.065,1.138,SEA,12)
		k.cyl(deck,Vector3.UP*4.338,1.069,.359,.418,SUNSET,12)
		k.rod(deck,Vector3.UP*4.126,Vector3.UP*MAST_HEIGHT,.076,BRONZE)
		var north := Vector3.UP*(MAST_HEIGHT-.37)
		k.star(deck,north,.764,k.lantern(FLAME,1.27),4)
		k.star(deck,north,.746,k.lantern(FLAME,1.27),4).rotation.y = PI*.5

func facade(front,root:Node3D) -> void:
	var depth := STAGE if kitchen else PORCH
	var top := Vector3.UP*3.817
	for i in PORTS.size():
		var p := Vector3(PORTS[i],0,depth)
		poles(root,p,4.137,DECK)
		for y in [.83,.926,3.219,3.315]:
			k.cyl(root,p+Vector3.UP*y,.231,.231,.061,ROPE,10)
		k.rod(root,p+Vector3.UP*2.491,Vector3(p.x,3.82,0),.089,PINE)
		var w := Vector3(p.x,1.936,.127)
		front._window(root,w,1.426,1.79)
		var joint := p+top
		for s:float in [-1.,1.]:
			k.rod(root,joint+Vector3.DOWN*.838,joint+Vector3.RIGHT*s*.698,.067,BRONZE,6)
		if not kitchen:
			lantern(root,p+Vector3(0,2.273,.429),1.426)
	if kitchen:
		var face := depth+.371
		food_sign(root,4.672,REEF,face)
		for side:float in PORTS:
			k.rod(root,Vector3(side,4.017,depth),Vector3(side,4.563,face-.076),.083,PINE)
			k.rod(root,Vector3(side,4.739,0.),Vector3(side,4.625,face-.076),.068,PINE)
		# Two laterally held patches of cloth. The stage runs parallel
		# to the festival walk with no lip across the player path.
		var length := span+.244
		for i in 13:
			var w := length/13.
			var edge := x+(i-6)*w
			var hue:Color = [FABRIC,SEA,SHALLOW,SEA][i%4]
			var awning := Vector3(edge,3.642,depth*.5+.109)
			k.box(root,awning,Vector3(w+.011,.095,depth+.279),hue).rotation.x = -.146
			k.ball(root,Vector3(edge,3.769,depth+.23),Vector3(w*.517,.268,.061),hue,9)
		var yard := Vector3(x,6.412,1.097)
		for d:float in [-1.,1.]:
			k.rod(root,Vector3(x+span*.476*d,5.21,.211),yard+Vector3.RIGHT*span*.5*d,.061,PINE)
		pennants(root,yard-Vector3.RIGHT*span*.5,yard+Vector3.RIGHT*span*.5,.237,[SEA,REEF,SUNSET],12)
		_lime(root,Vector3(site.right-.47,4.672,face+.094),.416)
	else:
		guild_sign(root,4.894,INK,.884,depth+.286)
		for i in 7:
			var p := Vector3(x+(i-3)*1.217,3.809,depth*.5)
			k.box(root,p,Vector3(1.221,.171,depth+.417),SEA if i%2 else TEAL).rotation.x = .062
		for side:float in [-1.,1.]:
			var p := Vector3(x+(span*.5-.31)*side,3.76,depth)
			k.rod(root,p,p+Vector3.FORWARD*depth,.107,PINE)
			k.rod(root,p,p+Vector3(.0,1.641,-depth),.031,TWINE)
			k.rod(root,p,p+Vector3.DOWN*.466,.038,TWINE)
			lantern(root,p+Vector3.DOWN*.802,1.178)
	k.box(root,top+Vector3(x,0,depth),Vector3(span+.532,.237,.223),PINE,.044)

func _lime(parent:Node3D,p:Vector3,r:float) -> void:
	var fruit := k.group(parent,"Lime",p)
	fruit.scale = Vector3.ONE*r
	for a in [[1.,0.,PALM],[.887,.041,FABRIC],[.799,.076,LIME]]:
		k.cyl(fruit,Vector3.BACK*a[1],a[0],a[0],.153,a[2],18).rotation.x = PI*.5
	for i in 7:
		var tip := Vector3.UP.rotated(Vector3.BACK,i*TAU/7.)
		k.rod(fruit,Vector3.BACK*.146,Vector3.BACK*.146+tip*.838,.038,BUTTER,5)

func court(root:Node3D) -> void:
	if kitchen:
		# Two copper pulleys and the ropes that tension the outer shade.
		for side:float in PORTS:
			var p := Vector3(side,3.359,STAGE+.143)
			k.cyl(root,p,.209,.209,.127,BRONZE,11).rotation.x = PI*.5
			k.cyl(root,p+Vector3.BACK*.079,.098,.098,.069,GOLD,9).rotation.x = PI*.5
			for sign_x:float in [-1.,1.]:
				var tip := p+Vector3.RIGHT*sign_x*.158
				k.rod(root,tip,tip+Vector3.DOWN*2.445,.031,ROPE,5)
			lantern(root,p+Vector3(0,-1.169,.15),.874)
	else:
		var deck := Vector3(x,3.926,0.)
		k.rod(root,deck,deck+Vector3(0,2.488,PORCH),.065,ROPE)
		k.rod(root,deck+Vector3.UP*1.44,deck+Vector3(0,2.488,PORCH),.067,PINE)

func counter(root:Node3D,edge:float,height:float) -> void:
	# Rippling seams over the counter echo the slope of Star Pier.
	var hoop := SUNSET if kitchen else REEF
	for s:float in [-1.,1.]:
		var foot := Vector3(edge*s,1.,.052)
		var mast := Vector3(foot.x,height+.964,-.074)
		k.rod(root,foot,mast,.112,DECK,8)
		k.ball(root,mast,Vector3.ONE*.161,GOLD,9)
		for i in 3:
			k.cyl(root,foot+Vector3.UP*(.211+i*.079),.139,.137,.068,ROPE,8)
		var last := Vector3(0,height+.334,-.067)
		for i in range(1,6):
			var t := i*.2
			var p := Vector3(mast.x*t,height+.334+.577*t*t,mast.z)
			_cloth(root,last,p,.994,hoop if i==3 else FABRIC)
			k.rod(root,last+Vector3.BACK*.497,p+Vector3.BACK*.497,.048,hoop,6)
			last = p
		if not kitchen:
			var tie := mast+Vector3(.32*s,-.293,.077)
			k.rod(root,mast,tie,.048,ROPE,7)
			lantern(root,tie-Vector3.UP*.277,.72,true)

func rear(parent:Node3D) -> void:
	if kitchen:
		for side:float in [-1.,1.]:
			pennon(parent,Vector3(side*3.731,3.812,.216),REEF,1.876)
			_lime(parent,Vector3(side*3.731,3.155,.321),.412)
	else:
		# Signal flags spelling out the watch above the registrar.
		pennants(parent,Vector3(-2.356,3.351,.51),Vector3(2.213,3.351,.51),.263,[SHALLOW,SUNSET,SAND,REEF],9)

func return_wall(parent:Node3D,width:float,rear:bool) -> void:
	if rear:
		_lateen(parent,Vector3(.077,1.767,.237),.673,SUNSET if kitchen else SHALLOW)
		return
	var p := Vector3(0,2.59,.207)
	var r := width*.267
	for i in 8:
		var ray := Vector3.UP.rotated(Vector3.BACK,i*TAU/8.)
		k.rod(parent,p,p+ray*r,.031,ROPE,7)
		k.ball(parent,p+ray*r,Vector3.ONE*.071,GOLD,7)
	k.star(parent,p+Vector3.BACK*.041,r*.783,FABRIC,8)
	k.star(parent,p+Vector3.BACK*.116,r*.491,SUNSET,4)

func wall(parent:Node3D,side:float) -> void:
	var p := Vector3(0,2.383,.197)
	if kitchen and side>0.:
		# The stage hands hang drum skins and a pair of hammers at the hatch.
		for i in 3:
			var at := p+Vector3((i-1)*.951,-.517+1.231*(i%2),0)
			k.cyl(parent,at,.683,.694,.261,DECK,12).rotation.x = PI*.5
			k.cyl(parent,at+Vector3.BACK*.141,.558,.548,.085,FABRIC,12).rotation.x = PI*.5
			k.star(parent,at+Vector3.BACK*.19,.396,REEF if i==1 else TEAL,5)
			for j in 8:
				var pt := Vector3.UP.rotated(Vector3.BACK,j*TAU/8.)*.616
				k.ball(parent,at+pt+Vector3.BACK*.133,Vector3.ONE*.05,BRONZE,6)
		for d:float in [-1.,1.]:
			var end := p+Vector3(.946*d,.666,.159)
			k.rod(parent,end,end+Vector3(.564*d,.76,0),.062,ROPE)
			k.ball(parent,end,Vector3.ONE*.169,BRONZE,8)
		return
	if kitchen:
		var hook := p+Vector3.UP*1.601
		k.rod(parent,hook+Vector3.FORWARD*.196,hook+Vector3.BACK*.199,.103,BRONZE,7)
		jewel = k.group(parent,"Hanging lime",hook+Vector3.BACK*.146)
		jewel.set_meta(&"animated",true)
		for d:float in [-1.,1.]:
			k.rod(jewel,Vector3.ZERO,Vector3(.76*d,-1.472,0),.054,ROPE)
		_lime(jewel,Vector3.DOWN*1.469,1.028)
		k.batch_town(jewel)
		board(parent,p+Vector3.DOWN*1.412,"STAR PIER",2.64,.484,REEF)
	elif side<0.:
		# The hanging marks indicate the phases of the tide.
		k.box(parent,p,Vector3(3.25,3.226,.117),INK,.061)
		for i in 7:
			var at := p+Vector3(-1.291+i*.426,cos(i*PI/3.)*.517,.078)
			k.cyl(parent,at,.191,.191,.042,GLASS,11).rotation.x = PI*.5
			if i!=3:
				k.cyl(parent,at+Vector3(.094*(i%4)*signf(i-3),0,.041),.174,.174,.054,INK,11).rotation.x = PI*.5
			k.star(parent,p+Vector3(at.x,.856+.191*sin(i*1.637),.113),.118,GOLD)
		board(parent,p+Vector3(0,-1.073,.101),"ISLAND TIDES",2.82,.497,SEA)
	else:
		_lateen(parent,p+Vector3(0,-.841,.084),.711,SUNSET)
		for i in 5:
			var hull := p+Vector3(0,-.802-i*.118,.234)
			k.box(parent,hull,Vector3(2.876-i*.312,.114,.261),GOLD if i==0 else DECK,.027)
		for sign_x:float in [-1.,1.]:
			fish(parent,p+Vector3(sign_x*.987,-1.462,.213),.52,SHALLOW)

func _boat(deck:Node3D,p:Vector3,turn:float,colour:Color) -> void:
	var boat := k.group(deck,"Coaster",p)
	boat.rotation.y = turn
	k.ball(boat,Vector3.ZERO,Vector3(.42,.119,.193),DECK,8)
	_lateen(boat,Vector3.UP*.112,.183,colour)

func chart(top:Node3D) -> void:
	k.box(top,Vector3.UP*.068,Vector3(1.83,.123,3.437),SEA,.047)
	for i in 5:
		var p := Vector3(.409*cos(i*1.86),.124,(i-2)*.687)
		var r := .242+.061*(i%2)
		k.cyl(top,p,r+.045,r,.148,SAND,7)
		k.cyl(top,p+Vector3.UP*.089,r,.123,.107,PALM,7)
		k.star(top,p+Vector3.UP*.147,.13,GLASS).rotation.x = PI*.5
	for i in 17:
		var p := Vector3(.251*sin((i-8)*.619),.141,(i-8)*.198)
		k.ball(top,p,Vector3.ONE*.047,GOLD,6)
	_boat(top,Vector3(.252,.224,.779),.678,REEF)
	_boat(top,Vector3(-.447,.217,-.694),-.592,SHALLOW)
	board(top,Vector3(0,-.267,1.961),"ISLAND STEPS",1.936,.441,INK)

func crew(top:Node3D) -> void:
	# Turn the sighting glass over the open log, clear of seated players.
	var p := Vector3.FORWARD*.728
	for i in 3:
		k.rod(top,p+Vector3.BACK.rotated(Vector3.UP,i*TAU/3.)*.55,p+Vector3.UP*.712,.061,DECK)
	vane = k.group(top,"Telescope",p+Vector3.UP*.719)
	vane.set_meta(&"animated",true)
	k.ball(vane,Vector3.ZERO,Vector3.ONE*.189,BRONZE,9)
	var tube := k.group(vane,"Lens",Vector3.UP*.303)
	tube.rotation.z = -1.206
	for i in 4:
		var at := Vector3.UP*((i-1.5)*.364)
		var r := .138+.046*i
		k.cyl(tube,at,r,r,.376,INK,9)
		k.cyl(tube,at+Vector3.UP*.17,r+.031,r+.031,.052,GOLD,9)
	k.cyl(tube,Vector3.UP*.749,.263,.255,.032,SHALLOW,10)
	k.batch_town(vane)
	book(top,Vector3(0,0,.816),REEF,1.041,.073)

func stores(root:Node3D) -> void:
	# The pantry is a suspended pair of fruit trays over rice hampers.
	for hand:float in [-1.,1.]:
		var p := Vector3(hand*1.699,0,0)
		k.cyl(root,p+Vector3.UP*1.46,.133,.111,2.92,DECK,9)
		for z in [-.389,.389]:
			var root_at := Vector3(hand*1.548,1.088,z)
			k.rod(root,root_at,p+Vector3.UP*2.893,.042,ROPE,6)
			k.cyl(root,root_at,.102,.106,.132,SUNSET,7)
	for i in range(-1,2):
		var p := Vector3(i*1.019,0,0)
		k.cyl(root,p+Vector3.UP*.41,.392,.467,.805,ROPE,12)
		for y in [.086,.211,.437,.672,.768]:
			k.cyl(root,p+Vector3.UP*y,.411+.094*y,.412+.094*y,.048,DECK,12)
		k.ball(root,p+Vector3.UP*.792,Vector3(.427,.151,.417),FABRIC,9)
	for h in [1.19,2.069]:
		shelf(root,h,SEA,3.324)
		for i in range(-3,4):
			k.ball(root,Vector3(i*.43,h+.189,0),Vector3(.198,.187,.221),LIME if i%2 else SUNSET,9)
		k.rod(root,Vector3(-1.542,h+.171,.297),Vector3(1.542,h+.171,.297),.038,ROPE)
	shelf(root,RACK_TOP,DECK)

func rack(root:Node3D,p:Vector3) -> void:
	for i in range(-1,2):
		var bowl_at := p+Vector3.RIGHT*i*1.018
		k.cyl(root,bowl_at+Vector3.UP*.217,.291,.457,.391,DECK,9)
		k.cyl(root,bowl_at+Vector3.UP*.391,.474,.477,.086,SHALLOW,9)
		for j in 4:
			var tip := Vector3.BACK.rotated(Vector3.UP,j*TAU/4.)*.248
			k.ball(root,bowl_at+tip+Vector3.UP*.476,Vector3(.168,.155,.139),LIME if i else SUNSET,8)
		k.ball(root,bowl_at+Vector3.UP*.512,Vector3(.221,.171,.16),SUNSET if i else LIME,8)

func flooring(inn,room:Node3D,mat:ShaderMaterial) -> void:
	mat.set_shader_parameter("oak",Color("c48557") if kitchen else Color("894047"))
	mat.set_shader_parameter("course",.304)
	mat.set_shader_parameter("length_m",3.684)
	inn._rug(room,Vector3.BACK*.86,Vector2(3.25,11.65),rug)
	if kitchen:
		inn._rug(room,Sites.tables(id)[0][0],Vector2(5.436,6.883),TEAL)
		inn._rug(room,Vector3(5.12,0,1.107),Vector2(5.238,6.863),TEAL)

func advance(seconds:float) -> void:
	if is_instance_valid(vane):
		vane.rotation.y = .554+.373*sin(seconds*.69)
	if is_instance_valid(jewel):
		jewel.rotation.z = sin(seconds*1.514)*.134
