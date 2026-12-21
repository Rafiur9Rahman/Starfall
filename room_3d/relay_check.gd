extends "res://room_3d/town_check.gd"
## Four physical observers on two surveyed roads. Check the host and each
## outgoing pose stream against an independent, entirely unobserved clock.
## The ENet test separately exercises four real clients and two restarts.
const Table := preload("res://room_3d/life_timetable.gd")
const Paths := Table.Paths
const Plan := Table.Plan
const Diary := Table.Diary
const Id := Plan.WEAVER
const Store := preload("res://room_3d/party_save.gd")
const SLOT := "user://relay.json"
const H := Plan.H
const DT := 1./20.
const START := 9.9
const STOP := 28.6
const SURVEY := [[3,.17],[3,.76],[4,.24],[4,.86]]
const VIEWS := [0,2,1,2]
const SHOULDER := 3.32
const TOLERANCE := .14
const SEED := 713
var session
var life
var sky:Plan.Day
var d:Diary
var readings := []
var bodies := []
var skipped := 0
var problems := {}

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	room.setup_menu(false)
	room.set_view_distance(VIEWS[0],false)
	session = room.party
	session.hosting = true
	session._start(0)
	life = room.living
	sky = room.world_time
	sky.weather_seed = SEED
	sky.seconds = START*H
	life.start({})
	d = life.table.people[Id]
	_stations()
	await frames(6)
	verify(room.town.visitors.size()==4,"entire host roster outside")
	_trip()
	session.active = false
	session.hosting = false
	print("RELAY failures: ",errors)
	get_tree().quit(int(errors>0))

func _stations() -> void:
	var gap := INF
	for i in SURVEY.size():
		if i:
			session.play.add_member(i,room.Looks.preset(i))
		var member = session.play.members[i]
		session.play._change_zone(member.body,true)
		member.story.outside = true
		var walk := Paths.Clock.new()
		var id := Paths.link(SURVEY[i][0])
		walk.depart(life.lines.surveys[id],0.,H)
		var m:float = walk.length*SURVEY[i][1]
		var p := walk.position_at(m)
		var side := p.direction_to(walk.position_at(m+1.)).cross(Vector3.UP).normalized()
		var at := p+side*SHOULDER
		at.y = Town.Layout.street_y(at)
		for body in bodies:
			gap = minf(gap,at.distance_to(body.actor.position))
		member.body.actor.position = at
		member.body.actor.velocity = Vector3.ZERO
		member.body.actor.reset_physics_interpolation()
		bodies.append(member.body)
		readings.append({times=0,poses=0,saw=false,last=Vector3.INF,previous=-2,first=0.,max_step=0.,t=0.})
	verify(gap>400.,"four separate pitches, closest %.1f m"%gap)

func _problem(message:String) -> void:
	problems[message] = true

func _frames(tick:int) -> void:
	var observed := 0
	var actors:Dictionary = life.actors
	var active:bool = actors.has(Id)
	for i in bodies.size():
		var viewer = bodies[i]
		var p:Vector3 = viewer.actor.position
		var entry:Dictionary = readings[i]
		var stream:PackedFloat32Array = life.pack(viewer)
		var count := 0
		var target := Vector3.INF
		for j in range(1,stream.size(),life.Wire.SIZE):
			if life.ids[int(stream[j])]==Id:
				count += 1
				target = Vector3(stream[j+life.Wire.X],0.,stream[j+life.Wire.Z])
				target.y = Town.Layout.street_y(target)
		if count>1 or (count==1 and not active):
			_problem("duplicate or unowned actor")
		var radius:float = life.Actor.DRAW[VIEWS[i]]
		if count==0:
			if d.active() and d.at(life.table.now).distance_to(p)<radius:
				_problem("missing while visible")
			continue
		observed += 1
		var actor = actors[Id]
		var distance := target.distance_to(p)
		if target.distance_to(actor.npc.position)>EPS or distance>life.NETWORK_REACH+EPS:
			_problem("sent a second position")
		entry.poses += 1
		if entry.previous!=tick-1:
			entry.times += 1
			entry.first = distance
			entry.t = life.table.now
			if distance<=radius:
				_problem("appeared within draw range")
		else:
			entry.max_step = maxf(entry.max_step,target.distance_to(entry.last))
		entry.saw = entry.saw or distance<radius
		entry.last = target
		entry.previous = tick
		if i!=0 and (actor.npc.visible or actor.prepared):
			_problem("host dressed a guest-only body")
		if i==0 and actor.npc.visible!=(distance<radius):
			_problem("host view distance")
	if observed>1:
		_problem("sent person to another district")
	if not active:
		skipped += 1

func _save() -> void:
	var saved := Store.new()
	saved.path = SLOT
	if saved.load_game()!=OK:
		verify(false,"open a disposable world before the first write")
		return
	session.progress.store = saved
	for index in session.play.members:
		var key:String = Store.HOST if not index else str("traveller",index).sha256_text()
		session.progress._identities[index] = key
	if session.progress.save(session)!=OK:
		verify(false,"save the four outlying players and moving weaver")
		return
	var loaded := Store.new()
	loaded.path = saved.path
	var time:float = life.table.now
	var before := d.at(time)
	var till := d.money
	var eta := d.due
	if loaded.load_game()!=OK or loaded.players.size()!=4 or loaded.living.is_empty() or not (
			sky.restore(loaded.world) and life.start(loaded.living)):
		verify(false,"freshly read hosted ledger")
		return
	verify(d!=life.table.people[Id],"a fresh weaver restored from a four-player save")
	d = life.table.people[Id]
	verify(absf(life.table.now-time)<.001 and absf(eta-d.due)<.001 and d.money==till and
			before.distance_to(d.at(life.table.now))<EPS,"paused on disk, same money and road position")
	room.training.field.wildlife.restore(loaded.habitats)

func _trip() -> void:
	var alone := Table.new(life.lines,sky)
	alone.open({},sky.elapsed_seconds())
	var old := Vector3.INF
	var last_step := 0.
	var reloaded := false
	var checkpoint := false
	var far := false
	var routes := {}
	var i := 0
	while sky.elapsed_seconds()<STOP*H:
		i += 1
		sky.advance(DT)
		life.tick(DT)
		_frames(i)
		if d.stage==Diary.OUT:
			routes[d.route] = true
		if life.actors.has(Id):
			var point:Vector3 = life.actors[Id].npc.position
			if old.is_finite():
				last_step = maxf(last_step,point.distance_to(old))
			old = point
		else:
			old = Vector3.INF
		if not reloaded and life.table.now>15.*H and not life.actors.has(Id):
			_save()
			reloaded = true
		if not checkpoint and life.table.now>Plan.D:
			checkpoint = true
			far = d.stage==Diary.OUT and d.route==Paths.link(4) and d.wages==0
	for n in readings.size():
		var r:Dictionary = readings[n]
		print("Station ",n," view ",life.Actor.DRAW[VIEWS[n]]," m first ",r.first," at ",Plan.stamp(r.t),
				" packets ",r.poses," max step ",r.max_step)
		verify(r.times==1 and r.saw and r.max_step<TOLERANCE,"station %d saw one smooth approach"%n)
	print("Relay ",i," ticks, ",skipped," without Tess in physics. Problems ",problems)
	verify(problems.is_empty() and last_step<TOLERANCE and skipped>i*.65,"no duplicate, teleport or distant costume")
	verify(far and reloaded and routes.size()==2,"two continuous legs through Crownmere and midnight")
	var other:Diary = alone.people[Id]
	for step in 50:
		if d.wages:
			break
		sky.advance((d.due-life.table.now)/Plan.Day.SPEED)
		life.tick(DT)
	alone.advance(life.table.now+.01)
	print("Handover world hours ",d.last_visit/H," vs ",other.last_visit/H," wallet ",d.money)
	verify(other.wages==1 and d.wages==1 and d.stock==Plan.PACKS[Id] and d.money==other.money and
			absf(d.last_visit-other.last_visit)<.01,"the observed and unseen trip make one identical sale")
