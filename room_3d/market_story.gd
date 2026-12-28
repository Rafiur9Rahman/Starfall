extends RefCounted
## The wallet belongs to the visiting player. The permit belongs to the town.
## Actions are checked against the current conversation before money changes hands.
const Money := preload("res://room_3d/money.gd")
const Goods := preload("res://room_3d/goods.gd")
const WorldTime := preload("res://room_3d/world_time.gd")
const START_COIN := Money.START
const MAX_DELIVERIES := 2147483647
const READING_FEE := 3*Money.SILVER
const COPY_FEE := 2*Money.SILVER
const ROLL_PRICE := 2*Money.SILVER
const FRIEND_PRICE := Money.SILVER
const LUNCH_TIP := 3*Money.SILVER
const MARA := "mara"
const TOMA := "toma"
const BOARD := "board"
const STALL := "stall"
const Mill := preload("res://room_3d/mill_yard.gd")
const NAMES := {"bess":"Bess","sorrel":"Sorrel","fen":"Fen","guild":"Adventurers’ Guild","bridge":"North Bridge",MARA:"Mara Venn", TOMA:"Toma", BOARD:"Market notices", STALL:"The Honey Loaf"}
const ROLES := {"bess":"Suncrest miller","sorrel":"Miller","fen":"Mill kitchen","guild":"Central Square","bridge":"Northern Road",MARA:"Baker", TOMA:"Scrivener", BOARD:"Central Square", STALL:"Stall 7"}
const FIRST := "first"
const READING := "reading"
const FILED := "filed"
const DELAYED := "delayed"
const OPEN := "open"
const METHODS := ["copy","witness","original"]
const Homes := preload("res://room_3d/cottage_book.gd")
const Store := preload("res://room_3d/quay_store.gd")
const VERSION := 32
const FIRST_OAK := 31
const FIRST_HOMES := 29
const FIRST_WARES := 30
const DepthLog := preload("res://room_3d/deep_log.gd")
const Share := preload("res://room_3d/deep_share.gd")
const Memories := preload("res://room_3d/life_memory.gd")
const Lives := preload("res://room_3d/life_records.gd")
var memories := Memories.new()
const Wildlife := preload("res://room_3d/wild_pack.gd")
const Flour := preload("res://room_3d/suncrest_delivery.gd")
var flour := Flour.new()
const Whistle := preload("res://room_3d/horse_whistle.gd")
const Apron := preload("res://room_3d/apron_cloth.gd")
var apron := Apron.new()
const Ward := preload("res://room_3d/window_story.gd")
var ward := Ward.new()
const After := preload("res://room_3d/after_hours.gd")
var after := After.new()
const Ties := preload("res://room_3d/town_ties.gd")
var ties := Ties.new()
const Meals := preload("res://room_3d/meal_plan.gd")
const Evening := preload("res://room_3d/first_evening.gd")
var evening := Evening.new()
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
# An unused paid room stays yours during outings. An overnight stay ends at checkout.
var checkout_due := false
var chest := {}
var candle_lit := true
# Solo keeps optional positions outside the commerce and network snapshot.
var indoor_point := []
var street_point := []
const Looks := preload("res://room_3d/character_look.gd")
# Local only. Player appearance never enters a hosted wallet.
var traveller := {}
# Only a confirmed solo New Game creates this record. It stays outside
# snapshot(), the personal state used by the host and its guests.
var arrival := {}
const SAVE := Looks.LEGACY_GAME

var coins := START_COIN
var box_slots := Goods.BASE_SPACE
var bag: Dictionary = {}
var equipped := ""
var permit := FIRST
var method := ""
var gifted := false
var found_notice := false
var satiety := Meals.START
var horse := ""
var rest := Meals.REST_CAP
var hungry_seconds := 0
var last_breakfast := 0
var checkout_day := 0
var rest_clock := 0.0
var appetite_clock := 0.0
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
var saved_cooldowns := {}
var saved_habitats := []
var saved_depths := DepthLog.new().snapshot()
var saved_homes := {}
var saved_wares := Store.new().snapshot()
var finds := Share.new()
var saved_living := {}

func start_adventurer() -> bool:
	if evening.origin or arrival or room_key!=KeyState.ON_DESK or horse:
		return false
	if not evening.choose(self,Evening.ADVENTURER):
		return false
	evening.pinned = ""
	arrival = {assisted=false,welcomed=false}
	room_key = KeyState.CARRIED
	return true

static func _valid_arrival(record, origin: String) -> bool:
	return record is Dictionary and (record.is_empty() or (origin==Evening.ADVENTURER and
			record.size()==2 and record.get("assisted") is bool and record.get("welcomed") is bool))

func price() -> int:
	return FRIEND_PRICE if gifted else ROLL_PRICE

# The room or host checks proximity and pickup availability. The same inventory
# rules apply in both modes, independent of the permit and Toma's delivery.
func can_eat_here(item: String) -> bool:
	return item in Goods.GATHERABLE and item in Meals.RESTORE and satiety<Meals.CAP and not Goods.can_add(self,item)

# Prices and pack limits come from the same catalogue at every verified
# seller. The caller must establish the venue and the offered item first.
func purchase(item:String) -> String:
	var entry:Dictionary = Goods.ITEMS[item]
	if entry.buy<=0 or coins<entry.buy or not Goods.can_add(self,item):
		return ""
	coins -= entry.buy
	bag[item] = bag.get(item,0)+1
	return "Bought %s   ·   −%s"%[entry.name,Money.amount(entry.buy)]

func inventory_action(kind: String, item: String, who: String = "") -> String:
	if kind=="expand":
		return Goods.expand(self,item)
	if not Goods.ITEMS.has(item):
		return ""
	var entry: Dictionary = Goods.ITEMS[item]
	var count: int = bag.get(item,0)
	match kind:
		"eat":
			return Meals.snack(self,item)
		"eat_here":
			if not can_eat_here(item):
				return ""
			Meals.restore(self,Meals.RESTORE[item])
			return "Ate %s   ·   %d%% full"%[entry.name.to_lower(),Meals.percent(self)]
		"gather":
			if item not in Goods.GATHERABLE or not Goods.can_add(self,item):
				return ""
			bag[item] = count + 1
			return "Picked up %s"%entry.name
		"buy":
			return purchase(item) if who==entry.vendor else ""
		"sell":
			if entry.sell<=0 or who not in Shops.VENDORS.values() or Goods.available(self,item) == 0 or coins > Goods.MAX_COIN - entry.sell:
				return ""
			if count == 1:
				bag.erase(item)
			else:
				bag[item] = count - 1
			coins += entry.sell
			return "Sold %s   ·   +%s"%[entry.name,Money.amount(entry.sell)]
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
	if flour.carrying():
		return "Flour to the Sleeping Stag   ·   Reception"
	if evening.pinned:
		return evening.objective(bag)
	if order.active():
		return "Mara’s apples   %d/%d   ·   In box %d"%[order.delivered,order.REQUIRED,bag.get("apple",0)]
	match permit:
		FIRST:
			if arrival:
				return "Explore   ·   Item Box → Whistle" if not horse else "Explore Starfall"
			return "Meet Mara outside the bakery"
		READING: return "Copy the names from the board" if seeking_witness else "Find Toma or visit Ink & Quill"
		FILED: return "Bring the seal to Mara"
		DELAYED: return "See Toma again" if found_notice else "Check the square’s notice board"
		OPEN:
			if carrying_roll:
				return "Bring Toma his honey roll"
			if _lunch_invitation():
				return "Optional   ·   Join Toma for lunch"
			if deliveries:
				return "Visit the lodge table to sew a square" if apron.waiting(self)>=0 else "Explore   ·   Read the market board"
			return "Stall 7   ·   Buy Toma a honey roll"
	return ""

func target() -> String:
	if flour.carrying():
		return "door"
	if evening.pinned:
		return evening.target(bag)
	if order.active():
		return MARA
	match permit:
		FIRST:
			# On a new solo visit meeting Mara is a choice. Leave the
			# compass free until the visitor takes work or sets a pin.
			if arrival:
				return ""
		READING: return BOARD if seeking_witness else TOMA
		DELAYED: return TOMA if found_notice else BOARD
		OPEN:
			if carrying_roll or _lunch_invitation():
				return TOMA
			return ("door" if apron.waiting(self)>=0 else BOARD) if deliveries>0 else STALL
	return MARA

func _page(line: String, options: Array = []) -> Dictionary:
	return {"line":line, "options":options}

func page(who: String) -> Dictionary:
	if who=="bess":
		return order.tin.counter(who,self,flour.page())
	if who in Ward.PAGES:
		return ward.page(self,who)
	if who in After.PAGES:
		return after.page(self,who)
	if who in Ties.PAIR:
		return ties.page(self,who)
	if who in Mill.WORK:
		return Mill.page(self,who)
	if who in Shops.SUPPLIES:
		return order.contracts.at_counter(self,who,Shops.lesson(self,who))
	if who=="signboard":
		return _page("Mara asked how to spell ‘irresistible’. Kit asked how big the board was. Choose the sample to hang in Honey Loaf.",[
			["warm","WARM"],["still","STILL WARM"]])
	if who=="service":
		var options := []
		for tea in Shops.TEAS:
			options.append([tea,Shops.TEAS[tea]])
		var greeting := "Would you like a taste before choosing? Take a seat for a full pot and biscuits."
		if tea_order:
			greeting = "%s again? I remember. Or would you like to try something new?"%Shops.TEAS[tea_order]
		return _page(greeting,options)
	if who in Shops.RECIPES:
		return Shops.recipe_page(self,who)
	if who=="nia":
		var hello := "Can I get you a biscuit to take out? If you’re staying, take a seat and we’ll bring the menu over."
		if evening.ready_to_serve(bag):
			hello = "I’ll wrap it for you. If anyone asks, that extra bit of honey in the middle was an accident. Straight back to the lodge now!"
		elif evening.pinned==Evening.TRAY:
			hello = "You’re helping with supper? Leave an apple by the oven on the left. I’ll put a biscuit in for the late shift."
		elif evening.tray==Evening.Stage.PAID:
			hello = "Someone came in asking for ‘the biscuit from the lodge’. Looks like you’ve got a regular."
		return _page(hello,[
			["biscuit","Honey biscuit   −%s"%Money.amount(BISCUIT_PRICE),coins>=BISCUIT_PRICE and Goods.can_add(self,"biscuit")]])
	if who == "bar":
		return _page("Mara’s honey biscuits for the road? Water’s on the house.",[
			["biscuit","Honey biscuit   −%s"%Money.amount(BISCUIT_PRICE),coins>=BISCUIT_PRICE and Goods.can_add(self,"biscuit")],
			["water","Glass of water"]])
	if who == "scribe":
		var desk := _market_page(TOMA)
		desk.line = "I’m Orin. Looking for a book? I keep the town register when Toma steps out."
		if carrying_roll:
			desk.line = "Toma left three Silver in this envelope. I can pass the roll along if you like."
		elif permit==FIRST:
			desk.options = []
		elif permit in [READING,DELAYED]:
			desk.line = "Mara’s permit? I can issue a copy for two Silver, or stamp it for free if you have the two names from the notice board."
		return order.tin.counter(who,self,desk)
	if who=="bridge":
		var notice := _market_page(who)
		if evening.pinned==Evening.WATCH and evening.watch==Evening.Stage.OPEN:
			notice = evening.bridge_page()
		elif evening.beacon:
			notice.line = "The lamp burns blue above North Bridge. Stay on stone for Suncrest. The dirt tracks lead into dangerous country."
		notice.options.append(["find_suncrest","Mark Suncrest Oven on my map"])
		return notice
	if who in Order.PAGES:
		var sheet := order.page(self,who)
		return evening.report_page(self,sheet) if who==Order.DESK else sheet
	var result := _market_page(who)
	if who == TOMA:
		return order.tin.counter(who,self,toma.page(self,result))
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
			return _page("The teal banners lead to North Bridge. Walk across for Suncrest’s white sails. Nell still needs a hand with the lamp.",[["find_bridge","Mark the bridge on my map"]])
		"bridge":
			return _page("Suncrest   ·   1,080 m north. Both paved roads meet at the trough. Stay on stone past Pine Rest and the beacon, then follow the white sails. The dirt trails are dangerous.")
		MARA:
			match permit:
				FIRST:
					return _page("Mum sold her first roll at Stall 7, just across the lane. Now it’s mine, but the rain ruined my permit. Can you take it to Toma?", [
						["charge","I’ll go   +%s"%Money.amount(READING_FEE),coins <= Goods.MAX_COIN - READING_FEE],
						["gift","No charge. I’ll help."]])
				READING:
					return _page("Toma keeps a copy at Ink & Quill, past the notice board. Ask Orin at the desk if he’s out.")
				FILED:
					if method == "original":
						return _page("They can’t make out my name. I suppose the shutters stay down. Unless… did anyone else see me sign the book?",[["delay","Look for a witness"]])
					var proof := "Toma’s copy" if method == "copy" else "the witness list"
					return _page("They accepted %s! Is that the seal? Look, my name’s right below Mum’s. We can sell her rolls at Stall 7 again."%proof,[["open","Give Mara the stamped permit"]])
				DELAYED:
					return _page("Even one name would do. Have a look on the notice board by the square, then take it back to Toma.")
				OPEN:
					var welcome := "You helped me for free. Let me give you the family price." if gifted else "See the rolls across the lane? Same recipe as Mum’s. Thank you."
					if delayed_once:
						welcome += " Thanks for coming back."
					return _bread(welcome)
		TOMA:
			if carrying_roll:
				return _page("Is that warm honey I smell? I’ve been writing since dawn. Three Silver for the roll and the trip. Mind the ink!",[
					["deliver","Hand over the roll   +%s"%Money.amount(LUNCH_TIP),coins <= Goods.MAX_COIN - LUNCH_TIP and deliveries < MAX_DELIVERIES]])
			match permit:
				FIRST:
					if met_toma:
						return _page("Still looking? Follow the smell of warm bread. Try Honey Loaf. When it rains Mara helps Nia at the counter.")
					return _page("I’m Toma. Here, have a look. There should be a name beside Stall 7. Have you met Mara at the bakery?",[["meet","I’ll look for her"]])
				READING, DELAYED:
					var intro := "Back about that smudge?" if met_toma else "Mara’s stall, is it?"
					var actions := [["copy","Pay for a copy   −%s"%Money.amount(COPY_FEE), coins >= COPY_FEE]]
					if found_notice:
						actions.append(["witness","Show the witness list   ·   Free"])
					if permit == READING:
						actions.append(["original","Risk the faded original"])
					if not found_notice:
						actions.append(["seek","Look for witnesses"])
					var detail := "Or I can use the names you found for free." if found_notice else "Find two witnesses on the board outside and I’ll do it for free."
					return _page("%s I can rush a certified copy for %s. %s"%[intro,Money.amount(COPY_FEE),detail], actions)
				FILED:
					return _page("Decision’s in that envelope. Let Mara break the seal herself, will you?")
				OPEN:
					return _page("If you pass the stall, bring me another honey roll. Three Silver, just like last time." if deliveries else "I’ve spent all morning writing ‘honey rolls’. Think you could bring me one from Stall 7? Three Silver, including the walk.")
		BOARD:
			if permit == OPEN:
				return _page("STALL 7   ·   Permit granted to Mara Venn, baker. Trading from the first bell. Fresh rolls until the tray runs out.")
			return _page("PUBLIC REGISTER   ·   Stall 7. Two witnesses saw Mara Venn sign for her mother’s pitch. A witness list may replace a damaged permit.",
				[] if found_notice else [["notice","Copy the witnesses’ names"]])
		STALL:
			if permit == OPEN:
				return _bread("The sign reads ‘Mara Venn, Stall 7’. Below it is a tray of warm rolls and a little brass dish for coins.")
			return _page("A note on the shutter reads ‘Waiting on my permit. Find me at Honey Loaf across the lane. — Mara’")
	return _page("")

func _bread(line: String) -> Dictionary:
	if carrying_roll:
		return _page(line+" Hurry, Toma’s roll is still warm.")
	return _page(line+" Toma pays three Silver for a delivery.",[["buy","Buy a honey roll   −%s"%Money.amount(price()),coins >= price() and deliveries < MAX_DELIVERIES]])

func act(who: String, action: String) -> String:
	var allowed := false
	for option in page(who).options:
		if option[0] == action and (option.size() < 3 or option[2]):
			allowed = true
			break
	if not allowed:
		return ""
	if who=="bess":
		return flour.choose(action)
	if who in Ward.PAGES:
		return ward.act(self,action)
	if who in After.PAGES:
		return after.act(self,action)
	if who in Ties.PAIR:
		return ties.act(self,action)
	if who in Mill.WORK:
		return Mill.serve(self,action)
	if action.begins_with(Order.Contracts.TAKE) or action.begins_with(Order.Contracts.GIVE) or action.begins_with(Order.Contracts.DROP):
		return order.contracts.act(self,who,action)
	if who=="signboard" and action in Shops.SIGNS:
		bread_sign = action
		return "Your sign in Honey Loaf   ·   "+Shops.SIGNS[action]
	if action=="supply" and who in Shops.SUPPLIES:
		return Shops.supply(self,who)
	if who=="service" and action in Shops.TEAS:
		tea_order = action
		return "A taste of "+Shops.TEAS[tea_order]
	if who == TOMA and action.begins_with("lunch_"):
		met_toma = true
		toma.choose(self,action)
		return toma.step
	if action in ["register","sign","apples","collect"]:
		return order.act(self,who,action)
	match action:
		Evening.LIGHT: return evening.light_beacon()
		Evening.REPORT: return evening.finish(self,action)
		"make":
			var result := Shops.make(self,who)
			if who=="oven" and result and evening.pinned==Evening.TRAY:
				evening.baked()
				return "Warm honey biscuit   ·   Bring it to the lodge table"
			return result
		"biscuit":
			return inventory_action("buy","biscuit",MARA)
		"water":
			return "Pip sets out a cool glass of water.   ·   On the house"
		"meet":
			met_toma = true
			return "Find Mara at Honey Loaf"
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
			return "Stall 7 is open across the lane   ·   Mara can sell her rolls again"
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
	return {"version":VERSION,"finds":finds.snapshot(),"memories":memories.snapshot(),"flour":flour.snapshot(),"apron":apron.snapshot(),"ward":ward.snapshot(),"ties":ties.snapshot(),"after":after.snapshot(),"satiety":satiety,
		"horse":horse,"rest":rest,"hungry_seconds":hungry_seconds,"last_breakfast":last_breakfast,"checkout_day":checkout_day,"appetite_clock":appetite_clock,
		"evening":evening.snapshot(),"coins":coins,"permit":permit,"method":method,
		"toma":toma.snapshot(),"late_table":late_table,"bee_bags":bee_bags,
		"guild":order.snapshot(),"in_guild":in_guild,"in_tavern":in_tavern,"shop_id":shop_id,"tea_order":tea_order,"bread_sign":bread_sign,
		"box_slots":box_slots,"bag":bag.duplicate(),"equipped":equipped,
		"room_id":room_id,"room_key":room_key,"checkout_due":checkout_due,"chest":chest.duplicate(),"candle_lit":candle_lit,
		"gifted":gifted,"found_notice":found_notice,"met_toma":met_toma,"seeking_witness":seeking_witness,
		"delayed_once":delayed_once,"carrying_roll":carrying_roll,
		"deliveries":deliveries,"outside":outside}

static func upgrade(data: Dictionary) -> void:
	if data.get("version")==FIRST_WARES and (data.has("checkout_day") or data.has("appetite_clock")):
		# A corrupt adjacent version must not reset an existing entitlement.
		return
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
		data.version = 8
		data.bread_sign = ""
	if data.get("version")==8:
		data.version = 9
		data.evening = Evening.new().snapshot()
	if data.get("version")==9:
		data.version = 10
		if data.get("guild") is Dictionary:
			data.guild.contracts = Order.Contracts.new().snapshot()

	if data.get("version")==10:
		data.version = 11
		data.satiety = Meals.START
	if data.get("version")==11:
		data.version = 12
		data.ties = Ties.new().snapshot()
	if data.get("version")==12:
		data.version = 13
		data.after = After.new().snapshot()
	if data.get("version")==13:
		data.version = 14
		data.ward = Ward.new().snapshot()
	if data.get("version")==14:
		data.version = 15
		if data.get("ward") is Dictionary:
			data.ward.projection = ""
			data.ward.charted = false
			data.ward.memory = ""
	if data.get("version")==15:
		data.version = 16
		data.apron = Apron.new().snapshot()
	if data.get("version")==16:
		if not Goods.valid_count(data.get("coins"),Money.OLD_LIMIT):
			return
		data.coins = int(data.coins)*Money.GOLD
		data.version = 17
	if data.get("version")==17:
		data.box_slots = Goods.BASE_SPACE
		data.version = 18
	if data.get("version")==18:
		data.rest = Meals.REST_CAP
		data.hungry_seconds = 0
		data.last_breakfast = 0
		data.version = 19
	if data.get("version")==19:
		data.horse = ""
		data.version = 20
	if data.get("version")==20:
		data.flour = Flour.new().snapshot()
		data.version = 21
	if data.get("version")==21:
		# A returning player may have paid for a room and never used the bed.
		data.checkout_due = false
		data.version = 22
	if data.get("version")==22:
		# Wildlife belongs to the world. Keep it out of the personal snapshots.
		data.version = 23
	if data.get("version")==23:
		if not Wildlife.move_habitats(data.get("habitats",[])):
			return
		Wildlife.move_visitor(data.get("street_point"),1)
		data.version = 24
	if data.get("version")==24:
		data.memories = Memories.new().snapshot()
		data.version = 25
	if data.get("version")==25:
		if data.get("guild") is Dictionary:
			data.guild.tin = Order.Tin.new().snapshot()
		data.version = 26
	if data.get("version")==26:
		if data.get("guild") is Dictionary:
			data.guild.book = Order.Records.new().snapshot()
		data.version = 27
	if data.get("version")==27:
		data.finds = Share.new().snapshot()
		if data.has("habitats") or data.has("world"):
			data.depths = DepthLog.from_trails(data.get("habitats"),data.get("world"))
		data.version = 28
	# JSON supplies floats. Array membership distinguishes 29.0 from 29
	# even though numeric equality considers them the same version.
	if data.get("version")==28 or data.get("version")==FIRST_HOMES:
		data.version = FIRST_WARES
	if data.get("version")==FIRST_WARES:
		data.checkout_day = 0
		data.appetite_clock = 0.0
		data.version = FIRST_OAK
	# New public-room addresses. Older games must not overwrite a visit
	# they cannot place. Oak inventories and outstanding credits stay intact.
	if data.get("version")==FIRST_OAK and data.get("shop_id") not in Shops.Branch.IDS:
		data.version = VERSION

func _valid(data: Dictionary) -> bool:
	if not Share.valid(data.get("finds")):
		return false
	if not Memories.valid(data.get("memories")):
		return false
	if not Whistle.valid(data.get("horse")) or not Flour.valid(data.get("flour")):
		return false
	if not Goods.valid_count(data.get("satiety"),Meals.CAP):
		return false
	if not Goods.valid_count(data.get("rest"),Meals.REST_CAP) or not Goods.valid_count(data.get("last_breakfast"),WorldTime.MAX_DAY):
		return false
	if not Goods.valid_count(data.get("checkout_day"),WorldTime.MAX_DAY):
		return false
	var fraction = data.get("appetite_clock")
	if not (fraction is float or fraction is int) or not is_finite(fraction) or fraction<0 or fraction>=1:
		return false
	if not Goods.valid_count(data.get("hungry_seconds"),Meals.GRACE) or (data.satiety>0 and data.hungry_seconds>0):
		return false
	var shape := snapshot()
	for key in shape:
		if not data.has(key):
			return false
		var value = data[key]
		if shape[key] is int:
			if not Goods.valid_count(value,MAX_DELIVERIES if key == "deliveries" else Goods.MAX_COIN):
				return false
		elif key!="appetite_clock" and typeof(value) != typeof(shape[key]):
			return false
	if int(data.box_slots) not in Goods.SPACES or data.bag.size()>int(data.box_slots):
		return false
	if data.bread_sign!="" and data.bread_sign not in Shops.SIGNS:
		return false
	if data.tea_order!="" and data.tea_order not in Shops.TEAS:
		return false
	if data.shop_id not in Shops.IDS or (data.shop_id!="" and (data.outside or data.in_guild or data.in_tavern)):
		return false
	if data.in_tavern and (data.in_guild or data.outside):
		return false
	if not Evening.valid(data.evening) or not Ward.valid(data.ward):
		return false
	if not Apron.valid(data):
		return false
	if not Toma.valid(data.toma) or not Ties.valid(data.ties) or not After.valid(data.after):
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
	finds.restore(data.finds)
	memories.restore(data.memories)
	horse = data.horse
	flour.restore(data.flour)
	rest = int(data.rest)
	hungry_seconds = int(data.hungry_seconds)
	last_breakfast = int(data.last_breakfast)
	checkout_day = int(data.checkout_day)
	appetite_clock = float(data.appetite_clock)
	box_slots = int(data.box_slots)
	tea_order = data.tea_order
	bread_sign = data.bread_sign
	evening.restore(data.evening)
	toma.restore(data.toma)
	ties.restore(data.ties)
	after.restore(data.after)
	ward.restore(data.ward)
	apron.restore(data.apron)
	order.restore(data.guild)
	room_id = int(data.room_id)
	room_key = int(data.room_key)
	checkout_due = data.checkout_due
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
	for file in [path,path+".bak",path+".tmp"]:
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
		# Never replace a real ledger with an empty one if only the
		# version was damaged. Try the backup as one coherent checkpoint.
		if (data.version<FIRST_HOMES and data.has("homes")) or (data.version<FIRST_WARES and data.has("wares")):
			continue
		if data.version<FIRST_OAK and data.has("arrival"):
			continue
		if not Goods.valid_cooldowns(data.get("cooldowns",{})):
			continue
		if data.version<FIRST_HOMES:
			data.homes = {}
		if data.version<FIRST_WARES:
			data.wares = Store.new().snapshot()
		upgrade(data)
		if not Store.valid(data.get("wares"),data.get("world")):
			continue
		if not Homes.valid(data.get("homes")) or not _valid(data):
			continue
		if not _valid_arrival(data.get("arrival",{}),data.evening.origin):
			continue
		if not Order.Tin.manifest_matches(data.guild.tin,[data.guild.tin]):
			continue
		if not Lives.valid(data.get("living",{}),data.get("world")):
			continue
		if not Wildlife.valid(data.get("habitats",[])):
			continue
		if not data.has("world") and not data.has("habitats") and not data.has("depths"):
			# Early personal-only saves predate the world clock.
			data.depths = DepthLog.new().snapshot()
		if not DepthLog.valid(data.get("depths"),data.get("habitats",[])) or not DepthLog.backed(data.depths,data.finds):
			continue
		if data.has("world") and not WorldTime.valid(data.world):
			continue
		indoor_point = []
		var point = data.get("indoor_point",[])
		if point is Array and point.size()==3 and point.all(func(v): return (v is float or v is int) and is_finite(v)):
			indoor_point = point
		street_point = []
		var street = data.get("street_point",[])
		if street is Array and street.size()==3 and street.all(func(v): return (v is float or v is int) and is_finite(v)) and absf(street[2])<=TAU:
			street_point = street
		traveller = Looks.from_checkpoint(data.get("traveller"))
		arrival = data.get("arrival",{})
		saved_time = data.get("world",{})
		saved_cooldowns = data.get("cooldowns",{})
		for item in saved_cooldowns:
			saved_cooldowns[item] = int(saved_cooldowns[item])
		saved_habitats = data.get("habitats",[])
		saved_depths = data.depths
		saved_homes = data.homes
		saved_wares = data.wares
		saved_living = data.get("living",{})
		var shape := snapshot()
		for key in shape:
			if key not in ["version","finds","memories","flour","evening","guild","toma","ties","after","ward","apron","bag","box_slots","horse","rest","hungry_seconds","last_breakfast","checkout_day","appetite_clock","equipped","chest","room_id","room_key","checkout_due","candle_lit"]:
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
	if not _valid_arrival(arrival,evening.origin):
		return ERR_INVALID_DATA
	if not Share.valid(finds.snapshot()) or not Order.Records.valid(order.book.snapshot(),order.member):
		return ERR_INVALID_DATA
	var parcel := order.tin.snapshot()
	if not Order.Tin.valid(parcel,order.member) or not Order.Tin.manifest_matches(parcel,[parcel]):
		return ERR_INVALID_DATA
	if not Wildlife.valid(saved_habitats) or not Lives.valid(saved_living,saved_time) or not Memories.valid(memories.snapshot()):
		return ERR_INVALID_DATA
	if not Goods.valid_cooldowns(saved_cooldowns) or not Homes.valid(saved_homes) or not Store.valid(saved_wares,saved_time):
		return ERR_INVALID_DATA
	if not DepthLog.valid(saved_depths,saved_habitats) or not DepthLog.backed(saved_depths,finds.snapshot()):
		return ERR_INVALID_DATA
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	var checkpoint := snapshot()
	if arrival:
		checkpoint.arrival = arrival
	checkpoint.habitats = saved_habitats
	checkpoint.depths = saved_depths
	checkpoint.homes = saved_homes
	checkpoint.wares = saved_wares
	checkpoint.living = saved_living
	if not saved_cooldowns.is_empty():
		checkpoint.cooldowns = saved_cooldowns
	if Looks.valid(traveller):
		checkpoint.traveller = traveller
	if outside and street_point.size()==3:
		checkpoint.street_point = street_point
	if not outside and not indoor_point.is_empty():
		checkpoint.indoor_point = indoor_point
	if not saved_time.is_empty():
		checkpoint.world = saved_time
	var written := file.store_string(JSON.stringify(checkpoint,"",false,true))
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
