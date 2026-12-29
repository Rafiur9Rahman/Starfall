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
const CLIMB_TICKS := Plan.BOARDING/Plan.Day.SPEED/DT
const STREET_TURN := 10. # Degrees per sample on the mounting step.
const SEAT_TURN := 5.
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
	await _landings()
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
			PackedFloat32Array([0.,1.]),PackedFloat32Array([2.,TAU]),PackedFloat32Array([2.,NAN])]:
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
	var at_stile := []
	var at_bridge := []
	var post:Diary = life.table.people.rue
	var climbing := ""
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
		if post.stage in Stand.Actor.EMBARK or not climbing.is_empty():
			var clips := at_stile if Diary.STEP in [post.stage,climbing] else at_bridge
			clips.append(life.pack(room))
			climbing = post.stage if post.stage in Stand.Actor.EMBARK else ""
		elif post.due-life.table.now<=DT*Plan.Day.SPEED:
			if post.stage==Diary.BOARD:
				at_stile.append(life.pack(room))
			elif post.riding():
				at_bridge.append(life.pack(room))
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
	_steps(true,at_stile)
	_steps(false,at_bridge)

# Capture only the two short climbs and one frame either side. Replaying
# the host's packets also exercises first sight at the stop from a guest.
func _steps(board:bool,frames_in:Array) -> void:
	var place := Paths.STILE if board else Paths.COACH_BOX
	var label := "boarding at Suncrest" if board else "getting off at North Bridge"
	room.actor.position = Paths.Layout.base(place)+SHOULDER
	room.town.party_guest = true
	life.receive(PackedFloat32Array())
	var offset := Vector3.INF
	var facing := 0.
	var change := 0.
	var turn := 0.
	var turn_at_seat := 0.
	var seats := 0
	var climbs := 0
	var wrong := false
	var mid := frames_in.size()>>1
	var witness := Vector3.INF
	var forward := Vector3.INF
	for i in frames_in.size():
		life.receive(frames_in[i])
		life.tick(DT)
		if not life.actors.has(Plan.POST):
			wrong = true
			continue
		var a:Stand.Actor = life.actors.rue
		var cart:Stand.Coach = life.stand.cart
		var model := a.walker.model
		wrong = wrong or not a.npc.visible or not cart.visible
		if a.seated:
			seats += 1
			wrong = wrong or model.global_position.distance_to(cart.to_global(Stand.Coach.SEAT))>.001
		elif a.stage in Stand.Actor.EMBARK:
			climbs += 1
		if offset!=Vector3.INF:
			change = maxf(change,offset.distance_to(model.position))
			var yaw := absf(angle_difference(facing,model.rotation.y))
			turn = maxf(turn,yaw)
			if a.blend>.5:
				turn_at_seat = maxf(turn_at_seat,yaw)
		offset = model.position
		facing = model.rotation.y
		if i==mid:
			witness = model.position
			forward = cart.basis.z
	print("Coach ",label," samples ",climbs," seat frames ",seats," model step ",change,
			" turn ",rad_to_deg(turn)," near seat ",rad_to_deg(turn_at_seat))
	# Leave room to turn towards the mounting step from the street.
	verify(seats>0 and climbs>=CLIMB_TICKS-1 and not wrong and change<EPS and
			turn<deg_to_rad(STREET_TURN) and turn_at_seat<deg_to_rad(SEAT_TURN),
			"Rue turns into the seat without a sideways jump when "+label)
	life.receive(PackedFloat32Array())
	life.tick(DT)
	if not frames_in.is_empty() and not wrong:
		life.receive(frames_in[mid])
		life.tick(DT)
		var fresh:Stand.Actor = life.actors.rue
		var angle := forward.angle_to(life.stand.cart.basis.z)
		print("Coach arrival ",label," yaw error ",rad_to_deg(angle)," offset ",fresh.walker.model.position.distance_to(witness))
		verify(angle<.05 and fresh.walker.model.position.distance_to(witness)<EPS,
				"late guest sees the same side when "+label)
		life.receive(PackedFloat32Array())
	if not board:
		_last_metre(frames_in)
	room.town.party_guest = false

# With the next message already reporting the stop, the last drawn
# moving sample can still be a metre back. Keep the dock, roof and
# horse together from receipt of the packet to the last physics tick.
func _last_metre(frames_in:Array) -> void:
	const BEHIND := 1.1
	if frames_in.size()<CLIMB_TICKS:
		verify(false,"arrival packets present")
		return
	var stand:Stand = life.stand
	var approach:PackedFloat32Array = frames_in[0].duplicate()
	for i in range(life.first_pose(approach),approach.size(),life.Wire.SIZE):
		if life.ids[int(approach[i])] in [Plan.POST,Plan.DRIVER]:
			approach[i+life.Wire.Z] -= BEHIND
	life.receive(approach)
	life.tick(DT)
	var start := stand.cart.position
	var last := start
	var peak := 0.
	var error := 0.
	for i in range(1,frames_in.size()):
		life.receive(frames_in[i])
		error = maxf(error,stand.body.position.distance_to(stand.cart.position))
		life.tick(DT)
		error = maxf(error,stand.body.position.distance_to(stand.cart.position))
		peak = maxf(peak,last.distance_to(stand.cart.position))
		last = stand.cart.position
	var limit := (Plan.STREET_PACE+Stand.Actor.CATCH_UP)*DT
	print("Guest docking from ",start.distance_to(last)," m · peak ",peak," m · split ",error)
	verify(peak<=limit+Stand.DOCK_EPS and error<Stand.DOCK_EPS and start.distance_to(last)>=BEHIND and
			last.distance_to(Paths.Layout.base(Paths.COACH_BOX))<Stand.DOCK_EPS,
			"the team finishes the last metre at the guest's pace")
	life.receive(PackedFloat32Array())
	life.tick(DT)

# A rider can occupy either landing without touching the coach itself.
# At both stops the west side also has fixed street furniture, so blocking
# the other side can leave no room to turn even after the driver steps down.
func _landings() -> void:
	const HONEY := 1
	const MOUNT_DISTANCE := 1.74
	const SETTLE := 60
	room.story.horse = room.ride.horse_at(HONEY)
	room.actor.position = room.town.stable.tie(HONEY)+Vector3.FORWARD*MOUNT_DISTANCE
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	await frames(8)
	var answer:String = room.ride.interact(room,room.story)
	await frames(SETTLE)
	verify(answer==room.ride.MOUNTED and room.ride.mounted and room.ride.index==HONEY,"mount for the turn at both stops")
	for sun in [false,true]:
		await _stop(sun,1.)
	await _stop(false,-1.)

func _reload_turn(label:String) -> void:
	var pivot:Stand = life.stand
	var angle := pivot.heading
	var where := {}
	for id in [Plan.POST,Plan.DRIVER]:
		if life.actors.has(id):
			where[id] = life.actors[id].npc.position
	var before:Dictionary = JSON.parse_string(JSON.stringify(life.snapshot(),"",false,true))
	var valid:bool = before.paz.has("team_yaw") and Records.valid(before,sky.snapshot())
	verify(valid,"turn saved "+label)
	if not valid:
		return
	var copy := before.duplicate(true)
	copy.paz.team_yaw = TAU
	verify(not Records.valid(copy,sky.snapshot()),"reject out-of-range team angle")
	var packet:PackedFloat32Array = life.pack(room)
	var far:PackedFloat32Array = life.pack({outside=true,actor={position=Paths.Layout.base(Paths.K.CROWN)}})
	verify(far.size()==1 and far[0]==pivot.dock,"the turn adds no data in Crownmere")
	room.town.party_guest = true
	life.receive(PackedFloat32Array())
	life.tick(DT)
	life.receive(packet)
	life.tick(DT)
	verify(life.first_pose(packet)==2 and pivot.cart.visible and absf(angle_difference(angle,pivot.heading))<EPS,
			"late guest sees the same parked team "+label)
	room.town.party_guest = false
	verify(life.start(before),"resume "+label)
	life.tick(0.)
	var driver:Diary = life.table.people.paz
	var post:Diary = life.table.people.rue
	for id in where:
		verify(life.actors.has(id) and life.actors[id].npc.position.distance_to(where[id])<EPS,
				id+" at the same step "+label)
	verify(absf(angle_difference(angle,pivot.heading))<EPS and before.paz.wages==driver.wages
			and before.rue.fares==post.fares and before.rue.money==post.money,
			"one turn, one fare history "+label)

func _stop(sun:bool,side:float) -> void:
	const ON_WAY_UP := 10.
	const ON_WAY_BACK := 18.
	const APPROACH := 2.
	const RELEASE := 720
	const CLEAR := 2.8
	const RIDE_LIMIT := 180
	const FINISH := 1200
	const TOLERANCE := .006
	var label := "at Suncrest" if sun else "at North Bridge"
	sky.day = 1
	sky.weather_seed = SEED
	sky.seconds = (ON_WAY_UP if sun else ON_WAY_BACK)*H
	verify(life.start({}),"ride to the landing "+label)
	var stand:Stand = life.stand
	var place := Paths.STILE+Paths.DRAW_ASIDE if sun else Paths.COACH_BOX
	var start := Paths.Layout.base(place+Vector2.RIGHT*Stand.Coach.SHAFT.z*side)
	room.actor.position = start
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	sky.seconds = life.table.people.paz.due-APPROACH*Plan.Day.SPEED
	var greatest := 0.
	var separation := INF
	var drift := 0.
	var first := INF
	var held := false
	var descending := false
	var let_go := false
	var resumed := false
	var target := 0. if sun else PI
	for tick in FINISH:
		await frames(1)
		var gap := Vector2(start.x-room.actor.position.x,start.z-room.actor.position.z).length()
		if tick<=RELEASE:
			drift = maxf(gap,drift)
		if tick==RELEASE and side>0.:
			held = absf(angle_difference(first,stand.heading))<EPS
			room.orbit.yaw = -PI*.5
			Input.action_press(&"move_up")
		if tick>RELEASE and side>0. and not let_go and (gap>CLEAR or tick>RELEASE+RIDE_LIMIT):
			Input.action_release(&"move_up")
			let_go = true
		if stand.dock==Stand.Dock.AWAY or not stand.cart.visible:
			continue
		var horse := stand.cart.to_global(Stand.Coach.SHAFT)
		var solid:Vector3 = stand.body.get_child(1).global_position
		greatest = maxf(greatest,Vector2(horse.x-solid.x,horse.z-solid.z).length())
		var distance := Vector2(horse.x-room.actor.position.x,horse.z-room.actor.position.z).length()
		separation = minf(separation,distance-room.ride.RADIUS-Stand.Actor.TEAM_RADIUS)
		if first==INF:
			first = stand.heading
		var driver:Diary = life.table.people.paz
		if not descending and driver.stage==Diary.ALIGHT and driver.due-life.table.now<=Plan.BOARDING*.5:
			_reload_turn("stepping down "+label)
			descending = true
		if side>0. and tick==RELEASE-1:
			_reload_turn("waiting "+label)
		if not resumed and absf(angle_difference(first,stand.heading))>PI*.4:
			_reload_turn("mid-turn "+label)
			resumed = true
		if resumed and not is_finite(life.table.people.paz.team_yaw):
			break
	Input.action_release(&"move_up")
	print("Landing ",label," side ",side," drift ",drift," mismatch ",greatest," clear ",separation)
	verify(room.ride.mounted and drift<TOLERANCE and separation>=-TOLERANCE and greatest<TOLERANCE,
			"the team and both steps clear a stationary rider "+label)
	verify(descending and resumed and (side<0. or (held and let_go)) and absf(angle_difference(target,stand.heading))<EPS and
			life.first_pose(life.pack(room))==1,"face the return road when clear "+label)
