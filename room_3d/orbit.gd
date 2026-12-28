extends Node3D
## Indoor walls cut away. Outside the lens moves in front of solid scenery.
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
const INDOOR_LAG := .18
const PAN_TIME := .48
const HEAD := 1.25
const TARGET_Y := .87
const CLOSE_KIT := 5.2
const AIM_SHOULDER := 1.17
const BLADE_LIFT := 7.
const COMPOSITION := 7.3
const CLOSE_COMPOSITION := 4.7
const CUT_DISTANCE := .36
const FADE_ALPHA := .22
# Layers of hair, apron, face and hat otherwise add up to an almost
# opaque silhouette at the minimum dining zoom.
const SERVER_ALPHA := .062
const BENCH_PITCH := 14.
const BENCH_HIGH_EYE := 1.72
const BENCH_NEAR := 1.85
const BENCH_WIDE := 3.75
const SEAT_SIDE := 64.0
const SEAT_TURN_RATE := 5.0
const TALK_RANGE := 3.95
const TALK_PITCH := 13.0
const TALK_YAW := .94
# Leave room above a two-shot for the speaker’s words. Only conversation
# framing changes. Collision tests and the player's walking zoom still apply.
const TALK_HEIGHT := 1.02
const TALK_CENTRE := .32

var lodge_camera := preload("res://room_3d/lodge_camera.gd").new()
var _guide_lodge := false
var room
var lens: Camera3D
var yaw := deg_to_rad(START_YAW)
var pitch := deg_to_rad(START_PITCH)
var assist_outdoors := true
var guide_entries := true
var distance := START_DISTANCE
var desired_distance := START_DISTANCE
var focus: Vector3
var faded := {}
var reveal := false
var seat_yaw := 0.0
var bench_arm := INF
var bench_framing := false
var bench_weight := 0.0
var pan_start := Vector2.ZERO
var pan_goal := Vector2.ZERO
var pan_time := PAN_TIME
var practice_blade := 0.
var _opening_market_door := false
var stick_pad := 0
var stick_velocity := Vector2.ZERO
var zoom_pad := 0
var zoom_button := JOY_BUTTON_INVALID
var zoom_delay := 0.0

func build(host, camera: Camera3D, guide_lodge := false) -> void:
	# The stand-alone F6 art preview has no game, room keys or guest data.
	_guide_lodge = guide_lodge
	room = host
	lens = camera
	# Prime the interpolation pump before the first room/teleport reset.
	focus = room.to_local(room.actor.get_global_transform_interpolated().origin)
	_frame(1.0)

func reset() -> void:
	bench_framing = false
	bench_weight = 0.0
	lodge_camera.take_control()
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
				lodge_camera.take_control()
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
		if room.outside:
			room.town.sight.take_control()
		lodge_camera.take_control()
		bench_framing = false
		reveal = false
		pan_time = PAN_TIME
	yaw = wrapf(yaw-motion.x,-PI,PI)
	pitch = clampf(pitch+motion.y,deg_to_rad(MIN_PITCH),deg_to_rad(MAX_PITCH))

func zoom(factor: float) -> void:
	bench_framing = false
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
	if room.outside:
		# Look along the seat once. Orbit input can interrupt even mid-pan.
		_pan_to(seat.global_rotation.y+PI,deg_to_rad(BENCH_PITCH))
		bench_arm = room.town.sight.bench_reach(seat,pan_goal.x,pan_goal.y,desired_distance)
		bench_framing = true
		return
	# If the chair would hide the seated character, ease to its nearer
	# side. Any deliberate mouse or stick movement immediately takes over.
	var separation := angle_difference(seat.global_rotation.y,yaw)
	if absf(separation) > deg_to_rad(112.0) and not Settings.reduced_motion:
		seat_yaw = seat.global_rotation.y + signf(separation)*deg_to_rad(SEAT_SIDE)
		reveal = true

func walk_yaw(axis: Vector2) -> float:
	# Resolve the same stick direction before either solo motion or a co-op
	# input packet. Never create input, alter its magnitude or steer strafing.
	if not room.exit_input.is_zero_approx():
		return room.exit_walk_yaw
	if axis.normalized().dot(Vector2.UP)<room.Passage.STRAIGHT_AHEAD:
		return yaw
	if room.portal.opening and pan_time<PAN_TIME:
		return room.portal.heading
	if _opening_market_door and room.passage.opening and pan_time<PAN_TIME:
		return pan_goal.x
	return lodge_camera.walk_yaw(room,yaw)

func show_door(outside: bool) -> void:
	if not guide_entries:
		return
	# Approaching backwards can leave the indoor door on a cut-away wall.
	# Show its swing, then let normal forward movement cross the threshold.
	_pan_to(0.0 if outside else PI,pitch)
	_opening_market_door = true

func _pan_to(heading: float, tilt: float) -> void:
	bench_framing = false
	_opening_market_door = false
	reveal = false
	pan_start = Vector2(yaw,pitch)
	pan_goal = Vector2(wrapf(heading,-PI,PI),tilt)
	pan_time = 0.0
	if Settings.reduced_motion:
		yaw = pan_goal.x
		pitch = pan_goal.y
		pan_time = PAN_TIME

func _process(delta: float) -> void:
	if room.hud.panel.visible or room.bag.is_open() or (_guide_lodge and (room.atlas.visible or room.desk.panel.is_open())):
		zoom_button = JOY_BUTTON_INVALID
		stick_velocity = Vector2.ZERO
		return
	if _guide_lodge:
		lodge_camera.advance(room,delta)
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
	_frame(1.0 if Settings.reduced_motion else 1.0-exp(-RESPONSE*delta),true,delta)

func conversation(who: String) -> void:
	var mark: Vector3 = room.town.marker(who)
	var here: Vector3 = room.actor.position
	var side := -1.0 if here.x>mark.x else 1.0
	var angle := deg_to_rad(TALK_PITCH)
	var facing := TALK_YAW*side
	var speaker: bool = room.town.speakers.has(who) or who in room.town.locals or who=="toma" or room.living.actors.has(who)
	# Regional hatches may face either way. A fixed compass direction
	# can place the camera inside the shelter behind its speaker.
	speaker = speaker or who in room.town.watch.posts or room.town.kitchens.owns(who) or who in room.town.guild_posts.offices
	if speaker:
		facing += atan2(here.x-mark.x,here.z-mark.z)
	if who in room.town.mill.WORK:
		speaker = true
		facing = -.62 if who=="sorrel" else .62
		angle = deg_to_rad(20)
	if who == "stall":
		facing += PI
	var centre := mark.lerp(here,TALK_CENTRE)+Vector3.UP*TALK_HEIGHT
	var previous := lens.transform
	var heading := Vector3.BACK.rotated(Vector3.UP,facing)
	lens.position = centre+(heading*cos(angle)+Vector3.UP*sin(angle))*TALK_RANGE
	lens.rotation = Vector3(-angle,facing,0)
	if speaker and not room.town.sight.frame_pair(lens,room.to_global(centre),room.to_global(here),
			room.to_global(mark),side):
		# A conversation in an unusually tight corner can keep the previous
		# walking view rather than placing the camera in a solid object.
		lens.transform = previous

func _frame(weight: float, render_frame := false, dt := 0.0) -> void:
	# Snap calls at a spawn or a crossing use the new physics position.
	# Between ticks, follow the identical pose that Godot is drawing.
	var target: Vector3 = room.actor.position
	if render_frame:
		target = room.to_local(room.actor.get_global_transform_interpolated().origin)
	if room.outside:
		target.y += room.ride.blend*room.ride.CAMERA_LIFT
	# Equipping, drawing, casting and cancelling all keep the same lens.
	# In Guided mode the optional sword offset only clears the hood.
	var blade:bool = _guide_lodge and room.outside and room.training_gear and assist_outdoors and not Settings.reduced_motion and room.training.blade_equipped()
	practice_blade = lerpf(practice_blade,1. if blade else 0.,weight) if room.outside else 0.
	distance = lerpf(distance,desired_distance,weight)
	focus = focus.lerp(target,weight)
	# Avoid a large sideways swing as a sprint reverses in a tight room.
	focus = target+(focus-target).limit_length(STREET_LAG if room.outside else INDOOR_LAG)
	# Raise the lens to show more floor at long range. Taper the extra
	# tilt near vertical so the final degrees of mouse input still work.
	var overview := smoothstep(START_DISTANCE,MAX_DISTANCE,distance)
	var high_pitch := smoothstep(deg_to_rad(START_PITCH),deg_to_rad(MAX_PITCH),pitch)
	var extra_tilt := lerpf(OVERVIEW_TILT, MAX_LENS_PITCH - MAX_PITCH, high_pitch)
	var heading := Vector3.BACK.rotated(Vector3.UP,yaw)
	var angle := pitch + deg_to_rad(extra_tilt) * overview
	if room.outside and assist_outdoors and not Settings.reduced_motion and room.Cavern.at(target)<0:
		angle = room.town.sight.approach_pitch(target,yaw,angle,distance)
		angle = room.town.watch.approach_pitch(target,heading,angle,distance)
	var aim := focus+Vector3.UP*TARGET_Y
	if practice_blade>.0001:
		# A straight approach put the hood over the ready blade. Slide the
		# lens across without turning the camera or the movement axes.
		var lift := smoothstep(deg_to_rad(MIN_PITCH),deg_to_rad(START_PITCH),pitch)*(1.-high_pitch)
		angle += deg_to_rad(BLADE_LIFT)*lift*practice_blade
		var shoulder := AIM_SHOULDER*minf(1.,distance/CLOSE_KIT)
		aim += Vector3.RIGHT.rotated(Vector3.UP,yaw)*shoulder*practice_blade
	# Only the seated shot changes. Never write the zoom preference or
	# steer the walking camera. Sit at eye height against a shop wall.
	var boom := distance
	if bench_framing and room.outside and room.occupied:
		bench_weight = smoothstep(0.,1.,room.sit_amount)
	elif bench_framing or bench_weight>.001:
		bench_framing = false
		bench_weight = lerpf(bench_weight,0.,weight)
	if room.outside and bench_weight>.001:
		boom = lerpf(distance,minf(bench_arm,distance),bench_weight)
		var near := 1.-smoothstep(BENCH_NEAR,BENCH_WIDE,boom)
		aim.y += (BENCH_HIGH_EYE-TARGET_Y)*near*bench_weight
		angle = lerpf(angle,pitch,bench_weight)
	lens.position = aim+(heading*cos(angle)+Vector3.UP*sin(angle))*boom
	# Frame room numbers above the door and keep the hero clear of the hints.
	# Both sides of a threshold use the same curve, even mid-zoom.
	var close := smoothstep(MIN_DISTANCE,lodge_camera.DISTANCE,distance)
	var wide := smoothstep(lodge_camera.DISTANCE,START_DISTANCE,distance)
	var look_ahead := deg_to_rad(lerpf(CLOSE_COMPOSITION*close,COMPOSITION,wide))
	lens.rotation = Vector3(-angle+look_ahead,yaw,0)
	if room.outside:
		if assist_outdoors and room.Cavern.at(target)<0:
			room.town.sight.frame(lens,room.to_global(target),yaw,angle,look_ahead,dt,dt<=0.0)
		return
	indoor_cutaway(lens)

# A held furniture view needs its own sightline, even while the walking
# camera is paused behind a menu. Neither the pose nor the zoom is changed.
func indoor_cutaway(eye: Camera3D) -> void:
	for wall: Node3D in room.walls:
		wall.visible = wall.to_local(eye.global_position).z > CUT_DISTANCE
	_clear_view(eye)

func _clear_view(eye: Camera3D = null) -> void:
	if not eye:
		eye = lens
	var space := get_world_3d().direct_space_state
	var target: Vector3 = room.actor.position+Vector3.UP*HEAD
	var ray := PhysicsRayQueryParameters3D.create(target,eye.global_position,room.FURNITURE_LAYER,[room.actor.get_rid()])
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
			var local := piece.to_local(eye.global_position)
			if local.z >= 0 or absf(local.x)>-local.z*1.25 or local.y>HEAD-local.z*1.1:
				continue
		blocking.append(piece)
	# In a tight orbit the ray can pass over the server's shoulders
	# and still go through the hat. Check just the local kitchen. Leave
	# physical clearance, camera pitch and the saved zoom unchanged.
	var cook:Node3D
	if _guide_lodge and room.shop_id in room.Shops.Branch.KITCHENS:
		var server = room.dining.staff.get(room.shop_id)
		if server and server.set_piece.furnished:
			cook = server.set_piece.staff
			if not blocking.has(cook) and cook.head_in_view_line(target,eye.global_position):
				blocking.append(cook)
	if _guide_lodge and room.shop_id in room.Shops.Branch.IDS:
		var art = room.shops.branches.art.get(room.shop_id)
		if art:
			art.obscure(target,eye.global_position,blocking)
	for piece in blocking:
		if not faded.has(piece):
			var close_detail:bool = piece==cook or piece.has_meta(&"raised_work")
			_inscriptions(piece,false)
			faded[piece] = _ghost_furniture(piece,SERVER_ALPHA if close_detail else FADE_ALPHA)
	for piece in faded.keys():
		if piece not in blocking:
			for entry in faded[piece]:
				if not is_instance_valid(entry[0]):
					continue
				if entry[1]<0:
					entry[0].material_override = entry[2]
				else:
					entry[0].set_surface_override_material(entry[1],entry[2])
			_inscriptions(piece,true)
			faded.erase(piece)

# Label3D is independent of the batched paint. A faded notice board
# should never leave floating words in front of the player.
func _inscriptions(piece: Node3D,shown:bool) -> void:
	if is_instance_valid(piece) and piece.has_meta(&"inscriptions"):
		for tag:Label3D in piece.get_meta(&"inscriptions"):
			tag.visible = shown

# Furniture can be a single material or a combined mesh with many surfaces.
# Use per-instance overrides so fading a pot never affects other displays.
func _ghost_furniture(piece: Node3D,alpha:float) -> Array:
	var original := []
	for mesh: MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
		if mesh.material_override is StandardMaterial3D:
			original.append([mesh,-1,mesh.material_override])
			mesh.material_override = _ghost(mesh.material_override,alpha)
		elif not mesh.material_override and mesh.mesh is ArrayMesh:
			for i in mesh.mesh.get_surface_count():
				var paint := mesh.get_active_material(i) as StandardMaterial3D
				if paint:
					original.append([mesh,i,mesh.get_surface_override_material(i)])
					mesh.set_surface_override_material(i,_ghost(paint,alpha))
	return original

func _ghost(paint: StandardMaterial3D,alpha:float) -> StandardMaterial3D:
	var ghost := paint.duplicate() as StandardMaterial3D
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.albedo_color.a = alpha
	return ghost

func fullscreen() -> void:
	Settings.toggle_fullscreen()
