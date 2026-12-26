extends "guild_party_check.gd"
## Four real processes on loopback. Only the host can advance the fixture
## to a resolved hit or move to a new position. Guests use actual pad input.
const Survey := preload("res://room_3d/deep_survey.gd")
const Book := preload("res://room_3d/deep_log.gd")
const Floor := preload("res://room_3d/deep_floor.gd")
const RETURNING := ["host","fourth","guest","late"]
const LEVEL := {"host":-1,"guest":0,"late":Survey.COUNT,"fourth":1}
const SURVEY_SEED := 856
const LEFT := 1
const RIGHT := 2
const NEIGHBOUR := 3
const CUT := 23
const STAGGER := .78
const ARRIVAL := 2.
const SPARE := 6.

func _sessions() -> void:
	if role=="host":
		if scene_id:
			await _after()
		else:
			await _before()
		party.leave()
	else:
		if scene_id:
			await _rejoin()
		else:
			await _lift()
		await until(func():return not party.active,"end party visit",RALLY)

func _is_here(key:int) -> bool:
	return room.depths.local()==key and room.depths.active.has(key) and room.deep_view.key==key

func _resumed() -> void:
	var b:Book = room.depths.book
	verify(b.shafts[0].floor==2 and b.shafts[1].floor==1 and b.lit(0)==Survey.SEALS and b.world_seed==SURVEY_SEED,"two shafts restored with the initial survey")

func _verify_owner() -> void:
	verify(party.slot==RETURNING.find(role),"new order")
	if role=="host":
		verify(not room.story.finds.cleared,"host is not paid for a remote kill")

func _battle(number:int,key:int,i:int,amount:int) -> void:
	var v:Floor = room.depths.active[key]
	var target := Survey.foe(key,i)
	var field = room.training.field
	place(number,Survey.world(key,v.map.nests[i]+Vector2.DOWN*3.5))
	verify(target in room.depths.contacts(field.fighters[number]),"host confirms room and target")
	room.depths.hit(field.fighters[number],target,amount)

func _local_level() -> Floor:
	return room.depths.active[room.depths.local()]

func _open(site:int) -> void:
	var field = room.training.field
	var wild = field.wildlife
	_point(0,Survey.Sites.RANGE[site].get_center())
	await until(func():return field.fighters.has(0),"field gear at first habitat")
	for enemy in wild.groups[site].members:
		wild.hit(field.fighters[0],enemy.id,enemy.hp)
	verify(room.depths.book.shafts[site].floor==1,"third defeat opens entrance "+str(site))

func _before() -> void:
	await until(func():return marker("lifts"),"ready for first floor",RALLY)
	verify_roster()
	sky.weather_seed = SURVEY_SEED
	# A test clock is installed after hosting. Rebuild the survey as at
	# session open, before anyone is allowed to enter a floor.
	room.depths.restore({})
	_time(BEGIN)
	await until(func():return _all("seed"),"clock before lifts",RALLY)
	await _open(0)
	await _open(1)
	_point(0,Posts.POST)
	for number in [LEFT,RIGHT,NEIGHBOUR]:
		var site := 1 if number==NEIGHBOUR else 0
		_point(number,Survey.mouth(site)+Vector2(.9 if number==LEFT else -.9,.16))
	await until(func():return _all("in"),"each delver sees their own landing",RALLY)
	var d = room.depths
	var b:Book = d.book
	verify(d.active.size()==2 and d.local()<0 and room.deep_view.key<0,"host simulates only two levels and draws neither")
	var f:Floor = d.active[0]
	print("SHAFT host above ground, two different occupied floors, three controllers")
	_time((b.due+Book.WALK_IN+ARRIVAL)*sky.SPEED)
	await until(func():return _all("watch"),"same travelling expedition")
	_time((b.due+1.)*sky.SPEED)
	verify(b.outfit.site==0,"crew chose first shaft")
	await until(func():return b.outfit.result==Book.HELP,"a guest alone counts as a witness")
	_battle(NEIGHBOUR,1,0,CUT)
	place(NEIGHBOUR,Survey.spawn(1,NEIGHBOUR))
	for i in Survey.GUARD:
		var number := i+1
		_battle(number,0,i,b.health(0)[i])
		place(number,Survey.world(0,f.map.bells[i]+Vector2.RIGHT*(1.66 if i==0 else -1.66)))
	await until(func():return b.lit(0)==Survey.SEALS and _all("bells"),"guest bells, public gate, private HP")
	verify(f.gate.collision_layer==0 and d.active[1].gate.collision_layer!=0,"independent gates")
	print("SHAFT expedition yielded to guests, separate HP, two controllers raised one portcullis")
	place(RIGHT,Survey.world(0,Survey.ALTAR+Vector2.LEFT*SPARE))
	_battle(LEFT,0,Survey.GUARD,b.health(0)[Survey.GUARD])
	d.hit(room.training.field.fighters[LEFT],Survey.foe(0,Survey.GUARD),999)
	verify(members[1].story.finds.cleared==1 and members[2].story.finds.cleared==1 and members[3].story.finds.cleared==0 and not room.story.finds.held,"one private share per living delver")
	place(LEFT,Survey.world(0,Survey.CACHE+Vector2.DOWN*1.62))
	place(RIGHT,Survey.world(0,Survey.DOWN+Vector2.DOWN*1.52))
	await until(func():return _all("descent"),"chest or deeper")
	verify(d.active.size()==3 and d.book.at_front(Survey.COUNT) and members[2].story.finds.held and not members[1].story.finds.held,"three simultaneous addresses and one pending share")
	print("SHAFT host outside, P2 at the chest, P3 on F2, P4 at Copper Works")
	party.progress.request_save()

func _own(key:int) -> void:
	var b = room.depths
	await until(func():return _is_here(key),"render only "+str(key))
	if OS.has_environment("STARFALL_PARTY_TRACE"):
		print("SHAFT ",role," key=",key," active=",room.depths.active.keys()," frames=",_local_level().frames.size()," scene=",room.deep_view.key," hp=",room.depths.book.health(key))
	verify(b.active.size()==1 and not room.town.visible,"local scene only")
	if b.book.at_front(key):
		await until(func():return not _local_level().frames.is_empty(),"room poses on the addressed channel")
	var expected := Survey.new(SURVEY_SEED,key)
	verify(_local_level().map.bells==expected.bells and _local_level().map.reward==expected.reward,"deterministic survey")

func _lift() -> void:
	await until(func():return sky.weather_seed==SURVEY_SEED,"agreed world seed",RALLY)
	_signal(role+"-seed")
	var d = room.depths
	var b:Book = d.book
	var first := 1 if role=="fourth" else 0
	await until(func():return d.prompt(room,room.story).begins_with("Enter "),"interactable verge",RALLY)
	await pad(A)
	await _own(first)
	_signal(role+"-in")
	await until(func():return b.outfit and sky.elapsed_seconds()/sky.SPEED>b.outfit.start+Book.WALK_IN,"crew log and clock")
	await until(func():return _local_level().company.crew==(0 if first==0 else -1),"correct crew per room")
	_signal(role+"-watch")
	if role!="fourth":
		var i:int = party.slot-1
		await until(func():return d.prompt(room,room.story).begins_with("Ring the") and not b.health(0)[i],"released bell")
		await get_tree().create_timer(STAGGER).timeout
		await pad(A)
	else:
		await until(func():return b.health(1)[0]==Survey.maximum(1,1,0)-CUT,"own gallery damaged")
	await until(func():return b.lit(0)==Survey.SEALS,"the two bells reach everyone")
	verify((_local_level().gate.collision_layer==0)==(first==0),"open only here")
	_signal(role+"-bells")
	await until(func():return b.shafts[0].floor==2,"saw vault result")
	if role=="fourth":
		verify(not room.story.finds.cleared,"no find in the other shaft")
	else:
		await until(func():return room.story.finds.cleared==1 and not room.story.finds.held.is_empty(),"my haul")
		var prize := _local_level().map.reward
		await until(func():return d.prompt(room,room.story).begins_with("Collect" if role=="guest" else "Descend"),"chest or stair prompt")
		await get_tree().create_timer(STAGGER).timeout
		await pad(A)
		if role=="guest":
			await until(func():return room.story.bag.get(prize)==1 and not room.story.finds.held,"claimed one")
		else:
			await _own(Survey.COUNT)
			verify(room.story.finds.held.get(prize)==1,"share travels with you")
	_signal(role+"-descent")

func _after() -> void:
	await until(func():return marker("revisit") and _all("load"),"owners at safe landings",RALLY)
	var d = room.depths
	verify(d.active.size()==3 and d.local()<0,"three addresses after restart")
	verify(d.book.health(1)[0]==Survey.maximum(1,1,0)-CUT,"saved sentry HP at second site")
	place(RETURNING.find("late"),Survey.world(Survey.COUNT,d.UP+Vector2.UP*1.34))
	await until(func():return marker("up"),"F2 guest went back upstairs")
	for label in ["late","guest"]:
		place(RETURNING.find(label),Survey.world(0,Survey.CACHE+Vector2(1.03 if label=="guest" else -1.03,1.58)))
	await until(func():return _all("cash"),"private receipts")
	for number in range(1,4):
		var key:int = 1 if number==1 else 0
		place(number,Survey.world(key,Survey.HOME+Vector2.UP*1.38))
	await until(func():return _all("left") and not d.active,"last floor retires")
	print("SHAFT different seats, pending find claimed once, chest replay empty, all levels retired")

func _rejoin() -> void:
	var d = room.depths
	var key:int = LEVEL[role]
	await _own(key)
	await until(func():return room.actor.position.distance_to(Survey.spawn(key,party.slot))<.35,"safe return in changed seat")
	var prize := Survey.new(SURVEY_SEED,0).reward
	var s = room.story
	verify(s.finds.cleared==int(role!="fourth") and (not s.finds.held.is_empty())==(role=="late") and s.bag.get(prize,0)==int(role=="guest"),"reward follows player identity")
	_signal(role+"-load")
	if role=="late":
		await until(func():return d.prompt(room,s).begins_with("Return to"),"up one level",RALLY)
		await pad(A)
		await _own(0)
		_signal("up")
	if role!="fourth":
		await until(func():return d.prompt(room,s).contains("empty chest") or d.prompt(room,s).begins_with("Collect"),"meet at the chest",RALLY)
		await get_tree().create_timer(STAGGER).timeout
		await pad(A)
		await until(func():return not s.finds.held and s.bag.get(prize,0)==1,"claim or replay")
	_signal(role+"-cash")
	await until(func():return d.prompt(room,s).begins_with("Lift to"),"surface hoist",RALLY)
	await get_tree().create_timer(STAGGER).timeout
	await pad(A)
	await until(func():return d.local()<0 and not d.active and room.town.visible,"back outside")
	_signal(role+"-left")
