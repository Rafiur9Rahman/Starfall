extends RefCounted
## Tide & Tea. The shopfront faces up the lane, the east gable faces the
## lighthouse. Keep the low terrace flush with the existing walking plane.
const Arch := preload("res://room_3d/architecture.gd")
const Kit := preload("res://room_3d/kit.gd")
const SITE := Vector3(61,0,93.4)
const NAME := "TIDE & TEA"
const EAVES := 4.15
const SHELL := Vector3(7.5,EAVES,4.6)
const FRONT := 2.17
const DISPLAY := Vector3(2.18,1.08,.72)
const COUNTER_AT := Vector3(-2.09,0,FRONT+.355)
const HALF_WIDTH := 3.61
const ROOF_RUN := 2.75
const ROOF_RISE := 1.93
const RIDGE_Y := EAVES+ROOF_RISE
const GABLE_BASE := RIDGE_Y-ROOF_RISE*FRONT/ROOF_RUN
const ROOF_COURSES := 8
const TERRACE := Rect2(55.8,87.6,12.2,8.65)
const BOARDS := 36
const BOARD_PITCH := TERRACE.size.x/BOARDS
const CUT_SPACING := 2.0
const CUT_DEPTH := .54
const TABLE_RADIUS := .58
const TABLE_TOP := .82
const SHADE_RADIUS := 1.49
const SHADE_Y := 2.43
const SECTIONS := 12
const LANTERN := Color("ffaf51")
const OCEAN := Color("144458")
const JADE := Color("247d7a")
const SEAFOAM := Color("86cdb8")
const CORAL := Color("d9473b")
const TILE := Color("235774")
const COPPER := Color("b55c44")
const OAK := Color("a65939")
const MILK := Color("fff2cb")
const LEMON := Color("ffce48")
const LOOKOUT := Vector2(12.4,45.6)
var k: Kit
var glass: StandardMaterial3D
var glow: StandardMaterial3D
var brass: StandardMaterial3D
var nameplates: Array[Dictionary] = []

func build(town) -> void:
	k = town.kit
	glass = k.lantern(Color("ffaf56"),.85,true)
	glow = k.lantern(Color("ffe290"),1.65)
	brass = k.mat(k.GOLD,.24,.21)
	# Keep the footprint and solid furniture in town even while the
	# café is outside the local camera's viewing distance.
	town.reserve_plot(TERRACE)
	town.meadow.clearings.append(TERRACE)
	var shop := k.group(town,NAME,SITE)
	shop.rotation.y = PI
	var wall := k.group(shop,"Harbour porch",Vector3.BACK*SHELL.z*.5)
	var door := Arch.new()
	door.door_spill = Arch.passage(k,wall,2.68,true)
	door.door_hinge = k.group(wall,"Copper hinge",Vector3(.74,0,.14))
	door.door_hinge.set_meta(&"animated",true)
	_door(k.group(door.door_hinge,"Porthole",-door.door_hinge.position))
	for s in [-1,1]:
		k.box(wall,Vector3(.836*s,1.34,.14),Vector3(.2,2.68,.18),OCEAN)
	town._fade_light(door.door_spill)
	k.batch(door.door_hinge)
	k.batch_town(wall)
	town.entries.shop_wall(town,shop,SHELL,"tea",door,wall.global_position)
	town._footprint(shop,SHELL)
	town._block(shop,DISPLAY).position = COUNTER_AT
	var centre := Vector2(SITE.x,SITE.z)
	# Both quay exits see the café on the first few steps outside.
	# Bake its static geometry with the other town models. The actual
	# instance, lettering and weather effects still belong to this cell.
	var model := k.group(town,"Tea house model")
	model.transform = shop.transform
	_cabin(model)
	_roof(model)
	_service(model)
	var front := k.town_mesh(model)
	model.free()
	town.stream.detail(centre,NAME,_shop_part.bind(shop.transform,front,town))
	town.stream.detail(TERRACE.get_center(),"Tea terrace",_deck)
	_register_table(town,Vector2(56.85,88.65),CORAL)
	_register_table(town,Vector2(67,94.45),JADE)
	town._bench(Vector2(58.8,90.1),PI)
	town._bench(Vector2(65.95,91.95),PI*.5)
	# A view back towards the city between the bridges. Keep both the
	# forward view and a normal over-the-shoulder orbit free of woodland.
	town.reserve_plot(Rect2(10,42,8,23))
	town.meadow.clearings.append(Rect2(10.4,44.2,4.,3.2))
	town._bench(LOOKOUT,PI+atan2(LOOKOUT.x,LOOKOUT.y))
	town._pool(SITE+Vector3(0,2.18,-3.8),LANTERN,2.35,6.7)
	town._pool(SITE+Vector3(5.2,2.15,0),LANTERN,1.65,5.5)

func _shop_part(root: Node3D, placement: Transform3D, front: ArrayMesh, town) -> void:
	var shop := k.group(root,NAME)
	shop.transform = placement
	k._piece(shop,Vector3.ZERO,front,null)
	for face in nameplates:
		var plate := k.group(shop,"Enamel sign")
		plate.transform = face.pose
		var label: Label3D = town._text(plate,NAME,Vector3.BACK*.146,face.width*.0025,false)
		label.modulate = MILK
		label.outline_size = 3
	town._text(shop,"OPEN",Vector3(0,2.94,FRONT+.286),.0037,false)
	for side in [-1,1]:
		town._halo(shop,_lantern_at(side)+Vector3.BACK*.12,1.9,LANTERN)

func _cabin(root: Node3D) -> void:
	Arch.wall_course(k,root,Vector3.UP*EAVES*.5,Vector3(HALF_WIDTH*2,EAVES,FRONT*2),JADE,2.68)
	k.box(root,Vector3(0,1.35,-1.3),Vector3(1.9,2.7,1.6),JADE)
	# The roof overhangs the front and back, so the roofline at the
	# walls is a little higher than the copper eaves.
	k.box(root,Vector3.UP*(GABLE_BASE+EAVES)*.5,Vector3(HALF_WIDTH*2,GABLE_BASE-EAVES,FRONT*2),OCEAN)
	for course in 15:
		var y := .19+course*.264
		Arch.wall_course(k,root,Vector3.UP*y,Vector3(7.26,.038,4.38),OCEAN,2.68)
	for y in [.17,.92,3.09,EAVES-.07]:
		Arch.wall_course(k,root,Vector3.UP*y,Vector3(7.41,.16,4.52),OCEAN,2.68,.025)
		Arch.wall_course(k,root,Vector3.UP*(y+.08),Vector3(7.43,.036,4.54),brass,2.68)
	for side: float in [-1.,1.]:
		for z: float in [-FRONT,FRONT]:
			k.box(root,Vector3(HALF_WIDTH*side,2.04,z),Vector3(.21,4.08,.2),OCEAN,.025)
		var gable := k.group(root,"End wall",Vector3(side*HALF_WIDTH,0,0))
		gable.rotation.y = side*PI*.5
		var triangle := SurfaceTool.new()
		triangle.begin(Mesh.PRIMITIVE_TRIANGLES)
		k._facet(triangle,[Vector3(-FRONT,GABLE_BASE,0),Vector3(FRONT,GABLE_BASE,0),
			Vector3(0,RIDGE_Y,0)],Vector3.BACK)
		k._piece(gable,Vector3.ZERO,triangle.commit(),OCEAN)
		_emblem(gable)
		_nameplate(gable,3.71)
		for x: float in [-.87,.87]:
			_glazing(gable,x,1.37)
		var wall := k.group(root,"Clapboard",Vector3(0,0,side*FRONT))
		wall.rotation.y = 0 if side>0 else PI
		for x: float in [-2.07,2.07]:
			_glazing(wall,x,2.11)
		if side>0:
			_nameplate(wall,4.93)
			k.box(wall,Vector3(0,2.94,.24),Vector3(.97,.32,.069),OCEAN,.023)
			k.box(wall,Vector3(0,.049,1.24),Vector3(1.8,.025,1.57),CORAL)
			k.star(wall,Vector3(0,.071,1.34),.31,brass,6).rotation.x = -PI*.5
		else:
			_glazing(wall,0,1.46)

func _glazing(wall: Node3D, x: float, width: float) -> void:
	var pane := k.group(wall,"Window",Vector3(x,1.92,0))
	k.box(pane,Vector3.BACK*.038,Vector3(width+.17,1.81,.13),OCEAN,.04)
	k.box(pane,Vector3.BACK*.11,Vector3(width,1.64,.025),glass)
	k.box(pane,Vector3(0,.49,.13),Vector3(width,.41,.025),glow)
	for sign_x in [-1,1]:
		k.box(pane,Vector3(sign_x*width/6.,0,.145),Vector3(.054,1.64,.06),OCEAN)
	k.box(pane,Vector3(0,.29,.144),Vector3(width,.065,.055),OCEAN)
	k.box(pane,Vector3(0,-.88,.09),Vector3(width+.26,.096,.18),brass,.022)

func _nameplate(wall: Node3D, width: float) -> void:
	var plate := k.group(wall,"Enamel sign",Vector3(0,3.61,.18))
	k.box(plate,Vector3.ZERO,Vector3(width,.89,.18),brass,.076)
	k.box(plate,Vector3.BACK*.085,Vector3(width-.11,.78,.095),OCEAN,.041)
	nameplates.append({pose=wall.transform*plate.transform,width=width})
	for side in [-1,1]:
		k.star(plate,Vector3(side*(width*.5-.29),0,.15),.164,glow)

func _emblem(wall: Node3D) -> void:
	# A little cutter under a star, on a brass-rimmed porthole.
	var crest := k.group(wall,"Cutter",Vector3(0,4.84,.09))
	k.cyl(crest,Vector3.ZERO,.726,.726,.15,brass,24).rotation.x = PI*.5
	k.cyl(crest,Vector3.BACK*.08,.654,.654,.045,TILE,24).rotation.x = PI*.5
	k.box(crest,Vector3(0,-.26,.13),Vector3(.81,.135,.065),CORAL,.03)
	k.box(crest,Vector3(-.046,.125,.13),Vector3(.04,.72,.061),brass)
	var sails := SurfaceTool.new()
	sails.begin(Mesh.PRIMITIVE_TRIANGLES)
	k._facet(sails,[Vector3(-.1,.31,0),Vector3(-.1,-.13,0),Vector3(-.43,-.13,0)],Vector3.BACK)
	k._facet(sails,[Vector3(0,.46,0),Vector3(.4,-.13,0),Vector3(0,-.13,0)],Vector3.BACK)
	k._piece(crest,Vector3.BACK*.14,sails.commit(),glow)
	k.star(crest,Vector3(.31,.29,.15),.12,brass)

func _door(wall: Node3D) -> void:
	k.box(wall,Vector3(0,1.32,.04),Vector3(1.46,2.64,.14),OCEAN,.045)
	k.box(wall,Vector3(0,1.24,.12),Vector3(1.23,2.46,.08),CORAL,.04)
	for i in 4:
		k.box(wall,Vector3((i-1.5)*.26,.56,.17),Vector3(.207,.83,.039),COPPER,.015)
	k.cyl(wall,Vector3(0,1.76,.18),.465,.465,.058,brass,20).rotation.x = PI*.5
	k.cyl(wall,Vector3(0,1.76,.22),.365,.365,.052,glass,20).rotation.x = PI*.5
	k.star(wall,Vector3(0,1.76,.26),.3,glow,6)
	k.ball(wall,Vector3(.45,1.12,.25),Vector3.ONE*.074,brass)

func _awning(wall: Node3D) -> void:
	const STRIPES := 21
	const PITCH := .41
	var width := 6.94/STRIPES
	for i in STRIPES:
		var x := (i-STRIPES*.5+.5)*width
		var tint := MILK if i%2 else CORAL
		k.box(wall,Vector3(x,2.88,.63),Vector3(width, .071,1.36),tint,.014).rotation.x = PITCH
		k.box(wall,Vector3(x,2.52,1.248),Vector3(width,.24,.074),tint,.026)
		k.cyl(wall,Vector3(x,2.407,1.248),width*.5,width*.5,.071,tint,14).rotation.x = PI*.5
	for side in [-1,1]:
		var x: float = side*3.38
		k.rod(wall,Vector3(x,2.08,0),Vector3(x,2.59,1.21),.04,brass)

func _roof(root: Node3D) -> void:
	var pitch := atan2(ROOF_RISE,ROOF_RUN)
	var span := Vector2(ROOF_RUN,ROOF_RISE).length()
	for side: float in [-1.,1.]:
		var slope := k.group(root,"Copper eaves",Vector3.UP*RIDGE_Y)
		slope.rotation.x = side*pitch
		k.box(slope,Vector3(0,0,side*span*.5),Vector3(7.96,.18,span),TILE,.04)
		for i in ROOF_COURSES:
			var z := side*span*(i+1)/ROOF_COURSES
			k.box(slope,Vector3(0,.092,z),Vector3(7.98,.08,.09),OCEAN,.024)
		for x in [-3.95,3.95]:
			k.box(slope,Vector3(x,0,side*span*.5),Vector3(.14,.23,span),COPPER,.036)
		k.box(slope,Vector3(0,0,side*span),Vector3(8.06,.18,.15),brass,.032)
	k.rod(root,Vector3(-4,RIDGE_Y+.05,0),Vector3(4,RIDGE_Y+.05,0),.14,COPPER,12)
	k.box(root,Vector3(2.6,5.92,-.65),Vector3(.57,1.97,.63),COPPER,.04)
	k.box(root,Vector3(2.6,6.92,-.65),Vector3(.73,.21,.79),OCEAN,.03)

func _lantern_at(side: int) -> Vector3:
	return Vector3(side*.838,2.05,FRONT+.39)

func _service(shop: Node3D) -> void:
	_awning(k.group(shop,"Canopy",Vector3.BACK*FRONT))
	for side in [-1,1]:
		var light := k.group(shop,"Ship lantern",_lantern_at(side))
		k.cyl(light,Vector3.ZERO,.145,.18,.41,glow,8)
		k.cyl(light,Vector3.UP*.25,.23,.075,.12,OCEAN,8)
		k.cyl(light,Vector3.DOWN*.24,.14,.195,.08,brass,8)
		k.rod(light,Vector3.UP*.3,Vector3.UP*.9,.024,brass)
		for j in 4:
			var offset := Vector3.RIGHT.rotated(Vector3.UP,PI*j*.5)*.16
			k.rod(light,offset+Vector3.UP*.22,offset+Vector3.DOWN*.22,.017,OCEAN)
	var counter := k.group(shop,"Pastries",COUNTER_AT)
	k.box(counter,Vector3.UP*.506,Vector3(2.04,1,.58),OCEAN,.041)
	for x in [-.68,0.,.68]:
		k.box(counter,Vector3(x,.58,.3),Vector3(.59,.62,.05),JADE,.02)
		k.star(counter,Vector3(x,.58,.34),.135,brass)
	k.box(counter,Vector3.UP*1.02,DISPLAY*Vector3(1,.11,1),OAK,.038)
	_tea(counter,Vector3(.75,DISPLAY.y,0))
	for j in 3:
		var plate := Vector3(-.72+j*.45,DISPLAY.y,0)
		k.cyl(counter,plate,.21,.219,.059,MILK)
		if j==1:
			k.cyl(counter,plate+Vector3.UP*.125,.164,.175,.205,OAK)
			k.cyl(counter,plate+Vector3.UP*.228,.18,.18,.047,MILK)
			k.ball(counter,plate+Vector3.UP*.29,Vector3.ONE*.05,CORAL,8)
		else:
			for tier in 2:
				for sign_x in [-1,1]:
					var bun := plate+Vector3(.08*sign_x,.083+tier*.103,.052*sign_x)
					k.ball(counter,bun,Vector3(.092,.079,.113),LEMON,8)

func _tea(parent: Node3D, at: Vector3) -> void:
	var cup := k.group(parent,"Chai",at)
	k.cyl(cup,Vector3.UP*.02,.135,.167,.036,MILK)
	k.cyl(cup,Vector3.UP*.12,.073,.103,.168,MILK)
	k.cyl(cup,Vector3.UP*.198,.108,.108,.027,brass)
	k.cyl(cup,Vector3.UP*.214,.092,.092,.005,k.WOOD)
	for j in 6:
		var a := PI*j/6
		var b := PI*(j+1)/6
		k.rod(cup,Vector3(.088+.065*sin(a),.126+.055*cos(a),0),
			Vector3(.088+.065*sin(b),.126+.055*cos(b),0),.016,MILK,6)

static func _board_cut(x: float) -> float:
	return floorf(x/CUT_SPACING)*CUT_DEPTH

static func on_deck(p: Vector2) -> bool:
	var offset := p-TERRACE.position
	var center := (floorf(offset.x/BOARD_PITCH)+.5)*BOARD_PITCH
	return TERRACE.has_point(p) and offset.y>=_board_cut(center)

func _deck(root: Node3D) -> void:
	# Stagger the board ends with the angled approach from the west.
	var deck := k.group(root,"Boards",Vector3(TERRACE.position.x,0,TERRACE.position.y))
	var pitch := BOARD_PITCH
	for i in BOARDS:
		var x := (i+.5)*pitch
		var cut := _board_cut(x)
		var board := Vector3(x,.003,(TERRACE.size.y+cut)*.5)
		k.box(deck,board,Vector3(pitch-.01,.018,TERRACE.size.y-cut),OAK if i%3 else k.WOOD)
		k.box(deck,Vector3(x,.015,cut+.117),Vector3(pitch,.012,.078),brass)
	k.batch_town(deck)

func _register_table(town, point: Vector2, stripe: Color) -> void:
	var at := Vector3(point.x,0,point.y)
	town._block(town,Vector3(TABLE_RADIUS*2,TABLE_TOP,TABLE_RADIUS*2),true).position = at
	town.stream.detail(point,"Tea for two",_table.bind(at,stripe))

func _table(root: Node3D, at: Vector3, stripe: Color) -> void:
	var table := k.group(root,"Parasol",at)
	k.cyl(table,Vector3.UP*.08,.3,.226,.122,OCEAN)
	k.cyl(table,Vector3.UP*.44,.109,.087,.74,OCEAN)
	k.cyl(table,Vector3.UP*(TABLE_TOP-.056),TABLE_RADIUS,TABLE_RADIUS,.106,brass,20)
	k.cyl(table,Vector3.UP*TABLE_TOP,TABLE_RADIUS-.016,TABLE_RADIUS-.016,.044,MILK,20)
	_tea(table,Vector3(.23,TABLE_TOP+.022,-.21))
	_tea(table,Vector3(-.28,TABLE_TOP+.022,.15))
	var juice := Vector3(-.22,TABLE_TOP+.022,-.24)
	k.cyl(table,juice+Vector3.UP*.16,.09,.11,.32,glass)
	k.cyl(table,juice+Vector3.UP*.34,.104,.104,.036,MILK)
	k.rod(table,juice+Vector3.UP*.32,juice+Vector3(.09,.55,0),.02,CORAL)
	k.cyl(table,Vector3.UP*1.52,.046,.046,3.04,OAK)
	k.ball(table,Vector3.UP*(SHADE_Y+.68),Vector3.ONE*.097,brass,8)
	# The canopy has coloured gores above and a matching visible lining
	# so it reads from both the overhead orbit and a seated camera.
	for panel in 2:
		var fabric := SurfaceTool.new()
		fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(panel,SECTIONS,2):
			var tip := Vector3.UP*(SHADE_Y+.61)
			var a := Vector3.UP*SHADE_Y+Vector3.BACK.rotated(Vector3.UP,TAU*i/SECTIONS)*SHADE_RADIUS
			var b := Vector3.UP*SHADE_Y+Vector3.BACK.rotated(Vector3.UP,TAU*(i+1)/SECTIONS)*SHADE_RADIUS
			var hem := (a+b)*.5+Vector3.DOWN*.206
			k.rod(table,tip,a,.015,k.CREAM,6)
			for face in [1.,-1.]:
				k._facet(fabric,[tip,a,b],Vector3.UP*face)
				k._facet(fabric,[a,b,hem],Vector3(hem.x,0,hem.z)*face)
		k._piece(table,Vector3.ZERO,fabric.commit(),stripe if panel else MILK)
	k.batch_town(table)
