extends RefCounted
## Art streams locally. Posts, tents and standing stones use the same
## permanent footprints on every machine, outside the patrol lanes.
const Sites := preload("res://room_3d/wild_sites.gd")
const Terrain := preload("res://room_3d/kingdom.gd")
const Road := Terrain.Road
const Kit := preload("res://room_3d/kit.gd")
const Models := preload("res://room_3d/wild_models.gd")
const TENTS := [Vector2(98.5,-300.6),Vector2(113.5,-300.6)]
const STONES := [Vector2(-51.6,-209),Vector2(-51.6,-199),Vector2(-41,-224.6)]
const BEACON := Vector2(106,-301)
const TENT_SIZE := Vector3(3.78,2.4,2.16)
# Leave openings to flank the camp. No barrier crosses the patrol area.
const BARRICADES := [
	Vector3(94,0,-303),Vector3(100,0,-303),Vector3(112,0,-303),Vector3(118,0,-303),
	Vector3(90,PI*.5,-298),Vector3(90,PI*.5,-292),Vector3(90,PI*.5,-277),
	Vector3(122,PI*.5,-277),Vector3(122,PI*.5,-283)]
const ROOF := [[Color("a43632"),Color("b9642b")],[Color("425061"),Color("a83d31")],
	[Color("763047"),Color("422d49")],[Color("ab412a"),Color("285765")]]
const STONE := Color("615777")
const DARK := Color("402235")
const MARIGOLD := Color("ffb441")
const INK := [Color("145558"),Color("7c2c29")]
const SPACING := 2.46
const SCALE := Sites.TRACK_WIDTH*.5
var k:Kit
var town

func paint(ground,mask:Image) -> void:
	for site in Sites.VALLEY_COUNT:
		var trail:Array = Sites.PATHS[site]
		for j in range(1,trail.size()):
			ground._paint(mask,trail[j-1],trail[j],SCALE,Road.LAND.position,.55)
	# Small tracks in the grass link the goblins' supplies to their shelters.
	for lane:Vector2 in TENTS:
		ground._paint(mask,lane,lane+Vector2.DOWN*4.2,1.5,Road.LAND.position,.54)
		ground._paint(mask,lane+Vector2.DOWN*3.,Vector2(106,-286),.82,Road.LAND.position,.63)

func build(host) -> void:
	town = host
	k = town.kit
	for site in Sites.COUNT:
		var p:Vector2 = Sites.SIGNS[site]
		town._block(town,Vector3(.35,3.,.35),true).position = Terrain.ground(p)
		town.stream.detail(p,"Side trail",_sign.bind(site))
		town.stream.detail(Sites.ENTRY[site],"Boundary stones",_markers.bind(site))
		town.stream.detail(Sites.RANGE[site].get_center(),"Feeding patches",_forage.bind(site))
		if Sites.KIND[site]==Sites.GLADE:
			_herd(Sites.OFFSET[site])
		else:
			_camp(Sites.OFFSET[site],site)

func _herd(shift:Vector2) -> void:
	for p:Vector2 in STONES:
		town._block(town,Vector3(1.21,2.8,1.21),true).position = Terrain.ground(p+shift)
		town.stream.detail(p+shift,"Herd stone",_stone.bind(p+shift))
	var centre := Sites.HEART+shift
	town.stream.detail(centre,"Bellhorn nest",_nest.bind(centre))
	town.stream.detail(centre,"Wild orchids",_orchids.bind(centre))

func _camp(shift:Vector2,site:int) -> void:
	for i in TENTS.size():
		var p:Vector2 = TENTS[i]+shift
		town._block(town,TENT_SIZE).position = Terrain.ground(p)
		town.stream.detail(p,"Goblin shelter",_tent.bind(i,p,site))
	var banner := BEACON+shift
	town._block(town,Vector3(1.1,3.6,1.1),true).position = Terrain.ground(banner)
	town.stream.detail(banner,"Ember standard",_standard.bind(banner))
	var lookout := Vector2(122,-294)+shift
	town._block(town,Vector3(3.48,6.8,3.48)).position = Terrain.ground(lookout)
	town.stream.detail(lookout,"Goblin lookout",_lookout.bind(lookout,site))
	for barricade:Vector3 in BARRICADES:
		var rail := shift+Vector2(barricade.x,barricade.z)
		var wall:StaticBody3D = town._block(town,Vector3(6.1,2.09,.56))
		wall.position = Terrain.ground(rail)
		wall.rotation.y = barricade.y
		town.stream.detail(rail,"Stake wall",_wall.bind(wall.transform))

func _sign(root:Node3D,site:int) -> void:
	root.position = Terrain.ground(Sites.SIGNS[site])
	var kind:int = Sites.KIND[site]
	var glade := kind==Sites.GLADE
	root.rotation.y = Sites.SIGN_YAW[site]
	var edge:Color = Sites.EDGE[Sites.KIND[site]]
	k.box(root,Vector3.UP*1.55,Vector3(.24,3.17,.24),DARK,.035)
	k.cyl(root,Vector3.UP*3.14,.29,.04,.43,INK[kind],6)
	k.star(root,Vector3.UP*3.57,.3,k.lantern(edge,1.1),6 if glade else 8)
	for s:int in [1,-1]:
		var face := k.group(root,"Plaque")
		face.rotation.y = 0. if s>0 else PI
		var p := Vector3(0,2.41,.15)
		k.box(face,p,Vector3(3.75,.75,.19),edge,.036)
		k.box(face,p+Vector3.BACK*.072,Vector3(3.67,.665,.12),INK[kind],.028)
		var direction := Vector3.RIGHT if Sites.RIGHT_TURN[site] else Vector3.LEFT
		k.box(face,p+direction*s*1.79,Vector3(.51,.51,.15),edge).rotation.z = PI*.25
		town._text(face,Sites.TITLES[site],p+Vector3.BACK*.15,.0086,false)
		k.box(face,Vector3(0,1.73,.19),Vector3(3.22,.52,.14),DARK,.026)
		town._text(face,Sites.WARNINGS[kind],Vector3(0,1.73,.275),.0063,false)
	k.batch_town(root)
	town.valley.roadside.register_sign(root,4.34,3.84)

func _markers(root:Node3D,site:int) -> void:
	var land:Rect2 = Sites.RANGE[site]
	var dye := k.lantern(Sites.EDGE[Sites.KIND[site]],.96)
	var corners := [land.position,Vector2(land.end.x,land.position.y),land.end,Vector2(land.position.x,land.end.y)]
	for i in 4:
		var a:Vector2 = corners[i]
		var b:Vector2 = corners[(i+1)%4]
		var count := ceili(a.distance_to(b)/SPACING)
		for j in count:
			var p := Terrain.ground(a.lerp(b,float(j)/count))
			k.cyl(root,p+Vector3.UP*.14,.32,.18,.34,STONE,6)
			k.cyl(root,p+Vector3.UP*.35,.19,.096,.14,dye,6)
			if j==0 or (Sites.KIND[site]==Sites.CAMP and i==2 and absf(p.x-Sites.ENTRY[site].x)<2.7):
				k.cyl(root,p+Vector3.UP*.47,.1,.012,.22,dye,6)
	k.batch_town(root)

func _stone(root:Node3D,p:Vector2) -> void:
	root.position = Terrain.ground(p)
	root.rotation.y = -.26 if p.y < -211. else -1.53
	var light := k.lantern(Models.MINT,1.24)
	k.cyl(root,Vector3.UP*.32,.84,.71,.83,STONE,7)
	k.cyl(root,Vector3.UP*1.5,.67,.44,1.76,Color("726681"),7)
	k.cyl(root,Vector3.UP*2.45,.52,.31,.37,STONE,7)
	for h:float in [.61,2.3]:
		k.cyl(root,Vector3.UP*h,.75 if h<1 else .56,.7 if h<1 else .54,.082,light,7)
	k.star(root,Vector3(0,1.42,.6),.36,light,6)
	for side in [-1,1]:
		var base := Vector3(.28*side,2.45,0)
		var end := Vector3(.83*side,2.95,0)
		k.rod(root,base,end,.095,k.CREAM)
		k.rod(root,end,end+Vector3(-.05*side,.42,0),.069,k.GOLD)
		k.rod(root,base.lerp(end,.61),Vector3(.51*side,3.04,0),.057,k.GOLD)
	k.batch_town(root)

func _nest(root:Node3D,centre:Vector2) -> void:
	# A broken wreath marks the exact radius that the herd protects.
	for j in 32:
		var angle := TAU*j/32.
		var p := Terrain.ground(centre+Vector2.RIGHT.rotated(angle)*Sites.NEST)
		k.ball(root,p+Vector3.UP*.072,Vector3(.28,.19,.4),Color("618439"),7).rotation.y = -angle
		if j%2==0:
			k.ball(root,p+Vector3.UP*.34,Vector3(.192,.19,.192),k.lantern(Sites.DEN_TINT,1.38),7)
	for j in 9:
		var p := Terrain.ground(centre+Vector2.RIGHT.rotated(TAU*j/9.)*.78)
		k.ball(root,p+Vector3.UP*.086,Vector3(.45,.24,.43),Color("c08545"),7)
	for i in 3:
		var p := Terrain.ground(centre+Vector2.RIGHT.rotated(TAU*i/3.)*.32)
		k.ball(root,p+Vector3.UP*.29,Vector3(.24,.4,.24),k.CREAM,9)
		Models.bloom(k,root,p+Vector3.UP*.68,.22)
	k.batch_town(root)

func _forage(root:Node3D,site:int) -> void:
	for i in Sites.SIZE:
		var route:Array = Sites.turns(site*Sites.SIZE+i)
		for j in [0,2]:
			var p := Terrain.ground(route[j])
			for t in 4:
				var a := TAU*(t+i*.28)/4.
				var q := p+Vector3(cos(a),0,sin(a))*.47
				k.ball(root,q+Vector3.UP*.11,Vector3(.31,.19,.25),Color("659539") if t%2 else Color("3b7448"),7)
				var fruit := q+Vector3.UP*.33
				k.ball(root,fruit,Vector3(.115,.13,.113),Color("968be6") if Sites.KIND[site]==Sites.GLADE else MARIGOLD,7)
	k.batch_town(root)

func _tent(root:Node3D,i:int,p:Vector2,site:int) -> void:
	root.position = Terrain.ground(TENTS[i])
	var roof := _cloth(site,i)
	k.box(root,Vector3(0,.79,0),Vector3(1.97,1.6,2.03),DARK,.045)
	for s in [-1,1]:
		var pitch:float = .69*s
		k.box(root,Vector3(.96*s,1.159,0),Vector3(.13,3.1,2.39),roof,.04).rotation.z = pitch
		for end in [-1,1]:
			k.rod(root,Vector3(1.96*s,0,end*1.21),Vector3(-.24*s,2.61,end*1.21),.073,k.WOOD)
		k.box(root,Vector3(1.08*s,1.08,1.118),Vector3(.57,2.32,.09),roof.lightened(.08)).rotation.z = .58*s
		k.box(root,Vector3(1.63*s,.42,0),Vector3(.16,.23,2.4),k.GOLD).rotation.z = pitch
		k.rod(root,Vector3(.4*s,1.89,1.196),Vector3(.94*s,1.,1.196),.036,k.CREAM)
	k.rod(root,Vector3(0,2.31,1.45),Vector3(0,2.31,-1.45),.11,k.WOOD)
	k.star(root,Vector3(0,1.56,1.237),.3,k.GOLD,8)
	for x in [-.98,1.]:
		var foot := Vector3(x,.021,1.014)
		k.box(root,foot+Vector3.UP*.26,Vector3(.6,.55,.54),k.WOOD,.037)
		for h in [.13,.46]:
			k.box(root,foot+Vector3.UP*h,Vector3(.64,.061,.57),k.BRASS)
	k.batch_town(root)

func _standard(root:Node3D,at:Vector2) -> void:
	root.position = Terrain.ground(BEACON)
	k.cyl(root,Vector3.UP*1.98,.15,.095,4.,DARK,7)
	k.box(root,Vector3.UP*3.72,Vector3(2.26,.114,.115),k.BRASS)
	k.box(root,Vector3(0,2.61,.14),Vector3(1.79,2.11,.06),INK[Sites.CAMP])
	k.star(root,Vector3(0,2.67,.19),.61,k.lantern(Sites.EDGE[Sites.CAMP],1.26),8)
	for s in [-1,1]:
		k.box(root,Vector3(.84*s,2.52,.18),Vector3(.067,2.22,.08),MARIGOLD)
		k.ball(root,Vector3(s*1.08,3.73,0),Vector3.ONE*.136,k.GOLD,8)
	k.cyl(root,Vector3.UP*.26,.69,.56,.57,STONE,8)
	k.cyl(root,Vector3.UP*.69,.37,.68,.37,k.BRASS,8)
	for i in 9:
		var p := Vector3(.34,.79,0).rotated(Vector3.UP,i*TAU/9.)
		var glow := k.lantern(Color("ff692b") if i%2 else MARIGOLD,2.)
		k.cyl(root,p+Vector3.UP*.23,.22,.029,.59 if i%2 else .83,glow,6)
	k.batch_town(root)


func _cloth(site:int,i:int) -> Color:
	return ROOF[site>>1][i]

func _lookout(root:Node3D,at:Vector2,site:int) -> void:
	root.position = Terrain.ground(at)
	var dye := _cloth(site,0)
	for side:float in [-1.,1.]:
		for z:float in [-1.41,1.41]:
			var foot := Vector3(side*1.41,0,z)
			k.cyl(root,foot+Vector3.UP*2.98,.21,.14,6.12,DARK,6)
			k.cyl(root,foot+Vector3.UP*6.1,.21,.015,.66,k.WOOD,6)
			k.rod(root,foot+Vector3.UP*.48,Vector3(-foot.x,3.7,z),.084,k.WOOD,6)
			k.rod(root,foot+Vector3.UP*.48,Vector3(foot.x,3.7,-z),.084,k.WOOD,6)
			for y:float in [.53,3.63,5.68]:
				k.cyl(root,foot+Vector3.UP*y,.25,.25,.16,ROOF[0][1],6)
		for y:float in [4.35,4.76]:
			k.box(root,Vector3(side*1.55,y,0),Vector3(.14,.28,3.36),k.WOOD)
			k.box(root,Vector3(0,y,side*1.55),Vector3(3.36,.28,.14),k.WOOD)
		k.box(root,Vector3(side*.93,6.29,0),Vector3(2.35,.16,3.77),dye).rotation.z = -.58*side
	k.box(root,Vector3.UP*3.98,Vector3(3.51,.36,3.51),k.WOOD,.043)
	k.box(root,Vector3.UP*1.2,Vector3(2.78,2.4,2.78),DARK)
	k.cyl(root,Vector3.UP*7.19,.055,.064,3.33,DARK,6)
	k.box(root,Vector3(-1.1,8.12,0),Vector3(2.22,1.18,.06),dye)
	k.star(root,Vector3(-1.1,8.12,.048),.45,k.GOLD,8)
	for i in 2:
		var p := Vector3(-1.84,3.77,1.73-i*3.46)
		k.rod(root,p,p+Vector3.UP*.68,.054,k.WOOD)
		k.cyl(root,p,.2,.28,.63,k.lantern(MARIGOLD,1.5),6)
	k.batch_town(root)

func _wall(root:Node3D,pose:Transform3D) -> void:
	root.transform = pose
	for i in 11:
		var p := Vector3((i-5)*.54,0,0)
		var h := 1.67+sin(i*1.3)*.24
		k.cyl(root,p+Vector3.UP*(h*.5-.09),.291,.26,h+.21,DARK if i%3 else k.WOOD,7)
		k.cyl(root,p+Vector3.UP*(h+.31),.254,.014,.64,Color("dc8d54"),7)
	for y:float in [.38,1.22]:
		k.box(root,Vector3(0,y,.26),Vector3(6.01,.167,.11),k.WOOD)
	k.batch_town(root)

func _orchids(root:Node3D,centre:Vector2) -> void:
	# Bands outside the herd's patrol, well clear of the visitor trail.
	var blossom := k.lantern(Models.MINT,.87)
	for i in 62:
		var a := -PI*.61+.27*sin(i*.7)+i*TAU*.57
		var offset := Vector2(cos(a)*14.31,sin(a)*19.33)
		if offset.x>0 and absf(offset.y)<6.1:
			continue
		var p := Terrain.ground(centre+offset)
		k.ball(root,p+Vector3.UP*.13,Vector3(.55,.35,.53),Color("376b58"),7)
		for j in 3:
			var top := p+Vector3(.36*cos(j*2.),.55+.29*cos(i+j),.32*sin(j*2.))
			k.rod(root,p,top,.028,Color("47965c"),5)
			k.cyl(root,top,.14,.081,.23,blossom if j==0 else Color("bc86f6"),6)
	k.batch_town(root)
