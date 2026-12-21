extends "res://room_3d/town_check.gd"
## Optional 60 Hz footage of the live game using the same stick and sprint
## inputs as the long traversal. Cuts change the starting place and time.
const K := Town.Layout.Region
const Stops := preload("res://room_3d/wayside.gd")
const SETTLE := 52
const RATE := 60
const MORNING := 9.35
const GOLDEN := 17.4
const GLOAM := 18.6
const SEED := 5145

func _ready() -> void:
	if "--capture" not in OS.get_cmdline_user_args() or not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		push_error("Use a private StarfallChecks profile and --capture.")
		get_tree().quit(2)
		return
	add_child(room)
	await frames(9)
	room.setup_menu(false)
	await frames(4)
	room.set_view_distance(2,false)
	room.set_camera_assist(false,false)
	room.party._start_journey(room.look.duplicate(),"later")
	await frames(22)
	room.lodge.use(room,room.story,"key")
	room.lodge.answer(room.story,"desk","return")
	room.world_time.weather_seed = SEED
	room._travel(true,false)
	room.town.sound.enabled = true
	room.hints.using_pad = true
	if "--suncrest" in OS.get_cmdline_user_args():
		await _suncrest()
	else:
		await _places()
	await finish_audio_check()
	print("FILM failures: ",errors)
	get_tree().quit(int(errors>0))

func _press(which:JoyButton) -> void:
	await pad_button(which,true)
	await pad_button(which,false)

func _show(label:String) -> void:
	print("FRAME ",Engine.get_process_frames()," ",label," ",room.actor.position)
	if "--proof" in OS.get_cmdline_user_args():
		RenderingServer.force_draw(false)
		verify(get_viewport().get_texture().get_image().save_png("user://"+label+".png")==OK,"frame "+label)

func _prepare_view(start:Vector2,finish:Vector2,hour:float,pitch:float=13.,zoom:float=10.) -> void:
	room.world_time.seconds = hour*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	room.atlas.routes.clear()
	var facing := start.direction_to(finish)
	var angle := atan2(-facing.x,-facing.y)
	room.actor.position = Town.Layout.base(start)
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = angle+PI
	room.actor.reset_physics_interpolation()
	room.orbit.pitch = deg_to_rad(pitch)
	room.orbit.desired_distance = zoom
	room.orbit.yaw = angle
	room.orbit._frame(1.)
	var stream = room.town.stream
	for i in stream.catalog.size()+stream.detail_count+1:
		stream.tick(room.town,room.actor.position,1./RATE)
		if stream.settled():
			break
	await frames(SETTLE)
	room.hud._process(room.hud.NOTICE_TIME)
	room.update_prompts()

func _path(label:String,a:Vector2,b:Vector2,hour:=MORNING,pitch:=12.,zoom:=10.) -> void:
	await _prepare_view(a,b,hour,pitch,zoom)
	var dir := a.direction_to(b)
	var length := a.distance_to(b)
	var steps := ceili(length*RATE/room.Model.RUN)
	await pad_button(JOY_BUTTON_B,true)
	steer(dir.rotated(room.orbit.yaw))
	await frames(10)
	_show("in-"+label)
	await frames(steps/2-10)
	_show("mid-"+label)
	await frames(steps/2)
	_show("out-"+label)
	steer(Vector2.ZERO)
	await pad_button(JOY_BUTTON_B,false)
	var here := Vector2(room.actor.position.x,room.actor.position.z)
	verify(here.distance_to(b)<1.85,"cross "+label+" "+str(here))
	await frames(14)

# Smooth the view with the right stick while the left stick follows the
# surveyed centre. The only position assignment is before the camera rolls.
func _turn(toward:Vector2) -> void:
	var lens = room.orbit
	var target := atan2(-toward.x,-toward.y)
	var speed:float = -angle_difference(lens.yaw,target)*4.
	var amount:float = clampf(absf(speed)/lens.STICK_RADIANS_PER_SECOND.x,0.,1.)
	var raw:float = lerpf(lens.STICK_DEADZONE,1.,pow(amount,1./lens.STICK_CURVE))
	var pad := InputEventJoypadMotion.new()
	pad.axis = JOY_AXIS_RIGHT_X
	pad.axis_value = signf(speed)*raw if amount>.001 else 0.
	Input.parse_input_event(pad)

func _suncrest() -> void:
	var survey:PackedVector2Array = room.town.layout.suncrest.paths[0]
	const LOOK := 13.5
	const LIMIT := 12000
	const CHECKPOINT := 120.
	var next := 1
	var distance := 0.
	var ticks := 0
	var progress := CHECKPOINT
	var offset := 0.
	var height := 0.
	var clear := true
	await _prepare_view(survey[0],survey[1],MORNING,14.,10.6)
	await frames(35)
	_show("in-run")
	await pad_button(JOY_BUTTON_B,true)
	while ticks<LIMIT and next<survey.size():
		var old:Vector3 = room.actor.position
		var point := Vector2(old.x,old.z)
		var forward := point.direction_to(survey[next])
		var corner := survey[next]
		var left := LOOK-point.distance_to(corner)
		if left>0. and next+1<survey.size():
			corner = corner.move_toward(survey[next+1],left)
		_turn(point.direction_to(corner))
		steer(forward.rotated(room.orbit.yaw))
		await frames(1)
		ticks += 1
		var foot:Vector3 = room.actor.position
		var new_point := Vector2(foot.x,foot.z)
		var near := Geometry2D.get_closest_point_to_segment(new_point,survey[next-1],survey[next])
		offset = maxf(offset,near.distance_to(new_point))
		height = maxf(height,absf(foot.y-Town.Layout.street_y(foot)))
		distance += foot.distance_to(old)
		clear = clear and room.training.mine()==null
		if distance>=progress:
			_show("run"+str(int(progress)))
			progress += CHECKPOINT
		if new_point.distance_to(survey[next])<.68:
			next += 1
	steer(Vector2.ZERO)
	await right_stick(JOY_AXIS_RIGHT_X,0.)
	await pad_button(JOY_BUTTON_B,false)
	await frames(96)
	_show("out-run")
	print("MEASURE run %.2f m in %.2f s, offset %.2f m, height error %.4f m"%[distance,ticks/float(RATE),offset,height])
	verify(clear and next==survey.size() and offset<2. and height<EPS and room.town.nearest()=="bess",
			"uninterrupted run on stone to Bess without an encounter")

func _places() -> void:
	await _prepare_view(Vector2(36,-98),K.Road.LANDING,MORNING)
	await _press(JOY_BUTTON_BACK)
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	await frames(12)
	verify(room.atlas.visible and room.atlas.zoom==room.atlas.KINGDOM,"the whole region opens from the stick")
	_show("in-atlas")
	await frames(92)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	await _press(JOY_BUTTON_DPAD_DOWN)
	await frames(5)
	_show("wilds")
	await frames(86)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	await frames(5)
	_show("stops")
	await frames(86)
	await _press(JOY_BUTTON_DPAD_LEFT)
	await _press(JOY_BUTTON_DPAD_LEFT)
	for i in room.atlas.titles.find("Cairnwatch"):
		await _press(JOY_BUTTON_DPAD_DOWN)
		await frames(7)
	await _press(JOY_BUTTON_A)
	await frames(6)
	verify(room.atlas.routes.label=="Cairnwatch" and room.atlas.visible,"choose a town after visiting the trails and rest stops")
	_show("mid-atlas")
	await frames(119)
	_show("out-atlas")
	await _press(JOY_BUTTON_B)
	await _path("quay",Vector2(83.8,136),Vector2(84,161))
	await _path("bridge",Vector2(36,-92),Vector2(36,-116))
	await _path("cart",Vector2(45,-257),Vector2(51.5,-276))
	await _path("danger",Vector2(54,-270.9),Vector2(72,-266),MORNING,15.)
	await _path("guard",Vector2(108,-262),Vector2(108,-281),10.6,15.,8.8)
	await _path("hollow",Vector2(78,-575),Vector2(82,-596))
	await _path("beacon",Vector2(14,-720),Vector2(36,-736),MORNING,9.)
	await _path("junction",Vector2(39,-849),Vector2(38,-871))
	await _path("mill",Vector2(40,-947),Vector2(42,-969),MORNING,9.)
	await _path("orchard",Vector2(-7,-985.2),Vector2(-29,-985.5),MORNING,18.)
	var woods := Stops.seat(0)
	await _path("grove",woods-Stops.away(0)*16.,woods-Stops.away(0)*2.2,MORNING,16.,9.5)
	await _path("mossbell",K.MOSS+Vector2(63,-11),K.MOSS+Vector2(42,0),MORNING,8.)
	await _path("herd",Vector2(-466,-47),Vector2(-486,-48),10.1,14.,9.)
	await _path("cinder",K.CINDER+Vector2(0,63),K.CINDER+Vector2(0,39),MORNING,9.)
	await _path("snow",K.CAIRN+Vector2(-66,0),K.CAIRN+Vector2(-41,0),MORNING,10.)
	await _path("camp",Vector2(568,-1448),Vector2(568,-1467),GOLDEN,16.,9.)
	await _path("crown",K.CROWN+Vector2(-32,0),K.CROWN+Vector2(-6,0),GOLDEN,17.)
	await _path("beaconport",K.TIDE+Vector2(0,67),K.TIDE+Vector2(0,41),GOLDEN,9.)
	await _path("causeway",Vector2(197,336),Vector2(224,336),GLOAM,10.)
	await _path("isle",K.DRIFT+Vector2(-40,0),K.DRIFT+Vector2(-13,0),GLOAM,10.)
