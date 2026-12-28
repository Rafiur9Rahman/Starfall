extends RefCounted
## Planting beside the west roads. The farm and the cottages share the
## grove instancer, keeping even a whole field down to a handful of meshes.
const Kit := preload("res://room_3d/kit.gd")
const Foliage := preload("res://room_3d/tree_foliage.gd")
const SEED := 2461
const PEACH_LEAVES := [Color("235c4b"), Color("33804b"), Color("5faa42"), Color("abcd52")]
const APPLE_LEAVES := [Color("175344"), Color("237750"), Color("419847"), Color("8fc949")]
const WILLOW_LEAVES := [Color("126557"), Color("258563"), Color("4aa862"), Color("8bc95c")]
const WILLOW_LIMBS := 8
const TRAILS := 6
const ORCHARD_SPREAD := 1.86
const ORCHARD_RISE := 2.55
const FRUIT_FORK := 1.25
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
const VARIETIES := ["apple","orange","pear"]
const PEAR_GOLD := Color("ceea54")
const PEAR_TOP := Color("b0d743")
var harvest: Array[Dictionary] = []
var suncrest_harvest:Array[Dictionary] = []
var roadside_harvest:Array[Dictionary] = []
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
		town.meadow.clearings.append(Rect2(origin,size))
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
	var poses := [[],[],[]]
	for i in COLS:
		for j in ROWS:
			# The riverside road bends through this corner of the orchard.
			if i==0 and j==ROWS-1:
				continue
			var pos := ORCHARD + Vector2(i,j)*TREE_STEP
			town.meadow.source(Vector3(pos.x,0,pos.y),ORCHARD_RISE,ORCHARD_SPREAD*.76,LIME)
			var variety := (i+j)%VARIETIES.size()
			harvest.append({item=VARIETIES[variety],position=Vector3(pos.x,0,pos.y),stand=Vector3(pos.x,0,pos.y+1.33),tree=true})
			poses[variety].append(_pose(pos,rng.randf()*TAU,rng.randf_range(.89,1.13)))
			var trunk: StaticBody3D = town._block(town,Vector3(FRUIT_RADIUS*2,2.4,FRUIT_RADIUS*2),true)
			trunk.position = Vector3(pos.x,0,pos.y)
	# Share the three wind-animated crown meshes across both towns. Use
	# independent angles so additions leave the old river orchard intact.
	const Road := preload("res://room_3d/suncrest_route.gd")
	const ROWS_NORTH := [5.,12.]
	for col in 6:
		for row in ROWS_NORTH.size():
			var p := Road.ORCHARD+Vector2(-14+6*col,ROWS_NORTH[row])
			var at := Road.ground(p)
			var variety := (col+row)%VARIETIES.size()
			_fruit_tree(town,poses,suncrest_harvest,variety,at,at+Vector3.BACK*1.33,col*2.4+row)
	const Stops := preload("res://room_3d/wayside.gd")
	for i in Stops.STOPS.size():
		if not Stops.bears_fruit(i):
			continue
		for side in 2:
			var p := Stops.seat(i)+Stops.direction(i)*Stops.TREE_GAP*(-1. if side==0 else 1.)
			var stand := Stops.K.ground(p-Stops.away(i)*1.33)
			var base:Vector3 = Stops.K.ground(p)
			_fruit_tree(town,poses,roadside_harvest,(i+side)%VARIETIES.size(),base,stand,i*.92+side)
			var radius := Vector3(ORCHARD_SPREAD,ORCHARD_RISE,ORCHARD_SPREAD)
			town.stream.cutaways[base] = AABB(base+Vector3.UP*ORCHARD_RISE-radius,2.*radius)
	for variety in poses.size():
		var tree := k.group(town,"Orchard")
		var crown := Foliage.new()
		var palette := PEACH_LEAVES if variety else APPLE_LEAVES
		var phase := .7*variety
		crown.trunk(FRUIT_RADIUS,2.63,Vector3(.13,0,.09))
		crown.broadleaf(palette,FRUIT_FORK,ORCHARD_SPREAD,ORCHARD_RISE,phase)
		crown.ground(FRUIT_RADIUS,Color("ffe0c2"))
		for i in Foliage.FORKS:
			var angle := i*TAU/Foliage.FORKS+phase
			var axis := Foliage.direction(angle)
			var branch := Foliage.branch_tip(i,FRUIT_FORK,ORCHARD_SPREAD,ORCHARD_RISE,phase)
			for j in (3 if i%3==0 else 2):
				var radial := axis.rotated(Vector3.UP,(j-.5)*.25)
				var pos := branch+radial*(.63+.107*j)+Vector3.UP*(-.45+.19*j)
				var point := pos+Vector3.UP*.245-radial*.08
				crown.limb(point+Vector3.UP*.17-radial*.22,pos,.028,.019,BARK,4)
				if VARIETIES[variety]=="pear":
					k.ball(tree,pos-Vector3.UP*.044,Vector3(.174,.17,.174),PEAR_GOLD,8).set_meta(&"wind",true)
					k.ball(tree,pos+Vector3.UP*.091,Vector3(.113,.145,.113),PEAR_TOP,8).set_meta(&"wind",true)
				else:
					k.ball(tree,pos,Vector3(.188,.21,.188),PEACH if variety else CORAL,8).set_meta(&"wind",true)
				crown.leaf(point,point+Foliage.direction(angle+1.28)*.27+Vector3.UP*.09,.102,LIME)
		crown.plant(k,tree)
		town.stream.prepare(k,tree,poses[variety])

func _fruit_tree(town,poses:Array,collection:Array,variety:int,at:Vector3,stand:Vector3,spin:float) -> void:
	var centre := at+Vector3.UP*ORCHARD_RISE
	town.sight.crown(town,centre,ORCHARD_SPREAD*.76)
	var trunk:StaticBody3D = town._block(town,Vector3(FRUIT_RADIUS*2,2.4,FRUIT_RADIUS*2),true)
	trunk.position = at
	poses[variety].append(Transform3D(Basis(Vector3.UP,spin),at))
	collection.append({item=VARIETIES[variety],position=at,stand=stand,tree=true})

func _cottages(town) -> void:
	# Gardens stop before the kerb, with a clear path from the street to
	# the door. One solid bed per side avoids snagging on every picket.
	var poses := []
	for lot in town.layout.neighbourhood.cottages:
		if not lot.garden:
			continue
		var pose := _pose(lot.centre,lot.yaw).translated_local(Vector3.BACK*YARD_OFFSET)
		poses.append(pose)
		town.reserve_plot(Rect2(lot.centre,Vector2.ZERO).grow(YARD_OFFSET+GARDEN_DEPTH))
		for side in [-1,1]:
			var bed: StaticBody3D = town._block(town,Vector3(BORDER_WIDTH,.93,GARDEN_DEPTH))
			var centre := Vector3(side*(PATH_WIDTH+BORDER_WIDTH)*.5,0,GARDEN_DEPTH*.5)
			bed.transform = pose.translated_local(centre)
	var garden := k.group(town,"Cottage garden")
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
		town.meadow.source(Vector3(pos.x,0,pos.y),4.4,2.7,WILLOW_LEAVES[3])
		poses.append(_pose(pos,rng.randf()*TAU,rng.randf_range(.94,1.1)))
		var trunk: StaticBody3D = town._block(town,Vector3(WILLOW_RADIUS*2,4,WILLOW_RADIUS*2),true)
		trunk.position = Vector3(pos.x,0,pos.y)
	var tree := k.group(town,"Weeping willow")
	var crown := Foliage.new()
	crown.trunk(WILLOW_RADIUS,4.73,Vector3(-.21,0,.1))
	crown.ground(WILLOW_RADIUS,Color("ffb3ba"),7)
	crown.tuft(Vector3.UP*6.26,Vector3(3.04,1.76,2.88),.47,WILLOW_LEAVES[2])
	for i in WILLOW_LIMBS:
		var angle := i*TAU/WILLOW_LIMBS
		var radial := Foliage.direction(angle)
		var fork := radial*1.7+Vector3.UP*(4.81+.35*sin(i*1.89))
		var bend := radial*1.26+Vector3.UP*3.32
		crown.limb(Vector3.UP*2.04,bend,.32,.237)
		crown.limb(bend,fork,.24,.14)
		crown.tuft(fork+radial*.59,Vector3(1.99,1.5,1.91),angle,WILLOW_LEAVES[i%2])
		crown.tuft(fork+radial*.24+Vector3.UP*1.28,Vector3(1.65,1.31,1.65),-angle,WILLOW_LEAVES[2+i%2])
		for j in TRAILS:
			var a := angle+(j-2.5)*TAU/(TRAILS*WILLOW_LIMBS)
			var strand := i*TRAILS+j
			var top := Foliage.direction(a)*(3.08+.32*sin(strand*1.89))
			top.y = 5.67+.44*sin(angle*3+.41*j)
			_cascade(crown,top,a,strand)
	crown.plant(k,tree)
	town.stream.prepare(k,tree,poses)

# Each trail bows out over the crown, then divides into loose pairs of leaves.
func _cascade(crown: Foliage, top: Vector3, angle: float, strand: int) -> void:
	const STEPS := 7
	const LOWEST := 2.13
	var fall := top.y-LOWEST-.67*(1+sin(strand*1.81))
	var d := Foliage.direction(angle)
	var side := d.cross(Vector3.UP)
	var at := top
	for step in STEPS:
		var t := float(step+1)/STEPS
		var reach := sin(t*2.1)*(.94+.1*cos(strand))
		var end := top+d*reach+side*.17*sin(3*t+strand)-Vector3.UP*t*fall
		var width := .28-.18*t
		var tint: Color = WILLOW_LEAVES[1+((strand+step/3)%3)]
		# Overlap the next leaf along its connecting stem, even on a bend.
		crown.leaf(at,end+at.direction_to(end)*.24,width,tint)
		var sway := side*(.37 if step%2 else -.37)
		crown.leaf(at,end+sway*(1.21-t*.6)+d*.18,width*.7,WILLOW_LEAVES[2+strand%2])
		at = end
