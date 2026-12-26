extends RefCounted
## Merit is a view of verified completions. Older players keep their work
## even though their receipts predate the Guild journal. There is no
## second writable score to credit again after a reconnect or a new job.
const R := preload("res://room_3d/regional_orders.gd")
const Butcher := preload("res://room_3d/guild_butcher.gd")
const RANKS := ["F","E","D","C","B","A","S","SS"]
const SEALS := [0,4,12,25,45,72,112,160]
const COLOURS := ["cc8555","5cae85","43aaaf","649bd5","8871d6","d95d58","dc963e","ffcd67"]
const REBATE := 2
const BLUE := 4
const WEIGHTS := {"orders":R.STAMPS,"shortages":R.COMMISSION,"search":R.SAFETY,"walk":4,"coach":5}

static func credited(order) -> bool:
	return order.tin.paid or order.tin.amount_due()>0

static func local(order) -> int:
	return order.contracts.receipts.size()+int(order.signed_sheet==order.PAID or order.owed())

static func total(order) -> int:
	var count := local(order)+int(credited(order))
	for category in WEIGHTS:
		count += int(order.book.totals.get(category,0))
	return count

static func seals(order) -> int:
	var earned := local(order)*R.STAMPS+BLUE*int(credited(order))
	for category in WEIGHTS:
		earned += int(order.book.totals.get(category,0))*int(WEIGHTS[category])
	return earned

static func grade(order) -> int:
	if not order.member:
		return 0
	var n := seals(order)
	var rank := 0
	while rank+1<SEALS.size() and n>=SEALS[rank+1]:
		rank += 1
	return rank

static func title(order) -> String:
	return "Rank "+RANKS[grade(order)] if order.member else "Visitor"

static func fee(order) -> int:
	return maxi(0,Butcher.FEE-grade(order)*REBATE)

static func progress(order) -> String:
	var rank := grade(order)
	var n := seals(order)
	if rank+1==SEALS.size():
		return "%d seals   ·   Highest standing"%n
	return "%d / %d seals   ·   Next rank %s"%[n,SEALS[rank+1],RANKS[rank+1]]

static func promoted(order,before:int,message:String) -> String:
	if before<grade(order):
		return "Promoted to "+title(order)+"   ·   "+message
	return message

static func registration(order) -> String:
	var day:int = order.book.admitted
	return "Member since Day %d"%day if day>0 else "Lifetime member"

static func greet(order) -> String:
	var book = order.book
	var line := "Good to see you, "+title(order)+". "
	if book.counter.held:
		return line+"Your parcel’s safe with us. Ask at the Monster desk in any town."
	if book.escort.ready:
		return line+"We heard from "+book.escort.who.capitalize()+". Pick up your fee under Escorts."
	if book.work:
		return line+"How’s the request going? Your card has directions. Every Guild knows your name."
	var count := total(order)
	if count>0:
		var work := "Your first job is on the books. " if count==1 else "That’s %d jobs across the region. "%count
		return line+work+progress(order)+"."
	return "Your card is good in all eight towns. Open the Guild desk at the board for requests, escorts and prices."
