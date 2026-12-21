extends "res://room_3d/town_check.gd"
## Rehearse every naturally scheduled transition. Then try to write and
## read a mismatched passenger, including an otherwise plausible ETA.
const Store := preload("res://room_3d/party_save.gd")
const Market := preload("res://room_3d/market_story.gd")
const Table := preload("res://room_3d/life_timetable.gd")
const Records := Market.Lives
const Plan := Table.Plan
const Diary := Table.Diary
const SEED := 713
const DAYS := 16
const START := 7.*Plan.H
const RIDE := 18.25*Plan.H
const SOLO := "user://ledger_solo.json"
const HOSTED := "user://ledger_hosted.json"
const SAMPLE_EVERY := 37
var life
var sky:Plan.Day

func _ready() -> void:
	if not "StarfallChecks-" in OS.get_user_data_dir() or FileAccess.file_exists(SOLO) or FileAccess.file_exists(HOSTED):
		room.free()
		get_tree().quit(2)
		return
	room.save_path = temp_path
	add_child(room)
	await frames(5)
	life = room.living
	sky = room.world_time
	sky.weather_seed = SEED
	_schedule()
	_files()
	print("LEDGER failures: ",errors)
	get_tree().quit(int(errors>0))

func _world(now:float) -> Dictionary:
	return {day=floori(now/Plan.D)+1,seconds=fposmod(now,Plan.D),seed=SEED}

func _copy(data:Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data,"",false,true))

func _schedule() -> void:
	var env := Table.new(life.lines,sky)
	env.open({},START)
	var samples := 0
	var states := {}
	var nights := {}
	while env.now<Plan.D*DAYS:
		var pending := INF
		for d:Diary in env.people.values():
			pending = minf(pending,d.due)
			states[d.stage] = true
			if d.indoors():
				nights[d.who] = true
		var ledger := env.snapshot()
		var world := _world(env.now)
		if not Records.valid(ledger,world):
			for id in ledger:
				if not Records._person(id,ledger[id],env.now):
					print("Rejected ",id," at ",env.now," ",ledger[id])
			print("Carriage ",ledger.paz," passenger ",ledger.rue)
			verify(false,"scheduled checkpoint at "+str(env.now))
			return
		if samples%SAMPLE_EVERY==0:
			var parsed := _copy(ledger)
			var other := Table.new(life.lines,sky)
			if not Records.valid(parsed,world) or not other.open(parsed,env.now):
				verify(false,"read back checkpoint "+str(samples))
				return
		samples += 1
		env.advance(pending)
	verify(nights.size()==Plan.JOBS.size() and samples>DAYS*100,"all households, %d event checkpoints"%samples)
	verify(states.has_all(Diary.MOVING) and states.has_all([Diary.LODGING,Diary.BOARD,Diary.WAIT,Diary.BREAK,Diary.RING]),
			"accepted every kind of walking and driving, repairs, rest and overnight stays")

func _bad(data:Dictionary,world:Dictionary) -> Dictionary:
	var bad := data.duplicate(true)
	bad.tess = data.bryn.duplicate(true)
	verify(not Records.valid(bad,world),"no borrowed road and occupation")
	bad = data.duplicate(true)
	bad.bryn.stage = Diary.HURT
	bad.bryn.trip = {}
	verify(not Records.valid(bad,world),"no injury away from a keeper's route")
	bad = data.duplicate(true)
	bad.rue.trip.duration *= .8
	bad.rue.due = bad.rue.trip.depart+bad.rue.trip.duration
	bad.paz.trip = bad.rue.trip.duplicate()
	bad.paz.due = bad.rue.due
	verify(not Records.valid(bad,world),"no invented speed even if the ETAs match")
	bad = data.duplicate(true)
	bad.senn.fares = 1
	verify(not Records.valid(bad,world),"no fares paid by a local guard")
	bad = data.duplicate(true)
	bad.fenn.care.observed = INF
	verify(not Records.valid(bad,world),"no non-finite incident time")
	bad = data.duplicate(true)
	bad.rue.trip.depart += Plan.Day.SPEED
	bad.rue.due += Plan.Day.SPEED
	verify(Records._person(Plan.POST,bad.rue,(world.day-1)*Plan.D+world.seconds) and not Records.valid(bad,world),
			"separately valid rider cannot leave a minute later than the coach")
	return bad

func _damage(path:String,bad:Dictionary) -> void:
	var data:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data.living = bad
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data,"",false,true))
	file.close()

func _files() -> void:
	var env := Table.new(life.lines,sky)
	env.open({},START)
	env.advance(RIDE)
	var data := _copy(env.snapshot())
	var world := _world(env.now)
	verify(Records.valid(data,world) and env.people.rue.riding(),"one valid carriage checkpoint")
	var bad := _bad(data,world)
	var solo := Market.new()
	solo.saved_time = world
	solo.saved_living = data
	verify(solo.save(SOLO)==OK and solo.save(SOLO)==OK,"two solo generations")
	solo.saved_living = bad
	verify(solo.save(SOLO)==ERR_INVALID_DATA,"refuse a detached passenger before writing solo")
	_damage(SOLO,bad)
	var recovered := Market.new()
	recovered.restore(SOLO)
	verify(recovered.recovered and recovered.saved_living==data,"read the complete previous trip in solo")
	var host := Store.new()
	host.path = HOSTED
	verify(host.load_game()==OK,"new hosted world")
	host.world = world
	host.shared = solo.snapshot()
	host.living = data
	host.players.host = {story=solo.snapshot(),position=[0.,0.,1.],yaw=0.,cooldowns={}}
	verify(host.save_game()==OK and host.save_game()==OK,"two hosted generations")
	host.living = bad
	verify(host.save_game()==ERR_FILE_CORRUPT,"refuse a detached passenger before writing co-op")
	_damage(HOSTED,bad)
	var previous := Store.new()
	previous.path = HOSTED
	verify(previous.load_game()==OK and previous.living==data and not previous.warning.is_empty(),
			"read the complete previous trip in co-op")
	var restart := Table.new(life.lines,sky)
	if previous.living and restart.open(previous.living,env.now):
		restart.advance(22.*Plan.H)
		verify(restart.people.paz.wages==1 and restart.people.rue.fares==1 and restart.people.rue.wages==1,
				"one fare and one wage on each side after recovery")
