extends "res://room_3d/town_check.gd"
const Plan := preload("res://room_3d/shop_catalog.gd")
const Ward := Story.Ward
const ORIGIN := Plan.ORIGINS.hospital
const POINTS := Plan.POINTS.hospital
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(12)
	room._travel(true,false)
	var story = room.story
	room.actor.position = Plan.DOORS.hospital+Plan.LANDING
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0
	await frames(22)
	if capture:
		await view(5,17,10,"lantern")
	await through_public_door()
	verify(room.shop_id=="hospital","entrance by the west lamp")
	if room.shop_id=="hospital":
		await ward(story)
	var snapshot: Dictionary = story.snapshot()
	verify(story._valid(snapshot),"valid session before migration probes")
	snapshot.ward.stocked = false
	snapshot.ward.helped = true
	verify(not story._valid(snapshot),"a delivery needs public stocks")
	snapshot.ward.helped = false
	snapshot.ward.introduced = 1
	verify(not story._valid(snapshot),"reject invalid flag")
	snapshot.erase("ward")
	snapshot.version = 13
	Story.upgrade(snapshot)
	verify(story._valid(snapshot) and snapshot.ward==Ward.new().snapshot(),"load 13 with a new ward")
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("WARD failures: ",errors)
	get_tree().quit(int(errors>0))

func stand(key: String, offset: Vector3) -> void:
	room.actor.position = ORIGIN+POINTS[key]+offset
	room.actor.reset_physics_interpolation()
	await frames(6)
	verify(room.shops.target(room)==key,"reach "+key)

func ward(s) -> void:
	await frames(36)
	if capture:
		await view(1,21,9.89,"welcome_ward")
	await stand("kettle",Vector3.BACK*1.76)
	verify(s.act("kettle",Ward.BOWL)=="","soup reserved for hungry visitors")
	s.satiety = 0
	s.coins = 0
	await press(KEY_E)
	await frames(8)
	if capture:
		await shot("broth")
	await press(KEY_1)
	verify(s.satiety>Story.Meals.LOW and s.coins==0 and s.act("kettle",Ward.BOWL)=="","free meal, no second serving")
	await stand("alma",Vector3(.78,0,1.49))
	verify(s.act("alma",Ward.DELIVERY)=="","no promises of future herbs")
	s.bag["lavender"] = 3
	await press(KEY_E)
	await frames(10)
	verify(room.town.chatting=="alma" and room.hud.hearth._speaker(room)==room.shops.ward.clerk,"speech anchored at the counter")
	if capture:
		await shot("alma")
	await press(KEY_1)
	await frames(9)
	verify(s.ward.stocked and s.ward.helped and room.shops.ward.linen.visible and s.bag.lavender==1 and s.coins==Ward.THANKS,"donation leaves a sprig")
	s.bag["lavender"] = 2
	verify(s.act("alma",Ward.DELIVERY)=="","no repeated pay")
	var friend := Ward.new()
	friend.share(s.ward)
	verify(friend.stocked and not friend.helped,"payment stays private")
	await stand("nico",Vector3(.82,0,1.26))
	await press(KEY_E)
	await frames(8)
	verify(room.hud.hearth._speaker(room)==room.shops.ward.patient,"Nico’s own bubble")
	if capture:
		await shot("nico")
	await press(KEY_1)
	await frames(3)
	verify(room.town.chatting=="nico" and "Observatory" in room.hud.speech.text,"Nico answers without a second interaction")
	await press(KEY_ESCAPE)
	var saved := Story.new()
	verify(saved.restore(temp_path)=="" and saved.ward.snapshot()==s.ward.snapshot() and saved.ward.introduced and saved.shop_id=="hospital","resume a ward visit with history")
	if capture:
		room.actor.position = ORIGIN+Vector3(1.51,0,3.67)
		room.actor.reset_physics_interpolation()
		await view(-55,22,6.01,"linen")
	await stand("street",Vector3.FORWARD*1.44)
	await through_public_door()
	verify(room.outside and room.actor.position.distance_to(Plan.DOORS.hospital)<3.0,"return to market")
