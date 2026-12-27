extends "cottage_party_check.gd"
## Three real customers on the quay while the host is in Orchard Mine.
## Place the four bodies and buy a cone of nuts on the host. The till,
## supplier, craft, prices, keys and purchases all use controller input.
const Store := preload("res://room_3d/quay_store.gd")
const Walk := Store.Walk
const Ledger := Store.Ledger
const CLOCK_IN := 8.25*H
const KEEPER := 1
const AIDE := 2
const SHOPPER := 3
const RETURN_BUYER := "return-buyer"
const OLD_TICKET := "user://test-counter-slip"
const OLD := 8
const TAG := 10
const BAG_PRICE := 18
const TAKINGS := TAG+BAG_PRICE
const CASH := START-OLD-Store.APPLE_COST
const REG := Walk.ORIGIN+Walk.DESK+Vector3.BACK*1.64
const RETURN := "join-counter"
const CHANGED := "next-shift"
const NUTS := "nuts"
const RINGS := Ledger.RINGS

func _sessions() -> void:
	if role=="host":
		if scene_id:
			await _final()
		else:
			await _start_shift()
		party.leave()
	else:
		if scene_id==RETURN:
			await _return_to_till()
		elif scene_id==CHANGED:
			await _change_seats()
		elif role=="guest":
			await _set_up()
		else:
			await _buy()
		if party.active:
			await until(func():return not party.active,"end of shift",RALLY)

func _resumed() -> void:
	var store: Store = room.retail.book
	verify(store.active().sales==2 and Ledger.till(store.active())==TAKINGS and store.active().helpers.size()==1 and
		store.active().stock=={"shell":1} and store.porter.served==1 and not store.sign,"two sales and one private spare unit survive")
	verify(room.depths.book.shafts[0].floor==1,"a concurrent mine survives the trade checkpoint")

func _verify_owner() -> void:
	var order := REINTRO if scene_id==CHANGED else FIRST_PARTY
	verify(party.slot==order.find(role),"expected seat for "+scene_id)
	var won := marker("won-"+role)
	var cash := CASH if role=="guest" else START-TAG if won else START
	verify(room.story.coins==cash and room.story.bag.get(NUTS,0)==int(won),"private wallet and stock after "+scene_id)

func _start_shift() -> void:
	await until(func():return marker("counter"),"shop rendezvous",RALLY)
	verify_roster()
	sky.weather_seed = SURVEY_SEED
	room.depths.restore({})
	_time(CLOCK_IN)
	await until(func():return _all("seed"),"same day on four peers",RALLY)
	await _open(0)
	_point(0,Survey.mouth(0)+Vector2.RIGHT*.64)
	await until(func():return room.depths.prompt(room,room.story).begins_with("Enter "),"mine entrance")
	await pad(A)
	# Only remote delvers receive pose packets. Here the host owns the floor.
	await until(func():return _is_here(0),"host inside Orchard Mine")
	verify(room.depths.active.size()==1 and not room.town.visible,"local floor live, town hidden")
	var shop: Store = room.retail.book
	var owner: String = party.progress.identity(KEEPER)
	var helper: String = party.progress.identity(AIDE)
	var start = members[KEEPER].story
	verify(start.inventory_action("buy",NUTS,"toma") and start.inventory_action("gather","shell") and start.coins==START-OLD,"real vendor price and one existing shore find")
	party.send_market(KEEPER,"")
	for seat in [KEEPER,AIDE,3]:
		_point(seat,Vector2(Walk.DOOR.x,Walk.DOOR.z+2.))
		room.guild.place(members[seat].body,members[seat].story,true,Vector3.INF,false,Walk.ID)
		place(seat,REG+Vector3.RIGHT*(seat-2)*1.09)
	_signal("register")
	await _check_customer_return(shop)
	if failed:
		return
	await until(func():return marker("expired"),"old tag rejected",RALLY)
	if failed:
		return
	verify(members[SHOPPER].story.coins==START and not members[SHOPPER].story.bag and not shop.active().sales,"no debit on stale price")
	await until(func():return marker("late-ready") and marker("fourth-ready"),"two buyers at the same last cone",RALLY)
	verify(shop.keeper==owner and shop.duty(helper) and room.desk.pending.has(2) and room.desk.pending.has(3) and shop.active().stock[NUTS]==1,
		"two live offers on the same unit")
	var version := shop.version
	_signal("take-tray")
	await until(func():return marker("bagged"),"keeper works while two quotes are open",RALLY)
	verify(shop.version==version and members[1].story.bag.has(RINGS) and room.desk.pending.size()==2,
		"private work leaves both offers live")
	_signal("pay")
	await until(func():return marker("late-result") and marker("fourth-result"),"two replies",RALLY)
	verify(marker("won-late")!=marker("won-fourth") and members[2].story.coins+members[3].story.coins==START*2-TAG and
		members[2].story.bag.get(NUTS,0)+members[3].story.bag.get(NUTS,0)==1,"one charge and one unit")
	verify(shop.active().sales==1 and Ledger.till(shop.active())==TAG and not shop.active().stock,"no duplicated receipt")
	print("STORE two live quotes, one last unit, one charge and a stale tag refused")
	_signal("sold-cone")
	await until(func():return not members.has(KEEPER) and marker("left-shop"),"keeper went away",RALLY)
	verify(shop.keeper==owner and not party.progress.present(owner) and shop.sign==Store.ATTENDED,"shop persists while the keeper is offline")
	_signal("gone")
	await until(func():return marker("served") and marker("observer-paid"),"a helper completed Willa’s order",RALLY)
	verify(not members.has(KEEPER) and shop.active().sales==2 and shop.active().earned==TAKINGS and not shop.sign and
		shop.active().stock=={"shell":1} and shop.active().log[0].clerk==Ledger.AIDE,"keeper’s covered shift and spare stock")
	verify(room.depths.local()==0 and room.depths.active.size()==1 and not room.retail.view.posing and not room.shops.roots[Walk.ID].visible,"host underground without store rendering")
	verify(party.progress.save(party)==OK,"save while the keeper is offline")
	print("STORE guest offline, Willa paid once, remote helper served, host still in Orchard Mine")
	_signal("offline-sale")
	await until(func():return marker("reclaimed") and members.has(KEEPER),"keeper returned to the counter",RALLY)
	verify(party.progress.identity(KEEPER)==owner and members[KEEPER].story.coins==CASH and Ledger.till(shop.active())==TAKINGS,"same identity and unpaid till")
	verify(party.progress.save(party)==OK,"full store checkpoint")

# The first shopper's socket closes with an actual purchase screen open.
# Keep the tag unchanged until they have returned and replayed that offer.
func _check_customer_return(shop: Store) -> void:
	await until(func():return marker("at-quote"),"buyer reading the offer",RALLY)
	if failed:
		return
	var key: String = party.progress.identity(SHOPPER)
	var ledger := shop.active().duplicate(true)
	var version := shop.version
	verify(not key.is_empty() and room.desk.pending.has(SHOPPER) and ledger.stock.get(NUTS)==1 and
		ledger.prices[NUTS]==OLD and ledger.sales==0,"one live offer for a real item")
	_signal("drop-buyer")
	await until(func():return not members.has(SHOPPER),"disconnected shopper",RALLY)
	if failed:
		return
	verify(not room.desk.pending.has(SHOPPER) and not party.progress.present(key),"disconnected buyer has no open slip")
	_signal("shopper-away")
	await until(func():return marker("readmitted"),"same customer returns to the counter",RALLY)
	if failed:
		return
	verify(party.progress.identity(SHOPPER)==key and room.desk.pending.has(SHOPPER) and
		shop.version==version and shop.active()==ledger and members[SHOPPER].story.coins==START and
		not members[SHOPPER].story.bag,"same buyer and price, no old charge, identical shelf and ledger")
	print("STORE quote lost on disconnect, old reply ignored after rejoining at the same price")
	_signal("shopper-verified")

func _at_till() -> void:
	await until(func():return room.shop_id==Walk.ID and room.shops.target(room)=="register","at the till",RALLY)

func _start_page() -> void:
	await pad(A)
	await _wait_page("root")

func _back_to(next: String) -> void:
	await pad(B)
	await _wait_page(next)

func _item(name: String) -> void:
	await _option("My stock","stockroom")
	await _option(name,"item")
	await _option("Stock one","item")

func _tag_and_back(price: int) -> void:
	await _option("Set price","price")
	await _option(Ledger.Money.amount(price),"item")
	await _back_to("stockroom")
	await _back_to("root")

func _manual() -> void:
	await _option("Open the sign","sign")
	await _option("Serve in person","")

func _set_up() -> void:
	await _seed()
	await until(func():return marker("register") and room.story.bag.has(NUTS),"bought stock arrived",RALLY)
	await _at_till()
	await _start_page()
	await _option("Take this shift","hours")
	await _option("Take the counter","root")
	await _option("Drying rack","rack")
	await _option("Willa’s apples","produce")
	await _option("Pay","rack")
	await _option("Slice & dry","")
	verify(room.story.coins==CASH and not room.story.bag.has("apple") and room.retail.view.data.ready,"buy supply and dry on own tray")
	await _start_page()
	await _item("Trail nuts")
	await _back_to("stockroom")
	await _back_to("root")
	await _option("My helper keys","helpers")
	await _option("P3 ","key")
	await _option("Give a helper","helpers")
	await _back_to("root")
	await _manual()
	await until(func():return marker("stale-nuts"),"old quote still on screen",RALLY)
	await _start_page()
	await _option("Close the sign","root")
	await _option("My stock","stockroom")
	await _option("Trail nuts","item")
	await _tag_and_back(TAG)
	await _back_to("")
	_signal("tagged")
	await until(func():return marker("take-tray") and room.retail.view.ready,"batch ready during the sale",RALLY)
	await _start_page()
	await _option("Drying rack","rack")
	await _option("Bag apple rings","root")
	await _back_to("")
	_signal("bagged")
	await until(func():return marker("sold-cone"),"competing offers settled",RALLY)
	await _start_page()
	await _option("Close the sign","root")
	await _item("Apple rings")
	await _tag_and_back(BAG_PRICE)
	await _item("Sea shell")
	await _back_to("stockroom")
	await _back_to("root")
	await _manual()
	verify(room.retail.view.data.stock=={"shell":1,"rings":1} and not room.story.bag,"own goods left the box")
	_signal("left-shop")
	party.leave()

func _buy() -> void:
	await _seed()
	await until(func():return marker("register"),"shop opens",RALLY)
	await _at_till()
	var view = room.retail.view
	if role=="fourth":
		await until(func():return view.data.sign and view.data.stock.has(NUTS),"nuts stocked",RALLY)
		verify(not view.data.on_duty and view.data.prices[NUTS]==OLD,"first public price")
		await _offer()
		if scene_id!=RETURN_BUYER:
			# The harness checks the profile isolation before opening the scene.
			var slip := FileAccess.open(OLD_TICKET,FileAccess.WRITE)
			slip.store_64(room.desk.panel.ticket)
			slip.close()
			_signal("at-quote")
			await until(func():return marker("drop-buyer"),"disconnect without cancelling or paying",RALLY)
			party.shutdown()
			return
		var prior := FileAccess.open(OLD_TICKET,FileAccess.READ)
		var token := prior.get_64()
		prior.close()
		verify(token>0 and token!=room.desk.panel.ticket,"new offer after reconnect")
		party.counter_choice.rpc_id(party.SERVER,token,0,Vector3i.ZERO)
		# Back and the next quote use the same reliable channel. Seeing both
		# answers proves the replay arrived and left the new offer intact.
		await _back_to("shelf")
		await _option("Trail nuts","quote")
		_signal("readmitted")
		await until(func():return marker("shopper-verified"),"price and stock survived",RALLY)
		_signal("stale-nuts")
		await until(func():return marker("tagged") and view.data.sign and view.data.prices[NUTS]==TAG,"new tag visible",RALLY)
		await pad(A)
		await _wait_page("")
		verify(room.story.coins==START and not room.story.bag,"old tag denied")
		_signal("expired")
	else:
		await until(func():return marker("tagged") and view.data.on_duty and not view.data.sign,"helper can open",RALLY)
		await _start_page()
		await _manual()
		await until(func():return marker("expired"),"stale buyer retries",RALLY)
	await _offer()
	_signal(role+"-ready")
	await until(func():return marker("pay"),"pay on competing slips",RALLY)
	await _pay_and_repeat()
	await until(func():return not view.data.stock.has(NUTS),"shared shelf empties",RALLY)
	var won: bool = room.story.bag.get(NUTS,0)==1
	verify(room.story.coins==START-(TAG if won else 0),"shop charge follows only the buyer")
	if won:
		_signal("won-"+role)
	_signal(role+"-result")
	await until(func():return marker("gone") and view.data.order.get("stage")==Walk.WAIT and view.willa.is_visible_in_tree(),"see Willa at the counter",RALLY)
	# The second customer is reading the first tag. Both clients see
	# Willa wait one place along the same shelf while the host is away.
	var next := Walk.ORIGIN+Walk.BROWSE+Vector3.RIGHT*Walk.SPACE
	await until(func():return view.willa.position.distance_to(next)<.01,"same free place at the shelf",PAGE_TIME)
	verify(room.actor.position.distance_to(next)>2.*room.FOOT_RADIUS,"caller stands clear of both people")
	verify(view.data.stock=={"shell":1,"rings":1} and view.shop.stock.rings[0].is_visible_in_tree()
		and not view.meal.is_visible_in_tree(),"last bag on the physical shelf")
	_no_books()
	if role=="fourth":
		_signal("observed")
		await until(func():return view.meal.is_visible_in_tree() and not view.data.stock.has(RINGS),"one bag carried away",RALLY)
		verify(not view.shop.stock.rings[0].visible,"same bag leaves the shelf")
		_signal("observer-paid")
	else:
		await until(func():return marker("observed"),"another shopper sees her",RALLY)
		await _start_page()
		await _option("Serve Willa","order")
		await _pay_and_repeat()
		verify(not view.data.stock.has(RINGS) and view.data.order.paid,"helper served")
		await _start_page()
		await _option("Close the sign","root")
		await _back_to("")
		_signal("served")

func _no_books() -> void:
	var data: Dictionary = room.retail.view.data
	verify(not room.retail.book.accounts and not data.has("accounts") and not data.has("keeper")
		and not data.has("helpers") and not data.has("log"),"no identity or accounts sent to client")

func _offer() -> void:
	await _start_page()
	await _option("Buy from","shelf")
	await _option("Trail nuts","quote")

func _pay_and_repeat() -> void:
	var token: int = room.desk.panel.ticket
	await pad(A)
	await _wait_page("")
	party.counter_choice.rpc_id(party.SERVER,token,0,Vector3i.ZERO)

func _return_to_till() -> void:
	await _at_till()
	_no_books()
	await until(func():return room.retail.view.data.mine,"keeper readmitted",RALLY)
	verify(room.retail.view.data.stock=={"shell":1},"one unit left")
	await _start_page()
	await _option("My till","till")
	await _option("Willa","receipt")
	await _back_to("till")
	await _option("Take earnings","transfer")
	await _back_to("till")
	await _back_to("root")
	await _back_to("")
	verify(room.story.coins==CASH,"withdrawing cancelled")
	_signal("reclaimed")

func _change_seats() -> void:
	await until(func():return marker(CHANGED),"shop restarts",RALLY)
	await _at_till()
	_no_books()
	var view = room.retail.view
	verify(view.data.mine==(role=="guest") and view.data.on_duty==(role!="fourth"),"same rights after seat change")
	if role=="late":
		await _start_page()
		await _option("Open the sign","sign")
		_signal("helper-slip")
		await until(func():return not view.data.on_duty,"revoked rights",RALLY)
		await _pay_and_repeat()
		verify(not view.data.sign,"recalled key cannot open the sign")
		_signal("helper-back")
	elif role=="guest":
		await until(func():return marker("helper-slip") and marker("private"),"pending helper slip",RALLY)
		await _start_page()
		await _option("My helper keys","helpers")
		await _option("P4 ","key")
		await _option("Recall this key","helpers")
		await until(func():return marker("helper-back"),"rejected attempt",RALLY)
		await _back_to("root")
		await _option("My till","till")
		await _option("Take earnings","transfer")
		var token: int = room.desk.panel.ticket
		await _option("Take   ·","till")
		party.counter_choice.rpc_id(party.SERVER,token,0,Vector3i.ZERO)
		verify(room.story.coins==CASH+TAKINGS,"collected both sales exactly once")
		await _back_to("root")
		await _option("End shift","handback")
		await _option("Hand back","")
		await _start_page()
		await _option("My stock","stockroom")
		await _option("Sea shell","item")
		await _option("Return one","item")
		await _back_to("stockroom")
		await _back_to("root")
		await _back_to("")
		verify(room.story.bag=={"shell":1},"unsold stock recovered")
	else:
		await _start_page()
		await _option("My till","till")
		verify(room.desk.panel.options.size()==2 and room.desk.panel.options[0].disabled,
			"new occupant of P2 cannot draw the keeper’s earnings")
		await _back_to("root")
		await _back_to("")
		_signal("private")
		await until(func():return not view.data.occupied,"another keeper can take over",RALLY)
		verify(not view.data.stock and not view.data.sign,"shelf empty between keepers")
	_signal(role+"-settled")

func _final() -> void:
	await until(func():return marker(CHANGED) and _all("settled"),"all changed seats settled",RALLY)
	var shop: Store = room.retail.book
	var owner: String = party.progress.identity(REINTRO.find("guest"))
	var rec := shop.account(owner)
	verify(not shop.sign and not shop.keeper and shop.accounts.size()==1 and not rec.helpers and not rec.stock,"one account with no borrowed goods or rights")
	verify(rec.taken==TAKINGS and rec.earned==TAKINGS and rec.log.size()==3 and rec.sales==2 and rec.log.front().source==Ledger.DRAW,"one withdrawal and two sales")
	verify(room.depths.local()==0 and room.depths.active.size()==1,"one occupied floor on restart")
	verify(party.progress.save(party)==OK,"save the empty shop")
	print("STORE three seats changed, key revoked with a live slip, earnings and unsold goods taken once")
