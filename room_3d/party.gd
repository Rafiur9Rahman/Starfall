extends Node
## One server-owned RPC endpoint at a stable path. Guests send inputs and
## requests. Only the host assigns players, moves bodies and changes balances.
const Menu := preload("res://room_3d/party_menu.gd")
const Play := preload("res://room_3d/party_play.gd")
const Looks := preload("res://room_3d/character_look.gd")
const Trades := preload("res://room_3d/party_trade.gd")
const Goods := preload("res://room_3d/goods.gd")
const Progress := preload("res://room_3d/party_progress.gd")
const Visitor := preload("res://room_3d/visitor_key.gd")
const WorldTime := preload("res://room_3d/world_time.gd")
const SERVER := 1
const PROTOCOL := 44
const TRADE_RANGE := 4.0
const HOST_SLOT := 0
const UNASSIGNED := -1
const JOIN_TIMEOUT := 9.0
const HANDSHAKE_TIMEOUT := 4.0
const UPDATE_HZ := 30.0
const Entry := preload("res://room_3d/game_entry.gd")
const RETURN_MESSAGE := Entry.RETURN_MESSAGE
var _from_title := false
var _journal_from_pause := false
const FULL := "This game is full. All four places are taken."
const INVALID_LOOK := "Couldn’t join. Choose a valid character and try again."
const FAILED := "Couldn’t join. Check the host’s address and network."
const ENDED := "The host ended the session or lost connection."
const DUPLICATE := "This player profile is already in the world."
const ID_ERROR := "Couldn’t verify your saved player profile."

var room
var menu := Menu.new()
var vault_visit:Menu.Trial
const Tour := Menu.Tour
var tour_plan:Dictionary
var touring := false
var protected := false
var play := Play.new()
var trades := Trades.new()
var progress := Progress.new()
var visitor := Visitor.new()
var _sync_in := WorldTime.SYNC_INTERVAL
# The four-window check sets these on node_added, before any socket
# opens. Normal play uses the same LAN listener and port as before.
var port := Menu.PORT
var bind_address := "*"
var slot := UNASSIGNED
var active := false
var hosting := false
var address := ""
var failure := ""
var _peer: ENetMultiplayerPeer
var _slots := {} # Network peer ID -> assigned party slot
var _pending := {}
var _waiting := 0.0
var _send_in := 0.0
var _training_serial := 0
var _leaving := false

func build(scene) -> void:
	room = scene
	trades.session = self
	add_child(menu)
	menu.build(room.kit,room.hud.corners)
	menu.trial_host = room
	var has_solo := not Menu.Slots.numbers().is_empty()
	menu.set_saved_world(progress.exists(),Visitor.last_host(),has_solo)
	menu.display_requested.connect(room.orbit.fullscreen)
	menu.solo_requested.connect(_solo)
	menu.tour_requested.connect(_tour_change)
	menu.start_requested.connect(_start_journey)
	menu.host_requested.connect(host)
	menu.join_requested.connect(join)
	menu.resume_requested.connect(_resume)
	menu.training_requested.connect(_training_visit)
	menu.road_day = room.world_time
	# Joining a party replaces the local story object after menu setup.
	menu.road_reader = func(): return room.story.memories
	menu.mark_requested.connect(_mark_place)
	menu.journal_requested.connect(_open_journal)
	menu.journal_decided.connect(_close_journal)
	menu.leave_requested.connect(leave)
	menu.cancel_requested.connect(_cancel)
	multiplayer.peer_connected.connect(_connected)
	multiplayer.peer_disconnected.connect(_disconnected)
	multiplayer.connected_to_server.connect(_introduce)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_lost_host)
	_overlay(true)
	# The opening holds one uncommitted choice. Only this session can
	# create a slot, replace a story or authenticate a guest.
	if get_tree().has_meta(Entry.CHOICE):
		_from_title = true
		var request:Dictionary = get_tree().get_meta(Entry.CHOICE)
		get_tree().remove_meta(Entry.CHOICE)
		# Carry the confirming device across the title → town scene change.
		if request.has("using_pad"):
			room.hints.using_pad = request.using_pad
			room.hints.pad_seen = request.using_pad
		match request.kind:
			Entry.NEW: _start_journey(request.look)
			Entry.SAVED: _solo(request.number)
			Entry.HOST: host()
			Entry.JOIN: join(request.address)
			Entry.TOUR: _tour_begin(request)
		return
	var returning := get_tree().has_meta(RETURN_MESSAGE)
	var message: String = get_tree().get_meta(RETURN_MESSAGE,"")
	get_tree().remove_meta(RETURN_MESSAGE)
	menu.show_home(message)
	if returning:
		return
	var args := OS.get_cmdline_user_args()
	if "--host" in args:
		host()
	elif "--join" in args:
		var index := args.find("--join")+1
		join(args[index] if index < args.size() else "127.0.0.1")
	elif "--solo" in args:
		_solo()

func _overlay(shown: bool) -> void:
	room.interact_queued = false
	if shown:
		room.training.interrupt()
	room.hud.visible = not shown
	room.hints.visible = not shown
	room.orbit.set_process(not shown)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if shown else Input.MOUSE_MODE_CAPTURED

func _resume() -> void:
	menu.close_menu()
	_overlay(false)

func challenge(keeper:int) -> void:
	if active or not room._solo_running or keeper<0 or vault_visit or menu.is_open():
		return
	if room.depths.challenge(room.depths.local())!=keeper:
		return
	var f = room.training.field.fighters.get(0)
	var spec := {keeper=keeper,gear=-1,variant=0,shield=true,practice=touring and protected}
	if f:
		spec.gear = f.gear
		spec.variant = f.variant
		spec.shield = f.shield
	_overlay(true)
	vault_visit = Menu.Trial.new()
	vault_visit.finished.connect(_vault_return,CONNECT_ONE_SHOT)
	vault_visit.visit(room,0,room.look,spec)

func _vault_return(message:String) -> void:
	vault_visit = null
	_overlay(false)
	room.actor.reset_physics_interpolation()
	room.hud.notify(message if message else "Back in the vault   ·   Your descent is open")

func _mark_place(point:Vector2,title:String) -> void:
	_resume()
	if room.atlas.mark(point,title):
		room.hud.notify("Marked "+title+"  ·  Follow the street trail")
	else:
		room.hud.notify(room.atlas.warning)

func _training_visit() -> void:
	_resume()
	room.training.visit()

func _tour_begin(request:Dictionary) -> void:
	if active or room._solo_running or not Tour.allowed(request.plan):
		entry_error("Dungeon travel is unavailable.")
		return
	touring = true
	room.apply_look(request.look)
	room.begin_solo(0,true,true)
	if not room._solo_running:
		return
	menu.character = room.look.duplicate()
	room.lodge.answer(room.story,"desk","return")
	room._travel(true,false)
	_tour_change(request.plan,true)

func _tour_change(plan:Dictionary,reset:bool) -> void:
	if not touring or active or not room.save_path.is_empty() or not Tour.allowed(plan) or _leaving or vault_visit:
		return
	if reset:
		tour_plan = plan.duplicate()
		Tour.depart(room,tour_plan)
	else:
		tour_plan.kit = plan.kit
		tour_plan.safe = plan.safe
		Tour.equip(room,tour_plan)
		room.hud.notify(Tour.weapon_name(tour_plan.kit)+"   ·   "+Tour.choice(tour_plan,Tour.Row.RULES))
	_resume()
	if reset and tour_plan.start==Tour.Start.DUEL:
		challenge(room.depths.challenge(room.depths.local()))

func _start_journey(look: Dictionary) -> void:
	if active or room._solo_running or _leaving:
		return
	room.apply_look(look)
	room.begin_solo(Menu.Slots.next_free(),true)
	if not room._solo_running:
		return
	menu.character = look.duplicate()
	_resume()
	room._save()

# A failed admission must also release the room it just loaded. In a
# direct room test there is no opening scene to return to.
func entry_error(message: String) -> void:
	if _from_title:
		leave(message)
	else:
		menu.show_home(message)

func _solo(number: int = 0) -> void:
	# Continue and the command-line shortcut keep their existing slots.
	if number > 0 and not Menu.Slots.occupied(number):
		entry_error("That save has moved. Choose another journey.")
		return
	room.begin_solo(number)
	if not room._solo_running:
		return
	menu.character = room.look.duplicate()
	_resume()
	_offer_register()

func _offer_register() -> void:
	if room.story.evening.origin=="" and not room.story.save_locked:
		_open_journal()

func _open_journal() -> void:
	if room.story.save_locked:
		_resume()
		room.hud.notify("The save could not be loaded. The journal is unavailable.")
		return
	_journal_from_pause = menu.is_open() and menu._page==Menu.Page.PAUSE
	_overlay(true)
	menu.show_journal(room.look,room.story,room.lodge._name(room.story.room_id))

func _close_journal(action: String) -> void:
	if _journal_from_pause and not action:
		_journal_from_pause = false
		menu.close_menu()
		_pause()
		return
	_journal_from_pause = false
	_resume()
	if action.is_empty():
		return
	room.town.north.route = ""
	room.town.north.pending_pin = ""
	if not active:
		var message: String = room.story.evening.choose(room.story,action)
		if message:
			room._refresh()
			room.hud.notify(message)
			room._save()
	elif hosting:
		_record_choice(slot,action)
	else:
		_journal.rpc_id(SERVER,action)

@rpc("any_peer","call_remote","reliable")
func _journal(action: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and active and not _leaving and _slots.has(id):
		_record_choice(_slots[id],action)

func _record_choice(number: int, action: String) -> void:
	var story = play.members[number].story
	var message: String = story.evening.choose(story,action)
	if not message:
		send_market(number,"Your journal changed. Check your Item Box and reopen the journal.")
		return
	send_market(number,message)
	progress.request_save()

func handle_menu(event: InputEvent) -> bool:
	if room.hud.panel.visible or room.bag.is_open() or room.atlas.visible:
		return false
	var toggle: bool = (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F2,KEY_ESCAPE]) or (
			event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)
	if menu.is_open():
		if toggle or event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and
				event.pressed and event.button_index == JOY_BUTTON_B):
			menu.back()
		elif event is InputEventKey and event.pressed and event.keycode == KEY_F11:
			room.orbit.fullscreen()
		else:
			menu.turn_page(event)
		return true
	if not toggle:
		return false
	_pause()
	return true

# The same pages and private margins as Pause. A reader can set a
# local pin or go straight back to the chair. No order or host action.
func read_at_table() -> void:
	_overlay(true)
	menu.open_roads(room.occupied.get_meta(&"road_page"),_resume)

func _pause() -> void:
	_overlay(true)
	if touring:
		var current := Tour.selected(room.training.field.fighters.get(0))
		if current>=0:
			tour_plan.kit = current
		menu.open_tour(tour_plan)
		return
	menu.visit_checks_out = room.lodge.needs_checkout(room,room.story,true)
	menu.show_pause(hosting,address,play.members.size())

func _lan_address() -> String:
	var networks := PackedStringArray()
	# If a private Tailscale adapter is already running, its address is
	# useful to friends. Don't assume every carrier-grade NAT IP is one.
	for adapter in IP.get_local_interfaces():
		if "tailscale" in (str(adapter.name)+" "+str(adapter.friendly)).to_lower():
			for ip in adapter.addresses:
				if ip.is_valid_ip_address() and not ip.contains(":"):
					networks.append("Tailscale "+ip)
	for ip in IP.get_local_addresses():
		if ip.contains(":") or ip.begins_with("127.") or ip.begins_with("169.254."):
			continue
		var second := ip.get_slice(".",1).to_int()
		if ip.begins_with("192.168.") or ip.begins_with("10.") or (
				ip.begins_with("172.") and second >= 16 and second <= 31):
			networks.append(ip)
	return Menu.ADDRESS_DIVIDER.join(networks) if not networks.is_empty() else "127.0.0.1  (this device)"

func _attach() -> void:
	# Route every gameplay message through the host, including guest-to-guest updates.
	multiplayer.server_relay = false
	multiplayer.multiplayer_peer = _peer

func host(bind_ip:String = bind_address) -> void:
	if _peer or active:
		return
	if progress.open(room) != OK:
		entry_error(progress.store.warning)
		return
	_peer = ENetMultiplayerPeer.new()
	_peer.set_bind_ip(bind_ip)
	# One spare connection lets us explain a full game before dropping it.
	# Admission below is limited to three guests plus the local host.
	var err := _peer.create_server(port,Menu.CAPACITY)
	if err != OK:
		_peer = null
		entry_error("Couldn’t host. Check whether a game is already running.")
		return
	hosting = true
	address = _lan_address() if bind_ip == "*" else bind_ip
	_attach()
	_slots[SERVER] = HOST_SLOT
	_start(HOST_SLOT)
	progress.arrive(self,HOST_SLOT,Progress.Store.HOST)
	room.dispatch.open(room)
	var notice := progress.store.warning
	if progress.save(self) == OK:
		room.hud.notify(notice if notice else "Hosting for four   ·   F2 or Start shows your address")
	_offer_register()

func join(ip: String) -> void:
	if _peer or active:
		return
	if not ip.is_valid_ip_address() or ip.contains(":"):
		entry_error("Enter the host’s IPv4 address.")
		return
	if not visitor.prepare():
		entry_error("Couldn’t open your player key. Check the Starfall profile folder.")
		return
	failure = ""
	address = ip
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_client(address,port) != OK:
		_peer = null
		entry_error(FAILED)
		return
	_waiting = JOIN_TIMEOUT
	menu.show_connecting("Looking for the host at "+address)
	_attach()

func _start(number: int) -> void:
	slot = number
	active = true
	_waiting = 0.0
	play.begin(room,self)
	_resume()
	_count()

func _count() -> void:
	menu.set_party(slot,play.members.size(),hosting)

func _connected(id: int) -> void:
	if hosting:
		_pending[id] = {left=HANDSHAKE_TIMEOUT}

func _introduce() -> void:
	if not hosting and _waiting > 0.0:
		_knock.rpc_id(SERVER,PROTOCOL,room.look)

@rpc("any_peer","call_remote","reliable")
func _knock(version: int, appearance: Variant = null) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not hosting or not _pending.has(id) or _pending[id].has("nonce") or _slots.has(id):
		return
	if version != PROTOCOL or _slots.size() >= Menu.CAPACITY:
		_rejected.rpc_id(id,FULL if version == PROTOCOL else "Different version of Starfall.")
		return
	if not Looks.valid(appearance):
		_rejected.rpc_id(id,INVALID_LOOK)
		return
	_pending[id].appearance = appearance
	_pending[id].nonce = Visitor.challenge()
	_challenge.rpc_id(id,_pending[id].nonce)

@rpc("authority","call_remote","reliable")
func _challenge(nonce: PackedByteArray) -> void:
	if not hosting and _waiting > 0.0 and nonce.size() == Visitor.NONCE_BYTES:
		_identify.rpc_id(SERVER,visitor.public_key(),visitor.sign_challenge(nonce))

@rpc("any_peer","call_remote","reliable")
func _identify(pem: String, signature: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not hosting or _leaving or not _pending.has(id) or not _pending[id].has("nonce"):
		return
	var entry: Dictionary = _pending[id]
	var appearance: Dictionary = entry.appearance
	var key := Visitor.identify(entry.nonce,pem,signature)
	# One attempt per challenge. Keep rejected sockets on the handshake timeout.
	entry.erase("nonce")
	if key.is_empty() or progress.present(key) or _slots.size() >= Menu.CAPACITY:
		_rejected.rpc_id(id,ID_ERROR if key.is_empty() else (DUPLICATE if progress.present(key) else FULL))
		return
	_pending.erase(id)
	var number := 1
	while play.members.has(number):
		number += 1
	# A look is fixed for the visit. Send it once on the reliable roster,
	# never in the 30 Hz pose stream or the shared market save.
	var existing := {}
	for other in play.members:
		existing[other] = play.members[other].body.look
	for other in _slots:
		if other != SERVER:
			_roster.rpc_id(other,number,true,appearance)
	_slots[id] = number
	play.add_member(number,appearance)
	var cooldowns := progress.arrive(self,number,key)
	# A returning diner needs the current tray and server in the same
	# reliable snapshot as the seats. Later frames can arrive out of order
	# with respect to admission, or be lost altogether.
	var diner = play.members[number]
	var kitchen:PackedFloat32Array = room.dining.for_viewer(PackedFloat32Array(),diner.body)
	_welcome.rpc_id(id,number,existing,diner.story.snapshot(),
		room.world_time.snapshot(),cooldowns,play.pack_players(),kitchen)
	_cottages.rpc_id(id,room.housing.book.view(key,false))
	_wares.rpc_id(id,room.retail.counter(key))
	if room.hud.save_warning.visible:
		cue(number,"checkpoint","unsaved")
	_shaft_log.rpc_id(id,room.depths.packet())
	send_worn(number)
	# These reliable updates follow roster creation. Only worn items are public.
	for other in existing:
		var worn: String = play.members[other].story.equipped
		if not worn.is_empty():
			_worn.rpc_id(id,other,worn)
	_count()
	room.hud.notify("P%d joined the market"%(number+1))

@rpc("authority","call_remote","reliable")
func _welcome(number: int, others: Dictionary, market: Dictionary, world: Dictionary,
		cooldowns: Dictionary, poses: PackedFloat32Array, kitchen: PackedFloat32Array) -> void:
	if hosting or active or _waiting <= 0.0 or number <= 0 or number >= Menu.CAPACITY:
		return
	if not others.has(HOST_SLOT) or others.has(number) or others.size() >= Menu.CAPACITY:
		_failed(INVALID_LOOK)
		return
	for other in others:
		if not other is int or other < 0 or other >= Menu.CAPACITY or not Looks.valid(others[other]):
			_failed(INVALID_LOOK)
			return
	if not room.world_time.restore(world):
		_failed("The host sent an invalid clock.")
		return
	room.refresh_weather()
	_start(number)
	for other in others:
		play.add_member(other,others[other])
	play.receive(poses)
	room.dining.receive_kitchen(kitchen)
	room.orbit._frame(1.0)
	for item in cooldowns:
		if item in Goods.GATHERABLE and Goods.valid_count(cooldowns[item],room.forage.COOLDOWN_MS):
			room.forage.mark(room,item,int(cooldowns[item]))
	_market(market,"Joined the market as P%d"%(number+1))
	if not room.outside and not room.in_guild and not room.in_tavern and not room.shop_id:
		room.lodge.frame_entry()
	if Visitor.remember(address) != OK:
		room.hud.notify("Joined, but couldn’t remember this address.")
	_count()
	_offer_register()

@rpc("authority","call_remote","reliable")
func _sync_world(world: Dictionary, news: PackedInt32Array) -> void:
	if active and not hosting:
		room.world_time.restore(world,true)
		room.living.public_life.receive(news)

@rpc("authority","call_remote","reliable")
func _rejected(message: String) -> void:
	if not active and _waiting > 0.0:
		_failed(message)

@rpc("authority","call_remote","reliable")
func _roster(number: int, arrived: bool, appearance: Dictionary = {}) -> void:
	if not active or slot == number or number <= HOST_SLOT or number >= Menu.CAPACITY:
		return
	if arrived:
		if not Looks.valid(appearance):
			return
		play.add_member(number,appearance)
	else:
		play.remove_member(number)
	_count()
	room.hud.notify("P%d joined the market"%(number+1) if arrived else "P%d left the market"%(number+1))

func _disconnected(id: int) -> void:
	_pending.erase(id)
	if not hosting or not _slots.has(id):
		return
	var number: int = _slots[id]
	trades.departed(number)
	room.desk.pending.erase(number)
	_slots.erase(id) # A save-status change may notify the remaining party.
	progress.departed(self,number)
	_roster(number,false)
	for other in _slots:
		if other != SERVER:
			_roster.rpc_id(other,number,false)

func tick(delta: float) -> void:
	if _leaving:
		return
	if not active:
		if _waiting > 0.0:
			_waiting -= delta
			if _waiting <= 0.0:
				_failed()
		return
	var blocked: bool = menu.is_open() or room.desk.panel.is_open() or room.hud.panel.visible or room.bag.is_open() or room.atlas.visible
	var axis: Vector2 = Vector2.ZERO if blocked else room.read_axis()
	var yaw: float = room.orbit.walk_yaw(axis)
	var direction := axis.rotated(-yaw)
	var run: bool = room.wants_run()
	if blocked:
		room.interact_queued = false
	elif room.interact_queued:
		room.interact_queued = false
		if hosting:
			play.members[slot].interact = true
		else:
			_interact.rpc_id(SERVER)
	_send_in -= delta
	var send := _send_in <= 0.0
	if send:
		_send_in = 1.0/UPDATE_HZ
	if hosting:
		for id in _pending.keys():
			_pending[id].left -= delta
			if _pending[id].left <= 0.0:
				_pending.erase(id)
				_peer.disconnect_peer(id)
		play.controls(slot,direction,run)
		play.simulate(delta)
		room.dining.host(delta,play.members)
		trades.tick(delta)
		progress.tick(self,delta)
		_sync_in -= delta
		if _sync_in <= 0.0:
			_sync_in = WorldTime.SYNC_INTERVAL
			for id in _slots:
				if id != SERVER:
					_sync_world.rpc_id(id,room.world_time.snapshot(),room.living.public_life.pack())
		if send and _slots.size() > 1:
			var data := play.pack_players()
			var walkers: PackedFloat32Array = room.town.pack_walkers()
			var service: PackedFloat32Array = room.dining.pack()
			for id in _slots:
				if id != SERVER:
					var viewer = play.members[_slots[id]].body
					var lives := room.living.pack(viewer) as PackedFloat32Array
					var plates:PackedFloat32Array = room.dining.for_viewer(service,viewer)
					_frame.rpc_id(id,data,walkers,room.passage.amount,room.passage.opening,plates,lives)
	else:
		if send:
			_steer.rpc_id(SERVER,direction,run,room.training.sight(),blocked,_training_serial)
		play.follow(delta)
		room.dining.follow(delta)
	play.present()

@rpc("any_peer","call_remote","unreliable_ordered",1)
func _steer(axis: Vector2, run: bool, aim: Vector2, blocked: bool, serial: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and _slots.has(id) and axis.is_finite() and axis.length_squared() <= 1.01:
		play.controls(_slots[id],axis.limit_length(),run,aim,blocked,serial)

func training_request(code:int) -> void:
	if active and not hosting and not _leaving:
		_training_serial += 1
		_loaner.rpc_id(SERVER,code,room.training.sight(),_training_serial,room.hints.using_pad)

@rpc("any_peer","call_remote","reliable")
func _loaner(code:int,aim:Vector2,serial:int,pad:bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if active and hosting and not _leaving and _slots.has(id):
		play.loaner(_slots[id],code,aim,serial,pad)

func send_training(data:PackedFloat32Array) -> void:
	for id in _slots:
		if id!=SERVER:
			_drill.rpc_id(id,data)

@rpc("authority","call_remote","unreliable_ordered",2)
func _drill(data:PackedFloat32Array) -> void:
	if active and not hosting:
		room.training.receive(data)

func send_depths(data:Dictionary) -> void:
	for id in _slots:
		if id!=SERVER:
			_shaft_log.rpc_id(id,data)

@rpc("authority","call_remote","reliable")
func _shaft_log(data:Dictionary) -> void:
	if active and not hosting and not _leaving:
		room.depths.receive(data)

func send_cavern(key:int,data:PackedFloat32Array) -> void:
	for id in _slots:
		if id==SERVER:
			continue
		var body = play.members[_slots[id]].body
		if body.outside and room.Cavern.at(body.actor.position)==key:
			_vault_frame.rpc_id(id,key,data)

@rpc("authority","call_remote","unreliable_ordered",4)
func _vault_frame(key:int,data:PackedFloat32Array) -> void:
	if active and not hosting and not _leaving:
		room.depths.receive_pose(key,data)

func send_watch(key:String,guard:Vector3,at:Vector3,release:bool) -> void:
	for id in _slots:
		if id==SERVER:
			continue
		var body = play.members[_slots[id]].body
		if body.outside and guard.distance_to(body.actor.position)<=room.Town.ANIMATION_RANGE:
			_watch_cue.rpc_id(id,key,at,release)

@rpc("authority","call_remote","reliable")
func _watch_cue(key:String,at:Vector3,release:bool) -> void:
	if active and not hosting and not _leaving:
		room.town.watch.show_signal(key,at,release)

func send_wildlife(site:int,data:PackedFloat32Array) -> void:
	const Sites := preload("res://room_3d/wild_sites.gd")
	for id in _slots:
		if id==SERVER:
			continue
		var body = play.members[_slots[id]].body
		var p:Vector3 = body.actor.position
		if body.outside and Vector2(p.x,p.z).distance_squared_to(Sites.BOUNDS[site].get_center())<=Sites.SLEEP*Sites.SLEEP:
			_wild_frame.rpc_id(id,data)

@rpc("authority","call_remote","unreliable_ordered",3)
func _wild_frame(data:PackedFloat32Array) -> void:
	if active and not hosting and not _leaving:
		var wildlife = room.training.field.wildlife
		wildlife.sync.receive(wildlife.groups,data)

func send_impact(source:int,subject:int,kind:int,cut:int,damage:int,at:Vector3,normal:Vector3,guard:bool) -> void:
	for id in _slots:
		if id!=SERVER:
			_impact.rpc_id(id,source,subject,kind,cut,damage,at,normal,guard)

@rpc("authority","call_remote","reliable")
func _impact(source:int,subject:int,kind:int,cut:int,damage:int,at:Vector3,normal:Vector3,guard:bool) -> void:
	if active and not hosting:
		room.training.show_hit(source,subject,kind,cut,damage,at,normal,guard)

func send_wares(only := -1) -> void:
	# One small projection on a stock, key or journey change. Between
	# changes the actor walks from the shared clock, including on guests.
	for id in _slots:
		if id!=SERVER and (only<0 or _slots[id]==only):
			_wares.rpc_id(id,room.retail.counter(progress.identity(_slots[id])))

@rpc("authority","call_remote","reliable")
func _wares(data: Dictionary) -> void:
	if active and not hosting:
		room.retail.view.refresh(data)

func send_homes() -> void:
	for id in _slots:
		if id!=SERVER:
			_cottages.rpc_id(id,room.housing.book.view(progress.identity(_slots[id]),false))

@rpc("authority","call_remote","reliable")
func _cottages(data: Dictionary) -> void:
	if active and not hosting:
		room.housing.view.refresh(data)

@rpc("any_peer","call_remote","reliable")
func inspect_counter() -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and _slots.has(id):
		room.desk.start(_slots[id])

@rpc("any_peer","call_remote","reliable")
func counter_choice(token: int, index: int, cell: Vector3i) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and _slots.has(id):
		room.desk.choose(_slots[id],token,index,cell)

func send_counter(number: int, page: Dictionary) -> void:
	_counter_sheet.rpc_id(_slots.find_key(number),page)

@rpc("authority","call_remote","reliable")
func _counter_sheet(page: Dictionary) -> void:
	if active and not hosting:
		room.desk.receive(page)

@rpc("any_peer","call_remote","reliable")
func _interact() -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and _slots.has(id):
		play.members[_slots[id]].interact = true

@rpc("authority","call_remote","unreliable_ordered",1)
func _frame(data: PackedFloat32Array, walkers: PackedFloat32Array, door: float, opening: bool, service: PackedFloat32Array, lives: PackedFloat32Array) -> void:
	if active:
		play.receive(data)
		room.living.receive(lives)
		room.town.receive_walkers(walkers)
		room.dining.receive(service)
		room.passage.opening = opening
		room.passage.set_amount(room,door)

func dine(dish: String, offer: Vector2i) -> void:
	if hosting:
		_serve(slot,dish,offer)
	else:
		_dine.rpc_id(SERVER,dish,offer)

@rpc("any_peer","call_remote","reliable")
func _dine(dish: String, offer: Vector2i) -> void:
	var id := multiplayer.get_remote_sender_id()
	if active and hosting and not _leaving and _slots.has(id):
		_serve(_slots[id],dish,offer)

func _serve(number: int, dish: String, offer: Vector2i) -> void:
	var guest = play.members[number]
	if guest.speaker or trades.busy(number) or dish not in room.dining.Meals.FARE:
		return
	cue(number,"notice",room.dining.request(guest.body,guest.story,dish,offer))

func join_table() -> void:
	if hosting:
		play.join_table(slot)
	else:
		_join_table.rpc_id(SERVER)

@rpc("any_peer","call_remote","reliable")
func _join_table() -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and _slots.has(id):
		play.join_table(_slots[id])

func read_note() -> void:
	if hosting:
		play.read_note(slot)
	else:
		_read_note.rpc_id(SERVER)

@rpc("any_peer","call_remote","reliable")
func _read_note() -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and _slots.has(id):
		play.read_note(_slots[id])

func respond(action: String) -> void:
	if hosting:
		play.answer(slot,action)
	else:
		_answer.rpc_id(SERVER,action)

@rpc("any_peer","call_remote","reliable")
func _answer(action: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and _slots.has(id):
		play.answer(_slots[id],action)

func inventory_action(kind: String, item: String, who := "") -> void:
	if not active or _leaving:
		return
	if hosting:
		play.inventory_action(slot,kind,item,who)
	else:
		_inventory.rpc_id(SERVER,kind,item,who)

@rpc("any_peer","call_remote","reliable")
func _inventory(kind: String, item: String, who: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and not _leaving and _slots.has(id):
		play.inventory_action(_slots[id],kind,item,who)

func send_worn(number: int) -> void:
	var item: String = play.members[number].story.equipped
	_worn(number,item)
	for id in _slots:
		if id != SERVER:
			_worn.rpc_id(id,number,item)

@rpc("authority","call_remote","reliable")
func _worn(number: int, item: String) -> void:
	if active and play.members.has(number) and (item.is_empty() or Goods.is_wearable(item)):
		play.members[number].body.wear(item)

func trade_action(kind: String, payload: Dictionary) -> void:
	if not active or _leaving:
		return
	if hosting:
		trades.action(slot,kind,payload)
	else:
		_trade.rpc_id(SERVER,kind,payload)

@rpc("any_peer","call_remote","reliable")
func _trade(kind: String, payload: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and not _leaving and _slots.has(id):
		trades.action(_slots[id],kind,payload)

func send_trade(number: int, state: Dictionary, message: String) -> void:
	if number == slot:
		_trade_update(state,message)
	else:
		_trade_update.rpc_id(_slots.find_key(number),state,message)

@rpc("authority","call_remote","reliable")
func _trade_update(state: Dictionary, message: String) -> void:
	if active and not _leaving:
		room.trade_changed(state,message)

func send_market(number: int, message: String, inventory := false, gathered := "") -> void:
	if number == slot:
		_market({},message,inventory,gathered)
	else:
		_market.rpc_id(_slots.find_key(number),play.members[number].story.snapshot(),message,inventory,gathered)

@rpc("authority","call_remote","reliable")
func _market(data: Dictionary, message: String, inventory := false, gathered := "") -> void:
	if not hosting:
		room.story.apply_personal(data)
		if gathered in Goods.GATHERABLE:
			room.forage.mark(room,gathered)
	room._refresh()
	if inventory:
		room.bag_changed(message)
	elif not message.is_empty():
		room.hud.notify(message)

# Only send the transition, with no host path or file details.
func save_status(failed: bool) -> void:
	if room.hud.save_warning.visible==failed:
		return
	room.hud.save_status(failed)
	for id in _slots:
		if id!=SERVER:
			cue(_slots[id],"checkpoint","unsaved" if failed else "")

func cue(number: int, kind: String, detail := "") -> void:
	if number == slot:
		_cue(kind,detail)
	else:
		_cue.rpc_id(_slots.find_key(number),kind,detail)

@rpc("authority","call_remote","reliable")
func _cue(kind: String, detail: String) -> void:
	match kind:
		"notice": room.hud.notify(detail)
		"checkpoint": room.hud.save_status(not detail.is_empty(),true)
		"training": room.training.arrive(detail)
		"revive": room.dining.recovery_notice()
		"meal_done": room.dining.finish_sound()
		"sound": room.fx.action(detail)
		"whistle": room.fx.play(detail)
		"door": room.orbit.show_door(room.outside)
		"hall":
			if menu.is_open() or room.bag.is_open() or room.atlas.visible:
				respond("")
			else:
				room.guild.show_page(detail)
		"lodge","breakfast":
			if menu.is_open() or room.bag.is_open() or room.atlas.visible:
				respond("")
			elif kind=="breakfast":
				room.lodge.show_page("breakfast",JSON.parse_string(detail))
			else:
				room.lodge.show_page(detail)
		"talk","toma_start","toma_reply","life":
			if menu.is_open() or room.bag.is_open() or room.atlas.visible:
				respond("")
			elif kind=="life":
				var page:Dictionary = JSON.parse_string(detail)
				room._talk(page.who,"",0,page)
			elif kind == "toma_start":
				room._talk("toma","",int(detail))
			elif kind == "toma_reply":
				room._talk("toma",detail)
			else:
				room._talk(detail)

func _failed(message := FAILED) -> void:
	if not active and not _leaving:
		failure = message
		_waiting = 0.0
		_cancel.call_deferred()

func _cancel() -> void:
	shutdown()
	entry_error(failure)

func _lost_host() -> void:
	if not active:
		_failed()
	elif not hosting:
		leave(ENDED)

func leave(message := "") -> void:
	if _leaving:
		return
	_leaving = true
	# Never let a closing guest run a solo tick using a replicated seat pose.
	room.set_physics_process(false)
	room.set_process_unhandled_input(false)
	get_tree().set_meta(RETURN_MESSAGE,message)
	_return_home.call_deferred()

func _return_home() -> void:
	shutdown()
	if get_tree().current_scene == room:
		if _from_title:
			get_tree().change_scene_to_file(Entry.TITLE)
		else:
			get_tree().reload_current_scene()

func shutdown() -> void:
	if hosting and active and progress.save(self) != OK:
		get_tree().set_meta(RETURN_MESSAGE,progress.store.warning)
	_waiting = 0.0
	active = false
	hosting = false
	trades.clear()
	if _peer:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_peer.close()
		_peer = null

func _exit_tree() -> void:
	shutdown()
