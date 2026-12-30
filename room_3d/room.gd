extends "res://room_3d/traveller.gd"
## The Sleeping Stag and Lantern Market share one traveller and camera.
const Money := preload("res://room_3d/money.gd")
const Lodging := preload("res://room_3d/lodging.gd")
const Building := preload("res://room_3d/architecture.gd")
const Fixtures := preload("res://room_3d/fixtures.gd")
const Orbit := preload("res://room_3d/orbit.gd")
const Lighting := preload("res://room_3d/lighting.gd")
const Hints := preload("res://room_3d/hints.gd")
const Story := preload("res://room_3d/market_story.gd")
const Hud := preload("res://room_3d/market_hud.gd")
const Party := preload("res://room_3d/party.gd")
const Bag := preload("res://room_3d/bag.gd")
const Forage := preload("res://room_3d/forage.gd")
const WorldTime := preload("res://room_3d/world_time.gd")
const Chat := preload("res://room_3d/neighbour_chat.gd")
const Slots := preload("res://room_3d/solo_slots.gd")
const SOLO_SAVE_INTERVAL := 30.0
const View := preload("res://room_3d/local_view.gd")
const VIEW_SETTINGS := View.FILE
const AUDIO_GAIN := View.LEVELS
var preferences := View.new()
var ambience := Party.Menu.DEFAULT_AMBIENCE
var effects := Party.Menu.DEFAULT_AMBIENCE
var music_level := Party.Menu.DEFAULT_AMBIENCE
const STREET_YAW := -90.0
const EXIT_YAW := -65.0
const STREET_PITCH := 25.0
const Guild := preload("res://room_3d/guild_hall.gd")
var guild := Guild.new()
const Shops := preload("res://room_3d/shop_catalog.gd")
var shops := preload("res://room_3d/market_shops.gd").new()
var tavern := preload("res://room_3d/starling.gd").new()
var fx := preload("res://room_3d/interaction_audio.gd").new()
var lodge := Lodging.new()
var architecture := lodge.house.architecture
var fixtures := lodge.house.fixtures
var light := Lighting.new()
var orbit := Orbit.new()
var hints := Hints.new()
var exit_input := Vector2.ZERO
var exit_walk_yaw := 0.0
var exit_view_yaw := deg_to_rad(EXIT_YAW)
var walls: Array[Node3D] = []
var story := Story.new()
var _food_offer := {}
var hud := Hud.new()
var indoors: Array[Node3D] = []
var save_path := ""
var restore_mouse := false
var interact_queued := false
var party: Party
var bag := Bag.new()
var desk := preload("res://room_3d/counter_desk.gd").new()
var retail := preload("res://room_3d/quay_trade.gd").new()
var housing := preload("res://room_3d/housing.gd").new()
var dining := preload("res://room_3d/table_service.gd").new()
var living := preload("res://room_3d/living_world.gd").new()
var dispatch := preload("res://room_3d/guild_dispatch.gd").new()
const Tin := Story.Order.Tin
var training := preload("res://room_3d/combat_range.gd").new()
var atlas := preload("res://room_3d/town_atlas.gd").new()
var forage := Forage.new()
var deep_view := preload("res://room_3d/deep_view.gd").new()
var depths := preload("res://room_3d/deep_world.gd").new()
var world_time := WorldTime.new()
var _next_sky := 0.0
var _solo_running := false
var whistle := Story.Whistle.new()
var _horse_request := ""
var _next_save := SOLO_SAVE_INTERVAL

func _init() -> void:
	# Interpolate the local traveller only. The camera, streamed sets and
	# network visitors already have their own render or snapshot timing.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	actor.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	town = Town.new()

func _ready() -> void:
	get_window().title = "Starfall  |  Lantern Market"
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var launch_menu := get_tree().current_scene == self and not has_node("/root/OracleProbe")
	_player(0,Looks.load_player() if launch_menu else {})
	lodge.build(self)
	walls = lodge.house.walls
	for part in get_children():
		if part is Node3D and part != $Orbit and part != actor:
			indoors.append(part)
	# The outdoor scenery still uses Lighting's grounding discs and halos.
	# The lodge supplies its own environment and fixtures.
	add_child(light)
	light.soft_circle = lodge.house.shadow
	light.set_process(false)
	add_child(orbit)
	orbit.build(self,$Orbit,true)
	process_priority = orbit.process_priority + 1
	add_child(hints)
	hints.build()
	add_child(hud)
	hud.build()
	hud.chosen.connect(_respond)
	hud.shop_requested.connect(_open_counter)
	add_child(bag)
	bag.build(self)
	desk.build(self)
	housing.build(self)
	retail.build(self)
	seat_notice.connect(hud.notify)
	add_child(town)
	town.hide()
	town.build(self)
	guild.build(self)
	tavern.build(self)
	shops.build(self)
	dining.build(self)
	town.bakery.build(self)
	town.homes.build(self)
	town.supper.build(self)
	fx.build(self)
	passage.build(self)
	add_child(atlas)
	atlas.build(self)
	# Rain and shift changes can send several residents home on the same tick.
	# The shared walking grid needs the complete static town, including forage.
	atlas.routes.build(town)
	add_child(training)
	training.build(self)
	living.build(self)
	depths.build(self)
	if get_tree().current_scene == self:
		preferences.read()
	training.load_preferences(preferences.config)
	set_view_distance(preferences.distance,false)
	set_camera_assist(preferences.assist,false)
	set_entry_guidance(preferences.guide,false)
	set_ambience(preferences.ambience,false)
	set_effects(preferences.effects,false)
	set_music(preferences.music,false)
	# Update rain, water and panes immediately, including on the paused title.
	EventBus.reduced_motion_changed.connect(refresh_weather.unbind(1))
	refresh_weather()
	# The controller probe runs in a private copy and goes straight to solo.
	if launch_menu:
		lodge.frame_title()
		setup_menu(false)
	else:
		begin_solo()

func _process(delta: float) -> void:
	retail.present(delta)
	if shop_id:
		shops.update_view(delta)
	elif in_tavern:
		tavern.update_view(delta)
	elif in_guild:
		guild.update_view(delta)
	else:
		lodge.update_view(delta)
	deep_view.frame(self,delta)
	hud.food.sync(story)
	if _solo_running or (party and party.active):
		dining.suggest()
	town.entries.present(self)
	hud.hearth.update(self,hud,delta)
	fx.advance()
	if party and party.active:
		for member in party.play.members.values():
			member.body.rain_gear()
	else:
		rain_gear()

func setup_menu(load_profile := true) -> void:
	_solo_running = false
	if load_profile:
		apply_look(Looks.load_player())
	party = Party.new()
	party.name = "Party"
	add_child(party)
	party.menu.character = look.duplicate()
	party.menu.character_saved.connect(_edited_look)
	party.menu.preview_requested.connect(apply_look)
	party.build(self)
	party.menu.assist_outdoors = orbit.assist_outdoors
	party.menu.camera_selected.connect(set_camera_assist)
	party.menu.guide_entries = orbit.guide_entries
	party.menu.guidance_selected.connect(set_entry_guidance)
	party.menu.set_distance(town.stream.distance)
	party.menu.distance_selected.connect(set_view_distance)
	party.menu.ambience = ambience
	party.menu.ambience_selected.connect(set_ambience)
	party.menu.effects = effects
	party.menu.effects_selected.connect(set_effects)
	party.menu.music_level = music_level
	party.menu.music_selected.connect(set_music)

func _edited_look(appearance: Dictionary) -> void:
	apply_look(appearance)
	if _solo_running:
		_save()

func set_ambience(level: int, persist := true) -> void:
	ambience = View.sound(level)
	View.gain(&"Ambience",ambience)
	if persist:
		_save_preferences()

func set_effects(level: int, persist := true) -> void:
	effects = View.sound(level)
	View.gain(&"SFX",effects)
	if persist:
		_save_preferences()

func set_music(level: int, persist := true) -> void:
	music_level = View.sound(level)
	View.gain(&"Music",music_level)
	if persist:
		_save_preferences()

func set_view_distance(index: int, persist := true) -> void:
	if index < 0 or index >= Town.Stream.FAR_METRES.size():
		index = Town.Stream.DEFAULT
	town.stream.configure(index,orbit.lens,town.sky,Town.MIST_DENSITY)
	if party:
		party.menu.set_distance(index)
	if persist:
		_save_preferences()

func set_entry_guidance(enabled: bool, persist := true) -> void:
	orbit.guide_entries = enabled
	if not enabled:
		orbit.lodge_camera.take_control()
		orbit.pan_time = orbit.PAN_TIME
	if party:
		party.menu.guide_entries = enabled
	if persist:
		_save_preferences()

func set_camera_assist(enabled: bool, persist := true) -> void:
	orbit.assist_outdoors = enabled
	town.sight.reset()
	if party:
		party.menu.assist_outdoors = enabled
	if persist:
		if _solo_running and story.arrival:
			story.arrival.assisted = enabled
			_save()
		else:
			preferences.assist = enabled
			_save_preferences()

# These controls belong to this device and never travel with a co-op save.
func _save_preferences() -> void:
	preferences.config.set_value("training","bow_from_box",training.prefer_box)
	preferences.guide = orbit.guide_entries
	preferences.distance = town.stream.distance
	preferences.ambience = ambience
	preferences.effects = effects
	preferences.music = music_level
	if preferences.write()!=OK:
		hud.notify("Could not save settings. Applied for this visit.")

func begin_solo(slot: int = 0, fresh := false, rehearsal := false) -> void:
	if rehearsal and (not fresh or slot!=0 or not party or not party.touring):
		return
	if fresh and ((not rehearsal and (slot<Slots.FIRST or Slots.occupied(slot))) or not story.start_adventurer()):
		party.entry_error("Couldn’t start a new game. Existing saves are untouched.")
		return
	ride.release(self)
	_horse_request = ""
	if rehearsal:
		save_path = ""
	elif slot > 0:
		save_path = Slots.path(slot)
	elif get_tree().current_scene == self:
		save_path = Story.SAVE
	var message := "Welcome to Oak   ·   Item Box → Whistle to find your horse" if fresh else story.restore(save_path)
	if slot > 0 and story.save_locked:
		save_path = ""
		party.entry_error("Couldn’t open that save. Its files are untouched.")
		return
	_solo_running = true
	if story.arrival:
		set_camera_assist(story.arrival.assisted,false)
	if not story.traveller.is_empty():
		apply_look(story.traveller)
	elif slot == Slots.FIRST and Slots.occupied(slot):
		apply_look(Looks.legacy_player())
	if not story.saved_time.is_empty():
		world_time.restore(story.saved_time)
	training.field.wildlife.restore(story.saved_habitats)
	depths.restore(story.saved_depths)
	housing.restore(story.saved_homes)
	retail.restore(story.saved_wares)
	forage.restore_local(story.saved_cooldowns)
	refresh_weather()
	town.schedule.update(0,null,false)
	town.homes.settle()
	dispatch.open(self)
	if not living.start(story.saved_living):
		story.save_locked = true
		message = "Couldn’t read the travel ledger. Autosave off."
	hud.save_status(story.save_locked)
	wear(story.equipped)
	_refresh()
	if story.in_guild or story.in_tavern or story.shop_id:
		var p := story.indoor_point
		housing.resume(self,story,"host",Vector3(p[0],p[1],p[2]) if p.size()==3 else Vector3.INF,story.in_tavern,story.shop_id)
	elif story.outside:
		_travel(true,false)
		var p := story.street_point
		if p.size()==3 and not depths.resume(self,Vector3(p[0],0,p[1]),0) and restore_street(Vector3(p[0],0,p[1])):
			actor.rotation.y = p[2]
			actor.reset_physics_interpolation()
			orbit.yaw = actor.rotation.y+PI
			orbit._frame(1.0)
	else:
		var p := story.indoor_point
		lodge.place(self,story,Vector3(p[0],p[1],p[2]) if p.size()==3 else Vector3.INF)
	_refresh()
	if message:
		hud.notify(message)
	if get_tree().current_scene == self and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _block(root: Node3D, size: Vector3, round_base := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	if round_base:
		var cylinder := CylinderShape3D.new()
		cylinder.height = size.y
		cylinder.radius = size.x*.5
		collision.shape = cylinder
	else:
		var block := BoxShape3D.new()
		block.size = size
		collision.shape = block
	collision.position.y = size.y*.5
	body.add_child(collision)
	root.add_child(body)
	return body

func wants_run() -> bool:
	return Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed(&"sprint")

func _walk(delta: float, axis: Vector2) -> float:
	var heading_yaw: float = orbit.walk_yaw(axis)
	var run := wants_run()
	var motion := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,heading_yaw)
	return move_body(delta,motion,run and Story.Meals.can_run(story,ride.mounted))

func refresh_weather() -> void:
	var sky := world_time.weather()
	living.public_life.clock(world_time.elapsed_seconds())
	fixtures.set_hour(world_time.hour())
	town.apply_weather(world_time.hour(),sky.x,sky.y)
	hud.set_world_time(world_time.day,world_time.hour(),WorldTime.description(sky))
	_next_sky = WorldTime.SKY_INTERVAL

func _physics_process(delta: float) -> void:
	# The clock runs through local menus and interiors in a hosted world.
	# Loading and the title screen must never advance a saved world.
	if (party and party.active) or (_solo_running and not (party and party.menu.is_open())):
		world_time.advance(delta)
		retail.advance()
		housing.advance()
		if not (party and (party.active or party.touring)):
			dining.solo(delta)
		_next_sky -= delta
		if _next_sky <= 0.0:
			refresh_weather()
		if _solo_running and not save_path.is_empty() and not story.save_locked:
			_next_save -= delta
			if _next_save <= 0.0:
				_save()
	if party and (party.active or party.menu.is_open()):
		if not party.active and not _solo_running and not Settings.reduced_motion:
			model.pose(delta,0,0)
		party.tick(delta)
		return
	if _horse_request:
		var command := _horse_request
		_horse_request = ""
		inventory_action(command,story.horse)
	ride.walk_with(self,delta)
	if bag.is_open() or atlas.visible or desk.panel.is_open():
		ride.pose(self,delta,0.0,smoothstep(0,1,sit_amount),0)
		return
	# Seat clearance is a physics query. Resolve the key press here.
	if interact_queued:
		interact_queued = false
		interact()
		# Entering a Keeper visit detaches this body's physics space.
		if party and (party.vault_visit or party.menu.is_open()):
			return
	portal.step(self,delta)
	passage.advance(self,delta)
	var axis := read_axis()
	if passage.crossing:
		return
	if hud.panel.visible or desk.panel.is_open():
		ride.pose(self,delta,0.0,smoothstep(0,1,sit_amount),0)
		return
	var speed := 0.0
	var steering := 0.0
	if rest_left>0:
		lodge.step(self,delta)
	elif occupied != null:
		speed = _seat_step(delta)
	else:
		var previous_yaw := actor.rotation.y
		speed = _walk(delta,axis)
		lodge.step(self,delta)
		steering = angle_difference(previous_yaw, actor.rotation.y) / (TURN_RATE * delta)
		if portal.crossed(self):
			portal.arrive(self,self,story)
			_save()
			update_prompts()
			return
		passage.check_crossing(self)
		if passage.crossing and not outside:
			exit_input = axis.normalized()
			exit_walk_yaw = orbit.yaw
		nearby = nearest_chair()
	ride.pose(self,delta,speed,smoothstep(0,1,sit_amount),steering)
	update_prompts()

# A held forward stride through a public door continues onto the
# pavement. Share the inn's release and turning rules in solo and co-op.
func leave_branch(shop:String) -> void:
	var axis := read_axis().normalized()
	if axis.dot(Vector2.UP)>=Passage.STRAIGHT_AHEAD:
		exit_input = axis
		exit_walk_yaw = 0. if shop in Shops.NORTH_FACING else PI
		exit_view_yaw = orbit.yaw

func read_axis() -> Vector2:
	var axis := training.walk() if training.eligible(self) else Input.get_vector(&"move_left",&"move_right",&"move_up",&"move_down")
	# Keep a held stride in the original direction across the camera cut.
	if not exit_input.is_zero_approx() and (axis.normalized().dot(exit_input) < Passage.STRAIGHT_AHEAD
			or (outside and not is_equal_approx(orbit.yaw,exit_view_yaw))):
		exit_input = Vector2.ZERO
	return axis

func update_prompts() -> void:
	town.contact_name = ""
	var prompt := ""
	if outside and not occupied:
		prompt = depths.prompt(self,story)
		if not prompt:
			prompt = ride.prompt(self,hints.using_pad)
	if prompt or (outside and depths.local()>=0):
		hints.update_hint(false,false,prompt)
		if ride.mounted and actor.velocity.length()>ride.TROT*.55 and not hints.pinned:
			hints.bar.hide()
		hud.guide(self)
		return
	if living.safety.reachable(self):
		prompt = "Help Fenn to safety"
	elif portal.opening and actor.position.distance_to(portal.origin)<=portal.HANDLE:
		prompt = portal.prompt()
	elif not occupied and passage.in_reach(self):
		if lodge.needs_checkout(self,story):
			prompt = "Return key to leave" if passage.opening else Lodging.KEY_DROP
		else:
			prompt = passage.prompt()
	elif outside:
		var who := town.nearest()
		if who in town.speakers or who in town.workers:
			town.contact_name = who
		prompt = Town.PROMPTS.get(who,"")
		if who in town.watch.posts:
			prompt = "Talk to "+town.watch.posts[who].sentry+"   ·   Road watch"
		elif town.kitchens.owns(who):
			prompt = town.kitchens.prompt(who)
		elif who in town.guild_posts.offices:
			prompt = Town.Posts.Orders.city_at(who)+" Guild   ·   Local work & services"
		elif who==Tin.SUNCREST:
			prompt = "Suncrest Guild   ·   Read linked requests"
		elif who==Tin.HOLLOW:
			prompt = "Bluebell Hollow   ·   Guild relay"
		if who=="bridge" and story.target()=="bridge":
			prompt = "Inspect the beacon"
		if who=="guild":
			prompt = "Enter the guild   ·   %s   Read note"%("X" if hints.using_pad else "F")
		elif who in town.workers:
			prompt = "Talk to "+who.capitalize()
		elif who in Shops.Row.IDS:
			prompt = housing.door(who)
		elif who==Shops.Stores.ID:
			prompt = retail.door()
		elif who in Shops.NAMES:
			prompt = "Enter "+Shops.NAMES[who]
		elif who=="starling":
			prompt = "Enter The Starling"
		elif who=="scribe":
			prompt = "Ink & Quill   ·   Permits and deliveries   ·   I / Y Shop"
		elif who in Bag.VENDORS:
			prompt += "    ·    "+("Y" if hints.using_pad else "I")+"   Shop"
		elif prompt == "":
			var item := forage.nearest(self)
			if item:
				prompt = ("Pick " if item in Story.Meals.RESTORE else "Gather ")+Story.Goods.ITEMS[item].name.to_lower()
				if story.can_eat_here(item):
					prompt = "Item Box full   ·   Eat here   +%d%%"%Story.Meals.RESTORE[item]
				elif not Story.Goods.can_add(story,item):
					prompt = "Make space in your Item Box first"
				elif item in Story.Meals.RESTORE:
					prompt += "   ·   Eat from Item Box  "+("Y" if hints.using_pad else "I")
			elif not nearby:
				var neighbour := town.neighbour_at(actor.position)
				if neighbour:
					town.contact_name = neighbour
					prompt = "Check the honesty tray" if neighbour==living.Watch.TRAY else "Talk to "+neighbour.capitalize()
	elif shop_id and not occupied:
		prompt = "Ask to join Lyra and Zella" if town.supper.ask_first(self) else shops.prompt(self)
	elif in_tavern and not occupied:
		prompt = tavern.PROMPTS.get(tavern.target(self),"")
	elif in_guild and not occupied:
		prompt = Guild.PROMPTS.get(guild.target(self),"")
	elif not occupied:
		prompt = lodge.prompt(self,story)
	if occupied:
		prompt = dining.hint()
		if _can_read_here():
			prompt = ("X" if hints.using_pad else "F")+"  Road book"
		elif town.supper.invited(self):
			var chat := ("X" if hints.using_pad else "F")+"  Join in"
			var order := ("Y" if hints.using_pad else "I")+"  Order tea"
			prompt = chat+("    ·    "+order if dining.code(occupied)==0 and town.juno_inside else "")
	hints.update_hint(sitting and sit_amount==1.0,occupied == null and nearby != null,prompt)
	hud.guide(self)

func _can_read_here() -> bool:
	return party!=null and sitting and sit_amount==1.0 and occupied!=null and occupied.has_meta(&"road_page")

func _refresh() -> void:
	town.refresh(story)
	shops.parcel.visible = story.order.tin.stage<=Tin.Stage.RESERVED
	atlas.delivery_route(story.flour.carrying())
	atlas.parcel_route(story.order.tin.destination())
	hud.papers.update_posting()
	bag.update_guild()
	lodge.house.supper_tray.visible = story.evening.supper
	lodge.house.runner.refresh(story.apron)
	hud.cloth.refresh()
	guild.seal.visible = story.order.signed_sheet==Story.Order.PAID
	hud.set_wallet(story.coins)
	hud.guide(self)

func _capture_solo() -> void:
	story.traveller = look.duplicate()
	story.saved_time = world_time.snapshot()
	story.saved_cooldowns = Forage.remaining(self)
	story.saved_habitats = training.field.wildlife.snapshot()
	story.saved_depths = depths.book.snapshot()
	story.saved_homes = housing.book.records.duplicate(true)
	story.saved_wares = retail.book.snapshot()
	story.saved_living = living.snapshot()
	var p := lodge.checkpoint(self)
	if outside:
		p = street_checkpoint(p)
		story.street_point = [p.x,p.z,actor.rotation.y]
	else:
		story.indoor_point = [p.x,p.y,p.z]

func _save() -> void:
	if party and (party.active or party.touring):
		return
	_capture_solo()
	_next_save = SOLO_SAVE_INTERVAL
	if save_path.is_empty():
		return
	var failed := story.save(save_path)!=OK
	hud.save_status(failed)
	if failed:
		hud.notify("Could not save this visit. Check disk space and file access.")

func _travel(to_street: bool, checkpoint := true) -> void:
	# Keeping the same player preserves the model, controls and camera zoom.
	# Each side of the door has a safe landing, also used when reloading.
	portal.reset(self)
	exit_view_yaw = deg_to_rad(EXIT_YAW)
	outside = to_street
	story.outside = outside
	nearby = null
	if not outside:
		town.north.route = ""
	# Lodge and street share space. Only outdoor walkers should see the player.
	actor.collision_layer = Town.STREET_PLAYER if outside else INDOOR_PLAYER
	actor.collision_mask = Town.STREET if outside else FURNITURE_LAYER | PERIMETER_LAYER | Lodging.LOCKS
	if checkpoint:
		actor.position = passage.landing(actor.position.x,outside)
		if outside and orbit.guide_entries:
			# Looking straight out would place the lens behind the storefront.
			orbit.yaw = deg_to_rad(EXIT_YAW)
			orbit.pan_time = orbit.PAN_TIME
	else:
		actor.position = Town.OUTSIDE if outside else SPAWN
		actor.rotation.y = deg_to_rad(STREET_YAW)+PI if outside else PI
		orbit.yaw = deg_to_rad(STREET_YAW if outside else orbit.START_YAW)
		orbit.pitch = deg_to_rad(STREET_PITCH if outside else orbit.START_PITCH)
	actor.reset_physics_interpolation()
	for part in indoors:
		part.visible = not outside
	light.visible = not outside
	town.visible = outside
	orbit.lens.environment = town.sky if outside else null
	orbit.reveal = false
	orbit._frame(1.0)
	_refresh()
	hud.reveal()
	if checkpoint:
		_save()

func interaction_point(body, who: String) -> Vector3:
	if who==Story.After.TABLE:
		return Shops.ORIGINS.tea+town.supper.center()
	if body.shop_id in Shops.Branch.IDS:
		return shops.branches.point(body,who)
	if body.shop_id:
		return Shops.ORIGINS[body.shop_id]+Shops.POINTS[body.shop_id][who]
	return town.marker(who) if body.outside else tavern.ORIGIN+(tavern.GUEST if who=="toma" else tavern.POINTS[who])

func _talk(who: String, step := "", host_day := 0, private_page := {}) -> void:
	town.north.route = ""
	town.chatting = who
	if step.is_empty():
		fx.greet(who)
		if who == Story.TOMA:
			story.toma.begin(host_day if host_day else world_time.day)
	else:
		story.toma.step = step
	restore_mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	actor.velocity = Vector3.ZERO
	var point := interaction_point(self,who)
	var to: Vector3 = point-actor.position
	if not occupied:
		actor.rotation.y = atan2(to.x,to.z)
	if who in Story.After.PAGES:
		story.after.context(self,self)
	hints.hide()
	if who==Story.BOARD:
		fx.play("paper")
		hud.show_board(false)
	elif who in town.guild_posts.offices:
		fx.play("paper")
		hud.show_board(true)
		hud.papers.open_desk(Town.Posts.Orders.city_at(who))
	elif who==Tin.SUNCREST:
		fx.play("paper")
		hud.show_board(true,true)
		if shop_id in Shops.Branch.HALLS:
			hud.papers.open_desk(Town.Posts.Orders.SUN)
	elif who==Tin.HOLLOW:
		var letter:Dictionary = private_page if private_page else dispatch.post_page(-1,story)
		hud.show_page("board",letter)
		hud.nameplate.text = letter.title
		hud.role.text = letter.role
	elif who==Story.After.TABLE:
		if not story.after.supper:
			fx.encore(story.after.rehearsal)
		hud.show_page("board",story.page(who))
		hud.nameplate.text = story.after.speaker().capitalize()
		hud.role.text = "After hours"
	elif who in town.watch.posts:
		town.watch.talk(self,who)
	elif who==Shops.Branch.CHART:
		shops.branches.chart()
	elif shop_id and who!="kit" and not town.kitchens.owns(who):
		shops.show_page(who)
	elif town.kitchens.owns(who):
		var menu:Dictionary = private_page if private_page else town.kitchens.offer(_food_offer,who,story,world_time)
		hud.show_page("board",menu)
		hud.nameplate.text = menu.title
		hud.role.text = menu.role
	elif not private_page.is_empty() or living.owns(who):
		var sheet:Dictionary = private_page if not private_page.is_empty() else living.page(who,self,story)
		hud.show_page("board",sheet)
		hud.nameplate.text = sheet.title
		hud.role.text = sheet.role
	elif who in town.locals:
		_neighbour_reply(who)
	elif who=="scribe":
		var desk := story.page(who)
		desk.line += "\n"+town.schedule.directions()
		hud.show_page("board",desk)
		hud.nameplate.text = "Ink & Quill"
		hud.shop.show()
	elif who in ["bar","fire","songs"]:
		tavern.show_page(who)
	else:
		var page := story.page(who)
		if who=="bess" and not story.order.tin.carrying() and story.order.tin.stage<Tin.Stage.RETURNED:
			page.line = living.mill_note()+page.line
		if who=="toma" and step.is_empty() and story.order.tin.destination()!=Tin.QUILL:
			page.line = town.schedule.greeting()+page.line
		if who=="mara":
			page.line = town.schedule.mara_greeting()+page.line
		hud.show_page(who,page)
		if in_tavern:
			hud.shop.hide()
	if outside:
		orbit.conversation(who)

func _neighbour_reply(who: String, topic := "") -> void:
	story.ties.context(self)
	var page := story.page(who) if who in Story.Ties.PAIR or who in Story.After.PAGES else Town.Neighbours.greeting(who,world_time.hour(),town.raining)
	hud.show_page("board",Chat.follow(who,page,topic))
	hud.nameplate.text = who.capitalize()
	hud.role.text = Town.Neighbours.PLANS[who][0]

func _respond(action: String, dismiss := false) -> void:
	if not hud.panel.visible:
		return
	if town.chatting==Story.Whistle.VISIT:
		if dismiss:
			whistle.confirming = false
		whistle.choose(self,action)
		return
	if town.chatting==town.supper.INVITE:
		town.supper.accept(action)
		return
	if not dismiss and lodge.confirm_desk(action):
		return
	if action==Story.Apron.VIEW and lodge.focus=="breakfast":
		hud.cloth.unfold(story)
		return
	var who := town.chatting
	if who in town.locals and action in Chat.ANSWERS and not living.owns(who):
		_neighbour_reply(who,action)
		return
	if who==dining.ORDER:
		dining.choose(action)
		return
	var station := guild.focus
	guild.focus = ""
	var furnishing := lodge.focus
	lodge.focus = ""
	town.chatting = ""
	hud.panel.hide()
	hints.show()
	if restore_mouse and get_window().has_focus():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	orbit._frame(1.0)
	if who in town.watch.posts:
		if party and party.active:
			party.respond("")
		return
	if who==Shops.Branch.CHART:
		if party and party.active:
			party.respond("")
		shops.branches.choose(action)
		return
	if station==Story.Order.MAP and action in Story.Order.ROUTES:
		if party and party.active:
			party.respond("")
		town.north.pin(action)
		hud.notify("Route pinned   ·   Leave through the Central Square doors")
		return
	# Directions only change this player's compass. Close the conversation
	# on the host without filing an errand or handing back a room key.
	if action=="find_suncrest" and who=="bridge":
		if party and party.active:
			party.respond("")
		if atlas.mark(atlas.ROAD.COURT,atlas.ROAD.PIN):
			hud.notify("Follow the trail to Suncrest Oven")
		return
	if (action=="find_guild" and furnishing=="desk") or (action=="find_bridge" and who=="guild"):
		if party and party.active:
			party.respond("")
		hud.notify(town.north.directions(action))
		return
	if party and party.active:
		party.respond(action)
		return
	if town.kitchens.owns(who):
		var receipt := town.kitchens.serve(_food_offer,who,action,self,story,world_time)
		if receipt:
			_refresh()
			hud.notify(receipt)
			_save()
		elif action:
			hud.notify("The offer changed   ·   Check the counter again")
		return
	if action.is_empty():
		return
	if living.owns(who):
		var message := living.answer(who,action,self,story)
		if message:
			_refresh()
			hud.notify(message)
			_save()
		return
	if station:
		if not in_guild or guild.target(self)!=station:
			return
		who = station
	if furnishing:
		if lodge.target(self,story)!=furnishing:
			return
		var notice := lodge.answer(story,furnishing,action)
		if notice:
			fx.action("book" if action.begins_with(Story.Apron.SEW) else action)
			_refresh()
			hud.notify(notice)
			_save()
		return
	if who=="bess" and (not outside or town.nearest_at(actor.position,who)!="bess"):
		return
	if action.begins_with(Story.Order.Records.ACTION):
		dispatch.office(self,story,who,action)
		return
	if action.begins_with(Tin.PREFIX):
		if station or (outside and town.nearest_at(actor.position,who)==who) or (
				shop_id and shops.target(self)==who) or (in_tavern and tavern.target(self)==who):
			dispatch.answer(self,story,who,action)
		return
	if who in Story.Ties.PAIR:
		story.ties.context(self)
	if who in Story.After.PAGES:
		story.after.context(self,self)
	var balance_before := story.coins
	var result := story.act(who,action)
	if result and action=="register" and who==Story.Order.DESK:
		story.order.book.admitted = world_time.day
	if result.is_empty():
		return
	if action==Story.Evening.LIGHT or action in Story.After.CHAT:
		fx.action(action)
	elif who in ["service","press","bouquet","anvil","loom","easel"]:
		fx.action(who)
	story.order.pay(story)
	_refresh()
	if story.coins != balance_before and action not in ["register","collect"]:
		result += "     "+Money.change(story.coins-balance_before)
	if Story.Ward.keep_talking(who,action) or (who==Story.After.TABLE and action=="route"):
		_talk(who)
	elif who == Story.TOMA and action.begins_with("lunch_"):
		_talk(who,story.toma.step)
	else:
		hud.notify(result)
	_save()

func vendor_here() -> String:
	return vendor_for(self)

func vendor_for(body) -> String:
	if body.ride.mounted:
		return ""
	if body.shop_id:
		return Shops.VENDORS.get(shops.target(body),"")
	var who := town.nearest_at(body.actor.position) if body.outside else ""
	if who=="scribe":
		return Story.TOMA
	return who if who in Bag.VENDORS else ""

func _open_counter() -> void:
	if hud.panel.visible:
		_respond("")
	bag.open(true)

func sound_whistle() -> void:
	if story.horse.is_empty():
		return
	var command := Story.Whistle.RECALL if ride.index>=0 else Story.Whistle.CALL
	if party and party.active:
		inventory_action(command,story.horse)
	else:
		_horse_request = command

func inventory_action(kind: String, item: String, who := "") -> void:
	if party and party.active:
		party.inventory_action(kind,item,who)
		return
	if kind in Story.Whistle.REQUESTS:
		var old_id := ride.index
		var previous := story.horse
		var receipt := Story.Whistle.request(self,story,kind,item)
		if old_id!=ride.index:
			fx.play("recall" if ride.index<0 else "call")
		if previous!=story.horse:
			_refresh()
			_save()
		bag_changed(receipt)
		return
	if kind in Lodging.STORAGE_ACTIONS:
		var receipt := lodge.transfer(self,story,kind,item) if bag.storage else ""
		if receipt:
			_refresh()
			_save()
		bag_changed(receipt if receipt else "Check your room, item and stack space.")
		return
	if (kind in ["buy","sell"] and (who.is_empty() or who != vendor_here())) or (
			kind in ["gather","eat_here"] and (not outside or ride.mounted or forage.nearest(self) != item)):
		bag_changed("Move closer and try again.")
		return
	var message := story.inventory_action(kind,item,who)
	if message.is_empty():
		bag_changed("Check your Item Box and wallet.")
		return
	if kind in ["gather","eat_here"]:
		forage.mark(self,item)
	wear(story.equipped)
	_refresh()
	bag_changed(message)
	_save()

func bag_changed(message: String) -> void:
	bag.changed(message)

func trade_changed(state: Dictionary, message: String) -> void:
	if state.get("stage","") == "incoming" and (
			party.menu.is_open() or atlas.visible or desk.panel.is_open() or hud.panel.visible
			or occupied or passage.crossing):
		party.trade_action("cancel",{"id":state.id,"revision":state.revision})
		return
	bag.receive(state,message)

func public_entrance(body) -> String:
	if body.portal.opening and body.actor.position.distance_to(body.portal.origin)<=body.portal.HANDLE:
		return body.portal.id
	if body.outside:
		var key := town.nearest_at(body.actor.position)
		return key if key in town.entries.outside else ""
	if body.in_guild and guild.target(body)==Story.Order.EXIT:
		return "guild"
	if body.in_tavern and tavern.target(body)=="street":
		return "starling"
	if body.shop_id and shops.target(body)=="street":
		return body.shop_id
	return ""

func interact() -> void:
	if hud.panel.visible or bag.is_open() or atlas.visible or desk.panel.is_open() or passage.crossing:
		return
	if occupied:
		if sit_amount == 1.0:
			_stand()
		return
	if depths.interact(0,self,story):
		return
	if living.safety.help(self,story):
		return
	var riding_note := ride.interact(self,story)
	if riding_note:
		if riding_note!=ride.MOUNTED:
			hud.notify(riding_note)
		return
	if passage.in_reach(self):
		if lodge.needs_checkout(self,story):
			hud.notify(lodge.check_out(story))
			_save()
			if passage.opening:
				return
		passage.toggle(self)
		return
	var entrance := public_entrance(self)
	if housing.use(0,self,story,entrance):
		return
	if entrance:
		if portal.toggle(self,entrance):
			if portal.opening:
				portal.look(self)
		else:
			hud.notify("Step back to close the door")
		return
	if outside:
		var who := town.nearest()
		if who:
			_talk(who)
			return
		var item := forage.nearest(self)
		if item:
			inventory_action("eat_here" if story.can_eat_here(item) else "gather",item)
			return
		var neighbour := town.neighbour_at(actor.position)
		if neighbour and not nearest_chair():
			_talk(neighbour)
			return
	elif shop_id:
		if shop_id==Shops.Stores.ID:
			desk.start(0)
			return
		var spot := shops.target(self)
		if spot!="seat":
			if spot:
				_talk(spot)
			return
	elif in_tavern:
		var spot := tavern.target(self)
		if spot and spot!="seat":
			_talk(spot)
			return
		if spot!="seat":
			return
	elif in_guild:
		var station := guild.target(self)
		if station in Guild.NAMES:
			guild.show_page(station)
			return
		if station!="seat":
			return
	else:
		var furnishing := lodge.target(self,story)
		if furnishing in Lodging.DIALOGUES:
			lodge.show_page(furnishing)
			return
		if furnishing!=Lodging.SEAT:
			var notice := lodge.use(self,story,furnishing)
			if notice:
				fx.action(furnishing)
				hud.notify(notice)
				_save()
			return
	var target := nearest_chair()
	if not target:
		return
	actor.velocity = Vector3.ZERO
	occupied = target
	sitting = true
	_plan_approach()
	if occupied:
		orbit.show_seat(occupied)

func _unhandled_input(event: InputEvent) -> void:
	if desk.panel.is_open():
		return
	if event is InputEventKey and event.echo:
		return
	if bag.is_open():
		if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
			orbit.fullscreen()
		return
	if party and party.handle_menu(event):
		return
	if atlas.handle(event):
		get_viewport().set_input_as_handled()
		return
	if (event is InputEventKey and event.pressed and event.keycode == KEY_I) or (
			event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y):
		if hud.panel.visible and hud.papers.visible and hud.papers.guild:
			hud.key(event)
		elif not hud.panel.visible and town.supper.invited(self):
			dining.menu()
		elif not passage.crossing and not occupied and rest_left==0:
			_open_counter()
		return
	if hud.panel.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
			orbit.fullscreen()
		else:
			hud.key(event)
	elif not occupied and shop_id in Shops.Row.IDS and (
			(event is InputEventKey and event.pressed and event.keycode==KEY_F) or
			(event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_X)):
		desk.inspect()
	elif occupied and ((event is InputEventKey and event.pressed and event.keycode==KEY_F) or
			(event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_X)):
		if _can_read_here():
			party.read_at_table()
		elif town.supper.invited(self):
			if party and party.active:
				party.join_table()
			else:
				_talk(Story.After.TABLE)
		else:
			dining.menu()
	elif outside and story.horse and not occupied and not passage.crossing and (
			(event is InputEventKey and event.pressed and event.keycode==KEY_H) or
			(event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_DPAD_LEFT)):
		sound_whistle()
	elif not ride.mounted and ride.index>=0 and ride.nearby(self)==ride.index and (
			(event is InputEventKey and event.pressed and event.keycode==KEY_F) or
			(event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_X)):
		sound_whistle()
	elif outside and not ride.mounted and not occupied and not portal.opening and (
			(event is InputEventKey and event.pressed and event.keycode==KEY_F) or
			(event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_X)) and town.nearest() in Shops.Row.IDS:
		desk.inspect()
	elif outside and not ride.mounted and not occupied and not portal.opening and town.nearest()=="guild" and (
			(event is InputEventKey and event.pressed and event.keycode==KEY_F) or
			(event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_X)):
		if party and party.active:
			party.read_note()
		else:
			_talk("guild")
	elif training.handle(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"interact") and not (event is InputEventKey and event.alt_pressed):
		if whistle.browse(self):
			return
		if town.supper.ask_first(self):
			town.supper.offer()
		else:
			interact_queued = true
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		hints.toggle()
	else:
		orbit.handle(event)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_node_ready():
			training.interrupt()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	shops.branches.close_views()
	if _solo_running and not save_path.is_empty() and not story.save_locked:
		_capture_solo()
		if story.save(save_path) != OK:
			push_warning("Could not save Starfall solo progress on exit.")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
