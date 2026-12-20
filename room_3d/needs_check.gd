extends "res://room_3d/town_check.gd"
const Meals := Story.Meals
const Clock := Story.WorldTime
const Market := preload("res://room_3d/party_market.gd")
var capture := false

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(12)
	_breakfast()
	_body()
	await _lodge()
	await _starve()
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("NEEDS failures: ",errors)
	get_tree().quit(int(errors>0))

func _breakfast() -> void:
	var clock: Clock = room.world_time
	var a := Market.new()
	var b := Market.new()
	clock.day = 4
	clock.seconds = 7*Clock.HOUR_SECONDS
	a.coins = 0
	b.coins = 0
	a.satiety = 0
	b.satiety = 0
	verify(not Meals.guest_morning(a,clock) and room.lodge.answer(a,"breakfast","eat")=="","no included roll before collecting key")
	a.room_key = Story.KeyState.CARRIED
	b.room_key = Story.KeyState.CARRIED
	for row in [[6,59,false],[7,0,true],[10,59,true],[11,0,false],[17,44,false]]:
		clock.seconds = row[0]*Clock.HOUR_SECONDS+row[1]*60
		var offered: bool = Meals.page(a,Meals.LODGE,clock).options.any(func(choice):return choice[0]=="bread")
		var direct: bool = room.lodge.page(a,"breakfast").options.any(func(choice):return choice[0]=="eat")
		verify(offered==row[2] and direct==row[2] and Meals.can_order(a,"inn","bread",clock)==row[2],"both menus agree at %02d:%02d"%[row[0],row[1]])
	clock.seconds = 8*Clock.HOUR_SECONDS
	verify(room.lodge.answer(a,"breakfast","eat")!="" and a.last_breakfast==4 and a.coins==0,"morning roll is included")
	verify(not Meals.can_order(a,"inn","bread",clock) and room.lodge.answer(a,"breakfast","eat")=="","no second roll through a different menu")
	verify(Meals.serve(b,"inn","bread",clock)!="" and b.last_breakfast==4 and b.coins==0,"separate roll on the same morning")
	var restart := Market.new()
	restart.apply_personal(a.snapshot())
	verify(not Meals.guest_morning(restart,clock) and restart.last_breakfast==4,"reconnecting cannot reset breakfast")
	clock.day += 1
	clock.seconds = 11*Clock.HOUR_SECONDS-1
	verify(Meals.can_order(a,"inn","bread",clock) and Meals.can_order(b,"inn","bread",clock),"last second of next morning")
	clock.advance(1)
	verify(Meals.serve(a,"inn","bread",clock)=="" and Meals.serve(a,"inn","bread",clock,5)!="" and Meals.serve(a,"inn","bread",clock,5)=="","host honours accepted ticket just after 11 once")
	room.lodge.answer(b,"desk","return")
	verify(Meals.serve(b,"inn","bread",clock,5)=="" and b.last_breakfast==4,"checkout cancels an unserved ticket")
	verify(not Meals.can_order(b,"loaf","bread",clock) and Meals.serve(b,"inn","bread",clock,4)=="","reject wrong kitchen and stale days")
	for settings in room.dining.staff.inn.set_piece.settings.values():
		verify(settings.values().all(func(dish): return not dish.visible),"empty seat has no food")

func _body() -> void:
	var s := Story.new()
	var old := s.snapshot()
	old.version = 18
	for key in ["last_breakfast","hungry_seconds","rest"]:
		old.erase(key)
	old.coins = 0
	old.satiety = 0
	Story.upgrade(old)
	verify(s._valid(old) and old.coins==0 and old.satiety==0 and old.hungry_seconds==0 and old.rest==Meals.REST_CAP,"older life gains full grace and rest, no gifts")
	for field in ["last_breakfast","hungry_seconds","rest"]:
		var invalid := s.snapshot()
		invalid[field] = 0.5
		verify(not s._valid(invalid),"reject broken "+field)
	s.satiety = Meals.LOW+1
	verify(Meals.can_run(s,false) and Meals.tick(s,1,true) and not Meals.can_run(s,false) and Meals.can_run(s,true),"hungry on foot, mount unaffected")
	s.bag.apple = 1
	verify(s.inventory_action("eat","apple")!="" and Meals.can_run(s,false),"food restores sprint")
	Meals.rest_tick(s,16*60,0,room.Lodging.SLEEP_SECONDS)
	verify(s.rest==Meals.TIRED and Meals.can_run(s,false),"16-hour warning is advisory")
	Meals.rest_tick(s,12*60,0,room.Lodging.SLEEP_SECONDS)
	verify(s.rest==0 and Meals.can_run(s,false),"tiredness does not paralyse")
	s.satiety = 0
	Meals.tick(s,7,false)
	verify(s.save(temp_path)==OK,"save starvation")
	var fresh := Story.new()
	fresh.restore(temp_path)
	verify(fresh.rest==0 and fresh.hungry_seconds==7 and fresh.satiety==0,"no offline change or grace reset")
	fresh.bag.loaf = 1
	verify(fresh.inventory_action("eat","loaf")!="" and fresh.hungry_seconds==0 and Meals.can_run(fresh,false),"food stops the countdown")
	var slowest := 0.0
	for house in room.Shops.DOORS.values():
		var nearest := INF
		for source in room.forage.spots:
			if source.item in Meals.RESTORE:
				nearest = minf(nearest,house.distance_to(source.stand))
		slowest = maxf(slowest,nearest)
	# A conservative distance allowance for turns and entering a street.
	verify(slowest*3.0 < Meals.GRACE*room.Model.WALK,"every public door has fruit within a triple straight-line walking budget")

func _lodge() -> void:
	var s = room.story
	s.room_key = Story.KeyState.CARRIED
	s.rest = 0
	var clock: Clock = room.world_time
	var t := clock.elapsed_seconds()
	room.lodge.use(room,s,"bed")
	await frames(215)
	verify(s.rest>0 and s.rest<Meals.REST_CAP and room.rest_left>0,"bed restores gradually")
	room.lodge.use(room,s,"wake")
	var partial: int = s.rest
	await frames(8)
	verify(s.rest<=partial and room.rest_left==0,"getting up stops recovery")
	room.lodge.use(room,s,"bed")
	await frames(612)
	verify(s.rest>=Meals.REST_CAP-1 and room.rest_left==0 and clock.elapsed_seconds()-t<Clock.HOUR_SECONDS*.3,"rest without a world time skip")
	room.lodge.place(room,s,room.Lodging.SERVING_POINT)
	room.actor.position = room.Lodging.SERVING_POINT
	clock.seconds = 17*Clock.HOUR_SECONDS+44*60
	room.refresh_weather()
	await frames(24)
	verify("breakfast" not in room.lodge.prompt(room,s).to_lower(),"dining table at 17:44")
	if capture:
		await shot("afternoon")

func _starve() -> void:
	room._travel(true,false)
	var s = room.story
	s.coins = 0
	room._refresh()
	s.bag = {"shell":4}
	s.rest = 300
	s.satiety = 0
	s.hungry_seconds = Meals.GRACE-10
	await frames(30)
	verify(room.hud.food.remaining in [9,10] and room.outside,"final warning appears before hunger can kill")
	if capture:
		await shot("countdown")
	room.bag.open()
	s.hungry_seconds = Meals.GRACE-1
	await frames(75)
	verify(room.shop_id=="hospital" and not room.outside and not room.bag.is_open() and room.shops.roots.hospital.visible,"respawn in Lantern Hospital from an open bag")
	verify(room._free(room.actor.position) and s.bag=={"shell":4} and s.coins==0 and s.hungry_seconds==0 and s.satiety>Meals.LOW,"clear floor, same belongings, no payment")
	var read := Story.new()
	verify(read.restore(temp_path)=="" and read.shop_id=="hospital" and read.coins==0 and read.bag==s.bag,"hospital recovery persisted")
	if capture:
		await shot("recovered")
