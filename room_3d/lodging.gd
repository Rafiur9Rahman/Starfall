extends RefCounted
## Shared by solo and the co-op host. The client only displays actions and sends intent.
const Money := preload("res://room_3d/money.gd")
const Inn := preload("res://room_3d/lodge_set.gd")
const Story := preload("res://room_3d/market_story.gd")
const Goods := preload("res://room_3d/goods.gd")
const Guest := preload("res://room_3d/traveller.gd")
const KEY := Story.KeyState
const LOCKS := ((1 << Story.ROOMS)-1)*Inn.FIRST_LOCK_LAYER
const LodgeCamera := preload("res://room_3d/lodge_camera.gd")
const BED_START := Vector3(0,0,.88)
const BED_FEET := Vector3(-2.10,0,.04)
const MATTRESS := .98
const SLEEP_SECONDS := 10.0
const REACH := 1.57
const BED_END := .54
const BAGGAGE_HALF := .56
const QUOTE := "quote_"
const BOOK := "book_"
const RELEASE := "release"
const BACK := Story.Flour.ROOMS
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
const SERVING_POINT := Inn.DINING+Vector3.BACK*2.38
const FLOOR_EPS := .025
const LANDING_VIEW := 3.4
const STAIR_END := Vector3(Inn.STAIR_X,0,Inn.FOOT)
const FIRST_WELCOME := "Welcome to the Sleeping Stag! Take your whistle to Orchard Stables for a free horse. You can keep your key."
const RIDER_WELCOME := "Welcome to the Sleeping Stag! Is your horse settling in? Come sit by the fire. There’s always soup on the stove."
const GREETING := "Breakfast is by the fire until 11. Hand in your key here or drop it by the exit."
const KEY_DROP := "Check out & open door"
# Both shoulders stay inside the west wall, even at the desk's far end.
const COUNTER_VIEW := Vector3(2.14,2.55,4.12)
const COUNTER_AIM := Vector3(0,.99,-.21)
# A title portrait in the real lodge. The firebox frames the left shoulder.
# All three positions are relative to the centre of the hearth.
const TITLE_MARK := Inn.HEARTH + Vector3(.32,0,1.46)
const TITLE_LENS := Inn.HEARTH + Vector3(-2.74,1.31,2.64)
const TITLE_AIM := Inn.HEARTH + Vector3(-.49,.90,.49)
const TITLE_HEADING := -87.0
const PROMPTS := {
	"bed":"Lie down", "wake":"Wake up", "chest":"Leave or collect luggage", "book":"Read the guest book",
	"desk":"Talk to the innkeeper", "key":"Take room key", "hearth":"Warm up by the fire",
	"shelf":"Browse books", "breakfast":"Dining table   ·   Sit for soup or pack a loaf", "plant":"Water the fern",
	"bell":"Ring the bell", "window":"Look outside",
}
const Kitchens := preload("res://room_3d/travel_kitchens.gd")
const PACK_BREAD := "pack_bread"
const DIALOGUES := ["chest","book","desk","shelf","breakfast","window"]
const DOOR := "door"
const LOCKED := "locked"
const SEAT := "seat"
const WINDOW := Vector3(0,0,-Inn.BAY*.5)
const BOOKCASE := Vector3(-5.46,0,-Inn.HALF_DEPTH+.47)
const BELL := Inn.DESK+Vector3.LEFT*1.10
var house := Inn.new()
var _returning_downstairs := false
var focus := ""
var _desk_review := false
var _rooms_from_delivery := false
var angles := PackedFloat32Array()
var open := {}
var ferns: Array[Node3D] = []
var game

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
	body.room_swing_left = 0.0
	body.actor.collision_mask = Guest.FURNITURE_LAYER | Guest.PERIMETER_LAYER | LOCKS
	if not safe_point(body,story,point):
		point = _spawn(story)
	body.actor.position = point
	body.actor.rotation.y = LodgeCamera.door_heading(point,house.doors[story.room_id])+PI if bedroom(point)>=0 else PI
	body.actor.reset_physics_interpolation()
	if body == game:
		frame_entry()

func frame_title() -> void:
	# This runs only at the title. Solo restore and party admission each place
	# the body from the guest's own room record before starting the clock.
	game.actor.position = TITLE_MARK
	game.actor.rotation.y = deg_to_rad(TITLE_HEADING)
	game.actor.reset_physics_interpolation()
	var lens: Camera3D = game.orbit.lens
	lens.position = TITLE_LENS
	lens.look_at(game.to_global(TITLE_AIM))
	for wall in house.walls:
		wall.visible = wall.to_local(lens.global_position).z > game.orbit.CUT_DISTANCE

func frame_entry() -> void:
	game.orbit.lodge_camera.start(game)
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
	if body.rest_left>0:
		body.rest_left = maxf(0.0,body.rest_left-delta)
		if body.rest_left==0:
			wake(body)
		return
	if body.shop_id=="museum":
		body.actor.position.y = Story.Shops.floor_y(body.shop_id,body.actor.position.z-Story.Shops.ORIGINS.museum.z)
		return
	if body.outside or body.in_guild or body.in_tavern or body.shop_id:
		return
	var p: Vector3 = body.actor.position
	if p.x>Inn.STAIR_LEFT and p.z>=Inn.TOP and p.z<=Inn.FOOT:
		p.y = _height(p.z)
	elif p.y>0:
		p.y = Inn.RISE if p.y>Inn.RISE*.5 else 0.0
	body.actor.position = p
	if body.open_room>=0 and p.distance_to(house.doors[body.open_room])>DOOR_CLOSE:
		body.open_room = -1
	body.actor.collision_mask = Guest.FURNITURE_LAYER | Guest.PERIMETER_LAYER | LOCKS
	# Collision is decided on the host, independent of the local render tick.
	body.room_swing_left = maxf(0,body.room_swing_left-delta)
	if body.open_room>=0 and body.room_swing_left<=0:
		body.actor.collision_mask &= ~(Inn.FIRST_LOCK_LAYER<<body.open_room)

func wake(body) -> void:
	body.rest_left = 0
	body.actor.position = body.rest_origin
	body.actor.reset_physics_interpolation()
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
		if story.room_key == KEY.ON_DESK and local.x>0. and local.distance_to(key_at)<KEY_REACH:
			return "key"
		var desk_distance := local.distance_to(Inn.JOURNAL_AT)
		if desk_distance<REACH and local.x>Inn.DESK_CHAIR.x+Guest.Furniture.READING_SIZE.x*.5:
			return "book"
		if absf(local.x-Inn.BED_AT.x)<REACH and local.z<BED_END:
			return "bed"
		if local.distance_to(WINDOW)<WINDOW_REACH:
			return "window"
		# Inside the aperture the door takes priority over the nearby desk seat.
		if absf(local.z)<Inn.DOOR_HALF and p.distance_to(house.doors[id])<DOOR_REACH:
			if body.open_room==id:
				return ""
			return DOOR if story.room_key==KEY.CARRIED else LOCKED
		if body.nearest_chair():
			return SEAT
		if desk_distance<REACH:
			return "book"
	var index := nearest_door(p)
	if index>=0 and index!=body.open_room:
		return DOOR if index==story.room_id and story.room_key==KEY.CARRIED else LOCKED
	if p.y>FLOOR_EPS:
		return ""
	if p.z>Inn.DESK.z and absf(p.x-Inn.BAGGAGE.x)<BAGGAGE_HALF and p.distance_to(Inn.BAGGAGE)<DESK_REACH:
		return "chest"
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
		if which==DOOR:
			return "Open "+_name(id)
		return "Take the key beside the book" if id==story.room_id and story.room_key==KEY.ON_DESK else "Locked   ·   "+_name(id)
	if which=="breakfast":
		if story.evening.ready_to_serve(story.bag):
			return "Set out supper"
		if story.apron.waiting(story)>=0:
			return "Visit the supper table"
		if story.evening.supper:
			return "Read the supper note"
		if Story.Meals.guest_morning(story,game.world_time):
			return "Have breakfast"
	return PROMPTS.get(which,"")

func needs_checkout(body,story,shortcut := false) -> bool:
	if body.outside or body.in_guild or body.in_tavern or body.shop_id:
		return false
	return (shortcut and story.room_key==KEY.ON_DESK) or (story.room_key==KEY.CARRIED and story.checkout_due)

func check_out(story) -> String:
	if story.room_key==KEY.RETURNED:
		return ""
	story.checkout_day = game.world_time.day
	story.room_key = KEY.RETURNED
	story.checkout_due = false
	if Story.Meals.guest_morning(story,game.world_time):
		return "Checked out   ·   Your roll is here until 11:00   ·   Luggage at reception"
	return "Checked out   ·   Luggage stays at reception"

func use(body,story,which: String) -> String:
	match which:
		"key":
			if story.room_key!=KEY.ON_DESK:
				return ""
			story.checkout_due = true
			story.room_key = KEY.CARRIED
			return "Room key   ·   "+_name(story.room_id)
		DOOR:
			body.open_room = story.room_id
			body.face_door(house.doors[story.room_id].z)
			body.room_swing_left = SWING_TIME
			step(body,0.0)
		LOCKED:
			if story.room_key==KEY.ON_DESK and bedroom(body.actor.position)>=0:
				return "Look for the gold key on the writing desk beside the open book."
			return "Locked   ·   "+_name(nearest_door(body.actor.position))
		"bed":
			story.checkout_due = true
			body.rest_origin = body.actor.position
			body.rest_left = SLEEP_SECONDS
			body.actor.velocity = Vector3.ZERO
			var bedroom_node := house.rooms[story.room_id]
			body.actor.position = bedroom_node.to_global(BED_FEET)
			body.actor.rotation.y = bedroom_node.rotation.y
			body.actor.reset_physics_interpolation()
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

# Only the solo story or host invokes this transaction. Never accept a
# client-supplied count, destination, room number or balance.
const STORAGE_ACTIONS := ["store","store_stack","take","take_stack"]

func transfer(body, story, action: String, id: String) -> String:
	if action not in STORAGE_ACTIONS or not Goods.ITEMS.has(id):
		return ""
	if body.outside or body.in_guild or body.in_tavern or body.shop_id or body.occupied or body.rest_left>0:
		return ""
	if target(body,story)!="chest":
		return ""
	var taking := action.begins_with("take")
	if taking and not Goods.can_add(story,id):
		return ""
	var source: Dictionary = story.chest if taking else story.bag
	var dest: Dictionary = story.bag if taking else story.chest
	var spare: int = source.get(id,0) if taking else Goods.available(story,id)
	var count := mini(spare if action.ends_with("_stack") else mini(1,spare),Goods.STACK_LIMIT-dest.get(id,0))
	if count<=0:
		return ""
	source[id] -= count
	if source[id]==0:
		source.erase(id)
	dest[id] = dest.get(id,0)+count
	return "%s   ·   %s  ×%d"%["Took" if taking else "Stored",Goods.ITEMS[id].name,count]

func _welcome(story) -> String:
	if story.arrival and not story.arrival.welcomed:
		return RIDER_WELCOME if story.horse else FIRST_WELCOME
	var jobs = story.evening
	if jobs.ready_to_serve(story.bag):
		return "Oh, I know that smell. Leave it at the end of the long table by the fire, would you? The late shift is due any minute."
	if jobs.pinned==Story.Evening.TRAY:
		return "The late shift missed supper. Nia will swap an apple for a honey biscuit. Could you bring one back to the table by the fire?"
	if jobs.pinned==Story.Evening.WATCH:
		if jobs.watch==Story.Evening.Stage.RETURN:
			return "There it is, a spot of blue beyond the rooftops. Tell Nell you’ve seen to the lamp. She’s inside the hall by Ink & Quill."
		return "Follow the teal banners round the guild to North Bridge. The watch keeps a lamp there for the walk back from Suncrest."
	if story.apron.waiting(story)>=0:
		return "There’s a thank-you note for you at the long table by the fire. Lift the corner of the cloth. See the stitches? Every one of those used to be somebody’s work apron."
	if story.apron.patches.size()==Story.Apron.IDS.size():
		return "Someone asked if they could borrow our good tablecloth for a wedding. Imagine that. Four old work aprons."
	if jobs.tray==Story.Evening.Stage.PAID:
		return "I found a plate of crumbs and a thank-you note. That’s high praise from the late shift."
	if jobs.supper:
		return "There’s a plate of biscuits by the fire. Someone remembered the late shift tonight. Help yourself."
	if not story.chest.is_empty():
		return "Your bags are still here. Look for the little leather case on this desk. You can collect them even after you check out."
	if story.arrival and not story.checkout_due:
		return "Your room is yours until you return the key. Pull up a chair by the fire for a hot meal."
	return GREETING

func vacant(story, id: int) -> bool:
	if id<0 or id>=Story.ROOMS:
		return false
	if game and game.party and game.party.active:
		for member in game.party.play.members.values():
			var other = member.story
			if other!=story and other.room_key!=KEY.RETURNED and other.room_id==id:
				return false
	return true

func _quote(story, id: int) -> Dictionary:
	var title: String = Inn.DOOR_NAMES[id]
	if not vacant(story,id):
		return {line=title+" was just taken. Can I show you another room?",options=[[BACK,"See rooms"]],cancel="Back"}
	var cost: int = Money.ROOM[id]
	var line := "%s costs %s for this stay. No nightly charge. Breakfast is served from 07:00 to 11:00."%[title,Money.amount(cost)]
	return {line=line,options=[[BOOK+str(id),"Book "+title+"   ·   −"+Money.short(cost)+"   ·   "+Money.after(story.coins,cost),story.coins>=cost],[BACK,"Other rooms"]],cancel="Back"}

# Confirmation changes the presentation only. The host keeps the original
# desk interaction open and checks the exact room again on payment.
func confirm_desk(action: String) -> bool:
	if focus!="desk":
		return false
	var story = game.story
	var offer: Dictionary
	# The flour offer can lead to a room list, then a price. Back unwinds
	# those same pages without ending the conversation or sending an order.
	if not action and _desk_review:
		action = BACK
	_desk_review = false
	if not action and _rooms_from_delivery:
		_rooms_from_delivery = false
		offer = page(story,"desk")
	elif action==RELEASE:
		_desk_review = true
		var line := "Returning the key ends room access. I’ll keep your luggage here."
		if story.last_breakfast!=game.world_time.day and game.world_time.hour()<Story.Meals.BREAKFAST_END:
			line += " Today’s breakfast is still yours until 11:00."
		offer = {line=line,options=[["return","Check out of "+Inn.DOOR_NAMES[story.room_id]],["","Keep my room"]],cancel="Back"}
	elif action==BACK:
		_rooms_from_delivery = story.flour.carrying()
		offer = page(story,"desk",true)
		if _rooms_from_delivery:
			offer.cancel = "Back"
	elif action.begins_with(QUOTE):
		var id := action.trim_prefix(QUOTE).to_int()
		if action!=QUOTE+str(id) or id<0 or id>=Story.ROOMS:
			return false
		_desk_review = true
		offer = _quote(story,id)
	else:
		return false
	game.hud.show_page("board",offer)
	game.hud.nameplate.text = "Innkeeper"
	game.hud.role.text = "The Sleeping Stag"
	return true

func page(story, which: String, rooms := false) -> Dictionary:
	var text := ""
	var options := []
	match which:
		"desk":
			if story.flour.carrying() and not rooms:
				return story.flour.reception(story.coins)
			if story.room_key==KEY.RETURNED:
				text = "Welcome back. Oak and Sun are 1 Gold. Acorn and Moon are 7 Silver. Which room would you like?"
				for offset in Story.ROOMS:
					var id: int = (story.room_id+offset)%Story.ROOMS
					if vacant(story,id):
						var label: String = Inn.DOOR_NAMES[id]+(" again" if offset==0 else "")
						options.append([QUOTE+str(id),label+"   ·   "+Money.amount(Money.ROOM[id]),story.coins>=Money.ROOM[id]])
				if options.is_empty():
					text = "All four rooms are in use. I can keep your luggage here until a bed opens up."
				elif story.coins<Money.ROOM.min():
					text = "Rooms start at 7 Silver. You can leave your luggage here for free. The guild has work in the square."
				options.append(["find_guild","Where’s the guild?"])
				return {line=text,options=options,cancel="Not tonight"}
			text = _welcome(story)
			options = [[RELEASE,"Return key   ·   "+Inn.DOOR_NAMES[story.room_id]],["","Keep my room"],["find_guild","Where’s the guild?"]]
		"book":
			text = "Room %s. Your first night is on us. Breakfast by the fire, 07:00–11:00. Return your key at reception or by the market door."%_name(story.room_id)
			if story.arrival:
				text = "Room %s. Your key is with you. Keep it to come and go, or return it at reception. Breakfast by the fire, 07:00–11:00."%_name(story.room_id)
			if story.evening.pinned:
				text = "Room %s. "%_name(story.room_id)+story.evening.instructions(story.evening.pinned,story.bag)
			options = [["candle","Blow out candle" if story.candle_lit else "Light candle"],["","Close book"]]
		"window":
			text = "Lantern Market   ·   %s   ·   %s"%[game.hud.clock_label.text,game.hud.weather_label.text]
		"shelf":
			text = "A Walk Through Town  ·  Follow the river south to Starfall Harbour. Look for shells on the bank. Head west from the lodge for Windmill Farm."
		"breakfast":
			text = Story.Meals.hours(story,game.world_time)
			options = [[Story.Apron.VIEW,"Read the apron cloth"],Kitchens.pack_option(story,PACK_BREAD)]
			if Story.Meals.guest_morning(story,game.world_time):
				var title := "Breakfast roll   ·   Included   +%d%%"%Story.Meals.FARE.bread.points
				options.push_front(["eat",title if story.satiety<Story.Meals.CAP else "Already full",story.satiety<Story.Meals.CAP])
			if story.evening.supper:
				text = "A note under the plate reads, “Saved you the one with the most honey.  — The late shift”"
			var next: int = story.apron.waiting(story)
			if next>=0:
				text = "A scrap of an old work apron is tucked into the cloth. “One square for every story that brought us home.” There’s a note for you from "+Story.Apron.WRITERS[next]+"."
			if story.evening.ready_to_serve(story.bag):
				text = "Someone’s left a plate by the fire and a few coins under a saucer. “For whoever remembers the late shift.”"
				options.push_front([Story.Evening.SERVE,"Set out a biscuit   +%s"%Money.amount(Story.Evening.PAY),story.coins<=Goods.MAX_COIN-Story.Evening.PAY])
	return {line=text,options=options}

func answer(story, which: String, choice: String) -> String:
	if which=="breakfast" and choice.begins_with(Story.Apron.SEW):
		return story.apron.stitch(story,choice)
	if which=="desk":
		if choice==Story.Flour.GIVE:
			return story.flour.deliver(story)
		if choice=="return" and story.room_key==KEY.CARRIED:
			return check_out(story)
		if choice.begins_with(BOOK) and story.room_key==KEY.RETURNED:
			var id := choice.trim_prefix(BOOK).to_int()
			if choice!=BOOK+str(id) or id<0 or id>=Story.ROOMS:
				return ""
			if not vacant(story,id):
				return "That room was just taken. Your wallet is unchanged."
			var cost: int = Money.ROOM[id]
			if story.coins<cost:
				return ""
			story.coins -= cost
			story.room_id = id
			story.room_key = KEY.CARRIED
			story.checkout_due = false
			return "%s   ·   Key collected   −%s"%[_name(id),Money.amount(cost)]
	for option in page(story,which).options:
		if option[0]!=choice or (option.size()>2 and not option[2]):
			continue
		match choice:
			Story.Evening.SERVE:
				var result: String = story.evening.finish(story,choice)
				return result+"   ·   +%s"%Money.amount(Story.Evening.PAY) if result else ""
			"candle":
				story.candle_lit = not story.candle_lit
				return "You light the candle." if story.candle_lit else "You blow out the candle."
			PACK_BREAD:
				return story.purchase(Kitchens.PACK)
			"eat":
				return Story.Meals.serve(story,Story.Meals.LODGE,"bread",game.world_time)
	return ""

func guide(story, p: Vector3) -> Array:
	var id := bedroom(p)
	var place := "The Sleeping Stag"
	if game.rest_left>0:
		return [place,"Resting   ·   %d s"%ceili(game.rest_left),p]
	if id>=0:
		place += "   ·   "+_name(id)
		if story.room_key == KEY.ON_DESK:
			return [place,"Take your room key",house.keys[id].global_position]
		return [place,"Head downstairs",house.doors[id]]
	if upstairs(p):
		if game.orbit.lodge_camera.returning and story.room_key!=KEY.RETURNED:
			return [place,"Your room   ·   "+_name(story.room_id),house.doors[story.room_id]]
		if p.x>Inn.STAIR_LEFT:
			return [place,"Downstairs to reception",STAIR_END]
		return [place,"Follow the hall to reception",Vector3(Inn.STAIR_X,Inn.RISE,Inn.TOP)]
	if p.y>0:
		if game.orbit.lodge_camera.returning:
			return [place,"Upstairs to the guest rooms",Vector3(Inn.STAIR_X,Inn.RISE,Inn.HALL_Z)]
		return [place,"Downstairs to reception",STAIR_END]
	if story.flour.carrying():
		return [place,"Deliver the flour",Inn.DESK]
	if needs_checkout(game,story):
		if Story.Meals.guest_morning(story,game.world_time):
			return [place,"Free breakfast until 11",SERVING_POINT]
		return [place,"Check out at desk or exit",Inn.DESK]
	if game.town.north.route=="guild":
		return [place,"Leave for Central Square",game.Passage.INSIDE]
	if story.evening.ready_to_serve(story.bag):
		return [place,"Set out supper by the fire",SERVING_POINT]
	if story.evening.pinned:
		return [place,"Leave through the market door",game.Passage.INSIDE]
	if story.apron.waiting(story)>=0 and not game.passage.opening:
		var note := "Table note  ·  Check-out optional" if story.room_key==KEY.CARRIED else "A note at the table"
		return [place,note,SERVING_POINT]
	if story.arrival and not game.passage.opening and Story.Meals.guest_morning(story,game.world_time):
		return [place,"Breakfast until 11:00",SERVING_POINT]
	if story.room_key==KEY.CARRIED and not game.passage.opening:
		return [place,"Room %s   ·   Check-out is optional"%Inn.DOOR_NAMES[story.room_id],Inn.DESK]
	return [place,"Walk to Lantern Market",game.Passage.INSIDE]

func show_page(which: String, ticket:Dictionary={}) -> void:
	if which=="chest":
		game.actor.velocity = Vector3.ZERO
		game.bag.open_storage()
		return
	game.fx.page(which)
	focus = which
	_desk_review = false
	_rooms_from_delivery = false
	game.restore_mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.actor.velocity = Vector3.ZERO
	game.hints.hide()
	var offer := page(game.story,which)
	if which=="breakfast" and ticket:
		# Retain the apron and supper actions. Only the two food orders
		# need one-use replies, issued by this guest's host.
		for option in offer.options:
			if option[0]==PACK_BREAD:
				option[0] = ticket.pack
			elif option[0]=="eat":
				option[0] = ticket.eat
	game.hud.show_page("board",offer)
	if which=="desk" and offer.line in [FIRST_WELCOME,RIDER_WELCOME]:
		game.story.arrival.welcomed = true
		game._save()
	game.hud.nameplate.text = {"desk":"Innkeeper","book":"Guest book",
		"window":"From your window","breakfast":"Dining table","shelf":"The bookshelf"}[which]
	if which=="breakfast" and (game.story.evening.ready_to_serve(game.story.bag) or game.story.evening.supper):
		game.hud.nameplate.text = Story.Evening.TITLES[Story.Evening.TRAY]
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
		if p.x>=Inn.DESK.x:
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
	house.hall_end.visible = (house.hall.visible or stairs) and house.hall_end.to_local(lens).z>orbit.CUT_DISTANCE
	house.stairs.visible = (not upper or landing)
	house.downstairs.visible = house.stairs.visible
	if house.stairs.visible:
		house.reveal_stairs(p,lens)
	for chair: Node3D in game.chairs:
		if chair.get_parent()==game:
			chair.visible = house.downstairs.visible
	house.keeper.pose(delta,0,speaking)
	# Arm the greeting upstairs, then deliver it once on an actual descent.
	# Passing the stair foot immediately after check-in is not a return.
	if upper:
		_returning_downstairs = true
		if game.hud.toast.text==GREETING:
			game.hud.toast.hide()
	elif p.y<=FLOOR_EPS:
		if _returning_downstairs and not game.welcomed and p.distance_to(STAIR_END)<WELCOME_REACH and game.story.room_key==KEY.CARRIED:
			game.welcomed = true
			if game.story.arrival:
				game.hud.notify("Welcome to the Stag   ·   Keep your key or return it at reception")
			else:
				game.hud.notify(GREETING if needs_checkout(game,game.story) else "Your room is booked. Keep your key until you sleep.")
		_returning_downstairs = false
	open.clear()
	for key in house.rack_keys:
		key.visible = true
	if game.party and game.party.active:
		for member in game.party.play.members.values():
			if member.story.room_key!=KEY.RETURNED:
				house.rack_keys[member.story.room_id].visible = false
			if member.body.open_room>=0:
				open[member.body.open_room] = true
	elif game.open_room>=0:
		open[game.open_room] = true
	for i in Story.ROOMS:
		var owned: bool = i==game.story.room_id
		var frame := house.gates[i]
		var side := frame.to_local(lens).z
		# Draw the *opposite* side of the corridor through an open door
		# and the landing wall when looking upstairs from the lower flight.
		frame.visible = (inside==i and side<0) or (inside!=i and house.hall.visible and side>=0)
		house.rooms[i].visible = inside==i or (owned and upper and game.open_room==i)
		house.flames[i].visible = owned and game.story.candle_lit
		house.keys[i].visible = owned and game.story.room_key==KEY.ON_DESK
		if owned and game.story.room_key!=KEY.RETURNED:
			house.rack_keys[i].visible = false
		angles[i] = move_toward(angles[i],1.0 if open.has(i) else 0.0,delta/SWING_TIME)
		house.leaves[i].rotation.y = PI*.5*smoothstep(0,1,angles[i])
