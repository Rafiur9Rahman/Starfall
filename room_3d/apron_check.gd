extends "res://room_3d/town_check.gd"
const Cloth := Story.Apron
const Evening := Story.Evening
const Market := preload("res://room_3d/party_market.gd")
const Spot := preload("res://room_3d/lodging.gd")
const TINT := "honey"
const THREAD := "wick"
const AT_TABLE := Spot.SERVING_POINT
const PATCHES := len(Cloth.IDS)
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(12)
	room.lodge.place(room,room.story,AT_TABLE)
	room.actor.position = AT_TABLE
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = .28
	room.orbit._frame(1.0)
	await frames(7)
	_rules()
	var book = room.hud.cloth
	var story = room.story
	verify(room.lodge.target(room,story)=="breakfast","reach the cloth on foot")
	room.world_time.seconds = 8*room.WorldTime.HOUR_SECONDS
	story.room_key = Story.KeyState.CARRIED
	var balance: int = story.coins
	story.satiety = 0
	await press(KEY_E)
	await press(KEY_1)
	verify(story.coins==balance and Story.Meals.percent(story)==25,"free roll restores a quarter")
	story.satiety = Story.Meals.CAP
	verify(room.lodge.answer(story,"breakfast","eat")=="" and story.satiety==Story.Meals.CAP,"cannot eat past full")
	await _open()
	await pad(JOY_BUTTON_A)
	verify(book.visible and story.apron.mine.is_empty(),"reading an unearned note changes nothing")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	verify(book.selected==3,"two-axis selection")
	await pad(JOY_BUTTON_B)
	verify(not room.hud.panel.visible and room.lodge.focus=="","close with controller")
	_finish(story)
	room._refresh()
	for i in PATCHES:
		await _open()
		verify(book.selected==i and book._ready_to_sew(),"first available patch "+Cloth.IDS[i])
		if capture and i in [0,2,3]:
			await shot("square"+str(i))
		if i==1:
			await _click(book.ACTION.get_center())
		elif i==2:
			await press(KEY_ENTER)
		else:
			await pad(JOY_BUTTON_A)
		verify(not book.visible and story.apron.mine.size()==i+1 and room.lodge.house.runner.squares[Cloth.IDS[i]].visible,"sewn into the real cloth "+Cloth.IDS[i])
		verify(story._valid(story.snapshot()),"persistent personal square "+Cloth.IDS[i])
		var current := Story.new()
		verify(current.restore(temp_path)=="" and current.apron.mine==story.apron.mine and current.apron.patches==story.apron.patches,"load after sewing "+Cloth.IDS[i])
	verify(room.lodge.house.runner.fringe.visible and "wedding" in room.lodge.page(story,"desk").line,"keeper remembers the finished cloth")
	await _open()
	await press(KEY_4)
	verify(not book._ready_to_sew() and book.selected==3,"reread finished notes")
	verify(book.monogram()==String(room.look.name).left(1).to_upper(),"embroider the local player's initial")
	if capture:
		await shot("whole")
	await _click(book.CLOSE.get_center())
	await frames(8)
	verify(not book.visible and not room.hud.panel.visible,"close by mouse")
	await _open()
	await pad(JOY_BUTTON_Y)
	verify(not book.visible and not room.hud.panel.visible and room.bag.is_open() and room.lodge.focus=="","Y switches to one bag, without a second open conversation")
	await pad(JOY_BUTTON_B)
	verify(not room.bag.is_open() and not room.hud.panel.visible,"B returns to the table")
	if capture:
		var lens: Camera3D = room.orbit.lens
		room.actor.position = AT_TABLE+Vector3.RIGHT*1.58
		room.orbit.set_process(false)
		await frames(7)
		lens.position = Vector3(-.92,1.86,3.)
		lens.look_at(room.lodge.Inn.DINING+Vector3(0,1.,1.17))
		room.hud.hide()
		room.hints.hide()
		await shot("runner")
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("APRON failures: ",errors)
	get_tree().quit(int(errors>0))

func _open() -> void:
	await press(KEY_E)
	verify(room.lodge.focus=="breakfast","open the breakfast note")
	await press(KEY_1)
	await frames(3)
	verify(room.hud.cloth.visible and room.hud.panel.visible and not room.hud.replies.visible,"unfold without closing the conversation")

func pad(key: JoyButton) -> void:
	await pad_button(key,true)
	await pad_button(key,false)

func _click(point: Vector2) -> void:
	var at: Vector2 = room.hud.cloth.get_global_transform_with_canvas()*point
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		click.global_position = at
		get_viewport().push_input(click,true)
		await frames(2)

func _finish(s) -> void:
	s.evening.choose(s,Evening.ADVENTURER)
	s.act("bridge",Evening.LIGHT)
	s.act("registrar",Evening.REPORT)
	s.evening.choose(s,Evening.TRAY)
	s.bag.apple = 1
	s.act("oven","make")
	room.lodge.answer(s,"breakfast",Evening.SERVE)
	s.act("mara","gift")
	s.act("board","notice")
	s.act("toma","witness")
	s.act("mara","open")
	s.act("stall","buy")
	s.act("toma","deliver")
	s.act("nico",Story.Ward.MEET)
	s.act("wheel",Story.Ward.CHART)
	s.act("nico","ferry")
	verify(s._valid(s.snapshot()) and Cloth.IDS.all(func(id):return Cloth.earned(s,id)),"earn each thread from the right story")

func _rules() -> void:
	var host := Market.new()
	var guest := Market.new()
	verify(host.apron.stitch(host,Cloth.SEW+TINT)=="" and host.apron.stitch(host,"sew:unknown")=="","no phantom squares")
	_finish(guest)
	var prior := guest.snapshot()
	prior.version = 15
	prior.erase("apron")
	Story.upgrade(prior)
	verify(guest._valid(prior) and prior.apron.mine.is_empty() and Cloth.earned(prior,THREAD),"previous quests count after migration")
	verify(room.lodge.answer(guest,"desk",Cloth.SEW+TINT)=="","only stitch at the table")
	verify(guest.apron.stitch(guest,Cloth.SEW+TINT)!="" and not guest.apron.stitch(guest,Cloth.SEW+TINT),"one square per person per story")
	host.copy_town(guest)
	verify(host.apron.patches==[TINT] and not host.apron.mine and not host.apron.stitch(host,Cloth.SEW+TINT),"late arrivals see fabric without a false letter")
	_finish(host)
	var left := host.coins
	verify("initials" in host.apron.stitch(host,Cloth.SEW+TINT) and host.apron.patches.size()==1 and host.coins==left,"second person can add their own stitches")
	var bad := host.snapshot()
	bad.apron.patches.clear()
	verify(not host._valid(bad),"private credit cannot exceed public cloth")
	bad = host.snapshot()
	bad.apron.patches.append(TINT)
	verify(not host._valid(bad),"reject duplicate stitches")
	bad = host.snapshot()
	bad.apron.patches = [4]
	verify(not host._valid(bad),"reject bad patch ids")
	bad = Market.new().snapshot()
	bad.apron = {patches=[THREAD],mine=[THREAD]}
	verify(not host._valid(bad),"reject letter without work")
