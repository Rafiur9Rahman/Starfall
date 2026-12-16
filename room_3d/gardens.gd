extends RefCounted
## Planting beside the west roads. The farm and the cottages share the
## grove instancer, keeping even a whole field down to a handful of meshes.
const Kit := preload("res://room_3d/kit.gd")
const SEED := 2461
const BARK := Color("704037")
const EARTH := Color("814136")
const MOSS := Color("28664e")
const LEAF := Color("53a354")
const LIME := Color("a2ca50")
const CORAL := Color("ff5847")
const PEACH := Color("ffa44b")
const FENCE := Color("ffe5af")
const FRUIT_RADIUS := .33
const WILLOW_RADIUS := .63
const ORCHARD := Vector2(-112,-5)
const TREE_STEP := Vector2(5.25,4.5)
const BEDS := [Vector2(-134,-51),Vector2(-134,-39),Vector2(-120,-17)]
const FIELD_DEPTH := 9.0
const WHEAT_ROWS := 11
const PUMPKIN_ROWS := 7
const GARDEN_DEPTH := 2.65
const PATH_WIDTH := 2.44
const BORDER_WIDTH := 2.72
const YARD_OFFSET := 3.22
const WILLOWS := [Vector2(-91,69),Vector2(-116,74),Vector2(-61,60),Vector2(-63,73)]
var k: Kit
var rng := RandomNumberGenerator.new()

func build(town) -> void:
	k = town.kit
	rng.seed = SEED
	_fields(town)
	_orchard(town)
	_cottages(town)
	_willows(town)
	town._bench(Vector2(-99,-7.4),PI)
	town._bench(Vector2(-61,67),-PI*.5)

func _pose(at: Vector2, yaw: float, height := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(1,height,1)),Vector3(at.x,0,at.y))

func _fields(town) -> void:
	const SHEAVES := 17
	# Survey once in seed order. Streaming a plot again must never reroll
	# either its crops or the later orchard and willow transforms.
	var grain := []
	var pumpkins := []
	for centre: Vector2 in BEDS:
		var gourds: bool = centre==BEDS.back()
		var rows := PUMPKIN_ROWS if gourds else WHEAT_ROWS
		var size := Vector2(rows,FIELD_DEPTH)
		var origin := centre-size*.5
		town.reserve_plot(Rect2(origin,size))
		town.stream.detail(centre,"Furrows",_furrows.bind(centre,rows))
		for row in rows:
			var x := origin.x+row+.5
			for j in SHEAVES:
				var position := Vector2(x+rng.randf_range(-.1,.1),origin.y+.43+j*.5)
				if gourds:
					if j%2==0:
						pumpkins.append(_pose(position,rng.randf()*TAU,rng.randf_range(.78,1.12)))
				else:
					grain.append(_pose(position,rng.randf()*TAU,rng.randf_range(.75,1.16)))
	var wheat := k.group(town,"Wheat")
	for i in 4:
		var dir := Vector3.BACK.rotated(Vector3.UP,i*TAU/4)
		var head := dir*.24+Vector3.UP*rng.randf_range(.64,.89)
		k.rod(wheat,dir*.1+Vector3.UP*.09,head,.037,Color("ce8834"),4)
		k.cyl(wheat,head,.082,.045,.28,k.GOLD if i%2 else FENCE,5).rotation.z = dir.x*.33
	town.stream.prepare(k,wheat,grain)
	var vine := k.group(town,"Pumpkin patch")
	k.ball(vine,Vector3(0,.32,0),Vector3(.33,.26,.33),Color("fa7326"),8)
	k.cyl(vine,Vector3.UP*.6,.055,.031,.18,BARK,5).rotation.z=.4
	for side in [-1,1]:
		k.ball(vine,Vector3(.29*side,.23,0),Vector3(.23,.074,.19),LEAF if side>0 else MOSS,6).rotation.z=.37*side
	town.stream.prepare(k,vine,pumpkins)

func _furrows(soil: Node3D, centre: Vector2, rows: int) -> void:
	k.box(soil,Vector3(centre.x,.018,centre.y),Vector3(rows,.06,FIELD_DEPTH),EARTH)
	for row in rows:
		var x := centre.x-rows*.5+row+.5
		k.box(soil,Vector3(x,.071,centre.y),Vector3(.68,.1,FIELD_DEPTH-.2),Color("ac6040"))
	k.batch_town(soil)

func _orchard(town) -> void:
	const ROWS := 3
	const COLS := 5
	town.reserve_plot(Rect2(ORCHARD,Vector2(COLS-1,ROWS-1)*TREE_STEP).grow(1.9))
	var poses := [[],[]]
	for i in COLS:
		for j in ROWS:
			# The riverside road bends through this corner of the orchard.
			if i==0 and j==ROWS-1:
				continue
			var pos := ORCHARD + Vector2(i,j)*TREE_STEP
			poses[(i+j)%2].append(_pose(pos,rng.randf()*TAU,rng.randf_range(.89,1.13)))
			var trunk: StaticBody3D = town._block(town,Vector3(FRUIT_RADIUS*2,2.4,FRUIT_RADIUS*2),true)
			trunk.position = Vector3(pos.x,0,pos.y)
	for variety in poses.size():
		var tree := k.group(town,"Orchard")
		k.cyl(tree,Vector3.UP*1.25,FRUIT_RADIUS,.19,2.5,BARK,7)
		for i in 4:
			var axis := Vector3.BACK.rotated(Vector3.UP,i*TAU/4)
			var branch := axis*.92+Vector3.UP*(2.65+.1*i)
			k.rod(tree,Vector3.UP*1.24,branch,.105,BARK,5)
			k.ball(tree,branch,Vector3(1.18,1.05,1.18),LEAF if i%2 else MOSS,7)
			for j in 4:
				var radial := axis.rotated(Vector3.UP,(j-1.5)*.56)
				var pos := branch+radial*(.95 if j%2 else 1.12)-Vector3.UP*(.63 if j%2 else .16)
				k.ball(tree,pos,Vector3.ONE*.2,PEACH if variety else CORAL,6)
				k.ball(tree,pos+Vector3(.055,.21,0),Vector3(.13,.045,.08),LIME,5).rotation.z=.45
		k.ball(tree,Vector3.UP*3.77,Vector3(1.42,1.07,1.44),LEAF if variety else Color("78b453"),8)
		town.stream.prepare(k,tree,poses[variety])

func _cottages(town) -> void:
	# Gardens stop before the kerb, with a clear path from the street to
	# the door. One solid bed per side avoids snagging on every picket.
	var homes := {
		0.0:[Vector2(-102,59),Vector2(-92,57),Vector2(-100,-22),Vector2(-91,-30)],
		PI:[Vector2(-99,-44),Vector2(-65,110),Vector2(-55,110)],
		PI*.5:[Vector2(-123,57),Vector2(-123,67)]
	}
	var poses := []
	for yaw: float in homes:
		for point: Vector2 in homes[yaw]:
			var pose := _pose(point,yaw).translated_local(Vector3.BACK*YARD_OFFSET)
			poses.append(pose)
			town.reserve_plot(Rect2(point,Vector2.ZERO).grow(YARD_OFFSET+GARDEN_DEPTH))
			for side in [-1,1]:
				var bed: StaticBody3D = town._block(town,Vector3(BORDER_WIDTH,.93,GARDEN_DEPTH))
				var centre := Vector3(side*(PATH_WIDTH+BORDER_WIDTH)*.5,0,GARDEN_DEPTH*.5)
				bed.transform = pose.translated_local(centre)
	var garden := k.group(town,"Cottage garden")
	for i in 4:
		k.box(garden,Vector3(0,.025,.37+i*.68),Vector3(1.58,.073,.54),Color("b68c72"),.03)
	for side in [-1,1]:
		var x: float = side*(PATH_WIDTH+BORDER_WIDTH)*.5
		k.box(garden,Vector3(x,.12,1.3),Vector3(BORDER_WIDTH,.24,2.49),EARTH)
		_pickets(garden,Vector3(x,0,2.46),0)
		_pickets(garden,Vector3(side*3.83,0,1.31),PI*.5)
		var gate := Vector3(side*1.28,0,2.46)
		k.box(garden,gate+Vector3.UP*.6,Vector3(.22,1.2,.22),k.WOOD)
		k.cyl(garden,gate+Vector3.UP*1.24,.18,.0,.28,k.GOLD,4)
		for i in 4:
			for j in 3:
				var pos := Vector3(x-.95+i*.63,.51+j*.09,.51+j*.68)
				k.ball(garden,pos,Vector3(.46,.41,.48),MOSS if (i+j)%2 else LEAF,6)
				for bloom in 3:
					var at := pos+Vector3(rng.randf_range(-.24,.24),.36,rng.randf_range(-.23,.23))
					var tint: Color = [CORAL,Color("ed91b5"),FENCE,k.GOLD][(j+i+bloom)%4]
					k.ball(garden,at,Vector3(.14,.16,.14),tint,5)
	town.stream.prepare(k,garden,poses)

func _pickets(root: Node3D, pos: Vector3, yaw: float) -> void:
	var run := k.group(root,"Pickets",pos)
	run.rotation.y = yaw
	for y in [.31,.7]:
		k.box(run,Vector3(0,y,0),Vector3(2.53,.11,.09),Color("d59767"))
	for i in range(-3,4):
		var top := 1.0-absf(i)*.049
		k.box(run,Vector3(i*.375,top*.5,.062),Vector3(.19,top,.11),FENCE)
		k.cyl(run,Vector3(i*.375,top+.075,.062),.134,0,.15,FENCE,4).rotation.y=PI*.25

func _willows(town) -> void:
	var poses := []
	for pos: Vector2 in WILLOWS:
		town.reserve_plot(Rect2(pos,Vector2.ZERO).grow(4.0))
		poses.append(_pose(pos,rng.randf()*TAU,rng.randf_range(.94,1.1)))
		var trunk: StaticBody3D = town._block(town,Vector3(WILLOW_RADIUS*2,4,WILLOW_RADIUS*2),true)
		trunk.position = Vector3(pos.x,0,pos.y)
	var tree := k.group(town,"Weeping willow")
	k.cyl(tree,Vector3.UP*2.2,WILLOW_RADIUS,.35,4.4,BARK,9)
	k.ball(tree,Vector3.UP*5.94,Vector3(3.22,2.08,3.12),Color("52ae87"),10)
	for i in 8:
		var radial := Vector3.BACK.rotated(Vector3.UP,i*TAU/8)
		var fork := radial*1.7+Vector3.UP*rng.randf_range(4.5,5.3)
		k.rod(tree,Vector3.UP*2.13,fork,.27,BARK,6)
		k.ball(tree,fork+radial*.57,Vector3(1.92,1.69,1.96),Color("368c76") if i%2 else MOSS,8)
		for j in 5:
			var reach := radial.rotated(Vector3.UP,(j-2)*.15)
			var top := fork+reach*1.89+Vector3.UP*.58
			var bend := fork+reach*rng.randf_range(2.22,2.57)-Vector3.UP*.84
			var tip := bend-reach*.14
			tip.y = rng.randf_range(2.1,3.26)
			var tint := Color("70b871") if j%2 else Color("309574")
			_frond(tree,top,bend,.42,.28,tint)
			_frond(tree,bend+Vector3.UP*.22,tip,.34,.04,tint)
	town.stream.prepare(k,tree,poses)

func _frond(tree: Node3D, a: Vector3, b: Vector3, ra: float, rb: float, tint: Color) -> void:
	var leaves := k.cyl(tree,(a+b)*.5,rb,ra,a.distance_to(b),tint,5)
	leaves.quaternion = Quaternion(Vector3.UP,(a-b).normalized())
