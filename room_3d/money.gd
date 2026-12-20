extends RefCounted
## Every price, offer and balance is an integer count of Copper, including
## on the wire. Split only for display. One old Coin still buys a premium room.
const SILVER := 10
const GOLD := 10*SILVER
const OLD_LIMIT := 2147483647
const MAXIMUM := OLD_LIMIT*GOLD
const START := 5*GOLD
const ROOM := [GOLD,7*SILVER,GOLD,7*SILVER]
const UNITS := [GOLD,SILVER,1]
const LABELS := ["Gold","Silver","Copper"]
const RULE := "1 Gold = 10 Silver = 100 Copper"

static func pieces(copper: int) -> Array[int]:
	@warning_ignore("integer_division")
	return [copper/GOLD,(copper%GOLD)/SILVER,copper%SILVER]

static func wallet(copper: int) -> String:
	return "%dg  %ds  %dc" % pieces(copper)

static func amount(copper: int) -> String:
	if copper == 0:
		return "0 Copper"
	var parts := pieces(absi(copper))
	var words := PackedStringArray()
	for i in UNITS.size():
		if parts[i] > 0:
			words.append("%d %s" % [parts[i],LABELS[i]])
	return ("−" if copper<0 else "")+" ".join(words)

static func short(copper: int) -> String:
	if copper==0:
		return "0c"
	var parts := pieces(absi(copper))
	var words := PackedStringArray()
	for i in UNITS.size():
		if parts[i]>0:
			words.append("%d%s"%[parts[i],LABELS[i].left(1).to_lower()])
	return ("−" if copper<0 else "")+" ".join(words)

static func change(delta: int) -> String:
	return ("+" if delta>0 else "")+amount(delta)

static func after(balance: int, cost: int) -> String:
	return "Left   "+short(balance-cost) if balance>=cost else "Short   "+short(cost-balance)
