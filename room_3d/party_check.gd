extends Node
## Run via party_check.mjs. Separate Godot processes on loopback only.
## Test fixtures move players beside interaction points on the host. All
## actions and both guest door crossings use the actual game input path.
const Scene := preload("res://room_3d/room.tscn")
const HOST := "127.0.0.1"
const WAIT := 12.0
const GROUP_WAIT := 85.0
const BY_BENCH := Vector3(4.78,0,0)
const BY_MARA := Vector3(8,0,-3.08)
const BY_TOMA := Vector3(24,0,-3.08)
const BY_MILL := Vector3(-114,0,-30)
const MILL_SIGNAL_STEP := .35
const BY_DOOR := Vector3(0,0,-4.55)
const BY_CHAIR := Vector3(1.26,0,.10)
const NEAR := .08
const SAVE := "user://starfall_market.json"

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
	if args.size() != 3 or not args[2].contains("starfall-party-"):
		print("Use node room_3d/party_check.mjs")
		get_tree().quit(2)
		return
	role = args[0]
	signals_dir = args[2]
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
	if role == "host":
		await serve()
	else:
		party.join(HOST)
		if role == "full":
			await until(func(): return party.failure == party.FULL and party._peer == null,"full game message")
			verify(not party.active and members.is_empty(),"no fifth player")
		else:
			await until(func(): return party.active and members.has(0) and members[0].received,"join and receive frame")
			match role:
				"guest": await explore()
				"late": await late_join()
				"fourth", "rejoin": await claim_chair()
			if role != "guest":
				print("READY ",role)
			if role == "fourth":
				await until(func(): return marker("drop"),"leave signal",GROUP_WAIT)
				party.leave()
				await until(func(): return not party.active,"leave game")
			else:
				await until(func(): return not party.active,"host disconnect",GROUP_WAIT)
				verify(get_tree().get_meta(party.RETURN_MESSAGE,"") == party.ENDED,"reason for disconnect")
	verify(not FileAccess.file_exists(SAVE) and room.save_path.is_empty(),"solo save untouched")
	if not failed:
		print("PASS ",role)
	get_tree().quit(int(failed))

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
	# Never create a fixture unless this is the harness's private profile.
	var profile := signals_dir.get_base_dir().path_join("flow")
	if not ProjectSettings.globalize_path(SAVE).begins_with(profile+"/") or FileAccess.file_exists(SAVE):
		verify(false,"missing clean test profile")
		return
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
	place(0,BY_BENCH)
	await press()
	await until(func(): return room.sit_amount == 1.0,"host seated")
	var start: Vector3 = room.town.walkers[0].npc.position
	print("READY host")
	await until(func(): return members.has(1) and members[1].body.outside,"guest left shop",GROUP_WAIT)
	verify(not room.outside and room.sitting,"independent shop and street")
	await until(func(): return room.town.walkers[0].npc.position.distance_to(start) > .7,"walkers while host indoors")
	verify(room.town.stream.active.is_empty() and not room.town.walkers[0].model.animate_pose,
			"host simulates the street without building or posing it")
	place(1,BY_MARA)
	await until(func(): return room.story.permit == room.story.READING,"guest helped Mara")
	verify(room.story.coins == 5 and members[1].story.coins == 6,"private balances")
	await until(func(): return members.has(2),"late arrival",GROUP_WAIT)
	place(2,BY_BENCH)
	await until(func(): return members.has(3),"fourth arrival",GROUP_WAIT)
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
	place(1,BY_DOOR)
	await until(func(): return not members[1].body.outside,"guest returned home")
	await until(func(): return not members.has(3),"fourth left",GROUP_WAIT)
	verify(members.size() == 3,"freed exactly one slot")
	print("FREE slot")
	await until(func(): return members.has(3),"slot reused",GROUP_WAIT)
	place(3,BY_CHAIR)
	await until(func(): return marker("finish"),"finished",GROUP_WAIT)
	verify(members.size() == 4 and members[3].body.sitting,"new player took vacated chair")
	party.leave()
	await until(func(): return not party.active,"host ended")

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
	verify(not members[0].body.visible and room.hud.minimap.visible,"other side hidden")
	var start: Vector3 = room.town.walkers[0].npc.position
	await until(func(): return room.town.walkers[0].npc.position.distance_to(start)>.1,"replicated walkers")
	await until(func(): return room.actor.position.distance_to(BY_MARA)<NEAR,"Mara fixture")
	await choose("mara","charge")
	await until(func(): return room.story.coins == 6 and room.story.permit == room.story.READING,"accepted tip")
	print("READY guest")
	await until(func(): return room.story.permit == room.story.FILED and members[0].body.visible,"host files permit",GROUP_WAIT)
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
	await until(func(): return room.actor.position.distance_to(BY_DOOR)<NEAR,"return fixture",GROUP_WAIT)
	await cross(false)
	verify(members[2].body.visible and room.orbit.desired_distance == 16.0,"reunited with zoom intact")

func late_join() -> void:
	verify(party.slot == 2 and members.size() == 3 and room.story.permit == room.story.READING,"late town state")
	verify(room.story.coins == 5 and members[0].body.sitting,"fresh wallet and host pose")
	await until(func(): return room.actor.position.distance_to(BY_BENCH)<NEAR,"shared bench fixture")
	await press()
	await until(func(): return room.hud.toast.text.contains("already using"),"occupied seat rejected")
	verify(not room.occupied,"no seat overlap")

func claim_chair() -> void:
	verify(party.slot == 3 and members.size() == 4,"four players")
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
		party.play.add_member(number)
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
