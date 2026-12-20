extends "res://room_3d/combat_check.gd"
## Optional 60 Hz capture route for Godot Movie Maker. Same controller
## events as the assertion suite. Stage the viewpoints and cut between
## stations, keeping motion, guards, trajectories, impacts and audio live.
const SPAR := 1.92
const GLANCE := Vector3(-4.12,1.46,-.96)
const SEAL := Vector3(3.55,1.72,-2.75)
const CENTRE := Vector3(0,1.16,-.96)
const WIDE := Vector3(7.59,1.6,-4.32)

func _photo(_label:String) -> void:
	# Hold the focused pause option long enough to read the shortcut.
	await frames(49)

func _mark(label:String) -> void:
	print("REEL ",Engine.get_process_frames()," ",label)
	if "--proof" in OS.get_cmdline_user_args():
		RenderingServer.force_draw(false)
		var img := get_viewport().get_texture().get_image()
		verify(img.save_png("user://"+label+".png")==OK,"proof "+label)

func _stage(point:Vector2) -> void:
	room.actor.position = Road.ground(point)
	room.actor.rotation.y = PI
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0.
	room.orbit.pitch = deg_to_rad(room.STREET_PITCH)
	room.orbit.stick_velocity = Vector2.ZERO
	room.orbit.pan_time = room.orbit.PAN_TIME
	room.hud._process(room.hud.NOTICE_TIME)

func _camera(offset:Vector3,focus:Vector3,show_partner:=false) -> void:
	room.hud.hide()
	room.hints.hide()
	room.orbit.set_process(false)
	var camera:Camera3D = room.orbit.lens
	camera.position = room.actor.position+offset
	camera.look_at(room.actor.position+focus)
	field.yard.nameplate.layers = 1 if show_partner else 0
	for tag:Label3D in field.yard.tags:
		if is_instance_valid(tag):tag.layers = 0

func _player_camera() -> void:
	room.orbit.set_process(true)
	room.orbit._frame(1.)
	room.hud._process(room.hud.NOTICE_TIME)
	room.hud.show()
	room.hints.show()
	field.yard.nameplate.layers = 1
	for tag:Label3D in field.yard.tags:
		if is_instance_valid(tag):tag.layers = 1

func _cuts() -> void:
	await tap()
	await _until(func():return f.frame>=41.)
	_mark("cut-%d"%history.size())
	await tap()
	await _until(func():return f.frame>=78.)
	await tap()
	await _until(func():return f.frame>=108.)
	_mark("windup-%d"%history.size())
	await _until(func():return f.frame>=120.)
	_mark("chop-%d"%history.size())

func _photos() -> void:
	room.town.sound.enabled = true
	room.hud._process(room.hud.NOTICE_TIME)
	await frames(12)
	_mark("yard")
	await frames(54)
	await pad(UP)
	await frames(16)
	await right_stick(JOY_AXIS_LEFT_Y,-1.)
	var mark:float = Yard.POSTS[0].y+Yard.LINE
	await _until(func():return room.actor.position.z<=mark+.1)
	await right_stick(JOY_AXIS_LEFT_Y,0.)
	await frames(9)
	verify(absf(room.actor.position.z-mark)<.1,"walked onto the sword mark")
	await right_stick(JOY_AXIS_RIGHT_X,-.79)
	await frames(36)
	await right_stick(JOY_AXIS_RIGHT_X,0.)
	await frames(8)
	await _cuts()
	await frames(65)
	verify(history.size()==3 and field.yard.hp[0]==26,"three cuts at the mark")

	_stage(Yard.RING+Vector2.DOWN*SPAR)
	_camera(GLANCE,CENTRE,true)
	await pad(RESET)
	await frames(21)
	_mark("guard")
	await _cuts()
	await _until(func():return field.mode==Field.Mode.WARN)
	await frames(9)
	_mark("warning")
	_camera(Vector3(3.91,1.64,-1.99),CENTRE,true)
	await trigger(LT,true)
	await _until(func():return field.rival.bounced==0)
	await frames(4)
	_mark("caught")
	await frames(37)
	await trigger(LT,false)
	await frames(33)
	verify(history.size()==7 and history.slice(3).all(func(e):return e.blocked),"three deflections and one player guard")

	_stage(Yard.ENTRY)
	_camera(Vector3(2.78,1.54,2.52),Vector3(0,1.,0))
	await pad(RIGHT)
	await frames(53)
	_mark("carry")
	await pad(STOW)
	await frames(51)
	_mark("back")
	await frames(16)
	_camera(Vector3(-3.29,1.42,-.85),Vector3(-.21,1.,0))
	await pad(RIGHT)
	await _until(func():return f.frame>=29.)
	_mark("formation")
	await frames(39)
	_camera(Vector3(3.39,1.41,-.97),Vector3(0,1.,-.25))
	await trigger(LT,true)
	await trigger(RT,true)
	await frames(107)
	_mark("draw")
	_player_camera()
	await frames(35)
	await trigger(RT,false)
	await frames(22)
	_mark("arrow")
	await frames(55)
	await trigger(LT,false)
	verify(history.size()==8 and history[-1].kind==Fighter.BOW,"one arrow in the straw")

	_camera(SEAL,Vector3(.12,1.18,-.63))
	await pad(DOWN)
	await frames(20)
	await trigger(RT,true)
	await frames(64)
	_mark("circle")
	await frames(35)
	await trigger(RT,false)
	await frames(20)
	_mark("launch")
	_camera(WIDE,Vector3(0,1.1,-4.))
	await frames(13)
	_mark("flight")
	await frames(20)
	_mark("impact")
	await frames(46)
	verify(history.size()==9 and history[-1].kind==Fighter.STAFF,"one bolt in the straw")
	_player_camera()
	await frames(36)
	_mark("end")
	await frames(19)
