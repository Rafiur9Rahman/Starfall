extends Node
## Separate temporary profile only. See README for round trip and rendered runs.
const Room := preload("res://room_3d/room.tscn")
const DataChecks := preload("res://room_3d/goods_check.gd")
const Looks := preload("res://room_3d/character_look.gd")
const SLOT := "user://phase8_check.json"
const MARA := Vector3(8,0,-3.08)
const TOMA := Vector3(24,0,-3.08)
const CHECK_HOUR := 20.75
const CHECK_DAY := 1
const CHECK_SEED := 43765

# Exercise the actual trade coordinator and controller UI with deterministic
# local events. The separate party_check.mjs exercises real network delivery.
class Loopback:
	var play
	var room
	var progress
	var TRADE_RANGE := 4.0
	func send_trade(number: int, state: Dictionary, message: String) -> void:
		if number == 0:
			room.trade_changed(state,message)
	func send_market(number: int, message: String, _inventory: bool) -> void:
		if number == 0:
			room.bag_changed(message)

var room
var bag
var failures := 0
var capture := false

func verify(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ",what)
	if not ok:
		failures += 1

func _ready() -> void:
	var folder := ProjectSettings.globalize_path("user://")
	var args := OS.get_cmdline_user_args()
	if not folder.contains("/StarfallChecks-") or (FileAccess.file_exists(SLOT) and "--resume" not in args):
		print("Use a fresh temporary StarfallChecks- profile.")
		get_tree().quit(2)
		return
	print("Output ",folder)
	capture = "--capture" in args
	room = Room.instantiate()
	add_child(room)
	bag = room.bag
	room.save_path = SLOT
	await get_tree().physics_frame
	if "--resume" in args:
		room.begin_solo()
		verify(room.world_time.weather_seed == CHECK_SEED and room.world_time.day == CHECK_DAY and
				absf(room.world_time.hour()-CHECK_HOUR) < 0.1 and room.hud.weather_label.text == "Rain",
				"relaunch restored the solo clock and weather")
		verify(room.outside and room.worn == "pin" and room.story.equipped == "pin" and
				room.story.bag.get("pin") == 1 and room.story.coins == 1,"relaunch restored bag, apparel, location and Coin")
		verify(room.story.box_slots==20,"relaunch restored paid capacity")
		var left: int = room.gather_until_ms.get("shell",0)-Time.get_ticks_msec()
		verify(left>0 and left<=room.forage.COOLDOWN_MS and room.forage.nearest(room)=="",
				"Continue restores time left at the shell bank")
		room.inventory_action("gather","shell")
		verify(room.story.bag.get("shell")==1,"relaunch cannot harvest the same shell early")
		room.forage.restore_local({})
		verify(room.forage.nearest(room)=="shell","a fresh profile has no inherited pickup wait")
		_finish()
		return
	DataChecks.run(verify)
	await _solo()
	await _trade()
	_finish()

func _finish() -> void:
	print("BAG failures: ",failures)
	get_tree().quit(int(failures>0))

func _place(point: Vector3) -> void:
	room.actor.position = point
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()

func _solo() -> void:
	await key(KEY_I)
	verify(bag.is_open() and bag.tab == bag.Tab.BAG and bag._tabs[1].disabled,"open away from sellers")
	verify(bag._cards.is_empty() and get_viewport().gui_get_focus_owner()!=null,"empty bag has focus without phantom goods")
	await shot("empty")
	await key(KEY_PAGEDOWN)
	verify(bag.tab == bag.Tab.GUIDE and bag._cards.size() == bag.Goods.ITEMS.size(),"collection guide is separate")
	await shot("guide")
	await key(KEY_PAGEUP)
	verify(bag.tab == bag.Tab.BAG and bag._cards.is_empty(),"back to empty bag")
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	verify(bag.tab==bag.Tab.SPACE and not bag._action.disabled and get_viewport().gui_get_focus_owner()==bag._action,"LB shows the capacity offer")
	await pad(JOY_BUTTON_A)
	verify(bag._review_space and room.story.box_slots==12 and get_viewport().gui_get_focus_owner()!=bag._action,"review opens on safe choice")
	await shot("expand")
	await pad(JOY_BUTTON_B)
	verify(bag.tab==bag.Tab.SPACE and not bag._review_space and room.story.coins==room.Story.START_COIN,"B cancels without payment")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_A)
	verify(room.story.box_slots==20 and room.story.coins==300 and bag._action.disabled,"one payment and next expansion unaffordable")
	await key(KEY_ESCAPE)
	verify(not bag.is_open(),"keyboard closes bag")
	room._travel(true,false)
	room.story.coins = 0
	room._refresh()
	for spot in room.forage.spots:
		_place(spot.stand)
		await get_tree().physics_frame
		verify(room._free(spot.stand) and room.forage.nearest(room) == spot.item and
				room.town.nearest() == "" and not room.passage.in_reach(room),"clear gather point "+str(spot.position))
		if spot.item=="shell":
			verify(room._free(spot.position),"walk over loose shells on the bank")
		else:
			verify(not room._free(spot.position),"solid basket or tree "+str(spot.position))
		if capture:
			var facing: Vector3 = spot.stand-spot.position
			room.orbit.yaw = atan2(facing.x,facing.z)+.62
			room.orbit.desired_distance = 7.0
			room.orbit._frame(1.0)
			await shot("spot"+str(room.forage.spots.find(spot)))
	_place(room.forage.spots[0].stand)
	room.orbit.yaw = deg_to_rad(room.STREET_YAW)
	room.orbit.desired_distance = room.orbit.START_DISTANCE
	room.orbit._frame(1.0)
	await get_tree().physics_frame
	await shot("basket")
	await pad(JOY_BUTTON_A)
	verify(room.story.bag == {"apple":1} and room.forage.nearest(room) == "","A gathers and starts cooldown")
	room.inventory_action("gather","apple")
	verify(room.story.bag == {"apple":1},"cooldown rejects double pickup")
	room.inventory_action("sell","apple","mara")
	verify(room.story.coins == 0 and room.story.bag == {"apple":1},"out of range sale rejected")
	_place(MARA)
	await pad(JOY_BUTTON_Y)
	verify(bag.is_open() and bag.tab == bag.Tab.BUY and bag.vendor == "mara","Y opens Mara’s stock")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	verify(bag._cards.size() == 1 and bag.tab == bag.Tab.SELL and bag.selected == "apple","RB selects sale")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	verify(room.story.coins == 6 and room.story.bag.is_empty(),"earn from zero with a gathered apple")
	await pad(JOY_BUTTON_B)
	# Seed a private wallet so the same short route can test both accessories.
	room.story.coins = 121
	room._refresh()
	await key(KEY_E)
	verify(room.hud.panel.visible and room.hud.shop.visible,"dialogue links to counter")
	await key(KEY_I)
	verify(bag.is_open() and not room.hud.panel.visible and bag.vendor == "mara","shop closes conversation")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	verify(bag.selected == "pin","D-pad selects sunflower")
	await shot("counter")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	verify(room.story.coins == 1 and room.story.bag == {"pin":1},"buy pin")
	room.world_time.weather_seed = CHECK_SEED
	room.world_time.seconds = CHECK_HOUR*room.WorldTime.HOUR_SECONDS
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	verify(room.worn == "pin" and room.story.equipped == "pin","equip pin")
	await pad(JOY_BUTTON_B)
	await shot("worn")
	_place(room.forage.spots[2].stand)
	room.inventory_action("gather","shell")
	verify(room.story.bag.get("shell")==1 and room.gather_until_ms.has("shell"),"save at the bank after one shell")
	room.save_path = ""
	room.story.bag.erase("shell")
	_place(TOMA)
	room.story.coins = 300
	await key(KEY_I)
	verify(bag.vendor == "toma" and bag._cards.has("satchel") and not bag._cards.has("pin"),"different sellers")
	await click(bag._cards.satchel)
	await click(bag._action)
	verify(room.story.bag.get("satchel")==1 and room.story.coins==120,"click to buy bag")
	await click(bag._tabs[bag.Tab.BAG])
	await click(bag._cards.satchel)
	await click(bag._action)
	verify(room.worn == "satchel" and room.story.equipped == "satchel","switch accessory")
	for id in ["apple","lavender","shell"]:
		room.story.inventory_action("gather",id)
	room.story.inventory_action("buy","biscuit","mara")
	room.story.inventory_action("buy","journal","toma")
	room._refresh()
	bag.changed("Wearing Courier bag")
	await shot("backpack")
	if capture:
		bag.close()
		room.actor.rotation.y = room.orbit.yaw+PI
		room.orbit.desired_distance = 5.0
		room.orbit._frame(1.0)
		await shot("satchel")
		bag.open()
	await click(bag._cards.satchel)
	await click(bag._action)
	verify(room.worn=="" and room.story.equipped=="","unequip")
	await key(KEY_I)
	var actor = room.actor
	for index in Looks.OUTFITS.size():
		var look := Looks.preset(index%Looks.PRESETS.size())
		look.outfit = index
		room.apply_look(look)
		for accessory in room.Accessories.ITEMS:
			room.wear(accessory)
			room.model.pose(.1,room.Model.RUN,0)
			room.model.pose(.1,0,1)
			verify(room.actor==actor and room.worn==accessory and room.model._body.is_inside_tree(),
					"stable rig "+Looks.OUTFITS[index]+" "+accessory)
	room._travel(false,false)
	await get_tree().process_frame

func _trade() -> void:
	room.setup_menu()
	var party = room.party
	party.hosting = true
	party._start(0)
	party.play.add_member(1,Looks.preset(2))
	# Meet at reception. The two bedrooms are out of trade range.
	_place(room.SPAWN)
	party.play.members[1].body.actor.position = room.SPAWN+Vector3.RIGHT
	var events := Loopback.new()
	events.room = room
	events.play = party.play
	events.progress = party.progress
	party.trades.session = events
	room.story.bag = {"apple":2,"lavender":1}
	var friend = party.play.members[1].story
	friend.bag = {"journal":1}
	await pad(JOY_BUTTON_Y)
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	verify(bag.tab == bag.Tab.FRIENDS,"controller reaches friends")
	await pad(JOY_BUTTON_A)
	verify(bag.trade.get("stage") == "waiting","invite")
	party.trades.tick(party.Trades.INVITE_SECONDS+1.0)
	verify(not bag.is_open() and not party.trades.busy(0),"timeout releases both players")
	party.trades.action(1,"invite",{target=0})
	verify(bag.trade.get("stage") == "incoming","incoming invitation")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_A)
	verify(bag.trade.get("stage") == "open","explicit accept")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	verify(bag.trade.get("mine") == {item="apple",qty=2,coins=1},"offer one stack plus Coin")
	party.trades.action(1,"offer",{id=bag.trade.id,revision=bag.trade.revision,offer={item="journal",qty=1,coins=0}})
	party.trades.action(1,"confirm",{id=bag.trade.id,revision=bag.trade.revision})
	await shot("trade")
	for step in 3:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	verify(not bag.is_open() and friend.bag=={"apple":2} and friend.coins==room.Story.START_COIN+1 and
			room.story.bag=={"journal":1,"lavender":1} and room.story.coins==room.Story.START_COIN-1,"confirm via controller, both bags settle")
	if bag.is_open():
		await pad(JOY_BUTTON_B)
	party.trades.action(1,"invite",{target=0})
	await pad(JOY_BUTTON_B)
	verify(not bag.is_open() and not party.trades.busy(1),"decline with B")
	party.trades.action(1,"invite",{target=0})
	party.play.members[1].body.actor.position.x += party.TRADE_RANGE*2
	party.trades.tick(.1)
	verify(not bag.is_open() and not party.trades.busy(0),"range cancels invitation")
	party.trades.session = party
	party.shutdown()
	await get_tree().process_frame

func shot(id: String) -> void:
	if not capture:
		return
	for frame in 12:
		await RenderingServer.frame_post_draw
	verify(get_viewport().get_texture().get_image().save_png("user://"+id+".png")==OK,"saved "+id)

func pad(code: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = code
	await _press(event)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	await _press(event)

func click(button: Button) -> void:
	var event := InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	await _press(event)

func _press(event: InputEvent) -> void:

	for down in [true,false]:
		event.pressed = down
		get_viewport().push_input(event,true)
		await get_tree().process_frame
		await get_tree().process_frame
