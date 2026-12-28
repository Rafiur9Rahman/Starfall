extends RefCounted
## A second indoor space, offset from the lodge so its collisions and seat
## paths stay independent even when the host is in a different building.
const Inn := preload("res://room_3d/lodge_set.gd")
const Order := preload("res://room_3d/guild_order.gd")
const Resident := preload("res://room_3d/resident.gd")
const Kit := preload("res://room_3d/kit.gd")
const North := preload("res://room_3d/northern_road.gd")
const ORIGIN := Vector3(-48,0,0)
const SIZE := Vector2(15,13)
const DOOR := Vector3(0,0,SIZE.y*.5)
const ENTRY := DOOR+Vector3.FORWARD*2.18
const STREET := North.GUILD+Vector3.BACK*1.64
const DESK := Vector3(0,0,-4.42)
const BOARD := Vector3(4.58,0,-5.94)
const MAP := Vector3(-4.5,0,-3.65)
const TABLE := Vector3(4.15,0,1.78)
const SHELVES := Vector3(-7.02,0,1.69)
const POINTS := {"registrar":DESK,"requests":BOARD,"atlas":MAP,"square":DOOR,"archives":SHELVES}
const REACH := {"registrar":2.2,"requests":2.42,"atlas":2.34,"square":2.0,"archives":1.99}
const NAMES := {"registrar":"Nell","requests":"Request board","atlas":"Map of the capital","archives":"Field notes","table":"Party table"}
const PROMPTS := {"registrar":"Talk to Nell","requests":"Read guild requests","atlas":"Study the map","square":"Leave for Central Square","archives":"Read field notes","table":"Check party ledger"}
const TEAL := Color("107872")
const DARK := Color("183953")
const GOLD := Color("ffbb4e")
const PAPER := Color("ffde9f")
const VIEW := 11.5
# Remember only the local player’s street lens. Guests can enter other shops.
var _street_lens := Vector2.INF
const PITCH := 25.0
const DESK_VIEW := Vector3(2.35,2.42,3.44)
const SEATING := Vector2(1.65,.9)
const TABLE_REACH := Vector2(1.06,2.93)
var root: Node3D
var registrar := Resident.new()
var focus := ""
var seats: Array[Node3D] = []
var game
var inn: Inn
var k: Kit
var seal: Node3D

func build(host) -> void:
	game = host
	k = game.kit
	inn = game.lodge.house
	root = k.group(host,"Adventurers' Guild",ORIGIN)
	inn._floor(root,SIZE)
	inn._rug(root,Vector3(0,0,1.32),Vector2(3.1,9.22),TEAL)
	inn._rug(root,TABLE,Vector2(5.07,5.42),DARK)
	var back := inn._wall(root,Vector3.FORWARD*SIZE.y*.5,0,SIZE.x,Inn.PLASTER)
	var front := inn._wall(root,DOOR,PI,SIZE.x,Inn.PLASTER,true)
	# The lodge keeps its own working hinges and spill light.
	var entrance := Inn.Architecture.new()
	entrance.k = k
	entrance._door(front)
	game.town.entries.room_door("guild",inn,front,entrance)
	_mark(front,"CENTRAL SQUARE",Vector3(0,3.58,.24),3.23)
	for side in [-1,1]:
		var wall := inn._wall(root,Vector3.RIGHT*side*SIZE.x*.5,-side*PI*.5,SIZE.y,Inn.INDIGO)
		for x in [-3.98,3.98]:
			inn._window(wall,x)
		inn.architecture._lantern(wall,0,3.26)
		inn._window(front,side*4.42)
		inn._lamp(root,Vector3(side*4.27,3.42,1.18),2.1,6.7)
		inn._lamp(root,Vector3(side*4.4,3.38,-4.1),2.08,5.7)
		_banner(back,side*2.00)
		k.batch(wall)
	_mark(back,"ADVENTURERS’ GUILD",Vector3(0,3.63,.14),2.92)
	_medallion(back,Vector3(0,2.59,.19),.69)
	inn._window(back,MAP.x)
	k.batch(back)
	k.batch(front)
	_counter()
	_requests()
	_atlas()
	_meeting()
	var shelf := k.group(root,"Field journals",SHELVES)
	shelf.rotation.y = PI*.5
	inn.fixtures.bookcase(k,shelf,1)
	inn._block(shelf,Vector3(2.45,3.15,.6))
	k.batch(shelf)
	inn._lamp(root,Vector3(0,3.35,3.9),1.4,6.2)
	root.hide()

func _mark(parent: Node3D, text: String, at: Vector3, width: float) -> void:
	k.box(parent,at,Vector3(width,.54,.11),GOLD,.04)
	k.box(parent,at+Vector3.BACK*.054,Vector3(width-.06,.47,.06),DARK,.025)
	game.town._text(parent,text,at+Vector3.BACK*.094,.00455,false)

func _medallion(parent: Node3D, at: Vector3, r: float) -> void:
	k.cyl(parent,at,r,r,.12,GOLD,32).rotation.x = PI*.5
	k.cyl(parent,at+Vector3.BACK*.06,r*.92,r*.92,.055,DARK,32).rotation.x = PI*.5
	k.star(parent,at+Vector3.BACK*.11,r*.84,GOLD,8)

func _banner(wall: Node3D, x: float) -> void:
	var pennant := k.group(wall,"Guild colours",Vector3(x,3,.22))
	k.box(pennant,Vector3.DOWN*.23,Vector3(.86,2.47,.065),TEAL)
	k.box(pennant,Vector3.UP*1.08,Vector3(1.08,.09,.1),GOLD)
	for dx in [-.39,.39]:
		k.box(pennant,Vector3(dx,-.23,.043),Vector3(.03,2.44,.025),GOLD)
	k.star(pennant,Vector3.BACK*.06,.36,GOLD,4)

func _counter() -> void:
	var counter := inn._table(root,DESK,Vector3(3.95,Inn.COUNTER_HEIGHT,1.14))
	k.box(counter,Vector3.DOWN*.46,Vector3(3.69,.75,1.03),Inn.WALNUT,.035)
	for x in [-1.23,0,1.23]:
		k.box(counter,Vector3(x,-.48,.535),Vector3(1.05,.56,.06),TEAL,.025)
		k.star(counter,Vector3(x,-.48,.59),.21,GOLD,8)
	inn._ledger(counter)
	_mark(counter,"NELL",Vector3(1.39,.18,.29),.88)
	var step := k.group(root,"Reception",DESK+Vector3.FORWARD*1.15)
	k.box(step,Vector3.UP*.12,Vector3(1.5,.24,1.04),Inn.OAK,.03)
	inn._block(step,Vector3(1.5,.25,1.04))
	step.add_child(registrar)
	registrar.position.y = .24
	registrar.build(k,"nell",Resident.ROUTE_ROLES.find(Resident.Role.MECHANIC))
	inn._block(registrar,Vector3(.72,1.68,.72))
	inn._shade(registrar,Vector2(1.28,1.28))
	inn._lamp(root,DESK+Vector3(0,2.85,.48),2.36,5.7)

func _requests() -> void:
	var board := k.group(root,"Requests",BOARD)
	inn._block(board,Vector3(3.84,3.65,.4))
	k.box(board,Vector3.UP*1.96,Vector3(3.84,2.46,.25),Inn.WALNUT,.055)
	k.box(board,Vector3(0,1.96,.13),Vector3(3.55,2.21,.06),Color("a25532"))
	for x in [-1.68,1.68]:
		k.box(board,Vector3(x,1.62,0),Vector3(.16,3.24,.32),Inn.OAK,.025)
		k.ball(board,Vector3(x,3.29,0),Vector3.ONE*.12,GOLD)
	_mark(board,"REQUESTS",Vector3(0,3.44,.13),2.68)
	for x in [-1.13,1.13]:
		for y in [1.47,2.44]:
			var note := k.group(board,"Notice",Vector3(x,y,.18))
			note.rotation.z = x*.11*(1 if y>2 else -1)
			k.box(note,Vector3.ZERO,Vector3(.71,.82,.03),Color("daa775"))
			for row in 4:
				k.box(note,Vector3(0,.15-row*.109,.02),Vector3(.46,.035,.015),Inn.WALNUT)
			k.ball(note,Vector3(0,.32,.04),Vector3.ONE*.057,GOLD)
	k.batch(board)
	var slip := k.group(board,"Apple order",Vector3(0,1.98,.24))
	k.box(slip,Vector3.ZERO,Vector3(1.19,1.65,.05),PAPER,.025)
	_mark(slip,"APPLES",Vector3(0,.53,.07),1.07)
	k.ball(slip,Vector3(0,-.14,.06),Vector3(.31,.29,.11),Color("cb3032"))
	k.ball(slip,Vector3(.12,.166,.07),Vector3(.15,.078,.07),TEAL).rotation.z = .43
	seal = k.group(slip,"Fulfilled",Vector3(.37,-.5,.19))
	_medallion(seal,Vector3.ZERO,.26)

func _atlas() -> void:
	var top := inn._table(root,MAP,Vector3(3.49,.93,2.35))
	k.box(top,Vector3.UP*.015,Vector3(3.16,.03,2.05),Color("ce9956"))
	for x in [-1.51,1.51]:
		k.rod(top,Vector3(x,.078,-1.04),Vector3(x,.078,1.04),.085,PAPER)
	var route := Color("f9cb86")
	k.box(top,Vector3(0,.04,-.14),Vector3(2.82,.016,.11),route)
	for x in [-.64,.78]:
		k.box(top,Vector3(x,.04,.14),Vector3(.1,.02,1.66),route)
		var river := .41+sin((x+1.4)*.78/.35)*.17
		k.box(top,Vector3(x,.134,river),Vector3(.17,.038,.29),Inn.OAK)
	for i in 8:
		var a := Vector3(-1.4+i*.35,.041,.41+sin(i*.78)*.17)
		var b := Vector3(-1.4+(i+1)*.35,.041,.41+sin((i+1)*.78)*.17)
		k.rod(top,a,b,.084,Color("22889b"))
	for x in [-1.1,-.8,-.51,.23,.54,1.07]:
		for z in [-.32,.02]:
			k.box(top,Vector3(x,.087,z),Vector3(.21,.12,.23),Inn.OAK)
			k.cyl(top,Vector3(x,.23,z),.19,0,.19,TEAL,4).rotation.y = PI*.25
	for x in [-.88,-.47,.6,1.07]:
		k.cyl(top,Vector3(x,.21,-.69),.22,.01,.39,DARK,6)
	for x in [-.98,.06,.91]:
		k.rod(top,Vector3(x,.05,.18),Vector3(x,.46,.18),.024,GOLD)
		k.box(top,Vector3(x+.083,.4,.18),Vector3(.18,.13,.032),Color("e04933"))
	for x in [-1.28,-1.1,-.27,.19,.29,1.32]:
		k.cyl(top,Vector3(x,.154,-.6+sin(x*5)*.11),.115,0,.25,Color("388962"),6)
	var rose := k.group(top,"Compass rose",Vector3(1.14,.074,.73))
	rose.rotation.x = -PI*.5
	_medallion(rose,Vector3.ZERO,.19)
	_mark(top,"TOWN MAP",Vector3(0,-.34,1.18),2.1)

func _meeting() -> void:
	var top := inn._table(root,TABLE,Vector3(1.73,.92,3.57))
	k.box(top,Vector3.UP*.012,Vector3(.86,.022,3.57),TEAL)
	inn._ledger(top)
	for side in [-1,1]:
		for row in [-1,1]:
			var seat := k.group(root,"Party chair",TABLE+Vector3(side*SEATING.x,0,row*SEATING.y))
			seat.rotation.y = -side*PI*.5
			inn.furniture.chair(k,seat,false)
			inn._block(seat,Inn.Furniture.READING_SIZE)
			k.batch(seat)
			inn._shade(seat,Vector2(1.45,1.34))
			seat.set_meta(&"lodge_chair",true)
			seats.append(seat)
			game.chairs.append(seat)

func target(body) -> String:
	if not body.in_guild:
		return ""
	var p: Vector3 = body.actor.position-ORIGIN
	for key in POINTS:
		if p.distance_to(POINTS[key])<REACH[key]:
			return key
	if body.nearest_chair():
		return "seat"
	if absf(p.x-TABLE.x)<TABLE_REACH.x and absf(p.z-TABLE.z)<TABLE_REACH.y:
		return "table"
	return ""

func guide(story) -> Array:
	if story.evening.pinned==story.Evening.WATCH and story.evening.watch==story.Evening.Stage.RETURN:
		return ["Adventurers’ Guild","Report to Nell",ORIGIN+DESK]
	var leaving:bool = story.order.active() or story.order.signed_sheet==Order.PAID or not story.order.tin.destination().is_empty()
	var dest := "registrar" if not story.order.member else ("square" if leaving else "requests")
	return ["Adventurers’ Guild",PROMPTS[dest],ORIGIN+POINTS[dest]]

func show_page(which: String) -> void:
	if which==Order.DESK:
		game.fx.greet(which)
	else:
		game.fx.play("paper")
	focus = which
	game.restore_mouse = Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.actor.velocity = Vector3.ZERO
	game.hints.hide()
	if which==Order.BOARD:
		game.hud.show_board(true)
		return
	var page: Dictionary = game.story.page(which)
	if which=="archives":
		page = {line="Field journal, first bell. Look for a sparkling apple basket east of the Sleeping Stag. At Windmill Farm you can pick them straight off the trees. Look for red apples.",options=[]}
	elif which=="table":
		var names := PackedStringArray()
		if game.party and game.party.active:
			for m in game.party.play.members.values():
				if m.body.in_guild:
					names.append(m.body.look.name)
		else:
			names.append(game.look.name)
		page = {line="In the hall    ·    "+", ".join(names)+"\n"+game.story.order.status(),options=[]}
	game.hud.show_page("board",page)
	game.hud.nameplate.text = NAMES[which]
	game.hud.role.text = "Guild receptionist" if which==Order.DESK else "Adventurers’ Guild"

func update_view(delta: float) -> void:
	var speaking := focus==Order.DESK
	registrar.pose(delta,0,speaking)
	if not speaking and focus!=Order.MAP:
		return
	var orbit = game.orbit
	var point := ORIGIN+(DESK if speaking else MAP)
	var offset := DESK_VIEW if speaking else Vector3(0,5.38,2.21)
	if speaking and game.actor.position.x>point.x:
		offset.x = -offset.x
	orbit.lens.position = point+offset
	orbit.lens.look_at(point+Vector3(0,.84,-.24 if speaking else .39))
	for wall in inn.walls:
		wall.visible = wall.to_local(orbit.lens.position).z>orbit.CUT_DISTANCE
	orbit._clear_view()

func place(body, story, entering: bool, saved := Vector3.INF, tavern := false, shop := "") -> void:
	# Keep public-room transitions identical for solo, guests and restored saves.
	if body==game and entering and body.outside:
		var tilt: float = game.orbit.pitch
		if body.portal.id and is_finite(body.portal.saved_pitch) and is_equal_approx(tilt,deg_to_rad(body.portal.DOOR_PITCH)):
			tilt = body.portal.saved_pitch
		_street_lens = Vector2(game.orbit.desired_distance,tilt)
	body.portal.reset(body)
	var size := SIZE
	var entry := ENTRY
	var origin: Vector3 = game.tavern.ORIGIN if tavern else ORIGIN
	var street: Vector3 = game.town.PUB_DOOR+Vector3.FORWARD*1.55 if tavern else STREET
	if shop:
		size = game.Shops.SIZE
		origin = game.Shops.origin(shop)
		street = game.Shops.mat(shop)
		entry = game.Shops.ENTRY
		if shop in game.Shops.Row.IDS:
			size = game.Shops.Row.SIZE
			entry = game.Shops.Row.ENTRY
		elif shop==game.Shops.Stores.ID:
			size = game.Shops.Stores.SIZE
			entry = game.Shops.Stores.ENTRY
	var leaving_branch:bool = not entering and body.shop_id==shop and shop in game.Shops.Branch.IDS
	body.shop_id = shop if entering else ""
	game.dining.enter(body)
	story.shop_id = body.shop_id
	body.in_tavern = entering and tavern
	story.in_tavern = body.in_tavern
	body.in_guild = entering and not tavern and not shop
	story.in_guild = body.in_guild
	story.outside = not entering
	body.outside = not entering
	body.open_room = -1
	body.nearby = null
	body.actor.velocity = Vector3.ZERO
	body.actor.collision_layer = body.Town.STREET_PLAYER if body.outside else 0
	body.actor.collision_mask = body.Town.STREET if body.outside else body.FURNITURE_LAYER|body.PERIMETER_LAYER
	var point := origin+entry if entering else street
	if entering and saved.is_finite():
		var p := saved-origin
		var inside := absf(p.x)<size.x*.5 and absf(p.z)<size.y*.5
		if shop in game.Shops.Branch.IDS:
			inside = game.Shops.Branch.on_floor(shop,p)
		if inside and is_equal_approx(p.y,game.Shops.floor_y(shop,p.z)) and body._free(saved):
			point = saved
	body.actor.position = point
	body.actor.rotation.y = PI if entering or tavern or shop in game.Shops.NORTH_FACING else 0
	body.actor.reset_physics_interpolation()
	if body!=game:
		return
	game.shops.branches.visit(body.shop_id)
	game.housing.view.visit(body.shop_id)
	game.exit_input = Vector2.ZERO
	game.town.north.route = ""
	if not entering and not tavern and not shop:
		if not story.evening.pinned and story.order.active() and story.order.quantity(story)==0 and not game.town.north.pending_pin:
			game.town.north.pin("orchard")
		game.town.north.depart(game.town,game.forage)
	game.town.visible = not entering
	root.visible = body.in_guild
	game.tavern.root.visible = body.in_tavern
	for id in game.shops.roots:
		game.shops.roots[id].visible = id==body.shop_id
	for part in game.indoors:
		part.visible = entering and part is DirectionalLight3D
	game.light.hide()
	game.orbit.lens.environment = null if entering else game.town.sky
	game.orbit.reveal = false
	game.orbit.pan_time = game.orbit.PAN_TIME
	# South Quay and regional rooms cut walls away, so there is no need for the counter
	# framing used by older shops. Carry the player's chosen zoom in
	# both directions, including a deliberate change made indoors.
	var keep_zoom: bool = shop in game.Shops.Row.IDS or shop==game.Shops.Stores.ID or shop in game.Shops.Branch.IDS
	if not keep_zoom or game.orbit.guide_entries:
		game.orbit.yaw = 0 if entering or tavern or shop in game.Shops.NORTH_FACING else deg_to_rad(game.EXIT_YAW)
		if not entering and shop in game.Shops.Branch.IDS:
			game.orbit.yaw = deg_to_rad(game.Shops.Branch.STREET_YAW[shop])
			if leaving_branch:
				game.leave_branch(shop)
		game.orbit.pitch = deg_to_rad(PITCH if entering else game.STREET_PITCH)
		if not entering and _street_lens.is_finite():
			game.orbit.pitch = _street_lens.y
	if not keep_zoom:
		game.orbit.desired_distance = minf(VIEW,game.orbit.desired_distance) if entering else (
				_street_lens.x if _street_lens.is_finite() else game.orbit.START_DISTANCE)
	if not entering:
		_street_lens = Vector2.INF
	game.orbit.distance = game.orbit.desired_distance
	game.orbit._frame(1)
	game._refresh()
	game.hud.reveal()
