extends RefCounted
## Tea service uses Juno's existing harbour model and pouring animation.
const Plan := preload("res://room_3d/shop_catalog.gd")
const Quay := Plan.Quay
const Inn := preload("res://room_3d/lodge_set.gd")
const Juno := preload("res://room_3d/harbour_artist.gd")
const Kit := preload("res://room_3d/kit.gd")
const TABLE_X := 5.27
const TABLE_Z := 1.23
const SEAT_RADIUS := 2.08
const POT_COLOURS := {"lemon":Quay.LEMON,"mint":Quay.JADE,"spice":Quay.CORAL}
const MOORINGS := [-6.52,-2.45,3.18]
const SKYLINE := 2.34
const SERVICE := Vector3(0,0,-3.84)
const STEP_HEIGHT := .41
const POUR_TIME := 3.8
var game
var k: Kit
var inn: Inn
var china := Quay.new()
var keeper := Juno.new()
var glass := ShaderMaterial.new()
var boats: Array[Node3D] = []
var cups := {}
var counter_block: StaticBody3D
var time := 0.0
var order := ""
var pouring := 0.0

func build(manager, root: Node3D) -> void:
	game = manager.game
	k = manager.k
	inn = manager.inn
	china.k = k
	china.brass = k.mat(Kit.GOLD,.39)
	inn._floor(root,Plan.SIZE)
	var front := inn._wall(root,Plan.EXIT,PI,Plan.SIZE.x,Quay.OCEAN,true)
	var entrance := Inn.Architecture.new()
	entrance.k = k
	entrance._door(front)
	game.town.entries.room_door("tea",inn,front,entrance)
	game.guild._mark(front,"STARFALL HARBOUR",Vector3(0,3.51,.24),3.43)
	var rear := inn._wall(root,-Plan.EXIT,0,Plan.SIZE.x,Quay.JADE)
	_sea(rear)
	for side in [-1,1]:
		var wall := inn._wall(root,Vector3.RIGHT*side*Plan.SIZE.x*.5,-side*PI*.5,Plan.SIZE.y,Quay.SEAFOAM)
		inn._window(front,side*4.43)
		for x in [-4.86,0,4.86]:
			inn._window(wall,x)
		for x in [-2.49,2.49]:
			inn.architecture._lantern(wall,x,2.96)
		k.batch(wall)
		_table(root,Vector3(side*TABLE_X,0,TABLE_Z))
		for z in [-3.61,3.28]:
			inn._lamp(root,Vector3(side*4.75,3.63,z),2.13,7.82,Quay.MILK)
		for z in [-6.55,6.5]:
			var fern := k.group(root,"Sea fern",Vector3(side*8.04,0,z))
			inn.fixtures.plant(k,fern)
			inn._block(fern,Vector3(.73,1.56,.73))
			k.batch(fern)
	k.batch(front)
	k.batch(rear)
	inn._rug(root,Vector3.BACK*1.86,Vector2(3.36,8.89),Quay.OCEAN)
	inn._lamp(root,Vector3(0,3.38,2.24),1.76,7.82)
	_counter(root)
	_lookout(root)

func _sea(wall: Node3D) -> void:
	var view := QuadMesh.new()
	view.size = Vector2(17.27,3.13)
	glass.shader = preload("res://room_3d/harbour_view.gdshader")
	k._piece(wall,Vector3(0,2.65,.17),view,glass)
	for x in range(-8,9,2):
		k.box(wall,Vector3(x,2.68,.52),Vector3(.098,3.16,.17),Quay.OCEAN)
		k.box(wall,Vector3(x,2.68,.617),Vector3(.027,3.16,.025),Quay.SEAFOAM)
	for y in [1.13,3.78,4.15]:
		k.box(wall,Vector3(0,y,.51),Vector3(17.66,.11,.29),Quay.OCEAN)
		k.box(wall,Vector3(0,y,.671),Vector3(17.66,.026,.04),Quay.LEMON)
	for i in MOORINGS.size():
		var boat := k.group(wall,"Bay sail",Vector3(MOORINGS[i],SKYLINE,.319))
		boat.set_meta(&"animated",true)
		k.box(boat,Vector3.ZERO,Vector3(.81,.105,.066),Quay.OCEAN,.028)
		k.rod(boat,Vector3.ZERO,Vector3.UP*.94,.015,Quay.OAK)
		for side in [-1,1]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var brim := Vector3(.038*side,.12,0)
			k._facet(st,[brim,brim+Vector3.RIGHT*.34*side,brim+Vector3.UP*(.62 if side<0 else .78)],Vector3.BACK)
			k._piece(boat,Vector3.ZERO,st.commit(),Quay.MILK if side<0 else Quay.CORAL)
		boats.append(boat)
	# A low breakwater sits below the beacon even at spyglass zoom.
	for i in range(-4,5):
		var rock := Vector3(6.91+i*.164,2.584-.016*abs(i),.31)
		k.ball(wall,rock,Vector3(.207,.143-.009*abs(i),.101),Quay.OCEAN,8)
		k.ball(wall,rock+Vector3(0,-.094,.065),Vector3(.184,.018,.041),Quay.SEAFOAM,8)
	for i in range(2):
		var deck := Vector3(7.27+i*.245,2.702,.304)
		k.box(wall,deck,Vector3(.21,.154,.141),Quay.MILK)
		k.cyl(wall,deck+Vector3.UP*.121,.196,.028,.125,Quay.CORAL,4)
		k.box(wall,deck+Vector3.BACK*.076,Vector3(.055,.076,.01),Quay.OCEAN)
	# Lighthouse on the far point.
	for i in 5:
		k.cyl(wall,Vector3(6.91,2.75+i*.137,.31),.16-i*.013,.147-i*.013,.142,Quay.CORAL if i%2 else Quay.MILK)
	k.cyl(wall,Vector3(6.91,3.45,.31),.109,.109,.129,k.mat(Quay.LEMON,0,1.8))
	k.cyl(wall,Vector3(6.91,3.61,.31),.177,.011,.2,Quay.OCEAN)
	for side in [-1,1]:
		for i in 12:
			var x := (i+.5)*.696
			var y := 4.19-.51*sin(PI*x/8.36)
			var flag := Vector3(x*side,y,.719)
			k.rod(wall,flag-Vector3.RIGHT*.37,flag+Vector3.RIGHT*.37,.022,Quay.OAK)
			k.cyl(wall,flag+Vector3.DOWN*.164,.016,.232,.37,[Quay.CORAL,Quay.LEMON,Quay.MILK,Quay.JADE][i%4],4)
	game.guild._mark(wall,Quay.NAME,Vector3(0,3.69,.79),2.79)

func _table(root: Node3D, pos: Vector3) -> void:
	var table := k.group(root,"Tea circle",pos)
	inn._block(table,Vector3(2.62,.94,2.62))
	inn._shade(table,Vector2(3.31,3.31))
	k.cyl(table,Vector3.UP*.12,.84,.69,.24,Quay.OCEAN,20)
	k.cyl(table,Vector3.UP*.49,.29,.4,.77,Quay.OAK,16)
	k.cyl(table,Vector3.UP*.84,1.39,1.43,.166,Quay.JADE,24)
	k.cyl(table,Vector3.UP*.93,1.458,1.458,.062,Quay.LEMON,24)
	k.cyl(table,Vector3.UP*.97,1.45,1.45,.03,Quay.MILK,24)
	k.cyl(table,Vector3.UP*.994,.67,.67,.033,Quay.OCEAN,20)
	var pot := k.group(table,"Porcelain",Vector3.UP*1.02)
	pot.scale = Vector3.ONE*1.56
	inn.furniture._teapot(k,pot,china.brass)
	for i in 4:
		var arm := Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)
		var setting := k.group(table,"Cup and saucer",arm*1.04+Vector3.UP*.99)
		setting.rotation.y = (i+1)*PI*.5
		china._tea(setting,Vector3.LEFT*.257)
		k.cyl(setting,Vector3.RIGHT*.242,.19,.223,.034,Quay.JADE)
		for j in 3:
			k.cyl(setting,Vector3(.242,.051+j*.064,0),.123,.125,.062,Quay.LANTERN,9)
		game.shops._chair(root,"tea",pos+arm*SEAT_RADIUS,1)
		var chair: Node3D = game.shops.chairs.tea.back()
		chair.rotation.y = atan2(-arm.x,-arm.z)
	k.batch(table)

func _counter(root: Node3D) -> void:
	var desk := inn._table(root,SERVICE,Vector3(5.32,.94,1.24))
	k.box(desk,Vector3.DOWN*.49,Vector3(5.14,.82,1.11),Quay.OCEAN,.045)
	for i in range(-2,3):
		var p := Vector3(i,-.47,.56)
		k.box(desk,p,Vector3(.91,.59,.063),Quay.JADE,.03)
		k.star(desk,p+Vector3.BACK*.05,.19,Quay.LEMON,6)
	game.guild._mark(desk,"TEA",Vector3(0,-.47,.62),1.07)
	for i in 3:
		var key: String = Plan.TEAS.keys()[i]
		game.shops._jar(desk,Vector3(-2.16+.49*i,0,.16),POT_COLOURS[key])
		var served := k.group(root,"Your tea",SERVICE+Vector3(.05,.95,.28))
		china._tea(served,Vector3.ZERO)
		k.cyl(served,Vector3.UP*.219,.089,.091,.009,POT_COLOURS[key])
		k.ball(served,Vector3(.078,.212,-.079),Vector3(.079,.068,.016),POT_COLOURS[key])
		served.scale = Vector3.ONE*1.38
		served.hide()
		cups[key] = served
	var pot := k.group(desk,"House pot",Vector3(1.83,0,0))
	pot.scale = Vector3.ONE*1.86
	inn.furniture._teapot(k,pot,china.brass)
	k.batch(desk)
	root.add_child(keeper)
	var step := k.group(root,"Pouring step",SERVICE+Vector3.FORWARD*1.31)
	k.box(step,Vector3.UP*STEP_HEIGHT*.5,Vector3(1.44,STEP_HEIGHT,1.27),Quay.OAK,.04)
	inn._block(step,Vector3(1.44,STEP_HEIGHT,1.27))
	keeper.position = step.position+Vector3.UP*STEP_HEIGHT
	keeper.build(k,"juno")
	counter_block = inn._block(keeper,Vector3(.7,1.7,.7))
	inn._lamp(root,SERVICE+Vector3(0,3,.55),2.71,6.68)

func _lookout(root: Node3D) -> void:
	var logbook := inn._table(root,Plan.POINTS.tea.logbook,Vector3(2.23,.98,1.26))
	inn._ledger(logbook)
	game.guild._mark(logbook,"HARBOUR BOOK",Vector3(0,-.24,.64),2.25)
	var stand := k.group(root,"Brass spyglass",Plan.POINTS.tea.spyglass)
	inn._block(stand,Vector3(1.23,1.65,1.28))
	for i in 3:
		k.rod(stand,Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3)*.68,Vector3.UP*1.37,.063,Quay.OAK)
	var tube := k.group(stand,"Scope",Vector3.UP*1.52)
	tube.rotation = Vector3(-1.28,.58,0)
	k.cyl(tube,Vector3.ZERO,.092,.21,1.54,china.brass)
	for side in [-1,1]:
		k.cyl(tube,Vector3.UP*.77*side,.17+side*.053,.17+side*.053,.14,Quay.OCEAN)
	k.cyl(tube,Vector3.UP*.86,.183,.183,.04,Quay.SEAFOAM)
	k.batch(stand)

func prompt(key: String) -> String:
	match key:
		"service": return "Order tea from Juno" if game.town.juno_inside else "Pour yourself a cup"
		"logbook": return "Read the harbour book"
		"spyglass": return "Look through the spyglass"
	return ""

func show_page(who: String) -> void:
	var page: Dictionary = game.story.page(who)
	var label: String = Plan.LABELS[who]
	match who:
		"service":
			if not game.town.juno_inside:
				label = "House pot"
				page.line = "‘I’m serving the terrace. Take a cup and a seat by the water. No charge.’   — Juno"
			elif game.town.supper.table>=0:
				page.line = "Welcome. Lyra and Zella are in the corner. Take any free chair at their table. I’ll put the kettle back on."
			elif game.town.raining:
				page.line = "Leave your wet coat by the door. "+page.line
		"logbook":
			page.line = "Hal drew a map of the old crossings in the margin. Below it, Kit has drawn Hal, asleep in a chair. Someone has added a blanket in blue ink."
			if game.story.tea_order:
				page.line += "\nYour last order    ·    "+Plan.TEAS[game.story.tea_order]
		"spyglass":
			page.line = "The light comes and goes behind a curtain of rain." if game.town.raining else "Three sails in the bay. The lighthouse keeper is flying the same gold pennants as Juno."
	game.hud.show_page("board",page)
	game.hud.nameplate.text = label
	game.hud.role.text = Plan.NAMES.tea

func update_view(delta: float) -> void:
	var serving: bool = game.town.juno_inside
	keeper.visible = serving
	counter_block.collision_layer = game.FURNITURE_LAYER if serving else 0
	if order!=game.story.tea_order:
		order = game.story.tea_order
		pouring = POUR_TIME
		for key in cups:
			cups[key].visible = key==order
	pouring = maxf(0,pouring-delta)
	var who: String = game.town.chatting
	keeper.performing = pouring>0 or who=="service"
	keeper.pose(delta,0,who=="service")
	if not Settings.reduced_motion:
		time += delta
		for i in boats.size():
			boats[i].position.y = SKYLINE+.054*sin(time*1.44+i)
			boats[i].position.x = MOORINGS[i]+.34*sin(time*.28+i)
			boats[i].rotation.z = .067*sin(time*1.12+i)
	var hour: float = game.world_time.hour()
	glass.set_shader_parameter("seconds",time)
	glass.set_shader_parameter("daylight",smoothstep(5,7,hour)*(1.-smoothstep(18,21,hour)))
	glass.set_shader_parameter("sunset",1.-smoothstep(0,2,absf(hour-18.5)))
	glass.set_shader_parameter("rain",float(game.town.raining))
	if who not in Plan.POINTS.tea or who=="street":
		return
	var lens = game.orbit.lens
	var p: Vector3 = Plan.ORIGINS.tea+Plan.POINTS.tea[who]
	if who=="spyglass":
		var aim := Plan.ORIGINS.tea+Vector3(6.92,2.91,-7.2)
		lens.position = aim+Vector3.BACK*2.86
		lens.look_at(aim)
	else:
		lens.position = p+Vector3(2.08,2.48,3.65)
		lens.look_at(p+Vector3.UP*1.23)
	for wall in inn.walls:
		wall.visible = wall.to_local(lens.position).z>game.orbit.CUT_DISTANCE
