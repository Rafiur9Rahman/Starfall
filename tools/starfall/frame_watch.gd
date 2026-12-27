extends SceneTree
## Optional developer launch of the normal game with a local slow-frame log.
## No constant polling of the game tree or file access during play. The
## normal launcher and both export packs do not load this script.
const LIMIT_US := 25_000
const MAX_ROWS := 1024
const SUMMARY := "user://logs/Starfall-frame-times-"
const COLUMNS := "elapsed_s,frame,interval_ms,before_draw_ms,submit_ms,physics_ticks,draws,view,kit,rain,loaded_details,focused"
const KITS := ["sword","bow","staff"]
var _start_us := 0
var _last_us := 0
var _pre_us := 0
var _last_tick := 0
var _frames := 0
var _late := 0
var _rows := PackedStringArray()

func _initialize() -> void:
	call_deferred("_launch")

func _launch() -> void:
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:
		quit(2)
		return
	await scene_changed
	RenderingServer.frame_pre_draw.connect(_before_draw)
	RenderingServer.frame_post_draw.connect(_record)

func _before_draw() -> void:
	_pre_us = Time.get_ticks_usec()

func _record() -> void:
	var now := Time.get_ticks_usec()
	var tick := Engine.get_physics_frames()
	if _last_us==0:
		_start_us = now
	else:
		_frames += 1
		var elapsed := now-_last_us
		if elapsed>LIMIT_US:
			var line := "%.3f,%d,%.3f,%.3f,%.3f,%d,%d,%s,%d"%[
				(now-_start_us)*.000001,_frames,elapsed*.001,(_pre_us-_last_us)*.001,
				(now-_pre_us)*.001,tick-_last_tick,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				_context(),int(root.has_focus())]
			if _late<MAX_ROWS:
				_rows.append(line)
			else:
				_rows[_late%MAX_ROWS] = line
			_late += 1
	_last_us = now
	_last_tick = tick

func _context() -> String:
	var game = current_scene
	if game and game.scene_file_path=="res://room_3d/opening.tscn":
		return ("menu" if game.menu else "film")+",none,,"
	if not game or not game.is_node_ready() or not game.party:
		return "loading,none,,"
	var view := "lodge"
	var kit := "none"
	if game.party.menu.is_open():
		view = "menu"
	elif game.passage.crossing:
		view = "door"
	elif game.in_guild or game.in_tavern or game.shop_id:
		view = "shop"
	elif game.outside:
		view = "street"
		var fighter = game.training.mine()
		if fighter:
			view = "training"
			if fighter.gear>=0 and fighter.gear<KITS.size():
				kit = KITS[fighter.gear]
	return "%s,%s,%d,%d"%[view,kit,int(game.town.raining),game.town.stream.loaded_details]

func _finalize() -> void:
	if _start_us==0:
		return
	var folder := ProjectSettings.globalize_path("user://logs")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		push_warning("Could not create the local frame log folder.")
		return
	var path := SUMMARY+Time.get_datetime_string_from_system().replace(":","-")+".csv"
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		push_warning("Could not write "+path)
		return
	file.store_line("# %d frames after first draw, %d above %d ms, last %d shown"%[
			_frames,_late,LIMIT_US/1000,_rows.size()])
	file.store_line(COLUMNS)
	for i in _rows.size():
		file.store_line(_rows[(_late-_rows.size()+i)%MAX_ROWS])
	file.close()
	print("Starfall frame log ",ProjectSettings.globalize_path(path))
