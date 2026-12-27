extends RefCounted
## One community general store. A keeper can lend the bell, never the
## till or the stockroom. The host schedules work in saved world seconds.
const Ledger := preload("res://room_3d/quay_ledger.gd")
const Walk := preload("res://room_3d/quay_walk.gd")
const Clock := Walk.Clock
const Goods := Ledger.Goods
const Money := Ledger.Money
const RINGS := Ledger.RINGS
const APPLE := Ledger.APPLE
const SHUT := 0
const ATTENDED := 1
const HONESTY := 2
const DAY := int(Clock.DAY_SECONDS)
const HOUR := int(Clock.HOUR_SECONDS)
const MINUTE := HOUR/60
const OPEN := 7*HOUR
const BREAK := 8*HOUR
const LAST := 18*HOUR+30*MINUTE
const CLOSE := 19*HOUR
const PACK := 4*MINUTE
const SHOWER := 15*MINUTE
const TRY_LATER := 30*MINUTE
const MAX_TRIPS := 2
const PATIENCE := 45*MINUTE
const SELF_SERVICE := 9*MINUTE
const SEED_PURSE := 6*Money.SILVER+4
const BUDGET := Ledger.LUNCH_LIMIT
const CRATE := 4
const APPLE_COST: int = Goods.ITEMS.apple.buy
const NEVER := Ledger.LATEST+DAY
const PRIVATE := ["slice","lift","cancel","collect"]
const PERSONAL_STOCK := ["stock","take","mark","grant","recall"]
const FIELDS := ["accounts","keeper","until","sign","porter","order"]
const VISIT := ["stage","depart","back","wet","price","paid"]
var accounts := {}
var keeper := ""
var until := 0
var sign := SHUT
var porter := fresh()
var order := {}
var due := NEVER
var version := 0

static func fresh() -> Dictionary:
	# Willa sorts the quay's small allotment of Bram's apples. Payment
	# goes into her purse. A new day brings fruit but never refills money.
	return {shipment=0,fruit=0,supplied=0,spent=0,served=0,trip_day=0,calls=0,retry=0}

static func stamp(now: int) -> String:
	@warning_ignore("integer_division")
	return "%02d:%02d"%[(now%DAY)/HOUR,(now%HOUR)/MINUTE]

static func day(now: int) -> int:
	@warning_ignore("integer_division")
	return now/DAY+1

func account(key: String) -> Dictionary:
	return accounts[key] if accounts.has(key) else Ledger.fresh()

func active() -> Dictionary:
	return accounts[keeper] if keeper else {}

func duty(key: String) -> bool:
	return keeper!="" and (keeper==key or key in accounts[keeper].helpers)

func apples(now: int) -> int:
	return CRATE-porter.fruit if porter.shipment==day(now) else CRATE

func purse() -> int:
	return SEED_PURSE+porter.supplied*APPLE_COST-porter.spent

static func working(now: int) -> bool:
	return now%DAY>=OPEN and now%DAY<CLOSE

func _sign(mode: int, now: int) -> bool:
	if mode not in [SHUT,ATTENDED,HONESTY] or mode==sign:
		return false
	if mode!=SHUT and (sign!=SHUT or not working(now) or not Ledger.count(active())):
		return false
	sign = mode
	if sign==SHUT:
		_reverse(now,false)
	return true

func _end(now: int) -> void:
	_reverse(now,false)
	sign = SHUT
	keeper = ""
	until = 0

func _supply(story, now: int) -> bool:
	if not working(now) or apples(now)<=0 or purse()>Money.MAXIMUM-APPLE_COST or story.coins<APPLE_COST or not Goods.can_add(story,APPLE):
		return false
	if porter.shipment!=day(now):
		porter.shipment = day(now)
		porter.fruit = 0
	porter.fruit += 1
	porter.supplied += 1
	story.coins -= APPLE_COST
	Ledger.change(story.bag,APPLE,1)
	return true

func _buy(key: String, story, item: String, now: int) -> bool:
	if not sign or key==keeper or not Ledger.TAGS.has(item):
		return false
	var seller := active()
	var price: int = seller.prices[item]
	if not Ledger.can_sell(seller,item,price) or story.coins<price or not Goods.can_add(story,item):
		return false
	story.coins -= price
	Ledger.change(story.bag,item,1)
	Ledger.sale(seller,now,Ledger.BUYER,Ledger.HAND,item,price)
	# A sale can use the last unit or the last room on the books.
	# Resolve any outstanding lunch before the host saves this buyer.
	if order and not _can_serve(order.price):
		_reverse(now,false)
	return true

## Trusted actions from CounterDesk only. An invalid request must neither
## manufacture an account nor remove a unit from either player's inventory.
func act(key: String, story, action: String, item: String, sky: Clock, tag := 0) -> bool:
	var now := floori(sky.elapsed_seconds())
	if not key or now>=due:
		return false # resolve a timed event and ask for a new offer
	var rec := account(key)
	var changed := false
	var owned := keeper==key
	match action:
		"claim":
			if not keeper and working(now):
				keeper = key
				until = now-now%DAY+CLOSE
				changed = true
		"finish":
			if owned:
				_end(now)
				changed = true
		"manual","bell","close":
			if duty(key):
				changed = _sign(ATTENDED if action=="manual" else HONESTY if action=="bell" else SHUT,now)
		"buy":
			changed = _buy(key,story,item,now)
		"serve":
			if duty(key) and order.get("stage")==Walk.WAIT:
				changed = _serve(now,Ledger.HAND if owned else Ledger.AIDE)
		"apple":
			changed = _supply(story,now)
		"slice":
			changed = Ledger.dry(rec,story,now)
		"lift","cancel":
			changed = Ledger.lift(rec,story,now,action=="cancel")
		"stock","take":
			if not owned or not sign:
				changed = Ledger.store(rec,story,item,action=="stock")
		"mark":
			if not owned or not sign:
				changed = Ledger.mark(rec,item,tag)
		"grant","recall":
			if key!=item:
				changed = Ledger.helper(rec,item,action=="grant")
		"collect":
			changed = Ledger.collect(rec,story,now)
	if changed:
		if action not in ["serve","buy","apple","manual","bell","close","finish"]:
			accounts[key] = rec
		# A seat has just one live slip. Editing its hidden crate or tray
		# cannot change anyone else's offer, even while two shoppers pay.
		if action not in PRIVATE and (owned or action not in PERSONAL_STOCK):
			_touch(sky,now)
	return changed

func _can_serve(price: int) -> bool:
	return sign!=SHUT and price<=mini(BUDGET,purse()) and Ledger.can_sell(active(),RINGS,price)

func _serve(now: int, clerk: String) -> bool:
	if order.get("stage")!=Walk.WAIT or not _can_serve(order.price) or porter.served==day(now):
		return false
	porter.served = day(now)
	porter.spent += order.price
	Ledger.sale(active(),now,Ledger.CUSTOMER,clerk,RINGS,order.price)
	_reverse(now,true)
	return true

func _book(sky: Clock, now: int) -> void:
	if order or not sign or not _can_serve(active().prices[RINGS]):
		return
	if porter.served==day(now) or (porter.trip_day==day(now) and porter.calls>=MAX_TRIPS):
		return
	var start := now-now%DAY
	var when := maxi(maxi(start+BREAK,now+PACK),porter.retry)
	var wet := sky.weather_at(when).y>=Clock.RAIN_THRESHOLD
	if wet:
		when += SHOWER
	if when>start+LAST:
		return
	order = {stage=Walk.DUE,depart=when,back=0,wet=wet,price=active().prices[RINGS],paid=false}

func _reverse(now: int, paid: bool) -> void:
	if not order or order.stage==Walk.BACK:
		return
	if order.stage==Walk.DUE or now<=order.depart:
		order = {}
		return
	order.stage = Walk.BACK
	order.back = now
	order.paid = paid
	porter.retry = now+TRY_LATER

func _touch(sky: Clock, now: int, changed := true) -> void:
	# A visible step on the way to lunch need not tear down an open quote.
	if changed:
		version += 1
	_book(sky,now)
	due = until if keeper else NEVER
	match order.get("stage",""):
		Walk.DUE:
			due = mini(due,order.depart)
		Walk.WALK:
			due = mini(due,Walk.arrival(order))
		Walk.WAIT:
			due = mini(due,Walk.arrival(order)+(SELF_SERVICE if sign==HONESTY else PATIENCE))
		Walk.BACK:
			due = mini(due,Walk.returned(order))

## Each scheduled visit takes four transitions at most. Missing customers
## do not leave daily timers behind. A long clock step still ends the shift.
func advance(sky: Clock) -> bool:
	var now := floori(sky.elapsed_seconds())
	if now<due:
		return false
	while now>=due:
		var at := due
		var revision := false
		if keeper and at==until:
			_end(at)
			revision = true
		else:
			match order.stage:
				Walk.DUE:
					if porter.trip_day!=day(at):
						porter.trip_day = day(at)
						porter.calls = 0
					porter.calls += 1
					order.stage = Walk.WALK
				Walk.WALK:
					order.stage = Walk.WAIT
				Walk.WAIT:
					revision = sign==HONESTY and _serve(at,Ledger.BELL)
					if not revision:
						_reverse(at,false)
				Walk.BACK:
					order = {}
		_touch(sky,at,revision)
	return true

func snapshot() -> Dictionary:
	return {accounts=accounts,keeper=keeper,until=until,sign=sign,porter=porter,order=order}.duplicate(true)

func public_view() -> Dictionary:
	# No guest identity, private crate, income, craft record or permit list.
	var seller := active()
	return {occupied=keeper!="",sign=sign,order=order.duplicate(),shipment=porter.shipment,fruit=porter.fruit,
		stock=seller.get("stock",{}).duplicate(),
		prices=seller.get("prices",{}).duplicate()}

func restore(data: Dictionary, sky: Clock) -> void:
	accounts = data.accounts.duplicate(true)
	for rec in accounts.values():
		Ledger.restore(rec)
	keeper = data.keeper
	until = int(data.until)
	sign = int(data.sign)
	porter = data.porter.duplicate()
	for k in porter:
		porter[k] = int(porter[k])
	order = data.order.duplicate()
	if order:
		for k in ["depart","back","price"]:
			order[k] = int(order[k])
	_touch(sky,floori(sky.elapsed_seconds()))
	advance(sky)

## Reject a broken shift as a whole. Replacing just the shelf or purse
## with defaults would duplicate a sale already applied to someone's bag.
static func _purse_ok(p: Variant, today: int, now: int) -> bool:
	if not p is Dictionary or p.size()!=fresh().size() or not p.has_all(fresh().keys()):
		return false
	for field in ["shipment","served","trip_day"]:
		if not Goods.valid_count(p[field],today):
			return false
	if not Goods.valid_count(p.fruit,CRATE) or not Goods.valid_count(p.supplied,int(p.shipment)*CRATE):
		return false
	if (p.fruit==0)!=(p.shipment==0) or p.fruit>p.supplied or p.supplied-p.fruit>maxi(0,int(p.shipment)-1)*CRATE:
		return false
	if not Goods.valid_count(p.calls,MAX_TRIPS) or not Goods.valid_count(p.retry,now+TRY_LATER):
		return false
	if (p.calls==0)!=(p.trip_day==0) or p.served>p.trip_day or not Goods.valid_count(p.spent,int(p.served)*BUDGET):
		return false
	if (p.spent==0)!=(p.served==0) or (p.spent and (p.spent<Ledger.TAGS[RINGS][0] or int(p.spent)%2)):
		return false
	var balance := SEED_PURSE+int(p.supplied)*APPLE_COST-int(p.spent)
	return balance>=0 and balance<=Money.MAXIMUM

static func _visit_ok(shop: Dictionary, now: int) -> bool:
	var v: Variant = shop.order
	if not v is Dictionary:
		return false
	if not v:
		return true
	if v.size()!=VISIT.size() or not v.has_all(VISIT) or v.stage not in Walk.STAGES:
		return false
	if not v.wet is bool or not v.paid is bool or not Goods.valid_count(v.price,BUDGET) or int(v.price) not in Ledger.TAGS[RINGS]:
		return false
	if not Goods.valid_count(v.depart,now-now%DAY+LAST) or not Goods.valid_count(v.back,now):
		return false
	var at := int(v.depart)
	var p: Dictionary = shop.porter
	if at%DAY<BREAK or at%DAY>LAST or day(at)!=day(now):
		return false
	if v.stage!=Walk.DUE and (now<at or p.trip_day!=day(at)):
		return false
	var arrived := Walk.arrival(v)
	if v.stage==Walk.BACK:
		return v.back>at and v.back<=arrived+PATIENCE and v.paid==(p.served==day(at)) and (
			not v.paid or (v.back>=arrived and p.spent>=v.price)) and p.retry==v.back+TRY_LATER
	if v.paid or v.back or not shop.sign or p.served==day(at) or at<p.retry:
		return false
	if v.stage==Walk.DUE and p.trip_day==day(at) and p.calls>=MAX_TRIPS:
		return false
	if v.stage==Walk.WAIT and now<arrived:
		return false
	var seller: Dictionary = shop.accounts[shop.keeper]
	return v.price<=SEED_PURSE+p.supplied*APPLE_COST-p.spent and Ledger.can_sell(seller,RINGS,int(v.price))

static func valid(data: Variant, world: Variant, players := {"host":true}) -> bool:
	if not data is Dictionary or data.size()!=FIELDS.size() or not data.has_all(FIELDS):
		return false
	if not Clock.valid(world):
		# Legacy personal-only saves have no world clock or shop.
		# Compare scalars individually. Dictionary equality distinguishes
		# integer zero from the floating-point zero produced by JSON.
		return data.accounts is Dictionary and not data.accounts and data.keeper=="" and (
			Goods.valid_count(data.until,0) and Goods.valid_count(data.sign,0) and
			data.order is Dictionary and not data.order and _purse_ok(data.porter,0,0) and data.porter.retry==0)
	var now := (int(world.day)-1)*DAY+floori(world.seconds)
	if not data.accounts is Dictionary or not data.keeper is String or not Goods.valid_count(data.sign,HONESTY):
		return false
	if not _purse_ok(data.porter,day(now),now):
		return false
	var total := 0
	var last := 0
	var paid_days := {}
	for id in data.accounts:
		if not players.has(id) or not Ledger.valid(data.accounts[id],id,players,now):
			return false
		var rec: Dictionary = data.accounts[id]
		if rec.last_lunch:
			var served := int(rec.last_lunch)
			if paid_days.has(served):
				return false
			paid_days[served] = true
			total += int(rec.lunch_coin)
			last = maxi(last,served)
	if last!=data.porter.served or total!=data.porter.spent:
		return false
	if not Goods.valid_count(data.until,Ledger.LATEST):
		return false
	if data.keeper:
		if not data.accounts.has(data.keeper) or data.until!=now-now%DAY+CLOSE or now%DAY<OPEN:
			return false
	elif data.until or data.sign:
		return false
	return _visit_ok(data,now)
