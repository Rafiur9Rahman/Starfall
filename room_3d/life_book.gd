extends RefCounted
## Public timetables, not a live tracker. A pin uses the ordinary map.
const Paths := preload("res://room_3d/life_paths.gd")
const Plan := preload("res://room_3d/life_plan.gd")
const Road := Paths.Road
const K := Paths.K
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
	"Tess packs wool for Corin’s audience. Meet her at the hearth or walk the High Pass together. After a break by the arches she takes the Old Road at night.",
	"10:00   Leave Cairnwatch\nNext morning   Find Corin at the auction",
	[["Beacon Hearth",K.CAIRN+Plan.JOBS.tess.work],["Arch Court",K.CROWN]]],
	["A sail for two","Tideglass   •   Driftlight",
	"Lark takes the Island Steps to meet Elsie at Star Pier. A second pair of hands makes all the difference at lantern time. Look up when you reach the bench.",
	"10:00   Lark leaves the stage\nAfternoon   Fitting by the pier",
	[["Tideglass stage",K.TIDE+Plan.JOBS.lark.work],["Star Pier",K.DRIFT+Plan.JOBS.elsie.call]]],
	["The chart case","Driftlight   •   Starfall",
	"Nima carries star charts over Lantern Causeway. Follow her through the harbour gate and across town to the observatory.",
	"09:36   Leave the island\nEvening   Check the museum steps",
	[["Driftlight",K.DRIFT+Plan.JOBS.nima.work],["Observatory",Plan.JOBS.nima.call]]]
]

static func heading(day) -> String:
	return "ROAD BOOK     •     Day %d    %s"%[day.day,Plan.stamp(day.elapsed_seconds())]

static func notice(day) -> String:
	var today := Plan.works(day.elapsed_seconds())
	if today[0]>=0:
		return "Carriers wait or divert on %s until %s."%[K.MILE_NAMES[today[0]],Plan.stamp(today[1])]
	return "Times can change with weather and road works."
