extends "welcome_check.gd"
## Four processes use the production front end, sockets and save files.
## Only test the assigned loopback port, never the default LAN listener.
const ROLES := ["host","guest","late","fourth"]
const SEATS := ["host","fourth","guest","late"]
const ORIGIN := {"host":"later","guest":"citizen","late":"adventurer","fourth":"later"}
const WAIT_MS := 150000
const LOCAL := "127.0.0.1"
var role:String
var marker_dir:String
var port:int
var session

func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var data := OS.get_user_data_dir().replace("\\","/")
	if args.size() not in [3,4] or args[0] not in ROLES or not args[1].is_valid_int():
		quit(2)
		return
	role = args[0]
	port = args[1].to_int()
	marker_dir = args[2]
	var sandbox := marker_dir.get_base_dir()
	if not (port>0 and port<=65535 and sandbox.get_file().begins_with("starfall-party-") and
			marker_dir.get_file()=="host" and data.begins_with(sandbox+"/"+role+"/Godot/app_userdata/") and
			(data.ends_with(REVIEW) or data.ends_with(_profile()))):
		push_error("Run via party_check.mjs in an isolated test profile.")
		quit(2)
		return
	node_added.connect(_endpoint)
	settings = root.get_node("Settings")
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:
		quit(2)
		return
	await scene_changed
	scene = current_scene
	await _tick(STARTUP_TICKS)
	await _visit(args.size()==4)
	if failures==0:
		print("PASS ",role)
	quit(int(failures>0))

func _endpoint(node:Node) -> void:
	if node.name=="Party" and node.get_parent().scene_file_path==ROOM:
		node.port = port
		node.bind_address = LOCAL

func _until(ready:Callable,label:String) -> bool:
	var start := Time.get_ticks_msec()
	while not ready.call():
		if Time.get_ticks_msec()-start>WAIT_MS or FileAccess.file_exists(marker_dir+"/abort"):
			return _test(false,"timeout "+label)
		await process_frame
	return true

func _visit(resume:bool) -> void:
	if not _test(scene.scene_file_path==OPENING and scene.menu==null,"production film gate"):
		return
	await _button(ACT)
	menu = scene.menu
	var opt_out := role in ["guest","late"]
	if not _test(_at_home() and (menu._welcome==null)==(resume and opt_out),
			"first visit or device preference, no solo slot"):
		return
	if not resume and opt_out:
		for key in [RIGHT,ACT,BACK]:
			await _button(key)
	var host := role=="host"
	await _button(DOWN)
	if not host:
		await _button(DOWN)
	var label := ("Continue hosting" if resume else "Host a game") if host else (
			"Rejoin last host" if resume else "Join a game")
	if not _test(root.gui_get_focus_owner().text==label,label):
		return
	await _button(ACT)
	if not host and not resume:
		if not _test(menu._page==menu.Page.JOIN and menu._field.text.is_empty(),"empty private field"):
			return
		var keys := {}
		for b in menu._column.find_children("*","Button",true,false):
			keys[b.text] = b
		for digit in LOCAL:
			await _mouse(keys[digit])
		if not _test(menu._field.text==LOCAL,"keypad accepted host address"):
			return
		await _mouse(keys["Connect"])
	if not await _await_room():
		return
	session = scene.party
	if not await _until(func():return session.active,"network entry"):
		return
	menu = session.menu
	if not _test(session._from_title and session.address==LOCAL and session.port==port and
			session.slot==(SEATS if resume else ROLES).find(role),"title handoff to expected seat"):
		return
	if not resume:
		if not _test(menu.journal!=null,"first visit offers origin"):
			return
		if ORIGIN[role]=="later":
			await _button(BACK)
		else:
			if ORIGIN[role]=="citizen":
				await _button(DOWN)
			await _button(ACT)
			await _button(ACT)
	if not await _until(func():return scene.story.evening.origin==ORIGIN[role] and not menu.is_open(),"personal origin"):
		return
	if not host:
		_test(session.Visitor.last_host()==LOCAL,"saved address after successful handshake")
	print("READY ",role)
	var stage := "return" if resume else "start"
	if not await _until(func():return FileAccess.file_exists(marker_dir+"/"+stage) and session.play.members.size()==4,"party together"):
		return
	await _keyboard(KEY_F2)
	if not _test(_address_shown(),"F2 shows matching private address and four travellers"):
		return
	await _keyboard(KEY_F2)
	await _button(JOY_BUTTON_START)
	if not _test(_address_shown(),"Start shows matching private address and four travellers"):
		return
	for key in [DOWN,DOWN,DOWN,RIGHT,ACT]:
		await _button(key)
	if not _test(menu._page==menu.Page.ABOUT and menu._welcome.opt_out.button_pressed==opt_out,
			"About reflects only this device"):
		return
	await _button(RIGHT)
	await _button(ACT)
	_directions()
	await _button(BACK)
	await _button(BACK)
	await _button(BACK)
	if not _test(not menu.is_open() and session.active and scene.Slots.numbers().is_empty(),"resume party, no solo"):
		return
	print("MENU four active, F2, Start, About and return to play")
	var path := marker_dir+"/"+stage+"-"
	var file := FileAccess.open(path+role,FileAccess.WRITE)
	if not _test(file!=null,"signal checked"):
		return
	file.close()
	if host:
		for other in ROLES:
			if not await _until(func():return FileAccess.file_exists(path+other),"menu checks"):
				return
		for key in [JOY_BUTTON_START,DOWN,DOWN,ACT]:
			await _button(key)
	if not await _until(_returned,"back at title menu"):
		return
	await _tick(STABLE_TICKS)
	_test(current_scene.video==null and not current_scene.card.visible and
			(current_scene.menu._welcome==null)==opt_out and current_scene.Menu.Slots.numbers().is_empty(),
			"stop hosting skips film for everyone, previous preferences, no solo")
	_test(current_scene.Menu.Slots.has_host()==host,"only host saves shared world")

func _address_shown() -> bool:
	return menu._page==menu.Page.PAUSE and menu._party_size.text==menu._count_text(4) and (
			menu._host_address.is_visible_in_tree() and menu._host_address.text==session.address)
