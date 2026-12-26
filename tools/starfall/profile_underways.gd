extends "controller_mine.gd"
## Time the same exact sticks used by the gameplay test. Run at a fixed 60 Hz
## of simulation with presentation uncapped, or at the monitor's normal pace.
## No movie encoding here. Do not time a headless process as a GPU run.
const HEAD := "frame,place,floor,wall_us,build_us,draws,nodes,x,z"
const CSV := "user://underways-frames.csv"
var rows := PackedStringArray()
var last_tick := 0
var last_floor := Map.NONE
var section := "title"

func _play(resume:bool) -> void:
	if DisplayServer.get_name()=="headless" or OS.has_feature("movie"):
		_test(false,"run the frame test with graphics enabled and recording disabled")
		return
	print("SAMPLING ",root.size," ",RenderingServer.get_video_adapter_name())
	rows.append(HEAD)
	process_frame.connect(_frame_cost)
	await super._play(resume)
	process_frame.disconnect(_frame_cost)
	var output := FileAccess.open(CSV,FileAccess.WRITE)
	if not output:
		_test(false,"write frame report")
		return
	output.store_string("\n".join(rows)+"\n")
	output.close()
	print("FRAMES ",rows.size()-1," in ",ProjectSettings.globalize_path(CSV))

func _stamp(label:String) -> void:
	super._stamp(label)
	if not label.begins_with("Cast"):
		section = label.replace(" ","_")

func _frame_cost() -> void:
	var now := Time.get_ticks_usec()
	var elapsed := now-last_tick
	var first := last_tick==0
	last_tick = now
	if first or current_scene!=scene or not is_instance_valid(scene):
		return
	var view = scene.deep_view
	var code:int = view.key
	var changed := code!=last_floor
	var cost:int = view.root.get_meta("build_us",0) if changed and code>=0 else 0
	last_floor = code
	rows.append("%d,%s,%d,%d,%d,%d,%d,%.2f,%.2f"%[Engine.get_process_frames()-start_frame,section,code,elapsed,cost,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			scene.actor.position.x,scene.actor.position.z])
	if changed:
		print("PASSAGE ",code," after ",Engine.get_process_frames()-start_frame," frames, ",cost," us building")
