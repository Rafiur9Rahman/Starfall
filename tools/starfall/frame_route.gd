extends SceneTree
## Run with a fresh StarfallChecks- profile and a real renderer. The simulated
## player is the main scene. No editor viewport or live save is involved.
## Default run uses the same path and clock on the 0.15.0 baseline.
## --morning exercises the new character handoff and normal exit guidance.
## --shortcut visits directly from the lodge instead of taking the circuit.
## See tools/astra/README.md for fixed-step vs paced measurements.
const LAPS := 3
const FRAMES_HZ := 60
const STAGE_SEED := 84231
const BUDGET_US := 1_000_000.0 / FRAMES_HZ
const CLOCK_START := 17.0
const MORNING_HOUR := 7.0
const SHOWER_HOUR := 21.0
const BRIDGE := Vector2(22.5,22)
const QUAY := Vector2(75,84)
const PLAZA := Vector2(0,0)
const WAYPOINTS := [PLAZA,Vector2(22.5,0),BRIDGE,Vector2(22.5,42),Vector2(45,58),QUAY]
const HIGH_DISTANCE := 2
var room
var view: RID
var lap := 0
var previous := 0
var pre_draw := 0
var samples := PackedStringArray()
var detail_counts := {}
var last_detail := 0
var timed := false
var morning := false
var shortcut := false

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	var dir := OS.get_user_data_dir().replace("\\","/")
	if not dir.contains("/StarfallChecks-") or DisplayServer.get_name()=="headless" or FileAccess.file_exists("user://starfall_market.json"):
		push_error("Requires an empty, private graphical test profile")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	timed = "--realtime" in args
	morning = "--morning" in args
	shortcut = "--shortcut" in args
	var started := Time.get_ticks_usec()
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:
		quit(2)
		return
	await scene_changed
	room = current_scene
	print("START ",(Time.get_ticks_usec()-started)*.001," ms ",root.size," ",RenderingServer.get_video_adapter_name())
	view = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view,true)
	RenderingServer.frame_pre_draw.connect(_pre)
	var stream = room.town.stream
	stream.profile_jobs = true
	room.set_view_distance(0 if "--low" in args else HIGH_DISTANCE,false)
	room.set_camera_assist(false,false)
	room.world_time.weather_seed = STAGE_SEED
	room.set_entry_guidance(morning,false)
	await _sample("title",FRAMES_HZ)
	if morning and room.party.has_method("_start_journey"):
		room.party._start_journey(room.look.duplicate(),"citizen")
	else:
		room.party._solo()
		room.party._close_journal("citizen")
	await _sample("begin",FRAMES_HZ)
	if not shortcut:
		# Stand in for a player who took the key and handed it back.
		room.lodge.use(room,room.story,"key")
		room.lodge.answer(room.story,"desk","return")
	for i in (1 if timed else LAPS):
		lap = i+1
		if room.outside:
			room._travel(false,false)
		room.world_time.seconds = (MORNING_HOUR if morning else CLOCK_START)*room.world_time.HOUR_SECONDS
		room.refresh_weather()
		room.actor.position = room.passage.landing(0.,false)
		room.actor.reset_physics_interpolation()
		room.orbit.yaw = PI
		room.orbit.pan_time = room.orbit.PAN_TIME
		room.orbit._frame(1.)
		await _sample("lodge",FRAMES_HZ*3)
		if not shortcut:
			await _outside()
			if not room.outside:
				quit(2)
				return
		room.training.visit()
		await _sample("visit",FRAMES_HZ*2)
		if room.training.mine()==null:
			push_error("Failed to enter training")
			quit(2)
			return
		for kit in ["WAND","BOW_BOX","BLADE"]:
			var game = room.training
			game._submit(game.Cmd[kit])
			await _sample(kit+"_equip",FRAMES_HZ)
			game._submit(game.Cmd.PRESS)
			await _sample(kit+"_attack",FRAMES_HZ)
			game._submit(game.Cmd.RELEASE)
			await _sample(kit+"_release",FRAMES_HZ*2)
	_write_results()

func _outside() -> void:
	room.interact_queued = true
	await _sample("open",FRAMES_HZ)
	Input.action_press(&"move_up")
	await _sample("threshold",FRAMES_HZ+FRAMES_HZ/2)
	Input.action_release(&"move_up")
	if not room.outside:
		push_error("Failed to leave the lodge at %s %s %s"%[room.actor.position,room.orbit.yaw,room.passage.amount])
		return
	await _sample("market",FRAMES_HZ*4)
	# Repeat the same moving sight lines, regardless of crowd collisions.
	for j in range(1,WAYPOINTS.size()):
		var a:Vector2 = WAYPOINTS[j-1]
		var b:Vector2 = WAYPOINTS[j]
		var count := ceili(a.distance_to(b)/room.Model.RUN*FRAMES_HZ)
		await _sample("road"+str(j),count,a,b)
	await _sample("harbour",FRAMES_HZ)
	var save_start := Time.get_ticks_usec()
	room._save()
	print("SAVE ",lap," ",Time.get_ticks_usec()-save_start," us")
	await _sample("save",FRAMES_HZ/2)
	room.world_time.seconds = SHOWER_HOUR*room.world_time.HOUR_SECONDS
	room.refresh_weather()
	await _sample("rain",FRAMES_HZ*2)

func _write_results() -> void:
	var file := FileAccess.open("user://frames.csv",FileAccess.WRITE)
	file.store_line("lap,phase,i,wall_us,pre_us,submit_us,gpu_ms,draws,details,job,job_us")
	file.store_string("\n".join(samples))
	file.close()
	RenderingServer.viewport_set_measure_render_time(view,false)
	print("FRAMES complete ",samples.size()," real time ",timed)
	quit(0)

func _pre() -> void:
	pre_draw = Time.get_ticks_usec()

func _sample(phase:String,count:int,a:=Vector2.ZERO,b:=Vector2.ZERO) -> void:
	var values := PackedInt64Array()
	var late := 0
	var stream = room.town.stream
	if previous==0:
		previous = Time.get_ticks_usec()
	for i in count:
		if a!=b:
			var xy:Vector2 = a.lerp(b,float(i)/count)
			var p := Vector3(xy.x,0,xy.y)
			p.y = room.town.Layout.street_y(p)
			room.actor.position = p
			room.actor.reset_physics_interpolation()
			room.orbit.yaw = atan2(a.x-b.x,a.y-b.y)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var dt := now-previous
		values.append(dt)
		if dt>BUDGET_US: late+=1
		var cost := 0
		var job := ""
		if stream.loaded_details>last_detail:
			for key in stream.job_times:
				var n:int = stream.job_times[key].size()
				for k in range(detail_counts.get(key,0),n):
					cost += int(stream.job_times[key][k])
					job += str(key).replace(","," ")+"+"
				detail_counts[key] = n
		last_detail = stream.loaded_details
		samples.append("%d,%s,%d,%d,%d,%d,%.3f,%d,%d,%s,%d"%[lap,phase,i,dt,pre_draw-previous,now-pre_draw,
			RenderingServer.viewport_get_measured_render_time_gpu(view),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),last_detail,job,cost])
		previous = now
	values.sort()
	print("FRAME ",lap," ",phase," median=",values[count/2]," p95=",values[ceili(count*.95)-1]," peak=",values[-1]," over=",late," loaded=",last_detail)
