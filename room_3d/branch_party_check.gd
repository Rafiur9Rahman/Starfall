extends "guild_party_check.gd"
## Four real ENet clients. Host fixtures supply goods and walk a guest
## alongside the existing courier. Guests only operate controller menus.
const R := Order.Records.Orders
const G := Order.Records
const PAIRS := ["host","guest","late","fourth"]
const SWAP := ["host","fourth","guest","late"]
const BRANCHES := ["","Mossbell","Cinderstep","Driftlight"]
const OUTRIDER := 3
const GT := JOY_BUTTON_Y
const NEXT := JOY_BUTTON_RIGHT_SHOULDER
const DOWN := JOY_BUTTON_DPAD_DOWN
const LEFT := JOY_BUTTON_DPAD_LEFT
const CROWDED := ["apple","pear","lavender","shell","biscuit","nuts","satchel","clasp","posy","print","pin","bellhorn"]
const AFTER := Tin.Money.START-Order.FEE
const ONE := R.NOTES.graft.pay
const HIRE := G.Escort.PAY.rue
const SERVICE := G.Butcher.FEE
const Halls := preload("res://room_3d/branch_sites.gd")
const APPROACH := 1.67
const EXIT_NEAR := Vector3(0.,0.,5.92)
var walkthrough := OS.get_environment("STARFALL_CHECK_DESKS")=="1"

func _sessions() -> void:
	if role=="host":
		if scene_id:
			await _cashier()
		else:
			await _market()
		party.leave()
	else:
		if scene_id:
			await _returning()
		else:
			await _register()
			if role=="fourth":
				await _packing()
			else:
				await _race()
		await until(func():return not party.active,"branch shutdown",RALLY)

func _resumed() -> void:
	verify(room.story.order.book.filled.has("graft") and not room.story.order.member,"shared world, private rank")

func _verify_owner() -> void:
	verify(party.slot==SWAP.find(role),"moved to the new seat")
	var s = room.story
	var b:G = s.order.book
	if role=="host":
		verify(not s.order.member and b.admitted==0 and not b.totals and not b.counter.held and not b.escort.who and s.coins==Tin.Money.START,"unregistered host only shares the public result")
		return
	if walkthrough and role=="guest":
		verify(room.shop_id==_hall("Mossbell") and not room.outside and room._free(room.actor.position),
			"winner restored inside Bell Nursery after changing slots")
	verify(s.order.member and b.admitted==1 and b.filled.has("graft"),"fee, service date and notice carried across")
	if role=="fourth":
		verify(b.counter.held=={"horn":1,"hide":1} and b.escort.ready and not b.totals.has("orders"),"my parcel and my arrival")
		verify(s.coins==AFTER-SERVICE and G.Standing.seals(s.order)==0,"no early fee or rank")
	else:
		verify(not b.counter.held and not b.escort.who and not b.totals.has("cuts"),"cannot inherit a parcel or escort")
		var buyer := walkthrough and role=="late"
		var balance:int = AFTER+ONE*b.totals.get("orders",0)-(PAN_PRICE if buyer else 0)
		verify(s.bag.get("iron_pan",0)==int(buyer) and s.coins==balance,"only the shopper received a pan and paid Fenn")
		verify(b.totals.get("orders",0)==int(not s.bag.has("pear")),"only one paid receipt")

func _hall(city:String) -> String:
	return Halls.HALLS[Halls.TOWNS.find(city)]

# Leave the second signatory at the existing outdoor counter. The other
# two use interior services, even though the host never draws these rooms.
func _place_desk(slot:int,city:String,board:=false) -> void:
	var id := _hall(city)
	var point := Halls.board(id) if board else Halls.desk(id)
	point += Halls.beside(id,"Board" if board else "Registrar",Vector3.BACK*APPROACH)
	var m = members[slot]
	room.guild.place(m.body,m.story,true,Halls.origin(id)+point,false,id)
	verify(room.shops.target(m.body)==room.shops.branches.office(id) and not room.shops.branches.art.has(id),
			"real off-camera service point at "+id)
	print("GUILD indoor ",id," board ",board," slot ",slot+1)

func _at_office(city:String) -> void:
	if walkthrough and role!="late":
		var id := _hall(city)
		await until(func():return room.shop_id==id and room.shops.target(room)==room.shops.branches.office(id),
				"visit "+id)
	else:
		await until(func():return room.outside and room.town.nearest()==R.code(city),"approach "+city)
	await pad(A)
	await until(func():return room.hud.papers.desk.active and room.hud.papers.desk.city==city,"open "+city)

func _choose_row(id:String) -> void:
	var desk = room.hud.papers.desk
	for i in desk.rows.size():
		if desk.offer().key==id:
			return
		await pad(DOWN)
	verify(false,"missing commission "+id)

func _register() -> void:
	await until(func():return marker("issued"),"opening day",RALLY)
	await _at_office(BRANCHES[party.slot])
	await pad(A)
	await pad(A)
	await until(func():return room.story.order.member,"guest registration")
	verify(room.story.coins==AFTER,"one registration fee across all branches")
	_signal(role+"-card")

func _race() -> void:
	var b:G = room.story.order.book
	await _at_office(BRANCHES[party.slot])
	await _choose_row("graft")
	await pad(A)
	await until(func():return b.work=="graft","same poster, separate cards")
	_signal(role+"-accepted")
	await until(func():return marker("both-present"),"standing together")
	await _at_office("Mossbell")
	var desk = room.hud.papers.desk
	verify(desk.offer().key=="graft" and desk.offer().confirm,"actual recipient confirms")
	await pad(A)
	var old:String = desk.pending
	_signal(role+"-ready")
	await until(func():return marker("first-wins"),"simultaneous quotes")
	# A branch refresh must invalidate a pending hand-in. Also send
	# the actual stale reply through the real dialogue path.
	if role=="guest":
		await pad(A)
	else:
		await until(func():return b.filled.has("graft"),"someone else won")
		verify(not desk.pending and not b.work and not desk.offer().action,"close the other signature")
		room._respond(old)
	await until(func():return b.filled.has("graft") and not b.work,"world supply synced")
	verify((room.story.coins==AFTER+ONE and not room.story.bag.has("pear")) if role=="guest" else (
		room.story.coins==AFTER and room.story.bag.pear==2),"winner paid once, late response keeps goods")
	_signal(role+"-done")
	if walkthrough:
		await _stock()

# One reader in the Guild, one shopper outside, neither in the host view.
# The host skips the overnight wait. Bryn has to walk the last approach
# and check in. Both guests observe the ordinary public-life packet.
const PAN_PRICE := Talk.Memory.Goods.ITEMS.iron_pan.buy
const STALL := K.MOSS+Plan.JOBS.fenn.work+Vector2.DOWN*1.32
const OVERNIGHT := 23.*H
const COUNTER_OPEN := Plan.D+7.8*H
const LAST_TURN := 60.

func _stock() -> void:
	if role=="guest":
		var board:Label3D = room.shops.branches.art[_hall("Mossbell")].bulletin
		await until(func():return sky.elapsed_seconds()>=OVERNIGHT and board.text.ends_with("DUE FROM BRYN"),"late shipment in Bell Nursery",PREPARE)
		_signal("reader-waiting")
		await until(func():return board.text.ends_with("IRON SKILLET × 3"),"smith delivered three pans",PREPARE)
		_signal("on-display")
		await until(func():return board.text.ends_with("IRON SKILLET × 2"),"one sold across the street",PREPARE)
		verify(board.is_visible_in_tree() and room.story.coins==AFTER+ONE and not room.story.bag.has("iron_pan"),
				"public count changes, private purse and bag stay put")
		_signal("on-board")
		return
	await until(func():return marker("at-fenn") and _can_talk(Plan.BELL),"shopper reaches Fenn",PREPARE)
	await until(_full_shelf,"three pans at Fenn’s stall",PREPARE)
	var shelf:Array = life.public_life._goods[Plan.BELL]
	await pad(A)
	await until(func():return room.town.chatting==Plan.BELL and "3 left" in room.hud.choices[0].text,"same batch outside")
	await pad(A)
	await until(func():return room.story.bag.get("iron_pan")==1 and not shelf[-1].visible,"received the pan")
	verify(room.story.coins==AFTER-PAN_PRICE and room.story.bag.pear==2,"shopper pays once and keeps the pears")
	_signal("customer-paid")

func _full_shelf() -> bool:
	var shelf:Array = life.public_life._goods.get(Plan.BELL,[])
	return shelf.size()==3 and shelf.all(func(p):return is_instance_valid(p) and p.is_visible_in_tree())

func _smith() -> void:
	var smith:Diary = life.table.people[Plan.SMITH]
	_time(OVERNIGHT)
	verify(smith.stage==Diary.LODGING and not smith.stock,"Bryn missed closing and rented a bed")
	await until(func():return marker("reader-waiting"),"guest reads the delay")
	for stage in [Diary.CHECK_OUT,Diary.WALK_IN]:
		_time(smith.due)
		verify(smith.stage==stage,"Bryn at "+stage)
	var arrival := smith.due
	_time(arrival-LAST_TURN)
	verify(not smith.stock and not life.public_life.on_shelf(Plan.BELL),"no credit before the handover")
	await until(func():return marker("on-display"),"delivery visible inside",PREPARE)
	verify(smith.wages==1 and smith.stock==3 and life.table.now>=arrival,"one handover in Mossbell")
	if life.table.now<COUNTER_OPEN:
		_time(COUNTER_OPEN)
	_point(SECOND,STALL)
	_signal("at-fenn")
	await until(func():return marker("customer-paid") and marker("on-board"),"Guild and counter now show two",PREPARE)
	verify(smith.stock==2 and smith.wages==1 and members[SECOND].story.coins==AFTER-PAN_PRICE,
			"one purchase in the same batch")
	print("GUILD overnight, three pans, two left on both sides of the door")

func _packing() -> void:
	var b:G = room.story.order.book
	await _at_office("Driftlight")
	await pad(NEXT)
	await pad(NEXT)
	await _choose_row("dress")
	await pad(LEFT)
	await pad(A)
	await pad(A)
	await until(func():return b.counter.held.size()==2,"confirm remote processing")
	verify(b.counter.issued==1 and b.counter.office=="Driftlight" and room.story.bag.game_meat==2,"my own inventory and signed receipt")
	_signal("fourth-done")
	if walkthrough:
		await until(func():return marker("road"),"move to the mill",RALLY)
		await _at_office(R.SUN)
		await pad(B)
	else:
		await until(func():return marker("road") and room.town.nearest()==Tin.SUNCREST,"reach Suncrest",RALLY)
		await pad(A)
	await until(func():return room.hud.papers.letter.active,"letter first")
	await pad(GT)
	await pad(NEXT)
	await _choose_row("rue")
	await pad(A)
	await until(func():return b.escort.who==RUE,"signed to keep pace")
	if walkthrough:
		var lodge := _hall(R.SUN)
		await until(func():return marker("follow-rue") and room.actor.position.distance_to(Halls.origin(lodge)+EXIT_NEAR)<NEAR,
				"at the Grain Lodge exit",PREPARE)
		await pad(A)
		await until(func():return room.portal.id==lodge and room.portal.swing==1. and room.portal.opening,
				"open the lodge door")
		Input.action_press(&"move_up")
		await until(func():return room.outside,"walk out to meet Rue")
		Input.action_release(&"move_up")
		_signal("ready-rue")
	await until(func():return b.escort.ready,"server witnesses arrival",RALLY)
	verify(b.escort.complete() and room.story.coins==AFTER-SERVICE,"payment waiting")
	_signal("arrival")

func _market() -> void:
	await until(func():return marker("branches"),"peers ready",RALLY)
	sky.weather_seed = SEED
	_time(BEGIN)
	for i in [FIRST,SECOND,OUTRIDER]:
		var city:String = BRANCHES[i]
		if walkthrough and i!=SECOND:
			_place_desk(i,city,i==OUTRIDER)
		else:
			_point(i,R.stand(city)+R.STEP)
		var s = members[i].story
		if i==OUTRIDER:
			for id in CROWDED:
				s.bag[id] = 1
		else:
			s.bag["pear"] = 2
		party.send_market(i,"")
	_signal("issued")
	await until(func():return _all("card") and marker("guest-accepted") and marker("late-accepted"),"travellers registered and signed",RALLY)
	if walkthrough:
		_place_desk(FIRST,"Mossbell",true)
	else:
		_point(FIRST,R.stand("Mossbell")+R.STEP+Vector2.LEFT*.64)
	_point(SECOND,R.stand("Mossbell")+R.STEP+Vector2.RIGHT*.64)
	_signal("both-present")
	await until(func():return marker("guest-ready") and marker("late-ready"),"two simultaneous quotes")
	_signal("first-wins")
	await until(func():return _all("done") and not members[SECOND].speaker,"one payment and one stale reply",RALLY)
	verify(members[SECOND].story.coins==AFTER and members[SECOND].story.bag.pear==2,"stale invoice rejected by host")
	verify(room.story.order.book.filled.has("graft") and not room.story.order.book.totals and not room.story.order.book.counter.held,"host receives only public facts")
	print("GUILD two notices, one supply payment, private off-site order")
	if walkthrough:
		await _smith()
		_place_desk(OUTRIDER,R.SUN)
	else:
		_point(OUTRIDER,Posts.STEP)
	_signal("road")
	await until(func():return members[OUTRIDER].story.order.book.escort.who==RUE,"remote guest is guarding Rue")
	if walkthrough:
		var rider = members[OUTRIDER]
		await until(func():return not rider.speaker,"released from desk")
		place(OUTRIDER,Halls.origin(_hall(R.SUN))+EXIT_NEAR)
		_signal("follow-rue")
		await until(func():return marker("ready-rue") and rider.body.outside and not rider.body.passage.crossing and room.town.visitors.has(rider.body.actor),
				"escort rejoins outside observers",PREPARE)
	_travel_together()
	await until(func():return marker("arrival"),"guest saw the completed trip",RALLY)
	verify(party.progress.save(party)==OK,"checkpoint between journey and payment")
	print("GUILD one personal road fee waiting and two materials at the counter")

func _travel_together() -> void:
	var guard:G.Escort = members[OUTRIDER].story.order.book.escort
	var d:Diary = life.table.people[RUE]
	_time(Plan.D*2.+7.*H)
	for i in 14:
		if d.stage==Diary.OUT:
			break
		_time(d.due+.01)
	verify(d.stage==Diary.OUT,"existing mail route")
	const STEP := Plan.Day.SPEED*.19
	var visitor = members[OUTRIDER].body.actor
	# No skips or remote player actions can award these metres.
	for i in 3500:
		var tick:float = minf(life.table.now+STEP,d.due)+.0001
		visitor.position = d.at(tick)+Vector3.RIGHT*2.5
		sky.seconds = fmod(tick,Plan.D)
		life.tick(.19)
		if guard.ready or d.returning:
			break
	party._sync_in = 0.
	print("GUILD escort ",guard.first," m  trip ",guard.trip,"  ready ",guard.ready,"  stage ",d.stage,"  visit ",d.last_visit)
	verify(guard.ready and d.stage==Diary.VISIT,"host witnessed a remote companion at the actual meeting")

func _cashier() -> void:
	await until(func():return marker("accounts"),"roster restored",RALLY)
	var s = members[1].story
	var book:G = s.order.book
	verify(book.escort.ready and book.counter.held.size()==2,"seat swap preserved both personal claims")
	if walkthrough:
		_place_desk(1,"Tideglass")
	else:
		_point(1,R.stand("Tideglass")+R.STEP)
	s.bag.erase("biscuit")
	s.bag.erase("apple")
	party.send_market(1,"")
	_signal("return-desk")
	await until(func():return marker("redeemed"),"collect at Tideglass",RALLY)
	verify(s.bag.horn==1 and s.bag.hide==1 and not book.counter.held and s.coins==AFTER-SERVICE+HIRE,"one charge, full collection and one trip fee")
	verify(G.Standing.grade(s.order)==1 and G.Standing.grade(members[2].story.order)==0,"promotion stays personal")
	verify(party.progress.save(party)==OK,"settled checkpoint")
	print("GUILD swapped seats, personal parcel, one earned promotion, no duplicate payout")

func _returning() -> void:
	if role!="fourth":
		return
	await until(func():return marker("return-desk") and room.story.bag.size()==10,"room for goods",RALLY)
	var b:G = room.story.order.book
	await _at_office("Tideglass")
	await pad(NEXT)
	await pad(NEXT)
	verify(room.hud.papers.desk.offer().key=="receipt","receipt in a different city")
	await pad(A)
	await pad(A)
	await until(func():return b.counter.held.is_empty(),"receive both parts")
	await _at_office("Tideglass")
	await pad(NEXT)
	var payment:String = room.hud.papers.desk.offer().action
	await pad(A)
	await until(func():return not b.escort.who,"collect fee")
	await _at_office("Tideglass")
	room._respond(payment)
	await until(func():return "changed" in room.hud.toast.text,"second attempt refused")
	verify(G.Standing.grade(room.story.order)==1 and room.story.coins==AFTER-SERVICE+HIRE,"guest sees promotion just once")
	_signal("redeemed")
