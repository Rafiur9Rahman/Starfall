extends "res://room_3d/town_check.gd"
## Run in an isolated StarfallChecks profile. Use the actual room and
## collision survey, including the approach to each of the five gates.
const Paths := preload("res://room_3d/life_paths.gd")
const Plan := preload("res://room_3d/life_plan.gd")
const Walker := preload("res://room_3d/pedestrian.gd")
const Schedule := preload("res://room_3d/life_timetable.gd")
const Diary := Schedule.Diary
var lines := Paths.new()

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(8)
	room._travel(true,false)
	await frames(4)
	lines.build(room.atlas.routes)
	_network()
	_streets()
	_first_trip()
	_reload()
	_follow()
	print("LIVING failures: ",errors)
	get_tree().quit(int(errors>0))

# Independent all-pairs distances, including the five gate approaches.
# Use the ground samples themselves. Counting edges would prefer the wrong
# way round the region on a number of these trips.
func _distances(closed:int) -> Dictionary:
	var dist := {}
	for a in Paths.TOWNS:
		dist[a] = {}
		for b in Paths.TOWNS:
			dist[a][b] = 0. if a==b else INF
	for road in Paths.LINKS.size():
		if road==closed:
			continue
		var ends:Array = Paths.LINKS[road]
		var points:PackedVector3Array = lines.paths[Paths.link(road)]
		var metres := 0.
		for i in range(1,points.size()):
			metres += points[i-1].distance_to(points[i])
		dist[ends[0]][ends[1]] = metres
		dist[ends[1]][ends[0]] = metres
	for via in Paths.TOWNS:
		for a in Paths.TOWNS:
			for b in Paths.TOWNS:
				dist[a][b] = minf(dist[a][b],dist[a][via]+dist[via][b])
	return dist

func _network() -> void:
	var tested := 0
	var detours := 0
	var worst := 0.
	var open := _distances(-1)
	verify(Paths.K.EXTENT.size==Vector2(2256,2472) and Paths.LINKS.size()==11,
			"Highroads survey including water, ten outer links and the north road")
	for closed in range(-1,Paths.LINKS.size()):
		var good := 0
		var costs := _distances(closed)
		for a in Paths.TOWNS:
			for b in Paths.TOWNS:
				if a==b:
					continue
				var city:String = a
				var path := lines.itinerary(a,b,closed)
				var metres := 0.
				for id:String in path:
					if int(id.get_slice("/",1))==closed:
						break
					if not lines.point(id).is_equal_approx(Paths.Layout.base(Paths.hub(city))):
						break
					metres += lines.lengths[id]
					city = Paths.destination(id)
					if not lines.point(id,true).is_equal_approx(Paths.Layout.base(Paths.hub(city))):
						city = ""
						break
				if city==b and absf(metres-costs[a][b])<EPS:
					good += 1
					if metres>open[a][b]+EPS:
						detours += 1
						worst = maxf(worst,metres-open[a][b])
				else:
					print("gap ",a," to ",b," via ",path)
		tested += good
		verify(good==56,"every ordered town pair, closed link %d"%closed)
	print("Shortest journeys ",tested,", longer after closure ",detours,", longest extra distance ",worst," m, trees ",lines.searches)
	verify(detours>0 and worst>0.,"closed links actually change travel distances")
	verify(lines.searches==96,"one tree per source and closure")

func _streets() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = Walker.RADIUS
	shape.height = Walker.HEIGHT
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = Town.STREET
	var skip: Array[RID] = [room.actor.get_rid(),room.town.schedule.walker.npc.get_rid()]
	for w in room.town.walkers:
		skip.append(w.npc.get_rid())
	q.exclude = skip
	var space:PhysicsDirectSpaceState3D = room.actor.get_world_3d().direct_space_state
	var total := 0.
	for id:String in lines.paths:
		if id.ends_with(Paths.REVERSE):
			continue
		# Boarding and the empty run start inside the parked team's own
		# footprint. Other pedestrians must be able to walk past it.
		q.exclude = skip+[room.living.stand.body.get_rid()] if id in ["coach","alight","step","paz/climb"] else skip
		var points:PackedVector3Array = lines.paths[id]
		var problem := ""
		for i in range(1,points.size()):
			q.transform.origin = points[i-1]+Vector3.UP*Walker.HEIGHT*.5
			q.motion = Vector3.ZERO
			var hit := space.intersect_shape(q,1)
			q.motion = points[i]-points[i-1]
			if hit or space.cast_motion(q)[0]<1.:
				problem = " at %s toward %s "%[points[i-1],points[i]]+str(hit)
				break
		total += lines.lengths[id]
		verify(problem.is_empty(),"%s %.1fm open to a walking resident"%[id,lines.lengths[id]]+problem)
	print("Walkable network sampled %.1f m"%total)

func _first_trip() -> void:
	var day := Plan.Day.new()
	day.weather_seed = 713
	var trips := Schedule.new(lines,day)
	verify(trips.open({},7.*Plan.H),"start a new day")
	var d:Diary = trips.people.rue
	var same := d
	var route := []
	for i in 14:
		print("Rue ",d.stage," ",Plan.stamp(trips.now)," until ",Plan.stamp(d.due)," ",d.money,"c ",d.choice)
		route.append(d.stage)
		trips.advance(d.due)
		if d.stage==Diary.HOME:
			break
	verify(d.stage==Diary.HOME and d==same and d.wages==1 and d.fares==1,"one return ticket, one payment, one person")
	verify(d.money==Plan.JOBS.rue.purse-Plan.PACKED_LUNCH+Plan.JOBS.rue.wage-2*Plan.DINNER-Plan.FARE-Plan.RENT,
			"rent, meals, ticket and income balance")
	verify(route.has(Diary.OUT) and route.has(Diary.VISIT) and route.has(Diary.RETURN),"first day round trip")

func _reload() -> void:
	var day := Plan.Day.new()
	day.weather_seed = 713
	var env := Schedule.new(lines,day)
	env.open({},day.elapsed_seconds())
	var d:Diary = env.people.rue
	env.advance(12.75*Plan.H)
	var half:float = d.clock.snapshot().depart+d.clock.snapshot().duration*.5
	env.advance(half+Plan.LONG_BREAK*.5)
	var point := d.at(env.now)
	var left := d.due
	d.delay(env.now+Plan.H,env.now)
	env.advance(env.now+Plan.H)
	var checkpoint:Dictionary = JSON.parse_string(JSON.stringify(env.snapshot(),"",false,true))
	verify(d.clock.stopped(env.now) and point.distance_to(d.at(env.now))<EPS and absf(d.due-left-Plan.H)<EPS,
			"waiting through an interruption keeps the rest stop")
	var reopened := Schedule.new(lines,day)
	verify(reopened.open(checkpoint,env.now),"restore timed stop after an hour’s delay")
	var copy:Diary = reopened.people.rue
	verify(copy.at(reopened.now).distance_to(point)<EPS and copy.clock.stopped(env.now),"same position and unspent wait")
	reopened.advance(19.*Plan.H)
	verify(copy.choice=="missed" and copy.fares==0 and copy.stage==Diary.RETURN,
			"a late letter misses the carriage and returns on foot")
	var pay := copy.money
	var seen := copy.at(reopened.now)
	var obs := PackedVector3Array([Paths.Layout.base(Paths.K.MOSS),Paths.Layout.base(Paths.K.DRIFT),seen,seen])
	reopened.advance(reopened.now+1.,obs)
	verify(reopened.awake.get("rue")==copy,"two observers on one physical journey")
	reopened.advance(reopened.now+20.,PackedVector3Array([Paths.Layout.base(Paths.K.TIDE)]))
	verify(not reopened.awake.has("rue") and copy.money==pay,"last observer leaves, same paid journey")
	var at_gate := copy.due
	reopened.advance(at_gate, PackedVector3Array([Paths.Layout.base(Paths.BRIDGE)]))
	verify(copy.stage==Diary.UNLOAD and reopened.awake.has("rue") and copy.at(at_gate).distance_to(Paths.Layout.base(Paths.BRIDGE))<EPS,
			"another player receives the walker at the bridge after midnight")
	for funds in [0,Plan.FARE,Plan.FARE+Plan.RESERVE-1,Plan.FARE+Plan.RESERVE]:
		var choice := Plan.coach_choice(Plan.JOBS.rue,16.*Plan.H,funds,day)
		verify((choice=="coach")==(funds>=Plan.FARE+Plan.RESERVE),"fare and dinner reserve at %dc"%funds)
	var sky := day.weather_at(20.8*Plan.H)
	var wet:Dictionary = Plan.JOBS.rue.duplicate()
	wet.coach = 20.8
	verify(sky.y>day.RAIN_THRESHOLD and Plan.coach_choice(wet,18.*Plan.H,100,day)=="rain","a real shower cancels service")

func _follow() -> void:
	const DT := 1./30.
	var game = room.living
	room.world_time.weather_seed = 713
	room.world_time.seconds = 7.6*Plan.H
	room.actor.position = Paths.Layout.base(Paths.INK)+Vector3.BACK*1.32
	room.actor.velocity = Vector3.ZERO
	game.start({})
	game.tick(DT)
	var rue:Diary = game.table.people.rue
	var body:CharacterBody3D = room.town.locals.rue.npc
	verify(game.actors.has("rue") and game.actors.rue.npc==body and body.visible,"the original courier at Ink & Quill")
	room.interact()
	verify(room.town.chatting=="rue" and "08:15" in room.hud.speech.text,"counter conversation explains the independent journey")
	room._respond("life_promise")
	var mem = room.story.memories.get_contact("rue")
	verify(mem.promise==rue.round_id and mem.days==1,"a promise is saved for this courier run")
	var max_step := 0.
	var saw_mail := false
	var saw_reply := false
	var rode := false
	var walk := 0.
	var stages := []
	var held := 0.
	var reload := false
	var bridge := false
	for i in 30000:
		var before := body.position
		if rue.stage==Diary.HOME:
			break
		if not stages.has(rue.stage):
			stages.append(rue.stage)
			print("Observed ",rue.stage," at ",Plan.stamp(game.table.now)," ",body.position)
		room.actor.position = before+Vector3.RIGHT*4.8
		room.world_time.advance(DT)
		game.tick(DT)
		if rue.stage==Diary.HOME:
			break
		if not game.actors.has("rue"):
			verify(false,"no lost actor during "+rue.stage)
			break
		var moved := before.distance_to(body.position)
		if moved>Plan.COACH_PACE*DT+.085:
			print("Long step ",rue.stage," ",before," to ",body.position," ",rue.offset," after ",game.table.now)
		max_step = maxf(moved,max_step)
		if rue.stage==Diary.OUT:
			walk += moved
			saw_mail = saw_mail or game.actors.rue.mail.visible
			bridge = bridge or body.position.z<Paths.Road.LANDING.y
			if not reload and body.position.z < Paths.Road.MERGE.y:
				reload = true
				room._capture_solo()
				var story := Story.new()
				verify(room.story.save(temp_path)==OK and story.restore(temp_path)=="" and not story.save_locked,
						"save and reload the moving courier in a disposable solo slot")
				verify(story.memories.get_contact("rue").promise==rue.round_id and story.saved_living.has("rue"),
						"keep the personal promise separate from the ledger")
				if story.saved_living.has("rue"):
					verify(game.start(story.saved_living),"restore the real survey")
					game.tick(DT)
					rue = game.table.people.rue
					verify(body.position.distance_to(before)<.2,"no jump on reopen")
		if rue.stage==Diary.VISIT and not saw_reply:
			saw_reply = true
			room.actor.position = body.position+Vector3.LEFT*1.28
			room.interact()
			verify(room.town.chatting=="rue" and "You came" in room.hud.speech.text and game.actors.rue.loaf.visible,
					"arrival remembers the right player and changes the parcel")
			room._respond("life_keep")
			verify(room.story.memories.get_contact("rue").kept,"kept a specific promise")
		if rue.riding():
			rode = game.actors.has(Plan.DRIVER) and game.actors.rue.seated and body.position.distance_to(game.actors[Plan.DRIVER].npc.position)<.05
		held = held+DT if rue.clock and moved<.00001 and not rue.clock.stopped(game.table.now) else 0.
		if held>8.:
			print("Stall ",rue.stage," ",body.position," step ",rue.offset," projected ",rue.at(game.table.now))
			break
	print("Max step ",max_step," on foot ",walk," via ",stages," final ",body.position)
	verify(bridge and saw_mail and walk>1050. and saw_reply,"walk the actual 1 km road under physical observation")
	verify(max_step<Plan.COACH_PACE*DT+.085,"bounded physical motion through boarding and arrival")
	verify(rode and rue.wages==1 and rue.fares==1,"one seated passenger follows one paid coach")
	verify(rue.stage==Diary.HOME and not body.visible and not body.collision_layer,"walk home and disappear only at the door")
