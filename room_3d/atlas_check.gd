extends "res://room_3d/town_check.gd"

# The wide-map labels and roadside stones use the same survey. Allow
# for a walker staying on the inside of a bend in the gridded route.
func _check_milestones(routes) -> void:
	const Road := Town.Layout.Suncrest
	const TOLERANCE := 2.
	var distance: float = room.town.layout.suncrest.journey.length
	var stops := [Road.MOUTH,Road.GATE,Road.FORK,Road.MERGE,Road.COURT]
	var marks: Array = [0.]+room.town.valley.roadside.MARKS+[distance]
	for i in stops.size():
		var back := i==stops.size()-1
		var goal := Road.MOUTH if back else Road.COURT
		var expected: float = distance if back else distance-marks[i]
		var pinned: bool = routes.set_pin(stops[i],goal,"Walk")
		verify(pinned and absf(routes.meters-expected)<TOLERANCE,
				"distance from %s to %s reads %d m"%[stops[i],goal,ceili(routes.meters)])
	routes.clear()

func _quay_captions(atlas) -> void:
	# Reserve even the door pins that happen to be hidden at this scale.
	# The two South Quay labels sat under the fourth star and the title.
	for title in ["Clover Row  ·  Homes",atlas.Shops.Stores.PIN,"Poppy Cottage"]:
		var index: int = atlas.titles.find(title)
		if index<0:
			verify(false,"missing address "+title)
			continue
		atlas._step(index)
		var sheet = atlas.sheet
		var pins := PackedVector2Array()
		for key in atlas.titles:
			pins.append(atlas.at(atlas.places[key]))
		var cursor: Vector2 = atlas.at(atlas.cursor)
		var loc: Vector2 = atlas.at(atlas.location(room))
		var sign: Rect2 = sheet._destination_box(title,cursor)
		var boxes: Dictionary = sheet._district_boxes(pins,loc,cursor,sign)
		var clear := boxes.has_all(["South Quay","Larkspur Gardens"])
		for box: Rect2 in boxes.values():
			clear = clear and not box.grow(2).intersects(sign)
			for pin in pins:
				clear = clear and not box.grow(10).has_point(pin)
		verify(clear,"captions clear the doors and selected sign at "+title)
		if boxes.has("South Quay"):
			pins.append(boxes["South Quay"].get_center())
			verify(not sheet._district_boxes(pins,loc,cursor,sign).has("South Quay"),"a visiting friend has priority over the quay caption")
	for id in atlas.Shops.Row.IDS:
		var point: Vector2 = atlas.places[atlas.Shops.NAMES[id]]
		var hit: int = atlas._pin(point)
		verify(hit>=0 and atlas.places[atlas.titles[hit]]==point,"pick the door of "+atlas.Shops.NAMES[id])
	atlas._recenter()

func _bookshop_lane(atlas) -> void:
	# Selling shells is a way to pay rent. Check both directions when
	# Toma is working at his street desk. The static sweeps skip people.
	var routes = atlas.routes
	var mat: Vector2 = atlas.places["Ink & Quill"]
	var harbour: Vector2 = atlas.places["Starfall Harbour"]
	var shells: Vector2 = room.forage.picking_point("shell",harbour,routes)
	var pitch: Vector2 = routes.flat(Town.TOMA)
	var clearance: float = room.FOOT_RADIUS+Town.Pedestrian.RADIUS
	for point in [shells,harbour,atlas.places["Clover Row  ·  Homes"],atlas.places[atlas.Shops.Stores.PIN]]:
		for outward in [true,false]:
			var path: PackedVector2Array = routes.route(mat,point) if outward else routes.route(point,mat)
			var nearest := INF
			for i in range(1,path.size()):
				var on_path := Geometry2D.get_closest_point_to_segment(pitch,path[i-1],path[i])
				nearest = minf(nearest,pitch.distance_to(on_path))
			verify(path.size()>1 and nearest>clearance,"Ink & Quill %s %s passes %.2f m from Toma"%[
				"to" if outward else "from",point,nearest])

func _world_pages(capture:bool) -> void:
	var atlas = room.atlas
	var close_order:Array = atlas.titles.duplicate()
	await press(KEY_Y)
	await press(KEY_MINUS)
	await press(KEY_MINUS)
	verify(atlas.zoom==atlas.KINGDOM and atlas.first==0 and atlas.titles.slice(0,atlas.rows)==atlas.Sheet.CITIES.keys(),
			"one page of eight towns when zoomed out")
	var too_wide := []
	for title: String in atlas.titles+["Home  ·  Primrose"]:
		var words: String = atlas.Sheet.list_name(title)
		var fs: int = atlas.Sheet.type_size(words)
		if atlas.Sheet.SERIF.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>atlas.Sheet.LIST_TEXT:
			too_wide.append(words)
	verify(too_wide.is_empty(),"destination text clears the direct distance column "+str(too_wide))
	var pins_clear := true
	for name in atlas.Sheet.CITIES:
		var box := Rect2(atlas.Sheet.CITIES[name][1]-atlas.Sheet.CITY_SIZE*.5,atlas.Sheet.CITY_SIZE)
		pins_clear = pins_clear and atlas.sheet.place_at(box.get_center())==atlas.titles.find(name)
		for pin in atlas.Sheet.Sites.TITLES+atlas.Sheet.Stops.STOPS:
			var p:Vector2 = atlas.places[pin]
			if box.grow(10.).has_point(atlas.at(p)) or atlas._pin(p)!=atlas.titles.find(pin):
				pins_clear = false
	verify(pins_clear,"every danger and bench marker stays clear of town captions and selects its own pin")
	if capture:
		await shot("kingdom")
	await pad_button(JOY_BUTTON_DPAD_RIGHT,true)
	await pad_button(JOY_BUTTON_DPAD_RIGHT,false)
	verify(atlas.first==atlas.rows and atlas.titles.slice(atlas.first,atlas.first+atlas.rows)==atlas.Sheet.Sites.TITLES,
			"D-pad right opens the eight danger trails")
	if capture:
		await shot("wilds")
	await press(KEY_RIGHT)
	verify(atlas.first==2*atlas.rows and atlas.titles.slice(atlas.first,atlas.first+atlas.rows)==atlas.Sheet.Stops.STOPS,
			"a second page turn reaches all eight benches")
	var last:Vector2 = atlas.LIST.end-Vector2(4,8)
	var row:int = atlas._row_at(last)
	verify(row==atlas.first+atlas.rows-1 and atlas.titles[row]==atlas.Sheet.Stops.STOPS[-1],"bottom rest row matches the hit area")
	if capture:
		await shot("stops")
	await press(KEY_LEFT)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	var picked:String = atlas.Sheet.Sites.TITLES[1]
	verify(atlas.routes.label==picked and atlas.visible,"pin Ember Camp from the danger page")
	await press(KEY_EQUAL)
	verify(atlas.titles==close_order and atlas.titles[atlas.selected]==picked and atlas.routes.label==picked,
			"zoom in keeps the pin and restores the local order")
	await press(KEY_MINUS)
	verify(atlas.first==atlas.rows and atlas.titles[atlas.selected]==picked,"return to the active trail page")
	await press(KEY_X)
	await press(KEY_Y)
	verify(atlas.first==0 and atlas.selected<0 and not atlas.routes.goal.is_finite(),"find me returns to towns after clearing")
	await press(KEY_EQUAL)
	await press(KEY_EQUAL)
	await press(KEY_RIGHT)
	await press(KEY_RIGHT)
	verify(atlas.first==2*atlas.rows and atlas.selected==atlas.first,"page through local places in whole screens")

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(10)
	var atlas = room.atlas
	var routes = atlas.routes
	var capture := "--capture" in OS.get_cmdline_user_args()
	verify(not atlas.visible and routes.grid!=null and routes.road_grid!=null and routes.path.is_empty(),"town and road grids are ready before the first waypoint")
	verify(not atlas.is_processing() and atlas.sheet.modulate.a==0.,"closed map is transparent and idle")
	# Changing pins and opening the chart again should reuse the artwork.
	var ink_draws := [0]
	atlas.sheet.ink.draw.connect(func(): ink_draws[0]+=1)
	var time := Time.get_ticks_usec()
	await press(KEY_M)
	verify(atlas.visible and atlas.cursor==atlas.places["Sleeping Stag"],"map in lodge locates its own door")
	verify(atlas.is_processing() and atlas.sheet.modulate.a==1.,"open map is opaque and interactive")
	print("MEASURE open and draw over 4 ticks (ms) ",(Time.get_ticks_usec()-time)*.001)
	if capture:
		await shot("atlas")
	_quay_captions(atlas)
	_bookshop_lane(atlas)
	await press(KEY_ESCAPE)
	room._travel(true,false)
	await frames(8)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room.body_shape
	query.collision_mask = Town.STREET
	var ignored: Array[RID] = [room.actor.get_rid()]
	for n in room.town.find_children("*","CollisionObject3D",true,false):
		if not n is StaticBody3D:
			ignored.append(n.get_rid())
	query.exclude = ignored
	var count := 0
	var start: Vector2 = atlas.location(room)
	time = Time.get_ticks_usec()
	for label in atlas.titles:
		var path: PackedVector2Array = routes.route(start,atlas.places[label])
		var issue := "no path" if path.is_empty() else ""
		if not path.is_empty() and path[-1].distance_to(atlas.places[label])>1.65:
			issue = "displaced to "+str(path[-1])
		for j in range(1,path.size()):
			if sweep(query,path[j-1],path[j])<1:
				issue = "blocked between %s and %s"%[path[j-1],path[j]]
				break
			count += 1
		verify(issue=="","way to "+label+" "+issue)
	print("MEASURE %d real capsule sweeps across %d routes in %.1f ms"%[count,atlas.titles.size(),(Time.get_ticks_usec()-time)*.001])
	var pairs := 0
	time = Time.get_ticks_usec()
	for i in atlas.titles.size():
		for j in range(i+1,atlas.titles.size()):
			var path: PackedVector2Array = routes.route(atlas.places[atlas.titles[i]],atlas.places[atlas.titles[j]])
			if path.is_empty():
				verify(false,"no connection from %s to %s"%[atlas.titles[i],atlas.titles[j]])
			for k in range(1,path.size()):
				if sweep(query,path[k-1],path[k])<1:
					verify(false,"pair %s to %s at %s"%[atlas.titles[i],atlas.titles[j],path[k]])
					break
			pairs += 1
	verify(pairs==atlas.titles.size()*(atlas.titles.size()-1)/2,"swept %d different pairs in %.1f ms"%[pairs,(Time.get_ticks_usec()-time)*.001])
	_check_milestones(routes)
	var river: Vector2 = routes.nearest(Vector2(0,32))
	verify(river.y<=21 or river.y>=43,"water redirects to a walkable bank")
	await pad_button(JOY_BUTTON_BACK,true)
	await pad_button(JOY_BUTTON_BACK,false)
	var before: Vector3 = room.actor.position
	var desired: float = room.orbit.desired_distance
	await pad_button(JOY_BUTTON_RIGHT_SHOULDER,true)
	await pad_button(JOY_BUTTON_RIGHT_SHOULDER,false)
	verify(atlas.visible and atlas.zoom==1 and desired==room.orbit.desired_distance,"View opens and RB zooms only the chart")
	key_event(KEY_D,true)
	await frames(15)
	key_event(KEY_D,false)
	verify(atlas.cursor.distance_to(start)>5 and room.actor.position==before,"cursor moves without walking")
	await press(KEY_Y)
	verify(atlas.cursor==start,"find me")
	await pad_button(JOY_BUTTON_DPAD_DOWN,true)
	await pad_button(JOY_BUTTON_DPAD_DOWN,false)
	for i in atlas.titles.find("Starfall Harbour"):
		await press(KEY_DOWN)
	verify(atlas.titles[atlas.selected]=="Starfall Harbour","scroll places with pad and arrows")
	await pad_button(JOY_BUTTON_A,true)
	await pad_button(JOY_BUTTON_A,false)
	verify(atlas.visible and routes.label=="Starfall Harbour","pin stays open for comparison")
	var previous_zoom: int = atlas.zoom
	await press(KEY_UP)
	await press(KEY_ENTER)
	verify(atlas.visible and atlas.zoom==previous_zoom and routes.label!="Starfall Harbour","change the pin without leaving or losing zoom")
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	await press(KEY_M)
	verify(not atlas.visible and routes.label=="Starfall Harbour" and room.hud.minimap.objective=="pin" and routes._markers.visible,"pin on map, HUD and pavement")
	var crossed := 0
	for p in routes.path:
		if p.y==32 and absf(p.x-22.5)<4:
			crossed += 1
	verify(crossed==1,"harbour over east bridge")
	room.orbit.yaw = PI
	room.orbit._frame(1.0)
	await frames(35)
	if capture:
		await shot("wayfinding")
	await press(KEY_M)
	if capture:
		await shot("harbour")
	await press(KEY_Y)
	await press(KEY_EQUAL)
	await press(KEY_EQUAL)
	if capture:
		await shot("lanes")
	await pad_button(JOY_BUTTON_B,true)
	await pad_button(JOY_BUTTON_B,false)
	verify(not atlas.visible and routes.goal.is_finite(),"B resumes with route intact")
	var end: Vector2 = routes.goal
	var detour := Vector2(-40,17)
	var next: Vector2 = routes.follow(detour)
	verify(next.is_finite() and routes.path[0].distance_to(detour)<1.0,"rejoin along a new course")
	routes.follow(end)
	verify(routes.take_arrival()=="Starfall Harbour" and routes.path.is_empty() and not routes._markers.visible,"arrival clears pin and gives back the story")
	atlas.mark(Vector2(-55,4),"Other side")
	await press(KEY_M)
	await press(KEY_X)
	verify(atlas.visible and not routes.goal.is_finite(),"clear without closing")
	await _world_pages(capture)
	await press(KEY_M)
	verify(not atlas.visible and not room.hud.minimap._trail.visible,"clear removes minimap trail")
	verify(ink_draws[0]==0,"reopening and zooming retain the static map artwork")
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("ATLAS failures: ",errors)
	get_tree().quit(int(errors>0))
