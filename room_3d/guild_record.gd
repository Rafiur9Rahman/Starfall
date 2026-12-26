extends RefCounted
## Guild ledger. Only supplier settlements and the date their batch was
## filled are public. Signatures, receipts and earnings are personal.
const Orders := preload("res://room_3d/regional_orders.gd")
const Goods := Orders.Goods
const Plan := Orders.Plan
const MAX_DAY := Plan.Day.MAX_DAY
const MAX_TOTAL := 9999999
const HISTORY := 8
const ACTION := "guild/"
const CATEGORIES := ["orders","shortages","search","walk","coach","sales","cuts","parcels"]
const Standing := preload("res://room_3d/guild_standing.gd")
var admitted := 0
const Share := preload("res://room_3d/deep_share.gd")
const Butcher := preload("res://room_3d/guild_butcher.gd")
var counter := Butcher.new()
const Escort := preload("res://room_3d/guild_escort.gd")
var escort := Escort.new()
var filled := {}
var work := ""
var witness := false
var eaten := {}
var totals := {}
var recent := []
var serial := 0

func snapshot() -> Dictionary:
	return {admitted=admitted,counter=counter.snapshot(),escort=escort.snapshot(),filled=filled.duplicate(),work=work,witness=witness,eaten=eaten.duplicate(),
		totals=totals.duplicate(),recent=recent.duplicate(true),serial=serial}

func share(source) -> void:
	# A different carrier closed the same notice. Check its issue date so
	# that an earlier day cannot cancel an unrelated new signature.
	if work and int(source.filled.get(work,0))>int(filled.get(work,0)):
		work = ""
		witness = false
		next()
	filled = integers(source.filled)

static func integers(values:Dictionary) -> Dictionary:
	var out := {}
	for key in values:
		out[key] = int(values[key])
	return out

func restore(data:Dictionary) -> void:
	admitted = int(data.admitted)
	counter.restore(data.counter)
	escort.restore(data.escort)
	work = data.work
	witness = data.witness
	filled = integers(data.filled)
	eaten = integers(data.eaten)
	totals = integers(data.totals)
	recent = []
	for row in data.recent:
		recent.append([int(row[0]),row[1],row[2],int(row[3])])
	serial = int(data.serial)

static func order_id(value:Variant) -> bool:
	return value is String and (value in Orders.NOTES or value in Orders.LETTERS)

static func _counts(data:Variant,keys:Array,maximum:int) -> bool:
	if not data is Dictionary or data.size()>keys.size():
		return false
	for key in data:
		if key not in keys or not Goods.valid_count(data[key],maximum) or data[key]<1:
			return false
	return true

static func valid(d:Variant,member:bool) -> bool:
	if not d is Dictionary or d.size()!=10 or not d.get("work") is String or not d.get("witness") is bool:
		return false
	if not Goods.valid_count(d.get("serial"),MAX_TOTAL) or (d.work!="" and not order_id(d.work)):
		return false
	if not Goods.valid_count(d.get("admitted"),MAX_DAY) or (not member and d.admitted):
		return false
	if not Butcher.valid(d.get("counter"),member):
		return false
	if not Escort.valid(d.get("escort"),member) or (d.work and d.escort.who):
		return false
	if d.witness and d.work not in Orders.LETTERS:
		return false
	if not _counts(d.get("filled"),Orders.NOTES.keys()+Orders.LETTERS.keys(),MAX_DAY):
		return false
	if not _counts(d.get("eaten"),Orders.CITIES,MAX_DAY) or not _counts(d.get("totals"),CATEGORIES,MAX_TOTAL):
		return false
	if not d.get("recent") is Array or d.recent.size()>HISTORY:
		return false
	if not member and (d.work or d.recent or d.totals or d.serial):
		return false
	var totals_left:Dictionary = d.totals.duplicate()
	var entries := 0
	for n in totals_left.values():
		entries += int(n)
	if d.recent.size()!=mini(entries,HISTORY):
		return false
	for row in d.recent:
		if not row is Array or row.size()!=4 or not Goods.valid_count(row[0],MAX_DAY) or row[0]<1:
			return false
		if not receipt_id(row[1]) or row[2] not in Orders.CITIES or not (row[3] is float or row[3] is int) or not Goods.valid_count(abs(row[3]),Goods.MAX_COIN):
			return false
		var kind := category_for(row[1])
		if not totals_left.get(kind,0):
			return false
		totals_left[kind] -= 1
		if (kind=="parcels" and row[3]!=0) or (kind=="cuts" and row[3]<-Butcher.FEE):
			return false
		if kind not in ["cuts","parcels"] and row[3]<=0:
			return false
	return true

func service_fee(order) -> int:
	return Standing.fee(order)

static func receipt_id(id:Variant) -> bool:
	if not id is String:
		return false
	return order_id(id) or Butcher.known(id) or (id.begins_with(Escort.POST) and id.trim_prefix(Escort.POST) in Escort.PAY)

static func category_for(id:String) -> String:
	if id in Orders.LETTERS:
		return "search"
	if id in Orders.NOTES:
		return "shortages" if "shop" in Orders.NOTES[id] else "orders"
	if id.begins_with(Escort.POST):
		return "coach" if id.trim_prefix(Escort.POST)==Escort.COACH else "walk"
	if id==Butcher.COLLECT:
		return "parcels"
	return "cuts" if Butcher.split_id(id) else "sales"

func next() -> void:
	serial = (serial+1)%MAX_TOTAL

func record(day:int,id:String,city:String,amount:int) -> void:
	var category := category_for(id)
	totals[category] = mini(MAX_TOTAL,int(totals.get(category,0))+1)
	recent.push_front([day,id,city,amount])
	recent.resize(mini(recent.size(),HISTORY))

func slip(verb:String,id:String,day:int) -> String:
	return ACTION+str(serial)+"/"+str(day)+"/"+verb+"/"+id

func served(city:String,day:int) -> bool:
	for id in Orders.NOTES:
		var note:Dictionary = Orders.NOTES[id]
		if note.city==city and not note.has("shop") and filled.get(id,0)==day:
			return true
	return false

func progress(story,id:String) -> String:
	if id in Orders.LETTERS:
		return "Word received" if witness and work==id else "Speak to "+id.capitalize()
	var note:Dictionary = Orders.NOTES[id]
	return "%d / %d   %s"%[Goods.available(story,note.item),note.qty,Goods.ITEMS[note.item].name]

func sign_report(id:String,action:String,day:int) -> String:
	if id in Orders.LETTERS and id==work and not witness and action==slip("ask",id,day):
		witness = true
		next()
		return "Word from %s   ·   Report at either Guild office on the route."%id.capitalize()
	return ""

func _finish(game,story,city:String,id:String,day:int) -> String:
	var reward := Orders.reward(id)
	if story.coins>Goods.MAX_COIN-reward:
		return "Make room in your purse first. Nothing changed."
	var note := ""
	if id in Orders.LETTERS:
		if not witness or not Orders.through(id,city):
			return ""
		note = id.capitalize()+" is safe. Word sent."
	else:
		var job:Dictionary = Orders.NOTES[id]
		if city!=job.city or Goods.available(story,job.item)<job.qty or Orders.stocked(game,job):
			return ""
		if job.has("shop"):
			var world = game.living
			var supplier = world.table.people[Orders.supplier(job)]
			supplier.stock = 1
			world.public_life.refresh(world.table)
			note = "Back on the shelf at "+city
		else:
			note = city+"   ·   Supper is on the desk today"
		story.bag[job.item] -= job.qty
		if not story.bag[job.item]:
			story.bag.erase(job.item)
	filled[id] = day
	story.coins += reward
	work = ""
	witness = false
	record(day,id,city,reward)
	return note+"   ·   +"+Plan.Money.amount(reward)

func act(game,story,city:String,action:String) -> String:
	var parts := action.split("/")
	if parts.size()!=5:
		return ""
	var day:int = game.world_time.day
	var verb:String = parts[3]
	var id:String = parts[4]
	if action!=slip(verb,id,day):
		return ""
	var order = story.order
	if verb==Share.ACTION and city in Orders.CITIES and action==story.finds.receipt(story,city,day):
		# A returned find was already earned in person. No Guild dues.
		return story.finds.collect(story)
	if verb=="join" and id==city and not order.member:
		return order.issue(story,day)
	if not order.member or not city:
		return ""
	if verb=="counter":
		return counter.act(story,city,id,action,day)
	if verb in ["escort","release","settle"]:
		return escort.act(game,story,city,verb,id)
	if verb=="supper" and id==city and (served(city,day) or game.depths.book.meal(city,day)) and eaten.get(city,0)!=day and story.satiety<story.Meals.CAP:
		eaten[city] = day
		story.Meals.restore(story,Orders.RATION)
		return "A bowl of stew   ·   Thank you for travelling with us."
	if not order_id(id):
		return ""
	if verb=="leave" and id==work:
		work = ""
		witness = false
		return "Note put back. You keep your supplies."
	if filled.get(id,0)==day or not Orders.through(id,city):
		return ""
	if verb=="take" and not work and not escort.who:
		if id in Orders.NOTES and Orders.stocked(game,Orders.NOTES[id]):
			return ""
		work = id
		witness = false
		return Orders.title(id)+"   ·   Directions on your Guild card"
	if verb=="give" and work==id:
		return _finish(game,story,city,id,day)
	return ""
