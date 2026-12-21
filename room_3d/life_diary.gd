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
const MOVING := [COMMUTE,DEPART,OUT,WALK_IN,TO_STOP,RETURN,UNLOAD,BED,CHECK_IN,CHECK_OUT,STEP,ALIGHT]
const STANDING := [HOME,WORK,VISIT,BOARD,FINISH,WAIT,BREAK,LODGING]
const CHOICES := ["","coach","prefers_foot","rain","saving","missed","repair","detour","shower","night","foot","late"]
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
var fares := 0
var returning := false
var fed := false
var shift := 0.
var offset := Vector3.ZERO

func _init(id:String, network:Paths, start:float) -> void:
	who = id
	job = Plan.JOBS[id]
	lines = network
	city = job.from
	money = job.purse
	route = lines.route(who,Paths.WALK,true)
	due = Plan.day_start(start)+job.rise*H
	if id==Plan.DRIVER:
		route = Paths.COACH+Paths.REVERSE
		stage = WAIT

func at(now:float) -> Vector3:
	return clock.position(now) if clock else lines.point(route,true)

func speed() -> float:
	return clock.speed()*Day.SPEED if clock else 0.

func indoors() -> bool:
	return stage in [HOME,LODGING]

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
	var started := clock.begin(id,lines.paths[id],time,duration,.5,pause)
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

func _sleep(at_time:float) -> void:
	_meal(at_time,Plan.DINNER)
	money = maxi(0,money-Plan.RENT)
	_hold(HOME,Plan.next_hour(at_time+Plan.REST_HOURS*H,job.rise))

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
	var alternate := lines.itinerary(city,goal,works[0])
	if alternate.is_empty() or alternate.front()!=direct.front():
		var wait:float = works[1]-time
		if alternate.is_empty() or wait<=Plan.WAIT_TOLERANCE:
			choice = "repair"
			_hold(WAIT,works[1])
			return
		choice = "detour"
	elif choice in ["repair","shower","night"]:
		choice = "foot"
	var id:String = alternate.front()
	if id==Paths.MAIL_ROAD and Plan.rainy(env.day,time):
		id = Paths.BANK
	var rest := Plan.LONG_BREAK if lines.lengths[id]>=Plan.LONG_TRIP else Plan.SHORT_BREAK
	_go(RETURN if returning else OUT,id,time,Plan.COACH_PACE if choice=="coach" else job.pace,
			0. if choice=="coach" else rest)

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
	if choice=="coach" and env.people[Plan.DRIVER].stage==BOARD:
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

# One working coach, including the unbooked outward run. A wet service
# waits at the stile overnight. A passenger cannot summon another coach.
func _drive(env,time:float) -> void:
	match stage:
		WAIT:
			round_id += 1
			shift = Plan.day_start(time)
			_go(OUT,Paths.COACH,time,job.pace)
		OUT:
			city = job.to
			_meal(time,Plan.DINNER)
			_hold(BOARD,Plan.next_hour(time,job.coach))
		BOARD:
			if Plan.rainy(env.day,time):
				choice = "rain"
				_hold(BOARD,time+D)
			else:
				choice = ""
				_go(RETURN,Paths.COACH+Paths.REVERSE,time,job.pace)
		RETURN:
			city = job.from
			wages += 1
			money = mini(money+job.wage,Plan.Money.MAXIMUM)
			_meal(time,Plan.DINNER)
			_hold(WAIT,Plan.next_hour(time,job.rise))

func transition(env) -> void:
	var time := due
	if who==Plan.DRIVER:
		_drive(env,time)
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
			if Plan.rainy(env.day,time) and choice=="":
				choice = "shower"
				_hold(WORK,time+Plan.WAIT_OUT_RAIN*H)
			else:
				_go(DEPART,lines.route(who,Paths.APPROACH),time)
		DEPART, WAIT, BREAK, CHECK_OUT:
			_road(env,time)
		OUT,RETURN:
			city = Paths.destination(route)
			if riding():
				_go(ALIGHT,"alight",time,lines.lengths.alight*Day.SPEED/Plan.BOARDING)
				return
			if city!=(job.from if returning else job.to):
				_meal(time,Plan.PACKED_LUNCH)
				_hold(BREAK,time+Plan.RELIEF)
			else:
				_road(env,time)
		CHECK_IN:
			_meal(time,Plan.DINNER)
			_hold(LODGING,Plan.next_hour(time,Plan.OPENS))
		WALK_IN:
			_meet(env,time)
		LODGING:
			_go(CHECK_OUT,who+"/lodging"+Paths.REVERSE,time)
		VISIT:
			_go(TO_STOP,lines.route(who,Paths.VISIT,true),time)
		TO_STOP:
			_return(env,time)
		BOARD:
			# Delaying the passenger does not delay the scheduled carriage.
			if absf(time+Plan.BOARDING-env.people[Plan.DRIVER].due)>.001:
				choice = "missed"
				_road(env,time)
			else:
				_go(STEP,"step",time,lines.lengths.step*Day.SPEED/Plan.BOARDING)
		STEP:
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
			_sleep(time)

func snapshot() -> Dictionary:
	return {stage=stage,due=due,route=route,trip=clock.snapshot() if clock else {},
		city=city,choice=choice,money=money,round_id=round_id,last_visit=last_visit,
		last_meal=last_meal,wages=wages,fares=fares,returning=returning,fed=fed,shift=shift,
		stock=stock,met_at=met_at,helping=helping,
		offset=[offset.x,offset.z]}

func restore(record:Dictionary) -> bool:
	if not lines.paths.has(record.route):
		return false
	if record.stage in MOVING:
		clock = Clock.new()
		if not clock.restore(record.route,lines.paths[record.route],record.trip):
			return false
		if absf(clock.arrival()-record.due)>.05:
			return false
	for key in ["stage","due","route","city","choice","money","round_id","last_visit",
			"last_meal","wages","fares","returning","fed","shift","stock","met_at","helping"]:
		if record.has(key):
			set(key,record[key])
	offset = Vector3(record.offset[0],0.,record.offset[1])
	return true
