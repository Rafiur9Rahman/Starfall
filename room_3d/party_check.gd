extends Node
## Run via party_check.mjs. Separate Godot processes on loopback only.
## Test fixtures move players beside interaction points on the host. All
## actions and both guest door crossings use the actual game input path.
const Scene := preload("res://room_3d/room.tscn")
const Looks := preload("res://room_3d/character_look.gd")
const HOST := "127.0.0.1"
const WAIT := 12.0
const TEST_SEED := 763291
const RAIN_HOUR := 20.75
const RESUME_HOUR := 20.35
const GROUP_WAIT := 85.0
const BY_BENCH := Vector3(4.78,0,0)
const BY_MARA := Vector3(8,0,-3.08)
const BY_TOMA := Vector3(24,0,-3.08)
const BY_MILL := Vector3(-114,0,-30)
const MILL_SIGNAL_STEP := .35
const BY_DOOR := Vector3(0,0,-4.55)
const BY_CHAIR := Vector3(1.26,0,.10)
const TRADE_OFFSET := Vector3(1.25,0,0)
const APPLE := {"item":"apple","qty":1,"coins":0}
const APPLE_PLUS_COIN := {"item":"apple","qty":1,"coins":1}
const ONE_COIN := {"item":"","qty":0,"coins":1}
const TWO_COIN := {"item":"","qty":0,"coins":2}
const NEAR := .08
const SAVE := "user://starfall_market.json"
const FIRST_PARTY := ["host","guest","late","fourth"]
const PROFILES := {
	"host":[0,"Arden"], "guest":[1,"Kai"], "late":[2,"Nia"], "fourth":[3,"Rue"],
	"visitor":[5,"Nova"],
	"rejoin":[4,"Sol"], "flow":[5,"Iris"], "full":[0,"Finn"], "invalid":[1,"Lark"],
}

var room = Scene.instantiate()
var party
var members: Dictionary
var role: String
var signals_dir: String
var failed := false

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
	if args.size() == 4 and args[3] == "resume":
		await restart(args[1].to_int())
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
	add_child(room)
	room.setup_menu()
	party = room.party
	party.port = args[1].to_int()
	members = party.play.members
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
			check_rain()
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
	var deadline := Time.get_ticks_msec()+roundi(seconds*1000)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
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
	var fixture = room.Story.new()
	fixture.act("mara","charge")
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
	# Select Low on the controller. A visit never owns this device preference.
	for i in 3:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_DPAD_UP)
	await pad(JOY_BUTTON_A)
	verify(room.town.stream.distance == 0,"controller selected low view distance")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	verify(party.hosting and room.story.coins == 5 and not room.outside,"controller hosted a fresh town")
	verify(room.look == character(role),"host kept saved character")
	party.play._change_zone(room,true)
	await pad(JOY_BUTTON_START)
	verify(party.menu.is_open(),"controller opened session menu")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	await until(func(): return get_tree().current_scene and get_tree().current_scene != room,"back to menu")
	room = get_tree().current_scene
	verify(room.party.menu.is_open() and not room.party.active,"no automatic restart")
	verify(room.town.stream.distance == 0 and room.party.menu._distance == 0,"saved device view distance")
	await pad(JOY_BUTTON_A)
	verify(not room.party.menu.is_open() and room.story.snapshot() == fixture.snapshot(),"restored previous solo progress")
	verify(room.look == character(role) and Looks.load_player() == room.look,"same character back in solo")
	verify(FileAccess.get_file_as_bytes(SAVE) == original and not FileAccess.file_exists(SAVE+".bak"),"solo save byte-for-byte unchanged")
	if not failed:
		print("PASS flow")
	get_tree().quit(int(failed))

func choose(who: String, action: String) -> void:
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
	room.world_time.weather_seed = TEST_SEED
	room.world_time.seconds = RAIN_HOUR*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	place(0,BY_BENCH)
	await press()
	await until(func(): return room.sit_amount == 1.0,"host seated")
	var start: Vector3 = room.town.walkers[0].npc.position
	print("READY host")
	await until(func(): return members.has(1) and members[1].body.outside,"guest left shop",GROUP_WAIT)
	verify(not room.outside and room.sitting,"independent shop and street")
	check_rain()
	await until(func(): return room.town.walkers[0].npc.position.distance_to(start) > .7,"walkers while host indoors")
	verify(room.town.stream.active.is_empty() and not room.town.walkers[0].model.animate_pose,
			"host simulates the street without building or posing it")
	place(1,BY_MARA)
	await until(func(): return room.story.permit == room.story.READING,"guest helped Mara")
	verify(room.story.coins == 5 and members[1].story.coins == 6,"private balances")
	await until(func(): return members.has(2),"late arrival",GROUP_WAIT)
	place(2,BY_BENCH)
	await until(func(): return members.has(3),"fourth arrival",GROUP_WAIT)
	verify_roster()
	place(3,BY_CHAIR)
	await until(func(): return members[3].body.sit_amount == 1.0,"fourth seated")
	await press()
	await until(func(): return not room.occupied,"host standing")
	party.play._change_zone(room,true)
	place(0,BY_TOMA)
	await choose("toma","copy")
	verify(room.story.coins == 3,"host paid for copy")
	await until(func(): return members[1].story.carrying_roll,"guest opened stall and bought roll")
	verify(room.town.bakery_open.visible and not room.story.carrying_roll,"shared stall and individual orders")
	place(1,BY_TOMA)
	await until(func(): return members[1].story.deliveries == 1,"guest delivered")
	verify(members[1].story.coins == 7 and room.story.coins == 3,"no shared tip")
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
	print("FREE slot")
	# Keep the original seated disconnection test. A second visitor to P4
	# quits after confirming a gift that the guest has not yet confirmed.
	await until(func(): return members.has(3),"trading visitor",GROUP_WAIT)
	verify_roster("visitor")
	place(3,members[1].body.actor.position+TRADE_OFFSET)
	await until(func(): return not members.has(3),"trading visitor left",GROUP_WAIT)
	verify(not party.trades.busy(1) and not party.trades.busy(3) and members[1].story.coins == 3,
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

func restart(port: int) -> void:
	var original := "guest" if role == "duplicate" else role
	var profile := signals_dir.get_base_dir().path_join(original)
	if not PROFILES.has(original) or not ProjectSettings.globalize_path(SAVE).begins_with(profile+"/") or (
			not FileAccess.file_exists(Looks.FILE) or FileAccess.file_exists(SAVE)):
		verify(false,"expected the previous isolated co-op profile")
		return
	add_child(room)
	room.setup_menu()
	party = room.party
	party.port = port
	members = party.play.members
	await get_tree().physics_frame
	if role == "host":
		verify(party.menu._has_world,"continue hosting available")
		party.host(HOST)
		verify(party.hosting and room.outside and room.story.bag == {"apple":1} and room.story.coins == 2,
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
			verify(party.slot == 2 and room.story.coins == 3 and room.story.bag == {"pin":1} and
					room.story.equipped == "pin" and room.story.deliveries == 1 and not room.outside,
					"returning renamed player retains the correct bag and deliveries in P3")
			verify(room.gather_until_ms.has("lavender"),"rejoined with active gather timer")
		else:
			verify(party.slot == (1 if role == "late" else 3) and room.story.coins == 5 and
					room.story.bag.is_empty() and not room.occupied,"own wallet and no stuck seat")
	verify(room.story.permit == room.story.OPEN and room.town.bakery_open.visible,"restored shared town")
	check_rain()
	print("READY ",role)
	if role == "host":
		await until(func(): return marker("resumed"),"all players returned",GROUP_WAIT)
		verify(members.size() == 4 and members[2].body.worn == "pin" and members[2].body.look.name == "River",
				"four rejoined with restored equipment and new name")
		# Quit directly this time. The runner checks the final save on disk
		# after the host process exits, covering window close as well as Leave.
		room.world_time.day = 2
	else:
		await until(func(): return not party.active,"reopened host ended",GROUP_WAIT)
	verify(not FileAccess.file_exists(SAVE),"still separate from solo")
	if not failed:
		print("PASS ",role)
	get_tree().quit(int(failed))

func cross(street: bool) -> void:
	await until(func(): return room.passage.in_reach(room) and room.passage.amount == 0.0,"reachable door")
	await press()
	await until(func(): return room.passage.amount == 1.0,"door opened")
	Input.action_press(&"move_up")
	await until(func(): return room.outside == street,"walked through doorway")
	Input.action_release(&"move_up")
	await get_tree().create_timer(.28).timeout

func explore() -> void:
	verify(party.slot == 1 and members[0].body.occupied == room.chairs.back(),"replicated host seat")
	room.set_view_distance(0,false)
	# Exercise the regular correction while a friend is moving.
	room.world_time.seconds = 0.0
	room.orbit.desired_distance = 16.0
	room.orbit.yaw = -PI*.5
	Input.action_press(&"move_up")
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
	verify(not members[0].body.visible and room.hud.minimap.visible,"other side hidden")
	var start: Vector3 = room.town.walkers[0].npc.position
	await until(func(): return room.town.walkers[0].npc.position.distance_to(start)>.1,"replicated walkers")
	await until(func(): return room.actor.position.distance_to(BY_MARA)<NEAR,"Mara fixture")
	# Bypass the menu filters. These reliable requests reach the host before
	# the following conversation and must both fail despite enough money.
	party.inventory_action("buy","journal","toma")
	party.inventory_action("gather","apple")
	await choose("mara","charge")
	await until(func(): return room.story.coins == 6 and room.story.permit == room.story.READING,"accepted tip")
	verify(room.story.bag.is_empty() and room.gather_until_ms.is_empty(),"wrong vendor and distant pickup denied")
	print("READY guest")
	await until(func(): return room.story.permit == room.story.FILED and members[0].body.visible,"host files permit",GROUP_WAIT)
	verify(members.size() == FIRST_PARTY.size(),"guest saw both later arrivals")
	verify_roster()
	verify(room.town.stream.distance == 0 and room.town.stream.loaded_count > 0,"individual guest streaming")
	verify(room.hud.minimap._party.has(0) and room.story.coins == 6,"host on map with separate wallet")
	await choose("mara","open")
	await until(func(): return room.town.bakery_open.visible,"stall opened")
	await choose("mara","buy")
	await until(func(): return room.actor.position.distance_to(BY_TOMA)<NEAR,"Toma fixture")
	verify(room.story.coins == 4 and room.story.carrying_roll,"guest bought roll")
	await choose("toma","deliver")
	await until(func(): return room.story.coins == 7 and room.story.deliveries == 1,"guest delivery")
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
	verify(room.story.coins == 3 and room.story.bag == {"pin":1} and not room.bag.is_open(),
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
	verify(not room.bag.trade.ready and not room.bag.trade.other_ready and room.story.coins == 3 and
			room.story.bag.is_empty(),"guest edit clears host confirmation and stale click did not settle")
	room.bag.send("confirm")
	await until(func(): return room.bag.trade.is_empty(),"matched final confirmations")
	verify(room.story.bag == {"apple":1} and room.story.coins == 2 and
			members[1].story.bag.is_empty() and members[1].story.coins == 8,"one atomic exchange")
	place(1,BY_MARA)
	await until(func(): return members[1].body.worn == "pin","guest wears purchase")
	verify(members[1].story.coins == 3 and members[1].story.equipped == "pin","host charged the listed price")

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
	verify(not room.bag.trade.ready and room.story.coins == 7 and room.story.bag == {"apple":1},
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
	verify(room.story.coins == 8 and room.story.bag.is_empty(),"guest balance and bag after exchange")
	await until(func(): return room.actor.position.distance_to(BY_MARA)<NEAR,"Mara counter")
	room.inventory_action("buy","pin","mara")
	room.inventory_action("equip","pin")
	await until(func(): return room.worn == "pin" and room.story.equipped == "pin","wear purchase")
	verify(room.story.coins == 3 and room.story.bag == {"pin":1},"private purchase snapshot")

func verify_public_wear() -> void:
	await until(func(): return members[1].body.worn == "pin","public accessory",GROUP_WAIT)
	verify(room.story.coins == 5 and room.story.bag.is_empty() and room.bag.trade.is_empty() and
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
	verify(not room.bag.trade.other_ready and room.story.coins == 5,"gift needs both confirmations")

func late_join() -> void:
	verify(party.slot == 2 and members.size() == 3 and room.story.permit == room.story.READING,"late town state")
	verify(room.story.coins == 5 and members[0].body.sitting,"fresh wallet and host pose")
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
	await until(func(): return room.sit_amount == 1.0 and room.occupied == room.chairs[1],"chair claimed")
	await until(func(): return room.story.permit == room.story.OPEN and not members[1].body.outside,"market and doorway synced")
	verify(room.story.coins == 5 and room.story.deliveries == 0,"fresh wallet for visitor")

# Optional rendered layout review. Stand-ins here allow reproducible camera
# angles. The normal test above uses independent processes and actual sockets.
func preview() -> void:
	add_child(room)
	room.setup_menu()
	party = room.party
	members = party.play.members
	await shot("home")
	party.menu._show_settings(party.menu.show_home)
	await shot("settings")
	party.menu.back()
	party.menu._join_screen()
	await shot("join")
	party.menu.back()
	party.port = 0
	party.host(HOST)
	for number in range(1,room.Party.Menu.CAPACITY):
		party.play.add_member(number,character(FIRST_PARTY[number]))
	party._count()
	await shot("party")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_F2
	room._unhandled_input(key)
	verify(party.menu.is_open(),"F2 opens party menu")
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
