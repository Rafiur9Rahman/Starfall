extends "controller_pier.gd"
## Leave loading and menu inputs outside the timed interval. Inherit the
## exact movement, input schedule, camera, horse and trail on both builds.
const SETTLE_TICKS := 75
const MARKS := [94.,146.,324.,430.,490.,630.,785.,818.,842.,858.,872.]
var stream
var riding := false
var previous := 0
var rows := []
var visits := []
var draw := false
var detail := -1
var measured := false

# One row per frame. Wall time in μs, easting in m, active cells,
# loaded details, total build jobs and scene nodes.
func _tick(count:int) -> void:
	for i in count:
		await process_frame
		if not riding:
			continue
		var now := Time.get_ticks_usec()
		var x := _feet().x
		rows.append([now-previous,snappedf(x,.01),stream.active.size(),stream.loaded_details,stream.profiled_jobs,get_node_count()])
		previous = now
		if draw and visits.size()<MARKS.size() and x>=MARKS[visits.size()]:
			sample(x)
			previous = Time.get_ticks_usec()

# Optional forced frames are for geometry and draw counts only.
func sample(x:float) -> void:
	var before := Time.get_ticks_usec()
	RenderingServer.force_draw(false)
	var wall := Time.get_ticks_usec()-before
	visits.append([x,wall,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("GL ",visits.back())

func _travel(lane:PackedVector2Array,title:String,fast:bool) -> bool:
	if title!=TIDE:
		return await super._travel(lane,title,fast)
	var start_memory := OS.get_static_memory_usage()
	stream = scene.town.stream
	stream.profile_jobs = true
	var stamp := Engine.get_physics_frames()
	riding = true
	previous = Time.get_ticks_usec()
	var arrived := await super._travel(lane,title,fast)
	riding = false
	var finish_memory := OS.get_static_memory_usage()
	var frames := Engine.get_physics_frames()-stamp
	_test(frames==rows.size(),"one frame for each input tick")
	var top := {}
	for key:String in stream.job_times:
		top[key] = Array(stream.job_times[key])
	var file := FileAccess.open("user://pier.json",FileAccess.WRITE)
	if not _test(file!=null,"open the isolated Pier Walk trace"):
		return false
	file.store_string(JSON.stringify({lod=detail,frames=frames,before_mem=start_memory,after_mem=finish_memory,
			jobs=top,draws=visits,trace=rows}, "",true))
	file.close()
	measured = true
	return arrived

func _play(_resume:bool) -> void:
	var args := OS.get_cmdline_user_args()
	draw = "--draw" in args
	detail = 0 if "--near" in args else (2 if "--far" in args else 1)
	await _solo(false)
	if failures:
		return
	scene.set_view_distance(detail,false)
	if draw:
		RenderingServer.force_draw(false)
	if not await _inn() or not await _bond() or not await _to_tideglass():
		return
	await _tick(SETTLE_TICKS)
	_test(measured and stream.settled() and (not draw or visits.size()==MARKS.size()),"complete arrival")
	if draw:
		RenderingServer.force_draw(false)
