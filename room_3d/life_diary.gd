extends RefCounted
## One resident's authoritative timeline. No SceneTree, physics or random
## draws. Only the transition at 'due' can spend, earn or change plans.
const Paths := preload("res://room_3d/life_paths.gd")
const Plan := preload("res://room_3d/life_plan.gd")
const Clock := Paths.Clock
const Day := Plan.Day
const H := Plan.H
const D := Plan.D
const HOME := "home"
const COMMUTE := "commute"
const WORK := "work"
const DEPART := "depart"
const OUT := "out"
const WALK_IN := "walk_in"
const VISIT := "visit"
const TO_STOP := "to_stop"
const BOARD := "board"
const RETURN := "return"
const UNLOAD := "unload"
const FINISH := "finish"
const BED := "bed"
const WAIT := "wait"
const BREAK := "break"
const CHECK_IN := "check_in"
const LODGING := "lodging"
const CHECK_OUT := "check_out"
const STEP := "step"
const ALIGHT := "alight"
const BELLS := "bells"
const FERN := "fern"
const RING := "ring"
const BACK_TRAIL := "back_trail"
const BACK_ROAD := "back_road"
const HURT := "hurt"
const MENDING := "mending"
const LOST := "lost"
const MEMORIAL := "memorial"
const SHIFTS := [WORK,FINISH]
const MOVING := [COMMUTE,DEPART,OUT,WALK_IN,TO_STOP,RETURN,UNLOAD,BED,CHECK_IN,CHECK_OUT,STEP,ALIGHT,BELLS,FERN,BACK_TRAIL,BACK_ROAD]
const STANDING := [HOME,WORK,VISIT,BOARD,FINISH,WAIT,BREAK,LODGING,RING,HURT,MENDING,LOST,MEMORIAL]
const CHOICES := ["","coach","prefers_foot","rain","saving","missed","repair","detour","shower","night","foot","late","cover","mind_bell","danger","safe","aid","lost"]
var who:String
var job:Dictionary
var lines:Paths
var stage := HOME
var due := 0.
var route:String
var clock:Clock
var city:String
var choice := ""
var money := 0
var round_id := 0
var last_visit := 0.
var last_meal := 0.
var wages := 0
var stock := 0
var met_at := 0.
var helping := false
var care := {}

var fares := 0
var returning := false
var fed := false
var shift := 0.
var offset := Vector3.ZERO
# Only Paz needs a saved angle, and only while turning at a stop.
var team_yaw := INF

func _init(id:String, network:Paths, start:float) -> void:
	who = id
	job = Plan.JOBS[id]
	lines = network
	city = job.from
	money = job.purse
	route = lines.route(who,Paths.WALK,true)
	due = Plan.day_start(start)+job.rise*H
	if id==Plan.BELL:
		care = {hurt=0.,observed=0.,aid=0.,death=0.,warnings=0}

func at(now:float) -> Vector3:
	return clock.position(now) if clock else lines.point(route,true)

func speed() -> float:
	return clock.speed()*Day.SPEED if clock else 0.

func indoors() -> bool:
	return stage in [HOME,LODGING,MEMORIAL]

func riding() -> bool:
	return who!=Plan.DRIVER and stage==RETURN and choice=="coach"

func active() -> bool:
	return not indoors()

func _hold(next:String, until:float) -> void:
	stage = next
	due = until
	clock = null

func _go(next:String, id:String, time:float, pace:=Plan.STREET_PACE, pause:=0.) -> void:
	stage = next
	route = id
	clock = Clock.new()
	var duration:float = lines.lengths[id]*Day.SPEED/pace
	var started := clock.depart(lines.surveys[id],time,duration,.5,pause)
	assert(started,id)
	due = clock.arrival()

# A conversation, a blocked door or a passing player delays this particular
# journey. Keep only the unspent part of the scheduled break.
func delay(now:float, since:float) -> void:
	if since>=now:
		return
	if clock:
		if clock.resume(now,clock.metres(since),clock.wait_left(since)):
			due = clock.arrival()
	else:
		due += now-since

func _meal(at_time:float, cost:int) -> void:
	# Bread from home if the counter is shut or a plate is too expensive.
	fed = money>=cost
	if fed:
		money -= cost
	last_meal = at_time

func _sleep(env,at_time:float) -> void:
	_meal(at_time,Plan.DINNER)
	money = maxi(0,money-Plan.RENT)
	var rested := at_time+Plan.REST_HOURS*H
	var wake := Plan.next_hour(rested,job.rise)
	# Missing the usual wake-up is different from missing the shift. The
	# walk just completed is the reverse of tomorrow's commute. Keep the
	# full night's rest and leave only if there is time to get ready.
	var workday := Plan.day_start(rested)
	var commute:float = lines.lengths[route]*Day.SPEED/Plan.STREET_PACE
	var prep := Plan.HANDOVER+(Plan.BOARDING if who==Plan.DRIVER else 0.)
	if rested+commute+prep<=workday+job.leave*H:
		wake = maxf(rested,workday+job.rise*H)
	# A long return can miss the next departure. A local relief shift
	# can start late once Orla has slept, without waiting another day.
	if who==Plan.NURSERY and env.needs_cover() and fposmod(rested,D)<Plan.CLOSE_COUNTER*H:
		wake = maxf(Plan.day_start(rested)+job.rise*H,rested)
	_hold(HOME,wake)

func _rest(id:String) -> float:
	return Plan.LONG_BREAK if lines.lengths[id]>=Plan.LONG_TRIP else Plan.SHORT_BREAK

func _lane(id:String,day:Day,time:float) -> String:
	return Paths.BANK if id==Paths.MAIL_ROAD and Plan.rainy(day,time) else id

func _next_fork(id:String,day:Day,time:float) -> float:
	var lane := _lane(id,day,time)
	return time+lines.lengths[lane]*Day.SPEED/job.pace+_rest(lane)+Plan.RELIEF

# A sign at this junction might concern a later leg. Only avoid the
# closure if it will still matter on the walk to the posted road.
func _blocked(direct:Array,day:Day,time:float,works:Array) -> bool:
	if works[0]<0:
		return false
	for id:String in direct:
		if Paths.road_index(id)==works[0]:
			return time<works[1]
		time = _next_fork(id,day,time)
		if time>=works[1]:
			break
	return false

# A long detour makes sense when its first stop gets us closer.
# If the work will be done by lunch and the shortest way from that
# stop sends us straight back here, wait for the posted opening.
func _wait_here(path:Array,goal:String,day:Day,time:float,opens:float) -> bool:
	if stage==BREAK and choice=="detour":
		return false
	if opens-time<=Plan.WAIT_TOLERANCE:
		return true
	var next := Paths.destination(path.front())
	if next==goal or opens>_next_fork(path.front(),day,time):
		return false
	return Paths.destination(lines.itinerary(next,goal).front())==city

func _road(env, time:float) -> void:
	var goal:String = job.from if returning else job.to
	if city==goal:
		if returning:
			_go(UNLOAD,lines.route(who,Paths.APPROACH,true),time)
		else:
			_arrive(env,time)
		return
	var works := Plan.works(time)
	var direct := lines.itinerary(city,goal)
	var path := direct
	if _blocked(direct,env.day,time,works):
		path = lines.itinerary(city,goal,works[0])
		if path.is_empty() or (path.front()!=direct.front() and _wait_here(path,goal,env.day,time,works[1])):
			choice = "repair"
			_hold(WAIT,works[1])
			return
	# Check the posted work at the next transfer, including tomorrow's
	# shift. Do not start up a road just to turn around after lunch.
	if path.front()==direct.front() and direct.size()>1:
		var next := _next_fork(direct.front(),env.day,time)
		var later := Plan.works(next)
		if later[0]==Paths.road_index(direct[1]) and later[1]-next>Plan.WAIT_TOLERANCE:
			var bypass := lines.itinerary(city,goal,later[0])
			if not bypass.is_empty() and Paths.road_index(bypass.front())!=works[0]:
				path = bypass
	# A repair may finish while we are on a diversion. Keep the last
	# road behind us if there is a way forward. A saved break contains
	# the same incoming road. All searches reuse the single-link cache.
	if stage==BREAK and Paths.road_index(path.front())==Paths.road_index(route):
		var onward := lines.itinerary(city,goal,Paths.road_index(route))
		if not onward.is_empty() and Paths.road_index(onward.front())!=works[0]:
			path = onward
	if path.front()!=direct.front():
		choice = "detour"
	elif choice in ["repair","shower","night","detour"]:
		choice = "foot"
	var id := _lane(path.front(),env.day,time)
	_go(RETURN if returning else OUT,id,time,Plan.COACH_PACE if choice=="coach" else job.pace,
			0. if choice=="coach" else _rest(id))

func _arrive(_env, time:float) -> void:
	var arrival:float = time+lines.lengths[lines.route(who,Paths.VISIT)]*Day.SPEED/Plan.STREET_PACE
	var hour := fposmod(arrival,D)/H
	if (hour<Plan.OPENS or hour>=Plan.CLOSE) and lines.paths.has(who+"/lodging"):
		choice = "night"
		_go(CHECK_IN,who+"/lodging",time)
	else:
		_go(WALK_IN,lines.route(who,Paths.VISIT),time)

func _return(env,time:float) -> void:
	returning = true
	choice = Plan.coach_choice(job,time,money,env.day)
	var driver = env.people[Plan.DRIVER]
	if choice=="coach" and driver.stage==BOARD and absf(driver.due-Plan.day_start(time)-job.coach*H)<.001:
		_hold(BOARD,Plan.day_start(time)+job.coach*H-Plan.BOARDING)
	elif choice=="coach":
		choice = "missed"
		_road(env,time)
	else:
		_road(env,time)

func _meet(env,time:float) -> void:
	var hour := fposmod(time,D)/H
	# No wages for leaving a parcel on a shut doorstep.
	if hour>=Plan.OPENS and hour<Plan.CLOSE:
		last_visit = time
		money = mini(money+job.wage,Plan.Money.MAXIMUM)
		wages += 1
		stock = Plan.PACKS.get(who,0)
		_meal(time,Plan.DINNER)
		env.notice(self,time)
	else:
		choice = "late"
	_hold(VISIT,time+job.get("visit",Plan.VISIT_HOURS)*H)

# The same person walks to work, climbs in, drives, eats at the mill
# and heads home. A wet descent leaves the team and Paz in Suncrest.
func driving() -> bool:
	return who==Plan.DRIVER and stage in [OUT,RETURN,WAIT,BOARD]

func _climb(next:String,id:String,time:float) -> void:
	_go(next,id,time,lines.lengths[id]*Day.SPEED/Plan.BOARDING)

func _drive(env,time:float) -> void:
	if stage in [STEP,BOARD,WAIT]:
		team_yaw = INF
	match stage:
		HOME:
			round_id += 1
			shift = Plan.day_start(time)
			choice = ""
			_meal(time,Plan.PACKED_LUNCH)
			_go(COMMUTE,"paz/walk",time)
		COMMUTE:
			_hold(WORK,maxf(time+Plan.HANDOVER,shift+job.leave*H-Plan.BOARDING))
		WORK:
			_climb(STEP,"paz/climb",time)
		WAIT: # An earlier Phase 5 checkpoint at the bridge.
			round_id += 1
			shift = Plan.day_start(time)
			_go(OUT,Paths.COACH,time,job.pace)
		STEP:
			if city==job.from:
				_go(OUT,Paths.COACH,time,job.pace)
			else:
				_hold(BOARD,maxf(time+Plan.BOARDING,Plan.day_start(time)+job.coach*H))
		OUT:
			city = job.to
			_climb(ALIGHT,"step"+Paths.REVERSE,time)
		ALIGHT:
			if city==job.from:
				_go(BED,"paz/walk"+Paths.REVERSE,time)
			elif choice=="rain":
				_go(CHECK_IN,"paz/lodging",time)
			else:
				_go(WALK_IN,"paz/visit",time)
		CHECK_IN:
			_meal(time,Plan.DINNER)
			money = maxi(0,money-Plan.RENT)
			_hold(LODGING,Plan.next_hour(time+Plan.REST_HOURS*H,Plan.DRIVER_RETRY))
		LODGING:
			choice = ""
			_go(CHECK_OUT,"paz/lodging"+Paths.REVERSE,time)
		CHECK_OUT:
			_go(WALK_IN,"paz/visit",time)
		WALK_IN:
			_meal(time,Plan.DINNER)
			_hold(VISIT,maxf(time+Plan.HANDOVER,Plan.day_start(time)+Plan.DRIVER_READY*H))
		VISIT:
			_go(TO_STOP,"paz/visit"+Paths.REVERSE,time)
		TO_STOP:
			_climb(STEP,"step",time)
		BOARD:
			if Plan.rainy(env.day,time):
				choice = "rain"
				_climb(ALIGHT,"step"+Paths.REVERSE,time)
			else:
				choice = ""
				_go(RETURN,Paths.COACH+Paths.REVERSE,time,job.pace)
		RETURN:
			city = job.from
			wages += 1
			money = mini(money+job.wage,Plan.Money.MAXIMUM)
			_climb(ALIGHT,"paz/climb"+Paths.REVERSE,time)
		BED:
			_sleep(env,time)

func _bell_path(env,time:float) -> bool:
	match stage:
		DEPART:
			_go(BELLS,Paths.BELLS,time,job.pace)
		BELLS:
			if env.unsafe_at(time) or Plan.rainy(env.day,time):
				choice = "danger" if env.unsafe_at(time) else "shower"
				care.warnings += 1
				_hold(BREAK,time+Plan.HANDOVER)
			else:
				_go(FERN,Paths.FERN,time,job.pace)
		FERN:
			_meal(time,Plan.PACKED_LUNCH)
			_hold(RING,time+Plan.BELL_DWELL)
		HURT:
			# No observed second attack. A search party helps the keeper up.
			assisted(time,false)
		MENDING,RING:
			returning = true
			_go(BACK_TRAIL,Paths.FERN+Paths.REVERSE,time,Plan.STREET_PACE if choice in ["aid","safe"] else job.pace)
		BACK_TRAIL,BREAK:
			returning = true
			_go(BACK_ROAD,Paths.BELLS+Paths.REVERSE,time,job.pace)
		BACK_ROAD:
			_go(UNLOAD,lines.route(who,Paths.APPROACH,true),time)
		UNLOAD:
			if not choice:
				choice = "mind_bell"
			_pay_local(env,time)
		LOST,MEMORIAL:
			_hold(MEMORIAL,time+D)
		_:
			return false
	return true

func _pay_local(env,time:float) -> void:
	last_visit = time
	wages += 1
	money = mini(money+job.wage,Plan.Money.MAXIMUM)
	_meal(time,Plan.DINNER)
	env.notice(self,time)
	_hold(FINISH,maxf(shift+job.bed*H,time+Plan.HANDOVER))

func hurt(time:float) -> void:
	care.hurt = time
	care.observed = 0.
	care.aid = 0.
	choice = "danger"
	_hold(HURT,time+Plan.RESCUE_SECONDS*Day.SPEED)

func assisted(time:float,player:bool) -> void:
	choice = "aid" if player else "safe"
	care.aid = time
	_hold(MENDING,time+Plan.RECOVER_SECONDS*Day.SPEED)

func lost(time:float) -> void:
	care.death = time
	choice = "lost"
	_hold(LOST,time+Plan.RELIEF)

func leaving_meeting() -> bool:
	if who==Plan.BELL:
		return stage in [FINISH,LOST]
	if who==Plan.NURSERY and choice=="cover":
		return stage==FINISH
	return stage==VISIT and choice!="late"

func transition(env) -> void:
	var time := due
	if who==Plan.DRIVER:
		_drive(env,time)
		return
	if who==Plan.BELL and _bell_path(env,time):
		return
	match stage:
		HOME:
			shift = Plan.day_start(time)
			round_id += 1
			returning = false
			helping = false
			choice = ""
			_meal(time,Plan.PACKED_LUNCH)
			_go(COMMUTE,lines.route(who,Paths.WALK),time)
		COMMUTE:
			_hold(WORK,maxf(shift+job.leave*H,time+Plan.HANDOVER))
		WORK:
			if who==Plan.NURSERY and env.needs_cover():
				choice = "cover"
				_pay_local(env,time)
			elif who==Plan.BELL and care.hurt>0 and time-care.hurt<Plan.REST_SHIFT*D:
				choice = "safe"
				_pay_local(env,time)
			elif Plan.rainy(env.day,time) and choice=="":
				choice = "shower"
				_hold(WORK,time+Plan.WAIT_OUT_RAIN*H)
			else:
				_go(DEPART,lines.route(who,Paths.APPROACH),time)
		DEPART, WAIT, BREAK, CHECK_OUT:
			_road(env,time)
		OUT,RETURN:
			city = Paths.destination(route)
			if riding():
				_climb(ALIGHT,"alight",time)
				return
			if city!=(job.from if returning else job.to):
				_meal(time,Plan.PACKED_LUNCH)
				_hold(BREAK,time+Plan.RELIEF)
			else:
				_road(env,time)
		CHECK_IN:
			_meal(time,Plan.DINNER)
			money = maxi(0,money-Plan.RENT)
			var rested := time+Plan.REST_HOURS*H
			var opens := Plan.day_start(rested)+Plan.OPENS*H
			if fposmod(rested,D)>=Plan.CLOSE*H:
				opens += D
			_hold(LODGING,maxf(rested,opens))
		WALK_IN:
			_meet(env,time)
		LODGING:
			_go(CHECK_OUT,who+"/lodging"+Paths.REVERSE,time)
		VISIT:
			_go(TO_STOP,lines.route(who,Paths.VISIT,true),time)
		TO_STOP:
			if choice=="late" and lines.paths.has(who+"/lodging"):
				# A conversation on the last street can miss closing time
				# even when the original ETA was fine. Keep the same cargo.
				choice = "night"
				_go(CHECK_IN,who+"/lodging",time)
			else:
				_return(env,time)
		BOARD:
			# Delaying the passenger does not delay the scheduled carriage.
			if env.people[Plan.DRIVER].stage!=BOARD or absf(time+Plan.BOARDING-env.people[Plan.DRIVER].due)>.001:
				choice = "missed"
				_road(env,time)
			else:
				_climb(STEP,"step",time)
		STEP:
			var driver = env.people[Plan.DRIVER]
			driver.money = mini(driver.money+Plan.FARE,Plan.Money.MAXIMUM)
			money -= Plan.FARE
			fares += 1
			_go(RETURN,Paths.COACH+Paths.REVERSE,time,Plan.COACH_PACE)
		ALIGHT:
			_go(UNLOAD,lines.route(who,Paths.APPROACH,true),time)
		UNLOAD:
			_hold(FINISH,maxf(shift+job.bed*H,time+Plan.HANDOVER))
		FINISH:
			_go(BED,lines.route(who,Paths.WALK,true),time)
		BED:
			_sleep(env,time)

func snapshot() -> Dictionary:
	var record := {stage=stage,due=due,route=route,trip=clock.snapshot() if clock else {},
		city=city,choice=choice,money=money,round_id=round_id,last_visit=last_visit,
		last_meal=last_meal,wages=wages,fares=fares,returning=returning,fed=fed,shift=shift,
		stock=stock,met_at=met_at,helping=helping,
		offset=[offset.x,offset.z]}
	if is_finite(team_yaw):
		record.team_yaw = team_yaw
	if not care.is_empty():
		record.care = care.duplicate()
	return record

func restore(record:Dictionary) -> bool:
	team_yaw = record.get("team_yaw",INF)
	if record.has("care"):
		care = record.care.duplicate()
		care.warnings = int(care.warnings)
	if not lines.paths.has(record.route):
		return false
	if record.stage in MOVING:
		clock = Clock.new()
		if not clock.load_trip(lines.surveys[record.route],record.trip):
			return false
		if absf(clock.arrival()-record.due)>.05:
			return false
	for key in ["stage","due","route","city","choice","money","round_id","last_visit",
			"last_meal","wages","fares","returning","fed","shift","stock","met_at","helping"]:
		if record.has(key):
			set(key,record[key])
	offset = Vector3(record.offset[0],0.,record.offset[1])
	return true
