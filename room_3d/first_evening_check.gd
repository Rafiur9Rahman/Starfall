extends Node
## Play the two starts in an isolated profile. The runner starts a second
## process at the bridge checkpoint, before Nell has paid the visitor.
const Scene := preload("res://room_3d/room.tscn")
const Story := preload("res://room_3d/market_story.gd")
const Evening := Story.Evening
const Market := preload("res://room_3d/party_market.gd")
const SLOT := Story.SAVE
const LODGE_BAG := {"shell":2}
const LEGACY_COINS := 13
const LEGACY_BALANCE := LEGACY_COINS*Story.Money.GOLD
const BAKE_STAND := Vector3.BACK*1.84
const TABLE_STAND := Vector3.BACK*2.45
const STREAM_FRAMES := 240
const CAPTURE_SETTLE_FRAMES := 32
const STREET_ZOOM := 16.0
const STREET_TILT := 23.0
var room = Scene.instantiate()
var failures := 0
var capture := false

func verify(condition: bool, label: String) -> void:
	print("PASS " if condition else "FAIL ",label)
	if not condition:
		failures += 1

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		print("Use a temporary StarfallChecks- profile.")
		get_tree().quit(2)
		return
	capture = "--capture" in OS.get_cmdline_user_args()
	var resume := "--resume" in OS.get_cmdline_user_args()
	if not resume:
		_rules()
		_legacy()
	add_child(room)
	room.setup_menu()
	await get_tree().process_frame
	await pad(JOY_BUTTON_A) # Continue Game
	await pad(JOY_BUTTON_A)
	if resume:
		await _report()
	else:
		await _register()
		if not failures:
			await _bake()
		if not failures:
			await _light()
	print("EVENING failures: ",failures)
	get_tree().quit(int(failures>0))

func _rules() -> void:
	for origin in Evening.PACKS:
		var party := []
		for id in Story.ROOMS:
			var player := Market.new()
			player.room_id = id
			var arrival := player.evening
			verify(arrival.choose(player,origin)!="" and not player.order.member,"independent "+origin+" in room "+str(id))
			verify(player.coins==Story.START_COIN,"background keeps starting Coin")
			party.append(player)
		var first: Market = party[0]
		first.evening.choose(first,Evening.WATCH)
		verify(first.act("bridge",Evening.LIGHT)!="","first visitor lights bridge")
		for other in party.slice(1):
			other.copy_town(first)
			verify(other.evening.beacon and other.evening.watch==Evening.Stage.OPEN and other.room_id!=0,
					"shared light without private credit")
			verify(other.act("registrar",Evening.REPORT).is_empty(),"no second-hand payment")
	var s := Story.new()
	var e := s.evening
	s.bag.apple = Story.Goods.STACK_LIMIT
	verify(e.choose(s,Evening.CITIZEN).is_empty() and e.origin=="" and not s.bag.has("lavender"),"full pack has no partial grant")
	verify(e.choose(s,"invalid").is_empty() and e.choose(s,Evening.LATER)!="" and e.choose(s,Evening.LATER).is_empty(),"skip once, reject unknown command")
	s.bag = {}
	verify(e.choose(s,Evening.ADVENTURER)!="" and s.bag=={"biscuit":1,"journal":1},"Adventurer pack after deferral")
	verify(e.choose(s,Evening.CITIZEN).is_empty() and e.choose(s,Evening.ADVENTURER).is_empty(),"no second pack")
	verify(s.act("registrar",Evening.REPORT).is_empty() and s.act("mara",Evening.LIGHT).is_empty(),"no remote work")
	e.choose(s,Evening.TRAY)
	verify(e.finish(s,Evening.SERVE)=="" and s.target()=="apple","a gifted biscuit alone cannot complete baking")
	s.bag.apple = 1
	s.act("oven","make")
	s.bag = {}
	verify(e.finish(s,Evening.SERVE)=="" and s.target()=="apple","replacement guidance after trading away food")
	s.bag.biscuit = 1
	s.coins = Story.Goods.MAX_COIN
	verify(e.finish(s,Evening.SERVE)=="" and s.bag.biscuit==1 and not e.supper,"wallet overflow keeps the biscuit")
	for field in ["watch","origin","pinned","beacon","tray","supper"]:
		var invalid := s.snapshot()
		invalid.evening[field] = "invalid"
		verify(not s._valid(invalid),"reject damaged "+field)
	var bad := s.snapshot()
	bad.evening.watch = Evening.Stage.RETURN
	verify(not s._valid(bad),"reject phantom beacon")

func _legacy() -> void:
	var d := Story.new().snapshot()
	d.version = 8
	d.erase("evening")
	d.coins = LEGACY_COINS
	d.chest = LODGE_BAG.duplicate()
	d.room_key = Story.KeyState.CARRIED
	var file := FileAccess.open(SLOT,FileAccess.WRITE)
	file.store_string(JSON.stringify(d))
	file.close()

func pad(button: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.pressed = down
		event.button_index = button
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame

func _key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame

func _point_at(button: Button, click: bool) -> void:
	var pos := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	get_viewport().push_input(motion,true)
	await get_tree().process_frame
	if click:
		for down in [true,false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = pos
			event.global_position = pos
			event.pressed = down
			get_viewport().push_input(event,true)
			await get_tree().process_frame

func _journal() -> void:
	await pad(JOY_BUTTON_START)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	verify(room.party.menu.journal!=null,"open journal from pause")

func _register() -> void:
	var s: Story = room.story
	var menu = room.party.menu
	verify(s.coins==LEGACY_BALANCE and s.chest==LODGE_BAG and s.room_key==Story.KeyState.CARRIED,"solo v8 belongings intact")
	verify(menu.journal!=null and not room.hud.visible,"opening uses saved look and hides HUD")
	if not menu.journal:
		return
	await shot("register")
	var journal = menu.journal
	verify(("13 Gold") in journal._intro.text,"register shows the existing wallet")
	for card in journal.cards:
		for label in card.find_children("*","Label",false,false):
			verify("Coin" not in label.text,"no fees or job payouts in the origin cards")
	for scale in [1.5,.8,1.0]:
		get_tree().root.content_scale_factor = scale
		for i in 4:
			await get_tree().process_frame
		verify(get_viewport().get_visible_rect().encloses(journal.panel.get_global_rect()),"register fits "+str(scale))
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	verify(journal.confirm.has_focus() and journal._selected==1 and s.evening.origin=="","keyboard previews Citizen")
	await _key(KEY_ESCAPE)
	await _point_at(journal.cards[0],true)
	verify(journal.confirm.has_focus() and journal._selected==0,"mouse selects Adventurer")
	await _point_at(journal.cards[1],false)
	verify(journal.confirm.has_focus() and journal._selected==0,"passing over the other card does not switch background")
	await _key(KEY_ESCAPE)
	await pad(JOY_BUTTON_DPAD_DOWN)
	verify(journal.cards[1].has_focus(),"pad highlights Citizen")
	await pad(JOY_BUTTON_A)
	verify(journal.confirm.has_focus() and s.evening.origin=="","preview never commits")
	await pad(JOY_BUTTON_B)
	verify(journal.cards[1].has_focus() and s.bag.is_empty(),"back to preview without changing inventory")
	await pad(JOY_BUTTON_B)
	verify(not menu.is_open() and s.evening.origin==Evening.LATER,"decide later")
	await _journal()
	if not menu.journal:
		return
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	await shot("citizen")
	await pad(JOY_BUTTON_A)
	verify(not menu.is_open() and s.evening.origin==Evening.CITIZEN and s.bag=={"apple":1,"lavender":1},"confirmed one Citizen pack")
	verify(room.hud.visible and not room.hud.panel.visible and not room.interact_queued,"restored HUD without input leaking into world")
	verify(s.target()=="loaf" and s.chest==LODGE_BAG and not s.order.member,"job starts without guild registration")

func _at(point: Vector3) -> void:
	room.actor.position = point
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	await get_tree().physics_frame
	await get_tree().physics_frame

func _bake() -> void:
	var s: Story = room.story
	room._travel(true)
	room.orbit.desired_distance = STREET_ZOOM
	room.orbit.pitch = deg_to_rad(STREET_TILT)
	room.orbit._frame(1.0)
	await _at(room.town.marker("loaf"))
	verify(room.town.nearest()=="loaf" and room.hud.minimap.objective=="loaf","minimap leads to bakery mat")
	await _cross()
	verify(room.shop_id=="loaf","entered Honey Loaf")
	await _at(room.Shops.ORIGINS.loaf+room.Shops.WORK+BAKE_STAND)
	room.interact()
	verify(room.town.chatting=="oven","at honey oven")
	verify(s.page("nia").line.contains("late shift"),"Nia recognises the supper job")
	await shot("honey_oven")
	await pad(JOY_BUTTON_A)
	verify(s.bag.get("biscuit")==1 and not s.bag.has("apple") and s.target()=="door","recipe changes route to lodge")
	await _at(room.Shops.ORIGINS.loaf+room.Shops.EXIT+Vector3.FORWARD*1.45)
	await _cross()
	verify(room.outside,"left bakery")
	verify(is_equal_approx(room.orbit.distance,STREET_ZOOM) and is_equal_approx(room.orbit.desired_distance,STREET_ZOOM) and
			is_equal_approx(room.orbit.pitch,deg_to_rad(STREET_TILT)),"leaving bakery restores outdoor zoom and pitch")
	room._travel(false)
	await _at(room.lodge.Inn.DINING+TABLE_STAND)
	verify(room.lodge.prompt(room,s)=="Set out supper","serve from the end of the table")
	room.interact()
	verify(room.lodge.focus=="breakfast","table reached")
	await pad(JOY_BUTTON_A)
	verify(s.coins==LEGACY_BALANCE+Evening.PAY and s.evening.supper and not s.bag.has("biscuit"),"supper paid and consumed one")
	verify(room.lodge.house.supper_tray.visible and room.hud.balance.text==Story.Money.wallet(s.coins),"tray appears and balance refreshes")
	verify(room.lodge.answer(s,"breakfast",Evening.SERVE)=="" and s.coins==LEGACY_BALANCE+Evening.PAY,"supper pays once")
	verify(s.page("nia").line.contains("regular") and room.lodge.page(s,"desk").line.contains("thank-you"),"baker and innkeeper remember the cook")
	verify("optional" in room.lodge.guide(s,room.actor.position)[1],"returning a key stays optional")
	var key := s.room_key
	s.room_key = Story.KeyState.RETURNED
	var note:String = room.lodge.guide(s,room.actor.position)[1]
	verify("note" in note and not "Check-out" in note,"the table note remains after handing in a key")
	s.room_key = key
	await shot("supper")

func _light() -> void:
	var s: Story = room.story
	await _journal()
	if not room.party.menu.journal:
		return
	await shot("journal")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	verify(s.evening.origin==Evening.CITIZEN and s.target()=="bridge","Citizen can also work for Nell")
	room.set_view_distance(0,false)
	room._travel(true)
	await _at(room.town.North.BRIDGE+Vector3.BACK*1.18)
	for i in STREAM_FRAMES:
		if is_instance_valid(room.town.north._beacon):
			break
		await get_tree().process_frame
	room.interact()
	verify(room.town.chatting=="bridge","arrived at North Bridge")
	await pad(JOY_BUTTON_A)
	verify(s.evening.beacon and s.target()=="guild" and room.town.north._lit,"signal lit with route to Nell")
	verify(is_instance_valid(room.town.north._beacon) and room.town.north._beacon.visible,"streamed beacon visible")
	var glow = room.town.north._glow
	verify(is_instance_valid(glow) and glow.visible and glow.distance_fade_enabled,"beacon uses a distance-limited town light")
	verify(s.act("bridge",Evening.LIGHT)=="","cannot repeat lighting")
	room.orbit.yaw = 0
	room.orbit.pitch = deg_to_rad(STREET_TILT)
	room.orbit._frame(1)
	await shot("beacon")
	# Low view distance must be able to discard and rebuild the whole crossing.
	var previous = room.town.north._beacon
	room._travel(false,false)
	for i in STREAM_FRAMES:
		await get_tree().process_frame
		if not is_instance_valid(previous):
			break
	verify(not is_instance_valid(previous),"indoor stay retires the crossing")
	room._travel(true,false)
	await _at(room.town.North.BRIDGE+Vector3.BACK*1.18)
	for i in STREAM_FRAMES:
		if is_instance_valid(room.town.north._beacon):
			break
		await get_tree().process_frame
	verify(is_instance_valid(room.town.north._beacon) and room.town.north._beacon.visible,
			"returning to the bridge after unloading restores the flame")
	verify(is_instance_valid(glow) and glow==room.town.north._glow and glow.visible,"one stable lamp survives scenery reloads")
	verify(s.save(SLOT)==OK,"checkpoint after lighting")

func _report() -> void:
	var s: Story = room.story
	verify(not room.party.menu.is_open() and s.evening.origin==Evening.CITIZEN,"real relaunch skips the register")
	verify(s.evening.supper and s.evening.beacon and room.town.north._lit and room.lodge.house.supper_tray.visible,"recreate both visible changes")
	verify(s.coins==LEGACY_BALANCE+Evening.PAY and s.bag=={"lavender":1} and s.target()=="guild","checkpoint preserves one pending report")
	await _at(room.town.North.GUILD+Vector3.BACK)
	await _cross()
	await _at(room.guild.ORIGIN+room.guild.DESK+Vector3.BACK*1.41)
	room.interact()
	verify(room.guild.focus=="registrar","report to Nell in person")
	await pad(JOY_BUTTON_A)
	verify(s.coins==LEGACY_BALANCE+2*Evening.PAY and not s.order.member and not s.evening.pinned,"two paydays, no forced membership")
	verify(s.act("registrar",Evening.REPORT)=="" and s.evening.choose(s,Evening.WATCH)=="","cannot double-collect or repin a paid job")
	verify(s.page("registrar").line.contains("watch home"),"Nell remembers the completed report")
	var restored := Story.new()
	verify(restored.restore(SLOT)=="" and absf(s.appetite_clock-restored.appetite_clock)<.1,
			"only a few input frames since the report checkpoint")
	var expected := s.snapshot()
	expected.appetite_clock = restored.appetite_clock
	verify(restored.snapshot()==expected,"completed jobs persist")
	verify(s.act("registrar","register")!="" and s.order.member,"can join guild afterwards")

func shot(label: String) -> void:
	if not capture or DisplayServer.get_name()=="headless":
		return
	for i in CAPTURE_SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	verify(get_viewport().get_texture().get_image().save_png("user://"+label+".png")==OK,"capture "+label)

func _cross() -> void:
	var street: bool = room.outside
	await pad(JOY_BUTTON_A)
	for frame in 39:
		await get_tree().process_frame
	verify(room.outside==street and room.portal.opening,"door waits for a step")
	Input.action_press(&"move_up")
	for frame in 110:
		await get_tree().process_frame
		if room.outside!=street:
			break
	Input.action_release(&"move_up")
	await get_tree().process_frame
