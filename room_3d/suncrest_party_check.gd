extends "res://room_3d/party_check.gd"
## Four independent Godot processes on loopback. The server arranges the
## starting positions. Movement and interactions come from the clients.
const Road := BridgePlan.Suncrest
const Flour := StartStory.Flour
const HILL := -944.
const SHORE := Road.POOL.x+Road.POOL_SIZE.x*.5
const RALLY := 150.
const POSITIONS := [BY_MARA,Road.COURT,Road.BANK,AT_BARRIER]
const Kingdom := BridgePlan.Region
# Keep the courier above the wheat while the other three visit the west,
# mountain and island. Keys are identities, independent of their next slot.
const SQUARES := {"host":"Mossbell","late":"Cairnwatch","fourth":"Driftlight"}
const APPROACH := 8.
const MIN_WALK := 3.2
const BRAKE_WAIT := .45
const MOUNTAIN_TO_ISLAND := 1900.
const MIN_BEARING := 500.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [3,4] or not args[2].contains("starfall-party-"):
		room.free()
		get_tree().quit(2)
		return
	role = args[0]
	signals_dir = args[2]
	var profile := signals_dir.get_base_dir().path_join(role)
	var stage := args[3] if args.size()==4 else ""
	if role not in FIRST_PARTY or not ProjectSettings.globalize_path(SAVE).replace("\\","/").begins_with(profile+"/") or (
			FileAccess.file_exists(SAVE) or FileAccess.file_exists(Looks.FILE)==stage.is_empty()):
		room.free()
		verify(false,"expected isolated profile at "+stage)
		return
	if stage=="":
		verify(Looks.save(character(role))==OK,"test profile")
	add_child(room)
	room.setup_menu()
	party = room.party
	party.port = args[1].to_int()
	members = party.play.members
	room.set_view_distance(0,false)
	await get_tree().physics_frame
	if role=="host":
		party.host(HOST)
		verify(party.hosting,"start hosted visit")
	else:
		party.join(HOST)
		await until(func(): return party.active and members.has(0) and members[0].received,"admission")
	if stage.is_empty():
		await pad(JOY_BUTTON_B)
		await until(func(): return room.story.evening.origin==Evening.LATER,"deferred register")
	elif role=="guest":
		_courier(stage)
		await until(func(): return room.atlas.routes.label=="Sleeping Stag","guest's return route")
	else:
		verify(room.story.evening.beacon and room.story.flour.stage==Flour.Stage.OFFERED,"other traveller's record")
	if stage=="return" and role in SQUARES:
		await until(func():return _in_square(role),role+" restored in "+SQUARES[role])
	print("READY ",role)
	if role=="host":
		if stage=="return":
			await _pay()
		else:
			await _split()
	elif stage=="return":
		if role=="guest":
			await _reception()
		await until(func(): return not party.active,"last shutdown",RALLY)
	elif stage=="reconnect":
		await until(func(): return not party.active,"saved with parcel",RALLY)
	else:
		await _client()
	verify(not FileAccess.file_exists(SAVE),"solo profile untouched")
	if not failed:
		print("PASS ",role)
	get_tree().quit(int(failed))

func _box() -> Dictionary:
	var goods := {}
	for id in StartStory.Goods.ITEMS.keys().slice(0,StartStory.Goods.BASE_SPACE):
		goods[id] = StartStory.Goods.STACK_LIMIT
	return goods

func _courier(stage: String) -> void:
	var p: Vector3 = room.actor.position
	verify(party.slot==(1 if stage=="reconnect" else 3) and room.outside and absf(p.z-HILL)<1.6,
			"right visitor and position "+stage+" "+str(p))
	verify(absf(p.y-Road.height(p.z))<NEAR,"loaded on the hillside")
	verify(room.story.flour.carrying() and room.story.flour.slice=="middle" and room.story.evening.beacon,
			"parcel, bread choice and public beacon")
	verify(room.story.bag==_box() and room.story.coins==0 and room.story.horse=="Lark","private inventory after "+stage)

func _split() -> void:
	await until(func(): return marker("split"),"four connected",RALLY)
	verify_roster()
	room.world_time.weather_seed = TEST_SEED
	room.world_time.seconds = RAIN_HOUR*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	var courier = members[1]
	courier.story.bag = _box()
	courier.story.horse = "Lark"
	courier.story.coins = 0
	members[3].story.evening.choose(members[3].story,Evening.ADVENTURER)
	for i in 4:
		var body = members[i].body
		party.play._change_zone(body,true)
		members[i].story.outside = true
		var where = POSITIONS[i]
		place(i,Road.ground(where) if where is Vector2 else where)
		party.send_market(i,"")
	await until(func(): return marker("late") and marker("fourth") and marker("parcel"),"split party",RALLY)
	check_rain()
	var bank: Vector3 = members[2].body.actor.position
	verify(bank.x>=SHORE+room.FOOT_RADIUS-.01 and bank.x<SHORE+room.FOOT_RADIUS+.18,
			"unloaded pond holds the guest on shore")
	verify(members[3].body.actor.position.z<Road.MOUTH.y-2 and room.story.evening.beacon,
			"guest lit the lamp and crossed the old boundary")
	verify(room.town.stream.settled() and not is_instance_valid(room.town.valley.windmill.mill) and
			not room.atlas.routes.goal.is_finite(),"host stayed in the capital without remote scenery or pins")
	verify(courier.story.flour.carrying() and courier.story.coins==0 and courier.story.bag==_box(),
			"one private parcel, no remote payment")
	for i in [0,2,3]:
		verify(members[i].story.flour.stage==Flour.Stage.OFFERED and members[i].story.coins==START,
				"no progress or reward leak to slot "+str(i))
	# Replay after leaving the oven, including a stale conversation.
	courier.speaker = "bess"
	party.play.answer(1,Flour.TAKE)
	courier.speaker = "desk"
	party.play.answer(1,Flour.GIVE)
	verify(courier.story.flour.carrying() and courier.story.coins==0,"reject answers far from either speaker")
	for number in [0,2,3]:
		var identifier:String = FIRST_PARTY[number]
		place(number,_corner_start(identifier))
	await _square_walk()
	await until(func():return marker("Cairnwatch") and marker("Driftlight"),"three distant towns",RALLY)
	verify(members[2].body.actor.position.distance_to(members[3].body.actor.position)>MOUNTAIN_TO_ISLAND
			and courier.story.flour.carrying() and absf(courier.body.actor.position.z-HILL)<1.6,
			"simultaneous visitors in Mossbell, Suncrest, Cairnwatch and Driftlight")
	_signal("drop")
	await until(func(): return not members.has(1),"courier left")
	print("FREE slot")
	await until(func(): return marker("restart") and members.has(1),"courier returned",RALLY)
	verify(members[1].story.flour.carrying() and members.size()==4,"rejoin with sack")
	party.leave()
	await until(func(): return not party.active,"host checkpoint")

func _signal(key: String) -> void:
	var file := FileAccess.open(signals_dir.path_join(key),FileAccess.WRITE)
	file.close()

func _client() -> void:
	await until(func(): return room.outside and room.town.raining and room.world_time.weather_seed==TEST_SEED,
			"joined the rainy road",RALLY)
	check_rain()
	room.orbit.pan_time = room.orbit.PAN_TIME
	room.orbit.yaw = 0.
	if role=="guest":
		await until(func(): return room.town.nearest()=="bess" and room.story.bag==_box(),"full bag at oven")
		await choose("bess","middle")
		await until(func(): return room.story.flour.slice=="middle","private slice")
		await choose("bess",Flour.TAKE)
		await until(func(): return room.story.flour.carrying(),"flour offered to P2")
		party.respond(Flour.TAKE)
		party.respond(Flour.GIVE)
		await until(func(): return room.story.evening.beacon,"lamp visible in Suncrest")
		# The lamp update can beat the guest's scenery queue. The host
		# has no village mesh to wait for while it stays in the capital.
		var windmill = room.town.valley.windmill
		await until(func(): return room.town.stream.settled() and is_instance_valid(windmill.mill),
				"load the guest's Suncrest mill",RALLY)
		if failed:
			return
		verify(room.town.speakers.bess.umbrella.open and windmill.mill.is_visible_in_tree() and
				not windmill.skyline.visible,"Bess and the local mill replace the skyline in rain")
		Input.action_press(&"move_down")
		await until(func(): return room.actor.position.z>=HILL,"walk downhill",25.)
		Input.action_release(&"move_down")
		await get_tree().create_timer(.52).timeout
		_courier("reconnect")
		_signal("parcel")
		await until(func(): return marker("drop"),"drop with parcel",RALLY)
		party.leave()
	elif role=="late":
		Input.action_press(&"move_left")
		await until(func(): return room.actor.position.x<=SHORE+room.FOOT_RADIUS+.09,"pond collision")
		await get_tree().create_timer(.36).timeout
		Input.action_release(&"move_left")
		verify(room.actor.position.x>=SHORE+room.FOOT_RADIUS-.01 and room.town.district()=="Quiet Bank","client stays dry")
		_signal("late")
	else:
		await until(func(): return room.town.nearest()=="bridge" and room.story.evening.pinned==Evening.WATCH,"watch at span")
		await choose("bridge",Evening.LIGHT)
		await until(func(): return room.story.evening.beacon,"wick")
		Input.action_press(&"move_up")
		await until(func(): return room.actor.position.z<Road.MOUTH.y-3.,"walk onto bridge")
		Input.action_release(&"move_up")
		_signal("fourth")
	if role in SQUARES:
		await _square_walk()
	await until(func(): return not party.active,"shutdown",RALLY)

func _corner_start(identifier:String) -> Vector3:
	return Kingdom.ground(Kingdom.PLACES[SQUARES[identifier]]+Vector2.LEFT*APPROACH)

func _in_square(identifier:String) -> bool:
	var p:Vector3 = room.actor.position
	var start := _corner_start(identifier)
	return room.outside and room.town.district()==SQUARES[identifier] and p.x>=start.x+MIN_WALK-NEAR and (
			absf(p.z-start.z)<NEAR and absf(p.y-BridgePlan.street_y(p))<NEAR)

func _square_walk() -> void:
	var square:String = SQUARES[role]
	var start := _corner_start(role)
	await until(func():return room.actor.position.distance_to(start)<NEAR,"arrival at "+square,RALLY)
	room.orbit.pan_time = room.orbit.PAN_TIME
	room.orbit.yaw = 0.
	Input.action_press(&"move_right")
	await until(func():return room.actor.position.x>start.x+MIN_WALK,"walk across "+square)
	Input.action_release(&"move_right")
	await get_tree().create_timer(BRAKE_WAIT).timeout
	await until(func():return room.town.stream.settled(),"local scenery at "+square)
	verify(_in_square(role) and room._free(room.actor.position),"walk on level paving at "+square)
	verify(room.atlas.mark(Kingdom.TIDE,"Tideglass") and room.atlas.routes.meters>MIN_BEARING,
			"take a distant bearing at "+square)
	room.atlas.routes.clear()
	_signal(square)

func _pay() -> void:
	await until(func(): return marker("return") and members.size()==4,"second full party",RALLY)
	var guest = members[3]
	verify(guest.story.flour.carrying() and guest.story.coins==0 and guest.story.horse=="Lark" and
			not members[1].story.flour.carrying(),"slot swap keeps the sack with its owner")
	place(3,BY_DOOR)
	await until(func(): return not guest.body.outside,"guest entered the Sleeping Stag")
	place(3,COUNTER)
	await until(func(): return marker("paid"),"confirmed one payment")
	verify(guest.story.flour.stage==Flour.Stage.PAID and guest.story.coins==Flour.PAY and
			guest.story.bag==_box() and room.story.coins==START,"host and guest agree on one payment")
	party.leave()
	await until(func(): return not party.active,"final checkpoint")

func _reception() -> void:
	await until(func(): return room.actor.position.distance_to(BY_DOOR)<NEAR,"resume then reach front step",RALLY)
	room.orbit.yaw = 0
	await cross(false)
	await until(func(): return room.lodge.target(room,room.story)=="desk","guest at desk")
	for attempt in 2:
		await press()
		await until(func(): return room.lodge.focus=="desk","desk conversation")
		room._respond(Flour.GIVE)
		party.respond(Flour.GIVE)
		await until(func(): return room.story.flour.stage==Flour.Stage.PAID,"receipt")
		await get_tree().create_timer(.35).timeout
		verify(room.story.coins==Flour.PAY and room.story.bag==_box(),"no repeat reward")
	_signal("paid")
