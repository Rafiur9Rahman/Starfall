extends "res://room_3d/town_check.gd"
const Plan := Story.Shops
const ORIGIN := Plan.ORIGINS.museum
const POINT := Plan.POINTS.museum
const MAX_RISE := .048
const STEPS := 280
const DIAL := preload("res://room_3d/star_wheel.gd")
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(12)
	room._travel(true,false)
	room.actor.position = Plan.DOORS.museum+Vector3.BACK*4.96
	room.actor.rotation.y = PI
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0.0
	await frames(100)
	verify(room.atlas.places.Observatory==Vector2(0,Plan.DOORS.museum.z+Plan.LANDING.z),"map leads to portico")
	if capture:
		await view(8,11,11.4,"observatory")
	await relocate(Plan.DOORS.museum+Plan.LANDING)
	await through_public_door()
	verify(room.shop_id=="museum","enter the museum on foot")
	if room.shop_id=="museum":
		await _visit()
	await _records()
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("MUSEUM failures: ",errors)
	get_tree().quit(int(errors>0))

func relocate(p: Vector3) -> void:
	room.actor.position = p
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	await frames(6)

func tap(key: JoyButton) -> void:
	await pad_button(key,true)
	await pad_button(key,false)

func _climb() -> void:
	room.orbit.yaw = 0.0
	room.orbit.pan_time = room.orbit.PAN_TIME
	await frames(5)
	steer(Vector2.UP)
	var rise := 0.0
	var camera := 0.0
	var climbing := false
	for i in STEPS:
		var y: float = room.actor.position.y
		var lens: float = room.orbit.lens.position.y
		await frames(1)
		if y>0.0 and y<Plan.DECK:
			climbing = true
			camera = maxf(camera,absf(room.orbit.lens.position.y-lens))
		rise = maxf(rise,absf(room.actor.position.y-y))
		if room.actor.position.z<POINT.wheel.z+1.9:
			break
	steer(Vector2.ZERO)
	await frames(15)
	print("MEASURE stairs rise %.4f camera %.4f"%[rise,camera])
	verify(climbing and rise<MAX_RISE and camera<MAX_RISE and is_equal_approx(room.actor.position.y,Plan.DECK),"smooth steps and camera")
	verify(room.shops.target(room)=="wheel","walk from entry to dial on controller "+str(room.actor.position))
	room._save()
	var record := Story.new()
	verify(record.restore(temp_path)=="" and record.shop_id=="museum" and is_equal_approx(record.indoor_point[1],Plan.DECK),"deck height in save")
	var p: Vector3 = room.actor.position
	room.guild.place(room,room.story,true,p,false,"museum")
	verify(room.actor.position.distance_to(p)<EPS,"resume on the deck")
	room.guild.place(room,room.story,true,p+Vector3.UP,false,"museum")
	verify(room.actor.position.is_equal_approx(ORIGIN+Plan.ENTRY),"invalid height returns to safe entry")
	room.guild.place(room,room.story,true,p,false,"museum")

func _visit() -> void:
	await frames(36)
	if capture:
		await view(0,18,9.87,"gallery")
	await _climb()
	if room.shops.target(room)!="wheel":
		return
	var dial = room.hud.sky_dial
	await tap(JOY_BUTTON_A)
	verify(dial.visible and get_viewport().gui_get_focus_owner()==dial and not room.hud.replies.visible,"dial has focus")
	await tap(JOY_BUTTON_B)
	verify(not room.hud.panel.visible and not room.story.ward.charted and room.hud.replies.visible,"back without a chart")
	await tap(JOY_BUTTON_A)
	await frames(8)
	if capture:
		await shot("wheel")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	verify(dial._aligned(0) and dial.selected==1 and not room.story.ward.charted,"select second ring")
	await press(KEY_LEFT)
	await press(KEY_LEFT)
	await press(KEY_LEFT)
	verify(dial._aligned(1) and not dial.solved(),"keyboard aligns middle ring")
	for i in 4:
		await mouse(dial,Vector2(DIAL.LEFT+402,DIAL.ROWS[2]+32))
		await frames(2)
	await frames(28)
	verify(dial.solved() and not room.story.ward.charted,"clickable arrows and deliberate finishing action")
	if capture:
		await shot("bent_oar")
	await tap(JOY_BUTTON_A)
	verify(room.story.ward.charted and not dial.visible and room.story.act("wheel",Story.Ward.CHART)=="","only one chart")
	await tap(JOY_BUTTON_A)
	verify(dial.visible and dial.recorded and dial.solved(),"return to the finished wheel")
	await tap(JOY_BUTTON_B)
	for id in ["safi","glass","oar","north_lens"]:
		await relocate(ORIGIN+POINT[id]+Vector3.BACK*1.89)
		verify(room.shops.target(room)==id,"reach "+id)
		await press(KEY_E)
		await frames(5)
		verify(room.town.chatting==id and room.hud.speech.text.length()>20,"read "+id)
		if capture:
			await shot("gallery_"+id)
		await press(KEY_ESCAPE)
	await relocate(ORIGIN+Plan.EXIT+Vector3.FORWARD*1.44)
	await through_public_door()
	verify(room.outside,"return to the upper gardens")
	await relocate(Plan.DOORS.hospital+Plan.LANDING)
	await through_public_door()
	if room.shop_id!="hospital":
		return
	await relocate(Plan.ORIGINS.hospital+Plan.POINTS.hospital.nico+Vector3(.73,0,1.34))
	await press(KEY_E)
	await press(KEY_1)
	verify(room.town.chatting=="nico" and room.hud.choices.size()==2,"two postcard memories")
	await press(KEY_2)
	await frames(12)
	verify(room.story.ward.memory=="stars" and room.shops.ward.lanterns.stars.visible and not room.shops.ward.lanterns.ferry.visible,"project over the ward")
	if capture:
		await shot("night_window")
	await press(KEY_ESCAPE)
	var record := Story.new()
	verify(record.restore(temp_path)=="" and record.ward.memory=="stars" and record.ward.projection=="stars","light persists")
	if capture:
		await relocate(Plan.ORIGINS.hospital+Vector3(4.06,0,-.15))
		await view(0,12,5.86,"borrowed_sky")

func mouse(dial: Control,p: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = dial.get_global_transform_with_canvas()*p
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.global_position = event.position
		get_viewport().push_input(event,true)
		await frames(1)

func _records() -> void:
	var s := Story.new()
	var data := s.snapshot()
	data.version = 14
	data.ward = {stocked=true,helped=true,introduced=true}
	Story.upgrade(data)
	verify(s._valid(data) and data.ward.helped and data.ward.introduced and not data.ward.charted,"14 preserves the hospital visit")
	var bad: Dictionary = data.duplicate(true)
	bad.ward.memory = "stars"
	verify(not s._valid(bad),"reject a memory without a chart")
	s.ward.restore(data.ward)
	s.ward.share({stocked=true,projection="ferry"})
	verify(s.act("nico","stars")=="" and s.ward.memory=="","a friend’s chart does not grant personal credit")
	s.act("wheel",Story.Ward.CHART)
	verify(s.act("nico","stars")!="" and s.ward.memory=="stars" and s.ward.projection=="ferry","later memories preserve first visitor’s sky")
