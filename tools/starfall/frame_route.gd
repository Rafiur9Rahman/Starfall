extends "controller_start.gd"
## Run with a fresh StarfallChecks- profile and a real renderer. The simulated
## player is the main scene. No editor viewport or live save is involved.
## Default run uses the same path and clock on the 0.15.0 baseline.
## --morning exercises the new character handoff and normal exit guidance.
## --shortcut visits directly from the lodge instead of taking the circuit.
## --highroads measures the distant hills, trail, shore and new streets.
## --arrivals sprints into Cairnwatch with a virtual pad. Add --bridge for the mail coach.
## --wilds takes the two side trails from North Bridge and exits via
## Quiet Bank. The same script also runs on the pre-habitat checkpoint.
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
var profiled_jobs := 0
var timed := false
var morning := false
var shortcut := false
var _arrival_frames := {}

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
	var opening := current_scene.scene_file_path==OPENING
	if opening:
		scene = current_scene
		await _tick(FRAMES_HZ)
		print("OPENING ",(Time.get_ticks_usec()-started)*.001," ms to ",FRAMES_HZ," frames")
		await _solo(false,true)
		if failures:
			quit(1)
			return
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
	if not opening:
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
	if "--arrivals" in args:
		if await _arrivals("--bridge" in args):
			_write_results()
		else:
			quit(1)
		return
	if "--highroads" in args:
		await _highroads()
		_write_results()
		return
	if "--wilds" in args:
		await _valley()
		_write_results()
		return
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

# Use the actual pad bindings and physics here. Each machine may draw a
# different number of frames per step, so mark appearances by the CSV row,
# not by assuming that a run lasts a particular number of rendered frames.
func _arrivals(bridge:bool) -> bool:
	const WEST_APPROACH := Vector2(-68.,-1482.)
	const NORTH_APPROACH := Vector2(36.,-156.)
	const SQUARE_X := 4.
	const BRIDGE_Z := -101.
	const MORNING := 8.9
	const TIMEOUT_MS := 20_000
	_arrival_frames = {"paz":-1,"rue":-1,"coach":-1} if bridge else {"tess":-1,"keir":-1}
	lap = 1
	room._travel(true,false)
	room.world_time.seconds = MORNING*room.world_time.HOUR_SECONDS
	room.refresh_weather()
	room.actor.position = room.town.Layout.base(NORTH_APPROACH if bridge else WEST_APPROACH)
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = PI if bridge else -PI*.5
	room.orbit.pitch = deg_to_rad(16.)
	room.orbit.desired_distance = 11.
	room.orbit._frame(1.)
	await _sample("load_bridge" if bridge else "load_cairnwatch",FRAMES_HZ*3)
	var start := Time.get_ticks_msec()
	RenderingServer.frame_pre_draw.connect(_mark_arrivals)
	_run_forward(true)
	var reached := false
	while not reached and Time.get_ticks_msec()-start<TIMEOUT_MS:
		await _sample("run",FRAMES_HZ*2,Vector2.ZERO,Vector2.ZERO,false)
		reached = room.actor.position.z>=BRIDGE_Z if bridge else room.actor.position.x>=SQUARE_X
	_run_forward(false)
	RenderingServer.frame_pre_draw.disconnect(_mark_arrivals)
	# Keep terminal and file writes out of the measured sprint.
	for who in _arrival_frames:
		var index:int = _arrival_frames[who]
		if index<0 or index>=samples.size():
			push_error("Did not see "+who+" on this approach")
			return false
		print("ARRIVAL ",who," sample=",index," wall_us=",samples[index].get_slice(",",3))
	if not reached:
		push_error("Sprint stopped short of the destination")
		return false
	await _sample("stop",FRAMES_HZ)
	return true

func _mark_arrivals() -> void:
	for who in _arrival_frames:
		if _arrival_frames[who]>=0:
			continue
		if who=="coach":
			var cart = room.living.stand.cart
			if cart and cart.visible:
				_arrival_frames[who] = samples.size()
		elif room.living.actors.has(who) and room.living.actors[who].npc.visible:
			_arrival_frames[who] = samples.size()

func _run_forward(held:bool) -> void:
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_B
	button.pressed = held
	Input.parse_input_event(button)
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = -1. if held else 0.
	Input.parse_input_event(stick)

func _highroads() -> void:
	# Sample six distant approaches at running speed. Keep the cold view
	# switch separate, as normal players cross every metre in between.
	const LEGS := {
		"valley":[Vector2(50,-395),Vector2(32,-419),Vector2(6,-436),Vector2(-8,-452),Vector2(-13,-476)],
		"forest":[Vector2(-213,82),Vector2(-282,113),Vector2(-321,117)],
		"trail":[Vector2(410,43),Vector2(402,17),Vector2(429,-14),Vector2(444,-42),Vector2(430,-72),Vector2(430,-79)],
		"port":[Vector2(84,132),Vector2(84,195),Vector2(84,252)],
		"mill":[Vector2(32,-930),Vector2(40,-947),Vector2(42,-972),Vector2(43,-991),Vector2(102,-990)],
		"summit":[Vector2(-113,-1517),Vector2(-36,-1482),Vector2(24,-1482)]}
	lap = 1
	room._travel(true,false)
	for leg in LEGS:
		var path:Array = LEGS[leg]
		var start:Vector2 = path[0]
		var next:Vector2 = path[1]
		room.orbit.pitch = deg_to_rad(16.)
		room.orbit.desired_distance = 11.
		room.orbit.yaw = atan2(start.x-next.x,start.y-next.y)
		room.actor.position = room.town.Layout.base(start)
		room.actor.reset_physics_interpolation()
		await _sample("load_"+leg,FRAMES_HZ*3)
		await _segments(leg,path)

func _valley() -> void:
	# The first sight of each clearing, standing near the herd, three
	# weapons, departure, sleeping groups and a later approach. Match
	# waypoints, speed and camera path even on a pre-encounter build.
	const OUT := [Vector2(36,-90),Vector2(37,-123),Vector2(44,-159),Vector2(41,-174),
		Vector2(31,-195),Vector2(29,-204),Vector2(12,-207),Vector2(5,-207),Vector2(-6,-201),Vector2(-13,-201),Vector2(-21.25,-204),Vector2(-26,-204)]
	const FORK := [Vector2(-26,-204),Vector2(-13,-201),Vector2(-6,-201),Vector2(5,-207),Vector2(12,-207),Vector2(29,-204),Vector2(30,-225),Vector2(36,-240),
		Vector2(45,-256),Vector2(51,-271),Vector2(60,-271),Vector2(72,-266),Vector2(80,-257),
		Vector2(91,-253),Vector2(101,-254),Vector2(108,-260),Vector2(109,-267),Vector2(106,-271)]
	const BACK := [Vector2(106,-271),Vector2(109,-267),Vector2(108,-260),Vector2(101,-254),
		Vector2(91,-253),Vector2(80,-257),Vector2(72,-266),Vector2(60,-271),Vector2(51,-271),
		Vector2(53,-284),Vector2(51,-299),Vector2(42,-316),Vector2(38,-328),Vector2(26,-360),
		Vector2(38,-328),Vector2(23,-303),Vector2(19,-290),Vector2(21,-274),
		Vector2(27,-259),Vector2(36,-240),Vector2(30,-225),Vector2(29,-204)]
	lap = 1
	room._travel(true,false)
	room.orbit.pitch = deg_to_rad(room.training.AIM_PITCH)
	room.orbit.desired_distance = 10.
	room.orbit.pan_time = room.orbit.PAN_TIME
	room.orbit.yaw = 0.
	room.actor.position = room.town.Layout.Suncrest.ground(OUT[0])
	room.actor.reset_physics_interpolation()
	room.orbit._frame(1.)
	await _sample("bridge",FRAMES_HZ*2)
	await _segments("herd",OUT)
	await _sample("grazing",FRAMES_HZ*3)
	await _segments("camp",FORK)
	room.orbit.yaw = 0.
	room.hints.using_pad = true
	var game = room.training
	for kit in ["WAND","BOW_BOX","BLADE"]:
		game._submit(game.Cmd[kit])
		await _sample(kit+"_equip",FRAMES_HZ)
		game._submit(game.Cmd.PRESS)
		await _sample(kit+"_attack",FRAMES_HZ)
		game._submit(game.Cmd.RELEASE)
		await _sample(kit+"_release",FRAMES_HZ*2)
	await _segments("bank",BACK)

func _segments(prefix:String,points:Array) -> void:
	for i in range(1,points.size()):
		var p:Vector2 = points[i-1]
		var q:Vector2 = points[i]
		await _sample(prefix+str(i),ceili(p.distance_to(q)*FRAMES_HZ/room.Model.RUN),p,q)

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

func _sample(phase:String,count:int,a:=Vector2.ZERO,b:=Vector2.ZERO,report:=true) -> void:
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
		# Retiring a cell may hide a simultaneous load in the resident count.
		if stream.profiled_jobs!=profiled_jobs:
			profiled_jobs = stream.profiled_jobs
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
	if not report:
		return
	values.sort()
	print("FRAME ",lap," ",phase," median=",values[count/2]," p95=",values[ceili(count*.95)-1]," peak=",values[-1]," over=",late," loaded=",last_detail)
