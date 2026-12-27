extends "controller_start.gd"
## A repeatable CPU comparison, including old builds with no open houses.
## Sample a scripted camera and feet every 1/60 s. This excludes GPU costs
## and steering. See homewalk for actual input and collision coverage.
const START := Vector2(22,101)
const ROAD := [Vector2(22,120),Vector2(28,151),Vector2(42,151),Vector2(42,140.85)]
const WEST := [Vector2(42,151),Vector2(13,151),Vector2(13,140.85)]
const SPEED := 6.5
const HZ := 60.
const HOUR := 14.
const SEED := 84231
const WARMUP := 120
const SAMPLE := 100
const BUDGET := 1000000./HZ
var game
var stream
var previous := 0
var times := PackedInt64Array()
var peak := 0
var jobs := 0
var slow := 0
var worst := 0
var worst_at := Vector3.ZERO
var worst_tick := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/StarfallChecks-") or FileAccess.file_exists("user://starfall_market.json") or DisplayServer.get_name()!="headless":
		push_error("Requires a fresh StarfallChecks- headless profile.")
		quit(2)
		return
	var begin := Time.get_ticks_usec()
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:
		quit(2)
		return
	await scene_changed
	var opening := current_scene.scene_file_path==OPENING
	if opening:
		scene = current_scene
		await _tick(STARTUP_TICKS)
		await _solo(false,true)
		if failures:
			quit(1)
			return
	print("QUAY startup ms ",(Time.get_ticks_usec()-begin)*.001," ",ProjectSettings.get_setting("application/config/version"))
	game = current_scene
	stream = game.town.stream
	stream.profile_jobs = true
	var args := OS.get_cmdline_user_args()
	game.set_view_distance(2 if "--high" in args else 1 if "--medium" in args else 0,false)
	game.set_camera_assist(false,false)
	game.set_entry_guidance(false,false)
	if not opening:
		game.party._solo()
		game.party._close_journal("citizen")
	game.lodge.use(game,game.story,"key")
	game.lodge.answer(game.story,"desk","return")
	game.world_time.weather_seed = SEED
	game.world_time.seconds = HOUR*game.world_time.HOUR_SECONDS
	game._travel(true,false)
	game.refresh_weather()
	_pose(START,PI)
	for i in WARMUP:
		await process_frame
	_begin()
	await _follow(START,ROAD)
	_report("first east")
	_begin()
	await _follow(ROAD.back(),WEST)
	_report("first west")
	_begin()
	await _follow(WEST.back(),[Vector2(13,151),Vector2(28,151),Vector2(22,120),START])
	await _follow(START,ROAD)
	_report("return")
	if game.get("housing"):
		var home = game.housing
		if not home.book.claim("host","clover",game.story,game.world_time.day,false):
			push_error("Fixture could not lease Clover")
			quit(2)
			return
		home._publish("clover")
		# Give either door the same wait after staging. On builds with both
		# rooms, reverse their order on half the trials to sample each first.
		var doors := ["clover"]
		if game.get("retail"):
			doors.append("quay")
			if "--shop-first" in args:
				doors.reverse()
		var previous_room := ""
		for id: String in doors:
			if previous_room:
				game.guild.place(game,game.story,false,Vector3.INF,false,previous_room)
			_pose(ROAD.back() if id=="clover" else WEST.back(),0.)
			for i in WARMUP:
				await process_frame
			await _enter(id)
			previous_room = id
	quit()

func _enter(id: String) -> void:
	_begin()
	game.guild.place(game,game.story,true,Vector3.INF,false,id)
	for i in SAMPLE:
		await process_frame
		_record()
	if game.shop_id!=id or game.outside:
		push_error("Indoor stage did not enter "+id)
		quit(3)
		return
	_report(id+" threshold")

func _pose(p: Vector2, facing: float) -> void:
	game.actor.position = game.Town.Layout.base(p)
	game.actor.velocity = Vector3.ZERO
	game.actor.rotation.y = facing+PI
	game.actor.reset_physics_interpolation()
	game.orbit.yaw = facing
	game.orbit.pan_time = game.orbit.PAN_TIME

func _follow(start: Vector2, points: Array) -> void:
	var p := start
	for end: Vector2 in points:
		var yaw := p.direction_to(end).angle_to(Vector2.UP)
		while not p.is_equal_approx(end):
			p = p.move_toward(end,SPEED/HZ)
			_pose(p,yaw)
			await process_frame
			_record()

func _begin() -> void:
	times.clear()
	peak = 0
	jobs = stream.profiled_jobs
	slow = 0
	worst = 0
	previous = Time.get_ticks_usec()

func _record() -> void:
	var now := Time.get_ticks_usec()
	times.append(now-previous)
	if now-previous>worst:
		worst = now-previous
		worst_at = game.actor.position
		worst_tick = times.size()
	if now-previous>BUDGET:
		slow += 1
	peak = maxi(peak,stream.active.size())
	previous = now

func _report(label: String) -> void:
	var entry := times[0]
	times.sort()
	var n := times.size()
	print("QUAY %s d%d n=%d ms(p50,p95,p99,max,first) %.3f %.3f %.3f %.3f %.3f >16.67=%d peak_cells=%d/%d detail_jobs=%d slowest_tick=%d at=%s" % [
		label,stream.distance,n,times[n/2]*.001,times[ceili(n*.95)-1]*.001,times[ceili(n*.99)-1]*.001,
		times[-1]*.001,entry*.001,slow,peak,stream.catalog.size(),stream.profiled_jobs-jobs,worst_tick,worst_at])
