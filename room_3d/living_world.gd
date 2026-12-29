extends Node
## A single timetable belongs to the solo game or the host. Clients only
## receive nearby physical poses and the public results of handovers.
const Table := preload("res://room_3d/life_timetable.gd")
const Stand := preload("res://room_3d/life_stand.gd")
const Actor := preload("res://room_3d/life_actor.gd")
const Safety := preload("res://room_3d/life_safety.gd")
const Watch := preload("res://room_3d/life_watch.gd")
const Public := preload("res://room_3d/life_public.gd")
const Talk := preload("res://room_3d/life_talk.gd")
const Records := preload("res://room_3d/life_records.gd")
const Diary := Table.Diary
const Plan := Table.Plan
const Paths := Table.Paths
const Motion := Actor.Motion
const STAGES := Diary.MOVING+Diary.STANDING
var ids := Plan.JOBS.keys()
const NETWORK_REACH := 56.
const WIRE_PI := PI+1e-6 # Float32 rounds PI slightly upwards.
enum Wire { INDEX, X, Z, YAW, SPEED, STAGE, CHOICE, BLEND, SIZE }
var room
var town
var lines := Paths.new()
var table:Table
var watch := Watch.new()
var stand := Stand.new()
var company := preload("res://room_3d/life_company.gd").new()
var safety := Safety.new()
var public_life := Public.new()
var _presented := -1
var _date := -1
var actors := {}
var _viewers := PackedVector3Array()
var _running := false
var _seek := false

func build(game) -> void:
	room = game
	town = game.town
	town.life = self
	name = "LivingWorld"
	room.add_child(self)
	lines.build(room.atlas.routes)
	# Residents keep their surveyed lengths, including part-complete
	# journeys in older saves. Only the player's dots use this preference.
	room.atlas.routes.prefer_clear_lane(Paths.INK)
	for visitor in [Plan.GUARD,Plan.SHEPHERD]:
		room.atlas.routes.prefer_clear_lane(Plan.JOBS[visitor].call)
	Records.survey = lines.lengths
	stand.build(town)
	public_life.build(town)
	watch.build(self)
	safety.build(self)

func start(records:Dictionary) -> bool:
	var now:float = room.world_time.elapsed_seconds()
	var schedule := Table.new(lines,room.world_time)
	schedule.danger = safety.known
	if not schedule.open(records,now):
		return false
	for actor:Actor in actors.values():
		actor.close()
	actors.clear()
	company.clear()
	table = schedule
	_seek = false
	table.on_event = _exchange
	table.on_mail_departure = room.dispatch.depart
	table.on_part = _part
	public_life.refresh(table)
	stand.reopen(table.people[Plan.DRIVER])
	_claim()
	return true

func _exchange(d:Diary,at:float) -> void:
	watch.exchange(d,at)
	if d.who==Plan.POST:
		room.dispatch.arrive(at)

func _part(who:String,trip:int) -> void:
	# A public visit ends on time. Someone who was away can still keep
	# their own invitation next time, without repeating the public event.
	if who==Plan.BELL and table.people[who].stage==Diary.LOST:
		remember(func(mem): return Talk.Memory.retire(mem.contacts,who))
	else:
		remember(func(mem): return Talk.Memory.part(mem.contacts,who,trip),false)

# Run a dated event once per stable identity. Active players have a Story
# object, offline players a saved dictionary. Only tell a client about its
# own change, and never edit an absent player's record by seat number.
func remember(change:Callable, include_absent:=true) -> void:
	if not town.party_active:
		change.call(room.story.memories)
	elif not town.party_guest:
		var party = room.party
		for number in party.play.members:
			var story = party.play.members[number].story
			if change.call(story.memories):
				party.send_market(number,"")
				party.progress.request_save()
		if not include_absent:
			return
		var progress = party.progress
		for key in progress.store.players:
			if not progress.present(key) and change.call(progress.store.players[key].story.memories):
				progress.request_save()

func _claim() -> void:
	_running = true
	var id := Plan.POST
	town.homes.origins.erase(id)
	town.homes.trips.erase(id)
	town.homes.state(id,town.homes.WALKING)
	town.locals[id].npc.collision_layer = 0
	town.locals[id].npc.visible = false

func owns(id:String) -> bool:
	return _running and (id==Watch.TRAY or id in Plan.JOBS) and (town.party_active or room._solo_running)

func snapshot() -> Dictionary:
	if not table or town.party_guest:
		return {}
	var now:float = room.world_time.elapsed_seconds()
	# The room may autosave between the clock and the town physics step.
	# Settle that same interval once, including any collision or meeting.
	# Otherwise a reload can advance a wage without its private report.
	if now<table.now:
		start({})
	elif now-table.now>Table.MAX_FRAME:
		table.advance(now)
		_seek = true
	elif now>table.now:
		_advance(now)
	room.dispatch.tick(now)
	return table.snapshot()

func _steer(d:Diary, before:float, now:float) -> void:
	if not actors.has(d.who):
		return
	var a:Actor = actors[d.who]
	if d.who==Plan.BELL:
		safety.observe(d,(now-before)/Plan.Day.SPEED)
	a.motion.move(a.npc,d,before,now,town.engaged(d.who) and d.stage not in [Diary.HURT,Diary.MENDING,Diary.LOST],town)

func _body(id:String,at:Vector3) -> Actor:
	if not actors.has(id):
		actors[id] = Actor.new(town,id,Motion.ground(at),room.FOOT_RADIUS)
	return actors[id]

func _retire(current:Dictionary) -> void:
	for id in actors.keys():
		if not current.has(id):
			actors[id].close()
			actors.erase(id)

func _advance(time:float) -> void:
	_viewers.clear()
	if town.party_active:
		for member in town.visitors:
			_viewers.append(member.position)
	elif town.visible:
		_viewers.append(town.player.position)
	table.advance(time,_viewers,_steer)

func tick(dt:float) -> void:
	if town.party_guest:
		for a:Actor in actors.values():
			a.follow(dt)
			a.show_local(dt)
		stand.present(actors,dt)
		return
	if not table or not (room._solo_running or town.party_active):
		return
	var time:float = room.world_time.elapsed_seconds()
	if time<table.now:
		start({})
	if not _running:
		_claim()
	var jump:bool = _seek or time-table.now>Table.MAX_FRAME
	_seek = false
	_advance(time)
	room.dispatch.tick(time)
	if table.events!=_presented or _date!=room.world_time.day:
		_presented = table.events
		_date = room.world_time.day
		public_life.refresh(table)
	stand.park(Stand.where(table.people[Plan.DRIVER]))
	_retire(table.awake)
	for id:String in table.awake:
		var d:Diary = table.awake[id]
		var first := not actors.has(id)
		var a := _body(id,d.at(time)+d.offset) if first else actors[id] as Actor
		if jump or d.riding():
			a.npc.position = Motion.ground(d.at(time)+d.offset)
			if jump:
				a.npc.reset_physics_interpolation()
		a.sync(d,time)
		a.show_local(dt,first or jump)
	stand.settle(table.people[Plan.DRIVER],actors,dt)
	stand.present(actors,dt)
	company.tick(self,jump)
	if town.party_active:
		for slot in room.party.play.members:
			var member = room.party.play.members[slot]
			member.story.order.book.escort.tick(self,member.body,member.story,slot,jump)
	else:
		room.story.order.book.escort.tick(self,room,room.story,-1,jump)

func nearest(point:Vector3, distance:float) -> String:
	var found := ""
	for id in actors:
		var a:Actor = actors[id]
		var gap := point.distance_to(a.npc.position)
		if gap<distance and a.talkable() and in_reach(id,point):
			found = id
			distance = gap
	if owns(Watch.TRAY) and Watch.in_reach(point) and point.distance_to(Watch.point())<distance:
		return Watch.TRAY
	return found

func in_reach(id:String, point:Vector3) -> bool:
	if id==Watch.TRAY:
		return Watch.in_reach(point)
	if not actors.has(id) or not actors[id].talkable():
		return false
	var body:CharacterBody3D = actors[id].npc
	# Rue can come to rest one sidestep out after passing the queue.
	# Both speakers use the oven's counter radius during the handover.
	var oven:bool = id==Plan.POST and actors[id].stage==Diary.VISIT
	var radius:float = town.TALK_RADIUS if oven else town.Neighbours.CONTACT_RANGE
	if point.distance_to(body.position)>radius:
		return false
	var eye:Vector3 = Vector3.UP*town.CHAT_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(point+eye,body.position+eye,town.STREET,[body.get_rid()])
	return body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func pack(body) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if not body.outside:
		return out
	out.append(stand.dock)
	# One extra float for a nearby turn. Straight or distant docks
	# retain the original one-float header.
	if stand.dock!=Stand.Dock.AWAY and is_finite(table.people[Plan.DRIVER].team_yaw) and (
			body.actor.position.distance_squared_to(stand.body.position)<=NETWORK_REACH*NETWORK_REACH):
		out.append(stand.heading)
	for id in actors:
		var a:Actor = actors[id]
		var pos := a.npc.position
		if body.actor.position.distance_squared_to(pos)>NETWORK_REACH*NETWORK_REACH:
			continue
		out.append_array(PackedFloat32Array([ids.find(id),pos.x,pos.z,a.heading,a.speed,
				STAGES.find(a.stage),Diary.CHOICES.find(a.choice),a.blend]))
	return out

static func first_pose(data:PackedFloat32Array) -> int:
	return data.size()%Wire.SIZE

func receive(data:PackedFloat32Array) -> void:
	if not town.party_guest:
		return
	if data.is_empty():
		_retire({})
		stand.park(Stand.Dock.AWAY)
		return
	var start := first_pose(data)
	if start not in [1,2] or data.size()>start+ids.size()*Wire.SIZE:
		return
	var present := {}
	for x in data:
		if not is_finite(x):
			return
	# PackedFloat32Array values are floats. Variant array membership
	# distinguishes 1.0 from Dock.BRIDGE even when numeric equality holds.
	if data[0]!=floorf(data[0]) or data[0]<Stand.Dock.AWAY or data[0]>Stand.Dock.STILE:
		return
	if start==2 and (data[0]==Stand.Dock.AWAY or absf(data[1])>WIRE_PI):
		return
	for i in range(start,data.size(),Wire.SIZE):
		if data[i]!=floorf(data[i]) or data[i+Wire.STAGE]!=floorf(data[i+Wire.STAGE]) or (
				data[i+Wire.CHOICE]!=floorf(data[i+Wire.CHOICE]) or data[i+Wire.BLEND]<0. or data[i+Wire.BLEND]>1.):
			return
		var id := int(data[i+Wire.INDEX])
		var stage := int(data[i+Wire.STAGE])
		var choice := int(data[i+Wire.CHOICE])
		if id<0 or id>=ids.size() or present.has(ids[id]) or stage<0 or stage>=STAGES.size() or choice<0 or choice>=Diary.CHOICES.size():
			return
		present[ids[id]] = i
	if not _running:
		_claim()
	stand.receive(int(data[0]) as Stand.Dock,data[1] if start==2 else INF)
	_retire(present)
	for id in present:
		var i:int = present[id]
		var p := Motion.ground(Vector3(data[i+Wire.X],0.,data[i+Wire.Z]))
		var first:bool = not actors.has(id)
		var a := _body(id,p)
		a.target = p
		a.speed = data[i+Wire.SPEED]
		a.look = data[i+Wire.YAW]
		a.apply_state(STAGES[int(data[i+Wire.STAGE])],Diary.CHOICES[int(data[i+Wire.CHOICE])],data[i+Wire.BLEND])
		if first:
			a.show_local(0.,true)

func page(id:String,body,story) -> Dictionary:
	if id==Watch.TRAY:
		return Watch.tray_page(story,room.world_time.day)
	var sheet := Talk.page(table.people[id],story,body,self)
	Watch.recollection(id,story,body,sheet)
	var book = story.order.book
	if book.work==id and not book.witness:
		sheet.line = "Someone’s asking after me? Tell the Guild I’m safe. Thank you for coming all this way."
		sheet.options.push_front([book.slip("ask",id,room.world_time.day),"Send word that you’re safe"])
	return sheet

func answer(id:String,action:String,body,story) -> String:
	if not body.outside or not table or not in_reach(id,body.actor.position):
		return ""
	if action.begins_with(story.order.Records.ACTION):
		return story.order.book.sign_report(id,action,room.world_time.day)
	if id==Watch.TRAY or action==Watch.RETURN:
		return watch.act(id,action,story,body)
	if action.begins_with(Public.BUY):
		return public_life.buy(table.people[id],action,story,table)
	return Talk.answer(table.people[id],action,story,body,self)

func post_closer(point:Vector3, distance:float) -> bool:
	# Compare the two visible people, including any sidestep around a visitor.
	var post:Actor = actors.get(Plan.POST)
	return post and post.stage==Diary.VISIT and point.distance_to(post.npc.position)<distance and in_reach(Plan.POST,point)

func mill_note() -> String:
	if actors.has(Plan.POST) and actors[Plan.POST].stage==Diary.VISIT:
		return "Rue’s brought Edie’s recipe. "
	if public_life.letters():
		return "Edie’s loaf is cooling. "
	return ""
