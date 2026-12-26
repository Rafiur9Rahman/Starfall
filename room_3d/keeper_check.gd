extends "res://room_3d/town_check.gd"
## Exercise the actual herd sense, pursuit and contact loop. Stage the
## moment of the disturbance, never call a death transition from the test.
const Safety := preload("res://room_3d/life_safety.gd")
const Public := preload("res://room_3d/life_public.gd")
const Diary := Safety.Diary
const Paths := Diary.Paths
const Plan := Diary.Plan
const Sites := Safety.Sites
const Herd := Safety.Pack
const FENN := Safety.FENN
const SITE := Safety.SITE
const DT := 1./60.
const H := Plan.H
const TEST_SEED := 713
const Guard := preload("res://room_3d/guild_escort.gd")
const TRAIL_VIEW := Paths.CHIME+Vector2(4.9,0.)
const AID := Paths.CHIME+Vector2(2.,0.)
var life
var sky:Plan.Day
var wild
var first := 0.
var advance_at := 0.
var hurt_save := {}
var before := {}

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(8)
	room._travel(true,false)
	await frames(6)
	sky = room.world_time
	life = room.living
	wild = room.training.field.wildlife
	_start_day()
	_route()
	_decisions()
	await _actual_hazard()
	if not hurt_save.is_empty():
		await _aid()
		await _leave()
		await _second_strike()
	print("KEEPER failures: ",errors)
	get_tree().quit(int(errors>0))

func _start_day() -> void:
	sky.day = 1
	sky.seconds = 7.*H
	sky.weather_seed = TEST_SEED
	wild.restore([])
	life.start({})
	room.refresh_weather()

func _clock(seconds:float) -> void:
	sky.day = floori(seconds/Plan.D)+1
	sky.seconds = fposmod(seconds,Plan.D)
	life.tick(DT)

func _place(point:Vector2) -> void:
	room.actor.position = Paths.Layout.base(point)
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()

func _route() -> void:
	var d:Diary = life.table.people.fenn
	for i in 10:
		if d.stage==Diary.BELLS:
			break
		_clock(d.due)
	first = d.due
	verify(d.stage==Diary.BELLS,"the keeper walks from a real house through Mossbell")
	_clock(first)
	verify(d.stage==Diary.FERN,"quiet herd leaves the optional path open")
	if d.stage!=Diary.FERN:
		return
	advance_at = d.due
	print("Keeper at fork ",Plan.stamp(first)," and bell ",Plan.stamp(advance_at))
	_clock(advance_at)
	verify(d.stage==Diary.RING and Sites.within(SITE,d.at(advance_at)) and
			Paths.CHIME.distance_to(Sites.HEART+Sites.OFFSET[SITE])>Sites.NEST,"Fenn stays clear of the nest")
	_clock(advance_at+Plan.BELL_DWELL+H)
	verify(d.care.hurt==0. and d.care.death==0.,"unseen visit does not roll an encounter")

func _decisions() -> void:
	_start_day()
	_clock(first-1.)
	var group:Herd = wild.groups[SITE]
	group.hit(group.members[0],0,Paths.CHIME,1,sky.elapsed_seconds()/Plan.Day.SPEED)
	_clock(first)
	var d:Diary = life.table.people.fenn
	verify(d.stage==Diary.BREAK and d.choice=="danger" and d.care.warnings==1,
			"recent alarm turns the keeper back before leaving the paving")
	_clock(d.due)
	verify(d.stage==Diary.BACK_ROAD and not Sites.within(SITE,d.at(sky.elapsed_seconds())),
			"return uses the safe road and keeps its physical origin")
	_start_day()
	var other:Herd = wild.groups[0]
	other.hit(other.members[0],0,Sites.HEART,1,first/Plan.Day.SPEED)
	_clock(first)
	verify(life.table.people.fenn.stage==Diary.FERN,"an unrelated valley alarm cannot close Fern Hollow")

func _actual_hazard() -> void:
	_start_day()
	if advance_at<=0.:
		verify(false,"a fair morning is required for this exercise")
		return
	_place(TRAIL_VIEW)
	_clock(advance_at+1.)
	# The road legs have their own walking test. Set up a paid watch
	# just as the bell keeper reaches the real, still peaceful herd.
	room.story.order.member = true
	var guard:Guard = room.story.order.book.escort
	guard.who = FENN
	guard.trip = life.table.people.fenn.round_id
	guard.first = Guard.WALK
	await frames(16)
	verify(guard.turn and not guard.ready,"arriving at the bell does not finish an escort")
	var d:Diary = life.table.people.fenn
	var group:Herd = wild.groups[SITE]
	verify(is_instance_valid(life.public_life._chime) and life.public_life._chime.is_visible_in_tree()
			and life.public_life._chime.global_position.distance_to(d.at(life.table.now))<2.1,
			"the physical chime is at the end of the walk")
	verify(group.awake and d.stage==Diary.RING and life.actors.has(FENN),"one physical bell keeper beside a real herd")
	verify(not life.safety.target(group,wild.now).is_finite(),"a peaceful herd ignores the bell keeper")
	# The sight line and the real committed strike must both succeed.
	before = group.snapshot(wild.now)
	group.hit(group.members[0],0,TRAIL_VIEW,1,wild.now)
	var told := false
	var launched := false
	for i in 780:
		for member in group.members:
			if member.target==Safety.KEEPER:
				told = told or member.mode in [Herd.Mode.WARN,Herd.Mode.WINDUP]
				launched = launched or member.mode==Herd.Mode.SWING
		if d.stage==Diary.HURT:
			break
		await frames(1)
	print("Observed contact ",d.stage," ",d.care," tell=",told," strike=",launched)
	verify(told and launched and d.stage==Diary.HURT,"actual hostile windup and hit cause an injury")
	if d.stage!=Diary.HURT:
		return
	var timer := d.care.observed as float
	await frames(36)
	verify(not guard.turn and not guard.ready and guard.who==FENN,"an injury interrupts the watch")
	verify(d.care.observed>timer and d.care.observed<Plan.AID_SECONDS and d.care.death==0.,"aid window before a second strike")
	room._capture_solo()
	verify(room.story.save(temp_path)==OK,"injury and interrupted alarm saved together")
	hurt_save = JSON.parse_string(FileAccess.get_file_as_string(temp_path))
	verify(hurt_save.living.fenn.stage==Diary.HURT and hurt_save.habitats[SITE].alert>wild.now,
			"pending consequence and habitat remain aligned")

func _restore_hurt() -> void:
	sky.restore(hurt_save.world)
	wild.restore(hurt_save.habitats)
	room.story.memories.restore(hurt_save.memories)
	room.story.order.book.restore(hurt_save.guild.book)
	verify(life.start(hurt_save.living),"restore the same injury without a reroll")
	_place(TRAIL_VIEW)
	life.tick(DT)

func _aid() -> void:
	_restore_hurt()
	var d:Diary = life.table.people.fenn
	verify(not life.safety.help(room,room.story),"no remote treatment")
	_place(AID)
	await frames(4)
	verify(life.safety.reachable(room),"nearby action available")
	await pad_button(JOY_BUTTON_A,true)
	await pad_button(JOY_BUTTON_A,false)
	await frames(5)
	verify(d.stage==Diary.MENDING and d.care.aid>0. and room.story.memories.get_contact(FENN).shared,
			"A gives aid and the rescuer owns the memory")
	verify(room.story.order.book.escort.turn and not room.story.order.book.escort.ready,"real aid releases the return leg, not the fee")
	var paid:float = d.care.aid
	verify(not life.safety.help(room,room.story) and d.care.aid==paid,"a repeated aid request has no second effect")
	_clock(d.due+.1)
	verify(d.stage==Diary.BACK_TRAIL and not life.safety.target(wild.groups[SITE],wild.now).is_finite(),
			"after aid the keeper starts walking out of danger")
	_clock(22.*H)
	verify(d.care.death==0. and d.stage==Diary.HOME,"injured resident gets home")

func _leave() -> void:
	_restore_hurt()
	var d:Diary = life.table.people.fenn
	_place(Paths.K.TIDE)
	await frames(20)
	verify(not life.actors.has(FENN),"last witness left Fern Hollow")
	_clock(d.due+.5)
	verify(not room.story.order.book.escort.turn and not room.story.order.book.escort.ready,"an unseen rescue earns no guarding credit")
	verify(d.care.aid>0. and d.care.death==0. and d.choice=="safe",
			"unobserved time resolves to search-party aid, never a death roll")

func _second_strike() -> void:
	_restore_hurt()
	var d:Diary = life.table.people.fenn
	# Stay close enough to observe. The herd decides where to move and hit.
	var critical := false
	var real_hit := false
	for i in 3300:
		if d.stage==Diary.HURT and d.care.observed>=Plan.AID_SECONDS:
			critical = true
		if d.stage==Diary.LOST:
			for unit in wild.groups[SITE].members:
				real_hit = real_hit or (unit.strike and unit.target==Safety.KEEPER)
			break
		await frames(1)
	print("Critical ",critical," actual strike ",real_hit," ",d.care)
	verify(critical and real_hit and d.stage==Diary.LOST and d.care.death>d.care.hurt,
			"mortality requires a second observed contact after the full grace period")
	if d.stage!=Diary.LOST:
		return
	var death:float = d.care.death
	# A returning friend could still have a personal invitation open.
	var pending:Dictionary = room.story.memories.mark(FENN,room.world_time.day)
	pending.promise = d.round_id
	_place(Paths.K.MOSS)
	await frames(15)
	_clock(Plan.D+7.*H)
	var relief:Diary = life.table.people.orla
	verify(relief.stage==Diary.HOME and relief.due>=Plan.D+Plan.REST_HOURS*H,
			"after a late return Orla gets a full night before covering")
	_clock(Plan.D+10.*H)
	verify(d.stage==Diary.MEMORIAL and not life.actors.has(FENN) and life.public_life.remembered(),
			"the single identity retires and leaves a memorial at Bell Landing")
	var book = room.story.order.book
	verify(not book.escort.who and not book.escort.paid and book.act(room,room.story,d.job.from,book.slip("escort",FENN,sky.day))=="","a loss closes the job without paying or issuing it again")
	verify(not pending.promise and not pending.has("missed"),"retirement clears a promise without blaming the friend")
	var orla:Diary = life.table.people.orla
	verify(orla.choice=="cover" and orla.stage==Diary.FINISH and not Public.offer(orla,room.story,life.table).is_empty(),
			"Orla covers the missing keeper’s trade on her next shift")
	room._capture_solo()
	var copy := Story.new()
	verify(room.story.save(temp_path)==OK and copy.restore(temp_path)=="" and not copy.save_locked and
			life.start(copy.saved_living) and life.table.people.fenn.care.death==death,"reload cannot reroll the loss")
	_clock(Plan.D*4.+12.*H)
	verify(life.table.people.fenn.stage==Diary.MEMORIAL and life.table.people.fenn.care.death==death,
			"the old trip cannot respawn the resident")
