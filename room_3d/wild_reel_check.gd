extends "res://room_3d/wild_check.gd"
## Optional gameplay capture at 60 Hz. Cut between the map and trails.
## Only setup positions, weather and clock are staged. Movement, creature
## choices, controls, contact, pickups and audio come from the live scene.
const FILM_SEED := 5145
const GRAZING := 611.
const GUARD_CHANGE := 637.
const TRAIL_DISTANCE := 8.2
const WIDE := 9.2
const PAD_APPROACH := -.93

func _mark(label:String) -> void:
	print("REEL ",Engine.get_process_frames()," ",label," ",room.actor.position," ",wild.now)
	if "--proof" in OS.get_cmdline_user_args():
		RenderingServer.force_draw(false)
		var frame := get_viewport().get_texture().get_image()
		verify(frame.save_png("user://"+label+".png")==OK,"proof "+label)

func _station(point:Vector2,focus:Vector2,pitch:float,distance:float) -> void:
	room.actor.position = Road.ground(point)
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	_look(focus)
	room.orbit.pitch = deg_to_rad(pitch)
	room.orbit.desired_distance = distance
	room.orbit._frame(1.)

func _clock(minutes:float) -> void:
	room.world_time.seconds = minutes*room.world_time.SPEED
	room.refresh_weather()
	wild.restore([])

func _fresh() -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		verify(false,"use --capture in a disposable profile")
		return
	room.set_view_distance(2,false)
	room.set_camera_assist(false,false)
	room.party._start_journey(room.look.duplicate(),"citizen")
	await frames(28)
	room.lodge.use(room,room.story,"key")
	room.lodge.answer(room.story,"desk","return")
	room.world_time.weather_seed = FILM_SEED
	room._travel(true,false)
	room.town.sound.enabled = true
	room.hints.using_pad = true
	_clock(GRAZING-6.)
	_station(Vector2(29,-198),Vector2(22,-205),17.,TRAIL_DISTANCE)
	await frames(160)
	room.hud._process(room.hud.NOTICE_TIME)
	await _pad(JOY_BUTTON_BACK)
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await frames(12)
	_mark("atlas")
	await frames(148)
	await _pad(JOY_BUTTON_B)
	await frames(16)
	_mark("sign")
	await frames(142)
	_clock(GRAZING)
	_station(Vector2(-18.85,-204.48),Vector2(-26,-200),18.,TRAIL_DISTANCE)
	await frames(24)
	_mark("approach")
	await frames(60)
	await right_stick(JOY_AXIS_LEFT_Y,PAD_APPROACH)
	await frames(165)
	await right_stick(JOY_AXIS_LEFT_Y,0.)
	await frames(38)
	_mark("feed")
	await right_stick(JOY_AXIS_RIGHT_X,.68)
	await frames(40)
	await right_stick(JOY_AXIS_RIGHT_X,0.)
	await frames(86)
	_mark("flower")
	await frames(55)
	await _pad(JOY_BUTTON_X)
	await frames(35)
	_mark("picked")
	verify(room.story.bag.get("moonbell",0)==1,"approach grazing herd and collect without a fight")
	await frames(84)
	_mark("glade-end")
	_station(Vector2(50,-265),Vector2(58,-272),17.,TRAIL_DISTANCE)
	await frames(115)
	_mark("cart")
	await frames(117)
	_clock(GUARD_CHANGE)
	_station(Vector2(108,-267),Vector2(108,-283),19.,WIDE)
	await frames(22)
	_mark("safe")
	await frames(76)
	await _pad(DOWN)
	await frames(32)
	await right_stick(RT,TRIGGER)
	await frames(26)
	await right_stick(JOY_AXIS_LEFT_Y,-1.)
	await frames(98)
	await right_stick(JOY_AXIS_LEFT_Y,0.)
	await frames(22)
	_mark("aim")
	await frames(21)
	await right_stick(RT,0.)
	await frames(29)
	_mark("launch")
	await frames(47)
	_mark("hit")
	await _pad(UP)
	await frames(8)
	await right_stick(LT,TRIGGER)
	var start := Engine.get_process_frames()
	var seen := false
	while not contacts.any(func(e):return e.guard) and Engine.get_process_frames()-start<240:
		await frames(1)
		if not seen and wild.groups[C].members.any(func(m):return m.mode==Mode.WINDUP and m.clock>.25):
			_mark("windup")
			seen = true
	_mark("guard")
	await frames(13)
	await right_stick(LT,0.)
	await frames(16)
	for i in 3:
		await right_stick(RT,TRIGGER)
		await right_stick(RT,0.)
		await frames(14)
	_mark("combo")
	await frames(75)
	_mark("overhead")
	await frames(48)
	await _pad(JOY_BUTTON_X)
	await frames(34)
	_mark("return")
	await right_stick(JOY_AXIS_LEFT_Y,1.)
	await frames(113)
	await right_stick(JOY_AXIS_LEFT_Y,0.)
	await frames(46)
	_mark("end")
	verify(contacts.any(func(e):return e.kind==Fighter.STAFF),"staff hits a patrolling goblin")
	verify(contacts.any(func(e):return e.guard),"shield blocks during combat")
	verify(contacts.any(func(e):return e.source==0 and e.kind==Fighter.SWORD),"sword hits during combat")
	verify(room.story.bag.get("ember_badge",0)>=1,"collect after a live fight")
	verify(not Sites.within(C,room.actor.position),"back to safety")
