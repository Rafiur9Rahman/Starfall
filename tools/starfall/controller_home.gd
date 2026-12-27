extends "controller_guild.gd"
## Two clean launches using only joypad events. The guide reads the visible
## atlas route and current footing to steer. No position, clock or bag writes.
const Plan := preload("res://room_3d/cottage_plan.gd")
const Deeds := preload("res://room_3d/cottage_book.gd")
const ROW := "Clover Row  ·  Homes"
const HOME := "clover"
const UP := JOY_BUTTON_DPAD_UP
const EDIT := JOY_BUTTON_X
const STORE := JOY_BUTTON_Y
const START := JOY_BUTTON_START
const SIT_TICKS := 85
const NAP_TICKS := 136

func _profile() -> String:
	for dir in ["/Starfall Clover Row playtest","/Starfall Quay Stores playtest"]:
		if OS.get_user_data_dir().replace("\\","/").ends_with(dir):
			return dir
	return "/Oracle Inc"

func _pin_town(site:String) -> bool:
	await _button(MAP)
	var atlas = scene.atlas
	if not _test(atlas.visible and site in atlas.titles,"local atlas lists "+site):
		return false
	for i in atlas.titles.size()+1:
		if atlas.selected>=0 and atlas.titles[atlas.selected]==site:
			break
		await _button(DOWN)
	await _button(ACT)
	await _button(BACK)
	return await _pathto(site)

func _page(name:String) -> bool:
	var sheet = scene.desk.panel
	return _test(sheet.is_open() and sheet.page_name==name,"open "+name+"   ·   "+_focus())

func _select(text:String) -> bool:
	for i in MAX_LIST:
		if text in _focus():
			await _button(ACT)
			return true
		await _button(DOWN)
	return _test(false,"missing option "+text+" on "+scene.desk.panel.page_name+" at "+_focus())

func _leave_house() -> bool:
	var origin:Vector3 = scene.Shops.ORIGINS[HOME]
	if not await _indoor(origin+Plan.ENTRY):
		return false
	if not await _indoor(origin+Plan.EXIT+Vector3.FORWARD*EXIT_GAP):
		return false
	return await _through(HOME)

func _arrange() -> bool:
	await _button(EDIT)
	if not _page("root") or not await _select("Arrange") or not _page("pieces"):
		return false
	await _button(ACT)
	if not _page("edit"):
		return false
	var sheet = scene.desk.panel
	var book = scene.housing.book
	await _button(EDIT)
	await _button(DOWN)
	if not _test(scene.housing.view.ghost.is_visible_in_tree() and not sheet.place_button.disabled,"rotate and move the actual preview "+sheet.status.text):
		return false
	var pose:Transform3D = scene.orbit.lens.transform
	var zoom:float = scene.orbit.desired_distance
	for down in [true,false]:
		var e := InputEventJoypadButton.new()
		e.device = PAD
		e.button_index = JOY_BUTTON_LEFT_SHOULDER
		e.pressed = down
		Input.parse_input_event(e)
		await _tick(BUTTON_TICKS)
		var view = scene.housing.view
		var eye = scene.orbit.lens
		if not _test(sheet.page.visible!=down and view.ghost.visible and view.overview and
				view.overview.current==down and eye.current!=down and
				scene.orbit.desired_distance==zoom and eye.transform==pose,"hold and release LB to see the room"):
			return false
	await _button(BACK)
	if not _test(book.records.host.layout==Plan.FIRST,"B abandons the preview"):
		return false
	await _button(ACT)
	await _button(EDIT)
	await _button(DOWN)
	await _button(ACT)
	if not _test(book.records.host.layout.rush==[-9,5,2],"place on the new square"):
		return false
	await _button(ACT)
	await _button(STORE)
	if not _test(not book.records.host.layout.has("rush"),"store the chair"):
		return false
	if not await _select("Undo"):
		return false
	if not _test(book.records.host.layout.rush==[-9,5,2],"undo returns the moved chair"):
		return false
	if not await _select("fern") or not _page("quote"):
		return false
	var balance:int = scene.story.coins
	await _button(ACT)
	if not _test("fern" in book.records.host.pieces and scene.story.coins==balance-Plan.PIECES.fern.price,"buy one fern into storage"):
		return false
	if not await _select("fern") or not _page("edit"):
		return false
	await _button(ACT)
	await _button(BACK)
	await _button(BACK)
	return _test(not sheet.is_open() and book.records.host.layout.has("fern"),"unpack fern, close book")

func _rest() -> bool:
	var origin:Vector3 = scene.Shops.ORIGINS[HOME]
	for p in [Vector3(0,0,-1.23),Vector3(-3.72,0,-1.23)]:
		if not await _indoor(origin+p):
			return false
	var before:int = scene.story.rest
	await _button(ACT)
	await _tick(NAP_TICKS)
	if not _test(scene.rest_left>0 and scene.story.rest>before and not scene.story.checkout_due,"home sleep restores rest without charging the lodge"):
		return false
	await _button(ACT)
	if not _test(scene.rest_left==0 and scene._free(scene.actor.position),"wake on a clear bedside"):
		return false
	return await _indoor(origin+Vector3(0,0,-1.23))

func _checkpoint_home() -> void:
	for key in [START,DOWN,DOWN]:
		await _button(key)
	if not _test(_focus()=="Main menu","pause and save at home"):
		return
	await _button(ACT)
	await _tick(FINISH_TICKS)
	_test(current_scene!=null and not current_scene._solo_running and "Continue Saved Game" in _focus(),"second process can continue")

func _play(resume:bool) -> void:
	await _solo(resume)
	if failures:
		return
	var book = scene.housing.book
	var origin:Vector3 = scene.Shops.ORIGINS[HOME]
	if resume:
		if not _test(scene.shop_id==HOME and book.records.host.layout.rush==[-9,5,2] and book.records.host.layout.has("fern") and scene._free(scene.actor.position),"restore the real furnished interior"):
			return
		await _button(EDIT)
		if not _page("root") or not await _select("Buy this home") or not _page("quote"):
			return
		var before:int = scene.story.coins
		await _button(ACT)
		if not _test(not book.records.host.until and scene.story.coins==before-(Deeds.PRICE-Deeds.RENT),"pay only the remaining balance"):
			return
		await _button(BACK)
		if not await _indoor(origin+Vector3(0,0,3.5)) or not await _indoor(origin+Vector3(-1.53,0,3.32)):
			return
		await _button(ACT)
		await _tick(SIT_TICKS)
		if not _test(scene.occupied!=null and scene.sit_amount==1.,"sit in a real dining chair"):
			return
		await _button(ACT)
		await _tick(SIT_TICKS)
		if not _test(scene.occupied==null,"stand again") or not await _indoor(origin+Vector3(0,0,3.41)):
			return
		if await _leave_house():
			_test(scene.outside and scene.story.room_key==scene.lodge.KEY.RETURNED,"walk out with lodge rules intact")
		return
	if not await _inn() or not await _pin_town(ROW):
		return
	var money:int = scene.story.coins
	var zoom:float = scene.orbit.desired_distance
	await _button(ACT)
	if not _page("root") or not await _select("Rent") or not _page("quote"):
		return
	await _button(BACK)
	if not _test(scene.story.coins==money and not book.tenants,"B never charges the lease"):
		return
	await _button(ACT)
	await _button(ACT)
	if not _test(scene.story.coins==money-Deeds.RENT and book.tenants.get(HOME)=="host","pay once for a private cottage"):
		return
	if not await _through(HOME) or not await _arrange() or not await _rest() or not await _leave_house():
		return
	if not _test(is_equal_approx(scene.orbit.desired_distance,zoom),"leave at the original street zoom"):
		return
	await _tick(EQUIP_TICKS)
	if not await _through(HOME):
		return
	await _checkpoint_home()
