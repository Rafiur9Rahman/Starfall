extends "res://room_3d/wild_check.gd"
## Use the normal solo start, temporary slot guard and contact ledger from
## WildCheck. Each technique goes through the controller and the real field.
const Book := preload("res://room_3d/armoury/catalogue.gd")
const Guard := preload("res://room_3d/guild_escort.gd")
const Safety := Wildlife.Safety
const Diary := Safety.Diary
const M := Book.Move
const CHIME := Diary.Paths.CHIME
const BELL_SEED := 713

func _fresh() -> void:
	room.party._start_journey(room.look.duplicate())
	await frames(18)
	verify(room.story.room_key==Story.KeyState.CARRIED,"Adventurer reaches the yard with a valid room key")
	room.lodge.answer(room.story,"desk","return")
	room.world_time.weather_seed = TEST_SEED
	room._travel(true,false)
	await frames(25)
	await _hook(C,CAMP_EDGE)
	await _hook(G,QUIET)
	await _trap()
	await _fetch()
	await _watch()
	await _market()
	print("ARMOURY FIELD failures: ",errors)

func _lb(button:JoyButton) -> void:
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,true)
	await _pad(button)
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,false)

func _kit(button:JoyButton,variant:int) -> Fighter:
	await _pad(button)
	await frames(WEAPON_READY)
	var f:Fighter = room.training.mine()
	for i in variant:
		await _lb(RIGHT)
	await frames(WEAPON_READY)
	verify(f and f.variant==variant and f.rig.weapon.name==Book.title(f.gear,variant),
			"controller equips "+Book.title(f.gear,variant))
	return f

func _hook(site:int,at:Vector2) -> void:
	await _place(LOOKOUT)
	wild.restore([])
	contacts.clear()
	var target := at+Vector2.UP*4.6
	await _place(Sites.ENTRY[site],target)
	var f := await _kit(UP,1)
	var unit := wild.groups[site].members[1]
	_post(unit,target)
	await _place(at,target,5)
	var start:Vector3 = room.actor.position
	await _lb(JOY_BUTTON_A)
	verify(f.arts.action==M.UNDERTOW and f.arts.tether==unit.id,"Undertow selects "+Sites.SPECIES[site])
	await frames(37)
	verify(contacts.size()==1 and contacts[0].victim==unit.id and unit.hp==Sites.MAX_HP[site]-Book.POWER[M.UNDERTOW]
			and f.arts.cells==1,"one real hit and one charge")
	var shift:float = room.actor.position.distance_to(start)
	if site==C:
		verify(shift<.1 and unit.point.distance_to(at)<2.,"light goblin is drawn to the stationary player")
	else:
		verify(shift>2. and unit.point.distance_to(target)<.1,"the heavy Bellhorn draws the player instead")

func _trap() -> void:
	await _encounter(Sites.ENTRY[C],TARGET)
	var f := await _kit(RIGHT,1)
	var unit := wild.groups[C].members[1]
	var target := CAMP_EDGE+Vector2.UP*11.
	_post(unit,target)
	await _place(CAMP_EDGE,target,7)
	await _lb(JOY_BUTTON_A)
	await frames(32)
	verify(f.arts.mark==M.TRELLIS and unit.brambles>0. and unit.hp==Sites.MAX_HP[C]-Book.POWER[M.TRELLIS],
			"Rosebriar catches the distant goblin on the real thorn line")
	var slow := false
	for tick in 90:
		await frames(1)
		if unit.mode==Mode.PURSUE and unit.brambles>0. and unit.pace>.1:
			slow = unit.pace<unit.CHASE[C]*.5
			break
	verify(slow and contacts.filter(func(h):return h.victim==unit.id).size()==1,"pursuit slows without repeated thorn damage")

func _errand(f:Fighter) -> void:
	for tick in ceili(Book.RELOAD[M.BEE]*Engine.physics_ticks_per_second)+2:
		if f.arts.cooldown[M.BEE]<=0.:
			break
		await frames(1)
	await _lb(JOY_BUTTON_X)
	verify(f.arts.action==M.BEE,"dispatch Errand bee")
	await frames(55)

func _fetch() -> void:
	await _place(LOOKOUT)
	wild.restore([])
	await _place(Sites.ENTRY[G],QUIET)
	var f := await _kit(DOWN,2)
	await _place(QUIET,Sites.HEART)
	var herd := wild.groups[G]
	var unit := herd.members[0]
	# Start at the last bite of a real grazing animation. A second animal's
	# loose flower must not turn this into a false positive.
	for other in herd.members:
		other.drop = Vector2.INF
		other.flower_day = room.world_time.day
	_post(unit,QUIET+Vector2.UP*7.)
	unit.flower_day = 0
	unit.change(Mode.FEED)
	unit.clock = unit.SHED-.05
	await frames(8)
	var blossom := unit.drop
	verify(blossom.is_finite() and blossom.distance_to(QUIET)>Sites.DROP_REACH,"wild Bellhorn sheds a flower beyond hand reach")
	if not blossom.is_finite():
		return
	# Actual street-layer occlusion, introduced after the bee has launched.
	var initial:Dictionary = room.story.bag.duplicate()
	await _lb(JOY_BUTTON_X)
	verify(f.arts.action==M.BEE and Vector2(f.arts.end.x,f.arts.end.z).is_equal_approx(blossom),
			"Errand bee takes aim while the way is clear")
	var wall:StaticBody3D = room.town._block(room.town,Vector3(3.,2.4,.32))
	wall.position = Wildlife.Terrain.ground(QUIET.lerp(blossom,.5))
	await frames(56)
	verify(unit.drop==blossom and room.story.bag==initial,"blocked return leaves the flower")
	wall.queue_free()
	room.story.bag.moonbell = Wildlife.Goods.STACK_LIMIT
	await _errand(f)
	verify(unit.drop==blossom and room.story.bag.moonbell==Wildlife.Goods.STACK_LIMIT,
			"full Item Box leaves a retrievable flower")
	room.story.bag.erase("moonbell")
	var expected:Dictionary = initial.merged({"moonbell":1})
	await _errand(f)
	verify(not unit.drop.is_finite() and room.story.bag==expected,"Apiary collects one remote find")
	var saved:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(room.save_path))
	verify(saved.bag.get("moonbell",0)==1 and saved.habitats[G].members[0].drop.is_empty(),"pickup and empty ground saved together")
	var before:int = f.arts.cells
	await _errand(f)
	verify(f.arts.cells>before and room.story.bag==expected and not herd.disturbed(wild.now),
			"empty return earns nectar without duplicating the find or provoking the herd")

func _watch() -> void:
	await _place(LOOKOUT)
	var life = room.living
	var time = room.world_time
	time.day = 1
	time.seconds = 7.*Diary.Plan.H
	time.weather_seed = BELL_SEED
	wild.restore([])
	life.start({})
	room.refresh_weather()
	var d:Diary = life.table.people[Safety.FENN]
	for leg in 13:
		if d.stage==Diary.RING:
			break
		time.seconds = d.due
		life.tick(1./60.)
	room.story.order.member = true
	var watch:Guard = room.story.order.book.escort
	watch.who = Safety.FENN
	watch.trip = d.round_id
	watch.first = Guard.WALK
	await _place(CHIME+Vector2.RIGHT*1.6,CHIME)
	verify(d.stage==Diary.RING and life.actors.has(Safety.FENN) and watch.turn,"Fenn reaches the chime on her escorted shift")
	var f := await _kit(UP,2)
	var arms = room.training.arms
	verify(not Safety.KEEPER in arms.enemies(f) and not arms.hurt(f,Safety.KEEPER,25,M.KILN),"a herd target is never a player target")
	contacts.clear()
	await _lb(JOY_BUTTON_Y)
	var keeper:Vector3 = life.actors.fenn.npc.position+Vector3.UP*f.arts.HEIGHT
	verify(f.arts.action==M.KILN and f.arts.start.lerp(f.arts.end,1./3.).distance_to(keeper)<1.5,
			"the first Forgefall burst actually covers the bell keeper")
	await frames(12)
	verify(f.arts.stage==1 and d.care.hurt==0. and d.care.death==0. and watch.turn and not watch.ready
			and not contacts.any(func(hit):return hit.victim==Safety.KEEPER),"the escort and Fenn survive the burst")

func _market() -> void:
	# Leave during the rest of Kiln's three bursts, before they can finish.
	var count := contacts.size()
	room.world_time.seconds = 12.*Diary.Plan.H
	room.town.apply_weather(12.,.16,0.)
	var mara:Vector3 = room.Town.MARA
	await _place(Vector2(mara.x,mara.z+1.2),Vector2(mara.x,mara.z),54)
	verify(not room.training.mine() and not room.training_gear and not room.training.panel.visible
			and contacts.size()==count,"leaving for a civilian street cancels all pending bursts")
	# Accelerated headless runs mute the town unless we ask for audio.
	room.town.sound.enabled = true
	var cues := []
	room.fx.played.connect(func(cue): cues.append(cue))
	await _pad(JOY_BUTTON_A)
	verify(cues.count(room.fx.GREETINGS.mara)==1,"one spoken greeting from Mara")
	verify(room.town.chatting=="mara" and room.hud.panel.visible and room.hud.shop.visible,"A greets Mara and opens normal trade dialogue")
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_Y)
	verify(room.bag.is_open() and room.bag.vendor=="mara" and contacts.size()==count,"Y reaches Mara's counter without casting")
	await _pad(JOY_BUTTON_B)
