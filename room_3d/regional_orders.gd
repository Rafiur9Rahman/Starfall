extends RefCounted
## The wall at either end shows the same invoice. A date belongs to the
## world, a signature and knowledge of a traveller belong to a character.
const Plan := preload("res://room_3d/life_plan.gd")
const Paths := preload("res://room_3d/life_paths.gd")
const Goods := preload("res://room_3d/goods.gd")
const Public := preload("res://room_3d/life_public.gd")
const CAPITAL := "Starfall"
const SUN := "Suncrest"
const CITIES := [CAPITAL,SUN,"Mossbell","Cinderstep","Cairnwatch","Crownmere","Tideglass","Driftlight"]
const PREFIX := "office/"
const BANNERS := {"Mossbell":Color("248475"),"Cinderstep":Color("bc4e34"),"Cairnwatch":Color("437bba"),
	"Crownmere":Color("8e4685"),"Tideglass":Color("168c9e"),"Driftlight":Color("d16b42")}
const LANDING := Vector2(7.1,12.2)
const FACE := PI
const STEP := Vector2.UP*1.68
const RATION := 22
const STAMPS := 2
const COMMISSION := 3
const SAFETY := 3
const SEARCH_PAY := 65
# The physical collection point, requester, unit cost and copy are authored
# separately. Only the branches named in the charter can close an invoice.
const NOTES := {
	"ward":{city=CAPITAL,other="Mossbell",title="A gentler morning",maker="Lyra  /  Hospital",
		item="lavender",qty=2,pay=52,find="Festival Green",
		text="The night ward smells of boiled linen. I’d like my patients to wake up to lavender for once. Two sprigs should do it."},
	"peel":{city=SUN,other=CAPITAL,title="A twist of peel",maker="Bess  /  Mill oven",
		item="orange",qty=2,pay=38,find="Suncrest Orchard",
		text="Kip’s promised the shepherds my orange buns. I’m down to half a peel. Two sun oranges will save his reputation."},
	"graft":{city="Mossbell",other="Cinderstep",title="Seeds for Orla",maker="Orla  /  Nursery",
		item="pear",qty=2,pay=40,find="Windmill Farm",
		text="Two good pears, please. You can eat a harvest in five minutes. I’ll have the pips growing here for fifty years."},
	"forge":{city="Cinderstep",other=SUN,title="The late shift",maker="Una  /  Public forge",
		item="apple",qty=3,pay=55,find="Windmill Farm",
		text="Third shift missed the stew again. Could someone bring three apples? I’ll put them by the forge to bake."},
	"watch":{city="Cairnwatch",other="Crownmere",title="Above the snow",maker="Keir  /  Beacon Hearth",
		item="nuts",qty=2,pay=44,find="Ink & Quill",
		text="The beacon is an hour above the last warm room. A cone of nuts for each lookout, if you can spare two."},
	"paper":{city="Crownmere",other="Tideglass",title="Margins of the arch",maker="Miri  /  Arch Court",
		item="journal",qty=1,pay=70,find="Ink & Quill",
		text="It’s a poor idea to measure a seven-storey arch on the back of your hand. I’ll take a clean pocket journal."},
	"shells":{city="Tideglass",other="Driftlight",title="A stage full of stars",maker="Lark  /  Wharf stage",
		item="shell",qty=2,pay=56,find="Starfall Harbour",
		text="Put a candle behind a thin shell and the whole pier shines. I’m missing two for opening night."},
	"dye":{city="Driftlight",other="Tideglass",title="Dusk in the sails",maker="Elsie  /  Star Pier",
		item="lavender",qty=2,pay=54,find="Festival Green",
		text="Two sprigs of lavender tied up in the sail bag keep the damp smell out. Nima’s back before long."},
	"bread":{city="Cinderstep",other=SUN,title="Empty bread rack",maker="Una  /  Shift kitchen",
		item="loaf",qty=1,pay=43,find="Honey Loaf",shop="una",
		text="Ena’s grain isn’t on the counter. Bring one fruit loaf for the next customer while the shelf is bare."},
	"skillet":{city="Mossbell",other="Cinderstep",title="No pans left",maker="Orla  /  Bell stall",
		item="iron_pan",qty=1,pay=68,find="Cinderbell Forge",shop="fenn",
		text="The last iron skillet sold. Bring one from Dain. If Bryn’s tools arrive first, keep yours."},
	"straps":{city="Tideglass",other="Cairnwatch",title="A bag in a hurry",maker="Corin  /  Auction",
		item="satchel",qty=1,pay=224,find="Ink & Quill",shop="corin",
		text="I’ve no satchels on the quay. Can you spare one? I can only take it while the next delivery is still out."}
}
# Ask for news, not a permanent GPS fix. A road delayed by works or rain
# can make the meeting happen in a different place from the one suggested.
const LETTERS := {
	"bryn":["Where’s the smith?","Orla","Bryn goes the long way round when Forest Pass closes. Ask him to send word if you cross paths."],
	"tess":["A light at the pass","Corin","Tess often sleeps over on the high road. If you find her safe, spare me another night looking up at the pass."],
	"ena":["The flour cart","Una","Ena left a note under the mill door and no time on it. Ask her how she’s doing, then sign the register."],
	"orla":["The missing gardener","Pella","Orla usually brings the first sapling herself. Will you look for her on Bellwood Way?"],
	"ansel":["A wandering pen","Miri","Ansel forgets the time whenever he finds a new recipe. Find him before I send a second searcher."],
	"lark":["After the matinee","Elsie","I lost sight of Lark on the Island Steps. Ask after the stagehand and send word to the pier."],
	"nima":["Six knots in a ribbon","Lyra","Our navigator was going to show me a knot that holds in a gale. See if she’s still on the causeway."],
	"rue":["The red coat","Bess","I’m waiting for news of Rue. Look near Ink & Quill or follow the post up to the mill. A few words will do."]
}
const HOME := {"rue":Paths.INK,"paz":Paths.DRIVER_STEP}
const LAST := {"rue":Paths.LETTERS,"paz":Paths.STILE}

static func pin(city:String) -> String:
	return "Guild Hall" if city==CAPITAL else city+" Guild"

static func stand(city:String) -> Vector2:
	return Paths.K.PLACES[city]+LANDING

static func code(city:String) -> String:
	return PREFIX+city

static func city_at(who:String) -> String:
	if who=="requests":
		return CAPITAL
	if who=="suncrest_guild":
		return SUN
	var city := who.trim_prefix(PREFIX)
	return city if who.begins_with(PREFIX) and city in Paths.K.PLACES else ""

static func through(id:String,city:String) -> bool:
	if id in NOTES:
		return city==NOTES[id].city or city==NOTES[id].other
	if id in LETTERS:
		var trip:Dictionary = Plan.JOBS[id]
		return city==trip.from or city==trip.to
	return false

static func title(id:String) -> String:
	return NOTES[id].title if id in NOTES else LETTERS[id][0]

static func meeting(id:String,at_home:bool) -> Vector2:
	if id in HOME:
		return HOME[id] if at_home else LAST[id]
	var job:Dictionary = Plan.JOBS[id]
	var city:String = job.from if at_home else job.to
	return Paths.K.PLACES.get(city,Vector2.ZERO)+(job.work if at_home else job.call)

static func stocked(game,job:Dictionary) -> bool:
	if not job.has("shop"):
		return false
	var life = game.living
	if not game.town.party_guest and life.table:
		return life.table.people[Plan.STOCK[job.shop][0]].stock>0
	var news:PackedInt32Array = life.public_life.pack()
	var slot := Public.PUBLIC_FIELDS+Public.SHELVES.find(job.shop)
	return news.size()<=slot or news[slot]>0

static func supplier(job:Dictionary) -> String:
	return Plan.STOCK[job.shop][0]

static func reward(id:String) -> int:
	return NOTES[id].pay if id in NOTES else SEARCH_PAY

static func merit(id:String) -> int:
	return SAFETY if id in LETTERS else COMMISSION if "shop" in NOTES[id] else STAMPS

static func kind(id:String) -> String:
	return "Find a traveller" if id in LETTERS else "Shortage" if "shop" in NOTES[id] else "Gathering"
