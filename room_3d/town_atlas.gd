extends Node
## The paper chart and pin are per-player, even when the world is shared.
## Inputs stay on the game viewport so the host keeps serving the town.
const Layout := preload("res://room_3d/town_layout.gd")
const Shops := preload("res://room_3d/shop_catalog.gd")
const Routes := preload("res://room_3d/town_routes.gd")
const Sheet := preload("res://room_3d/atlas_sheet.gd")
const DESK := Vector2(1280,720)
const WINDOW := Rect2(42,94,824,536)
const LIST := Rect2(898,148,336,392)
const LOCAL_ROWS := 7
const KINGDOM_ROWS := 8
const ZOOM := [1.78,3.72,7.7,13.5]
const KINGDOM := -2
const WORLD_SCALE := .204
const K := Layout.Region
const REGION := -1
const REGION_SCALE := .415
const PAN_LEAD := 28.0
const ROAD := Layout.Suncrest
const MID := Vector2((Layout.WEST+Layout.EAST)*.5,(Layout.NORTH+Layout.SOUTH)*.5)
const LOW := K.EXTENT.position+Vector2.ONE*K.STEP
const HIGH := K.EXTENT.end-Vector2.ONE*K.STEP
const VALLEY_CENTRE := Vector2(0,(ROAD.LIMIT+Layout.SOUTH)*.5)
const SNAP := 14.0
const CURSOR_RATE := 345.0
const DEAD_ZONE := .24
const RESET_RATE := .16
const LANDING := 1.62
const REACH := 1.4
const Kitchens := preload("res://room_3d/travel_kitchens.gd")
const FOOD := Rect2(879,27,222,48)
const FOOD_PIN := "Food  ·  "
const TABLE_PIN := "Dine  ·  "
const HALL_PIN := "Desk  ·  "
const FRUIT_PIN := "Free  ·  "
const FOOD_ZOOM := 2
const CLOSE := Rect2(1120,27,116,48)
const CLEAR := Rect2(899,566,339,63)
const PLUS := Rect2(808,523,46,46)
const MINUS := Rect2(808,573,46,46)
const HOME := Rect2(50,573,140,46)

var room
var routes := Routes.new()
var sheet := Sheet.new()
var descent := preload("res://room_3d/deep_chart.gd").new()
var visible := false
var places := {}
var titles: Array
var _local_titles: Array
var rows := LOCAL_ROWS
var cursor := MID
var centre := MID
var zoom := 0
var selected := -1
var first := 0
var hover := -1
var _had_hud := true
var _had_hints := true
var _old_mouse := Input.MOUSE_MODE_CAPTURED
var _refresh := 0.0
var _need_release := true
var _stick_pad := 0
var warning := ""
var food_note := ""
var _offer_fruit := false
var _carrying := false
var _parcel_pin := ""

func build(owner_room) -> void:
	room = owner_room
	var paper := CanvasLayer.new()
	paper.layer = 9
	add_child(paper)
	_set_open(false)
	_catalogue()
	paper.add_child(sheet)
	sheet.build(self)
	paper.add_child(descent)
	descent.build(room,true)
	get_viewport().size_changed.connect(_resize)
	_resize()

func _catalogue() -> void:
	var town = room.town
	places = {
		"Sleeping Stag":Routes.flat(town.OUTSIDE),
		"Honey Loaf":_shop("loaf"),
		"Market notices":Routes.flat(town.BOARD)+Vector2.DOWN*REACH,
		"Ink & Quill":_shop("quill"),
		"Guild Hall":Routes.flat(town.North.GUILD)+Vector2.DOWN*REACH,
		"Clover Row  ·  Homes":_shop("clover"),
		Shops.Stores.PIN:_shop(Shops.Stores.ID),
		Shops.NAMES.hospital:_shop("hospital"),
		"The Starling":Routes.flat(town.PUB_DOOR)+Vector2.UP*LANDING,
		"Stall Seven":Routes.flat(town.STALL)+Vector2.UP*LANDING,
		"Fountain Square":Routes.flat(town.SQUARE)+Vector2.DOWN*4.7
	}
	for district in Layout.DESTINATIONS:
		places[district] = _shop("museum") if district=="Observatory" else Layout.DESTINATIONS[district]
		if district=="Windmill Farm":
			places["Orchard Stables"] = town.stable.PIN
			places["Orchard Lane"] = Vector2(-104.0,-5.0)
		if district=="Artisan Row":
			for shop in Shops.ROW:
				places[Shops.NAMES[shop]] = _shop(shop)
		if district=="Starfall Harbour":
			places[Shops.NAMES.tea] = _shop("tea")
	for garden in town.garden.Ties.SITES:
		places[garden] = town.garden.pin(garden)
	places["West Bridge"] = Vector2(Layout.BRIDGE_X[0],town.Ferry.LAST_PASS.y)
	places["North Gate"] = Layout.NORTH_GATE+Vector2.DOWN*3
	places.merge(ROAD.PINS)
	places[town.Posts.PIN] = town.Posts.STEP
	const Sites := preload("res://room_3d/wild_sites.gd")
	for site in Sites.COUNT:
		places[Sites.TITLES[site]] = Sites.ENTRY[site]
		if room.depths.book.shafts[site].floor:
			places[room.Cavern.TITLES[site]] = room.Cavern.mouth(site)
	places["Larkspur Gardens"] = Layout.GARDENS
	places["South Quay"] = Layout.SOUTH_GATE
	for id in Shops.Row.IDS:
		places[Shops.NAMES[id]] = _shop(id)
	places.merge(K.PLACES)
	const Stops := preload("res://room_3d/wayside.gd")
	for i in Stops.STOPS.size():
		places[Stops.STOPS[i]] = Stops.waypoint(i)
	for city in K.PLACES:
		places[town.Posts.Orders.pin(city)] = town.Posts.Orders.stand(city)+town.Posts.Orders.STEP
	for city in Kitchens.RECIPES:
		places[FOOD_PIN+city] = Kitchens.pin(city)
		_local_doors(city)
	if routes.label.begins_with(FRUIT_PIN) and routes.goal.is_finite():
		places[routes.label] = routes.goal
	titles = places.keys()

# R3 / F still selects takeaway. Within a settlement the following
# two rows lead to the actual handles, independently of business hours.
# Keep an explicit pin in the list even after leaving the settlement.
func _local_doors(city:String) -> void:
	var i := Shops.Branch.TOWNS.find(city)
	if i<0:
		return
	var food:String = Shops.Branch.KITCHENS[i]
	var hall:String = Shops.Branch.HALLS[i]
	var dinner := TABLE_PIN+str(Shops.NAMES[food])
	var office := HALL_PIN+city
	var local:bool = room.shop_id in [food,hall]
	if room.outside:
		local = Routes.flat(room.actor.position).distance_squared_to(Shops.Branch.centre(food))<=K.CITY_REACH*K.CITY_REACH
	if local or routes.label==dinner:
		places[dinner] = Shops.Branch.step(food)
	if local or routes.label==office:
		places[office] = Shops.Branch.step(hall)

func _shop(id: String) -> Vector2:
	return Routes.flat(Shops.mat(id))

func _resize() -> void:
	var view := get_viewport().get_visible_rect().size
	sheet.scale = Vector2.ONE*minf(view.x/DESK.x,view.y/DESK.y)
	sheet.position = (view-DESK*sheet.scale)*.5
	descent.scale = sheet.scale
	descent.position = sheet.position

func location(body) -> Vector2:
	if body.outside:
		return Routes.flat(body.actor.position)
	if body.shop_id:
		return _shop(body.shop_id)
	if body.in_tavern:
		return places["The Starling"]
	if body.in_guild:
		return places["Guild Hall"]
	return places["Sleeping Stag"]

func _set_open(open:bool) -> void:
	# Hiding a CanvasLayer discards the map's thousands of static drawing
	# commands. Keep their vector detail at every zoom. A transparent root
	# culls the sheet at render time while its controls ignore mouse hits.
	# The persistent save warning has its own canvas. The sheet owns the
	# rest of the screen until the local player returns to the street.
	if open!=visible:
		if open:
			_had_hud = room.hud.visible
			_had_hints = room.hints.visible
		room.hud.visible = _had_hud and not open
		room.hints.visible = _had_hints and not open
	visible = open
	if not open:
		descent.forget()
	sheet.modulate.a = 1. if open and not descent.visible else 0.
	set_process(open)

func _open() -> void:
	if room.depths.local()>=0:
		_old_mouse = Input.mouse_mode
		room.interact_queued = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		descent.show()
		_set_open(true)
		return
	_catalogue()
	# Door names always appear on the chart. Put the local key holder's
	# actual doorstep on the first page, even if they live at the far end.
	for id in Shops.Row.IDS:
		if room.housing.view.lots.get(id,{}).get("role",0)==room.housing.Book.OWNER:
			var home: String = "Home  ·  "+id.capitalize()
			places[home] = _shop(id)
			titles.insert(0,home)
			break
	if room.ride.index>=0 and not room.ride.mounted:
		var horse: String = room.ride.mount_name()
		var label := horse+"  ·  Horse"
		places[label] = Routes.flat(room.ride.tied)
		titles.insert(0,label)
	_local_titles = titles
	rows = LOCAL_ROWS
	room.interact_queued = false
	_old_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	zoom = 0
	hover = -1
	first = 0
	warning = ""
	_need_release = true
	_refresh = RESET_RATE
	routes.build(room.town)
	_set_open(true)
	if routes.goal.is_finite():
		cursor = routes.goal
		selected = titles.find(routes.label)
		_pan()
		_scroll()
	else:
		_recenter()

func close() -> void:
	_set_open(false)
	Input.mouse_mode = _old_mouse
	room.interact_queued = false
	room.hud.guide(room)

# Suggest the return walk once on pickup or resume. A chosen destination
# takes priority. Clearing or replacing a pin stays local to this player.
func parcel_route(title:String) -> void:
	if title==_parcel_pin:
		return
	var previous := _parcel_pin
	_parcel_pin = title
	# Advance our own trail. A manually chosen waypoint keeps priority.
	if routes.goal.is_finite() and (not previous or routes.label!=previous):
		return
	if title:
		_suggest_parcel.call_deferred(title,previous)
	elif previous and routes.label==previous:
		routes.clear()

func _suggest_parcel(title:String,previous:String) -> void:
	if _parcel_pin==title and (not routes.goal.is_finite() or routes.label==previous):
		mark(places[title],title)

func delivery_route(carrying: bool) -> void:
	if carrying==_carrying:
		return
	_carrying = carrying
	if carrying:
		# Solo and party restore the actor just after applying the story.
		_suggest_return.call_deferred()

func _suggest_return() -> void:
	if _carrying and room.outside and not routes.goal.is_finite():
		mark(places["Sleeping Stag"],"Sleeping Stag")

func mark(point: Vector2, title: String) -> bool:
	routes.build(room.town)
	var precise := (title.begins_with(FOOD_PIN) or title.begins_with(FRUIT_PIN)
		or title.begins_with(TABLE_PIN) or title.begins_with(HALL_PIN))
	if not routes.set_pin(location(room),point,title,precise):
		warning = "That spot is out of reach."
		sheet.refresh()
		return false
	warning = ""
	if visible:
		sheet.refresh()
	else:
		room.hud.guide(room)
	return true

func _choose() -> void:
	food_note = ""
	var title := titles[selected] as String if selected>=0 else "My waypoint"
	mark(places[title] if selected>=0 else cursor,title)

func _clear() -> void:
	food_note = ""
	routes.clear()
	warning = ""
	sheet.refresh()

func _recenter() -> void:
	cursor = location(room)
	selected = -1
	first = 0
	hover = -1
	_pan()

func _pin(pos: Vector2) -> int:
	if zoom==KINGDOM:
		return sheet.city_at(pos)
	var best: float = SNAP/scale_m()
	var index := -1
	for i in titles.size():
		var distance := pos.distance_to(places[titles[i]])
		if distance<best:
			best = distance
			index = i
	return index

func row_height() -> float:
	return LIST.size.y/rows

func shown() -> int:
	return mini(rows,titles.size()-first)

func _row_at(p:Vector2) -> int:
	var index := first+floori((p.y-LIST.position.y)/row_height())
	return index if index<titles.size() else -1

func _scroll() -> void:
	if selected>=0:
		if zoom==KINGDOM:
			first = selected-selected%rows
		else:
			first = clampi(first,selected-rows+1,selected)
	sheet.refresh()

func _page_start(index:int) -> int:
	var last := titles.size()-1
	var limit := last-last%rows if zoom==KINGDOM else titles.size()-rows
	return clampi(index,0,limit)

func _page(direction:int) -> void:
	var target := first+direction*rows
	first = _page_start(target)
	_step(clampi(target,0,titles.size()-1))

func scale_m() -> float:
	if zoom==KINGDOM:
		return WORLD_SCALE
	return REGION_SCALE if zoom==REGION else ZOOM[zoom]

func on_route_map() -> bool:
	return zoom==REGION and centre==VALLEY_CENTRE

func _pan() -> void:
	food_note = ""
	# One notch out shows the road key, two show the full kingdom.
	# Far from the valley, the middle scale follows the local road.
	centre = cursor
	if zoom==KINGDOM:
		centre = K.EXTENT.get_center()
	elif zoom==REGION:
		if absf(cursor.x)<=Layout.EAST+PAN_LEAD and cursor.y>=ROAD.LIMIT-PAN_LEAD and cursor.y<=Layout.SOUTH+PAN_LEAD:
			centre = VALLEY_CENTRE
	elif zoom==0:
		var shift := maxf(absf(cursor.x)-Layout.EAST,absf(cursor.y-MID.y)-K.CAPITAL.size.y*.5)
		centre = MID.lerp(cursor,smoothstep(-PAN_LEAD,PAN_LEAD,shift))
	warning = ""
	sheet.refresh()

func kitchen_title(city:String) -> String:
	return "Sleeping Stag" if city==Kitchens.OAK else FOOD_PIN+city

# Prefer the nearest reachable counter by road distance. The straight
# distance to every other town is a lower bound, so most requests ask
# the route planner just once. Previewing never calls set_pin or clear.
func _nearest_meal(here:Vector2) -> String:
	var best := INF
	var name := ""
	var cities := Kitchens.RECIPES.keys()+[Kitchens.OAK]
	cities.sort_custom(func(a,b):
		return here.distance_squared_to(places[kitchen_title(a)])<here.distance_squared_to(places[kitchen_title(b)]))
	for city:String in cities:
		var end:Vector2 = places[kitchen_title(city)]
		if here.distance_to(end)>best:
			break
		var lane := routes.route(here,end)
		if lane.is_empty():
			continue
		var distance := 0.
		for i in range(1,lane.size()):
			distance += lane[i-1].distance_to(lane[i])
		if distance<best:
			best = distance
			name = city
	return name

func _food() -> void:
	var here := location(room)
	var free:bool = _offer_fruit if food_note else room.story.coins<Kitchens.PRICE
	var fruit:Dictionary = room.forage.food_near(room,here,routes) if free else {}
	var city := "" if fruit else _nearest_meal(here)
	if not fruit and not city:
		fruit = room.forage.food_near(room,here,routes)
	if not fruit and not city:
		warning = "No route from here"
		sheet.refresh()
		return
	_zoom(FOOD_ZOOM-zoom)
	if fruit:
		var label:String = FRUIT_PIN+room.story.Goods.ITEMS[fruit.item].name
		places[label] = fruit.point
		if not titles.has(label):
			titles.append(label)
		_step(titles.find(label))
		food_note = "Pick %s  ·  +%d%%"%[room.story.Goods.ITEMS[fruit.item].name,room.story.Meals.RESTORE[fruit.item]]
	else:
		_step(titles.find(kitchen_title(city)))
		var dish := Kitchens.fare(city,Kitchens.packed(room.world_time))
		food_note = "%s · %s +%d%%"%["Stag soup" if city==Kitchens.OAK else dish.title,Kitchens.Money.short(dish.price),dish.points]
	_offer_fruit = fruit.is_empty()
	sheet.refresh()

func _step(index: int) -> void:
	selected = wrapi(index,0,titles.size())
	cursor = places[titles[selected]]
	hover = -1
	_pan()
	_scroll()

func _zoom(by: int) -> void:
	var was_world := zoom==KINGDOM
	zoom = clampi(zoom+by,KINGDOM,ZOOM.size()-1)
	if was_world!=(zoom==KINGDOM):
		# Eight cities, eight danger trails, eight rests. Keep the active
		# destination, including a tied horse, as the list changes order.
		var picked:String = titles[selected] if selected>=0 else ""
		rows = KINGDOM_ROWS if zoom==KINGDOM else LOCAL_ROWS
		titles = _local_titles
		if zoom==KINGDOM:
			titles = Sheet.CITIES.keys()+Sheet.Sites.TITLES+Sheet.Stops.STOPS
			for label in _local_titles:
				if label not in titles:
					titles.append(label)
		selected = titles.find(picked)
		hover = -1
		first = 0
		_scroll()
	_pan()

func at(p: Vector2) -> Vector2:
	return (p-centre)*scale_m()+WINDOW.size*.5

func _mouse(event: InputEventMouse) -> void:
	var p := (event.position-sheet.position)/sheet.scale
	var row := sheet.place_at(p-WINDOW.position)
	if LIST.has_point(p):
		row = _row_at(p)
	if event is InputEventMouseMotion:
		if row!=hover:
			hover = row
			sheet.refresh()
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_RIGHT: close()
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP:
				var by := 1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1
				if LIST.has_point(p):
					first = _page_start(first-by*(rows if zoom==KINGDOM else 1))
					hover = _row_at(p)
					sheet.refresh()
				else:
					if WINDOW.has_point(p):
						cursor = ((p-WINDOW.get_center())/scale_m()+centre).clamp(LOW,HIGH)
						selected = _pin(cursor)
					_zoom(by)
			MOUSE_BUTTON_LEFT:
				if CLOSE.has_point(p):
					close()
				elif FOOD.has_point(p):
					_food()
				elif CLEAR.has_point(p):
					if food_note:
						_choose()
					else:
						_clear()
				elif PLUS.has_point(p):
					_zoom(1)
				elif MINUS.has_point(p):
					_zoom(-1)
				elif HOME.has_point(p):
					_recenter()
				elif row>=0:
					_step(row)
					_choose()
				elif WINDOW.has_point(p):
					cursor = ((p-WINDOW.get_center())/scale_m()+centre).clamp(LOW,HIGH)
					selected = _pin(cursor)
					_choose()

func handle(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed:
		_stick_pad = event.device
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y] and absf(event.axis_value)>DEAD_ZONE:
		_stick_pad = event.device
	var key := int(event.keycode) if event is InputEventKey and event.pressed else -1
	var button := int(event.button_index) if event is InputEventJoypadButton and event.pressed else -1
	var toggle := key==KEY_M or button==JOY_BUTTON_BACK
	if not visible:
		if not toggle or room.passage.crossing or room.rest_left>0 or room.hud.panel.visible:
			return false
		_open()
		return true
	if toggle or key==KEY_ESCAPE or button==JOY_BUTTON_B:
		close()
	elif key==KEY_F11:
		room.orbit.fullscreen()
	elif descent.visible:
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and descent.CLOSE.has_point((event.position-descent.position)/descent.scale):
			close()
	elif key==KEY_F or button==JOY_BUTTON_RIGHT_STICK:
		_food()
	elif key==KEY_X or button==JOY_BUTTON_X:
		_clear()
	elif key==KEY_Y or button==JOY_BUTTON_Y:
		_recenter()
	elif key==KEY_DOWN or button==JOY_BUTTON_DPAD_DOWN:
		_step(selected+1 if selected>=0 else first)
	elif key==KEY_UP or button==JOY_BUTTON_DPAD_UP:
		_step(selected-1 if selected>=0 else first+shown()-1)
	elif key==KEY_LEFT or button==JOY_BUTTON_DPAD_LEFT:
		_page(-1)
	elif key==KEY_RIGHT or button==JOY_BUTTON_DPAD_RIGHT:
		_page(1)
	elif key in [KEY_EQUAL,KEY_PLUS] or button==JOY_BUTTON_RIGHT_SHOULDER:
		_zoom(1)
	elif key==KEY_MINUS or button==JOY_BUTTON_LEFT_SHOULDER:
		_zoom(-1)
	elif key in [KEY_ENTER,KEY_E,KEY_SPACE] or button==JOY_BUTTON_A:
		_choose()
	elif event is InputEventMouse:
		_mouse(event)
	return true

func _process(delta: float) -> void:
	if descent.visible:
		if room.depths.local()<0:
			close()
		else:
			descent.queue_redraw()
		return
	var move := Vector2(Input.get_joy_axis(_stick_pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(_stick_pad,JOY_AXIS_LEFT_Y)).limit_length()
	var power := smoothstep(DEAD_ZONE,1,move.length())
	move = move.normalized()*power
	var keys := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	move = (move+keys).limit_length()
	if _need_release and move.length_squared()<.01:
		_need_release = false
	if not _need_release and move.length_squared()>.00001:
		cursor = (cursor+move*delta*CURSOR_RATE/scale_m()).clamp(LOW,HIGH)
		selected = _pin(cursor)
		hover = -1
		_pan()
		_scroll()
	_refresh -= delta
	if _refresh<=0:
		_refresh = RESET_RATE
		sheet.refresh()
