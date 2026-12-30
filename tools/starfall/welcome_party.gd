extends "welcome_check.gd"
## Four processes use the production front end, sockets and save files.
## Only test the assigned loopback port, never the default LAN listener.
const ROLES := ["host","guest","late","fourth"]
const SEATS := ["host","fourth","guest","late"]
const ORIGIN := {"host":"later","guest":"citizen","late":"adventurer","fourth":"later"}
const WAIT_MS := 90000
# The first peer waits for three cold Godot launches in sequence.
const ADMISSION_MS := 420000
const RECEPTION := Vector3(-4.26,0,2.5)
const SIDE := [-.50,-.16,.16,.50]
const SCALES := [1.,1.5,.8,1.25]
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
			(data.ends_with(REVIEW) or data.ends_with(OAK_REVIEW) or data.ends_with(HALLS_REVIEW) or
			data.ends_with(COMBINED_REVIEW) or data.ends_with(_profile()))):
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

func _until(ready:Callable,label:String,timeout:=WAIT_MS) -> bool:
	var start := Time.get_ticks_msec()
	while not ready.call():
		if Time.get_ticks_msec()-start>timeout or FileAccess.file_exists(marker_dir+"/abort"):
			return _test(false,"timeout "+label)
		await process_frame
	return true

func _visit(resume:bool) -> void:
	if not _test(scene.scene_file_path==OPENING and scene.menu==null,"production film gate"):
		return
	if resume and not _test(is_equal_approx(root.content_scale_factor,SCALES[ROLES.find(role)]),
			"device text size survived restart before any seat was assigned"):
		return
	await _button(ACT)
	menu = scene.menu
	var opt_out := role in ["guest","late"]
	if not _test(_at_home() and (menu._welcome==null)==(resume and opt_out),
			"first visit or device preference, no solo slot"):
		return
	if not resume and opt_out:
		# The second column is Trials. Verify the actual focused control
		# before mutating the device preference or entering the lobby.
		await _button(RIGHT)
		if not _test(_focused(menu._trials),"Trials beside New Game"):
			return
		await _button(RIGHT)
		if not _test(_focused(menu._welcome.opt_out),"guest reaches their welcome preference"):
			return
		for key in [ACT,BACK]:
			await _button(key)
		if not _test(menu._welcome==null and _focused(menu._trials),"opt out and return to Trials"):
			return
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
	if not await _until(func():return FileAccess.file_exists(marker_dir+"/"+stage) and session.play.members.size()==4,"party together",ADMISSION_MS):
		return
	if not resume:
		settings.set_interface_scale(SCALES[ROLES.find(role)])
	await _tick(STABLE_TICKS)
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
	# On a large-type pause page the first row is preference and Back.
	# The co-op directions are in the lower right, next to the creator.
	if menu._welcome.author:
		await _button(DOWN)
	await _button(RIGHT)
	if not _test(_focused(menu._welcome.read),"Playing together at this scale"):
		return
	await _button(ACT)
	_directions()
	await _button(BACK)
	await _button(BACK)
	await _button(BACK)
	if not _test(not menu.is_open() and session.active and scene.Slots.numbers().is_empty(),"resume party, no solo"):
		return
	if not await _desk_together(stage,host):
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
	return root.get_visible_rect().encloses(menu._column.get_global_rect()) and menu._page==menu.Page.PAUSE and (
			menu._party_size.text==menu._count_text(4) and
			menu._host_address.is_visible_in_tree() and menu._host_address.text==session.address)

func _desk_together(stage:String,host:bool) -> bool:
	# Stage only the gathering at reception. The four inputs, page
	# choices and cancellation still make a round trip through the host.
	var hud = scene.hud
	var purse:int = scene.story.coins
	var key:int = scene.story.room_key
	var bedroom:int = scene.story.room_id
	var here := marker_dir+"/"+stage+"-talk-"
	if host:
		for index:int in session.play.members:
			var traveller = session.play.members[index]
			scene.lodge.place(traveller.body,traveller.story,RECEPTION+Vector3.RIGHT*SIDE[index])
	if not await _until(func():return scene.lodge.target(scene,scene.story)=="desk" and scene.actor.position.distance_to(RECEPTION)<.65,"replicated reception"):
		return false
	if not _test(is_equal_approx(root.content_scale_factor,SCALES[ROLES.find(role)]),
			"size belongs to device after rejoin"):
		return false
	await _tick(STABLE_TICKS)
	await _button(ACT)
	if not await _until(func():return scene.lodge.focus=="desk" and hud.panel.visible,"personal conversation"):
		return false
	await _tick(STABLE_TICKS*3)
	var chip:Rect2 = hud.corners.party_rect()
	var speech:Rect2 = hud.hearth.bubble.get_global_rect()
	var replies:Rect2 = hud.panel.get_global_rect()
	var frame := root.get_visible_rect()
	if not _test(chip.has_area() and frame.encloses(chip) and frame.encloses(speech) and frame.encloses(replies)
			and not chip.intersects(hud.wallet.get_global_rect()) and not chip.intersects(speech)
			and not chip.intersects(replies) and not replies.intersects(hud.wallet.get_global_rect())
			and not replies.intersects(hud.top.get_global_rect()) and not speech.intersects(replies),
			"player status, sheet, needs and clock stay separate"):
		print("MENU ",frame," chip ",chip," speech ",speech," choices ",replies," wallet ",hud.wallet.get_global_rect())
		return false
	var title:String = scene.lodge.Inn.DOOR_NAMES[bedroom]
	if not _test(hud.choices.size()==3 and _focused(hud.choices[0]) and title in hud.choices[0].text
			and hud.balance.text==scene.Story.Money.wallet(purse) and hud.hearth._speaker(scene)==scene.lodge.house.keeper,
			"own room, personal purse, one keeper"):
		return false
	var ready := FileAccess.open(here+role,FileAccess.WRITE)
	if not _test(ready!=null,"mark conversation"):
		return false
	ready.close()
	if host:
		for other in ROLES:
			if not await _until(func():return FileAccess.file_exists(here+other),"four local pages"):
				return false
		if not _test(session.play.members.values().all(func(m):return m.speaker=="desk"),"four active speakers"):
			return false
		var done := FileAccess.open(here+"done",FileAccess.WRITE)
		if not _test(done!=null,"finish conversations"):
			return false
		done.close()
	elif not await _until(func():return FileAccess.file_exists(here+"done"),"all four at desk"):
		return false
	if session.slot%2:
		await _button(DOWN)
		await _button(ACT)
	else:
		await _button(BACK)
	if not await _until(func():return not hud.panel.visible,"dismiss only local page"):
		return false
	if host and not await _until(func():return session.play.members.values().all(func(m):return not m.speaker),"host releases all four"):
		return false
	print("MENU four at the desk, P",session.slot+1," scale ",root.content_scale_factor," own room and wallet")
	return _test(scene.story.room_key==key and scene.story.room_id==bedroom and scene.story.coins==purse,
			"no checkout or charge")
