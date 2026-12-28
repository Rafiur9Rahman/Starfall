extends "controller_start.gd"
## Source and external pack driver. The injected buttons, keys and mouse
## events all go through the actual viewport. No guest or OS identity needed.
const ACT := JOY_BUTTON_A
const DOWN := JOY_BUTTON_DPAD_DOWN
const BACK := JOY_BUTTON_B
const OTHER := 3
const VIDEO_SECONDS := 45.
const TEST_HZ := 60
const LOOP_LIMIT := 3 * TEST_HZ * 45
const VIDEO_MARKS := [3.,8.,15.,20.,25.,28.,33.,39.,43.]
const STABLE_TICKS := 4
const SAMPLE_PERIOD := 15
const EMPTY := "New Game"
var options:PackedStringArray
var settings

func _profile() -> String:
	return "/Oracle Inc"

func _play(resume:bool) -> void:
	options = OS.get_cmdline_user_args()
	settings = root.get_node("Settings")
	if not _test(scene.scene_file_path==OPENING and scene.menu==null,"real production opening"):
		return
	if resume:
		await _resume()
	elif "--film" in options:
		await _cinema()
	elif "--still" in options:
		await _fallback()
	else:
		await _gates()
		if failures==0:
			await _preferences()
		if failures==0:
			await _journey()
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	# The fixed-step test can run many ticks between two audio mixes.
	for i in 12:
		await process_frame
		if DisplayServer.get_name()!="headless":
			OS.delay_msec(16)
	print("OPENING failures: ",failures)

func _fresh(wait:=STABLE_TICKS) -> void:
	var start := Time.get_ticks_msec()
	if change_scene_to_file(OPENING)!=OK:
		_test(false,"reload title")
		return
	await scene_changed
	scene = current_scene
	await _tick(wait)
	print("Front end ms ",Time.get_ticks_msec()-start," nodes ",get_node_count())

func _at_home(first:=EMPTY) -> bool:
	var b := root.gui_get_focus_owner()
	return _returned() and not current_scene.menu.creator and not current_scene.menu.journal and (
			current_scene.menu._page==current_scene.menu.Page.HOME and b is Button and first in b.text)

func _no_save() -> bool:
	return scene.Menu.Slots.numbers().is_empty() and not scene.Menu.Slots.has_host() and (
			not FileAccess.file_exists(scene.Looks.FILE) and not FileAccess.file_exists(scene.Visitor.LAST_PATH))

func _event(event:InputEvent) -> void:
	Input.parse_input_event(event)
	await _tick(BUTTON_TICKS)

func _key(code:Key,down:bool,repeat:=false) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = down
	key.echo = repeat
	await _event(key)

func _pad(id:int,down:bool) -> void:
	var tap := InputEventJoypadButton.new()
	tap.device = id
	tap.button_index = ACT
	tap.pressed = down
	await _event(tap)

func _click(at:Vector2,down:bool) -> void:
	var tap := InputEventMouseButton.new()
	tap.position = at
	tap.global_position = at
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = down
	await _event(tap)

func _gates() -> void:
	_test(_no_save() and not scene.menu and not scene.has_node("Town"),"no world or checkpoint at idle")
	_test(scene.card._world.text=="A world of your own." and
			not scene.card.find_children("*","Label",true,false).any(func(l): return "optional" in l.text),
			"the story explanation stays off the film")
	await _key(KEY_ENTER,true)
	if not _test(_at_home(),"first Enter opens only home"):
		return
	var point:Vector2 = root.gui_get_focus_owner().get_global_rect().get_center()
	await _key(KEY_ENTER,true,true)
	await _key(KEY_ENTER,false)
	_test(_at_home() and _no_save(),"echo and release do not open the creator")
	for key in [KEY_SPACE,KEY_KP_ENTER,KEY_E]:
		await _fresh(0)
		await _key(key,true)
		await _key(key,false)
		_test(_at_home(),"fresh confirm before deferred media "+OS.get_keycode_string(key))
	await _fresh()
	await _click(point,true)
	await _click(point,false)
	_test(_at_home(),"title click over the coming New Game button is consumed")
	await _fresh()
	await _button(BACK)
	await _button(DOWN)
	_test(scene.menu==null and scene.card.button==scene.Gate.hint(PAD),"directions and cancel show the pad hint without skipping")
	var move := InputEventMouseMotion.new()
	move.relative = Vector2(10,6)
	await _event(move)
	_test(scene.card.button=="Click" and scene.card._hint.text=="Enter or Space","pointer hint and alternative keys")
	await _key(KEY_DOWN,true)
	await _key(KEY_DOWN,false)
	_test(not scene.menu and scene.card.button=="Enter","keyboard prompt after changing devices")
	await _pad(PAD,true)
	await _pad(PAD,true)
	root.focus_exited.emit()
	root.focus_entered.emit()
	await _pad(PAD,true)
	_test(_at_home(),"held A survives focus changes")
	Input.joy_connection_changed.emit(PAD,false)
	Input.joy_connection_changed.emit(OTHER,true)
	await _pad(OTHER,true)
	await _pad(OTHER,false)
	_test(_at_home(),"reconnected held A releases without selecting")
	await _pad(OTHER,true)
	await _pad(OTHER,false)
	_test(scene.menu.creator!=null,"fresh A from the new controller can select")
	await _pad(PAD,false)
	await _draft_back()
	await _button(BACK)
	_test(_at_home() and _no_save(),"back to New Game, no draft written")
	await _fresh()
	await _button(JOY_BUTTON_START)
	_test(_at_home(),"Start also opens only home")
	await _key(KEY_SPACE,true)
	await _fresh()
	await _key(KEY_SPACE,true,true)
	await _key(KEY_SPACE,false)
	_test(not scene.menu,"already-held key cannot dismiss a fresh title")
	await _key(KEY_SPACE,true)
	await _key(KEY_SPACE,false)
	_test(_at_home(),"first fresh key after release works")
	await _fresh()
	root.focus_exited.emit()
	await _key(KEY_ENTER,true)
	root.focus_entered.emit()
	await _key(KEY_ENTER,true,true)
	await _key(KEY_ENTER,false)
	_test(not scene.menu,"focus regained without a fresh confirm")
	Input.joy_connection_changed.emit(OTHER,false)
	Input.joy_connection_changed.emit(PAD,true)
	await _button(ACT)
	_test(_at_home(),"neutral reconnect accepts the next press")
	await _fresh()
	await _pad(PAD,true)
	Input.joy_connection_changed.emit(PAD,false)
	await _pad(PAD,false)
	Input.joy_connection_changed.emit(OTHER,true)
	await _tick(STABLE_TICKS)
	await _pad(OTHER,true)
	await _pad(OTHER,false)
	_test(scene.menu.creator!=null,"released while disconnected, next A selects")
	await _button(BACK)

func _preferences() -> void:
	var file:String = scene.view.FILE
	var config := ConfigFile.new()
	config.set_value("training","bow_from_box",true)
	_test(config.save(file)==OK,"seed a device-only equipment preference")
	await _fresh()
	await _button(ACT)
	for i in 3:
		await _button(DOWN)
	if not _test(root.gui_get_focus_owner().text=="Settings","reachable settings above play"):
		return
	await _button(ACT)
	var menu = scene.menu
	await _button(JOY_BUTTON_DPAD_UP)
	await _button(ACT)
	await _button(DOWN)
	await _button(DOWN)
	await _button(DOWN)
	for i in 2:
		await _button(ACT)
	await _button(DOWN)
	for i in 2:
		await _button(ACT)
	await _button(DOWN)
	if not _test(root.gui_get_focus_owner()==menu._motion,"reduced motion reachable by pad"):
		return
	await _button(ACT)
	await _button(BACK)
	await _fresh()
	_test(settings.reduced_motion and scene.view.distance==0 and not scene.video,"still at low distance and reduced motion")
	_test(config.load(file)==OK and config.get_value("training","bow_from_box",false),"opening preserves equipment setting")
	_test(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")) and
			AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Ambience")) and
			not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")),"separate muted buses")
	_test(_no_save(),"view, sound and accessibility do not start a game")

func _tap_key(code:Key) -> void:
	await _key(code,true)
	await _key(code,false)

func _draft_back() -> void:
	var editor = scene.menu.creator
	if not editor:
		return
	for key in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_UP,ACT]:
		await _button(key)
	if not _test(editor._keyboard!=null,"enter name editor"):
		return
	await _key(KEY_ESCAPE,true)
	await _key(KEY_ESCAPE,true,true)
	await _key(KEY_ESCAPE,false)
	_test(not editor._keyboard and editor._name.has_focus() and _no_save(),"Esc leaves name entry once")
	for key in [DOWN,JOY_BUTTON_DPAD_RIGHT,ACT,JOY_BUTTON_DPAD_RIGHT]:
		await _button(key)
	var draft:Dictionary = editor.draft.duplicate()
	_test(editor._custom.visible,"customisation before review")
	for i in editor.ROWS.size():
		await _button(DOWN)
	await _pad(PAD,true)
	await _pad(PAD,true)
	await _pad(PAD,false)
	if not _test(_no_save() and editor._confirm.has_focus() and not scene.menu.journal,
			"held review press cannot confirm"):
		return
	if "--pictures" in options:
		await _portrait("review",editor.stage)
	for down in [true,true,false]:
		var press := InputEventJoypadButton.new()
		press.device = PAD
		press.button_index = BACK
		press.pressed = down
		await _event(press)
	_test(editor._custom.visible and editor._save.has_focus() and editor.draft==draft and _no_save(),
			"one B returns to Customise and keeps the draft")
	await _tap_key(KEY_ENTER)
	await _tap_key(KEY_ESCAPE)
	_test(editor._save.has_focus() and editor._custom.visible and _no_save(),"Esc returns from review")
	await _tap_key(KEY_ESCAPE)
	_test(editor._picks.visible and _no_save(),"Esc leaves Customise without saving")

func _back_layers() -> void:
	var pause = scene.party.menu
	await _key(KEY_ESCAPE,true)
	await _key(KEY_ESCAPE,true,true)
	await _key(KEY_ESCAPE,false)
	if not _test(pause.is_open() and pause._page==pause.Page.PAUSE and root.gui_get_focus_owner().text=="Resume",
			"Esc pauses once like Start"):
		return
	await _button(DOWN)
	await _button(ACT)
	_test(pause.journal!=null,"open the journal")
	await _button(BACK)
	_test(pause.is_open() and not pause.journal and pause._page==pause.Page.PAUSE,"journal back goes to pause")
	await _button(DOWN)
	await _button(DOWN)
	_test(root.gui_get_focus_owner().text=="Main menu","leave highlighted")
	await _tap_key(KEY_ESCAPE)
	_test(not pause.is_open() and scene._solo_running,"Esc on leave resumes play")
	await _tap_key(KEY_F2)
	await _button(JOY_BUTTON_START)
	_test(not pause.is_open() and scene.Slots.numbers().size()==1,"F2 and Start share a pause menu")

func _journey() -> void:
	await _solo(false)
	if failures:
		return
	await _back_layers()
	if failures:
		return
	var stamp:Dictionary = scene.story.traveller.duplicate()
	_test(scene.training.prefer_box and scene.town.stream.distance==0,"saved preferences in play")
	_test(not scene.story.evening.origin.is_empty() and not has_meta(scene.Party.Entry.CHOICE),"origin accepted once")
	_test(root.find_children("*","VideoStreamPlayer",true,false).is_empty(),"no decoder in gameplay")
	for key in [JOY_BUTTON_START,DOWN,DOWN]:
		await _button(key)
	if not _test(root.gui_get_focus_owner().text=="Main menu","pause and leave"):
		return
	await _button(ACT)
	await _tick(MENU_TICKS)
	if not _test(_at_home("Continue Game") and not current_scene.card.visible,"leave skips film"):
		return
	scene = current_scene
	_test(scene.Menu.Slots.numbers().size()==1,"one confirmed slot")
	await _button(ACT)
	_test(scene.menu._page==scene.menu.Page.SAVES and is_instance_valid(scene._preview),"real saved slot preview")
	if "--pictures" in options:
		await _portrait("slots",scene._preview)
	await _button(BACK)
	await _tick(STABLE_TICKS)
	_test(_at_home("Continue Game") and not is_instance_valid(scene._preview),"Back discards only the preview")
	await _button(ACT)
	await _button(ACT)
	if await _await_room():
		_test(scene.story.traveller==stamp and scene._solo_running and scene.Slots.numbers().size()==1,
				"Continue restores that traveller without creating a slot")

func _resume() -> void:
	_test(settings.reduced_motion and scene.view.distance==0 and not scene.video,"preferences survive process restart")
	await _solo(true)
	if not failures:
		_test(scene.training.prefer_box and scene.Slots.numbers().size()==1 and
				not scene.story.evening.origin.is_empty(),"saved origin and equipment survive restart")

func _await_room() -> bool:
	var arrived := await super._await_room()
	if arrived and "--pictures" in options and not RenderingServer.render_loop_enabled:
		# Each visit owns a sky. If the capture jumps straight back to a
		# menu, GLES3 can lose an undrawn sky's textures at shutdown.
		RenderingServer.force_draw(false)
	return arrived

func _portrait(label:String,stage) -> void:
	# UPDATE_WHEN_VISIBLE needs the parent to draw the texture first
	# when the regular render loop is disabled for test captures.
	RenderingServer.force_draw(false)
	await _tick(STABLE_TICKS)
	_photo(label)
	var model:Image = stage.display.get_texture().get_image()
	var bounds := model.get_used_rect().size
	_test(bounds.y>model.get_height()/2 and bounds.x>model.get_width()/5,
			label+" visible character "+str(bounds))

func _photo(label:String) -> Image:
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	_test(image.save_png("user://"+label+".png")==OK,label+" at "+str(image.get_size()))
	return image

func _fallback() -> void:
	if not _test(DisplayServer.get_name()!="headless","graphical check"):
		return
	# A missing movie must leave an interactive poster, even on a build
	# where the ordinary movie is present.
	scene._stop_video()
	scene._start_video("res://room_3d/opening/missing.ogv")
	await _tick(STABLE_TICKS)
	_test(not scene.video and scene._poster.is_visible_in_tree(),"no movie, real poster")
	_photo("fallback")
	await _button(ACT)
	_test(_at_home(),"controller starts without video")
	settings.set_reduced_motion(true)
	await _fresh()
	_test(not scene.video and scene.music and scene.music.playing,"reduced motion skips video only")
	_photo("reduced")
	await _click(root.get_visible_rect().get_center(),true)
	await _click(root.get_visible_rect().get_center(),false)
	_test(_at_home(),"still accepts mouse")
	settings.set_reduced_motion(false)
	scene.view.distance = 0
	_test(scene.view.write()==OK,"use low graphics")
	await _fresh()
	_test(not scene.video and _no_save(),"low graphics uses still, no saves")
	await _key(KEY_SPACE,true)
	await _key(KEY_SPACE,false)
	_test(_at_home(),"still accepts keyboard")

func _cinema() -> void:
	if not _test(DisplayServer.get_name()!="headless" and scene.video!=null,"pack contains movie"):
		return
	_test(scene.music.bus==&"Music" and scene.ambience.bus==&"Ambience","independent title audio")
	for sound in [scene.music,scene.ambience]:
		_test(sound.stream.loop and sound.playing and absf(sound.stream.get_length()-VIDEO_SECONDS)<.02,
				str(sound.bus)+" loops at 45 seconds")
	await _button(DOWN)
	_test(scene.card.button==scene.Gate.hint(PAD) and not scene.menu,"controller start prompt on the movie")
	var loops := 0
	var next := 0
	var previous := 0.
	var first:int = get_node_count()
	var images:Array[Image] = []
	var next_sample := 0
	var last:Image
	var edge:Image
	var timer := Time.get_ticks_msec()
	root.focus_exited.emit()
	var away:float = scene.video.stream_position
	await _tick(12)
	_test(scene.music.stream_paused and scene.video.stream_position==away,"pause on focus loss")
	root.focus_entered.emit()
	for i in LOOP_LIMIT:
		if not is_instance_valid(scene.video):
			_test(false,"decoder stopped at "+str(previous))
			return
		var pos:float = scene.video.stream_position
		if loops==0 and pos>VIDEO_SECONDS-.08 and not edge:
			edge = _photo("before-wrap")
			edge.resize(160,90,Image.INTERPOLATE_LANCZOS)
		if pos<previous-1.:
			loops += 1
			print("WRAP ",loops," ticks ",i," position ",previous," to ",pos)
			_test(previous>=VIDEO_SECONDS-.17 and pos<.17,"seam at 45 seconds")
			next = 0
			if loops==2:
				break
			var seam := _photo("after-wrap")
			seam.resize(160,90,Image.INTERPOLATE_LANCZOS)
			if _test(edge!=null,"last frames visible"):
				var error:float = edge.compute_image_metrics(seam,false)["root_mean_squared"]
				print("Seam RMS ",error)
				_test(error<18.,"decoded loop has no visible blank or hard cut")
		if next<VIDEO_MARKS.size() and pos>=VIDEO_MARKS[next]:
			var image := _photo("clip-%d-%02d"%[loops,next])
			image.resize(80,45,Image.INTERPOLATE_LANCZOS)
			if not loops:
				if last:
					_test(last.compute_image_metrics(image,false)["root_mean_squared"]>3.,"new moving shot")
				images.append(image)
			else:
				_test(images[next].compute_image_metrics(image,false)["root_mean_squared"]<18.,"same shot after wrap")
			last = image
			next += 1
		elif i==next_sample:
			RenderingServer.force_draw(false)
		if i>=next_sample:
			next_sample += SAMPLE_PERIOD
		await process_frame
		previous = pos
	print("Decoder ms ",Time.get_ticks_msec()-timer," nodes ",first," to ",get_node_count())
	_test(loops==2 and images.size()==VIDEO_MARKS.size() and get_node_count()==first and _no_save(),
			"two complete loops, stable nodes, no world or progress")
	await _pad(PAD,true)
	await _pad(PAD,false)
	_test(_at_home() and not scene.video,"skip on wrap releases player")
	for second in [.65,23.5]:
		await _fresh()
		await _tick(roundi(second*TEST_HZ))
		_test(scene.video!=null and absf(scene.video.stream_position-second)<.6,"playing at "+str(second))
		await _key(KEY_ENTER,true)
		await _key(KEY_ENTER,false)
		_test(_at_home() and not scene.video and _no_save(),"Enter stops video immediately")
	await _fresh(0)
	_test(scene.card.is_visible_in_tree() and not scene.video,"prompt before deferred media")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = root.get_visible_rect().get_center()
	root.push_input(click,true)
	click.pressed = false
	root.push_input(click,true)
	await _tick(STABLE_TICKS)
	_test(_at_home() and not scene.video and _no_save(),"early click cancels pending decode")
	await _fresh()
	# Keep the title focused but stop frame delivery to exercise its watchdog.
	if _test(scene.video!=null,"playing before simulated stall"):
		scene.video.paused = true
		await _tick(roundi((scene.FRAME_TIMEOUT+.25)*TEST_HZ))
		_test(not scene.video and scene._poster.texture==scene.POSTER and not scene.menu,
				"stalled playback gives way to the still")
		await _keyboard_start()
	await _fresh()
	await _fallback()

func _keyboard_start() -> void:
	await _key(KEY_SPACE,true)
	await _key(KEY_SPACE,false)
	_test(_at_home() and _no_save(),"start after stalled playback")
