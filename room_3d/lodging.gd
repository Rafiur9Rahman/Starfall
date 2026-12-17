extends RefCounted
## Shared by solo and the co-op host. The client only displays actions and sends intent.
const Inn := preload("res://room_3d/lodge_set.gd")
const Story := preload("res://room_3d/market_story.gd")
const Goods := preload("res://room_3d/goods.gd")
const Guest := preload("res://room_3d/traveller.gd")
const KEY := Story.KeyState
const LOCKS := ((1 << Story.ROOMS)-1)*Inn.FIRST_LOCK_LAYER
const BED_VIEW := 8.3
const BED_PITCH := 27.0
const BED_START := Vector3(0,0,.88)
const BED_FEET := Vector3(-2.10,0,.04)
const MATTRESS := .98
const SLEEP_SECONDS := 10.0
const REACH := 1.57
const BED_CHEST_DIVIDE := .52
const HEARTH_REACH := 1.87
const SHELF_REACH := 1.89
const KEY_REACH := 1.83
const DESK_REACH := 2.14
const DOOR_REACH := 1.72
const DOOR_CLOSE := 2.08
const SWING_TIME := .32
const WINDOW_REACH := 1.24
const BELL_REACH := .4
const WELCOME_REACH := 1.85
const DINING_REACH := Vector2(1.18,2.84)
const FLOOR_EPS := .025
const LANDING_VIEW := 3.4
const STAIR_END := Vector3(Inn.STAIR_X,0,Inn.FOOT)
const GREETING := "Thanks for staying with us! Could I have your key back when you’re ready?"
const COUNTER_VIEW := Vector3(2.85,2.58,4.05)
const COUNTER_AIM := Vector3(0,.91,-.15)
const PROMPTS := {
	"bed":"Lie down", "wake":"Wake up", "chest":"Open your chest", "book":"Read the guest book",
	"desk":"Talk to the innkeeper", "key":"Take room key", "hearth":"Warm up by the fire",
	"shelf":"Browse books", "breakfast":"Have breakfast", "plant":"Water the fern",
	"bell":"Ring the bell", "window":"Look outside",
}
const DIALOGUES := ["chest","book","desk","shelf","breakfast","window"]
const DOOR := "door"
const LOCKED := "locked"
const SEAT := "seat"
const WINDOW := Vector3(0,0,-Inn.BAY*.5)
const BOOKCASE := Vector3(-5.46,0,-Inn.HALF_DEPTH+.47)
const BELL := Inn.DESK+Vector3.LEFT*1.10
var house := Inn.new()
var focus := ""
var angles := PackedFloat32Array()
var open := {}
var ferns: Array[Node3D] = []
var game
var page_index := 0

func build(host) -> void:
	game = host
	house.build(host,true)
	angles.resize(Story.ROOMS)
	for node in house.downstairs.get_children():
		if node is Node3D and node.name.begins_with("Fern"):
			ferns.append(node)

func upstairs(p: Vector3) -> bool:
	return p.y >= Inn.RISE-FLOOR_EPS

func bedroom(p: Vector3) -> int:
	if not upstairs(p) or p.x >= Inn.STAIR_LEFT:
		return -1
	if p.z >= -Inn.HALF_DEPTH and p.z <= Inn.TOP:
		return -1
	return (0 if p.x < Inn.FIRST_X+Inn.BAY*.5 else 1)+(0 if p.z < -Inn.HALF_DEPTH else 2)

func _name(i: int) -> String:
	return "%02d · %s"%[i+1,Inn.DOOR_NAMES[i]]

func _spawn(story) -> Vector3:
	if story.room_key == KEY.RETURNED:
		return Guest.SPAWN
	return house.rooms[story.room_id].to_global(BED_START)

func place(body, story, point: Vector3 = Vector3.INF) -> void:
	body.open_room = -1
	body.actor.collision_mask = Guest.FURNITURE_LAYER | Guest.PERIMETER_LAYER | LOCKS
	if not safe_point(body,story,point):
		point = _spawn(story)
	body.actor.position = point
	body.actor.rotation.y = house.rooms[story.room_id].rotation.y if bedroom(point)>=0 else PI
	body.actor.reset_physics_interpolation()
	if body == game:
		frame_entry()

func frame_entry() -> void:
	var id := bedroom(game.actor.position)
	if id >= 0:
		game.orbit.yaw = house.rooms[id].rotation.y
		game.orbit.pitch = deg_to_rad(BED_PITCH)
		game.orbit.distance = BED_VIEW
		game.orbit.desired_distance = BED_VIEW
	elif upstairs(game.actor.position):
		game.orbit.yaw = -PI*.5
	else:
		game.orbit.yaw = deg_to_rad(game.orbit.START_YAW)
		game.orbit.distance = game.orbit.START_DISTANCE
		game.orbit.desired_distance = game.orbit.START_DISTANCE
	game.orbit._frame(1.0)

func safe_point(body, story, p: Vector3) -> bool:
	if not p.is_finite() or absf(p.x) >= Inn.HALF_WIDTH or p.y<0 or p.y>Inn.RISE+FLOOR_EPS:
		return false
	var id := bedroom(p)
	if id>=0:
		if id != story.room_id or story.room_key == KEY.RETURNED:
			return false
		var local := house.rooms[id].to_local(p)
		if absf(local.x)>Inn.BEDROOM_WIDTH*.5 or absf(local.z)>Inn.BAY*.5:
			return false
	elif upstairs(p):
		if p.z < -Inn.HALF_DEPTH or p.z>Inn.TOP+FLOOR_EPS:
			return false
	elif absf(p.z)>=Inn.HALF_DEPTH:
		return false
	elif p.y>0 and (p.x<Inn.STAIR_LEFT or absf(p.y-_height(p.z))>FLOOR_EPS):
		return false
	return body._free(p)

func checkpoint(body) -> Vector3:
	if body.rest_left>0:
		return body.rest_origin
	if body.occupied and not body.approach.is_empty():
		return body.approach[-1] if body.sitting else body.standing_point
	return body.actor.position

func _height(z: float) -> float:
	return remap(z,Inn.TOP,Inn.FOOT,Inn.RISE,0.0)

func step(body, delta: float) -> void:
	if body.outside or body.in_guild or body.in_tavern or body.shop_id:
		return
	var p: Vector3 = body.actor.position
	if body.rest_left>0:
		body.rest_left = maxf(0.0,body.rest_left-delta)
		if body.rest_left==0:
			wake(body)
		return
	if p.x>Inn.STAIR_LEFT and p.z>=Inn.TOP and p.z<=Inn.FOOT:
		p.y = _height(p.z)
	elif p.y>0:
		p.y = Inn.RISE if p.y>Inn.RISE*.5 else 0.0
	body.actor.position = p
	if body.open_room>=0 and p.distance_to(house.doors[body.open_room])>DOOR_CLOSE:
		body.open_room = -1
	body.actor.collision_mask = Guest.FURNITURE_LAYER | Guest.PERIMETER_LAYER | LOCKS
	if body.open_room>=0:
		body.actor.collision_mask &= ~(Inn.FIRST_LOCK_LAYER<<body.open_room)

func wake(body) -> void:
	body.rest_left = 0
	body.actor.position = body.rest_origin
	body.actor.velocity = Vector3.ZERO
	pose(body)

func pose(body) -> void:
	body.model.rotation.x = -PI*.5 if body.rest_left>0 else 0.0
	body.model.position.y = MATTRESS if body.rest_left>0 else 0.0

func nearest_door(p: Vector3) -> int:
	var distance := DOOR_REACH
	var index := -1
	for i in house.doors.size():
		var d := p.distance_to(house.doors[i])
		if d < distance:
			index = i
			distance = d
	return index

func target(body,story) -> String:
	if body.outside:
		return ""
	if body.rest_left>0:
		return "wake"
	var p: Vector3 = body.actor.position
	var id := bedroom(p)
	if id>=0:
		if id!=story.room_id:
			return LOCKED
		var local := house.rooms[id].to_local(p)
		var key_at := house.rooms[id].to_local(house.keys[id].global_position)
		key_at.y = 0
		if story.room_key == KEY.ON_DESK and local.distance_to(key_at)<KEY_REACH:
			return "key"
		var desk_distance := local.distance_to(Inn.JOURNAL_AT)
		if desk_distance<REACH and local.x>Inn.DESK_CHAIR.x+Guest.Furniture.READING_SIZE.x*.5:
			return "book"
		if local.distance_to(Inn.CHEST_AT)<REACH and local.z>=BED_CHEST_DIVIDE:
			return "chest"
		if absf(local.x-Inn.BED_AT.x)<REACH and local.z<BED_CHEST_DIVIDE:
			return "bed"
		if local.distance_to(WINDOW)<WINDOW_REACH:
			return "window"
		if body.nearest_chair():
			return SEAT
		if desk_distance<REACH:
			return "book"
	var index := nearest_door(p)
	if index>=0 and index!=body.open_room:
		return DOOR if index==story.room_id and story.room_key==KEY.CARRIED else LOCKED
	if p.y>FLOOR_EPS:
		return ""
	if p.z>Inn.DESK.z and p.distance_to(Inn.DESK)<DESK_REACH:
		return "bell" if absf(p.x-BELL.x)<BELL_REACH else "desk"
	if p.distance_to(Inn.HEARTH)<HEARTH_REACH:
		return "hearth"
	if p.distance_to(BOOKCASE)<SHELF_REACH:
		return "shelf"
	if body.nearest_chair():
		return SEAT
	if absf(p.x-Inn.DINING.x)<DINING_REACH.x and absf(p.z-Inn.DINING.z)<DINING_REACH.y:
		return "breakfast"
	for pot in ferns:
		if p.distance_to(pot.global_position)<REACH:
			return "plant"
	return ""

func prompt(body,story) -> String:
	var which := target(body,story)
	if which in [DOOR,LOCKED]:
		var id := nearest_door(body.actor.position)
		return ("Open " if which==DOOR else "Try ")+_name(id)
	return PROMPTS.get(which,"")

func use(body,story,which: String) -> String:
	match which:
		"key":
			story.room_key = KEY.CARRIED
			return "Room key   ·   "+_name(story.room_id)
		DOOR:
			body.open_room = story.room_id
			step(body,0.0)
		LOCKED:
			if story.room_key==KEY.ON_DESK and bedroom(body.actor.position)>=0:
				return "Your brass key is beside the open book."
			return "Locked   ·   "+_name(nearest_door(body.actor.position))
		"bed":
			body.rest_origin = body.actor.position
			body.rest_left = SLEEP_SECONDS
			body.actor.velocity = Vector3.ZERO
			var bedroom_node := house.rooms[story.room_id]
			body.actor.position = bedroom_node.to_global(BED_FEET)
			body.actor.rotation.y = bedroom_node.rotation.y
			pose(body)
			return "Resting   ·   Wake whenever you like"
		"wake":
			wake(body)
			return "Back on your feet"
		"hearth":
			body.actor.rotation.y = PI
			return "You warm your hands by the fire. The mantel clock reads "+game.hud.clock_label.text+"."
		"plant":
			return "You water the fern. A bead of water rolls down a new leaf."
		"bell":
			return "Ding!   ·   “I’m right here. Come to the middle of the counter.”"
	return ""

func page(story, which: String, index: int) -> Dictionary:
	var text := ""
	var options := []
	match which:
		"desk":
			if story.room_key==KEY.RETURNED:
				text = "Welcome back! Your room is ready if you’d like to stay."
				options = [["stay","Take the key"],["","Maybe later"]]
			else:
				text = GREETING
				options = [["return","Here’s my key"],["","I forgot something"]]
			options.append(["find_guild","Where’s the guild?"])
		"chest":
			var item: String = Goods.ITEMS.keys()[index]
			var held := Goods.available(story,item)
			var count: int = story.chest.get(item,0)
			text = "%s    ·    In bag  %d    ·    In chest  %d"%[Goods.ITEMS[item].name,held,count]
			options = [["put","Store one",held>0 and count<Goods.STACK_LIMIT],
				["take","Take one",count>0 and story.bag.get(item,0)<Goods.STACK_LIMIT],["next","Next item"]]
		"book":
			text = "Room %s. Please leave your key at reception. The breakfast table is by the fire. Ask Mara at the bakery about work."%_name(story.room_id)
			options = [["candle","Blow out candle" if story.candle_lit else "Light candle"],["","Close book"]]
		"window":
			text = "Lantern Market   ·   %s   ·   %s"%[game.hud.clock_label.text,game.hud.weather_label.text]
		"shelf":
			text = "A Walk Through Town  ·  Follow the river south to Starfall Harbour. Look for shells on the bank. Head west from the lodge for Windmill Farm."
		"breakfast":
			text = "A warm roll and a cup of tea are included with your stay."
			options = [["eat","Have breakfast"],["","Later"]]
	return {line=text,options=options}

func answer(story, which: String, choice: String, index: int) -> String:
	for option in page(story,which,index).options:
		if option[0]!=choice or (option.size()>2 and not option[2]):
			continue
		match choice:
			"stay":
				story.room_key = KEY.CARRIED
				return "Here’s your key   ·   "+_name(story.room_id)
			"return":
				story.room_key = KEY.RETURNED
				return "Thank you! Your chest is safe. Ask here for another stay."
			"put","take":
				var item: String = Goods.ITEMS.keys()[index]
				var source: Dictionary = story.bag if choice=="put" else story.chest
				var dest: Dictionary = story.chest if choice=="put" else story.bag
				source[item] -= 1
				if source[item]==0:
					source.erase(item)
				dest[item] = dest.get(item,0)+1
				return ("Stored   ·   " if choice=="put" else "Collected   ·   ")+Goods.ITEMS[item].name
			"candle":
				story.candle_lit = not story.candle_lit
				return "You light the candle." if story.candle_lit else "You blow out the candle."
			"eat":
				return "You finish a hot breakfast by the fire."
	return ""

func guide(story, p: Vector3) -> Array:
	var id := bedroom(p)
	var place := "The Sleeping Stag"
	if game.rest_left>0:
		return [place,"Resting   ·   %d s"%ceili(game.rest_left),p]
	if id>=0:
		place += "   ·   "+_name(id)
		if story.room_key == KEY.ON_DESK:
			return [place,"Take the key from the writing desk",house.keys[id].global_position]
		return [place,"Head downstairs",house.doors[id]]
	if upstairs(p):
		return [place,"Reception past room 02   ·   "+_name(story.room_id),Vector3(Inn.STAIR_X,Inn.RISE,Inn.TOP)]
	if p.y>0:
		return [place,"Reception downstairs    ·    Rooms upstairs",STAIR_END]
	if game.town.north.route=="guild":
		return [place,"Leave for Central Square",game.Passage.INSIDE]
	if story.room_key==KEY.CARRIED and not game.passage.opening:
		return [place,"Return your key at reception",Inn.DESK]
	return [place,"Walk to Lantern Market",game.Passage.INSIDE]

func show_page(which: String, index := 0) -> void:
	game.fx.page(which)
	focus = which
	page_index = index
	game.restore_mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.actor.velocity = Vector3.ZERO
	game.hints.hide()
	game.hud.show_page("board",page(game.story,which,index))
	game.hud.nameplate.text = {"desk":"Innkeeper","chest":"Your chest","book":"Guest book",
		"window":"From your window","breakfast":"Breakfast","shelf":"The bookshelf"}[which]
	game.hud.role.text = "The Sleeping Stag"
	if which=="desk":
		var toward: Vector3 = Inn.KEEPER-game.actor.position
		game.actor.rotation.y = atan2(toward.x,toward.z)

func visible_to_guest(body) -> bool:
	return same_space(body,game)

func same_space(body,viewer) -> bool:
	if body.shop_id or viewer.shop_id:
		return body.shop_id==viewer.shop_id
	if body.in_tavern or viewer.in_tavern:
		return body.in_tavern==viewer.in_tavern
	if body.in_guild or viewer.in_guild:
		return body.in_guild==viewer.in_guild
	if body.outside or viewer.outside:
		return body.outside==viewer.outside
	var other := bedroom(body.actor.position)
	var local := bedroom(viewer.actor.position)
	if local>=0 or other>=0:
		return local==other
	return not ((upstairs(viewer.actor.position) and body.actor.position.y==0) or
		(upstairs(body.actor.position) and viewer.actor.position.y==0))

func update_view(delta: float) -> void:
	if game.outside:
		return
	var orbit = game.orbit
	var p: Vector3 = game.actor.position
	var speaking: bool = focus=="desk" and game.hud.panel.visible
	if speaking:
		var offset := COUNTER_VIEW
		if p.x>Inn.DESK.x:
			offset.x = -offset.x
		orbit.lens.position = Inn.DESK+offset
		orbit.lens.look_at(Inn.DESK+COUNTER_AIM)
		for wall in house.walls:
			wall.visible = wall.to_local(orbit.lens.position).z>orbit.CUT_DISTANCE
		orbit._clear_view()
	var upper := upstairs(p)
	var inside := bedroom(p)
	var lens: Vector3 = orbit.lens.position
	var stairs := p.y>0 and not upper
	var landing := upper and inside<0 and p.x>Inn.STAIR_LEFT-LANDING_VIEW
	house.hall.visible = (upper and inside<0) or game.open_room>=0 or (
		stairs and lens.z>Inn.TOP and lens.x>Inn.STAIR_LEFT)
	house.stairs.visible = (not upper or landing)
	house.downstairs.visible = house.stairs.visible
	if house.stairs.visible:
		house.reveal_stairs(p,lens)
	for chair: Node3D in game.chairs:
		if chair.get_parent()==game:
			chair.visible = house.downstairs.visible
	house.keeper.pose(delta,0,speaking)
	if not game.welcomed and p.distance_to(STAIR_END)<WELCOME_REACH and game.story.room_key==KEY.CARRIED:
		game.welcomed = true
		game.hud.notify(GREETING)
	open.clear()
	for key in house.rack_keys:
		key.visible = true
	if game.party and game.party.active:
		for member in game.party.play.members.values():
			house.rack_keys[member.story.room_id].visible = member.story.room_key==KEY.RETURNED
			if member.body.open_room>=0:
				open[member.body.open_room] = true
	elif game.open_room>=0:
		open[game.open_room] = true
	for i in Story.ROOMS:
		var owned: bool = i==game.story.room_id
		var frame := house.gates[i]
		var side := frame.to_local(lens).z
		frame.visible = upper and ((inside==i and side<0) or (inside<0 and side>=0))
		house.rooms[i].visible = inside==i or (owned and upper and game.open_room==i)
		house.flames[i].visible = owned and game.story.candle_lit
		house.keys[i].visible = owned and game.story.room_key==KEY.ON_DESK
		if owned:
			house.rack_keys[i].visible = game.story.room_key==KEY.RETURNED
		angles[i] = move_toward(angles[i],1.0 if open.has(i) else 0.0,delta/SWING_TIME)
		house.leaves[i].rotation.y = -PI*.5*smoothstep(0,1,angles[i])
