extends "res://room_3d/town_check.gd"
## One carriage, a paid passenger and a driver who can leave it at a stop.
const Table := preload("res://room_3d/life_timetable.gd")
const Stand := preload("res://room_3d/life_stand.gd")
const Records := preload("res://room_3d/life_records.gd")
const Plan := Table.Plan
const Diary := Table.Diary
const Paths := Table.Paths
const H := Plan.H
const D := Plan.D
const DT := 1./30.
const SEED := 713
const LAST_CALL := Plan.COACH_BACK*H
const SAMPLE_DAYS := 50
const TRIP_LIMIT := 30000
const SHOULDER := Vector3.RIGHT*4.8
var life
var sky:Plan.Day

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(6)
	var cart:Stand.Coach = room.living.stand.cart
	verify(is_instance_valid(cart) and not cart.visible and cart.wheels.size()==4 and cart.horse.get_parent()==cart,
			"the mail coach is complete and hidden before the first crossing")
	room._travel(true,false)
	await frames(5)
	sky = room.world_time
	sky.weather_seed = SEED
	life = room.living
	_books()
	_budget()
	_rain()
	_parked()
	_watch()
	verify(is_instance_valid(cart) and life.stand.cart==cart,"the same coach serves both stops after a full shift")
	print("MAIL COACH failures: ",errors)
	get_tree().quit(int(errors>0))

func _open(hour:float) -> Table:
	var service := Table.new(life.lines,sky)
	service.open({},7.*H)
	service.advance(hour*H)
	return service

func _reopen(service:Table) -> Table:
	var clock := {seed=SEED,day=floori(service.now/D)+1,seconds=fposmod(service.now,D)}
	var records:Dictionary = JSON.parse_string(JSON.stringify(service.snapshot(),"",false,true))
	var copy := Table.new(life.lines,sky)
	verify(Records.valid(records,clock) and copy.open(records,service.now),
			"reopen at "+Plan.stamp(service.now)+" with Paz in "+service.people.paz.stage)
	return copy if copy.people else service

func _books() -> void:
	var cash := Plan.FARE+Plan.RESERVE
	for wallet in [0,cash-1,cash]:
		var service := _open(16.8)
		var courier:Diary = service.people.rue
		var driver:Diary = service.people.paz
		courier.money = wallet
		var till := driver.money
		service.advance(LAST_CALL-Plan.BOARDING*.5)
		var rides:bool = wallet>=cash
		verify((courier.stage==Diary.STEP if rides else courier.choice=="saving") and
				courier.money==wallet and not courier.fares and driver.money==till,"no charge before departure at %dc"%wallet)
		service = _reopen(service)
		service.advance(LAST_CALL)
		service = _reopen(service)
		service.advance(LAST_CALL+H)
		driver = service.people.paz
		courier = service.people.rue
		var ticket := Plan.FARE if rides else 0
		verify(driver.stage==Diary.RETURN and courier.stage==Diary.RETURN and courier.riding()==rides and
				courier.money==wallet-ticket and courier.fares==int(rides) and driver.money==till+ticket,
				"money changes hands once at %dc"%wallet)
	var after := _open(21.)
	var income:int = Plan.JOBS.paz.purse+Plan.FARE+Plan.JOBS.paz.wage
	var spent := Plan.PACKED_LUNCH+Plan.DINNER*2+Plan.RENT
	verify(after.people.paz.stage==Diary.HOME and after.people.paz.money==income-spent,
			"driver’s wage, ticket, packed lunch, two meals and rent")
	verify(Plan.coach_choice(Plan.JOBS.rue,LAST_CALL-Plan.BOARDING,cash,sky)=="missed",
			"arriving as boarding closes cannot create a zero-time event")

func _budget() -> void:
	var service := _open(7.)
	var courier:Diary = service.people.rue
	var rode := 0
	var saved := 0
	var next_fare := false
	for turn in 300:
		service.advance(courier.due)
		if courier.stage!=Diary.RETURN:
			continue
		if courier.choice=="saving":
			saved += 1
		if courier.riding():
			rode += 1
			if saved:
				next_fare = true
				break
	print("Ordinary purse after ",courier.wages," letters, rides=",rode," saving walks=",saved)
	verify(next_fare and saved>0 and rode==courier.fares and courier.money>=Plan.RESERVE,
			"unmodified wages lead to an affordable ride, thrift and another paid seat")

func _rain() -> void:
	var service := _open(7.)
	for day in SAMPLE_DAYS:
		var call := day*D+LAST_CALL
		service.advance(call-1.)
		var driver:Diary = service.people.paz
		if driver.stage!=Diary.BOARD or not Plan.rainy(sky,call):
			continue
		var balance := driver.money
		var wages := driver.wages
		service.advance(call+1.)
		verify(driver.stage==Diary.ALIGHT and driver.choice=="rain" and not service.people.rue.riding(),
				"forecast cancels only the descent on day %d"%(day+1))
		service = _reopen(service)
		service.advance(call+4.*H)
		driver = service.people.paz
		verify(driver.stage==Diary.LODGING and driver.city==Paths.SUN and Stand.where(driver)==Stand.Dock.STILE
				and driver.wages==wages and driver.money==maxi(0,balance-Plan.DINNER-Plan.RENT),
				"team stays at the stile while Paz takes a bed")
		service = _reopen(service)
		var returned := false
		for i in 12:
			service.advance(call+(i+1)*D+4.*H)
			if service.people.paz.wages>wages:
				returned = true
				break
		verify(returned and service.people.paz.wages==wages+1 and service.people.paz.stage==Diary.HOME,
				"first dry service returns the same team and settles once")
		return
	verify(false,"sample must contain a wet afternoon")

func _parked() -> void:
	sky.day = 1
	sky.seconds = 7.*H
	room.actor.position = Paths.Layout.base(Paths.BRIDGE)+SHOULDER
	life.start({})
	life.tick(DT)
	var stand:Stand = life.stand
	verify(not life.actors.has(Plan.DRIVER) and stand.body.collision_layer==Town.STREET and
			stand.cart and stand.cart.visible,"coach waits at North Bridge while Paz is at home")
	room.actor.position = Paths.Layout.base(Paths.K.CROWN)
	life.tick(DT)
	verify(not stand.cart.visible and stand.body.collision_layer==Town.STREET,"no visuals needed for parked collision")
	var frame:PackedFloat32Array = life.pack(room)
	verify(frame[0]==Stand.Dock.BRIDGE,"the host can tell a distant guest which dock is in use")
	room.town.party_guest = true
	stand.park(Stand.Dock.AWAY)
	life.receive(frame)
	verify(stand.dock==Stand.Dock.BRIDGE,"the actual float frame decodes as a dock")
	for bad in [PackedFloat32Array([.5]),PackedFloat32Array([3.]),PackedFloat32Array([NAN]),
			PackedFloat32Array([0.,1.])]:
		life.receive(bad)
	verify(stand.dock==Stand.Dock.BRIDGE,"broken frames leave the last complete dock in place")
	room.town.party_guest = false

func _watch() -> void:
	var driver:Diary = life.table.people.paz
	sky.seconds = driver.due
	room.actor.position = driver.at(driver.due)+SHOULDER
	life.tick(DT)
	var first := driver.at(life.table.now)
	var last := first
	var max_step := 0.
	var stages := []
	var issues := ""
	var before := ""
	var watched := life.stand.cart as Stand.Coach
	var saved := true
	for i in TRIP_LIMIT:
		if driver.stage==Diary.HOME:
			break
		if not life.actors.has(Plan.DRIVER):
			issues = "absent during "+driver.stage
			break
		var actor:Stand.Actor = life.actors.paz
		var step := last.distance_to(actor.npc.position)
		max_step = maxf(step,max_step)
		if driver.stage!=before:
			before = driver.stage
			stages.append(before)
			print("Driver ",Plan.stamp(life.table.now)," ",before," ",driver.route," ",actor.npc.position)
			var copy:Dictionary = JSON.parse_string(JSON.stringify(life.snapshot(),"",false,true))
			saved = saved and Records.valid(copy,sky.snapshot()) and Table.new(life.lines,sky).open(copy,life.table.now)
		if actor.seated!=driver.driving() or actor.team.disabled==actor.seated or (
				actor.seated==(life.stand.body.collision_layer!=0)) or life.stand.cart!=watched:
			issues = "wrong body in "+driver.stage
			break
		if driver.riding() or (driver.driving() and actor.npc.position.distance_to(watched.position)>EPS):
			issues = "separated at "+driver.stage
			break
		last = actor.npc.position
		room.actor.position = last+SHOULDER
		sky.advance(DT)
		life.tick(DT)
	print("Driver home ",Plan.stamp(life.table.now)," max step ",max_step," ",issues)
	verify(issues.is_empty() and driver.stage==Diary.HOME and first.distance_to(last)<.16 and
			not life.actors.has(Plan.DRIVER),"observed driver walks from one door and returns to it")
	verify(max_step<Plan.COACH_PACE*DT+.085,"no jumps as Paz changes places with the parked collision")
	verify(saved and stages.size()>=12,"every service phase can be saved including both boarding steps")
	verify(life.table.people.rue.fares==1 and driver.wages==1 and life.stand.dock==Stand.Dock.BRIDGE,
			"one passenger and one returned carriage")
