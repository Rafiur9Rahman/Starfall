extends Node3D
## Standalone study. All input and window changes are local to this scene.
const Room := preload("res://prototype_3d/shop_mesh.gd")
const Oracle := preload("res://prototype_3d/oracle.gd")
const FloorArt := preload("res://prototype_3d/floor.gd")
const BackWall := preload("res://prototype_3d/back_wall.gd")
const ReadingDesk := preload("res://prototype_3d/reading_desk.gd")
const Parlour := preload("res://prototype_3d/parlour.gd")
const Atmosphere := preload("res://prototype_3d/atmosphere.gd")
const SPAWN := Vector2(824,840)
const ROOM := Rect2(50,320,1600,610)
const WALL := 25.0
const CAMERA_DISTANCE := 23.0
const STEEP_PITCH := 36.0
const ZOOM_STEP := 0.15
const MAX_ZOOM := 1.6
const CAMERA_RESPONSE := 11.0
const FOCUS_HEIGHT := 0.92

@onready var camera: Camera3D = $RoomCamera
var room := Room.new()
var oracle := Oracle.new()
var zoom := 1.0
var pitch := Room.PITCH
var _previous_mode := Window.MODE_WINDOWED
var _window_size := Vector2i.ZERO
var _window_position := Vector2i.ZERO

func _ready() -> void:
	get_window().title = "Oracle Inc.   •   The Reading Room"
	add_child(room)
	room.name = "Furnishings"
	_walls()
	FloorArt.new().build(room)
	BackWall.new().build(room)
	ReadingDesk.new().build(room)
	Parlour.new().build(room)
	var lights := Atmosphere.new()
	add_child(lights)
	lights.build(room)
	add_child(oracle)
	oracle.name = "Apprentice"
	oracle.build(room)
	oracle.position = Room.pt(SPAWN.x, SPAWN.y)
	_frame(1.0)

func _walls() -> void:
	var a := ROOM.position
	var b := ROOM.end
	room.block("North", Rect2(a.x, a.y-WALL, ROOM.size.x, WALL))
	room.block("South", Rect2(a.x, b.y, ROOM.size.x, WALL))
	room.block("West", Rect2(a.x-WALL, a.y, WALL, ROOM.size.y))
	room.block("East", Rect2(b.x, a.y, WALL, ROOM.size.y))

func _process(delta: float) -> void:
	_frame(1.0 if Settings.reduced_motion else 1.0 - exp(-CAMERA_RESPONSE * delta))

func _frame(weight: float) -> void:
	var angle := deg_to_rad(pitch)
	var aspect := Room.CANVAS.aspect()
	var size := Room.CANVAS.y / Room.SCALE_X / zoom
	var half_h := size * 0.5
	var half_w := half_h * aspect
	# Restrict camera travel to the actual built room. At 1x the limits
	# meet exactly at the painting's design centre.
	var horizontal := maxf(0.0, Room.CANVAS.x / (2.0 * Room.SCALE_X) - half_w)
	var back := Room.pt(0, ROOM.position.y).z
	var front := Room.pt(0, Room.CANVAS.y).z
	var lower := back + (half_h - ROOM.position.y / Room.SCALE_Y * cos(angle)) / sin(angle)
	var upper := front - half_h / sin(angle)
	var focus := oracle.position.z - FOCUS_HEIGHT / tan(angle)
	var center := Vector3(clampf(oracle.position.x, -horizontal, horizontal), 0,
		clampf(focus, lower, maxf(lower, upper)))
	var offset := Vector3(0, sin(angle), cos(angle)) * CAMERA_DISTANCE
	camera.position = camera.position.lerp(center + offset, weight)
	camera.rotation.x = lerpf(camera.rotation.x, -angle, weight)
	camera.size = lerpf(camera.size, size, weight)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: zoom = minf(MAX_ZOOM, zoom + ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN: zoom = maxf(1.0, zoom - ZOOM_STEP)
			MOUSE_BUTTON_MIDDLE: reset_camera()
			_: return
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F11: toggle_fullscreen()
			KEY_ENTER:
				if not event.alt_pressed:
					return
				toggle_fullscreen()
			KEY_C: pitch = STEEP_PITCH if pitch == Room.PITCH else Room.PITCH
			KEY_0, KEY_HOME: reset_camera()
			KEY_EQUAL, KEY_KP_ADD: zoom = minf(MAX_ZOOM, zoom + ZOOM_STEP)
			KEY_MINUS, KEY_KP_SUBTRACT: zoom = maxf(1.0, zoom - ZOOM_STEP)
			KEY_ESCAPE:
				if get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
					toggle_fullscreen()
				else:
					get_tree().quit()
			_: return
	else:
		return
	get_viewport().set_input_as_handled()

func reset_camera() -> void:
	zoom = 1.0
	pitch = Room.PITCH

func toggle_fullscreen() -> void:
	var window := get_window()
	if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		window.mode = _previous_mode
		if _previous_mode == Window.MODE_WINDOWED and _window_size != Vector2i.ZERO:
			window.size = _window_size
			window.position = _window_position
	else:
		_previous_mode = window.mode
		_window_size = window.size
		_window_position = window.position
		window.mode = Window.MODE_FULLSCREEN
