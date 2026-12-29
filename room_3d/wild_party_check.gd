extends "combat_party_check.gd"
## Real ENet, one simulation. Start in different places. The first client
## defeats a goblin while the server is inside. A late visitor sees its
## drop and competes for the very same item. Reload in a new slot order.
const Sites := Field.Sites
const G := Sites.GLADE
const C := Sites.CAMP
const OUTPOST := Sites.COUNT-1
const Terrain := Field.Wildlife.Terrain
const DROP := "ember_badge"
const TRIGGER := .91
const EDGE := Vector2(106,-270.72)
const ATTACKER := Vector2(106,-272.06)
const OTHER := Vector2(107.15,-270.66)
const NEW_DAY := "reload"
const SYNC_FRAMES := 22

func _reload() -> bool:
	return NEW_DAY in OS.get_cmdline_user_args()

func _move(number:int,p:Vector2) -> void:
	var member = members[number]
	if not member.body.outside:
		party.play._change_zone(member.body,true)
		member.story.outside = true
		member.story.room_key = StartStory.KeyState.RETURNED
		member.story.checkout_due = false
		party.send_market(number,"")
	place(number,Terrain.ground(p))
	member.body.actor.reset_physics_interpolation()

func _at(p:Vector2) -> bool:
	return room.outside and room.actor.position.distance_to(Terrain.ground(p))<NEAR

func _delay(ticks:int) -> void:
	for i in ticks:
		await get_tree().physics_frame

func _claims() -> int:
	var total := 0
	for member in members.values():
		total += int(member.story.bag.get(DROP,0))
	return total

func _server() -> void:
	field = room.training.field
	var wild := field.wildlife
	var camp := wild.groups[C]
	var herd := wild.groups[G]
	if _reload():
		verify(not room.outside and camp.toll==1 and camp.living()==2,"restored shared habitat before any client")
		await until(func():return members.size()==4 and marker("restore"),"all returning visitors",SESSION)
		await until(func():return marker("back-guest") and marker("back-late") and marker("back-fourth"),"three inventories after restart",SESSION)
		verify(_claims()==1 and camp.toll==1 and not camp.members[0].drop.is_finite(),"host restart did not duplicate camp or item")
		party.leave()
		await until(func():return not party.active,"restored host shutdown")
		return
	await until(func():return members.size()==2 and marker("first"),"first admission",GROUP_WAIT)
	_move(1,Sites.ENTRY[C])
	await until(func():return marker("armed"),"armed guest")
	verify(camp.awake and not herd.awake and not room.outside and not room.town.stream.active.size(),"only the distant visitor wakes a pack")
	var unit := camp.members[0]
	unit.point = ATTACKER
	unit.origin = ATTACKER
	unit.heading = Vector2.DOWN
	unit.change(unit.Mode.LOOK)
	unit.clock = 0.
	_move(1,EDGE)
	_flag("duel")
	await until(func():return camp.living()==2 and marker("won"),"actual sword collision")
	verify(unit.hp==0 and unit.drop.is_finite() and _claims()==0,"no automatic rewards")
	_move(1,Sites.ENTRY[C])
	await until(func():return marker("arrive-late") and members.size()==3,"late join",GROUP_WAIT)
	_move(2,Sites.ENTRY[C]+Vector2.LEFT*1.48)
	await until(func():return marker("arrive-fourth") and members.size()==4,"fourth admission",GROUP_WAIT)
	_move(3,Road.COURT)
	await until(func():return marker("four-ready"),"split party",GROUP_WAIT)
	verify(_claims()==0 and not field.fighters.has(3),"invalid pickup from Suncrest has no effect")
	_move(1,EDGE)
	_move(2,OTHER)
	_flag("race")
	await until(func():return marker("took-guest") and marker("took-late") and _claims()==1,"one shared pickup",GROUP_WAIT)
	verify(not unit.drop.is_finite() and camp.living()==2,"only a dropped badge can be collected")
	for slot in [1,2]:
		if members[slot].story.bag.has(DROP):
			_flag("owner-"+("guest" if slot==1 else "late"))
	_move(2,Sites.ENTRY[G])
	await until(func():return marker("glade-ready") and herd.awake,"two groups awake on one host")
	verify(camp.awake and not room.outside and wild.sync.pack(camp).size()*4<=176,"host keeps both packs without loading either view")
	_flag("isolate")
	await until(func():return marker("isolated"),"region traffic stays local")
	_move(3,Sites.ENTRY[OUTPOST])
	await until(func():return marker("backcountry") and wild.groups[OUTPOST].awake,"guest visits the far woods",GROUP_WAIT)
	verify(wild.groups.filter(func(g):return g.awake).size()==3 and camp.awake and herd.awake,
			"three distant habitats simulated independently with the host indoors")
	_move(1,Sites.RANGE[C].get_center())
	_flag("fall")
	await until(func():return marker("rescued") and field.fighters[1].poise<Fighter.STAMINA,"guest sees host rescue",GROUP_WAIT)
	verify(members[1].body.actor.position.distance_to(Road.ground(Sites.landing(C,1)))<NEAR,"rescue on host and client")
	# Save a dangerous position and verify the rejoined player gets the
	# safe landing for their new slot instead of inheriting an attack.
	_move(1,EDGE)
	_flag("checkpoint")
	await until(func():return marker("stored"),"dangerous checkpoint position")
	verify(party.progress.save(party)==OK and _claims()==1,"host writes exactly one reward")
	print("PASS shared field collision, late arrival, two pickups, no distant claims and guest rescue")
	party.leave()
	await until(func():return not party.active,"shutdown after habitat test")

func _caster() -> void:
	field = room.training.field
	var camp := field.wildlife.groups[C]
	_flag("first")
	await until(func():return camp.awake and _at(Sites.ENTRY[C]) and room.training.mine()!=null,"camp while host indoors")
	verify(not field.wildlife.groups[G].awake,"only nearest habitat on guest")
	room.orbit.yaw = 0.
	room.orbit.pitch = deg_to_rad(room.training.AIM_PITCH)
	room.orbit.pan_time = room.orbit.PAN_TIME
	await pad(JOY_BUTTON_DPAD_UP)
	await until(func():return room.training.mine().gear==Fighter.SWORD,"sword issued to first visitor")
	_flag("armed")
	await until(func():return marker("duel") and _at(EDGE) and room.training.mine().subject==camp.members[0].id,"visitor receives wild aim")
	for i in 3:
		await _pull(RT,TRIGGER)
		await _pull(RT,0.)
	await until(func():return camp.living()==2 and camp.members[0].drop.is_finite(),"host sent award to scene")
	_flag("won")
	await until(func():return _at(Sites.ENTRY[C]),"stand clear")
	print("READY guest")
	await _race(EDGE)
	await until(func():return marker("fall") and _at(Sites.RANGE[C].get_center()),"enter danger without guard",GROUP_WAIT)
	await until(func():return _at(Sites.landing(C,party.slot)) and room.training.mine().poise<Fighter.STAMINA,"return intact",GROUP_WAIT)
	verify(room.story.bag.get(DROP,0)==int(marker("owner-guest")),"visitor keeps own reward on rescue")
	_flag("rescued")
	await until(func():return marker("checkpoint") and _at(EDGE),"saved near defenders")
	_flag("stored")
	await until(func():return not party.active,"shutdown",GROUP_WAIT)

func _archer() -> void:
	field = room.training.field
	var camp := field.wildlife.groups[C]
	_flag("arrive-late")
	await until(func():return camp.awake and camp.living()==2 and camp.members[0].drop.is_finite(),"late join gets current camp")
	verify(camp.disturbed(field.wildlife.now),"late join sees danger")
	print("READY late")
	await _race(OTHER)
	await until(func():return field.wildlife.groups[G].awake and _at(Sites.ENTRY[G]),"arrive on second trail")
	_flag("glade-ready")
	await until(func():return marker("isolate") and not camp.awake,"stop receiving camp")
	verify(room.story.bag.get(DROP,0)==int(marker("owner-late")),"reward belongs to the winning character")
	_flag("isolated")
	await until(func():return not party.active,"shutdown",SESSION)

func _race(line:Vector2) -> void:
	await until(func():return marker("race") and _at(line),"compete for drop",SESSION)
	await pad(JOY_BUTTON_X)
	await pad(JOY_BUTTON_X)
	await until(func():return not field.wildlife.groups[C].members[0].drop.is_finite(),"all clients see removal")
	_flag("took-"+role)

func _observer() -> void:
	field = room.training.field
	_flag("arrive-fourth")
	await until(func():return _at(Road.COURT),"far end of road")
	party.training_request(Fighter.InputCode.PICKUP)
	await _delay(SYNC_FRAMES)
	verify(not field.wildlife.groups[C].awake and not field.wildlife.groups[G].awake and not room.story.bag.has(DROP),"no remote habitat data or badge")
	print("READY fourth")
	await _arrive_at_ashwood()
	_flag("backcountry")
	await until(func():return not party.active,"shutdown",SESSION)

func _only_ashwood() -> bool:
	var groups := field.wildlife.groups
	return (groups[OUTPOST].awake and groups[OUTPOST].living()==Sites.SIZE
			and groups.filter(func(g):return g.awake).size()==1)

func _arrive_at_ashwood() -> void:
	await until(func():return _at(Sites.ENTRY[OUTPOST]) and field.wildlife.groups[OUTPOST].awake,
			"arrive at Ashwood Camp",SESSION)
	verify(_only_ashwood(),"receive only Ashwood Camp on arrival")
	# Player positions, wildlife and fighter records travel on independent
	# ordered channels. Check the pack immediately, then require both views.
	await until(func():return room.training.mine()!=null,"visitor at Ashwood Camp")
	var visitor = room.training.mine()
	verify(_at(Sites.ENTRY[OUTPOST]) and _only_ashwood() and visitor!=null and visitor.gear==Fighter.NONE,
			"unarmed local visitor with only Ashwood Camp")

func _reconnect() -> void:
	field = room.training.field
	if role=="guest":
		await until(func():return _at(Sites.landing(C,party.slot)) and field.wildlife.groups[C].awake and room.training.mine()!=null,"slot-specific safe return")
		verify(room.training.mine().gear==Fighter.NONE and field.wildlife.groups[C].living()==2,"unarmed and no resurrected opponent")
	elif role=="late":
		await until(func():return _at(Sites.ENTRY[G]) and field.wildlife.groups[G].awake,"same herd")
	else:
		await _arrive_at_ashwood()
	verify(room.story.bag.get(DROP,0)==int(marker("owner-"+role)),"persistent reward by identity")
	_flag("back-"+role)
	print("READY ",role)
	await until(func():return not party.active,"restored shutdown",SESSION)
