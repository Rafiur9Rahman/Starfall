extends Node3D
## Only the indoor set uses a cutaway. Outdoors, foreground objects can
## cover the character until the player changes the view.
const START_DISTANCE := 13.0
const START_PITCH := 30.0
const START_YAW := -12.0
const MIN_DISTANCE := 2.4
const MAX_DISTANCE := 22.0
const OVERVIEW_TILT := 18.0
const MAX_LENS_PITCH := 82.0
const MIN_PITCH := 9.0
const MAX_PITCH := 72.0
const WHEEL_FACTOR := 1.115
const ZOOM_HOLD_DELAY := .24
const ZOOM_NOTCHES_PER_SECOND := 7.0
const STICK_DEADZONE := .19
const STICK_CURVE := 1.65
const STICK_RADIANS_PER_SECOND := Vector2(2.8,1.65)
const STICK_ACCELERATION := 19.0
const RADIANS_PER_PIXEL := .004
const TURN_SPEED := 2.2
const RESPONSE := 13.0
const STREET_LAG := .11
const PAN_TIME := .48
const HEAD := 1.25
const TARGET_Y := .87
const COMPOSITION := 7.3
const CUT_DISTANCE := .36
const FADE_ALPHA := .22
const SEAT_SIDE := 64.0
const SEAT_TURN_RATE := 5.0
const TALK_RANGE := 3.95
const TALK_PITCH := 13.0
const TALK_YAW := .94
const TALK_HEIGHT := .62

var room
var lens: Camera3D
var yaw := deg_to_rad(START_YAW)
var pitch := deg_to_rad(START_PITCH)
var distance := START_DISTANCE
var desired_distance := START_DISTANCE
var focus: Vector3
var faded := {}
var last_size := Vector2i.ZERO
var last_pos := Vector2i.ZERO
var previous_mode := Window.MODE_WINDOWED
var reveal := false
var seat_yaw := 0.0
var pan_start := Vector2.ZERO
var pan_goal := Vector2.ZERO
var pan_time := PAN_TIME
var stick_pad := 0
var stick_velocity := Vector2.ZERO
var zoom_pad := 0
var zoom_button := JOY_BUTTON_INVALID
var zoom_delay := 0.0

func build(host, camera: Camera3D) -> void:
	room = host
	lens = camera
	focus = room.actor.position
	_frame(1.0)

func reset() -> void:
	reveal = false
	pan_time = PAN_TIME
	stick_velocity = Vector2.ZERO
	zoom_button = JOY_BUTTON_INVALID
	yaw = deg_to_rad(room.STREET_YAW if room.outside else START_YAW)
	pitch = deg_to_rad(room.STREET_PITCH if room.outside else START_PITCH)
	desired_distance = START_DISTANCE

func handle(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y] and absf(event.axis_value)>STICK_DEADZONE:
			stick_pad = event.device
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_RIGHT_STICK:
				# The model faces +Z. The camera sits on the opposite side.
				var tilt := deg_to_rad(room.STREET_PITCH if room.outside else START_PITCH)
				_pan_to(room.actor.rotation.y+PI,tilt)
			JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER:
				# A short tap moves exactly one notch, regardless of frame rate.
				zoom_pad = event.device
				zoom_button = event.button_index
				zoom_delay = ZOOM_HOLD_DELAY
				_shoulder_zoom(1.0)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(event.screen_relative * RADIANS_PER_PIXEL)
	elif event is InputEventMouseButton and event.pressed:
		var notch: float = event.factor if event.factor > 0.0 else 1.0
		match event.button_index:
			MOUSE_BUTTON_WHEEL_DOWN: zoom(pow(WHEEL_FACTOR,notch))
			MOUSE_BUTTON_WHEEL_UP: zoom(pow(WHEEL_FACTOR,-notch))
			MOUSE_BUTTON_MIDDLE: reset()
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_HOME, KEY_0: reset()
			KEY_F11: fullscreen()
			KEY_ENTER:
				if event.alt_pressed:
					fullscreen()
			KEY_EQUAL, KEY_KP_ADD: zoom(1.0/WHEEL_FACTOR)
			KEY_MINUS, KEY_KP_SUBTRACT: zoom(WHEEL_FACTOR)

func turn(motion: Vector2) -> void:
	if not motion.is_zero_approx():
		reveal = false
		pan_time = PAN_TIME
	yaw = wrapf(yaw-motion.x,-PI,PI)
	pitch = clampf(pitch+motion.y,deg_to_rad(MIN_PITCH),deg_to_rad(MAX_PITCH))

func zoom(factor: float) -> void:
	desired_distance = clampf(desired_distance*factor, MIN_DISTANCE, MAX_DISTANCE)

func _shoulder_zoom(notches: float) -> void:
	zoom(pow(WHEEL_FACTOR,notches if zoom_button==JOY_BUTTON_LEFT_SHOULDER else -notches))

func _read_pad(delta: float) -> Vector2:
	if zoom_button != JOY_BUTTON_INVALID:
		# Poll the physical state so a release swallowed by UI cannot latch.
		if not Input.is_joy_button_pressed(zoom_pad,zoom_button):
			zoom_button = JOY_BUTTON_INVALID
		elif zoom_delay > 0:
			zoom_delay = maxf(0,zoom_delay-delta)
		else:
			_shoulder_zoom(ZOOM_NOTCHES_PER_SECOND*delta)
	var stick := Vector2(Input.get_joy_axis(stick_pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(stick_pad,JOY_AXIS_RIGHT_Y))
	# Remap the whole usable travel to 0..1. Accelerate on deflection,
	# but stop immediately at neutral to avoid drifting past the target.
	var amount := clampf(inverse_lerp(STICK_DEADZONE,1.0,stick.length()),0.0,1.0)
	var target := stick.normalized()*pow(amount,STICK_CURVE)*STICK_RADIANS_PER_SECOND
	if amount == 0.0 or Settings.reduced_motion:
		stick_velocity = target
	else:
		if stick_velocity.dot(target)<0.0:
			stick_velocity = Vector2.ZERO
		stick_velocity = stick_velocity.lerp(target,1.0-exp(-STICK_ACCELERATION*delta))
	return stick_velocity

func show_seat(seat: Node3D) -> void:
	# If the chair would hide the seated character, ease to its nearer
	# side. Any deliberate mouse or stick movement immediately takes over.
	var separation := angle_difference(seat.global_rotation.y,yaw)
	if absf(separation) > deg_to_rad(112.0) and not Settings.reduced_motion:
		seat_yaw = seat.global_rotation.y + signf(separation)*deg_to_rad(SEAT_SIDE)
		reveal = true

func show_door(outside: bool) -> void:
	# Approaching backwards can leave the indoor door on a cut-away wall.
	# Show its swing, then let normal forward movement cross the threshold.
	_pan_to(0.0 if outside else PI,pitch)

func _pan_to(heading: float, tilt: float) -> void:
	reveal = false
	pan_start = Vector2(yaw,pitch)
	pan_goal = Vector2(wrapf(heading,-PI,PI),tilt)
	pan_time = 0.0
	if Settings.reduced_motion:
		yaw = pan_goal.x
		pitch = pan_goal.y
		pan_time = PAN_TIME

func _process(delta: float) -> void:
	if room.hud.panel.visible or room.bag.is_open():
		zoom_button = JOY_BUTTON_INVALID
		stick_velocity = Vector2.ZERO
		return
	var axes := Vector2(float(Input.is_key_pressed(KEY_R))-float(Input.is_key_pressed(KEY_Q)),
			float(Input.is_key_pressed(KEY_PAGEUP))-float(Input.is_key_pressed(KEY_PAGEDOWN)))
	var pad := _read_pad(delta)
	if not axes.is_zero_approx():
		turn(axes*TURN_SPEED*delta)
	elif not pad.is_zero_approx():
		turn(pad*delta)
	if pan_time < PAN_TIME:
		pan_time = minf(PAN_TIME,pan_time+delta)
		var blend := smoothstep(0,PAN_TIME,pan_time)
		yaw = lerp_angle(pan_start.x,pan_goal.x,blend)
		pitch = lerpf(pan_start.y,pan_goal.y,blend)
	elif reveal:
		yaw = lerp_angle(yaw,seat_yaw,1.0-exp(-SEAT_TURN_RATE*delta))
		reveal = room.sitting and absf(angle_difference(yaw,seat_yaw)) > .002
	_frame(1.0 if Settings.reduced_motion else 1.0-exp(-RESPONSE*delta))

func conversation(who: String) -> void:
	var mark: Vector3 = room.town.marker(who)
	var side := -1.0 if room.actor.position.x > mark.x else 1.0
	var angle := deg_to_rad(TALK_PITCH)
	var facing := TALK_YAW*side
	if room.town.speakers.has(who) or who in room.town.locals:
		var toward: Vector3 = room.actor.position-mark
		facing += atan2(toward.x,toward.z)
	if who == "stall":
		facing += PI
	var centre := mark.lerp(room.actor.position,.32)+Vector3.UP*TALK_HEIGHT
	var heading := Vector3.BACK.rotated(Vector3.UP,facing)
	lens.position = centre+(heading*cos(angle)+Vector3.UP*sin(angle))*TALK_RANGE
	lens.rotation = Vector3(-angle,facing,0)

func _frame(weight: float) -> void:
	distance = lerpf(distance,desired_distance,weight)
	focus = focus.lerp(room.actor.position,weight)
	if room.outside:
		focus = room.actor.position+(focus-room.actor.position).limit_length(STREET_LAG)
	# Raise the lens to show more floor at long range. Taper the extra
	# tilt near vertical so the final degrees of mouse input still work.
	var overview := smoothstep(START_DISTANCE,MAX_DISTANCE,distance)
	var high_pitch := smoothstep(deg_to_rad(START_PITCH),deg_to_rad(MAX_PITCH),pitch)
	var extra_tilt := lerpf(OVERVIEW_TILT, MAX_LENS_PITCH - MAX_PITCH, high_pitch)
	var angle := pitch + deg_to_rad(extra_tilt) * overview
	var heading := Vector3.BACK.rotated(Vector3.UP,yaw)
	var aim := focus+Vector3.UP*TARGET_Y
	lens.position = aim+(heading*cos(angle)+Vector3.UP*sin(angle))*distance
	var look_ahead := deg_to_rad(COMPOSITION) * smoothstep(MIN_DISTANCE,START_DISTANCE,distance)
	lens.rotation = Vector3(-angle+look_ahead,yaw,0)
	if room.outside:
		return
	for wall: Node3D in room.walls:
		wall.visible = wall.to_local(lens.global_position).z > CUT_DISTANCE
	_clear_view()

func _clear_view() -> void:
	var space := get_world_3d().direct_space_state
	var target: Vector3 = room.actor.position+Vector3.UP*HEAD
	var ray := PhysicsRayQueryParameters3D.create(target,lens.global_position,room.FURNITURE_LAYER,[room.actor.get_rid()])
	ray.hit_from_inside = true
	var blocking := []
	var excluded := ray.exclude
	for i in 5:
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			break
		excluded.append(hit.rid)
		ray.exclude = excluded
		var piece: Node3D = hit.collider.get_parent()
		if not piece.is_visible_in_tree():
			continue
		# The seat's collision volume encloses the sitting player, but only
		# its backrest can actually cover their face.
		if piece == room.occupied:
			var local := piece.to_local(lens.global_position)
			if local.z >= 0 or absf(local.x)>-local.z*1.25 or local.y>HEAD-local.z*1.1:
				continue
		blocking.append(piece)
		if not faded.has(piece):
			var original := {}
			for surface: MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
				var paint := surface.material_override as StandardMaterial3D
				if paint == null:
					continue
				var ghost := paint.duplicate() as StandardMaterial3D
				ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				ghost.albedo_color.a = FADE_ALPHA
				original[surface] = paint
				surface.material_override = ghost
			faded[piece] = original
	for piece in faded.keys():
		if piece not in blocking:
			for surface in faded[piece]:
				surface.material_override = faded[piece][surface]
			faded.erase(piece)

func fullscreen() -> void:
	var window := get_window()
	if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		window.mode = previous_mode
		if last_size != Vector2i.ZERO and previous_mode == Window.MODE_WINDOWED:
			window.size = last_size
			window.position = last_pos
	else:
		previous_mode = window.mode
		last_size = window.size
		last_pos = window.position
		window.mode = Window.MODE_FULLSCREEN
