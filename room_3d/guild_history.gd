extends RefCounted
## The same personal dossier is available at every branch. The head of the
## register is a lifetime total, the pages below it a rolling journal.
const Offers := preload("res://room_3d/guild_offers.gd")
const Standing := Offers.Standing
const R := Offers.Orders
const Money := Offers.Money
const Escort := Offers.Escort
const B := Offers.Butcher

static func _card(game) -> Dictionary:
	var order = game.story.order
	var r := Offers.make("rank","Your standing","Personal record","rank","Adventurers’ Guild   /   Eight towns","")
	var points := Standing.seals(order)
	var grade := Standing.grade(order)
	r.seal = grade
	r.caption = "Guild card"
	r.price = "%d seals"%points if order.member else "Visitor"
	r.title = "Guild standing"
	r.status = Standing.progress(order)
	r.label = "Show totals"
	r.jump = 1
	r.tip = "F     E     D     C     B     A     S     SS     ·     Each promotion saves %d Copper at the butcher."%Standing.REBATE
	r.body = "Local orders earn 2 seals. A shortage or a traveller’s report earns 3. Earn 4 for Bess’s tin or a walk and 5 for the coach."
	r.progress = 1.
	if grade+1<Standing.SEALS.size():
		r.progress = inverse_lerp(Standing.SEALS[grade],Standing.SEALS[grade+1],points)
	if order.member:
		var total := Standing.total(order)
		r.title = Standing.title(order)+"   ·   "+str(total)+(" job" if total==1 else " jobs")
		r.by = game.look.name+"   /   "+Standing.registration(order)
		r.tip = "Butcher’s fee   "+Money.amount(Standing.fee(order))+". Every promotion saves "+Money.amount(Standing.REBATE)+"."
		if grade==Standing.RANKS.size()-1:
			r.tip = "You’ve earned the Guild’s highest seal. Every office now dresses your game for free."
	else:
		r.status = "One card and one rank for the entire Guild."
		r.label = "View membership"
		r.jump = -1
	return r

static func _totals(order) -> Dictionary:
	var count:Dictionary = order.book.totals
	var r := Offers.make("history","Service record","Lifetime totals","journal","Guild archives   /   Awards and trade","")
	r.body = "Town and bakery work    %d    ·    Orders    %d\nShortages    %d    ·    Enquiries    %d\nWalks    %d    ·    Coach runs    %d"%[
			Standing.local(order)+int(Standing.credited(order)),count.get("orders",0),
			count.get("shortages",0),count.get("search",0),count.get("walk",0),count.get("coach",0)]
	r.status = "Sales    %d     ·     Butchery    %d     ·     Collections    %d"%[count.get("sales",0),count.get("cuts",0),count.get("parcels",0)]
	r.price = "%d seals"%Standing.seals(order)
	r.tip = "The pages below show your latest %d transactions and earlier town work. Buying and selling earn no seals."%Offers.Record.HISTORY
	r.footer = "Promotion thresholds   ·   "+"    ".join(_thresholds())
	r.label = "Show card"
	r.jump = 0
	return r

static func _thresholds() -> PackedStringArray:
	var result := PackedStringArray()
	for i in Standing.RANKS.size():
		result.append(Standing.RANKS[i]+str(Standing.SEALS[i]))
	return result

static func _receipt(row:Array,index:int) -> Dictionary:
	var id:String = row[1]
	var title := ""
	var icon := ""
	var note := ""
	var points := 0
	var status := "Paid in full"
	if id.begins_with(Escort.POST):
		var who := id.trim_prefix(Escort.POST)
		var job:Dictionary = R.Plan.JOBS[who]
		title = Escort.title(who)
		icon = "coach_wheel" if who==Escort.COACH else "satchel"
		points = Standing.WEIGHTS.coach if who==Escort.COACH else Standing.WEIGHTS.walk
		note = "Safe passage from "+job.from+" to "+job.to+". "+who.capitalize()+" checked in with you there."
		if who==Escort.KEEPER:
			note = "You kept watch on the way to Fern Hollow and brought Fenn home to Mossbell."
	elif B.known(id):
		title = B.title(id)
		var mask := B.split_id(id)
		if mask:
			var cut := B.divide(mask)
			var gross := 0
			for key in cut.sold:
				gross += int(cut.sold[key])*B.price(key)
			note = "Kept   ·   "+B.summary(cut.keep)+"\nSold   ·   "+B.summary(cut.sold)+"\nSale   "+Money.short(gross)+"   ·   Fee   "+Money.short(gross-int(row[3]))
			icon = B.WHOLE
		elif id==B.COLLECT:
			note = "A parcel or part of one was collected. Check the Monster desk for any balance still held."
			icon = "satchel"
			status = "No collection fee"
		else:
			icon = id.trim_prefix(B.SALE)
			note = "The Guild purchased one "+R.Goods.ITEMS[icon].name.to_lower()+"."
	else:
		title = R.title(id)
		points = R.merit(id)
		if id in R.NOTES:
			var job:Dictionary = R.NOTES[id]
			icon = job.item
			note = "%s received %d × %s."%[job.maker,job.qty,R.Goods.ITEMS[icon].name]
		else:
			icon = "journal"
			note = R.LETTERS[id][1]+" heard from "+id.capitalize()+" thanks to you."
	var r := Offers.make("entry"+str(index),title,"Day %d"%row[0],icon,"Day %d   /   %s Guild"%[row[0],row[2]],note)
	r.price = Money.change(row[3]) if row[3] else "No charge"
	r.status = status+"   ·   "+r.price
	r.tip = "%d seals credited to your card."%points if points else "Trade entry   ·   Standing unchanged"
	r.footer = "Personal receipt   ·   Honoured at all eight offices"
	r.label = "Filed"
	return r

static func rows(game) -> Array:
	var order = game.story.order
	var list := [_card(game),_totals(order)]
	if not order.member:
		return list
	for i in order.book.recent.size():
		list.append(_receipt(order.book.recent[i],i))
	if Standing.credited(order):
		var tin = order.tin
		list.append(_town(tin.TITLE,"satchel",tin.receipt(),Standing.BLUE))
	if order.signed_sheet==order.PAID or order.owed():
		list.append(_town(order.TITLE,"apple",order.status(),R.STAMPS))
	for id in order.contracts.receipts:
		var job:Dictionary = order.contracts.JOBS[id]
		list.append(_town(job.title,job.icon,job.after,R.STAMPS))
	return list

static func _town(title:String,icon:String,line:String,points:int) -> Dictionary:
	var r := Offers.make(title,title,"Town work",icon,"Guild archive   /   Standing carried forward",line)
	r.price = "%d seals"%points
	r.status = "Credited to your card"
	r.tip = "This work counts at every branch."
	r.label = "Filed"
	r.footer = "Recorded once per character"
	return r
