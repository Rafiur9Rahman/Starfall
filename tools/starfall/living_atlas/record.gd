extends Node
## Run with node tools/starfall/living_atlas/build.mjs path/to/atlas.html.
## Reads the real survey, route choices and unobserved clocks. No save files.
const Table := preload("res://room_3d/life_timetable.gd")
const Diary := Table.Diary
const Plan := Table.Plan
const Paths := Table.Paths
const K := Paths.K
const SEED := 713
const FIRST_MINUTE := int(Plan.Day.FIRST_HOUR*60.)
const MINUTES_PER_DAY := 24*60
const SETTLE_FRAMES := 8
const STEP_MINUTES := 5
const DAYS := 5
const FILE := "user://survey.json"
const MAP := "user://survey.png"
const TENTH_METRE := .1

func _ready() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	call_deferred("_export_data")

func _export_data() -> void:
	var room = load("res://room_3d/room.tscn").instantiate()
	room.save_path = "user://unused_survey.json"
	add_child(room)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var lines:Paths = room.living.lines
	var day:Table.Day = room.world_time
	day.weather_seed = SEED
	var chart:Image = load(K.CHART)
	var status := chart.save_png(MAP)
	if status!=OK:
		push_error("Could not write the local chart")
		get_tree().quit(1)
		return
	var report := {seed=SEED,span=[K.EXTENT.position.x,K.EXTENT.position.y,K.EXTENT.size.x,K.EXTENT.size.y],
			step=STEP_MINUTES,roads=[],places={},links={},people={},samples=[],paths={}}
	for town in Paths.TOWNS:
		var hub := Paths.hub(town)
		report.places[town]=[hub.x,hub.y]
	for i in Paths.LINKS.size():
		var name:String = K.MILE_NAMES[i] if i<K.MILE_NAMES.size() else "Northern Road"
		var id := Paths.link(i)
		report.roads.append([name,Paths.LINKS[i][0],Paths.LINKS[i][1],lines.lengths[id]])
	for id:String in lines.paths:
		report.paths[id]=_points(lines.paths[id])
	var count := 0
	for closed in range(-1,Paths.LINKS.size()):
		for src in Paths.TOWNS:
			for dst in Paths.TOWNS:
				if src==dst:
					continue
				var path := lines.itinerary(src,dst,closed)
				var length := 0.
				var steps := []
				for id:String in path:
					length += lines.lengths[id]
					steps.append(id)
				assert(length>0.)
				count += 1
				report.links["%s/%s/%s"%[src,dst,closed]]=[length,steps]
	for id in Plan.JOBS:
		var info:Dictionary = Plan.JOBS[id]
		report.people[id]=[info.role,info.from,info.to,info.friend,info.purpose,info.pace,info.purse]
	var table := Table.new(lines,day)
	if not table.open({},FIRST_MINUTE*60.):
		push_error("Could not start the timetable")
		get_tree().quit(1)
		return
	# Each array contains the map coordinates, leg and accounting at that
	# instant. No frame interpolation and no snapshot of the player's story.
	for minute in range(FIRST_MINUTE,DAYS*MINUTES_PER_DAY,STEP_MINUTES):
		var t := minute*60.
		table.advance(t)
		assert(table.awake.is_empty())
		var actors := {}
		for key in Plan.JOBS:
			var d:Diary = table.people[key]
			var p := d.at(t)
			actors[key]=[snappedf(p.x,TENTH_METRE),snappedf(p.z,TENTH_METRE),d.stage,d.route,d.city,d.choice,d.money,
					d.wages,d.fares,d.stock,d.indoors(),d.helping,d.clock!=null and d.clock.stopped(t),floori(d.due/60.)]
		report.samples.append([minute,Table.Day.description(day.weather_at(t)),Plan.works(t)[0],actors])
	var output := FileAccess.open(FILE,FileAccess.WRITE)
	if not output:
		push_error("Could not write the timetable")
		get_tree().quit(1)
		return
	output.store_string(JSON.stringify(report,"",false))
	output.close()
	print("SURVEY ",count," routes ",report.samples.size()," frames ",report.people.size()," people ",chart.get_size()," paper pixels ",table.events," events")
	get_tree().quit(0)

func _points(a:PackedVector3Array) -> Array:
	var points := []
	for p in a:
		points.append([snappedf(p.x,TENTH_METRE),snappedf(p.z,TENTH_METRE)])
	return points
