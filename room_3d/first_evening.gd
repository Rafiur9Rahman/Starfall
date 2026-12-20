extends RefCounted
## Each guest chooses a background once. Work and earnings are personal.
## Only the two visible changes in town travel between different guests.
const Money := preload("res://room_3d/money.gd")
const Goods := preload("res://room_3d/goods.gd")
const ADVENTURER := "adventurer"
const CITIZEN := "citizen"
const LATER := "later"
const WATCH := "watch"
const TRAY := "tray"
const UNPIN := "unpin"
const LIGHT := "light_beacon"
const REPORT := "report_beacon"
const SERVE := "set_tray"
const PAY := Money.GOLD
const PACKS := {ADVENTURER:["journal","biscuit"], CITIZEN:["apple","lavender"]}
const STARTS := {ADVENTURER:WATCH, CITIZEN:TRAY}
const TITLES := {WATCH:"The last lantern", TRAY:"A late supper"}
const BACKGROUNDS := {ADVENTURER:"Adventurer", CITIZEN:"Citizen"}
const JOBS := [WATCH,TRAY]
enum Stage { OPEN, RETURN, PAID }

var origin := ""
var pinned := ""
var watch := Stage.OPEN
var tray := Stage.OPEN
var beacon := false
var supper := false

func snapshot() -> Dictionary:
	return {origin=origin,pinned=pinned,watch=watch,tray=tray,beacon=beacon,supper=supper}

static func valid(data: Dictionary) -> bool:
	const FIELDS := ["origin","pinned","watch","tray","beacon","supper"]
	if data.size()!=FIELDS.size() or not data.has_all(FIELDS):
		return false
	if data.origin not in ["",LATER,ADVENTURER,CITIZEN] or data.pinned not in ["",WATCH,TRAY]:
		return false
	if not Goods.valid_count(data.watch,Stage.PAID) or not Goods.valid_count(data.tray,Stage.PAID):
		return false
	if not data.beacon is bool or not data.supper is bool:
		return false
	if data.watch!=Stage.OPEN and not data.beacon or data.tray==Stage.PAID and not data.supper:
		return false
	if data.origin in ["",LATER]:
		return data.pinned=="" and data.watch==Stage.OPEN and data.tray==Stage.OPEN
	return data.pinned=="" or data[data.pinned]!=Stage.PAID

func restore(data: Dictionary) -> void:
	origin = data.origin
	pinned = data.pinned
	watch = int(data.watch) as Stage
	tray = int(data.tray) as Stage
	share(data)

func share(other) -> void:
	beacon = other.beacon
	supper = other.supper

func signed_in() -> bool:
	return origin in PACKS

func stage(job: String) -> Stage:
	return watch if job==WATCH else tray

func pack_fits(bag: Dictionary, background: String, spaces := Goods.BASE_SPACE) -> bool:
	var needed := bag.size()
	for item in PACKS[background]:
		if bag.get(item,0)>=Goods.STACK_LIMIT:
			return false
		if not bag.has(item):
			needed += 1
	return needed<=spaces

# Only the local solo game or the host calls this. A guest can send a choice,
# never a grant, an inventory, a progress counter or another player's ID.
func choose(story, action: String) -> String:
	if not signed_in():
		if action==LATER and origin=="":
			origin = LATER
			return "Choose a background later   ·   F2 / Start   ·   Journal"
		if action not in PACKS or not pack_fits(story.bag,action,story.box_slots):
			return ""
		origin = action
		for item in PACKS[origin]:
			story.bag[item] = story.bag.get(item,0)+1
		pinned = STARTS[origin]
		return "%s   ·   Supplies in your Item Box   ·   %s"%[BACKGROUNDS[origin],TITLES[pinned]]
	if action==UNPIN and pinned:
		pinned = ""
		return "Following your usual town errands"
	if action in JOBS and stage(action)!=Stage.PAID and action!=pinned:
		pinned = action
		return "Following   ·   "+TITLES[pinned]
	return ""

func needs_apple(bag: Dictionary) -> bool:
	return pinned==TRAY and not bag.has("apple") and (tray==Stage.OPEN or not bag.has("biscuit"))

func ready_to_serve(bag: Dictionary) -> bool:
	return pinned==TRAY and tray==Stage.RETURN and bag.has("biscuit")

func target(bag: Dictionary) -> String:
	if pinned==WATCH:
		return "bridge" if watch==Stage.OPEN else "guild"
	if ready_to_serve(bag):
		return "door"
	return "apple" if needs_apple(bag) else "loaf"

func objective(bag: Dictionary) -> String:
	match target(bag):
		"guild": return "Report to Nell inside the guild"
		"bridge": return "Check the beacon at the bridge" if beacon else "Light the beacon at the bridge"
		"door": return "Bring supper to the lodge table"
		"apple": return "Gather an apple east of the lodge"
		_: return "Bring an apple to Honey Loaf"

func instructions(job: String, bag: Dictionary) -> String:
	if stage(job)==Stage.PAID:
		return "Nell has your report. The blue light is visible from the road." if job==WATCH else "Your biscuits are on the table by the lodge fire."
	if job==WATCH:
		if watch==Stage.RETURN:
			return "Go inside the guild in Central Square. Report to Nell at the desk."
		return "Follow the teal banners past the guild. Check the lamp at the closed bridge, then report to Nell."
	if tray==Stage.RETURN and bag.has("biscuit"):
		return "Set a honey biscuit on the dining table by the fire at The Sleeping Stag."
	if not bag.has("apple"):
		return "Pick an apple east of the lodge. Take it to the oven inside the Honey Loaf."
	return "Trade an apple for Nia’s biscuit at the oven in Honey Loaf. Bring it back to the lodge table."

func bridge_page() -> Dictionary:
	var line := "The last blue light on the Northern Road has gone out. There’s a spare wick in the tin beneath the lamp. The bridge is still closed."
	if beacon:
		line = "A blue flame shines above the boards. The bridge is still closed. Nell needs someone to check the wick will last the night."
	return {line=line,options=[[LIGHT,"Check the wick" if beacon else "Light the blue beacon"]]}

func report_page(story, page: Dictionary) -> Dictionary:
	if watch==Stage.PAID:
		page.line = "Your lamp got the watch home. "+page.line
	elif pinned==WATCH and watch==Stage.RETURN:
		page.line = "I can see the blue light from my desk! That’s how the night watch finds the turn in the rain. Did the wick hold?"
		page.options.push_front([REPORT,"Hand in report   +%s"%Money.amount(PAY),story.coins<=Goods.MAX_COIN-PAY])
	return page

func baked() -> void:
	if pinned==TRAY and tray==Stage.OPEN:
		tray = Stage.RETURN

func light_beacon() -> String:
	if pinned!=WATCH or watch!=Stage.OPEN:
		return ""
	beacon = true
	watch = Stage.RETURN
	return "The flame holds   ·   Report to Nell at the guild"

func finish(story, action: String) -> String:
	if story.coins>Goods.MAX_COIN-PAY:
		return ""
	var note: String
	if action==REPORT and pinned==WATCH and watch==Stage.RETURN:
		watch = Stage.PAID
		note = "Nell signs your report   ·   The night watch can find its way"
	elif action==SERVE and ready_to_serve(story.bag):
		story.bag.biscuit -= 1
		if story.bag.biscuit==0:
			story.bag.erase("biscuit")
		tray = Stage.PAID
		supper = true
		note = "Supper is served   ·   A warm tray for the late shift"
	else:
		return ""
	story.coins += PAY
	pinned = ""
	return note
