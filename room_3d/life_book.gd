extends RefCounted
## Public timetables, not a live tracker. A pin uses the ordinary map.
const Paths := preload("res://room_3d/life_paths.gd")
const Plan := preload("res://room_3d/life_plan.gd")
const Road := Paths.Road
const K := Paths.K
const Memory := preload("res://room_3d/life_memory.gd")
const PERSONAL := [
	{"rue":"at the oven"},
	{"paz":"by the stile"},
	{"ena":"in Cinderstep","una":"by the forge","bryn":"in Mossbell","orla":"in Starfall"},
	{"tess":"in Tideglass","keir":"by the flags","miri":"at the arch","ansel":"in Suncrest"},
	{"lark":"at Star Pier","elsie":"at Star Pier","corin":"by the stage"},
	{"nima":"in Starfall"},
	{"kip":"at the oven","senn":"at the oven"},
	{"fenn":"at the stall"}
]
# Local copies fall open at the work that passes through the town.
# Order follows each Guild's chart, workbench and (at the nursery)
# the smaller field desk. Read the current player's own margin.
enum Leaf { MILL, COACH, WHEAT, PASS, FITTING, CHART, TIN, BELL }
const TIN_PAGE := Leaf.TIN
const SHELVES := {
	"chart_hall":[Leaf.CHART,Leaf.FITTING],
	"grain_lodge":[Leaf.MILL,Leaf.WHEAT],
	"bell_nursery":[Leaf.WHEAT,Leaf.BELL,Leaf.WHEAT],
	"copper_guild":[Leaf.WHEAT,Leaf.WHEAT],
	"watch_lodge":[Leaf.PASS,Leaf.PASS],
	"reading_hall":[Leaf.PASS,Leaf.MILL],
	"sail_hall":[Leaf.CHART,Leaf.FITTING]
}
const PAGES := [
	["The mill post","Starfall   •   Suncrest",
	"Rue sorts Edie’s letters outside Ink & Quill. Walk with the red coat, run ahead to Bess or meet him on his way home.",
	"08:15   Leave the square\n16:40   Bread at the oven, if on time",
	[["Ink & Quill",Paths.INK],["Suncrest oven",Paths.LETTERS]]],
	["The mail coach","North Bridge   •   Suncrest stile",
	"Paz drives the post coach. Two Silver buys Rue a seat if he makes the last call. In rain the team stays at the stile. Both footpaths stay open.",
	"09:30   North from the bridge\n17:45   South from the stile",
	[["North Bridge stop",Paths.BRIDGE],["Suncrest stile",Paths.STILE]]],
	["Wheat & iron","Suncrest   •   Cinderstep   •   Mossbell",
	"Ena brings grain to Una. Bryn carries tools over Forest Pass. Fenn minds the pans while Orla takes saplings to Starfall. A late delivery means an empty shelf.",
	"07:12   Bryn leaves the forge\n07:00–19:30   Ask at the counter",
	[["Public Forge",K.CINDER+Plan.JOBS.bryn.work],["Mossbell counter",K.MOSS+Plan.JOBS.fenn.work]]],
	["The night walk","Cairnwatch   •   Crownmere   •   Tideglass",
	"Meet Tess by the hearth. Ask to walk together on the High Pass and stay close for 36 metres. After a break by the arches she takes the Old Road at night.",
	"10:00   Leave Cairnwatch\nNext morning   Find Corin at the auction",
	[["Beacon Hearth",K.CAIRN+Plan.JOBS.tess.work],["Arch Court",K.CROWN]]],
	["A sail for two","Tideglass   •   Driftlight",
	"Lark takes the Island Steps to meet Elsie at Star Pier. A second pair of hands makes all the difference at lantern time. Look up at the bench after 15:00.",
	"10:00   Lark leaves the stage\nAfternoon   Fitting by the pier",
	[["Tideglass stage",K.TIDE+Plan.JOBS.lark.work],["Star Pier",K.DRIFT+Plan.JOBS.elsie.call]]],
	["The chart case","Driftlight   •   Starfall",
	"Nima takes charts over Lantern Causeway to the observatory. On lamp repair days she goes by Tideglass and Pier Walk. Look for her the next morning.",
	"09:36   Leave the island\nUsual route   South Quay and the museum",
	[["Driftlight",K.DRIFT+Plan.JOBS.nima.work],["Observatory",Plan.JOBS.nima.call]]],
	["The red tin","Suncrest   •   West stall",
	"Honey biscuits cost two Silver. Kip keeps an eye on the tin. Senn walks over from the stile around lunch. You can always put back a missing payment.",
	"Daybreak   Kip leaves the cottage\nNoon   The shepherd and the road watch",
	[["Honesty tray",Vector2(38.73,-966.23)],["Watch post",Plan.JOBS.senn.work]]],
	["The hollow bell","Mossbell   •   Fern Hollow",
	"Fenn checks the chime on a dirt trail. Leave the herd in peace. If Fenn falls, stand close and press A or E to help. Danger stays off the stone road.",
	"08:00   Leave Bell Landing\nAround noon   Check the bell on fair days",
	[["Bell Landing",K.MOSS+Plan.JOBS.fenn.work],["Fern Hollow trail",K.Sites.PATHS[Plan.HOLLOW][0]]]]
]

# The margin belongs to the reader. Use only their own record, never
# another player's letter or the host's list of precise locations.
static func margin(page:int,mem:Memory) -> String:
	var receipt := page==TIN_PAGE and not mem.incident.is_empty()
	if receipt and not mem.incident.paid:
		return "I owe the red tin two Silver."
	var name := ""
	var last := 0
	for who in PERSONAL[page]:
		var entry := mem.get_contact(who)
		if entry.promise:
			return "I promised to meet %s %s."%[who.capitalize(),PERSONAL[page][who]]
		if entry.last_day>last:
			name = who
			last = entry.last_day
	if receipt:
		return "I put the two Silver back."
	if not name:
		return ""
	var r := mem.get_contact(name)
	if r.has("missed"):
		return "I missed my meeting with %s."%name.capitalize()
	if name==Plan.POST and r.slice:
		return "Rue saves me the soft middle." if r.slice==Memory.SOFT else "Rue saves me the crust."
	if r.rescue:
		return "I helped Fenn get up at Fern Hollow."
	if r.confidence:
		return "%s trusted me with a story."%name.capitalize()
	if r.kept:
		return "I kept my promise to %s."%name.capitalize()
	if r.walk:
		return "I walked part of the way with %s."%name.capitalize()
	if r.shared:
		return "I shared a bite with %s."%name.capitalize()
	return "I introduced myself to %s."%name.capitalize() if r.named else ""

static func heading(day) -> String:
	return "ROAD BOOK     •     Day %d    %s"%[day.day,Plan.stamp(day.elapsed_seconds())]

static func notice(day) -> String:
	var today := Plan.works(day.elapsed_seconds())
	if today[0]>=0:
		return "Carriers wait or divert on %s until %s."%[K.MILE_NAMES[today[0]],Plan.stamp(today[1])]
	return "Times can change with weather and road works."
