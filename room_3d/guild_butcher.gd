extends RefCounted
## One whole Bellhorn, two portions of cured game and one each of hide
## and horn. Compute the complete exchange on copies before touching a
## player's purse. Only the host converts a matching quote to a receipt.
const R := preload("res://room_3d/regional_orders.gd")
const Goods := R.Goods
const Money := Goods.Money
const WHOLE := Goods.WHOLE
const PARTS := ["game_meat","hide","horn"]
const PIECES := {"game_meat":2,"hide":1,"horn":1}
const NAMES := {"game_meat":"cured game","hide":"hide","horn":"horn"}
const WANTED := [WHOLE,"game_meat","hide","horn","moonbell","ember_badge"]
const FEE := 14
const BUY_WHOLE := Money.GOLD
const SALE := "sell_"
const CUT := "cut_"
const COLLECT := "collect"
const ALL := 7
const SELECTION := [1,2,4,3,5,6,ALL]
var held := {}
var office := ""
var issued := 0

func snapshot() -> Dictionary:
	return {held=held.duplicate(),office=office,issued=issued}

func restore(data:Dictionary) -> void:
	office = data.office
	issued = int(data.issued)
	held = {}
	for id in data.held:
		held[id] = int(data.held[id])

static func valid(data:Variant,member:bool) -> bool:
	if not data is Dictionary or data.size()!=3 or not data.get("held") is Dictionary or not data.get("office") is String:
		return false
	if not Goods.valid_count(data.get("issued"),R.Plan.Day.MAX_DAY):
		return false
	if data.held.is_empty():
		return data.office=="" and data.issued==0
	if not member or data.office not in R.CITIES or data.issued<1:
		return false
	for id in data.held:
		if id not in PARTS or not Goods.valid_count(data.held[id],PIECES[id]) or data.held[id]<1:
			return false
	return true

static func split_id(code:String) -> int:
	for mask in SELECTION:
		if code==CUT+str(mask):
			return mask
	return 0

static func known(code:String) -> bool:
	return code==COLLECT or split_id(code)>0 or (code.begins_with(SALE) and code.trim_prefix(SALE) in WANTED)

static func price(id:String) -> int:
	return BUY_WHOLE if id==WHOLE else Goods.ITEMS[id].sell

static func summary(parts:Dictionary) -> String:
	var words := PackedStringArray()
	for id in PARTS:
		if parts.get(id,0):
			words.append(("%d × "%parts[id] if parts[id]>1 else "")+NAMES[id])
	return ", ".join(words) if not words.is_empty() else "none"

static func title(code:String) -> String:
	if code==COLLECT:
		return "Parcel collected"
	if code.begins_with(SALE):
		var item := code.trim_prefix(SALE)
		return "Sold whole Bellhorn" if item==WHOLE else "Sold "+Goods.ITEMS[item].name.to_lower()
	return "Butcher’s receipt"

static func divide(mask:int) -> Dictionary:
	var take := {}
	var sell := {}
	for i in PARTS.size():
		var key:String = PARTS[i]
		if mask & (1<<i):
			take[key] = PIECES[key]
		else:
			sell[key] = PIECES[key]
	return {keep=take,sold=sell}

static func _place(bag:Dictionary,slots:int,parts:Dictionary) -> Dictionary:
	var left := {}
	for id in PARTS:
		if not parts.has(id):
			continue
		var count:int = bag.get(id,0)
		var add := mini(Goods.STACK_LIMIT-count,int(parts[id]))
		if not count and bag.size()>=slots:
			add = 0
		if add>0:
			bag[id] = count+add
		if add<parts[id]:
			left[id] = parts[id]-add
	return left

# Embed the exact inventory conditions of this quote in the button.
# Changing capacity, balance, relevant stacks, fee, day or the character
# revision requires a fresh look, even if a guest has an old pane open.
func _token(s,code:String,fee:int,day:int) -> String:
	var values := PackedStringArray([code,str(fee),str(s.box_slots),str(s.bag.size()),str(s.coins)])
	for id in WANTED:
		values.append(str(s.bag.get(id,0)))
	return s.order.book.slip("counter",".".join(values),day)

func quote(s,code:String,day:int) -> Dictionary:
	var fee:int = s.order.book.service_fee(s.order)
	var q := {code=code,fee=0,net=0,gross=0,keep={},sold={},bag=s.bag.duplicate(),
		hold=held.duplicate(),action="",problem=""}
	if not known(code):
		q.problem = "Ask again"
		return q
	var mask := split_id(code)
	if code==COLLECT:
		q.keep = held.duplicate()
		q.hold = _place(q.bag,s.box_slots,q.keep)
		if held.is_empty() or q.hold==held:
			q.problem = "Make room first"
	else:
		var id := WHOLE if mask else code.trim_prefix(SALE)
		if Goods.available(s,id)>0:
			q.bag[id] -= 1
			if not q.bag[id]:
				q.bag.erase(id)
		else:
			q.problem = "Need "+("a Bellhorn" if id==WHOLE else Goods.ITEMS[id].name.to_lower())
		if mask:
			var selection := divide(mask)
			q.keep = selection.keep
			q.sold = selection.sold
			for part in q.sold:
				q.gross += price(part)*q.sold[part]
			q.fee = fee
			if not held.is_empty():
				q.problem = "Collect parcel first"
			q.hold = _place(q.bag,s.box_slots,q.keep)
		else:
			q.gross = price(id)
	q.net = q.gross-q.fee
	if not s.order.member:
		q.problem = "Join under Requests"
	elif not q.problem and s.coins+q.net<0:
		q.problem = "Short "+Money.short(-s.coins-q.net)
	elif not q.problem and s.coins+q.net>Goods.MAX_COIN:
		q.problem = "Purse full"
	if not q.problem and q.bag.size()<=s.box_slots and Goods.valid_bag(q.bag,s.equipped):
		q.action = _token(s,code,fee,day)
	return q

func act(s,city:String,value:String,action:String,day:int) -> String:
	var code := value.get_slice(".",0)
	var q := quote(s,code,day)
	if not q.action or action!=q.action:
		return ""
	s.bag = q.bag
	s.coins += q.net
	var splitting := split_id(code)>0
	if splitting or code==COLLECT:
		held = q.hold
		if held.is_empty():
			office = ""
			issued = 0
		elif splitting:
			office = city
			issued = day
	s.order.book.record(day,code,city,q.net,"parcels" if code==COLLECT else "cuts" if splitting else "sales")
	if code==COLLECT:
		return "Parcel collected" if not held else "Part collected. Still at the Guild   ·   "+summary(held)
	var words := title(code)+"   ·   "+Money.change(q.net)
	if splitting:
		words += "   ·   "+("In your box" if not held else "Held at Guild   "+summary(held))
	return words
