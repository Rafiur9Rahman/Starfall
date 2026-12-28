extends "controller_start.gd"
## Two real launches, same disposable profile. All movement, marking, saving
## and conversation through a controller. No fixture positions or clock skips.
## Use --fixed-fps 60 and --quit-after 48000. Add -- --resume on run two.
const ACT := JOY_BUTTON_A
const DOWN := JOY_BUTTON_DPAD_DOWN
const HILL := -535.
const SIDE := 1.32
const LANE_START := -96.
const LANE_END := -944.
const VISIT_RANGE := 1.55
const STOP := .14
const WALK_TO_POINT := 480
const PLATFORM := Vector2(1.8,4.5)
const FACE_COACH := Vector2.RIGHT*.72
const PLATFORM_ZOOM := 4
const LOOK_LEFT := deg_to_rad(79.)
const TURN_RESPONSE := 4.
const TURN_LIMIT := 150
const LOOK_EPS := .04
const WAIT_FOR_POST := 60*145
const WAIT_FOR_OVEN := 60*240
const WALK_LIMIT := 60*600
const RUE := "rue"
var life
var rue
var metres := 0.
var shared_steps := 0
var nearest := INF

func _profile() -> String:
	if OS.get_user_data_dir().replace("\\","/").ends_with("/Starfall Living World playtest"):
		return "/Starfall Living World playtest"
	return "/Oracle Inc"

func _play(resume:bool) -> void:
	await _solo(resume)
	if failures:
		return
	life = scene.living
	rue = life.table.people.rue
	if resume:
		if not _test(scene.outside and absf(_feet().y-HILL)<1. and rue.stage==life.Diary.OUT and
				_memory().promise==rue.round_id and not rue.wages,"Continue opens the same unfinished hill walk"):
			return
		_report("reopened")
	else:
		if not await _inn() or not await _desk():
			return
	if not await _pin("Suncrest oven",true):
		return
	if not await _follow(true,resume):
		return
	if not resume:
		await _checkpoint()
		return
	await _oven()

func _memory() -> Dictionary:
	return scene.story.memories.get_contact(RUE)

func _focus() -> String:
	var button := root.gui_get_focus_owner()
	return button.text if button is Button else ""

func _report(label:String) -> void:
	print("POST ",label," ",life.Plan.stamp(life.table.now)," at ",_feet()," on foot ",snappedf(metres,.1),
			" Rue ",rue.stage," ",rue.at(life.table.now)," near ticks ",shared_steps," closest ",nearest)

func _stop() -> void:
	_steer(Vector2.ZERO)
	await _tick(MENU_TICKS)

func _to(point:Vector2) -> bool:
	for i in WALK_TO_POINT:
		var next := point-_feet()
		if next.length()<STOP:
			break
		_steer(next.normalized().rotated(scene.orbit.yaw))
		await _tick(1)
	await _stop()
	return _test(_feet().distance_to(point)<STOP*2.,"reach "+str(point)+" on foot at "+str(_feet()))

func _downstairs() -> bool:
	var inn = scene.lodge.Inn
	if not _test(scene.story.room_key==scene.lodge.KEY.CARRIED and
			not scene.lodge.house.keys[scene.story.room_id].visible,"first key already carried"):
		return false
	if not await _to(Vector2(inn.FIRST_X,inn.ENTRY.z-.89)):
		return false
	await _button(ACT)
	await _tick(ARRIVAL_TICKS)
	for point in [Vector2(inn.FIRST_X,inn.HALL_Z),Vector2(inn.STAIR_X,inn.HALL_Z),
			Vector2(inn.STAIR_X,inn.FOOT+1.),Vector2(0.,inn.FOOT+1.)]:
		if not await _to(point):
			return false
	return true

func _inn() -> bool:
	if not await _downstairs():
		return false
	await _button(ACT)
	await _tick(EQUIP_TICKS)
	if not _test(scene.passage.opening,"open the door with the key "+_focus()):
		return false
	_steer(Vector2.UP)
	for i in WALK_TO_POINT:
		if scene.outside:
			break
		await _tick(1)
	await _stop()
	return _test(scene.outside and scene.story.room_key==scene.lodge.KEY.CARRIED,"step outside the Sleeping Stag, room retained")

func _pin(label:String,oven:bool) -> bool:
	for id in [JOY_BUTTON_START,DOWN,JOY_BUTTON_DPAD_RIGHT,ACT]:
		await _button(id)
	if oven:
		await _button(DOWN)
	if not _test(label in _focus(),"select "+label+" on the Road book"):
		return false
	await _button(ACT)
	await _tick(MENU_TICKS)
	await _button(JOY_BUTTON_BACK)
	var map = scene.atlas
	if not _test(map.visible and map.routes.label==label and map.routes.path.size()>1,"show the way to "+label):
		return false
	await _button(JOY_BUTTON_B)
	await _tick(MENU_TICKS)
	return true

func _follow(road:bool,resume:bool) -> bool:
	var path:PackedVector2Array = scene.atlas.routes.path.duplicate()
	# Keep to the right on the road so Rue can pass and be passed.
	if road:
		for i in range(1,path.size()-1):
			if path[i].y<LANE_START and path[i].y>LANE_END:
				path[i].x += SIDE
	var cell := 0
	var still := 0
	var previous := _feet()
	var site = scene.training.field.wildlife.Sites
	for i in WALK_LIMIT/GUIDE_TICKS:
		if not road and scene.town.neighbour_at(scene.actor.position)==RUE and _feet().distance_to(life.Paths.INK)<VISIT_RANGE:
			break
		if road and not resume and _feet().y<=HILL:
			break
		if resume and _feet().distance_to(life.Paths.LETTERS)<VISIT_RANGE:
			break
		while cell<path.size() and _feet().distance_to(path[cell])<CELL_REACHED:
			cell += 1
		if cell==path.size():
			break
		_steer(_feet().direction_to(path[cell]).rotated(scene.orbit.yaw))
		await _tick(GUIDE_TICKS)
		var move := _feet().distance_to(previous)
		still = still+1 if move<MIN_PROGRESS else 0
		previous = _feet()
		metres += move
		if still>STALL_LIMIT or site.within(site.zone(scene.actor.position),scene.actor.position):
			_report("blocked")
			return _test(false,"blocked or unsafe near "+str(_feet())+" heading for "+str(path[cell]))
		if life.actors.has(RUE) and life.actors.rue.npc.is_visible_in_tree():
			shared_steps += GUIDE_TICKS
			nearest = minf(nearest,scene.actor.position.distance_to(life.actors.rue.npc.position))
	await _stop()
	_report("stopped")
	return _test(still<=STALL_LIMIT,"follow the marked street on foot")

func _desk() -> bool:
	if not await _pin("Ink & Quill",false) or not await _follow(false,false):
		return false
	await _button(ACT)
	await _button(DOWN)
	if not _test(scene.town.chatting==RUE and "meet you" in _focus(),"meet Rue before work ends "+_focus()):
		return false
	await _button(ACT)
	if not _test(_memory().promise==rue.round_id,"make the oven promise"):
		return false
	for i in WAIT_FOR_POST:
		if rue.stage==life.Diary.DEPART:
			break
		await _tick(1)
	await _tick(EQUIP_TICKS)
	_report("leaving")
	shared_steps = 0
	return _test(rue.stage==life.Diary.DEPART and life.actors.has(RUE),"see the start of the walk")

func _checkpoint() -> void:
	if not _test(_feet().y<=HILL and shared_steps>60*12 and not rue.wages,"follow, pass and reach the hill"):
		return
	await _button(JOY_BUTTON_START)
	var at:float = scene.world_time.elapsed_seconds()
	await _tick(EQUIP_TICKS)
	_test(scene.world_time.elapsed_seconds()==at,"pause holds the world clock")
	await _button(DOWN)
	await _button(DOWN)
	if not _test(_focus()=="Main menu","leave via the pause menu"):
		return
	await _button(ACT)
	await _tick(FINISH_TICKS)
	# The menu is a new scene. The previous room has been freed.
	_test(_returned() and "Continue Game" in _focus(),
			"saved on the hillside")

func _oven() -> void:
	if not _test(_feet().distance_to(life.Paths.LETTERS)<2. and rue.wages==0 and rue.stage==life.Diary.OUT,
			"overtake the post and reach the oven before the letters"):
		return
	for i in WAIT_FOR_OVEN:
		if rue.stage==life.Diary.VISIT:
			break
		await _tick(1)
	# The world hands over the letters after this frame’s interaction pass.
	# Let the player see the new prompt before asking them to press A.
	await _tick(MENU_TICKS)
	_report("arrival")
	if not _test(rue.wages==1 and life.public_life.letters() and life.actors.has(RUE),"one delivery at the oven"):
		return
	# The compact Talk prompt leaves the name above the selected resident.
	var label:Label3D = scene.town.signs.get(RUE)
	if not _test(scene.hints.bar.is_visible_in_tree() and scene.hints.keycap.text=="A" and scene.hints.text.text=="Talk",
			"controller Talk prompt after delivery"):
		return
	if not _test(scene.town.contact_name==RUE and label and label.is_visible_in_tree() and label.text=="Rue",
			"the courier has the selected name beside Bess before confirming"):
		return
	print("POST oven speakers ",life.actors.rue.npc.position," / ",scene.town.marker("bess"))
	await _button(ACT)
	await _button(DOWN)
	if not _test(scene.town.chatting==RUE and "said I’d" in _focus(),"meet Rue by the oven "+_focus()):
		return
	await _button(ACT)
	_test(_memory().kept and not _memory().promise,"keep the promise through both launches")
	# The stile is behind the oven camera. Walk over and turn with the
	# right stick so the departure must actually pass through the lens.
	if not await _platform():
		return
	for i in WAIT_FOR_POST:
		if rue.stage==life.Diary.STEP:
			break
		await _tick(1)
	await _tick(EQUIP_TICKS)
	_report("boarding")
	_test(rue.stage==life.Diary.STEP and not rue.fares and _in_view(),"see Rue step aboard before paying")
	for i in WAIT_FOR_POST:
		if rue.stage==life.Diary.RETURN:
			break
		await _tick(1)
	await _tick(EQUIP_TICKS)
	_report("homeward")
	_test(rue.riding() and rue.fares==1 and life.stand.cart and life.stand.cart.visible and
			life.actors.has(RUE) and life.actors.rue.seated and _in_view(),"watch the scheduled coach leave Suncrest")

func _platform() -> bool:
	await _tick(MENU_TICKS)
	var stile:Vector2 = life.Paths.STILE
	if not await _to(stile+Vector2.DOWN*PLATFORM.y):
		return false
	if not await _to(stile+PLATFORM+FACE_COACH) or not await _to(stile+PLATFORM):
		return false
	var orbit = scene.orbit
	var wide:float = orbit.desired_distance
	for notch in PLATFORM_ZOOM:
		await _button(JOY_BUTTON_RIGHT_SHOULDER)
	_test(orbit.desired_distance<wide,"zoom past the tree with the right shoulder")
	for step in TURN_LIMIT/BUTTON_TICKS:
		var delta := angle_difference(orbit.yaw,LOOK_LEFT)
		if absf(delta)<LOOK_EPS:
			break
		var fraction := clampf(absf(delta)*TURN_RESPONSE/orbit.STICK_RADIANS_PER_SECOND.x,0.,1.)
		var turn := lerpf(orbit.STICK_DEADZONE,1.,pow(fraction,1./orbit.STICK_CURVE))
		await _axis(JOY_AXIS_RIGHT_X,-signf(delta)*turn)
	await _axis(JOY_AXIS_RIGHT_X,0.)
	await _tick(MENU_TICKS)
	return _test(absf(angle_difference(orbit.yaw,LOOK_LEFT))<LOOK_EPS,"turn to the coach with the right stick")

func _in_view() -> bool:
	if not life.actors.has(life.Plan.DRIVER):
		return false
	var driver = life.actors[life.Plan.DRIVER].npc
	return driver.is_visible_in_tree() and scene.orbit.lens.is_position_in_frustum(driver.global_position+Vector3.UP)
