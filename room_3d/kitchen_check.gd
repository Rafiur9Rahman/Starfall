extends "res://room_3d/dining_check.gd"
## Fixtures place a traveller in each square. From there the stick follows
## the map's actual approach, including the last leg within reach of A.
const Food := preload("res://room_3d/travel_kitchens.gd")
const Clock := Story.WorldTime
const K := Town.Layout.Region
const DAY := 12.
const NIGHT := 21.
const TARGET := 18*Meals.POINT
const LOW_FUNDS := Food.PRICE-1
const WALK_LIMIT := 1500
const REACH := .22
const WALK_STEP := .43
const LOOK := JOY_BUTTON_RIGHT_STICK
const TEST_APPROACH := 4.
const SNAPSHOT_PAUSE := 12
const Sheet := preload("res://room_3d/atlas_sheet.gd")
var pictures := false
const VIEW := JOY_BUTTON_BACK

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	pictures = "--pictures" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	room.save_path = temp_path
	add_child(room)
	await frames(10)
	verify(room.story.start_adventurer(),"new solo traveller with no permit or guild")
	room.lodge.check_out(room.story)
	room.set_view_distance(0,false)
	var s = room.story
	room.world_time.seconds = DAY*Clock.HOUR_SECONDS
	room.refresh_weather()
	await _stag()
	room._travel(true,false)
	await _prompt()
	for city:String in Food.RECIPES:
		await _approach_counter(city)
	_portions()
	await _closing()
	room.world_time.seconds = NIGHT*Clock.HOUR_SECONDS
	room.refresh_weather()
	await frames(20)
	verify(room.town.raining,"night service in actual rain")
	for city:String in Food.RECIPES:
		await _late(city)
	await _pick_routes()
	await _empty_wallet()
	room._travel(false,false)
	await _stag()
	verify(s.permit==Story.FIRST and not s.order.member and not s.evening.pinned and s.room_key==Story.KeyState.RETURNED,"food leaves guild, quest, stay and permit alone")
	await finish_audio_check()
	print("KITCHEN failures: ",errors)
	get_tree().quit(int(errors>0))

func _picture(label:String) -> void:
	if not pictures:
		return
	await frames(SNAPSHOT_PAUSE)
	RenderingServer.force_draw(false)
	var img := get_viewport().get_texture().get_image()
	verify(img.save_png("user://"+label+".png")==OK,"saved "+label+" "+str(img.get_size()))

func _fits(note:String) -> bool:
	var size := Sheet.type_size(note,Sheet.PIN_TEXT,Sheet.PIN_FONT)
	return Sheet.SERIF.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=Sheet.PIN_TEXT

func _stag() -> void:
	var s = room.story
	room.lodge.place(room,s,room.Lodging.SERVING_POINT)
	room.actor.position = room.Lodging.SERVING_POINT
	room.actor.reset_physics_interpolation()
	s.coins = Story.START_COIN
	s.satiety = TARGET
	s.bag = {biscuit=1}
	room._refresh()
	await frames(9)
	await press(KEY_M)
	await press(KEY_F)
	verify(room.atlas.visible and room.atlas.selected>=0 and room.atlas.titles[room.atlas.selected]=="Sleeping Stag" and "48%" in room.atlas.food_note,"map finds the Stag without a room")
	await press(KEY_ESCAPE)
	await press(KEY_E)
	verify(room.hud.panel.visible and room.lodge.focus=="breakfast","standing table offers a packed lunch")
	if room.hud.panel.visible:
		await pad(JOY_BUTTON_DPAD_DOWN)
		await pad(JOY_BUTTON_A)
	verify(s.bag.get("loaf",0)==1 and s.coins==Story.START_COIN-Story.Goods.ITEMS.loaf.buy,"Stag sells one standard loaf at "+str(room.world_time.hour()))
	if room.hud.panel.visible:
		await pad(JOY_BUTTON_B)
	room.actor.position = Vector3(-1.36,0,.90)
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0.
	room.orbit.desired_distance = 7.
	room.orbit._frame(1.)
	await frames(18)
	await pad(JOY_BUTTON_A)
	await frames(88)
	var inn:Waiter = room.dining.staff.inn
	if not room.occupied:
		verify(false,"take a seat at the inn")
		return
	await ask(inn)
	await pad(JOY_BUTTON_X)
	verify(room.hud.panel.visible and "soup" in room.hud.choices[0].text,"soup on offer with no stay")
	if room.hud.panel.visible:
		await pad(JOY_BUTTON_A)
		await wait_for_food(inn,"barley")
		if pictures and room.world_time.hour()<Food.PACKED_FROM:
			await _picture("soup")
			await frames(52)
			await _picture("bites")
		await _finish(inn,"barley")
		if room.world_time.hour()<Food.PACKED_FROM:
			await _picture("finished")
	await pad(JOY_BUTTON_A)
	await frames(68)
	verify(not room.occupied,"leave the dining room voluntarily")

func _place_outdoors(at:Vector2) -> void:
	room.actor.position = Town.Layout.base(at)
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0.
	room.orbit.desired_distance = 7.
	room.orbit._frame(1.)
	await frames(10)

func _prompt() -> void:
	await _place_outdoors(K.TIDE)
	var s = room.story
	var atlas = room.atlas
	verify(atlas.mark(K.DRIFT,"Star Pier"),"choose a manual destination first")
	var goal:Vector2 = atlas.routes.goal
	s.bag = {biscuit=1}
	s.satiety = Kitchen.EARLY+1
	s.appetite_clock = 0.
	room.hud.toast.hide()
	await frames(68)
	verify(room.hud.toast.visible and "Honey biscuit +27%" in room.hud.toast.text and atlas.routes.goal==goal,"advance warning names a real snack over a pinned route")
	await _picture("snack")
	s.bag.clear()
	verify("Lighthouse Kitchen" in room.dining.suggestion(),"nearby food suggestion without a snack")
	await pad(VIEW)
	await pad(LOOK)
	verify(atlas.visible and "Harbour chowder" in atlas.food_note and atlas.routes.goal==goal,"preview Tideglass without replacing Star Pier")
	await _picture("active_map")
	await pad(LOOK)
	verify("Pick" in atlas.food_note and atlas.routes.goal==goal,"preview free fruit with a waypoint active")
	await pad(JOY_BUTTON_B)
	verify(not atlas.visible and atlas.routes.goal==goal,"B retains the original pin")
	await press(KEY_M)
	for tile:Rect2 in [atlas.FOOD,atlas.CLEAR]:
		var click := InputEventMouseButton.new()
		click.position = atlas.sheet.position+tile.get_center()*atlas.sheet.scale
		click.global_position = click.position
		click.button_index = MOUSE_BUTTON_LEFT
		for down in [true,false]:
			click.pressed = down
			get_viewport().push_input(click,true)
			await frames(2)
		if tile==atlas.FOOD:
			verify(atlas.routes.goal==goal and atlas.food_note!="","click previews over a manual pin")
	verify(atlas.routes.label==atlas.kitchen_title("Tideglass"),"click the preview to deliberately replace the pin")
	await press(KEY_ESCAPE)
	atlas.routes.clear()

func _walk(lane:PackedVector2Array) -> bool:
	var ticks := 0
	for i in lane.size():
		var end := lane[i]
		var radius := REACH if i==lane.size()-1 else WALK_STEP
		var from:Vector2 = room.atlas.location(room)
		while from.distance_to(end)>radius:
			steer(from.direction_to(end).rotated(room.orbit.yaw))
			await frames(1)
			from = room.atlas.location(room)
			ticks += 1
			if ticks>=WALK_LIMIT or absf(room.actor.position.y-Town.Layout.street_y(room.actor.position))>.025:
				print("BLOCKED ",from," → ",end," on ",lane[-1])
				steer(Vector2.ZERO)
				return false
	steer(Vector2.ZERO)
	await frames(8)
	return not lane.is_empty()

func _approach_counter(city:String) -> void:
	var s = room.story
	var atlas = room.atlas
	var who := Food.COUNTER+city
	var centre:Vector2 = K.Road.COURT if city==Food.SUN else K.PLACES[city]
	s.coins = Food.PRICE
	s.satiety = TARGET
	await _place_outdoors(centre)
	await pad(VIEW)
	await pad(LOOK)
	var recipe := Food.fare(city,false)
	verify(atlas.visible and recipe.title in atlas.food_note and atlas.cursor.distance_to(Food.pin(city))<.01,"map points to the "+city+" kitchen")
	verify(_fits(atlas.food_note) and str(recipe.points)+"%" in atlas.food_note,"complete price and fullness fit the map at "+city)
	await pad(JOY_BUTTON_A)
	var lane:PackedVector2Array = atlas.routes.path.duplicate()
	await pad(JOY_BUTTON_B)
	verify(not lane.is_empty() and lane[-1].distance_to(Food.pin(city))<.48,"map ends within one stride at "+city+" "+str(lane.slice(-2)))
	verify(await _walk(lane) and room.town.nearest()==who and room._free(room.actor.position),"walk from "+city+" square to an open serving spot at "+str(room.actor.position))
	if room.town.nearest()!=who:
		return
	if city==Food.SUN:
		await _picture("oven")
	var before:int = s.satiety
	await pad(JOY_BUTTON_A)
	verify(room.hud.panel.visible and recipe.title in room.hud.choices[0].text,"local hot dish "+recipe.title)
	if room.hud.panel.visible:
		await pad(JOY_BUTTON_A)
	verify(s.coins==0 and absi(s.satiety-before-recipe.points*Meals.POINT)<=1,"exact price and fullness at "+city)
	var disk := Story.new()
	verify(disk.restore(temp_path)=="" and disk.coins==s.coins and absi(disk.satiety-s.satiety)<=1,"counter receipt saved in "+city)
	print("MEAL ",city,"  ",recipe.title,"  ",recipe.price," copper  +",recipe.points,"  last point ",room.actor.position)

# An order at a table, a daytime takeaway and a night parcel all
# quote the room left to eat. Keep the price and host rule identical.
func _portions() -> void:
	var meal:Food = room.town.kitchens
	var clock = room.world_time
	var hour:float = clock.seconds
	var s = room.story
	var balance:int = s.coins
	var full:int = s.satiety
	s.coins = Food.PRICE
	for site:String in Meals.Branch.KITCHENS:
		var city := Meals.Branch.town(site)
		var pin := Food.COUNTER+city
		for space:int in [Meals.CAP,3*Meals.POINT,Meals.POINT,Meals.POINT-1,1,0]:
			s.satiety = Meals.CAP-space
			var visible := mini(Meals.RECIPES[city].points,100-Meals.percent(s))
			var gain := "+%d%%"%visible if visible else ("<1% gain" if space else "Full")
			clock.seconds = DAY*Clock.HOUR_SECONDS
			var day := Meals.page(s,site,clock)
			var hot := meal.offer({},pin,s,clock)
			clock.seconds = NIGHT*Clock.HOUR_SECONDS
			var late := meal.offer({},pin,s,clock)
			var match_gain := true
			for offer:Dictionary in [day,hot,late]:
				var choice:Array = offer.options[0]
				match_gain = match_gain and choice[1].ends_with(gain) and choice[2]==(space>0)
				if space and not visible:
					match_gain = match_gain and "Less than 1%" in offer.line and "1 Silver" in offer.line
			verify(match_gain and s.coins==Food.PRICE and s.satiety==Meals.CAP-space,
				"seated and takeaway previews at "+city+" · "+gain)
	s.coins = balance
	s.satiety = full
	clock.seconds = hour

func _closing() -> void:
	var s = room.story
	var kitchen = room.town.kitchens
	await _place_outdoors(Food.pin("Tideglass"))
	var who := Food.COUNTER+"Tideglass"
	var tick := {}
	s.coins = Story.START_COIN
	s.satiety = TARGET
	room.world_time.seconds = Food.PACKED_FROM*Clock.HOUR_SECONDS-1
	kitchen.offer(tick,who,s,room.world_time)
	var old:String = tick.eat
	room.world_time.seconds += 1
	verify(not kitchen.serve(tick,who,old,room,s,room.world_time) and s.coins==Story.START_COIN and s.satiety==TARGET,"20:00 discards a stale hot quote without a debit")
	kitchen.offer(tick,who,s,room.world_time)
	room.actor.position = Town.Layout.base(K.TIDE)
	verify(not kitchen.serve(tick,who,tick.pack,room,s,room.world_time) and s.coins==Story.START_COIN,"no remote pack purchase")
	await _place_outdoors(Food.pin("Tideglass"))
	kitchen.offer(tick,who,s,room.world_time)
	s.satiety = Meals.CAP
	verify(not kitchen.serve(tick,who,tick.eat,room,s,room.world_time) and s.coins==Story.START_COIN,"no payment at full belly")
	s.satiety = TARGET
	kitchen.offer(tick,who,s,room.world_time)
	s.coins = LOW_FUNDS
	verify(not kitchen.serve(tick,who,tick.eat,room,s,room.world_time) and s.coins==LOW_FUNDS,"affordability rechecked on answer")

func _full_box() -> Dictionary:
	var contents := {}
	for id in Story.Goods.ITEMS:
		if id not in Meals.RESTORE:
			contents[id] = 1
			if contents.size()==Story.Goods.BASE_SPACE:
				break
	return contents

func _late(city:String) -> void:
	var s = room.story
	var recipe := Food.fare(city,true)
	s.bag = _full_box()
	s.coins = Story.START_COIN
	s.satiety = TARGET
	await _place_outdoors(Food.pin(city))
	var who := Food.COUNTER+city
	verify(room.town.nearest()==who and "Food" in room.hints.text.text,"signposted night counter for "+city)
	if room.town.nearest()!=who:
		return
	await press(KEY_E)
	if not room.hud.panel.visible:
		verify(false,city+" after-hours menu")
		return
	verify(room.hud.choices[1].disabled and not room.hud.choices[0].disabled and recipe.title in room.hud.choices[0].text,city+" packed portion fits a full bag")
	var before:int = s.satiety
	if city=="Tideglass":
		await _picture("night_shift")
	var action:String = room._food_offer.eat
	await pad(JOY_BUTTON_A)
	room._respond(action)
	verify(s.coins==Story.START_COIN-recipe.price and absi(s.satiety-before-recipe.points*Meals.POINT)<=1 and s.bag==_full_box(),"one packed portion, no replay at "+city)
	s.bag.clear()
	await press(KEY_E)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	verify(s.bag=={loaf=1} and s.coins==Story.START_COIN-recipe.price-Story.Goods.ITEMS.loaf.buy and Story.Goods.ITEMS.loaf.sell<Story.Goods.ITEMS.loaf.buy,"buy a carry-out without a resale profit in "+city)
	print("AFTER HOURS ",city,"  ",recipe.title,"  +",recipe.points)

func _pick_routes() -> void:
	var atlas = room.atlas
	var routes = atlas.routes
	var count := 0
	for spot in room.town.gardens.roadside_harvest:
		var end:Vector2 = routes.flat(spot.stand)
		var outward:Vector2 = routes.flat(spot.position).direction_to(end)
		var start:Vector2 = routes.nearest(end+outward*TEST_APPROACH)
		var choice:Dictionary = room.forage.food_near(room,start,routes)
		if choice.get("point",Vector2.INF)!=end:
			verify(false,"missed fruit at "+str(end)+" from "+str(start)+": "+str(choice))
			continue
		await _place_outdoors(start)
		var lane:PackedVector2Array = routes.route(start,end)
		verify(await _walk(lane) and room.forage.nearest(room)==spot.item,"walk to "+spot.item+" within picking range at "+str(end))
		count += 1
	verify(count>0 and count==room.town.gardens.roadside_harvest.size(),"all "+str(count)+" wayside picking spots")

func _empty_wallet() -> void:
	var s = room.story
	var atlas = room.atlas
	s.coins = 0
	s.satiety = TARGET
	s.bag = _full_box()
	var pier:Vector2 = atlas.places["Pier Orchard"]
	await _place_outdoors(pier)
	verify("free fruit" in room.dining.suggestion(),"offer forage directions with no Coin")
	await press(KEY_M)
	await press(KEY_F)
	verify(atlas.visible and "Pick" in atlas.food_note and atlas.cursor.distance_to(pier)<20,"free fruit first, beside Pier Orchard")
	await press(KEY_ENTER)
	var lane:PackedVector2Array = atlas.routes.path.duplicate()
	await press(KEY_ESCAPE)
	verify(await _walk(lane) and room.forage.nearest(room) in Meals.RESTORE,"walk to fruit within pickup reach")
	var before:int = s.satiety
	await pad(JOY_BUTTON_A)
	verify(s.satiety>before and s.coins==0 and s.bag==_full_box(),"eat off the branch with no Coin and a full box")
