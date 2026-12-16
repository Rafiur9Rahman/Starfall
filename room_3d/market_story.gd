extends RefCounted
## The wallet belongs to the visiting player. The permit belongs to the town.
## Actions are checked against the current conversation before money changes hands.
const Goods := preload("res://room_3d/goods.gd")
const WorldTime := preload("res://room_3d/world_time.gd")
const START_COIN := 5
const MAX_DELIVERIES := 2147483647
const READING_FEE := 1
const COPY_FEE := 2
const ROLL_PRICE := 2
const FRIEND_PRICE := 1
const LUNCH_TIP := 3
const MARA := "mara"
const TOMA := "toma"
const BOARD := "board"
const STALL := "stall"
const NAMES := {MARA:"Mara Venn", TOMA:"Toma", BOARD:"Market notices", STALL:"The Honey Loaf"}
const ROLES := {MARA:"Baker", TOMA:"Scrivener", BOARD:"Central Square", STALL:"Mara’s stall"}
const FIRST := "first"
const READING := "reading"
const FILED := "filed"
const DELAYED := "delayed"
const OPEN := "open"
const METHODS := ["copy","witness","original"]
const VERSION := 2
const SAVE := "user://starfall_market.json"

var coins := START_COIN
var bag: Dictionary = {}
var equipped := ""
var permit := FIRST
var method := ""
var gifted := false
var found_notice := false
var seeking_witness := false
var met_toma := false
var delayed_once := false
var carrying_roll := false
var deliveries := 0
var outside := false
var save_locked := false
var recovered := false
# Optional in solo checkpoints. Party clocks travel separately from wallets.
var saved_time := {}

func price() -> int:
	return FRIEND_PRICE if gifted else ROLL_PRICE

# The room or host checks proximity and pickup availability. The same inventory
# rules apply in both modes, independent of the permit and Toma's delivery.
func inventory_action(kind: String, item: String, who: String = "") -> String:
	if not Goods.ITEMS.has(item):
		return ""
	var entry: Dictionary = Goods.ITEMS[item]
	var count: int = bag.get(item,0)
	match kind:
		"gather":
			if item not in Goods.GATHERABLE or count >= Goods.STACK_LIMIT:
				return ""
			bag[item] = count + 1
			return "Picked up %s"%entry.name
		"buy":
			if who != entry.vendor or entry.buy <= 0 or coins < entry.buy or count >= Goods.STACK_LIMIT:
				return ""
			coins -= entry.buy
			bag[item] = count + 1
			return "Bought %s   ·   −%d Coin"%[entry.name,entry.buy]
		"sell":
			if who not in [MARA,TOMA] or Goods.available(self,item) == 0 or coins > Goods.MAX_COIN - entry.sell:
				return ""
			if count == 1:
				bag.erase(item)
			else:
				bag[item] = count - 1
			coins += entry.sell
			return "Sold %s   ·   +%d Coin"%[entry.name,entry.sell]
		"equip":
			if not entry.wearable or count < 1 or equipped == item:
				return ""
			equipped = item
			return "Wearing %s"%entry.name
		"unequip":
			if equipped != item:
				return ""
			equipped = ""
			return "Put away %s"%entry.name
	return ""

func objective() -> String:
	match permit:
		FIRST: return "Meet Mara outside the bakery"
		READING: return "Copy the names from the board" if seeking_witness else "Find Toma by the square"
		FILED: return "Take the decision to Mara"
		DELAYED: return "See Toma again" if found_notice else "Check the square’s notice board"
		OPEN:
			if carrying_roll:
				return "Bring Toma his honey roll"
			if deliveries:
				return "Market open   ·   Way home"
			return "Buy a honey roll for Toma"
	return ""

func target() -> String:
	match permit:
		READING: return BOARD if seeking_witness else TOMA
		DELAYED: return TOMA if found_notice else BOARD
		OPEN:
			if carrying_roll:
				return TOMA
			return "door" if deliveries > 0 else STALL
	return MARA

func _page(line: String, options: Array = []) -> Dictionary:
	return {"line":line, "options":options}

func page(who: String) -> Dictionary:
	match who:
		MARA:
			match permit:
				FIRST:
					return _page("See that shuttered stall? It was Mum’s. The ink’s washed off my permit and the bell’s due any minute. Can you read my chances?", [
						["charge","Read her fortune   +%d Coin"%READING_FEE,coins <= Goods.MAX_COIN - READING_FEE],
						["gift","Offer a free reading"]])
				READING:
					return _page("Two pens crossing… you reckon that means Toma can help? Look for the green coat by the fountain. He keeps a copy of everything.")
				FILED:
					if method == "original":
						return _page("They can’t make out my name. I suppose the shutters stay down. Unless… did anyone else see me sign the book?",[["delay","Look for a witness"]])
					var proof := "Toma’s copy" if method == "copy" else "the witness list"
					return _page("They accepted %s! Come on, help me lift the shutters. I can almost smell Mum’s honey rolls already."%proof,[["open","Open the stall together"]])
				DELAYED:
					return _page("Even one name would do. Have a look on the notice board by the square, then take it back to Toma.")
				OPEN:
					var welcome := "You never took a coin for that reading. You get the family price." if gifted else "Best coin I ever spent, that reading."
					if delayed_once:
						welcome += " Thanks for coming back."
					return _bread(welcome)
		TOMA:
			if carrying_roll:
				return _page("Is that warm honey I smell? I’ve been writing since dawn. Three coins for the roll and the trip. Mind the ink!",[
					["deliver","Hand over the roll   +%d Coin"%LUNCH_TIP,coins <= Goods.MAX_COIN - LUNCH_TIP and deliveries < MAX_DELIVERIES]])
			match permit:
				FIRST:
					if met_toma:
						return _page("Still looking? Follow the smell of warm bread. Mara’s just outside the bakery.")
					return _page("Toma, at your service. I’m copying out the market register. Poor Mara’s name is hardly a smudge. Have you seen her outside the bakery?",[["meet","I’ll look for her"]])
				READING, DELAYED:
					var intro := "Back about that smudge?" if met_toma else "Mara’s stall, is it?"
					var actions := [["copy","Pay for a copy   −%d Coin"%COPY_FEE, coins >= COPY_FEE]]
					if found_notice:
						actions.append(["witness","Show the witness list   ·   Free"])
					if permit == READING:
						actions.append(["original","Risk the faded original"])
					if not found_notice:
						actions.append(["seek","Look for witnesses"])
					var detail := "I can file the witness list for free." if found_notice else "A witness would do for free. Try the notice board."
					return _page("%s I can rush a certified copy for %d Coin. %s"%[intro,COPY_FEE,detail], actions)
				FILED:
					return _page("Decision’s in that envelope. Let Mara break the seal herself, will you?")
				OPEN:
					return _page("If you pass the stall, bring me another honey roll. Three coins, just like last time." if deliveries else "One more thing. Bring me a honey roll from Mara’s stall and I’ll pay you three coins.")
		BOARD:
			if permit == OPEN:
				return _page("STALL 7   ·   Permit granted to Mara Venn, baker. Trading from the first bell. Fresh rolls until the tray runs out.")
			return _page("PUBLIC REGISTER   ·   Stall 7. Two witnesses saw Mara Venn sign for her mother’s pitch. A witness list may replace a damaged permit.",
				[] if found_notice else [["notice","Copy the witnesses’ names"]])
		STALL:
			if permit == OPEN:
				return _bread("Fresh from Mara’s oven. Leave your coins in the little brass dish.")
			return _page("The shutters are locked. A floury hand has written “Back soon, I hope.   — Mara”")
	return _page("")

func _bread(line: String) -> Dictionary:
	if carrying_roll:
		return _page(line+" Hurry, Toma’s roll is still warm.")
	return _page(line+" Toma pays three coins for a delivery.",[["buy","Buy a honey roll   −%d Coin"%price(),coins >= price() and deliveries < MAX_DELIVERIES]])

func act(who: String, action: String) -> String:
	var allowed := false
	for option in page(who).options:
		if option[0] == action and (option.size() < 3 or option[2]):
			allowed = true
			break
	if not allowed:
		return ""
	match action:
		"meet":
			met_toma = true
			return "Mara is waiting by the bakery"
		"charge", "gift":
			gifted = action == "gift"
			permit = READING
			if not gifted:
				coins += READING_FEE
			return "You see two crossed pens in the cards"
		"notice":
			found_notice = true
			seeking_witness = false
			return "Witness list copied"
		"seek":
			seeking_witness = true
			met_toma = true
			return "Look on the board between the bakery and the square"
		"copy", "original", "witness":
			met_toma = true
			seeking_witness = false
			method = action
			if method == "copy":
				coins -= COPY_FEE
			permit = FILED
			return "Sealed decision received   ·   Return to Mara"
		"delay":
			delayed_once = true
			method = ""
			permit = DELAYED
			return "Permit delayed   ·   A witness can help"
		"open":
			permit = OPEN
			return "The Honey Loaf is open!"
		"buy":
			coins -= price()
			carrying_roll = true
			return "Honey roll packed for Toma"
		"deliver":
			carrying_roll = false
			coins += LUNCH_TIP
			deliveries += 1
			return "Lunch delivered   ·   Toma remembers your help"
	return ""

func snapshot() -> Dictionary:
	return {"version":VERSION,"coins":coins,"permit":permit,"method":method,
		"bag":bag.duplicate(),"equipped":equipped,
		"gifted":gifted,"found_notice":found_notice,"met_toma":met_toma,"seeking_witness":seeking_witness,
		"delayed_once":delayed_once,"carrying_roll":carrying_roll,
		"deliveries":deliveries,"outside":outside}

func _valid(data: Dictionary) -> bool:
	var shape := snapshot()
	for key in shape:
		if not data.has(key):
			return false
		var value = data[key]
		if shape[key] is int:
			if not Goods.valid_count(value,MAX_DELIVERIES if key == "deliveries" else Goods.MAX_COIN):
				return false
		elif typeof(value) != typeof(shape[key]):
			return false
	if not Goods.valid_bag(data.bag,data.equipped):
		return false
	if data.version != VERSION or data.permit not in [FIRST,READING,FILED,DELAYED,OPEN]:
		return false
	if data.permit in [FILED,OPEN]:
		if data.method not in METHODS or (data.method == "witness" and not data.found_notice):
			return false
		if data.permit == OPEN and data.method == "original":
			return false
	elif data.method != "":
		return false
	return data.permit == OPEN or (not data.carrying_roll and data.deliveries == 0)

func _restore_bag(data: Dictionary) -> void:
	bag = {}
	for item in data.bag:
		bag[item] = int(data.bag[item])
	equipped = data.equipped

func restore(path: String) -> String:
	if path.is_empty():
		return ""
	for file in [path,path+".bak"]:
		if not FileAccess.file_exists(file):
			continue
		save_locked = true
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(file)) != OK or not parser.data is Dictionary:
			continue
		var data: Dictionary = parser.data
		if not (data.get("version") is float or data.get("version") is int):
			continue
		if data.version > VERSION:
			return "Newer 3D save found. Autosave off."
		if data.version == 1:
			# The first format already stored the quest roll separately.
			data.version = VERSION
			data.bag = {}
			data.equipped = ""
		if not _valid(data):
			continue
		if data.has("world") and not WorldTime.valid(data.world):
			continue
		saved_time = data.get("world",{})
		var shape := snapshot()
		for key in shape:
			if key not in ["version","bag","equipped"]:
				set(key, int(data[key]) if shape[key] is int else data[key])
		_restore_bag(data)
		save_locked = false
		recovered = file != path
		return "Restored your backup" if recovered else ""
	return "Could not load 3D save. Autosave off." if save_locked else ""

func save(path: String) -> Error:
	if path.is_empty():
		return OK
	if save_locked:
		return ERR_FILE_NO_PERMISSION
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	var checkpoint := snapshot()
	if not saved_time.is_empty():
		checkpoint.world = saved_time
	var written := file.store_string(JSON.stringify(checkpoint))
	file.flush()
	var err := file.get_error()
	file.close()
	if not written or err != OK:
		return ERR_FILE_CANT_WRITE
	# Don't replace the last working backup with a corrupt primary.
	if FileAccess.file_exists(path) and not recovered:
		err = DirAccess.rename_absolute(path,path+".bak")
		if err != OK:
			return err
	err = DirAccess.rename_absolute(path+".tmp",path)
	if err == OK:
		recovered = false
	return err
