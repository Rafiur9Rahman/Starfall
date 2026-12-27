extends RefCounted
## Larkspur's raised bandstand and the promenade on the last stretch to sea.
const Plan := preload("res://room_3d/town_layout.gd")
const Groves := preload("res://room_3d/town_scenery.gd")
const Kit := preload("res://room_3d/kit.gd")
const Cottage := preload("res://room_3d/cottage.gd")
const DARK := Color("502938")
const TIMBER := Color("8e4030")
const PINK := Color("bd4465")
const ROSE := Color("ef7791")
const JADE := Color("157570")
const TEAL := Color("235266")
const SAIL := Color("fee1ac")
const PAVILION := Vector2(-53,138)
const SIGNAL := Vector2(101,181)
const LIGHTS := [
	Vector2(-125,85),Vector2(-132,148),Vector2(-114,155.8),Vector2(-95,145.7),
	Vector2(-81.4,133),Vector2(-81,158),Vector2(-61,143),Vector2(-45,143),
	Vector2(-37,157),Vector2(-23.4,145.6),Vector2(-7,174),Vector2(15,158),
	Vector2(35,146),Vector2(48,157),Vector2(60,171),Vector2(74,145),
	Vector2(94,155),Vector2(90,173),Vector2(78,179),Vector2(90,190)
]
const TREES := [
	Vector2(-145,131),Vector2(-111,136),Vector2(-98,133),Vector2(-91,129),
	Vector2(-142,158),Vector2(-141,176),Vector2(-128,183),Vector2(-116,182),
	Vector2(-102,183),Vector2(-88,185),Vector2(-77,170),Vector2(-71,139),
	Vector2(-64,184),Vector2(-43,185),Vector2(-30,183),Vector2(-16,179),
	Vector2(-4,164),Vector2(-7,186),Vector2(21,168),Vector2(34,184),Vector2(47,187),
	Vector2(33,127),Vector2(46,126),Vector2(57,124),Vector2(86,128),
	Vector2(107,140),Vector2(108,166),Vector2(110,182)
]
const FLOWERS := [
	Vector3(-62,138,0),Vector3(-44,138,0),Vector3(-66,144,0),Vector3(-40,144,1),
	Vector3(-63,158,0),Vector3(-44,158,0),Vector3(-47,170,0),Vector3(-58,170,0),
	Vector3(-30,139,1),Vector3(-21,139,1),Vector3(1,181,1),Vector3(15,168,1),
	Vector3(48,144,0),Vector3(60,144,0),Vector3(97,160,1),Vector3(99,171,0)
]
const BED := Vector3(4.77,.79,1.51)
const SLATS := 8
const ROOF := 4.82
const EDGE := 4.17
var stores := preload("res://room_3d/quay_front.gd").new()
var row := preload("res://room_3d/clover_row.gd").new()
var k:Kit

func build(town) -> void:
	k = town.kit
	town._bench(Vector2(-60,146),PI)
	town._bench(Vector2(-46,146),PI)
	town._bench(Vector2(-90,168),-PI*.5)
	town._bench(Vector2(62,185))
	town._bench(Vector2(96,187))
	for p:Vector2 in LIGHTS:
		town._lamp(Plan.base(p),town.LAMP_DIAMETER,false)
	for i in SLATS:
		var p := PAVILION+Vector2.from_angle(TAU*(i+.5)/SLATS)*EDGE
	town.sight.box(town,Plan.base(PAVILION)+Vector3.UP*4.72,Vector3(9.43,2.88,9.43))
	town.meadow.clearings.append(Rect2(PAVILION-Vector2.ONE*4.6,Vector2.ONE*9.2))
	town.stream.detail(PAVILION,"Larkspur Bandstand",_pavilion)
	var tower:StaticBody3D = town._block(town,Vector3(5.38,11.,5.38),true)
	tower.position = Plan.base(SIGNAL)
	town._footprint(tower,Vector3(5.38,11.,5.38))
	town.stream.detail(SIGNAL,"Port signals",_signal)
	_houses(town)
	_plant(town)
	_market(town)
	_moor(town)

func _houses(town) -> void:
	var groups := [[],[],[]]
	for i in Plan.SOUTH_HOMES.size():
		var pos:Vector3 = Plan.SOUTH_HOMES[i]
		if row.build(town,pos,Groves.HOME_SIZE) or stores.build(town,pos,Groves.HOME_SIZE):
			continue
		var shell:StaticBody3D = town._block(town,Groves.HOME_SIZE)
		shell.position = Vector3(pos.x,0,pos.y)
		shell.rotation.y = PI if pos.z<pos.y else 0.
		town._footprint(shell,Groves.HOME_SIZE)
		groups[i%3].append(Transform3D(shell.basis.scaled(Vector3(1.,.9+.065*(i%4),1.)),shell.position))
	for i in groups.size():
		var home := k.group(town,"Terrace")
		Cottage.new().build(k,home,i)
		town.stream.prepare(k,home,groups[i])

func _plant(town) -> void:
	var plants := Groves.new()
	plants.k = k
	var rows := [[],[],[]]
	for i in TREES.size():
		var p:Vector2 = TREES[i]
		var kind := Groves.MAPLE if i%3==0 else Groves.LINDEN
		var size := .91+.17*(i%4)
		plants._plant(town,rows,Transform3D(Basis(Vector3.UP,i*.67).scaled(Vector3.ONE*size),Plan.base(p)),kind,size)
	for i in [Groves.MAPLE,Groves.LINDEN]:
		var model := k.group(town,"Boulevard trees")
		plants._tree(model,i)
		town.stream.prepare(k,model,rows[i])
	var group := []
	for plant:Vector3 in FLOWERS:
		var frame:StaticBody3D = town._block(town,BED)
		frame.position = Vector3(plant.x,0,plant.y)
		frame.rotation.y = plant.z*PI*.5
		group.append(frame.transform)
	var bed := k.group(town,"Larkspurs")
	k.box(bed,Vector3.UP*.22,BED*Vector3(1.,.57,1.),TIMBER,.05)
	k.box(bed,Vector3.UP*.47,BED*Vector3(1.04,.14,1.05),Kit.BRASS)
	for i in 12:
		var p := Vector3(-2.2+i*.4,.58,sin(1.32*i)*.31)
		k.ball(bed,p,Vector3(.47,.37,.46),VERDANT[i%3],7)
		k.rod(bed,p,p+Vector3.UP*.71,.039,JADE,5)
		for j in 3:
			var tint:Color = [PINK,ROSE,SAIL,Color("af8fee")][(i+int(j==2))%4]
			k.ball(bed,p+Vector3(.07*j-.03,.36+.17*j,.12*cos(j*PI)),Vector3(.15,.19,.15),tint,6)
	town.stream.prepare(k,bed,group)

const VERDANT := [Color("1b573e"),Color("24734c"),Color("529636")]

func _pavilion(root:Node3D) -> void:
	root.position = Plan.base(PAVILION)
	k.cyl(root,Vector3.UP*.018,4.62,4.62,.047,TIMBER,SLATS)
	k.cyl(root,Vector3.UP*.053,4.4,4.4,.028,SAIL,SLATS)
	k.cyl(root,Vector3.UP*.071,3.8,3.8,.018,JADE,SLATS)
	var glass := k.lantern(Kit.GOLD,1.41)
	for i in SLATS:
		var d := Vector2.from_angle(TAU*(i+.5)/SLATS)*EDGE
		var base := Vector3(d.x,0,d.y)
		k.cyl(root,base+Vector3.UP*1.92,.153,.126,3.84,DARK,8)
		for h in [.25,3.42]:
			k.cyl(root,base+Vector3.UP*h,.25,.26,.47,SAIL,8)
			k.cyl(root,base+Vector3.UP*(h+.17),.28,.28,.13,Kit.GOLD,8)
		k.rod(root,base+Vector3.UP*2.96,base*.76+Vector3.UP*3.8,.11,SAIL)
		k.cyl(root,base*.84+Vector3.UP*3.21,.19,.19,.45,glass,8)
	for i in 3:
		var radius := ROOF-i*1.21
		var h := 3.91+i*.76
		k.cyl(root,Vector3.UP*h,radius,radius-.03,.23,Kit.GOLD,SLATS)
		k.cyl(root,Vector3.UP*(h+.48),radius,radius-1.32,.91,JADE if i%2==0 else TEAL,SLATS)
	k.cyl(root,Vector3.UP*6.7,1.11,.04,1.37,TEAL,SLATS)
	k.star(root,Vector3.UP*7.62,.42,glass,8)
	k.batch_town(root)

func _signal(root:Node3D) -> void:
	root.position = Plan.base(SIGNAL)
	k.cyl(root,Vector3.UP*3.68,2.84,2.06,7.45,SAIL,8)
	for i in 8:
		var face := k.group(root,"Port clock")
		face.rotation.y = i*PI*.25
		k.box(face,Vector3(0,4.18,2.13),Vector3(.74,1.51,.26),k.lantern(Kit.GOLD,.86,true))
		k.box(face,Vector3(0,8.,1.79),Vector3(.17,1.95,.19),DARK)
	for y:float in [.65,3.03,6.9]:
		var radius := 2.99-y*.094
		k.cyl(root,Vector3.UP*y,radius,radius,.31,TEAL,8)
	k.cyl(root,Vector3.UP*7.19,2.73,2.71,.35,Kit.GOLD,8)
	k.cyl(root,Vector3.UP*8.,1.59,1.59,1.69,k.lantern(Kit.GOLD,1.23),8)
	k.cyl(root,Vector3.UP*10.06,2.86,.16,2.75,PINK,8)
	k.cyl(root,Vector3.UP*12.,.088,.088,2.38,DARK,7)
	for i in 5:
		k.box(root,Vector3(.31+.62*i,12.56+.088*sin(i),0),Vector3(.63,1.1-.12*i,.079),SAIL if i==1 else JADE)
	k.batch_town(root)

func _market(town) -> void:
	var stalls := [Vector2(46,162),Vector2(56,162),Vector2(66,162),Vector2(-116,130),Vector2(-104,130)]
	for i in stalls.size():
		var p:Vector2 = stalls[i]
		var yaw := PI if p.x>0 else 0.
		var body:StaticBody3D = town._block(town,town.COUNTER)
		body.position = Plan.base(p)
		body.rotation.y = yaw
		var loadout := "fruit" if i%2==0 else "bread"
		town.stream.detail(p,"Quay stall",_canopy.bind(town,body.transform,loadout))

func _canopy(root:Node3D,town,pose:Transform3D,kind:String) -> void:
	root.transform = pose
	town.props.stall(k,root,kind)
	k.batch_town(root)

func _moor(town) -> void:
	for i in 4:
		var p := Vector2(37.+16.*i,207.+sin(i)*3.)
		if absf(p.x-Plan.Region.PORT.x)<9.:
			p.x += 21.
		town.stream.detail(p,"Quay sail",_boat.bind(town,p,i))

func _boat(root:Node3D,town,at:Vector2,i:int) -> void:
	root.position = Vector3(at.x,Plan.Region.WATERLINE,at.y)
	root.rotation.y = -.44+i*.18
	town.harbour._boat(root,town.harbour.JIB_COLOURS[i])
