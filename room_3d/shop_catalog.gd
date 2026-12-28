extends RefCounted
## Append to IDS only. The host sends the index in each movement frame.
const Money := preload("res://room_3d/money.gd")
const Quay := preload("res://room_3d/quayside.gd")
const Row := preload("res://room_3d/cottage_plan.gd")
const Stores := preload("res://room_3d/quay_walk.gd")
const Branch := preload("res://room_3d/branch_sites.gd")
const RETAIL := ["","loaf","quill","tea","florist","smith","tailor","studio","hospital","museum"]
const IDS := RETAIL + Row.IDS + [Stores.ID] + Branch.IDS
const ROW := ["florist","smith","tailor","studio"]
const NORTH_FACING := ["tea","florist","tailor"] + Branch.NORTH_FACING
const ROW_LANDING := 1.66
const MASTERS := {"florist":"iris","smith":"dain","tailor":"sela","studio":"oriel"}
const STATIONS := {"florist":"bouquet","smith":"anvil","tailor":"loom","studio":"easel"}
const SAMPLES := {"florist":"seed_book","smith":"armour","tailor":"pattern","studio":"signboard"}
const TITLES := {"seed_book":"Pella’s seed book","armour":"Training blades","pattern":"Edie’s patterns","signboard":"Mara’s sign"}
const SIGNS := {"warm":"WARM","still":"STILL WARM"}
const SUPPLIES := {"iris":{"lavender":30},"dain":{"shell":30},"sela":{"lavender":30},"oriel":{"journal":40}}
const LESSONS := {
	"iris":"A gift, or a picture for your wall? Leave lavender and an apple by the posies. I’ll tie them for you. Oriel does the prints.",
	"dain":"Looking for a practice blade or a pan? Take a look at my stock. If you need a clasp, leave a shell at my anvil. One Silver covers the brass.",
	"sela":"Need a bag for the road? Leave Dain’s clasp and some lavender by the loom. I’ll stitch a pocket inside for the things you keep losing.",
	"oriel":"Bring a posy from Iris and a pocket journal. We’ll lift the colours onto a page. Or help me choose the lettering on Mara’s sign."}
const CALLBACKS := {
	"iris":"Keep the stems out of the sun until you reach Skyglass Studio. Oriel likes to work with the petals still cool.",
	"dain":"Give the clasp a tug. Hear that click? That’ll hold. Sela at Silk & Thimble can sew it onto a bag for you.",
	"sela":"See that little bend in the seam? That’s how I’ll know it’s yours. You can put it on from your bag.",
	"oriel":"I’d hang your print where the morning light hits it. Don’t frame it until the ink dries."}
const TEAS := {"lemon":"Lemon & honey","mint":"Garden mint","spice":"Spiced harbour chai"}
const TEA_DOOR := Quay.SITE+Vector3.FORWARD*Quay.SHELL.z*.5
const TEA_LANDING := Vector3.FORWARD*1.99
const NAMES := {"loaf":"Honey Loaf","quill":"Ink & Quill","tea":"Tide & Tea",
	"florist":"Briar & Bloom","smith":"Cinderbell Forge","tailor":"Silk & Thimble","studio":"Skyglass Studio",
	"hospital":"Lantern Hospital","museum":"Observatory Museum",
	"clover":"Clover Cottage","primrose":"Primrose Cottage","mallow":"Mallow Cottage","poppy":"Poppy Cottage",
	Stores.ID:Stores.NAME,
	"light_kitchen":"Lighthouse Kitchen","chart_hall":"Tideglass Guild",
	"mill_bakery":"Mill Bakery","grain_lodge":"Suncrest Guild",
	"cap_terrace":"Bell Landing","bell_nursery":"Mossbell Guild",
	"shift_kitchen":"Forge Kitchen","copper_guild":"Cinderstep Guild",
	"beacon_inn":"Beacon Hearth","watch_lodge":"Cairnwatch Guild",
	"arch_kitchen":"Arch Kitchen","reading_hall":"Crownmere Guild",
	"star_pier":"Star Pier","sail_hall":"Driftlight Guild"
}
const DOORS := {"loaf":Vector3(8,0,-6),"quill":Vector3(24,0,-6),"tea":TEA_DOOR,
	"florist":Vector3(82,0,6),"tailor":Vector3(94,0,7),"smith":Vector3(105,0,-12),"studio":Vector3(89,0,-17),
	"hospital":Vector3(-33,0,-6),"museum":Vector3(0,0,-54),
	"clover":Vector3(42,0,139.2),"primrose":Vector3(54,0,139.2),"mallow":Vector3(66,0,139.2),"poppy":Vector3(78,0,139.2),
	Stores.ID:Stores.DOOR}
const LANDING := Vector3(0,0,1.65)
const DOOR_DEPTH := 2.19
const DOOR_WIDTH := 1.73
const ORIGINS := {"loaf":Vector3(-110,0,0),"quill":Vector3(-142,0,0),"tea":Vector3(-176,0,0),
	"florist":Vector3(-208,0,0),"smith":Vector3(-240,0,0),"tailor":Vector3(-272,0,0),"studio":Vector3(-304,0,0),
	"hospital":Vector3(-336,0,0),"museum":Vector3(-368,0,0),
	"clover":Vector3(-400,0,0),"primrose":Vector3(-432,0,0),"mallow":Vector3(-464,0,0),"poppy":Vector3(-496,0,0),
	Stores.ID:Stores.ORIGIN}
const SIZE := Vector2(18,15)
const EXIT := Vector3.BACK*SIZE.y*.5
const ENTRY := EXIT+Vector3.FORWARD*2.24
const DESK := Vector3(0,0,-4.72)
const WORK := Vector3(-6.14,0,-6.56)
const DISPLAY := Vector3(6.1,0,-5.83)
const BENCH := Vector3(-5.26,0,-4.67)
const SAMPLE := Vector3(5.26,0,-4.67)
const DECK := .87
const STAIR_LOW := -.86
const STAIR_HIGH := -3.02
const STAIR_COUNT := 7
const POINTS := {
	Stores.ID:Stores.POINTS,
	"clover":{"street":Row.EXIT},"primrose":{"street":Row.EXIT},"mallow":{"street":Row.EXIT},"poppy":{"street":Row.EXIT},
	"museum":{"street":EXIT,"safi":Vector3(5.01,0,1.37),"glass":Vector3(-5.16,0,1.58),
		"wheel":Vector3(0,DECK,-5.75),"oar":Vector3(-5.62,DECK,-5.94),"north_lens":Vector3(5.62,DECK,-5.94)},
	"hospital":{"street":EXIT,"alma":DESK,"nico":Vector3(4.86,0,-3.94),"kettle":Vector3(-5.93,0,-4.87)},
	"florist":{"street":EXIT,"iris":DESK,"bouquet":BENCH,"seed_book":SAMPLE},
	"smith":{"street":EXIT,"dain":DESK,"anvil":BENCH,"armour":SAMPLE},
	"tailor":{"street":EXIT,"sela":DESK,"loom":BENCH,"pattern":SAMPLE},
	"studio":{"street":EXIT,"oriel":DESK,"kit":DESK+Vector3.LEFT*1.72,"easel":BENCH,"signboard":SAMPLE},
	"loaf":{"street":EXIT,"nia":DESK,"mara":DESK+Vector3.LEFT*1.93,"wren":Vector3(6.1,0,-.48),"oven":WORK,"recipe":DISPLAY},
	"quill":{"street":EXIT,"scribe":DESK,"press":WORK,"orrery":DISPLAY},
	"tea":{"street":EXIT,"service":Vector3(0,0,-3.84),"logbook":Vector3(-6.58,0,-5.48),"spyglass":Vector3(6.58,0,-5.48)}}
const VENDORS := {"mara":"mara","nia":"mara","scribe":"toma","dain":"dain"}
const LABELS := {"wren":"Wren","mara":"Mara","nia":"Nia","scribe":"Orin","oven":"Honey oven","recipe":"Mara’s cookbook","press":"Binding press","orrery":"The wandering stars","service":"Juno","logbook":"Harbour book","spyglass":"Look out to sea"}
const RECIPES := {
	"bouquet":{cost=["lavender","apple"],product="posy",label="Order a posy",line="Iris will curl apple peel into a rose and tie it in with your lavender. Take the posy to Oriel for a print."},
	"anvil":{cost=["shell"],fee=Money.SILVER,product="clasp",label="Order a clasp",line="Dain sets your shell in brass. He charges one Silver for the metal."},
	"loom":{cost=["clasp","lavender"],product="satchel",label="Order a courier bag",line="Sela will stitch your clasp onto a linen bag and tuck a sprig of lavender into the lining. Wear it from your Item Box."},
	"easel":{cost=["posy","journal"],product="print",label="Order a flower print",line="Oriel will press your posy between journal leaves and lift the colour onto a page."},
	"oven":{cost=["apple"],product="biscuit",label="Give Nia an apple",
		line="Nia trades one freshly baked honey biscuit for an orchard apple. Leave the apple on the board by the oven."},
	"press":{cost=["lavender","shell"],product="journal",label="Order a journal",
		line="Orin will press your lavender into the paper and polish the spine with your shell."}}

# The gallery is one continuous flight, with no rail gaps. The body
# follows the average height of the treads, avoiding seven camera kicks.
static func floor_y(shop: String, local_z: float) -> float:
	if shop!="museum":
		return 0.0
	return DECK*clampf(inverse_lerp(STAIR_LOW,STAIR_HIGH,local_z),0.0,1.0)

static func origin(id:String) -> Vector3:
	return Branch.origin(id) if id in Branch.IDS else ORIGINS[id]

static func mat(id:String) -> Vector3:
	if id in Branch.IDS:
		return Branch.K.ground(Branch.step(id))
	return DOORS[id]+landing(id)

static func landing(id: String) -> Vector3:
	if id=="tea":
		return TEA_LANDING
	if id in ROW:
		return (Vector3.FORWARD if id in NORTH_FACING else Vector3.BACK)*ROW_LANDING
	return LANDING

static func entrance(p: Vector3) -> String:
	if absf(p.x)>Branch.K.CAPITAL.end.x or p.z<Branch.K.NORTH_CHANNEL.position.y:
		return Branch.entrance(p)
	# The doorway and merchant have separate approach lanes.
	for id in DOORS:
		var d: Vector3 = p-DOORS[id]
		if id in ROW:
			var depth := -d.z if id in NORTH_FACING else d.z
			if depth>=0 and depth<=DOOR_DEPTH and absf(d.x)<DOOR_WIDTH:
				return id
			continue
		if id=="tea":
			if d.z<=0 and d.z>=-DOOR_DEPTH and absf(d.x)<.95:
				return id
			continue
		if d.z>=0 and d.z<=DOOR_DEPTH and absf(d.x)<(DOOR_WIDTH if d.z<1.27 else .93):
			return id
	return ""

static func recipe_page(story, station: String) -> Dictionary:
	var recipe: Dictionary = RECIPES[station]
	var fits: bool = story.Goods.can_add(story,recipe.product,recipe.cost)
	var ready := fits
	var parts := PackedStringArray()
	for item in recipe.cost:
		var have: int = story.Goods.available(story,item)
		parts.append("%s  %d/1"%[story.Goods.ITEMS[item].name,have])
		ready = ready and have>0
	if recipe.has("fee"):
		parts.append("Fee   "+Money.amount(recipe.fee))
		ready = ready and story.coins>=recipe.fee
	if story.bag.get(recipe.product,0)>=story.Goods.STACK_LIMIT:
		parts.append("Stack full")
	elif not fits:
		parts.append("Make space in your Item Box")
	return {line=recipe.line+"\n"+"     ".join(parts),options=[["make",recipe.label,ready]]}

static func make(story, station: String) -> String:
	# MarketStory.act checks the live option again before changing the bag.
	var recipe: Dictionary = RECIPES[station]
	for item in recipe.cost:
		story.bag[item] -= 1
		if story.bag[item]==0:
			story.bag.erase(item)
	story.coins -= recipe.get("fee",0)
	story.bag[recipe.product] = story.bag.get(recipe.product,0)+1
	return "Collected   ·   "+story.Goods.ITEMS[recipe.product].name

static func lesson(story, who: String) -> Dictionary:
	var id: String = MASTERS.find_key(who)
	var item: String = SUPPLIES[who].keys().front()
	var cost: int = SUPPLIES[who][item]
	var made: bool = story.bag.has(RECIPES[STATIONS[id]].product)
	var label := "%s   −%s"%[story.Goods.ITEMS[item].name,Money.amount(cost)]
	return {line=CALLBACKS[who] if made else LESSONS[who],options=[["supply",label,story.coins>=cost and story.Goods.can_add(story,item)]]}

static func supply(story, who: String) -> String:
	var item: String = SUPPLIES[who].keys().front()
	story.coins -= SUPPLIES[who][item]
	story.bag[item] = story.bag.get(item,0)+1
	return "Bought "+story.Goods.ITEMS[item].name.to_lower()
