extends "res://room_3d/traveller.gd"
## F6 only. A single stay in memory, with no connection to the profile or world save.
const Lodge := preload("res://room_3d/lodge_set.gd")
const Orbit := preload("res://room_3d/orbit.gd")
const Hints := preload("res://room_3d/hints.gd")
const Hud := preload("res://room_3d/market_hud.gd")
const BagPanel := preload("res://room_3d/bag_panel.gd")
const BED_VIEW := 8.3
const BED_PITCH := 27.0
const DOOR_TIME := .32
const DOOR_REACH := 1.85
const CLOSE_AT := DOOR_REACH + .15
const DESK_REACH := 2.11
const GREET_RADIUS := 1.85
const LANDING_VIEW := 3.4
const BED_START := Lodge.BEDROOM + Vector3(-.88,0,0)
const KEY_REACH := 1.94
const RECEPTION_VIEW := Vector3(2.85,2.58,4.05)
const RECEPTION_AIM := Vector3(0,.91,-.15)
const RETURN_TO := Lodge.DESK + Vector3.BACK*1.42
const STAIR_END := Vector3(Lodge.STAIR_X,0,Lodge.FOOT)
const GREETING := "Morning! How did you sleep? Could I have your key back when you’re ready?"
const TOWN_DOOR := Vector3.BACK*Lodge.HALF_DEPTH

@export_enum("Wayfarer", "Tidekeeper", "Ember", "Briar", "Skylark", "Nightfall") var starting_look := 0
var lodge := Lodge.new()
var orbit := Orbit.new()
var hud := Hud.new()
var hints := Hints.new()
var bag := BagPanel.new()
var walls: Array[Node3D] = []
var has_key := false
var door_open := false
var door_angle := 0.0
var greeted := false
var interact_queued := false
var restore_capture := false

func _ready() -> void:
	get_window().title = "Starfall  |  The Sleeping Stag  ·  Lodge preview"
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_player(0,Looks.preset(starting_look))
	actor.position = BED_START
	actor.rotation.y = -PI*.5
	lodge.build(self)
	walls = lodge.walls
	add_child(hud)
	hud.build()
	# Keep the familiar dialogue, controls and location panel. No town or wallet.
	hud.balance.get_parent().get_parent().hide()
	hud.compass.hide()
	hud.minimap.hide()
	hud.chosen.connect(_reply)
	add_child(bag)
	bag.build(self)
	add_child(hints)
	hints.build()
	seat_notice.connect(hud.notify)
	add_child(orbit)
	orbit.yaw = -PI*.5
	orbit.pitch = deg_to_rad(BED_PITCH)
	orbit.distance = BED_VIEW
	orbit.desired_distance = BED_VIEW
	orbit.build(self,$Orbit)
	# Apply the floor cutaway after Orbit has positioned the lens.
	process_priority = orbit.process_priority + 1
	_process(0.0)
	_prompts()
	if get_tree().current_scene == self and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _seat_size() -> Vector3:
	# All four chairs use the reading-chair footprint, including the last.
	return Furniture.READING_SIZE

func _upstairs() -> bool:
	return actor.position.y >= Lodge.RISE-.001

func _in_room() -> bool:
	return _upstairs() and actor.position.z < Lodge.ENTRY.z

func _process(_delta: float) -> void:
	if hud.panel.visible:
		# Orbit pauses during conversation, just as it does for Mara. Frame
		# both speakers from the empty side of the counter, then restore zoom.
		var side := -1.0 if actor.position.x > Lodge.DESK.x else 1.0
		var offset := RECEPTION_VIEW
		offset.x *= side
		orbit.lens.position = Lodge.DESK + offset
		orbit.lens.look_at(Lodge.DESK + RECEPTION_AIM)
		for wall in walls:
			wall.visible = wall.to_local(orbit.lens.position).z > Orbit.CUT_DISTANCE
		orbit._clear_view()
	var p := actor.position
	var upstairs := _upstairs()
	var inside := _in_room()
	var on_stairs := p.y > 0 and not upstairs
	var at_landing := upstairs and p.x > Lodge.STAIR_LEFT-LANDING_VIEW
	lodge.room.visible = inside or (door_open and upstairs and p.distance_to(Lodge.ENTRY)<DOOR_REACH)
	# The landing is above the line of sight when looking down the flight.
	# Cut it and the hall away from behind, without changing the player's zoom.
	var see_landing := on_stairs and orbit.lens.position.z > Lodge.TOP and orbit.lens.position.x > Lodge.STAIR_LEFT
	lodge.hall.visible = (upstairs and not inside) or door_open or see_landing
	lodge.stairs.visible = not upstairs or at_landing
	lodge.downstairs.visible = lodge.stairs.visible
	if lodge.stairs.visible:
		lodge.reveal_stairs(p,orbit.lens.position)
	for seat in chairs:
		seat.visible = lodge.downstairs.visible
	# Room 01 shares a wall with the hall. Cut it from either side.
	var from_hall := orbit.lens.position.z > Lodge.ENTRY.z
	lodge.portal.visible = upstairs and (inside != from_hall)

func _physics_process(delta: float) -> void:
	lodge.keeper.pose(delta,0.0,hud.panel.visible)
	if interact_queued:
		interact_queued = false
		_interact()
	if hud.panel.visible:
		model.pose(delta,0,0)
		return
	var motion := Input.get_vector(&"move_left",&"move_right",&"move_up",&"move_down")
	var run := Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0,JOY_BUTTON_B)
	step_guest(delta,motion,run)

func step_guest(delta: float, axis: Vector2, run: bool) -> void:
	var speed := 0.0
	var turn := 0.0
	if occupied:
		speed = _seat_step(delta)
	else:
		var old_yaw := actor.rotation.y
		speed = move_body(delta,Vector3(axis.x,0,axis.y).rotated(Vector3.UP,orbit.yaw),run)
		turn = angle_difference(old_yaw,actor.rotation.y)/(TURN_RATE*delta)
		_stair_height()
		nearby = nearest_chair()
	_update_door(delta)
	model.pose(delta,speed,smoothstep(0,1,sit_amount),turn)
	if not greeted and actor.position.distance_to(STAIR_END) < GREET_RADIUS:
		greeted = true
		hud.notify(GREETING)
	_prompts()

func _stair_height() -> void:
	# Traveller moves on a plane. The guarded stair run has a single, continuous
	# walking surface following the nosings, so reversing never changes floors.
	var p := actor.position
	if p.x > Lodge.STAIR_LEFT and p.z >= Lodge.TOP and p.z <= Lodge.FOOT:
		p.y = remap(p.z,Lodge.TOP,Lodge.FOOT,Lodge.RISE,0.0)
	elif p.y > 0:
		p.y = Lodge.RISE if p.y > Lodge.RISE*.5 else 0.0
	actor.position = p

func _update_door(delta: float) -> void:
	if door_open and (absf(actor.position.z-Lodge.ENTRY.z) > CLOSE_AT or absf(actor.position.x-Lodge.FIRST_X)>DOOR_REACH):
		door_open = false
	var target := 1.0 if door_open else 0.0
	if door_angle != target:
		door_angle = move_toward(door_angle,target,delta/DOOR_TIME)
		lodge.door.rotation.y = -PI*.5*smoothstep(0,1,door_angle)
		lodge.gate.collision_layer = PERIMETER_LAYER if door_angle == 0.0 else 0

func _door_index() -> int:
	var nearest := -1
	var reach := DOOR_REACH
	for i in lodge.doors.size():
		var d := actor.position.distance_to(lodge.doors[i])
		if d < reach:
			nearest = i
			reach = d
	return nearest

func _near_key() -> bool:
	return lodge.room_key.visible and actor.position.distance_to(lodge.room_key.global_position)<KEY_REACH

func _by_desk() -> bool:
	return actor.position.z > Lodge.DESK.z and actor.position.distance_to(Lodge.DESK)<DESK_REACH

func _prompts() -> void:
	var action := ""
	var index := _door_index()
	if _near_key():
		action = "Take the Oak key"
	elif index >= 0 and (index != 0 or not door_open):
		action = "Open room 01" if index==0 and has_key else "Try room %02d"%(index+1)
	elif _by_desk():
		action = "Talk to the innkeeper"
	elif actor.position.distance_to(TOWN_DOOR)<REACH:
		action = "Lantern Market"
	hints.update_hint(sitting and sit_amount==1.0,nearby != null and not occupied,action)
	if _in_room():
		hud.location.text = "The Sleeping Stag    ·    01   Oak"
		hud.goal.text = "Take the key from the writing desk" if lodge.room_key.visible else "Room 01 key    ·    Head downstairs"
	elif _upstairs():
		hud.location.text = "The Sleeping Stag    ·    Landing"
		hud.goal.text = "Room 01 key    ·    Stairs past room 02" if has_key else "Checked out    ·    Stairs past room 02"
	elif actor.position.y > 0:
		hud.location.text = "The Sleeping Stag    ·    Stairs"
		hud.goal.text = "Reception downstairs    ·    Rooms upstairs"
	else:
		hud.location.text = "The Sleeping Stag    ·    Common room"
		hud.goal.text = "Return your key at reception" if has_key else "Checked out    ·    Stay for breakfast"

func _interact() -> void:
	if occupied:
		if sit_amount==1.0:
			_stand()
		return
	var index := _door_index()
	if _near_key():
		lodge.room_key.hide()
		has_key = true
		hud.notify("Oak room key   ·   01")
	elif index >= 0:
		if index==0 and has_key:
			door_open = true
		elif _in_room():
			hud.notify("Your key is beside the open book.")
		else:
			hud.notify("Room %02d   ·   Locked"%[index+1])
	elif _by_desk():
		restore_capture = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		actor.velocity = Vector3.ZERO
		var to_desk := Lodge.KEEPER - actor.position
		actor.rotation.y = atan2(to_desk.x,to_desk.z)
		hints.hide()
		hud.show_page("board",{
			"line":GREETING if has_key else "Thanks for staying with us! There’s a place for you at the table.",
			"options":[["return","Here’s my key"],["later","I forgot something"]] if has_key else []
		})
		hud.nameplate.text = "Innkeeper"
		hud.role.text = "The Sleeping Stag"
	elif actor.position.distance_to(TOWN_DOOR)<REACH:
		hud.notify("The preview ends here. Use F5 for Lantern Market.")
	elif nearby:
		occupied = nearby
		sitting = true
		_plan_approach()
		if occupied:
			orbit.show_seat(occupied)

func _reply(action: String) -> void:
	if action=="return" and has_key:
		has_key = false
		lodge.returned_key.show()
		hud.notify("Thank you for staying with us! Help yourself to breakfast.")
	hud.panel.hide()
	hints.show()
	if restore_capture:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_prompts()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return
	if hud.panel.visible:
		hud.key(event)
	elif event.is_action_pressed(&"interact"):
		interact_queued = true
	elif event is InputEventKey and event.pressed and event.keycode==KEY_F1:
		hints.toggle()
	else:
		orbit.handle(event)

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
