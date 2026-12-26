extends "res://room_3d/town_check.gd"
## One button for a latch, one step to cross. Exercise the same real mats,
## hinges and collision gates from both sides of each public building.
const ARRIVE := 1.65
const FLANK := .38

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(10)
	room._travel(true,false)
	var fixtures = room.town.entries
	verify(fixtures.outside.size()==fixtures.inside.size() and fixtures.outside.size()==room.Shops.NAMES.size()+2,"public entrances paired")
	for id in fixtures.outside:
		if not room.outside:
			break
		await _exercise(id,fixtures.outside[id],fixtures.inside[id])
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("PORTALS failures: ",errors)
	get_tree().quit(int(errors>0))

func _pose(data: Dictionary) -> void:
	room.actor.position = data.at+data.normal*ARRIVE+Vector3.RIGHT*FLANK
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = .78
	room.orbit.pitch = deg_to_rad(26.0)
	room.orbit._frame(1.0)

func _exercise(id: String, front: Dictionary, back: Dictionary) -> void:
	_pose(front)
	await frames(14)
	verify(room.town.nearest()==id,"public mat at "+id)
	if id in room.Shops.Row.IDS:
		# A separate visit per address. The same character cannot collect
		# four titles in one world, even in the threshold regression.
		room.housing.restore({})
		await press(KEY_E)
		verify(room.desk.panel.is_open() and not room.portal.opening,"read terms before "+id)
		await press(KEY_ESCAPE)
		verify(room.housing.book.claim("host",id,room.story,room.world_time.day,false),"lease "+id)
		room.housing._publish(id)
	if id=="guild":
		await pad_button(JOY_BUTTON_X,true)
		await pad_button(JOY_BUTTON_X,false)
		verify(room.town.chatting=="guild" and not room.portal.opening,"X reads the note without opening door")
		await press(KEY_ESCAPE)
	var start: Vector3 = room.actor.position
	await pad_button(JOY_BUTTON_A,true)
	await pad_button(JOY_BUTTON_A,false)
	await frames(13)
	var hinge: Node3D = front.arch.door_hinge
	verify(absf(hinge.rotation.y)>.01 and absf(hinge.rotation.y)<PI*.5,"moving hinge at "+id)
	await frames(28)
	verify(room.portal.opening and room.outside and room.actor.position.distance_to(start)<EPS,"A opens "+id+" without entry")
	if "--capture" in OS.get_cmdline_user_args():
		await shot(id+"_mat")
	await press(KEY_E)
	await frames(32)
	verify(room.outside and not room.portal.opening and is_zero_approx(hinge.rotation.y),"can close from the mat at "+id)
	await press(KEY_E)
	await frames(34)
	await hold(&"move_down",50)
	await frames(34)
	verify(room.outside and not room.portal.opening and is_zero_approx(hinge.rotation.y),"retreat closes "+id)
	_pose(front)
	await frames(3)
	await through_public_door()
	verify(not room.outside and room.actor.position.distance_to(back.at)<3.1 and room._free(room.actor.position),"land inside "+id)
	if room.outside:
		return
	await frames(32)
	_pose(back)
	await frames(5)
	await through_public_door()
	verify(room.outside and room.actor.position.distance_to(front.at)<2.7 and room._free(room.actor.position),"leave "+id+" on foot")
	await frames(28)
