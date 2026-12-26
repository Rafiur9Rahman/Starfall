extends "res://room_3d/guild_check.gd"
const R := preload("res://room_3d/regional_orders.gd")
const Desk := preload("res://room_3d/guild_offers.gd")
const G := Story.Order.Records
const DIRECTORY := JOY_BUTTON_Y

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(FOCUS_TICKS)
	room._travel(true,false)
	_gather_pins()
	await _branches()
	await _shortage()
	await _reports()
	_books()
	await finish_audio_check()
	print("BRANCH failures: ",errors)
	get_tree().quit(int(errors>0))

func _gather_pins() -> void:
	# Follow the actual end of the route after the map has snapped to its
	# walkable grid. The district centre alone is too far from the produce.
	var origin:Vector3 = room.actor.position
	var story = room.story
	var routes = room.atlas.routes
	for id in R.NOTES:
		var job:Dictionary = R.NOTES[id]
		if job.item not in R.Goods.GATHERABLE:
			continue
		room.actor.position = origin
		var r := Desk.result(room,job.city,id)
		if not Desk.pin(room,r):
			verify(false,"route missing for "+id)
			continue
		var point:Vector2 = routes.goal
		room.actor.position = Town.Layout.base(point)
		verify(room._free(room.actor.position) and room.forage.nearest(room)==job.item and
				room.town.nearest()=="" and not room.passage.in_reach(room),"follow "+id+" to a usable "+job.item+" at "+str(point))
		story.bag[job.item] = job.qty
		var next := Desk.result(room,job.other,id)
		verify(next.pin==R.pin(job.city) and not next.at.is_finite(),"complete supply points to "+job.city)
		story.bag.erase(job.item)
	routes.clear()
	room.actor.position = origin
	room.actor.reset_physics_interpolation()

func _walk_to_branch(city:String) -> void:
	var p := R.stand(city)+R.STEP
	room.actor.position = Town.Layout.base(p)
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = 0.
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = PI
	room.orbit._frame(1.)
	await frames(FOCUS_TICKS)
	for i in 90:
		if room.town.stream.settled():
			break
		await frames(1)
	verify(room._free(room.actor.position) and room.town.nearest()==R.code(city),"stand at "+city+" and reach the desk")
	verify(room.atlas.places[R.pin(city)]==p,"map pin for "+city)
	await _pad(PAD_A)
	verify(room.hud.papers.desk.active and room.hud.papers.desk.city==city,"A opens "+city+" desk")

func _pick(id:String) -> bool:
	var desk = room.hud.papers.desk
	for i in desk.rows.size():
		if desk.offer().key==id:
			return true
		await _pad(JOY_BUTTON_DPAD_DOWN)
	verify(false,"could not find "+id)
	return false

func _branches() -> void:
	var s = room.story
	var desk = room.hud.papers.desk
	var purse:int = s.coins
	await _walk_to_branch("Mossbell")
	if not desk.active:
		return
	await _picture("join")
	await _pad(PAD_A)
	await _pad(PAD_B)
	verify(not s.order.member and s.coins==purse and desk.active,"confirm or cancel before buying a card")
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.order.member and s.coins==purse-s.order.FEE and not desk.active,"local registration applies once")
	await _picture("office")
	for city in R.BANNERS:
		await _walk_to_branch(city)
		if not desk.active:
			return
		var local := false
		for row in desk.rows:
			if row.key in R.NOTES and R.NOTES[row.key].city==city:
				local = true
			if row.pin and not row.at.is_finite():
				verify(room.atlas.places.has(row.pin),"known location for "+row.key+" "+row.pin)
		verify(local,"local work in "+city)
		if city=="Cinderstep":
			await _picture("orders")
		await _pad(PAD_B)
		verify(not room.hud.panel.visible,"B closes "+city)
	await _at(Posts.STEP)
	await _pad(PAD_A)
	await _pad(DIRECTORY)
	verify(desk.active and desk.city==R.SUN,"Suncrest desk through featured letter")
	await _pad(PAD_B)
	verify(room.hud.papers.letter.active and not desk.active,"B returns to original letter")
	await _pad(PAD_B)
	room.guild.place(room,s,true)
	await guild_spot(room.guild.BOARD+Vector3.BACK*1.56)
	await _pad(PAD_A)
	await _picture("capital")
	await _pad(DIRECTORY)
	verify(desk.active and desk.city==R.CAPITAL,"Y at original board")
	if not await _pick("ward"):
		return
	await _picture("ward")
	await _pad(PAD_A)
	verify(s.order.book.work=="ward" and not desk.active,"write the request on a personal card")
	await _pad(DIRECTORY)
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _picture("active_card")
	await _pad(PAD_B)
	s.bag.lavender = 2
	await _pad(PAD_A)
	await _pad(DIRECTORY)
	var quote:String = desk.offer().action
	verify(desk.offer().key=="ward" and desk.offer().confirm and quote.contains("/give/"),"hand-in quote relates to this order")
	var before:int = s.coins
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.coins==before+R.NOTES.ward.pay and not s.bag.has("lavender") and s.order.book.work=="","one reward, two sprigs")
	room.dispatch.office(room,s,"requests",quote)
	verify(s.coins==before+R.NOTES.ward.pay and s.order.book.totals.get("orders")==1,"stale button does not pay twice")
	s.satiety = 500
	await _pad(PAD_A)
	await _pad(DIRECTORY)
	if await _pick("supper"):
		await _pad(PAD_A)
		verify(s.satiety>500 and s.order.book.eaten.has(R.CAPITAL),"supplies unlock supper")
	room.guild.place(room,s,false)

func _shortage() -> void:
	var s = room.story
	var book = s.order.book
	var d = room.living.table.people.bryn
	d.stock = 0
	s.bag.iron_pan = 1
	await _walk_to_branch("Cinderstep")
	if not await _pick("skillet"):
		return
	await _pad(PAD_A)
	verify(book.work=="skillet","accept at the source before travelling")
	await _walk_to_branch("Mossbell")
	var before:int = s.coins
	d.stock = 1
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.coins==before and s.bag.get("iron_pan")==1 and book.work=="skillet","a carrier arriving during confirmation keeps your goods safe")
	d.stock = 0
	await _pad(PAD_A)
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(d.stock==1 and not s.bag.has("iron_pan") and s.coins==before+R.NOTES.skillet.pay,"actual shelf restocked once")
	var other := Market.new()
	other.copy_town(s)
	verify(other.order.book.filled==book.filled and not other.order.book.totals,"no other courier receives personal credit")
	var saved := Story.new()
	saved.restore(temp_path)
	verify(not saved.recovered and saved.order.book.filled==book.filled and saved.order.book.totals==book.totals,"saved both invoices")

func _reports() -> void:
	var s = room.story
	var b = s.order.book
	var day:int = room.world_time.day
	var key := "rue"
	verify(b.act(room,s,R.CAPITAL,b.slip("take",key,day))!="","take a real enquiry")
	b.next()
	var before:int = s.coins
	verify(not b.act(room,s,R.SUN,b.slip("give",key,day)) and s.coins==before,"no remote knowledge")
	verify(not room.living.answer(key,b.slip("ask",key,day),room,s) and not b.witness,"no distant contact")
	await _at(R.Paths.INK+Vector2(0.,1.3))
	await _pad(PAD_A)
	verify(room.town.chatting==key and room.hud.choices[0].get_meta("action")==b.slip("ask",key,day),"ask Rue when you actually meet")
	await _picture("enquiry")
	await _pad(PAD_A)
	verify(b.witness,"Rue responds in person")
	await _at(Posts.STEP)
	await _pad(PAD_A)
	await _pad(DIRECTORY)
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.coins==before+R.SEARCH_PAY and not b.work and b.totals.get("search")==1,"report at the other office")

func _books() -> void:
	var s := Story.new()
	var old := s.snapshot()
	old.version = 26
	old.guild.erase("book")
	Story.upgrade(old)
	verify(s._valid(old) and old.guild.book==G.new().snapshot(),"0.18 Guild card upgrades")
	for broken in [{work="nobody"},{witness=true},{serial=-4},{totals={orders=-2}},{filled={abc=1}},{recent=[[3,"rue",R.SUN,6]]}]:
		var test := old.duplicate(true)
		test.guild.book.merge(broken,true)
		verify(not s._valid(test),"invalid record rejected")
