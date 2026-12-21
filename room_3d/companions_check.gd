extends "res://room_3d/town_check.gd"
## Actual shared distance rather than a proximity or dialogue counter.
const Talk := preload("res://room_3d/life_talk.gd")
const Memory := Talk.Memory
const Friends := Memory.Friends
const Diary := Talk.Diary
const Plan := Talk.Plan
const Paths := Diary.Paths
const DT := 1./30.
const SEED := 713
const BESIDE := Vector3.RIGHT*1.34
const TESS := Plan.WEAVER
const H := Plan.H
const D := Plan.D
var sky:Plan.Day
var life
var story:Story

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(6)
	room._travel(true,false)
	await frames(6)
	sky = room.world_time
	life = room.living
	story = room.story
	sky.weather_seed = SEED
	_walk()
	_meals()
	_missed()
	_saved_place()
	_bell()
	_dates()
	print("COMPANIONS failures: ",errors)
	get_tree().quit(int(errors>0))

func _set_clock(time:float) -> void:
	sky.day = floori(time/D)+1
	sky.seconds = fposmod(time,D)

func _begin(id:String,hour:float) -> Diary:
	_set_clock(7.*H)
	life.start({})
	_set_clock(hour*H)
	life.table.advance(sky.elapsed_seconds())
	var d:Diary = life.table.people[id]
	room.actor.position = d.at(life.table.now)+BESIDE
	room.actor.velocity = Vector3.ZERO
	life.tick(DT)
	return d

func _walk() -> void:
	var d := _begin(TESS,23.89)
	var actor = life.actors[TESS]
	var memory:Memory = story.memories
	verify(d.stage==Diary.OUT and d.route==Paths.link(4),"meet Tess on the descent")
	for i in 3:
		room.interact()
		verify(room.town.chatting==TESS and room.hud.choices.any(
			func(b): return b.get_meta("action")==Talk.COMPANY),"personal walk invitation")
		room._respond(Talk.COMPANY)
		verify(life.company.joined(story,d) and not memory.get_contact(TESS).days,
				"saying yes alone earns nothing")
		if i==0:
			room.actor.position += Vector3.LEFT*18.
			life.tick(DT)
			verify(not life.company.joined(story,d),"walking away ends it")
			room.actor.position = actor.npc.position+BESIDE
		elif i==1:
			var reload_data:Dictionary = life.snapshot()
			verify(life.start(reload_data),"reload midway through an invitation")
			life.tick(DT)
			d = life.table.people[TESS]
			actor = life.actors[TESS]
			verify(not life.company.joined(story,d),"reloading cannot finish a walk")
	var from:float = d.clock.metres(life.table.now)
	var gap := 0.
	for i in 900:
		if not life.company.joined(story,d):
			break
		var desired:Vector3 = actor.npc.position+BESIDE-room.actor.position
		desired.y = 0.
		room.actor.move_and_collide(desired.limit_length(Plan.JOBS.tess.pace*DT))
		room.actor.position.y = Town.Layout.street_y(room.actor.position)
		gap = maxf(gap,actor.npc.position.distance_to(room.actor.position))
		sky.advance(DT)
		life.tick(DT)
	var r := memory.get_contact(TESS)
	print("Companions ",d.route," metres together ",d.clock.metres(life.table.now)-from," gap ",gap," day ",sky.day)
	verify(sky.day==2 and gap<2. and d.clock.metres(life.table.now)-from>=Talk.WALK_METRES and r.days==1 and
			r.last_day==1 and r.walk==d.round_id and r.shared,"one 36 m outing across midnight belongs to the start day")
	verify(life.answer(TESS,Talk.COMPANY,room,story).is_empty(),"the second half cannot start a duplicate")
	var copy := Story.new()
	verify(copy.restore(temp_path)=="" and not copy.save_locked and copy.memories.get_contact(TESS).walk==d.round_id,
			"completed walk survives a real slot load")
	verify("beside me" in life.page(TESS,room,story).line and not "beside me" in life.page(TESS,room,Story.new()).line,
			"only the walking partner hears the callback")

func _meals() -> void:
	var d := _begin(Plan.POST,16.8)
	var a := Story.new()
	var b := Story.new()
	var c := Story.new()
	var table = life.table
	verify(d.stage==Diary.VISIT,"fresh oven visit")
	Talk.answer(d,Talk.SHARE,a,room,life)
	Talk.answer(d,Talk.MIDDLE,b,room,life)
	var a_memory:Memory = a.memories
	var b_memory:Memory = b.memories
	for i in 8:
		sky.day += 1
		Talk.answer(d,Talk.SHARE,a,room,life)
		Talk.answer(d,Talk.MIDDLE,b,room,life)
		Talk.answer(d,Talk.Old.LIFE,c,room,life)
	verify(a_memory.contacts.rue.days==1 and b_memory.contacts.rue.days==1 and c.memories.contacts.is_empty(),
			"repeating a line across dates cannot turn one meal into many")
	table.advance(23.*H)
	for step in 48:
		if d.stage==Diary.VISIT and d.choice!="late":
			break
		table.advance(d.due)
	_set_clock(table.now)
	var remembered:Dictionary = JSON.parse_string(JSON.stringify(b_memory.snapshot()))
	var friend := Memory.new()
	friend.restore(remembered)
	verify(d.wages==2 and "corner" in Talk.line(d,a_memory.contacts.rue,false,table.now)
			and "Soft middle" in Talk.line(d,friend.contacts.rue,false,table.now),"one new loaf, two remembered preferences")
	verify(Memory.valid(remembered) and b_memory.contacts.rue.slice==Memory.SOFT,"validated second friend")
	remembered.contacts.rue.slice = "forged"
	verify(not Memory.valid(remembered),"reject unknown personal choice")
	var old := a_memory.snapshot()
	for key in Memory.MOMENTS:
		old.contacts.rue.erase(key)
	verify(Memory.valid(old),"earlier Phase 5 contact")
	friend.restore(old)
	verify(friend.contacts.rue.days==1 and not friend.contacts.rue.outing,"restore pre-choice contact without fabricating a visit")

func _missed() -> void:
	var d := _begin(TESS,9.83)
	var mem:Memory = story.memories
	mem.contacts.clear()
	Talk.answer(d,Talk.PROMISE,story,room,life)
	var trip := d.round_id
	var r := mem.get_contact(TESS)
	life.table.advance(D+9.*H)
	verify(r.promise==trip and not r.has("missed") and d.stage==Diary.LODGING,
			"a night on the Old Road cannot expire an appointment")
	life.table.advance(D+13.*H)
	var Book := preload("res://room_3d/life_book.gd")
	verify(r.has("missed") and not r.promise and not r.kept and r.days==1 and
			"missed" in Book.margin(3,mem),"only leaving the meeting can mark the missed appointment")
	var copy:Dictionary = JSON.parse_string(JSON.stringify(mem.snapshot()))
	verify(Memory.valid(copy),"missed appointment persists")
	copy.contacts.tess.promise = trip
	verify(not Memory.valid(copy),"a missed meeting cannot also be an active appointment")
	for i in 48:
		if d.stage==Diary.WORK:
			break
		life.table.advance(d.due)
	_set_clock(life.table.now)
	verify(d.stage==Diary.WORK and "missed" in Talk.page(d,story,room,life).line,"Tess remembers without a penalty")
	for i in 8:
		Talk.answer(d,Talk.PROMISE,story,room,life)
	verify(d.round_id>trip and r.promise==d.round_id and not r.has("missed") and r.days==1 and
			not Memory.part(mem.contacts,TESS,trip),"a new arrangement gives no contact day and ignores an old departure")
	for i in 48:
		if d.stage==Diary.VISIT:
			break
		life.table.advance(d.due)
	_set_clock(life.table.now)
	Talk.answer(d,Talk.KEEP,story,room,life)
	life.table.advance(d.due)
	verify(r.days==2 and r.kept and not r.has("missed") and not r.promise,"keep the next meeting in Tideglass once")

func _saved_place() -> void:
	# The four-peer test covers actual disconnection. Use a second story
	# here to check the dialogue and day accounting without a network.
	var d := _begin(Plan.SHEPHERD,8.)
	var guest := Story.new()
	Talk.answer(d,Talk.PROMISE,guest,room,life)
	var memory:Memory = guest.memories
	var trip := d.round_id
	var count:int = memory.get_contact(d.who).days
	var stored := memory.snapshot()
	life.table.advance(D+8.*H)
	_set_clock(life.table.now)
	memory.restore(JSON.parse_string(JSON.stringify(stored)))
	var r := memory.get_contact(d.who)
	verify(d.round_id>trip and r.promise==trip and not r.has("missed") and
			Talk.answer(d,Talk.PROMISE,guest,room,life).is_empty(),"a saved place needs no second invitation")
	verify(Talk.answer(d,Talk.KEEP,guest,room,life).is_empty() and r.days==count,
			"an older invitation still needs a real meeting at the right place")
	life.table.advance(D+13.*H)
	_set_clock(life.table.now)
	var wages := d.wages
	verify("saved you a place" in Talk.page(d,guest,room,life).line and
			not "saved you a place" in Talk.page(d,Story.new(),room,life).line,"the invitation is personal")
	verify(not Talk.answer(d,Talk.KEEP,guest,room,life).is_empty() and
			Talk.answer(d,Talk.KEEP,guest,room,life).is_empty() and r.kept and r.days==count+1 and
			r.outing==d.round_id and not r.promise and d.wages==wages,"one late meal without a second wage")

func _bell() -> void:
	var d := _begin(Plan.BELL,7.6)
	var player := Story.new()
	var page := Talk.page(d,player,room,life)
	verify(page.options.any(func(o): return "back at the stall" in o[1]),"make a return appointment")
	Talk.answer(d,Talk.PROMISE,player,room,life)
	life.table.advance(12.35*H)
	verify(d.stage==Diary.RING and Talk.answer(d,Talk.KEEP,player,room,life).is_empty(),
			"do not require a dangerous meeting")
	life.table.advance(18.*H)
	verify(d.stage==Diary.FINISH and Talk.answer(d,Talk.KEEP,player,room,life)!="" and
			player.memories.contacts.fenn.kept,"meet safely once the keeper is back")
	d.choice = "aid"
	var line := Talk.line(d,player.memories.contacts.fenn,false,life.table.now)
	verify("someone" in line,"a shared lunch cannot claim another player's rescue")

func _dates() -> void:
	var d := _begin(Plan.POST,7.72)
	var m := Memory.new()
	var greetings := {}
	for date in range(1,Friends.CLOSE+1):
		var r := m.mark(Plan.POST,date)
		if date==2:
			r.shared = true
			r.kept = true
		if date==3:
			r.confidence = true
		greetings[Memory.closeness(r)] = Talk.line(d,r,false,life.table.now)
	verify(greetings.size()==5 and greetings.values().all(func(line): return greetings.values().count(line)==1),
			"five different working greetings from meeting to close friend")
	verify(Memory.valid(m.snapshot()),"all close contact fields readable")
