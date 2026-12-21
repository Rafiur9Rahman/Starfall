extends "res://room_3d/town_check.gd"
## Guards know only a direct sighting or the account of a present witness.
const Watch := preload("res://room_3d/life_watch.gd")
const Plan := Watch.Plan
const Memory := Watch.Memory
const Talk := preload("res://room_3d/life_talk.gd")
const At := Watch.Road
const H := Plan.H
const DT := 1./60.
const MORNING := 9.2
const AFTER_MEETING := 13.1
const GUARD := Plan.GUARD
const KIP := Plan.SHEPHERD
var life
var sky:Plan.Day

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(5)
	room._travel(true,false)
	await frames(6)
	life = room.living
	sky = room.world_time
	sky.weather_seed = 713
	await _at_stall()
	await _line_of_sight()
	_repayment()
	_name()
	_no_witness()
	_save_at_lunch()
	print("WATCH failures: ",errors)
	get_tree().quit(int(errors>0))

func _stage(hour:float,reset:=false) -> void:
	sky.day = 1
	sky.seconds = hour*H
	room.refresh_weather()
	room.actor.position = At.ground(Watch.SPOT)
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	if reset:
		room.story.memories = Memory.new()
		room.story.bag.clear()
		life.start({})
	life.tick(DT)

func _at_stall() -> void:
	_stage(MORNING,true)
	await frames(4)
	room.story.coins = 0
	var day:int = sky.day
	verify(room.town.neighbour_at(room.actor.position)==Watch.TRAY,"honesty tray is reachable on foot")
	room.interact()
	verify(room.town.chatting==Watch.TRAY and room.hud.choices.size()==2 and room.hud.choices[0].disabled,
			"tray is explicit about payment and the empty purse")
	room._respond("")
	life.answer(Watch.TRAY,Watch.BUY,room,room.story)
	verify(room.story.coins==0 and not room.story.bag.has(Watch.ITEM),"forged buy cannot overdraw a zero wallet")
	for item in Story.Goods.ITEMS.keys():
		if item!=Watch.ITEM and room.story.bag.size()<room.story.box_slots:
			room.story.bag[item] = 1
	verify(life.answer(Watch.TRAY,Watch.TAKE,room,room.story).is_empty() and room.story.memories.tray_day==0,
			"full Item Box has no biscuit and no incident")
	room.story.bag.clear()
	room.interact()
	await pad_button(JOY_BUTTON_A,true)
	await pad_button(JOY_BUTTON_A,false)
	await frames(3)
	var m:Memory = room.story.memories
	verify(m.tray_day==day and room.story.bag.get(Watch.ITEM)==1 and not m.incident.is_empty(),
			"explicit controller action takes one unpaid biscuit")
	if m.incident.is_empty():
		return
	print("Morning witnesses ",m.incident.seen)
	verify(m.incident.seen=={KIP:Memory.FACE} and not Watch.informed(m.incident,GUARD),
			"Kip saw a face, a distant guard did not")
	life.answer(Watch.TRAY,Watch.TAKE,room,room.story)
	verify(room.story.bag.get(Watch.ITEM)==1 and room.story.coins==0,"repeated packet cannot collect twice or trigger a fine")
	var copy := Story.new()
	copy.restore(temp_path)
	verify(not copy.save_locked and copy.memories.incident.seen==m.incident.seen,"private evidence survives a solo reload")
	var bad := m.snapshot()
	bad.incident.seen[KIP] = Memory.NAME
	verify(not Memory.valid(bad),"cannot invent a name from a face")
	bad = m.snapshot()
	bad.incident.source = "no_one"
	verify(not Memory.valid(bad),"reject an invented informant")
	room.actor.position = At.ground(At.MILL_DOOR)
	room.story.coins = Watch.PRICE
	life.answer(Watch.TRAY,Watch.RETURN,room,room.story)
	verify(room.story.coins==Watch.PRICE,"cannot pay at a counter from the mill")

func _save_at_lunch() -> void:
	_stage(MORNING,true)
	life.answer(Watch.TRAY,Watch.TAKE,room,room.story)
	var mem:Memory = room.story.memories
	_stage(12.15)
	var senn:Watch.Diary = life.table.people[GUARD]
	for i in 5:
		if senn.stage==Watch.Diary.WALK_IN:
			break
		life.table.advance(senn.due)
	var meeting := senn.due
	# The room can autosave after advancing world time but before Town's
	# physics callback. Put the handover in that exact one-frame gap.
	var half_tick := .5*DT*Plan.Day.SPEED
	sky.seconds = meeting-half_tick
	life.tick(DT)
	verify(senn.stage==Watch.Diary.WALK_IN and mem.incident.get("seen",{}).has(KIP) and
			not mem.incident.told,"one tick before the watch meets the witness")
	sky.advance(DT)
	room._capture_solo()
	var restored := Story.new()
	verify(room.story.save(temp_path)==OK and not restored.restore(temp_path) and not restored.save_locked and
			absf(restored.memories.incident.told-meeting)<DT and restored.saved_living[GUARD].wages==1,
			"a checkpoint on the meeting frame includes the report and one public handover")
	life.tick(DT)
	verify(mem.incident.told==meeting and senn.wages==1 and life.table.now==sky.elapsed_seconds(),
			"the normal town tick after the save sees the same incident")
	room.story.memories = restored.memories
	verify(life.start(restored.saved_living) and life.table.people[GUARD].wages==1 and
			room.story.memories.incident.source==KIP and absf(room.story.memories.incident.told-meeting)<DT,
			"resuming that frame cannot repeat lunch or lose the report")

func _line_of_sight() -> void:
	_stage(MORNING+.1)
	var actor = life.actors.kip
	var heading:float = actor.heading
	actor.heading += PI
	verify(life.watch.witnesses(room.story.memories,room).is_empty(),"a turned back is not an eyewitness")
	actor.heading = heading
	var wall := StaticBody3D.new()
	wall.collision_layer = Town.STREET
	var collider := CollisionShape3D.new()
	var board := BoxShape3D.new()
	board.size = Vector3(.08,2.4,1.1)
	collider.shape = board
	wall.add_child(collider)
	room.town.add_child(wall)
	wall.position = room.actor.position.lerp(actor.npc.position,.5)+Vector3.UP
	await frames(4) # Publish the new static shape to the physics server.
	verify(life.watch.witnesses(room.story.memories,room).is_empty(),"a solid screen blocks sight, even at arm’s length")
	wall.collision_layer = 0
	wall.queue_free()

func _repayment() -> void:
	var m:Memory = room.story.memories
	if m.incident.is_empty():
		verify(false,"morning incident available for the watch")
		return
	_stage(11.8)
	verify(not Watch.informed(m.incident,GUARD),"the watch has not yet met Kip")
	_stage(AFTER_MEETING)
	var guard = life.actors[GUARD]
	room.actor.position = guard.npc.position+Vector3.LEFT*1.3
	var sheet:Dictionary = life.page(GUARD,room,room.story)
	verify(m.incident.source==KIP and m.incident.evidence==Memory.FACE and m.incident.told>12.*H and
			"Kip told" in sheet.line and room.look.name not in sheet.line,"a face report passed in person does not disclose a name")
	var stranger := Story.new()
	stranger.coins = 500
	life.answer(GUARD,Watch.RETURN,room,stranger)
	verify(stranger.coins==500 and m.incident.paid==0. and "Kip told" not in life.page(GUARD,room,stranger).line,
			"another stable player cannot see or settle this balance")
	room.story.coins = Watch.PRICE-1
	life.answer(GUARD,Watch.RETURN,room,room.story)
	verify(room.story.coins==Watch.PRICE-1 and m.incident.paid==0.,"a short purse cannot make a partial payment")
	room.story.coins = 3*Watch.PRICE
	life.answer(GUARD,Watch.RETURN,room,room.story)
	life.answer(GUARD,Watch.RETURN,room,room.story)
	verify(m.incident.paid>0. and room.story.coins==2*Watch.PRICE and "Thanks" in life.page(GUARD,room,room.story).line,
			"one voluntary repayment and a receipt, even with a retry")
	room._capture_solo()
	var copy := Story.new()
	verify(room.story.save(temp_path)==OK and copy.restore(temp_path)=="" and not copy.save_locked and
			copy.memories.incident==m.incident and copy.coins==room.story.coins,"receipt and coin settle in one checkpoint")

func _name() -> void:
	_stage(MORNING,true)
	var m:Memory = room.story.memories
	room.actor.position = life.actors.kip.npc.position+Vector3.RIGHT*1.22
	life.answer(KIP,Talk.NAME,room,room.story)
	verify(m.get_contact(KIP).named,"Kip knows the introduced player")
	room.actor.position = At.ground(Watch.SPOT)
	life.answer(Watch.TRAY,Watch.TAKE,room,room.story)
	if m.incident.is_empty():
		verify(false,"known name incident")
		return
	verify(m.incident.seen.get(KIP)==Memory.NAME and not Watch.informed(m.incident,GUARD),"the name belongs to Kip before the meeting")
	_stage(AFTER_MEETING)
	verify(m.incident.evidence==Memory.NAME and room.look.name in life.page(GUARD,room,room.story).line,
			"the named report arrives at lunch")
	_stage(MORNING,true)
	room.story.coins = Watch.PRICE
	life.answer(Watch.TRAY,Watch.TAKE,room,room.story)
	life.answer(Watch.TRAY,Watch.RETURN,room,room.story)
	_stage(AFTER_MEETING)
	verify(room.story.coins==0 and not Watch.informed(room.story.memories.incident,GUARD),
			"putting the money back before lunch resolves the matter privately")

func _no_witness() -> void:
	_stage(23.8,true)
	life.answer(Watch.TRAY,Watch.TAKE,room,room.story)
	var m:Memory = room.story.memories
	verify(not m.incident.is_empty() and m.incident.seen.is_empty(),"indoors and distant sleepers do not see the tin")
	sky.day = 2
	sky.seconds = AFTER_MEETING*H
	life.tick(DT)
	verify(not Watch.informed(m.incident,GUARD) and m.incident.told==0.,"no retroactive report on the next shift")
	_stage(MORNING,true)
	room.story.coins = Watch.PRICE
	life.answer(Watch.TRAY,Watch.BUY,room,room.story)
	verify(room.story.coins==0 and room.story.bag.get(Watch.ITEM)==1 and room.story.memories.incident.is_empty(),
			"ordinary purchase is never suspicious")
