extends "controller_home.gd"
## No seeded items, contacts, teleports or clock edits. All actions use
## the same controller as the title-to-Clover route. Launch twice.
const Shop := preload("res://room_3d/quay_store.gd")
const Way := Shop.Walk
const Books := Shop.Ledger
const COUNTER := Way.ORIGIN+Way.DESK+Vector3(-.12,0,1.86)
const PRICE := 18
const APPLE_STAND := Vector2(2.65,-3.65)
const DRY_TICKS := 60*(Books.NEW_SECONDS+1)
const WAIT_FOR_WILLA := 60*130
const TRAY := "Drying rack"

func _profile() -> String:
	const PROFILE := "/Starfall Quay Stores playtest"
	if OS.get_user_data_dir().replace("\\","/").ends_with(PROFILE):
		return PROFILE
	return "/Oracle Inc"

func _play(resume: bool) -> void:
	await _solo(resume)
	if failures:
		return
	if resume:
		await _collect_trade()
		return
	if not await _inn() or not await _to(APPLE_STAND):
		return
	var before: int = scene.story.coins
	await _button(ACT)
	if not _test(scene.story.bag.get("apple")==1 and scene.story.coins==before and not scene.story.order.member,"gather one free orchard apple without a Guild card"):
		return
	if not await _pin_town(Way.PIN):
		return
	var zoom: float = scene.orbit.desired_distance
	if not await _through(Way.ID) or not _test(is_equal_approx(zoom,scene.orbit.desired_distance),"keep the street zoom on entering the store"):
		return
	await _tick(EQUIP_TICKS)
	if not await _indoor(COUNTER):
		return
	var shop: Shop = scene.retail.book
	if not await _learn(shop,before) or not await _fill(shop):
		return
	if not await _wait_for_customer(shop):
		return
	await _tick(EQUIP_TICKS)
	if not await _sale(shop,before):
		return
	await _button(ACT)
	if not _page("root") or not await _select("Close the sign") or not _test(not shop.sign,"close the sign and keep earnings in the till"):
		return
	await _button(BACK)
	await _tick(EQUIP_TICKS)
	for key in [START,DOWN,DOWN]:
		await _button(key)
	if not _test(_focus()=="Main menu","pause and save by the counter"):
		return
	await _button(ACT)
	await _tick(FINISH_TICKS)
	_test(current_scene!=null and not current_scene._solo_running and "Continue Saved Game" in _focus(),"reopen at the shop on launch two")

func _learn(shop: Shop, before: int) -> bool:
	await _button(ACT)
	if not _page("root") or not await _select("Take this shift") or not _page("hours"):
		return false
	await _button(BACK)
	if not _test(not shop.keeper and not shop.accounts,"B leaves the shift available"):
		return false
	if not await _select("Take this shift") or not await _select("Take the counter") or not _page("root"):
		return false
	if not _test(shop.keeper=="host" and scene.story.coins==before,"a free first shift"):
		return false
	if not await _select(TRAY) or not await _select("Willa’s apples") or not _page("produce"):
		return false
	await _button(BACK)
	if not _test(scene.story.coins==before and shop.purse()==Shop.SEED_PURSE and scene.story.bag.apple==1,"back out of an apple purchase without paying"):
		return false
	if not await _select("Slice & dry"):
		return false
	if not _test(not scene.story.bag.has("apple") and shop.active().ready and not scene.desk.panel.is_open(),"leave one apple in the real drying rack"):
		return false
	await _tick(DRY_TICKS)
	if not _test(scene.retail.view.ready and scene.retail.view.shop.tray.is_visible_in_tree(),"visible dried fruit"):
		return false
	await _button(ACT)
	if not await _select(TRAY) or not await _select("Bag apple rings"):
		return false
	return _test(scene.story.bag.get("rings")==1 and shop.active().made==1 and not shop.active().ready,"one batch, one bag, one step in the trade")

func _fill(shop: Shop) -> bool:
	if not await _select("My stock") or not await _select("Apple rings") or not await _select("Stock one"):
		return false
	if not _test(not scene.story.bag.has("rings") and shop.active().stock.get("rings")==1 and scene.retail.view.shop.stock.rings[0].is_visible_in_tree(),"one physical bag on the shelf"):
		return false
	if not await _select("Set price") or not _page("price") or not await _select(Books.Money.amount(PRICE)):
		return false
	if not _test(shop.active().prices.rings==PRICE and Books.Money.short(PRICE) in scene.retail.view.shop.tags.rings.text,"visible tag uses the keeper’s quote"):
		return false
	await _button(BACK)
	await _button(BACK)
	if not _page("root") or not await _select("Open the sign") or not _page("sign"):
		return false
	if not await _select("Serve in person"):
		return false
	return _test(shop.sign==Shop.ATTENDED and shop.order.get("stage")==Way.DUE and scene.retail.view.shop.board.text=="OPEN","wait for the packing shed break")

func _wait_for_customer(shop: Shop) -> bool:
	var visitor = scene.retail.view.willa
	var last := Vector3.INF
	var steps := 0
	var hinge := false
	for i in WAIT_FOR_WILLA:
		await _tick(1)
		if scene.retail.view.swing>.99:
			hinge = true
		if visitor.is_visible_in_tree():
			if last.is_finite() and visitor.position.distance_to(last)>.06:
				return _test(false,"customer jumped in the shop")
			steps += 1
			last = visitor.position
		if shop.order.get("stage")==Way.WAIT and steps:
			break
	return _test(steps>90 and hinge and last.distance_to(Way.ORIGIN+Way.BROWSE)<.055,"Willa walks inside past the hinge to the shelf   ·   "+str(steps)+" steps")

func _sale(shop: Shop, before: int) -> bool:
	var purse := shop.purse()
	await _button(ACT)
	if not _page("root") or not await _select("Serve Willa") or not _page("order"):
		return false
	await _button(BACK)
	if not _test(shop.purse()==purse and not Books.till(shop.active()),"read her order without selling"):
		return false
	if not await _select("Serve Willa") or not _page("order"):
		return false
	await _button(ACT)
	await _tick(TAP_PAUSE)
	if not _test(shop.order.get("paid",false) and scene.retail.view.meal.is_visible_in_tree() and
			not scene.retail.view.shop.stock.rings[0].visible,"the last bag goes home in Willa’s hand"):
		return false
	return _test(shop.purse()==purse-PRICE and Books.till(shop.active())==PRICE and scene.story.coins==before,"Willa pays the till, wallet unchanged")

func _collect_trade() -> void:
	var shop: Shop = scene.retail.book
	var wallet: int = scene.story.coins
	if not _test(scene.shop_id==Way.ID and scene._free(scene.actor.position) and shop.keeper=="host" and
			not shop.sign and not shop.active().stock and Books.till(shop.active())==PRICE and
			shop.active().made==1 and shop.active().sales==1,"Continue at the closed shop, with one sale"):
		return
	await _button(ACT)
	if not await _select("My till") or not await _select("Willa") or not _page("receipt"):
		return
	await _button(BACK)
	if not await _select("Take earnings") or not _page("transfer"):
		return
	await _button(BACK)
	if not _test(Books.till(shop.active())==PRICE and scene.story.coins==wallet,"B leaves the till alone"):
		return
	if not await _select("Take earnings") or not await _select("Take   ·"):
		return
	if not _test(not Books.till(shop.active()) and scene.story.coins==wallet+PRICE and shop.active().log.size()==2,"collect the exact proceeds once"):
		return
	await _button(BACK)
	if not await _select("End shift") or not await _select("Hand back") or not _test(not shop.keeper,"leave the counter free"):
		return
	if not await _indoor(Way.ORIGIN+Way.ENTRY) or not await _indoor(Way.ORIGIN+Way.EXIT+Vector3.FORWARD*EXIT_GAP):
		return
	if await _through(Way.ID):
		if _test(scene.outside and scene.story.coins==wallet+PRICE and not scene.story.bag.has("rings"),"back outside with the same wallet and no loose stock"):
			await _walk_home(shop)

func _walk_home(shop: Shop) -> void:
	await _tick(EQUIP_TICKS)
	if not await _pin_town(ROW):
		return
	var balance: int = scene.story.coins
	await _button(ACT)
	if not _page("root") or not await _select("Rent") or not _page("quote"):
		return
	await _button(ACT)
	if not _test(scene.story.coins==balance-Deeds.RENT,"take a lease after work") or not await _through(HOME):
		return
	await _tick(EQUIP_TICKS)
	var before := shop.snapshot()
	await _button(EDIT)
	for i in 2:
		if not _page("root") or not await _select("A note from Willa") or not _page("willa"):
			return
		await _tick(TAP_PAUSE)
		await _button(BACK)
	await _button(BACK)
	_test(not scene.desk.panel.is_open() and shop.snapshot()==before and scene.story.coins==balance-Deeds.RENT,
		"read Willa’s note twice at Clover without another sale or payment")
