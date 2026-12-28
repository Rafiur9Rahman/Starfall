extends "controller_oak.gd"
## A long visit on foot. The detour, pin changes, snack and meal use pad
## events only. No fixtures for the clock, position, wallet or inventory.
const RETURN_PIN := "Sleeping Stag"
const DETOUR_METRES := 250.
const METRES_TO_HOME := 850.
const LOOK_AROUND := 60*90
var warnings := {}

func _watch_food() -> void:
	var toast = scene.hud.toast
	if not toast.visible or not "Honey biscuit" in toast.text or not "+27%" in toast.text:
		return
	var band := 30 if _stamp_fare()>25. else 25
	if not warnings.has(band):
		warnings[band] = scene.atlas.routes.label
		print("OUTING  hour %.3f  fullness %.2f  at "%[scene.world_time.hour(),_stamp_fare()],
				_feet(),"  pin ",warnings[band],"  prompt ",toast.text)

func _mark_home() -> bool:
	var atlas = scene.atlas
	for key in [MAP,PREV,PREV,JOY_BUTTON_Y,DOWN,ACT]:
		await _button(key)
	if not _test(atlas.visible and atlas.routes.label==RETURN_PIN and
			_feet().distance_to(atlas.places[RETURN_PIN])>METRES_TO_HOME,"pin the inn over 850 m away"):
		return false
	await _button(BACK)
	return true

func _wander() -> bool:
	if not await _mark_home():
		return false
	var lane:PackedVector2Array = scene.atlas.routes.path.duplicate()
	var walked := 0.
	var bend := PackedVector2Array([lane[0]])
	for i in range(1,lane.size()):
		if walked+lane[i].distance_to(lane[i-1])>=DETOUR_METRES:
			bend.append(lane[i-1].move_toward(lane[i],DETOUR_METRES-walked))
			break
		walked += lane[i].distance_to(lane[i-1])
		bend.append(lane[i])
	if not await _travel(bend,"detour along Pier Walk",false) or not await _to_tideglass():
		return false
	if not await _mark_home():
		return false
	for i in LOOK_AROUND:
		if warnings.has(25):
			break
		await _tick(1)
	if not _test(warnings.get(30,"")!="" and warnings.get(25)==RETURN_PIN and scene.atlas.routes.label==RETURN_PIN,
			"two biscuit prompts through real drain with a chosen trail "+str(warnings)):
		return false
	if not _test(not scene.story.Meals.can_run(scene.story,false),"sprint limited on foot before eating"):
		return false
	await _picture("pinned_biscuit")
	var atlas = scene.atlas
	await _button(MAP)
	await _button(SEARCH)
	if not _test("Harbour chowder" in atlas.food_note and atlas.routes.label==RETURN_PIN,
			"preview Lighthouse Kitchen with the Stag still pinned"):
		return false
	await _picture("pinned_food")
	await _button(SEARCH)
	if not _test("Pick " in atlas.food_note and atlas.routes.label==RETURN_PIN,"fruit preview leaves the inn route alone"):
		return false
	await _button(BACK)
	var s = scene.story
	var balance:int = s.coins
	await _button(BAG)
	if not _test(scene.bag.is_open() and scene.bag.selected=="biscuit","find the suggested snack"):
		return false
	await _button(ACT)
	if not _test("27%" in _focus(),"inspect biscuit before eating"):
		return false
	var before := _stamp_fare()
	await _button(ACT)
	await _button(BACK)
	return _test(absf(_stamp_fare()-before-27.)<.2 and not s.bag.has("biscuit") and s.coins==balance and
			s.Meals.can_run(s,false) and atlas.routes.label==RETURN_PIN,"one biscuit restores sprint, no Coin or route change")

func _play(_resume:bool) -> void:
	pictures = "--pictures" in OS.get_cmdline_user_args()
	on_foot = true
	await _solo(false)
	if failures or not await _inn() or not await _to_tideglass():
		return
	physics_frame.connect(_watch_food)
	var ok := await _wander()
	physics_frame.disconnect(_watch_food)
	if not ok or not await _meal():
		return
	_test(scene.story.coins==scene.story.START_COIN-scene.story.Money.SILVER and not scene.story.bag.has("biscuit"),
			"detour to Lighthouse Kitchen complete with one paid meal and the snack consumed")
