extends "res://room_3d/traveller.gd"
## Standalone shop and town. Never read or write the seven-week campaign.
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
const SOLO_SAVE_INTERVAL := 30.0
const VIEW_SETTINGS := "user://starfall_view.cfg"
const STREET_YAW := -90.0
const EXIT_YAW := -65.0
const STREET_PITCH := 25.0
const DESK := Vector3(0,0,-1.52)
const HEARTH := Vector3(4.76,0,-5.29)
const TABLE := Vector3(-4.21,0,1.26)
const READER := Vector3(0,0,-3.14)
const GUEST := Vector3(0,0,.10)
const LOUNGE_W := Vector3(-5.09,0,.19)
const LOUNGE_E := Vector3(-3.26,0,2.08)
const WALL_DEPTH := .38
const SHELF_SIZE := Vector3(2.45,3.15,.60)
const HEARTH_SIZE := Vector3(2.65,4.4,1.02)
const PLANT_SIZE := Vector3(.73,1.55,.73)

var architecture := Building.new()
var furniture := Furniture.new()
var fixtures := Fixtures.new()
var light := Lighting.new()
var orbit := Orbit.new()
var hints := Hints.new()
var exit_input := Vector2.ZERO
var exit_walk_yaw := 0.0
var walls: Array[Node3D] = []
var story := Story.new()
var hud := Hud.new()
var indoors: Array[Node3D] = []
var save_path := ""
var restore_mouse := false
var interact_queued := false
var party: Party
var bag := Bag.new()
var forage := Forage.new()
var world_time := WorldTime.new()
var _next_sky := 0.0
var _solo_running := false
var _next_save := SOLO_SAVE_INTERVAL

func _init() -> void:
	town = Town.new()

func _ready() -> void:
	get_window().title = "Starfall  |  Lantern Market"
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var floor_root := kit.group(self,"Floor")
	architecture.floorboards(kit,floor_root)
	kit.batch(floor_root)
	for i in 4:
		var angle := i*PI*.5
		var offset := (Building.DEPTH if i%2==0 else Building.WIDTH)*.5
		var length := Building.WIDTH if i%2==0 else Building.DEPTH
		var wall := kit.group(self,"Wall",Vector3.FORWARD.rotated(Vector3.UP,angle)*offset)
		wall.rotation.y = angle
		architecture.wall(wall,i)
		walls.append(wall)
		if i == 2:
			var span := (length+1)*.5-Passage.JAMB
			for side in [-1,1]:
				var edge := _block(wall,Vector3(span,Building.HEIGHT,WALL_DEPTH))
				edge.position = Vector3(side*(Passage.JAMB+span*.5),0,.06)
				edge.collision_layer = PERIMETER_LAYER
		else:
			var edge := _block(wall,Vector3(length+1,Building.HEIGHT,WALL_DEPTH))
			edge.position.z = .06
			edge.collision_layer = PERIMETER_LAYER
	_furnish()
	for part in get_children():
		if part is Node3D and part != $Orbit:
			indoors.append(part)
	var launch_menu := get_tree().current_scene == self and not has_node("/root/OracleProbe")
	_player(0,Looks.load_player() if launch_menu else {})
	add_child(light)
	light.build(self)
	add_child(orbit)
	orbit.build(self,$Orbit)
	add_child(hints)
	hints.build()
	add_child(hud)
	hud.build()
	hud.chosen.connect(_respond)
	hud.shop_requested.connect(_open_counter)
	add_child(bag)
	bag.build(self)
	seat_notice.connect(hud.notify)
	add_child(town)
	town.hide()
	town.build(self)
	town.add_child(forage)
	forage.build(self)
	passage.build(self)
	var config := ConfigFile.new()
	if get_tree().current_scene == self and FileAccess.file_exists(VIEW_SETTINGS):
		config.load(VIEW_SETTINGS)
	var quality = config.get_value("graphics","distance",Town.Stream.DEFAULT)
	set_view_distance(quality if quality is int else Town.Stream.DEFAULT,false)
	refresh_weather()
	# The controller probe runs in a private copy and goes straight to solo.
	if launch_menu:
		setup_menu(false)
	else:
		begin_solo()

func setup_menu(load_profile := true) -> void:
	_solo_running = false
	if load_profile:
		apply_look(Looks.load_player())
	party = Party.new()
	party.name = "Party"
	add_child(party)
	party.menu.character = look.duplicate()
	party.menu.character_saved.connect(apply_look)
	party.build(self)
	party.menu.set_distance(town.stream.distance)
	party.menu.distance_selected.connect(set_view_distance)

func set_view_distance(index: int, persist := true) -> void:
	if index < 0 or index >= Town.Stream.FAR_METRES.size():
		index = Town.Stream.DEFAULT
	town.stream.configure(index,orbit.lens,town.sky,Town.MIST_DENSITY)
	if party:
		party.menu.set_distance(index)
	if persist:
		# Graphics belong to this device. Never put them in a shared visit.
		var config := ConfigFile.new()
		config.set_value("graphics","distance",index)
		if config.save(VIEW_SETTINGS) != OK:
			hud.notify("Could not save view distance. Applied for this visit.")

func begin_solo() -> void:
	_solo_running = true
	if get_tree().current_scene == self:
		save_path = Story.SAVE
	var message := story.restore(save_path)
	if not story.saved_time.is_empty():
		world_time.restore(story.saved_time)
	refresh_weather()
	wear(story.equipped)
	_refresh()
	if story.outside:
		_travel(true,false)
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

func _furnish() -> void:
	var desk := kit.group(self,"Reading desk",DESK)
	furniture.desk(kit,desk)
	_block(desk,Furniture.DESK_SIZE)
	kit.batch(desk)
	_chair(READER,0,false)
	_chair(GUEST,PI,false)
	_chair(LOUNGE_W,.75,true)
	_chair(LOUNGE_E,-2.22,true)
	var bench := kit.group(self,"Window seat",Vector3(6.03,0,0))
	bench.rotation.y = -PI*.5
	furniture.bench(kit,bench)
	_block(bench,BENCH_SIZE)
	kit.batch(bench)
	chairs.append(bench)
	var tea := kit.group(self,"Tea service",TABLE)
	furniture.tea(kit,tea)
	_block(tea,Vector3(Furniture.TEA_RADIUS*2,Furniture.TEA_HEIGHT,Furniture.TEA_RADIUS*2),true)
	kit.batch(tea)
	var fire := kit.group(walls[0],"Fireplace",walls[0].to_local(HEARTH))
	fixtures.hearth(kit,fire)
	_block(fire,HEARTH_SIZE)
	kit.batch(fire)
	for book in [[0,-4.8,0],[1,-4.29,1],[3,4.29,3],[2,-4.62,2],[2,4.62,4]]:
		var shelf := kit.group(walls[book[0]],"Library",Vector3(book[1],0,.473))
		fixtures.bookcase(kit,shelf,book[2])
		_block(shelf,SHELF_SIZE)
		kit.batch(shelf)
	for point in [Vector3(-2.94,0,-4.93),Vector3(2.93,0,-4.94),Vector3(-5.92,0,3.45),
			Vector3(5.84,0,-2.77),Vector3(5.97,0,2.76),Vector3(2.56,0,4.95),Vector3(-2.6,0,4.95)]:
		var pot := kit.group(self,"Fern",point)
		pot.set_meta(&"planter",true)
		fixtures.plant(kit,pot)
		_block(pot,PLANT_SIZE,true)
		kit.batch(pot)

func _chair(point: Vector3, angle: float, lounge: bool) -> void:
	var seat := kit.group(self,"Armchair" if lounge else "Reading chair",point)
	seat.rotation.y = angle
	furniture.chair(kit,seat,lounge)
	_block(seat,Furniture.LOUNGE_SIZE if lounge else Furniture.READING_SIZE)
	kit.batch(seat)
	chairs.append(seat)

func _walk(delta: float, axis: Vector2) -> float:
	var heading_yaw: float = orbit.yaw if exit_input.is_zero_approx() else exit_walk_yaw
	var run := Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0,JOY_BUTTON_B)
	var motion := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,heading_yaw)
	return move_body(delta,motion,run)

func refresh_weather() -> void:
	var sky := world_time.weather()
	fixtures.set_hour(world_time.hour())
	town.apply_weather(world_time.hour(),sky.x,sky.y)
	hud.set_world_time(world_time.day,world_time.hour(),WorldTime.description(sky))
	_next_sky = WorldTime.SKY_INTERVAL

func _physics_process(delta: float) -> void:
	# The clock runs through local menus and interiors in a hosted world.
	# Loading and the title screen must never advance a saved world.
	if (party and party.active) or (_solo_running and not (party and party.menu.is_open())):
		world_time.advance(delta)
		_next_sky -= delta
		if _next_sky <= 0.0:
			refresh_weather()
		if _solo_running and save_path == Story.SAVE and not story.save_locked:
			_next_save -= delta
			if _next_save <= 0.0:
				_save()
	if party and (party.active or party.menu.is_open()):
		party.tick(delta)
		return
	if bag.is_open():
		model.pose(delta,0.0,0.0)
		return
	# Seat clearance is a physics query. Resolve the key press here.
	if interact_queued:
		interact_queued = false
		interact()
	passage.advance(self,delta)
	var axis := read_axis()
	if passage.crossing:
		return
	if hud.panel.visible:
		model.pose(delta,0.0,0.0)
		return
	var speed := 0.0
	var steering := 0.0
	if occupied != null:
		speed = _seat_step(delta)
	else:
		var previous_yaw := actor.rotation.y
		speed = _walk(delta,axis)
		steering = angle_difference(previous_yaw, actor.rotation.y) / (TURN_RATE * delta)
		passage.check_crossing(self)
		if passage.crossing and not outside:
			exit_input = axis.normalized()
			exit_walk_yaw = orbit.yaw
		nearby = nearest_chair()
	model.pose(delta,speed,smoothstep(0,1,sit_amount),steering)
	update_prompts()

func read_axis() -> Vector2:
	var axis := Input.get_vector(&"move_left",&"move_right",&"move_up",&"move_down")
	# Keep a held stride in the original direction across the camera cut.
	if not exit_input.is_zero_approx() and (axis.normalized().dot(exit_input) < Passage.STRAIGHT_AHEAD
			or (outside and not is_equal_approx(orbit.yaw,deg_to_rad(EXIT_YAW)))):
		exit_input = Vector2.ZERO
	return axis

func update_prompts() -> void:
	var prompt := ""
	if not occupied and passage.in_reach(self):
		prompt = passage.prompt()
	elif outside:
		var who := town.nearest()
		prompt = Town.PROMPTS.get(who,"")
		if who in Bag.VENDORS:
			prompt += "    ·    "+("Y" if hints.using_pad else "I")+"   Shop"
		elif prompt == "":
			var item := forage.nearest(self)
			if item:
				prompt = "Gather "+Story.Goods.ITEMS[item].name.to_lower()
	hints.update_hint(sitting and sit_amount==1.0,occupied == null and nearby != null,prompt)
	hud.guide(self)

func _refresh() -> void:
	town.refresh(story)
	hud.balance.text = "%d Coin"%story.coins
	hud.guide(self)

func _save() -> void:
	if party and party.active:
		return
	story.saved_time = world_time.snapshot()
	_next_save = SOLO_SAVE_INTERVAL
	if story.save(save_path) != OK:
		hud.notify("Could not save this visit. Progress is in memory only.")

func _travel(to_street: bool, checkpoint := true) -> void:
	# Keeping the same player preserves the model, controls and camera zoom.
	# Each side of the door has a safe landing, also used when reloading.
	outside = to_street
	story.outside = outside
	nearby = null
	# Shop and street share space. Only outdoor walkers should see the player.
	actor.collision_layer = Town.STREET_PLAYER if outside else INDOOR_PLAYER
	actor.collision_mask = Town.STREET if outside else FURNITURE_LAYER | PERIMETER_LAYER
	if checkpoint:
		actor.position = passage.landing(actor.position.x,outside)
		if outside:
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

func _talk(who: String) -> void:
	town.chatting = who
	restore_mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	actor.velocity = Vector3.ZERO
	var to: Vector3 = Town.MARKERS[who]-actor.position
	actor.rotation.y = atan2(to.x,to.z)
	hints.hide()
	hud.show_page(who,story.page(who))
	orbit.conversation(who)

func _respond(action: String) -> void:
	if not hud.panel.visible:
		return
	var who := town.chatting
	town.chatting = ""
	hud.panel.hide()
	hints.show()
	if restore_mouse and get_window().has_focus():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	orbit._frame(1.0)
	if party and party.active:
		party.respond(action)
		return
	if action.is_empty():
		return
	var old_balance := story.coins
	var result := story.act(who,action)
	if result.is_empty():
		return
	_refresh()
	if story.coins != old_balance:
		result += "     %s%d Coin"%["+" if story.coins > old_balance else "",story.coins-old_balance]
	hud.notify(result)
	_save()

func vendor_here() -> String:
	var who := town.nearest() if outside else ""
	return who if who in Bag.VENDORS else ""

func _open_counter() -> void:
	if hud.panel.visible:
		_respond("")
	bag.open(true)

func inventory_action(kind: String, item: String, who := "") -> void:
	if party and party.active:
		party.inventory_action(kind,item,who)
		return
	if (kind in ["buy","sell"] and (who.is_empty() or who != vendor_here())) or (
			kind == "gather" and forage.nearest(self) != item):
		bag_changed("Move closer and try again.")
		return
	var message := story.inventory_action(kind,item,who)
	if message.is_empty():
		bag_changed("Check your bag space and Coin.")
		return
	if kind == "gather":
		forage.mark(self,item)
	wear(story.equipped)
	_refresh()
	bag_changed(message)
	_save()

func bag_changed(message: String) -> void:
	bag.changed(message)

func trade_changed(state: Dictionary, message: String) -> void:
	if state.get("stage","") == "incoming" and (
			party.menu.is_open() or hud.panel.visible or occupied or passage.crossing):
		party.trade_action("cancel",{"id":state.id,"revision":state.revision})
		return
	bag.receive(state,message)

func interact() -> void:
	if hud.panel.visible or bag.is_open() or passage.crossing:
		return
	if occupied:
		if sit_amount == 1.0:
			_stand()
		return
	if passage.in_reach(self):
		passage.toggle(self)
		return
	if outside:
		var who := town.nearest()
		if who:
			_talk(who)
			return
		var item := forage.nearest(self)
		if item:
			inventory_action("gather",item)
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
	if event is InputEventKey and event.echo:
		return
	if bag.is_open():
		if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
			orbit.fullscreen()
		return
	if party and party.handle_menu(event):
		return
	if (event is InputEventKey and event.pressed and event.keycode == KEY_I) or (
			event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y):
		if not passage.crossing and not occupied:
			_open_counter()
		return
	if hud.panel.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
			orbit.fullscreen()
		else:
			hud.key(event)
	elif event.is_action_pressed(&"interact") and not (event is InputEventKey and event.alt_pressed):
		interact_queued = true
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		hints.toggle()
	else:
		orbit.handle(event)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	if _solo_running and save_path == Story.SAVE and not story.save_locked:
		story.saved_time = world_time.snapshot()
		if story.save(save_path) != OK:
			push_warning("Could not save Starfall solo progress on exit.")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
