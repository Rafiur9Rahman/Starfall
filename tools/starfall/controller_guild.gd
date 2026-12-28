extends "controller_post.gd"
## Real title-to-oven playthrough in an isolated profile. No teleports or
## clock edits. The second process must resume the same tin near the hill.
const Tin := preload("res://room_3d/blue_tin.gd")
const LOBBY := "Guild Hall"
const EXIT_GAP := 1.45
const COUNTER_GAP := 1.56
const MAX_LIST := 20
const NEXT := JOY_BUTTON_RIGHT_SHOULDER
const PREV := JOY_BUTTON_LEFT_SHOULDER
const BACK := JOY_BUTTON_B
const MAP := JOY_BUTTON_BACK
const BAG := JOY_BUTTON_Y

func _profile() -> String:
	if OS.get_user_data_dir().replace("\\","/").ends_with("/Starfall Eight Guilds playtest"):
		return "/Starfall Eight Guilds playtest"
	return "/Oracle Inc"

func _play(resume:bool) -> void:
	await _solo(resume)
	if failures:
		return
	life = scene.living
	rue = life.table.people.rue
	var tin:Tin = scene.story.order.tin
	if resume:
		if not _test(scene.outside and absf(_feet().y-HILL)<1. and tin.carrying(),"reopen with the tin on the hill"):
			return
		if not await _card():
			return
	else:
		if not await _inn() or not await _hall() or not await _collect():
			return
	if not _test(scene.atlas.routes.label==Tin.OVEN,"oven trail for the carrier"):
		return
	if not await _follow(true,resume):
		return
	if resume:
		await _hand_in(tin)
	else:
		await _save_walk()

func _pathto(site:String) -> bool:
	if not _test(scene.atlas.routes.label==site,"follow the right pin to "+site):
		return false
	var path:PackedVector2Array = scene.atlas.routes.path.duplicate()
	if not _test(path.size()>1,"found the marked street to "+site):
		return false
	for i in range(1,path.size()):
		var point := path[i]
		for step in WALK_TO_POINT/GUIDE_TICKS:
			if _feet().distance_to(point)<CELL_REACHED:
				break
			_steer(_feet().direction_to(point).rotated(scene.orbit.yaw))
			await _tick(GUIDE_TICKS)
		if not _test(_feet().distance_to(point)<CELL_REACHED,"street to "+site+" at "+str(_feet())+" toward "+str(point)):
			await _stop()
			return false
	await _stop()
	return await _to(path[-1])

func _through(key:String) -> bool:
	var was_outside:bool = scene.outside
	if not _test(scene.public_entrance(scene)==key,"door at "+str(_feet())+" for "+key+" "+scene.hints.text.text):
		return false
	await _button(ACT)
	await _tick(EQUIP_TICKS)
	if not _test(scene.portal.opening and scene.outside==was_outside,"latch opens without crossing"):
		return false
	var direction := Vector2(0.,-scene.portal.normal.z)
	for i in WALK_TO_POINT:
		if scene.outside!=was_outside:
			break
		_steer(direction.rotated(scene.orbit.yaw))
		await _tick(1)
	await _stop()
	return _test(scene.outside!=was_outside,"walk through "+key)

func _indoor(point:Vector3) -> bool:
	return await _to(Vector2(point.x,point.z))

func _hall() -> bool:
	await _button(MAP)
	var map = scene.atlas
	for step in MAX_LIST:
		if map.selected>=0 and map.titles[map.selected]==LOBBY:
			break
		await _button(DOWN)
	await _button(ACT)
	await _button(BACK)
	if not await _pathto(LOBBY) or not await _through("guild"):
		return false
	var guild = scene.guild
	var counter:Vector3 = guild.ORIGIN+guild.DESK+Vector3.BACK*COUNTER_GAP
	var letter:Vector3 = guild.ORIGIN+guild.BOARD+Vector3.BACK*COUNTER_GAP
	if not await _indoor(counter):
		return false
	await _button(ACT)
	await _button(ACT)
	if not _test(scene.story.order.member,"register with Nell"):
		return false
	if not await _indoor(letter):
		return false
	await _button(ACT)
	if not await _sign_board():
		return false
	for p in [counter,guild.ORIGIN+guild.DOOR+Vector3.FORWARD*EXIT_GAP]:
		if not await _indoor(p):
			return false
	return await _through("guild")

func _sign_board() -> bool:
	await _button(NEXT)
	if not _test(scene.hud.papers.visible and scene.hud.papers.letter.active,"read the featured letter"):
		return false
	await _button(ACT)
	return _test(scene.story.order.tin.destination()==Tin.QUILL,"reserve at the hall")

func _collect() -> bool:
	if not await _pathto(Tin.QUILL) or not await _through("quill"):
		return false
	var origin:Vector3 = scene.Shops.ORIGINS.quill
	if not await _indoor(origin+scene.Shops.DESK+Vector3.BACK*COUNTER_GAP):
		return false
	await _button(ACT)
	if not _test(scene.town.chatting=="scribe","ask Orin at Ink & Quill"):
		return false
	await _button(ACT)
	if not _test(scene.story.order.tin.carrying(),"take the only tin"):
		return false
	if not await _indoor(origin+scene.Shops.EXIT+Vector3.FORWARD*EXIT_GAP):
		return false
	return await _through("quill")

func _save_walk() -> void:
	if not _test(_feet().y<=HILL and scene.story.order.tin.carrying(),"reach the hill on foot with the tin"):
		return
	await _button(JOY_BUTTON_START)
	await _button(DOWN)
	await _button(DOWN)
	if not _test(_focus()=="Main menu","save via the pause menu"):
		return
	await _button(ACT)
	await _tick(FINISH_TICKS)
	_test(_returned() and "Continue Game" in _focus(),"saved in transit")

func _open_guild_card() -> bool:
	await _button(BAG)
	await _button(PREV)
	if not _test(scene.bag.tab==scene.bag.Tab.WHISTLE,"whistle still available after joining the guild"):
		return false
	await _button(PREV)
	return _test(scene.bag.tab==scene.bag.Tab.GUILD,"LB reaches guild card from Whistle")

func _card() -> bool:
	if not await _open_guild_card():
		return false
	await _button(DOWN)
	if not _test(_focus()=="Mark "+Tin.OVEN,"card offers the onward leg "+_focus()):
		return false
	await _button(ACT)
	await _tick(MENU_TICKS)
	return _test(not scene.bag.is_open(),"pin the oven from the guild card")

func _hand_in(tin:Tin) -> void:
	if not await _to(scene.town.Layout.Suncrest.COURT+Vector2(.48,0.)):
		return
	await _button(ACT)
	if not _test(scene.town.chatting=="bess","find Bess beside the oven "+scene.town.chatting):
		return
	var balance:int = scene.story.coins
	await _button(ACT)
	_test(tin.paid and tin.stage==Tin.Stage.RETURNED and scene.story.coins==balance+Tin.REWARD,"paid exactly one Gold at the oven")
	_test(not scene.story.flour.carrying(),"the return flour job stays optional")
