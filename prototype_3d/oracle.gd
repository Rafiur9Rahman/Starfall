extends CharacterBody3D
## Tune speed in world metres/sec and stride in metres per full gait cycle.
const Art := preload("res://prototype_3d/oracle_art.gd")
const WALK_SPEED := 3.15
const RUN_SPEED := 5.35
const FOOT_RADIUS := 0.275
const BODY_HEIGHT := 1.6
const STRIDE := 1.28
const MOVING_THRESHOLD := 0.04
const HEAD_ON_DEGREES := 23.0
const GAIT := [0, 1, 2, 1]
const PIXEL_HEIGHT := 3.0
const BEHIND_OPACITY := 0.36
const BLINK_INTERVAL := 4.6
const BLINK_DURATION := 0.12

var sprite := Sprite3D.new()
var echo := Sprite3D.new()
var facing := Art.SOUTH
var travel := 0.0
var walking := false
var idle_time := 0.0

func build(m) -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	axis_lock_linear_y = true
	# Stop on a near-square approach, but keep sliding around oblique edges.
	wall_min_slide_angle = deg_to_rad(HEAD_ON_DEGREES)
	var capsule := CapsuleShape3D.new()
	capsule.radius = FOOT_RADIUS
	capsule.height = BODY_HEIGHT
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = BODY_HEIGHT * 0.5
	add_child(shape)
	var art := Art.new().sheet()
	for layer: Sprite3D in [sprite, echo]:
		add_child(layer)
		layer.texture = art
		layer.hframes = art.get_width() / Art.CELL.x
		layer.vframes = art.get_height() / Art.CELL.y
		layer.pixel_size = PIXEL_HEIGHT / m.SCALE_X
		layer.scale.y = m.SCALE_X / m.SCALE_Y
		layer.offset = Vector2(Art.ANCHOR) - Vector2(Art.CELL) * 0.5
		layer.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.name = "Oracle"
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	# Same pixels in the same position. Where a tall backrest hides the
	# character, a translucent silhouette preserves the player's bearings.
	echo.name = "BehindFurniture"
	echo.no_depth_test = true
	echo.render_priority = 2
	echo.modulate.a = BEHIND_OPACITY
	var shade: MeshInstance3D = m.shadow(m.ORIGIN.x, m.ORIGIN.y, 62, 16, 0.78)
	shade.reparent(self, false)
	_set_pose(Art.IDLE)

func _physics_process(delta: float) -> void:
	var axis := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var running := Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	walk(axis, running, delta)

func walk(axis: Vector2, running: bool, delta: float) -> void:
	var speed := RUN_SPEED if running else WALK_SPEED
	velocity = Vector3(axis.x, 0, axis.y).limit_length() * speed
	if not axis.is_zero_approx():
		if absf(axis.x) > absf(axis.y):
			facing = Art.WEST if axis.x < 0 else Art.EAST
		else:
			facing = Art.NORTH if axis.y < 0 else Art.SOUTH
	var previous := position
	move_and_slide()
	var distance := previous.distance_to(position)
	walking = distance > MOVING_THRESHOLD * delta and not axis.is_zero_approx()
	if walking:
		idle_time = 0.0
		travel = fposmod(travel + distance, STRIDE)
		_set_pose(GAIT[int(travel * GAIT.size() / STRIDE)])
	else:
		travel = 0.0
		idle_time = fposmod(idle_time + delta, BLINK_INTERVAL)
		var blink := facing == Art.SOUTH and not Settings.reduced_motion and idle_time > BLINK_INTERVAL - BLINK_DURATION
		_set_pose(Art.BLINK if blink else Art.IDLE)

func _set_pose(col: int) -> void:
	sprite.frame_coords = Vector2i(col, facing)
	echo.frame_coords = sprite.frame_coords
