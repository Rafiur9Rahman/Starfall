extends Node
## Run with --fixed-fps 60 --scene res://room_3d/lodge_check.tscn.
## To capture the route, use a fresh StarfallChecks- profile and append -- --capture.
const Scene := preload("res://room_3d/room.tscn")
const Set := preload("res://room_3d/lodge_set.gd")
const KeyState := preload("res://room_3d/market_story.gd").KeyState
const COUNTER_Z := Set.DESK.z+1.42
const RATE := 60.0
const TOLERANCE := .12
const STEP_LIMIT := 400
const DOOR_WAIT := 24
var guest := Scene.instantiate()
var errors := 0
var capture := false

func verify(condition: bool, message: String) -> void:
	if not condition:
		print("FAIL ",message," at ",guest.actor.position)
		errors += 1

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture and not ProjectSettings.globalize_path("user://").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	add_child(guest)
	guest.set_physics_process(false)
	await get_tree().physics_frame
	await shot("bedroom")
	var start: Vector3 = guest.actor.position
	await furniture()
	guest.lodge.place(guest,guest.story,start)
	await walk_to(Set.FIRST_X-.40,Set.ENTRY.z-1.10)
	await use()
	verify(guest.open_room==-1 and guest.story.room_key==KeyState.ON_DESK,"key needed to open Oak")
	await walk_to(Set.FIRST_X+.72,Set.ENTRY.z-1.10)
	await use()
	verify(guest.story.room_key==KeyState.CARRIED and not guest.lodge.house.keys[0].visible,"take the key from the desk")
	await use()
	verify(guest.lodge.focus=="book","read book after taking key")
	await press_choice(KEY_1)
	verify(not guest.story.candle_lit and not guest.lodge.house.flames[0].visible,"blow out desk candle")
	await walk_to(Set.FIRST_X,Set.ENTRY.z-.89)
	await use()
	verify(guest.open_room==0,"open Oak")
	await walk_to(Set.FIRST_X,Set.HALL_Z)
	await shot("hall")
	for i in [2,1,3]:
		var point: Vector3 = guest.lodge.house.doors[i]
		await walk_to(point.x,Set.HALL_Z)
		await walk_to(point.x,lerpf(point.z,Set.HALL_Z,.61))
		await use()
		verify("Locked" in guest.hud.toast.text,"locked door "+str(i+1))
		var inward := Vector3(0,0,signf(point.z-Set.HALL_Z))
		for frame in 28:
			await move(inward)
		verify(absf(guest.actor.position.z-Set.HALL_Z)<Set.HALL_DEPTH*.5,"locked collision")
		await walk_to(point.x,Set.HALL_Z)
	await walk_to(Set.STAIR_X,Set.HALL_Z)
	await shot("hall_end")
	guest.orbit.yaw = PI
	await shot("landing")
	await walk_to(Set.STAIR_X,0)
	verify(guest.actor.position.y > 1 and guest.actor.position.y < Set.RISE-1,"mid stair height")
	await shot("stairs")
	checkpoint()
	guest.orbit.yaw = -PI*.5
	await shot("side")
	await walk_to(Set.STAIR_X,Set.FOOT+1)
	verify(guest.welcomed and is_zero_approx(guest.actor.position.y),"arrive and greet")
	await walk_to(0,Set.FOOT+1)
	guest.orbit.yaw = 0
	guest.orbit.distance = 12
	guest.orbit.desired_distance = 12
	await shot("common")
	await walk_to(-1.36,Set.FOOT+1)
	await walk_to(-1.36,.9)
	await use()
	verify(guest.sitting,"sit down at breakfast")
	for frame in 60:
		await move(Vector3.ZERO)
	await use()
	verify(not guest.sitting,"stand up after breakfast")
	await walk_to(-1.36,Set.FOOT+1)
	await walk_to(Set.DESK.x,Set.FOOT+1)
	await walk_to(Set.DESK.x,COUNTER_Z)
	await use()
	verify(guest.hud.panel.visible,"talk to the innkeeper")
	await shot("desk")
	await press_choice(KEY_2)
	verify(not guest.hud.panel.visible,"leave the conversation")
	verify(guest.story.room_key==KeyState.CARRIED,"keep key")
	await walk_to(Set.DESK.x,Set.FOOT+1)
	await walk_to(Set.STAIR_X,Set.FOOT+1)
	await walk_to(Set.STAIR_X,Set.HALL_Z)
	verify(guest.lodge.upstairs(guest.actor.position),"return upstairs")
	await walk_to(Set.FIRST_X,Set.HALL_Z)
	await walk_to(Set.FIRST_X,Set.ENTRY.z+.84)
	await use()
	await walk_to(Set.FIRST_X,Set.BEDROOM.z)
	verify(guest.lodge.bedroom(guest.actor.position)==0,"re-enter bedroom")
	await walk_to(Set.FIRST_X,Set.ENTRY.z-.89)
	await use()
	await walk_to(Set.FIRST_X,Set.HALL_Z)
	await walk_to(Set.STAIR_X,Set.HALL_Z)
	await walk_to(Set.STAIR_X,Set.FOOT+1)
	await walk_to(Set.DESK.x,Set.FOOT+1)
	await walk_to(Set.DESK.x,COUNTER_Z)
	await use()
	verify(guest.hud.panel.visible,"return to desk")
	await press_choice(KEY_1)
	verify(guest.story.room_key==KeyState.RETURNED and guest.lodge.house.rack_keys[0].visible,"check out")
	await walk_to(Set.DESK.x,Set.FOOT+1)
	await walk_to(Set.STAIR_X,Set.FOOT+1)
	await walk_to(Set.STAIR_X,Set.HALL_Z)
	await walk_to(Set.FIRST_X,Set.HALL_Z)
	await walk_to(Set.FIRST_X,Set.ENTRY.z+.84)
	await use()
	verify(guest.open_room==-1 and "Locked" in guest.hud.toast.text,"former room stays locked")
	await check_common_room()
	await check_bedrooms()
	print("LODGE failures: ",errors)
	get_tree().quit(1 if errors else 0)

func checkpoint() -> void:
	var path := "user://lodge_test_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	guest._capture_solo()
	verify(guest.story.save(path)==OK,"write temporary checkpoint")
	var loaded = guest.Story.new()
	verify(loaded.restore(path)=="" and loaded.room_key==KeyState.CARRIED and not loaded.candle_lit,"restore key and candle")
	var point: Array = loaded.indoor_point
	var saved := Vector3(point[0],point[1],point[2])
	verify(saved.is_equal_approx(guest.actor.position) and guest.lodge.safe_point(guest,loaded,saved),"restore on stair tread")
	DirAccess.remove_absolute(path)

func check_common_room() -> void:
	var points := {
		"bell":guest.Lodging.BELL+Vector3.BACK*1.32,
		"shelf":guest.Lodging.BOOKCASE+Vector3.BACK*1.12,
		"plant":guest.lodge.ferns[0].global_position+Vector3.RIGHT,
		"hearth":Set.HEARTH+Vector3.BACK*1.24,
		"breakfast":Set.DINING+Vector3.BACK*2.45,
		"desk":Vector3(Set.DESK.x,0,COUNTER_Z),
	}
	for which in points:
		guest.lodge.place(guest,guest.story,points[which])
		verify(guest.lodge.target(guest,guest.story)==which,"reach "+which)
		await use()
		if which in guest.Lodging.DIALOGUES:
			verify(guest.lodge.focus==which,"read "+which)
			await press_choice(KEY_1 if which!="shelf" else KEY_ESCAPE)
		else:
			verify(guest.hud.toast.visible,"interact with "+which)
	verify(guest.story.room_key==KeyState.CARRIED,"take a room again")

func check_bedrooms() -> void:
	for id in guest.Story.ROOMS:
		guest.story.room_id = id
		guest.story.room_key = KeyState.ON_DESK
		var room: Node3D = guest.lodge.house.rooms[id]
		var spawn: Vector3 = room.to_global(guest.Lodging.BED_START)
		verify(guest.lodge.safe_point(guest,guest.story,spawn),"clear spawn "+str(id))
		verify(not guest.lodge.safe_point(guest,guest.story,guest.lodge.house.rooms[(id+1)%guest.Story.ROOMS].global_position),"reject another room")
		guest.lodge.place(guest,guest.story,room.to_global(Vector3(-.42,0,-1.99)))
		verify(guest.lodge.target(guest,guest.story)=="window","reach window "+str(id))
		guest.lodge.place(guest,guest.story,room.to_global(Vector3(2.3,0,-.72)))
		await use()
		verify(guest.story.room_key==KeyState.CARRIED,"collect key "+str(id))
		var point: Vector3 = room.to_global(Vector3(2.5,0,0))
		await walk_to(point.x,point.z)
		await use()
		verify(guest.open_room==id,"open own door "+str(id))
		await walk_to(point.x,Set.HALL_Z)
		verify(guest.lodge.bedroom(guest.actor.position)<0,"walk out "+str(id))

func furniture() -> void:
	var room: Node3D = guest.lodge.house.rooms[0]
	guest.lodge.place(guest,guest.story,room.to_global(Vector3(-.7,0,-.6)))
	var before: float = guest.world_time.seconds
	await use()
	verify(guest.rest_left>0 and guest.world_time.seconds>before,"rest while clock advances")
	await shot("rest")
	await use()
	verify(guest.rest_left==0 and guest.actor.position.is_equal_approx(guest.rest_origin),"wake beside bed")
	guest.lodge.place(guest,guest.story,room.to_global(Vector3(-.91,0,1.3)))
	guest.story.bag["apple"] = 1
	await use()
	verify(guest.lodge.focus=="chest","open trunk")
	await press_choice(KEY_1)
	verify(guest.story.chest.get("apple",0)==1 and guest.story.bag.is_empty(),"store one apple")
	await use()
	await press_choice(KEY_2)
	verify(guest.story.chest.is_empty() and guest.story.bag.get("apple",0)==1,"take one apple")
	guest.lodge.place(guest,guest.story,room.to_global(Vector3(1,0,.45)))
	await use()
	for frame in 75:
		await move(Vector3.ZERO)
	verify(guest.sit_amount==1.0,"sit in upstairs writing chair")
	await shot("writing")
	await use()
	for frame in 75:
		await move(Vector3.ZERO)
	verify(not guest.occupied,"stand up in bedroom")

func walk_to(x: float, z: float) -> void:
	for frame in STEP_LIMIT:
		var offset: Vector3 = Vector3(x,guest.actor.position.y,z)-guest.actor.position
		if offset.length()<TOLERANCE:
			break
		await move(offset.normalized())
	for frame in 6:
		await move(Vector3.ZERO)
	verify(Vector2(guest.actor.position.x-x,guest.actor.position.z-z).length()<TOLERANCE*2,"walk to "+str(Vector2(x,z)))

func move(motion: Vector3) -> void:
	var local := motion.rotated(Vector3.UP,-guest.orbit.yaw)
	var axes := {"move_left":-local.x,"move_right":local.x,"move_up":-local.z,"move_down":local.z}
	for action in axes:
		if axes[action]>0:
			Input.action_press(action,axes[action])
	guest._physics_process(1.0/RATE)
	for action in axes:
		Input.action_release(action)
	await get_tree().physics_frame

func use() -> void:
	# Exercise the project's gamepad mapping and the queued physics interaction.
	guest.set_physics_process(true)
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_A
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().physics_frame
		await get_tree().physics_frame
	guest.set_physics_process(false)
	for frame in DOOR_WAIT:
		await move(Vector3.ZERO)

func press_choice(key: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().physics_frame
		await get_tree().physics_frame

func shot(label: String) -> void:
	if capture:
		guest.orbit._frame(1.0)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		verify(frame.save_png("user://lodge_"+label+".png")==OK,"screenshot "+label)
