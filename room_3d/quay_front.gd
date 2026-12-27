extends RefCounted
## A pair of working waterfront plots on existing approaches. The shed is
## staff-only. Its animated door has no public latch or player exception.
const Store := preload("res://room_3d/quay_store.gd")
const Walk := Store.Walk
const Arch := preload("res://room_3d/architecture.gd")
const Cottage := preload("res://room_3d/cottage.gd")
const Kit := preload("res://room_3d/kit.gd")
const TEAL := Color("116c70")
const RED := Color("b63744")
const HONEY := Color("f49b3e")
const PAINT := Color("ffe0a0")
const NIGHT := Color("163353")
const SIGN_HEIGHT := 3.64
const HALF := 1.70
const GATE := HALF-Arch.JAMB_INSET
const BAYS := 2.81
const SIGN_RANGE := 36.
const WIDTH := 7.76
const HEIGHT := 4.95
const DEPTH := 6.18
const LEDGE := DEPTH*.5
const FACE := 1.14
const CRATE := Vector3(-2.52,1.0,LEDGE+.29)
var fruit: Array[Node3D] = []
var k: Kit
var plaque: Label3D
var shed_door: Arch

func build(town, pos: Vector3, size: Vector3) -> bool:
	var where := Vector3(pos.x,0,pos.y)
	var market := where==Walk.ADDRESS
	if not market and where!=Walk.SHED:
		return false
	k = town.kit
	var title := "Quay Stores" if market else "Packing Shed"
	var lot := k.group(town,title,where)
	var at := Walk.DOOR if market else Walk.LOFT
	var door := k.group(lot,"Quay step",at-where)
	var arch := StoreDoor.new() if market else Arch.new()
	arch.k = k
	arch._door(door,true)
	if market:
		town.entries.shop_wall(town,lot,size,Walk.ID,arch,at,GATE)
		plaque = town._text(lot,"CLOSED",Vector3(BAYS,1.45,LEDGE+.40),.0058,false)
		plaque.visibility_range_end = SIGN_RANGE
	else:
		shed_door = arch
		_allotment(lot)
		town._block(lot,size)
	town._fade_light(arch.door_spill)
	town._footprint(lot,size)
	town.sight.box(town,where+Vector3.UP*HEIGHT*.5,Vector3(WIDTH,HEIGHT,DEPTH))
	town._pool(at+Vector3(2.11 if market else 1.49,2.27,.61),Color("ffac51"),1.57,4.96)
	var label: Label3D = town._text(lot,title.to_upper(),Vector3(0,SIGN_HEIGHT,LEDGE+FACE+.095),.0074,false)
	label.visibility_range_end = SIGN_RANGE
	k.batch_town(door)
	var model := k.group(town,"Merchants’ gables")
	_front(model,market)
	town.stream.prepare(k,model,[Transform3D(Basis.IDENTITY,where)])
	return true

func _front(root: Node3D, market: bool) -> void:
	var tint := TEAL if market else RED
	var variant := Cottage.GARDEN if market else Cottage.BRICK
	var style: Array = Cottage.STYLES[variant]
	var light := k.lantern(Cottage.GLASS[variant],1.,true)
	var shell := Cottage.new()
	var gap := HALF if market else Arch.DOOR_HALF_WIDTH
	Arch.wall_course(k,root,Vector3.UP*HEIGHT*.5,Vector3(WIDTH,HEIGHT,DEPTH),style[0],Arch.INSIDE_LINTEL,0.,gap)
	k.box(root,Vector3(0,1.54,-LEDGE),Vector3(gap*2.+.14,3.1,.11),style[0])
	for band in [[.24,.48,Cottage.STONE],[.57,.18,k.WOOD],[3.17,.21,k.DARK],[HEIGHT-.16,.32,tint],[HEIGHT-.32,.05,k.BRASS]]:
		Arch.wall_course(k,root,Vector3.UP*band[0],Vector3(WIDTH+.09,band[1],DEPTH+.12),band[2],Arch.INSIDE_LINTEL,0.,gap)
	var upper := k.group(root,"Warehouse tiles",Vector3.UP*(HEIGHT-Cottage.WALL.y))
	upper.scale = Vector3(1.04,1.,1.09)
	shell._roof(k,upper,style,light,variant)
	var face := k.group(root,"Shopfront",Vector3.BACK*LEDGE)
	for side in [-1,1]:
		for x in [gap+.28,3.79]:
			k.box(root,Vector3(x*side,HEIGHT*.5,0),Vector3(.17,HEIGHT,DEPTH+.17),k.DARK)
		# A solid cottage uses one bar across the entire building.
		# Leave the same opening as the plaster on the two working doors.
		var opening := Arch.INSIDE_LINTEL-upper.position.y if side>0 else 0.
		for level in [1.58,3.58]:
			for part in Cottage.window_parts(light):
				var at := Vector3(0,level+part[0],side*1.53)
				var span := Vector3(Cottage.WALL.x+part[3],part[2],part[1])
				Arch.wall_course(k,upper,at,span,part[4],opening,0.,gap/upper.scale.x)
		for y in [1.91,3.98] if market else [3.98]:
			var centre := Vector3((BAYS if market else 2.52)*side,y,.08)
			var width := 1.66 if market else 2.19
			var h := 2.05 if y<3. else 1.13
			k.box(face,centre,Vector3(width,h,.21),k.DARK)
			k.box(face,centre,Vector3(width-.22,h-.15,.25),light)
			for i in [-1,1]:
				k.box(face,centre+Vector3.RIGHT*i*width*.15,Vector3(.063,h,.27),tint)
			k.box(face,centre,Vector3(width-.1,.07,.31),tint)
		k.box(face,Vector3(side*(BAYS if market else 2.55),.83,.26),Vector3(1.79 if market else 2.16,.16,.58),k.DARK)
		if market and side>0:
			k.box(face,Vector3(BAYS,1.45,.29),Vector3(1.86,.57,.14),NIGHT)
			for dy in [-.29,.29]:
				k.box(face,Vector3(BAYS,1.45+dy,.29),Vector3(1.88,.048,.17),k.GOLD)
		elif market:
			_window_box(face,Vector3(side*BAYS,1.0,.29))
		else:
			_loading_bay(face,side)
		var base := Vector3(side*(gap+.36),2.84,.51)
		k.rod(face,base+Vector3.FORWARD*.48,base,.053,k.DARK)
		k.cyl(face,base+Vector3.DOWN*.27,.13,.18,.46,k.lantern(HONEY,1.7),8)
		for h in [.0,.51]:
			k.cyl(face,base+Vector3.DOWN*h,.2,.17,.123,k.BRASS,8)
		k.rod(face,Vector3(side*1.88,4.04,.11),Vector3(side*1.88,4.04,FACE),.068,k.DARK)
		k.cyl(face,Vector3(side*1.88,3.87,FACE),.045,.045,.34,k.BRASS,6)
		k.star(face,Vector3(side*1.93,SIGN_HEIGHT,FACE+.055),.156,k.GOLD,6)
	if market:
		for i in range(-8,9):
			var cover := PAINT if i%2 else tint
			k.box(face,Vector3(.426*i,4.44,.74),Vector3(.43,.082,1.62),cover).rotation.x=.31
			k.ball(face,Vector3(.426*i,4.17,1.48),Vector3(.223,.177,.073),cover,8)
	else:
		k.box(face,Vector3(0,4.43,.71),Vector3(4.91,.11,1.71),Cottage.SHINGLES).rotation.x=.31
		for i in range(-4,5):
			k.box(face,Vector3(.563*i,4.5,.71),Vector3(.06,.08,1.71),k.WOOD).rotation.x=.31
		k.box(face,Vector3(0,4.152,1.5),Vector3(5.,.175,.15),k.DARK)
	k.box(face,Vector3(0,SIGN_HEIGHT,FACE),Vector3(4.42,.73,.14),k.BRASS)
	k.box(face,Vector3(0,SIGN_HEIGHT,FACE+.032),Vector3(4.32,.64,.096),tint)
	k.box(face,Vector3(0,.02,.88),Vector3(gap*2.+.34,.035,1.54),tint)
	for z in [1.41,1.53]:
		k.box(face,Vector3(0,.044,z),Vector3(gap*2.+.27,.01,.052),HONEY)

func _box(root: Node3D, at: Vector3) -> void:
	k.box(root,at,Vector3(1.68,.31,.45),k.WOOD)
	for y in [-.11,.11]:
		k.box(root,at+Vector3.UP*y,Vector3(1.7,.063,.5),k.BRASS)

func _window_box(root: Node3D, at: Vector3) -> void:
	_box(root,at)
	for i in range(-3,4):
		var plant := at+Vector3(.215*i,.195,.072)
		k.ball(root,plant,Vector3(.159,.169,.135),Cottage.LEAVES,7)
		k.ball(root,plant+Vector3(.031,.124,.099),Vector3.ONE*.079,Cottage.FLOWERS[(i+3)%3],6)

func _loading_bay(face: Node3D, side: int) -> void:
	# Slatted doors and braced tea chests stay within the existing sill.
	var centre := Vector3(2.52*side,1.91,.072)
	k.box(face,centre,Vector3(2.22,2.05,.15),k.DARK)
	for i in range(-3,4):
		k.box(face,centre+Vector3(.293*i,0,.06),Vector3(.263,1.97,.079),Cottage.PLANKS)
	if side<0:
		_box(face,CRATE-Vector3.BACK*LEDGE)
		var vane := centre+Vector3(0,.21,.136)
		k.cyl(face,vane,.565,.565,.113,k.BRASS,20).rotation.x=PI*.5
		k.cyl(face,vane+Vector3.BACK*.043,.491,.491,.129,NIGHT,20).rotation.x=PI*.5
		for blade in 6:
			var angle := blade*PI/3
			var spoke := Vector3(sin(angle),cos(angle),0.)
			k.box(face,vane+Vector3.BACK*.129+spoke*.276,Vector3(.143,.34,.04),HONEY).rotation.z=-angle+.27
		k.ball(face,vane+Vector3.BACK*.16,Vector3.ONE*.139,k.GOLD)
	else:
		for j in 3:
			var at := centre+Vector3([-.48,.48,.13][j],-.65 if j<2 else .12,.309)
			k.box(face,at,Vector3(.94,.74,.25),k.WOOD)
			for y in [-.32,.32]:
				k.box(face,at+Vector3(0,y,.149),Vector3(.934,.093,.061),Cottage.COPPER)
			k.box(face,at+Vector3.BACK*.152,Vector3(.92,.083,.055),Cottage.COPPER).rotation.z=side*.55*(-1 if j==0 else 1)
			k.box(face,at+Vector3(.14,.11,.216),Vector3(.253,.169,.027),PAINT).rotation.z=.08*j

func _allotment(lot: Node3D) -> void:
	for i in Store.CRATE:
		var apple := k.group(lot,"Willa’s apples",CRATE+Vector3((i-(Store.CRATE-1)*.5)*.375,.227,.064))
		k.ball(apple,Vector3.ZERO,Vector3.ONE*.179,RED if i%2 else HONEY,9)
		k.ball(apple,Vector3(.052,.17,0),Vector3(.105,.052,.047),Cottage.LEAVES,7).rotation.z=.39
		k.batch_town(apple)
		for mesh in apple.get_children():
			if mesh is GeometryInstance3D:
				mesh.visibility_range_end = SIGN_RANGE
		fruit.append(apple)

func supply(count: int) -> void:
	for i in fruit.size():
		fruit[i].visible = i<count

# Two half doors let someone carrying a crate pass a customer in the
# middle. Only the leaves move. The existing latch still admits each
# player separately, even while Willa has both doors open.
class StoreDoor extends Arch:
	const BOARDS := 8
	const EDGE_INSET := .017
	const LEAF := HALF-EDGE_INSET
	var left: Node3D

	func _door(parent: Node3D, street := false) -> void:
		door_spill = passage(k,parent,INSIDE_LINTEL,street,HALF)
		left = _wing(parent,-1)
		door_hinge = _wing(parent,1)
		k.box(parent,Vector3(0,3.,.209),Vector3(2.*HALF+.46,.218,.29),OAK,.031)
		k.box(parent,Vector3(0,3.064,.209),Vector3(2.*HALF+.48,.055,.30),k.BRASS)

	func _wing(parent: Node3D, side: int) -> Node3D:
		var hinge: Node3D = k.group(parent,"Store hinge",Vector3(side*LEAF,0,HINGE.z))
		hinge.set_meta(&"animated",true)
		var root: Node3D = k.group(hinge,"Painted oak",Vector3(-side*LEAF*.5,0,LEAF_Z-HINGE.z))
		k.box(parent,Vector3(side*(HALF+.09),1.537,.203),Vector3(.18,3.07,.254),PANEL,.03)
		var plank := LEAF/BOARDS
		for i in BOARDS:
			var x := (i+.5)*plank-LEAF*.5
			k.box(root,Vector3(x,1.46,0),Vector3(plank-.002,2.85,LEAF_THICKNESS),OAK,.012)
		for y in [.34,2.60]:
			k.box(root,Vector3(.52*side,y,.068),Vector3(.56,.09,.049),k.BRASS,.02)
			k.ball(root,Vector3(.28*side,y,.101),Vector3.ONE*.053,k.GOLD,6)
		# Paired gold stars and painted panels echo the awning.
		k.box(root,Vector3(0,1.94,.071),Vector3(.86,.86,.043),k.BRASS,.03).rotation.z = PI/4
		k.box(root,Vector3(0,1.94,.096),Vector3(.76,.76,.026),TEAL,.02).rotation.z = PI/4
		k.star(root,Vector3(0,1.94,.120),.436,k.GOLD,8)
		k.box(root,Vector3(-side*.653,1.036,.081),Vector3(.14,.25,.084),k.BRASS,.016)
		k.ball(root,Vector3(-side*.653,1.036,.167),Vector3.ONE*.092,k.GOLD)
		k.batch(hinge)
		return hinge

	func set_door_open(amount: float) -> void:
		super(amount)
		left.rotation.y = -amount*OPEN_ANGLE
