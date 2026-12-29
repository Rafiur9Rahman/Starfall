extends "party_check.gd"
## Four independent game processes. The fixture sets locations and skips
## distant travel time. Peers see only network frames and use real input.
const Table := preload("res://room_3d/life_timetable.gd")
const Talk := preload("res://room_3d/life_talk.gd")
const Watch := preload("res://room_3d/life_watch.gd")
# The title menu defers this dependency until the player opens a page.
const RoadBook := preload("res://room_3d/life_book.gd")
const Plan := Table.Plan
const Diary := Table.Diary
const Paths := Table.Paths
const K := Paths.K
const RUE := Plan.POST
const H := Plan.H
const RALLY := 190.
const SEED := 713
const DESK := Paths.INK+Vector2.DOWN*1.32
const OVEN := Paths.LETTERS+Vector2.LEFT*1.28
const DISTANCES := {"host":0,"guest":2,"late":1,"fourth":2}
const BEGIN := 7.45*H
const BISCUIT := 9.2*H
const BETWEEN := 13.85*H
const PREPARE := 79.
const TICK := 1./60.
# Up to eight physics steps may be presented together after a slow frame.
const WALK_STEP_LIMIT := .68
var life
var scene_id := ""
var sky:Plan.Day
var before := {}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [3,4] or not args[2].contains("starfall-party-"):
		get_tree().quit(2)
		return
	role = args[0]
	signals_dir = args[2]
	var profile := signals_dir.get_base_dir().path_join(role)
	scene_id = args[3] if args.size()==4 else ""
	if role not in FIRST_PARTY or not ProjectSettings.globalize_path(SAVE).replace("\\","/").begins_with(profile+"/") or (
			FileAccess.file_exists(SAVE) or FileAccess.file_exists(Looks.FILE)==scene_id.is_empty()):
		verify(false,"expected isolated profile at "+scene_id)
		return
	if scene_id.is_empty():
		verify(Looks.save(character(role))==OK,"test profile")
	_open_room()
	party.port = args[1].to_int()
	life = room.living
	sky = room.world_time
	room.set_view_distance(DISTANCES[role],false)
	await get_tree().physics_frame
	if role=="host":
		if scene_id:
			before = JSON.parse_string(FileAccess.get_file_as_string(party.progress.store.path))
		party.host(HOST)
		verify(party.hosting,"host opened")
		if scene_id:
			_resumed()
	else:
		# Open the returning guests' menus while the saved world is closed.
		# Their loading time must not consume the unseen part of Rue's trip.
		if scene_id in ["oven","friends"]:
			print("LOADED ",role)
			await until(func(): return marker(scene_id+"-join-"+role),"invitation to "+scene_id,GROUP_WAIT)
			if failed:
				return
		party.join(HOST)
		await until(func(): return party.active and members.has(0) and members[0].received,"admission",GROUP_WAIT)
	if scene_id.is_empty():
		await pad(JOY_BUTTON_B)
		await until(func(): return room.story.evening.origin==Evening.LATER,"deferred register")
	else:
		_verify_owner()
	print("READY ",role)
	await _sessions()
	await until(func(): return not party.active,"shutdown",RALLY)
	verify(not FileAccess.file_exists(SAVE),"solo profile untouched")
	if not failed:
		print("PASS ",role)
	get_tree().quit(int(failed))

func _sessions() -> void:
	if role=="host":
		match scene_id:
			"": await _depart()
			"oven": await _receive()
			"friends": await _friends()
		party.leave()
	elif scene_id=="":
		await _morning()
	elif scene_id=="oven":
		await _afternoon()

func _signal(key:String) -> void:
	var file := FileAccess.open(signals_dir.path_join(key),FileAccess.WRITE)
	file.close()

func _all(key:String) -> bool:
	return marker("guest-"+key) and marker("late-"+key) and marker("fourth-"+key)

func _point(slot:int,p:Vector2) -> void:
	var body = members[slot].body
	if not body.outside:
		party.play._change_zone(body,true)
		members[slot].story.outside = true
	place(slot,BridgePlan.base(p))

func _time(at:float) -> void:
	sky.day = floori(at/Plan.D)+1
	sky.seconds = fposmod(at,Plan.D)
	life.tick(TICK)
	party._sync_in = 0.
	room.refresh_weather()

func _memory() -> Dictionary:
	return room.story.memories.get_contact(RUE)

func _can_talk(id:String) -> bool:
	return room.outside and room.town.neighbour_at(room.actor.position)==id

func _same_person() -> bool:
	return life.actors.has(RUE) and life.actors.rue.npc==room.town.locals.rue.npc

func _resumed() -> void:
	var at:float = (before.world.day-1)*Plan.D+before.world.seconds
	verify(absf(sky.elapsed_seconds()-at)<.001 and absf(life.table.now-at)<.001,
			"closing the world pauses the clock, including while clients load")
	var d:Diary = life.table.people.rue
	var replay := Diary.new(RUE,life.lines,at)
	verify(replay.restore(before.living.rue) and d.at(at).distance_to(replay.at(at))<.01 and
			absf(d.due-replay.due)<.001 and d.wages==replay.wages and d.money==replay.money,
			"one frozen timetable at restart")
	if scene_id=="oven":
		verify(d.stage==Diary.OUT and d.wages==0,"still walking, letters not yet delivered")
	print("LIFE restart on day ",sky.day," at ",Plan.stamp(at)," ",d.stage," wages ",d.wages)

func _depart() -> void:
	await until(func(): return marker("morning"),"connected in the lodge",RALLY)
	verify_roster()
	sky.day = 1
	sky.weather_seed = SEED
	sky.seconds = BEGIN
	life.start({})
	for i in 4:
		_point(i,DESK if i in [1,2] else Paths.INK+Vector2.DOWN*(4.+i))
		party.send_market(i,"")
	_time(BEGIN)
	await until(func(): return _all("desk"),"both introductions and the promise",RALLY)
	verify(_same_person() and life.actors.rue.npc.is_visible_in_tree() and
			members[1].story.memories.contacts.rue.promise==1 and
			members[2].story.memories.contacts.rue.promise==0 and room.story.memories.contacts.is_empty(),
			"all four see the same courier and keep different introductions")
	var d:Diary = life.table.people.rue
	_time(d.due-Plan.Day.SPEED)
	await until(func(): return _all("walk"),"clients saw the first steps",RALLY)
	verify(d.stage==Diary.DEPART and d.wages==0,"on his way through the capital")
	_point(0,K.MOSS)
	_point(2,K.CAIRN)
	_point(3,K.DRIFT)
	_time(BISCUIT)
	_point(1,Plan.JOBS.kip.work+Vector2.RIGHT*1.22)
	await until(func(): return marker("introduced"),"the shepherd knows a name")
	_point(1,Watch.SPOT)
	await until(func(): return marker("taken"),"private tray response",GROUP_WAIT)
	verify(room.town.visitors.size()==4 and not life.actors.has(RUE) and not room.town.locals.rue.npc.visible,
			"everyone left the capital and the post is out of sight")
	var remote = life.actors.kip
	verify(not remote.prepared and not remote.npc.visible and life.actors.senn.npc.collision_layer!=0,
			"host keeps a body but no costume for guest-only traffic")
	var record:Dictionary = members[1].story.memories.incident
	verify(record.seen.get("kip")==Watch.Memory.NAME and not Watch.informed(record,"senn"),
			"only a witness knows before lunch")
	var key:String = party.progress._identities[1]
	_signal("leave")
	await until(func(): return not members.has(1),"disconnect while the courier is away",GROUP_WAIT)
	print("FREE slot")
	_time(BETWEEN)
	var absent = party.progress.store.players[key].story
	verify(absent.memories.incident.source=="kip" and absent.memories.incident.evidence==Watch.Memory.NAME,
			"Kip met Senn while the guest was offline")
	verify(not absent.memories.contacts.kip.has("missed") and absent.memories.contacts.kip.promise==1 and
			absent.memories.contacts.rue.promise==1,"the lunch and report happened, both personal invitations remain")
	verify(d.stage==Diary.OUT and d.at(BETWEEN).distance_to(Paths.Layout.base(Paths.INK))>500. and
			d.wages==0 and not life.actors.has(RUE),"the unseen route progressed on the host clock")
	for number in members:
		verify(members[number].story.memories.incident.is_empty(),"no incident leak")
	print("LIFE spread Mossbell, Suncrest, Cairnwatch, Driftlight. Offline report heard at ",
			Plan.stamp(absent.memories.incident.told))
	await until(func(): return marker("save-road"),"save half way")

func _morning() -> void:
	await until(func(): return room.outside and _same_person() and life.actors.rue.npc.is_visible_in_tree(),
			"courier at work",RALLY)
	verify(room.town.stream.distance==DISTANCES[role],"individual view distance")
	if role in ["guest","late"]:
		await until(func(): return _can_talk(RUE),"close enough for a local conversation")
		await choose(RUE,Talk.NAME)
		await until(func(): return _memory().named,"private greeting")
		party.respond(Talk.NAME)
		if role=="guest":
			await choose(RUE,Talk.PROMISE)
			await until(func(): return _memory().promise==1,"promise round one")
			party.respond(Talk.PROMISE)
		verify(_memory().days==1 and not _memory().kept,"duplicate line cannot create a friend")
	else:
		verify(room.story.memories.contacts.is_empty(),"no introduction by proximity")
	_signal(role+"-desk")
	await until(func(): return _same_person() and life.actors.rue.stage==Diary.DEPART,
			"departure on foot",GROUP_WAIT)
	var source:Vector3 = life.actors.rue.npc.position
	await until(func(): return life.actors.rue.npc.position.distance_to(source)>1.2,"the first metre")
	_signal(role+"-walk")
	if role=="guest":
		await until(func(): return _can_talk(Plan.SHEPHERD) and not life.actors.has(RUE),"Kip by the tin")
		await choose(Plan.SHEPHERD,Talk.NAME)
		await until(func(): return room.story.memories.get_contact(Plan.SHEPHERD).named,"Kip introduction")
		await choose(Plan.SHEPHERD,Talk.PROMISE)
		await until(func(): return room.story.memories.get_contact(Plan.SHEPHERD).promise==1,"agree to meet at lunch")
		_signal("introduced")
		await until(func(): return _can_talk(Watch.TRAY),"tray in reach")
		await choose(Watch.TRAY,Watch.TAKE)
		await until(func(): return room.story.bag.get(Watch.ITEM)==1,"unpaid biscuit")
		party.respond(Watch.TAKE)
		verify(room.story.coins==START and room.story.memories.incident.seen.get("kip")==Watch.Memory.NAME,
				"no automatic fines")
		_signal("taken")
		await until(func(): return marker("leave"),"leave on the hillside")
		party.leave()
	else:
		await until(func(): return not life.actors.has(RUE) and not life.actors.has("kip"),"only distant traffic here")
		verify(room.story.memories.incident.is_empty(),"no remote report")

func _verify_owner() -> void:
	var r := _memory()
	var note:String = RoadBook.margin(0,party.menu.road_reader.call())
	if role=="guest":
		verify(("promised" in note if scene_id=="oven" else "soft middle" in note),
				"the road book stays with its owner across both swaps")
		verify(party.slot==(3 if scene_id=="oven" else 1) and room.outside,"slot change preserves identity and location")
		verify(r.named and room.story.bag.get(Watch.ITEM)==1 and room.story.memories.incident.source=="kip",
				"incident, name and Item Box rejoined together")
		var lunch := room.story.memories.get_contact(Plan.SHEPHERD) as Dictionary
		verify(not lunch.has("missed") and (lunch.promise==1 if scene_id=="oven" else lunch.kept and not lunch.promise),
				"the saved place and later meal follow the guest")
		if scene_id=="oven":
			verify(r.promise==1 and not r.kept and room.story.coins==START and
					room.actor.position.distance_to(Watch.point())<Watch.REACH,"resume by the tray before delivery")
		else:
			verify(r.kept and r.confidence and r.days>=3 and r.slice==Talk.Memory.SOFT and room.story.coins==START-Watch.PRICE,
					"confidence and one settled receipt after two slot changes")
	elif role=="late":
		verify(r.named and r.days==1 and not r.promise and not r.kept and not r.confidence,
				"a different memory of the same courier")
	else:
		verify(not note and not r.days and room.story.memories.incident.is_empty(),"no borrowed notes, confidences or unpaid biscuits")

func _receive() -> void:
	await until(func(): return marker("oven"),"guests back in different slots",RALLY)
	var guest = members[3]
	var d:Diary = life.table.people.rue
	verify(guest.story.memories.get_contact(RUE).promise==1 and
			members[1].story.memories.incident.is_empty(),"promise did not follow slot two")
	await until(func(): return marker("paid"),"returned two Silver")
	# Replaying the previous answer with a fresh speaker must also fail.
	guest.speaker = Watch.TRAY
	party.play.answer(3,Watch.RETURN)
	verify(guest.story.coins==START-Watch.PRICE and guest.story.bag.get(Watch.ITEM)==1 and
			guest.story.memories.incident.paid>0.,"one sale and restitution on the host")
	_point(2,OVEN)
	_point(3,OVEN)
	# Leave 79 m for the approach when possible. A guest can also arrive
	# just past that point. Never rewind the host or skip a visible stretch.
	var joined := sky.elapsed_seconds()
	var approach := d.due-PREPARE*Plan.Day.SPEED/d.speed()
	if d.stage==Diary.OUT and not life.actors.has(RUE) and joined<approach:
		_time(approach)
	print("LIFE oven host clock ",joined," next ",approach," wages ",d.wages," now ",sky.elapsed_seconds())
	verify(sky.elapsed_seconds()>=joined and life.table.people.rue==d and d.stage==Diary.OUT and
			not life.actors.has(RUE) and d.wages==0,"same traveller still beyond the activation band")
	if failed:
		return
	_signal("approach")
	await until(func(): return _all("oven"),"meet at the oven",RALLY)
	verify(life.table.people.rue==d and d.stage==Diary.VISIT and d.wages==1 and d.fares==0 and _same_person() and
			not life.actors.rue.npc.visible and life.public_life.letters(),
			"one delivery in a guest-only view")
	verify(guest.story.memories.contacts.rue.kept and members[2].story.memories.contacts.rue.shared and
			not members[2].story.memories.contacts.rue.kept,"two interactions, only the promise maker kept it")
	members[1].speaker = RUE
	party.play.answer(1,Talk.KEEP)
	verify(members[1].story.memories.contacts.is_empty(),"distant answer cannot claim the appointment")
	print("LIFE one public oven delivery, one promise kept, another person shared a bite")
	# Advance between visits only after everyone has left the district.
	for visit in [2,3]:
		_point(2,K.CAIRN)
		_point(3,K.CROWN)
		await until(func(): return not life.actors.has(RUE),"no observer between visits")
		if visit==2:
			await _later_lunch(guest)
		# The host can finish the skip before a guest receives the move.
		# Require the guest to see Crownmere and retire the last visitor.
		await until(func(): return marker("away"+str(visit)) and not life.actors.has(RUE),
				"guest away from the mill",GROUP_WAIT)
		for n in 42:
			if d.wages>=visit and d.stage==Diary.VISIT:
				break
			_time(d.due)
		verify(d.wages==visit and d.stage==Diary.VISIT,"fresh working day")
		_point(3,OVEN)
		await until(func(): return guest.speaker.is_empty() and _rue_here(guest.body.actor.position),
				"host can offer the new visit")
		print("LIFE offer ",visit," day ",sky.day," wages ",d.wages)
		_signal("bite%d-day%d"%[visit,sky.day])
		await until(func(): return marker("heard"+str(visit)),"private visit "+str(visit),GROUP_WAIT)
	verify(guest.story.memories.contacts.rue.confidence and
			not members[2].story.memories.contacts.rue.confidence and d.wages==3,
			"a confidence is personal even for two known friends")
	print("LIFE private confidence after three separate days")
	await until(func(): return marker("last-save"),"final checkpoint")

func _later_lunch(guest) -> void:
	var kip:Diary = life.table.people.kip
	for i in 24:
		if kip.round_id>1 and kip.stage==Diary.VISIT:
			break
		_time(kip.due)
	verify(kip.round_id==2 and kip.stage==Diary.VISIT and kip.wages==2,"the next public lunch went ahead once")
	_point(3,Plan.JOBS.kip.call+Vector2.LEFT*1.18)
	_signal("later")
	await until(func(): return marker("lunch"),"return for lunch",GROUP_WAIT)
	var lunch:Dictionary = guest.story.memories.contacts.kip
	verify(lunch.kept and lunch.days==2 and lunch.outing==kip.round_id and kip.wages==2,
			"one new exchange and no replay of either public handover")
	_point(3,K.CROWN)
	print("LIFE guest returned in P4 to keep the saved lunch on day ",sky.day)

func _rue_here(point:Vector3) -> bool:
	return (_same_person() and life.actors.rue.stage==Diary.VISIT and
			room.town.nearest_at(point).is_empty() and room.town.neighbour_at(point)==RUE)

func _afternoon() -> void:
	await until(func(): return marker("oven"),"four back at the far end",RALLY)
	if role=="guest":
		await until(func(): return _can_talk(Watch.TRAY),"reconnected at the tray")
		await choose(Watch.TRAY,Watch.RETURN)
		await until(func(): return room.story.memories.incident.paid>0.,"private receipt")
		party.respond(Watch.RETURN)
		verify(room.story.coins==START-Watch.PRICE,"one recorded repayment")
		_signal("paid")
	await until(func(): return marker("approach"),"last stretch",GROUP_WAIT)
	if role=="fourth":
		await until(func(): return life.public_life.letters(),"shared result over the water",RALLY)
		verify(not life.actors.has(RUE) and not life.actors.has("paz"),"the island receives the news without a body")
	else:
		await _walk_in()
		await choose(RUE,Talk.KEEP if role=="guest" else Talk.SHARE)
		await until(func(): return _memory().shared,"individual visit")
		party.respond(Talk.KEEP)
		verify(_memory().kept==(role=="guest") and not _memory().confidence,"who made the promise")
	_signal(role+"-oven")
	if role!="guest":
		return
	await until(func(): return marker("later") and _can_talk(Plan.SHEPHERD),"Kip on a later day",GROUP_WAIT)
	verify("promised" in RoadBook.margin(RoadBook.TIN_PAGE,party.menu.road_reader.call()),
			"the book reminds this guest about lunch after settling the tin")
	await choose(Plan.SHEPHERD,Talk.KEEP)
	await until(func(): return room.story.memories.get_contact(Plan.SHEPHERD).kept,"keep the invitation")
	party.respond(Talk.KEEP)
	_signal("lunch")
	for visit in [2,3]:
		await until(func(): return (room.actor.position.distance_to(BridgePlan.base(K.CROWN))<3. and
				not life.actors.has(RUE) and not room.hud.panel.visible),"leave between visits")
		print("LIFE guest away before ",visit," days ",_memory().days)
		_signal("away"+str(visit))
		await until(func(): return (marker("bite%d-day%d"%[visit,sky.day]) and
				room.actor.position.distance_to(BridgePlan.base(OVEN))<.1 and _rue_here(room.actor.position)
				and life.actors.rue.npc.visible and not room.hud.panel.visible),"later meeting",GROUP_WAIT)
		await choose(RUE,Talk.MIDDLE)
		await until(func(): return _memory().days==visit,"one day at a time")
		print("LIFE guest met ",visit," day ",sky.day," days ",_memory().days)
		if visit==3:
			await choose(RUE,Talk.CONFIDE)
			await until(func(): return _memory().confidence,"private story")
			party.respond(Talk.CONFIDE)
		_signal("heard"+str(visit))

func _walk_in() -> void:
	await until(func(): return _same_person(),"first frame before the stile",GROUP_WAIT)
	verify(life.stand.dock==life.Stand.Dock.STILE and life.stand.cart and life.stand.cart.visible and
			life.actors.has(Plan.DRIVER) and not life.actors.paz.seated,"a parked vehicle and a driver at the mill")
	var actor = life.actors.rue
	var point:Vector3 = actor.npc.position
	var gap:float = point.distance_to(room.actor.position)
	verify(gap>actor.DRAW[DISTANCES[role]] and not actor.npc.visible,"arrive beyond this view")
	var saw := false
	var walked := 0.
	var max_step := 0.
	var deadline := Time.get_ticks_msec()+int(GROUP_WAIT*1000)
	while Time.get_ticks_msec()<deadline and actor.stage!=Diary.VISIT:
		await get_tree().process_frame
		verify(life.actors.get(RUE)==actor and _same_person(),"no clone or disappearance during walk-in")
		saw = saw or actor.npc.visible
		var step := point.distance_to(actor.npc.position)
		walked += step
		max_step = maxf(max_step,step)
		point = actor.npc.position
	print("LIFE watch ",role," draw=",actor.DRAW[DISTANCES[role]]," spawn=",gap," walked=",walked," max_step=",max_step)
	verify(saw and walked>45. and max_step<WALK_STEP_LIMIT and actor.stage==Diary.VISIT,"walk from outside the view, no snap")
	await until(func(): return _can_talk(RUE) and life.public_life.letters(),"letters at the mill")

func _friends() -> void:
	await until(func(): return marker("friends"),"all four returned",RALLY)
	verify(members.size()==4 and life.table.people.rue.wages==3 and
			members[1].story.memories.contacts.rue.confidence and not members[2].story.memories.contacts.rue.confidence and
			not members[3].story.memories.contacts.has(RUE),"no friend or stranger swapped histories")
	print("LIFE repeated restart preserved trust, the receipt, the private bag and shared wages")
