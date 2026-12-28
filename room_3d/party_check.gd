extends Node
## Run via party_check.mjs. Separate Godot processes on loopback only.
## Test fixtures move players beside interaction points on the host. All
## actions and both guest door crossings use the actual game input path.
const Scene := preload("res://room_3d/room.tscn")
const Evening := preload("res://room_3d/first_evening.gd")
const Looks := preload("res://room_3d/character_look.gd")
const HOST := "127.0.0.1"
const WAIT := 12.0
const TEST_SEED := 763291
const After := preload("res://room_3d/after_hours.gd")
const SUPPER_HOUR := 21.2
const BridgePlan := preload("res://room_3d/town_layout.gd")
const FREE_TEA_SEAT := 6
# Loading two more full regions can take longer than one game hour.
# Start after lunch so that Toma is still on the street before supper at 18.
const MARKET_HOUR := 14.75
const RAIN_HOUR := 20.35
const RESUME_HOUR := 20.35
# A group barrier can include three sequential cold starts of the full region.
const GROUP_WAIT := 210.0
const BY_BENCH := Vector3(-1.36,0,.86)
const COUNTER := preload("res://room_3d/lodge_set.gd").DESK+Vector3.BACK*1.42
const RUG := Vector3(-1.26,0,2.83)
const KEY_POINT := Vector3(2.30,0,-.72)
const BAGGAGE_POINT := preload("res://room_3d/lodge_set.gd").BAGGAGE_STAND
const StartStory := preload("res://room_3d/market_story.gd")
const START := StartStory.START_COIN
const AFTER_COPY := START-StartStory.COPY_FEE
const AFTER_STAY := START-StartStory.Money.ROOM[1]
const AFTER_TIP := AFTER_STAY+StartStory.READING_FEE
const AFTER_ROLL := AFTER_TIP-StartStory.ROLL_PRICE
const AFTER_DELIVERY := AFTER_ROLL+StartStory.LUNCH_TIP
const AFTER_EXCHANGE := AFTER_DELIVERY+1
const AFTER_PIN: int = AFTER_EXCHANGE-StartStory.Goods.ITEMS.pin.buy
const BED_POINT := Vector3(-.7,0,-.6)
const North := preload("res://room_3d/northern_road.gd")
const AT_GUILD := North.GUILD+Vector3.BACK
const AT_BARRIER := North.BRIDGE+Vector3.BACK
const BY_MARA := Vector3(9.6,0,-3.08)
const BY_TOMA := Vector3(25.6,0,-3.08)
const BY_MILL := Vector3(-114,0,-30)
const MILL_SIGNAL_STEP := .35
const BY_DOOR := Vector3(0,0,-4.55)
const BY_CHAIR := Vector3(1.80,0,.86)
const TRADE_OFFSET := Vector3(1.25,0,0)
const APPLE := {"item":"apple","qty":1,"coins":0}
const APPLE_PLUS_COIN := {"item":"apple","qty":1,"coins":1}
const ONE_COIN := {"item":"","qty":0,"coins":1}
const TWO_COIN := {"item":"","qty":0,"coins":2}
const NEAR := .08
# With a full frame of remote input in flight, a full stride can miss the
# jamb. Use the analogue part of the stick to line up with the narrow door.
const LINE_UP := .24
const SAVE := "user://starfall_market.json"
const FIRST_PARTY := ["host","guest","late","fourth"]
const PROFILES := {
	"host":[0,"Arden"], "guest":[1,"Kai"], "late":[2,"Nia"], "fourth":[3,"Rue"],
	"visitor":[5,"Nova"],
	"rejoin":[4,"Sol"], "flow":[5,"Iris"], "full":[0,"Finn"], "invalid":[1,"Lark"],
}

var room
var party
var members: Dictionary
var role: String
var signals_dir: String
var failed := false
var guest_doors := 0

# Build after the disposable-profile checks. A rejected launch never
# enters the tree and cannot clean up the scene's unattached fixtures.
func _open_room() -> void:
	room = Scene.instantiate()
	add_child(room)
	room.setup_menu()
	party = room.party
	members = party.play.members

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--preview" in args:
		await preview()
		return
	if args.size() not in [3,4] or not args[2].contains("starfall-party-"):
		print("Use node room_3d/party_check.mjs")
		get_tree().quit(2)
		return
	role = args[0]
	signals_dir = args[2]
	if args.size() == 4 and args[3] in ["resume","morning"]:
		await restart(args[1].to_int(),args[3]=="morning")
		return
	# Write fixtures only inside the runner's fresh, per-process profile.
	var profile := signals_dir.get_base_dir().path_join(role)
	if not PROFILES.has(role) or not ProjectSettings.globalize_path(SAVE).begins_with(profile+"/") or (
			FileAccess.file_exists(SAVE) or FileAccess.file_exists(Looks.FILE)):
		verify(false,"missing clean test profile")
		return
	var local := character(role)
	verify(Looks.save(local) == OK,"saved test character")
	if role == "flow":
		await menu_flow(args[1].to_int())
		return
	_open_room()
	party.port = args[1].to_int()
	await get_tree().process_frame
	verify(party.menu.is_open(),"menu at launch")
	verify(room.look == local,"loaded saved character at launch")
	if role == "host":
		await serve()
	else:
		if role == "invalid":
			# Simulate a mismatched catalogue on the wire, leaving disk valid.
			room.look.outfit = Looks.OUTFITS.size()
		party.join(HOST)
		if role in ["full","invalid"]:
			var rejection: String = party.FULL if role == "full" else party.INVALID_LOOK
			await until(func(): return party.failure == rejection and party._peer == null,"rejection message")
			verify(not party.active and members.is_empty(),"rejected before admission")
		else:
			await until(func(): return party.active and members.has(0) and members[0].received,"join and receive frame")
			verify(party.menu.journal!=null,"guest can decide later")
			await pad(JOY_BUTTON_B)
			if role=="guest":
				check_rain()
			else:
				verify(room.world_time.weather_seed==TEST_SEED and room.world_time.day==1 and room.world_time.weather().y==0 and not room.town.bakery.inside,"new arrivals see the same market after the rain")
			verify_roster(role if role in ["visitor","rejoin"] else "fourth")
			match role:
				"guest": await explore()
				"late": await late_join()
				"visitor": await leave_mid_trade()
				"fourth", "rejoin": await claim_chair()
			if role != "guest":
				print("READY ",role)
			if role == "late":
				await until(func(): return members.has(3),"fourth player arrived",GROUP_WAIT)
				verify_roster()
				await verify_public_wear()
			if role in ["guest","late"]:
				await until(func(): return members.has(3) and members[3].body.look.name == PROFILES.rejoin[1],
						"replacement player arrived",GROUP_WAIT)
				verify_roster("rejoin")
			if role in ["fourth","visitor"]:
				await until(func(): return marker("drop-"+role),"leave signal",GROUP_WAIT)
				party.leave()
				await until(func(): return not party.active,"leave game")
			else:
				await until(func(): return not party.active,"host disconnect",GROUP_WAIT)
				verify(get_tree().get_meta(party.RETURN_MESSAGE,"") == party.ENDED,"reason for disconnect")
	verify(not FileAccess.file_exists(SAVE) and room.save_path.is_empty(),"solo save untouched")
	verify(Looks.load_player() == local,"other characters never overwrite my profile")
	if not failed:
		print("PASS ",role)
	get_tree().quit(int(failed))

func character(peer: String) -> Dictionary:
	var look := Looks.preset(PROFILES[peer][0])
	look.name = PROFILES[peer][1]
	if peer == "guest":
		look.outfit = Looks.OUTFITS.find("Hoodie")
		look.hair = Looks.HAIR.find("Bob")
		look.hair_colour = Looks.HAIR_NAMES.find("Ocean")
	elif peer == "late":
		look.outfit = Looks.OUTFITS.find("Plate armour")
		look.skin = Looks.SKIN_NAMES.find("Ebony")
		look.dye = Looks.DYE_NAMES.find("Steel")
	return look

func verify_roster(fourth := "fourth") -> void:
	for number in members:
		var expected := character(fourth if number == 3 else FIRST_PARTY[number])
		var body = members[number].body
		verify(body.look == expected,"appearance for P%d"%(number+1))
		if number == party.slot:
			continue
		var tag: Label3D = body.actor.get_node_or_null("PlayerTag")
		verify(tag != null and tag.text == "P%d · %s"%[number+1,expected.name] and (
				tag.modulate == party.Menu.COLOURS[number]),"player name and colour for P%d"%(number+1))

func verify(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(role+" "+label)
		get_tree().quit(1)

func marker(key: String) -> bool:
	return FileAccess.file_exists(signals_dir.path_join(key))

func _process(_delta: float) -> void:
	if not signals_dir.is_empty() and marker("abort"):
		get_tree().quit(1)

func until(condition: Callable, label: String, seconds := WAIT) -> void:
	if OS.has_environment("STARFALL_PARTY_TRACE") and is_instance_valid(room):
		print("MARKET ",Time.get_ticks_msec()," ",label," at ",room.actor.position,
				" day ",room.world_time.day," hour ",snappedf(room.world_time.hour(),.001))
	var deadline := Time.get_ticks_msec()+roundi(seconds*1000)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			if not is_instance_valid(room):
				verify(false,"timed out on "+label+" after changing scene")
				return
			for slot in members:
				var peer = members[slot]
				print("MARKET P",slot+1," at ",peer.body.actor.position," outside ",peer.body.outside,
						" speaker ",peer.speaker," shop ",peer.body.shop_id)
			verify(false,"timed out on %s, actor %s, door %.2f, members %s, notice %s"%[
				label,room.actor.position,room.passage.amount,members.keys(),room.hud.toast.text])
			return
		await get_tree().process_frame

func press() -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = KEY_E
		key.physical_keycode = KEY_E
		key.pressed = down
		Input.parse_input_event(key)
		await get_tree().process_frame

func pad(button: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame

func menu_flow(port: int) -> void:
	# Run beside the current scene to survive its real leave / reload cycle.
	room = Scene.instantiate()
	var fixture = room.Story.new()
	# This established solo world, like an actual first save, already has
	# Bess's notice up. Verify it is unaffected by hosting and leaving.
	fixture.order.tin.post(1)
	fixture.act("mara","charge")
	fixture.evening.origin = Evening.LATER
	fixture.outside = true
	verify(fixture.save(SAVE) == OK,"created isolated solo save")
	var original := FileAccess.get_file_as_bytes(SAVE)
	await get_tree().process_frame
	get_tree().root.add_child(room)
	get_tree().current_scene = room
	room.setup_menu()
	party = room.party
	party.port = port
	party.menu.host_requested.disconnect(party.host)
	party.menu.host_requested.connect(party.host.bind(HOST))
	await get_tree().process_frame
	# Four steps from Continue past New Game, Host and Join.
	for i in 4:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_DPAD_UP)
	await pad(JOY_BUTTON_A)
	verify(room.town.stream.distance == 0,"controller selected low view distance")
	for i in 3:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	verify(room.ambience==0 and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Ambience")),
			"controller muted local ambience")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_A)
	verify(room.effects==3 and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")),
			"controller selected loud effects independently")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	verify(room.music_level==0 and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")) and
			room.effects==3,"controller muted music independently")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	verify(party.hosting and room.story.coins == START and not room.outside,"controller hosted a fresh town")
	verify(room.look == character(role),"host kept saved character")
	await pad(JOY_BUTTON_B)
	verify(room.story.evening.origin==Evening.LATER,"host defers on controller")
	party.play._change_zone(room,true)
	await pad(JOY_BUTTON_START)
	verify(party.menu.is_open(),"controller opened session menu")
	verify(party.menu._host_address.is_visible_in_tree() and party.menu._host_address.text==party.address,
			"Start shows the private host address")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	await until(func(): return get_tree().current_scene and get_tree().current_scene != room,"back to menu")
	room = get_tree().current_scene
	verify(room.party.menu.is_open() and not room.party.active,"no automatic restart")
	verify(room.town.stream.distance == 0 and room.party.menu._distance == 0,"saved device view distance")
	verify(room.ambience==0 and room.party.menu.ambience==0,"saved device ambience")
	verify(room.effects==3 and room.party.menu.effects==3,"saved device effects")
	verify(room.music_level==0 and room.party.menu.music_level==0,"saved device music")
	await pad(JOY_BUTTON_A)
	verify(room.party.menu._page == room.party.menu.Page.SAVES,"choose the existing solo slot")
	await pad(JOY_BUTTON_A)
	verify(room.story.appetite_clock<.1,"only input frames since the solo restore")
	fixture.appetite_clock = room.story.appetite_clock
	verify(not room.party.menu.is_open() and room.story.snapshot() == fixture.snapshot(),"restored previous solo progress")
	verify(room.look == character(role) and Looks.load_player() == room.look,"same character back in solo")
	verify(FileAccess.get_file_as_bytes(SAVE) == original and not FileAccess.file_exists(SAVE+".bak"),"solo save byte-for-byte unchanged")
	if not failed:
		print("PASS flow")
	get_tree().quit(int(failed))

func choose(who: String, action: String) -> void:
	if who=="guild":
		await pad(JOY_BUTTON_X)
	else:
		await press()
	await until(func(): return room.town.chatting == who,"talk to "+who)
	room._respond(action)

func place(number: int, point: Vector3) -> void:
	var b = members[number].body
	b.actor.position = point
	b.actor.velocity = Vector3.ZERO

func serve() -> void:
	party.host(HOST)
	verify(party.active and party.slot == 0,"host session")
	await pad(JOY_BUTTON_B)
	room.world_time.weather_seed = TEST_SEED
	room.world_time.seconds = RAIN_HOUR*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	place(0,BY_BENCH)
	await press()
	await until(func(): return room.sit_amount == 1.0,"host seated")
	var start: Vector3 = room.town.walkers[0].npc.position
	print("READY host")
	await until(func(): return members.has(1),"guest arrived",GROUP_WAIT)
	var guest = members[1]
	var bedroom: Node3D = room.lodge.house.rooms[1]
	verify(guest.story.room_id==1 and room.lodge.bedroom(guest.body.actor.position)==1,"guest has Acorn")
	place(1,bedroom.to_global(BED_POINT))
	await until(func(): return guest.body.rest_left>0,"guest resting")
	await until(func(): return guest.body.rest_left==0,"guest awake")
	place(1,bedroom.to_global(KEY_POINT))
	await until(func(): return guest.story.room_key==room.Story.KeyState.CARRIED,"guest took own key")
	verify(room.story.room_key==room.Story.KeyState.ON_DESK,"host key untouched")
	guest.story.bag["apple"] = 1
	party.send_market(1,"")
	place(1,BAGGAGE_POINT)
	await until(func(): return guest.story.chest.get("apple")==1,"guest stored apple")
	verify(room.story.chest.is_empty(),"host chest untouched")
	await until(func(): return guest.speaker.is_empty(),"guest closed chest")
	party.play.inventory_action(1,"take_stack","apple","")
	verify(guest.story.chest.get("apple")==1 and not guest.story.bag.has("apple"),"closed chest cannot be used")
	place(1,COUNTER)
	await until(func(): return guest.story.room_key==room.Story.KeyState.RETURNED and room.lodge.house.rack_keys[1].visible,"guest checked out")
	await until(func(): return guest.story.room_key==room.Story.KeyState.CARRIED,"guest booked again")
	verify(guest.story.coins==AFTER_STAY and room.story.coins==START,"the guest alone pays for a second stay")
	place(1,RUG)
	await until(func(): return members.has(1) and members[1].body.outside,"guest left shop",GROUP_WAIT)
	verify(not room.outside and room.sitting,"independent shop and street")
	check_rain()
	await until(func(): return guest.body.model.umbrella.open,"host sees guest rain gear")
	verify(not room.model.umbrella.open,"host sheltered indoors")
	await until(func(): return room.town.walkers[0].npc.position.distance_to(start) > .7,"walkers while host indoors")
	verify(room.town.stream.active.is_empty() and not room.town.walkers[0].model.animate_pose,
			"host simulates the street without building or posing it")
	# The server crosses first. Do not relocate a guest while the client's
	# last forward input is still walking them out of the inn.
	await until(func(): return guest.direction.is_zero_approx(),"guest released movement outside")
	for notice in ["guild","bridge"]:
		place(1,AT_GUILD if notice=="guild" else AT_BARRIER)
		await until(func(): return guest.speaker==notice,"guest reading "+notice)
		await until(func(): return guest.speaker.is_empty(),"guest closed "+notice)
		verify(room.town.north.route.is_empty(),"guest directions leave host compass alone")
	place(1,room.town.marker("loaf"))
	await guest_crossed(guest,func(): return guest.body.shop_id=="loaf","shelter in the bakery")
	verify(room.town.bakery.inside and room.town.nearest_at(BY_MARA)!="mara","no baker left outside")
	place(1,room.Shops.ORIGINS.loaf+room.Shops.POINTS.loaf.mara+Vector3.BACK*1.6)
	await until(func(): return guest.speaker=="mara","Mara at the second station")
	await until(func(): return guest.speaker=="","guest leaves counter")
	place(1,room.Shops.ORIGINS.loaf+room.Shops.EXIT+Vector3.FORWARD*1.45)
	await guest_crossed(guest,func(): return guest.body.outside,"guest steps back out")
	room.world_time.seconds = MARKET_HOUR*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	await until(func(): return room.town.bakery.position==0,"Mara steps out")
	place(1,BY_MARA)
	await until(func(): return room.story.permit == room.story.READING,"guest helped Mara")
	verify(room.story.coins == START and members[1].story.coins == AFTER_TIP,"private balances")
	await until(func(): return members.has(2),"late arrival",GROUP_WAIT)
	place(2,BY_BENCH)
	await until(func(): return members.has(3),"fourth arrival",GROUP_WAIT)
	verify_roster()
	place(3,BY_CHAIR)
	await until(func(): return members[3].body.sit_amount == 1.0,"fourth seated")
	# P4 orders soup at the inn. The host can leave the building during delivery.
	await until(func(): return room.dining.code(room.chairs[3])<0,"authoritative soup ticket")
	await press()
	await until(func(): return not room.occupied,"host standing")
	party.play._change_zone(room,true)
	place(0,BY_TOMA)
	await choose("toma","copy")
	verify(room.story.coins == AFTER_COPY,"host paid for copy")
	await until(func(): return members[1].story.carrying_roll,"guest opened stall and bought roll")
	verify(room.town.bakery_open.visible and not room.story.carrying_roll,"shared stall and individual orders")
	place(1,BY_TOMA)
	await until(func(): return members[1].story.deliveries == 1,"guest delivered")
	verify(members[1].story.coins == AFTER_DELIVERY and room.story.coins == AFTER_COPY,"no shared tip")
	await until(func(): return room.story.late_table and members[1].speaker=="","guest posted the lunch notice")
	verify("LATE LUNCH" in room.story.page("board").line and room.story.toma.days==0 and
			room.story.toma.habit=="" and members[1].story.toma.habit=="seconds","public notice, private answer")
	# The guest signals that its distant scenery is ready by taking a step.
	# The host stays at the bakery for the whole trip.
	place(1,BY_MILL)
	await until(func(): return members[1].body.actor.position.distance_to(BY_MILL)>MILL_SIGNAL_STEP,"guest explored the farm")
	verify(room.town.stream.distance == room.town.stream.DEFAULT and room.town.stream.loaded_details > 0,
			"guest view settings and travel leave host scenery independent")
	await until(func(): return members[1].direction.is_zero_approx(),"guest stopped")
	await host_trade()
	place(1,BY_DOOR)
	await until(func(): return not members[1].body.outside,"guest returned home")
	await until(func(): return not members.has(3),"fourth left",GROUP_WAIT)
	verify(members.size() == 3,"freed exactly one slot")
	verify(room.dining.code(room.chairs[3])==0,"cleared departing diner")
	print("FREE slot")
	# Keep the original seated disconnection test. A second visitor to P4
	# quits after confirming a gift that the guest has not yet confirmed.
	await until(func(): return members.has(3),"trading visitor",GROUP_WAIT)
	verify_roster("visitor")
	place(3,members[1].body.actor.position+TRADE_OFFSET)
	await until(func(): return not members.has(3),"trading visitor left",GROUP_WAIT)
	verify(not party.trades.busy(1) and not party.trades.busy(3) and members[1].story.coins == AFTER_PIN,
			"disconnect discards unconfirmed gift and releases both players")
	print("FREE slot")
	await until(func(): return members.has(3),"slot reused",GROUP_WAIT)
	verify_roster("rejoin")
	place(3,BY_CHAIR)
	await until(func(): return marker("finish"),"finished",GROUP_WAIT)
	verify(members.size() == 4 and members[3].body.sitting,"new player took vacated chair")
	room.world_time.seconds = RESUME_HOUR*room.WorldTime.HOUR_SECONDS
	room.forage.mark(members[1].body,"lavender")
	party.leave()
	await until(func(): return not party.active,"host ended")

func check_rain() -> void:
	verify(room.world_time.weather_seed == TEST_SEED and room.world_time.day == 1 and
			room.WorldTime.description(room.world_time.weather()) == "Rain","same host weather and day")

func next_morning() -> void:
	if role=="host":
		party.host(HOST)
		verify(party.hosting,"day two open for visitors")
	else:
		party.join(HOST)
		await until(func(): return party.active and members.has(0) and members[0].received,"came back after supper")
	verify(room.world_time.day==2 and room.story.ward.projection=="ferry" and room.story.apron.patches==["honey"],"returning and absent players see the same ward window and cloth")
	verify(room.story.apron.mine==(["honey"] if role=="guest" else []),"your stitching follows your identity")
	var whistles := {"host":"Bramble","guest":"Lark","late":"Honey","visitor":"","fourth":""}
	verify(room.story.horse==whistles[role] and room.ride.index<0,"the whistle belongs to the identity across restarts, not to the slot")
	verify(room.story.box_slots==(20 if role=="guest" else 12),"only the buyer has the expansion on the next morning")
	verify((room.story.ward.memory=="ferry")== (role=="guest"),"only Nico's visitor keeps his note")
	print("READY ",role)
	if role=="host":
		await until(func(): return marker("morning"),"morning party",GROUP_WAIT)
		verify(members.size()==4 and members[3].story.apron.mine==["honey"],"guest in fourth slot owns the letter")
		var visitor = members[3].story
		var previous = visitor.snapshot()
		visitor.rest = 231
		visitor.satiety = 0
		visitor.hungry_seconds = room.Story.Meals.GRACE-2
		await until(func(): return visitor.shop_id=="hospital" and visitor.satiety>room.Story.Meals.LOW,"host revives the starving guest")
		verify(visitor.coins==previous.coins and previous.bag==visitor.bag and visitor.hungry_seconds==0 and room.shop_id!="hospital","one recovery without lost possessions")
		await get_tree().create_timer(.7).timeout
	else:
		if role=="guest":
			var before = room.story.snapshot()
			await until(func(): return room.story.hungry_seconds>0 and room.story.rest<=231,"local rest and hunger frame received",GROUP_WAIT)
			await until(func(): return room.shop_id=="hospital" and room.story.hungry_seconds==0 and room.story.satiety>room.Story.Meals.LOW,"client sees hospital and recovery")
			verify(before.coins==room.story.coins and before.bag==room.story.bag,"personal items and money survived")
		await until(func(): return not party.active,"morning host ended",GROUP_WAIT)
	verify(not FileAccess.file_exists(SAVE),"no solo writes after a second restart")
	if not failed:
		print("PASS ",role)
	get_tree().quit(int(failed))

func restart(port: int, morning: bool) -> void:
	var original := "guest" if role == "duplicate" else role
	var profile := signals_dir.get_base_dir().path_join(original)
	if not PROFILES.has(original) or not ProjectSettings.globalize_path(SAVE).begins_with(profile+"/") or (
			not FileAccess.file_exists(Looks.FILE) or FileAccess.file_exists(SAVE)):
		verify(false,"expected the previous isolated co-op profile")
		return
	_open_room()
	party.port = port
	await get_tree().physics_frame
	if morning:
		await next_morning()
		return
	# A slow cold start of two processes must not consume a 20-second
	# gathering timer. Build the menus while the saved world is closed,
	# then let the runner admit these two guests in the intended order.
	if role in ["late", "guest"]:
		print("LOADED ",role)
		await until(func(): return marker("resume-"+role),"restart invitation",GROUP_WAIT)
	if role == "host":
		verify(party.menu._has_world,"continue hosting available")
		party.host(HOST)
		verify(party.hosting and room.outside and room.story.bag == {"apple":1} and room.story.coins == AFTER_COPY-1,
				"returned to the street with trade proceeds")
		verify(absf(room.world_time.hour()-RESUME_HOUR) < .01,"clock paused while closed")
	else:
		verify(party.menu._address == HOST and party.Visitor.last_host() == HOST,"last successful host remembered")
		if role == "guest":
			var renamed: Dictionary = room.look.duplicate()
			renamed.name = "River"
			room.apply_look(renamed)
		# Rejoin from the home menu without entering the address again.
		await pad(JOY_BUTTON_DPAD_DOWN)
		await pad(JOY_BUTTON_DPAD_DOWN)
		await pad(JOY_BUTTON_A)
		if role == "duplicate":
			await until(func(): return party.failure == party.DUPLICATE,"rejected duplicate identity")
			print("PASS ",role)
			get_tree().quit(int(failed))
			return
		await until(func(): return party.active and members.has(0) and members[0].received,"resumed game")
		if role == "guest":
			verify(party.slot == 2 and room.story.coins == AFTER_PIN and room.story.bag == {"pin":1} and
					room.story.equipped == "pin" and room.story.deliveries == 1 and not room.outside,
					"returning renamed player retains the correct bag and deliveries in P3")
			var remaining: int = room.gather_until_ms.get("lavender",0)-Time.get_ticks_msec()
			verify(remaining>0 and remaining<=room.forage.COOLDOWN_MS,"rejoined with active gather timer")
			print("PASS lavender remaining on return ",remaining," ms")
			verify(room.story.room_key==room.Story.KeyState.CARRIED and room.story.chest=={"apple":1},
					"room key and chest follow returning guest")
		else:
			verify(party.slot == (1 if role == "late" else 3) and room.story.coins == START and
					room.story.bag.is_empty() and not room.occupied,"own wallet and no stuck seat")
	verify(room.story.evening.origin==Evening.LATER and not party.menu.is_open(),"deferral persists across slots and restart")
	verify(room.story.permit == room.story.OPEN and room.town.bakery_open.visible,"restored shared town")
	verify(room.story.late_table and room.town.lunch_notice.visible and
			"LATE LUNCH" in room.story.page("board").line,"lunch notice survived restart")
	if role=="guest":
		verify(room.story.toma.habit=="seconds" and room.story.toma.club and room.story.toma.days==1,
				"renamed returning guest kept both memories in a new slot")
	else:
		verify(room.story.toma.days==0 and not room.story.toma.club,"no other player's personal lunch")
	check_rain()
	print("READY ",role)
	if role == "host":
		await until(func(): return marker("resumed"),"all players returned",GROUP_WAIT)
		verify(members.size() == 4 and members[2].body.worn == "pin" and members[2].body.look.name == "River",
				"four rejoined with restored equipment and new name")
		await host_order()
		await host_evening()
		await ride_together()
		await visit_ward()
		# Quit directly this time. The runner checks the final save on disk
		# after the host process exits, covering window close as well as Leave.
		room.world_time.day = 2
	else:
		if role=="guest":
			await guest_order()
			await guest_evening()
			await until(func(): return room.lodge.focus=="breakfast" and members[0].body.outside and members[0].body.actor.position.distance_to(room.town.stable.tie(0))<2,"receive the breakfast note, host at the yard")
			room._respond("")
		await ride_together()
		await visit_ward()
		await until(func(): return not party.active,"reopened host ended",GROUP_WAIT)
	verify(not FileAccess.file_exists(SAVE),"still separate from solo")
	if not failed:
		print("PASS ",role)
	get_tree().quit(int(failed))

func hall_choice(station: String, action: String) -> void:
	await until(func(): return room.in_guild and room.guild.target(room)==station,"at "+station)
	await press()
	await until(func(): return room.guild.focus==station,"open "+station)
	room._respond(action)

func host_order() -> void:
	var guest = members[2]
	var hall = room.guild
	var before: int = room.story.coins
	var theirs: int = guest.story.coins
	party.play._change_zone(guest.body,true)
	place(2,room.town.PUB_DOOR+Vector3.FORWARD*1.44)
	await guest_crossed(guest,func(): return guest.body.in_tavern,"guest entered The Starling")
	verify(not room.lodge.same_space(room,guest.body) and not room.tavern.root.visible,"tavern independent from host")
	place(2,room.tavern.ORIGIN+room.tavern.BAR+Vector3.BACK*1.45)
	await until(func(): return guest.speaker=="bar","guest at the bar")
	party.progress.save(party)
	var pub_save = party.progress.Store.new()
	pub_save.path = party.progress.store.path
	verify(pub_save.load_game()==OK and pub_save.players.values().any(func(record): return record.story.in_tavern),
			"save a guest in The Starling")
	await until(func(): return guest.speaker=="","guest finished water")
	place(2,room.tavern.ORIGIN+room.tavern.DOOR+Vector3.FORWARD*1.3)
	await guest_crossed(guest,func(): return guest.body.outside,"guest returns to street from The Starling")
	verify(guest.story.coins==theirs,"water is free")
	for id in ["loaf","quill"]:
		var other := "loaf" if id=="quill" else "quill"
		var point: Vector3 = room.Shops.DOORS[id]+room.Shops.LANDING
		var station := "oven" if id=="loaf" else "press"
		var recipe: Dictionary = room.Shops.RECIPES[station]
		var count: int = guest.story.bag.get(recipe.product,0)
		for item in recipe.cost:
			guest.story.inventory_action("gather",item)
		party.send_market(2,"")
		place(2,point)
		await guest_crossed(guest,func(): return guest.body.shop_id==id,"guest entered "+id)
		room.guild.place(room,room.story,true,Vector3.INF,false,other)
		verify(not room.lodge.same_space(room,guest.body) and not room.shops.roots[id].visible,"separate shops")
		place(2,room.Shops.ORIGINS[id]+room.Shops.WORK+Vector3.BACK*1.84)
		await until(func(): return guest.story.bag.get(recipe.product,0)==count+1,"guest crafted at "+station)
		party.progress.save(party)
		var shop_save = party.progress.Store.new()
		shop_save.path = party.progress.store.path
		verify(shop_save.load_game()==OK and shop_save.players.host.story.shop_id==other and
				shop_save.players.values().any(func(record): return record.story.shop_id==id),"save both shops")
		room.guild.place(room,room.story,false,Vector3.INF,false,other)
		place(2,room.Shops.ORIGINS[id]+room.Shops.EXIT+Vector3.FORWARD*1.4)
		await guest_crossed(guest,func(): return guest.body.outside,"guest leaves "+id)
	place(2,room.Shops.TEA_DOOR+room.Shops.TEA_LANDING)
	await guest_crossed(guest,func(): return guest.body.shop_id=="tea","guest entered Tide & Tea")
	var tea_origin: Vector3 = room.Shops.ORIGINS.tea
	place(2,tea_origin+room.Shops.POINTS.tea.service+Vector3.BACK*1.53)
	await until(func(): return guest.story.tea_order=="spice","guest orders chai")
	verify(room.story.tea_order.is_empty() and guest.story.coins==theirs,"usual drink belongs to guest")
	party.progress.save(party)
	var tea_save = party.progress.Store.new()
	tea_save.path = party.progress.store.path
	verify(tea_save.load_game()==OK and tea_save.players.values().any(func(record): return record.story.shop_id=="tea" and record.story.tea_order=="spice"),"guest remembers chai on disk")
	# This case tests the last leg and replication. The full walk from the
	# green takes two minutes with people watching it in supper_check.
	for actor_id in room.town.supper.trips:
		var trip = room.town.supper.trips[actor_id]
		if room.town.supper.indoors.has(actor_id):
			continue
		trip.walker.npc.position = trip.target+Vector3.FORWARD*1.9
		trip.start(trip.target)
	room.world_time.seconds = SUPPER_HOUR*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	await until(func(): return room.town.supper.table==1,"after hours at the harbour")
	var open_chair: Node3D = room.shops.chairs.tea[FREE_TEA_SEAT]
	place(2,open_chair.global_position+open_chair.global_basis.x*1.15)
	await until(func(): return guest.story.after.supper=="quiet","guest chooses privacy")
	verify(room.story.after.supper.is_empty() and guest.body.occupied==open_chair,"only the guest heard the exchange")
	await until(func(): return not guest.body.occupied and guest.body.sit_amount==0.0,"guest stands after supper")
	place(2,tea_origin+room.Shops.EXIT+Vector3.FORWARD*1.45)
	await guest_crossed(guest,func(): return guest.body.outside,"guest leaves Tide & Tea")
	guest.story.inventory_action("gather","apple")
	guest.story.inventory_action("gather","lavender")
	party.send_market(2,"")
	place(2,room.Shops.DOORS.florist+room.Shops.landing("florist"))
	await guest_crossed(guest,func(): return guest.body.shop_id=="florist","guest entered florist")
	place(2,room.Shops.ORIGINS.florist+room.Shops.BENCH+Vector3.BACK*1.78)
	await until(func(): return guest.story.bag.get("posy")==1,"guest ties a posy")
	verify(not room.story.bag.has("posy") and guest.story.coins==theirs,"private workshop result")
	place(2,room.Shops.ORIGINS.florist+room.Shops.EXIT+Vector3.FORWARD*1.44)
	await guest_crossed(guest,func(): return guest.body.outside,"guest leaves florist")
	place(2,room.Shops.DOORS.studio+room.Shops.landing("studio"))
	await guest_crossed(guest,func(): return guest.body.shop_id=="studio","guest entered studio")
	place(2,room.Shops.ORIGINS.studio+room.Shops.SAMPLE+Vector3.BACK*1.78)
	await until(func(): return guest.story.bread_sign=="warm","guest paints sign")
	verify(room.story.bread_sign.is_empty(),"sign belongs to guest")
	party.progress.save(party)
	var row_save = party.progress.Store.new()
	row_save.path = party.progress.store.path
	verify(row_save.load_game()==OK and row_save.players.values().any(func(record): return record.story.shop_id=="studio" and record.story.bread_sign=="warm" and record.story.bag.has("posy")),"studio save")
	await until(func(): return room.town.homes.in_studio(),"Kit sheltered at the studio")
	place(2,room.Shops.ORIGINS.studio+room.Shops.POINTS.studio.kit+Vector3.BACK*1.35)
	await until(func(): return guest.speaker=="kit","guest talks to Kit inside")
	room.world_time.seconds = MARKET_HOUR*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	await get_tree().create_timer(.15).timeout
	verify(room.town.homes.in_studio() and not room.town.locals.kit.npc.collision_layer,"guest keeps Kit in the studio while the sky clears")
	await until(func(): return guest.speaker.is_empty() and not room.town.homes.owns("kit"),"Kit returns after indoor conversation")
	place(2,room.Shops.ORIGINS.studio+room.Shops.EXIT+Vector3.FORWARD*1.44)
	await guest_crossed(guest,func(): return guest.body.outside,"guest leaves studio")
	print("PASS independent market shops, crafting, tea and Artisan Row")
	var painter = room.town.locals.kit
	painter.npc.position = painter.path[0]
	painter.index = 1
	painter.pause = WAIT
	place(2,painter.npc.position+Vector3.BACK*1.3)
	await until(func(): return guest.speaker=="kit","guest talking with Kit")
	var remaining: float = painter.pause
	await get_tree().create_timer(.2).timeout
	verify(painter.pause==remaining,"guest conversation pauses Kit on the host")
	await until(func(): return guest.speaker.is_empty() and painter.pause<remaining,"Kit resumes after guest leaves")
	await until(func(): return guest.story.ties.site==room.Story.Ties.STUDIO,"guest arranges a garden introduction")
	verify(room.story.ties.site==guest.story.ties.site and not room.story.ties.offered and guest.story.ties.offered,"shared garden and private introduction")
	party.progress.save(party)
	var garden_save = party.progress.Store.new()
	garden_save.path = party.progress.store.path
	verify(garden_save.load_game()==OK and garden_save.shared.ties.site==room.Story.Ties.STUDIO and not garden_save.shared.ties.offered and garden_save.players.values().any(func(r): return r.story.ties.offered),"garden and private history on disk")
	print("PASS garden introduction")
	place(2,AT_GUILD)
	await guest_crossed(guest,func(): return guest.body.in_guild,"guest entered guild")
	verify(not room.in_guild and not room.lodge.same_space(room,guest.body),"hall separate from street")
	place(2,hall.ORIGIN+hall.DESK+Vector3.BACK*1.42)
	await until(func(): return guest.story.order.member,"guest registered")
	verify(not room.story.order.member and guest.story.coins==theirs-guest.story.Order.FEE,"private registration")
	place(2,hall.ORIGIN+hall.BOARD+Vector3.BACK*1.51)
	await until(func(): return guest.story.order.active(),"guest accepts order")
	place(0,AT_GUILD)
	await public_cross()
	place(0,hall.ORIGIN+hall.DESK+Vector3.BACK*1.42)
	await hall_choice("registrar","register")
	place(0,hall.ORIGIN+hall.BOARD+Vector3.BACK*1.53)
	await hall_choice("requests","sign")
	var order = room.story.order
	verify(order.signers==2 and guest.story.order.signers==2,"two opt-in signers")
	party.progress.save(party)
	var saved = party.progress.Store.new()
	saved.path = party.progress.store.path
	verify(saved.load_game()==OK and saved.players.host.story.in_guild and saved.shared.guild.signers==2,"two orders and hall on disk")
	var seat: Node3D = hall.seats[0]
	var aisle := seat.global_position+Vector3.FORWARD*1.15
	place(2,aisle)
	await until(func(): return guest.body.occupied==seat and guest.body.sit_amount==1.0,"guest sits at guild table")
	place(0,aisle)
	await press()
	await until(func(): return room.hud.toast.text.contains("already using"),"host cannot claim same chair")
	verify(not room.occupied and guest.body.occupied==seat,"guild chair reserved")
	place(0,hall.ORIGIN+hall.DOOR+Vector3.FORWARD*1.42)
	await until(func(): return not guest.body.occupied,"guest stood up")
	place(2,hall.ORIGIN+hall.DOOR+Vector3.FORWARD*1.42)
	await guest_crossed(guest,func(): return guest.body.outside,"guest left hall")
	room.world_time.seconds = MARKET_HOUR*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	guest.story.bag["apple"] = order.REQUIRED-1
	party.send_market(2,"")
	place(2,BY_MARA)
	await until(func(): return order.delivered==order.REQUIRED-1,"guest gave four apples")
	verify(not guest.story.bag.has("apple") and room.story.bag.apple==1,"donations come from the right bag")
	place(0,hall.ORIGIN+hall.DOOR+Vector3.FORWARD*1.42)
	await public_cross()
	await until(func(): return room.outside,"host left hall")
	place(0,BY_MARA)
	await choose("mara","apples")
	verify(order.signed_sheet==order.PAID and room.story.coins==before+order.REWARD-order.FEE,"host received reward")
	verify(guest.story.coins==theirs+order.REWARD-order.FEE and not guest.story.order.pay(guest.story),"signer paid once")
	verify(members[1].story.coins==START and members[3].story.coins==START and room.town.tarts.visible,"non-signers unpaid")
	await until(func(): return guest.speaker=="mara","guest sees finished order")
	print("PASS shared guild order")

func guest_order() -> void:
	var before: int = room.story.coins
	await until(func(): return room.outside and room.town.nearest()=="starling","at tavern door",GROUP_WAIT)
	await public_cross()
	await until(func(): return room.in_tavern and room.tavern.target(room)=="bar","guest reaches tavern bar")
	verify(room.tavern.root.visible and not room.guild.root.visible,"guest views tavern")
	await press()
	await until(func(): return room.town.chatting=="bar","open tavern menu")
	await get_tree().create_timer(.45).timeout
	room._respond("water")
	await until(func(): return room.tavern.target(room)=="street","guest tavern exit")
	await public_cross()
	for id in ["loaf","quill"]:
		await until(func(): return room.outside and room.town.nearest()==id,"at "+id)
		await public_cross()
		var station := "oven" if id=="loaf" else "press"
		await until(func(): return room.shop_id==id and room.shops.target(room)==station,"walk to "+station)
		verify(room.shops.roots[id].visible and not room.tavern.root.visible,"see "+id)
		await choose(station,"make")
		await until(func(): return room.shops.target(room)=="street","leave "+id)
		await public_cross()
	await until(func(): return room.outside and room.town.nearest()=="tea","at Tide & Tea")
	await public_cross()
	await until(func(): return room.shop_id=="tea" and room.shops.target(room)=="service","meet Juno")
	verify(room.town.juno_inside and room.shops.tearoom.keeper.visible,"guest sees Juno serving during rain")
	await choose("service","spice")
	await until(func(): return room.shops.target(room)=="seat" and room.story.tea_order=="spice" and room.town.supper.table==1,"guest sees a place")
	await pad(JOY_BUTTON_A)
	await until(func(): return room.town.chatting==room.town.supper.INVITE,"guest asks to join the regulars")
	await pad(JOY_BUTTON_A)
	await until(func(): return room.town.supper.invited(room),"invited to join")
	await pad(JOY_BUTTON_X)
	await until(func(): return room.town.chatting==After.TABLE,"guest talks to Zella")
	room._respond("quiet")
	await until(func(): return room.story.after.supper=="quiet" and not room.hud.panel.visible,"stays seated after conversation")
	await pad(JOY_BUTTON_A)
	await until(func(): return room.shops.target(room)=="street" and room.story.tea_order=="spice","guest keeps tea")
	await public_cross()
	await until(func(): return room.outside and room.town.nearest()=="florist","reach florist")
	await public_cross()
	await until(func(): return room.shop_id=="florist" and room.shops.target(room)=="bouquet","find posy bench")
	await choose("bouquet","make")
	await until(func(): return room.shops.target(room)=="street" and room.story.bag.has("posy"),"guest keeps posy")
	await public_cross()
	await until(func(): return room.outside and room.town.nearest()=="studio","reach gallery")
	await public_cross()
	await until(func(): return room.shop_id=="studio" and room.shops.target(room)=="signboard","find signboard")
	await choose("signboard","warm")
	await until(func(): return room.shops.target(room)=="kit" and room.story.bread_sign=="warm","guest finds Kit inside")
	await press()
	await until(func(): return room.town.chatting=="kit","guest hears Kit in the rain")
	verify(room.town.homes.artist.visible and not room.town.locals.kit.npc.visible,"only one Kit on the guest")
	await get_tree().create_timer(.42).timeout
	room._respond("")
	await until(func(): return room.shops.target(room)=="street" and room.story.bread_sign=="warm","guest keeps lettering")
	await public_cross()
	await until(func(): return room.outside and room.town.neighbour_at(room.actor.position)=="kit","guest meets Kit")
	await press()
	await until(func(): return room.town.chatting=="kit","guest hears Kit")
	verify(room.hud.nameplate.text=="Kit","guest sees the painter")
	await get_tree().create_timer(.5).timeout
	room._respond("")
	await get_tree().create_timer(.32).timeout
	await choose("kit","exhibition")
	await until(func(): return room.story.ties.offered and room.story.ties.site==room.Story.Ties.STUDIO,"private introduction returned to guest")
	await until(func(): return room.outside and room.town.nearest()=="guild","guest at guild",GROUP_WAIT)
	await public_cross()
	await hall_choice("registrar","register")
	await hall_choice("requests","sign")
	await until(func(): return room.story.order.signers==2 and room.guild.target(room)=="seat","shared guild table")
	await press()
	await until(func(): return room.occupied==room.guild.seats[0] and room.sit_amount==1.0,"guest sees own chair")
	await until(func(): return room.guild.target(members[0].body)=="square","host stepped away from chair")
	await press()
	await until(func(): return room.guild.target(room)=="square","joined order and leaving")
	await public_cross()
	await until(func(): return room.outside and room.town.nearest()=="mara" and room.story.bag.has("apple"),"guest reaches Mara")
	await choose("mara","apples")
	await until(func(): return room.story.order.signed_sheet==room.story.Order.PAID and room.town.tarts.visible,"replicated payout and tarts")
	verify(room.story.coins==before-room.story.Order.FEE+room.story.Order.REWARD and room.story.bag=={"pin":1,"biscuit":1,"journal":1,"posy":1},"private bag, crafts and payout")
	await press()

func choose_background(background: String) -> void:
	await pad(JOY_BUTTON_START)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	verify(party.menu.journal!=null,"reopen register via Journal")
	if background==Evening.CITIZEN:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	await until(func(): return not party.menu.is_open() and room.story.evening.origin==background,"private origin "+background)

func host_evening() -> void:
	var guest = members[2]
	var balance: int = room.story.coins
	var theirs: int = guest.story.coins
	await until(func(): return guest.speaker=="","guest closes bakery conversation")
	verify(room.story.bag.is_empty(),"host delivered the last apple before choosing a background")
	await choose_background(Evening.ADVENTURER)
	await until(func(): return guest.story.evening.origin==Evening.CITIZEN,"host accepted a different guest background")
	verify(room.story.bag=={"journal":1,"biscuit":1} and guest.story.bag.get("apple")==1,"separate starter packs")
	place(2,room.town.marker("loaf"))
	await guest_crossed(guest,func(): return guest.body.shop_id=="loaf","guest starts shift")
	place(2,room.Shops.ORIGINS.loaf+room.Shops.WORK+Vector3.BACK*1.84)
	await until(func(): return guest.story.evening.tray==Evening.Stage.RETURN,"guest baked")
	place(2,room.Shops.ORIGINS.loaf+room.Shops.EXIT+Vector3.FORWARD*1.45)
	await guest_crossed(guest,func(): return guest.body.outside,"guest leaves the bakery")
	party.play._change_zone(guest.body,false)
	place(2,room.lodge.SERVING_POINT)
	await until(func(): return room.story.evening.supper,"guest served the shared supper")
	verify(room.lodge.house.supper_tray.visible and guest.story.coins==theirs+Evening.PAY and room.story.coins==balance,
			"only guest received supper pay")
	place(0,AT_BARRIER)
	await choose("bridge",Evening.LIGHT)
	verify(room.story.evening.beacon and guest.story.evening.beacon and guest.story.evening.watch==Evening.Stage.OPEN,
			"beacon reaches guest inside without report credit")
	place(0,AT_GUILD)
	await public_cross()
	place(0,room.guild.ORIGIN+room.guild.DESK+Vector3.BACK*1.42)
	await hall_choice("registrar",Evening.REPORT)
	verify(room.story.coins==balance+Evening.PAY and guest.story.coins==theirs+Evening.PAY,"watch pay goes to the host alone")
	await until(func(): return "honey" in guest.story.apron.mine,"guest sews the supper patch")
	verify(room.story.apron.patches==["honey"] and room.story.apron.mine.is_empty() and room.lodge.house.runner.squares.honey.visible,"shared supper patch, private letter")
	await until(func(): return guest.speaker=="breakfast","guest acknowledged blue light")
	verify(members[1].story.evening.supper and members[3].story.evening.beacon and
			members[1].story.evening.origin==Evening.LATER and members[3].story.evening.origin==Evening.LATER,
			"two friends without origins see public changes")
	print("PASS mixed backgrounds, separate jobs, visible supper and beacon")

func guest_evening() -> void:
	await until(func(): return room.town.chatting=="mara","read the completed apple order")
	await get_tree().create_timer(.35).timeout
	room._respond("")
	var before: int = room.story.coins
	await choose_background(Evening.CITIZEN)
	# A stale confirmation packet must not grant duplicate supplies.
	party._journal.rpc_id(party.SERVER,Evening.CITIZEN)
	await until(func(): return room.town.nearest()=="loaf","arrive for the kitchen shift")
	await public_cross()
	await until(func(): return room.shop_id=="loaf" and room.shops.target(room)=="oven","guest reaches oven")
	verify(room.story.bag.apple==1 and room.story.bag.lavender==1,"host rejected repeated personal grant")
	await choose("oven","make")
	await until(func(): return room.shops.target(room)=="street","guest brings supper out")
	await public_cross()
	await until(func(): return not room.outside and not room.shop_id and room.lodge.target(room,room.story)=="breakfast","guest at table")
	await press()
	await until(func(): return room.lodge.focus=="breakfast","guest reads late shift note")
	room._respond(Evening.SERVE)
	await until(func(): return room.story.evening.supper and room.story.evening.beacon,"guest sees both changes")
	verify(room.lodge.house.supper_tray.visible and room.story.coins==before+Evening.PAY and
			room.story.evening.watch==Evening.Stage.OPEN and room.story.bag.biscuit==1,"guest independent pay and stock")
	await press()
	await until(func(): return room.lodge.focus=="breakfast","guest at the embroidered runner")
	room._respond(room.Story.Apron.VIEW)
	await until(func(): return room.hud.cloth.visible,"guest unfolds the runner")
	await pad(JOY_BUTTON_A)
	await until(func(): return "honey" in room.story.apron.mine,"guest hears from the late shift")
	await press()

func cross(street: bool) -> void:
	await until(func(): return room.passage.in_reach(room) and room.passage.amount == 0.0,"reachable door")
	await press()
	await until(func(): return room.passage.amount == 1.0,"door opened")
	Input.action_press(&"move_up")
	await until(func(): return room.outside == street,"walked through doorway")
	Input.action_release(&"move_up")
	await get_tree().create_timer(.28).timeout

func explore() -> void:
	verify(party.slot == 1 and members[0].body.occupied == room.chairs[2],"replicated host seat")
	var bedroom: Node3D = room.lodge.house.rooms[1]
	await until(func(): return room.actor.position.distance_to(bedroom.to_global(BED_POINT))<NEAR,"guest bedside")
	verify(room.story.room_id==1 and not members[0].body.visible,"private bedroom")
	await press()
	await until(func(): return room.rest_left>0,"replicated rest")
	await press()
	await until(func(): return room.actor.position.distance_to(bedroom.to_global(KEY_POINT))<NEAR,"guest desk")
	await press()
	await until(func(): return room.actor.position.distance_to(BAGGAGE_POINT)<NEAR and room.story.bag.has("apple"),"guest reached the baggage desk")
	await press()
	await until(func(): return room.bag.storage!=null,"guest chest inventory")
	room.bag.storage.move(room.bag,true)
	await until(func(): return room.story.chest.get("apple")==1 and not room.bag.pending,"guest sees saved stack")
	verify(room.bag.is_open() and room.story.bag.is_empty(),"guest keeps storage open after transfer")
	room.bag.close()
	await until(func(): return room.actor.position.distance_to(COUNTER)<NEAR and room.story.chest.has("apple"),"guest reached reception")
	await press()
	await until(func(): return room.lodge.focus=="desk","guest talking to innkeeper")
	room._respond("find_guild")
	verify(room.town.north.route=="guild" and room.story.room_key==room.Story.KeyState.CARRIED,"personal guild directions")
	await press()
	await until(func(): return room.lodge.focus=="desk","guest returns to checkout")
	room._respond("return")
	await until(func(): return room.story.room_key==room.Story.KeyState.RETURNED,"guest returned key")
	await press()
	await until(func(): return room.lodge.focus=="desk","guest requesting room")
	room._respond("quote_1")
	room._respond("book_1")
	await until(func(): return room.actor.position.distance_to(RUG)<NEAR and room.story.room_key==room.Story.KeyState.CARRIED,"guest booked again")
	room.set_view_distance(0,false)
	# Exercise the regular correction while a friend is moving.
	room.world_time.seconds = 0.0
	room.orbit.desired_distance = 16.0
	room.orbit.yaw = -PI*.5
	Input.action_press(&"move_up",lerpf(InputMap.action_get_deadzone(&"move_up"),1.,LINE_UP))
	await until(func(): return room.actor.position.x > -.52,"guest horizontal movement")
	Input.action_release(&"move_up")
	await get_tree().create_timer(.3).timeout
	room.orbit.yaw = PI
	Input.action_press(&"move_up")
	await until(func(): return room.actor.position.z > 4.34,"guest door approach")
	Input.action_release(&"move_up")
	await get_tree().create_timer(.25).timeout
	await cross(true)
	await until(func(): return room.world_time.hour() >= RAIN_HOUR,"guest recovered from clock drift")
	check_rain()
	await until(func(): return room.model.umbrella.open,"guest opens umbrella")
	verify(not members[0].body.model.umbrella.open,"indoor host has no umbrella")
	verify(not members[0].body.visible and room.hud.minimap.visible,"other side hidden")
	var start: Vector3 = room.town.walkers[0].npc.position
	await until(func(): return room.town.walkers[0].npc.position.distance_to(start)>.1,"replicated walkers")
	await until(func(): return room.actor.position.distance_to(AT_GUILD)<NEAR,"guild fixture")
	await choose("guild","find_bridge")
	verify(room.town.north.route=="bridge","guest requested the bridge")
	await until(func(): return room.actor.position.distance_to(AT_BARRIER)<NEAR,"bridge fixture")
	await choose("bridge","")
	verify(room.town.north.route.is_empty() and room.story.permit==room.Story.FIRST,"guest kept market objective")
	await until(func(): return room.town.nearest()=="loaf","follow the market lead in rain")
	await public_cross()
	await until(func(): return room.shop_id=="loaf" and room.shops.target(room)=="mara","guest sees Mara by Nia")
	await press()
	await until(func(): return room.town.chatting=="mara","guest talks to Mara inside")
	verify(room.vendor_here()=="mara" and room.town.bakery.mara.visible,"second baker trades too")
	await get_tree().create_timer(.24).timeout
	room._respond("")
	await until(func(): return room.shops.target(room)=="street","leave Honey Loaf")
	await public_cross()
	await until(func(): return room.actor.position.distance_to(BY_MARA)<NEAR and room.town.nearest()=="mara","Mara fixture")
	# Bypass the menu filters. These reliable requests reach the host before
	# the following conversation and must both fail despite enough money.
	party.inventory_action("buy","journal","toma")
	party.inventory_action("gather","apple")
	await choose("mara","charge")
	await until(func(): return room.story.coins == AFTER_TIP and room.story.permit == room.story.READING,"accepted tip")
	verify(room.story.bag.is_empty() and room.gather_until_ms.is_empty(),"wrong vendor and distant pickup denied")
	print("READY guest")
	await until(func(): return room.story.permit == room.story.FILED and members[0].body.visible,"host files permit",GROUP_WAIT)
	verify(members.size() == FIRST_PARTY.size(),"guest saw both later arrivals")
	verify_roster()
	verify(room.town.stream.distance == 0 and room.town.stream.loaded_count > 0,"individual guest streaming")
	verify(room.hud.minimap._party.has(0) and room.story.coins == AFTER_TIP,"host on map with separate wallet")
	await choose("mara","open")
	await until(func(): return room.town.bakery_open.visible,"stall opened")
	await choose("mara","buy")
	await until(func(): return room.actor.position.distance_to(BY_TOMA)<NEAR,"Toma fixture")
	verify(room.story.coins == AFTER_ROLL and room.story.carrying_roll,"guest bought roll")
	await choose("toma","deliver")
	await until(func(): return room.story.coins == AFTER_DELIVERY and room.story.deliveries == 1,"guest delivery")
	await choose("toma","lunch_ask")
	await until(func(): return room.town.chatting=="toma" and room.story.toma.step=="lunch_ask","guest lunch options")
	room._respond("lunch_stay")
	await until(func(): return room.story.toma.step=="lunch_stay","guest asked a personal question")
	room._respond("lunch_seconds")
	await until(func(): return room.story.toma.step=="lunch_seconds","guest answered")
	room._respond("")
	await choose("toma","lunch_ask")
	await until(func(): return room.story.toma.step=="lunch_ask","second invitation")
	room._respond("lunch_table")
	await until(func(): return room.story.toma.step=="lunch_table","public table response")
	verify(room.story.toma.days==1 and room.story.coins==AFTER_DELIVERY,"no duplicate contact day or payout")
	room._respond("")
	await until(func(): return room.actor.position.distance_to(BY_MILL)<NEAR,"farm fixture",GROUP_WAIT)
	await until(func(): return room.town.stream.settled(),"guest farm scenery")
	verify(room.town.stream.loaded_details > 0 and room.town.stream.loaded_details < room.town.stream.detail_count,
			"guest loaded a subset of district scenery")
	verify(room.town.animators.values().has(room.town.layout.LANDMARKS["Windmill Farm"]) and
			room.hud.minimap.visible and members[0].body.actor.position.distance_to(BY_TOMA)<NEAR,
			"guest at mill while host stays at bakery")
	Input.action_press(&"move_right")
	await until(func(): return room.actor.position.distance_to(BY_MILL)>MILL_SIGNAL_STEP,"step at farm")
	Input.action_release(&"move_right")
	await guest_trade()
	await until(func(): return room.actor.position.distance_to(BY_DOOR)<NEAR,"return fixture",GROUP_WAIT)
	await cross(false)
	verify(members[2].body.visible and room.orbit.desired_distance == 16.0,"reunited with zoom intact")
	await until(func(): return room.bag.trade.get("stage") == "incoming","visitor invitation",GROUP_WAIT)
	verify(room.bag.trade.other == 3,"invitation came from replacement visitor")
	room.bag.send("accept")
	await until(func(): return room.bag.trade.is_empty(),"unconfirmed trade closed on disconnect",GROUP_WAIT)
	verify(room.story.coins == AFTER_PIN and room.story.bag == {"pin":1} and not room.bag.is_open(),
			"disconnect before both confirm changes nothing")

func host_trade() -> void:
	var stand: Vector3 = room.forage.spots[0].stand
	place(0,stand+TRADE_OFFSET)
	place(1,stand)
	await until(func(): return room.bag.trade.get("stage") == "incoming","apple trade invitation")
	verify(members.size() == 4 and room.bag.trade.other == 1 and members[1].story.bag == {"apple":1},
			"four players present and duplicate pickup denied")
	room.bag.send("accept")
	await until(func(): return room.bag.trade.get("theirs") == APPLE,"guest offered apple")
	room.bag.send("offer",ONE_COIN)
	await until(func(): return room.bag.trade.get("other_ready",false),"guest confirmed first price")
	var previous: int = room.bag.trade.revision
	room.bag.send("offer",TWO_COIN)
	verify(room.bag.trade.revision > previous and not room.bag.trade.other_ready and not room.bag.trade.ready,
			"editing the price clears the guest confirmation")
	room.bag.send("confirm")
	await until(func(): return room.bag.trade.get("theirs") == APPLE_PLUS_COIN,"guest revised offer")
	verify(not room.bag.trade.ready and not room.bag.trade.other_ready and room.story.coins == AFTER_COPY and
			room.story.bag.is_empty(),"guest edit clears host confirmation and stale click did not settle")
	room.bag.send("confirm")
	await until(func(): return room.bag.trade.is_empty(),"matched final confirmations")
	verify(room.story.bag == {"apple":1} and room.story.coins == AFTER_COPY-1 and
			members[1].story.bag.is_empty() and members[1].story.coins == AFTER_EXCHANGE,"one atomic exchange")
	place(1,BY_MARA)
	await until(func(): return members[1].body.worn == "pin","guest wears purchase")
	verify(members[1].story.coins == AFTER_PIN and members[1].story.equipped == "pin","host charged the listed price")

func guest_trade() -> void:
	await until(func(): return room.actor.position.distance_to(room.forage.spots[0].stand)<NEAR,"apple fixture")
	await press()
	await until(func(): return room.story.bag == {"apple":1} and room.gather_until_ms.has("apple"),"pickup and local cooldown")
	party.inventory_action("gather","apple")
	room.bag._invite(0)
	await until(func(): return room.bag.trade.get("stage") == "open","host accepted")
	room.bag.send("offer",APPLE)
	await until(func(): return room.bag.trade.get("theirs") == ONE_COIN,"first price")
	var stale := {"id":room.bag.trade.id,"revision":room.bag.trade.revision}
	room.bag.send("confirm")
	await until(func(): return room.bag.trade.get("theirs") == TWO_COIN and room.bag.trade.other_ready,"new price")
	verify(not room.bag.trade.ready and room.story.coins == AFTER_DELIVERY and room.story.bag == {"apple":1},
			"first confirmation cannot approve the edited price")
	# The old click would complete the trade prematurely if it were accepted.
	# This edit travels behind it on the same reliable channel.
	party.trade_action("confirm",stale)
	room.bag.send("offer",APPLE_PLUS_COIN)
	await until(func(): return room.bag.trade.get("mine") == APPLE_PLUS_COIN and room.bag.trade.other_ready,
			"host confirmed revised item and Coin")
	verify(room.bag.trade.theirs == TWO_COIN and not room.bag.trade.ready,"both sides show final terms")
	room.bag.send("confirm")
	await until(func(): return room.bag.trade.is_empty(),"guest received receipt")
	verify(room.story.coins == AFTER_EXCHANGE and room.story.bag.is_empty(),"guest balance and bag after exchange")
	await until(func(): return room.actor.position.distance_to(BY_MARA)<NEAR,"Mara counter")
	room.inventory_action("buy","pin","mara")
	room.inventory_action("equip","pin")
	await until(func(): return room.worn == "pin" and room.story.equipped == "pin","wear purchase")
	verify(room.story.coins == AFTER_PIN and room.story.bag == {"pin":1},"private purchase snapshot")

func verify_public_wear() -> void:
	await until(func(): return members[1].body.worn == "pin","public accessory",GROUP_WAIT)
	verify(room.story.coins == START and room.story.bag.is_empty() and room.bag.trade.is_empty() and
			members[0].story.bag.is_empty() and members[1].story.bag.is_empty(),
			"peer sees worn pin without private bags or trade")

func leave_mid_trade() -> void:
	await verify_public_wear()
	await until(func(): return room.actor.position.distance_to(members[1].body.actor.position) <= party.TRADE_RANGE,
			"visitor near guest")
	room.bag._invite(1)
	await until(func(): return room.bag.trade.get("stage") == "open","guest accepted visitor")
	room.bag.send("offer",ONE_COIN)
	await until(func(): return room.bag.trade.get("mine") == ONE_COIN,"visitor offered gift")
	room.bag.send("confirm")
	await until(func(): return room.bag.trade.get("ready",false),"visitor confirmed gift")
	verify(not room.bag.trade.other_ready and room.story.coins == START,"gift needs both confirmations")

func late_join() -> void:
	verify(party.slot == 2 and members.size() == 3 and room.story.permit == room.story.READING,"late town state")
	verify(room.story.coins == START and members[0].body.sitting,"fresh wallet and host pose")
	await until(func(): return room.actor.position.distance_to(BY_BENCH)<NEAR,"shared bench fixture")
	await press()
	await until(func(): return room.hud.toast.text.contains("already using"),"occupied seat rejected")
	verify(not room.occupied,"no seat overlap")

func claim_chair() -> void:
	verify(party.slot == 3 and members.size() == 4,"four players")
	if role == "rejoin":
		await verify_public_wear()
		verify(not room.bag.is_open(),"new occupant inherits no pending trade")
	await until(func(): return room.actor.position.distance_to(BY_CHAIR)<NEAR,"free chair fixture")
	await press()
	await until(func(): return room.sit_amount == 1.0 and room.occupied == room.chairs[3],"chair claimed")
	if role=="fourth":
		await pad(JOY_BUTTON_X)
		await until(func(): return room.hud.panel.visible and room.town.chatting=="meal","open supper menu")
		if room.Story.Meals.guest_morning(room.story,room.world_time):
			await pad(JOY_BUTTON_DPAD_DOWN)
		var order: Vector2i = room.dining.quote(room.chairs[3])
		await pad(JOY_BUTTON_A)
		await until(func(): return room.dining.code(room.chairs[3])<0,"guest sees accepted order")
		verify(room.story.coins==START,"no charge before arrival")
		await until(func(): return room.dining.code(room.chairs[3])>0 and room.dining.bar.visible,"guest receives hot soup",GROUP_WAIT)
		verify(room.story.coins==START and room.model.dining,"guest takes a bite before payment")
		await until(func(): return room.dining.code(room.chairs[3])==0 and room.story.coins==START-StartStory.Meals.FARE.barley.price,
				"host settles soup once at completion",GROUP_WAIT)
		room.party.dine("barley",order)
		await until(func(): return "Check your seat" in room.hud.toast.text,"host refuses replay of a paid ticket")
		verify(not room.dining.bar.visible and room.sitting and room.dining.code(room.chairs[3])==0,"guest remains seated with a clear table")
		verify(room.story.satiety>room.story.Meals.START,"guest filled up")
	else:
		verify(room.dining.code(room.chairs[3])==0,"new tenant has no outstanding bill")
	await until(func(): return room.story.permit == room.story.OPEN and not members[1].body.outside,"market and doorway synced")
	verify(room.story.coins == (START-StartStory.Meals.FARE.barley.price if role=="fourth" else START) and room.story.deliveries == 0,"private dining wallet")

# Optional rendered layout review. Stand-ins here allow reproducible camera
# angles. The normal test above uses independent processes and actual sockets.
func preview() -> void:
	_open_room()
	await shot("home")
	party.menu._show_settings(party.menu.show_home)
	await shot("settings")
	party.menu.back()
	party.menu._join_screen()
	party.menu._field.clear()
	await shot("join")
	party.menu.back()
	party.port = 0
	party.host(HOST)
	await pad(JOY_BUTTON_B)
	for number in range(1,room.Party.Menu.CAPACITY):
		party.play.add_member(number,character(FIRST_PARTY[number]))
	party._count()
	await shot("party")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_F2
	room._unhandled_input(key)
	verify(party.menu.is_open(),"F2 opens party menu")
	verify(party.menu._host_address.text==party.address,"F2 shows the private address")
	party.menu._host_address.text = "Private address hidden for capture"
	await shot("pause")
	room._unhandled_input(key)
	verify(not party.menu.is_open(),"F2 resumes")
	for m in members.values():
		party.play._change_zone(m.body,true)
	room.orbit.yaw = deg_to_rad(room.STREET_YAW)
	room.hud.toast.hide()
	place(0,Vector3(6,0,2))
	place(1,Vector3(8,0,1))
	place(2,Vector3(7,0,-.8))
	place(3,Vector3(4,0,.5))
	for m in members.values():
		m.body.actor.rotation.y = room.orbit.yaw
	room.orbit._frame(1.0)
	await shot("town")
	party.shutdown()
	print(ProjectSettings.globalize_path("user://"))
	get_tree().quit(int(failed))

func shot(label: String) -> void:
	for frame in 9:
		await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	verify(image.save_png("user://"+label+".png") == OK,"saved "+label)

# Do not place the next fixture while the client is still walking through
# the door. The portal clears the server direction on arrival, but the next
# packet can still carry a forward step. The guest first has to see the cut
# and release the stick. Each launch uses its own sequence of acknowledgements.
func _door_marker() -> String:
	guest_doors += 1
	var leg := "resume" if OS.get_cmdline_user_args().has("resume") else "market"
	return "door-%s-%d"%[leg,guest_doors]

func guest_crossed(guest,condition:Callable,label:String) -> void:
	var key := _door_marker()
	await until(condition,label)
	await until(func(): return marker(key) and guest.direction.is_zero_approx() and (
			guest.body.actor.velocity.is_zero_approx()),"client released input at "+key)

func public_cross() -> void:
	var street: bool = room.outside
	await press()
	await until(func(): return room.portal.opening and room.portal.swing==1.0,"public door opens")
	verify(room.outside==street,"latch requires a forward step")
	Input.action_press(&"move_up")
	await until(func(): return not room.portal.opening or room.outside!=street,"through public door")
	Input.action_release(&"move_up")
	await get_tree().process_frame
	if not party.hosting:
		# Give the regular 30 Hz stream a chance to carry neutral input.
		await get_tree().create_timer(2./party.UPDATE_HZ).timeout
		var signal_file := FileAccess.open(signals_dir.path_join(_door_marker()),FileAccess.WRITE)
		verify(signal_file!=null,"acknowledge the guest crossing")
		if signal_file:
			signal_file.close()

func _bridge_mark(slot: int) -> Vector3:
	var x := BridgePlan.WILLOW_X+(-1.53 if slot%2==0 else 1.53)
	var z := BridgePlan.QUAY+BridgePlan.WILLOW_RUN*.5 if slot<2 else BridgePlan.SOUTH_QUAY-BridgePlan.WILLOW_RUN*.5
	return Vector3(x,BridgePlan.willow_y(z),z)

# Stand still until every process has actually rendered its network pose.
# The test host places actors directly, so its position changes a tick
# before the horses are posed. Guests still have a snapshot to receive.
func _bridge_barrier(step: String) -> void:
	var tag := "bridge-"+step+"-"
	var signal_file := FileAccess.open(signals_dir.path_join(tag+role),FileAccess.WRITE)
	if not signal_file:
		verify(false,"write bridge test marker")
		return
	signal_file.close()
	await until(func(): return ["host","guest","late","rejoin"].all(func(p): return marker(tag+p)),
			"four views of the "+step+" horses")

func ride_together() -> void:
	var stable = room.town.stable
	var paid := {}
	if party.hosting:
		room.guild.place(room,room.story,false)
		place(0,stable.tie(0)+Vector3.FORWARD*1.72)
		await until(func(): return members[2].speaker=="","guest left the breakfast table")
		for n in members:
			var peer = members[n]
			if not peer.body.outside:
				party.play._change_zone(peer.body,true)
			place(n,stable.tie(n)+Vector3.FORWARD*1.72)
			peer.story.outside = true
			# Fund just the test purchase, leaving later wallet assertions intact.
			paid[n] = peer.story.coins
			peer.story.coins += room.story.Whistle.PRICE
			party.send_market(n,"")
	await until(func(): return room.outside and room.ride.nearby(room)==party.slot and room.story.coins>=room.story.Whistle.PRICE,"find our own stall",GROUP_WAIT)
	room.orbit.yaw = 0.0
	room.exit_input = Vector2.ZERO
	await pad(JOY_BUTTON_A)
	await until(func(): return room.hud.panel.visible and room.town.chatting==room.story.Whistle.VISIT,"review horse")
	await pad(JOY_BUTTON_A)
	await until(func(): return room.story.horse==room.ride.Horse.NAMES[party.slot],"own the selected horse")
	var before: int = room.story.coins
	room.inventory_action(room.story.Whistle.BOND,room.story.horse)
	await pad(JOY_BUTTON_A)
	await until(func(): return members.size()==4 and members.values().all(func(m): return m.body.ride.mounted and m.body.ride.blend==1.0),"four simultaneous riders")
	for i in members:
		if party.hosting:
			verify(members[i].story.coins==paid[i],"one payment for "+str(i))
		verify(members[i].body.ride.index==i and stable.borrowers[i]==members[i].body and stable.posts[i].collision_layer==0,"horse belongs to player "+str(i))
	Input.action_press(&"move_up")
	await until(func(): return room.actor.position.z<stable.tie(0).z-3.7,"ride to the lane")
	Input.action_release(&"move_up")
	await until(func(): return room.actor.velocity.length()<.14,"stop at the lane")
	# Each peer must recover the height of both a moving rider and a
	# parked horse from the shared deck. Test both grades, two abreast.
	if party.hosting:
		await until(func(): return members.values().all(func(m):
			return m.body.actor.position.z<stable.tie(0).z-3.7 and m.body.actor.velocity.length()<.14 and m.direction.is_zero_approx()),
				"the whole group is clear of the stables")
		for i in members:
			place(i,_bridge_mark(i))
	await until(func(): return members.keys().all(func(i):
		return members[i].body.actor.position.distance_to(_bridge_mark(i))<.02),"arrive on Willow Bridge")
	await get_tree().physics_frame
	await get_tree().process_frame
	for i in members:
		var b = members[i].body
		verify(b.ride.rig.global_basis.y.dot(BridgePlan.bank(_bridge_mark(i)).y)>.999 and
				b.model.global_basis.y.dot(b.ride.rig.global_basis.y)>.999,"rider follows the sloping deck "+str(i))
	await _bridge_barrier("mounted")
	await pad(JOY_BUTTON_A)
	await until(func(): return not room.ride.mounted and room.ride.grace<=0.0,"land alongside our horse")
	await until(func(): return members.values().all(func(m): return not m.body.ride.mounted),"see the party dismount")
	for i in members:
		var hill := _bridge_mark(i)
		var at: Vector3 = members[i].body.actor.position
		verify(stable.posts[i].position.distance_to(hill)<NEAR and absf(at.y-BridgePlan.street_y(at))<NEAR and
				stable.horses[i].global_basis.y.dot(BridgePlan.bank(hill).y)>.999,
				"local and remote tethers sit on the bridge "+str(i))
	await _bridge_barrier("tethered")
	verify(room.story.coins==before and room.ride.index==party.slot and stable.posts[party.slot].position.distance_to(stable.tie(party.slot))>3.4,"personal tether")
	await pad(JOY_BUTTON_X)
	await until(func(): return room.ride.index<0,"return to barn")
	if party.hosting:
		await until(func(): return members.values().all(func(m): return m.body.ride.index<0),"all horses returned")
		verify(stable.borrowers.all(func(who): return who==null),"no riders left")
		place(2,Vector3(-132,0,-30))
	var guest = members[2].body
	await until(func(): return guest.actor.position.distance_to(Vector3(-132,0,-30))<.05,"owner in open pasture")
	# The whistle brings Lark alongside and can move the owner out of the
	# placement tolerance before a slower observer receives that position.
	await _bridge_barrier("pasture")
	if party.slot==2:
		await pad(JOY_BUTTON_DPAD_LEFT)
	await until(func(): return guest.ride.index==2,"guest's own whistle works after a slot swap")
	var at: Vector3 = guest.ride.tied
	await _bridge_barrier("whistle")
	if party.slot==2:
		room.orbit.yaw = 0
		Input.action_press(&"move_right")
		await until(func(): return guest.actor.position.x> -125.5,"walk with Lark")
		Input.action_release(&"move_right")
	await until(func(): return guest.ride.tied.distance_to(at)>2.8 and guest.ride.tied.distance_to(guest.actor.position)<2.1,"everyone sees Lark follow their owner")
	await _bridge_barrier("follow")
	if party.slot==2:
		await pad(JOY_BUTTON_DPAD_LEFT)
	await until(func(): return guest.ride.index<0,"all players see recall")
	await _bridge_barrier("recall")
	print("PASS four purchases, riders, individual whistles, following and recall")

func visit_ward() -> void:
	var plan = room.Shops
	var area: Vector3 = plan.ORIGINS.hospital
	if party.hosting:
		var guest = members[2]
		var visitor = guest.story
		var coins: int = visitor.coins
		for i in room.Story.Ward.STALKS:
			visitor.inventory_action("gather","lavender")
		party.send_market(2,"")
		place(2,plan.DOORS.museum+plan.LANDING)
		await guest_crossed(guest,func(): return guest.body.shop_id=="museum","visitor inside museum")
		place(2,plan.ORIGINS.museum+plan.POINTS.museum.wheel+Vector3.BACK*1.69)
		await until(func(): return visitor.ward.charted,"visitor turned wheel")
		verify(not room.story.ward.charted and is_equal_approx(guest.body.actor.position.y,plan.DECK),"private chart on gallery deck")
		place(2,plan.ORIGINS.museum+plan.EXIT+Vector3.FORWARD*1.41)
		await guest_crossed(guest,func(): return guest.body.outside,"visitor leaves the museum")
		place(2,plan.DOORS.hospital+plan.LANDING)
		await guest_crossed(guest,func(): return guest.body.shop_id=="hospital","visitor inside ward")
		place(2,area+plan.DESK+Vector3.BACK*1.53)
		await until(func(): return visitor.ward.helped,"visitor brings linen")
		verify(visitor.coins==coins+room.Story.Ward.THANKS and room.story.ward.stocked and not room.story.ward.helped,"only visitor collects Coin")
		place(2,area+plan.POINTS.hospital.nico+Vector3.BACK*1.55)
		await until(func(): return visitor.ward.memory=="ferry" and guest.speaker=="","visitor met Nico")
		await until(func(): return visitor.box_slots==20,"visitor bought a larger Item Box")
		verify(visitor.coins==coins+room.Story.Ward.THANKS-2*room.Story.Money.GOLD and room.story.box_slots==12,"one payment for duplicate Item Box requests")
		party.progress.save(party)
		var file = party.progress.Store.new()
		file.path = party.progress.store.path
		verify(file.load_game()==OK and file.shared.ward.stocked and file.shared.ward.projection=="ferry" and not file.shared.ward.introduced and file.players.values().any(func(r): return r.story.ward.memory=="ferry" and r.story.ward.helped and r.story.shop_id=="hospital"),"ward in saved town and personal record")
		place(2,area+plan.EXIT+Vector3.FORWARD*1.46)
		await guest_crossed(guest,func(): return guest.body.outside,"visitor leaves the ward")
		await get_tree().create_timer(.25).timeout
	elif role=="guest":
		await until(func(): return room.outside and room.town.nearest()=="museum","visitor at the portico")
		await public_cross()
		await until(func(): return room.shop_id=="museum" and room.shops.target(room)=="wheel","guest at the wheel")
		await press()
		await until(func(): return room.hud.sky_dial.visible,"guest sees a working dial")
		for delta in [2,-3,4]:
			for i in absi(delta):
				await pad(JOY_BUTTON_DPAD_RIGHT if delta>0 else JOY_BUTTON_DPAD_LEFT)
			await pad(JOY_BUTTON_A)
		await until(func(): return room.story.ward.charted and room.shops.target(room)=="street","guest carries a star chart")
		await public_cross()
		await until(func(): return room.outside and room.town.nearest()=="hospital","visitor at linden")
		await public_cross()
		await until(func(): return room.shop_id=="hospital" and room.shops.target(room)=="alma","guest at counter")
		await choose("alma",room.Story.Ward.DELIVERY)
		await until(func(): return room.story.ward.helped and room.shops.target(room)=="nico","guest at ward window")
		await choose("nico",room.Story.Ward.MEET)
		await until(func(): return room.story.ward.introduced and room.town.chatting=="nico","Nico replies")
		room._respond("ferry")
		await until(func(): return room.story.ward.memory=="ferry" and room.town.chatting=="nico","Nico signals the boat")
		room._respond("")
		room.inventory_action("expand","12")
		room.inventory_action("expand","12")
		await until(func(): return room.story.box_slots==20,"guest receives Item Box expansion")
		await until(func(): return room.story.ward.introduced and room.shops.target(room)=="street","guest going home")
		await public_cross()
	else:
		await until(func(): return room.story.ward.stocked and room.story.ward.projection=="ferry","shared ward",GROUP_WAIT)
		verify(not room.story.ward.helped and not room.story.ward.charted and not room.story.ward.memory,"no second reward")
	print("PASS visiting Lantern Hospital")
