extends SceneTree
## Negative and positive handles around each cut are for the edit. "Sky"
## is a single take, split three seconds in, to put the seam inside a shot.
## See build_title.py. Never run the camera in a player's profile.
const RATE := 30
const STEP := 1. / RATE
const HANDLE := 10
const SKY := 9 * RATE
const STREET := 6 * RATE
const ARCH := 75
const CAST := STREET - ARCH
const SEED := 52483
const WEATHER := 713
const MAX_WARM := 1200
const STEMS := ["music/harvest","leaves","market","river","wind","tavern",
	"hearth","rain","blackbird_1","robin_2"]
const PLATES := ["barley","pie","pie","barley"]
const DINERS := [2,1,3,5]
const SITE := 0
const HEARTH := 19.
const FERRY := 14.675
const RAIN := 21.
const WALK := &"move_down"
const EAST := &"move_right"
const TRAIL := &"move_up"
const APPROACH := &"yard_up"
const STILE := Vector2(40,-947)

var room
var camera:Camera3D
var party:Array = []
var layout
var survey
var looks
var only := PackedStringArray()
var full := false
var failed := false
var written := 0

func _initialize() -> void:
	call_deferred("_capture")

func _check(ok:bool,what:String) -> void:
	if not ok:
		failed = true
		push_error("Title camera: "+what)

func _frames(n:int) -> void:
	for i in n:
		await process_frame

func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	if not OS.get_user_data_dir().contains("StarfallChecks-") or DisplayServer.get_name()=="headless":
		push_error("Requires a disposable StarfallChecks- folder and a real renderer")
		quit(2)
		return
	full = "--record" in args
	if not full and not "--proof" in args:
		push_error("Choose --record or --proof")
		quit(2)
		return
	for a in args:
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",",false)
	seed(SEED)
	layout = load("res://room_3d/town_layout.gd")
	survey = load("res://room_3d/deep_survey.gd")
	looks = load("res://room_3d/character_look.gd")
	room = load("res://room_3d/room.tscn").instantiate()
	room.save_path = ""
	room.world_time.weather_seed = WEATHER
	root.canvas_cull_mask = 0
	root.add_child(room)
	await _frames(4)
	room.set_view_distance(2,false)
	room.set_camera_assist(false,false)
	room.lodge.use(room,room.story,"key")
	room.lodge.answer(room.story,"desk","return")
	room.lodge.place(room,room.story,Vector3(-4.26,0,2.5))
	camera = room.orbit.lens
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	room.orbit.set_process(false)
	room.actor.hide()
	# The inn is the starting scene. Shoot it first to avoid a second load.
	await _supper()
	room._travel(true,false)
	await _sky()
	await _market()
	await _bridge()
	await _ride()
	await _mine()
	await _rain()
	if not only:
		_stems()
	_check(written>0,"no frames selected")
	print("TITLE frames ",written," failed ",failed)
	room.queue_free()
	await _frames(2)
	quit(int(failed))

func _stems() -> void:
	for cue in STEMS:
		var sound = load("res://room_3d/audio/"+cue+".res")
		var path:String = "user://"+cue.get_file()
		if sound is AudioStreamMP3:
			var file := FileAccess.open(path+".mp3",FileAccess.WRITE)
			_check(file!=null and file.store_buffer(sound.data),cue)
		else:
			_check(sound is AudioStreamWAV and sound.save_to_wav(path+".wav")==OK,cue)

func _stand(here:Vector3,yaw:float) -> void:
	room.actor.position = here
	room.actor.rotation.y = yaw
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = yaw-PI
	room.orbit.pan_time = room.orbit.PAN_TIME

func _street(mark:Vector2,hour:float,yaw:=PI) -> void:
	_stand(layout.base(mark),yaw)
	room.world_time.seconds = hour*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	for i in MAX_WARM:
		room.town.stream.tick(room.town,room.actor.position,STEP*.5)
		if room.town.stream.settled():
			break
	await _frames(16)
	_check(room.town.stream.settled(),"streaming at "+str(mark))

func _start(label:String) -> void:
	camera.fov = 49.
	# Keep diegetic shop signs. Remove floating nameplates, buttons and HP.
	for node in room.find_children("*","Label3D",true,false):
		if node.billboard:
			node.layers = 0
	for layer in room.find_children("*","CanvasLayer",true,false):
		layer.hide()
	print("Take ",label," ",room.actor.position," ",Time.get_ticks_msec())

func _roll(shot:String,index:int,length:int,eye:Vector3,aim:Vector3) -> void:
	camera.position = eye
	camera.look_at(aim)
	camera.force_update_transform()
	camera.reset_physics_interpolation()
	for guest in party:
		guest.model.pose(STEP,0.,1.)
	await _frames(2)
	if only and shot not in only:
		return
	if index%RATE==0 or index==length+HANDLE-1:
		print("Tracking ",shot," ",index," ",room.actor.position," ",Time.get_ticks_msec())
	if not full and index%(RATE/2)!=0 and index!=-HANDLE and index!=length+HANDLE-1:
		return
	RenderingServer.force_draw(false,STEP)
	var frame := root.get_texture().get_image()
	var name := "user://%s_%04d.png"%[shot,index+HANDLE]
	_check(frame.save_png(name)==OK,name)
	written += 1

func _supper() -> void:
	room.world_time.seconds = HEARTH*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	var server = room.dining.staff.inn
	for seat in server.chairs:
		var index := party.size()
		var guest = load("res://room_3d/traveller.gd").new()
		room.add_child(guest)
		guest.kit = room.kit
		guest.town = room.town
		guest._player(index,looks.preset(DINERS[index]))
		guest.actor.transform = seat.global_transform
		guest.model.dining = true
		guest.model.pose(.4*index,0.,1.)
		server.set_piece.show_plate(seat,PLATES[index])
		party.append(guest)
	room.lodge.house.supper_tray.show()
	await _frames(18)
	_check(room.lodge.house.downstairs.is_visible_in_tree() and party.size()==4,"supper")
	_start("supper")
	for i in range(-HANDLE,STREET+HANDLE):
		var t := float(i)/STREET
		var eye := Vector3(-.29,3.94,3.13).lerp(Vector3(1.46,2.18,1.6),t)
		var aim := Vector3(.12,1.14,-1.24).lerp(Vector3(-.62,1.26,-1.13),t)
		await _roll("supper",i,STREET,eye,aim)
	for guest in party:
		guest.queue_free()
	party.clear()
	await _frames(2)

func _sky() -> void:
	await _street(Vector2(7,-1),6.)
	_start("sky")
	room._next_sky = INF
	for i in range(-HANDLE,SKY+HANDLE):
		var t := float(i)/SKY
		# Accelerate the sky only. At +3 s the first light reaches the square.
		var hour := 3.68+3.1*(1.-pow(1.-t,2.5)) if t<1. else 6.78
		room.town.weather.apply(hour,.15,0.)
		var eye := Vector3(-14.,10.85,-.8).lerp(Vector3(3.,8.8,-3.15),t)
		var tilt := lerpf(.53,-.146,smoothstep(-.16,.77,t))
		await _roll("sky",i,SKY,eye,eye+Vector3(1.,tilt,.024+.124*t))
	room.refresh_weather()

func _market() -> void:
	room.apply_look(looks.preset(0))
	room.actor.show()
	await _street(Vector2(-.55,-1.45),9.64,PI*.5)
	await _frames(69)
	_start("market")
	room.orbit.yaw = 0.
	Input.action_press(EAST)
	for i in range(-HANDLE,STREET+HANDLE):
		var t := float(i)/STREET
		if i==104:
			Input.action_release(EAST)
			Input.action_press(TRAIL)
		if i==118:
			Input.action_release(TRAIL)
		var eye := Vector3(19.4,2.85,1.94).lerp(Vector3(12.75,1.64,-.08),t)
		var aim := Vector3(8.,1.,-1.5).lerp(Vector3(8.,1.,-2.47),t)
		await _roll("market",i,STREET,eye,aim)
	_check(room.actor.position.distance_to(room.town.MARA)<2.3,"market walk")

func _bridge() -> void:
	await _street(Vector2(22.5,23.),FERRY,0.)
	_start("bridge")
	var boat = room.town.ferry.node
	_check(is_instance_valid(boat),"ferry streamed")
	room.orbit.yaw = 0.
	Input.action_press(WALK)
	for i in range(-HANDLE,STREET+HANDLE):
		var t := float(i)/STREET
		var eye := Vector3(15.3,6.98,37.8).lerp(Vector3(3.1,3.65,38.76),t)
		var aim := Vector3(22.5,2.,28.55).lerp(Vector3(14.,1.52,33.62),t)
		await _roll("bridge",i,STREET,eye,aim)
		if i%RATE==0 and is_instance_valid(boat):
			print("Ferry ",boat.position)
	Input.action_release(WALK)
	_check(room.actor.position.z>39. and is_instance_valid(boat) and boat.position.x<12.,"bridge and boat")

func _ride() -> void:
	room.apply_look(looks.preset(5))
	var heading := Vector2(8,-17)
	var yaw := atan2(heading.x,heading.y)
	await _street(Vector2(31,-927.),16.9,yaw)
	var p:Vector3 = room.actor.position
	room.story.horse = room.ride.horse_at(1)
	room.ride.sync(room,1,true,p,yaw,p,yaw,true)
	_start("road")
	Input.action_press(TRAIL)
	for i in range(-HANDLE,STREET+HANDLE):
		var t := float(i)/STREET
		var foot:Vector3 = room.actor.position
		var bend := smoothstep(-948.,-941.,foot.z)
		room.orbit.yaw = lerp(-.17,yaw-PI,bend)
		var eye := Vector3(-5.9,2.57,2.68).lerp(Vector3(1.,3.19,7.5),t)
		var aim := Vector3(-.15,1.5,-.9).lerp(Vector3(-1.23,1.52,-1.45),t)
		await _roll("road",i,STREET,foot+eye,foot+aim)
	Input.action_release(TRAIL)
	_check(room.ride.mounted and room.actor.position.z<STILE.y,"Suncrest trot")
	room.ride.release(room)

func _trigger(pressed:bool) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_TRIGGER_RIGHT
	event.axis_value = 1. if pressed else 0.
	Input.parse_input_event(event)

func _mine() -> void:
	var depths = room.depths
	var mouth:Vector2 = survey.mouth(SITE)
	await _street(mouth+Vector2.DOWN*7.25,17.)
	depths.fall(SITE,survey.TOLL,depths.clock())
	await _frames(22)
	_start("arch")
	_check(depths.book.at_front(SITE),"Orchard Mine")
	Input.action_press(APPROACH)
	var mark:Vector3 = layout.base(mouth)
	for i in range(-HANDLE,ARCH+HANDLE):
		var t := float(i)/ARCH
		var eye := Vector3(2.56,1.4,10.2).lerp(Vector3(.95,1.93,4.76),t)
		if i==61:
			Input.action_release(APPROACH)
		await _roll("arch",i,ARCH,mark+eye,mark+Vector3(-.9,1.32,.5))
	_check(depths.prompt(room,room.story).begins_with("Enter"),"approach the lift")
	depths._move(0,room,SITE)
	var floor_set = depths.active[SITE]
	var target:Vector2 = floor_set.map.nests[0]
	var anchor:Vector3 = survey.world(SITE,target)
	await _frames(33)
	_check(room.deep_view.ready(),"gallery set")
	_stand(anchor+Vector3.RIGHT*6.2,-PI*.5)
	var equip := InputEventJoypadButton.new()
	equip.button_index = JOY_BUTTON_DPAD_DOWN
	equip.pressed = true
	room.training.handle(equip)
	await _frames(30)
	var foe = floor_set.enemies[0]
	var before:int = foe.hp
	_start("cast")
	for i in range(-HANDLE,CAST+HANDLE):
		var t := float(i)/CAST
		if i==-5 or i==67:
			_trigger(true)
		if i==21 or i==98:
			_trigger(false)
		var eye := Vector3(8.,1.95,2.83).lerp(Vector3(4.55,1.72,4.5),t)
		var aim := Vector3(3.6+1.12*smoothstep(.24,.73,t),.94,0.)
		await _roll("cast",i,CAST,anchor+eye,anchor+aim)
		if i%15==0:
			print("Duel ",foe.point," hp ",foe.hp," staff ",room.training.mine().state)
	_check(foe.hp<before,"staff hit")
	depths._place(room,0,layout.base(mouth))
	await _frames(18)

func _rain() -> void:
	room.actor.hide()
	await _street(Vector2(11,0),RAIN)
	_start("rain")
	_check(room.town.raining,"evening shower")
	for i in range(-HANDLE,STREET+HANDLE):
		var t := float(i)/STREET
		var eye := Vector3(12.,1.75,-.8).lerp(Vector3(19.22,4.99,-1.65),t)
		var aim := Vector3(3.,1.1,-2.).lerp(Vector3(6.,4.25,.4),t)
		aim.y += smoothstep(.49,1.18,t)*6.5
		await _roll("rain",i,STREET,eye,aim)
