extends "controller_oak.gd"
## A new guest takes the same stairs as the road tests. Use real buttons
## to return the key, sit for the free roll, stay seated and come back
## after a full restart. No fixture positions, coins or time changes.
const WAIT_TICKS := 60*20
const STAY_SEATED := 60*12
const OUTSIDE_DESK := 1.42
const CHAIR := Vector2(-1.36,.90)
const ORDER := JOY_BUTTON_X
const RIGHT := JOY_BUTTON_DPAD_RIGHT
const NOTICE := 16

func _until(done:Callable,what:String) -> bool:
	for i in WAIT_TICKS:
		if done.call():
			return _test(true,what)
		await _tick(1)
	print("WAIT ",_feet()," seat ",scene.occupied," focus ",_focus()," notice ",scene.hud.toast.text)
	return _test(false,what)

func _visit() -> bool:
	var s = scene.story
	var inn = scene.lodge.Inn
	for key in [BAG,RIGHT,RIGHT]:
		await _button(key)
	if not _test(scene.bag.selected==scene.bag.STARTER and scene.bag._action.disabled,"Cinderbell present and safely stowed in Oak"):
		return false
	await _picture("cinderbell")
	await _button(BACK)
	if not await _downstairs():
		return false
	var approach := Vector2(inn.DESK.x,inn.FOOT+1.)
	if not await _to(approach) or not await _to(Vector2(inn.DESK.x,inn.DESK.z+OUTSIDE_DESK)):
		return false
	await _button(ACT)
	if not _test("Return key" in _focus() and "Orchard Stables" in scene.hud.speech.text,"welcome includes a direction, not a gate"):
		return false
	await _picture("first_meeting")
	await _button(ACT)
	if not _test("Check out of Oak" in _focus() and "breakfast" in scene.hud.speech.text,"check the room and remaining breakfast"):
		return false
	await _picture("return_key")
	await _button(BACK)
	if not _test(scene.hud.panel.visible and "Return key" in _focus() and s.room_key==s.KeyState.CARRIED,"B returns to the desk without giving up the room"):
		return false
	await _button(ACT)
	await _button(ACT)
	if not _test(not scene.hud.panel.visible and s.room_key==s.KeyState.RETURNED and s.Meals.guest_morning(s,scene.world_time),"check out once and retain the roll"):
		return false
	for point in [approach,Vector2(CHAIR.x,approach.y),CHAIR]:
		if not await _to(point):
			return false
	await _button(ACT)
	return await _until(func():return scene.sit_amount==1. and scene.occupied and scene.dining.quote(scene.occupied).y>0,"sit with a valid place at the table")

func _roll() -> bool:
	var s = scene.story
	var kitchen = scene.dining
	var wallet:int = s.coins
	var before:int = s.satiety
	var seat = scene.occupied
	await _button(ORDER)
	if not _test("Breakfast roll" in _focus() and "Free" in _focus(),"order a free roll after checkout"):
		return false
	await _picture("roll_menu")
	await _button(ACT)
	if not await _until(func():return kitchen.code(seat)>0 and kitchen.bar.visible,"wait until Bea serves the bread"):
		return false
	var start := Engine.get_physics_frames()
	var initial:float = scene.model._elapsed_food
	var dip := 0.
	var paid_early := false
	var poses := []
	var remaining:float = 1.
	var roll:Node3D = kitchen.staff.inn.set_piece.settings[seat].bread.get_node("Portion")
	for i in WAIT_TICKS:
		if kitchen.code(seat)==0:
			break
		paid_early = paid_early or s.last_breakfast>0 or s.coins!=wallet or s.satiety>before
		dip = maxf(dip,absf(scene.model._arms[1].rotation.x-scene.model._arms[0].rotation.x))
		remaining = minf(remaining,roll.scale.x)
		if pictures and poses.is_empty() and kitchen.fraction>.28:
			poses.append(i)
			await _picture("breakfast")
		await _tick(1)
	var seconds:float = initial+(Engine.get_physics_frames()-start)/TICK_RATE
	print("ROLL eating %.3f s, arm %.3f rad, portion %.3f, %d → %d units"%[seconds,dip,remaining,before,s.satiety])
	if not _test(absf(seconds-s.Meals.EAT_SECONDS)<.05 and dip>.5 and remaining<.9 and not paid_early,
			"three-bite pose and shrinking food before a single settlement"):
		return false
	await _tick(NOTICE)
	await _picture("after_roll")
	if not _test(s.last_breakfast==scene.world_time.day and not s.Meals.guest_morning(s,scene.world_time) and
			s.satiety>before and s.coins==wallet and not kitchen.bar.visible,"breakfast settled, no payment or second roll"):
		return false
	await _tick(STAY_SEATED)
	if not _test(scene.sitting and scene.occupied==seat and kitchen.code(seat)==0,"still at the same clear place twelve seconds later"):
		return false
	await _button(ORDER)
	if not _test(scene.hud.panel.visible and "soup" in _focus() and not scene.hud.choices[0].disabled,"another valid order without standing"):
		return false
	await _button(BACK)
	if not _test(scene.occupied==seat and s.coins==wallet,"leave the food menu without standing or ordering"):
		return false
	await _button(ACT)
	return await _until(func():return not scene.occupied and not scene.sitting,"A stands up when asked")

func _play(resume:bool) -> void:
	pictures = "--pictures" in OS.get_cmdline_user_args()
	await _solo(resume)
	if failures:
		return
	var s = scene.story
	if resume:
		_test(s.last_breakfast==1 and s.checkout_day==1 and s.room_key==s.KeyState.RETURNED and
				not s.Meals.guest_morning(s,scene.world_time) and s.coins==s.START_COIN and s.arrival.welcomed,
				"Continue has one included roll, key returned, balance intact")
		_test(s.Whistle.included(s) and not s.target() and scene.training.has_starter(),"boarding survives checkout, compass free, personal sword kept")
		return
	if not await _visit() or not await _roll():
		return
	for key in [PAUSE,DOWN,DOWN]:
		await _button(key)
	if not _test(_focus()=="Main menu","save from the Stag"):
		return
	await _button(ACT)
	await _tick(FINISH_TICKS)
	_test(_returned() and "Continue Game" in _focus(),"back at title after breakfast")
