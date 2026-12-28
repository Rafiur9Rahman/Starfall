extends Node
## Compare identical outdoor views without the live player's menu or saves.
## Run uncapped with --disable-vsync. After -- use --all and optionally --shot.
const SCENE := preload("res://room_3d/room.tscn")
const SETTLE_FRAMES := 90
const WIND_FRAMES := 100 # five seconds at --fixed-fps 20
const WIND_DISTANCE := 9.0
const SAMPLE_FRAMES := 60
const MIXER_DRAIN_SECONDS := .25
const INDOOR_FADE_SECONDS := 2.5
const DEFAULT_MODE := 1
const USEC_PER_MS := 1000.0
const BYTES_PER_MIB := 1024.0*1024.0
const MARKET := Vector3.ZERO
const Road := preload("res://room_3d/suncrest_route.gd")
const CROSSING_LAPS := 3
const DOOR_TIMEOUT := 180
const OUTSIDE_FRAMES := 120
const INDOOR_FRAMES := 180
const CAPITAL_SKIFFS := 12
const EAST_WATCH := preload("res://room_3d/watch_plan.gd").PREFIX+"Eastgate"
const LANDMARK_WINDOWS := [4,8,31,34] # Beacon, mill, observatory, guildhall
# Revisit the identical opening shot after crossing two distant districts.
const ROUTE := [
	{name = "market", point = MARKET, yaw = -90.0},
	{name = "orchard", point = Vector3(-83,0,-21), yaw = 0.0},
	{name = "willowbank", point = Vector3(-97,0,76), yaw = 0.0},
	{name = "festival", point = Vector3(-9,0,91), yaw = 0.0},
	{name = "harbour", point = Vector3(61,0,86), yaw = 180.0},
	{name = "artisan", point = Vector3(89,0,-5), yaw = 0.0},
	{name = "observatory", point = Vector3(0,0,-49), yaw = 0.0},
	{name = "bridge", point = Vector3(22.5,0,31), yaw = -90.0},
	{name = "mill", point = Vector3(-114,0,-30), yaw = 0.0},
	{name = "return", point = MARKET, yaw = -90.0},
]

# Optional foliage review. Preserve the regular ten benchmark views.
const HOUSES := [
	{name="terrace",point=Vector3(-44,0,-38.4),yaw=0.,hour=16.,distance=13.1},
	{name="garden_pair",point=Vector3(57.5,0,-6.4),yaw=0.,hour=17.,distance=11.2},
	{name="row_back",point=Vector3(-44,0,-51.2),yaw=180.,hour=14.,distance=13.5},
	{name="willow",point=Vector3(-98.4,0,70.4),yaw=12.,hour=17.6,distance=14.},
	{name="terrace_wet",point=Vector3(-44,0,-38.4),yaw=-8.,hour=21.,distance=13.1},
	{name="willow_glow",point=Vector3(-99,0,70.4),yaw=9.,hour=23.,distance=14.}
]
const TREES := [
	{name="square",point=Vector3(30,0,1),yaw=-21.0},
	{name="maple",point=Vector3(-83,0,-16),yaw=19.0},
	{name="fruit",point=Vector3(-105,0,10),yaw=0.0},
	{name="willow",point=Vector3(-95,0,78),yaw=-19.0},
	{name="pine",point=Vector3(36,0,-66),yaw=0.0},
	{name="avenue",point=Vector3(-2,0,16.9),yaw=-91.0},
]

const LIFE := [
	{name="showers",point=Vector3(5.0,0,-1.75),yaw=-57,hour=21.0},
	{name="lane",point=Vector3(12,0,1),yaw=-90,hour=20.5},
	{name="greeting",point=Vector3(8,0,-2.55),yaw=0,hour=21.0},
	{name="break",point=Vector3(5.0,0,-1.75),yaw=-57,hour=23.0}
]
const WILD := [
	{name="valley",point=Vector3(-78,0,-88),yaw=-9.0,hour=16.0},
	{name="pass",point=Vector3(36,0,-86),yaw=0.0,hour=16.8},
	{name="ridge",point=Vector3(-149,0,-48),yaw=112.0,hour=17.0},
	{name="orchard_day",point=Vector3(-105,0,7),yaw=0.0,hour=16.0},
	{name="orchard_night",point=Vector3(-105,0,7),yaw=0.0,hour=23.0},
	{name="willow_night",point=Vector3(-95,0,78),yaw=-19.0,hour=23.0},
]

var room
var viewport_rid: RID
var frozen_walkers: Array

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--bake-roads" in args and DisplayServer.get_name() == "headless":
		var ground = preload("res://room_3d/town_ground.gd").new()
		var mask: Image = ground._raster_roads(ground.Layout.new())
		var result := ResourceSaver.save(mask,ground.ROAD_FILE,ResourceSaver.FLAG_COMPRESS)
		print("Bake roads ",error_string(result))
		get_tree().quit(int(result != OK))
		return
	var started := Time.get_ticks_usec()
	room = SCENE.instantiate()
	add_child(room)
	print("TOWN startup_ms=%.2f nodes=%d static_MiB=%.2f"%[(Time.get_ticks_usec()-started)/USEC_PER_MS,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),OS.get_static_memory_usage()/BYTES_PER_MIB])
	room.set_process_unhandled_input(false)
	if "--crossings" in args and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		print("FIRST indoor_ms=%.2f"%[(Time.get_ticks_usec()-started)/USEC_PER_MS])
		await _crossings()
		return
	room.orbit.set_process(false)
	room.hints.hide()
	if "--song" in args:
		await _song_check()
		get_tree().quit(int(failures>0))
		return
	if DisplayServer.get_name() == "headless":
		await _check_stream()
		return
	# Keep every NPC mesh in its original pose without pausing town streaming.
	if "--life" not in args:
		frozen_walkers = room.town.walkers.duplicate()
		room.town.walkers.clear()
	room._travel(true,false)
	if "--wind" in args:
		await _wind_frames()
		get_tree().quit(int(failures>0))
		return
	viewport_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid,true)
	print("BENCH viewport=%s warmup=%d sample=%d"%[get_viewport().size,SETTLE_FRAMES,SAMPLE_FRAMES])
	var modes := [0,1,2] if "--all" in args else [DEFAULT_MODE]
	for index in modes:
		var mode := str(index)
		room.set_view_distance(index,false)
		var route := TREES if "--trees" in args else ROUTE
		if "--wild" in args:
			route = WILD
		if "--life" in args:
			route = LIFE
		if "--houses" in args:
			route = HOUSES
		for stop in route:
			if stop.has("hour"):
				room.world_time.seconds = stop.hour*room.WorldTime.HOUR_SECONDS
				room.refresh_weather()
			_place(stop.point,stop.yaw)
			if stop.has("distance"):
				room.orbit.pitch = deg_to_rad(18.)
				room.orbit.desired_distance = stop.distance
				room.orbit._frame(1.)
			elif stop.has("hour") and stop.hour<18.0 and stop.name!="orchard_day":
				room.orbit.pitch = deg_to_rad(10.0)
				room.orbit.desired_distance = 4.4 if stop.name!="pass" else 11.0
				room.orbit._frame(1.0)
			if stop.name in ["showers","break"]:
				room.orbit.pitch = deg_to_rad(12.0)
				room.orbit.desired_distance = 4.55
				room.orbit._frame(1.0)
			if stop.name=="greeting":
				room.interact()
			await _sample(mode,stop.name,"--shot" in args)
			if stop.name=="greeting":
				room._respond("")
	RenderingServer.viewport_set_measure_render_time(viewport_rid,false)
	get_tree().quit()

var failures := 0
var max_builds := 0
var max_releases := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("PASS ",message)

# Measure the hinge, then the real threshold and any outstanding scenery
# while the residents move. Use a fixed 60 Hz simulation and uncapped render.
func _crossings() -> void:
	var stream = room.town.stream
	room.actor.position = room.passage.landing(0.0,false)
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = PI
	room.orbit._frame(1.0)
	room.save_path = ""
	stream.profile_jobs = true
	for frame in SETTLE_FRAMES:
		await RenderingServer.frame_post_draw
	print("PROFILE pid=",OS.get_process_id())
	for lap in CROSSING_LAPS:
		_check(stream.active.is_empty(),"starting indoors with no loaded cells")
		if not await _cross(lap,true):
			break
		if not await _cross(lap,false):
			break
	_check(stream.active.is_empty(),"final shop visit released scenery")
	for label in stream.job_times:
		var samples: PackedFloat64Array = stream.job_times[label]
		print("BUILDER name=%s median_ms=%.3f peak_ms=%.3f"%[label.replace(" ","_"),
			_median(samples)/USEC_PER_MS,samples[-1]/USEC_PER_MS])
	var before := Time.get_ticks_usec()
	var mask: ImageTexture = room.town.Ground.new()._road_mask(room.town.layout)
	var mask_ms := (Time.get_ticks_usec()-before)/USEC_PER_MS
	print("ROAD bake_ms=%.2f checksum=%d"%[mask_ms,hash(mask.get_image().get_data())])
	print("CROSSINGS failures: ",failures)
	get_tree().quit(int(failures>0))

func _cross(lap: int, leaving: bool) -> bool:
	var stream = room.town.stream
	var frames := PackedFloat64Array()
	var since := Time.get_ticks_usec()
	var waiting := true
	room.interact_queued = true
	for i in DOOR_TIMEOUT:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frames.append((now-since)/USEC_PER_MS)
		since = now
		if room.outside == leaving:
			break
		if waiting and room.passage.amount >= 1.0:
			Input.action_press(&"move_up")
			waiting = false
	Input.action_release(&"move_up")
	if room.outside != leaving:
		_check(false,"doorway timed out")
		return false
	var threshold := frames[-1]
	frames.resize(frames.size()-1)
	frames.sort()
	var before := frames[-1]
	var first: int = stream.loaded_count
	var ready := -1
	frames.clear()
	frames.append(threshold)
	for i in (OUTSIDE_FRAMES if leaving else INDOOR_FRAMES):
		if ready < 0 and (stream.settled() if leaving else stream.active.is_empty()):
			ready = i
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frames.append((now-since)/USEC_PER_MS)
		since = now
	_check(ready >= 0,"finished loading or unloading before the next trip")
	frames.sort()
	print("CROSS lap=%d side=%s before_peak_ms=%.2f first_ms=%.2f peak_ms=%.2f p95_ms=%.2f first_loaded=%d ready_frames=%d nodes=%d static_MiB=%.2f"%[
		lap+1,"street" if leaving else "shop",before,threshold,frames[-1],frames[ceili(.95*frames.size())-1],
		first,ready,Performance.get_monitor(Performance.OBJECT_NODE_COUNT),OS.get_static_memory_usage()/BYTES_PER_MIB])
	return true

# Render actual player views for a motion review in a disposable profile.
func _wind_frames() -> void:
	var route := [{name="orchard",point=Vector3(-105,0,7),yaw=0.0},
			{name="maple",point=Vector3(-83,0,-15),yaw=28.0}]
	if "--wild" in OS.get_cmdline_user_args():
		route = WILD.filter(func(stop): return stop.name.begins_with("orchard_"))
	for stop in route:
		if stop.has("hour"):
			room.world_time.seconds = stop.hour*room.WorldTime.HOUR_SECONDS
			room.refresh_weather()
		_place(stop.point,stop.yaw)
		room.orbit.desired_distance = WIND_DISTANCE if stop.name.begins_with("orchard") else room.orbit.START_DISTANCE
		room.orbit._frame(1.0)
		for i in SETTLE_FRAMES:
			await RenderingServer.frame_post_draw
		for i in WIND_FRAMES:
			await RenderingServer.frame_post_draw
			var path := "user://wind_%s_%03d.jpg"%[stop.name,i]
			if get_viewport().get_texture().get_image().save_jpg(path,.89) != OK:
				_check(false,"cannot save wind frames")
				return
		print("WIND ",stop.name," frames=",WIND_FRAMES)

func _check_meadow(meadow) -> void:
	meadow.weather(0.0,0.0,false)
	var clear: float = meadow.canopy.get_shader_parameter("breeze")
	meadow.weather(1.0,1.0,false)
	meadow.advance(.5,Vector2.ZERO)
	var storm: float = meadow.canopy.get_shader_parameter("breeze")
	var elapsed: float = meadow.clock
	_check(clear>0 and storm>clear and meadow.grass.get_shader_parameter("breeze")==storm and
			meadow.leaves.get_shader_parameter("wind_clock")==elapsed and elapsed>0,
			"shared grass and canopy gusts strengthen in rain")
	meadow.weather(1.0,1.0,true)
	meadow.advance(.5,Vector2(meadow.TILE,0))
	_check(meadow.clock==elapsed and not meadow.loose.visible and
			meadow.canopy.get_shader_parameter("breeze")==0 and meadow.grass.get_shader_parameter("breeze")==0 and
			meadow.turf.position.x==meadow.TILE,"Reduced Motion stops drift and sway but keeps grass coverage")
	room.refresh_weather()
	_check(meadow.loose.visible and meadow.loose.multimesh.instance_count>0,"leaf fall resumes with weather")
	var mask: Image = meadow.grass.get_shader_parameter("clearings").get_image()
	for point in [Vector2.ZERO,Vector2(0,30),meadow.clearings.front().get_center()]:
		var pixel := Vector2i((point-meadow.ORIGIN)*meadow.MASK_SCALE)
		_check(mask.get_pixelv(pixel).r==0,"no meadow in market, river or crop bed at "+str(point))

# Run in real time (no --fixed-fps). The dummy driver still mixes PCM.
func _song_check() -> void:
	var bus := AudioServer.get_bus_index(&"Ambience")
	var master := AudioServer.get_bus_index(&"Master")
	_check(bus>=0 and master>=0,"Ambience and Master buses exist")
	if bus<0 or master<0:
		return
	var record := AudioEffectRecord.new()
	record.format = AudioStreamWAV.FORMAT_16_BITS
	var slot := AudioServer.get_bus_effect_count(master)
	AudioServer.add_bus_effect(master,record)
	room.save_path = ""
	room._travel(true,false)
	_place(Vector3(-105,0,7),0)
	room.world_time.seconds = 7*room.WorldTime.HOUR_SECONDS
	room.world_time.weather_seed = 1
	room.refresh_weather()
	var bird = room.town.wildlife.birds
	bird.enabled = true
	var full_mix := "--orchard-mix" in OS.get_cmdline_user_args()
	room.town.sound.enabled = full_mix
	for call in bird.CALLS:
		_check(not call.stereo and call.loop_mode==AudioStreamWAV.LOOP_DISABLED and call.get_length()>0,
				"mono bird phrase "+call.resource_path)
	bird._rng.seed = 177
	_check(bird.voice.bus==&"Ambience","positional song routes to Ambience")
	room.set_ambience(0,false)
	_check(AudioServer.is_bus_mute(bus),"Off mutes ambience")
	room.set_ambience(room.Party.Menu.DEFAULT_AMBIENCE,false)
	_check(not AudioServer.is_bus_mute(bus),"normal volume resumes")
	record.set_recording_active(true)
	await get_tree().create_timer(12.0).timeout
	record.set_recording_active(false)
	var clip := record.get_recording()
	AudioServer.remove_bus_effect(master,slot)
	if clip:
		var pcm := clip.data
		var peak := 0
		for i in range(0,pcm.size(),2):
			peak = maxi(peak,absi(pcm.decode_s16(i)))
		print("BIRDS peak=",peak," samples=",pcm.size()/4)
		_check(peak>0 and peak<32767,"recorded unclipped song on Master")
		_check(clip.save_to_wav("user://orchard.wav")==OK,"saved orchard.wav")
	else:
		_check(false,"missing recorded audio")
	bird.voice.play()
	await get_tree().physics_frame
	_check(bird.voice.playing,"call active at threshold")
	room._travel(false,false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not bird.voice.playing,"song stops indoors")
	# Stop is immediate for game logic. Give the mix thread time to release
	# its last playback and, in the combined test, let the outdoor beds fade.
	room.actor.position = room.Lodging.Inn.BEDROOM
	await get_tree().create_timer(INDOOR_FADE_SECONDS if full_mix else MIXER_DRAIN_SECONDS).timeout

func _check_wildlife(wild) -> void:
	wild.weather(12,0,false)
	_check(wild.butterflies.visible and not wild.fireflies.visible,"butterflies by day")
	wild.weather(23,0,false)
	_check(wild.fireflies.visible and not wild.butterflies.visible and wild._day==0,"fireflies and quiet birds at night")
	wild.weather(12,1,false)
	_check(not wild.butterflies.visible and not wild.fireflies.visible and wild._day==0,"wildlife shelters in rain")
	wild.weather(12,0,true)
	_check(not wild.butterflies.visible and not wild.fireflies.visible and wild._day>0,"Reduced Motion keeps sound only")
	room.refresh_weather()

func _check_stream() -> void:
	var town = room.town
	var stream = town.stream
	_check_meadow(town.meadow)
	_check_wildlife(town.wildlife)
	var ground = town.Ground.new()
	var saved := load(ground.ROAD_FILE) as Image
	_check(ground._matches(saved,town.layout) and saved.get_data() == ground._raster_roads(town.layout).get_data(),
			"baked road mask matches the current survey byte for byte")
	var changed = ground.Layout.new()
	changed.roads.append(PackedVector2Array([Vector2.ZERO,Vector2.ONE]))
	_check(not ground._matches(saved,changed),"an edited road invalidates the stored mask")
	var bodies: Array = town.find_children("*","StaticBody3D",true,false)
	var plan: Array = town.layout.buildings.duplicate()
	var mill_xz: Vector2 = town.layout.LANDMARKS["Windmill Farm"]
	var mill := Vector3(mill_xz.x,0,mill_xz.y)
	var lamps: Array = town.find_children("*","OmniLight3D",true,false)
	var benches: Array = town.benches.duplicate()
	var reflections: PackedVector2Array = town.water_lights.duplicate()
	_check(stream.active.is_empty() and stream.total_count > 0 and stream.loaded_details == 0 and
			stream.detail_count > 0 and town.skiffs.is_empty(),"shop starts without outdoor scenery buffers")
	var fade_valid := not lamps.is_empty()
	for lamp: OmniLight3D in lamps:
		if not lamp.distance_fade_enabled or lamp.distance_fade_begin+lamp.distance_fade_length >= stream.FAR_METRES.front():
			print("Lamp outside fade range ",lamp.get_path()," ",lamp.distance_fade_enabled," ",lamp.distance_fade_begin," ",lamp.distance_fade_length)
			fade_valid = false
	_check(fade_valid,"lanterns fade before the shortest far plane")
	room.actor.position = room.passage.landing(0.0,false)
	room.passage.toggle(room)
	await _settle()
	_check(not town.visible and stream.loaded_count > 0 and stream.loaded_count < stream.total_count,
			"opening the local door prepares a limited hidden street")
	var near_only := true
	for key in stream.active:
		if stream._distance_sq(key) > stream.CELL_METRES*stream.CELL_METRES:
			near_only = false
	_check(near_only,"door preparation stays within one cell radius")
	room.passage.toggle(room)
	await get_tree().create_timer(stream.INDOOR_GRACE+.25).timeout
	_check(stream.active.is_empty() and town.skiffs.is_empty(),"closing without crossing releases the preview")
	room._travel(true,false)
	var counts := []
	var details := []
	for index in stream.FAR_METRES.size():
		var previous: float = room.orbit.lens.far
		room.set_view_distance(index,false)
		if index > 0:
			_check(room.orbit.lens.far == previous,"larger view waits for its scenery in mode %d"%index)
		await _settle()
		counts.append(stream.loaded_count)
		details.append(stream.loaded_details)
		_check(room.orbit.lens.far == stream.FAR_METRES[index],"view plane for mode %d"%index)
	var quay_meshes := _quay_meshes()
	print("SCENERY active at market ",counts," of ",stream.total_count)
	print("SCENERY district groups ",details," of ",stream.detail_count)
	_check(details[0] > 0 and details[0] < details[1] and details[1] <= details[2] and
			details[2] < stream.detail_count,"even High leaves the far end of the road unloaded")
	_check(_capital_loaded(stream),"High loads every capital group and only the adjacent road cells")
	var first_watch: Node = town.watch.active.get(EAST_WATCH)
	_check(_market_registrations(mill_xz),"High registers the three landmarks, sleeping Eastgate watch and twelve distinct boats")
	var groups := []
	var window_mesh: Mesh
	var shared := true
	for windows in town.find_children("Windows","MultiMeshInstance3D",true,false):
		groups.append(windows.multimesh.instance_count)
		if not window_mesh:
			window_mesh = windows.multimesh.mesh
		shared = shared and window_mesh == windows.multimesh.mesh
	groups.sort()
	_check(groups == LANDMARK_WINDOWS and shared,"all 77 landmark windows share their mesh")

	_check(_active_at(town.SQUARE) and not _active_at(mill),"fountain runs while the distant windmill rests")
	_check(town.walkers.any(func(w): return w.model.distant_pose) and
			town.walkers.any(func(w): return not w.model.distant_pose),"walkers use both nearby and distant pose rates")
	_check(counts[0] > 0 and counts[0] < counts[1] and counts[1] < counts[2],"more scenery at each higher setting")
	room.set_view_distance(0,false)
	await _settle()
	var home: Dictionary = stream.active.duplicate()
	for stop in ROUTE:
		_place(stop.point,stop.yaw)
		await _settle()
		if stop.name == "mill":
			_check(_active_at(mill) and not _active_at(town.SQUARE),"sails resume and fountain rests at Windmill Farm")
		if stop.name == "festival":
			_check(_active_at(Vector3(town.Fair.WHEEL.x,0,town.Fair.WHEEL.y)),"carousel runs at Festival Green")
		for key in stream.active:
			var bounds: Rect2 = stream.catalog[key].bounds
			var centre := Vector2(stop.point.x,stop.point.z)
			if centre.distance_to(centre.clamp(bounds.position,bounds.end)) > room.orbit.lens.far+stream.PREFETCH_METRES+stream.RETAIN_METRES:
				_check(false,"distant chunk left behind")
		if stop.name == "willowbank":
			var released := false
			for key in home:
				if not stream.active.has(key) and not is_instance_valid(home[key]):
					released = true
			_check(released,"distant chunks freed on the other bank")
	await _road_stream()
	# Change direction and distance before earlier queues can settle.
	for stop in ROUTE:
		_place(stop.point,stop.yaw)
		room.set_view_distance(2 if stop.name != "return" else 0,false)
		await get_tree().process_frame
	await _settle()
	_check(max_builds <= stream.MAX_LOADS and max_releases <= stream.MAX_RELEASES,"bounded work after crossing town")
	_check(town.find_children("*","OmniLight3D",true,false) == lamps and benches == town.benches and
			reflections == town.water_lights,"changing views preserves lights, seating and river reflections")
	_check(town.find_children("*","StaticBody3D",true,false) == bodies and town.layout.buildings == plan,
			"colliders and minimap footprints unchanged")
	_check(town.walkers.size() == 12,"all twelve residents stay simulated")
	room._travel(false,false)
	await get_tree().create_timer(stream.INDOOR_GRACE+.1).timeout
	for frame in stream.catalog.size():
		if stream.active.is_empty():
			break
		await get_tree().process_frame
	_check(town.valley.roadside.signs.is_empty(),"street signs unregister indoors")
	_check(stream.loaded_count == 0 and stream.loaded_details == 0 and stream.active.is_empty(),"indoor visit releases scenery buffers")
	_check(town.watch.active.is_empty() and not is_instance_valid(first_watch),"the first Eastgate watch was freed indoors")
	_check(town.animators.size() == 1 and not _active_at(town.SQUARE) and town.skiffs.is_empty(),
			"unloaded animations and boats release all registrations")
	_check(town.find_children("Windows","MultiMeshInstance3D",true,false).is_empty(),"landmark instance buffers unload indoors")
	_check(town.walkers.all(func(w): return not w.model.animate_pose),"outdoor poses sleep in the shop")
	room._travel(true,false)
	await _settle()
	_check(stream.loaded_count == counts[0] and stream.loaded_details == details[0],"same scenery returns at the shop door")
	room.set_view_distance(2,false)
	await _settle()
	_check(_market_registrations(mill_xz) and stream.loaded_details == details[2] and
			_capital_loaded(stream),"no duplicate or stale registrations on reload")
	_check(not quay_meshes.is_empty() and _quay_meshes()==quay_meshes,
			"the café and both parts of the carousel reuse their meshes after a trip indoors")
	print("SCENERY failures: ",failures)
	get_tree().quit(int(failures > 0))

# At the square High also reaches the first post on Pier Walk. Match
# each registration to its position, including the dormant watch. A
# stale sentry must never compensate for a missing landmark or skiff.
func _market_registrations(mill: Vector2) -> bool:
	var town = room.town
	var duty: Node = town.watch.active.get(EAST_WATCH)
	if town.watch.active.size()!=1 or not is_instance_valid(duty) or duty.is_processing():
		return false
	var post: Vector2 = town.watch.posts[EAST_WATCH].feet
	var expected := [Vector2(town.SQUARE.x,town.SQUARE.z),town.Fair.WHEEL,mill,post]
	if town.animators.get(duty)!=post or town.animators.size()!=expected.size():
		return false
	for node in town.animators:
		if not is_instance_valid(node) or not node.is_inside_tree() or town.animators[node] not in expected:
			return false
		expected.erase(town.animators[node])
	var seen := {}
	for boat: Node3D in town.skiffs:
		if not is_instance_valid(boat) or not boat.is_inside_tree() or seen.has(boat):
			return false
		seen[boat] = true
	return expected.is_empty() and seen.size()==CAPITAL_SKIFFS

func _quay_meshes() -> Array:
	# High at the square includes both landmarks. Only the meshes survive
	# retirement. Each fresh instance needs its own labels, lights and motion.
	var town = room.town
	var cafe: Node3D
	for cell in town.stream.active.values():
		for part in cell.get_children():
			if part.name==town.Quayside.NAME:
				cafe = part
	var wheel: Node3D = town.animators.find_key(town.Fair.WHEEL)
	_check(cafe and wheel,"the quay café and rotating platform are present")
	if not cafe or not wheel:
		return []
	var words := []
	for tag: Label3D in cafe.find_children("*","Label3D",true,false):
		words.append(tag.text)
	_check(words.count(town.Quayside.NAME)==3 and words.count("OPEN")==1,
			"three enamel signs and the open sign return with the café")
	var canopy := wheel.get_parent()
	var glow := cafe.find_children("*","Sprite3D",true,false)+canopy.find_children("*","Sprite3D",true,false)
	_check(glow.size()==3 and glow.all(func(halo): return town.weather._halos.has(halo)),
			"two ship lanterns and the carousel finial follow the evening light")
	var parts := []
	for node: Node in [cafe,canopy,wheel]:
		var pieces := node.find_children("*","MeshInstance3D",node==cafe,false)
		if pieces.size()==1 and pieces[0].mesh.get_surface_count()>0:
			parts.append(pieces[0].mesh)
	_check(parts.size()==3,"separate café, canopy and pony geometry")
	return parts

func _road_stream() -> void:
	var town = room.town
	var stream = town.stream
	var sails = town.valley.windmill
	for point: Vector2 in [Road.MOUTH,Road.FORK,Road.COURT]:
		_place(Road.ground(point),0.)
		var counts := []
		var details := []
		for index in stream.FAR_METRES.size():
			room.set_view_distance(index,false)
			await _settle()
			await get_tree().process_frame
			counts.append(stream.loaded_count)
			details.append(stream.loaded_details)
			var limit: float = stream.FAR_METRES[index]+stream.PREFETCH_METRES+stream.RETAIN_METRES
			var bounded: bool = stream.active.size()<stream.catalog.size()
			for key in stream.active:
				bounded = bounded and stream._distance_sq(key)<=limit*limit
			_check(bounded and room.orbit.lens.far==stream.FAR_METRES[index],
					"local cells and view limit at %s in mode %d"%[point,index])
			if point==Road.COURT:
				_check(is_instance_valid(sails.mill) and sails.mill.visible and not sails.skyline.visible and
						town.skiffs.is_empty(),"village without harbour boats in mode %d"%index)
			elif point==Road.MOUTH:
				_check(not is_instance_valid(sails.mill) and sails.skyline.visible,
						"bridge skyline without live village in mode %d"%index)
		print("SCENERY road ",point," instances ",counts," details ",details)
		_check(counts[0]<counts[1] and counts[1]<counts[2] and counts[2]<stream.total_count,
				"road settings load progressively at "+str(point))
	_place(Road.ground(Road.MERGE+Vector2.DOWN*4.),0.)
	room.orbit.pitch = deg_to_rad(10.)
	room.orbit.desired_distance = 9.
	room.orbit._frame(1.)
	await _settle()
	await get_tree().process_frame
	var post: Node3D
	for board in town.valley.roadside.signs:
		if board.global_position.distance_to(Road.ground(Road.MERGE))<15.:
			post = board
	_check(is_instance_valid(post) and not post.visible and is_equal_approx(room.orbit.desired_distance,9.),
			"the merge sign clears the player at a low angle without changing zoom")
	_place(Road.ground(Road.MERGE),180.)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(is_instance_valid(post) and post.visible,"both directions show on the way home")
	# The camera trails the traveller. Check the view between the gate
	# and oven as well as the final position next to the miller.
	var entrance := Road.STILE.lerp(Road.COURT,.4)
	_place(Road.ground(entrance),0.)
	room.set_view_distance(0,false)
	await _settle()
	await get_tree().process_frame
	_check(room.orbit.lens.far==stream.FAR_METRES[0] and is_instance_valid(sails.mill) and
			sails.mill.visible and not sails.skyline.visible,
			"Low shows the detailed mill on entering the oven square at walking zoom")
	# Reverse through both ends of the journey with queued work still pending.
	for point: Vector2 in [Road.BANK,Road.MOUTH,Road.COURT,Road.GATE]:
		_place(Road.ground(point),180.)
		room.set_view_distance(0 if point==Road.BANK or point==Road.GATE else 2,false)
		await get_tree().process_frame
	await _settle()
	await get_tree().process_frame
	_check(not is_instance_valid(sails.mill) and not is_instance_valid(town.valley.village._flames),
			"village detail freed after a rapid return")

func _capital_loaded(stream) -> bool:
	var radius: float = stream.FAR_METRES.back()+stream.PREFETCH_METRES
	var expected := 0
	for key in stream.catalog:
		var near: bool = stream._distance_sq(key)<=radius*radius
		for job in stream.catalog[key].details:
			if job.loaded!=near or (room.town.Layout.Region.CAPITAL.has_point(job.at) and not job.loaded):
				return false
			expected += int(near)
	return expected==stream.loaded_details

func _active_at(at: Vector3) -> bool:
	var town = room.town
	var where := Vector2(at.x,at.z)
	var node = town.animators.find_key(where)
	if not node:
		_check(false,"missing animated landmark at %s"%where)
		return false
	return node.is_processing()

func _settle() -> void:
	var stream = room.town.stream
	for i in stream.catalog.size()+stream.detail_count+2:
		var before: Dictionary = stream.active.duplicate()
		var groups: int = stream.loaded_details
		var old_groups := {}
		for key in before:
			old_groups[key] = stream.catalog[key].details.filter(func(job): return job.loaded).size()
		await get_tree().process_frame
		var retired := 0
		for key in before:
			if not stream.active.has(key):
				retired += 1
				groups -= old_groups[key]
		max_builds = maxi(max_builds,stream.active.size()-before.size()+retired+stream.loaded_details-groups)
		max_releases = maxi(max_releases,retired)
		if stream.settled():
			return
	_check(false,"streaming failed to settle")

func _place(point: Vector3, yaw: float) -> void:
	room.actor.position = point
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = deg_to_rad(yaw)+PI
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = deg_to_rad(yaw)
	room.orbit.pitch = deg_to_rad(room.STREET_PITCH)
	room.orbit.desired_distance = room.orbit.START_DISTANCE
	room.orbit._frame(1.0)
	room.hud.guide(room)

func _sample(mode: String, place: String, shot: bool) -> void:
	var peak_us := 0
	var last := Time.get_ticks_usec()
	for i in SETTLE_FRAMES:
		await RenderingServer.frame_post_draw
		var at := Time.get_ticks_usec()
		peak_us = maxi(peak_us,at-last)
		last = at
	if not room.town.stream.settled():
		push_error("Unfinished streaming at " + place)
	var elapsed := PackedFloat64Array()
	var gpu := PackedFloat64Array()
	var primitives := PackedFloat64Array()
	var calls := PackedFloat64Array()
	var buffers := PackedFloat64Array()
	var previous := Time.get_ticks_usec()
	for i in SAMPLE_FRAMES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		elapsed.append((now-previous)/USEC_PER_MS)
		previous = now
		var gpu_ms := RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
		if gpu_ms>0.0:
			gpu.append(gpu_ms)
		primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		buffers.append(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)/BYTES_PER_MIB)
	var median := _median(elapsed)
	var p95 := elapsed[ceili(.95*elapsed.size())-1]
	var gpu_text := "n/a" if gpu.is_empty() else "%.2f"%_median(gpu)
	var stream = room.town.stream
	print("BENCH %s %s median_ms=%.2f p95_ms=%.2f gpu_ms=%s prim=%d calls=%d buffer_MiB=%.2f loaded=%d/%d static_MiB=%.2f nodes=%d warm_peak_ms=%.2f details=%d/%d"%[
		mode,place,median,p95,gpu_text,_median(primitives),_median(calls),_median(buffers),
		stream.loaded_count,stream.total_count,OS.get_static_memory_usage()/BYTES_PER_MIB,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),peak_us/USEC_PER_MS,stream.loaded_details,stream.detail_count])
	if shot:
		var path := ProjectSettings.globalize_path("user://scenery_%s_%s.png"%[mode,place])
		var result := get_viewport().get_texture().get_image().save_png(path)
		print("SHOT ",path," ",error_string(result))

func _median(values: PackedFloat64Array) -> float:
	values.sort()
	var middle := values.size() >> 1
	return (values[middle]+values[(values.size()-1) >> 1])*.5
