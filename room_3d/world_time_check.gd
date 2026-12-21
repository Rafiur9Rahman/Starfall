extends Node
## Standalone clock checks. For the seven visual reviews run with a window
## and -- --capture in a fresh StarfallWeather- profile under TEMP.
const Clock := preload("res://room_3d/world_time.gd")
const TEST_SEED := 1
const REAL_DAY := 24.0*60.0
const REAL_HOUR := REAL_DAY/24.0
const SECONDS_PER_MINUTE := 60.0
const BRIDGE_WEST := Vector3(19.65,0,27)
const BRIDGE_EAST := Vector3(25.35,0,27)
const MARKET := Vector3(2,0,.4)
const BY_WINDOW := Vector3(2,0,1.6)
const BRIDGE_YAW := 100.0
const BRIDGE_PITCH := 11.0
const BRIDGE_DISTANCE := 10.0
const DRAW_FRAMES := 4
const STREAM_TIMEOUT_FRAMES := 240
const OUTPUT := "user://weather/"
var failures := 0

func verify(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		failures += 1

func _ready() -> void:
	_evening()
	_drift()
	_invalid_data()
	if "--capture" in OS.get_cmdline_user_args() and failures == 0:
		await _capture()
	print("WORLD TIME failures: ",failures)
	get_tree().quit(int(failures > 0))

func _evening() -> void:
	var host := Clock.new()
	host.weather_seed = TEST_SEED
	verify(host.day == 1 and host.hour() == 7.0 and Clock.description(host.weather()) == "Clear",
			"first arrival during guest breakfast")
	host.advance((20-Clock.FIRST_HOUR)*REAL_HOUR)
	verify(host.hour() == 20.0 and host.weather().y == 0.0,"first shower starts gently at 20:00")
	var fade := REAL_HOUR*Clock.TRANSITION_HOURS
	host.advance(fade*.5)
	var halfway := host.weather()
	verify(halfway.y > 0.0 and halfway.y < Clock.SHOWERS.y and Clock.description(halfway) == "Rain",
			"rain builds gradually")
	var guest := Clock.new()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(host.snapshot()))
	verify(guest.restore(saved) and guest.weather().is_equal_approx(halfway) and guest.hour() == host.hour(),
			"late arrival restores the same shower mid-fade")
	host.advance(fade*.5)
	verify(host.weather().is_equal_approx(Clock.SHOWERS),"full shower")
	host.advance(3*REAL_HOUR-fade)
	verify(host.hour() == 23.0 and Clock.description(host.weather()) == "Cloudy","rain clears by 23:00")
	var before := host.weather()
	host.advance(REAL_HOUR)
	verify(host.day == 2 and host.hour() == 0.0 and host.weather().is_equal_approx(before),
			"midnight keeps the previous sky as the next forecast starts")
	guest.advance(4*REAL_HOUR-fade*.5)
	# Compare unrelated frame sizes for a day beyond the authored opening.
	var matches := true
	for step in 24:
		host.advance(REAL_HOUR)
		guest.advance(REAL_HOUR*.25)
		guest.advance(REAL_HOUR*.75)
		matches = matches and host.weather().is_equal_approx(guest.weather())
	verify(matches and guest.day == 3 and guest.hour() == 0.0,"deterministic forecast through a 24-minute day")

func _drift() -> void:
	var host := Clock.new()
	var guest := Clock.new()
	for signum in [-1,1]:
		guest.restore(host.snapshot())
		guest.seconds += signum*Clock.SNAP_ERROR*.5
		var start := guest.seconds
		guest.restore(host.snapshot(),true)
		verify(guest.seconds == start,"small drift (%+d) leaves the visible clock intact"%signum)
		var catchup := Clock.SNAP_ERROR/Clock.MAX_SLEW
		guest.advance(catchup)
		host.advance(catchup)
		verify(guest.seconds > start and is_equal_approx(guest.seconds,host.seconds),
				"gradual correction (%+d) converges without rewinding"%signum)
	host.advance(REAL_DAY)
	guest.restore(host.snapshot(),true)
	verify(guest.snapshot() == host.snapshot(),"large drift immediately restores host time")

func _invalid_data() -> void:
	var clock := Clock.new()
	var original := clock.snapshot()
	var rejected := not Clock.valid(null) and not clock.restore({})
	for pair in [["day",0],["day",1.5],["day",Clock.MAX_DAY+1],["seconds","12"],["seconds",-1],
			["seconds",NAN],["seconds",INF],["seconds",Clock.DAY_SECONDS],["seed",true],
			["seed",0],["seed",1.5],["seed",Clock.MAX_SEED+1]]:
		var bad := original.duplicate()
		bad[pair[0]] = pair[1]
		rejected = rejected and not clock.restore(bad,true) and clock.snapshot() == original
	verify(rejected,"malformed snapshots leave the current world untouched")

func _capture() -> void:
	var profile := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\","/").simplify_path()
	var isolated := not temp.is_empty() and profile.get_base_dir() == temp and (
			profile.get_file().begins_with("StarfallWeather-") and
			ProjectSettings.globalize_path("user://").begins_with(profile+"/"))
	if not isolated or DisplayServer.get_name() == "headless" or DirAccess.dir_exists_absolute(OUTPUT):
		verify(false,"capture needs a window and a fresh TEMP/StarfallWeather- profile")
		return
	if DirAccess.make_dir_absolute(OUTPUT) != OK:
		verify(false,"create capture directory")
		return
	var room = load("res://room_3d/room.tscn").instantiate()
	add_child(room)
	# Pause the player's clock and inputs while the scenery stream keeps working.
	room.set_physics_process(false)
	room.orbit.set_process(false)
	room.world_time.weather_seed = TEST_SEED
	room.hints.hide()
	room.hud.visible = "--hud" in OS.get_cmdline_user_args()
	room._travel(true,false)
	await _shot(room,"sunrise",6,10,BRIDGE_EAST,-BRIDGE_YAW,BRIDGE_PITCH,BRIDGE_DISTANCE)
	await _shot(room,"noon",12,0,MARKET,-82,14,10)
	await _shot(room,"sunset",17,40,BRIDGE_WEST,BRIDGE_YAW,BRIDGE_PITCH,BRIDGE_DISTANCE)
	await _shot(room,"dusk",19,0,BRIDGE_WEST,BRIDGE_YAW,BRIDGE_PITCH,BRIDGE_DISTANCE)
	await _shot(room,"rain",20,40,MARKET,-82,14,10)
	await _shot(room,"night",23,0,MARKET,-82,14,10)
	room._travel(false,false)
	await _shot(room,"indoors",20,40,BY_WINDOW,-30,14,7.5)
	print("Weather screenshots ",ProjectSettings.globalize_path(OUTPUT))

func _shot(room, label: String, hour: int, minute: int, at: Vector3, yaw: float, pitch: float, distance: float) -> void:
	room.actor.position = at
	room.actor.rotation.y = deg_to_rad(yaw)+PI
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = deg_to_rad(yaw)
	room.orbit.pitch = deg_to_rad(pitch)
	room.orbit.desired_distance = distance
	room.orbit._frame(1.0)
	room.world_time.seconds = hour*Clock.HOUR_SECONDS+minute*SECONDS_PER_MINUTE
	room.refresh_weather()
	room.hud.fade.hide()
	room.hud.guide(room)
	for frame in STREAM_TIMEOUT_FRAMES:
		await RenderingServer.frame_post_draw
		if frame+1 >= DRAW_FRAMES and (not room.outside or room.town.stream.settled()):
			var image := get_viewport().get_texture().get_image()
			verify(image.save_png(OUTPUT+label+".png") == OK,"capture "+label)
			return
	verify(false,"streaming timeout for "+label)
