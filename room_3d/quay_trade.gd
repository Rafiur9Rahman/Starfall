extends RefCounted
## One counter for solo play and the host. Only the host can read stock
## records, turn a quote into a receipt or schedule a neighbour's walk.
const Store := preload("res://room_3d/quay_store.gd")
const Ledger := Store.Ledger
const Walk := Store.Walk
const Money := Store.Money
const Goods := Store.Goods
const Cards := preload("res://room_3d/quay_cards.gd")
const COUNTERS := ["register","browse","dry"]
var book := Store.new()
var view := preload("res://room_3d/quay_view.gd").new()
var game
var desk

func build(room) -> void:
	game = room
	desk = room.desk

func restore(data: Dictionary) -> void:
	book.restore(data,game.world_time)
	view.refresh(counter("host"),false)

func revision(_id: String) -> int:
	return book.version

func at_counter(body) -> bool:
	return body.shop_id==Walk.ID and game.shops.target(body) in COUNTERS

func counter(key: String) -> Dictionary:
	var result := book.public_view()
	result.ready = book.accounts.get(key,{}).get("ready",0)
	result.on_duty = book.duty(key)
	result.mine = book.keeper==key
	return result

func _publish(only := -1) -> void:
	if only<=0:
		view.refresh(counter("host"))
	if desk.networked():
		game.party.send_wares(only)

func advance() -> void:
	if not desk.authority() or game.world_time.elapsed_seconds()<book.due:
		return
	var old := book.version
	if book.advance(game.world_time):
		_publish()
		# Departures and arrivals need no disk writes. Transactions and
		# closing time settle the complete ledger alongside the bags.
		if old!=book.version:
			desk.persist(0)

func present(delta: float) -> void:
	view.present(delta)

func door() -> String:
	if view.data.sign:
		return "Quay Stores   ·   Open for trade"
	return "Enter Quay Stores   ·   "+("Off duty" if view.data.occupied else "Work or shop")

func guide() -> Array:
	var note := "Dry fruit on the left   ·   Take a shift at the till"
	if view.data.occupied:
		note = "Set your prices and open the sign" if view.data.mine else "Dry fruit or collect your stock"
	if view.data.sign:
		note = "Serve at the till   ·   See the shelf on the right" if view.data.on_duty else "Shop from the shelf on the right"
	return [Walk.NAME,note,Walk.ORIGIN+Walk.DESK]

func prompt(key: String) -> String:
	if not key:
		return ""
	var state: Dictionary = view.data
	if key=="dry":
		return "Drying rack"+("   ·   Bag ready" if state.ready and game.world_time.elapsed_seconds()>=state.ready else "   ·   Make apple rings")
	if state.on_duty and state.order.get("stage")==Walk.WAIT:
		return "Serve Willa   ·   "+Money.amount(state.order.price)
	if key=="browse":
		return "Stock & prices" if state.mine else "Browse the shelf"
	if state.ready and game.world_time.elapsed_seconds()>=state.ready:
		return "Till   ·   Your apple rings are ready"
	if state.occupied and not state.on_duty:
		return "Till   ·   Shop or collect" if state.sign else "Till   ·   Check hours or collect"
	return "Till   ·   "+("Run the store" if state.occupied else "Take a shift")

func act(user: Dictionary, action: String, arg: String, _cell: Vector3i) -> void:
	var n: int = user.n
	var key: String = user.key
	var station: String = game.shops.target(user.body)
	if action=="root" and arg!="desk":
		if station=="dry":
			action = "rack"
		elif station=="browse" and not (book.duty(key) and book.order.get("stage")==Walk.WAIT):
			action = "stockroom" if book.keeper==key else "shelf" if book.sign else "root"
	if action in Cards.PAGES:
		Cards.new().show(self,user,action,arg)
		return
	# Recheck the specific invitation or customer shown on the slip.
	if action in ["grant","recall"] and arg and (not desk.networked() or not game.party.progress.present(arg)):
		desk.finish(n,"Your friend left. Their key didn’t change.")
		return
	if action=="serve" and book.order.get("depart",-1)!=int(arg):
		desk.finish(n,"That visit has ended")
		return
	var item := arg.get_slice(":",0)
	var price := int(arg.get_slice(":",1)) if action=="mark" else 0
	var before := book.version
	if not book.act(key,user.story,action,item,game.world_time,price):
		desk.finish(n,"No change   ·   Check the shift, Item Box or price")
		return
	_publish(n if book.version==before else -1)
	desk.persist(n)
	var note := ""
	var next := ""
	match action:
		"claim":
			note = "The counter’s yours until 19:00. Dry an apple or put goods out."
			next = "root"
		"finish":
			note = "Shift handed back   ·   Your goods and till are safe"
		"manual","bell":
			note = "Shop open   ·   "+Cards.visit(book,game.world_time)
		"close":
			note = "Shop closed   ·   Your stock stays here"
			next = "root"
		"serve":
			note = "Willa   ·   One bag sold for "+Money.amount(book.order.price)
		"apple":
			note = "One orchard apple   ·   −"+Money.amount(Store.APPLE_COST)
			next = "rack"
		"slice":
			note = "Drying   ·   Come back at "+Store.stamp(book.account(key).ready)
		"lift":
			note = "Apple rings in your Item Box   ·   Ready to stock or eat"
			next = "root"
		"cancel":
			note = "Apple returned to your Item Box"
			next = "rack"
		"stock","take","mark":
			note = {"stock":"One set aside","take":"One returned to your Item Box","mark":"Tag changed"}[action]
			next = "item"
		"buy":
			note = "Bought "+Goods.ITEMS[item].name.to_lower()+"   ·   −"+Money.amount(book.active().prices[item])
		"grant","recall":
			next = "helpers"
			note = "Spare key granted" if action=="grant" else "Keys updated"
		"collect":
			next = "till"
			note = Money.change(book.account(key).log[0].amount)+" to your wallet"
	if next:
		Cards.new().show(self,user,next,item,note)
	else:
		desk.finish(n,note)
