extends Node3D
## Standalone shop and town. Never read or write the seven-week campaign.
const Kit := preload("res://room_3d/kit.gd")
const Building := preload("res://room_3d/architecture.gd")
const Furniture := preload("res://room_3d/furniture.gd")
const Fixtures := preload("res://room_3d/fixtures.gd")
const Model := preload("res://room_3d/oracle_model.gd")
const Orbit := preload("res://room_3d/orbit.gd")
const Lighting := preload("res://room_3d/lighting.gd")
const Hints := preload("res://room_3d/hints.gd")
const Town := preload("res://room_3d/town.gd")
const Story := preload("res://room_3d/market_story.gd")
const Hud := preload("res://room_3d/market_hud.gd")
const Passage := preload("res://room_3d/passage.gd")
const STREET_YAW := -90.0
const EXIT_YAW := -65.0
const STREET_PITCH := 25.0
const SPAWN := Vector3(0,0,2.83)
const DESK := Vector3(0,0,-1.52)
const HEARTH := Vector3(4.76,0,-5.29)
const TABLE := Vector3(-4.21,0,1.26)
const READER := Vector3(0,0,-3.14)
const GUEST := Vector3(0,0,.10)
const LOUNGE_W := Vector3(-5.09,0,.19)
const LOUNGE_E := Vector3(-3.26,0,2.08)
## Allow for the 0.90 m hood and its small lateral sway. The loose cape
## can trail behind, without making the character too wide for the aisles.
const FOOT_RADIUS := .47
const INDOOR_PLAYER := 1
const BODY_HEIGHT := 1.53
const ACCELERATION := 25.0
const BRAKING := 36.0
const TURN_RATE := 15.5
const TURN_LEAD_SECONDS := 0.032
const TURN_RESPONSE := 36.0
const MIN_SLIDE_DISTANCE_SQ := 0.000001
const REACH := 1.56
const SIT_TIME := .43
const LIFT := .17
const APPROACH_SPEED := 2.95
const SEAT_CLEARANCE := .055
const SEAT_STEP_FORWARD := .18
const WALL_DEPTH := .38
const SHELF_SIZE := Vector3(2.45,3.15,.60)
const HEARTH_SIZE := Vector3(2.65,4.4,1.02)
const BENCH_SIZE := Vector3(2.8,1.16,1.0)
const PLANT_SIZE := Vector3(.73,1.55,.73)
const PERIMETER_LAYER := 2
const FURNITURE_LAYER := 1

var kit := Kit.new()
var architecture := Building.new()
var furniture := Furniture.new()
var fixtures := Fixtures.new()
var light := Lighting.new()
var orbit := Orbit.new()
var hints := Hints.new()
var actor := CharacterBody3D.new()
var body_shape := CapsuleShape3D.new()
var passage := Passage.new()
var exit_input := Vector2.ZERO
var exit_walk_yaw := 0.0
var model := Model.new()
var chairs: Array[Node3D] = []
var walls: Array[Node3D] = []
var nearby: Node3D
var occupied: Node3D
var standing_point: Vector3
var sit_amount := 0.0
var sitting := false
var approach := PackedVector3Array()
var path_index := 0
var town := Town.new()
var story := Story.new()
var hud := Hud.new()
var outside := false
var indoors: Array[Node3D] = []
var save_path := ""
var restore_mouse := false
var interact_queued := false

func _ready() -> void:
	get_window().title = "Oracle Inc.  |  Starfall 3D"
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
	_player()
	add_child(light)
	light.build(self)
	add_child(orbit)
	orbit.build(self,$Orbit)
	add_child(hints)
	hints.build()
	add_child(hud)
	hud.build()
	hud.chosen.connect(_respond)
	if get_tree().current_scene == self:
		save_path = Story.SAVE
	var message := story.restore(save_path)
	add_child(town)
	town.hide()
	town.build(self)
	passage.build(self)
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

func _player() -> void:
	actor.name = "Oracle"
	add_child(actor)
	actor.position = SPAWN
	actor.collision_mask = FURNITURE_LAYER | PERIMETER_LAYER
	actor.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	actor.axis_lock_linear_y = true
	body_shape.height = BODY_HEIGHT
	body_shape.radius = FOOT_RADIUS
	var collider := CollisionShape3D.new()
	collider.position.y = BODY_HEIGHT*.5
	collider.shape = body_shape
	actor.add_child(collider)
	actor.add_child(model)
	model.build(kit)
	model.pose(0.0,0.0,0.0)

func _walk(delta: float, axis: Vector2) -> float:
	var heading_yaw: float = orbit.yaw if exit_input.is_zero_approx() else exit_walk_yaw
	var run := Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0,JOY_BUTTON_B)
	var motion := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,heading_yaw)
	if passage.opening:
		motion = passage.through_door(self,motion)
	var target := motion * (Model.RUN if run else Model.WALK)
	var reversing := actor.velocity.dot(target) < 0.0
	var slowing := target.length_squared() < actor.velocity.length_squared()
	actor.velocity = actor.velocity.move_toward(target,(BRAKING if slowing or reversing else ACCELERATION)*delta)
	var before := actor.position
	actor.move_and_slide()
	var moved := actor.position-before
	if not motion.is_zero_approx():
		_face_travel(delta, moved, target)
	# Use distance on the floor, never the requested speed, for foot contact.
	return moved.length()/delta

func _face_travel(delta: float, moved: Vector3, target: Vector3) -> void:
	# A sharp turn traces an arc while velocity catches up to the stick.
	# Lead that arc slightly, but follow the actual slide along a wall.
	# During a reversal keep turning even while braking to zero.
	var yaw := actor.rotation.y
	var turn := angle_difference(yaw, atan2(target.x,target.z))
	if moved.length_squared() > MIN_SLIDE_DISTANCE_SQ and moved.dot(target) > 0.0:
		if actor.get_slide_collision_count():
			turn = angle_difference(yaw, atan2(moved.x,moved.z))
		else:
			var lead := actor.velocity.move_toward(target, ACCELERATION * TURN_LEAD_SECONDS)
			var ahead := angle_difference(yaw, atan2(lead.x,lead.z))
			# On leaving a reversal, don't swivel back toward the old heading.
			if ahead * turn > 0.0 and absf(ahead) < absf(turn):
				turn = ahead
	var eased := turn * (1.0 - exp(-TURN_RESPONSE * delta))
	actor.rotation.y = yaw + clampf(eased, -TURN_RATE * delta, TURN_RATE * delta)

func _physics_process(delta: float) -> void:
	# Seat clearance is a physics query. Resolve the key press here.
	if interact_queued:
		interact_queued = false
		interact()
	passage.advance(self,delta)
	var axis := Input.get_vector(&"move_left",&"move_right",&"move_up",&"move_down")
	# Keep a held stride in the original direction across the camera cut.
	# Release, steering the stick or turning the camera restores normal input.
	if not exit_input.is_zero_approx() and (axis.normalized().dot(exit_input) < Passage.STRAIGHT_AHEAD
			or (outside and not is_equal_approx(orbit.yaw,deg_to_rad(EXIT_YAW)))):
		exit_input = Vector2.ZERO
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
	var prompt := ""
	if not occupied and passage.in_reach(self):
		prompt = passage.prompt()
	elif outside:
		prompt = Town.PROMPTS.get(town.nearest(),"")
	hints.update_hint(sitting and sit_amount==1.0,occupied == null and nearby != null,prompt)
	hud.guide(self)

func _refresh() -> void:
	town.refresh(story)
	hud.balance.text = "%d Coin"%story.coins
	hud.guide(self)

func _save() -> void:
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

func nearest_chair() -> Node3D:
	var best: Node3D
	var reach := REACH
	for chair in (town.benches if outside else chairs):
		if outside and chair.to_local(actor.position).z < Town.BENCH_APPROACH_Z:
			continue
		var d := actor.position.distance_to(chair.position)
		if d < reach:
			reach = d
			best = chair
	return best

func interact() -> void:
	if hud.panel.visible or passage.crossing:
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
	var target := nearest_chair()
	if not target:
		return
	actor.velocity = Vector3.ZERO
	occupied = target
	sitting = true
	_plan_approach()
	if occupied:
		orbit.show_seat(occupied)

func _seat_size() -> Vector3:
	if outside:
		return Town.BENCH
	if occupied == chairs.back():
		return BENCH_SIZE
	return Furniture.READING_SIZE if occupied in [chairs[0],chairs[1]] else Furniture.LOUNGE_SIZE

func _free(point: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body_shape
	query.transform.origin = point+Vector3.UP*BODY_HEIGHT*.5
	query.collision_mask = actor.collision_mask
	query.exclude = [actor.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _seat_exits() -> Array[Vector3]:
	# The reading chairs face a desk. Check the actual floor at the
	# front and either arm rather than assuming the front is clear.
	var extents := _seat_size()*.5
	var clearance := FOOT_RADIUS+SEAT_CLEARANCE
	var front := extents.z+clearance
	var side := extents.x+clearance
	var exits: Array[Vector3] = []
	for local in [Vector3(0,0,front),Vector3(side,0,SEAT_STEP_FORWARD),
			Vector3(-side,0,SEAT_STEP_FORWARD),Vector3(side,0,front),Vector3(-side,0,front)]:
		var spot := occupied.to_global(local)
		if _free(spot):
			exits.append(spot)
	return exits

func _plan_approach() -> void:
	var exits := _seat_exits()
	if exits.is_empty():
		occupied = null
		sitting = false
		hud.notify("There’s no room to sit down here.")
		return
	approach = PackedVector3Array([actor.position])
	path_index = 0
	var entry := exits[0]
	for pos in exits:
		if pos.distance_squared_to(actor.position)<entry.distance_squared_to(actor.position):
			entry = pos
	var local := occupied.to_local(actor.position)
	var goal := occupied.to_local(entry)
	var extent := _seat_size()*.5
	var margin := FOOT_RADIUS+SEAT_CLEARANCE
	# Round the corner of a tall back on the way in. Leaving never
	# retraces these waypoints.
	if local.z < 0 and absf(goal.x) > extent.x:
		var corner := occupied.to_global(Vector3(goal.x,0,-extent.z-margin))
		if _free(corner) and absf(local.x)<extent.x+FOOT_RADIUS:
			approach.append(corner)
	elif local.z > extent.z and absf(goal.x)>extent.x:
		var corner := occupied.to_global(Vector3(goal.x,0,extent.z+margin))
		if _free(corner):
			approach.append(corner)
	approach.append(entry)

func _stand() -> void:
	var exits := _seat_exits()
	if exits.is_empty():
		hud.notify("The way out is blocked.")
		return
	standing_point = exits[0]
	if exits.size()>1 and is_equal_approx(exits[0].distance_to(actor.position),exits[1].distance_to(actor.position)):
		if exits[1].distance_to(approach[-1])<exits[0].distance_to(approach[-1]):
			standing_point = exits[1]
	sitting = false

func _seat_step(delta: float) -> float:
	if sitting and path_index < approach.size()-1:
		var dest := approach[path_index+1]
		var to := dest-actor.position
		var movement := minf(to.length(),delta*APPROACH_SPEED)
		actor.position = actor.position.move_toward(dest,movement)
		actor.rotation.y = rotate_toward(actor.rotation.y,atan2(to.x,to.z),TURN_RATE*delta)
		if actor.position.is_equal_approx(dest):
			path_index += 1
		return movement/delta
	sit_amount = move_toward(sit_amount,1.0 if sitting else 0.0,delta/SIT_TIME)
	var t := smoothstep(0,1,sit_amount)
	var floor_point := approach[-1] if sitting else standing_point
	actor.position = floor_point.lerp(occupied.position,t)
	model.position.y = sin(t*PI)*LIFT if not Settings.reduced_motion else 0.0
	var heading := occupied.rotation.y
	if not sitting:
		var away := floor_point-occupied.position
		heading = lerp_angle(atan2(away.x,away.z),heading,t)
	actor.rotation.y = rotate_toward(actor.rotation.y,heading,TURN_RATE*delta)
	if not sitting and sit_amount == 0.0:
		occupied = null
		nearby = nearest_chair()
	return 0.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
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
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
