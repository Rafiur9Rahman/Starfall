extends RefCounted
## One host-owned property book per world. Guest keys come from PartyProgress,
## never a seat, character name or RPC. An expired lease leaves a packed
## inventory and rent credit against the next cottage, even with a full bag.
const Plan := preload("res://room_3d/cottage_plan.gd")
const Goods := Plan.Goods
const Money := Goods.Money
const Clock := preload("res://room_3d/world_time.gd")
const RENT := 6*Money.SILVER
const PRICE := 4*Money.GOLD+2*Money.SILVER
const NIGHTS := 2
const CHECKOUT := 11
const PRIVATE := 0
const VISIT := 1
const HELP := 2
const OWNER := 3
const KEEPSAKES := ["print","bell_brass","glowcap","moth_silk","moonbell"]
const MAX_FRIENDS := 12
const FIELDS := ["id","until","credit","pieces","layout","previous","guests","display"]
var records := {}
var tenants := {}
var next_checkout := INF

static func fresh() -> Dictionary:
	return {id="",until=0,credit=0,pieces=Plan.FIRST.keys(),layout=Plan.FIRST.duplicate(true),
		previous=[],guests={},display=""}

static func valid(data: Variant, players: Dictionary = {"host":true}) -> bool:
	if not data is Dictionary or data.size()>players.size():
		return false
	var addresses := {}
	for key in data:
		var rec = data[key]
		if not players.has(key) or not rec is Dictionary or rec.size()!=FIELDS.size() or not rec.has_all(FIELDS):
			return false
		if not rec.id is String or not Goods.valid_count(rec.until,Clock.MAX_DAY+NIGHTS) or not Goods.valid_count(rec.credit,PRICE):
			return false
		if not rec.guests is Dictionary or rec.guests.size()>MAX_FRIENDS:
			return false
		for guest in rec.guests:
			var role = rec.guests[guest]
			if guest==key or not players.has(guest) or not Goods.valid_count(role,HELP) or role< VISIT:
				return false
		if rec.id:
			if rec.credit<RENT or not rec.id in Plan.IDS or addresses.has(rec.id) or (rec.until==0)!=(rec.credit==PRICE):
				return false
			addresses[rec.id] = true
		elif rec.until!=0 or rec.credit==PRICE or not rec.guests.is_empty():
			return false
		if int(rec.credit)%RENT!=0 or not rec.display is String or (rec.display!="" and rec.display not in KEEPSAKES):
			return false
		if not rec.pieces is Array or rec.pieces.size()>Plan.PIECES.size() or not rec.previous is Array or rec.previous.size()>1:
			return false
		var owned := {}
		for item in rec.pieces:
			if not item in Plan.PIECES or owned.has(item):
				return false
			owned[item] = true
		if not owned.has_all(Plan.FIRST.keys()):
			return false
		for layout in [rec.layout]+rec.previous:
			if not layout is Dictionary or not owned.has_all(layout.keys()) or Plan.obstruction(layout):
				return false
	return true

func restore(data: Dictionary) -> void:
	records = data.duplicate(true)
	tenants.clear()
	for key in records:
		var rec: Dictionary = records[key]
		if rec.id:
			tenants[rec.id] = key
		rec.until = int(rec.until)
		rec.credit = int(rec.credit)
		for guest in rec.guests:
			rec.guests[guest] = int(rec.guests[guest])
		for layout in [rec.layout]+rec.previous:
			for cell in layout.values():
				for i in cell.size():
					cell[i] = int(cell[i])
	_schedule()

func _schedule() -> void:
	next_checkout = INF
	for key in tenants.values():
		var day: int = records[key].until
		if day:
			next_checkout = minf(next_checkout,(day-1)*Clock.DAY_SECONDS+CHECKOUT*Clock.HOUR_SECONDS)

func pack(id: String) -> void:
	var rec: Dictionary = records[tenants[id]]
	rec.id = ""
	rec.until = 0
	rec.guests.clear()
	rec.previous.clear()
	tenants.erase(id)
	_schedule()

func expire(now: float) -> Array:
	var ended := []
	if now<next_checkout:
		return ended
	for id in tenants.keys():
		var rec: Dictionary = records[tenants[id]]
		if rec.until and now>=(rec.until-1)*Clock.DAY_SECONDS+CHECKOUT*Clock.HOUR_SECONDS:
			pack(id)
			ended.append(id)
	_schedule()
	return ended

func access(key: String, id: String) -> int:
	if not tenants.has(id):
		return PRIVATE
	var owner: String = tenants[id]
	return OWNER if owner==key else records[owner].guests.get(key,PRIVATE)

func view(key: String, authority: bool) -> Dictionary:
	# Only the door status is public. Keep the host's collision and seat
	# anchors up to date even when nobody is rendering the room.
	var result := {}
	for id in tenants:
		var rec: Dictionary = records[tenants[id]]
		var role := access(key,id)
		var entry := {role=role,sold=rec.until==0}
		if authority or role>=VISIT:
			entry.layout = rec.layout.duplicate(true)
			entry.display = rec.display
		result[id] = entry
	return result

func price(key: String) -> int:
	return PRICE-records[key].credit if records.has(key) else PRICE

func claim(key: String, id: String, story, day: int, buy: bool) -> bool:
	if not id in Plan.IDS or not key or (tenants.has(id) and tenants[id]!=key):
		return false
	var rec: Dictionary = records.get(key,fresh())
	if rec.id and (rec.id!=id or not rec.until or not buy):
		return false
	var cost := price(key) if buy else RENT
	if cost>story.coins or (not buy and price(key)<=RENT):
		return false
	story.coins -= cost
	rec.id = id
	rec.until = 0 if buy else day+NIGHTS
	rec.credit += cost
	records[key] = rec
	tenants[id] = key
	_schedule()
	return true

func invite(key: String, id: String, friend: String, role: int) -> bool:
	if access(key,id)!=OWNER or friend==key or role not in [PRIVATE,VISIT,HELP]:
		return false
	var guests: Dictionary = records[key].guests
	if not friend and role==PRIVATE:
		guests.clear()
		return true
	if not friend:
		return false
	if role==PRIVATE:
		return guests.erase(friend)
	if not guests.has(friend) and guests.size()>=MAX_FRIENDS:
		return false
	guests[friend] = role
	return true

func purchase(key: String, id: String, story, item: String) -> bool:
	if access(key,id)!=OWNER or not Plan.PIECES.has(item) or item in records[key].pieces:
		return false
	var cost: int = Plan.PIECES[item].price
	if story.coins<cost:
		return false
	story.coins -= cost
	records[key].pieces.append(item)
	return true

func display(key: String, story, item: String) -> bool:
	if not records.has(key):
		return false
	var rec: Dictionary = records[key]
	if not item:
		if not rec.display or not Goods.can_add(story,rec.display):
			return false
		story.bag[rec.display] = story.bag.get(rec.display,0)+1
	elif rec.display or not rec.id or item not in KEEPSAKES or Goods.available(story,item)<1:
		return false
	else:
		story.bag[item] -= 1
		if story.bag[item]==0:
			story.bag.erase(item)
	rec.display = item
	return true

# A new layout is built here from one requested edit. Never accept a whole
# layout from a peer or let undo rewind ownership, purchases or a trophy.
func arrange(key: String, id: String, item: String, cell: Array, people: Array, seated: Array) -> String:
	if access(key,id)<HELP:
		return "Only the owner or a helper can arrange this room"
	var rec: Dictionary = records[tenants[id]]
	var target: Dictionary = rec.layout.duplicate(true)
	if item=="undo":
		if rec.previous.is_empty():
			return "No move to undo"
		target = rec.previous.front()
	elif item not in rec.pieces:
		return "That piece isn’t in this home"
	elif cell.is_empty():
		target.erase(item)
	else:
		target[item] = cell
	if target==rec.layout:
		return "Already there"
	for used in seated:
		if target.get(used)!=rec.layout.get(used):
			return "Someone’s using that chair"
	var issue := Plan.obstruction(target,people)
	if issue:
		return issue
	rec.previous = [] if item=="undo" else [rec.layout]
	rec.layout = target
	return ""
