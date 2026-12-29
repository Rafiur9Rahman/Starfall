extends RefCounted
## Two neighbourhoods meet at a working oven. Keep the centre clear
## all the way to the mill door, including when friends gather around Bess.
const Road := preload("res://room_3d/suncrest_route.gd")
const Wayside := preload("res://room_3d/suncrest_roadside.gd")
const Cottage := preload("res://room_3d/cottage.gd")
const Kit := preload("res://room_3d/kit.gd")
const SUN := Color("f5a82f")
const GOLD := Color("ffcb50")
const BRICK := Color("973d33")
const MELON := Color("f36140")
const TEAL := Color("237c75")
const MORTAR := Color("705262")
const STONE := [Color("b9908c"),Color("edc1a2"),Color("d6a594"),Color("d5a289")]
const TIMBER := Color("512838")
const CANVAS := Color("ffe9b1")
const HOME_PAINT := [
	[Color("f6d18e"),Color("b8562d"),GOLD,3.14,Vector2(-2.1,-1.45)],
	[Color("fff0c8"),Color("d88121"),SUN,3.84,Vector2(2.18,1.12)],
	[Color("ffca87"),Color("e08c28"),GOLD,3.6,Vector2(-1.85,1.6)]
]
# x, z, quarter turns. Private cottages have the same brass slots as town.
const HOMES := [
	Vector3(31,-966,1),Vector3(53,-965,-1),Vector3(32,-981,0),Vector3(52,-984,0),
	Vector3(18,-979,1),Vector3(62,-976,-1),Vector3(22,-996,0),Vector3(61,-1002,0),
	Vector3(-43,-995,0),Vector3(-31,-995,0),Vector3(-20,-995,0),Vector3(-7,-995,0),
	Vector3(-43,-960,2),Vector3(-30,-960,2),Vector3(-16,-960,2),Vector3(-55,-976,1),
	Vector3(78,-1001,0),Vector3(90,-1001,0),Vector3(115,-1001,0),Vector3(130,-981,-1),
	Vector3(76,-962,2),Vector3(87,-962,2),Vector3(100,-962,2),Vector3(114,-962,2)]
const HOME_FOOT := Vector3(7.9,7.1,6.28)
const STALLS := [Vector3(37.1,-966.8,1.10),Vector3(46.9,-967.3,-1.16),
	Vector3(90,-984,PI),Vector3(100,-984,PI),Vector3(110,-984,PI),
	Vector3(95,-977,0),Vector3(106,-977,0)]
const STOREHOUSE := Vector2(102,-1002)
const SILO_RADIUS := 3.21
const POSTS := [
	Vector2(-35,-976.45),Vector2(-14,-976.45),Vector2(84,-981),Vector2(116,-981),
	Vector2(70,-986),Vector2(90,-967),Vector2(110,-994),Vector2(114,-967)]
const BACK_ROWS := 8 # First eight homes surround the communal oven.
const BANNER := Vector2(38.25,-959.7)
# Roof pegs keep the crossing line above the camera at the oven.
const PEGS := [Vector3(-8,7.75,6),Vector3(8,7.75,7),Vector3(-7,6.5,-6),Vector3(7,6.5,-9)]
# A world-aligned box over the diagonal stalls also covers the gap
# between the canopy and the oven queue. Follow the cloth itself.
const CANOPY := Vector3(3.84,1.27,2.26)
const CANOPY_Y := 2.575
const OVEN_ANGLE := -.54
# Shelf and arch protruding from the circular clay body.
const OVEN_FRONT := Vector3(0,1.61,1.6)
const OVEN_FACE := Vector3(2.45,1.74,.91)
# Turn the bread table towards the gap between the two stalls. Keep
# both queue positions fixed while clearing a walking cell at (49,-970).
const TABLE_ANGLE := 0.
const BOARD := Vector2(48.71,-971.57)
const BUNDLES := [Vector2(35,-932),Vector2(22.45,-908),Vector2(32,-908),
	Vector2(25.6,-927.3),Vector2(35.7,-949.8),Vector2(44.7,-949.5),
	Vector2(38.4,-964.2),Vector2(45.76,-964.6),Vector2(34.6,-974.9),
	Vector2(48.76,-973.9),Vector2(36.7,-995.1),Vector2(49,-997.)]
const FLICKER_SPEED := 4.3
const FIRE_TINT := Color("ff903e")
const HEAT := 2.95
const FLUE := Vector3(0,3.7,-.46)
const PLUME_HEIGHT := 2.76
const PUFFS := 5
var k: Kit
var _fire: OmniLight3D
var _flames: Node3D
var _smoke: Node3D

func build(town) -> void:
	k = town.kit
	var houses := Cottage.new()
	for style in HOME_PAINT.size():
		var model := k.group(town,"Thatched cottage")
		houses.build(k,model,style,HOME_PAINT[style])
		_thatch(model,style)
		var poses := []
		for i in range(style,HOMES.size(),HOME_PAINT.size()):
			var p: Vector3 = HOMES[i]
			var body: StaticBody3D = town._block(town,HOME_FOOT)
			body.position = Road.ground(Vector2(p.x,p.y))
			body.rotation.y = p.z*PI*.5
			town._footprint(body,HOME_FOOT)
			Cottage.porch_sight(town,body)
			poses.append(body.transform)
		town.stream.prepare(k,model,poses,true)
	for i in STALLS.size():
		var stand: Vector3 = STALLS[i]
		var p := Vector2(stand.x,stand.y)
		var body: StaticBody3D = town._block(town,town.COUNTER)
		body.position = Road.ground(p)
		body.rotation.y = stand.z
		town.sight.box(town,body.position+Vector3.UP*CANOPY_Y,CANOPY,body.basis)
		var kind:String = ["fruit","bread","fruit","bread","flowers","flowers","bread"][i]
		town.stream.detail(p,"Harvest stall",_stall.bind(town.props,body.transform,kind))
	town._block(town,Vector3(.25,3.2,.25)).position = Road.ground(BANNER)
	town._block(town,Vector3(3.51,3.38,3.51),true).position = Road.ground(Road.OVEN)
	var face := Basis(Vector3.UP,OVEN_ANGLE)
	town.sight.box(town,Road.ground(Road.OVEN)+face*OVEN_FRONT,OVEN_FACE,face)
	var table: StaticBody3D = town._block(town,Vector3(2.21,1.21,1.14))
	table.position = Road.ground(BOARD)
	table.rotation.y = TABLE_ANGLE
	_fire = OmniLight3D.new()
	_fire.light_color = FIRE_TINT
	_fire.omni_range = 5.4
	_fire.light_energy = HEAT
	_fire.position = Road.ground(Road.OVEN)+Vector3(0,1.49,2.12).rotated(Vector3.UP,OVEN_ANGLE)
	town._fade_light(_fire)
	town.add_child(_fire)
	town.stream.detail(BANNER,"Suncrest welcome",_welcome.bind(town))
	town.stream.detail(Road.COURT,"Harvest flags",_flags)
	town.stream.detail(Road.OVEN,"Communal oven",_oven)
	town.stream.detail(BOARD,"Baking table",_table)
	_bundles(town)

func present(here: Vector2, clock: float) -> void:
	if not is_instance_valid(_flames) or here.distance_squared_to(Road.OVEN)>55.*55.:
		return
	var wave := sin(clock*FLICKER_SPEED)
	_fire.light_energy = HEAT+.21*wave
	_flames.scale.y = 1.+.125*wave
	for i in PUFFS:
		var t := fposmod(clock*.25+float(i)/PUFFS,1.)
		var puff: Node3D = _smoke.get_child(i)
		puff.position = Vector3(t*t-.06*sin(t*TAU),t*PLUME_HEIGHT,-.16*t)
		puff.scale = Vector3.ONE*(.001+.48*sqrt(t)*(1.-smoothstep(.74,1.,t)))

func _thatch(root: Node3D, style: int) -> void:
	var height: float = HOME_PAINT[style][3]
	var crest := Vector3.UP*(Cottage.WALL.y+height+.18)
	for side: int in [-1,1]:
		var slope := Vector3(Cottage.WALL.x*.5*side,-height,0)
		var pitch := -side*atan2(height,Cottage.WALL.x*.5)
		for i in 5:
			var at := crest+slope*(.11+i*.204)
			var straw := GOLD if (i+style)%3==0 else SUN
			k.box(root,at,Vector3(slope.length()*.24,.29,6.43),straw,.065).rotation.z = pitch
			for j in 4:
				var fringe := at+Vector3.BACK*((j-1.5)*1.54+sin(j+i)*.18)
				k.box(root,fringe+Vector3.UP*.11,Vector3(slope.length()*.224,.18,.87),straw.lightened(.12),.045).rotation.z = pitch
	k.rod(root,crest-Vector3.BACK*3.32,crest+Vector3.BACK*3.32,.31,GOLD,8)

func _stall(root: Node3D, props, pose: Transform3D, kind: String) -> void:
	root.transform = pose
	props.stall(k,root,kind)
	k.batch_town(root)

func _welcome(root: Node3D, town) -> void:
	root.position = Road.ground(BANNER)
	k.box(root,Vector3.UP*1.48,Vector3(.25,3.12,.25),TIMBER,.027)
	k.box(root,Vector3.UP*2.33,Vector3(3.19,.83,.21),k.BRASS,.049)
	k.box(root,Vector3.UP*2.33,Vector3(3.09,.736,.234),BRICK)
	k.cyl(root,Vector3.UP*3.1,.528,.528,.207,TEAL,16).rotation.x = PI*.5
	for face: int in [-1,1]:
		k.star(root,Vector3(0,3.1,.12*face),.46,GOLD,9)
		var title := "SUNCREST" if face>0 else "STARFALL"
		var tag: Label3D = town._text(root,title,Vector3(0,2.33,.13*face),.0102,false)
		tag.rotation.y = 0 if face>0 else PI
	k.batch_town(root)
	town.valley.roadside.register_sign(root,3.19,3.63)

func _flags(root: Node3D) -> void:
	root.position = Road.ground(Road.COURT)
	for tip: Vector3 in PEGS:
		var foot := Vector3(tip.x,Cottage.WALL.y-.12,tip.z)
		k.rod(root,foot,tip,.058,TIMBER,6)
		k.ball(root,tip,Vector3.ONE*.119,k.BRASS,6)
	for strand in [[PEGS[0],PEGS[1],17],[PEGS[0],PEGS[2],13],[PEGS[1],PEGS[3],17]]:
		var a: Vector3 = strand[0]
		var b: Vector3 = strand[1]
		var count: int = strand[2]
		var last := a
		for i in range(1,count+1):
			var t := float(i)/count
			var next := a.lerp(b,t)-Vector3.UP*(sin(t*PI)*1.01)
			k.rod(root,last,next,.019,k.BRASS,5)
			var centre := (last+next)*.5
			var banner := k.cyl(root,centre-Vector3.UP*.32,.018,.345,.702,[GOLD,MELON,TEAL][i%3],4)
			banner.scale.z = .085
			banner.rotation.y = atan2(a.z-b.z,b.x-a.x)
			last = next
	k.batch_town(root)

func _bundles(town) -> void:
	var model := k.group(town,"Wheat sheaf")
	k.cyl(model,Vector3.UP*.375,.351,.185,.75,SUN,10)
	k.cyl(model,Vector3.UP*1.05,.185,.38,.65,GOLD,10)
	for i in 21:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/21.)
		var foot := ray*.348
		var head := Vector3.UP*(1.44+.094*sin(i*1.7))+ray*(.315+.061*sin(i*.6))
		var knot := Vector3.UP*.71+ray*.175
		k.rod(model,foot,knot,.037,GOLD,5)
		k.rod(model,knot,head,.043,GOLD,5)
		k.rod(model,head,head+(head-knot)*.29,.075,CANVAS if i%4==0 else SUN,6)
	k.cyl(model,Vector3.UP*.749,.24,.235,.157,BRICK,12)
	k.cyl(model,Vector3.UP*.749,.246,.246,.052,CANVAS,12)
	var poses := []
	for at: Vector2 in BUNDLES:
		poses.append(Transform3D(Road.slope(at.y),Road.ground(at)))
		town._block(town,Vector3(.56,1.18,.56),true).position = Road.ground(at)
	town.stream.prepare(k,model,poses)

func _oven(root: Node3D) -> void:
	root.position = Road.ground(Road.OVEN)
	root.rotation.y = OVEN_ANGLE
	k.cyl(root,Vector3.UP*.465,1.59,1.59,.93,MORTAR,20)
	for row in 3:
		for i in 14:
			var a := TAU*(i+row*.5)/14.
			var gap := Vector3(sin(a)*1.534,.158+row*.306,cos(a)*1.534)
			k.box(root,gap,Vector3(.711,.304,.22),STONE[(i+row)%4],.029).rotation.y = a
	k.cyl(root,Vector3.UP*.978,1.75,1.76,.205,STONE[1],20)
	k.ball(root,Vector3.UP*1.215,Vector3(1.58,1.61,1.58),STONE[2],16)
	k.cyl(root,FLUE-Vector3.UP*.751,.467,.349,1.52,MORTAR,9)
	k.cyl(root,FLUE-Vector3.UP*.155,.473,.48,.231,Wayside.IRON,9)
	k.cyl(root,FLUE-Vector3.UP*.31,.412,.419,.068,k.BRASS,9)
	var mouth := Vector3(0,1.382,1.505)
	k.cyl(root,mouth,.829,.829,.276,TIMBER,20).rotation.x = PI*.5
	k.cyl(root,mouth+Vector3.BACK*.127,.74,.74,.058,Color("89382b"),20).rotation.x = PI*.5
	for i in 11:
		var a := PI*i/10.
		var centre := mouth+Vector3(cos(a)*.975,sin(a)*.975,-.063)
		k.box(root,centre,Vector3(.363,.319,.594),STONE[i%3],.039).rotation.z = a
	for side: int in [-1,1]:
		k.box(root,Vector3(.966*side,1.219,1.466),Vector3(.358,.361,.532),STONE[0],.039)
	k.box(root,Vector3(0,.524,1.527),Vector3(2.24,.99,.323),MORTAR,.022)
	for row in 3:
		for j in 4:
			var base := Vector3((j-1.5)*.55,.157+.31*row,1.662)
			k.box(root,base,Vector3(.54,.31,.145),STONE[(row+j)%4],.016)
	k.box(root,Vector3(0,1.028,1.639),Vector3(2.42,.212,.804),STONE[1],.032)
	k.star(root,Vector3(0,2.371,1.768),.147,k.GOLD,8)
	for i in range(-2,3):
		var centre := Vector3(i*.224,1.201,1.699+sin(i*1.5)*.043)
		k.cyl(root,centre,.106,.11,.365,Color("502436"),8).rotation.x=PI*.5
		k.cyl(root,centre+Vector3.BACK*.186,.074,.072,.02,k.mat(Color("ef401a"),0,1.25),8).rotation.x=PI*.5
	k.batch_town(root)
	_flames = k.group(root,"Beech fire",Vector3(0,1.213,1.687))
	for i in range(-3,4):
		var h := .485+.19*cos(i*2.3)-.051*absf(i)
		var tongue := Vector3(i*.162,h*.51,0)
		k.ball(_flames,tongue,Vector3(.16,h*.61,.087),k.mat(Color("ff5018"),0,1.59),8).rotation.z = -.19*cos(i)
		k.cyl(_flames,tongue+Vector3(0,h*.24,.07),.114,.002,h*1.44,k.mat(Color("ffae1c"),0,1.93),7).rotation.z = .147
	k.batch_town(_flames)
	_smoke = k.group(root,"Bread smoke",FLUE)
	for i in PUFFS:
		k.ball(_smoke,Vector3.ZERO,Vector3.ONE*.01,Color("ffe9cc"),8)

func _table(root: Node3D) -> void:
	root.position = Road.ground(BOARD)
	root.rotation.y = TABLE_ANGLE
	k.box(root,Vector3.UP*.934,Vector3(2.29,.143,1.14),k.WOOD,.057)
	for side in [-1,1]:
		for end in [-1,1]:
			k.box(root,Vector3(.847*side,.446,.373*end),Vector3(.147,.926,.147),TIMBER)
	k.box(root,Vector3(0,1.021,0),Vector3(1.896,.046,.842),CANVAS,.015)
	Wayside.sack(k,root,Vector3(.536,1.04,-.04))
	for row in 2:
		for i in 2:
			var p := Vector3(i*.56-.741,1.177,row*.414-.227)
			k.ball(root,p,Vector3(.314,.191,.218),Color("dc7125"),11)
			for cut in [-1,0,1]:
				k.ball(root,p+Vector3(cut*.123,.164-absf(cut)*.02,0),Vector3(.033,.027,.124),CANVAS,7).rotation.y = -.416
	k.batch_town(root)


func footways(ground,mask:Image) -> void:
	# The same stones reach right up to the two handles. Keep the
	# original oven pavement and queue clear in the middle.
	const Sites := preload("res://room_3d/branch_sites.gd")
	const BREAD_LANE := -971.46
	const STOOP := 1.51
	var end := Vector2(Sites.door("mill_bakery").x,BREAD_LANE)
	ground._paint(mask,Vector2(23,BREAD_LANE),end,1.94,Road.LAND.position,.46)
	for id in ["mill_bakery","grain_lodge"]:
		var mat := Sites.door(id)
		ground._paint(mask,Vector2(mat.x,BREAD_LANE),mat,STOOP,Road.LAND.position,.46)
	# The broad lanes meet the threshing square. Separate short paths
	# connect the new cottage doors to the walkable edges of each loop.
	ground._paint(mask,Vector2(88,-981),Vector2(113,-981),9.3,Road.LAND.position,.55)
	ground._paint(mask,Road.GRANARY,STOREHOUSE,2.34,Road.LAND.position,.49)
	ground._paint(mask,Vector2(-48,-976.5),Vector2(-5,-976.5),1.41,Road.LAND.position,.5)
	for i in range(BACK_ROWS,HOMES.size()):
		var plot:Vector3 = HOMES[i]
		var pos := Vector2(plot.x,plot.y)
		var lane:Array = Road.WEST_LANE if pos.x<0. else Road.EAST_LANE
		var best := Vector2.INF
		for n in range(1,lane.size()):
			var close := Geometry2D.get_closest_point_to_segment(pos,lane[n-1],lane[n])
			if close.distance_squared_to(pos)<best.distance_squared_to(pos):
				best = close
		ground._paint(mask,pos,best,1.22,Road.LAND.position,.52)

func verges(town) -> void:
	town._bench(Vector2(-24,-978.4))
	town._bench(Vector2(119,-981),-PI*.5)
	town._bench(Vector2(70,-996))
	for p:Vector2 in POSTS:
		town._lamp(Road.ground(p),town.LAMP_DIAMETER,false)
	town._block(town,Vector3(2*SILO_RADIUS,10.,2*SILO_RADIUS),true).position = Road.ground(STOREHOUSE)
	town.stream.detail(STOREHOUSE,"Community granary",_silo)
	town.stream.detail(Road.GRANARY,"Market bunting",_parade)

func _silo(root:Node3D) -> void:
	root.position = Road.ground(STOREHOUSE)
	k.cyl(root,Vector3.UP*.46,3.52,3.42,1.,MORTAR,12)
	k.cyl(root,Vector3.UP*4.52,3.27,3.08,7.68,CANVAS,12)
	for i in 12:
		var frame := k.group(root,"Granary bay")
		frame.rotation.y = TAU*i/12.
		k.box(frame,Vector3(0,4.4,3.09),Vector3(.2,7.25,.22),TIMBER)
		if i%2==0:
			k.box(frame,Vector3(0,6.41,3.15),Vector3(.89,1.3,.25),TIMBER,.054)
			k.box(frame,Vector3(0,6.41,3.29),Vector3(.67,1.09,.07),k.lantern(SUN,.72,true))
		else:
			k.box(frame,Vector3(0,3.99,3.18),Vector3(1.25,2.6,.15),TEAL)
			k.star(frame,Vector3(0,4.1,3.29),.54,GOLD,8)
	for y:float in [1.,5.33,7.53]:
		k.cyl(root,Vector3.UP*y,3.37,3.34,.29,BRICK,12)
	k.cyl(root,Vector3.UP*9.6,4.08,.38,3.82,SUN,12)
	k.cyl(root,Vector3.UP*8.49,3.57,3.32,.33,MELON,12)
	k.cyl(root,Vector3.UP*11.99,.59,.57,1.,TIMBER,8)
	k.cyl(root,Vector3.UP*12.87,1.,.048,1.16,TEAL,8)
	k.box(root,Vector3(0,1.46,3.18),Vector3(2.56,2.86,.24),TIMBER)
	for i in 8:
		k.box(root,Vector3((i-3.5)*.286,1.39,3.34),Vector3(.255,2.74,.1),BRICK.lightened(.08))
	for side:float in [-1.,1.]:
		for i in 3:
			Wayside.sack(k,root,Vector3(side*(2.01+i*.53),0,2.62-i*.29))
	k.batch_town(root)

func _parade(root:Node3D) -> void:
	root.position = Road.ground(Road.GRANARY)
	var a := Road.ground(POSTS[2])-root.position+Vector3.UP*3.24
	var b := Road.ground(POSTS[3])-root.position+Vector3.UP*3.24
	for end:Vector3 in [a,b]:
		k.cyl(root,end+Vector3.UP*.94,.055,.055,2.66,TIMBER,6)
	var last := a+Vector3.UP*2.12
	const FLAGS := 38
	for i in range(1,FLAGS+1):
		var t := float(i)/FLAGS
		var high := a.lerp(b,t)+Vector3.UP*(2.12-.85*absf(sin(PI*t*2.)))
		k.rod(root,last,high,.023,TIMBER,5)
		var mid := high.lerp(last,.5)
		var c:Color = [CANVAS,MELON,TEAL,SUN][i%4]
		k.box(root,mid-Vector3.UP*.26,Vector3(.62,.49,.06),c)
		k.cyl(root,mid-Vector3.UP*.62,0.,.433,.31,c,4).rotation.y = PI*.25
		last = high
	k.batch_town(root)
