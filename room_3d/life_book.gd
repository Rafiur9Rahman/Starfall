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
	[["North Bridge stop",Paths.BRIDGE],["Suncrest stile",Paths.STILE]]]
]

static func heading(day) -> String:
	return "ROAD BOOK     •     Day %d    %s"%[day.day,Plan.stamp(day.elapsed_seconds())]

static func notice(day) -> String:
	var today := Plan.works(day.elapsed_seconds())
	if today[0]>=0:
		return "Carriers wait or divert on %s until %s."%[K.MILE_NAMES[today[0]],Plan.stamp(today[1])]
	return "Times can change with weather and road works."
