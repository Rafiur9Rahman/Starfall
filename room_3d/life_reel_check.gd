extends "res://room_3d/road_book_check.gd"
## Actual room, HUD, third-person lens and conversations. This camera test
## cuts to a time and a viewpoint, then lets the game run at 60 Hz.
## For the renderer use --disable-render-loop --fixed-fps 60 -- --capture.
## --film writes a PNG sequence at 30 fps from the same simulation.
const Diary := Talk.Diary
const FPS := 30
const EVERY := 60/FPS
const WARM := 360
const DT := 1./60.
const NORTH := Plan.POST
const ACT := JOY_BUTTON_A
const SHIFT := JOY_BUTTON_DPAD_DOWN
const SHOTS := [
	["north",NORTH,10.75,1.95,7.,1.7],
	["mill",NORTH,15.92,1.95,8.,1.7],
	["coach",Plan.DRIVER,18.28,3.82,11.,1.78],
	["iron",Plan.SMITH,12.93,2.,7.,1.7],
	["high",Plan.WEAVER,13.46,2.,7.,1.7],
	["night",Plan.WEAVER,24.06,2.,7.,1.7],
	["steps",Plan.STAGEHAND,13.,1.9,7.,1.7],
	["charts",Plan.NAVIGATOR,14.13,2.,7.,1.7],
	["harbour",Plan.NAVIGATOR,14.36,2.,7.4,1.9],
	["coast",Plan.NAVIGATOR,LAMP_MORNING+16.,2.,7.,2.2]
]
var film := false
var frame := 0
var sky:Plan.Day
var life
var draws := []
var use := []

func _ready() -> void:
	var flags := OS.get_cmdline_user_args()
	capture = "--capture" in flags
	film = "--film" in flags
	if not "StarfallChecks-" in OS.get_user_data_dir() or ((capture or film) and DisplayServer.get_name()=="headless"):
		push_error("Use a StarfallChecks- profile and a renderer for captures")
		get_tree().quit(1)
		return
	for f in flags:
		if f.begins_with("--only="):
			use = Array(f.trim_prefix("--only=").split(","))
	room.save_path = temp_path
	add_child(room)
	await frames(WAIT)
	room.setup_menu(false)
	room.party._resume()
	room.begin_solo()
	sky = room.world_time
	life = room.living
	menu = room.party.menu
	room._travel(true,false)
	room.set_camera_assist(false,false)
	await frames(WAIT)
	_start()
	if _using("letter"):
		await _letter()
	for s in SHOTS:
		if s[0]=="coach" and _using("letter"):
			await _oven()
		if s[0]=="night" and _using("court"):
			await _court()
		if _using(s[0]):
			await _passing(s[0],s[1],s[2],s[3],s[4],s[5])
	if _using("pier"):
		await _pier()
	if _using("works"):
		await _works()
	if _using("counter"):
		await _sale()
	if _using("bell"):
		await _bell()
	if capture and "layby" in use:
		await _layby()
	if capture and "edge" in use:
		await _edge()
	if draws:
		draws.sort()
		print("Readbacks ",draws.size()," draw and copy p50/p95 ms ",draws[draws.size()/2]," ",draws[floori(.95*draws.size())])
	print("REEL failures: ",errors)
	get_tree().quit(int(errors>0))

func _using(label:String) -> bool:
	return not use or label in use

func _start() -> void:
	sky.day = 1
	sky.seconds = 7.*Plan.H
	sky.weather_seed = TEST_SEED
	life.start({})

func _at(hour:float) -> void:
	if hour*Plan.H<life.table.now:
		_start()
	sky.day = floori(hour/24.)+1
	sky.seconds = fposmod(hour,24.)*Plan.H
	room.refresh_weather()
	# Let notices expire at the cut instead of carrying a market receipt
	# to a different day at the bell.
	room.hud.toast_time = 0.
	life.tick(DT)

func _settle(point:Vector2,yaw:float,zoom:float,tilt:=14.) -> void:
	room.actor.position = Town.Layout.base(point)
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = yaw+PI
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = yaw
	room.orbit.pitch = deg_to_rad(tilt)
	room.orbit.pan_time = room.orbit.PAN_TIME
	room.orbit.desired_distance = zoom
	room.orbit._frame(1.)
	for i in WARM:
		await frames(1)
		if i>WAIT and room.town.stream.settled():
			break

func _save_frame(label:String) -> void:
	var time := Time.get_ticks_usec()
	RenderingServer.force_draw(false)
	var picture := get_viewport().get_texture().get_image()
	draws.append((Time.get_ticks_usec()-time)/1000.)
	if picture.save_png("user://"+label+".png")!=OK:
		verify(false,"save "+label)

func _take(label:String,seconds:float,pan:=0.) -> void:
	print("Scene ",label," at ",Plan.stamp(life.table.now)," ",room.actor.position," shots ",frame," ",life.actors.keys())
	var count := roundi(seconds*FPS)
	for i in count:
		if film:
			_save_frame("life_%04d"%frame)
		if capture and (i==count/2 or (pan!=0. and (i==0 or i==count-1))):
			_save_frame(label+("_open" if i==0 else "_end" if i==count-1 else ""))
		frame += 1
		for j in EVERY:
			room.orbit.yaw += pan/(EVERY*count)
			await frames(1)

func _letter() -> void:
	await _open()
	await _take("book",2.)
	await _pad(ACT)
	await frames(WAIT)
	_at(7.82)
	await _settle(Paths.INK+Vector2.DOWN*1.32,0.,5.)
	await _pad(ACT)
	await _pad(SHIFT)
	verify(room.town.chatting==NORTH and "meet you" in _focus(),"Rue can make a promise at the bookshop")
	await _take("letter",2.6)
	await _pad(ACT)
	await frames(WAIT)
	await _open()
	await _pad(SHIFT)
	verify("Suncrest oven" in _focus() and "promised" in Book.margin(0,room.story.memories),
			"the reader can mark the promised meeting")
	await _take("note",1.64)
	await _pad(ACT)

func _oven() -> void:
	_at(16.77)
	await _settle(Paths.LETTERS+Vector2.LEFT*1.28,-PI*.5,5.)
	await _pad(ACT)
	await _pad(SHIFT)
	verify(room.town.chatting==NORTH and "You came" in room.hud.speech.text,"same person at the oven")
	await _take("oven",2.6)
	await _pad(ACT)
	await _settle(Public.Bakehouse.BOARD+Vector2(-3.42,-.35),-1.,4.95,22.)
	verify(life.public_life._envelope.is_visible_in_tree(),"Edie’s card on the bread table")
	await _take("recipe",1.6,-.21)

func _passing(label:String,id:String,hour:float,offset:float,zoom:float,seconds:float) -> void:
	_at(hour)
	var d:Diary = life.table.people[id]
	var here := d.at(life.table.now)
	var base := d.at(life.table.now+(seconds*.5+.42)*Plan.Day.SPEED)
	var forward := Vector2(base.x-here.x,base.z-here.z).normalized()
	verify(d.clock!=null and not forward.is_zero_approx(),label+" on "+d.route)
	if label=="harbour":
		verify(here.z<Book.K.PORT.y and d.route==Paths.link(8,true),"walk through South Quay on the gate connector")
	if label=="coast":
		verify(d.route==Paths.link(Plan.PIER_WALK) and d.city=="Tideglass","Nima walks Pier Walk on lamp day")
	var aside := forward.orthogonal()
	var observer := Vector2(base.x,base.z)+aside*offset
	var lens := (aside+forward*.6).normalized()
	await _settle(observer,atan2(lens.x,lens.y),zoom)
	verify(life.actors.has(id) and life.actors[id].npc.is_visible_in_tree(),label+" visible")
	await _take(label,seconds,.25)

func _court() -> void:
	_at(18.36)
	var d:Diary = life.table.people[Plan.WEAVER]
	verify(d.stage==Diary.BREAK and d.city=="Crownmere" and d.fed,"meal between the two legs")
	await _settle(Book.K.CROWN+Vector2(-.94,1.),-.74,5.)
	await _pad(ACT)
	verify(room.town.chatting==Plan.WEAVER and "loaf" in room.hud.speech.text,"Tess stops at Arch Court")
	await _take("court",2.35)
	await _pad(JOY_BUTTON_B)

func _pier() -> void:
	_at(16.)
	await _settle(Book.K.DRIFT+Vector2(-5.4,4.65),PI-.38,8.6,10.)
	verify(life.public_life.celebration() and life.actors.has("elsie") and life.actors.has("lark"),"both friends")
	await _take("pier",2.6,.28)

func _works() -> void:
	_at(9.5)
	await _settle(NORTH_GATE,.33,7.,12.)
	await _take("works",2.,.12)

func _sale() -> void:
	var spot:Vector2 = Book.K.MOSS+Plan.JOBS.fenn.work+Vector2.DOWN*1.32
	_at(7.7)
	await _settle(spot,-.57,6.,16.)
	await _take("bare",1.5)
	await _pad(ACT)
	verify(room.town.chatting==Plan.BELL and "Bryn" in room.hud.speech.text,"late tools")
	await _take("empty",2.6)
	await _pad(JOY_BUTTON_B)
	_at(31.8)
	await _settle(spot,-.57,6.,16.)
	await _take("shelf",1.5)
	await _pad(ACT)
	verify(room.town.chatting==Plan.BELL and "3 left" in room.hud.choices[0].text,"counter stocked")
	await _take("pans",2.)
	await _pad(ACT)
	await frames(WAIT)
	await _take("bought",1.8)

func _bell() -> void:
	_at(12.4)
	await _settle(Paths.CHIME+Vector2(3.,-1.3),1.48,8.,17.)
	verify(life.table.people.fenn.stage==Diary.RING and life.actors.has("fenn"),"bell check")
	await _take("bell",1.8,.24)

# Recreate a low side view on the morning walk. Check the view through
# the busier lay-by and the reverse angle without moving the cart.
func _layby() -> void:
	const MORNING := 9.02
	const SIDE_VIEW := 5.35
	const LOW := 12.
	_at(MORNING)
	var place := Paths.BRIDGE+Vector2.RIGHT*.45
	for side:float in [-1.,1.]:
		await _settle(place,side*PI*.5,SIDE_VIEW,LOW)
		var fade:float = life.stand._fade._fraction
		var cover:float = life.actors.paz.fade._fraction
		verify(life.actors.rue.fade._fraction==0. and (cover>.5 if side<0. else cover==0.),
				"clear the lens and keep Rue in sight "+str(cover))
		verify(life.stand.cart.visible and (fade>.65 if side<0. else fade==0.),"local coach cover "+str(fade))
		_save_frame("through" if side<0. else "reverse")

# Compare against the same frozen frame with the courier hidden. Some
# Godot renderers accept a transparency property without drawing a fade.
func _read_frame() -> Image:
	RenderingServer.force_draw(false)
	return get_viewport().get_texture().get_image()

func _edge() -> void:
	_start()
	_at(7.6)
	await _settle(Paths.INK+Vector2(-1.45,2.),-.18,4.1,12.)
	var a = life.actors.rue
	# Isolate this same in-game body. Sky, wind, fog and fountain shaders
	# continue to change in real time even with simulation paused.
	const LAYER := 1<<19
	var camera := get_viewport().get_camera_3d()
	camera.cull_mask = LAYER
	for mesh in a.npc.find_children("*","MeshInstance3D",true,false):
		mesh.layers = LAYER
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color.BLACK
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color.WHITE
	camera.environment.ambient_light_energy = 1.5
	get_viewport().canvas_cull_mask = 0
	a.npc.hide()
	var empty := _read_frame()
	a.npc.show()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	var changes := []
	for value:float in [0.,.5,.997]:
		a.fade.apply(a.npc,value)
		await frames(3)
		var shot := _read_frame()
		verify(shot.save_png("user://edge_%d.png"%changes.size())==OK,"write fading sample")
		var total := 0.
		for y in range(0,empty.get_height(),2):
			for x in range(0,empty.get_width(),2):
				var c := empty.get_pixel(x,y)-shot.get_pixel(x,y)
				total += absf(c.r)+absf(c.g)+absf(c.b)
		changes.append(total)
	print("Opacity 100 / 50 / 0.3 percent: ",changes)
	verify(changes[0]>100. and changes[2]<changes[0]*.22 and changes[1]<changes[0]*.85 and changes[1]>changes[2],
			"visible, fading and nearly invisible are three different pictures")
