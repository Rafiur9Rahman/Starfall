extends "living_party_check.gd"
## Reuse the four independent profiles and observer settings. Only the
## host places the fixtures. The clients must order from the real menus.
const Kitchens := preload("res://room_3d/travel_kitchens.gd")
const Meals := StartStory.Meals
const VENUES := {"host":"Tideglass","guest":"Cairnwatch","late":"Suncrest"}
const SWAPPED := ["host","fourth","guest","late"]
const PORTION := 19*Meals.POINT
const ORDER_TIME := 75.
const DISH := JOY_BUTTON_A
const COST := Kitchens.PRICE
const BREAD := StartStory.Goods.ITEMS.loaf.buy
var replies := []

func _sessions() -> void:
	if scene_id:
		await _again()
		return
	if role=="host":
		await until(func():return marker("kitchen"),"admission of four visitors",GROUP_WAIT)
		verify_roster()
		_time(8.*H)
		for number in 4:
			var m = members[number]
			var s = m.story
			s.satiety = PORTION
			var peer:String = FIRST_PARTY[number]
			if peer in VENUES:
				_point(number,Kitchens.pin(VENUES[peer]))
			else:
				room.lodge.use(m.body,s,"key")
				room.lodge.check_out(s)
				place(number,BY_CHAIR)
			party.send_market(number,"")
		_signal("ready-food")
	else:
		await until(func():return marker("ready-food"),"all kitchens ready",GROUP_WAIT)
	if role=="fourth":
		await _diner(false)
		return
	await _street()
	if role!="host":
		_signal(role+"-meal")
		return
	await until(func():return marker("late-quote") and members[2].speaker==Kitchens.COUNTER+"Suncrest","an open quote at the oven",ORDER_TIME)
	_point(2,K.Road.COURT)
	_signal("left-counter")
	await until(func():return marker("late-replied") and not members[2].speaker,"out-of-range answer",ORDER_TIME)
	verify(members[2].story.coins==START and members[2].story.satiety<=PORTION,"old quote cannot buy a remote meal")
	_point(2,Kitchens.pin("Suncrest"))
	_signal("try-again")
	await until(func():return marker("guest-meal") and marker("late-meal") and not members.has(3),"two street receipts and an interrupted diner",ORDER_TIME)
	verify(room.story.coins==START-COST and members[1].story.coins==START-BREAD and members[2].story.coins==START-COST,
			"separate balances after simultaneous meals")
	verify(room.story.bag.is_empty() and members[1].story.bag=={loaf=1} and members[2].story.bag.is_empty(),"no shared goods")
	verify(room.dining.code(room.chairs[3])==0,"no stranded plate after disconnect")
	print("KITCHEN three regions, departure during breakfast, stale replies rejected")
	party.leave()

func _street() -> void:
	var who:String = Kitchens.COUNTER+VENUES[role]
	await until(func():return room.outside and room.town.nearest()==who and room.story.satiety<=PORTION,"arrive "+who,ORDER_TIME)
	verify(not room.story.arrival and not room.training.has_starter() and not room.story.Whistle.included(room.story),"no solo items on a hosted character")
	room.hud.chosen.connect(func(action:String):replies.append(action))
	if role=="late":
		await _open_counter(who)
		_signal("late-quote")
		await until(func():return marker("left-counter") and room.town.nearest()!=who,"host moved beyond the quote",ORDER_TIME)
		await pad(DISH)
		_signal("late-replied")
		await until(func():return marker("try-again") and room.town.nearest()==who,"back at the oven",ORDER_TIME)
	await _open_counter(who)
	if role=="guest":
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(DISH)
	var balance := START-(BREAD if role=="guest" else COST)
	await until(func():return room.story.coins==balance and not room.hud.panel.visible,"pay the listed price at "+who,ORDER_TIME)
	verify(not replies.is_empty(),"captured the actual reply")
	var paid:String = replies.back()
	party.respond(paid)
	await _open_counter(who)
	party.respond(paid)
	await pad(JOY_BUTTON_B)
	await get_tree().create_timer(.38).timeout
	verify(room.story.coins==balance,"no charge for either replay")
	if role=="guest":
		verify(room.story.bag=={loaf=1} and room.story.satiety<=PORTION,"one packed loaf, still hungry")
	else:
		verify(room.story.bag.is_empty() and room.story.satiety>Meals.LOW,"one street meal")
	print("KITCHEN ",role," ",who," ",balance," Copper  ",room.story.bag)

func _open_counter(who:String) -> void:
	await press()
	await until(func():return room.town.chatting==who and room.hud.panel.visible,"real menu at "+who,ORDER_TIME)
	verify(room.hud.choices.size()==2 and Kitchens.RECIPES[VENUES[role]].hot in room.hud.choices[0].text,"local fare on "+who)

func _diner(resume:bool) -> void:
	await until(func():return room.actor.position.distance_to(BY_CHAIR)<NEAR and room.story.room_key==StartStory.KeyState.RETURNED,"returned key and inn chair",ORDER_TIME)
	verify(Meals.guest_morning(room.story,room.world_time) and room.story.last_breakfast==0,"still entitled after returning the key")
	var chair:Node3D = room.chairs[3]
	await press()
	await until(func():return room.sit_amount==1. and room.occupied==chair and room.dining.quote(chair).y>0,"seated in the inn")
	await pad(JOY_BUTTON_X)
	await until(func():return room.hud.panel.visible and room.town.chatting=="meal","breakfast menu")
	verify("Breakfast" in room.hud.choices[0].text,"first option is the included roll")
	var quote:Vector2i = room.dining.quote(chair)
	await pad(DISH)
	await until(func():return room.dining.code(chair)>0 and room.dining.bar.visible,"bread arrives",ORDER_TIME)
	verify(room.story.last_breakfast==0 and room.story.satiety<=PORTION and room.model.dining,"still unpaid during first bite")
	if not resume:
		print("KITCHEN diner disconnected during a bite")
		party.leave()
		return
	await until(func():return room.dining.code(chair)==0 and room.story.last_breakfast==room.world_time.day,"breakfast settled",ORDER_TIME)
	party.dine("bread",quote)
	await until(func():return "had today’s roll" in room.hud.toast.text,"same seat cannot reuse ticket")
	verify(room.sitting and room.story.coins==START and room.story.satiety>Meals.LOW and not Meals.guest_morning(room.story,room.world_time),"roll exactly once, no auto-stand")
	_signal("roll-finished")

func _verify_owner() -> void:
	verify(party.slot==SWAPPED.find(role) and not room.story.arrival,"same person, different seat, no solo arrival")
	var s = room.story
	if role=="fourth":
		verify(s.checkout_day==1 and s.last_breakfast==0 and s.coins==START and not s.outside,"pending breakfast did not settle offline")
	else:
		var cost := BREAD if role=="guest" else COST
		verify(s.coins==START-cost and s.bag.get("loaf",0)==int(role=="guest") and room.outside,"saved private purchase after slot change")

func _again() -> void:
	if role=="host":
		await until(func():return marker("second-helping"),"second visit",GROUP_WAIT)
		place(1,BY_CHAIR)
		_signal("roll-ready")
		await until(func():return marker("roll-finished") and members[1].story.last_breakfast==sky.day,"receipt on host",ORDER_TIME)
		verify(members[1].body.sitting and room.dining.code(room.chairs[3])==0 and members[1].story.coins==START,"the guest remains seated after the last bite")
		_signal("try-packing")
		await until(func():return marker("left-chair") and not members[1].body.occupied,"diner stood up")
		place(1,room.Lodging.SERVING_POINT)
		await until(func():return marker("loaf-packed") and members[1].speaker=="","one loaf after eating",ORDER_TIME)
		verify(members[1].story.bag=={loaf=1} and members[1].story.coins==START-BREAD,"one charge despite ticket replay")
		print("KITCHEN resumed in slot 2, one roll, one paid loaf, uninterrupted ownership")
		party.leave()
	elif role=="fourth":
		await until(func():return marker("roll-ready"),"ready to sit again",GROUP_WAIT)
		await _diner(true)
		await until(func():return marker("try-packing"),"host saw breakfast")
		await press()
		await until(func():return not room.occupied,"stood up on purpose")
		_signal("left-chair")
		await _pack_after_breakfast()

func _pack_after_breakfast() -> void:
	await until(func():return room.lodge.target(room,room.story)=="breakfast","reach the end of the table",ORDER_TIME)
	room.hud.chosen.connect(func(action:String):replies.append(action))
	await press()
	await until(func():return room.lodge.focus=="breakfast","a fresh offer of lunch")
	verify(room.hud.choices.size()==2 and "Pack fruit loaf" in room.hud.choices[1].text,"one carry-out choice after the included roll")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(DISH)
	await until(func():return room.story.bag=={loaf=1} and room.story.coins==START-BREAD,"buy one loaf")
	var paid:String = replies.back()
	verify(paid.begins_with(Kitchens.PACK_TICKET),"host stamped the Stag offer too")
	await press()
	await until(func():return room.lodge.focus=="breakfast","second visit at the table")
	party.respond(paid)
	party.respond(room.Lodging.PACK_BREAD)
	await get_tree().create_timer(.4).timeout
	await pad(JOY_BUTTON_B)
	verify(room.story.coins==START-BREAD and room.story.bag=={loaf=1},"no second loaf or second charge")
	_signal("loaf-packed")
