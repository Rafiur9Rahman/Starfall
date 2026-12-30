extends SceneTree
## No fixture placements. Open the project's actual title, play through
## a free visit using only controller events, then restart with Continue.
## The optional --trails test pins both habitats by name, then walks
## the recommended routes on foot in the full game.
const TRAILS := ["Bellhorn Glade","Ember Camp","Bellhorn Glade"]
const GUIDE_TICKS := 3
const MAX_STEPS_PER_CELL := 21
const STALL_LIMIT := 25
const MIN_PROGRESS := .009
const CELL_REACHED := .49
const LOOKOUT_REACHED := 1.5
const PAD := 1 # A replacement controller need not have device number zero.
const STARTUP_TICKS := 12
const MENU_TICKS := 15
const ARRIVAL_TICKS := 26
const EQUIP_TICKS := 51
const FORWARD_TICKS := 180
const STOP_LEAD := .1
const STOP_EPS := .12
const TAP_PAUSE := 14
const REMAINING_AFTER_COMBO := 26
const TRIGGER_PRESS := .89
const MENU_STEPS := 5
const FIRST_VISIT := "Visit North Bridge training yard"
const BUTTON_TICKS := 2
const DRAW_TICKS := 112
const RELEASE_TICKS := 120
const FINISH_TICKS := 180
const LOAD_TICKS := 360
const OPENING := "res://room_3d/opening.tscn"
const ROOM := "res://room_3d/room.tscn"
const REVIEW := "/Starfall Welcome playtest"
const OAK_REVIEW := "/Starfall Oak and Road playtest"
const COMBINED_REVIEW := "/Starfall 0.24.1 playtest"
const HALLS_REVIEW := "/Starfall Halls and Watch playtest"
var failures := 0
var scene

func _initialize() -> void:
	call_deferred("_start")

func _tick(count:int) -> void:
	for i in count:
		await process_frame

func _test(ok:bool,what:String) -> bool:
	if ok:
		print("PASS ",what)
	else:
		failures += 1
		push_error("Controller start: "+what)
	return ok

func _button(id:JoyButton) -> void:
	for down in [true,false]:
		var e := InputEventJoypadButton.new()
		e.device = PAD
		e.button_index = id
		e.pressed = down
		Input.parse_input_event(e)
		await _tick(BUTTON_TICKS)

func _axis(id:JoyAxis,value:float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = id
	e.device = PAD
	e.axis_value = value
	Input.parse_input_event(e)
	await _tick(BUTTON_TICKS)

func _profile() -> String:
	if "--trails" in OS.get_cmdline_user_args():
		return "/Oracle Inc"
	for folder in ["/Starfall Living World playtest","/Starfall Eight Guilds playtest","/Starfall Underways playtest","/Starfall Clover Row playtest","/Starfall Quay Stores playtest"]:
		if OS.get_user_data_dir().replace("\\","/").ends_with(folder):
			return folder
	return "/Starfall North Bridge playtest"

func _start() -> void:
	var data := OS.get_user_data_dir().replace("\\","/")
	var profile := _profile()
	if not data.contains("/StarfallChecks-") or not (data.ends_with(profile) or data.ends_with(REVIEW) or data.ends_with(OAK_REVIEW) or data.ends_with(HALLS_REVIEW) or data.ends_with(COMBINED_REVIEW)):
		push_error("Use a temporary private playtest profile.")
		quit(2)
		return
	var resume := "--resume" in OS.get_cmdline_user_args()
	var main:String = ProjectSettings.get_setting("application/run/main_scene")
	if change_scene_to_file(main)!=OK:
		quit(2)
		return
	await scene_changed
	scene = current_scene
	await _tick(STARTUP_TICKS)
	await _play(resume)
	print("CONTROLLER START failures: ",failures)
	quit(int(failures!=0))

func _returned() -> bool:
	return current_scene!=null and current_scene.scene_file_path==OPENING and current_scene.menu!=null

func _await_room() -> bool:
	for tick in LOAD_TICKS:
		if current_scene!=null and current_scene.scene_file_path==ROOM:
			scene = current_scene
			await _tick(MENU_TICKS)
			return true
		await process_frame
	return _test(false,"enter the room")

func _solo(resume:bool) -> void:
	if not _test(scene.scene_file_path==OPENING and scene.menu==null and scene.card.visible,
			"native title before the world"):
		return
	await _button(JOY_BUTTON_A)
	var home := root.gui_get_focus_owner()
	var title := "Continue Game" if resume else "New Game"
	if not _test(scene.menu!=null and scene.menu.creator==null and home is Button and title in home.text,
			"actual main scene focused "+title):
		return
	await _button(JOY_BUTTON_A)
	if resume:
		if not _test(scene.menu._page==scene.menu.Page.SAVES,"Continue opens slots first"):
			return
		await _button(JOY_BUTTON_A)
	else:
		if not _test(scene.menu.creator!=null and current_scene==scene,"New Game opens character"):
			return
		await _button(JOY_BUTTON_DPAD_DOWN)
		await _button(JOY_BUTTON_DPAD_DOWN)
		await _button(JOY_BUTTON_A)
		if not _test(scene.menu.creator and scene.menu.creator._confirm.has_focus() and
				not scene.menu.journal and current_scene==scene,"review before creating a save"):
			return
		await _button(JOY_BUTTON_A)
	if not await _await_room():
		return
	if not _test(scene._solo_running and not scene.party.menu.is_open(),"controller reaches solo play"):
		return

func _play(resume:bool) -> void:
	await _solo(resume)
	if failures:
		return
	if OS.get_user_data_dir().ends_with("Starfall Living World playtest"):
		await _mark_bookshop()
	var game = scene.training
	if resume:
		var f = game.mine()
		if not _test(scene.outside and f and f.gear==game.Fighter.NONE and game.prefer_box,
				"real Continue restored yard and preference with no loan"):
			return
		await _button(JOY_BUTTON_DPAD_RIGHT)
		await _tick(EQUIP_TICKS)
		_test(f.gear==game.Fighter.BOW and f.item_box,"chosen bow carry loaded automatically")
		return
	await _button(JOY_BUTTON_START)
	for i in MENU_STEPS:
		await _button(JOY_BUTTON_DPAD_DOWN)
	var focus := root.gui_get_focus_owner()
	if not _test(focus is Button and FIRST_VISIT in focus.text,"five steps to the shortcut, room retained"):
		return
	await _button(JOY_BUTTON_A)
	await _tick(ARRIVAL_TICKS)
	if not _test(scene.outside and game.mine()!=null and game.panel.visible,"arrived from the title and confirmation"):
		return
	_test(scene.story.room_key==scene.lodge.KEY.CARRIED and not scene.story.checkout_due,"outing keeps Oak")
	if "--trails" in OS.get_cmdline_user_args():
		for place in TRAILS:
			if not await _trail(place):
				return
		return
	var field = game.field
	for key in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN]:
		await _button(key)
		await _tick(EQUIP_TICKS)
		await _axis(JOY_AXIS_TRIGGER_LEFT,TRIGGER_PRESS)
		await _axis(JOY_AXIS_TRIGGER_RIGHT,TRIGGER_PRESS)
		await _tick(DRAW_TICKS)
		var hits:int = field.hits
		await _axis(JOY_AXIS_TRIGGER_RIGHT,0.)
		await _tick(RELEASE_TICKS)
		await _axis(JOY_AXIS_TRIGGER_LEFT,0.)
		_test(field.hits==hits+1 and field.last.subject==game.Field.POST and field.last.kind==game.mine().gear,
				"aimed at red from arrival and landed "+("arrow" if key==JOY_BUTTON_DPAD_RIGHT else "bolt"))
	await _button(JOY_BUTTON_X)
	await _button(JOY_BUTTON_DPAD_UP)
	var mark:float = game.Yard.POSTS[0].y+game.Yard.LINE
	await _axis(JOY_AXIS_LEFT_Y,-1.)
	for i in FORWARD_TICKS:
		if scene.actor.position.z<=mark+STOP_LEAD:
			break
		await _tick(1)
	await _axis(JOY_AXIS_LEFT_Y,0.)
	await _tick(MENU_TICKS)
	_test(absf(scene.actor.position.z-mark)<STOP_EPS,"walked onto the white mark")
	var before:int = field.hits
	for i in 3:
		await _axis(JOY_AXIS_TRIGGER_RIGHT,TRIGGER_PRESS)
		await _axis(JOY_AXIS_TRIGGER_RIGHT,0.)
		await _tick(TAP_PAUSE)
	await _tick(FINISH_TICKS)
	_test(field.hits==before+3 and field.yard.hp[0]==REMAINING_AFTER_COMBO,"three taps gave three real contacts")
	await _button(JOY_BUTTON_DPAD_RIGHT)
	await _tick(EQUIP_TICKS)
	await _button(JOY_BUTTON_DPAD_RIGHT)
	await _tick(EQUIP_TICKS)
	_test(game.prefer_box and game.mine().item_box,"changed bow carry on the pad")

func _mark_bookshop() -> void:
	for press in [JOY_BUTTON_START,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_A,
			JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_LEFT_SHOULDER]:
		await _button(press)
	var page := root.gui_get_focus_owner()
	if not _test(page is Button and "Ink & Quill" in page.text,"reach the Road book and turn both ways"):
		return
	await _button(JOY_BUTTON_A)
	await _tick(MENU_TICKS)
	_test(not scene.party.menu.is_open() and scene.atlas.routes.label=="Ink & Quill",
			"pin the letter run from the actual main scene")
	scene.atlas._clear()

func _trail(place:String) -> bool:
	await _button(JOY_BUTTON_BACK)
	await _button(JOY_BUTTON_LEFT_SHOULDER)
	var atlas = scene.atlas
	var goal:int = atlas.titles.find(place)
	if not _test(atlas.visible and goal>=0,"map lists "+place):
		return false
	for i in atlas.titles.size()+1:
		if atlas.selected==goal:
			break
		await _button(JOY_BUTTON_DPAD_DOWN)
	await _button(JOY_BUTTON_A)
	var route = atlas.routes
	var path:PackedVector2Array = route.path.duplicate()
	if not _test(atlas.visible and route.label==place and path.size()>1,"pin "+place+" on the pad"):
		return false
	await _button(JOY_BUTTON_B)
	await _tick(MENU_TICKS)
	var site = scene.training.field.wildlife.Sites
	var start := _feet()
	var cell := 0
	var still := 0
	var steps := 0
	var metres := 0.
	while cell<path.size():
		var offset := path[cell]-_feet()
		if offset.length()<CELL_REACHED:
			cell += 1
			continue
		_steer(offset.normalized().rotated(scene.orbit.yaw))
		await _tick(GUIDE_TICKS)
		var movement := _feet().distance_to(start)
		still = still+1 if movement<MIN_PROGRESS else 0
		if still>STALL_LIMIT or steps>path.size()*MAX_STEPS_PER_CELL:
			return _test(false,"blocked on %s at %s heading for %s"%[place,_feet(),path[cell]])
		start = _feet()
		metres += movement
		steps += 1
		var at:Vector3 = scene.actor.position
		if site.within(site.zone(at),at):
			return _test(false,"directions entered danger on the way to "+place)
	_steer(Vector2.ZERO)
	await _tick(EQUIP_TICKS)
	var here := _feet().distance_to(atlas.places[place])<LOOKOUT_REACHED
	var game = scene.training
	if not _test(here and game.mine()!=null and game.panel.visible,"walked %.1f m to %s"%[metres,place]):
		return false
	await _button(JOY_BUTTON_DPAD_DOWN)
	await _tick(EQUIP_TICKS)
	return _test(game.mine().gear==game.Fighter.STAFF,"staff ready at "+place)

func _steer(v:Vector2) -> void:
	# Send both axes in the same tick so a diagonal cannot clip a corner.
	for id in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var event := InputEventJoypadMotion.new()
		event.axis = id
		event.device = PAD
		event.axis_value = v[id]
		Input.parse_input_event(event)

func _feet() -> Vector2:
	return Vector2(scene.actor.position.x,scene.actor.position.z)
