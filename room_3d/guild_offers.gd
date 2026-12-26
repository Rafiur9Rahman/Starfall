extends RefCounted
## Descriptions never transfer goods. Dispatch rechecks the ticket against
## the player, counter and current day when the answer arrives.
const Record := preload("res://room_3d/guild_record.gd")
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
		r.tip = "Bring to "+Orders.pin(job.city)+"   ·   Source near "+job.find
		ready = Goods.available(s,job.item)>=job.qty and job.city==city
		mark(r,Orders.pin(job.city) if Goods.available(s,job.item)>=job.qty else job.find)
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
			mark(r,("Meet " if start else "Look for ")+id.capitalize(),Orders.meeting(id,start))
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
	elif not reason and not book.work:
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
	if book.served(city,day):
		var bowl := make("supper","A shared supper","Travellers’ table","loaf",city+"  /  Guild kitchen",
				"The local order came in. There’s a bowl of hot stew for each cardholder until midnight. Come and sit by the stove.")
		bowl.status = "Restores %d fullness"%Orders.RATION
		bowl.tip = "One serving per member in this town today."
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
