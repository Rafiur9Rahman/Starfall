extends "controller_guild.gd"
## Real pad events only, from the opening menu to a second town.
## No time changes, position writes, gifts or NPC instructions.
const GAP := 2.35
const RETURN_TO_PACE := 3.3
const CATCH_UP := 4.8
const DEPARTURE := "Rue’s departure"

func _sign_board() -> bool:
	await _button(BAG)
	var desk = scene.hud.papers.desk
	if not _test(desk.active and desk.tab==0,"Guild desk shortcut on capital board"):
		return false
	await _button(NEXT)
	if not _test(desk.offer().key==RUE,"select the walk"):
		return false
	await _button(ACT)
	if not _test(scene.story.order.book.escort.who==RUE,"sign without moving the courier"):
		return false
	await _button(ACT)
	await _button(BAG)
	await _button(NEXT)
	await _button(JOY_BUTTON_X)
	return _test(scene.atlas.routes.label==DEPARTURE,"mark the real departure from the board")

func _play(resume:bool) -> void:
	await _solo(resume)
	if failures:
		return
	life = scene.living
	rue = life.table.people.rue
	var s = scene.story
	var watch = s.order.book.escort
	if not resume:
		if not await _inn() or not await _hall() or not await _follow(false,false):
			return
		if not _test(life.actors.has(RUE) and rue.stage==life.Diary.WORK,"meet before the mail run"):
			return
		for i in WAIT_FOR_POST:
			if rue.stage==life.Diary.DEPART:
				break
			await _tick(1)
		if not _test(rue.stage==life.Diary.DEPART,"wait for departure"):
			return
	else:
		if not _test(scene.outside and watch.who==RUE and watch.complete() and not watch.ready and
				absf(_feet().y-HILL)<1.,"same escort, distance and position after a real restart"):
			return
		await _tick(ARRIVAL_TICKS)
	var balance:int = s.coins
	if not await _alongside(resume):
		return
	if not resume:
		if not _test(watch.complete() and not watch.ready and s.coins==balance,"earned distance, still awaiting arrival"):
			return
		await _checkpoint()
		return
	if not _test(s.coins==balance and watch.ready and rue.wages==1,"arrival witnessed in the same shift"):
		return
	if not await _to(scene.town.Posts.STEP):
		return
	await _button(ACT)
	await _button(BAG)
	await _button(NEXT)
	var desk = scene.hud.papers.desk
	if not _test(desk.active and desk.offer().label=="Collect fee","Suncrest accepts a Starfall escort"):
		return
	await _button(ACT)
	if not _test(s.coins==balance+watch.PAY.rue and not watch.who and s.order.Records.Standing.grade(s.order)==1,"one payment and Rank E"):
		return
	await _button(ACT)
	await _button(BAG)
	await _button(PREV)
	_test(desk.tab==4 and desk.offer().section=="Suncrest","Suncrest Underways dispatch")
	await _button(PREV)
	_test(desk.offer().seal==1 and desk.rows.size()==3,"promotion and receipt at destination")
	await _button(DOWN)
	await _button(DOWN)
	_test(desk.offer().title==watch.title(RUE) and not desk.offer().action,"read the paid receipt")
	await _button(BACK)
	await _button(BACK)

func _run_button(down:bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = PAD
	event.button_index = BACK
	event.pressed = down
	Input.parse_input_event(event)

func _alongside(resume:bool) -> bool:
	var max_gap:float = scene.story.order.book.escort.WALK_RADIUS
	var peak := 0.
	var run := false
	shared_steps = 0
	var before := _feet()
	for i in WALK_LIMIT/GUIDE_TICKS:
		if (resume and rue.stage==life.Diary.VISIT) or (not resume and _feet().y<=HILL):
			break
		if not life.actors.has(RUE):
			_report("lost sight")
			return _test(false,"courier left view")
		var here:Vector3 = life.actors.rue.npc.position
		var gap := Vector2(here.x,here.z)-_feet()
		var distance := gap.length()
		if distance>CATCH_UP and not run:
			run = true
			_run_button(true)
		elif distance<RETURN_TO_PACE and run:
			run = false
			_run_button(false)
		_steer(gap.normalized().rotated(scene.orbit.yaw) if distance>GAP else Vector2.ZERO)
		await _tick(GUIDE_TICKS)
		metres += before.distance_to(_feet())
		before = _feet()
		peak = maxf(peak,distance)
		if distance<=max_gap:
			shared_steps += GUIDE_TICKS
		nearest = minf(nearest,distance)
		if distance>max_gap*2:
			break
	if run:
		_run_button(false)
	await _stop()
	_report("guard")
	return _test(peak<=max_gap,"on the same road, maximum separation %.2f m"%peak)
