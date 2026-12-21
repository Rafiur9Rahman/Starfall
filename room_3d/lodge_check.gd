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
	guest.welcomed = false
	await walk_to(Set.DESK.x,Set.FOOT+1)
	await walk_to(Set.STAIR_X,Set.FOOT+1)
	await walk_to(Set.STAIR_X,Set.HALL_Z)
	verify(guest.lodge.upstairs(guest.actor.position),"return upstairs")
	verify(not guest.welcomed,"no check-out reminder on the way upstairs")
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
	verify(guest.story.room_key==KeyState.CARRIED,"checkout awaits confirmation")
	await press_choice(KEY_1)
	verify(guest.story.room_key==KeyState.RETURNED and guest.lodge.house.rack_keys[0].visible,"check out")
	await walk_to(Set.DESK.x,Set.FOOT+1)
	await walk_to(Set.STAIR_X,Set.FOOT+1)
	await walk_to(Set.STAIR_X,Set.HALL_Z)
	await walk_to(Set.FIRST_X,Set.HALL_Z)
	await walk_to(Set.FIRST_X,Set.ENTRY.z+.84)
	await use()
	verify(guest.open_room==-1 and "Locked" in guest.hud.toast.text,"former room stays locked")
	await bookings()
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
	verify(loaded.checkout_due and guest.lodge.needs_checkout(guest,loaded),"spent night still needs checkout after a restart")
	var point: Array = loaded.indoor_point
	var saved := Vector3(point[0],point[1],point[2])
	verify(saved.is_equal_approx(guest.actor.position) and guest.lodge.safe_point(guest,loaded,saved),"restore on stair tread")
	DirAccess.remove_absolute(path)

func bookings() -> void:
	var s = guest.story
	var old: int = s.room_id
	var before: int = s.coins
	guest.lodge.place(guest,s,Set.BAGGAGE_STAND)
	s.chest = {"shell":2}
	verify(guest.lodge.transfer(guest,s,"take","shell")!="" and s.chest.shell==1,"checked out guests collect existing luggage")
	guest.lodge.place(guest,s,Vector3(Set.DESK.x,0,COUNTER_Z))
	await use()
	await shot("returning")
	verify("Oak" in guest.hud.speech.text and "1 Gold" in guest.hud.speech.text,"named offer with price")
	await press_choice(KEY_ESCAPE)
	verify(s.room_key==KeyState.RETURNED and s.coins==before,"decline without charge")
	s.coins=0
	verify(guest.lodge.answer(s,"desk","book_0").is_empty() and guest.lodge.answer(s,"desk","book_1").is_empty() and s.coins==0,"no debt for a room")
	s.coins=before
	await use()
	await press_choice(KEY_2)
	verify(s.room_key==KeyState.RETURNED and s.coins==before,"quote is free")
	await press_choice(KEY_1)
	verify(s.room_key==KeyState.CARRIED and s.room_id==1 and s.coins==before-70,"Acorn charges seven Silver")
	verify(s.chest.shell==1 and s.bag.shell>=1,"luggage follows traveller")
	verify(guest.lodge.answer(s,"desk","book_0").is_empty() and s.coins==before-70,"second click cannot charge twice")
	await use()
	await press_choice(KEY_1)
	await press_choice(KEY_1)
	verify(s.room_key==KeyState.RETURNED,"return second room")
	s.room_id = old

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
			await press_choice(KEY_ESCAPE if which in ["shelf","breakfast"] else KEY_1)
			if which=="desk":
				await press_choice(KEY_1)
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
		var hinge: Node3D = guest.lodge.house.leaves[id]
		var opened := hinge.rotation.y
		verify(is_equal_approx(opened,PI*.5),"door finished opening "+str(id))
		var seat_size: Vector3 = preload("res://room_3d/furniture.gd").READING_SIZE
		var seat_radius := Vector2(seat_size.x,seat_size.z).length()*.5
		var clearance := INF
		# Sweep the whole leaf across the chair's footprint, including its armrests.
		for step in DOOR_WAIT+1:
			hinge.rotation.y = opened*step/DOOR_WAIT
			var start := room.to_local(hinge.global_position)
			var end := room.to_local(hinge.to_global(Vector3.RIGHT*Set.DOOR_HALF*2.0))
			var nearest := Geometry3D.get_closest_point_to_segment(Set.DESK_CHAIR,start,end)
			clearance = minf(clearance,nearest.distance_to(Set.DESK_CHAIR)-seat_radius)
		hinge.rotation.y = opened
		verify(clearance>.10,"full swing clears writing chair "+str(id))
		if id==0:
			await shot("door")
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
	verify(guest.lodge.target(guest,guest.story)!="chest" and not room.has_node("Travel trunk"),"no trunk in the guest room")
	guest.lodge.place(guest,guest.story,Set.BAGGAGE_STAND)
	verify(guest.lodge.target(guest,guest.story)=="chest","reception keeps the luggage")
	await check_storage()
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

func storage_pad(key: JoyButton) -> void:
	for pressed in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = key
		event.pressed = pressed
		get_viewport().push_input(event,true)
		await get_tree().process_frame

func click_storage(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		get_viewport().push_input(event,true)
		await get_tree().process_frame

func check_storage() -> void:
	var bag = guest.bag
	var story = guest.story
	await use()
	verify(bag.storage!=null and bag.is_open() and not guest.hud.panel.visible,"storage replaces dialogue")
	verify(bag.storage.one.disabled and bag.storage.leave.has_focus(),"empty chest has a focused exit")
	await storage_pad(JOY_BUTTON_B)
	verify(not bag.is_open() and not guest.interact_queued,"close without reopening")
	story.bag = {"apple":8,"lavender":3,"shell":1,"biscuit":2}
	story.chest = {"apple":4,"journal":1,"clasp":3}
	await use()
	verify(bag.storage.selected=="apple" and bag.storage.cards[0].size()==4 and bag.storage.cards[1].size()==3,"only owned stacks")
	await shot("chest")
	await storage_pad(JOY_BUTTON_DPAD_RIGHT)
	verify(bag.storage.selected=="lavender","D-pad browses nearby stack")
	await storage_pad(JOY_BUTTON_DPAD_LEFT)
	await storage_pad(JOY_BUTTON_A)
	verify(story.chest.apple==5 and story.bag.apple==7 and bag.is_open(),"deposit one without closing")
	await storage_pad(JOY_BUTTON_Y)
	verify(bag.storage.taking and bag.storage.selected=="apple","switch to matching stack")
	await storage_pad(JOY_BUTTON_X)
	verify(not story.chest.has("apple") and story.bag.apple==12,"take entire stack")
	await press_choice(KEY_ESCAPE)
	story.bag = {"apple":4}
	story.chest = {"apple":98}
	await use()
	await press_choice(KEY_SPACE)
	verify(story.chest.apple==99 and story.bag.apple==3 and bag.storage.one.disabled,"stack fills remaining capacity only")
	await press_choice(KEY_TAB)
	await press_choice(KEY_ENTER)
	verify(story.chest.apple==98 and story.bag.apple==4,"take one with keyboard")
	await storage_pad(JOY_BUTTON_B)
	story.bag = {"pin":2}
	story.chest = {}
	story.equipped = "pin"
	await use()
	await storage_pad(JOY_BUTTON_X)
	verify(story.bag.pin==1 and story.chest.pin==1 and story.equipped=="pin" and bag.storage.one.disabled,"worn copy stays equipped")
	verify(guest.lodge.transfer(guest,story,"store","pin").is_empty(),"server also protects worn items")
	verify(guest.lodge.transfer(guest,story,"store","roll").is_empty(),"delivery cannot be stored")
	var reception: Vector3 = guest.actor.position
	guest.actor.position = guest.lodge.house.rooms[story.room_id].to_global(Vector3(-.91,0,1.3))
	verify(guest.lodge.transfer(guest,story,"take","pin").is_empty(),"bedrooms cannot move stored property")
	guest.actor.position = reception
	bag.close()
	story.equipped = ""
	story.chest = {}
	story.box_slots = guest.Story.Goods.BIG_SPACE
	for id in guest.Story.Goods.ITEMS:
		story.bag[id] = 1
	await use()
	verify(bag.storage.cards[0].size()==guest.Story.Goods.ITEMS.size(),"all goods fit in dense storage view")
	await click_storage(bag.storage.cards[0].print)
	await click_storage(bag.storage.stack)
	verify(story.chest.has("print") and not story.bag.has("print"),"click to store a selected stack")
	await click_storage(bag.storage.leave)
	verify(not bag.is_open(),"mouse exits storage")
	story.chest = {}
	story.bag = {"apple":1}
	await use()
	await press_choice(KEY_ENTER)
	verify(bag.storage.taking and bag.storage.selected=="apple" and story.bag.is_empty(),"last stack moves focus to chest")
	await press_choice(KEY_ENTER)
	verify(not bag.storage.taking and story.chest.is_empty() and story.bag.apple==1,"retrieve last stack")
	bag.close()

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
