extends "res://room_3d/living_party_check.gd"
## Run with node room_3d/party_check.mjs --relay. Four Godot processes,
## one observed approach each. Only jump the unattended parts of the road.
const Posts := preload("res://room_3d/relay_stations.gd")
const WEAVER := Plan.WEAVER
const COAST_ORDER := ["host","fourth","late","guest"]
const SITE := "corin"
const GOOD := "satchel"
const PRICE := Talk.Memory.Goods.ITEMS.satchel.buy
const QUOTE := "lot/corin/1/2"
const ROUND_TIMEOUT := 540.
const ARRIVAL := 38.5
const PASSING := 10.
const STEP_LIMIT := 1.5
const OFF_ROAD := [Vector2(-15.,0.),Vector2(-6.,-5.)]
const STALL := K.TIDE+Plan.JOBS.corin.work
const VISIT := K.TIDE+OFF_ROAD[1]
const SLOT_ONE := Vector2(-.72,1.12)
const SLOT_TWO := Vector2(.72,1.12)

func _sessions() -> void:
	if role=="host":
		await until(func(): return marker("hills" if not scene_id else "coast"),"four road observers",RALLY)
		if not scene_id:
			await _high_pass()
		else:
			await _old_road()
		party.leave()
		return
	if not scene_id and role=="guest":
		await _observe(1)
	elif scene_id and role!="guest":
		await _observe(FIRST_PARTY.find(role))
		await _counter()
	elif scene_id:
		await _arrival()
	await until(func(): return not party.active,"rest of relay",ROUND_TIMEOUT)

func _resumed() -> void:
	var now:float = (before.world.day-1)*Plan.D+before.world.seconds
	var saved := Diary.new(WEAVER,life.lines,now)
	var d:Diary = life.table.people[WEAVER]
	verify(absf(sky.elapsed_seconds()-now)<.001 and saved.restore(before.living[WEAVER]) and
			d.at(now).distance_to(saved.at(now))<.01 and d.money==saved.money and
			absf(d.due-saved.due)<.001 and not d.wages and not d.stock,"one paused overnight delivery")
	print("LIFE resumed Tess at ",d.at(now)," at ",Plan.stamp(now)," before the arches")

func _verify_owner() -> void:
	verify(party.slot==COAST_ORDER.find(role),"assigned new seat")
	var p := _position(FIRST_PARTY.find(role))
	if role=="guest":
		p = VISIT
	elif role=="host":
		p = K.MOSS+OFF_ROAD[0]
	verify(room.outside and room.actor.position.distance_to(BridgePlan.base(p))<.8,
			"same observer pitch after changing seats "+str(room.actor.position)+" vs "+str(p))

func _position(i:int) -> Vector2:
	var point := Posts.station(i,life.lines)
	return Vector2(point.x,point.z)

func _high_pass() -> void:
	verify_roster()
	sky.day = 1
	sky.weather_seed = SEED
	sky.seconds = Posts.START_HOUR*H
	life.start({})
	for i in FIRST_PARTY.size():
		_point(i,_position(i))
		party.send_market(i,"")
	_time(sky.seconds)
	var pending:Diary = life.table.people[WEAVER]
	while pending.stage!=Diary.OUT:
		_time(pending.due)
	await _approach(0,0)
	await _approach(1,1)
	verify(pending.route==Paths.link(3) and pending.wages==0 and not life.actors.has(WEAVER),
			"shut down between towns with an unpaid weaver")
	verify(party.progress.save(party)==OK,"save the unseen High Pass delivery")

func _approach(post:int,seat:int) -> void:
	var d:Diary = life.table.people[WEAVER]
	var road:String = Paths.link(Posts.SURVEY[post][0])
	verify(d.route==road and d.clock and not life.actors.has(WEAVER),"unobserved "+road)
	var leg := d.clock.snapshot()
	var fraction:float = Posts.SURVEY[post][1]
	var arrives:float = leg.depart+leg.duration*fraction+(leg.wait if fraction>.5 else 0.)
	var start := arrives-PREPARE*Plan.Day.SPEED/d.speed()
	verify(start>life.table.now,"still beyond the next station")
	_time(start)
	verify(not life.actors.has(WEAVER),"cannot see the weaver from "+str(post))
	_signal("post"+str(post))
	if post==0:
		await _observe(0)
	else:
		await until(func(): return marker("passed"+str(post)),"client approach "+str(post),RALLY)
		verify(life.actors.has(WEAVER) and not life.actors.tess.prepared and not life.actors.tess.npc.visible,
				"guest-only host body without clothes")
	verify(absf(leg.depart-d.clock.snapshot().depart)<.001 and d.wages==0,
			"unchanged road time when observed")
	var away:Vector2 = VISIT if post==1 else K.MOSS+OFF_ROAD[0]+Vector2.DOWN*post
	_point(seat,away)
	await until(func(): return not life.actors.has(WEAVER),"last observer left the road")
	verify(not life.table.awake.has(WEAVER),"put the same weaver back on the clock")

func _observe(i:int) -> void:
	await until(func(): return marker("post"+str(i)),"waiting for station "+str(i),ROUND_TIMEOUT)
	await until(func(): return life.actors.has(WEAVER),"observer approach",RALLY)
	var actor = life.actors[WEAVER]
	var point:Vector3 = actor.npc.position
	var first:float = room.actor.position.distance_to(point)
	var radius:float = actor.DRAW[DISTANCES[role]]
	verify(first>radius and not actor.npc.visible and room.town.stream.distance==DISTANCES[role],
			"before viewer range "+str(first))
	var nearest := first
	var step := 0.
	var distance := 0.
	var seen := false
	var stop := Time.get_ticks_msec()+roundi(RALLY*1000)
	while Time.get_ticks_msec()<stop:
		await get_tree().process_frame
		verify(life.actors.get(WEAVER)==actor,"one continuous approach")
		var moved := point.distance_to(actor.npc.position)
		distance += moved
		step = maxf(step,moved)
		point = actor.npc.position
		var at:float = room.actor.position.distance_to(point)
		nearest = minf(nearest,at)
		seen = seen or actor.npc.is_visible_in_tree()
		if nearest<Posts.SHOULDER+1. and at>PASSING:
			break
	print("LIFE ",role," post ",i," first ",first," draw ",radius," passed ",nearest,
			" at ",sky.day," ",Plan.stamp(sky.elapsed_seconds())," metres ",distance," largest step ",step)
	verify(seen and nearest<Posts.SHOULDER+1. and step<STEP_LIMIT and distance>radius,
			"walk past this observer without a jump")
	_signal("passed"+str(i))

func _old_road() -> void:
	var d:Diary = life.table.people[WEAVER]
	verify(members.size()==4 and members[3].body.actor.position.distance_to(BridgePlan.base(VISIT))<.8,
			"the same guest returns at the coast in a different seat")
	while d.route!=Paths.link(4) and sky.day==1:
		_time(d.due)
	await _approach(2,2)
	await _approach(3,1)
	verify(sky.day==2 and d.city=="Crownmere","crossed midnight on the same walk")
	_time(d.due-PREPARE*Plan.Day.SPEED/d.speed())
	_signal("landing")
	await until(func(): return marker("gate") and d.stage==Diary.LODGING,"Tideglass after hours",RALLY)
	verify(not d.wages and d.due-life.table.now>(Plan.REST_HOURS-.1)*H,"no handover before a full night")
	# Nobody is beside the closed door. Leave the player at the quay,
	# then advance only after the last physical observer has gone.
	_point(3,K.CAIRN)
	await until(func(): return not life.actors.has(WEAVER),"leave the lodgings")
	_time(ARRIVAL*H)
	var seller:Diary = life.table.people[SITE]
	var till := seller.money
	verify(d.wages==1 and d.stock==Plan.PACKS[WEAVER] and Talk.Public.at_counter(seller,life.table.now),
			"one handover after a night in town")
	_point(1,STALL+SLOT_ONE)
	_point(2,STALL+SLOT_TWO)
	_signal("shop")
	await until(func(): return marker("quote-late") and marker("quote-fourth"),"two identical quotes",RALLY)
	_signal("buy")
	await until(func(): return marker("receipt-late") and marker("receipt-fourth"),"both decisions",RALLY)
	verify(d.stock==1 and d.wages==1 and seller.money==till+PRICE and
			members[1].story.coins+members[2].story.coins==2*START-PRICE and
			members[1].story.bag.get(GOOD,0)+members[2].story.bag.get(GOOD,0)==1,"only one signed lot sold")
	verify(party.progress.save(party)==OK,"one item and matching balance on disk")
	print("LIFE two claims at Corin’s, one sale, delivered at ",Plan.stamp(d.last_visit)," left ",d.stock)

func _arrival() -> void:
	await until(func(): return marker("landing"),"old road in the dark",ROUND_TIMEOUT)
	await until(func(): return life.actors.has(WEAVER),"guest sees the same weaver at the other end",RALLY)
	var a = life.actors[WEAVER]
	verify(not a.npc.visible,"another distant approach after reconnect")
	await until(func(): return a.stage==Diary.CHECK_IN,"walk in from the gate",RALLY)
	verify(life.actors.get(WEAVER)==a and a.npc.is_visible_in_tree(),"one actor from the gate to a bed")
	print("LIFE P2 now P4 sees Tess walk in at ",Plan.stamp(sky.elapsed_seconds()))
	_signal("gate")

func _counter() -> void:
	await until(func(): return marker("shop") and _can_talk(SITE),"find Corin",ROUND_TIMEOUT)
	await press()
	await until(func(): return room.town.chatting==SITE and "2 left" in room.hud.choices[0].text,
			"same batch on both screens")
	_signal("quote-"+role)
	await until(func(): return marker("buy"),"send both requests")
	room._respond(QUOTE)
	party.respond(QUOTE)
	await until(func(): return "Bought" in room.hud.toast.text or "lot has changed" in room.hud.toast.text,
			"accepted or stale quote")
	var won:bool = room.story.bag.get(GOOD,0)==1
	verify(room.story.coins==START-(PRICE if won else 0) and room.story.memories.contacts.is_empty(),
			"a purchase cannot buy a friendship")
	_signal("receipt-"+role)
