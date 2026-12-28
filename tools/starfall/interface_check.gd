extends "welcome_check.gd"
## Enter through the shipped title and origin. Stage only the camera,
## arrival marks, time and extreme values, then use the real input paths.
## Captures are optional. No OS mouse or physical gamepad is required.
const DESK_MARK := Vector3(-4.26,0,2.50)
const MARKET_MARK := Vector3(9.60,0,-2.57)
const STAND_BACK := 6.6
const SETTLE := 9
const EDGE_ERROR := 9.
const METRICS := {
	"left":Rect2(20,636,296,62),
	"right":Rect2(1012,628,248,70),
	"speech":Rect2(262,62,636,82),
	"replies":Rect2(431,440,298,153)
}
var hud
var inn
var money
var capture := false

func _play(resume:bool) -> void:
	options = OS.get_cmdline_user_args()
	capture = SCREEN in options and DisplayServer.get_name()!="headless"
	settings = root.get_node("Settings")
	await _readability()
	if failures:
		return
	await _solo(resume)
	if failures:
		return
	hud = scene.hud
	inn = scene.lodge
	money = scene.Story.Money
	await _shot("bedroom")
	_test(scene.story.room_key==inn.KEY.CARRIED and not inn.house.keys[0].visible,"already carrying Oak key")
	inn.place(scene,scene.story,DESK_MARK)
	_view(.63,.25)
	scene.welcomed = true
	await _reception()
	if not failures:
		await _rooms()
	if not failures:
		await _street()
	if not failures:
		await _extremes()
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	for i in 12:
		await process_frame
		if capture:
			OS.delay_msec(16)
	print("INTERFACE failures: ",failures)

func _readability() -> void:
	await _button(ACT)
	menu = scene.menu
	for i in 3:
		await _button(DOWN)
	await _button(ACT)
	if not _test(menu._page==menu.Page.SETTINGS,"settings from fresh menu"):
		return
	for i in 4:
		await _button(DOWN)
	if not _test(_focused(menu._motion),"preserve motion control"):
		return
	await _button(RIGHT)
	if not _test(_focused(menu._coop_look),"preserve co-op look"):
		return
	await _button(RIGHT)
	await _button(ACT)
	if not _test(menu._page==menu.Page.INTERFACE and _focused(menu._sizes[1]),"open Interface at 100 percent"):
		return
	await _button(RIGHT)
	await _button(RIGHT)
	await _button(ACT)
	await _keyboard(KEY_DOWN)
	await _keyboard(KEY_ENTER)
	await _shot("reading")
	var local := ConfigFile.new()
	_test(_focused(menu._contrast_button) and is_equal_approx(root.content_scale_factor,LARGE)
			and settings.high_contrast and local.load(settings.PATH)==OK
			and local.get_value("accessibility","high_contrast",false)
			and is_equal_approx(local.get_value("display","interface_scale",1.),LARGE),"larger size and contrast saved locally")
	_test(root.get_visible_rect().encloses(menu._column.get_global_rect()),"reading controls fit enlarged")
	await _button(BACK)
	await _tick(SETTLE)
	_test(_focused(menu._interface) and root.get_visible_rect().encloses(menu._column.get_global_rect()),
			"return to the same enlarged settings")
	await _button(ACT)
	await _tick(SETTLE)
	await _mouse(menu._contrast_button)
	await _mouse(menu._sizes[1])
	await _keyboard(KEY_ESCAPE)
	_test(not settings.high_contrast and root.content_scale_factor==1. and _focused(menu._interface),
			"mouse restores default size and contrast")
	await _button(BACK)
	_test(_at_home() and _no_save(),"no identity or slot after reading settings")
	await _fresh()

func _view(yaw:float,pitch:float) -> void:
	scene.orbit.yaw = yaw
	scene.orbit.pitch = pitch
	scene.orbit.distance = STAND_BACK
	scene.orbit.desired_distance = STAND_BACK
	scene.orbit._frame(1.)
	hud.toast_time = 0.
	scene.update_prompts()

func _shot(label:String) -> void:
	await _tick(SETTLE)
	if capture:
		_photo(label)

func _contains(frame:Rect2,control:Control) -> bool:
	var bounds := control.get_global_rect()
	return frame.grow(1.).encloses(bounds) and (
			not control is Label or control.get_visible_line_count()==control.get_line_count())

func _corners(label:String) -> void:
	var view := root.get_visible_rect()
	var left:Rect2 = hud.top.get_global_rect()
	var right:Rect2 = hud.wallet.get_global_rect()
	print("CORNER ",label," ",left," ",right)
	_test(hud.top.is_visible_in_tree() and hud.wallet.is_visible_in_tree() and view.encloses(left)
			and view.encloses(right) and not left.intersects(right)
			and minf(left.position.y,right.position.y)>view.size.y*.6,label+" distinct lower panels")
	var clear := true
	for control:Control in [hud.location,hud.goal,hud.compass,hud.distance]:
		if control.visible:
			clear = clear and _contains(left,control)
	_test(clear and hud.location.visible and hud.goal.visible,label+" direction and distance")
	clear = true
	for control:Control in [hud.weather_icon,hud.clock_label,hud.day_label,hud.coin_icon,hud.balance,hud.food]:
		clear = clear and control.is_visible_in_tree() and _contains(right,control)
	_test(clear and hud.balance.text==money.wallet(scene.story.coins),label+" clock, weather, day, wallet and needs")
	if hud.minimap.visible:
		var dial:Rect2 = hud.minimap.get_global_rect()
		_test(view.encloses(dial) and not dial.intersects(left) and dial.end.y<=left.position.y,
				label+" map grouped with directions")
	var hint:Control = scene.hints.bar
	if hint.is_visible_in_tree():
		var area := hint.get_global_rect()
		_test(view.encloses(area) and not area.intersects(left) and not area.intersects(right)
				and not (hud.minimap.visible and area.intersects(hud.minimap.get_global_rect())),label+" clear action hint")

func _conversation(label:String,overhead:=false) -> void:
	_corners(label)
	var view := root.get_visible_rect()
	var bubble = hud.hearth.bubble
	var card:Rect2 = bubble.get_global_rect()
	var badge:Rect2 = bubble._badge.get_global_rect()
	var full := card.merge(badge)
	var replies:Rect2 = hud.panel.get_global_rect()
	var point:Vector2 = bubble.global_position+bubble._tip
	print("DIALOGUE ",label," ",card," tab ",badge," sheet ",hud.answers.sheet.get_global_rect()," tip ",point)
	_test(bubble.is_visible_in_tree() and hud.panel.visible and view.encloses(full) and view.encloses(replies)
			and card.encloses(hud.speech.get_global_rect()) and not replies.intersects(full),label+" complete speech and choices")
	for corner:Control in [hud.top,hud.wallet]:
		_test(not replies.intersects(corner.get_global_rect()) and not full.intersects(corner.get_global_rect()),
				label+" unobstructed "+("directions" if corner==hud.top else "balance"))
	var lens:Camera3D = scene.orbit.lens
	for actor:Node3D in [hud.hearth._speaker(scene),scene.actor]:
		if not is_instance_valid(actor):
			continue
		var head:Vector3 = actor.global_position+Vector3.UP*hud.hearth.EYES
		var eye := lens.unproject_position(head)
		var radius := eye.distance_to(lens.unproject_position(head+lens.global_basis.x*.33))
		var face := Rect2(eye-Vector2.ONE*radius,Vector2.ONE*radius*2.)
		print("FACE ",label," ",face)
		_test(not face.intersects(full) and not face.intersects(replies),label+" clear "+("player" if actor==scene.actor else "speaker"))
		if overhead and actor!=scene.actor:
			_test(bubble._side==bubble.BELOW and point.y<eye.y and absf(point.x-eye.x)<3.,label+" points to actual speaker")

func _compare() -> void:
	var measured := {"left":hud.top,"right":hud.wallet,"speech":hud.hearth.bubble,"replies":hud.answers.sheet}
	for part in METRICS:
		var target:Rect2 = METRICS[part]
		var actual:Rect2 = measured[part].get_global_rect()
		_test(actual.position.distance_to(target.position)<=EDGE_ERROR and actual.size.distance_to(target.size)<=EDGE_ERROR,
				part+" reception reference")
	for b:Button in hud.choices:
		_test(is_equal_approx(b.size.y,47.),"47 unit reply row")

func _reception() -> void:
	await _tick(13)
	await _shot("arrival")
	_corners("arrival")
	var hello = hud.hearth.greeting
	_test(hello.visible and hello.speech.text=="Morning! Sleep well?" and hello.size.y==46.
			and hello._side==hello.BELOW,"keeper greeting at the desk")
	_test(scene.hints.text.text=="Talk" and scene.hints.bar.size.y==51.,"compact talk hint")
	await _button(ACT)
	if not _test(inn.focus=="desk" and not hello.visible,"talk to the keeper"):
		return
	await _shot("desk")
	_conversation("reception",true)
	if root.get_visible_rect().size.is_equal_approx(Vector2(1280,720)):
		_compare()
	_test(hud.speech.marks.size()==2 and "Orchard Stables" in hud.speech.text and "Sleeping Stag" in hud.speech.text,
			"first welcome emphasises both real locations")
	_test(_focused(hud.choices[0]) and hud.choices[0].text=="Return key   ·   Oak" and
			hud.choices[0].get_node("Shortcut").text=="A","first real controller choice")
	var eye:Camera3D = scene.orbit.lens
	var fov := eye.fov
	for scale in [LARGE,SMALL,1.]:
		root.content_scale_factor = scale
		await _tick(SETTLE)
		_conversation("reception %.1f"%scale)
		if scale==LARGE:
			await _shot("desk-large")
	for angle in [48.,66.]:
		eye.fov = angle
		await _tick(SETTLE)
		_conversation("lens %d"%angle)
	eye.fov = fov
	await _button(DOWN)
	_test(_focused(hud.choices[1]) and not hud.choices[0].get_node("Shortcut").visible,"only selected badge lit")
	await _button(ACT)
	_test(not hud.panel.visible and scene.story.room_key==inn.KEY.CARRIED and not hello.visible,"Keep my room, no repeated greeting")

func _rooms() -> void:
	_test(not scene.story.evening.pinned,"a fresh Adventurer chooses whether to track the lamp")
	scene.story.evening.choose(scene.story,scene.Story.Evening.WATCH)
	await _keyboard(KEY_E)
	_test(hud.speech.marks.size()==2 and "North Bridge" in hud.speech.text and "Suncrest" in hud.speech.text,
			"tracking the beacon gives the original directions")
	await _keyboard(KEY_1)
	if not _test("Back" in hud.cancel.text and "breakfast" in hud.speech.text,"checkout confirmation before release"):
		return
	await _keyboard(KEY_ESCAPE)
	_test(scene.story.room_key==inn.KEY.CARRIED and hud.panel.visible and "Return key" in hud.choices[0].text,
			"cancel returns to the reception choices and preserves the room")
	await _button(ACT)
	await _button(ACT)
	if not _test(scene.story.room_key==inn.KEY.RETURNED,"second confirmation releases key"):
		return
	var saved:int = scene.story.coins
	scene.story.coins = 0
	scene._refresh()
	await _button(ACT)
	await _tick(SETTLE)
	_conversation("empty purse")
	_test(hud.choices[0].disabled and _focused(hud.choices.back()),"skip unaffordable rooms")
	await _keyboard(KEY_1)
	_test(scene.story.room_key==inn.KEY.RETURNED and not "Book Oak" in hud.choices[0].text,"disabled number ignored")
	await _button(BACK)
	scene.story.coins = saved
	scene._refresh()
	await _button(ACT)
	await _tick(SETTLE)
	await _mouse(hud.choices[0])
	await _tick(SETTLE)
	_test("Book Oak" in hud.choices[0].text and scene.story.coins==saved,"mouse opens the real priced quote")
	_conversation("price")
	await _button(BACK)
	_test(hud.panel.visible and "Oak again" in hud.choices[0].text and scene.story.coins==saved
			and scene.story.room_key==inn.KEY.RETURNED,"B returns to the room list with no booking")
	await _button(ACT)
	await _keyboard(KEY_ESCAPE)
	_test(hud.panel.visible and "Oak again" in hud.choices[0].text and scene.story.coins==saved
			and scene.story.room_key==inn.KEY.RETURNED,"Esc also backs out of the price by one step")
	await _button(ACT)
	await _button(ACT)
	await _tick(SETTLE)
	_test(scene.story.room_key==inn.KEY.CARRIED and scene.story.coins==saved-money.ROOM[0]
			and hud.balance.text==money.wallet(scene.story.coins),"one purchase, live change")
	inn.answer(scene.story,"desk","return")
	var flour = scene.story.flour
	var before:Dictionary = flour.snapshot()
	var purse:int = scene.story.coins
	flour.choose(flour.TAKE)
	await _button(ACT)
	await _button(DOWN)
	await _button(ACT)
	await _button(ACT)
	_test("Book Oak" in hud.choices[0].text,"a flour carrier can still review the price")
	await _button(BACK)
	await _keyboard(KEY_ESCAPE)
	_test(hud.panel.visible and "Hand over the flour" in hud.choices[0].text and flour.carrying()
			and scene.story.coins==purse,"price to rooms to parcel, no payment or handover")
	await _button(BACK)
	_test(not hud.panel.visible and flour.carrying(),"leave with the parcel")
	flour.restore(before)
	await _button(ACT)
	await _button(ACT)
	scene.dining.recovery_notice()
	_test(not hud.panel.visible and not inn.focus and scene.story.coins==purse and scene.story.room_key==inn.KEY.RETURNED,
			"recovery dismisses the entire room quote without a booking")

func _street() -> void:
	scene._travel(true,false)
	scene.world_time.weather_seed = 713
	scene.world_time.seconds = 9.*3600.
	scene.refresh_weather()
	scene.actor.position = MARKET_MARK
	scene.actor.reset_physics_interpolation()
	_view(.12,.21)
	for i in 200:
		if scene.town.stream.settled():
			break
		scene.town.stream.tick(scene.town,scene.actor.position,1./60.)
	await _tick(15)
	await _shot("square")
	_corners("market")
	# At the bakery the next turn is only a few metres away. The beacon
	# is past the guild and the bend. Check the whole signed approach.
	var road = scene.town.north
	var here := Vector2(scene.actor.position.x,scene.actor.position.z)
	var turn:Vector2 = road.GUILD_ROUTE[0]
	var bridge := Vector2(road.BRIDGE.x,road.BRIDGE.z)
	var metres := here.distance_to(turn)
	var last := turn
	for stop:Vector2 in road.AROUND_BLOCK+road.Layout.NORTH_ROUTE+[bridge]:
		metres += last.distance_to(stop)
		last = stop
	_test(hud.distance.visible and hud.distance.text=="%d m"%ceili(metres) and metres>here.distance_to(bridge),
			"full remaining walk to the beacon, %.1f m via the %.1f m turn"%[metres,here.distance_to(turn)])
	var arrow:Vector3 = (Vector3(turn.x,0,turn.y)-scene.actor.position).rotated(Vector3.UP,-scene.orbit.yaw)
	_test(is_equal_approx(hud.direction,atan2(arrow.x,-arrow.z)),"compass still directs the next turn")
	await _button(ACT)
	await _shot("mara")
	if not _test(scene.town.chatting=="mara" and hud.shop.visible,"Mara's menu and shop command"):
		return
	_conversation("Mara",true)
	var scribe:CharacterBody3D = scene.town.schedule.walker.npc
	_test(scribe.position.distance_to(scene.actor.position)<scene.town.TALK_CLEARANCE and (
			not scribe.visible and scribe.collision_layer!=0),"local sightline clear of Toma without removing the walker")
	root.content_scale_factor = LARGE
	await _tick(SETTLE)
	_conversation("Mara large")
	await _shot("mara-large")
	await _button(JOY_BUTTON_Y)
	_test(scene.bag.is_open() and scene.bag.tab==scene.bag.Tab.BUY and not hud.visible,
			"controller uses purpose-built Buy page without field panels")
	await _button(BACK)
	root.content_scale_factor = 1.
	await _keyboard(KEY_E)
	await _tick(SETTLE)
	await _keyboard(KEY_I)
	_test(scene.bag.is_open() and scene.bag.tab==scene.bag.Tab.BUY,"keyboard shop command")
	await _button(BACK)
	hud.save_status(true)
	await _button(JOY_BUTTON_BACK)
	_test(scene.atlas.visible and not hud.top.is_visible_in_tree() and not hud.wallet.is_visible_in_tree(),
			"map owns the whole screen")
	_test(hud.save_warning.is_visible_in_tree(),"save warning survives map")
	await _button(BACK)
	_test(not scene.atlas.visible and hud.minimap.visible,"map returns to minimap")
	_test(scribe.is_visible_in_tree(),"Toma back in the walking view")
	hud.save_status(false)

func _extremes() -> void:
	var cash:int = scene.story.coins
	var level:int = scene.story.satiety
	var rest:int = scene.story.rest
	root.content_scale_factor = LARGE
	scene.story.coins = money.MAXIMUM-1
	scene._refresh()
	# Hold the fixture for several rendered frames without advancing the
	# whole simulation by billions of days or writing the staged values.
	scene.set_physics_process(false)
	hud.set_world_time(scene.WorldTime.MAX_DAY,23.99,"Rain")
	scene.story.satiety = scene.Story.Meals.CAP
	scene.story.rest = scene.Story.Meals.REST_CAP
	await _shot("market-large")
	_corners("large numbers")
	_test(hud.day_label.text=="Day %d"%scene.WorldTime.MAX_DAY and hud.clock_label.text=="23:59" and
			hud.balance.text==money.wallet(money.MAXIMUM-1),"maximum day and ten-digit balance at the same time")
	_test(hud.food.level==100 and hud.food.rest==100 and hud.food.needed()<=hud.food.size.x,
			"two full values fit")
	scene.story.satiety = 0
	scene.story.rest = 0
	scene.story.hungry_seconds = 2
	hud.save_status(true)
	hud.notify("A delivery reached the market.")
	await _shot("warning")
	_corners("urgent")
	_test(hud.food.remaining>0 and hud.food.needed()<=hud.food.size.x,"starvation timer and fatigue")
	hud._process(hud.NOTICE_TIME+1.)
	_test(not hud.toast.visible and hud.save_warning.is_visible_in_tree() and
			not hud.save_warning.get_global_rect().intersects(hud.wallet.get_global_rect()),
			"important warning survives transient notice")
	scene.set_physics_process(true)
	await _button(JOY_BUTTON_BACK)
	await _tick(SETTLE)
	var strip:Rect2 = hud.save_warning.get_global_rect()
	_test(scene.atlas.visible and hud.save_warning.is_visible_in_tree() and (
			strip.position.y>root.get_visible_rect().size.y*.95 and root.get_visible_rect().grow(1.).encloses(strip)),
			"map keys clear of save alert at 150 percent")
	await _button(BACK)
	await _keyboard(KEY_F2)
	await _tick(SETTLE)
	var pause = scene.party.menu
	_test(pause.is_open() and hud.save_warning.is_visible_in_tree() and
			not strip.intersects(pause._column.get_global_rect()),"save alert remains clear of pause menu")
	await _adapters(pause,strip)
	await _button(BACK)
	hud.save_status(false)
	scene.story.satiety = level
	scene.story.hungry_seconds = 0
	scene.story.rest = rest
	scene.story.coins = cash
	root.content_scale_factor = 1.
	scene._refresh()
	await _tick(SETTLE)

func _adapters(pause,strip:Rect2) -> void:
	# Documentation ranges only, no socket or screen captures.
	const ADDRESSES := ["Tailscale 192.0.2.223","198.51.100.241","203.0.113.134","192.0.2.100","198.51.100.221"]
	pause.show_pause(true,pause.ADDRESS_DIVIDER.join(ADDRESSES),4)
	await _tick(SETTLE)
	var focus := root.gui_get_focus_owner()
	var field:Label = pause._host_address
	var column:Rect2 = pause._column.get_global_rect()
	_test(hud.save_warning.is_visible_in_tree() and root.get_visible_rect().encloses(column) and
			not strip.intersects(column) and field.text==ADDRESSES.front() and field.get_line_count()==1,
			"five adapters, largest text, safe warning and complete pause controls")
	await _button(JOY_BUTTON_LEFT_SHOULDER)
	_test(field.text==ADDRESSES.back() and _focused(focus),"previous address wraps without moving focus")
	await _keyboard(KEY_PAGEDOWN)
	_test(field.text==ADDRESSES.front() and _focused(focus),"next address by keyboard")
	await _mouse(field.get_parent().get_child(-1))
	_test(field.text==ADDRESSES[1] and _focused(focus),"address arrow accepts mouse without dismissing pause")
