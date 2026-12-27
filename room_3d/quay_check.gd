extends "res://room_3d/town_check.gd"
## Controlled edge cases complement tradewalk (controller only) and the
## four separate processes of --trades. Never use an existing game slot.
const Store := Story.Store
const Walk := Store.Walk
const Ledger := Store.Ledger
const Money := Store.Money
const Clock := Store.Clock
const Fruit := Ledger.APPLE
const Rings := Ledger.RINGS
const HOST := "host"
const HELPER := "private assistant"
const BUYER := "buyer"
const GUEST := "friend"
const NOON := 12*Store.HOUR
const MSRP := 16
const STAND := Walk.ORIGIN+Walk.DESK+Vector3(-.95,0,1.74)
const FULL := ["apple","shell","lavender","print","nuts","posy","biscuit","pear","orange","loaf","satchel","pin"]
var sky: Clock
var keeper: Story
var shop: Store
var render := false
var desk

func _ready() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/StarfallChecks-"):
		push_error("Use a disposable StarfallChecks- profile.")
		get_tree().quit(2)
		return
	render = "--capture" in OS.get_cmdline_user_args()
	if not render:
		_apprentice()
		_payments()
		_last_receipt()
		_assistants()
		_clock()
		_purse()
		_reverse_walk()
		_recess()
		_restart()
		_check_data()
		_archived()
	room.save_path = temp_path
	add_child(room)
	await frames(8)
	desk = room.desk
	_check_fronts()
	await _tour()
	if not render:
		await _tickets()
		await _retired()
		await _opposite_directions()
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("QUAY failures: ",errors)
	get_tree().quit(int(errors>0))

func _reset(time := NOON) -> void:
	sky = Clock.new()
	sky.seconds = time
	sky.weather_seed = 12334
	keeper = Story.new()
	keeper.coins = 0
	shop = Store.new()

func _do(action: String, item := "", tag := 0) -> bool:
	return shop.act(HOST,keeper,action,item,sky,tag)

func _at(time: int, process := true) -> void:
	sky.day = Store.day(time)
	sky.seconds = time%Store.DAY
	if process:
		shop.advance(sky)

func _stock(qty := 1, action := "manual") -> void:
	keeper.bag[Rings] = qty
	verify(_do("claim") and not _do("claim"),"only one shift claim")
	for i in qty:
		verify(_do("stock",Rings),"restock from Item Box "+str(i+1))
	verify(_do(action),"open "+action)

func _fresh_box(player: Story) -> void:
	player.bag = {}
	for item in FULL:
		player.bag[item] = 1

func _apprentice() -> void:
	_reset()
	verify(not _do("slice") and not _do("lift") and not _do("apple") and not _do("stock",Rings) and not shop.accounts,"no apple or Coin, no stock or account")
	verify(_do("claim") and not _do("manual") and not _do("bell") and not keeper.order.member,"take an empty counter without Coin or a Guild card")
	_fresh_box(keeper)
	keeper.bag.apple = 2
	verify(not _do("slice") and keeper.bag.apple==2,"a full box can’t keep both apple and new stack")
	keeper.bag.apple = 1
	verify(_do("slice") and not _do("slice") and not keeper.bag.has(Fruit),"last ingredient frees its own space in a full box")
	var ready: int = shop.active().ready
	verify(ready-NOON==Ledger.NEW_SECONDS*Clock.SPEED and not _do("lift"),"no instant or premature bag")
	keeper.bag.journal = 1
	_at(ready)
	verify(not _do("lift") and not _do("cancel") and shop.active().ready==ready and not shop.active().made,"a newly filled box leaves either return safe")
	keeper.bag.erase("journal")
	verify(_do("cancel") and not _do("cancel") and keeper.bag.apple==1 and not shop.active().made,"return exactly the original fruit without practice credit")
	keeper.bag.clear()
	keeper.bag.apple = Ledger.PRACTICE+1
	for i in Ledger.PRACTICE:
		verify(_do("slice") and not _do("lift"),"dry from stock")
		_at(shop.active().ready)
		verify(_do("lift") and not _do("lift") and shop.active().made==i+1,"skill counts completed bags once")
	verify(_do("slice") and shop.active().ready-sky.elapsed_seconds()==Ledger.TRAINED_SECONDS*Clock.SPEED,"third bag halves future drying time")
	verify(_do("cancel") and keeper.inventory_action("eat",Rings)!="" and keeper.bag.rings==Ledger.PRACTICE-1,"dried rings really feed a traveller")
	verify(not _do("stock","missing") and not _do("mark",Rings,-1) and not _do("mark",Rings,17),"reject unknown goods and off-board prices")
	verify(_do("stock",Rings) and _do("mark",Rings,22) and _do("manual") and not shop.order,"the packing shed won’t meet an expensive tag")
	verify(not _do("mark",Rings,MSRP) and not _do("stock",Rings) and not _do("take",Rings),"no changes to posted goods while trading")
	verify(_do("close") and _do("finish") and shop.account(HOST).stock.rings==1,"stock stays in the owner’s storage")
	_fresh_box(keeper)
	verify(not _do("take",Rings) and shop.account(HOST).stock.rings==1,"stored goods wait when the box is full")
	keeper.bag.erase("print")
	verify(_do("take",Rings) and not _do("take",Rings) and keeper.bag.rings==1,"off duty stock returned exactly once")

func _payments() -> void:
	_reset()
	_stock(Ledger.CAPACITY)
	var player := Story.new()
	var later := Story.new()
	player.coins = 0
	verify(not _do("buy",Rings) and not shop.act(BUYER,player,"buy",Rings,sky),"keeper and penniless buyer can’t take free goods")
	_fresh_box(player)
	player.coins = Money.START
	verify(not shop.act(BUYER,player,"buy",Rings,sky) and player.coins==Money.START,"buyer can’t pay into a full bag")
	player.bag = {Rings:Story.Goods.STACK_LIMIT}
	verify(not shop.act(BUYER,player,"buy",Rings,sky) and shop.active().stock.rings==Ledger.CAPACITY,"buyer can’t overflow a stack")
	player.bag = {}
	verify(_do("close") and not shop.act(BUYER,player,"buy",Rings,sky) and _do("manual"),"closed sign never sells")
	verify(shop.act(BUYER,player,"buy",Rings,sky) and player.coins==Money.START-MSRP and player.bag.rings==1,"a real purchase settles both sides")
	verify(Ledger.till(shop.active())==MSRP and not keeper.coins and not _do("serve"),"wallet separate until collection")
	keeper.coins = Money.MAXIMUM-3
	verify(_do("collect") and keeper.coins==Money.MAXIMUM and Ledger.till(shop.active())==MSRP-3 and not _do("collect"),"only collect what fits")
	keeper.coins = 0
	verify(_do("collect") and not _do("collect") and keeper.coins==MSRP-3,"collect the remainder once")
	verify(shop.act(BUYER,player,"buy",Rings,sky) and shop.act(BUYER,player,"buy",Rings,sky) and not shop.act(GUEST,later,"buy",Rings,sky),"nothing left for a late buyer")
	verify(player.bag.rings==Ledger.CAPACITY and player.coins==Money.START-Ledger.CAPACITY*MSRP and not later.bag and
		later.coins==Money.START and not shop.active().stock and not shop.order,"stock, purses and order reconcile on last unit")
	verify(_do("collect") and shop.active().log.size()==Ledger.HISTORY and Store.valid(shop.snapshot(),sky.snapshot()),"bounded receipt history and lifetime totals")
	verify(_do("close") and _do("finish") and not shop.public_view().prices,"end the shift without leaking the crate")
	keeper.bag = {"nuts":Ledger.CAPACITY+1}
	for i in Ledger.CAPACITY:
		verify(_do("stock","nuts"),"store trail nuts")
	verify(not _do("stock","nuts") and keeper.bag.nuts==1 and not shop.public_view().stock,"three to a bay with a fourth kept")
	verify(shop.act(BUYER,player,"claim","",sky) and not shop.active().stock and not Ledger.till(shop.active()),"next keeper begins with their own account")
	verify(_do("take","nuts") and keeper.bag.nuts==2 and not shop.active().stock,"first keeper collects during someone else’s shift")

func _last_receipt() -> void:
	# Seed the tail of a very old account with five genuine receipts.
	# Its final transaction can make another sale impossible even though
	# there's a bag left for the neighbour already waiting at the shelf.
	_reset()
	var seller := Ledger.fresh()
	seller.sales = Ledger.LIMIT-Ledger.HISTORY-1
	seller.earned = seller.sales*MSRP
	seller.taken = seller.earned
	for i in Ledger.HISTORY:
		seller.stock[Rings] = 1
		Ledger.sale(seller,NOON,Ledger.BUYER,Ledger.HAND,Rings,MSRP)
	shop.accounts[HOST] = seller
	_stock(2)
	_at(shop.due)
	_at(shop.due)
	var player := Story.new()
	player.coins = MSRP
	verify(Store.valid(shop.snapshot(),sky.snapshot()) and shop.order.stage==Walk.WAIT,
		"valid long-running till before its last receipt")
	verify(shop.act(BUYER,player,"buy",Rings,sky) and player.bag.rings==1 and player.coins==0 and
		seller.sales==Ledger.LIMIT and seller.stock.rings==1,"one space on the books and two bags")
	verify(shop.order.get("stage")==Walk.BACK and not shop.order.paid and not _do("serve"),
		"no pending customer payment beyond the receipt limit")
	verify(Store.valid(shop.snapshot(),sky.snapshot()),"the final receipt still saves with one bag left")
	var damaged := shop.snapshot()
	damaged.accounts.host.sales = Ledger.HISTORY+1
	verify(not Store.valid(damaged,sky.snapshot()),"impossible earnings behind the five recent receipts")

func _assistants() -> void:
	_reset()
	var aide := Story.new()
	keeper.bag = {Rings:1}
	verify(_do("claim") and _do("stock",Rings) and not _do("grant",HOST),"keep a personal key")
	verify(not shop.act(HELPER,aide,"manual","",sky) and _do("grant",HELPER) and not _do("grant",HELPER),"permission belongs to one stable friend")
	verify(shop.act(HELPER,aide,"manual","",sky) and not shop.act(HELPER,aide,"finish","",sky),"a helper can open but cannot give up the shift")
	verify(not str(shop.public_view()).contains(HELPER) and not shop.public_view().has("accounts"),"projection excludes till, crate and keys")
	verify(_do("recall",HELPER) and not shop.act(HELPER,aide,"close","",sky) and not shop.duty(HELPER),"recall takes effect immediately")
	_at(Walk.arrival(shop.order))
	verify(not shop.act(HELPER,aide,"serve","",sky) and _do("grant",HELPER) and shop.act(HELPER,aide,"serve","",sky),"only current permission permits service")
	verify(not _do("serve") and not shop.act(HELPER,aide,"collect","",sky) and shop.active().log[0].clerk==Ledger.AIDE,"one receipt and no assistant withdrawal")
	verify(_do("recall") and not shop.duty(HELPER) and _do("finish"),"recall every key including offline helpers")

func _clock() -> void:
	_reset(Store.OPEN-1)
	keeper.coins = Money.START
	verify(not _do("claim") and not _do("apple"),"the packing shed is off duty before 07:00")
	_at(Store.OPEN)
	_stock()
	verify(shop.order.depart==Store.BREAK and shop.due==Store.BREAK,"08:00 is Willa’s first break")
	_at(shop.due,false)
	verify(not _do("close") and shop.advance(sky) and shop.order.stage==Walk.WALK,"clock transitions settle before new actions")
	_at(shop.due)
	verify(shop.order.stage==Walk.WAIT and not shop.order.paid and shop.due==Walk.arrival(shop.order)+Store.PATIENCE,"wait for service at the shelf")
	_at(shop.due)
	verify(shop.order.stage==Walk.BACK and not shop.order.paid and shop.active().stock.rings==1,"no service means no sale")
	var returned := shop.due
	var retry: int = shop.porter.retry
	_at(returned)
	verify(shop.order.stage==Walk.DUE and shop.due>=retry,"wait before a second trip")
	_at(Store.CLOSE-1)
	verify(not shop.order and not shop.active().sales and shop.porter.calls==2 and shop.sign,"two walks at most per day")
	_at(Store.CLOSE)
	verify(not shop.keeper and not shop.sign and not _do("claim") and shop.due==Store.NEVER,"closing time puts away unsold stock")
	_at(Store.DAY+NOON)
	verify(_do("claim") and _do("bell") and shop.order,"a fresh shift uses existing stock")
	_at(8*Store.DAY+NOON)
	var sales := Ledger.till(shop.account(HOST))
	verify(not shop.keeper and not shop.order and sales==MSRP and shop.purse()==Store.SEED_PURSE-sales and not shop.advance(sky),"a week of clock catch-up settles once and sleeps")
	_reset(Store.LAST-Store.PACK+1)
	_stock()
	verify(not shop.order and shop.due==Store.CLOSE,"no late lunch when the boat is due")
	_reset()
	_stock()
	var fair: int = shop.order.depart
	verify(not shop.order.wet and fair==NOON+Store.PACK,"short walk from the shed in sunshine")
	_reset()
	var found := false
	for seed_number in range(1,100):
		sky.weather_seed = seed_number
		if sky.weather_at(NOON+Store.PACK).y>=Clock.RAIN_THRESHOLD:
			found = true
			break
	# Noon begins at the end of the first-day 10:00 forecast.
	verify(found,"repeatable shower at packing time")
	_stock()
	verify(shop.order.wet and shop.order.depart==fair+Store.SHOWER and Walk.duration(true)>Walk.duration(false),"rain delays packing and slows both legs")
	_at(Walk.arrival(shop.order)-1)
	verify(not _do("serve"),"no service before reaching the shelf")
	_at(shop.due)
	verify(_do("serve") and not _do("serve") and shop.active().sales==1 and not shop.active().stock,"one wet lunch")

func _purse() -> void:
	_reset()
	keeper.coins = Money.START
	keeper.bag = {Rings:5}
	var to_pay := shop.purse()
	for i in 4:
		_at(i*Store.DAY+NOON)
		verify(_do("claim") and _do("stock",Rings) and _do("bell"),"book one lunch each shift")
		_at(i*Store.DAY+Store.CLOSE)
		verify(shop.purse()==to_pay-(i+1)*MSRP and shop.account(HOST).sales==i+1,"honesty payment comes from Willa’s purse")
	verify(not shop.purse(),"no daily purse reset")
	_at(4*Store.DAY+NOON)
	verify(_do("claim") and _do("stock",Rings) and _do("bell") and not shop.order,"empty purse blocks a fifth sale")
	for i in Store.CRATE:
		verify(_do("apple") and shop.apples(floori(sky.elapsed_seconds()))==Store.CRATE-i-1,"buy one unit from the finite allotment")
		verify(shop.order.is_empty()==(shop.purse()<MSRP),"a spent purse needs enough supply payments for the current tag")
	verify(shop.order and not _do("apple") and keeper.bag.apple==Store.CRATE and shop.purse()==Store.CRATE*Store.APPLE_COST,"supply proceeds reopen lunch, never create money")
	_at(4*Store.DAY+Store.CLOSE-1)
	verify(not shop.order and shop.active().sales==5 and shop.active().log[0].clerk==Ledger.BELL,"one further purchase")
	verify(keeper.coins+shop.purse()+Ledger.till(shop.active())==Money.START+to_pay,"Coin conserved across five days")
	_at(5*Store.DAY+NOON)
	verify(shop.apples(floori(sky.elapsed_seconds()))==Store.CRATE and shop.purse()==Store.CRATE*Store.APPLE_COST-MSRP,"a fresh shipment brings no cash")

func _reverse_walk() -> void:
	for fraction in [.05,.46,.94]:
		_reset()
		_stock()
		var duration := Walk.duration(false)
		var at := roundi(duration*fraction)
		_at(shop.order.depart+at)
		var now := floori(sky.elapsed_seconds())
		var position := Walk.metres(shop.order,now)
		var buyer := Story.new()
		if fraction>.5:
			verify(shop.act(BUYER,buyer,"buy",Rings,sky) and buyer.bag.rings==1,"a player can still buy the last bag during the visit")
		else:
			verify(_do("close"),"bring the sign in during the approach")
		verify(shop.order.stage==Walk.BACK and not shop.order.paid and is_equal_approx(position,Walk.metres(shop.order,now)) and
			shop.due-now==at and is_zero_approx(Walk.metres(shop.order,shop.due)),"turn around in place, reverse only walked metres at "+str(fraction))
		verify(Store.valid(shop.snapshot(),sky.snapshot()),"the reversed walk is a valid checkpoint")
		_at(shop.due)
		verify(not shop.order and shop.purse()==Store.SEED_PURSE,"no hidden charge or second body")

func _recess() -> void:
	const HZ := 60.
	for side in [false,true]:
		for returning in [false,true]:
			for wet in [false,true]:
				var pace := Walk.RAIN_PACE if wet else Walk.FAIR_PACE
				var step := Walk.distance*Clock.SPEED/(HZ*Walk.duration(wet))
				var position := Walk.outside_metres+(-1. if returning else 1.)*Walk.SHED_SILL
				var direction := -step if not returning else step
				var continuous := true
				var a := Walk.seen(position,side)
				for i in ceili(Walk.SHED_SILL*2/step):
					position += direction
					var b := Walk.seen(position,side)
					continuous = continuous and a.distance_to(b)<pace/HZ+.001
					a = b
				verify(continuous,"continuous threshold for viewer inside %s returning %s rain %s"%[side,not returning,wet])

func _check_fronts() -> void:
	# A beam can be solid in a picture without having a physics shape.
	# Test each actual piece of the streamed facade before batching.
	const Arch := preload("res://room_3d/architecture.gd")
	const MARGIN := .02
	for shopfront in [true,false]:
		var width := preload("res://room_3d/quay_front.gd").HALF if shopfront else Arch.DOOR_HALF_WIDTH
		var at: Vector3 = Walk.DOOR-Walk.ADDRESS if shopfront else Walk.LOFT-Walk.SHED
		var passage := AABB(at-Vector3(width,0,Arch.PASSAGE_DEPTH),
			Vector3(width*2.,Arch.INSIDE_LINTEL,Arch.PASSAGE_DEPTH)).grow(-MARGIN)
		var model := Node3D.new()
		model.hide()
		add_child(model)
		room.town.promenade.stores._front(model,shopfront)
		var meshes := model.find_children("*","MeshInstance3D",true,false)
		var blocked := 0
		for mesh: MeshInstance3D in meshes:
			var bounds := mesh.global_transform*mesh.get_aabb()
			if passage.intersects(bounds):
				blocked += 1
		var nameplate := Walk.NAME if shopfront else "Packing Shed"
		verify(meshes.size()>0 and not blocked,"%s entrance · %d of %d meshes in the recess"%[nameplate,blocked,meshes.size()])
		model.free()

func _roundtrip(label: String) -> void:
	var copy := Store.new()
	var packet := shop.snapshot()
	var raw: Dictionary = JSON.parse_string(JSON.stringify(packet))
	verify(Store.valid(raw,sky.snapshot()),label+" survives the save boundary")
	copy.restore(raw,sky)
	verify(copy.snapshot()==packet and copy.due==shop.due,label+" restores native integers, same shelf, same next event")
	shop = copy

func _restart() -> void:
	_reset()
	_stock(2,"bell")
	_roundtrip("packing")
	_at(shop.due+50)
	_roundtrip("crossing the quay")
	_at(shop.due)
	_roundtrip("waiting")
	_at(shop.due)
	_roundtrip("paid")
	verify(shop.order.paid and not _do("serve") and _do("collect"),"a paid bag may be collected only once")
	_roundtrip("withdrawn")
	_at(shop.due)
	_roundtrip("back at work")
	verify(not shop.order and _do("close") and _do("bell") and not shop.order and not _do("collect") and shop.active().stock.rings==1,"flipping the sign cannot sell a second lunch")
	_at(shop.until)
	_roundtrip("closed")
	_at(Store.DAY+NOON)
	keeper.bag.apple = 1
	verify(_do("slice"),"private drying job between shifts")
	_roundtrip("drying")
	_at(shop.account(HOST).ready)
	verify(_do("lift") and not _do("lift") and keeper.bag.rings==1,"come back for the saved batch")

func _check_data() -> void:
	_reset()
	_stock()
	_at(shop.due)
	_at(shop.due)
	verify(_do("serve") and Store.valid(shop.snapshot(),sky.snapshot()),"complete first receipt")
	for mutation in [["stock",{"nuts":4}],["made",-1],["helpers",[HOST]],["helpers",["missing"]],
			["prices",{}],["sales",0],["ready",Ledger.LATEST],["earned",.3],["taken",Money.MAXIMUM],["log",[]]]:
		var edited := shop.snapshot()
		edited.accounts.host[mutation[0]] = mutation[1]
		verify(not Store.valid(edited,sky.snapshot()),"reject damaged "+mutation[0])
	for mutation in [["back",null],["stage","lost"],["wet",2],["price",16.2],["paid",false],["depart",0]]:
		var edited := shop.snapshot()
		edited.order[mutation[0]] = mutation[1]
		verify(not Store.valid(edited,sky.snapshot()),"reject damaged visit "+mutation[0])
	for mutation in [["keeper",HELPER],["until",0],["sign",3],["accounts",{}],["order",true],["porter",{}]]:
		var edited := shop.snapshot()
		edited[mutation[0]] = mutation[1]
		verify(not Store.valid(edited,sky.snapshot()),"reject damaged shop "+mutation[0])
	var damaged := shop.snapshot()
	damaged.accounts.host.log[0].amount = 12
	verify(not Store.valid(damaged,sky.snapshot()),"receipt must match till")
	damaged = shop.snapshot()
	damaged.porter.spent = Money.MAXIMUM
	verify(not Store.valid(damaged,sky.snapshot()),"negative purse rejected")
	damaged = shop.snapshot()
	damaged.porter.spent = Store.BUDGET
	verify(not Store.valid(damaged,sky.snapshot()),"a plausible purse still has to agree with the receipt")
	damaged = shop.snapshot()
	damaged.order.clear()
	damaged.porter.served = 0
	damaged.porter.spent = 0
	verify(not Store.valid(damaged,sky.snapshot()),"erasing a visit cannot arrange a second lunch")
	damaged = shop.snapshot()
	damaged.accounts["missing"] = Ledger.fresh()
	verify(not Store.valid(damaged,sky.snapshot()),"no unregistered account")

func _archived() -> void:
	_reset()
	var days := Ledger.HISTORY+3
	for i in days:
		_at(i*Store.DAY+NOON)
		# A supply purchase tops up the finite purse before each lunch.
		keeper.coins = Store.APPLE_COST
		verify(_do("apple") and _do("slice"),"buy one apple from the new crate")
		_at(shop.account(HOST).ready)
		verify(_do("lift") and _do("claim") and _do("stock",Rings) and _do("bell"),"work another shift")
		_at(Walk.arrival(shop.order)+Store.SELF_SERVICE)
		verify(_do("collect") and _do("finish") and Store.valid(shop.snapshot(),sky.snapshot()),"balanced after the history rolls over")
	var rec := shop.account(HOST)
	verify(rec.log.size()==Ledger.HISTORY and rec.lunch_coin==days*MSRP and rec.last_lunch==days,"only recent receipts, exact lifetime spending")
	_roundtrip("eighth-day purse and takings")

func _pose(at: Vector3, yaw := 0., pitch := 23., zoom := 8.) -> void:
	room.actor.position = at
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = PI+yaw
	room.actor.reset_physics_interpolation()
	room.orbit.pitch = deg_to_rad(pitch)
	room.orbit.yaw = yaw
	room.orbit.distance = zoom
	room.orbit.desired_distance = zoom
	room.orbit.pan_time = room.orbit.PAN_TIME
	room.orbit._frame(1.)
	await frames(5)

func _photo(label: String) -> void:
	if render:
		RenderingServer.force_draw(false)
		var img := get_viewport().get_texture().get_image()
		verify(img.save_png("user://"+label+".png")==OK,"saved "+label)

func _tour() -> void:
	room._travel(true,false)
	room.set_view_distance(0,false)
	room.set_camera_assist(false,false)
	room.set_entry_guidance(false,false)
	sky = room.world_time
	sky.weather_seed = 8287
	sky.seconds = 15*Store.HOUR
	room.refresh_weather()
	shop = room.retail.book
	keeper = room.story
	var view = room.retail.view
	var front: Vector3 = Walk.DOOR+Story.Shops.LANDING
	var p := Vector2(front.x,front.z)
	verify(room.atlas.places[Walk.PIN].is_equal_approx(p),"Quay Stores on the actual doorstep")
	await _pose(Walk.DOOR+Vector3.BACK*6.31,-.36,15.,9.65)
	await frames(55)
	_photo("stores")
	await _pose(front)
	verify(room.town.nearest()==Walk.ID and room.town.layout.district(p)=="South Quay" and room._free(front),"the new door keeps its own mat")
	var yaw: float = room.orbit.yaw
	var distance: float = room.orbit.desired_distance
	await through_public_door()
	verify(room.shop_id==Walk.ID and room._free(room.actor.position) and is_equal_approx(room.orbit.yaw,yaw) and is_equal_approx(room.orbit.desired_distance,distance),"manual camera and zoom cross the front door")
	await frames(38)
	for which in ["register","dry","browse"]:
		var centre: Vector3 = Walk.ORIGIN+Walk.POINTS[which]
		var where := centre+Vector3.BACK*1.69
		await _pose(where)
		verify(room.shops.target(room)==which and not room._free(centre) and room._free(where),which+" has a real fixture and a clear approach")
	await _pose(STAND)
	keeper.bag = {"rings":3,"nuts":3,"biscuit":3,"shell":3,"apple":1}
	verify(_do("claim"),"stock the room")
	for item in Ledger.TAGS:
		for i in Ledger.CAPACITY:
			verify(_do("stock",item),"put one "+item+" on the shelf")
	verify(_do("slice") and _do("manual"),"open the fully loaded shop")
	room.retail._publish()
	verify(view.shop.board.text=="OPEN" and room.town.promenade.stores.plaque.text=="OPEN" and view.shop.stock.rings[2].is_visible_in_tree(),"both signs and every bag correspond to posted stock")
	await frames(4)
	_photo("loaded")
	if render:
		await _pose(Walk.ORIGIN+Vector3(.08,0,2.1),.39,21.,7.45)
		_photo("aisle")
		await _pose(Walk.ORIGIN+Vector3(3.08,0,.51),.22,15.,5.6)
		_photo("tags")
		await _pose(STAND)
	room.guild.place(room,keeper,false,Vector3.INF,false,Walk.ID)
	await _pose(Vector3(7.3,0,146.88),.1,16.,10.33)
	await frames(35)
	_at(shop.order.depart+3*Store.MINUTE,false)
	await frames(4)
	verify(view.willa.is_visible_in_tree() and not view.meal.visible and view.willa.position.distance_to(Walk.SHED)<8.,"visible walk out of the packing shed without a parcel")
	_photo("shed")
	var start: int = shop.order.depart
	var end := Walk.arrival(shop.order)
	var initial := Walk.metres(shop.order,sky.elapsed_seconds())
	var clear := true
	for i in 91:
		var point := Walk.point(lerpf(Walk.SHED_SILL+1.,Walk.outside_metres-.91,i/90.))
		clear = clear and room._free(point)
	verify(clear,"clear capsule lane between the two surveyed plots")
	await _pose(Walk.DOOR+Vector3.BACK*130.)
	await frames(8)
	verify(not view.willa.visible and not view.posing and not room.town.promenade.stores.shed_door.door_spill.light_energy,"last local observer gone, no distant posing")
	await _pose(Vector3(7.3,0,146.88),.1,16.,10.33)
	await frames(15)
	verify(view.willa.visible and Walk.metres(shop.order,sky.elapsed_seconds())>initial,"restore at travelled metres with no replay")
	_at(start+floori((end-start)*.51),false)
	await frames(4)
	_photo("walk")
	await _pose(front)
	_at(start+floori((end-start)*Walk.outside_metres/Walk.distance)-22,false)
	await frames(6)
	var entrance: Dictionary = room.town.entries.outside[Walk.ID]
	verify(view.swing>.95 and not room.portal.opening and not room.actor.get_collision_exceptions().has(entrance.gate),"an NPC swing never opens the gate for a player")
	_photo("hinge")
	room.guild.place(room,keeper,true,Vector3.INF,false,Walk.ID)
	await _pose(STAND)
	await frames(41)
	_at(end-40,false)
	await frames(3)
	_photo("caller")
	# Walk the remaining distance at game speed, including a sidestep
	# into a free space. A direct clock jump skips the turn.
	for t in range(end-39,end+1):
		_at(t,false)
		await frames(1)
	await frames(5)
	verify(shop.order.stage==Walk.WAIT and view.willa.is_visible_in_tree() and view.willa.position.distance_to(Walk.ORIGIN+Walk.BROWSE)<.001 and room._free(view.willa.position),"single customer at a clear shelf")
	_photo("ask")
	if not render:
		await _share_aisle()
	verify(_do("serve") and not _do("serve"),"one in-room sale")
	room.retail._publish()
	await frames(13)
	verify(view.meal.is_visible_in_tree() and view.shop.stock.rings[1].is_visible_in_tree() and not view.shop.stock.rings[2].visible,"one visible unit gone, one parcel leaves")
	_photo("paid")
	_at(shop.due,false)
	await frames(6)
	verify(not view.willa.visible and not view.posing and not shop.order and shop.active().sales==1,"back behind the shed door")
	verify(_do("close") and _do("lift") and _do("finish"),"tidy away the shift without losing a batch")
	room.retail._publish()
	verify(not view.shop.stock.rings[0].visible and view.shop.board.text=="CLOSED" and not view.shop.tray.visible,"closed, no stale models")
	room.set_camera_assist(true,false)
	room.set_entry_guidance(true,false)
	room.set_view_distance(2,false)
	await _pose(Walk.ORIGIN+Walk.EXIT+Vector3.FORWARD*1.69,PI,26.,5.43)
	if not render:
		await street_preview(Walk.ID,2)
	await through_public_door()
	verify(room.outside and room._free(room.actor.position) and is_equal_approx(room.orbit.desired_distance,5.43),"high detail, assisted return at original zoom")

func _share_aisle() -> void:
	var view = room.retail.view
	var before := shop.snapshot()
	var at := Walk.ORIGIN+Walk.BROWSE
	var blocked := PackedVector3Array([Walk.LANDING])
	verify(Walk.room_to_pass(Walk.outside_metres,blocked)==-Walk.LANE-Walk.SIDE and
		Walk.room_to_pass(Walk.outside_metres-Walk.SWING,blocked)==0.,"pass on the free side of the sill")
	for dx: float in Walk.BROWSE_STEPS:
		verify(room._free(at+Vector3.RIGHT*dx),"free landing at shelf "+str(dx))
	# Stop at the spot between sill and counter where the straight
	# approach used to pass through a reader. Probe both directions.
	var trip := shop.order.duplicate()
	var at_edge := Walk.ENTRY+Vector3.RIGHT*.11
	for wet in [false,true]:
		trip.wet = wet
		var end := Walk.arrival(trip)
		var stride := Walk.distance/Walk.duration(trip.wet)
		var count := ceili((Walk.distance-Walk.outside_metres+Walk.SWING)/stride)
		for back in [false,true]:
			trip.stage = Walk.BACK if back else Walk.WALK
			trip.back = end if back else 0
			for reader: Vector3 in [Walk.EXIT,Walk.LANDING,Walk.ENTRY,at_edge,Walk.AISLE]:
				room.actor.position = Walk.ORIGIN+reader
				view._hide()
				var nearest := INF
				for i in count+1:
					var t := end+i if back else end-count+i
					view._show(trip,true,t,1./Clock.SPEED)
					if view.willa.visible:
						nearest = minf(nearest,view.willa.position.distance_to(room.actor.position))
				verify(is_finite(nearest) and nearest>2.*room.FOOT_RADIUS,
					"pass a reader at %s   ·   rain %s return %s   ·   %.3f m"%[reader,wet,back,nearest])
	view._hide()
	room.actor.position = STAND
	view.present(0.)
	room.actor.position = at
	var longest := 0.
	for i in 60:
		var was: Vector3 = view.willa.position
		await frames(1)
		longest = maxf(longest,view.willa.position.distance_to(was))
	verify(view.willa.position.distance_to(at)>room.FOOT_RADIUS*2 and longest<=view.SIDE_PACE/60.+.001,
		"give a reader room without snapping across the shelf")
	await _pose(STAND)
	await frames(60)
	verify(view.willa.position.distance_to(at)<.001 and shop.snapshot()==before,
		"return to a clear place without changing the order")

func _click(which: int) -> void:
	var pos: Vector2 = desk.panel.options[which].get_global_rect().get_center()
	for held in [true,false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = held
		button.position = pos
		button.global_position = pos
		get_viewport().push_input(button,true)
		await frames(2)

func _tickets() -> void:
	# Yesterday's lunch has already been bought. Reopen on a new day.
	_at(Store.DAY+NOON,false)
	await frames(6)
	room.guild.place(room,keeper,true,Vector3.INF,false,Walk.ID)
	desk.start(0)
	verify(not desk.pending,"entrance out of till reach")
	await _pose(STAND)
	await press(KEY_E)
	await _click(0)
	verify(desk.panel.page_name=="hours","click through to terms")
	var ticket: int = desk.panel.ticket
	desk.choose(0,ticket+1,0,Vector3i.ZERO)
	verify(not shop.keeper and desk.pending.has(0),"wrong opaque ticket ignored")
	keeper.coins -= 1
	desk.choose(0,ticket,0,Vector3i.ZERO)
	verify(not shop.keeper and not desk.pending,"stale wallet cancels")
	await press(KEY_E)
	await press(KEY_E)
	ticket = desk.panel.ticket
	room.actor.position = Walk.ORIGIN+Walk.ENTRY
	desk.choose(0,ticket,0,Vector3i.ZERO)
	verify(not shop.keeper and not desk.pending,"can’t accept an offer far from the counter")
	await _pose(Walk.ORIGIN+Walk.RACK+Vector3.BACK*1.67)
	await press(KEY_E)
	verify(desk.panel.page_name=="rack","nearby drying rack has its own prompt")
	await _click(1)
	verify(desk.panel.page_name=="produce","physical supply quote by mouse")
	ticket = desk.panel.ticket
	var paid: int = keeper.coins
	var crate: Array = room.town.promenade.stores.fruit
	verify(crate.size()==Store.CRATE and crate.all(func(a):return a.visible),"four fresh apples in the shed window")
	room.save_path = temp_path+"/missing"
	await _click(0)
	verify(room.hud.save_warning.is_visible_in_tree() and desk.panel.is_open() and
		room.hud.save_warning.get_canvas_layer_node().layer>desk.panel.layer,"save warning above a paid stock sheet")
	room.save_path = temp_path
	room._save()
	verify(not room.hud.save_warning.visible,"retry saves the paid apple")
	desk.choose(0,ticket,0,Vector3i.ZERO)
	verify(keeper.coins==paid-Store.APPLE_COST and keeper.bag.apple==1 and shop.porter.supplied==1,"mouse confirmation and duplicate ticket cost one Silver")
	verify(crate.filter(func(a):return a.visible).size()==Store.CRATE-1,"one apple leaves the shed display")
	desk.finish(0)
	await _pose(STAND)
	await press(KEY_E)
	await press(KEY_E)
	await press(KEY_E)
	verify(shop.keeper==HOST,"keyboard accepts a fresh shift")
	desk.finish(0)
	verify(_do("manual") and not shop.order.is_empty(),"reopen the old stock next day")
	if not shop.order:
		return
	room.retail._publish()
	_at(Walk.arrival(shop.order),false)
	await frames(5)
	await press(KEY_E)
	await press(KEY_E)
	verify(desk.panel.page_name=="order","order readable before timeout")
	ticket = desk.panel.ticket
	_at(shop.due,false)
	await frames(2)
	desk.choose(0,ticket,0,Vector3i.ZERO)
	verify(shop.active().sales==1 and shop.active().stock.rings==2 and not desk.pending,"an expired order can’t sell")
	_at(shop.due,false)
	await frames(5)
	verify(shop.order.get("stage")==Walk.DUE and not room.retail.view.willa.visible and not room.retail.view.posing,
		"a booked retry leaves the first visitor behind the shed door")

func _retired() -> void:
	await _pose(STAND)
	var recorded := shop.snapshot()
	room._save()
	room._save()
	var old := Story.new()
	old.restore(temp_path)
	verify(not old.save_locked and not old.recovered and old.shop_id==Walk.ID and old.bag==keeper.bag and old.coins==keeper.coins,"valid solo store checkpoint")
	var copy := Store.new()
	copy.restore(old.saved_wares,sky)
	verify(recorded==copy.snapshot(),"closing a world does not advance a trip or drying tray")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(temp_path))
	data.wares.accounts.host.log[0].amount *= 2
	var file := FileAccess.open(temp_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var other := Story.new()
	other.restore(temp_path)
	verify(other.recovered and not other.save_locked and other.saved_wares==old.saved_wares and other.coins==keeper.coins,"damaged till rolls back wallet, visitor and goods together")
	_at(2*Store.DAY+Store.OPEN,false)
	await frames(3)
	verify(room.town.promenade.stores.fruit.all(func(a):return a.visible) and shop.porter.supplied==1,"fresh daily crate without new money")

# Put the next visit at the door just as the player reaches it. Exercise
# the real latch, movement and advancing world clock through both swings.
func _opposite_directions() -> void:
	const LEAD := 40 # World seconds to walk from the mat at 60 Hz.
	room._solo_running = false
	_at(2*Store.DAY+NOON)
	if not (_do("claim") and _do("manual") and shop.order):
		verify(false,"start the crossing shift")
		return
	var view = room.retail.view
	var duration := Walk.duration(shop.order.wet)
	var crossing := roundi(duration*Walk.outside_metres/Walk.distance)
	room.set_entry_guidance(false,false)
	for street in [false,true]:
		var at: Vector3 = Walk.DOOR if street else Walk.ORIGIN+Walk.EXIT
		var normal := Vector3.BACK if street else Vector3.FORWARD
		await _pose(at+normal*1.65,0. if street else PI)
		var gate = (room.town.entries.outside if street else room.town.entries.inside)[Walk.ID].gate
		for side in [-1,1]:
			var q: Vector3 = at+Vector3.RIGHT*side*Walk.LANE
			verify(not room._free(q) and room._free(q+normal),"both leaves gated, clear approach "+str(q))
		var when: int = shop.order.back+duration-crossing if street else shop.order.depart+crossing
		_at(when-LEAD)
		room.retail._publish()
		await press(KEY_E)
		await frames(DOOR_TICKS)
		verify(room.portal.opening and room.actor.get_collision_exceptions().has(gate),"own latch admits the player")
		var nearest := INF
		var witness := false
		room._solo_running = true
		Input.action_press(&"move_up")
		for tick in 90:
			await frames(1)
			if room.outside!=street:
				break
			if view.willa.visible:
				nearest = minf(nearest,view.willa.position.distance_to(room.actor.position))
				if room.actor.position.distance_to(at)<.4 and absf(view.willa.position.z-at.z)<.4:
					witness = true
		Input.action_release(&"move_up")
		room._solo_running = false
		await frames(CLOSE_TICKS)
		verify(witness and nearest>2.*room.FOOT_RADIUS and room.outside!=street,
			"cross the open doors in opposite directions   ·   %.2f m"%nearest)
		verify(not room.actor.get_collision_exceptions().has(gate) and room._free(room.actor.position),
			"leave the gate behind on a clear landing")
		if not street:
			_at(Walk.arrival(shop.order))
			_at(shop.due)
			room.retail._publish()
	verify(shop.active().sales==1 and shop.active().stock.rings==2,"passing at the door never authorises a sale")
