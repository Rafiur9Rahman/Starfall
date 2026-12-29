extends "res://room_3d/town_check.gd"
## The same sparse schedule, atlas, physical actors and sales as in the room.
const Table := preload("res://room_3d/life_timetable.gd")
const Book := preload("res://room_3d/life_book.gd")
const Public := preload("res://room_3d/life_public.gd")
const Talk := preload("res://room_3d/life_talk.gd")
const Diary := Table.Diary
const Paths := Table.Paths
const Plan := Table.Plan
const H := Plan.H
const DT := 1./20.
const SEED := 713
const DAY_HOURS := Plan.D/H
const FOUNDRY_WORKS_DAY := 4
const FOUNDRY_TRAIL := 6
const LAMP_DAY := 5
const BEFORE_CHARTS := 9.55
const LAST_LAMP_HOUR := 23.
const PIER_HOUR := 16.
const BEFORE_GRAIN := 7.
const GRAIN_VISIT_LIMIT := DAY_HOURS+11.
const LATE_GRAIN := 4.*H
const GRAIN_ON_ROAD := 8.5
const NOON := 12.
const OLD_ROAD := 4
const HIGH_PASS := 3
const BEFORE_THAW := 12.75
const LATE_RETURN := 21.5
var life
var lines:Paths
var sky:Plan.Day

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(5)
	room._travel(true,false)
	await frames(5)
	life = room.living
	lines = life.lines
	sky = room.world_time
	sky.weather_seed = SEED
	_plans()
	_repairs()
	_trip_check()
	_sales()
	_friends()
	_survey()
	_observe("bryn",11.35,22.25)
	_observe("orla",8.32,16.5)
	_observe("tess",9.95,30.5)
	_observe(Plan.NAVIGATOR,BEFORE_CHARTS,18.5)
	_observe("lark",9.93,17.2)
	# A full closure adds over two kilometres. Follow the actual carrier
	# all the way to Una instead of stopping at the first route choice.
	_observe(Plan.GRAIN,BEFORE_GRAIN,16.)
	var morning := (FOUNDRY_WORKS_DAY-1)*DAY_HOURS
	_observe(Plan.GRAIN,morning+BEFORE_GRAIN,morning+GRAIN_VISIT_LIMIT,FOUNDRY_TRAIL)
	var lamps := (LAMP_DAY-1)*DAY_HOURS
	_observe(Plan.NAVIGATOR,lamps+BEFORE_CHARTS,lamps+LAST_LAMP_HOUR,Plan.CAUSEWAY)
	_charts()
	print("REGIONAL LIVES failures: ",errors)
	get_tree().quit(int(errors>0))

func _prepare(start_hour:float) -> Table:
	var table := Table.new(lines,sky)
	table.open({},start_hour*H)
	return table

# Use the same waits as a conversation, and JSON checkpoints at the
# fork. The observer must not buy a shortcut or advance a second wage.
func _repairs() -> void:
	var start := (FOUNDRY_WORKS_DAY-1)*DAY_HOURS
	var late := _prepare(start+BEFORE_GRAIN)
	var carrier:Diary = late.people[Plan.GRAIN]
	carrier.delay(late.now+LATE_GRAIN,late.now)
	late.advance((start+NOON)*H)
	var opening:float = Plan.works(late.now)[1]
	verify(carrier.stage==Diary.WAIT and carrier.due==opening and carrier.city==Paths.SUN
			and carrier.wages==0 and carrier.stock==0,"delayed grain waits instead of crossing Kingsway twice")
	var resumed := Table.new(lines,sky)
	if not resumed.open(_json(late.snapshot()),late.now):
		verify(false,"reopen while waiting for the forge road")
		return
	resumed.advance(opening)
	var after:Diary = resumed.people[Plan.GRAIN]
	verify(after.stage==Diary.OUT and after.route==Paths.link(FOUNDRY_TRAIL,true)
			and after.clock.metres(opening)==0.,"start the direct walk at the posted opening after reload")
	var until := (start+DAY_HOURS+NOON)*H
	resumed.advance(until)
	late.advance(until)
	verify(after.wages==1 and after.stock==Plan.PACKS.ena and _equal(resumed.snapshot(),late.snapshot()),
			"uninterrupted and resumed grain deliveries supply Una once")

	# Already on the way when the sign changes. Finish the diversion
	# even if somebody kept Ena talking through the reopening.
	var detour := _prepare(start+BEFORE_GRAIN)
	carrier = detour.people[Plan.GRAIN]
	detour.advance((start+GRAIN_ON_ROAD)*H)
	detour.advance(carrier.due)
	if carrier.stage!=Diary.BREAK or carrier.city!="Crownmere":
		verify(false,"first meal on the diversion")
		return
	carrier.delay(opening,detour.now)
	detour.advance(opening)
	resumed = Table.new(lines,sky)
	if not resumed.open(_json(detour.snapshot()),detour.now):
		verify(false,"reopen at the meal after the repair")
		return
	resumed.advance(carrier.due)
	detour.advance(carrier.due)
	verify(carrier.route==Paths.link(HIGH_PASS,true) and carrier.stage==Diary.OUT
			and _equal(detour.snapshot(),resumed.snapshot()),"carry on to Cairnwatch after the repair")

	var wool := _prepare(0.)
	wool.advance((DAY_HOURS+BEFORE_THAW)*H)
	var weaver:Diary = wool.people[Plan.WEAVER]
	verify(weaver.stage==Diary.RETURN and weaver.route==Paths.link(OLD_ROAD,true)
			and weaver.clock.metres(wool.now)>0.,"set out before the pass thaws nine hours up the road")

	# A late departure on the preceding night reaches the next
	# transfer during the long closure. Choose the coast at the fork.
	var night := _prepare(LATE_RETURN)
	var end := Diary.new(Plan.WEAVER,lines,night.now)
	end.stage = Diary.TO_STOP
	end.route = lines.route(end.who,Paths.VISIT,true)
	end.city = end.job.to
	end.due = night.now
	end.transition(night)
	verify(end.stage==Diary.RETURN and end.route==Paths.link(Plan.PIER_WALK)
			and end.choice=="detour","check tomorrow's pass before leaving Tideglass")

func _plans() -> void:
	var env := _prepare(7.)
	var seen := {}
	for i in range(7,57):
		env.advance(i*H)
		for who in ["ena","bryn","orla","tess","nima","lark","elsie","fenn"]:
			var d:Diary = env.people[who]
			if seen.get(who)!=d.stage and i<36:
				seen[who] = d.stage
				print(who,"  t+",i,"h  ",d.stage,"  ",d.route,"  until ",Plan.stamp(d.due),"  ",d.choice)
		if i==9:
			verify(env.people.bryn.stage==Diary.WAIT and env.people.bryn.choice=="repair" and not env.people.bryn.stock,
					"Bryn waits for Forest Pass, no early stock")
		if i==12:
			verify(env.people.bryn.route==Paths.link(1,true),"Bryn walks out after the announced reopening")
			verify(env.people.tess.route==Paths.link(3),"wool over the High Pass")
		if i==16:
			var pair:Diary = env.people.lark
			verify(pair.met_at>0. and pair.met_at==env.people.elsie.met_at and pair.helping and
					pair.at(env.now).distance_to(env.people.elsie.at(env.now))<2., "Lark and Elsie fit the sail without a player")
			verify(env.people.ena.stock>0,"delivered wheat supplies the shift kitchen")
		if i==23:
			verify(env.people.bryn.stage==Diary.LODGING and not env.people.bryn.stock,
					"late arrival goes through the guest door, no sale at a closed counter")
		if i==24:
			verify(env.people.tess.route==Paths.link(4) and env.people.tess.wages==0,
					"second leg crosses midnight without settling early")
		if i==32:
			verify(env.people.bryn.stock==Plan.PACKS.bryn and env.people.bryn.wages==1,
					"the next morning’s opening unlocks three skillets once")
	var rewind := _prepare(7.)
	rewind.advance(24.*H)
	var replacement := Table.new(lines,sky)
	verify(replacement.open(_json(rewind.snapshot()),rewind.now),"read the whole overnight ledger")
	replacement.advance(env.now)
	verify(_equal(env.snapshot(),replacement.snapshot()),"same wages, meetings, routes and waits across elapsed-time partitions")
	var blocked := _prepare(BEFORE_GRAIN)
	var carter:Diary = blocked.people.ena
	blocked.advance(Plan.D)
	var slept := carter.due
	verify(carter.stage==Diary.HOME and slept>Plan.D+carter.job.rise*H and slept<Plan.D+carter.job.leave*H,
			"rest past the usual wake-up when there is still time to reach work")
	blocked.advance(((FOUNDRY_WORKS_DAY-1)*DAY_HOURS+GRAIN_ON_ROAD)*H)
	var prior := carter.wages
	var old_stock := carter.stock
	verify(carter.choice=="detour" and carter.route!=Paths.link(FOUNDRY_TRAIL,true),"all-day works divert a real carrier onto another link")
	blocked.advance(carter.due)
	var fork := lines.itinerary(carter.job.from,carter.job.to,FOUNDRY_TRAIL)
	var resuming := Table.new(lines,sky)
	verify(carter.stage==Diary.BREAK and carter.city=="Crownmere" and carter.choice=="detour" and
			carter.wages==prior and carter.stock==old_stock,"break at the first stop with cargo still in hand")
	if resuming.open(_json(blocked.snapshot()),blocked.now):
		resuming.advance(carter.due)
		var traveller:Diary = resuming.people[Plan.GRAIN]
		verify(traveller.stage==Diary.OUT and traveller.route==fork[1],
				"continue the posted diversion across the pass after a saved rest")
		var finish := ((FOUNDRY_WORKS_DAY-1)*DAY_HOURS+GRAIN_VISIT_LIMIT)*H
		blocked.advance(finish)
		resuming.advance(finish)
		verify(traveller.wages==prior+1 and traveller.stock==Plan.PACKS.ena and
				_equal(resuming.snapshot(),blocked.snapshot()),"same overnight delivery with and without the restart")
	else:
		verify(false,"restore the rest on the diversion")
	var no_show := _prepare(10.1)
	var performer:Diary = no_show.people.lark
	performer.delay(no_show.now+6.*H,no_show.now)
	no_show.advance(19.*H)
	verify(performer.met_at==0. and no_show.people.elsie.met_at==0.,"a missed appointment keeps the lanterns down")

# Compare the fifth shift with the normal crossing. Stop during the
# second road, then again inside the capital. Neither stop is a sale.
func _charts() -> void:
	var start := (LAMP_DAY-1)*Plan.D
	var env := _prepare(BEFORE_GRAIN)
	env.advance(start+BEFORE_CHARTS*H)
	var n:Diary = env.people[Plan.NAVIGATOR]
	var prior := n.wages
	var old_money := n.money
	var voice := Talk.Memory.new().get_contact(Plan.NAVIGATOR)
	verify(n.stage==Diary.WORK and "lamps" in Talk.line(n,voice,false,env.now),
			"Nima explains the lamp work before setting out")
	env.advance(start+PIER_HOUR*H)
	verify(n.route==Paths.link(Plan.PIER_WALK) and n.city=="Tideglass" and n.wages==prior and
			"Pier Walk" in Talk.line(n,voice,false,env.now),"charts on Pier Walk after a meal at Tideglass")
	var copy := Table.new(lines,sky)
	if not copy.open(_json(env.snapshot()),env.now):
		verify(false,"restore the Pier Walk leg")
		return
	var night := start+LAST_LAMP_HOUR*H
	env.advance(night)
	copy.advance(night)
	verify(n.stage==Diary.LODGING and n.city==Paths.STAR and n.wages==prior and
			n.money==old_money-Plan.PACKED_LUNCH-Plan.DINNER-Plan.RENT and _equal(copy.snapshot(),env.snapshot()),
			"miss closing time, pay for one bed and keep the same sealed charts")
	var morning := Table.new(lines,sky)
	if not morning.open(_json(copy.snapshot()),night):
		verify(false,"restore Nima at the inn")
		return
	var leaving := n.due
	env.advance(leaving)
	morning.advance(leaving)
	verify(n.stage==Diary.CHECK_OUT and "charts" in Talk.line(n,voice,false,env.now),
			"Nima leaves on foot after a night at the inn")
	var finish := leaving+2.*H
	env.advance(finish)
	morning.advance(finish)
	verify(n.wages==prior+1 and n.last_visit>=leaving and _equal(morning.snapshot(),env.snapshot()),
			"one chart delivery the next morning after two restarts")

func _json(value:Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(value,"",false,true))

# Day five can put two neighbouring doubles on opposite sides of the
# JSON round trip. Bound the absolute error even for very old worlds.
const TRIP_TOLERANCE := 1e-8

func _same_trip(a:Dictionary,b:Dictionary) -> bool:
	if a.is_empty() or b.is_empty():
		return a.is_empty() and b.is_empty()
	for trip in [a,b]:
		if trip.size()!=Diary.Clock.FIELDS.size() or not trip.has_all(Diary.Clock.FIELDS):
			return false
	if a.version!=b.version or a.route!=b.route:
		return false
	for key in ["depart","duration","from_m","stop_m","wait"]:
		var difference := absf(a[key]-b[key])
		if not is_finite(difference) or difference>TRIP_TOLERANCE:
			return false
	return true

func _trip_check() -> void:
	var trip := {version=Diary.Clock.VERSION,route="link/10/back",depart=410415.9618462176,
			duration=25888.696893568962,from_m=0.,stop_m=535.0330691337585,wait=1188.}
	var saved := _json(trip)
	saved.depart = 410415.9618462175
	var ok := _same_trip(trip,saved) and not _same_trip(trip,{})
	for key in Diary.Clock.FIELDS:
		var changed := saved.duplicate()
		if key=="route":
			changed.route = "link/10"
		else:
			changed[key] += 1. if key=="version" else .0001
		ok = ok and not _same_trip(trip,changed)
		changed.erase(key)
		ok = ok and not _same_trip(trip,changed)
	verify(ok,"rounding survives a JSON trip, changed or missing journey fields do not")

func _equal(a:Dictionary,b:Dictionary) -> bool:
	if a.size()!=b.size() or not b.has_all(a.keys()):
		return false
	for id in a:
		if a[id].size()!=b[id].size() or not b[id].has_all(a[id].keys()):
			return false
		for k in a[id]:
			if k=="trip":
				if _same_trip(a[id][k],b[id][k]):
					continue
			elif a[id][k] is float and absf(a[id][k]-b[id][k])<.001:
				continue
			elif a[id][k]==b[id][k]:
				continue
			print("Mismatch ",id," ",k," ",JSON.stringify([a[id][k],b[id][k]],"",true,true))
			return false
	return true

func _sales() -> void:
	var env := _prepare(7.)
	env.advance(32.*H)
	var d:Diary = env.people.fenn
	var buyer := Story.new()
	var other := Story.new()
	var sale := Public.offer(d,buyer,env)
	verify(not sale.is_empty(),"the bell keeper covers Orla’s hardware counter")
	if sale.is_empty():
		return
	var balance:int = buyer.coins
	var lot:int = env.people.bryn.stock
	var request:String = sale[0]
	buyer.coins = 0
	life.public_life.buy(d,request,buyer,env)
	verify(not buyer.bag.has("iron_pan") and env.people.bryn.stock==lot,"empty purse leaves the lot untouched")
	buyer.coins = balance
	buyer.bag = {"iron_pan":Story.Goods.STACK_LIMIT}
	life.public_life.buy(d,request,buyer,env)
	verify(buyer.coins==balance and env.people.bryn.stock==lot,"full stack refuses before charging")
	buyer.bag.clear()
	life.public_life.buy(d,request,buyer,env)
	life.public_life.buy(d,request,buyer,env)
	life.public_life.buy(d,request,other,env)
	verify(buyer.coins==balance-Story.Goods.ITEMS.iron_pan.buy and buyer.bag.iron_pan==1 and
			not other.bag.has("iron_pan") and env.people.bryn.stock==lot-1,"race and duplicate quote settle once")
	var copy := Table.new(lines,sky)
	copy.open(_json(env.snapshot()),env.now)
	verify(copy.people.bryn.stock==lot-1 and copy.people.fenn.money==d.money,"saved stock and till survive the interrupted shift")

func _friends() -> void:
	var a := Story.new()
	var b := Story.new()
	var other := Story.new()
	var env := _prepare(7.5)
	life.table = env
	var rue:Diary = env.people.rue
	Talk.answer(rue,Talk.NAME,a,room,life)
	Talk.answer(rue,Talk.PROMISE,a,room,life)
	for i in 20:
		Talk.answer(rue,Talk.NAME,a,room,life)
		Talk.answer(rue,Talk.PROMISE,a,room,life)
		Talk.answer(rue,Talk.Old.LIFE,a,room,life)
	verify(a.memories.contacts.rue.days==1 and not a.memories.contacts.rue.kept,"a repeated line cannot manufacture friendship")
	env.advance(17.*H)
	Talk.answer(rue,Talk.SHARE,b,room,life)
	verify(not b.memories.contacts.rue.kept and a.memories.contacts.rue.promise>0,"B’s lunch cannot fulfil A’s promise")
	Talk.answer(rue,Talk.KEEP,a,room,life)
	verify(a.memories.contacts.rue.kept and other.memories.contacts.is_empty() and rue.wages==1,
			"one public delivery, two different memories and a stranger")
	verify(Talk.answer(rue,Talk.CONFIDE,a,room,life).is_empty(),"a meeting alone does not unlock a confidence")
	for day in [2,3]:
		sky.day = day
		env.advance((day-1)*Plan.D+7.*H)
		for limit in 32:
			if rue.stage==Diary.VISIT and rue.choice!="late":
				break
			env.advance(rue.due)
		Talk.answer(rue,Talk.SHARE,a,room,life)
	var reply := Talk.answer(rue,Talk.CONFIDE,a,room,life)
	verify("envelopes" in reply and a.memories.contacts.rue.confidence and not b.memories.contacts.rue.confidence,
			"shared time on distinct days earns a private confidence")
	sky.day = 1

func _survey() -> void:
	var starts := {}
	var env := _prepare(7.)
	for id in Plan.JOBS:
		if id==Plan.DRIVER:
			continue
		var mat := lines.point(id+"/walk")
		verify(not starts.has(mat) and mat.is_finite(),"distinct doorstep for "+id)
		starts[mat] = true
		var job:Dictionary = Plan.JOBS[id]
		if job.from!=job.to:
			var legs := lines.itinerary(job.from,job.to)
			verify(lines.point(id+"/approach",true)==lines.point(legs.front()) and
					lines.point(legs.back(),true)==lines.point(id+"/visit"),"gate connectors for "+id)
	var time := Time.get_ticks_usec()
	for i in 100:
		env.advance((i+1)*Plan.D)
	var elapsed := Time.get_ticks_usec()-time
	print("100 days  events=",env.events," total_us=",elapsed," record_bytes=",JSON.stringify(env.snapshot()).length())
	for id in env.people:
		var d:Diary = env.people[id]
		verify(d.money>=0 and d.wages>10 and d.wages<=d.round_id and d.fares<=d.round_id,
				id+" settles each shift at most once over 100 days")

# Observe the cast at a fixed 20 Hz. Put the observer 5 m to the side
# while the resident's own velocity, collisions and clocks control the trip.
func _observe(id:String,start:float,end:float,closed:=-1) -> void:
	sky.day = floori(start/DAY_HOURS)+1
	sky.seconds = fposmod(start,DAY_HOURS)*H
	var history := _prepare(BEFORE_GRAIN)
	history.advance(sky.elapsed_seconds())
	life.start(history.snapshot())
	var d:Diary = life.table.people[id]
	var prior := d.wages
	room.actor.position = d.at(sky.elapsed_seconds())+Vector3.RIGHT*5.
	life.tick(DT)
	var prev := d.at(sky.elapsed_seconds())
	var travel := 0.
	var largest := 0.
	var passed := []
	var blocked := 0.
	while sky.elapsed_seconds()<end*H and d.active():
		if not life.actors.has(id):
			break
		if id==Plan.GRAIN and d.wages>prior:
			break
		if d.route not in passed:
			passed.append(d.route)
		room.actor.position = prev+Vector3.RIGHT*5.
		sky.advance(DT)
		life.tick(DT)
		if not life.actors.has(id):
			break
		var pos:Vector3 = life.actors[id].npc.position
		var step := prev.distance_to(pos)
		if step>.21:
			print("Excess step ",id," ",step," ",prev," ",pos," ",d.route)
		blocked = blocked+DT if step<.00005 and d.clock and not d.clock.stopped(life.table.now) else 0.
		if blocked>10.:
			print("Stuck ",id," ",pos," ",d.route," offset ",d.offset)
			break
		travel += step
		largest = maxf(largest,step)
		prev = pos
	print("Physical ",id," t=",sky.elapsed_seconds()/H," m=",travel," max=",largest," via ",passed)
	var expected := lines.itinerary(d.job.from,d.job.to,closed)
	var measured := 0.
	var used := passed.filter(func(leg:String): return leg.begins_with("link/"))
	for road in expected:
		measured += lines.lengths[road]
	var complete := used.slice(0,expected.size())==expected
	if id==Plan.GRAIN:
		verify(used==expected and d.wages==prior+1 and d.stock==Plan.PACKS.ena and d.stage==Diary.VISIT and
				(sky.day==1 if closed<0 else sky.day==FOUNDRY_WORKS_DAY+1),
				"four loaves once at Una’s counter after %d measured leg(s)"%expected.size())
	if id==Plan.NAVIGATOR and closed==Plan.CAUSEWAY:
		verify(used==expected and Paths.link(Plan.PIER_WALK) in used and d.wages==prior and d.stage==Diary.LODGING,
				"walk through Tideglass and the east gate into Starfall lodging")
	verify(complete and blocked<10. and travel>=measured*.95 and largest<.22,
			"bounded observed movement on "+id+"’s surveyed route")
