extends "controller_guild.gd"
## Play the starter gathering request on a fresh slot. No inventory, time
## or position writes. Only a real cooldown can make the second sprig ready.
const JOB := "ward"
const HERB := "lavender"
const PAYMENT := 52
const RIGHT := JOY_BUTTON_DPAD_RIGHT

func _select_row(key:String) -> bool:
	var desk = scene.hud.papers.desk
	for i in desk.rows.size():
		if desk.offer().key==key:
			return true
		await _button(DOWN)
	return _test(false,"Missing desk row "+key)

func _sign_board() -> bool:
	await _button(BAG)
	if not await _select_row(JOB):
		return false
	await _button(ACT)
	if not _test(scene.story.order.book.work==JOB,"choose the hospital request"):
		return false
	await _button(ACT)
	await _button(BAG)
	await _button(JOY_BUTTON_X)
	return _test(scene.atlas.routes.label=="Lavender","mark the actual lavender patch")

func _play(resume:bool) -> void:
	await _solo(resume)
	if failures:
		return
	if resume:
		var saved = scene.story
		var ledger = saved.order.book
		var day:int = scene.world_time.day
		_test(not ledger.work and not saved.bag.has(HERB) and ledger.totals.get("orders")==1,"one saved order, no duplicate supplies")
		_test(ledger.served("Starfall",day) and ledger.eaten.get("Starfall")==day,"town supper open and personal bowl already claimed")
		_test(saved.order.Records.Standing.seals(saved.order)==2,"first two seals survive restart")
		return
	if not await _inn() or not await _hall():
		return
	var story = scene.story
	var book = story.order.book
	var purse:int = story.coins
	if not await _pathto("Lavender"):
		return
	if not _test(scene.forage.nearest(scene)==HERB,"the trail ends within reach at "+str(_feet())):
		return
	for i in 2:
		if i:
			while Time.get_ticks_msec()<scene.gather_until_ms.get(HERB,0):
				await _tick(1)
			await _tick(MENU_TICKS)
		await _button(ACT)
		if not _test(story.bag.get(HERB,0)==i+1,"pick sprig "+str(i+1)+" at "+str(_feet())):
			return
	if not await _open_guild_card():
		return
	await _button(DOWN)
	await _button(RIGHT)
	if not _test(_focus()=="Mark "+LOBBY,"card offers return route, selected "+_focus()):
		return
	await _button(ACT)
	await _tick(MENU_TICKS)
	if not await _pathto(LOBBY) or not await _through("guild"):
		return
	var guild = scene.guild
	if not await _indoor(guild.ORIGIN+guild.DESK+Vector3.BACK*COUNTER_GAP):
		return
	if not await _indoor(guild.ORIGIN+guild.BOARD+Vector3.BACK*COUNTER_GAP):
		return
	await _button(ACT)
	await _button(BAG)
	await _button(ACT)
	if not _test(book.work==JOB and story.coins==purse,"review before handing in"):
		return
	await _button(ACT)
	if not _test(not book.work and not story.bag.has(HERB) and story.coins==purse+PAYMENT,"two sprigs for five silver and two copper"):
		return
	var before:int = story.satiety
	await _button(ACT)
	await _button(BAG)
	if not await _select_row("supper"):
		return
	await _button(ACT)
	_test(story.satiety>before and book.eaten.has("Starfall"),"finish with hot stew")
