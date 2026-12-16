extends RefCounted
## Exterior landmarks. The ground-level footprint also drives the minimap.
const Kit := preload("res://room_3d/kit.gd")
const SLATE := Color("514563")
const TURQUOISE := Color("227b83")
const LAPIS := Color("334888")
const RED := Color("d74442")
const LINEN := Color("ffdfa0")
const FACES := 24
const MILL_RADIUS := 4.1
const AXLE := Vector3(0,8.4,4.05)
const SAIL_LENGTH := 5.0
const REVOLUTION_SECONDS := 23.0
const DOME_RADIUS := 7.5
const DOME_Y := 7.5
const DOME_SECTIONS := 8
const HALL := Vector3(14,6.5,8)
const TENT_RADIUS := 6.6
const TENT_EAVE := 4.1
const TENT_PEAK := 10.2
const BEACON_RADIUS := 3.45
const LANTERN_Y := 15.6
const FIELD := Vector3(-132,0,-46)
const FIELD_WIDTH := 11.0
const FIELD_ROWS := 14
var k: Kit
var glass: StandardMaterial3D
var trim: StandardMaterial3D

func build(town) -> void:
	k = town.kit
	glass = k.mat(Color("ffae4d"),0,.95)
	trim = k.mat(k.GOLD,.22,.23)
	_mill(_site(town,"Windmill Farm",MILL_RADIUS))
	_observatory(_site(town,"Observatory",DOME_RADIUS))
	_hall(_site(town,"Artisan Row"))
	_marquee(_site(town,"Festival Green",TENT_RADIUS))
	var tower := _site(town,"Starfall Harbour",BEACON_RADIUS)
	_lighthouse(tower)
	town.light._halo(tower,Vector3.UP*LANTERN_Y,11,Color("ffdb83"))
	_field(k.group(town,"Saffron field",FIELD))

func _site(town, label: String, radius := 0.0) -> Node3D:
	var pos: Vector2 = town.layout.LANDMARKS[label]
	var root := k.group(town,label,Vector3(pos.x,0,pos.y))
	var size := Vector3(radius*2,HALL.y,radius*2) if radius>0 else HALL
	town._block(root,size,radius>0)
	var span := Vector2(size.x,size.z)
	town.layout.buildings.append(Rect2(pos-span*.5,span))
	return root

func _ring(root: Node3D, y: float, radius: float, height: float, material) -> void:
	k.cyl(root,Vector3.UP*y,radius,radius,height,material,FACES)

func _entry(root: Node3D, depth: float, tint: Color) -> void:
	k.box(root,Vector3(0,1.45,depth-.49),Vector3(2.35,2.9,.91),k.DARK,.075)
	for side in [-1,1]:
		k.box(root,Vector3(.49*side,1.3,depth-.03),Vector3(.95,2.6,.1),tint,.04)
		k.box(root,Vector3(.49*side,1.9,depth+.03),Vector3(.63,.89,.035),glass)
		k.ball(root,Vector3(.16*side,1.09,depth+.05),Vector3.ONE*.082,trim,8)
	k.box(root,Vector3(0,2.78,depth),Vector3(2.59,.11,.29),trim,.045)
	k.star(root,Vector3(0,2.77,depth+.16),.27,glass)

func _window(root: Node3D, point: Vector3, yaw: float) -> void:
	var window := k.group(root,"Window",point)
	window.rotation.y = yaw
	k.box(window,Vector3(0,0,-.15),Vector3(1.28,1.85,.35),k.DARK,.05)
	k.box(window,Vector3.BACK*.05,Vector3(1.05,1.58,.08),glass)
	k.box(window,Vector3.BACK*.1,Vector3(.09,1.62,.06),k.DARK)
	k.box(window,Vector3(0,.27,.1),Vector3(1.12,.1,.06),k.DARK)
	k.box(window,Vector3(0,-.93,.04),Vector3(1.47,.14,.3),trim,.04)

func _mill(root: Node3D) -> void:
	var eave := AXLE.y+.8
	k.cyl(root,Vector3.UP*eave*.5,MILL_RADIUS-.16,2.64,eave,LINEN,FACES)
	_ring(root,.36,MILL_RADIUS,.72,SLATE)
	_ring(root,3.56,3.64,.28,k.WOOD)
	_ring(root,eave,3.3,.42,k.DARK)
	k.cyl(root,Vector3.UP*(eave+1.6),3.55,.08,3.17,RED,FACES)
	k.ball(root,Vector3.UP*(eave+3.22),Vector3.ONE*.25,trim)
	_entry(root,MILL_RADIUS-.08,k.WOOD)
	for i in 8:
		var angle := i*TAU/8
		_window(root,Vector3(0,5.4,3.28).rotated(Vector3.UP,angle),angle)
	k.rod(root,AXLE-Vector3.BACK*1.8,AXLE,.26,k.DARK)
	var rotor := k.group(root,"Wind sails",AXLE)
	rotor.set_meta(&"animated",true)
	for blade in 4:
		var arm := k.group(rotor,"Sail")
		arm.rotation.z = blade*PI*.5
		k.box(arm,Vector3.UP*SAIL_LENGTH*.5,Vector3(.23,SAIL_LENGTH,.24),k.WOOD)
		k.box(arm,Vector3(.55,3.12,0),Vector3(1.03,3.54,.08),LINEN)
		k.box(arm,Vector3(1.08,3.12,0),Vector3(.08,3.54,.12),k.WOOD)
		for i in 6:
			k.box(arm,Vector3(.59,1.35+.7*i,0),Vector3(1.21,.09,.15),k.BRASS)
	k.ball(rotor,Vector3.ZERO,Vector3.ONE*.55,k.DARK)
	k.star(rotor,Vector3.BACK*.56,.47,trim)
	k.batch(rotor)
	k.batch(root)
	rotor.rotation.z = PI*.21
	if not Settings.reduced_motion:
		var turn := rotor.create_tween().set_loops()
		turn.tween_property(rotor,^"rotation:z",rotor.rotation.z+TAU,REVOLUTION_SECONDS).from(rotor.rotation.z)

func _field(root: Node3D) -> void:
	# The low furrows are walkable, including between the two beds.
	for side in [-1,1]:
		var z: float = side*5.65
		k.box(root,Vector3(0,.045,z),Vector3(FIELD_WIDTH,.09,9.6),k.WOOD)
		for i in FIELD_ROWS:
			var x := FIELD_WIDTH*((i+.5)/FIELD_ROWS-.5)
			var tint := k.GOLD if i%2 else Color("d77e30")
			k.box(root,Vector3(x,.13,z),Vector3(.58,.24,9.4),tint,.12)
	k.batch(root)

func _observatory(root: Node3D) -> void:
	_ring(root,DOME_Y*.5,DOME_RADIUS-.36,DOME_Y,Color("aa93be"))
	_ring(root,.38,DOME_RADIUS,.76,SLATE)
	_ring(root,3.72,DOME_RADIUS-.07,.32,k.INDIGO)
	_ring(root,DOME_Y-.23,DOME_RADIUS,.47,k.INDIGO)
	_ring(root,DOME_Y,DOME_RADIUS,.12,trim)
	for i in 16:
		var a := i*TAU/16
		var wall := k.group(root,"Arcade")
		wall.rotation.y = a
		_window(wall,Vector3(0,5.49,DOME_RADIUS-.23),0)
		if i>0:
			_window(wall,Vector3(0,2.1,DOME_RADIUS-.23),0)
		k.cyl(wall,Vector3(0,3.7,DOME_RADIUS-.42).rotated(Vector3.UP,PI/16),.22,.2,7.3,k.INDIGO)
		k.star(wall,Vector3(0,3.72,DOME_RADIUS-.02),.29,trim)
	_entry(root,DOME_RADIUS-.08,k.PURPLE)
	# Shared latitudes keep the copper ribs on the same arc as the dome.
	var last := Vector3(0,DOME_Y,DOME_RADIUS-.14)
	for i in range(1,DOME_SECTIONS+1):
		var a := PI*.5*i/DOME_SECTIONS
		var edge := Vector3(0,DOME_Y+5.5*sin(a),(DOME_RADIUS-.14)*cos(a))
		k.cyl(root,Vector3.UP*(last.y+edge.y)*.5,last.z,maxf(.01,edge.z),edge.y-last.y,LAPIS,FACES)
		for j in 8:
			var angle := TAU*j/8
			k.rod(root,last.rotated(Vector3.UP,angle),edge.rotated(Vector3.UP,angle),.105,trim)
		last = edge
	var end := Vector3(6.4,15.9,3.4)
	var axis := Vector3(.84,.57,.45).normalized()
	k.rod(root,end-axis*7,end,1.1,k.BRASS,FACES)
	k.rod(root,end-axis*1.1,end,1.42,k.INDIGO,FACES)
	k.rod(root,end-axis*.24,end,1.5,trim,FACES)
	k.rod(root,end,end+axis*.1,1.27,k.mat(Color("73ebf1"),.2,.75),FACES)
	k.batch(root)

func _hall(root: Node3D) -> void:
	k.box(root,Vector3.UP*HALL.y*.5,HALL-Vector3(.38,0,.38),Color("f39866"))
	for y in [.3,3.36,HALL.y]:
		k.box(root,Vector3.UP*y,Vector3(HALL.x,.47,HALL.z),k.DARK)
	for side in [-1,1]:
		for i in range(-3,4):
			var x := float(i*2)
			k.box(root,Vector3(x,3.26,3.86*side),Vector3(.17,HALL.y,.25),k.WINE)
			if abs(i)<3:
				_window(root,Vector3(x,5.0,3.86*side),0.0 if side>0 else PI)
			if abs(i)>0:
				_window(root,Vector3(x,1.83,3.86*side),0.0 if side>0 else PI)
		for z in [-2,0,2]:
			for y in [1.83,5.0]:
				_window(root,Vector3(6.84*side,y,z),PI*.5*side)
	_entry(root,HALL.z*.5-.08,k.WINE)
	for i in range(-11,12):
		var tint := RED if i%2 else LINEN
		k.box(root,Vector3(.6*i,3.35,4.47),Vector3(.6,.14,1.49),tint).rotation.x=.36
		k.box(root,Vector3(.6*i,2.96,5.14),Vector3(.6,.35,.15),tint,.07)
	var roof := PrismMesh.new()
	roof.size = Vector3(9.1,3.34,14.75)
	k._piece(root,Vector3(0,HALL.y+1.67,0),roof,TURQUOISE).rotation.y=PI*.5
	var gable := PrismMesh.new()
	gable.size = Vector3(7.8,4.34,4.7)
	k._piece(root,Vector3(0,8.67,2.13),gable,k.INDIGO)
	for side in [-1,1]:
		k.rod(root,Vector3(4.05*side,6.36,4.47),Vector3(0,10.84,4.47),.16,trim)
		k.ball(root,Vector3(side*.63-.23,7.65+side*.16,4.54),Vector3(.45,.32,.12),trim)
		k.box(root,Vector3(side*.63+.11,8.4+side*.16,4.54),Vector3(.13,1.5,.12),trim)
	k.box(root,Vector3(.11,9.12,4.54),Vector3(1.41,.24,.12),trim).rotation.z=.25
	k.star(root,Vector3(0,10.84,4.5),.68,glass)
	k.batch(root)

func _marquee(root: Node3D) -> void:
	# Two continuous meshes for alternating cloth panels and scallops.
	for parity in 2:
		var canvas := SurfaceTool.new()
		canvas.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(parity,FACES,2):
			var left := Vector3.BACK.rotated(Vector3.UP,TAU*i/FACES)
			var right := Vector3.BACK.rotated(Vector3.UP,TAU*(i+1)/FACES)
			var outward := (left+right).normalized()
			var a := left*TENT_RADIUS
			var b := right*TENT_RADIUS
			var rim := Vector3.UP*TENT_EAVE
			var edge_a := a*1.05+rim
			var edge_b := b*1.05+rim
			k._facet(canvas,[a,b,b+rim,a+rim],outward)
			k._facet(canvas,[edge_a,edge_b,Vector3.UP*TENT_PEAK],outward)
			k._facet(canvas,[edge_a,edge_b,(edge_a+edge_b)*.5+Vector3.DOWN*.9],outward)
			k.cyl(root,a+rim*.5,.075,.075,TENT_EAVE,k.BRASS,6)
			k.ball(root,edge_a,Vector3.ONE*.155,glass,8)
		k._piece(root,Vector3.ZERO,canvas.commit(),RED if parity else LINEN)
	_ring(root,.22,TENT_RADIUS,.44,k.WINE)
	_ring(root,TENT_EAVE-.08,TENT_RADIUS*1.05,.22,k.WINE)
	for side in [-1,1]:
		var flap := k.group(root,"Tent flap")
		flap.rotation.y = 0.0 if side==1 else PI
		_entry(flap,TENT_RADIUS,k.WINE)
	_ring(root,TENT_PEAK+.98,.09,2.7,trim)
	k.box(root,Vector3(1.2,TENT_PEAK+1.58,0),Vector3(2.36,1.33,.06),k.WINE)
	k.star(root,Vector3(1.14,TENT_PEAK+1.58,.05),.55,trim)
	k.batch(root)

func _lighthouse(root: Node3D) -> void:
	_ring(root,.45,BEACON_RADIUS,.9,SLATE)
	_ring(root,.93,BEACON_RADIUS-.09,.2,k.BRASS)
	for i in 5:
		var radius := BEACON_RADIUS-.25-.28*i
		k.cyl(root,Vector3.UP*(2.25+i*2.5),radius,radius-.28,2.5,LINEN if i%2==0 else RED,FACES)
		if i>0:
			var a := i*PI*.5
			_window(root,Vector3(0,2.25+i*2.5,radius-.02).rotated(Vector3.UP,a),a)
	_entry(root,BEACON_RADIUS-.15,k.WOOD)
	k.cyl(root,Vector3.UP*13.94,1.8,3.31,.88,k.DARK,FACES)
	_ring(root,14.36,3.33,.22,trim)
	_ring(root,LANTERN_Y,1.8,2.36,k.mat(Color("ffe687"),0,1.85))
	for i in 12:
		var ray := Vector3.BACK.rotated(Vector3.UP,i*TAU/12)
		var next := ray.rotated(Vector3.UP,TAU/12)
		k.cyl(root,ray*1.8+Vector3.UP*LANTERN_Y,.11,.11,2.52,k.DARK)
		k.cyl(root,ray*3.07+Vector3.UP*14.95,.07,.07,1.2,k.DARK)
		k.rod(root,ray*3.07+Vector3.UP*15.55,next*3.07+Vector3.UP*15.55,.07,k.DARK)
	_ring(root,16.81,2.41,.24,k.DARK)
	k.cyl(root,Vector3.UP*18.05,2.52,.16,2.25,RED,FACES)
	k.ball(root,Vector3.UP*19.25,Vector3.ONE*.32,trim)
	k.batch(root)
