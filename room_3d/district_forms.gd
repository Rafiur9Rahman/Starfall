extends RefCounted
const Entry := preload("res://room_3d/architecture.gd")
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
const DOME_RADIUS := 7.5
const DOME_Y := 7.5
const DOME_SECTIONS := 8
const ORBIT_LIGHT := Color("79e8fb")
const BOWL_RADIUS := 1.74
const GLOBE_Y := 2.68
const HALL := Vector3(14,6.5,8)
const TENT_RADIUS := 6.6
const TENT_EAVE := 4.1
const TENT_PEAK := 10.2
const BEACON_RADIUS := 3.45
const LANTERN_Y := 15.6
var k: Kit
var glass: StandardMaterial3D
var trim: StandardMaterial3D
var _window_mesh: ArrayMesh

class WindSails extends Node3D:
	const REVOLUTION_SECONDS := 23.0

	func _process(delta: float) -> void:
		if is_visible_in_tree() and not Settings.reduced_motion:
			rotate_z(TAU*delta/REVOLUTION_SECONDS)

func build(town) -> void:
	k = town.kit
	glass = k.lantern(Color("ffae4d"),.95,true)
	trim = k.mat(k.GOLD,.22,.23)
	_site(town,"Windmill Farm",_mill.bind(town),MILL_RADIUS)
	_site(town,"Observatory",_observatory,DOME_RADIUS)
	_starlights(town,town.layout.LANDMARKS["Observatory"])
	_site(town,"Artisan Row",_hall)
	_site(town,"Festival Green",_marquee,TENT_RADIUS)
	_site(town,"Starfall Harbour",_lighthouse.bind(town),BEACON_RADIUS)

func _site(town, label: String, builder: Callable, radius := 0.0) -> void:
	# Collision and the map must exist even when only a distant guest is here.
	var pos: Vector2 = town.layout.LANDMARKS[label]
	var size := Vector3(radius*2,HALL.y,radius*2) if radius>0 else HALL
	var body: Node3D = town.kit.group(town,"Gallery plot") if label=="Artisan Row" else town._block(town,size,radius>0)
	body.position = Vector3(pos.x,0,pos.y)
	town._footprint(body,size)
	town.stream.detail(pos,label,_visual.bind(label,body.position,builder))

func _visual(parent: Node3D, label: String, at: Vector3, builder: Callable) -> void:
	var root := k.group(parent,label,at)
	builder.call(root)
	k.batch_town(root)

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

func _window_model(root: Node3D) -> ArrayMesh:
	var window := k.group(root,"Window model")
	k.box(window,Vector3(0,0,-.15),Vector3(1.28,1.85,.35),k.DARK,.05)
	k.box(window,Vector3.BACK*.05,Vector3(1.05,1.58,.08),glass)
	k.box(window,Vector3.BACK*.1,Vector3(.09,1.62,.06),k.DARK)
	k.box(window,Vector3(0,.27,.1),Vector3(1.12,.1,.06),k.DARK)
	k.box(window,Vector3(0,-.93,.04),Vector3(1.47,.14,.3),trim,.04)
	var mesh := k.town_mesh(window)
	window.free()
	return mesh

func _windows(root: Node3D, placements: Array[Transform3D]) -> void:
	# Share the frame, glowing pane and trim across landmarks. Each building
	# owns only its local transforms so unloading it frees its instance buffer.
	if not _window_mesh:
		_window_mesh = _window_model(root)
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = _window_mesh
	instances.instance_count = placements.size()
	for i in placements.size():
		instances.set_instance_transform(i,placements[i])
	var windows := MultiMeshInstance3D.new()
	windows.name = "Windows"
	windows.multimesh = instances
	root.add_child(windows)

func _mill(root: Node3D, town) -> void:
	var eave := AXLE.y+.8
	k.cyl(root,Vector3.UP*eave*.5,MILL_RADIUS-.16,2.64,eave,LINEN,FACES)
	_ring(root,.36,MILL_RADIUS,.72,SLATE)
	_ring(root,3.56,3.64,.28,k.WOOD)
	_ring(root,eave,3.3,.42,k.DARK)
	k.cyl(root,Vector3.UP*(eave+1.6),3.55,.08,3.17,RED,FACES)
	k.ball(root,Vector3.UP*(eave+3.22),Vector3.ONE*.25,trim)
	_entry(root,MILL_RADIUS-.08,k.WOOD)
	var windows: Array[Transform3D] = []
	for i in 8:
		var angle := i*TAU/8
		var facing := Basis(Vector3.UP,angle)
		windows.append(Transform3D(facing,facing*Vector3(0,5.4,3.28)))
	_windows(root,windows)
	k.rod(root,AXLE-Vector3.BACK*1.8,AXLE,.26,k.DARK)
	var rotor := WindSails.new()
	rotor.name = "Wind sails"
	rotor.position = AXLE
	rotor.set_meta(&"animated",true)
	root.add_child(rotor)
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
	k.batch_town(rotor)
	rotor.rotation.z = PI*.21
	town.animate_near(rotor,Vector2(root.position.x,root.position.z))

func _observatory(root: Node3D) -> void:
	_ring(root,DOME_Y*.5,DOME_RADIUS-.36,DOME_Y,Color("aa93be"))
	_ring(root,.38,DOME_RADIUS,.76,SLATE)
	_ring(root,3.72,DOME_RADIUS-.07,.32,k.INDIGO)
	_ring(root,DOME_Y-.23,DOME_RADIUS,.47,k.INDIGO)
	_ring(root,DOME_Y,DOME_RADIUS,.12,trim)
	var windows: Array[Transform3D] = []
	for i in 16:
		var a := i*TAU/16
		var wall := k.group(root,"Arcade")
		wall.rotation.y = a
		windows.append(wall.transform.translated_local(Vector3(0,5.49,DOME_RADIUS-.23)))
		if i>0:
			windows.append(wall.transform.translated_local(Vector3(0,2.1,DOME_RADIUS-.23)))
		k.cyl(wall,Vector3(0,3.7,DOME_RADIUS-.42).rotated(Vector3.UP,PI/16),.22,.2,7.3,k.INDIGO)
		k.star(wall,Vector3(0,3.72,DOME_RADIUS-.02),.29,trim)
	_windows(root,windows)
	# The portico and playable door stay loaded with their collision shell.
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

func _starlights(town, site: Vector2) -> void:
	# Brass armillary lamps frame the north approach between the two forks.
	for side: int in [-1,1]:
		var p := site+Vector2(side*9.45,4.25)
		town.reserve_plot(Rect2(p,Vector2.ZERO).grow(BOWL_RADIUS))
		var base: StaticBody3D = town._block(town,Vector3(BOWL_RADIUS*2,.63,BOWL_RADIUS*2),true)
		base.position = Vector3(p.x,0,p.y)
		town._pool(base.position+Vector3.UP*GLOBE_Y,ORBIT_LIGHT,3.1,6.7)
		var label := "West celestial lamp" if side<0 else "East celestial lamp"
		town.stream.detail(p,label,_visual.bind(label,base.position,_lamp.bind(town,side)))

func _lamp(plinth: Node3D, town, side: int) -> void:
	_ring(plinth,.27,BOWL_RADIUS,.54,LAPIS)
	_ring(plinth,.56,BOWL_RADIUS,.09,trim)
	_ring(plinth,.61,BOWL_RADIUS-.12,.04,k.mat(TURQUOISE,.18,.6))
	k.cyl(plinth,Vector3.UP*1.06,.55,.24,1.,SLATE)
	_ring(plinth,1.5,.45,.17,trim)
	var centre := Vector3.UP*GLOBE_Y
	k.ball(plinth,centre,Vector3.ONE*.58,k.mat(ORBIT_LIGHT,.1,1.6),16)
	for angle: float in [-.44,.55,1.41]:
		var axis := Vector3.RIGHT.rotated(Vector3.FORWARD,angle*side)
		var start := centre+axis*1.11
		for i in range(1,FACES+1):
			var a := i*TAU/FACES
			var end := centre+(axis*cos(a)+Vector3.BACK*sin(a))*1.11
			k.rod(plinth,start,end,.042,trim,5)
			start = end
	k.star(plinth,centre+Vector3.UP*1.31,.38,glass)
	town._halo(plinth,centre,4.9,ORBIT_LIGHT)

func _hall(root: Node3D) -> void:
	Entry.wall_course(k,root,Vector3.UP*HALL.y*.5,HALL-Vector3(.38,0,.38),Color("f39866"),Entry.INSIDE_LINTEL)
	k.box(root,Vector3(0,1.5,-2),Vector3(2,3,3.8),k.WINE)
	for y in [.3,3.36,HALL.y]:
		Entry.wall_course(k,root,Vector3.UP*y,Vector3(HALL.x,.47,HALL.z),k.DARK,Entry.INSIDE_LINTEL)
	var windows: Array[Transform3D] = []
	for side in [-1,1]:
		var facing := Basis(Vector3.UP,0.0 if side>0 else PI)
		for i in range(-3,4):
			var x := float(i*2)
			if i!=0 or side<0:
				k.box(root,Vector3(x,3.26,3.86*side),Vector3(.17,HALL.y,.25),k.WINE)
			if abs(i)<3:
				windows.append(Transform3D(facing,Vector3(x,5.0,3.86*side)))
			if abs(i)>0:
				windows.append(Transform3D(facing,Vector3(x,1.83,3.86*side)))
		var end_facing := Basis(Vector3.UP,PI*.5*side)
		for z in [-2,0,2]:
			for y in [1.83,5.0]:
				windows.append(Transform3D(end_facing,Vector3(6.84*side,y,z)))
	_windows(root,windows)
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
	# An artist's palette above Skyglass. The buskers keep the mosaic.
	var sign := k.group(root,"Paint and brush",Vector3(0,8.09,4.59))
	sign.rotation.z = .22
	k.ball(sign,Vector3.ZERO,Vector3(1.26,.957,.135),LINEN,20)
	k.ball(sign,Vector3(-.679,-.21,.146),Vector3(.241,.191,.037),k.INDIGO,10)
	var daubs := [RED,Color("ed8130"),Kit.GOLD,Color("36ba72"),Color("478ac6"),Color("9444a5")]
	for i in daubs.size():
		var a := i*.573+.067
		k.ball(sign,Vector3(-cos(a)*.965,sin(a)*.706,.135),Vector3(.169,.166,.074),daubs[i],9)
	k.rod(sign,Vector3(-.19,-1.05,.229),Vector3(1.014,.36,.229),.081,trim)
	k.rod(sign,Vector3(.873,.193,.229),Vector3(1.128,.5,.229),.117,k.DARK)
	k.ball(sign,Vector3(1.244,.644,.232),Vector3(.171,.317,.14),RED,8).rotation.z = -.67
	k.star(root,Vector3(0,10.84,4.5),.68,glass)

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
	_ring(root,.22,TENT_RADIUS+.02,.44,k.WINE)
	_ring(root,TENT_EAVE-.08,TENT_RADIUS*1.05,.22,k.WINE)
	for side in [-1,1]:
		var flap := k.group(root,"Tent flap")
		flap.rotation.y = 0.0 if side==1 else PI
		_entry(flap,TENT_RADIUS,k.WINE)
	_ring(root,TENT_PEAK+.98,.09,2.7,trim)
	k.box(root,Vector3(1.2,TENT_PEAK+1.58,0),Vector3(2.36,1.33,.06),k.WINE)
	k.star(root,Vector3(1.14,TENT_PEAK+1.58,.05),.55,trim)

func _lighthouse(root: Node3D, town) -> void:
	_ring(root,.45,BEACON_RADIUS,.9,SLATE)
	_ring(root,.93,BEACON_RADIUS-.09,.2,k.BRASS)
	var windows: Array[Transform3D] = []
	for i in 5:
		var radius := BEACON_RADIUS-.25-.28*i
		k.cyl(root,Vector3.UP*(2.25+i*2.5),radius,radius-.28,2.5,LINEN if i%2==0 else RED,FACES)
		if i>0:
			var facing := Basis(Vector3.UP,i*PI*.5)
			windows.append(Transform3D(facing,facing*Vector3(0,2.25+i*2.5,radius-.02)))
	_windows(root,windows)
	_entry(root,BEACON_RADIUS-.15,k.WOOD)
	k.cyl(root,Vector3.UP*13.94,1.8,3.31,.88,k.DARK,FACES)
	_ring(root,14.36,3.33,.22,trim)
	_ring(root,LANTERN_Y,1.8,2.36,k.lantern(Color("ffe687"),1.85))
	for i in 12:
		var ray := Vector3.BACK.rotated(Vector3.UP,i*TAU/12)
		var next := ray.rotated(Vector3.UP,TAU/12)
		k.cyl(root,ray*1.8+Vector3.UP*LANTERN_Y,.11,.11,2.52,k.DARK)
		k.cyl(root,ray*3.07+Vector3.UP*14.95,.07,.07,1.2,k.DARK)
		k.rod(root,ray*3.07+Vector3.UP*15.55,next*3.07+Vector3.UP*15.55,.07,k.DARK)
	_ring(root,16.81,2.41,.24,k.DARK)
	k.cyl(root,Vector3.UP*18.05,2.52,.16,2.25,RED,FACES)
	k.ball(root,Vector3.UP*19.25,Vector3.ONE*.32,trim)
	town._halo(root,Vector3.UP*LANTERN_Y,11,Color("ffdb83"))
