extends RefCounted
## A shift borrows a keeper's crate. The contents, drying job, earnings and
## keys always stay with their stable player, even between shifts.
const Goods := preload("res://room_3d/goods.gd")
const Money := Goods.Money
const Day := preload("res://room_3d/world_time.gd")
const APPLE := "apple"
const RINGS := "rings"
const LOWEST_TAG := 6
const HIGHEST_TAG := 24
const TAGS := {
	RINGS:[12,16,18,22],
	"nuts":[LOWEST_TAG,8,10,12],
	"biscuit":[14,18,20,HIGHEST_TAG],
	"shell":[10,12,16,20]}
const START_INDEX := 1
const CAPACITY := 3
const HISTORY := 5
const LUNCH_LIMIT := Money.SILVER+8
const HELPERS := 12
const PRACTICE := 3
const NEW_SECONDS := 6
const TRAINED_SECONDS := 3
const LIMIT := 2147483647
const LATEST := (Day.MAX_DAY+1)*int(Day.DAY_SECONDS)
const BUYER := "Traveller"
const CUSTOMER := "Willa"
const HAND := "Counter"
const AIDE := "Helper"
const BELL := "Bell"
const DRAW := "Collected"
const COLUMNS := ["time","source","clerk","item","amount","left"]

static func fresh() -> Dictionary:
	var tags := {}
	for item in TAGS:
		tags[item] = TAGS[item][START_INDEX]
	return {stock={},prices=tags,helpers=[],ready=0,made=0,sales=0,earned=0,taken=0,
		lunch_coin=0,last_lunch=0,log=[]}

static func till(rec: Dictionary) -> int:
	return rec.earned-rec.taken

static func dry_time(rec: Dictionary) -> int:
	return int(Day.SPEED)*(TRAINED_SECONDS if rec.made>=PRACTICE else NEW_SECONDS)

static func count(rec: Dictionary) -> int:
	var n := 0
	for qty: int in rec.stock.values():
		n += qty
	return n

static func change(stock: Dictionary, item: String, amount: int) -> void:
	var n: int = stock.get(item,0)+amount
	if n:
		stock[item] = n
	else:
		stock.erase(item)

static func dry(rec: Dictionary, story, now: int) -> bool:
	if rec.ready or rec.made>=LIMIT or Goods.available(story,APPLE)<1 or not Goods.can_add(story,RINGS,[APPLE]):
		return false
	change(story.bag,APPLE,-1)
	rec.ready = now+dry_time(rec)
	return true

static func lift(rec: Dictionary, story, now: int, cancel: bool) -> bool:
	if not rec.ready or (not cancel and now<rec.ready):
		return false
	var item := APPLE if cancel else RINGS
	if not Goods.can_add(story,item):
		return false
	change(story.bag,item,1)
	rec.ready = 0
	if not cancel:
		rec.made += 1
	return true

static func store(rec: Dictionary, story, item: String, deposit: bool) -> bool:
	if not TAGS.has(item):
		return false
	var qty: int = rec.stock.get(item,0)
	if deposit:
		if qty>=CAPACITY or Goods.available(story,item)<1:
			return false
	elif not qty or not Goods.can_add(story,item):
		return false
	change(story.bag,item,-1 if deposit else 1)
	change(rec.stock,item,1 if deposit else -1)
	return true

static func mark(rec: Dictionary, item: String, price: int) -> bool:
	if not TAGS.has(item) or price not in TAGS[item] or price==rec.prices[item]:
		return false
	rec.prices[item] = price
	return true

static func helper(rec: Dictionary, friend: String, grant: bool) -> bool:
	if not friend:
		if grant or not rec.helpers:
			return false
		rec.helpers.clear()
		return true
	if grant:
		if friend in rec.helpers or rec.helpers.size()>=HELPERS:
			return false
		rec.helpers.append(friend)
		return true
	if friend not in rec.helpers:
		return false
	rec.helpers.erase(friend)
	return true

static func _record(rec: Dictionary, now: int, source: String, clerk: String, item: String, amount: int) -> void:
	rec.log.push_front({time=now,source=source,clerk=clerk,item=item,amount=amount,left=till(rec)})
	if rec.log.size()>HISTORY:
		rec.log.pop_back()

static func can_sell(rec: Dictionary, item: String, price: int) -> bool:
	return rec.stock.get(item,0)>0 and rec.prices[item]==price and rec.sales<LIMIT and rec.earned<=Money.MAXIMUM-price

static func sale(rec: Dictionary, now: int, source: String, clerk: String, item: String, price: int) -> void:
	# Buyer and till capacity have already been checked together. One
	# uninterrupted host call commits both halves before publication.
	change(rec.stock,item,-1)
	rec.sales += 1
	rec.earned += price
	# Two totals let the purse and tills reconcile even after the list
	# of five recent entries rolls over.
	if source==CUSTOMER:
		rec.lunch_coin += price
		rec.last_lunch = floori(now/Day.DAY_SECONDS)+1
	_record(rec,now,source,clerk,item,price)

static func collect(rec: Dictionary, story, now: int) -> bool:
	var amount := mini(till(rec),Money.MAXIMUM-story.coins)
	if amount<=0:
		return false
	rec.taken += amount
	story.coins += amount
	_record(rec,now,DRAW,HAND,"",amount)
	return true

static func _history_ok(rec: Dictionary, now: int) -> bool:
	if not rec.log is Array or rec.log.size()>HISTORY or rec.log.is_empty()!=(rec.sales==0):
		return false
	var left: int = int(rec.earned)-int(rec.taken)
	var sales: int = rec.sales
	var earned: int = rec.earned
	var taken: int = rec.taken
	var meals: int = rec.lunch_coin
	var latest: int = rec.last_lunch
	var first := true
	for row in rec.log:
		if not row is Dictionary or row.size()!=COLUMNS.size() or not row.has_all(COLUMNS):
			return false
		if not Goods.valid_count(row.time,now) or not Goods.valid_count(row.left,Money.MAXIMUM) or row.left!=left:
			return false
		if not Goods.valid_count(row.amount,Money.MAXIMUM) or not row.amount:
			return false
		now = int(row.time)
		if row.source==DRAW:
			if row.item!="" or row.clerk!=HAND:
				return false
			taken -= int(row.amount)
			left += int(row.amount)
		else:
			if row.source not in [BUYER,CUSTOMER] or not TAGS.has(row.item) or int(row.amount) not in TAGS[row.item]:
				return false
			if row.clerk not in [HAND,AIDE,BELL] or (row.source==BUYER and row.clerk!=HAND) or (row.source==CUSTOMER and row.item!=RINGS):
				return false
			if row.source==CUSTOMER:
				var when := floori(row.time/Day.DAY_SECONDS)+1
				if (when!=latest if first else when>=latest) or row.amount>LUNCH_LIMIT:
					return false
				latest = when
				first = false
				meals -= int(row.amount)
			sales -= 1
			earned -= int(row.amount)
			left -= int(row.amount)
		if sales<0 or left<0 or taken<0 or earned<0 or meals<0 or meals>earned:
			return false
	if not sales:
		return not earned and not taken and not meals
	# Only the tail is itemised. The rolled-off total must still be
	# possible for that many sales at the available Copper prices.
	if earned<sales*LOWEST_TAG or earned>sales*HIGHEST_TAG:
		return false
	return rec.log.size()==HISTORY and (not meals or (not first or latest<=floori(now/Day.DAY_SECONDS)+1))

static func valid(rec: Variant, owner: String, players: Dictionary, now: int) -> bool:
	if not rec is Dictionary or rec.size()!=fresh().size() or not rec.has_all(fresh().keys()):
		return false
	if not rec.stock is Dictionary or not rec.prices is Dictionary or rec.prices.size()!=TAGS.size():
		return false
	for item in rec.stock:
		if not TAGS.has(item) or not Goods.valid_count(rec.stock[item],CAPACITY) or not rec.stock[item]:
			return false
	for item in TAGS:
		if not Goods.valid_count(rec.prices.get(item),Money.MAXIMUM) or int(rec.prices[item]) not in TAGS[item]:
			return false
	if not rec.helpers is Array or rec.helpers.size()>HELPERS:
		return false
	var present := {}
	for id in rec.helpers:
		if not players.has(id) or owner==id or present.has(id):
			return false
		present[id] = true
	if not Goods.valid_count(rec.ready,now+int(Day.SPEED)*NEW_SECONDS) or not Goods.valid_count(rec.made,LIMIT) or (rec.ready and rec.made==LIMIT):
		return false
	if not Goods.valid_count(rec.sales,LIMIT) or not Goods.valid_count(rec.earned,Money.MAXIMUM) or not Goods.valid_count(rec.taken,int(rec.earned)):
		return false
	if not Goods.valid_count(rec.last_lunch,floori(now/Day.DAY_SECONDS)+1) or not Goods.valid_count(rec.lunch_coin,int(rec.earned)):
		return false
	if (rec.last_lunch==0)!=(rec.lunch_coin==0) or rec.lunch_coin>mini(int(rec.last_lunch),int(rec.sales))*LUNCH_LIMIT:
		return false
	return _history_ok(rec,now)

static func restore(rec: Dictionary) -> void:
	for key in ["ready","made","sales","earned","taken","lunch_coin","last_lunch"]:
		rec[key] = int(rec[key])
	for group in [rec.stock,rec.prices]:
		for item in group:
			group[item] = int(group[item])
	for row in rec.log:
		for key in ["time","amount","left"]:
			row[key] = int(row[key])
