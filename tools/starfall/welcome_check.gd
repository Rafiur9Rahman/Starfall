extends "opening_check.gd"
## The same title, controls and settings file a player uses, in a throwaway
## profile. The second process starts with a real save and the note hidden.
const RIGHT := JOY_BUTTON_DPAD_RIGHT
const LEFT := JOY_BUTTON_DPAD_LEFT
const SCREEN := "--pictures"
const SHARED := "Couldn’t read the co-op world or its backup. Both files have been preserved."
const LARGE := 1.5
const SMALL := .8
var menu

func _play(resume:bool) -> void:
	options = OS.get_cmdline_user_args()
	settings = root.get_node("Settings")
	if not _test(scene.scene_file_path==OPENING and not scene.menu,"title waits for input"):
		return
	await _button(ACT)
	menu = scene.menu
	if resume:
		await _returning()
	else:
		await _read()
		if failures==0 and SCREEN not in options:
			await _in_game()
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	await _tick(12)
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(180)
	print("WELCOME failures: ",failures)

func _focused(control) -> bool:
	return is_instance_valid(control) and control==root.gui_get_focus_owner()

func _keyboard(key:Key) -> void:
	await _key(key,true)
	await _key(key,false)

func _mouse(control:Button) -> void:
	var center := control.get_global_rect().get_center()
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = center
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		root.push_input(click,true)
		await _tick(BUTTON_TICKS)

func _content() -> String:
	var words := PackedStringArray()
	for line in menu._welcome.paragraphs:
		words.append(line.text)
	return " ".join(words)

func _layout(label:String) -> void:
	await _tick(STABLE_TICKS)
	var note = menu._welcome
	if not _test(note and note.is_visible_in_tree(),label+" on screen"):
		return
	var safe := root.get_visible_rect().grow(1.)
	var frame:Rect2 = note.get_global_rect()
	var fits:bool = safe.encloses(frame)
	if menu._column.visible:
		var left:Rect2 = menu._column.get_global_rect()
		fits = fits and safe.encloses(left) and not left.intersects(frame)
		print(label,"  buttons ",left,"  note ",frame,"  scale ",note.scale.x)
	else:
		fits = fits and _focused(root.gui_get_focus_owner()) and note.items.has(root.gui_get_focus_owner())
	var boxes:Array[Rect2] = []
	for control in note.paragraphs+note.items:
		var current:Rect2 = control.get_global_rect()
		if not frame.grow(-2.).encloses(current):
			print("Beyond frame ",current," in ",frame," ",control.text.left(12))
			fits = false
		for other in boxes:
			if current.intersects(other):
				print("Overlap ",other," with ",current," ",control.text.left(12))
				fits = false
		boxes.append(current)
		if control is Label and control.get_line_count()>control.get_visible_line_count():
			print("Text lost ",control.text.left(12))
			fits = false
	_test(fits,label+" no cropped or overlapping controls")
	if SCREEN in options and DisplayServer.get_name()!="headless":
		_photo(label)

func _intro() -> void:
	var text := _content()
	_test("The main story is entirely optional." in text and "still in development" in text and
			"Underways" in text and "Updates may affect saves." in text,"optional and unfinished across sizes")
	_test(menu._welcome.opt_out.text=="Don’t show this again","named accessible check")

func _directions() -> void:
	var text := _content()
	var missing := []
	for line in ["three friends","Solo saves stay separate","same game version","trusted network","same LAN",
			"private network","different households","Host a game","F2 or Start","private host address",
			"Join a game","Other host","saves the shared world","world pauses","Continue hosting",
			"Rejoin last host","same profiles","no public matchmaking","always-on"]:
		if line not in text:
			missing.append(line)
	_test(missing.is_empty() and not "UDP" in text,"private setup and return steps "+str(missing))

func _read() -> void:
	if not _test(_at_home() and menu._welcome and _no_save(),"New Game beside first welcome"):
		return
	await _layout("welcome")
	_intro()
	_test("meet for supper" in _content() and "AI" in _content() and "Godot" in _content(),
			"first version and creator credit")
	await _button(RIGHT)
	_test(_focused(menu._trials),"pad across solo trials")
	await _button(RIGHT)
	_test(_focused(menu._welcome.opt_out),"pad to preference")
	await _button(RIGHT)
	_test(_focused(menu._welcome.read),"pad to Playing together")
	await _button(ACT)
	await _layout("together")
	_directions()
	await _button(BACK)
	_test(_focused(menu._welcome.read),"cancel restores exact choice")
	await _button(LEFT)
	await _button(LEFT)
	_test(_focused(menu._trials),"pad returns to trials")
	await _button(LEFT)
	_test(_at_home(),"pad back to New Game")
	await _mouse(menu._welcome.opt_out)
	_test(settings.welcome_hidden and menu._welcome.opt_out.button_pressed,"click sets preference")
	await _keyboard(KEY_SPACE)
	_test(not settings.welcome_hidden,"Space reverses preference")
	await _keyboard(KEY_ESCAPE)
	_test(_at_home(),"cancel returns to buttons")
	await _mouse(menu._about)
	_test(_focused(menu._welcome.opt_out),"click About gives focus to note")
	await _keyboard(KEY_ENTER)
	await _button(BACK)
	_test(settings.welcome_hidden and not menu._welcome and _focused(menu._about),"back hides only the note")
	await _layout_options()
	if failures:
		return
	settings.set_interface_scale(1.)
	settings.set_high_contrast(false)
	await _fresh()
	await _button(ACT)
	menu = scene.menu
	_test(_at_home() and not menu._welcome and _no_save(),"hidden in menu, still no profile or saves")
	await _keyboard(KEY_DOWN)
	await _keyboard(KEY_DOWN)
	await _keyboard(KEY_ENTER)
	_test(menu._page==menu.Page.JOIN and menu._field.visible,"join form by keyboard")
	menu._field.text = "invalid"
	await _keyboard(KEY_ENTER)
	_test(menu._error.visible and not FileAccess.file_exists(scene.Visitor.LAST_PATH),"invalid address stays local")
	await _keyboard(KEY_ESCAPE)
	_test(_at_home() and _no_save(),"cancel Join without a guest identity")

func _layout_options() -> void:
	# Combine the longest home state and the largest text. No connection
	# is made. No address appears in a capture.
	settings.set_interface_scale(LARGE)
	settings.set_high_contrast(true)
	await _tick(STABLE_TICKS)
	menu.set_saved_world(true,menu.LOOPBACK,true)
	menu.show_home(SHARED)
	await _tick(STABLE_TICKS)
	_test(_at_home("Continue Game") and menu._home_rows[2].text=="Continue hosting" and
			menu._home_rows[3].text=="Rejoin last host","returning labels before play")
	for key in [DOWN,DOWN,DOWN,RIGHT]:
		await _button(key)
	_test(root.gui_get_focus_owner().text=="Other host","Other host reachable")
	await _button(DOWN)
	if not _test(_focused(menu._about),"About next to Settings"):
		return
	await _button(ACT)
	await _layout("welcome-large")
	_intro()
	if menu._welcome.author:
		await _button(DOWN)
		await _button(ACT)
		await _layout("creator")
		_test("meet for supper" in _content() and "AI" in _content() and "Godot" in _content(),"creator details")
		await _keyboard(KEY_ESCAPE)
		_test(_focused(menu._welcome.author),"back to Creator’s note")
	await _button(RIGHT)
	await _button(ACT)
	await _layout("together-large")
	_directions()
	await _keyboard(KEY_ENTER)
	_test(_focused(menu._welcome.read),"Back button to multiplayer instructions link")
	await _button(BACK)
	settings.set_interface_scale(SMALL)
	await _tick(STABLE_TICKS)
	menu.show_home()
	await _mouse(menu._about)
	await _layout("welcome-small")
	_intro()
	await _mouse(menu._welcome.read)
	_directions()
	await _mouse(menu._welcome.previous)
	_test(_focused(menu._welcome.read),"Back by mouse")
	await _button(BACK)
	_test(not menu.creator and not menu.journal and _no_save(),"reading leaves saves and identity untouched")

func _in_game() -> void:
	await _fresh()
	await _solo(false)
	if failures:
		return
	menu = scene.party.menu
	await _keyboard(KEY_F2)
	for key in [DOWN,DOWN,DOWN,RIGHT,ACT]:
		await _button(key)
	if not _test(menu._page==menu.Page.ABOUT and _focused(menu._welcome.opt_out),"About via pause menu"):
		return
	await _layout("pause-note")
	_intro()
	_test(menu._welcome.opt_out.button_pressed,"same local preference in play")
	await _button(RIGHT)
	await _button(ACT)
	_directions()
	await _button(BACK)
	await _button(BACK)
	_test(menu._page==menu.Page.PAUSE and _focused(menu._about),"back to pause, same choice")
	await _button(BACK)
	_test(not menu.is_open() and scene._solo_running,"resume without replaying the title")
	await _button(JOY_BUTTON_START)
	for key in [DOWN,DOWN,ACT]:
		await _button(key)
	await _tick(MENU_TICKS)
	_test(_at_home("Continue Game") and not current_scene.menu._welcome and not current_scene.card.visible,
			"saved return skips the film and remembers the opt-out")

func _returning() -> void:
	if not _test(_at_home("Continue Game") and not menu._welcome and settings.welcome_hidden,
			"second process sees the existing slot and preference"):
		return
	var path:String = scene.Menu.Slots.path(1)
	var bytes := FileAccess.get_file_as_bytes(path)
	for key in [DOWN,DOWN,DOWN,DOWN,RIGHT,ACT]:
		await _button(key)
	if not _test(menu._welcome and _focused(menu._welcome.opt_out),"reopen with a saved game"):
		return
	await _button(ACT)
	await _button(BACK)
	_test(not settings.welcome_hidden and _focused(menu._about),"can opt back in")
	await _fresh()
	await _button(ACT)
	_test(_at_home("Continue Game") and scene.menu._welcome and FileAccess.get_file_as_bytes(path)==bytes,
			"welcome beside Continue, byte-identical save")
	await _protected(path,bytes)

func _protected(path:String,original:PackedByteArray) -> void:
	# Only seed files that were absent in this disposable test directory.
	# A solo slot can be rejected in the list. A host file is checked by
	# the actual admission flow, after the opening releases its choices.
	const LOCKED := '{"version":999}'
	var solo:String = scene.Menu.Slots.path(2)
	var shared:String = scene.Menu.Slots.HOSTED
	for file:String in [solo,shared]:
		if not _test(not FileAccess.file_exists(file),"absent test file "+file):
			return
		var saved := FileAccess.open(file,FileAccess.WRITE)
		if not _test(saved and saved.store_string(LOCKED),"seed a future version"):
			return
		saved.close()
	await _fresh()
	await _button(ACT)
	menu = scene.menu
	if not _test(_at_home("Continue Game") and menu._home_rows[2].text=="Continue hosting",
			"both existing worlds appear before validation"):
		return
	await _button(ACT)
	var row := root.gui_get_focus_owner()
	if not _test(menu._page==menu.Page.SAVES and row is Button and
			row.find_children("*","Label",true,false).any(func(label): return "Needs a newer version" in label.text),
			"later solo version is reserved and labelled"):
		return
	await _button(ACT)
	if not _test(current_scene==scene and _at_home("Continue Game"),"locked selection stays in the menu"):
		return
	var previous:int = scene.get_instance_id()
	for key in [DOWN,DOWN,ACT]:
		await _button(key)
	await _tick(MENU_TICKS)
	if not _test(_at_home("Continue Game") and current_scene.get_instance_id()!=previous and
			not current_scene.card.visible and not current_scene.video,"release the failed host and return without film"):
		return
	var message := false
	for label:Label in current_scene.menu._column.find_children("*","Label",true,false):
		if "newer version" in label.text and label.is_visible_in_tree():
			message = true
	_test(message and not has_meta(current_scene.Entry.CHOICE),"explain the refused save, consume the request")
	_test(FileAccess.get_file_as_string(solo)==LOCKED and FileAccess.get_file_as_string(shared)==LOCKED and
			FileAccess.get_file_as_bytes(path)==original and not FileAccess.file_exists(shared+".bak"),
			"leave all three files untouched")
