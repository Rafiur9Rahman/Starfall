extends RefCounted
## Descriptions never transfer goods. Dispatch rechecks the ticket against
## the player, counter and current day when the answer arrives.
const Record := preload("res://room_3d/guild_record.gd")
const Standing := Record.Standing
const Orders := Record.Orders
const Goods := Record.Goods
const Plan := Record.Plan
const Money := Plan.Money

static func make(key:String,title:String,section:String,icon:String,by:String,body:String) -> Dictionary:
	return {key=key,title=title,section=section,icon=icon,by=by,body=body,
		price="",status="",tip="",label="",action="",pin="",at=Vector2.INF,options=[],confirm=false}

static func status(game,id:String) -> String:
	var book = game.story.order.book
	if int(book.filled.get(id,0))==game.world_time.day:
		return "Settled today"
	if id in Orders.NOTES and Orders.stocked(game,Orders.NOTES[id]):
		return "In stock"
	return ""

static func mark(r:Dictionary,title:String,at:=Vector2.INF) -> void:
	r.pin = title
	r.at = at

static func city_pin(game,city:String) -> Vector2:
	return game.atlas.places[Orders.pin(city)]

static func closest(game,first:String,other:String) -> String:
	var pos:Vector2 = game.atlas.location(game)
	var a := city_pin(game,first)
	var b := city_pin(game,other)
	return first if pos.distance_squared_to(a)<pos.distance_squared_to(b) else other

static func result(game,city:String,id:String) -> Dictionary:
	var s = game.story
	var book:Record = s.order.book
	var day:int = game.world_time.day
	var item:bool = id in Orders.NOTES
	var job:Dictionary = Orders.NOTES[id] if item else Plan.JOBS[id]
	var r:Dictionary
	var ready := false
	var mine := book.work==id
	if item:
		r = make(id,job.title,Orders.kind(id),job.item,job.maker,job.text)
		var stocked_up:bool = Goods.available(s,job.item)>=job.qty
		ready = stocked_up and job.city==city
		var target := Orders.pin(job.city)
		r.tip = "Bring to "+target
		if stocked_up:
			mark(r,target)
		elif job.item in Goods.GATHERABLE:
			var point:Vector2 = game.forage.picking_point(job.item,game.atlas.places[job.find],game.atlas.routes)
			mark(r,Goods.ITEMS[job.item].name,point)
			r.tip = "%s   ·   Gather again after %d s.\nBring to %s."%[job.find,game.forage.COOLDOWN_SECONDS,target]
		else:
			mark(r,job.find)
			r.tip += "   ·   Buy at "+job.find
	else:
		var note:Array = Orders.LETTERS[id]
		r = make(id,note[0],Orders.kind(id),"journal",note[1]+"  /  "+job.to,note[2])
		r.tip = "%s to %s   ·   Leaves about %s"%[job.from,job.to,Plan.stamp(job.leave*Plan.H)]
		ready = mine and book.witness and Orders.through(id,city)
		if book.witness and mine:
			mark(r,Orders.pin(closest(game,job.from,job.to)))
			r.tip = "Return to the office in "+job.from+" or "+job.to+"."
		else:
			var start:bool = game.world_time.hour()<job.leave
			mark(r,id.capitalize()+("’s departure" if start else "’s stop"),Orders.meeting(id,start))
			r.tip += "   ·   Ask in person"
	r.price = Money.amount(Orders.reward(id))
	r.status = book.progress(s,id)
	var reason := status(game,id)
	if reason:
		r.section = reason
		r.status = reason
		r.tip = "Another notice may open tomorrow. You keep any items you gathered."
		r.pin = ""
	if not s.order.member:
		r.label = "Get a Guild card"
	elif mine:
		r.section = "On your card"
		if ready and not reason:
			r.action = book.slip("give",id,day)
			r.label = "Hand in goods" if item else "Report safe"
			r.confirm = true
		else:
			r.action = book.slip("leave",id,day)
			r.label = "Return notice"
			r.confirm = true
	elif not reason and not book.work and not book.escort.who:
		r.action = book.slip("take",id,day)
		r.label = "Take request"
	elif not reason:
		r.label = "One notice at a time"
	else:
		r.label = "Closed today"
	return r

static func request_rows(game,city:String) -> Array:
	var s = game.story
	var book:Record = s.order.book
	var day:int = game.world_time.day
	var rows := []
	if not s.order.member:
		var join := make("join","A card for the road","Registration","pin","Nell  /  Guild registrar",
				"One card opens the desks in all eight towns. Read any notice for free. Sign up when you want to take paid work.")
		join.status = "Lifetime dues   ·   1 Silver"
		join.footer = "Your first rank is F. Earn seals by completing jobs."
		join.tip = "Short of coin? Two apples at the market cover the fee."
		if s.coins>=s.order.FEE:
			join.action = book.slip("join",city,day)
			join.label = "Join for 1 Silver"
			join.confirm = true
		else:
			join.label = "Need 1 Silver"
		rows.append(join)
	if book.work:
		rows.append(result(game,city,book.work))
	if book.served(city,day) or game.depths.book.meal(city,day):
		var bowl := make("supper","A shared supper","Travellers’ table","loaf",city+"  /  Guild kitchen",
				"The local order came in. There’s a bowl of hot stew for each cardholder until midnight. Come and sit by the stove.")
		if game.depths.book.meal(city,day):
			bowl.body = "A crew sold its haul here and paid for the pot. There’s hot stew for each cardholder until midnight."
		bowl.status = "Restores %d fullness"%Orders.RATION
		bowl.tip = "One serving per member in this town today."
		bowl.footer = "Supper is open to the whole party, whoever brought the goods."
		bowl.label = "Already served" if book.eaten.get(city,0)==day else "Already full"
		if s.order.member and book.eaten.get(city,0)!=day and s.satiety<s.Meals.CAP:
			bowl.action = book.slip("supper",city,day)
			bowl.label = "Eat a bowl"
		rows.append(bowl)
	var shared := []
	var closed := []
	for id in Orders.NOTES.keys()+Orders.LETTERS.keys():
		if book.work==id or not Orders.through(id,city):
			continue
		var r := result(game,city,id)
		if status(game,id):
			closed.append(r)
		elif id in Orders.NOTES and Orders.NOTES[id].city==city:
			rows.append(r)
		else:
			shared.append(r)
	return rows+shared+closed

static func pin(game,r:Dictionary) -> bool:
	var label:String = r.pin
	var point:Vector2 = r.at if r.at.is_finite() else game.atlas.places.get(label,Vector2.INF)
	if label and point.is_finite() and game.atlas.mark(point,label):
		game.hud.notify("Route marked   ·   "+label)
		return true
	game.hud.notify("No marked route from here")
	return false

const Escort := Record.Escort

static func escort_info(game,id:String) -> Dictionary:
	var s = game.story
	var book:Record = s.order.book
	var guard:Escort = book.escort
	var day:int = game.world_time.day
	var job:Dictionary = Plan.JOBS[id]
	var coach := id==Escort.COACH
	var keeper := id==Escort.KEEPER
	var signed := guard.who==id
	var name := id.capitalize()
	var route:String = job.from+" to "+job.to
	var heading:String = name+"  /  "+job.role
	var copy:String = "%s. Stay within %d m of %s for at least %d m on foot, then see them safely to the handover."%[job.purpose,int(Escort.WALK_RADIUS),name,Escort.WALK]
	if coach:
		copy = "Bring your horse to North Bridge. Guard Paz within %d m for %d m on each half of the road. Ride in together at Suncrest."%[int(Escort.COACH_RADIUS),Escort.LEG]
	if keeper:
		route = job.from+" to Fern Hollow and back"
		copy = "Walk %d m each way. Stay with Fenn at the bell or turn back together if the trail is unsafe. See Fenn home."%Escort.LEG
	var r := make(id,Escort.title(id),"Ride guard" if coach else "On foot","coach_wheel" if coach else "satchel",heading,copy)
	var start := Plan.stamp(job.leave*Plan.H)
	r.status = route+"   ·   About "+start
	r.price = Money.amount(Escort.PAY[id])
	r.footer = "A fee for each guard who makes the journey. One per trip."
	r.tip = "Weather and roadworks can delay the journey. Move alongside to match pace. Sprint to break away."
	if coach:
		r.tip = "You’ll need a mount. Steer alongside to match speed. Gallop to catch up. The coach leaves at "+start+"."
	if keeper:
		r.section = "Wild trail"
		r.tip = "Stay within %d m. Leave the herd in peace. If Fenn is hurt, approach on foot to help."%int(Escort.WALK_RADIUS)
		r.footer = "A safe retreat pays in full. The search party cannot sign for you."
	mark(r,"North Bridge" if coach else name+"’s departure",Orders.meeting(id,true))
	if signed:
		r.status = guard.progress()
		r.section = "On your card"
		if guard.ready:
			r.section = "Arrival signed"
			r.body = "“Thank you for seeing me safely to "+job.to+". I left your fee with the Guild.”"
			r.tip = "Collect at any office. Agreed fee   ·   "+r.price
			r.action = book.slip("settle",id,day)
			r.label = "Collect fee"
			r.pin = ""
			r.at = Vector2.INF
		else:
			r.tip = route+"   ·   "+start+"   ·   "+("Ride within %d m for %d m each half."%[int(Escort.COACH_RADIUS),Escort.LEG] if coach else "Walk within %d m for %d m. Stay for check-in."%[int(Escort.WALK_RADIUS),Escort.WALK])
			if keeper:
				r.tip = "Leave Mossbell around "+start+". Keep within %d m. Stay near the bell or help Fenn if hurt."%int(Escort.WALK_RADIUS)
				if guard.turn:
					mark(r,"Mossbell stall",Orders.meeting(id,true))
				elif guard.trip:
					mark(r,"Hollow bell",Orders.Paths.CHIME)
			elif guard.trip:
				mark(r,job.to+" arrival",Orders.meeting(id,false))
			r.action = book.slip("release",id,day)
			r.label = "Cancel escort"
			r.confirm = true
	elif not s.order.member:
		r.label = "Join under Requests"
	elif book.work or guard.who:
		r.label = "One notice at a time"
	else:
		r.action = book.slip("escort",id,day)
		r.label = "Ride with Paz" if coach else "Take escort"
	return r

static func escort_rows(game,city:String) -> Array:
	var who:String = game.story.order.book.escort.who
	var rows := []
	if who:
		rows.append(escort_info(game,who))
	for id:String in Escort.PAY:
		if id==Escort.KEEPER and game.living.public_life.remembered():
			continue
		if id!=who and Escort.linked(id,city):
			rows.append(escort_info(game,id))
	return rows

static func nearest_office(game) -> String:
	var city := Orders.CAPITAL
	for id in Orders.CITIES:
		city = closest(game,city,id)
	return Orders.pin(city)

const Butcher := Record.Butcher

static func _line_item(r:Dictionary,q:Dictionary,caption:String) -> void:
	r.action = q.action
	r.confirm = true
	r.label = q.problem if q.problem else caption
	r.price = Money.change(q.net)

static func _collection(s,day:int) -> Dictionary:
	var desk:Butcher = s.order.book.counter
	var q := desk.quote(s,Butcher.COLLECT,day)
	var stock:String = desk.held.keys()[0]
	var r := make("receipt","Your sealed parcel","Paid in full",stock,
		"Day %d   /   %s Guild"%[desk.issued,desk.office],
		"We put aside "+desk.summary(desk.held)+" for you. You’ve already paid the butcher. Take what fits now and come back for the rest.")
	_line_item(r,q,"Collect what fits")
	r.price = "No charge"
	r.status = "Still held after collection   ·   "+desk.summary(q.hold)
	r.tip = "Item Box after collection   ·   %d / %d spaces"%[q.bag.size(),s.box_slots]
	r.footer = "Personal receipt   ·   No expiry   ·   Valid at every branch"
	return r

static func _sale(s,id:String,day:int) -> Dictionary:
	var whole := id==Goods.WHOLE
	var lot:Dictionary = Goods.ITEMS[id]
	var q:Dictionary = s.order.book.counter.quote(s,Butcher.SALE+id,day)
	var paper:String = "We’ll pay for the whole Bellhorn on the spot. If you’d like to keep any of it, compare the butcher’s quotes below." if whole else lot.detail+" Sell one at a time."
	var r := make(id,"Sell whole Bellhorn" if whole else lot.name,"Cash offer",id,"Guild buyer   /   One at a time",paper)
	_line_item(r,q,"Sell whole" if whole else "Sell one")
	r.status = "In box   × %d    ·    Offered   %s"%[s.bag.get(id,0),Money.amount(q.gross)]
	r.tip = "After sale   ·   "+Money.amount(s.coins+q.net)
	r.footer = "No processing fee. You keep no parts of this Bellhorn." if whole else "The offer is for a single item."
	if not s.bag.get(id,0):
		r.tip = Goods.WILD_FINDS[id]
		if whole or id=="moonbell":
			mark(r,"Bellhorn Glade")
		elif id=="ember_badge":
			mark(r,"Ember Camp")
		elif id in Record.Share.Map.FINDS:
			r.footer = "Check Underways for openings and unclaimed finds."
	return r

static func _dress(s,day:int) -> Dictionary:
	var c:Butcher = s.order.book.counter
	var r := make("dress","Butcher’s counter","Choose your cut",Goods.WHOLE,"","")
	r.price = Money.short(s.order.book.service_fee(s.order))+" fee"
	for mask in Butcher.SELECTION:
		var q := c.quote(s,Butcher.CUT+str(mask),day)
		var cut := make("dress",r.title,r.section,Goods.WHOLE,"One Bellhorn   /   Custom order","")
		cut.option = "%d of %d     ·     Keep %s"%[r.options.size()+1,Butcher.SELECTION.size(),Butcher.summary(q.keep)]
		cut.body = "Keep   ·   "+Butcher.summary(q.keep)+"\nSell   ·   "+Butcher.summary(q.sold)+"\nSale   "+Money.short(q.gross)+"   −   Butcher’s fee   "+Money.short(q.fee)
		cut.status = ("You pay   " if q.net<0 else "You receive   ")+Money.amount(absi(q.net))
		if q.net==0:
			cut.status = "Covered by your rank   ·   No charge"
		var spaces := "%d / %d"%[q.bag.size(),s.box_slots]
		cut.tip = "Everything fits   ·   Item Box after   "+spaces
		if not q.hold.is_empty():
			cut.tip = "Box after   "+spaces+"   ·   Collect later at any Guild   ·   "+Butcher.summary(q.hold)
		if c.held:
			cut.tip = "Collect the rest of your first parcel before placing a new order."
		elif not s.bag.get(Goods.WHOLE,0):
			cut.tip = "Preview only. Bring a sealed Bellhorn for this order."
		_line_item(cut,q,"Cut & leave parcel" if q.hold else "Agree to quote")
		r.options.append(cut)
	return r

static func counter_rows(game) -> Array:
	var s = game.story
	var day:int = game.world_time.day
	var desk:Butcher = s.order.book.counter
	var rows := []
	if desk.held:
		rows.append(_collection(s,day))
	rows.append(_sale(s,Goods.WHOLE,day))
	rows.append(_dress(s,day))
	var missing := []
	for id in Butcher.WANTED:
		if id==Goods.WHOLE:
			continue
		var offer := _sale(s,id,day)
		if s.bag.has(id):
			rows.append(offer)
		else:
			missing.append(offer)
	return rows+missing
