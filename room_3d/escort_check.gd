extends "res://room_3d/branch_check.gd"
const Guard := G.Escort
const Diary := Guard.Diary
const DT := .12
const STEP := DT*Clock.SPEED

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(FOCUS_TICKS)
	room._travel(true,false)
	room.world_time.weather_seed = 457
	room.story.order.member = true
	_contracts()
	await _sign()
	var paid := await _follow_road("rue")
	if paid:
		await _coach()
	_missed()
	_walk_home(false)
	_walk_home(true)
	for id in Guard.PAY:
		if id not in ["rue",Guard.COACH,Guard.KEEPER]:
			_spend_a_shift(id)
	await finish_audio_check()
	print("ESCORT failures: ",errors)
	get_tree().quit(int(errors>0))

func _contracts() -> void:
	var s = room.story
	var book:G = s.order.book
	for city in R.CITIES:
		var offers := Desk.escort_rows(room,city)
		verify(offers.size()>0,"at least one traveller for "+city)
		for opt in offers:
			verify(Guard.linked(opt.key,city) and opt.at.is_finite(),"inspect "+opt.key+" in "+city)
			verify(opt.at.distance_to(Vector2.ZERO)>1,"meet at a real start")
			var day:int = room.world_time.day
			var fresh := Desk.escort_info(room,opt.key)
			verify(book.act(room,s,city,fresh.action)!="","book an advertised journey")
			verify(book.act(room,s,city,book.slip("take",opt.key,day))=="","cannot sign another sheet")
			verify(book.act(room,s,city,book.slip("settle",opt.key,day))=="","no early fee")
			verify(book.act(room,s,city,book.slip("release",opt.key,day))!="","return unstarted job")
			book.next()
	var data := book.escort.snapshot()
	for patch in [{who="nobody"},{ready=true},{trip=1},{first=10},{paid={"a":1}},{paid={"rue":0}},{second=-1}]:
		var bad := data.duplicate(true)
		bad.merge(patch,true)
		verify(not Guard.valid(bad,true),"reject broken road warrant")
	verify(Guard.valid(data,false),"visitor can have empty ledger")

func _sign() -> void:
	room.guild.place(room,room.story,true)
	await guild_spot(room.guild.BOARD+Vector3.BACK*1.56)
	await _pad(PAD_A)
	await _pad(DIRECTORY)
	await _pad(SHOULDER)
	var desk = room.hud.papers.desk
	verify(desk.tab==1 and desk.offer().key=="rue","right shoulder opens the escort list")
	await _picture("walk")
	await _pad(PAD_A)
	verify(room.story.order.book.escort.who=="rue","signed for Rue")
	room.guild.place(room,room.story,false)
	await _pad(DIRECTORY)
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _picture("walking_card")
	await _pad(PAD_B)

func _coach() -> void:
	await _at(Posts.STEP)
	await _pad(PAD_A)
	await _pad(DIRECTORY)
	await _pad(SHOULDER)
	if not await _pick("paz"):
		return
	await _picture("guard")
	await _pad(PAD_A)
	verify(room.story.order.book.escort.who==Guard.COACH,"second office offers the same coach")
	await _follow_road(Guard.COACH)

func _follow_road(id:String) -> bool:
	var s = room.story
	var book:G = s.order.book
	var guard:Guard = book.escort
	var coach := id==Guard.COACH
	var cash:int = s.coins
	room.world_time.day += 2
	room.world_time.seconds = 7*Tin.HOUR
	room.living.start({})
	var d:Diary = room.living.table.people[id]
	for i in 12:
		if d.stage==Diary.OUT:
			break
		room.world_time.seconds = fmod(d.due,Tin.DAY)+.01
		room.living.tick(DT)
	verify(d.stage==Diary.OUT and guard.trip==0,"appointment does not create a new journey")
	if d.stage!=Diary.OUT:
		return false
	var offset := Vector3.RIGHT*(3.8 if coach else 2.4)
	room.actor.position = d.at(room.living.table.now)+offset
	room.actor.reset_physics_interpolation()
	room.actor.rotation.y = PI
	room.orbit.yaw = 0
	room.orbit._frame(1.)
	await frames(10)
	if coach:
		verify(guard.trip==0,"must be mounted for the coach")
		room.ride.mounted = true
	else:
		var started:Vector3 = room.actor.position
		Input.action_press(&"move_up")
		await frames(92)
		await _picture("rue_out")
		Input.action_release(&"move_up")
		verify(guard.first>2 and room.actor.position.distance_to(started)>2 and room.hud.goal.text.contains("Rue"),"walking input beside real courier earns credit and shows progress")
		verify(not guard.ready,"before the handover")
	var saved := false
	var guided := false
	var midway := false
	var passed := false
	for i in 5200:
		var before:float = room.living.table.now
		var next := minf(before+STEP,d.due)
		if d.clock:
			room.actor.position = d.at(next)+offset
		room.world_time.seconds += next-before+.00001
		room.living.tick(DT)
		if not guided and room.escort_pace>0.:
			guided = true
			verify(is_equal_approx(room.match_pace(room.escort_direction,1.),d.speed()),"pace matches heading")
			verify(room.match_pace(-room.escort_direction,1.)==1.,"can turn aside")
		if not saved and guard.first>13.:
			saved = true
			room._save()
			var copy := Story.new()
			copy.restore(temp_path)
			verify(not copy.recovered and copy.order.book.escort.snapshot()==guard.snapshot(),"reload mid road")
			var mark := guard.first
			room.world_time.seconds += STEP*5
			room.living.tick(DT*5.)
			verify(guard.first==mark,"no progress on a clock jump")
			room.living.tick(DT)
			for n in 20:
				room.world_time.seconds += STEP
				room.living.tick(DT)
			verify(guard.first==mark,"idle by the road cannot earn metres")
		if not midway and d.stage==Diary.OUT and d.clock.metres(room.living.table.now)>=d.clock.length*.5:
			midway = true
			verify(not guard.ready and s.coins==cash and (not coach or guard.second<3.),"first half alone never unlocks the reward")
		if guard.ready:
			passed = true
			break
		if d.returning or d.stage in [Diary.RETURN,Diary.TO_STOP,Diary.BED]:
			break
	room.ride.mounted = false
	verify(saved and guided and midway and passed,"travelled with "+id+" to check-in, phase "+d.stage+" "+str(guard.snapshot()))
	if not passed:
		return false
	verify(d.city==R.SUN and guard.ready and s.coins==cash,"real arrival leaves fee at the desk")
	await _at(Posts.STEP)
	await _pad(PAD_A)
	await _pad(DIRECTORY)
	await _pad(SHOULDER)
	var desk = room.hud.papers.desk
	var quote:String = desk.offer().action
	verify(quote.contains("/settle/"),"pay after arrival")
	await _picture("arrival_"+id)
	s.coins = R.Goods.MAX_COIN
	await _pad(PAD_A)
	verify(guard.ready and not guard.paid.has(id),"no loss for a full wallet")
	s.coins = cash
	await _pad(PAD_A)
	await _pad(DIRECTORY)
	await _pad(SHOULDER)
	await _pad(PAD_A)
	verify(not guard.who and s.coins==cash+Guard.PAY[id] and guard.paid[id]==d.round_id,"redeem signed "+id+" receipt exactly once")
	verify(not book.act(room,s,R.SUN,quote) and s.coins==cash+Guard.PAY[id],"old receipt refused")
	return true

func _missed() -> void:
	var s = room.story
	var guard:Guard = s.order.book.escort
	var cash:int = s.coins
	var day:int = room.world_time.day
	var b:G = s.order.book
	verify(b.act(room,s,R.CAPITAL,b.slip("escort","rue",day))!="","accept another journey")
	room.world_time.day += 2
	room.world_time.seconds = 8*Tin.HOUR
	room.living.tick(DT)
	var d:Diary = room.living.table.people.rue
	guard.trip = d.round_id
	guard.first = Guard.WALK
	room.world_time.seconds = 22*Tin.HOUR
	room.living.tick(DT)
	verify(not guard.trip and guard.who=="rue" and not guard.ready and guard.first==0 and s.coins==cash,"no appearance at handover, try the next shift")

# Advance the real timetable independently for every other escort.
# This fixture moves our observer beside the traveller, never the traveller.
# Skip long stops at night. All walking samples use normal frame intervals.
func _spend_a_shift(id:String) -> void:
	const PACE := .20
	const OFFSET := Vector3(2.65,0.,0.)
	const HOURS := 60.
	var s = room.story
	var life = room.living
	var time = room.world_time
	var b:G = s.order.book
	var job:Dictionary = R.Plan.JOBS[id]
	time.day = 1
	time.seconds = 5.*Tin.HOUR
	time.weather_seed = 457
	life.start({})
	var d:Diary = life.table.people[id]
	b.escort = Guard.new()
	var guard := b.escort
	var end:float = life.table.now+HOURS*Tin.HOUR
	var overnight := false
	var roads := {}
	var start:int = s.coins
	var ticket:String = Desk.escort_info(room,id).action
	verify(b.act(room,s,job.from,ticket)!="","a real departure ticket for "+id)
	while life.table.now<end and not guard.ready:
		var now:float = life.table.now
		var walking := d.stage in [Diary.DEPART,Diary.OUT,Diary.WALK_IN,Diary.CHECK_IN,Diary.CHECK_OUT]
		if d.stage==Diary.LODGING:
			overnight = true
		if d.stage==Diary.OUT:
			roads[d.route] = true
		var next:float = minf(d.due,now+PACE*Clock.SPEED) if walking else d.due
		room.actor.position = d.at(next)+OFFSET
		time.advance((next+.0001-now)/Clock.SPEED)
		life.tick(PACE)
		if d.returning:
			break
	print("ROUTE ",id," roads ",roads.size()," overnight ",overnight," day ",time.day," last ",d.stage," earned ",guard.first)
	if id=="tess":
		verify(overnight and roads.size()==2 and time.day>1,"the high pass includes both roads and a night at the inn")
	verify(guard.ready and d.stage==Diary.VISIT and d.city==job.to and d.last_visit>d.shift,"served at "+job.to+" with "+id)
	var fee := b.slip("settle",id,time.day)
	var response := b.act(room,s,job.to,fee)
	verify(response!="" and s.coins==start+Guard.PAY[id] and not guard.who,"exactly one fee for "+id)

func _walk_home(retreat:bool) -> void:
	const PACE := .19
	const START := 7.
	const HOLLOW := Guard.Plan.HOLLOW
	var s = room.story
	var time = room.world_time
	var life = room.living
	var wild = room.training.field.wildlife
	time.day = 1
	time.seconds = START*Tin.HOUR
	time.weather_seed = 457
	wild.restore([])
	life.start({})
	var d:Diary = life.table.people[Guard.KEEPER]
	var b:G = s.order.book
	b.escort = Guard.new()
	var guard := b.escort
	var town:String = d.job.from
	var before:int = s.coins
	var ticket:String = Desk.escort_info(room,d.who).action
	verify(b.act(room,s,town,ticket)!="","bell watch on the keeper's real shift")
	var warning := false
	var bell := false
	var checkpoint := false
	for i in 4500:
		var now:float = life.table.now
		if retreat and not warning and d.stage==Diary.BELLS and d.due-now<2.*PACE*Clock.SPEED:
			var herd = wild.groups[HOLLOW]
			herd.hit(herd.members[0],0,R.Paths.CHIME,1,now/Clock.SPEED)
			warning = true
		if d.stage==Diary.RING:
			bell = true
		if guard.turn and not checkpoint:
			checkpoint = true
			var copy := guard.snapshot()
			verify(Guard.valid(copy,true) and not guard.ready and guard.second==0.,"the turn survives a save but is not an arrival")
			guard.restore(copy)
		var next := minf(now+PACE*Clock.SPEED,d.due)
		room.actor.position = d.at(next)+Vector3.RIGHT*2.5
		time.advance((next+.0001-now)/Clock.SPEED)
		life.tick(PACE)
		if guard.ready or d.stage==Diary.FINISH:
			break
	verify(bell!=retreat and warning==retreat and checkpoint,"witness "+("a cautious retreat at the fork" if retreat else "a quiet visit to the bell"))
	verify(guard.ready and guard.complete() and d.stage==Diary.FINISH and d.last_visit>d.shift,"watch over both legs until Fenn gets home")
	var fee := b.slip("settle",d.who,time.day)
	verify(b.act(room,s,town,fee)!="" and s.coins==before+Guard.PAY[d.who],"the same fee for bringing Fenn home safe")
