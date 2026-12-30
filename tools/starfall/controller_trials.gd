extends "controller_start.gd"
## Start on the title without creating a save. Then try both doors from the
## actual solo pause menu and verify the same world after returning.
const ACCEPT := JOY_BUTTON_A
const CANCEL := JOY_BUTTON_B
const NEXT := JOY_BUTTON_DPAD_RIGHT
const DOWN := JOY_BUTTON_DPAD_DOWN
const UP := JOY_BUTTON_DPAD_UP
const PAUSE := JOY_BUTTON_START
const QA_PAD := 97
const PREPARE_FRAMES := 1800
const SHOW := 24

func _profile() -> String:
	return "/Oracle Inc"

func _capture(tag:String) -> void:
	if not OS.get_cmdline_user_args().has("--proof") or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var out := OS.get_user_data_dir().path_join(tag+".png")
	_test(root.get_texture().get_image().save_png(out)==OK,"captured "+tag)

func _press(id:JoyButton) -> void:
	for down in [true,false]:
		var e := InputEventJoypadButton.new()
		e.device = QA_PAD
		e.button_index = id
		e.pressed = down
		Input.parse_input_event(e)
		await _tick(3)

func _visit(menu,water:bool,tag:String) -> void:
	var binding_count := InputMap.get_actions().size()
	var disabled := root.disable_3d
	var muted := AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX"))
	var focus := root.gui_get_focus_owner()
	await _button(ACCEPT)
	var visit = menu._trial_visit
	if not _test(visit!=null,"trial opens from "+tag): return
	for i in PREPARE_FRAMES:
		if visit.arena and not visit._sheet.visible and (not water or not visit.arena.preparing):
			break
		# Fixed-fps tests can consume the whole frame allowance before the
		# loader gets a timeslice, particularly on a cold Windows import.
		OS.delay_msec(5)
		await _tick(1)
	var arena = visit.arena
	if not _test(arena!=null and arena.mode==arena.Mode.GALLERY,"arrive at the gallery "+tag): return
	_test(arena.lineup.size()==(3 if water else 6),"all opponents present")
	_test(arena.traveller==menu.character and arena.get_world_3d()!=root.world_3d,"my traveller in an isolated world")
	await _tick(SHOW)
	await _capture(tag+"-select")
	await _press(NEXT)
	if not _test(arena.chosen==1,"a pad chooses the next entry"): return
	if water:
		await _press(DOWN)
		_test(arena.opponent==1,"pad changes sea opponent independently")
	print("GALLERY ",tag," selected ",arena.chosen," mode ",arena.mode," held ",arena.pad.held_block," blocked ",arena.pad.registered.size())
	await _press(JOY_BUTTON_X if water else ACCEPT)
	print("AFTER SELECT ",tag," mode ",arena.mode," held ",arena.pad.held_block)
	await _tick(170)
	print("AFTER COUNTDOWN ",tag," mode ",arena.mode," time ",arena.mode_age)
	if not _test(arena.mode==arena.Mode.BATTLE,"fight is running "+tag): return
	await _press(ACCEPT)
	await _tick(8)
	await _capture(tag+"-jump")
	await _press(PAUSE)
	if not _test(arena.mode==arena.Mode.PAUSED,"pause stays inside the fight"): return
	await _press(UP)
	await _press(ACCEPT)
	if not _test(arena.mode==arena.Mode.LEAVE,"last pause option returns to Starfall"): return
	await _press(DOWN)
	await _press(ACCEPT)
	await _tick(SHOW)
	_test(menu._trial_visit==null and root.gui_get_focus_owner()==focus,"restore the chosen trial")
	_test(InputMap.get_actions().size()==binding_count and root.disable_3d==disabled,"restore actions and viewport")
	_test(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX"))==muted,"restore effects preference")

func _play(resume:bool) -> void:
	if not resume:
		await _button(ACCEPT)
		var menu = scene.menu
		await _tick(SHOW)
		await _capture("home")
		await _button(NEXT)
		if not _test(menu._trials.has_focus(),"Trials beside New Game"):return
		await _button(ACCEPT)
		if not _test(menu._page==menu.Page.TRIALS,"solo chooser on the title"):return
		await _tick(SHOW)
		await _capture("choices")
		await _visit(menu,false,"keeper")
		if failures: return
		await _button(DOWN)
		await _visit(menu,true,"sea")
		if failures: return
		await _button(CANCEL)
		_test(menu._page==menu.Page.HOME and menu._trials.has_focus() and menu.Slots.numbers().is_empty(),"title trials created no adventure")
		await _button(JOY_BUTTON_DPAD_LEFT)
		await _button(ACCEPT)
		for key in [DOWN,DOWN,ACCEPT,ACCEPT]: await _button(key)
		if not await _await_room(): return
	else:
		await _solo(true)
		if failures: return
	await _tick(SHOW)
	await _button(PAUSE)
	var paused = scene.party.menu
	for key in [DOWN,DOWN,DOWN,DOWN,NEXT]: await _button(key)
	if not _test(paused._trials.has_focus(),"reach Trials in solo pause"):return
	await _capture("paused")
	await _button(ACCEPT)
	var clock:float = scene.world_time.seconds
	var place:Vector3 = scene.actor.position
	var wallet:int = scene.story.coins
	var bag:Dictionary = scene.story.bag.duplicate(true)
	var key_state:int = scene.story.room_key
	if resume: await _button(DOWN)
	await _visit(paused,resume,"from-save" if resume else "from-oak")
	if failures: return
	_test(scene._solo_running and scene.world_time.seconds==clock,"no time passed in the lodge")
	_test(scene.actor.position==place and scene.story.coins==wallet and scene.story.bag==bag and scene.story.room_key==key_state,"return to the same place with key, items and wallet")
	await _button(CANCEL)
	_test(paused._page==paused.Page.PAUSE and paused._trials.has_focus(),"back restores pause focus")
	await _button(CANCEL)
	await _tick(SHOW)
	_test(not paused.is_open() and scene.world_time.seconds>clock,"resume the original world")
	await _capture("back-in-oak")
