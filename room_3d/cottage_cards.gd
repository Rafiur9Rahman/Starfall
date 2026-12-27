extends RefCounted
## Host-side wording and enabled actions for the latch and cottage book.
## The client never supplies a cost, owner, friend key or furniture type.
const Book := preload("res://room_3d/cottage_book.gd")
const Plan := Book.Plan
const Money := Book.Money
const Goods := Book.Goods
const Shops := preload("res://room_3d/shop_catalog.gd")
const PAGES := ["root","pieces","quote","edit","friends","key","mantel","checkout","willa"]
const TERMS := "No automatic charges. The inn keeps its own key and breakfast rules."
var home
var user: Dictionary
var role: int
var record: Dictionary
var page: Dictionary
var rows := []
var back := "root"

func show(controller, visitor: Dictionary, action: String, arg: String, note := "") -> void:
	home = controller
	user = visitor
	role = home.book.access(user.key,user.id)
	if role:
		record = home.book.records[home.book.tenants[user.id]]
	else:
		record = home.book.records.get(user.key,{})
	page = {name=action,title=Shops.NAMES[user.id],section="SOUTH QUAY    /    CLOVER ROW",
			sub=home.ROLE[role],line="",foot=""}
	match action:
		"root":
			back = ""
			if user.body.outside:
				_latch()
			else:
				_book()
		"quote":
			_quote(arg)
		"pieces":
			_pieces()
		"edit":
			_edit(arg)
		"friends":
			_friends()
		"key":
			_key(arg)
		"mantel":
			_mantel()
		"willa":
			_note()
		"checkout":
			page.sub = "Return your cottage key?"
			page.line = "Your things go into storage. Visitors leave and spare keys stop working. Any rent paid still counts towards a home. There’s no cash refund."
			rows.append(["End lease and pack everything","pack"])
	if note:
		page.foot = note
	home.desk.offer(user,page,rows,back)

func _deadline() -> String:
	return "11 am on Day %d"%(home.game.world_time.day+Book.NIGHTS)

func _latch() -> void:
	var own: Dictionary = home.book.records.get(user.key,{})
	if own and not own.id and own.display:
		rows.append(["Collect packed "+Goods.ITEMS[own.display].name.to_lower(),"take",Goods.can_add(user.story,own.display)])
		page.foot = "Your packed keepsake is safe." if Goods.can_add(user.story,own.display) else "Make space in your Item Box to reclaim your keepsake."
	if role:
		page.sub = "Your key fits" if role==Book.OWNER else "You have a visitor key"
		page.line = "Use A or E to open the door and walk through. Open the cottage book inside with X or F."
		return
	if home.book.tenants.has(user.id):
		page.line = "This home is taken. The key holder can invite you from the cottage book."
		return
	if own and own.id:
		page.line = "You already have a place on this row. Look for "+Shops.NAMES[own.id]+"."
		return
	var left: int = home.book.price(user.key)
	var credit := Book.PRICE-left
	page.sub = "A place of your own"
	page.line = "A bed, fire, table and two chairs. Private until you lend a key.\n\nRent to "+_deadline()+". All rent goes towards purchase.\n\nPrice   "+Money.amount(Book.PRICE)+"\nRent paid   "+Money.short(credit)
	if not page.foot:
		page.foot = TERMS
	if left>Book.RENT:
		rows.append(["Rent for two nights    ·    "+Money.short(Book.RENT),"quote rent"])
	rows.append(["Buy the cottage    ·    "+Money.short(left),"quote buy"])

func _book() -> void:
	var lease: bool = record.until!=0
	var owner := role==Book.OWNER
	page.sub = home.ROLE[role]+"   ·   Clover Row"
	if owner:
		page.sub = "Your lease   ·   Clover Row" if lease else "Your cottage"
	page.line = "Rented until 11 am on Day %d.\nRent credit   %s"%[record.until,Money.short(record.credit)] if lease else "Owned outright. The fire is yours to keep lit."
	if not owner:
		page.line = "Your key lets you visit and use a chair."
		if role==Book.HELP:
			page.line += " You can also arrange the furniture. Only the owner may spend Coin or change the mantel."
	page.line += "\n\nOn the mantel   ·   "+(Goods.ITEMS[record.display].name if record.display else "Nothing yet")
	if role>=Book.HELP:
		rows.append(["Arrange furniture","pieces"])
	if owner:
		rows.append(["Mantel & keepsakes","mantel"])
		if lease:
			rows.append(["Buy this home    ·    "+Money.short(home.book.price(user.key)),"quote buy"])
		if home.desk.networked():
			rows.append(["Friends & keys    ·    %d lent"%record.guests.size(),"friends"])
		if lease:
			rows.append(["End lease early","checkout"])
		if home.game.retail.book.accounts.get(user.key,{}).get("last_lunch",0):
			rows.append(["A note from Willa","willa"])
		page.foot = "A / E by your bed to rest. The town clock keeps running."
	else:
		page.foot = "The householder keeps the bed and belongings."

func _note() -> void:
	# A private keepsake of the keeper's last real sale. Reading has
	# no side effects, even if an old visitor tries the note again.
	var shop = home.game.retail.book
	var sales: Dictionary = shop.accounts.get(user.key,{})
	if role!=Book.OWNER or user.body.outside or not sales.get("last_lunch",0):
		return
	page.sub = "From the packing shed   ·   Day %d"%sales.last_lunch
	page.icon = "rings"
	page.line = "Those rings fit in the little pocket next to my spanner. One hand on the tiller, the other on lunch. Try that with a whole apple.\n\nThanks, neighbour.\nWilla"
	page.foot = "My till at Quay Stores   ·   "+Money.short(shop.Ledger.till(sales))

func _quote(arg: String) -> void:
	var cost: int
	var terms: String
	match arg:
		"rent":
			cost = Book.RENT
			page.sub = "Rent until "+_deadline()
			terms = "All rent counts towards purchase. Your things go into storage at checkout. No automatic renewal."
		"buy":
			cost = home.book.price(user.key)
			page.sub = "Buy outright"
			terms = "Includes "+Money.short(Book.PRICE-cost)+" rent credit. Permanent, with no more bills. One home per person."
		_:
			cost = Plan.PIECES[arg].price
			page.sub = "Buy the "+Plan.PIECES[arg].name.to_lower()
			back = "pieces"
			terms = "Delivered to your cottage storage. You keep it even if the lease ends."
	var wallet: int = user.story.coins
	page.line = terms+"\n\nPrice     "+Money.amount(cost)+"\nWallet   "+Money.short(wallet)+"\n"+Money.after(wallet,cost)
	page.confirm = true
	page.foot = "Check the amount. Back leaves your Coin untouched." if wallet>=cost else "Need Coin? Gather shells on the shore and sell them at Ink & Quill."
	rows.append(["Confirm payment    ·    "+Money.short(cost),("pay " if arg in ["rent","buy"] else "order ")+arg,wallet>=cost])

func _pieces() -> void:
	page.sub = "Furnishings"
	page.line = "Choose a piece to try it on the floor.\n\nMove in half-metre steps, turn it or put it away. Keep the centre aisle and bedside clear.\n\nUndo reverses the last placement or storage change."
	for id in Plan.PIECES:
		var item: Dictionary = Plan.PIECES[id]
		if id in record.pieces:
			rows.append([item.name+"    ·    "+("Move or store" if record.layout.has(id) else "Place from storage"),"edit "+id])
		elif role==Book.OWNER:
			rows.append([item.name+"    ·    Buy for "+Money.short(item.price),"quote "+id])
	rows.append(["Undo last change","undo",not record.previous.is_empty()])

func _edit(arg: String) -> void:
	back = "pieces"
	var cell: Array = record.layout.get(arg,Plan.SUGGEST.get(arg,Plan.FIRST.get(arg)))
	page.edit = arg
	page.id = user.id
	page.layout = record.layout.duplicate(true)
	page.cell = Vector3i(cell[0],cell[1],cell[2])
	rows = [["Place","place "+arg],["Store","store "+arg,record.layout.has(arg)]]

func _friends() -> void:
	page.sub = "Lend a spare key"
	page.line = "Visitors can come in and sit down. Helpers can also arrange furniture. They can’t spend your Coin or take your possessions.\n\nKeys follow a friend between visits, even if they change seats."
	for n in home.desk.players():
		if n!=user.n:
			var other: Dictionary = home.desk.customer(n)
			rows.append(["P%d   ·   %s   ·   %s"%[n+1,other.body.look.name,home.ROLE[home.book.access(other.key,user.id)]],"key "+other.key])
	rows.append(["Recall every spare key    ·    Includes offline friends","lock",not record.guests.is_empty()])

func _key(arg: String) -> void:
	back = "friends"
	for n in home.desk.players():
		var other: Dictionary = home.desk.customer(n)
		if other.key==arg:
			var access: int = home.book.access(arg,user.id)
			page.sub = "P%d   ·   %s"%[n+1,other.body.look.name]
			page.line = "This friend’s access is set to "+home.ROLE[access].to_lower()+". Taking the key back ends their visit now."
			rows.append(["Visitor    ·    Come in and sit","visit "+arg,access!=Book.VISIT])
			rows.append(["Helper    ·    Arrange furniture too","help "+arg,access!=Book.HELP])
			rows.append(["Take back the key","revoke "+arg,access!=Book.PRIVATE])
			return
	page.line = "Your friend has left."

func _mantel() -> void:
	page.sub = "Something to remember"
	if record.display:
		page.line = "Your "+Goods.ITEMS[record.display].name.to_lower()+" is here. Take it down to put it back in your Item Box."
		page.icon = record.display
		rows.append(["Return to Item Box","take",Goods.can_add(user.story,record.display)])
		page.foot = "If the box is full, it stays here safely."
		return
	page.line = "Bring a flower print from Skyglass Studio, a fallen Moonbell or a keepsake from the Underways.\n\nOne item leaves your Item Box to stand here. Only you can take it down."
	for item in Book.KEEPSAKES:
		rows.append(["Display "+Goods.ITEMS[item].name.to_lower(),"hang "+item,Goods.available(user.story,item)>0])
