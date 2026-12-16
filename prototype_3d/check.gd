extends Node
## Launch with --headless for movement tests. Pass -- --capture in a real
## window to include image captures and an OS-level fullscreen round trip.
const SCENE := preload("res://prototype_3d/shop.tscn")
const Room := preload("res://prototype_3d/shop_mesh.gd")
const Player := preload("res://prototype_3d/oracle.gd")
const Desk := preload("res://prototype_3d/reading_desk.gd")
const Parlour := preload("res://prototype_3d/parlour.gd")
const CONTACT_TOLERANCE := 1.5
const STOP_TOLERANCE := 0.003
const TEST_TICKS := 12
const PROBE_TICKS := 40
const WALK := [&"move_left", &"move_right", &"move_up", &"move_down"]
var shop := SCENE.instantiate()
var failures := 0

func _ready() -> void:
	add_child(shop)
	await _frames(8)
	if "--capture" in OS.get_cmdline_user_args():
		await _visuals()
	else:
		await _movement()
	print("AUDIT shop failures=", failures)
	get_tree().quit(int(failures != 0))

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _hold(direction: Vector2, ticks: int) -> void:
	var buttons := [direction.x < 0, direction.x > 0, direction.y < 0, direction.y > 0]
	for i in WALK.size():
		if buttons[i]:
			Input.action_press(WALK[i])
	for tick in ticks:
		await get_tree().physics_frame
	for action in WALK:
		Input.action_release(action)

func _place(x: float, d: float) -> void:
	shop.oracle.position = Room.pt(x,d)
	await get_tree().physics_frame

func _approach(label: String, start: Vector2, dir: Vector2, stop: float) -> void:
	await _place(start.x, start.y)
	await _hold(dir, PROBE_TICKS)
	var p := Room.project(shop.oracle.position)
	var actual := p.y if dir.x == 0 else p.x
	_check(absf(actual - stop) < CONTACT_TOLERANCE,
		"%s contact %.2f, expected %.2f" % [label, actual, stop])
	_check(not shop.oracle.walking, label + " blocked pose")

func _movement() -> void:
	var rx := Player.FOOT_RADIUS * Room.SCALE_X
	var rd := Player.FOOT_RADIUS * Room.SCALE_Z
	for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN,
			Vector2(1,-1), Vector2(-1,-1), Vector2(1,1), Vector2(-1,1)]:
		await _place(830,807)
		var start: Vector3 = shop.oracle.position
		await _hold(dir, TEST_TICKS)
		var walk: Vector3 = shop.oracle.position - start
		var expected := Player.WALK_SPEED * TEST_TICKS / Engine.physics_ticks_per_second
		var end: Vector3 = shop.oracle.position
		await get_tree().physics_frame
		_check(absf(walk.length() - expected) < STOP_TOLERANCE and end == shop.oracle.position
			and not shop.oracle.walking, "speed and stop " + str(dir))
	# The sloping contact coordinates below include the radius, measured
	# perpendicular to the corresponding face in world space.
	await _approach("guest chair", Vector2(779,740), Vector2.UP, 678)
	await _approach("desk front", Vector2(980,650), Vector2.UP, Desk.DESK.end.y + rd)
	await _approach("desk side", Vector2(1160,536), Vector2.LEFT, Desk.DESK.end.x + rx)
	await _approach("reader chair", Vector2(817,357), Vector2.DOWN, Desk.READER.position.y - rd)
	await _approach("tea table", Vector2(295,761), Vector2.UP, Parlour.TEA_TABLE.end.y + rd)
	await _approach("armchair", Vector2(162,781), Vector2.UP, 719+rd)
	await _approach("Mara", Vector2(554,678), Vector2.LEFT, 477+rx)
	await _approach("console", Vector2(1251,769), Vector2.RIGHT, 1374-rx)
	await _approach("hearth", Vector2(1590,579), Vector2.UP, 527+rd)
	await _approach("map", Vector2(1220,528), Vector2.UP, 451)
	await _approach("cabinet", Vector2(179,576), Vector2.UP, 518+rd)
	await _approach("south wall", Vector2(852,840), Vector2.DOWN, shop.ROOM.end.y - rd)
	# Follow the aisles on foot with held inputs, including behind the high
	# chair, to catch invisible obstacles that single edge probes miss.
	await _place(shop.SPAWN.x, shop.SPAWN.y)
	await _hold(Vector2.LEFT, 55)
	await _hold(Vector2.UP, 176)
	await _hold(Vector2.RIGHT, 94)
	_check(Room.project(shop.oracle.position).distance_to(Vector2(1029,378)) < 4, "cross behind desk")
	await _hold(Vector2.DOWN, 36)
	await _hold(Vector2.RIGHT, 26)
	await _hold(Vector2.DOWN, 140)
	_check(Room.project(shop.oracle.position).distance_to(Vector2(1165,840)) < 4, "return through east aisle")
	await _place(1100,790)
	var start: Vector3 = shop.oracle.position
	for tick in TEST_TICKS:
		shop.oracle.walk(Vector2.RIGHT, true, 1.0 / Engine.physics_ticks_per_second)
		await get_tree().physics_frame
	var run: float = start.distance_to(shop.oracle.position)
	_check(absf(run - Player.RUN_SPEED * TEST_TICKS / Engine.physics_ticks_per_second) < STOP_TOLERANCE,
		"run distance")

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1
	else:
		print("PASS ", message)

func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	Input.parse_input_event(event)
	await _frames(2)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(2)

func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	var path := "user://reading_room_" + label + ".png"
	_check(shot.save_png(path) == OK, "saved " + path + " " + str(shot.get_size()))

func _visuals() -> void:
	if get_window().mode == Window.MODE_FULLSCREEN:
		await _key(KEY_F11)
		await _frames(25)
	await _capture("windowed")
	var initial_size := get_window().size
	var initial_mode := get_window().mode
	print("AUDIT draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	await _key(KEY_F11)
	await _frames(25)
	_check(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, "fullscreen")
	await _capture("fullscreen")
	await _key(KEY_F11)
	await _frames(25)
	_check(get_window().size == initial_size and get_window().mode == initial_mode, "window restored")
	shop.oracle.position = Room.pt(524,525)
	await _key(KEY_C)
	await _key(KEY_EQUAL)
	await _key(KEY_EQUAL)
	await _frames(50)
	await _capture("nook")
	shop.oracle.position = Room.pt(1198,575)
	await _frames(50)
	await _capture("hearth")
	await _key(KEY_0)
	await _frames(50)
	await _capture("reset")
	await _place(532,530)
	await _hold(Vector2.UP, 57)
	await _capture("north")
	await _hold(Vector2.RIGHT, 39)
	await _capture("passing")
	await _hold(Vector2.LEFT, 12)
	await _capture("west")
	await _place(785,600)
	await _frames(3)
	await _capture("behind")
	get_window().size = Vector2i(1280,800)
	get_window().content_scale_factor = 1.5
	await _frames(12)
	await _capture("wide_ui")
