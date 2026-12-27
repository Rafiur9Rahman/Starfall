extends RefCounted
## Price tags and permissions stay on the host. For each visit to a page,
## send only its current text, button states and a one-use counter ticket.
const Store := preload("res://room_3d/quay_store.gd")
const Ledger := Store.Ledger
const Walk := Store.Walk
const Money := Store.Money
const Goods := Store.Goods
const RINGS := Ledger.RINGS
const APPLE := Ledger.APPLE
const PAGES := ["root","hours","sign","handback","order","shelf","quote","stockroom","item","price",
	"rack","produce","stop","till","receipt","transfer","helpers","key","recall_all"]
const DESK := "root desk"
const HOURS := "07:00–19:00"
const ORDER := "One bag for the boat. The apples get bruised before we’re past the harbour."
const PRIVATE := "Your goods, drying tray and earnings stay here between shifts."
var counter
var book: Store
var user: Dictionary
var record: Dictionary
var now: int
var mine: bool
var page: Dictionary
var rows := []
var back := DESK

func show(controller, visitor: Dictionary, action: String, arg: String, note := "") -> void:
	counter = controller
	book = controller.book
	user = visitor
	mine = book.keeper==user.key
	record = book.account(user.key)
	now = floori(controller.game.world_time.elapsed_seconds())
	page = {name=action,title=Walk.NAME,section="SOUTH QUAY    /    GENERAL STORE",sub="",line="",foot=""}
	match action:
		"root":
			_root()
		"hours":
			_hours()
		"sign":
			_sign()
		"handback":
			page.sub = "Give up the counter?"
			page.line = "The sign comes down. Another keeper can take this shift right away. Your own goods and Coin stay in storage. Your helper keys still work on your next shift."
			rows.append(["Hand back the shift","finish",mine])
		"order":
			_order()
		"shelf":
			_shelf()
		"quote":
			_purchase(arg)
		"stockroom":
			_stock()
		"item":
			_item(arg)
		"price":
			_tags(arg)
		"rack":
			_rack()
		"produce":
			_purchase(APPLE)
		"stop":
			back = "rack"
			page.sub = "Lift the tray early?"
			page.line = "Keep the apple and lose this batch’s drying time. It stays safe on the rack if the Item Box is full."
			rows.append(["Take back my apple","cancel",Goods.can_add(user.story,APPLE)])
		"till":
			_till()
		"receipt":
			_receipt(int(arg))
		"transfer":
			_transfer()
		"helpers":
			_helpers()
		"key":
			_key(arg)
		"recall_all":
			back = "helpers"
			page.sub = "Recall all helper keys?"
			page.line = "Everyone loses permission to open the sign or serve for you, including friends who are away."
			rows.append(["Recall every key","recall"])
	if note:
		page.foot = note
	counter.desk.offer(user,page,rows,back)

static func visit(store: Store, sky) -> String:
	var v := store.order
	var time := floori(sky.elapsed_seconds())
	if store.porter.served==Store.day(time):
		return "Willa has today’s lunch."
	if v:
		match v.stage:
			Walk.DUE:
				return "Willa sets off at "+Store.stamp(v.depart)+(" after the rain delay." if v.wet else ".")
			Walk.WALK:
				return "Willa is on her way from the shed."
			Walk.WAIT:
				return "Willa is here for apple rings."
			Walk.BACK:
				return "Willa is heading home."
	if not store.active().get("stock",{}).has(RINGS):
		return "Willa looks for apple rings."
	if store.active().prices[RINGS]>mini(store.BUDGET,store.purse()):
		return "Willa can’t afford that tag."
	if store.sign:
		return "Willa’s finished her rounds today."
	return "Willa buys up to "+Money.short(mini(Store.BUDGET,store.purse()))+"."

func _root() -> void:
	back = ""
	var duty := book.duty(user.key)
	var ready: bool = record.ready and now>=record.ready
	var waiting: bool = book.order.get("stage")==Walk.WAIT
	page.sub = "Your shift" if mine else "Helping out" if duty else "A neighbour’s shift" if book.keeper else "The counter is free"
	page.line = "Trading hours   "+HOURS+"\n"
	if book.keeper:
		var status: String = ["Closed","At the counter","Honesty bell"][book.sign]
		page.line += "Sign   "+status+"    ·    Stock   "+str(Ledger.count(book.active()))+"\n\n"+visit(book,counter.game.world_time)
	else:
		page.line += "\nDry an apple, stock the shelf and turn the sign. The counter is free to use. You need no Guild card."
	page.line += "\n\nMy till   "+Money.short(Ledger.till(record))+"\nWallet   "+Money.short(user.story.coins)
	if duty and waiting:
		rows.append(["Serve Willa   ·   Apple rings","order"])
	if not book.keeper:
		rows.append(["Take this shift   ·   Free","hours",Store.working(now)])
	elif duty:
		if book.sign:
			rows.append(["Close the sign","close"])
		else:
			rows.append(["Open the sign…","sign"])
	if not mine and book.sign:
		rows.append(["Buy from the shelf","shelf"])
	rows.append(["Drying rack"+("   ·   Ready" if ready else "   ·   Make apple rings"),"rack"])
	rows.append(["My stock & prices","stockroom"])
	rows.append(["My till & receipts","till"])
	if counter.desk.networked():
		rows.append(["My helper keys","helpers"])
	if mine:
		rows.append(["End shift…","handback"])
	page.foot = PRIVATE
	if not Store.working(now):
		page.foot = "Trading resumes at 07:00. You can still dry fruit and collect your things."
	elif duty and book.order and not waiting:
		page.foot = "Step back to watch for Willa. Use the till again when she reaches the shelf."

func _hours() -> void:
	page.sub = "Keep the shop until 19:00"
	page.line = "There’s no rent. You set the prices and keep the sales. Start with an apple at the drying rack, then stock your shelf.\n\nHand the shift back early or let the sign close at 19:00."
	page.foot = PRIVATE
	rows.append(["Take the counter   ·   Free","claim",not book.keeper and Store.working(now)])

func _sign() -> void:
	var stocked := Ledger.count(book.active())>0
	page.sub = "How will you sell?"
	page.line = "Counter   ·   Serve Willa yourself when she arrives. She’ll wait up to 45 minutes by the town clock.\n\nHonesty bell   ·   Leave the store to run itself. She pays at the bell after nine minutes."
	page.foot = "Friends can buy either way. Close the sign before changing stock or tags."
	if not stocked:
		page.foot = "Add something from My stock & prices first."
	rows.append(["Open   ·   Serve in person","manual",stocked])
	rows.append(["Open   ·   Honesty bell","bell",stocked])

func _order() -> void:
	page.sub = "Willa   ·   Packing shed"
	page.icon = RINGS
	if book.order.get("stage")!=Walk.WAIT:
		page.line = "Willa has left the counter."
		return
	var v := book.order
	var price: int = v.price
	page.line = "“"+ORDER+"”\n\nApple rings   × 1\nShe pays   "+Money.amount(price)+"\nInto "+("your" if mine else "the keeper’s")+" till   +"+Money.short(price)
	page.confirm = true
	rows.append(["Serve Willa   ·   "+Money.short(price),"serve "+str(v.depart)])

func _shelf() -> void:
	page.sub = "On the shelf"
	page.line = "Pick a tag to see the price for one. The goods go straight to your Item Box.\n\nWallet   "+Money.amount(user.story.coins)
	var other := book.active()
	if not book.sign or mine:
		page.line = "Closed for shopping."
		return
	for id in Ledger.TAGS:
		if other.stock.has(id):
			rows.append(["%s   × %d   ·   %s"%[Goods.ITEMS[id].name,other.stock[id],Money.short(other.prices[id])],"quote "+id])
	if not rows:
		page.line = "Everything has sold."

func _purchase(id: String) -> void:
	var fruit := id==APPLE
	back = "rack" if fruit else "shelf"
	var price: int = Store.APPLE_COST if fruit else book.active().prices[id]
	var qty: int = book.apples(now) if fruit else book.active().stock.get(id,0)
	var fits := Goods.can_add(user.story,id)
	var ready: bool = (Store.working(now) if fruit else book.sign and not mine) and qty>0
	page.sub = "Willa’s crate" if fruit else "Buy from this keeper?"
	page.icon = id
	page.line = Goods.ITEMS[id].name+"   × 1\nPrice   "+Money.amount(price)+"\nWallet   "+Money.short(user.story.coins)+"\n"+Money.after(user.story.coins,price)
	page.line += "\n\nAvailable   × "+str(qty)
	if fruit:
		page.line += "\nWilla puts this Coin towards lunch.\nHer purse   "+Money.short(book.purse())+"   →   "+Money.short(book.purse()+price)
	page.foot = "Clear a space in your Item Box." if not fits else "Only the displayed price comes out of your wallet."
	page.confirm = true
	rows.append(["Pay   ·   "+Money.short(price),"apple" if fruit else "buy "+id,ready and fits and user.story.coins>=price])

func _stock() -> void:
	page.sub = "Your shelf" if mine else "Private storage"
	page.line = "Stock up to three of each item. Set a tag for one. Only your shift puts your goods on show.\n\nWilla buys one bag of apple rings a day, up to "+Money.amount(Store.BUDGET)+"."
	for id in Ledger.TAGS:
		rows.append(["%s   × %d   ·   %s"%[Goods.ITEMS[id].name,record.stock.get(id,0),Money.short(record.prices[id])],"item "+id])
	page.foot = "Close the sign to change stock or tags." if mine and book.sign else "Goods stay here if your Item Box is full."

func _item(id: String) -> void:
	back = "stockroom"
	var count: int = record.stock.get(id,0)
	var qty := Goods.available(user.story,id)
	var open: bool = mine and book.sign
	var fits := Goods.can_add(user.story,id)
	page.sub = Goods.ITEMS[id].name
	page.icon = id
	page.line = "My Item Box   × %d\nSet aside   %d of %d\nTag   %s"%[qty,count,Ledger.CAPACITY,Money.amount(record.prices[id])]
	if id==RINGS:
		page.line += "\n\nWilla’s purse   "+Money.short(book.purse())+"\nLunch limit   "+Money.short(Store.BUDGET)
		page.foot = "Make a bag at the drying rack with one orchard apple."
	if count and not fits:
		page.foot = "The Item Box is full. Your goods can wait here."
	if open:
		page.foot = "Close the sign to change stock or tags."
	rows.append(["Stock one from Item Box","stock "+id,not open and qty and count<Ledger.CAPACITY])
	rows.append(["Set price…","price "+id,not open])
	rows.append(["Return one to Item Box","take "+id,not open and count and fits])

func _tags(id: String) -> void:
	back = "item "+id
	page.sub = "Set a price for one"
	page.icon = id
	page.line = Goods.ITEMS[id].name+"\nCurrent tag   "+Money.amount(record.prices[id])
	if id==RINGS:
		page.line += "\n\nWilla can spend up to "+Money.short(mini(book.purse(),Store.BUDGET))+" today. Your friends can pay any tag."
	for price in Ledger.TAGS[id]:
		var chosen: bool = record.prices[id]==price
		rows.append([Money.amount(price)+("   ·   Current" if chosen else ""),"mark "+id+":"+str(price),not chosen])

func _rack() -> void:
	page.sub = "Fruit drying   ·   "+("Practised" if record.made>=Ledger.PRACTICE else "Learning")
	page.icon = RINGS
	var fits := Goods.can_add(user.story,RINGS)
	var ready: bool = record.ready and now>=record.ready
	if record.ready:
		page.line = "One apple on the rack.\nReady at "+Store.stamp(record.ready)+"   ·   Now "+Store.stamp(now)
		page.line += "\n\nBag the rings to finish this batch." if ready else "\n\nFeel free to step away. The tray will wait for you."
		rows.append(["Bag apple rings   ·   To Item Box","lift",ready and fits])
		if not ready:
			rows.append(["Check the tray","rack"])
		rows.append(["Cancel batch…","stop",Goods.can_add(user.story,APPLE)])
		if ready and not fits:
			page.foot = "The Item Box is full. Your bag of rings can wait here."
	else:
		var has_apple := Goods.available(user.story,APPLE)>0
		var space := Goods.can_add(user.story,RINGS,[APPLE])
		var seconds := Ledger.dry_time(record)/int(Store.Clock.SPEED)
		page.line = "One apple makes one bag of rings.\nDrying time   %d seconds\nApples in box   × %d"%[seconds,Goods.available(user.story,APPLE)]
		page.line += "\n\nBags made   %d"%record.made
		if record.made<Ledger.PRACTICE:
			page.line += "\nMake %d to halve the drying time."%Ledger.PRACTICE
		rows.append(["Slice & dry one apple","slice",has_apple and space])
		if has_apple and not space:
			page.foot = "Make room in your Item Box for the dried fruit."
	if not page.foot:
		page.foot = "Free apples near Clover Cottage or the Sleeping Stag. Willa sells a few during shop hours."
	rows.append(["Willa’s apples   × %d   ·   %s each"%[book.apples(now),Money.short(Store.APPLE_COST)],"produce",Store.working(now) and book.apples(now)>0])

func _till() -> void:
	var amount := Ledger.till(record)
	page.sub = "My till   ·   "+Money.short(amount)
	page.line = "Sales   %d\nEarned   %s\nCollected   %s\n\nWallet   %s"%[record.sales,Money.short(record.earned),Money.short(record.taken),Money.short(user.story.coins)]
	page.foot = "Check any of your last five entries. The full totals include earlier shifts."
	rows.append(["Take earnings…","transfer",amount>0 and user.story.coins<Money.MAXIMUM])
	for i in record.log.size():
		var r: Dictionary = record.log[i]
		var change := Money.short(r.amount) if r.source==Ledger.DRAW else "+"+Money.short(r.amount)
		rows.append(["%s   ·   %s   ·   %s"%[Store.stamp(r.time),r.source,change],"receipt "+str(i)])

func _receipt(index: int) -> void:
	back = "till"
	var row: Dictionary = record.log[index]
	page.sub = "Day %d   ·   %s"%[Store.day(row.time),Store.stamp(row.time)]
	if row.source==Ledger.DRAW:
		page.line = "You collected "+Money.amount(row.amount)+" from the till."
		page.icon = "coin"
	else:
		if row.source==Ledger.BUYER:
			page.line = "A traveller paid at the counter."
		elif row.clerk==Ledger.BELL:
			page.line = "Willa paid at the honesty bell."
		elif row.clerk==Ledger.AIDE:
			page.line = "Your helper served Willa."
		else:
			page.line = "You served Willa."
		page.line += "\n\n"+Goods.ITEMS[row.item].name+"   × 1\nPaid   "+Money.amount(row.amount)
		page.icon = row.item
	page.line += "\n\nTill after   "+Money.short(row.left)
	page.foot = "In my till now   ·   "+Money.short(Ledger.till(record))

func _transfer() -> void:
	back = "till"
	var amount := mini(Ledger.till(record),Money.MAXIMUM-user.story.coins)
	page.sub = "Take earnings?"
	page.line = "Till   "+Money.short(Ledger.till(record))+"\nTo collect   "+Money.short(amount)
	page.line += "\n\nWallet   "+Money.short(user.story.coins)+"\nWallet after   "+Money.short(user.story.coins+amount)
	page.line += "\nTill after   "+Money.short(Ledger.till(record)-amount)
	page.confirm = true
	rows.append(["Take   ·   "+Money.short(amount),"collect",amount>0])

func _helpers() -> void:
	page.sub = "My helper keys"
	page.line = "Helpers can open and close the sign and serve Willa. Only you can set tags, move your stock, take earnings or give up your shift.\n\nKeys last across shifts until recalled."
	for n in counter.desk.players():
		if n!=user.n:
			var other: Dictionary = counter.desk.customer(n)
			rows.append(["P%d   ·   %s   ·   %s"%[n+1,other.body.look.name,"Helper" if other.key in record.helpers else "Friend"],"key "+other.key])
	rows.append(["Recall all keys…","recall_all",not record.helpers.is_empty()])

func _key(id: String) -> void:
	back = "helpers"
	for n in counter.desk.players():
		var other: Dictionary = counter.desk.customer(n)
		if other.key==id and other.key!=user.key:
			var granted: bool = id in record.helpers
			page.sub = "P%d   ·   %s"%[n+1,other.body.look.name]
			page.line = "Recall their key? They won’t be able to serve or turn your sign." if granted else "Let this friend work the counter on your shifts? Your stockroom and till stay private."
			if granted:
				rows.append(["Recall this key","recall "+id])
			else:
				rows.append(["Give a helper key","grant "+id,record.helpers.size()<Ledger.HELPERS])
			return
	page.line = "Your friend has left."
