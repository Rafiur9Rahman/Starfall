extends RefCounted
## First arrivals on the other six roads. A shared street plan keeps
## coaches out of doorways. Each landing has a distinct skyline and palette.
const Layout := preload("res://room_3d/town_layout.gd")
const K := Layout.Region
const Kit := preload("res://room_3d/kit.gd")
const Cottage := preload("res://room_3d/cottage.gd")
const Landmarks := preload("res://room_3d/city_landmarks.gd")
const District := preload("res://room_3d/town_scenery.gd")
const SIZE := Vector3(7.94,7.14,6.45)
const DARK := Color("39283d")
const PAPER := Color("ffe6bb")
const VERDANT := Color("316954")
const PALETTE := {
	"Mossbell":[Color("dbb17c"),Color("11483f"),Color("388666"),2.56,Vector2(-1.7,1.)],
	"Cinderstep":[Color("a2958f"),Color("15334e"),Color("34618a"),1.85,Vector2(2.,1.)],
	"Cairnwatch":[Color("e1b18c"),Color("952b42"),Color("cc5140"),3.68,Vector2(-2.,-1.)],
	"Crownmere":[Color("f8dbbc"),Color("503a80"),Color("8163b3"),2.15,Vector2(2.,-1.)],
	"Tideglass":[Color("fff6df"),Color("16366e"),Color("2c75ae"),2.22,Vector2(-1.,1.)],
	"Driftlight":[Color("db9160"),Color("ad4032"),Color("f67d30"),2.49,Vector2(-2.,1.)]
}
const FOOTPRINT := 40.
const MARKET_EDGE := Vector2(-11.,-11.)
const PICNIC := Vector2(-9.,10.)
const CROSS_SIGN := Vector2(44.8,-863.)
const ROAD_SIGNS := [
	[Vector2(-143,84.45),"Mossbell",1.57],
	[Vector2(143,-19.5),"Tideglass",-1.86],
	[Vector2(77.5,185.),"Driftlight",PI],
	[Vector2(-57,-863.5),"Cinderstep",PI*.5],
	[Vector2(129,-876.5),"Crownmere",-PI*.5]
]
var k:Kit
var monuments := Landmarks.new()
var _trees := [[],[],[]]
var _beacons := []
var _cloth := []

func build(town) -> void:
	k = town.kit
	var places := K.PLACES.keys()
	var groves := District.new()
	groves.k = k
	for i in places.size():
		var title:String = places[i]
		var at:Vector2 = K.PLACES[title]
		var model := k.group(town,"Local frontage")
		Cottage.new().build(k,model,i%3,PALETTE[title])
		_finish(model,title)
		var poses := []
		var cloth := title in ["Driftlight","Tideglass"]
		for side:float in [-1.,1.]:
			for x:float in K.FACADES:
				var site := at+Vector2(x,side*K.ROW)
				_home(town,poses,site,PI if side>0 else 0.,.94+fposmod(x*.31+side,.27),cloth)
			for z in [-10.,10.]:
				_home(town,poses,at+Vector2(side*34.,z),-side*PI*.5,1.05,cloth)
		town.stream.prepare(k,model,poses,true)
		_square(town,at,title,i)
	for i in _trees.size():
		var tree := k.group(town,"Wayside trees")
		groves._tree(tree,i)
		town.stream.prepare(k,tree,_trees[i])
	var gates := preload("res://room_3d/city_gates.gd").new()
	for i in K.HIGHWAYS.size():
		var route:Array = K.HIGHWAYS[i]
		for end in [0,1]:
			var point:Vector2 = route[0] if end==0 else route[-1]
			var title:String = K.ENDPOINTS[i][end]
			if title not in K.PLACES:
				continue
			var facing := point.direction_to(route[1] if end==0 else route[-2])
			gates.place(town,title,point,facing)
			var place := point+facing*FOOTPRINT+facing.orthogonal()*6.15
			var angle := atan2(facing.x,facing.y)
			_post(town,place,angle,title,K.ENDPOINTS[i][1-end],PALETTE[title][1])
	gates.build(town,PALETTE)
	for spec in ROAD_SIGNS:
		_post(town,spec[0],spec[2],spec[1],"Starfall" if spec[0].y>-800 else "Suncrest",VERDANT)
	town._block(town,Vector3(.33,4.22,.33),true).position = Layout.base(CROSS_SIGN)
	town.stream.detail(CROSS_SIGN,"Three Ways",_cross.bind(town))
	_ways(town)

func _home(town,poses:Array,p:Vector2,yaw:float,h:float,cloth:bool) -> void:
	var shell:StaticBody3D = town._block(town,SIZE)
	shell.position = Layout.base(p)
	shell.rotation.y = yaw
	town._footprint(shell,SIZE)
	Cottage.porch_sight(town,shell,h,cloth)
	poses.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(1.,h,1.)),shell.position))

func _finish(model:Node3D,title:String) -> void:
	var palette:Array = PALETTE[title]
	if title=="Driftlight" or title=="Tideglass":
		for i in 6:
			var canvas := k.box(model,Vector3((i-2.5)*.68,2.26,3.44),Vector3(.689,.12,1.19),PAPER if i%2 else palette[2])
			canvas.rotation.x = .27
			k.box(model,Vector3((i-2.5)*.68,1.96,4.01),Vector3(.69,.28,.13),PAPER if i%2 else palette[2])
	elif title=="Cairnwatch":
		for s in [-1.,1.]:
			k.box(model,Vector3(s*3.17,5.46,.08),Vector3(2.33,.22,6.58),Color("deecff")).rotation.z = -s*.73
	elif title=="Cinderstep":
		for s in [-1.,1.]:
			var pos := Vector3(s*3.09,5.83,-1.77)
			k.cyl(model,pos,.39,.3,3.79,DARK,7)
			k.cyl(model,pos+Vector3.UP*1.84,.43,.44,.27,Kit.BRASS,7)
	elif title=="Crownmere":
		for s in [-1.,1.]:
			k.cyl(model,Vector3(s*3.39,2.39,2.94),.29,.21,4.81,PAPER,8)
			k.cyl(model,Vector3(s*3.39,4.65,2.94),.39,.48,.42,Kit.GOLD,8)
	else:
		for s in [-1.,1.]:
			k.cyl(model,Vector3(s*2.55,3.21,3.08),.29,.12,.47,Kit.GOLD,9)
			k.ball(model,Vector3(s*2.55,2.95,3.08),Vector3.ONE*.12,DARK,6)

func _square(town,at:Vector2,title:String,variant:int) -> void:
	var mark := at+K.LANDMARK
	var p := Layout.base(mark)
	var radius := Landmarks.RADIUS
	town._block(town,Vector3(radius*2.,11.,radius*2.),true).position = p
	town.stream.detail(mark,title+" landmark",monuments.draw.bind(town,title,p))
	town._bench(at+PICNIC,PI)
	town._lamp(Layout.base(at+town.Shops.Branch.WEST_LIGHT),town.LAMP_DIAMETER,false)
	var lodge:bool = title in town.Shops.Branch.TOWNS
	town._lamp(Layout.base(at+town.Shops.Branch.EAST_LIGHT),town.LAMP_DIAMETER,false)
	var stall := at+MARKET_EDGE
	town._block(town,Vector3(4.3,3.01,2.5)).position = Layout.base(stall)
	town.stream.detail(stall,K.LANDINGS[title],_landing.bind(town,title,stall))
	var species := [2,0,0,1,2,1][variant] as int
	for side:float in [-1.,1.]:
		for dx in [-36.,-16.,16.,36.]:
			_tree(town,at+Vector2(dx,side*37.),species,1.44)
		for dx in [-18.,18.]:
			# Keep the original market tree on the side without the kitchen.
			var facing := 1. if title in town.Shops.Branch.ACROSS else -1.
			if title=="Driftlight" and dx<0 and side>0:
				continue # the western end of the stage
			if lodge and title!="Driftlight" and side<0 and dx*facing>0:
				continue
			if title=="Cinderstep" and side>0 and dx>0:
				continue # the south lane now runs beside the open smithy
			var x:float = 20.15 if lodge and side>0 and dx>0 else dx
			_tree(town,at+Vector2(x,side*10.),species,1.12)
		for dx in [-41.,41.]:
			_tree(town,at+Vector2(dx,side*20.),species,1.61)

func _tree(town,p:Vector2,style:int,size:float) -> void:
	var base := Layout.base(p)
	var radius := District.TREE_RADIUS*size
	town._block(town,Vector3(radius*2.,4.*size,radius*2.),true).position = base
	town.sight.crown(town,base+Vector3.UP*3.75*size,size*1.94)
	_trees[style].append(Transform3D(Basis(Vector3.UP,p.x).scaled(Vector3.ONE*size),base))

func _landing(root:Node3D,town,title:String,site:Vector2) -> void:
	root.position = Layout.base(site)
	var tint:Array = PALETTE[title]
	# A long manual orbit from the square can put the lens inside
	# the gold nameplate. Lift only the poles and canvas out of shot.
	# Leave the counter, delivery stock and camera settings alone.
	var cover := k.group(root,"Market awning")
	cover.set_meta(&"animated",true)
	k.box(root,Vector3.UP*.56,Vector3(4.12,1.13,1.58),Kit.WOOD,.08)
	for side in [-1.,1.]:
		for depth in [-.87,.87]:
			k.cyl(cover,Vector3(side*1.94,1.66,depth),.094,.08,3.41,DARK,6)
	for i in 8:
		var fabric:Color = tint[2] if i%2 else PAPER
		var x := (i-3.5)*.59
		k.box(cover,Vector3(x,3.14,0),Vector3(.6,.13,2.95),fabric).rotation.x = .19
		k.box(cover,Vector3(x,2.74,1.44),Vector3(.59,.32,.12),fabric)
		for j in 3:
			# Keep a clear runner for the changing lots on these three
			# counters. The rear row and the corners retain the local wares.
			if title in ["Mossbell","Cinderstep","Tideglass"] and j<2 and i in range(1,7):
				continue
			var p := Vector3(x*.82,1.26,.45-j*.46)
			match title:
				"Mossbell","Crownmere":
					k.cyl(root,p,.18,.235,.35,Kit.WOOD,7)
					k.ball(root,p+Vector3.UP*.22,Vector3(.23,.26,.22),VERDANT,7)
					k.ball(root,p+Vector3.UP*.42,Vector3.ONE*.16,Color("a564b0") if title=="Crownmere" else Kit.GOLD,6)
				"Cinderstep":
					k.box(root,p,Vector3(.42,.26,.33),Kit.BRASS if i%3 else DARK,.053)
				"Tideglass":
					k.ball(root,p,Vector3(.145,.166,.385),Color("96cbd7"),7)
				_:
					k.cyl(root,p,.17,.17,.43,tint[2] if j%2 else Kit.GOLD,8).rotation.z = PI*.5
	k.box(cover,Vector3(0,3.26,1.15),Vector3(4.08,.68,.18),Kit.GOLD,.045)
	k.box(cover,Vector3(0,3.26,1.24),Vector3(3.99,.59,.12),tint[1])
	town._text(cover,K.LANDINGS[title],Vector3(0,3.25,1.32),.0085,false)
	k.batch_town(cover)
	town.valley.roadside.register_sign(cover,4.76,3.62,3.04)
	k.batch_town(root)

func _post(town,p:Vector2,yaw:float,title:String,other:String,paint:Color) -> void:
	town._block(town,Vector3(.28,3.55,.28),true).position = Layout.base(p)
	town.stream.detail(p,title+" marker",_sign.bind(town,p,yaw,title,other,paint))

func _sign(root:Node3D,town,p:Vector2,yaw:float,title:String,other:String,tint:Color) -> void:
	root.position = Layout.base(p)
	root.rotation.y = yaw
	k.box(root,Vector3.UP*1.78,Vector3(.26,3.63,.26),DARK,.03)
	k.cyl(root,Vector3.UP*3.68,.36,.08,.45,Kit.GOLD,8)
	k.star(root,Vector3.UP*4.04,.26,k.lantern(Kit.GOLD,1.4),6)
	k.box(root,Vector3.UP*2.63,Vector3(4.62,1.11,.22),Kit.GOLD,.065)
	for side:int in [1,-1]:
		var face := k.group(root,"Shield")
		face.rotation.y = 0. if side==1 else PI
		k.box(face,Vector3(0,2.63,.11),Vector3(4.45,.96,.133),tint,.049)
		var name := title if side==1 else other
		var size := .0093 if name.length()>=10 else .0109
		town._text(face,name.to_upper(),Vector3(0,2.63,.184),size,false)
		for x in [-1.97,1.97]:
			k.star(face,Vector3(x,2.63,.2),.112,PAPER)
	k.batch_town(root)
	if town.life:
		town.life.public_life.post(root,title,other)
	town.valley.roadside.register_sign(root,4.65,4.3)

func _cross(root:Node3D,town) -> void:
	root.position = Layout.base(CROSS_SIGN)
	k.cyl(root,Vector3.UP*2.05,.19,.13,4.17,DARK,8)
	k.star(root,Vector3.UP*4.28,.36,k.lantern(Kit.GOLD,1.07),6)
	for i in 4:
		var y := 3.44-i*.66
		var hue:Color = [Kit.WINE,VERDANT,Kit.INDIGO,DARK][i]
		var heading:String = ["Suncrest","Cinderstep","Crownmere","Starfall"][i]
		var left:bool = i==1
		var arm := k.group(root,"Road",Vector3.UP*y)
		if i==0 or i==3:
			arm.rotation.y = PI*.5
			left = i==3
		var sign_x := -1. if left else 1.
		# Lay the boards across the mast. From the village the lettering
		# must clear the back of the post as well as the front.
		k.box(arm,Vector3.ZERO,Vector3(3.65,.61,.42),hue,.036)
		k.box(arm,Vector3(sign_x*1.84,0,0),Vector3(.433,.433,.39),Kit.GOLD).rotation.z = PI*.25
		for s:float in [-1.,1.]:
			town._text(arm,heading,Vector3(0,0,s*.228),.0089,false).rotation.y = 0. if s>0 else PI
	k.batch_town(root)
	town.valley.roadside.register_sign(root,4.4,4.68,4.4)

func _ways(town) -> void:
	for i in K.HIGHWAYS.size():
		var route:PackedVector2Array = PackedVector2Array(K.HIGHWAYS[i])
		for j in range(1,route.size()):
			var a := route[j-1]
			var b := route[j]
			var delta := a.direction_to(b)
			var gap := 17. if i>=K.SEA_START else 42.
			var steps := maxi(1,roundi(a.distance_to(b)/gap))
			for index in steps:
				var at := a.lerp(b,(index+.5)/steps)
				if _town_edge(at):
					continue
				for side in [-1.,1.]:
					if i<K.SEA_START and side!=(-1. if (j+index)%2 else 1.):
						continue
					var pos:Vector2 = at+delta.orthogonal()*side*(K.ROAD_RADIUS+.92)
					var base := Layout.base(pos)
					var basis := Basis(Vector3.UP,-delta.angle())
					if i>=K.SEA_START:
						_beacons.append(Transform3D(basis,base))
					else:
						_cloth.append(Transform3D(basis,base))
					town._block(town,Vector3(.33,2.44,.33),true).position = base
	var mast := k.group(town,"Causeway lamps")
	k.cyl(mast,Vector3.UP*.26,.31,.26,1.79,DARK,7)
	for y in [.23,.92,1.36,2.28]:
		k.cyl(mast,Vector3.UP*y,.35,.32,.145,Kit.BRASS,8)
	k.cyl(mast,Vector3.UP*1.7,.21,.21,1.38,VERDANT,8)
	k.cyl(mast,Vector3.UP*2.56,.27,.31,.54,k.lantern(Kit.GOLD,1.3),6)
	k.cyl(mast,Vector3.UP*2.96,.51,.06,.38,Kit.WINE,6)
	town.stream.prepare(k,mast,_beacons)
	var pennant := k.group(town,"High road markers")
	k.cyl(pennant,Vector3.UP*1.06,.14,.117,2.78,DARK,7)
	k.cyl(pennant,Vector3.UP*.34,.32,.24,.9,Color("867080"),8)
	k.cyl(pennant,Vector3.UP*2.54,.174,.17,.45,k.lantern(Kit.GOLD,1.),7)
	k.cyl(pennant,Vector3.UP*2.84,.29,.014,.29,Kit.BRASS,7)
	k.box(pennant,Vector3(.156,1.76,.18),Vector3(.69,.9,.065),Kit.WINE)
	for z in [.131,.225]:
		k.star(pennant,Vector3(.154,1.77,z),.236,Kit.GOLD)
	town.stream.prepare(k,pennant,_cloth)

func _town_edge(p:Vector2) -> bool:
	for at:Vector2 in K.PLACES.values():
		if p.distance_to(at)<48.:
			return true
	return false
