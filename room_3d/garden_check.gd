extends "res://room_3d/town_check.gd"
const Ties := preload("res://room_3d/town_ties.gd")
const Market := preload("res://room_3d/party_market.gd")
const Papers := preload("res://room_3d/town_postings.gd")
const WALK_LIMIT := 5200
const TIME_SKIP := 3
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(20)
	room._travel(true,false)
	_records()
	for place in Ties.SITES:
		await exercise_story(place)
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("GARDEN failures: ",errors)
	get_tree().quit(int(errors>0))

func _records() -> void:
	var a := Market.new()
	var b := Market.new()
	verify(not a.act("kit","introduce") and not a.act("pella","hands"),"no invented connection")
	a.act("pella","post_only")
	b.copy_town(a)
	verify(b.ties.garden==Ties.Step.POSTED and not a.ties.offered,"can stop after posting")
	verify(Papers.market(b)[-1].place=="Artisan Row" and not b.ties.offered,"find Kit by the public notice")
	a.act("pella","offer")
	b.copy_town(a)
	verify(a.ties.offered and not b.ties.offered,"volunteer privately")
	b.act("kit","introduce")
	verify(b.ties.garden==Ties.Step.MEASURE and not b.act("kit","awhile"),"can't name it before both arrive")
	a.copy_town(b)
	a.ties.together = true
	a.act("pella","hands")
	b.copy_town(a)
	verify(b.ties.sign==Ties.TITLES[0] and b.ties.first_word.is_empty(),"share the sign without learning whose choice it was")
	verify(not b.act("kit","hands") and b.coins==b.START_COIN,"no double payment to another player")
	b.apply_personal(a.snapshot())
	verify(b.snapshot()==a.snapshot(),"apply full guest data")
	var old := a.snapshot()
	old.erase("ties")
	old.version = 11
	Story.upgrade(old)
	verify(a._valid(old) and old.ties.garden==Ties.Step.NEW,"old saves preserve the first meeting")
	var bad := a.snapshot()
	bad.ties.sign = "wrong"
	verify(not a._valid(bad),"reject forged name")
	var other := Market.new()
	other.act("kit","exhibition")
	verify(other.ties.site==Ties.STUDIO and other.ties.garden==Ties.Step.MEASURE,"the exhibition is another introduction")

func _next_to(who: String) -> bool:
	var walker = room.town.locals[who]
	for i in 12:
		var at: Vector3 = walker.npc.position+Vector3.BACK.rotated(Vector3.UP,TAU*i/12)*1.34
		room.actor.position = at
		if room._free(at) and not room.nearest_chair() and room.town.nearest().is_empty() and not room.forage.nearest(room) and room.town.neighbour_at(at)==who:
			room.actor.reset_physics_interpolation()
			return true
	return false

func speak(who: String, action: String) -> void:
	for i in 100:
		if _next_to(who):
			break
		await frames(1)
	room.interact()
	await frames(6)
	verify(room.town.chatting==who and room.hud.hearth.bubble.visible,"conversation with "+who)
	var choice := -1
	for i in room.hud.choices.size():
		if room.hud.choices[i].get_meta("action")==action:
			choice = i
	verify(choice>=0,"offer "+action)
	if choice>=0:
		if capture:
			await shot("chat_"+action)
		await press(KEY_1+choice)
	else:
		room._respond("")
	await frames(5)

func exercise_story(place: String) -> void:
	var town: Town = room.town
	var garden = town.garden
	room.story.ties = Ties.new()
	var book = room.story.ties
	var before: int = room.story.coins
	room.world_time.seconds = 17*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	await speak("pella","by_river" if place==Ties.QUAY else "by_studio")
	await speak("kit","introduce")
	verify(book.garden==Ties.Step.MEASURE and book.site==place,"job in "+place)
	room.actor.position = room.town.OUTSIDE
	room.actor.reset_physics_interpolation()
	if capture:
		for who in Ties.PAIR:
			town.locals[who].npc.position = garden.spot(place,who)
			town.locals[who].npc.reset_physics_interpolation()
	for tick in WALK_LIMIT:
		if garden.together(book):
			print("MET ",place," ",tick)
			break
		await frames(1)
	verify(garden.together(book),"meet on foot at "+place)
	if not garden.together(book):
		for who in Ties.PAIR:
			var trip = garden.journeys.get(who)
			if trip:
				print("TRACE ",who," ",trip.walker.npc.position," -> ",trip.points[trip.cursor]," / ",trip.target," bypass ",trip.bypass," ",trip.stalled)
		return
	for who in Ties.PAIR:
		var walker = town.locals[who]
		var destination: Vector3 = garden.spot(place,who)
		verify(walker.npc.position.distance_to(destination)<garden.CONTACT and not walker.npc.test_move(Transform3D(Basis.IDENTITY,destination),Vector3.ZERO,null,.0001,true),"unobstructed "+who+" appointment")
	var pin := Vector2(garden.pin(place))
	room.actor.position = Vector3(pin.x,0,pin.y)+Vector3.BACK*garden.front(place)
	room.actor.reset_physics_interpolation()
	await frames(32)
	verify(garden.beds[place][2].visible,"measuring tape")
	if capture:
		await view(174 if place==Ties.QUAY else -11,21,7.2,"working_"+place.left(3))
	await speak("pella","awhile")
	verify(room.story.coins==before+Ties.FEE and garden.beds[place][0].visible,"named and paid")
	room.world_time.seconds += room.WorldTime.HOUR_SECONDS*.38
	await frames(4)
	await speak("kit","picnic")
	verify(garden.beds[place][3].visible and not town.locals.kit.model._brush.visible,"bread and no paintbox")
	await speak("pella","violet")
	var restore := Story.new()
	restore.restore(temp_path)
	verify(restore.ties.snapshot()==book.snapshot() and book.imprint=="violet","pressed flower survives")
	if capture:
		room.actor.position = Vector3(pin.x+1.12,0,pin.y)+Vector3.BACK*garden.front(place)
		room.actor.reset_physics_interpolation()
		await frames(30)
		await view(157 if place==Ties.QUAY else 18,23,7,"lunch_"+place.left(3))
	room.actor.position = room.town.OUTSIDE
	room.world_time.seconds += TIME_SKIP*room.WorldTime.HOUR_SECONDS
	await frames(3)
	if capture:
		for trip in garden.journeys.values():
			trip.walker.npc.position = trip.home
	for tick in WALK_LIMIT:
		if garden.journeys.is_empty():
			break
		await frames(1)
	verify(garden.journeys.is_empty() and town.locals.kit.model._brush.visible,"return to work "+place)
	verify(book.picnic(36.52) and not book.picnic(35.5),"a standing lunch at noon")
