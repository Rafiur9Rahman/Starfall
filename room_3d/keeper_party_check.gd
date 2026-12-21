extends "res://room_3d/living_party_check.gd"
## Two guests press A at the same wounded keeper. The host stays several
## towns away, the fourth player watches the coast and the herd is local.
const Safety := preload("res://room_3d/life_safety.gd")
const FENN := Plan.BELL
const SITE := Safety.SITE
const WATCHING := Paths.CHIME+Vector2(4.9,0.)
const HANDS := [Paths.CHIME+Vector2(2.,0.),Paths.CHIME+Vector2(1.74,-1.44)]
const PITCHES := [K.CAIRN,K.MOSS,K.CINDER,K.DRIFT]
const NEXT_ORDER := ["host","late","fourth","guest"]
const HELPERS := ["guest","late"]
const MORNING := 7.
const APPROACH := 12.12
const HAZARD_TIMEOUT := 25.

func _sessions() -> void:
	if role=="host":
		await until(func(): return marker("home" if scene_id else "hollow"),"four keepers",RALLY)
		if scene_id:
			await until(func(): return _all("returned"),"restored separate memories",RALLY)
			verify(_helpers()==1 and not life.actors.has(FENN),"no second rescue after reboot")
		else:
			await _hazard()
		party.leave()
		return
	if scene_id:
		_signal(role+"-returned")
	elif role in HELPERS:
		await _first_aid()
	else:
		await until(func(): return marker("help"),"the incident at Fern Hollow",RALLY)
		verify(not life.actors.has(FENN) and not room.training.field.wildlife.groups[SITE].awake,
				"the island receives no animal or keeper poses")
		_signal("distant")
	await until(func(): return not party.active,"host shutdown",RALLY)

func _helpers() -> int:
	var count := 0
	for m in members.values():
		count += int(m.story.memories.get_contact(FENN).rescue>0)
	return count

func _hazard() -> void:
	verify_roster()
	var wild = room.training.field.wildlife
	sky.day = 1
	sky.weather_seed = SEED
	sky.seconds = MORNING*H
	wild.restore([])
	life.start({})
	for i in PITCHES.size():
		_point(i,WATCHING if i==1 else PITCHES[i])
		party.send_market(i,"")
	_time(APPROACH*H)
	var d:Diary = life.table.people[FENN]
	var herd:Safety.Pack = wild.groups[SITE]
	await until(func(): return herd.awake and d.stage==Diary.RING and marker("chime"),"one witness at the chime",RALLY)
	verify(not life.actors.fenn.prepared and not life.safety.target(herd,wild.now).is_finite(),
			"a calm herd and a host-only capsule")
	# Disturb the actual herd. It must acquire the keeper, give warning,
	# swing, make contact and send the injury across the network itself.
	herd.hit(herd.members[0],1,WATCHING,1,wild.now)
	await until(func(): return d.stage==Diary.HURT and marker("witness"),"real injury on a guest",HAZARD_TIMEOUT)
	var hit:float = d.care.hurt
	verify(party.progress.save(party)==OK,"save the interrupted encounter")
	var injured:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(party.progress.store.path))
	verify(injured.living.fenn.care.hurt==hit and injured.habitats[SITE].alert>wild.now,
			"one paired checkpoint of the alarm and injury")
	_point(1,PITCHES[1])
	await until(func(): return not life.actors.has(FENN) and not herd.awake and marker("away"),
			"last guest leaves the clearing")
	verify(d.care.hurt==hit and not d.care.death,"no new incident offscreen")
	for i in HANDS.size():
		_point(1+i,HANDS[i])
	await until(func(): return marker("ready-guest") and marker("ready-late"),"both rescuers in reach")
	_signal("help")
	await until(func(): return marker("distant") and marker("helped-guest") and marker("helped-late"),"both replies")
	var first := members[1].story.memories.get_contact(FENN).rescue as int
	verify(_helpers()==1 and d.care.hurt==hit and d.care.aid>=hit and not d.care.death,
			"two A presses settle the same incident once")
	var owner := HELPERS[0] if first else HELPERS[1]
	_signal("owner-"+owner)
	await until(func(): return marker("read-guest") and marker("read-late"),"private Road book notes")
	for i in [1,2]:
		_point(i,PITCHES[i])
	await until(func(): return not life.actors.has(FENN),"everyone is clear of the herd")
	verify(party.progress.save(party)==OK,"save the same injured keeper after first aid")
	print("LIFE two offers, one helper ",owner," hurt ",hit," aid ",d.care.aid," witnesses away")

func _at_stage(which:String) -> bool:
	return life.actors.has(FENN) and life.actors.fenn.stage==which and life.actors.fenn.npc.is_visible_in_tree()

func _first_aid() -> void:
	if role=="guest":
		await until(func(): return _at_stage(Diary.RING),"keeper by the bell",RALLY)
		_signal("chime")
		await until(func(): return _at_stage(Diary.HURT),"guest sees the injury",HAZARD_TIMEOUT)
		# Stage arrives on a pose packet. The label and pose are prepared
		# together on the next client tick.
		await until(func(): return life.actors.fenn.signal_flag.is_visible_in_tree(),"guest sees the help signal")
		var distance:float = room.actor.position.distance_to(life.actors.fenn.npc.position)
		verify(distance>Safety.AID_RANGE and not life.safety.reachable(room),"cannot help from %.2f m"%distance)
		print("LIFE keeper calls for help from ",distance," metres")
		_signal("witness")
		await until(func(): return not life.actors.has(FENN),"witness leaves the trail")
		_signal("away")
	await until(func(): return _at_stage(Diary.HURT) and life.safety.reachable(room),"return for help",RALLY)
	_signal("ready-"+role)
	await until(func(): return marker("help"),"two offers of aid")
	await pad(JOY_BUTTON_A)
	await until(func(): return _at_stage(Diary.MENDING),"one recovery on both clients")
	_signal("helped-"+role)
	await until(func(): return marker("owner-guest") or marker("owner-late"),"one credited guest")
	if marker("owner-"+role):
		await until(func(): return room.story.memories.get_contact(FENN).rescue==1,"credit arrived")
	verify(_my_note()==marker("owner-"+role),"private rescue note")
	_signal("read-"+role)

func _my_note() -> bool:
	return "helped Fenn" in party.menu.Book.margin(party.menu.Book.PAGES.size()-1,room.story.memories)

func _resumed() -> void:
	var d:Diary = life.table.people[FENN]
	var prior:Dictionary = before.living.fenn.care
	# JSON parses numbers as floats. Compare the count with the same
	# integer representation the diary restores, and all times exactly.
	prior.warnings = int(prior.warnings)
	print("LIFE injury saved ",prior," restored ",d.care)
	verify(d.care==prior and prior.aid>=prior.hurt and not prior.death,"one exact aid time on reopening")

func _verify_owner() -> void:
	var was := FIRST_PARTY.find(role)
	verify(party.slot==NEXT_ORDER.find(role) and room.actor.position.distance_to(BridgePlan.base(PITCHES[was]))<.8,
			"same saved town in a different seat")
	verify(_my_note()==marker("owner-"+role) and (room.story.memories.get_contact(FENN).rescue>0)==_my_note(),
			"first aid belongs to the same guest across the restart")
