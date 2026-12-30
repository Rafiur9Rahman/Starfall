extends Control
## No world, traveller, network session or clock lives in this scene.
## The native front end sends exactly one decision to the regular room.
const Menu := preload("res://room_3d/party_menu.gd")
const Looks := preload("res://room_3d/character_look.gd")
const Visitor := preload("res://room_3d/visitor_key.gd")
const Entry := preload("res://room_3d/game_entry.gd")
const Preferences := preload("res://room_3d/local_view.gd")
const Card := preload("res://room_3d/title_card.gd")
const Gate := preload("res://room_3d/title_input.gd")
const MOVIE := "res://room_3d/opening/morning.ogv"
const FIRST_FRAME := preload("res://room_3d/opening/first.jpg")
const POSTER := preload("res://room_3d/opening/dawn.jpg")
const FILM_SIZE := Vector2(1280,720)
const SOUND_FADE := .32
const FRAME_TIMEOUT := 2.
const MOUSE_DELTA := 3.
enum State { FILM, MENU, LOADING }
var state := State.FILM
var gate := Gate.new()
var view := Preferences.new()
var card := Card.new()
var video:VideoStreamPlayer
var music:AudioStreamPlayer
var ambience:AudioStreamPlayer
var menu:Menu
var _preview
var _preview_page:Control
var _poster := TextureRect.new()
var _pad_input := false
var _last_position := 0.
var _await_frame := 0.
var _fade:Tween

func _ready() -> void:
	get_window().title = "Starfall"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	view.read()
	view.apply_audio()
	gate.sample()
	get_window().focus_exited.connect(_focus.bind(false))
	get_window().focus_entered.connect(_focus.bind(true))
	Input.joy_connection_changed.connect(_pad)
	_poster.texture = FIRST_FRAME if _wants_movie() else POSTER
	_poster.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_poster)
	_poster.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(card)
	resized.connect(_layout)
	_pad_hint()
	set_process(false)
	if get_tree().has_meta(Entry.RETURN_MESSAGE):
		var message:String = get_tree().get_meta(Entry.RETURN_MESSAGE)
		get_tree().remove_meta(Entry.RETURN_MESSAGE)
		_menu(message)
		return
	var args := OS.get_cmdline_user_args()
	if Menu.Tour.FLAG in args and Menu.Tour.available():
		_menu()
		menu.open_tour()
		return
	if has_node("/root/OracleProbe") or "--host" in args or "--join" in args or "--solo" in args:
		# Existing developer and network shortcuts are interpreted by Party.
		_play({})
		return
	# The prompt and the input gate are live before any media is loaded.
	_media()

func _wants_movie() -> bool:
	return view.distance!=0 and not Settings.reduced_motion and DisplayServer.get_name()!="headless" and ResourceLoader.exists(MOVIE)

func _media() -> void:
	await get_tree().process_frame
	if state!=State.FILM or DisplayServer.get_name()=="headless":
		return
	if _wants_movie():
		_start_video(MOVIE)
	_music()

func _music() -> void:
	if DisplayServer.get_name()=="headless" or state==State.LOADING or music:
		return
	music = _stem("music",&"Music")
	ambience = _stem("ambience",&"Ambience")

func _stem(cue:String,bus:StringName) -> AudioStreamPlayer:
	var stream := load("res://room_3d/opening/"+cue+".ogg") as AudioStreamOggVorbis
	if not stream:
		return null
	var player := AudioStreamPlayer.new()
	stream.loop = true
	player.stream = stream
	player.bus = bus
	player.volume_linear = 0.
	add_child(player)
	player.play()
	player.stream_paused = not gate.focused
	create_tween().tween_property(player,"volume_linear",1.,SOUND_FADE)
	return player

func _start_video(path:String) -> void:
	if not ResourceLoader.exists(path):
		_poster.texture = POSTER
		return
	var clip := load(path) as VideoStream
	if not clip:
		_poster.texture = POSTER
		return
	video = VideoStreamPlayer.new()
	video.expand = true
	video.loop = true
	video.mouse_filter = MOUSE_FILTER_IGNORE
	video.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	video.stream = clip
	video.volume = 0.
	video.modulate.a = 0.
	add_child(video)
	move_child(video,1)
	_layout()
	video.play()
	video.paused = not gate.focused
	_last_position = 0.
	_await_frame = 0.
	set_process(true)

func _process(delta:float) -> void:
	if not video or not gate.focused:
		return
	var at := video.stream_position
	var texture := video.get_video_texture()
	if texture and texture.get_width()>0 and at!=_last_position:
		_last_position = at
		_await_frame = 0.
		if video.modulate.a==0. and not _fade:
			_fade = create_tween()
			_fade.tween_property(video,"modulate:a",1.,SOUND_FADE)
	else:
		_await_frame += delta
	if _await_frame>FRAME_TIMEOUT or not video.is_playing():
		_stop_video()

func _stop_video() -> void:
	_poster.texture = POSTER
	set_process(false)
	if _fade:
		_fade.kill()
		_fade = null
	if video:
		video.stop()
		video.hide()
		video.queue_free()
		video = null

func _layout() -> void:
	if video:
		var cover := maxf(size.x/FILM_SIZE.x,size.y/FILM_SIZE.y)
		video.size = (FILM_SIZE*cover).ceil()
		video.position = ((size-video.size)*.5).floor()
	if is_instance_valid(_preview):
		var stage_size := minf(size.y/_preview.CANVAS.y,size.x/_preview.CANVAS.x)
		_preview.scale = Vector2.ONE*stage_size
		_preview.position = Vector2(size.x*.75,size.y*.5)-_preview.CENTRE*stage_size

func _focus(active:bool) -> void:
	gate.focused = active
	if active:
		gate.sample()
		_reconcile()
	if video:
		video.paused = not active
	for player in [music,ambience]:
		if player:
			player.stream_paused = not active

func _pad(device:int,connected:bool) -> void:
	gate.changed(device,connected)
	if connected:
		_reconcile()
	_pad_hint()

func _reconcile() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	gate.reconcile()

func _pad_hint() -> void:
	var pads := Input.get_connected_joypads()
	card.device(Gate.hint(pads[0]) if pads else "Enter")

func _input(event:InputEvent) -> void:
	var token := Gate.token(event)
	var title := state==State.FILM
	if state==State.LOADING or gate.blocked(event,token,title):
		get_viewport().set_input_as_handled()
		return
	if not title:
		if event.is_pressed() and (event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventKey):
			_pad_input = event is InputEventJoypadButton
		return
	get_viewport().set_input_as_handled()
	if token!=Gate.NONE:
		_menu()
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value)>.45:
		card.device(Gate.hint(event.device))
	elif event is InputEventMouseMotion and event.relative.length()>MOUSE_DELTA:
		card.device("Click")
	elif event is InputEventKey:
		if event.pressed and event.keycode==KEY_F11:
			Settings.toggle_fullscreen()
		card.device("Enter")

func _unhandled_input(event:InputEvent) -> void:
	if not menu or state!=State.MENU:
		return
	var back := event.is_action_pressed("ui_cancel")
	if event is InputEventJoypadButton and event.pressed:
		back = event.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]
	if back:
		menu.back()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
		Settings.toggle_fullscreen()
	else:
		menu.turn_page(event)
	get_viewport().set_input_as_handled()

func _menu(message:="") -> void:
	state = State.MENU
	_stop_video()
	card.hide()
	if not menu:
		menu = Menu.new()
		add_child(menu)
		menu.character = Looks.load_player()
		menu.build(menu.Kit.new())
		menu.trial_host = self
		menu.set_saved_world(Menu.Slots.has_host(),Visitor.last_host(),not Menu.Slots.numbers().is_empty())
		menu.assist_outdoors = view.assist
		menu.guide_entries = view.guide
		menu.set_distance(view.distance)
		menu.effects = view.effects
		menu.music_level = view.music
		menu.ambience = view.ambience
		menu.camera_selected.connect(_preference.bind("assist"))
		menu.guidance_selected.connect(_preference.bind("guide"))
		menu.distance_selected.connect(_preference.bind("distance"))
		menu.ambience_selected.connect(_preference.bind("ambience"))
		menu.music_selected.connect(_preference.bind("music"))
		menu.effects_selected.connect(_preference.bind("effects"))
		menu.display_requested.connect(Settings.toggle_fullscreen)
		menu.preview_requested.connect(_preview_slot)
		menu.tour_requested.connect(func(plan,_reset): _play({kind=Entry.TOUR,plan=plan,look=menu.character.duplicate()}))
		menu.start_requested.connect(func(look): _play({kind=Entry.NEW,look=look}))
		menu.solo_requested.connect(func(number): _play({kind=Entry.SAVED,number=number}))
		menu.host_requested.connect(func(): _play({kind=Entry.HOST}))
		menu.join_requested.connect(func(address): _play({kind=Entry.JOIN,address=address}))
	menu.show_home(message)
	_music.call_deferred()

func _preference(value,key:String) -> void:
	view.set(key,value)
	view.apply_audio()
	if view.write()!=OK:
		menu.show_home("Could not save settings. Applied for this visit.")

func _preview_slot(look:Dictionary) -> void:
	if not is_instance_valid(_preview) or _preview_page!=menu._column:
		_preview_page = menu._column
		_preview = load("res://room_3d/character_stage.gd").new()
		_preview.kit = menu._preview_kit
		add_child(_preview)
		_layout()
		# Lifetime belongs to this page, including pagination and Back.
		menu._column.tree_exiting.connect(_preview.queue_free,CONNECT_ONE_SHOT)
	_preview.dress(look)

func _play(request:Dictionary) -> void:
	if state==State.LOADING:
		return
	state = State.LOADING
	_stop_video()
	if menu:
		menu.hide()
	if is_instance_valid(_preview):
		_preview.hide()
	card.wait_for_room()
	if music or ambience:
		var fade := create_tween().set_parallel()
		for player in [music,ambience]:
			if player:
				fade.tween_property(player,"volume_linear",0.,SOUND_FADE)
		await fade.finished
		_silence()
	else:
		await get_tree().process_frame
	if request:
		request.using_pad = _pad_input
		get_tree().set_meta(Entry.CHOICE,request)
	if get_tree().change_scene_to_file(Entry.ROOM)!=OK:
		get_tree().remove_meta(Entry.CHOICE)
		_menu("Could not open the town. Check the game files.")

func _silence() -> void:
	for player in [music,ambience]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null

func _exit_tree() -> void:
	_silence()
