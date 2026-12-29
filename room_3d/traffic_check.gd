extends "res://room_3d/town_check.gd"
## Test a real stationary player, including the lead horse. The physics
## bodies must pass rather than advancing the timetable through the player.
const Schedule := preload("res://room_3d/life_timetable.gd")
const Actor := preload("res://room_3d/life_actor.gd")
const Plan := Actor.Plan
const Diary := Actor.Diary
const K := Diary.Paths.K
const DT := 1./60.
const WALK := 13.5
const COACH := 18.25
const SEED := 713
const STEP_TOLERANCE := .025
const FAR := Vector2(812,-1060)
const DELAY := 5.
const WORKS_DAY := 4
const START_SHIFT := 7
const LATE_VISIT := 4
const ON_OUTBOUND_COACH := 10.5
const NOON := 12
const REJOIN_TICKS := 360
const CROWD_HOUR := 17.4
const WAIT_ON_RISE := Vector2(.39,-3.02)
const WALK_AFTER_OPEN := 9.
const FIRST_STRETCH := 15.
const STILE_MARGIN := .04
const VERGE_EDGE := Vector2(.86,1.69)
const VERGE_WAIT := 240
const CLEAR_TICKS := 100
const IDLE_TOLERANCE := .006
const PAPER := "ansel"
var life
var sky:Plan.Day

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(4)
	room._travel(true,false)
	await frames(4)
	life = room.living
	sky = room.world_time
	await _reopen_stop()
	var bay := Actor.Motion.STILE_BAY
	await _verge(Vector2(bay.x,bay.z))
	await _verge(VERGE_EDGE)
	await _stile()
	await _pass(Plan.POST,WALK)
	await _pass(Plan.DRIVER,COACH)
	await _unload()
	await _distance()
	_approach()
	_late_packet()
	await _bridge_view()
	await _mounted_stop()
	print("TRAFFIC failures: ",errors)
	get_tree().quit(int(errors>0))

func _morning() -> Schedule:
	sky.day = WORKS_DAY
	sky.weather_seed = SEED
	sky.seconds = START_SHIFT*Plan.H
	life.start({})
	var table:Schedule = life.table
	var carrier:Diary = table.people[Plan.GRAIN]
	carrier.delay(table.now+LATE_VISIT*Plan.H,table.now)
	return table

func _at_stop(near:=WAIT_ON_RISE) -> void:
	room.actor.position = Town.Layout.base(Diary.Paths.STILE+near)
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	life.tick(DT)

# In an old noon save the driver was delayed at the exact spot where
# the carrier was waiting. Reopen both records there, with no time skip
# or advance credit for either of them.
func _reopen_stop() -> void:
	var history := _morning()
	sky.seconds = ON_OUTBOUND_COACH*Plan.H
	history.advance(sky.elapsed_seconds())
	var driver:Diary = history.people[Plan.DRIVER]
	history.advance(driver.due) # Coach arrives
	history.advance(driver.due) # Driver steps down
	sky.seconds = NOON*Plan.H
	driver.delay(sky.elapsed_seconds(),history.now)
	history.advance(sky.elapsed_seconds())
	var packed:Dictionary = JSON.parse_string(JSON.stringify(history.snapshot(),"",true,true))
	if not life.start(packed):
		verify(false,"reopen the old stop")
		return
	var table:Schedule = life.table
	var carrier:Diary = table.people[Plan.GRAIN]
	driver = table.people[Plan.DRIVER]
	var previous := {}
	var top := 0.
	_at_stop()
	verify(driver.stage==Diary.WALK_IN and carrier.stage==Diary.WAIT
			and driver.at(table.now).distance_to(carrier.at(table.now))<EPS,"reopen on a shared step")
	for id in [Plan.GRAIN,Plan.DRIVER]:
		previous[id] = table.people[id].at(table.now)
	for i in REJOIN_TICKS:
		await frames(1)
		for id in previous:
			var point:Vector3 = life.actors[id].npc.position
			top = maxf(top,_xz(point,previous[id]))
			previous[id] = point
	print("Stile resume step ",top," m · ",driver.stage," · offset ",carrier.offset)
	verify(top<=(Plan.STREET_PACE+Actor.Motion.SLIP_SPEED)*DT+STEP_TOLERANCE,"recover the old position at walking speed")
	for id in previous:
		verify(life.actors[id].npc.get_collision_exceptions().is_empty(),"no lingering collision exception for "+id)
	verify(driver.stage==Diary.VISIT and carrier.stage==Diary.WAIT and carrier.due==Plan.works(table.now)[1]
			and carrier.offset.distance_to(Actor.Motion.STILE_BAY)<EPS,"driver reaches lunch and carrier keeps her departure")

# The visitor is already on the verge. While they stay, a tiny
# contact correction on every physics step would add up to a shove.
func _verge(near:Vector2) -> void:
	var table := _morning()
	sky.seconds = CROWD_HOUR*Plan.H
	table.advance(sky.elapsed_seconds())
	var grain:Diary = table.people[Plan.GRAIN]
	var deadline := grain.due
	var bay := Actor.Motion.STILE_BAY
	_at_stop(near)
	var start:Vector3 = room.actor.position
	var moved := 0.
	for tick in VERGE_WAIT:
		await frames(1)
		moved = maxf(moved,_xz(start,room.actor.position))
	var gap := _xz(life.actors[Plan.GRAIN].npc.position,room.actor.position)
	print("Occupied verge ",near," · drift ",moved," m · gap ",gap," m")
	verify(moved<IDLE_TOLERANCE and grain.offset.length()>Actor.Walker.RADIUS
			and gap>=room.FOOT_RADIUS+Actor.Walker.RADIUS,"a waiting resident stops short of an idle player")
	_at_stop()
	await frames(CLEAR_TICKS)
	verify(grain.offset.distance_to(bay)<EPS and grain.stage==Diary.WAIT and grain.due==deadline,
			"she finishes the short walk when the verge clears and keeps her departure")

# Ansel can be pinned between the waiting carrier and a horse. A tiny
# push into the rider's margin on each tick adds up over a long wait.
func _mounted_stop() -> void:
	const HONEY := 1
	const MOUNT_DISTANCE := 1.74
	const SETTLE := 60
	room.story.horse = room.ride.horse_at(HONEY)
	room.actor.position = room.town.stable.tie(HONEY)+Vector3.FORWARD*MOUNT_DISTANCE
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	await frames(8)
	var result:String = room.ride.interact(room,room.story)
	await frames(SETTLE)
	verify(result==room.ride.MOUNTED and room.ride.mounted and room.ride.index==HONEY,
			"mount Honey for the evening coach")
	await _stile(VERGE_EDGE)
	await _team_turn()
	verify(room.ride.mounted and room.ride.index==HONEY and is_equal_approx(room.body_shape.radius,room.ride.RADIUS),
			"the same mounted horse stays in the queue")

# A clear spot next to the team as the driver turns out of the bay.
# Test both ends. A clear wagon centre does not clear the lead horse.
func _team_turn() -> void:
	const BY_HARNESS := Vector2(-3.6,2.5)
	const AFTER := 4.
	var table := _morning()
	sky.seconds = Plan.COACH_BACK*Plan.H-Plan.BOARDING
	table.advance(sky.elapsed_seconds())
	_at_stop(BY_HARNESS)
	var driver:Diary = table.people[Plan.DRIVER]
	var letter:Diary = table.people[Plan.POST]
	var coach:Actor = life.actors[Plan.DRIVER]
	var start:Vector3 = room.actor.position
	var drift := 0.
	var gap := INF
	var seconds := Plan.BOARDING/Plan.Day.SPEED+AFTER
	var radius:float = room.body_shape.radius
	verify(driver.stage==Diary.BOARD and letter.stage==Diary.STEP and letter.fares==0
			and not room.actor.test_move(room.actor.global_transform,Vector3.ZERO,null,EPS,true),
			"clear beside the team as Rue climbs in")
	for tick in ceili(seconds/DT):
		await frames(1)
		drift = maxf(drift,_xz(start,room.actor.position))
		gap = minf(gap,_xz(coach.team.global_position,room.actor.position)-Actor.TEAM_RADIUS-radius)
		gap = minf(gap,_xz(coach.npc.position,room.actor.position)-Actor.WAGON_RADIUS-radius)
	print("Leaving the bay · clearance ",gap," m · rider moved ",drift," m")
	verify(drift<IDLE_TOLERANCE and gap>=-IDLE_TOLERANCE,"the team turns without moving the rider")
	verify(letter.riding() and letter.fares==1 and letter.due==driver.due
			and driver.clock.metres(table.now)>FIRST_STRETCH,"one paid ride away from the bay")

# On the day the forge road is under repair Ena waits for the sign,
# Rue needs the coach and Ansel comes back through the oven queue. An
# idle player can leave a V-shaped gap next to Senn. Keep them in view
# at physics speed. A timetable-only test would pass even in a deadlock.
func _stile(place:=WAIT_ON_RISE) -> void:
	var table := _morning()
	var carrier:Diary = table.people[Plan.GRAIN]
	sky.seconds = CROWD_HOUR*Plan.H
	table.advance(sky.elapsed_seconds())
	var opening:float = Plan.works(table.now)[1]
	verify(carrier.stage==Diary.WAIT and carrier.due==opening,"Ena waits by the stop until Foundry Trail opens")
	_at_stop(place)
	var here:Vector3 = room.actor.position
	var radius:float = room.body_shape.radius
	var drift := 0.
	var clerk:Diary = table.people[PAPER]
	var letter:Diary = table.people[Plan.POST]
	var prev := {}
	var step := 0.
	var nearest := INF
	var finish := opening+WALK_AFTER_OPEN*Plan.Day.SPEED
	for tick in ceili((finish-table.now)/(Plan.Day.SPEED*DT)):
		if table.now>=finish:
			break
		await frames(1)
		drift = maxf(drift,_xz(here,room.actor.position))
		for id in [Plan.GRAIN,PAPER,Plan.POST]:
			if not life.actors.has(id):
				continue
			var point:Vector3 = life.actors[id].npc.position
			if prev.has(id):
				step = maxf(step,_xz(point,prev[id]))
			prev[id] = point
			nearest = minf(nearest,_xz(point,room.actor.position))
	var progress := carrier.clock.metres(table.now) if carrier.clock else 0.
	print("Stile ",progress," m · ",clerk.stage," · ",letter.choice," · largest step ",step," · gap ",nearest," · visitor moved ",drift)
	verify(prev.has(Plan.GRAIN) and prev.has(PAPER) and prev.has(Plan.POST),"all three physical walks observed")
	verify(carrier.stage==Diary.OUT and progress>FIRST_STRETCH and carrier.stock==0 and carrier.wages==0,
			"grain leaves the queue without a premature delivery")
	verify(clerk.stage==Diary.RETURN,"the archivist can get past the watch and a player")
	verify(letter.riding() and letter.fares==1,"a waiting carrier leaves room for the coach passenger")
	verify(drift<IDLE_TOLERANCE,"the queue leaves a stationary visitor in place")
	verify(nearest>=radius+Actor.Walker.RADIUS-STILE_MARGIN,"nobody passes through the visitor at the stile")
	verify(step<=Plan.COACH_PACE*DT+STEP_TOLERANCE,"no one jumps out of the queue")

func _begin(id:String,hour:float) -> Diary:
	sky.day = 1
	sky.seconds = hour*Plan.H
	sky.weather_seed = SEED
	life.start({})
	var d:Diary = life.table.people[id]
	room.actor.position = Actor.Motion.ground(d.at(life.table.now+DELAY*Plan.Day.SPEED))
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	life.tick(DT)
	await frames(8)
	return d

func _step() -> void:
	sky.advance(DT)
	life.tick(DT)

func _pass(id:String,hour:float) -> void:
	var d := await _begin(id,hour)
	var a:Actor = life.actors[id]
	var body:CharacterBody3D = a.npc
	var start := body.position
	var endpoint := d.due
	for moving in [body,room.actor]:
		var shape_at:Transform3D = PhysicsServer3D.body_get_state(moving.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM)
		verify(absf(shape_at.origin.y-moving.global_position.y)<EPS,
				"physics and the picture agree about the hill for "+moving.name)
	var margin := INF
	var separation := 0.
	var step := 0.
	var slip := 0.
	var distance := 0.
	for i in 720:
		var before := body.position
		await frames(1)
		distance += body.position.distance_to(before)
		step = maxf(step,body.position.distance_to(before))
		slip = maxf(slip,d.offset.length())
		var width := Actor.WAGON_RADIUS if id==Plan.DRIVER else Actor.Walker.RADIUS
		margin = minf(margin,_xz(room.actor.position,body.position)-room.FOOT_RADIUS-width)
		if id==Plan.DRIVER:
			margin = minf(margin,_xz(room.actor.position,body.to_global(Actor.Coach.SHAFT))-room.FOOT_RADIUS-Actor.TEAM_RADIUS)
			separation = maxf(separation,body.position.distance_to(life.actors.rue.npc.position))
		# At eight metres per second the cart needs more road to ease
		# back into its lane than a pedestrian. Give both the same time.
		if body.position.distance_to(start)>DELAY*d.speed()+6. and d.offset.length()<.01:
			break
	print(id," pass ",body.position," dist=",distance," step=",step," clearance=",margin,
			" slip=",slip," lost_s=",(d.due-endpoint)/Plan.Day.SPEED," offset=",d.offset)
	verify(margin>-.035,"no walker, horse or wagon passes through the player on "+id)
	verify(step<(d.speed()+Actor.Motion.SLIP_SPEED)*DT+STEP_TOLERANCE,"no catch-up jump on "+id)
	verify(slip>.55 and d.due>endpoint,"physical delay belongs to "+id)
	verify(body.position.distance_to(start)>DELAY*d.speed()+5. and d.offset.length()<.2,
			id+" can pass a stationary player and return to the lane")
	if id==Plan.DRIVER:
		verify(separation<EPS and life.table.people.rue.fares==1 and d.due==life.table.people.rue.due,
				"passenger and coach stay together through a delay")

func _xz(a:Vector3,b:Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func _unload() -> void:
	var d := await _begin(Plan.POST,WALK)
	for i in 440:
		await frames(1)
		if d.offset.length()>.69:
			break
	verify(d.offset.length()>.69,"walker is mid-sidestep")
	room.actor.position = Town.Layout.base(FAR)
	# Actually move the physics collider away before measuring. Changing
	# only the transform leaves a phantom obstacle until the next tick.
	room.actor.force_update_transform()
	await frames(18)
	verify(life.actors.is_empty() or not life.actors.has(Plan.POST),"last observer releases the moving courier")
	var pay := d.wages
	var due := d.due
	var save:Dictionary = JSON.parse_string(JSON.stringify(life.snapshot(),"",false,true))
	# A cold walker has already spent part of the time returning to the
	# lane. Saving evaluates exactly that remaining displacement.
	var origin := d.at(life.table.now)+d.offset
	print("At checkpoint ",origin," slip ",d.offset)
	verify(life.start(save),"reload the detour from the recorded distance")
	d = life.table.people.rue
	room.actor.position = origin+Vector3.RIGHT*8.
	room.actor.force_update_transform()
	life.tick(DT)
	var shadow := Schedule.new(life.lines,sky)
	verify(shadow.open(save,life.table.now),"open the same sidestep without an observer")
	shadow.advance(life.table.now+Plan.Day.SPEED*3.)
	var aside:Dictionary = shadow.snapshot().rue
	verify(absf(aside.offset[0])+absf(aside.offset[1])<EPS and absf(aside.due-due)<EPS,
			"offscreen walker uses elapsed road time to clear an offset without moving the arrival")
	var first:Vector3 = life.actors.rue.npc.position
	verify(_xz(first,origin)<.01 and absf(d.due-due)<.01,"rehydrate the exact offset, arrival and remaining delay")
	var step := 0.
	for i in 170:
		var before:Vector3 = life.actors.rue.npc.position
		await frames(1)
		var after:Vector3 = life.actors.rue.npc.position
		step = maxf(step,before.distance_to(after))
	print("Recovered ",first," max step ",step," offset ",d.offset," paid ",d.wages-pay)
	verify(step<.081 and d.offset.length()<.01 and d.wages==pay,"smooth recovery after the observer changes")

func _distance() -> void:
	var d := await _begin(Plan.POST,WALK)
	var here := d.at(life.table.now)
	room.actor.position = here+Vector3.RIGHT*42.
	var before := d.due
	var original := {}
	for level in [0,1,2]:
		room.set_view_distance(level,false)
		life.tick(0.)
		var actor:Actor = life.actors.rue
		verify(actor.npc.visible==(level>0) and actor.npc.collision_layer!=0 and before==d.due,
				"draw distance %d changes this view only"%level)
		if level==1:
			var translucent := true
			for paint:StandardMaterial3D in actor.fade._paints:
				original[paint] = paint.albedo_color
				var copy:StandardMaterial3D = actor.fade._paints[paint]
				translucent = translucent and paint!=copy and copy.albedo_color.a<paint.albedo_color.a
			verify(translucent and not original.is_empty(),"only local material copies fade near 43 m")
		if level==2:
			var restored := actor.fade._pieces.is_empty()
			for paint:StandardMaterial3D in original:
				restored = restored and original[paint]==paint.albedo_color
			verify(restored,"the long view restores Rue without tinting another walker")
	room.actor.position = here+Vector3.RIGHT*62.
	for i in 12:
		_step()
	verify(life.actors.has(Plan.POST) and not life.actors.rue.npc.visible,"beyond draw range the body remains awake")
	room.actor.position = here+Vector3.RIGHT*82.
	for i in 12:
		_step()
	verify(not life.actors.has(Plan.POST) and not room.town.locals.rue.npc.visible and not room.town.locals.rue.npc.collision_layer,
			"no ghost of the original capital walker remains outside 72 m")

# Follow the same weaver through all draw settings without advancing her
# schedule. A host may have a body for another player miles from this view.
func _approach() -> void:
	var origin:Vector3 = room.actor.position
	for level in Actor.DRAW.size():
		room.set_view_distance(level,false)
		var radius:float = Actor.DRAW[level]
		var start := origin+Vector3.RIGHT*(radius+Actor.PREPARE_AHEAD+1.)
		var a := Actor.new(room.town,Plan.WEAVER,start,room.FOOT_RADIUS)
		a.show_local(DT,true)
		verify(not a.npc.visible and not a.prepared and a._steps.is_empty() and not a.walker.model._head,
				"distant body has no local model work at level %d"%level)
		a.npc.position = origin+Vector3.RIGHT*(radius+Actor.PREPARE_AHEAD*.5)
		a.show_local(DT)
		var remaining := a._steps.size()
		verify(not a.npc.visible and not a.prepared and remaining>0 and a.npc.collision_layer!=0,
				"first hidden tick builds only part of the traveller at level %d"%level)
		for tick in remaining:
			a.show_local(DT)
		verify(a.prepared and not a.npc.visible and a.fade._pieces.is_empty() and a._steps.is_empty(),
				"model finishes out of sight without an early fade at level %d"%level)
		a.npc.position = origin+Vector3.RIGHT*(radius-Actor.FADE*.5)
		a.show_local(DT)
		verify(a.npc.visible and not a.fade._paints.is_empty() and is_equal_approx(a.fade._fraction,.5),
				"the original six-metre fade still reaches half opacity at level %d"%level)
		a.close()
	# A distance change can cross the entire preparation band in one tick.
	room.set_view_distance(0,false)
	var partial := origin+Vector3.RIGHT*(Actor.DRAW[0]+Actor.PREPARE_AHEAD*.5)
	var arriving := Actor.new(room.town,Plan.WEAVER,partial,room.FOOT_RADIUS)
	arriving.show_local(DT,true)
	var pending := arriving._steps.size()
	arriving.npc.position += Vector3.RIGHT*Actor.PREPARE_AHEAD
	arriving.show_local(DT)
	verify(pending>0 and arriving._steps.size()==pending and not arriving.npc.visible,
			"leaving the approach pauses unfinished work")
	arriving.npc.position = partial
	room.set_view_distance(2,false)
	arriving.show_local(DT)
	verify(arriving.npc.visible and arriving.prepared and arriving._steps.is_empty() and
			arriving.walker.model._feet.size()==2 and room.town.signs.has(Plan.WEAVER),
			"Low to High mid-build shows a whole traveller and label immediately")
	arriving.close()

func _late_packet() -> void:
	const ROAD := Vector2(36.,-136.)
	const GAP := 6.
	const TEST_TICKS := 160
	room.actor.position = Town.Layout.base(ROAD+Vector2.RIGHT*3.)
	room.town.party_guest = true
	var frame := PackedFloat32Array([life.Stand.Dock.STILE,life.ids.find(Plan.WEAVER),
			ROAD.x,ROAD.y,PI,Plan.JOBS.tess.pace,life.STAGES.find(Diary.OUT),0.,0.])
	life.receive(frame)
	life.tick(DT)
	var a:Actor = life.actors.tess
	verify(a.npc.visible,"late packet begins within this viewer’s range")
	frame[1+life.Wire.Z] -= GAP
	life.receive(frame)
	var biggest := 0.
	for i in TEST_TICKS:
		var prior := a.npc.position
		life.tick(DT)
		biggest = maxf(biggest,prior.distance_to(a.npc.position))
	print("Late guest correction of ",GAP," m. Largest step ",biggest)
	verify(a.npc.position.distance_to(a.target)<EPS and biggest<.08,"a visible walker catches up without snapping")
	# Both riders arrive in one frame although climbing began on
	# opposite sides. Their seats share the carriage heading.
	var riders := PackedFloat32Array([life.Stand.Dock.AWAY])
	for id in [Plan.POST,Plan.DRIVER]:
		riders.append_array(PackedFloat32Array([life.ids.find(id),ROAD.x,ROAD.y,PI,Plan.COACH_PACE,
				life.STAGES.find(Diary.RETURN),Diary.CHOICES.find("coach" if id==Plan.POST else ""),1.]))
	life.receive(riders)
	life.tick(DT)
	for i in [1,1+life.Wire.SIZE]:
		riders[i+life.Wire.Z] += GAP
		riders[i+life.Wire.YAW] = PI*.5
	life.receive(riders)
	var separation := 0.
	for i in TEST_TICKS:
		life.tick(DT)
		var occupant:Actor = life.actors.rue
		var seat:Vector3 = life.stand.cart.to_global(Actor.Coach.SEAT)
		separation = maxf(separation,occupant.walker.model.global_position.distance_to(seat))
	verify(separation<EPS,"one seat and pivot for both network poses on a bend")
	_check_view(true)
	life.receive(PackedFloat32Array())
	room.town.party_guest = false

func _bridge_view() -> void:
	const BEFORE_COACH := 9.04
	await _begin(Plan.DRIVER,BEFORE_COACH)
	verify(life.actors.has(Plan.POST) and not life.actors.rue.seated and not life.actors.paz.seated
			and life.stand.body.collision_layer!=0,"Rue passes Paz on foot at the parked coach")
	_check_view(false)
	var lens:Camera3D = room.orbit.lens
	var view := lens.global_transform
	var paz:Actor = life.actors.paz
	var rue:Actor = life.actors.rue
	room.actor.global_position = paz.npc.global_position+Vector3.RIGHT*4.
	lens.global_position = paz.npc.global_position+Actor.Fade.HEAD+Vector3.LEFT*1.5
	life.tick(0.)
	verify(paz.fade._fraction>.9 and rue.fade._fraction==0.,"clear the close foreground, keep the companion in sight")
	lens.global_position += Vector3.FORWARD*2.
	life.tick(0.)
	verify(paz.fade._pieces.is_empty(),"looking past the driver restores the original clothes")
	lens.global_transform = view

# In an actual playthrough the low side view crosses the luggage, Paz and
# the team. Keep the camera controls and the timetable out of the cutaway.
func _check_view(passenger:bool) -> void:
	const LENS := Vector3(-4.,1.92,0.)
	const PLAYER := Vector3(2.12,0.,0.)
	var stand = life.stand
	var cart:Node3D = stand.cart
	var lens:Camera3D = room.orbit.lens
	var camera_before := lens.global_transform
	var before:Dictionary = life.snapshot()
	var driver:Actor = life.actors.paz
	var post:Actor = life.actors.rue
	var layers := [stand.body.collision_layer,driver.npc.collision_layer,post.npc.collision_layer]
	var offset := Vector3.ZERO
	for i in 2:
		room.actor.global_position = cart.to_global(PLAYER+offset)
		lens.global_position = cart.to_global(LENS+offset)
		var here := lens.global_transform
		stand.present(life.actors,0.)
		var amount:float = stand._fade._fraction
		verify(amount>.65 and lens.global_transform==here and not stand._fade._pieces.is_empty(),
				"the foreground clears the player without moving the lens")
		var expected := amount if passenger else 0.
		verify(is_equal_approx(expected,driver.fade._fraction) and is_equal_approx(expected,post.fade._fraction),
				"seated occupants fade while passing walkers stay solid")
		offset = Actor.Coach.SHAFT
	lens.global_position = cart.to_global(Vector3(-LENS.x,LENS.y,offset.z))
	stand.present(life.actors,0.)
	verify(stand._fade._pieces.is_empty() and driver.fade._pieces.is_empty() and post.fade._pieces.is_empty(),
			"reversing the view restores the wagon and occupants")
	verify(layers==[stand.body.collision_layer,driver.npc.collision_layer,post.npc.collision_layer]
			and life.snapshot()==before,"camera changes leave collision, distance and fares alone")
	lens.global_transform = camera_before
