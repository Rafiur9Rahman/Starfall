extends "res://room_3d/town_check.gd"
## At the minimum supported canvas, lay out actual Godot controls. Mirror
## four customers without sockets to exercise every header and button.
const Doors := preload("res://room_3d/cottage_cards.gd")
const Cards := preload("res://room_3d/quay_cards.gd")
const Look := preload("res://room_3d/character_look.gd")
const Money := Cards.Money
const Ledger := Cards.Ledger
const Store := Cards.Store
const NAMES := ["host","second","third","fourth"]
const TERMS := Rect2(172,246,412,266)
const FOOT := Rect2(146,580,840,58)
const OPTION_EDGE := 1135.
const MAX_ROWS := 7
var desk := Desk.new()
var screen
var total := 0
var tallest := 0.
var widest := 0.

class Desk:
	var users := []
	var panel
	var serial := 0

	func networked() -> bool:
		return true
	func players() -> Array:
		return range(users.size())
	func customer(n: int) -> Dictionary:
		return users[n]
	func offer(_user: Dictionary, page: Dictionary, rows: Array, _back := "") -> void:
		serial += 1
		page.ticket = serial
		page.rows = []
		for row in rows:
			page.rows.append([row[0],row.size()<3 or row[2]])
		panel.present(page)

func _ready() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	room.save_path = temp_path
	add_child(room)
	await frames(6)
	room.setup_menu(false)
	screen = room.desk.panel
	desk.panel = screen
	await _party_hud()
	var nameplate := "W".repeat(Look.MAX_NAME)
	for n in NAMES.size():
		var body := {outside=true,look={name=nameplate}}
		desk.users.append({n=n,key=NAMES[n],body=body,id="primrose",story=Story.new()})
	await _cottages()
	await _shop()
	screen.present({})
	await finish_audio_check()
	print("Checked ",total," sheets at 1280x720, max terms height ",tallest,", widest button ",widest)
	print("TERMS failures: ",errors)
	get_tree().quit(int(errors>0))

func _party_hud() -> void:
	# The old online indicator sat directly over Fullness and the hunger
	# countdown. Check live canvas rectangles, including the four-seat case.
	var menu = room.party.menu
	var hud = room.hud
	var satiety: int = room.story.satiety
	room.party._resume()
	for seat in menu.CAPACITY:
		menu.set_party(seat,menu.CAPACITY,seat==0)
		room.story.satiety = 0 if seat%2 else Story.Meals.CAP
		hud.set_wallet(Money.MAXIMUM if seat>=2 else Money.START)
		await frames(3)
		var chip: Rect2 = menu._chip.get_global_rect()
		var meter: Rect2 = hud.food.get_global_rect()
		var wallet: Rect2 = hud.wallet.get_global_rect()
		verify(menu._chip.is_visible_in_tree() and hud.food.is_visible_in_tree() and hud.wallet.is_visible_in_tree()
			and get_viewport().get_visible_rect().encloses(chip) and not chip.intersects(wallet)
			and not chip.intersects(meter) and not chip.intersects(hud.top.get_global_rect()),
			"party badge clear of directions, wallet and needs for P%d"%(seat+1))
	menu.clear_party()
	verify(not menu._chip.is_visible_in_tree(),"no party badge after leaving")
	room.story.satiety = satiety
	hud.set_wallet(room.story.coins)

func _cottages() -> void:
	var home := {game=room,desk=desk,book=Doors.Book.new(),ROLE=room.housing.ROLE}
	var owner := desk.customer(0)
	for wallet in [0,Money.START,Money.MAXIMUM,99999999]:
		owner.story.coins = wallet
		for args in [["root",""],["quote","rent"],["quote","buy"]]:
			await _card(home,owner,args)
	home.book.claim(owner.key,owner.id,owner.story,1,false)
	var customer := Ledger.fresh()
	customer.stock.rings = 1
	Ledger.sale(customer,Store.BREAK,Ledger.CUSTOMER,Ledger.HAND,"rings",Store.BUDGET)
	room.retail.book.accounts.host = customer
	for n in range(1,3):
		home.book.invite(owner.key,owner.id,NAMES[n],n)
	owner.body.outside = false
	for args in [["root",""],["pieces",""],["quote","buy"],["quote","books"],["friends",""],["key","third"],["mantel",""],["checkout",""]]:
		await _card(home,owner,args)
	await _card(home,owner,["willa",""])
	for thing in Doors.Book.KEEPSAKES:
		home.book.records.host.display = thing
		await _card(home,owner,["mantel",""])
		await _card(home,owner,["root",""])
	for n in range(1,3):
		var guest := desk.customer(n)
		guest.body.outside = false
		await _card(home,guest,["root",""])
		verify(not screen.options.any(func(b):return "Willa" in b.text),"the note is private even with a lent key")
		if n==2:
			await _card(home,guest,["pieces",""])
	home.book.pack(owner.id)
	owner.body.outside = true
	await _card(home,owner,["root",""])

func _shop() -> void:
	var store := Store.new()
	var shop := {game=room,desk=desk,book=store}
	var sky = room.world_time
	var owner := desk.customer(0)
	owner.story.coins = Money.MAXIMUM
	owner.story.bag = {apple=3}
	for args in [["root",""],["hours",""],["rack",""],["produce",""]]:
		await _card(shop,owner,args)
	store.keeper = owner.key
	var rec := Ledger.fresh()
	store.accounts[owner.key] = rec
	rec.helpers = [NAMES[1]]
	rec.made = Ledger.LIMIT-1
	rec.ready = floori(sky.elapsed_seconds())+Ledger.dry_time(rec)
	for item in Ledger.TAGS:
		rec.stock[item] = Ledger.CAPACITY
	for args in [["rack",""],["stop",""],["sign",""],["helpers",""],["key","second"],["key","third"],["recall_all",""],["stockroom",""],["handback",""]]:
		await _card(shop,owner,args)
	for item in Ledger.TAGS:
		await _card(shop,owner,["item",item])
		await _card(shop,owner,["price",item])
	store.sign = Store.ATTENDED
	store.order = {stage=Cards.Walk.WAIT,price=Store.BUDGET,depart=Store.BREAK}
	for n in 3:
		var user := desk.customer(n)
		await _card(shop,user,["root",""])
		if n<2:
			await _card(shop,user,["order",""])
		if n>0:
			await _card(shop,user,["shelf",""])
			for item in Ledger.TAGS:
				await _card(shop,user,["quote",item])
	# A traveller pays directly. Willa can pay in person or at the
	# honesty bell. Check the wording for each kind of sale.
	for item in Ledger.TAGS:
		await _receipt(shop,owner,Ledger.BUYER,Ledger.HAND,item,"traveller")
	var service := {Ledger.HAND:"You served",Ledger.AIDE:"helper",Ledger.BELL:"honesty bell"}
	for clerk in service:
		await _receipt(shop,owner,Ledger.CUSTOMER,clerk,Ledger.RINGS,service[clerk])
	store.accounts[owner.key] = rec
	owner.story.coins = 0
	rec.sales = Ledger.LIMIT
	rec.earned = Money.MAXIMUM
	rec.taken = Money.MAXIMUM-1
	for i in Ledger.HISTORY:
		rec.log.append({time=Store.BREAK,source=Ledger.DRAW,amount=Money.MAXIMUM,item="",left=1,clerk=Ledger.HAND})
	for args in [["till",""],["receipt","0"],["transfer",""]]:
		await _card(shop,owner,args)
	rec.taken = 0
	await _card(shop,owner,["transfer",""])

func _receipt(shop: Dictionary, owner: Dictionary, buyer: String, clerk: String, item: String, service: String) -> void:
	var till := Ledger.fresh()
	shop.book.accounts[owner.key] = till
	till.stock[item] = 1
	var amount: int = till.prices[item]
	Ledger.sale(till,Store.BREAK,buyer,clerk,item,amount)
	await _card(shop,owner,["receipt","0"])
	var line := ""
	for node in screen.page.get_children():
		if node is Label:
			line += node.text
	verify(service in line and Ledger.Goods.ITEMS[item].name in line and "× 1" in line
			and Money.amount(amount) in line and Money.short(amount) in line,
			"receipt, service and payment for "+item+" · "+service)

func _card(provider: Dictionary, user: Dictionary, args: Array) -> void:
	room.story.coins = user.story.coins
	if provider.book is Store:
		Cards.new().show(provider,user,args[0],args[1])
	else:
		Doors.new().show(provider,user,args[0],args[1])
	await frames(2)
	total += 1
	var focus := get_viewport().gui_get_focus_owner()
	var fits: bool = focus in screen.options and not focus.disabled and screen.options.size()<=MAX_ROWS+1
	for node in screen.page.get_children():
		if node is Label and node.visible and node.text:
			if node.autowrap_mode!=TextServer.AUTOWRAP_OFF:
				var bounds := TERMS if node.position==TERMS.position else FOOT
				var height: float = node.get_minimum_size().y
				if bounds==TERMS:
					tallest = maxf(tallest,height)
				fits = fits and height<=bounds.size.y
			else:
				var font: Font = node.get_theme_font("font")
				var width := font.get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,node.get_theme_font_size("font_size")).x
				fits = fits and width+node.position.x<=1155. and (node.position.y!=200 or width<=414.) and (node.position.y!=105 or width<=700.)
		if node is Button:
			var min_width: float = node.get_minimum_size().x
			widest = maxf(widest,min_width)
			fits = fits and min_width+node.position.x<=OPTION_EDGE and node.position.y<=590.
	verify(fits,"focus, labels and choices fit on "+str(args)+" for "+user.key)
