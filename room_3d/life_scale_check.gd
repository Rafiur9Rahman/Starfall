extends "res://room_3d/town_check.gd"
## Four real PartyPlay bodies and the complete host scene, no sockets,
## no disk autosaves. This same scene runs on Highroads with --reference.
## The optional population is a stress fixture outside all four views.
const K := Town.Layout.Region
const Day := preload("res://room_3d/world_time.gd")
const PITCHES := [Vector2(45,-648),Vector2(-716,-765),Vector2(432,-1353),Vector2(730,452)]
const CAST := ["rue","bryn","tess","lark"]
const LINKS := [0,2,4,5,7,8]
const START_HOUR := 13.5
const SEED := 713
const PHYSICS_HZ := 60
const WARMUP := 3*PHYSICS_HZ
const FRAMES := 30*PHYSICS_HZ
const SYNTHETIC := 512
const MIN_PACE := 1.68
const MAX_PACE := 2.62
var life
var reference := false
var extra := SYNTHETIC

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	reference = "--reference" in args
	if reference:
		extra = 0
	elif args.has("--population"):
		extra = args[args.find("--population")+1].to_int()
	room.save_path = temp_path
	add_child(room)
	room.setup_menu(false)
	room.set_view_distance(1,false)
	# All four have host collisions and advance under the real game clock.
	# There are no registered identities to save or remote RPC recipients.
	var session = room.party
	session.hosting = true
	session._start(0)
	room.world_time.weather_seed = SEED
	room.world_time.seconds = START_HOUR*Day.HOUR_SECONDS
	room.refresh_weather()
	for i in PITCHES.size():
		if i>0:
			session.play.add_member(i,room.Looks.preset(i))
		var m = session.play.members[i]
		session.play._change_zone(m.body,true)
		m.story.outside = true
		m.body.actor.position = Town.Layout.base(PITCHES[i])
		m.body.actor.velocity = Vector3.ZERO
		m.body.actor.reset_physics_interpolation()
	if not reference:
		life = room.get("living")
		life.start({})
		_populate(extra)
	await frames(WARMUP)
	verify(room.town.visitors.size()==PITCHES.size(),"four outside host observers")
	var smallest := INF
	for i in PITCHES.size():
		for j in i:
			smallest = minf(smallest,room.town.visitors[i].position.distance_to(room.town.visitors[j].position))
	verify(smallest>600.,"separate districts across the survey, closest %.1f m"%smallest)
	await _sample()
	if "--footprint" in args and not reference:
		_footprint()
	if not reference:
		_distant()
	# No exit checkpoint for synthetic people.
	session.active = false
	session.hosting = false
	print("LIFE SCALE failures: ",errors)
	get_tree().quit(int(errors>0))

func _populate(n:int) -> void:
	var lines = life.lines
	var env = life.table
	var start := Time.get_ticks_usec()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for i in n:
		var index:int = LINKS[i%LINKS.size()]
		var id:String = lines.link(index,index==4)
		var d = life.Diary.new("tess",lines,env.now)
		var pace := rng.randf_range(MIN_PACE,MAX_PACE)
		var duration:float = lines.lengths[id]*Day.SPEED/pace
		var departed:float = env.now-duration*rng.randf()
		d.who = "traffic"+str(i)
		d.city = lines.LINKS[index][1 if index==4 else 0]
		d.round_id = 1
		d._go(d.OUT,id,departed,pace,life.Plan.LONG_BREAK)
		env.add(d.who,d,env.now)
	print("Load fixture ",n," additional clocks in ",Time.get_ticks_usec()-start," us")
	verify(env.people.size()==life.ids.size()+n,"one record per journey, separate from the authored cast")

# Whole scene, including players, creatures and interior residents from
# Highroads. Count collision-enabled CharacterBody3Ds outside the timed loop.
func _colliders() -> int:
	var enabled := 0
	for node:CharacterBody3D in room.find_children("*","CharacterBody3D",true,false):
		if node.collision_layer!=0 and not node.is_queued_for_deletion():
			enabled += 1
	return enabled

func _sample() -> void:
	var starting_bodies := _colliders()
	var wall := PackedInt64Array()
	var active := 0
	var local := 0
	var peak := 0
	var nearby := {}
	var busiest := 0
	var before := room.world_time.elapsed_seconds() as float
	var counts := _counts()
	var old := counts
	var tick := Time.get_ticks_usec()
	for i in FRAMES:
		await get_tree().process_frame
		var end := Time.get_ticks_usec()
		wall.append(end-tick)
		if reference:
			tick = Time.get_ticks_usec()
			continue
		active += life.actors.size()
		peak = maxi(peak,life.actors.size())
		for id in life.actors:
			nearby[id] = true
			if life.actors[id].npc.is_visible_in_tree():
				local += 1
		var current := _counts()
		busiest = maxi(busiest,current.pops-old.pops)
		old = current
		# Exclude the extra work of reading test counters in each build.
		tick = Time.get_ticks_usec()
	var work := _counts()
	for key in counts:
		work[key] -= counts[key]
	verify(absf(room.world_time.elapsed_seconds()-before-FRAMES*Day.SPEED/PHYSICS_HZ)<.1,
			"observed 30 real seconds of game simulation")
	var sample := {reference=reference,extra=extra,frames=FRAMES,active_mean=float(active)/FRAMES,
		scene_bodies_start=starting_bodies,scene_bodies_end=_colliders(),
		active_peak=peak,drawn_mean=float(local)/FRAMES,awake_ids=nearby.keys(),work=work,
		peak_due=busiest,wall_us=_stats(wall)}
	if not reference:
		sample.population = life.table.people.size()
		sample.bytes = JSON.stringify(life.table.snapshot(),"",false,true).to_utf8_buffer().size()
		verify(peak==CAST.size() and nearby.size()==CAST.size() and nearby.has_all(CAST),
				"only four local travellers get physics bodies")
		verify(local>0 and local<=FRAMES,"only the host's own view is dressed")
		verify(work.probes<=FRAMES and work.searches<=LINKS.size(),"no world scan or per-frame route search")
		if extra>=SYNTHETIC:
			verify(work.events>0 and work.pops>=extra and work.pops<extra*10,
					"offscreen work follows due events, including an actual arrival")
	print("SCALE ",JSON.stringify(sample))

func _counts() -> Dictionary:
	if reference:
		return {}
	var env = life.table
	return {pops=env.pops,events=env.events,scans=env.scans,probes=env.probes,searches=env.lines.searches}

func _stats(data:PackedInt64Array) -> Dictionary:
	data.sort()
	var total := 0
	for v in data:
		total += v
	return {mean=float(total)/data.size(),p50=data[data.size()/2],p95=data[floori(.95*data.size())],
			p99=data[floori(.99*data.size())],max=data[-1]}

# Called outside the timed loop. Only compare the numerical payload,
# excluding ENet framing and player and weather updates. Oak and Halls
# must offer the same compact public records to four road observers.
func _footprint() -> void:
	var service = room.dining
	var capital:PackedFloat32Array = service.pack()
	var regional:bool = service.has_method("for_viewer")
	var counts := []
	var meal_bytes := []
	for i in PITCHES.size():
		var body = room.party.play.members[i].body
		var lives:PackedFloat32Array = life.pack(body)
		var packet:PackedFloat32Array = service.for_viewer(capital,body) if regional else capital
		verify(packet==capital,"a road observer receives no remote table service")
		if regional:
			verify(service.for_viewer(PackedFloat32Array(),body).is_empty(),"no kitchen in a road admission")
		counts.append(lives.to_byte_array().size())
		meal_bytes.append(packet.to_byte_array().size())
	var dressing := []
	var duties := []
	if regional:
		for site in service.ALL:
			if site not in service.VENUES:
				var blocker:CharacterBody3D = service.staff[site].set_piece.lane.blocker
				verify(blocker.collision_layer==0 and blocker.collision_mask==0,"no server collision in empty "+site)
		dressing = room.shops.branches.art.keys()
		duties = room.town.watch.active.keys()
		verify(dressing.is_empty(),"no dining room or registrar built at four remote viewpoints")
		for key in duties:
			var post = room.town.watch.posts[key]
			var stream = room.town.stream
			var range_m:float = stream.FAR_METRES[stream.distance]+stream.PREFETCH_METRES+stream.CELL_METRES*sqrt(2.)
			verify(PITCHES[0].distance_to(post.feet)<range_m,"only the host's local scenery")
	print("VIEWS ",JSON.stringify({traveller_bytes=counts,meal_bytes=meal_bytes,
			room_art=dressing,local_posts=duties,nodes=get_tree().get_node_count(),
			cells=room.town.stream.active.size(),static_bytes=OS.get_static_memory_usage()}))

func _distant() -> void:
	var env = life.table
	var n:int = env.people.size()
	var seen := {}
	var views := PackedVector3Array()
	for viewer in room.town.visitors:
		views.append(viewer.position)
	# Half an hour's scheduled time. Count dispatches, not just visible nodes.
	var detail := func(d,_from,_to): seen[d.who] = seen.get(d.who,0)+1
	var dispatches:int = env.pops
	var transitions:int = env.events
	var scheduler := PackedInt64Array()
	var searches:int = env.lines.searches
	var queries:int = env.probes
	for i in FRAMES:
		var origin := Time.get_ticks_usec()
		env.advance(env.now+Day.SPEED/PHYSICS_HZ,views,detail)
		scheduler.append(Time.get_ticks_usec()-origin)
	print("DISTANT ",JSON.stringify({records=n,dispatches=env.pops-dispatches,events=env.events-transitions,
			probes=env.probes-queries,searches=env.lines.searches-searches,detail=seen,scheduler_us=_stats(scheduler)}))
	for id in CAST:
		seen.erase(id)
	verify(seen.is_empty(),"zero physics callbacks for distant traffic")
