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
const NAMES := {"guild":"Adventurers’ Guild","bridge":"Bridge repairs",MARA:"Mara Venn", TOMA:"Toma", BOARD:"Market notices", STALL:"The Honey Loaf"}
const ROLES := {"guild":"Central Square","bridge":"Northern Road",MARA:"Baker", TOMA:"Scrivener", BOARD:"Central Square", STALL:"Mara’s stall"}
const FIRST := "first"
const READING := "reading"
const FILED := "filed"
const DELAYED := "delayed"
const OPEN := "open"
const METHODS := ["copy","witness","original"]
const VERSION := 8
const Shops := preload("res://room_3d/shop_catalog.gd")
var shop_id := ""
var tea_order := ""
var bread_sign := ""
const BISCUIT_PRICE: int = Goods.ITEMS.biscuit.buy
var in_tavern := false
const Toma := preload("res://room_3d/toma.gd")
var toma := Toma.new()
var late_table := false
var bee_bags := false
const Order := preload("res://room_3d/guild_order.gd")
var order := Order.new()
var in_guild := false
enum KeyState { ON_DESK, CARRIED, RETURNED }
const ROOMS := 4
var room_id := 0
var room_key := KeyState.ON_DESK
var chest := {}
var candle_lit := true
# Solo uses its own indoor checkpoint. The host already records world positions.
var indoor_point := []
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

func _lunch_invitation() -> bool:
	return deliveries > 0 and not toma.shared_lunch() and not toma.postponed

func objective() -> String:
	if order.active():
		return "Mara’s apples   %d/%d   ·   Bag %d"%[order.delivered,order.REQUIRED,bag.get("apple",0)]
	match permit:
		FIRST: return "Meet Mara outside the bakery"
		READING: return "Copy the names from the board" if seeking_witness else "Find Toma or visit Ink & Quill"
		FILED: return "Take the decision to Mara"
		DELAYED: return "See Toma again" if found_notice else "Check the square’s notice board"
		OPEN:
			if carrying_roll:
				return "Bring Toma his honey roll"
			if _lunch_invitation():
				return "Optional   ·   Join Toma for lunch"
			if deliveries:
				return "Market open   ·   Way home"
			return "Buy a honey roll for Toma"
	return ""

func target() -> String:
	if order.active():
		return MARA
	match permit:
		READING: return BOARD if seeking_witness else TOMA
		DELAYED: return TOMA if found_notice else BOARD
		OPEN:
			if carrying_roll or _lunch_invitation():
				return TOMA
			return "door" if deliveries > 0 else STALL
	return MARA

func _page(line: String, options: Array = []) -> Dictionary:
	return {"line":line, "options":options}

func page(who: String) -> Dictionary:
	if who in Shops.SUPPLIES:
		return Shops.lesson(self,who)
	if who=="signboard":
		return _page("Mara asked how to spell ‘irresistible’. Kit asked how big the board was. Choose the sample to hang in Honey Loaf.",[
			["warm","WARM"],["still","STILL WARM"]])
	if who=="service":
		var options := []
		for tea in Shops.TEAS:
			options.append([tea,Shops.TEAS[tea]])
		var greeting := "The first pot is on the house. So is the second. Which shall I pour?"
		if tea_order:
			greeting = "%s again? I remember. Or would you like to try something new?"%Shops.TEAS[tea_order]
		return _page(greeting,options)
	if who in Shops.RECIPES:
		return Shops.recipe_page(self,who)
	if who=="nia":
		return _page("Mara’s minding the street counter. You can bake at the brick oven on the left. Bring an apple and I’ll supply the rest.",[
			["biscuit","Honey biscuit   −%d Coin"%BISCUIT_PRICE,coins>=BISCUIT_PRICE and bag.get("biscuit",0)<Goods.STACK_LIMIT]])
	if who == "bar":
		return _page("Mara’s honey biscuits for the road? Water’s on the house.",[
			["biscuit","Honey biscuit   −%d Coin"%BISCUIT_PRICE,coins>=BISCUIT_PRICE and bag.get("biscuit",0)<Goods.STACK_LIMIT],
			["water","Glass of water"]])
	if who == "scribe":
		var desk := _market_page(TOMA)
		desk.line = "Ink & Quill   ·   Leave your papers in the register. The clerk on duty handles deliveries and permits."
		if carrying_roll:
			desk.line = "The clerk can take Toma’s roll and pay you from his envelope."
		if permit==FIRST:
			desk.options = []
		return desk
	if who in Order.PAGES:
		return order.page(self,who)
	var result := _market_page(who)
	if who == TOMA:
		return toma.page(self,result)
	if who == BOARD and late_table:
		result.line += "\nLATE LUNCH   ·   Bring a cup. I have the other one.   — Toma"
	if who == MARA and bee_bags and permit == OPEN:
		result.line += "\nThe bees on my bags? Toma drew them. I paid him. Then I took him to lunch. In that order."
	if who == STALL and bee_bags and permit == OPEN:
		result.line += "\nA round little bee in Toma’s ink guards each paper bag."
	return order.baker_page(self,result) if who==MARA else result

func _market_page(who: String) -> Dictionary:
	match who:
		"guild":
			return _page("Welcome to the Adventurers’ Guild. Visitors are welcome inside. For the Northern Road, follow the teal banners around the east end of the hall.", [
				["enter","Enter guild"],["find_bridge","Show me the road"]])
		"bridge":
			return _page("Crossing closed. The middle span needs new boards. Please turn back at the barrier and take the Northern Road to Central Square.")
		MARA:
			match permit:
				FIRST:
					return _page("See that shuttered stall? It was Mum’s. The ink’s washed off my permit and the bell’s due any minute. Could you help me get a fresh copy?", [
						["charge","Accept the tip   +%d Coin"%READING_FEE,coins <= Goods.MAX_COIN - READING_FEE],
						["gift","Help for free"]])
				READING:
					return _page("Toma keeps a copy of every permit. If he’s out, the clerk at Ink & Quill can help.")
				FILED:
					if method == "original":
						return _page("They can’t make out my name. I suppose the shutters stay down. Unless… did anyone else see me sign the book?",[["delay","Look for a witness"]])
					var proof := "Toma’s copy" if method == "copy" else "the witness list"
					return _page("They accepted %s! Come on, help me lift the shutters. I can almost smell Mum’s honey rolls already."%proof,[["open","Open the stall together"]])
				DELAYED:
					return _page("Even one name would do. Have a look on the notice board by the square, then take it back to Toma.")
				OPEN:
					var welcome := "You helped me for free. You get the family price." if gifted else "Best coin I ever spent. Thank you!"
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
	if who=="signboard" and action in Shops.SIGNS:
		bread_sign = action
		return "Your sign in Honey Loaf   ·   "+Shops.SIGNS[action]
	if action=="supply" and who in Shops.SUPPLIES:
		return Shops.supply(self,who)
	if who=="service" and action in Shops.TEAS:
		tea_order = action
		return "Tea is ready   ·   "+Shops.TEAS[tea_order]
	if who == TOMA and action.begins_with("lunch_"):
		met_toma = true
		toma.choose(self,action)
		return toma.step
	if action in ["register","sign","apples","collect"]:
		return order.act(self,who,action)
	match action:
		"make": return Shops.make(self,who)
		"biscuit":
			return inventory_action("buy","biscuit",MARA)
		"water":
			return "Pip sets out a cool glass of water.   ·   On the house"
		"meet":
			met_toma = true
			return "Mara is waiting by the bakery"
		"charge", "gift":
			gifted = action == "gift"
			permit = READING
			if not gifted:
				coins += READING_FEE
			return "Find Toma or visit Ink & Quill"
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
			if _lunch_invitation():
				return "Talk to Toma again   ·   He has a question"
			return "Lunch delivered   ·   Toma remembers your help"
	return ""

func snapshot() -> Dictionary:
	return {"version":VERSION,"coins":coins,"permit":permit,"method":method,
		"toma":toma.snapshot(),"late_table":late_table,"bee_bags":bee_bags,
		"guild":order.snapshot(),"in_guild":in_guild,"in_tavern":in_tavern,"shop_id":shop_id,"tea_order":tea_order,"bread_sign":bread_sign,
		"bag":bag.duplicate(),"equipped":equipped,
		"room_id":room_id,"room_key":room_key,"chest":chest.duplicate(),"candle_lit":candle_lit,
		"gifted":gifted,"found_notice":found_notice,"met_toma":met_toma,"seeking_witness":seeking_witness,
		"delayed_once":delayed_once,"carrying_roll":carrying_roll,
		"deliveries":deliveries,"outside":outside}

static func upgrade(data: Dictionary) -> void:
	if data.get("version") == 1:
		data.version = 2
		data.bag = {}
		data.equipped = ""
	if data.get("version") == 2:
		data.version = 3
		data.room_id = 0
		data.room_key = KeyState.ON_DESK
		data.chest = {}
		data.candle_lit = true
		# A pre-lodge visitor needs to wake beside their key once. Preserve
		# invalid field types so the normal backup recovery can reject them.
		if data.get("outside") is bool:
			data.outside = false
		data.erase("indoor_point")
	if data.get("version")==3:
		data.version = 4
		data.guild = Order.new().snapshot()
		data.in_guild = false
	if data.get("version")==4:
		data.version = 5
		data.toma = Toma.new().snapshot()
		data.late_table = false
		data.bee_bags = false
	if data.get("version")==5:
		data.version = 6
		data.in_tavern = false
	if data.get("version")==6:
		data.version = 7
		data.shop_id = ""
		data.tea_order = ""
	if data.get("version")==7:
		data.version = VERSION
		data.bread_sign = ""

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
	if data.bread_sign!="" and data.bread_sign not in Shops.SIGNS:
		return false
	if data.tea_order!="" and data.tea_order not in Shops.TEAS:
		return false
	if data.shop_id not in Shops.IDS or (data.shop_id!="" and (data.outside or data.in_guild or data.in_tavern)):
		return false
	if data.in_tavern and (data.in_guild or data.outside):
		return false
	if not Toma.valid(data.toma):
		return false
	if data.permit != OPEN and (data.late_table or data.bee_bags):
		return false
	if not data.deliveries and (data.toma.habit or data.toma.club or data.toma.sketch or data.toma.postponed):
		return false
	if (data.toma.club and not data.late_table) or (data.toma.sketch and not data.bee_bags):
		return false
	if not Order.valid(data.guild) or (data.in_guild and data.outside):
		return false
	if not Goods.valid_count(data.room_id,ROOMS-1) or not Goods.valid_count(data.room_key,KeyState.RETURNED):
		return false
	if not Goods.valid_bag(data.chest,"") or not Goods.valid_bag(data.bag,data.equipped):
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
	tea_order = data.tea_order
	bread_sign = data.bread_sign
	toma.restore(data.toma)
	order.restore(data.guild)
	room_id = int(data.room_id)
	room_key = int(data.room_key)
	candle_lit = data.candle_lit
	chest = {}
	for item in data.chest:
		chest[item] = int(data.chest[item])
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
		upgrade(data)
		if not _valid(data):
			continue
		if data.has("world") and not WorldTime.valid(data.world):
			continue
		indoor_point = []
		var point = data.get("indoor_point",[])
		if point is Array and point.size()==3 and point.all(func(v): return (v is float or v is int) and is_finite(v)):
			indoor_point = point
		saved_time = data.get("world",{})
		var shape := snapshot()
		for key in shape:
			if key not in ["version","guild","toma","bag","equipped","chest","room_id","room_key","candle_lit"]:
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
	if not outside and not indoor_point.is_empty():
		checkpoint.indoor_point = indoor_point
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
