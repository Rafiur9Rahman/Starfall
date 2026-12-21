extends "res://room_3d/town_check.gd"
## A time-compressed solo budget, split across two clean Godot processes.
## Use live rules and the real town survey. The test advances the clock
## between stops. It does not drive the player for 168 wall-clock minutes.
const DayClock := Story.WorldTime
const Meals := Story.Meals
const Goods := Story.Goods
const Routes := preload("res://room_3d/town_routes.gd")
const SLOT := "user://starfall_seven_days.json"
const DAYS := 7
const RESTART := 3
const FIRST := int(DayClock.FIRST_HOUR)
const GATHER := [8,10,13,15]
const HARVEST := ["apple","lavender","shell","pear","orange"]
const RESALE := 6+15+12+7+8
const SUPPER := 20
const LUNCH := 10
const SMALL_ROOM := 70
const UPGRADE := 200
const PURCHASE := 800
const CIRCUIT_SECONDS := 90
const SECOND := 1.0
const HOUR := int(DayClock.HOUR_SECONDS/DayClock.SPEED)
const SLEEP := 23
var player: Story
var clock := DayClock.new()
var low := Meals.CAP
var spots := {}
var last_gather := -INF

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	var resume := "--resume" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(10)
	room._travel(true,false)
	await frames(10)
	_survey()
	if resume:
		_restore(RESTART)
	else:
		player = Story.new()
		verify(clock.hour()==FIRST and player.coins==500,"morning start with 5 Gold")
		verify(player.evening.choose(player,Story.Evening.ADVENTURER)!="" and room.lodge.use(room,player,"key")!="","take first key and supplies")
		verify(player.bag=={"biscuit":1,"journal":1},"two starter stacks")
	for day in range(RESTART if resume else 0,DAYS if resume else RESTART):
		_day(day)
		if day==DAYS-1:
			room.actor.position = room.town.stable.tie(1)+Vector3.FORWARD*1.74
			room.actor.reset_physics_interpolation()
			var purchase := Story.Whistle.request(room,player,Story.Whistle.BOND,"Honey")
			verify("is yours" in purchase and player.horse=="Honey","buy Honey with the week's earnings")
		player.saved_time = clock.snapshot()
		verify(player.save(SLOT)==OK,"day %d writes once to the practice slot"%(day+1))
		_restore(day+1)
	verify(low>Meals.LOW and player.hungry_seconds==0,"always enough to run, lowest Fullness %.1f%%"%(float(low)/Meals.POINT))
	print("BUDGET after %d days  %s  Item Box %d  Horse %s"%[clock.day-1,Story.Money.wallet(player.coins),player.box_slots,player.horse])
	await finish_audio_check()
	print("WEEK failures: ",errors)
	get_tree().quit(int(errors>0))

func _survey() -> void:
	var routes: Routes = room.atlas.routes
	routes.build(room.town)
	var market := Routes.flat(Town.MARA)
	var here := market
	var distance := 0.
	var clear := true
	for spot in room.forage.spots:
		if not spots.has(spot.item):
			spots[spot.item] = spot.stand
	for id in HARVEST+["market"]:
		var end := market
		if id!="market":
			room.actor.position = spots[id]
			clear = clear and room.forage.nearest(room)==id
			end = Routes.flat(room.actor.position)
		var path := routes.route(here,end)
		clear = clear and path.size()>=2
		for i in range(1,path.size()):
			distance += path[i-1].distance_to(path[i])
		here = end
	var seconds := distance/preload("res://room_3d/oracle_model.gd").RUN
	verify(clear and seconds+HARVEST.size()*3.<CIRCUIT_SECONDS,"five working pickup approaches, %.0f m in %.1f seconds plus interactions"%[distance,seconds])

func _advance(duration: int, sprint := false, sleeping := false) -> void:
	for t in duration:
		clock.advance(SECOND)
		Meals.tick(player,SECOND,sprint)
		Meals.rest_tick(player,SECOND,duration-t if sleeping else 0.,room.Lodging.SLEEP_SECONDS)
		low = mini(low,player.satiety)

func _day(day: int) -> void:
	var took := true
	var serving := true
	var sprint_left := 0
	for i in 24:
		var hour := (FIRST+i)%24
		var used := 0
		if hour==20:
			serving = serving and Meals.serve(player,Meals.LODGE,"pie",clock)!=""
		elif hour==SLEEP:
			used = int(room.Lodging.SLEEP_SECONDS)
			_advance(used,false,true)
			verify(player.rest==Meals.REST_CAP and clock.day==day+1,"short sleep restores rest without skipping the night")
		elif hour==7:
			serving = serving and Meals.serve(player,Meals.LODGE,"bread",clock)!=""
			serving = serving and Meals.serve(player,Meals.LODGE,"bread",clock)==""
			if day>0:
				verify(room.lodge.answer(player,"desk","return")!="" and
					room.lodge.answer(player,"desk","book_"+str(1 if day%2 else 3))!="","check out and choose a 7 Silver room")
		elif hour==12:
			serving = serving and Meals.serve(player,Meals.LODGE,"barley",clock)!=""
		if hour in GATHER:
			# Each timed route earns exactly one of each pickup and one sale
			# per item. Only distance, cooldown and the budget are simulated.
			var now := clock.elapsed_seconds()/DayClock.SPEED
			took = took and now-last_gather>=room.forage.COOLDOWN_SECONDS
			last_gather = now
			for id in HARVEST:
				took = took and player.inventory_action("gather",id)!=""
				took = took and player.inventory_action("sell",id,"mara")!=""
			sprint_left = CIRCUIT_SECONDS
		var sprint := mini(HOUR-used,sprint_left)
		_advance(sprint,true)
		sprint_left -= sprint
		_advance(HOUR-used-sprint)
	if day==1:
		verify(player.inventory_action("expand","12")!="" and player.box_slots==20,"pay for the first Item Box upgrade")
	verify(took and serving and clock.day==day+2 and clock.hour()==FIRST,"a full day with food, rest, gathering and four sales trips")

func _restore(days: int) -> void:
	player = Story.new()
	var status := player.restore(SLOT)
	clock = DayClock.new()
	verify(status=="" and not player.save_locked and clock.restore(player.saved_time) and clock.day==days+1 and clock.hour()==FIRST,
		"reload the day and hour after %d days"%days)
	var expected := 500+days*(GATHER.size()*RESALE-SUPPER-LUNCH)-(days-1)*SMALL_ROOM
	if days>=2:
		expected -= UPGRADE
	if days==DAYS:
		expected -= PURCHASE
	verify(player.coins==expected and player.horse==("Honey" if days==DAYS else "") and player.box_slots==(20 if days>=2 else 12),
		"wallet reconciles after %d days, expected %d Copper, found %d"%[days,expected,player.coins])
	verify(player.bag=={"biscuit":1,"journal":1} and player.room_key==Story.KeyState.CARRIED and
			player.last_breakfast==clock.day-1 and player.rest>0 and Meals.can_order(player,Meals.LODGE,"bread",clock),
			"key, supplies, breakfast ticket and rest survived")
