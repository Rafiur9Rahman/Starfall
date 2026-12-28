extends RefCounted
## The requested orbit and the actual lens are separate. A tree can shorten
## the boom without ever changing aim, movement, or the player's zoom setting.
const SHELL := 1 << 14
const RADIUS := .18
const SKIN := .09
const MIN_ARM := .52
const EYE := 1.09
const COMFORT := 2.85
const SIDE := 29.0
const MAX_PITCH := 88.0
const NEAR_LIMIT := 1.78
const MARGIN_PITCH := 7.0
const HOLD := .14
const RELEASE := 4.8
const TURN_RATE := 7.2
const MANUAL_GRACE := .38
# Project about a third of a second along the actual path. Even at
# a gallop, sample often enough to see a pole between two steps.
const LEAD_SECONDS := .36
const FAR_LEAD := .47
const MAX_LEAD := 6.9
const FAR_ZOOM_IN_RATE := 8.1
const Orbit := preload("res://room_3d/orbit.gd")
const PROBE_SPACING := .44
const ZOOM_IN_RATE := 6.5
const ZOOM_OUT_RATE := 4.7
const APPROACH_RATE := 29.
const RISE_RATE := 14.
const FALL_RATE := 7.
const TURN_CAP := 170.
const FORECAST_CLEAR := COMFORT-.16
const FORECAST_CLOSE := NEAR_LIMIT+.12
const LEAD_EPS := .045
const PAIR_FACE := 1.14
const PAIR_GUTTER := .36
const PAIR_CLOSE := 3.12
const PAIR_MEDIUM := .61
const PAIR_PROFILE := 1.39
const PAIR_OPPOSITE := 1.88
const PAIR_HIGH := 27.
const PAIR_OVER := 42.
const PAIR_LOW := 8.
const PAIR_YAWS := [-Orbit.TALK_YAW,Orbit.TALK_YAW,PAIR_MEDIUM,-PAIR_MEDIUM,PAIR_PROFILE,-PAIR_PROFILE,PAIR_OPPOSITE,-PAIR_OPPOSITE]

const MIN_GAIN := .5
const EASE_MARGIN := .012
const SHAPE_GRID := 24.0

# Static shapes, batched by neighbourhood. Rooflines, branches and cloth
# stop the camera without blocking walkers, NPCs, or a rider's feet.
var groups := {}
var spheres := {}
var boxes:Dictionary[Vector3,BoxShape3D] = {}
var probe := PhysicsShapeQueryParameters3D.new()
var arm := INF
var hold := 0.0
var manual := 0.0
var shoulder := 0.0
var lift := 0.0
var last_origin := Vector3.INF
var blocked := false
var recovering := false

# At ordinary walking zoom, make room for the sails as the bridge
# comes into view. The requested angles, zoom and movement axes never
# change. Leave close inspection and overhead views to the player.
func approach_pitch(target: Vector3, yaw: float, pitch: float, distance: float) -> float:
	const Road := preload("res://room_3d/suncrest_route.gd")
	const LIFT := 5.75
	const BEGIN := Road.MOUTH.y+24.
	const END := Road.GATE.y-22.
	const PITCH_BAND := Vector3(12.,25.,49.)
	if target.z>BEGIN or target.z<END or cos(yaw)<=0.:
		return pitch
	var approach := smoothstep(0.,BEGIN-Road.MOUTH.y,BEGIN-target.z)
	approach *= smoothstep(0.,Road.LANDING.y-END,target.z-END)
	approach *= 1.-smoothstep(8.,24.,absf(target.x-Road.MOUTH.x))
	approach *= smoothstep(0.,.85,cos(yaw))
	approach *= smoothstep(Orbit.MIN_DISTANCE,Orbit.START_DISTANCE,distance)
	approach *= 1.-smoothstep(Orbit.START_DISTANCE,Orbit.MAX_DISTANCE,distance)
	approach *= smoothstep(PITCH_BAND.x,PITCH_BAND.y,rad_to_deg(pitch))
	approach *= 1.-smoothstep(PITCH_BAND.y,PITCH_BAND.z,rad_to_deg(pitch))
	return pitch-deg_to_rad(LIFT)*approach

func _init() -> void:
	var ball := SphereShape3D.new()
	ball.radius = RADIUS
	probe.shape = ball
	probe.collide_with_areas = false

func _add(town: Node3D, point: Vector3, shape: Shape3D, basis := Basis.IDENTITY) -> void:
	var tile := Vector2i((Vector2(point.x,point.z)/SHAPE_GRID).floor())
	if not groups.has(tile):
		var group := StaticBody3D.new()
		group.name = "Sight %d %d" % [tile.x,tile.y]
		group.collision_layer = SHELL
		group.collision_mask = 0
		town.add_child(group)
		groups[tile] = group
	var body: StaticBody3D = groups[tile]
	var owner := body.create_shape_owner(body)
	body.shape_owner_set_transform(owner,Transform3D(basis,point))
	body.shape_owner_add_shape(owner,shape)

# As with tree crowns, opposite sides of a lane can share a shape.
# Keep the orientation in the owner transform, including angled eaves.
func box(town: Node3D, centre: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	if not boxes.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		boxes[size] = shape
	_add(town,centre,boxes[size],basis)

func drum(town: Node3D, point: Vector3, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	_add(town,point+Vector3.UP*height*.5,shape)

func crown(town: Node3D, centre: Vector3, radius: float) -> void:
	var key := snappedf(radius,.1)
	if not spheres.has(key):
		var shape := SphereShape3D.new()
		shape.radius = key
		spheres[key] = shape
	_add(town,centre,spheres[key])

func reset() -> void:
	arm = INF
	hold = 0
	shoulder = 0
	lift = 0
	last_origin = Vector3.INF
	blocked = false
	recovering = false

func take_control() -> void:
	manual = MANUAL_GRACE

func _reach(space: PhysicsDirectSpaceState3D, start: Vector3, axis: Vector3, length: float) -> float:
	probe.transform = Transform3D(Basis.IDENTITY,start)
	probe.motion = axis*length
	var sweep := space.cast_motion(probe)
	if sweep.is_empty() or sweep[0]>=1.0:
		return length
	return maxf(MIN_ARM,sweep[0]*length-SKIN)

func _axis(yaw: float, pitch: float) -> Vector3:
	return Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))

# One sweep on sitting. A number of benches back directly onto a shop
# or cafe wall, so a long boom would point straight into the next street.
func bench_reach(seat: Node3D, yaw: float, tilt: float, length: float) -> float:
	probe.collision_mask = SHELL
	var origin := seat.global_position+Vector3.UP*Orbit.TARGET_Y
	return _reach(seat.get_world_3d().direct_space_state,origin,_axis(yaw,tilt),length)

func frame(lens: Camera3D, feet: Vector3, yaw: float, pitch: float, ahead: float, dt: float, cut: bool) -> void:
	var space := lens.get_world_3d().direct_space_state
	var start := feet+Vector3.UP*EYE
	var boom := lens.global_position-start
	var limit := boom.length()
	if limit<MIN_ARM:
		return
	var axis := boom/limit
	var base_pitch := asin(clampf(axis.y,-1,1))
	var base_yaw := atan2(axis.x,axis.z)
	probe.collision_mask = SHELL
	var direct := _reach(space,start,axis,limit)
	var missing := limit-direct
	blocked = missing>0
	var moving := not Settings.reduced_motion
	manual = maxf(0,manual-dt)
	if cut or not last_origin.is_finite() or last_origin.distance_to(start)>COMFORT:
		reset()
		blocked = missing>0
		cut = true
	# Single-point prediction misses trunks that are already behind the
	# next sample. Brake against the entire short stretch ahead. We use
	# a ratio because losing a metre close up feels much larger than far out.
	var tight := direct
	var risk := start
	var ceiling := limit
	# A high overview has farther to travel before it clears an awning.
	var far := smoothstep(Orbit.START_DISTANCE,Orbit.MAX_DISTANCE,limit)
	if not cut and moving and dt>0:
		var seconds := lerpf(LEAD_SECONDS,FAR_LEAD,far)
		var lead := ((start-last_origin)*(seconds/dt)).limit_length(MAX_LEAD)
		lead.y = 0.
		if lead.length_squared()>LEAD_EPS*LEAD_EPS:
			# Decelerating into a facade shouldn't predict a view from indoors.
			var forward := lead.normalized()
			lead = forward*_reach(space,start,forward,lead.length())
			var samples := ceili(lead.length()/PROBE_SPACING)
			for i in range(1,samples+1):
				var step := float(i)/samples
				var origin := start+step*lead
				var future := _reach(space,origin,axis,limit)
				if future<tight:
					tight = future
					risk = origin
				var forecast := lerpf(FORECAST_CLEAR,maxf(future,FORECAST_CLOSE),smoothstep(NEAR_LIMIT-MIN_GAIN,NEAR_LIMIT,future))
				ceiling = minf(ceiling,forecast)
	last_origin = start
	# Raise the lens gradually before a close pass, without touching the
	# user's yaw or the movement axes. A low canopy can rule out lifting.
	# In that case use a shoulder if one opens the view.
	var target_side := 0.
	var target_lift := 0.
	if tight<minf(COMFORT,limit):
		var angle := minf(deg_to_rad(MAX_PITCH),acos(clampf((tight-SKIN)*cos(base_pitch)/COMFORT,0,1))+deg_to_rad(MARGIN_PITCH))
		var best := _reach(space,risk,_axis(base_yaw,angle),limit)
		if best<COMFORT and tight<NEAR_LIMIT:
			var high := deg_to_rad(MAX_PITCH)
			var clearance := _reach(space,risk,_axis(base_yaw,high),limit)
			if clearance>best+MIN_GAIN:
				best = clearance
				angle = high
		if tight<NEAR_LIMIT and best>tight+MIN_GAIN:
			target_lift = maxf(0.,angle-base_pitch)
		if moving and manual<=0 and best<COMFORT:
			var sign_side := -1.0 if shoulder<0 else 1.0
			best = maxf(tight,best)
			for s in [sign_side,-sign_side]:
				var side: float = deg_to_rad(SIDE)*s
				var room := _reach(space,risk,_axis(base_yaw+side,base_pitch),limit)
				if room>best+MIN_GAIN:
					target_side = side
					target_lift = 0.
					best = room
				if best>=COMFORT:
					break
	var cap := deg_to_rad(TURN_CAP)*dt
	var rate := RISE_RATE if target_lift>lift else FALL_RATE
	if cut or not moving:
		lift = target_lift
		shoulder = target_side
	else:
		lift = move_toward(lift,lerpf(lift,target_lift,1.-exp(-rate*dt)),cap)
		shoulder = move_toward(shoulder,lerpf(shoulder,target_side,1.-exp(-TURN_RATE*dt)),cap)
	if absf(shoulder)<.001: shoulder = 0
	if absf(lift)<.001: lift = 0
	var assisted := shoulder!=0 or lift!=0
	var allowance := direct
	if assisted:
		axis = _axis(base_yaw+shoulder,minf(base_pitch+lift,deg_to_rad(MAX_PITCH)))
		allowance = _reach(space,start,axis,limit)
		# Stay with the player when looking over a low verge.
		allowance = minf(allowance,maxf(direct,COMFORT))
	var requested := minf(ceiling,allowance)
	if cut or not is_finite(arm) or not moving or (not recovering and not blocked and ceiling>=limit):
		arm = requested
		hold = 0
	elif requested<arm:
		var approach := lerpf(ZOOM_IN_RATE,FAR_ZOOM_IN_RATE,far)
		arm = maxf(arm*exp(-approach*dt),lerpf(arm,requested,1.-exp(-APPROACH_RATE*dt)))
		hold = HOLD
	elif hold>0:
		hold = maxf(0,hold-dt)
	else:
		arm = minf(arm*exp(ZOOM_OUT_RATE*dt),lerpf(arm,requested,1.-exp(-RELEASE*dt)))
		if requested-arm<EASE_MARGIN:
			arm = requested
	# Only real geometry can override the ease. Shortening the arm may
	# need to be instant, but losing sight of an obstacle never does.
	arm = minf(arm,allowance)
	recovering = assisted or arm<limit
	if not recovering:
		return
	lens.global_position = start+axis*arm
	# Transfer framing gradually, keep the face clear when squeezed in.
	var close := 1.0-smoothstep(COMFORT,maxf(COMFORT+.01,limit),arm)
	var tilt := lerpf(pitch-ahead,asin(clampf(axis.y,-1,1)),close)
	lens.rotation = Vector3(-clampf(tilt+lift*(1.0-close),-.1,deg_to_rad(MAX_PITCH)),yaw+shoulder,0)

# Choose a two-shot only on entering the conversation. Keep the player's
# own orbit, zoom and running-camera recovery independent of this view.
func frame_pair(lens: Camera3D, aim: Vector3, player: Vector3, speaker: Vector3, side: float) -> bool:
	var space := lens.get_world_3d().direct_space_state
	var faces := [player+Vector3.UP*PAIR_FACE,speaker+Vector3.UP*PAIR_FACE]
	probe.collision_mask = SHELL
	if _pair_clear(space,faces,lens.global_position):
		return true
	var heading := atan2(player.x-speaker.x,player.z-speaker.z)
	for pitch in [Orbit.TALK_PITCH,PAIR_HIGH,PAIR_OVER,PAIR_LOW]:
		var distance := Orbit.TALK_RANGE if pitch==Orbit.TALK_PITCH else PAIR_CLOSE
		for yaw in PAIR_YAWS:
			var point := aim+_axis(heading+side*yaw,deg_to_rad(pitch))*distance
			if _pair_clear(space,faces,point,pitch==PAIR_LOW):
				lens.look_at_from_position(point,aim)
				return true
	return false

func _pair_clear(space: PhysicsDirectSpaceState3D, faces: Array, point: Vector3, narrow := false) -> bool:
	probe.transform = Transform3D(Basis.IDENTITY,point)
	probe.motion = Vector3.ZERO
	probe.margin = 0. if narrow else PAIR_GUTTER
	var clear := space.intersect_shape(probe,1).is_empty()
	probe.margin = 0.
	if not clear:
		return false
	for face: Vector3 in faces:
		if narrow:
			# Low fruiting branches can brush the edge of a hood. Check the
			# actual face below them if a wider view would clip the leaves.
			var line := PhysicsRayQueryParameters3D.create(face,point,SHELL)
			if not space.intersect_ray(line).is_empty():
				return false
		else:
			var offset := face-point
			var full := offset.length()
			if _reach(space,point,offset/full,full)<full:
				return false
	return true
