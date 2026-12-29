extends RefCounted
## All machines bind the same addresses and seat numbers, even when the
## host is a thousand metres away. Preparing a room is purely visual.
const Sites := preload("res://room_3d/branch_sites.gd")
const Book := preload("res://room_3d/life_book.gd")
const Plan := preload("res://room_3d/shop_catalog.gd")
const Orders := preload("res://room_3d/regional_orders.gd")
const Food := preload("res://room_3d/travel_kitchens.gd")
const Arch := preload("res://room_3d/architecture.gd")
const Inn := preload("res://room_3d/lodge_set.gd")
const Decor := preload("res://room_3d/branch_decor.gd")
const CHOOSE_FOOD := "chart/food"
const CHOOSE_ROAD := "chart/road"
const TALK := 2.32
const CHART_REACH := 3.48
const PASSAGE := 2.1
const PIN_TIP := "Mark "
const ROUTES := {
	"chart_hall":["Starfall","Look for Della’s yellow awning across the square, west of the lighthouse. For Starfall take the west road past Pier Orchard."],
	"grain_lodge":["Starfall","Bess sets aside the crisp edges for the schoolchildren. Try an oatcake at the red bakery east of the oven. Take the stone road south for Starfall."],
	"bell_nursery":["Starfall","We raise a sapling for every bell in that tree. Fern serves mushroom broth just beyond its roots. Bellwood Way runs east to Starfall."],
	"copper_guild":[Sites.K.Road.PIN,"Bronn keeps the coals hot by the forge. For late shifts we leave pasties under the lamp. Take the paved road east for Suncrest."],
	"watch_lodge":["Crownmere","Keir checks the three flags at dawn. Follow the red roof west, then round to the sheltered door. The High Pass runs east to Crownmere."],
	"reading_hall":["Tideglass","Alda grows her mint on the roof of the pie room, under the western arches. Follow the Old Road south to the lighthouse at Tideglass."],
	"sail_hall":["Tideglass","Rilla keeps a place under sailcloth by the stage, west of here. Head east to the Island Steps and follow the paved way up to Tideglass."]
}
# Meshes only. No seats, orders or light sources shared across rooms.
var fittings := Decor.Fittings.new()
var game
var rooms := {}
var seats := {}
var _solids:Dictionary[Vector3,BoxShape3D] = {}
var art := {}
# A gallop takes just over two seconds from the edge of this disc to
# the door. Build one furnishing per frame, nearest entrance first.
const WARM := 32.
const STRIDE := 4.
const FINAL_APPROACH := WARM*.5
const DISTANT_INTERVAL := 1./30.
var _later := 0.
var _anchor := Vector2.INF
var _near:Array[String] = []
var _jobs := {}
var _views := {}
var _loading := {}
const Windows := preload("res://room_3d/shop_windows.gd")
const VIEW_WARM := 21.
const VIEW_DROP := VIEW_WARM+STRIDE*2.

func build(shops,root:Node3D,id:String) -> void:
	game = shops.game
	rooms[id] = root
	seats[id] = shops.chairs[id]
	var inn:Inn = shops.inn
	var front := game.kit.group(root,"Street gate",Plan.EXIT) as Node3D
	front.rotation.y = PI
	game.town.entries.room_door(id,inn,front,null)
	# The permanent ground plan is also used for off-camera movement,
	# queued table service, restoration and the host's clearance checks.
	var half := Plan.SIZE*.5
	var rim := _body(root,game.PERIMETER_LAYER)
	for side:float in [-1.,1.]:
		var rail := Sites.rails(id,side)
		for i in rail.size()-1:
			var length := rail[i].distance_to(rail[i+1])
			var frame := Sites.panel(rail[i],rail[i+1])
			_wall(rim,frame,length)
			if rail[i].x==rail[i+1].x:
				_bases(rim,id,int(side),frame)
		var span := half.x-Inn.DOOR_HALF
		var at := Vector3(side*(Inn.DOOR_HALF+span*.5),0,half.y)
		_wall(rim,Transform3D(Basis(Vector3.UP,PI),at),span)
	var rear := Transform3D(Basis.IDENTITY,-Plan.EXIT)
	_wall(rim,rear,Plan.SIZE.x)
	_bases(rim,id,0,rear)
	_fixture(root,id,"Fire",Sites.fire(id),Sites.FIRE_SIZE)
	if id in Sites.KITCHENS:
		_fixture(root,id,"Bar",Sites.bar(id),Sites.BAR)
		_fixture(root,id,"Pantry",Sites.pantry(id),Sites.SHELF)
	else:
		_fixture(root,id,"Registrar",Sites.desk(id),Sites.DESK_SIZE)
		_fixture(root,id,"Board",Sites.board(id),Sites.NOTICE_SIZE)
		_fixture(root,id,"Clerk",Sites.desk(id)+Sites.beside(id,"Registrar",Vector3.FORWARD*Sites.CLERK_DISTANCE),Vector3(.86,1.8,.86))
	var index := 0
	for spec in Sites.tables(id):
		var centre:Vector3 = spec[0]
		var table := _fixture(root,id,"Table"+str(index),centre,Vector3(Sites.TABLE_WIDTH,Sites.TOP,spec[1]))
		for z:float in spec[2]:
			for side in [-1,1]:
				var place := table.transform*Vector3(side*Sites.SEAT_X,0,z)
				var chair := game.kit.group(root,"Chair",place) as Node3D
				chair.rotation.y = table.rotation.y-side*PI*.5
				_solid(_body(chair,game.FURNITURE_LAYER),Inn.Furniture.READING_SIZE)
				chair.set_meta(&"lodge_chair",true)
				chair.set_meta(&"public_seat",true)
				if id in Sites.KITCHENS:
					chair.set_meta(&"meal_table",id)
					chair.set_meta(&"aisle",Sites.serve_path(id,table.transform,side,z))
				else:
					chair.set_meta(&"road_page",Book.SHELVES[id][index])
				seats[id].append(chair)
				game.chairs.append(chair)
		index += 1

# All wall sections of a room are stationary and on one layer. Use
# one physics body, with an owner for each box. A seat or table needs
# its own parent so the orbit ray can fade that piece alone. The shapes
# are immutable across every copy, including the 112 chairs.
func _body(parent:Node3D,layer:int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	parent.add_child(body)
	return body

func _bases(body:StaticBody3D,id:String,side:int,frame:Transform3D) -> void:
	for cabinet:Vector3 in Sites.displays(id,side):
		var at := Vector3(cabinet.x,0,cabinet.z*.5)
		_solid(body,Vector3(cabinet.y,Sites.BASE,cabinet.z),frame.translated_local(at))

func _wall(body:StaticBody3D,frame:Transform3D,width:float) -> void:
	var depth := Inn.WALL_DEPTH+Sites.SKIRT-Inn.WALL_INSET
	frame.origin += frame.basis.z*(Sites.SKIRT-depth*.5)
	_solid(body,Vector3(width,Inn.RISE,depth),frame)

func _solid(body:StaticBody3D,size:Vector3,frame:=Transform3D.IDENTITY) -> void:
	if not _solids.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		_solids[size] = shape
	var owner := body.create_shape_owner(body)
	frame.origin.y += size.y*.5
	body.shape_owner_set_transform(owner,frame)
	body.shape_owner_add_shape(owner,_solids[size])

func _fixture(root:Node3D,id:String,label:String,at:Vector3,size:Vector3) -> Node3D:
	var piece:Node3D = game.kit.group(root,label,at)
	piece.rotation.y = Sites.angle(id,label)
	_solid(_body(piece,game.FURNITURE_LAYER),size)
	return piece

func prepare_near(feet:Vector2,delta:float) -> void:
	if feet.distance_squared_to(_anchor)>STRIDE*STRIDE:
		_anchor = feet
		_near.clear()
		for id:String in rooms:
			var distance := feet.distance_squared_to(Sites.step(id))
			if distance<VIEW_WARM*VIEW_WARM:
				_request_view(id)
			elif distance>VIEW_DROP*VIEW_DROP:
				_views.erase(id)
			if art.has(id) and not _jobs.has(id):
				continue
			if distance<WARM*WARM:
				_near.append(id)
		_near.sort_custom(_closer)
	_poll_views()
	if _near.is_empty():
		return
	# The street and the dining room share the same frame. Leave the
	# budget to the outdoor builder while a player is still on the
	# road. Close to a door, prepare each frame, nearest room first.
	if game.portal.opening and game.portal.id!=_near.front() and game.portal.id in _near:
		_near.erase(game.portal.id)
		_near.push_front(game.portal.id)
	var id := _near.front() as String
	_later -= delta
	if not game.portal.opening and feet.distance_squared_to(Sites.step(id))>FINAL_APPROACH*FINAL_APPROACH:
		if game.town.stream.built_detail or _later>0.:
			return
	_later = DISTANT_INTERVAL
	_prepare(id)
	if _jobs.has(id):
		_next(id)
	if not _jobs.has(id):
		_near.pop_front()

# Decode the two small day/night sheets in the background. Windows
# load by path on entry, so they reuse the texture from the resource
# cache. Cached references expire after leaving this pair of doors.
func _request_view(id:String) -> void:
	if _views.has(id) or _loading.has(id):
		return
	var path := Windows.sheet(id)
	if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path)==OK:
		_loading[id] = path

func _poll_views() -> void:
	if not _loading.is_empty():
		for id:String in _loading.keys():
			if ResourceLoader.load_threaded_get_status(_loading[id])!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_collect_view(id)

# Leaving for the title can interrupt both requests. Balance each
# threaded request even if the next game will visit the same room.
func close_views() -> void:
	for path:String in _loading.values():
		ResourceLoader.load_threaded_get(path)
	_loading.clear()
	_views.clear()

func _collect_view(id:String,entering:=false) -> void:
	var view := ResourceLoader.load_threaded_get(_loading[id])
	if entering or _anchor.distance_squared_to(Sites.step(id))<=VIEW_DROP*VIEW_DROP:
		_views[id] = view
	_loading.erase(id)

func _closer(a:String,b:String) -> bool:
	return _anchor.distance_squared_to(Sites.step(a))<_anchor.distance_squared_to(Sites.step(b))

func _prepare(id:String) -> void:
	if not art.has(id):
		art[id] = Decor.new()
		_jobs[id] = art[id].prepare(game,rooms[id],id,seats[id])

func _next(id:String) -> void:
	var step:Callable = _jobs[id].pop_front()
	step.call()
	if _jobs[id].is_empty():
		_jobs.erase(id)

func visit(id:String) -> void:
	if id not in rooms:
		return
	# On a direct restore or a join, there may never have been a
	# street approach. Decode this window while we make the room.
	# Discard the old neighbourhood before collecting late requests.
	if _anchor.distance_squared_to(Sites.step(id))>VIEW_DROP*VIEW_DROP:
		_anchor = Vector2.INF
		_near.clear()
		for other:String in _views.keys():
			if other!=id:
				_views.erase(other)
	_request_view(id)
	_prepare(id)
	while _jobs.has(id):
		_next(id)
	if _loading.has(id):
		_collect_view(id,true)
	art[id].refresh_news()
	game.dining.visit(id)

func update_view(id:String,delta:float) -> void:
	_poll_views()
	if art.has(id):
		art[id].advance(delta)

func office(id:String) -> String:
	var city := Sites.town(id)
	return "suncrest_guild" if city==Orders.SUN else Orders.code(city)

# The compass and the use action should agree on which counter is nearer.
func point(body,who:String="") -> Vector3:
	var id:String = body.shop_id
	var origin := Sites.origin(id)
	if who==Sites.CHART:
		return origin+Sites.chart(id)
	if id in Sites.KITCHENS:
		return origin+Sites.bar(id)
	var p:Vector3 = body.actor.position-origin
	var board := Sites.board(id)
	var desk := Sites.desk(id)
	return origin+(board if p.distance_squared_to(board)<p.distance_squared_to(desk) else desk)

func target(body) -> String:
	var id:String = body.shop_id
	var p:Vector3 = body.actor.position-Sites.origin(id)
	if p.distance_to(Plan.EXIT)<PASSAGE:
		return "street"
	if id in Sites.KITCHENS:
		if p.distance_to(Sites.bar(id))<=Sites.SERVICE_REACH:
			return Food.COUNTER+Sites.town(id)
	else:
		if p.distance_to(Sites.desk(id))<TALK or p.distance_to(Sites.board(id))<TALK:
			return office(id)
		var along := (p-Sites.chart(id)).rotated(Vector3.UP,-Sites.angle(id,"Table0"))
		if absf(along.x)<Sites.TABLE_WIDTH*.5 and absf(along.z)<CHART_REACH:
			return Sites.CHART
	return "seat" if body.nearest_chair() else ""

func prompt(body,key:String) -> String:
	if key==Sites.CHART:
		return "Study the local chart   ·   Food & safe roads"
	if not key or key=="seat":
		return ""
	var id:String = body.shop_id
	if id in Sites.KITCHENS:
		return game.town.kitchens.prompt(key)
	if point(body,key)==Sites.origin(id)+Sites.board(id):
		return "Notice board   ·   Local work & services"
	return "Talk to "+Sites.CLERKS[id]+"   ·   Guild desk"

func guide(body) -> Array:
	var id:String = body.shop_id
	var name:String = Plan.NAMES[id]
	var service := point(body)
	if id in Sites.HALLS:
		return [name,"Guild desk or notice board",service]
	if Food.packed(game.world_time):
		return [name,"Night parcels at the counter",service]
	return [name,"Sit to order or use the counter",service]

func chart() -> void:
	var id:String = game.shop_id
	var hud = game.hud
	var food:String = Plan.NAMES[Sites.KITCHENS[Sites.HALLS.find(id)]]
	hud.show_page("board",{line=ROUTES[id][1],options=[[CHOOSE_FOOD,PIN_TIP+food],[CHOOSE_ROAD,PIN_TIP+ROUTES[id][0]]],cancel="Keep my trail"})
	hud.nameplate.text = Sites.CLERKS[id]
	hud.role.text = "Local chart"

func choose(action:String) -> void:
	var id:String = game.shop_id
	if id not in Sites.HALLS or action not in [CHOOSE_FOOD,CHOOSE_ROAD]:
		return
	var title:String = ROUTES[id][0]
	var goal:Vector2
	if action==CHOOSE_FOOD:
		# The atlas might not have been opened since the player arrived.
		# Mark the actual dining door, not the separate takeaway stand.
		var kitchen:String = Sites.KITCHENS[Sites.HALLS.find(id)]
		title = game.atlas.TABLE_PIN+Plan.NAMES[kitchen]
		goal = Sites.step(kitchen)
	else:
		if title=="Starfall":
			title = "Sleeping Stag"
		if not game.atlas.places.has(title):
			return
		goal = game.atlas.places[title]
	if game.atlas.mark(goal,title):
		game.hud.notify("Trail marked   ·   "+title)
