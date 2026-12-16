extends "res://tools/room_audit.gd"
## Presentation-only sweep. Changes this test window, never settings.cfg.
const WINDOW_SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1280, 800)]
const UI_SCALES: Array[float] = [0.8, 1.0, 1.25, 1.5]

func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	ContentDB.ensure_loaded()
	GameState.new_game(11)
	GameState.campaign.flags["shop_open"] = false
	_root = load("res://scenes/world/game_root.tscn").instantiate()
	get_tree().root.add_child.call_deferred(_root)
	await _frames(25)
	for window_size in WINDOW_SIZES:
		get_window().size = window_size
		for ui_scale in UI_SCALES:
			get_window().content_scale_factor = ui_scale
			await _frames(5)
			_root._fit_stage()
			await _frames(5)
			var stage: SubViewportContainer = _root.get_node("Stage")
			var world: SubViewport = _root.get_node("Stage/World")
			var actual_window := Vector2(get_window().size)
			var k := floorf(minf(actual_window.x / _root.BASE.x, actual_window.y / _root.BASE.y))
			var physical_size := stage.size * stage.scale * ui_scale
			var physical_position := stage.position * ui_scale
			var label := "%dx%d UI %.2f" % [window_size.x, window_size.y, ui_scale]
			_expect(label + ": native viewport", world.size == Vector2i(_root.BASE), str(world.size))
			_expect(label + ": whole-pixel world scale", physical_size.is_equal_approx(_root.BASE * k), str(physical_size))
			# Use the exact integer target, not accumulated scale roundoff: a tiny
			# negative epsilon at 1.5x would otherwise floor to a false -1px margin.
			var expected_position: Vector2 = ((actual_window - _root.BASE * k) * 0.5).floor()
			_expect(label + ": centred world", physical_position.is_equal_approx(expected_position), str(physical_position))
			var hud: Control = _root.get_node("Overlays/HUD/Row")
			var hud_rect := hud.get_global_rect()
			_expect(label + ": tracker stays on screen", Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).encloses(hud_rect), str(hud_rect))
			await _capture("framing_%dx%d_%d" % [window_size.x, window_size.y, int(ui_scale * 100)])
	_report()
