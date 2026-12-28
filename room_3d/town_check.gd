extends "res://room_3d/check.gd"
## Uses a disposable slot instead of the playable town or any 2D saves.
const Story := preload("res://room_3d/market_story.gd")
const Town := preload("res://room_3d/town.gd")
const Ground := preload("res://room_3d/town_ground.gd")
const DOOR_TICKS := 42
const CLOSE_TICKS := 62
const BY_NOTICES := Vector3(15.71,0,-5.04)
const RIVER_LANE := Vector3(0,0,8)
const SOUTH_ROAD_Z := 49.0
const GREEN_APPROACH_Z := 62.0
const SIGNPOSTS := {
	Vector3(0,0,21.55):["Willowbank","Harbour"],
	Vector3(3.5,0,3.95):["Windmill","Square"],
	Vector3(-36,0,53):["Willowbank","Festival Green"],
	Vector3(19,0,53):["Festival Green","Harbour"],
	Vector3(18,0,-14.4):["Observatory","Artisan Row"],
}
const TEMP := "user://town_regression_"
var temp_path := TEMP + str(Time.get_ticks_usec()) + ".json"

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(8)
	room.lodge.place(room,room.story,room.SPAWN)
	await story_checks()
	if "--square" in OS.get_cmdline_user_args():
		await square_contact(true)
	elif "--artisan" in OS.get_cmdline_user_args():
		await artisan_visit("--capture" in OS.get_cmdline_user_args())
	elif "--tea" in OS.get_cmdline_user_args():
		await tea_visit("--capture" in OS.get_cmdline_user_args())
	elif "--shops" in OS.get_cmdline_user_args():
		await shop_visit("--capture" in OS.get_cmdline_user_args())
	elif "--starling" in OS.get_cmdline_user_args():
		await starling_visit("--capture" in OS.get_cmdline_user_args())
	elif "--toma" in OS.get_cmdline_user_args():
		await toma_visit("--capture" in OS.get_cmdline_user_args())
	elif "--guild" in OS.get_cmdline_user_args():
		await guild_visit("--capture" in OS.get_cmdline_user_args())
	elif "--north" in OS.get_cmdline_user_args():
		await northern_visit("--capture" in OS.get_cmdline_user_args())
	elif "--visibility" in OS.get_cmdline_user_args():
		await rendered_visibility()
	elif "--capture" in OS.get_cmdline_user_args():
		await town_visuals()
	elif "--evening-walk" in OS.get_cmdline_user_args():
		await evening_walk()
	elif "--expedition" in OS.get_cmdline_user_args():
		await expedition()
	elif "--routines" in OS.get_cmdline_user_args():
		await routines()
	else:
		# This route visits Toma at his outdoor post on the late shift.
		room.world_time.seconds = 17*room.world_time.HOUR_SECONDS
		room.refresh_weather()
		room.town.schedule.update(0,null,false)
		room.town.homes.settle()
		await traverse()
		# The bench circuit can now run past 20:00. Start the pedestrian
		# and market fixtures at their stated shift, before the florist
		# goes home and Mara moves from the street into the bakery.
		set_shift(17.)
		room.town.schedule.update(0,null,false)
		room.town.homes.settle()
		await pedestrian_checks()
		await square_contact(false)
		await northern_visit(false)
		await guild_visit(false)
	# Release the scene before quitting. The audio server can still hold a
	# positional bird call when a fast route ends on the last interaction.
	room.queue_free()
	await frames(SETTLE_TICKS)
	for path in [temp_path,temp_path+".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("TOWN failures: ",errors)
	get_tree().quit(int(errors>0))

func story_checks() -> void:
	toma_checks()
	var s := Story.new()
	verify(s.act("toma","copy")=="" and s.coins==s.START_COIN,"no unearned permit")
	s.act("mara","charge")
	s.act("mara","charge")
	verify(s.coins == s.START_COIN+s.READING_FEE,"one reading fee")
	s.act("toma","copy")
	verify(s.coins == s.START_COIN+s.READING_FEE-s.COPY_FEE,"copy charged exactly once")
	s.act("mara","open")
	s.act("stall","buy")
	s.act("stall","buy")
	var balance := s.START_COIN+s.READING_FEE-s.COPY_FEE-s.ROLL_PRICE
	verify(s.carrying_roll and s.coins == balance,"one purchase per delivery")
	s.outside = true
	verify(s.save(temp_path)==OK,"write checkpoint")
	var loaded := Story.new()
	loaded.restore(temp_path)
	verify(loaded.snapshot()==s.snapshot(),"wallet, permit, location and roll restored")
	loaded.act("toma","deliver")
	loaded.act("toma","deliver")
	verify(loaded.coins == balance+s.LUNCH_TIP and loaded.deliveries==1,"no duplicate tip")
	verify(loaded.save(temp_path)==OK,"save a second checkpoint")
	var file := FileAccess.open(temp_path,FileAccess.WRITE)
	file.store_string("{bad")
	file.close()
	var backup := Story.new()
	backup.restore(temp_path)
	verify(backup.recovered and backup.snapshot()==s.snapshot(),"restore prior checkpoint after damage")
	file = FileAccess.open(temp_path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":Story.VERSION+1}))
	file.close()
	var future := Story.new()
	future.restore(temp_path)
	verify(future.save_locked and future.save(temp_path)!=OK,"protect newer saves")
	DirAccess.remove_absolute(temp_path)
	DirAccess.remove_absolute(temp_path+".bak")
	var poor := Story.new()
	poor.coins=0
	poor.act("mara","gift")
	verify(poor.act("toma","copy")=="" and poor.coins==0,"no spending beyond wallet")
	poor.act("toma","seek")
	verify(poor.target()=="board","free route points to the notice board")
	poor.act("board","notice")
	verify(poor.target()=="toma","evidence points back to the clerk")
	poor.act("toma","witness")
	poor.act("mara","open")
	verify(poor.permit==Story.OPEN and poor.act("stall","buy")=="","free evidence and no overdraft")

func travel_x(x: float) -> void:
	var ramp: float = room.Model.RUN*.5*(1./room.ACCELERATION-1./room.BRAKING)
	var ticks := roundi((absf(x-room.actor.position.x)/room.Model.RUN+ramp)*Engine.physics_ticks_per_second)
	key_event(KEY_SHIFT,true)
	await frames(2)
	await hold(&"move_right" if x>room.actor.position.x else &"move_left",ticks)
	key_event(KEY_SHIFT,false)
	await frames(3)
	verify(absf(room.actor.position.x-x)<.06,"walk to x %.1f, got %s"%[x,room.actor.position])

func toma_checks() -> void:
	var s := Story.new()
	var t = s.toma
	t.begin(1)
	verify(s.act("toma","lunch_boots")=="" and s.act("toma","lunch_ask")=="","no skipping to lunch")
	s.act("toma","lunch_book")
	t.begin(1)
	s.act("toma","lunch_book")
	verify(t.days==1 and t.asked_book and s.permit==Story.FIRST,"one day for two chats, permit untouched")
	s.act("mara","charge")
	t.begin(1)
	s.act("toma","copy")
	s.act("mara","open")
	s.act("stall","buy")
	t.begin(2)
	verify(s.page("toma").options[0][0]=="deliver","roll comes before social options")
	s.act("toma","deliver")
	verify(s.target()=="toma" and "Optional" in s.objective(),"offer optional lunch after payment")
	var balance := s.coins
	var old := s.snapshot()
	old.version = 4
	for key in ["late_table","bee_bags","toma"]:
		old.erase(key)
	Story.upgrade(old)
	verify(s._valid(old) and old.deliveries==1 and old.toma.days==0,"upgrade preserves deliveries without inventing history")
	verify("book’s coming" in s.page("toma").line,"book changes Toma’s invitation")
	s.act("toma","lunch_later")
	verify(s.target()=="door" and t.days==1,"postponing restores way home without extra credit")
	t.begin(4)
	verify("Still got" in s.page("toma").line and t.days==1,"invitation kept across days away")
	s.act("toma","lunch_ask")
	s.act("toma","lunch_stay")
	s.act("toma","lunch_post")
	verify(t.habit=="post" and t.days==2 and s.act("toma","lunch_boots")=="","personal answer once")
	t.begin(4)
	verify("post" in s.page("toma").line,"remembers the post")
	s.act("toma","lunch_ask")
	s.act("toma","lunch_table")
	t.begin(4)
	s.act("toma","lunch_ask")
	s.act("toma","lunch_sketch")
	verify(t.days==2 and "LATE LUNCH" in s.page("board").line and "bees" in s.page("mara").line,
			"same day can change both public stories")
	for day in range(5,8):
		t.begin(day)
		s.act("toma","lunch_pause")
		if day==5:
			verify(t.bond()==t.Stage.REGULAR,"familiar on third contact day")
	t.begin(7)
	verify(t.bond()==t.Stage.FRIENDS,"friend after five days with a shared experience")
	s.act("toma","lunch_plan")
	t.begin(7)
	verify(s.act("toma","lunch_keep")=="","cannot keep the future appointment immediately")
	t.begin(9)
	s.act("toma","lunch_keep")
	for day in range(10,12):
		t.begin(day)
		s.act("toma","lunch_pause")
	verify(t.kept_plan and t.bond()==t.Stage.TRUSTED,"kept break leads to trust")
	t.begin(11)
	s.act("toma","lunch_confide")
	s.act("toma","lunch_listen")
	for day in range(12,16):
		t.begin(day)
		s.act("toma","lunch_pause")
	verify(t.days==12 and t.bond()==t.Stage.CLOSE_FRIENDS and s.coins==balance,"close with no extra payouts")
	verify(s.save(temp_path)==OK,"save friendship")
	var restored := Story.new()
	restored.restore(temp_path)
	restored.toma.begin(16)
	verify(restored.snapshot()==s.snapshot() and "usual place" in restored.page("toma").line,"close friend after reload")
	var bad := s.snapshot()
	bad.toma.days = 1.5
	verify(not s._valid(bad),"reject fractional contact days")

func talk(who: String, key: Key) -> void:
	await press(KEY_E)
	verify(room.hud.panel.visible and room.town.chatting==who,"talk to "+who)
	if room.hud.panel.visible:
		verify(not room.hud.minimap.visible,"conversation hides minimap")
		verify(get_viewport().gui_get_focus_owner()!=null,"choice focused")
		await press(key)
		if who=="board" and key==KEY_1:
			verify(room.hud.papers.detail,"read before copying witnesses")
			await press(KEY_ENTER)
		verify(not room.hud.panel.visible,"exit conversation")
		verify(room.hud.minimap.visible and room.hud.minimap.objective==room.story.target(),
			"minimap resumes with current objective")

func doorway(capture := false, walk_into_street := false) -> void:
	var was_outside: bool = room.outside
	var zoom: float = room.orbit.desired_distance
	var first: Vector3 = room.actor.position
	var hinge: Node3D = room.town.facades.door_hinge if was_outside else room.architecture.door_hinge
	await press(KEY_E)
	await frames(12)
	verify(absf(hinge.rotation.y) > .05 and absf(hinge.rotation.y)<PI*.5, "hinge swings")
	await frames(DOOR_TICKS)
	verify(room.actor.position==first and room.outside==was_outside and room.passage.amount==1,"open without crossing")
	if was_outside:
		verify(room.hud.minimap.objective=="door","minimap points home when the door is open")
	if capture:
		await shot("outside_open" if was_outside else "inside_open")
	await press(KEY_E)
	await frames(DOOR_TICKS)
	verify(is_zero_approx(hinge.rotation.y) and room.outside==was_outside,"close without crossing")
	await press(KEY_E)
	await frames(DOOR_TICKS)
	var tilt: float = room.orbit.lens.rotation.x
	var stable := true
	Input.action_press(&"move_up")
	for i in 125:
		await frames(1)
		stable = stable and stable_view(zoom,tilt)
		if room.outside!=was_outside:
			break
	if room.outside and not was_outside:
		verify(absf(angle_difference(room.orbit.yaw,deg_to_rad(room.EXIT_YAW))) < EPS,
				"exit opens looking down the street")
		if walk_into_street:
			var start: Vector3 = room.actor.position
			var distance := Town.OUTSIDE.z-start.z
			var ticks := roundi(distance*Engine.physics_ticks_per_second/room.Model.WALK)
			var capture_pending := capture
			for i in ticks:
				await frames(1)
				stable = stable and stable_view(zoom,tilt)
				if capture_pending and not room.hud.fade.visible:
					await shot("threshold")
					capture_pending = false
			var one_step: float = room.Model.WALK/Engine.physics_ticks_per_second
			verify(absf(room.actor.position.x-start.x)<EPS and absf(room.actor.position.z-Town.OUTSIDE.z)<one_step,
					"held movement continues straight out of the shop %s to %s in %d ticks"%[start,room.actor.position,ticks])
	Input.action_release(&"move_up")
	for i in CLOSE_TICKS:
		await frames(1)
		stable = stable and stable_view(zoom,tilt)
	verify(room.outside!=was_outside and room.town.visible==room.outside,"walk over threshold")
	verify(room.hud.minimap.visible==room.outside,"minimap only visible outside")
	if room.outside:
		verify(room.exit_input.is_zero_approx(),"release restores camera-relative movement")
		if not walk_into_street:
			verify(not room.town.signs["door"].visible,"home label stays out of the lens on exit")
	verify(room.passage.amount==0.0 and room._free(room.actor.position),"door closes behind on clear ground")
	verify(is_equal_approx(room.orbit.desired_distance,zoom),"door preserves zoom")
	verify(stable,"actual view stays at the chosen zoom and tilt throughout crossing")

func stable_view(zoom: float, tilt: float) -> bool:
	var orbit = room.orbit
	var aim: Vector3 = orbit.focus + Vector3.UP*orbit.TARGET_Y
	return absf(orbit.lens.position.distance_to(aim)-zoom)<EPS and absf(orbit.lens.rotation.x-tilt)<EPS

func camera_sweep() -> void:
	const ANGLES := 36
	var orbit = room.orbit
	var stable := true
	var home: Vector3 = room.actor.position
	var old_zoom: float = orbit.desired_distance
	var old_pitch: float = orbit.pitch
	var old_yaw: float = orbit.yaw
	# Compare the same input at the door, beside the bakery, under trees
	# and next to the riverside corner. Only the lens may move to clear a sightline.
	var helped := 0
	var clear := 0
	for zoom: float in [orbit.MIN_DISTANCE,orbit.START_DISTANCE,orbit.MAX_DISTANCE]:
		orbit.desired_distance=zoom
		for tilt: float in [orbit.MIN_PITCH,orbit.START_PITCH,orbit.MAX_PITCH]:
			orbit.pitch=deg_to_rad(tilt)
			orbit._frame(1.)
			var expected := INF
			for point in [Vector3(0,0,-5),Vector3(8,0,-5),Vector3(18,0,-3),Vector3(16,0,6.4),
					Vector3(32,0,13),Vector3(0,0,15),Vector3(-17,0,12),BY_NOTICES,RIVER_LANE]:
				room.actor.position=point
				for step in ANGLES:
					var heading := TAU*step/ANGLES
					orbit.yaw=heading
					orbit._frame(1.)
					if room.town.sight.blocked:
						helped += 1
						stable = stable and room.town.sight.arm>=room.town.sight.MIN_ARM
					else:
						clear += 1
						if not is_finite(expected): expected = orbit.lens.rotation.x
						stable = stable and stable_view(zoom,expected)
						stable = stable and absf(angle_difference(orbit.lens.rotation.y,heading)) < EPS
					stable = stable and is_equal_approx(zoom,orbit.desired_distance)
					stable = stable and is_equal_approx(orbit.pitch,deg_to_rad(tilt)) and orbit.yaw==heading
	verify(stable and helped>0 and clear>0,"safe sightlines, %d shortened, %d clear, orbit and input retained"%[helped,clear])
	room.actor.position=home
	orbit.desired_distance=old_zoom
	orbit.pitch=old_pitch
	orbit.yaw=old_yaw
	orbit._frame(1.)

func enter_street() -> void:
	room.orbit.yaw=PI
	await hold(&"move_up",77)
	verify(not room.outside and room.passage.in_reach(room),"closed door stops movement")
	await doorway(false,true)
	var start: Vector3 = room.actor.position
	var forward := Vector3.FORWARD.rotated(Vector3.UP,room.orbit.yaw)
	await hold(&"move_up",SETTLE_TICKS)
	var moved: Vector3 = room.actor.position-start
	verify(moved.normalized().dot(forward) > room.Passage.STRAIGHT_AHEAD,
			"fresh forward input follows the new view")
	room.actor.position=start
	room.orbit.yaw=0

func traverse() -> void:
	await press(KEY_E)
	verify(not room.outside and not room.passage.opening,"rug cannot trigger door")
	await enter_street()
	route_checks()
	await travel_x(Town.MARA.x)
	var minimap = room.hud.minimap
	var position_xz := Vector2(room.actor.position.x,room.actor.position.z)
	verify(minimap.centre_world.distance_to(position_xz)<EPS and minimap.heading.distance_to(Vector2.RIGHT)<EPS and
		minimap.view_direction.distance_to(Vector2.UP)<EPS,"minimap shows eastward travel with camera facing north")
	verify(room.hints.bar.visible and not minimap.get_global_rect().intersects(room.hints.bar.get_global_rect()),
		"minimap clears bakery interaction prompt")
	await talk("mara",KEY_ESCAPE)
	verify(room.story.permit==Story.FIRST,"cancel with no charge")
	await talk("mara",KEY_2)
	verify(room.story.gifted and room.story.coins==Story.START_COIN,"free reading")
	await travel_x(Town.TOMA.x)
	await talk("toma",KEY_2)
	verify(room.story.method=="original","submit faded original")
	await travel_x(Town.MARA.x)
	await talk("mara",KEY_E)
	verify(room.story.permit==Story.DELAYED and room.town.bakery_closed.visible,"stall delayed")
	await travel_x(Town.BOARD.x)
	await talk("board",KEY_1)
	verify(room.story.found_notice,"obtain witnesses")
	await travel_x(Town.TOMA.x)
	await talk("toma",KEY_2)
	verify(room.story.method=="witness","resubmit with witnesses")
	await travel_x(Town.MARA.x)
	await talk("mara",KEY_ENTER)
	verify(room.town.bakery_open.visible and not room.town.bakery_closed.visible,"open stall")
	await travel_x(Town.STALL.x)
	await hold(&"move_down",135)
	verify(absf(room.actor.position.z-(Town.STALL.z-Town.COUNTER.z*.5-room.FOOT_RADIUS))<EPS,"bread stall collision")
	await talk("stall",KEY_1)
	verify(room.story.carrying_roll and room.story.coins==Story.START_COIN-Story.FRIEND_PRICE,"Mara remembers gift")
	await hold(&"move_up",121)
	await travel_x(Town.TOMA.x)
	await talk("toma",KEY_1)
	verify(room.story.deliveries==1 and not room.story.carrying_roll,"deliver roll to Toma")
	await press(KEY_E)
	await press(KEY_2)
	verify(room.hud.panel.visible and room.story.toma.postponed,"can postpone Toma's lunch")
	await press(KEY_ESCAPE)
	await press(KEY_E)
	await pad_button(JOY_BUTTON_A,true)
	await pad_button(JOY_BUTTON_A,false)
	verify(room.hud.panel.visible and room.story.toma.step=="lunch_ask","controller opens lunch choices")
	await press(KEY_1)
	await press(KEY_1)
	verify(room.story.toma.habit=="boots" and "Civilised" in room.hud.speech.text,"multi-page personal lunch")
	await press(KEY_E)
	verify(not room.hud.panel.visible and room.town.chatting=="","return to street from personal reply")
	await travel_x(0)
	await hold(&"move_up",70)
	verify(room.passage.in_reach(room),"reached exterior shop door")
	# Cross both ways with a player-selected zoom. Resetting to the default
	# on transition would otherwise pass a test that always starts there.
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,true)
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,false)
	await frames(DOOR_TICKS)
	verify(room.orbit.distance > room.orbit.START_DISTANCE,"outdoor LB changes the actual zoom")
	await doorway()
	verify(not room.outside and not room.town.visible and room.actor.position.z>room.SPAWN.z,"back inside near entrance")
	var loaded := Story.new()
	loaded.restore(temp_path)
	var home := loaded.snapshot()
	verify(home.satiety>=room.story.satiety and home.satiety-room.story.satiety<=2,"saved hunger within the doorway transition")
	verify(home.rest>=room.story.rest and home.rest-room.story.rest<=2,"rest saved at the doorway")
	home.rest = room.story.rest
	home.satiety = room.story.satiety
	home.appetite_clock = room.story.appetite_clock
	verify(home==room.story.snapshot() and not loaded.outside,"home checkpoint")
	await doorway()
	verify(room.town.bakery_open.visible and room.outside,"revisit open stall")
	room.orbit.yaw=0
	room.actor.position=Vector3(22,0,-1)
	await hold(&"move_down",60)
	verify(absf(room.actor.position.z-(Town.SQUARE.z-2.15-room.FOOT_RADIUS))<EPS,"fountain blocks")
	var quay: float = room.town.layout.QUAY
	room.actor.position=Vector3(6,0,quay-2)
	await hold(&"move_down",70)
	verify(absf(room.actor.position.z-(quay-Ground.PARAPET*.5-room.FOOT_RADIUS))<EPS,"quay blocks")
	var walking_zoom:float = room.orbit.desired_distance
	for bench: Node3D in room.town.benches:
		# Outdoor seats face different views, including across the water.
		var zoom_before:float = room.orbit.MAX_DISTANCE if bench==room.town.benches[0] else walking_zoom
		room.orbit.desired_distance = zoom_before
		room.actor.position = bench.to_global(Vector3(.6,0,1.2))
		await press(KEY_E)
		await frames(SEAT_TICKS)
		verify(room.occupied==bench and room.sit_amount==1.0,"rest on "+bench.name)
		var view:Vector3 = -room.orbit.lens.global_basis.z
		verify(Vector2(view.x,view.z).normalized().dot(Vector2(bench.basis.z.x,bench.basis.z.z))>.99,"seated camera faces out from "+bench.name)
		var arm:Vector3 = room.orbit.lens.global_position-bench.global_position
		var reach:float = room.town.sight.bench_reach(bench,room.orbit.yaw,room.orbit.pitch,zoom_before)
		verify(Vector2(arm.x,arm.z).length()<=reach+EPS,"seated view stays in front of the backdrop at "+bench.name)
		if bench==room.town.benches.back():
			var before:float = room.orbit.yaw
			await right_stick(JOY_AXIS_RIGHT_X,.87)
			await frames(12)
			await right_stick(JOY_AXIS_RIGHT_X,0.)
			await frames(12)
			verify(absf(angle_difference(room.orbit.yaw,before))>.18,"right stick keeps the chosen bench view")
		await press(KEY_E)
		await frames(SEAT_TICKS)
		verify(is_equal_approx(room.orbit.desired_distance,zoom_before),"sitting keeps the walking zoom at "+bench.name)
		var local := bench.to_local(room.actor.position)
		verify(room.occupied==null and room.actor.position==room.standing_point and room._free(room.actor.position)
			and absf(local.x)<EPS and local.z>=Town.BENCH.z*.5+room.FOOT_RADIUS,"stand in front of "+bench.name)
	# Sitting may turn the camera. Start the camera-relative wall test
	# facing north regardless of which view the final bench looks onto.
	room.orbit.yaw = 0.0
	room.actor.position=Vector3(5,0,-4)
	await hold(&"move_up",40)
	verify(absf(room.actor.position.z-Town.DOOR.z-room.FOOT_RADIUS-Town.SILL_DEPTH)<EPS,"projecting window blocks")
	room.actor.position=Vector3(1.10,0,-3.5)
	await hold(&"move_up",70)
	verify(room.actor.position.z>=Town.DOOR.z+Town.TRIM+room.FOOT_RADIUS-EPS,"jamb blocks")
	camera_sweep()
	room.actor.position = Town.DOOR+Vector3(.71,0,1.18)
	room.orbit.yaw = PI*.5
	await frames(3)
	await press(KEY_E)
	await frames(DOOR_TICKS)
	await hold(&"move_down",52)
	await frames(DOOR_TICKS)
	verify(room.outside and not room.passage.opening and room.passage.amount==0,"walking away closes door without crossing")
	room.actor.position = Town.DOOR+Vector3(-.71,0,1.18)
	await frames(3)
	await press(KEY_E)
	await frames(DOOR_TICKS)
	await hold(&"move_up",54)
	verify(not room.outside and room._free(room.actor.position),"off-centre approach clears the jamb")

# Sweep the Oracle's real capsule over each leg. Static scenery must leave
# the route open even when a street bend falls between the sampled points.
func sweep(query: PhysicsShapeQueryParameters3D, start: Vector2, finish: Vector2) -> float:
	var space: PhysicsDirectSpaceState3D = room.actor.get_world_3d().direct_space_state
	var foot := Vector3(start.x,0,start.y)
	var end := Vector3(finish.x,0,finish.y)
	foot.y = Town.Layout.street_y(foot)
	end.y = Town.Layout.street_y(end)
	query.transform.origin = foot+Vector3.UP*(room.BODY_HEIGHT*.5)
	query.motion = Vector3.ZERO
	# cast_motion ignores an initial overlap.
	if not space.intersect_shape(query,1).is_empty():
		return 0.0
	query.motion = end-foot
	return space.cast_motion(query)[0]

func route_checks() -> void:
	var layout = room.town.layout
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room.body_shape
	query.collision_mask = Town.STREET
	# A temporarily occupied street isn't a broken road. The expedition
	# below exercises the same crossings with live pedestrians.
	var ignored: Array[RID] = [room.actor.get_rid()]
	for walker in room.town.walkers:
		ignored.append(walker.npc.get_rid())
	query.exclude = ignored
	check_streets(query)
	check_districts(query)
	var names := {}
	for walker in room.town.walkers:
		if walker is Town.DistrictWalk:
			var who: String = walker.actor.identity
			names[who] = true
			var blocked := ""
			for i in walker.path.size():
				var a: Vector3 = walker.path[i-1]
				var b: Vector3 = walker.path[i]
				if sweep(query,Vector2(a.x,a.z),Vector2(b.x,b.z))<1.0:
					blocked = " from %s to %s"%[a,b]
					break
			verify(blocked.is_empty(),"clear full walking circuit for "+who+blocked)
	verify(names.size()==Town.DistrictWalk.MODELS.size() and room.town.walkers.size()==names.size()+Town.WAYPOINTS.size(),
		"one resident per routine alongside all market walkers")
	var west: float = layout.BRIDGE_X.front()
	var east: float = layout.BRIDGE_X.back()
	var quay := Vector2(0,layout.RIVER_WALK)
	var routes := {
		"Windmill Farm":[Vector2(-55,0),Vector2(-83,-12),Vector2(-104,-12),Vector2(-112,-18)],
		"Observatory":[Vector2(16,0),Vector2(16,-33),Vector2(10,-39),Vector2(0,-40)],
		"Artisan Row":[Vector2(13,0),Vector2(16,-2),Vector2(30,-2),Vector2(53,0),Vector2(72,-6)],
		"Willowbank":[quay,Vector2(west,quay.y),Vector2(west,SOUTH_ROAD_Z),
			Vector2(-57,SOUTH_ROAD_Z),Vector2(-69,55),Vector2(-77,72),Vector2(-88,76)],
		"Festival Green":[quay,Vector2(east,quay.y),Vector2(east,GREEN_APPROACH_Z),Vector2(9,70)],
		"Starfall Harbour":[quay,Vector2(east,quay.y),Vector2(east,SOUTH_ROAD_Z),
			Vector2(31,SOUTH_ROAD_Z),Vector2(41,55),Vector2(48,67),Vector2(58,76),Vector2(69,83)]
	}
	for district in routes:
		var start := Vector2(Town.OUTSIDE.x,Town.OUTSIDE.z)
		var problem := ""
		for finish: Vector2 in [Vector2.ZERO]+routes[district]+[layout.DESTINATIONS[district]]:
			if sweep(query,start,finish)<1.0:
				problem = " blocked from %s to %s"%[start,finish]
				break
			start = finish
		verify(problem.is_empty() and layout.district(start)==district,"shop route to "+district+problem)
	var middle: float = (layout.QUAY+layout.SOUTH_QUAY)*.5
	for x: float in layout.BRIDGE_X:
		for side in [-1,1]:
			var edge := Vector2(x+side*layout.BRIDGE_WIDTH,middle)
			var reach := sweep(query,Vector2(x,middle),edge)
			verify(reach>0.0 and reach<.5,"bridge at %.1f has side rail %d"%[x,side])
	var bank := sweep(query,Vector2(0,SOUTH_ROAD_Z),Vector2(0,middle))
	verify(bank>0.0 and bank<1.0,"south embankment blocks river entry")
	const PROBE := 3.0
	for edge in [Vector2(layout.WEST,-26),Vector2(layout.EAST,-50),Vector2(-44,layout.NORTH),Vector2(-11,layout.SOUTH)]:
		var across := Vector2.RIGHT if edge.x in [layout.WEST,layout.EAST] else Vector2.DOWN
		across *= signf(edge.dot(across))
		var reach := sweep(query,edge-across*PROBE,edge+across*PROBE)
		verify(reach>0.0 and reach<=.5,"outer road ends at "+str(edge))

func check_districts(query: PhysicsShapeQueryParameters3D) -> void:
	# Each path starts on the existing network and ends where the player
	# can stand. Keep these independent of the decorated objects' origins.
	var approaches := {
		"orchard aisle":[Vector2(-104,-12),Vector2(-104,4)],
		"Willowbank gate":[Vector2(-103,76),Vector2(-102,67),Vector2(-102,63)],
		"carousel":[Vector2(13,90),Vector2(7.6,90)],
		"prize booth":[Vector2(0,70),Vector2(0,76.3)],
		"art gallery":[Vector2(81.5,-6),Vector2(81.5,-10)],
		"pottery":[Vector2(96.5,-6),Vector2(96.5,-10)],
		"music circle":[Vector2(87,-6),Vector2(87,2)],
		"tea counter":[Vector2(69,88),Vector2(63,88),Vector2(63,89.6)],
		"city overlook":[Vector2(14.6,49),Vector2(14.6,44),Vector2(12.1,44.4)],
		"shore":[Vector2(69,83),Vector2(69,76),Vector2(71.94,73.85)]
	}
	for label in approaches:
		var path: Array = approaches[label]
		var clear := true
		for i in range(1,path.size()):
			clear = clear and sweep(query,path[i-1],path[i])==1.0
		verify(clear,"clear approach to "+label)
	# The props are solid beyond each approach. Use the player capsule
	# instead of assuming their visible models and colliders line up.
	var obstacles := {"carousel":Vector2(3,90),"pottery":Vector2(96.5,-11.6),"tea counter":Vector2(63,91)}
	for target in obstacles:
		var stop: Vector2 = approaches[target].back()
		var hit := sweep(query,stop,obstacles[target])
		verify(hit>0 and hit<1,target+" has a solid edge")

func check_streets(query: PhysicsShapeQueryParameters3D) -> void:
	# Test the centre and two passing lines on every road. The deliberate
	# end stops at the closed outer lanes have their own tests above.
	const SIDE := .75
	var layout = room.town.layout
	var inset: float = room.FOOT_RADIUS+Ground.PARAPET
	var low := Vector2(layout.WEST,layout.NORTH)+Vector2.ONE*inset
	var high := Vector2(layout.EAST,layout.SOUTH)-Vector2.ONE*inset
	var blocked: Array[String] = []
	var lamps_in_road: Array[Vector2] = []
	var segments := 0
	for road: PackedVector2Array in layout.roads:
		for i in range(1,road.size()):
			segments += 1
			var normal := road[i-1].direction_to(road[i]).orthogonal()
			for lamp: Vector2 in Town.PATH_LIGHTS:
				var nearest := Geometry2D.get_closest_point_to_segment(lamp,road[i-1],road[i])
				if lamp.distance_to(nearest)<(layout.ROAD_WIDTH+Town.LAMP_DIAMETER)*.5:
					lamps_in_road.append(lamp)
			for side: float in [-SIDE,0.0,SIDE]:
				var a := (road[i-1]+normal*side).clamp(low,high)
				var b := (road[i]+normal*side).clamp(low,high)
				if sweep(query,a,b)<1.0:
					blocked.append("%s to %s"%[a,b])
					break
	verify(blocked.is_empty(),"%d street segments clear for passing %s"%[segments,", ".join(blocked)])
	verify(lamps_in_road.is_empty(),"new lamps clear the full road width "+str(lamps_in_road))

func steer(axis: Vector2) -> void:
	for channel in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var event := InputEventJoypadMotion.new()
		event.axis = channel
		event.axis_value = axis.x if channel==JOY_AXIS_LEFT_X else axis.y
		Input.parse_input_event(event)

func guild_spot(p: Vector3) -> void:
	room.actor.position = room.Guild.ORIGIN+p
	room.actor.velocity = Vector3.ZERO
	room.orbit.yaw = 0
	room.orbit._frame(1.0)
	await frames(6)
	verify(room._free(room.actor.position),"standing room at "+str(p))

func guild_visit(capture: bool) -> void:
	var hall = room.guild
	var order = room.story.order
	var before: int = room.story.coins
	var permit: String = room.story.permit
	var old: Dictionary = room.story.snapshot()
	old.version = 3
	old.erase("in_guild")
	old.erase("guild")
	Story.upgrade(old)
	verify(room.story._valid(old) and not old.guild.member,"pre-guild migration")
	room._travel(true,false)
	room.actor.position = hall.STREET
	room.actor.velocity = Vector3.ZERO
	await frames(6)
	await through_public_door()
	await frames(26)
	verify(room.in_guild and hall.root.visible and not room.town.visible,"enter guild from square")
	if not room.in_guild:
		return
	if capture:
		await shot("hall")
	await hold(&"move_up",185)
	verify(hall.target(room)=="registrar","clear path from entrance to reception")
	await guild_spot(hall.BOARD+Vector3.BACK*1.56)
	await press(KEY_E)
	verify(hall.focus=="requests" and room.hud.choices.is_empty(),"visitors can browse only")
	await press(KEY_ESCAPE)
	await guild_spot(hall.DESK+Vector3.BACK*1.41)
	await press(KEY_E)
	verify(hall.focus=="registrar","reception")
	if capture:
		await shot("nell")
	await pad_button(JOY_BUTTON_A,true)
	await pad_button(JOY_BUTTON_A,false)
	verify(order.member and room.story.coins==before-order.FEE,"register for exact fee")
	verify(room.story.act("registrar","register")=="" and room.story.coins==before-order.FEE,"registration cannot repeat")
	await guild_spot(hall.BOARD+Vector3.BACK*1.56)
	await press(KEY_E)
	if capture:
		await view(0,19,7,"request")
	await press(KEY_1)
	verify(not order.active() and room.hud.papers.detail,"read request before signing")
	await press(KEY_ENTER)
	verify(order.active() and order.signers==1,"accept order")
	var checkpoint := Story.new()
	checkpoint.restore(temp_path)
	verify(checkpoint.order.active() and checkpoint.in_guild and checkpoint.order.member,"save active order and hall")
	await press(KEY_I)
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,true)
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,false)
	await frames(3)
	verify(room.bag.is_open() and room.bag.tab==room.bag.Tab.GUILD,"open guild card")
	if capture:
		await shot("guild_card")
	await press(KEY_I)
	for chair in hall.seats:
		var p: Vector3 = chair.position+Vector3.BACK*signf(chair.position.z-hall.TABLE.z)*1.15
		await guild_spot(p)
		await press(KEY_E)
		await frames(95)
		verify(room.occupied==chair and room.sit_amount==1,"sit in "+chair.name)
		await press(KEY_E)
		await frames(40)
		verify(not room.occupied and room._free(room.actor.position),"leave "+chair.name)
	await guild_spot(hall.TABLE+Vector3.BACK*2.58)
	await press(KEY_E)
	verify(hall.focus=="table","party ledger")
	await press(KEY_ESCAPE)
	await guild_spot(hall.SHELVES+Vector3.RIGHT*1.32)
	await press(KEY_E)
	verify(hall.focus=="archives","field notes")
	await press(KEY_ESCAPE)
	await guild_spot(hall.MAP+Vector3.BACK*1.92)
	await press(KEY_E)
	verify(hall.focus=="atlas","map opens")
	if capture:
		await shot("atlas")
	await press(KEY_2)
	await guild_spot(hall.DOOR+Vector3.FORWARD*1.4)
	await through_public_door()
	await frames(23)
	verify(room.outside and not room.in_guild and room.town.north.route=="apple","exit with apple route")
	if not room.outside:
		return
	if not await follow_markers("apple",false):
		return
	for i in order.REQUIRED:
		room.gather_until_ms.clear()
		await press(KEY_E)
	verify(room.story.bag.get("apple",0)==order.REQUIRED,"gather the five apples")
	room.actor.position = Town.MARA+Vector3.BACK*1.22
	await frames(3)
	await press(KEY_E)
	if capture:
		await shot("handin")
	await press(KEY_1)
	verify(order.signed_sheet==order.PAID and room.story.coins==before-order.FEE+order.REWARD,"Mara pays once")
	verify(not room.story.bag.has("apple") and room.town.tarts.visible and room.story.permit==permit,"fresh tarts without changing permit")
	verify(room.story.act("mara","apples")=="" and not order.pay(room.story),"no replay")
	checkpoint.restore(temp_path)
	verify(checkpoint.order.signed_sheet==order.PAID and checkpoint.coins==room.story.coins,"completed job persists")
	if capture:
		await frames(28)
		await view(-17,20,8,"tarts")

func northern_visit(capture: bool) -> void:
	# Ask at the desk without checking out, then follow only the directions
	# that the player sees. The regular errand should survive both detours.
	room._travel(false,false)
	room.actor.velocity = Vector3.ZERO
	room.actor.position = room.Lodging.Inn.DESK+Vector3.BACK*1.42
	var before_key: int = room.story.room_key
	await press(KEY_E)
	verify(room.lodge.focus=="desk","innkeeper offers directions")
	if capture:
		await shot("directions")
	await press(KEY_3)
	verify(room.town.north.route=="guild" and room.story.room_key==before_key,"asking keeps the key")
	room.actor.position = room.SPAWN
	await enter_street()
	var previous: Dictionary = room.story.snapshot()
	if not await follow_markers("guild",capture):
		return
	if capture:
		await view(0,16,16,"guild")
	await press(KEY_F)
	verify(room.town.chatting=="guild","guild door notice")
	await press(KEY_1)
	if not await follow_markers("bridge",capture):
		return
	verify(room.town.district()=="Northern Road","road has a district")
	if capture:
		await view(0,31,12,"bridge")
	# Read the sign and decline the optional Suncrest pin.
	await talk("bridge",KEY_ESCAPE)
	await hold(&"move_up",48)
	verify(room.actor.position.z<Town.Layout.NORTH and room.outside,"walk onto the repaired crossing without an errand")
	verify(room.story.satiety<previous.satiety,"walking to North Bridge builds an appetite")
	verify(room.story.rest<=previous.rest,"walking uses rest")
	previous.rest = room.story.rest
	previous.satiety = room.story.satiety
	previous.appetite_clock = room.story.appetite_clock
	verify(room.story.snapshot()==previous and room.town.north.route.is_empty(),"directions preserve existing errand")

func follow_markers(goal: String, capture: bool) -> bool:
	const WALK_LIMIT := 24
	var north = room.town.north
	var map = room.hud.minimap
	verify(map.objective==goal,"tracked "+goal)
	var saw_gate := false
	room.orbit.yaw = 0
	await pad_button(JOY_BUTTON_B,true)
	for tick in WALK_LIMIT*Engine.physics_ticks_per_second:
		if north.route!=goal:
			break
		if capture and goal=="bridge" and not saw_gate and room.actor.position.z<Town.Layout.NORTH_GATE.y+9:
			saw_gate = true
			steer(Vector2.ZERO)
			await frames(SETTLE_TICKS)
			await view(0,18,11,"north_gate")
		steer(map.centre_world.direction_to(map._target))
		await frames(1)
	steer(Vector2.ZERO)
	await pad_button(JOY_BUTTON_B,false)
	await frames(SETTLE_TICKS)
	var arrived: bool = room.forage.nearest(room)==goal if goal=="apple" else room.town.nearest()==goal
	verify(arrived,"controller reaches %s at %s, target %s"%[goal,room.actor.position,map._target])
	return arrived

# Use only the player's compass targets from the lodge to each destination.
# Exercise both directions through the market and around the guild building.
func evening_walk() -> void:
	room.story = Story.new()
	var s: Story = room.story
	var start := s.evening
	room._travel(true,false)
	room.actor.position = room.passage.landing(0,true)
	start.choose(s,Story.Evening.CITIZEN)
	room._refresh()
	if not await walk_to_evening_goal("loaf"):
		return
	await through_public_door()
	verify(room.shop_id=="loaf","reach the kitchen, not Mara's counter")
	if room.shop_id!="loaf":
		return
	room.actor.position = room.Shops.ORIGINS.loaf+room.Shops.WORK+Vector3.BACK*1.84
	await press(KEY_E)
	await press(KEY_1)
	room.actor.position = room.Shops.ORIGINS.loaf+room.Shops.EXIT+Vector3.FORWARD*1.45
	await through_public_door()
	if not await walk_to_evening_goal("door"):
		return
	start.choose(s,Story.Evening.WATCH)
	room._refresh()
	if not await walk_to_evening_goal("bridge"):
		return
	await press(KEY_E)
	await press(KEY_1)
	verify(start.beacon,"lit the signal on foot")
	if await walk_to_evening_goal("guild"):
		await through_public_door()
		verify(room.in_guild,"come back to the hall")

func walk_to_evening_goal(goal: String) -> bool:
	const WALK_LIMIT := 27
	room.orbit.yaw = 0
	room.orbit.pan_time = room.orbit.PAN_TIME
	await frames(3)
	var map = room.hud.minimap
	verify(map.objective==goal,"journal follows "+goal)
	await pad_button(JOY_BUTTON_B,true)
	var steps := 0
	for tick in WALK_LIMIT*Engine.physics_ticks_per_second:
		var near: bool = room.passage.in_reach(room) if goal=="door" else room.town.nearest()==goal
		if near:
			break
		steer(map.centre_world.direction_to(map._target))
		steps += 1
		await frames(1)
	steer(Vector2.ZERO)
	await pad_button(JOY_BUTTON_B,false)
	await frames(SETTLE_TICKS)
	var reached: bool = room.passage.in_reach(room) if goal=="door" else room.town.nearest()==goal
	verify(reached,"controller route to %s in %d frames at %s heading for %s"%[goal,steps,room.actor.position,map._target])
	return reached

# Optional full-length controller run. No repositioning between the shop,
# Market Bridge, Festival Green, Willow Bridge and the door home.
func expedition() -> void:
	const ARRIVAL := .6
	const TURN_ALLOWANCE_SECONDS := 2.0
	room.orbit.yaw = PI
	await hold(&"move_up",77)
	await doorway(false,true)
	room.orbit.yaw = 0.0
	var layout = room.town.layout
	var west: float = layout.BRIDGE_X.front()
	var east: float = layout.BRIDGE_X.back()
	var zoom: float = room.orbit.distance
	var districts := {}
	var steady := true
	await pad_button(JOY_BUTTON_B,true)
	for goal: Vector2 in [Vector2(0,layout.RIVER_WALK),Vector2(east,layout.RIVER_WALK),
			Vector2(east,GREEN_APPROACH_Z),Vector2(9,70),layout.DESTINATIONS["Festival Green"],
			Vector2(-31,69),Vector2(west,GREEN_APPROACH_Z),Vector2(west,0),Vector2.ZERO,
			Vector2(0,Town.DOOR.z+room.Passage.REACH*.7)]:
		var here := Vector2(room.actor.position.x,room.actor.position.z)
		var timeout: float = here.distance_to(goal)/room.Model.RUN+TURN_ALLOWANCE_SECONDS
		for tick in ceili(timeout*Engine.physics_ticks_per_second):
			if here.distance_to(goal)<ARRIVAL:
				break
			steer(here.direction_to(goal))
			await frames(1)
			here = Vector2(room.actor.position.x,room.actor.position.z)
			districts[room.hud.location.text] = true
			steady = steady and is_equal_approx(zoom,room.orbit.distance) and room.hud.minimap.centre_world.distance_to(here)<EPS
		if here.distance_to(goal)>=ARRIVAL:
			verify(false,"controller route to %s stopped at %s"%[goal,here])
			break
	steer(Vector2.ZERO)
	await pad_button(JOY_BUTTON_B,false)
	await frames(SETTLE_TICKS)
	for nameplate in ["Market Bridge","Festival Green","Willow Bridge"]:
		verify(districts.has(nameplate),"crossed "+nameplate)
	verify(steady,"minimap tracks live position and zoom stays put throughout expedition")
	verify(room.passage.in_reach(room),"controller loop ended at the door")
	if room.passage.in_reach(room):
		await doorway()
		verify(not room.outside,"back inside after crossing both bridges")

# Optional long run with real physics and all residents active. Running
# through Kit's painting spot should interrupt the gesture, not finish it.
func routines() -> void:
	const MAX_SECONDS := 120
	const CROSSING_TICKS := 100
	const RESUME_TICKS := 72
	const APPROACH := 5.0
	const MAX_STALL := 2.0
	const OCCUPY_SECONDS := 6
	var neighbours := {}
	var seen := {}
	var expected := {}
	var moves := {}
	var previous := {}
	var stalled := {}
	for walker in room.town.walkers:
		if walker is Town.DistrictWalk:
			var who: String = walker.actor.identity
			neighbours[who] = walker
			seen[who] = {}
			expected[who] = 0
			for visit in walker.visits:
				if visit.seconds>0:
					expected[who] += 1
			moves[who] = 0
			stalled[who] = 0
	var artist: Town.DistrictWalk = neighbours.kit
	var initial := artist.pause
	await frames(SETTLE_TICKS)
	verify(artist.pause==initial,"indoor time leaves outdoor routines untouched")
	# All six district shifts overlap here, including Lyra's night watch.
	set_shift(17.5)
	room._travel(true,false)
	room.orbit.yaw = 0.0
	var stop: Vector3 = artist.path.front()
	room.actor.position = stop+Vector3.BACK*APPROACH
	await frames(SETTLE_TICKS)
	verify(artist.actor.performing and room.town.signs.kit.visible,"nearby painter works and shows name")
	var interrupted := false
	var stopped_clock := true
	var minimum := INF
	await pad_button(JOY_BUTTON_B,true)
	steer(Vector2.UP)
	for i in CROSSING_TICKS:
		var remaining := artist.pause
		await frames(1)
		minimum = minf(minimum,room.actor.position.distance_to(artist.npc.position))
		if artist.npc.position.distance_to(stop)>Town.Pedestrian.RADIUS:
			interrupted = true
			stopped_clock = stopped_clock and not artist.actor.performing and artist.pause==remaining
	steer(Vector2.ZERO)
	await pad_button(JOY_BUTTON_B,false)
	verify(minimum>=room.FOOT_RADIUS+Town.Pedestrian.RADIUS-EPS and room.actor.position.z<stop.z,
		"runner passes the painter without touching (%.2f m)"%minimum)
	verify(interrupted and stopped_clock,"sidestep pauses work and the activity timer")
	await frames(RESUME_TICKS)
	verify(artist.actor.performing and artist.index==1 and artist.npc.position.distance_to(stop)<Town.Pedestrian.ARRIVAL,
		"painter returns to the same spot and resumes")
	# Occupy the next destination while Kit finishes this painting.
	# A moving passer-by and a player parked at a stall need different responses.
	room.actor.position = artist.path[artist.index]
	var next := artist.index
	await frames(OCCUPY_SECONDS*Engine.physics_ticks_per_second)
	var gap := artist.npc.position.distance_to(room.actor.position)
	verify(artist.index==next and artist.pause==0 and gap>=artist.clearance and gap<APPROACH
		and artist.npc.velocity.length()<Town.Pedestrian.WAIT_SPEED,
		"painter leaves space for a player already at the gallery")
	room.actor.position = Town.OUTSIDE
	for who in neighbours:
		previous[who] = neighbours[who].index
	var healthy := true
	for tick in MAX_SECONDS*Engine.physics_ticks_per_second:
		await frames(1)
		var done := true
		for who in neighbours:
			var w: Town.DistrictWalk = neighbours[who]
			if w.actor.performing:
				seen[who][posmod(w.index-1,w.path.size())] = true
			if w.pause>0.0 or w.npc.velocity.length()>Town.Pedestrian.WAIT_SPEED:
				stalled[who] = 0
			else:
				stalled[who] += 1
				healthy = healthy and stalled[who]<MAX_STALL*Engine.physics_ticks_per_second
			if w.index!=previous[who]:
				moves[who] += 1
				previous[who] = w.index
			# Arrival and turning towards a stop happen on different ticks.
			done = done and moves[who]>=w.path.size() and seen[who].size()==expected[who]
		if done:
			break
	verify(healthy,"no resident stalls between stops")
	for who in neighbours:
		var w: Town.DistrictWalk = neighbours[who]
		var complete: bool = moves[who]>=w.path.size()
		for i in w.visits.size():
			if w.visits[i].seconds>0.0:
				complete = complete and seen[who].has(i)
		verify(complete,"%s completes circuit with %d/%d activities"%[who,seen[who].size(),expected[who]])
	await neighbour_checks()

func neighbour_checks() -> void:
	var town: Town = room.town
	for who in town.locals:
		var plan: Array = Town.Neighbours.PLANS[who]
		var start := float(plan[1])
		var end := float(plan[2])
		verify(Town.Neighbours.greeting(who,start,false).line==plan[4] and
				Town.Neighbours.greeting(who,end,false).line==plan[5] and
				Town.Neighbours.greeting(who,start,true).line==plan[6],who+" shift change and weather")
		var walker: Town.Pedestrian = town.locals[who]
		for side in [Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT]:
			room.actor.position = walker.npc.position+side*1.25
			if room._free(room.actor.position) and town.nearest().is_empty() and not room.nearest_chair() and room.forage.nearest(room).is_empty() and town.neighbour_at(room.actor.position)==who:
				break
		room.interact()
		verify(town.chatting==who and room.hud.nameplate.text==who.capitalize(),"talk to "+who)
		var start_pos := walker.npc.position
		await frames(8)
		verify(walker.npc.position.is_equal_approx(start_pos),who+" waits for you")
		room._respond("")
	set_shift(17.5,true)
	await frames(3)
	for walker in town.walkers:
		if walker is Town.DistrictWalk:
			verify(not walker.on_duty and not walker.actor.performing,walker.actor.identity+" pauses work in rain")

func _check_post_faces(town: Town, distance: int) -> void:
	# Godot assigns automatic names to siblings with the same name. Use
	# the post, board and side so a missing face cannot hide behind another.
	var seen := {}
	var signs := 0
	var far_plane: float = Town.Stream.FAR_METRES[distance]
	for label: Label3D in town.find_children("*","Label3D",true,false):
		var full_range := label.visibility_range_end==0 or label.visibility_range_end>=far_plane
		var post := label.get_parent() as Node3D
		if label.text==Town.Quayside.NAME:
			signs += 1
			verify(full_range,"whole café sign %d at distance %d"%[signs,distance])
		elif post and post.get_parent()==town and SIGNPOSTS.has(post.position):
			var board := int(label.position.x>0)
			var side := signf(label.position.z)
			var key := [post.position,board,side]
			var faces_out := label.basis.z.z*side>.99 and not label.double_sided
			verify(full_range and faces_out and not seen.has(key) and label.text==SIGNPOSTS[post.position][board],
					"%s at %s, side %d, distance %d"%[label.text,post.position,side,distance])
			seen[key] = true
	verify(seen.size()==4*SIGNPOSTS.size(),"both sides of both boards on all five posts")
	# Stream distance and capture mode can leave the café out of view.
	var cafe := town.find_child(Town.Quayside.NAME,true,false)
	verify(signs==(3 if cafe else 0),"all three enamel signs stream with the café")

# These cases run after the timed story route so its normal walker timings
# and input distances remain a separate regression check.
func square_contact(capture: bool) -> void:
	var town: Town = room.town
	var day = town.schedule
	var old_hour: float = town.schedule.hour
	var old_weather: bool = town.raining
	var prior: int = town.stream.distance
	var walker = town.locals.pella
	room._travel(false,false)
	set_shift(12.3)
	await frames(6)
	room._travel(true,false)
	var p: Vector3 = day.PAVEMENT[day.Stop.FOUNTAIN]
	verify(day.at(day.Stop.FOUNTAIN),"lunch at the west rim")
	room.exit_input = Vector2.ZERO
	town.set_physics_process(false)
	var saved: Vector3 = walker.npc.position
	var index: int = walker.index
	place_walker(walker,Vector3(18,0,3))
	var old_yaw: float = room.orbit.yaw
	room.orbit.yaw = 0
	room.orbit.pitch = deg_to_rad(22)
	for entry in [["toma",day.walker],["pella",walker]]:
		var who: String = entry[0]
		var other: CharacterBody3D = entry[1].npc
		room.actor.velocity = Vector3.ZERO
		room.actor.position = other.position+Vector3.LEFT*2.26
		room.actor.reset_physics_interpolation()
		room.orbit._frame(1.)
		await frames(4)
		await hold(&"move_right",58)
		await frames(6)
		var distance: float = room.actor.position.distance_to(other.position)
		verify(absf(distance-room.FOOT_RADIUS-Town.Pedestrian.RADIUS)<.006,who+" solid at fountain "+str(distance))
		var chosen := town.nearest()
		if not chosen:
			chosen = town.neighbour_at(room.actor.position)
		verify(chosen==who,who+" approachable on the square")
		verify(town.signs[who].visible and town.contact_name==who,who+" keeps a visible name when beside the lens")
		if capture:
			await view(-90,22,11,"square_"+who)
			room.orbit.yaw = 0
	for i in Town.Stream.FAR_METRES.size():
		room.set_view_distance(i,false)
		_check_post_faces(town,i)
	room.set_view_distance(prior,false)
	set_shift(23.68)
	place_walker(walker,saved,index)
	room.actor.position = p+Vector3.LEFT*2.48
	town.set_physics_process(true)
	await wait_stop(day.Stop.DESK)
	verify(day.walker.npc.position.distance_to(p)>3,"no double at the lunch spot after work")
	if capture:
		await view(-90,22,11,"square_late")
	room._travel(false,false)
	set_shift(old_hour,old_weather)
	room.orbit.yaw = old_yaw
	await frames(4)

func pedestrian_checks() -> void:
	const LAMP := Vector3(-9,0,-3)
	const STANDING_TICKS := 375
	const CORNER_TICKS := 471
	const SAFETY_EPS := 0.004
	room._travel(true,false)
	room.orbit.yaw = 0
	room.exit_input = Vector2.ZERO
	var walker = room.town.walkers[0]
	var contact: float = room.FOOT_RADIUS + Town.Pedestrian.RADIUS
	var z: float = walker.path[0].z
	var block := Vector3(0,0,z)

	# Hold the walker still to test the physical barrier without any steering.
	room.town.set_physics_process(false)
	place_walker(walker,block)
	room.actor.position = block + Vector3.LEFT*2.5
	await pad_button(JOY_BUTTON_B,true)
	await hold(&"move_right",48)
	await pad_button(JOY_BUTTON_B,false)
	var separation: float = block.x-room.actor.position.x
	verify(absf(separation-contact)<SAFETY_EPS,"sprinting cannot pass through a stationary walker (%.3f m)"%separation)
	room.town.set_physics_process(true)

	await passing_test(walker,Vector3(3,0,z),Vector3(-7,0,z),&"move_left","head-on")
	await passing_test(walker,Vector3(-7,0,z),Vector3(-3,0,z),&"move_right","overtake")

	# The nearer sidestep leads into a lamp. The pedestrian needs the other
	# side and must come back to the original line after passing.
	var standing := Vector3(LAMP.x,0,z+0.01)
	room.actor.position = standing
	place_walker(walker,Vector3(-12,0,z))
	var closest := INF
	var clear_side := false
	for tick in STANDING_TICKS:
		await frames(1)
		var pos: Vector3 = walker.npc.position
		closest = minf(closest,standing.distance_to(pos))
		if absf(pos.x-standing.x)<EPS:
			clear_side = pos.z > standing.z + contact
	verify(closest >= contact-SAFETY_EPS and clear_side,"avoids lamp and player on the open side")
	verify(room.actor.position.is_equal_approx(standing),"waiting player is never pushed")
	verify(walker.npc.position.x > LAMP.x+2.0 and absf(walker.npc.position.z-z)<0.2,"returns to pavement after passing")

	var florist = room.town.walkers[1]
	var corner: Vector3 = florist.path[2]
	var approach: Vector3 = florist.path[1].direction_to(corner)
	room.actor.position = corner
	place_walker(florist,corner-approach*3.0,2)
	await frames(CORNER_TICKS)
	verify(florist.index == 3 and florist.npc.position.z < corner.z-1.0,"continues around an occupied corner")
	await narrow_passage_test(walker,block)
	room._travel(false,false)

func narrow_passage_test(walker, centre: Vector3) -> void:
	const WALL_SIZE := Vector3(5,2,0.3)
	const WALL_OFFSET := 1.0
	const APPROACH := 3.5
	const WAIT_TICKS := 180
	const RESUME_TICKS := 120
	var walls: Array[StaticBody3D] = []
	for side in [Vector3.FORWARD,Vector3.BACK]:
		var wall: StaticBody3D = room.town._block(room.town,WALL_SIZE)
		wall.position = centre + Vector3.LEFT * WALL_SIZE.x * 0.4 + side * WALL_OFFSET
		walls.append(wall)
	room.actor.position = centre
	place_walker(walker,centre + Vector3.LEFT * APPROACH)
	await frames(WAIT_TICKS)
	var gap: float = centre.x - walker.npc.position.x
	verify(gap > walker.clearance and gap < APPROACH and walker.npc.velocity.is_zero_approx(),
		"waits when neither side has space")
	room.actor.position = centre + Vector3.RIGHT * APPROACH
	await frames(RESUME_TICKS)
	verify(walker.npc.position.x > centre.x,"resumes route after a narrow passage clears")
	for wall in walls:
		wall.queue_free()

func place_walker(walker, start: Vector3, destination := 1) -> void:
	walker.npc.position = start
	walker.npc.velocity = Vector3.ZERO
	walker.index = destination
	walker.pause = 0.0
	walker._offset = Vector3.ZERO

func passing_test(walker, start: Vector3, other: Vector3, action: StringName, label: String) -> void:
	const RUN_TICKS := 161
	const MAX_STEP_ERROR := 0.002
	room.actor.position = start
	room.actor.velocity = Vector3.ZERO
	place_walker(walker,other)
	await pad_button(JOY_BUTTON_B,true)
	Input.action_press(action)
	var closest := INF
	var largest_step := 0.0
	var previous: Vector3 = walker.npc.position
	for tick in RUN_TICKS:
		await frames(1)
		var pos: Vector3 = walker.npc.position
		closest = minf(closest,room.actor.position.distance_to(pos))
		largest_step = maxf(largest_step,previous.distance_to(pos))
		previous = pos
	Input.action_release(action)
	await pad_button(JOY_BUTTON_B,false)
	await frames(SETTLE_TICKS)
	var crossed: bool = (room.actor.position.x-walker.npc.position.x)*(start.x-other.x)<0.0
	verify(crossed and closest >= room.FOOT_RADIUS+Town.Pedestrian.RADIUS,
		"%s pass clears both bodies (%.3f m)"%[label,closest])
	verify(absf(room.actor.position.z-start.z)<EPS and largest_step<=Town.Pedestrian.WALK/Engine.physics_ticks_per_second+MAX_STEP_ERROR,
		"%s pass, player drift %.3f m, largest pedestrian step %.3f m"%
		[label,absf(room.actor.position.z-start.z),largest_step])

func marker_pixel(color: Color) -> bool:
	# Allow edge antialiasing and the town's distance fog.
	return color.g > .75 and color.r < .26 and color.b < .28

func rendered_visibility() -> void:
	# Compare each view with a scenery-free reference at the same angle.
	# Both the assisted view and the manual clear view must show the actor.
	const PIXEL_STRIDE := 3
	const MIN_CLEAR_FRACTION := .95
	room._travel(true,false)
	room.hints.hide()
	room.hud.hide()
	# Disable movement and automatic orbit only. Disabling the entire
	# branch removes static obstacles from Godot's physics world.
	room.set_process(false)
	room.set_physics_process(false)
	room.orbit.set_process(false)
	for walker in room.town.walkers:
		walker.npc.hide()
	for npc in room.town.speakers.values():
		npc.hide()
	for sign in room.town.signs.values():
		sign.hide()
	var marker := StandardMaterial3D.new()
	marker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.albedo_color = Color.GREEN
	for part in room.model.find_children("*","MeshInstance3D",true,false):
		part.material_override = marker
	var orbit = room.orbit
	var landing: Vector3 = room.passage.landing(0.,true)
	# Name, actor position, pitch, distance, obstructed yaw, clear yaw.
	# The short views put the lens between the object and the next house.
	for pose in [
			["notice board",Town.BOARD+Vector3.BACK*1.6,orbit.MIN_PITCH,orbit.MIN_DISTANCE,180.,0.],
			["tree trunk",Vector3(Town.GARDEN_TREE.x,0,-1.6),orbit.MIN_PITCH,3.9,180.,0.],
			["fountain",Town.SQUARE+Vector3.FORWARD*2.8,orbit.MIN_PITCH,5.,0.,180.],
			["shop exit",landing,orbit.START_PITCH,orbit.START_DISTANCE,180.,room.EXIT_YAW]]:
		room.actor.position = pose[1]
		room.actor.reset_physics_interpolation()
		orbit.pitch = deg_to_rad(pose[2])
		orbit.desired_distance = pose[3]
		for blocked in [true,false]:
			orbit.yaw = deg_to_rad(pose[4] if blocked else pose[5])
			orbit._frame(1.)
			room.town.hide()
			await RenderingServer.frame_post_draw
			var reference := get_viewport().get_texture().get_image()
			room.town.show()
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			if "--capture" in OS.get_cmdline_user_args() and blocked:
				img.save_png("user://"+pose[0]+".png")
			var samples := 0
			var seen := 0
			for y in range(0,img.get_height(),PIXEL_STRIDE):
				for x in range(0,img.get_width(),PIXEL_STRIDE):
					if marker_pixel(reference.get_pixel(x,y)):
						samples += 1
						seen += int(marker_pixel(img.get_pixel(x,y)))
			var fraction := float(seen)/maxi(samples,1)
			var occupancy := float(samples*PIXEL_STRIDE*PIXEL_STRIDE)/(img.get_width()*img.get_height())
			var expected := fraction>=MIN_CLEAR_FRACTION and occupancy<.46
			print("TRACE ",pose[0]," arm ",orbit.lens.position.distance_to(room.actor.position)," screen % ",occupancy*100)
			verify(samples > 0 and expected,"%s %s, %.1f%% visible" %
					[pose[0],"assisted" if blocked else "clear",fraction*100])

func set_shift(hour: float, rain := false) -> void:
	# Hold a deterministic forecast during this visit, leaving movement live.
	room.world_time.seconds = hour*room.WorldTime.HOUR_SECONDS
	room._next_sky = room.WorldTime.DAY_SECONDS
	room.town.apply_weather(hour,1.0 if rain else .18,1.0 if rain else 0.0)
	room.hud.set_world_time(room.world_time.day,hour,"Rain" if rain else "Clear")

func wait_stop(stop: int) -> void:
	var day = room.town.schedule
	const LIMIT := 32*60
	for i in LIMIT:
		if day.at(stop):
			break
		await get_tree().physics_frame
	verify(day.at(stop),"scheduled stop %d from %d at %s"%[stop,day.stop,day.walker.npc.position])

func _rack_sightline(origin: Vector3, interior: Node3D) -> void:
	var display := interior.get_node("Copper kitchen")
	var previous: Vector3 = room.actor.position
	room.actor.position = origin+Vector3(-5.26,0,4.23)
	room.orbit.lens.position = room.actor.position+Vector3(0,1.3,-5.1)
	room.orbit._clear_view()
	var covered: bool = room.orbit.faded.has(display) and not room.orbit.faded[display].is_empty()
	var changes: Array = room.orbit.faded.get(display,[])
	for change in changes:
		if change[1]>=0:
			covered = covered and change[0].get_active_material(change[1]).albedo_color.a<.3
	verify(covered,"the combined pan rack clears the player's sightline")
	room.orbit.lens.position = room.actor.position+Vector3(0,2.4,1.4)
	room.orbit._clear_view()
	var restored: bool = not room.orbit.faded.has(display)
	for change in changes:
		if change[1]>=0:
			restored = restored and change[0].get_surface_override_material(change[1])==change[2]
	verify(restored,"the pan rack regains its original materials after turning")
	room.actor.position = previous

func _forge_stock(capture: bool) -> void:
	var wallet: int = room.story.coins
	var pieces := ["wood_blade","sun_shield","iron_pan"]
	await press(KEY_E)
	verify(room.hud.panel.visible and room.hud.shop.visible,"Dain offers his stock in conversation")
	for button in [JOY_BUTTON_Y,JOY_BUTTON_DPAD_RIGHT]:
		await pad_button(button,true)
		await pad_button(button,false)
	var counter = room.bag
	verify(counter.is_open() and counter.vendor=="dain" and counter._cards.keys()==pieces and counter.selected=="sun_shield","controller opens Dain’s shelf and focuses the shield")
	if capture:
		await shot("forge_stock")
	for repeat in 2:
		await pad_button(JOY_BUTTON_A,true)
		await pad_button(JOY_BUTTON_A,false)
	var price: int = Story.Goods.ITEMS.sun_shield.buy
	verify(room.story.coins==wallet-price and room.story.bag.get("sun_shield")==1,"pay Dain the quoted price once")
	await press(KEY_I)
	room.inventory_action("equip","sun_shield")
	verify(room.worn=="sun_shield" and room.story.inventory_action("sell","sun_shield","dain").is_empty(),"cannot sell a worn shield")
	if capture:
		await view(0,14,5.9,"worn_shield")
	room.inventory_action("unequip","sun_shield")
	room.inventory_action("sell","sun_shield","dain")
	verify(not room.story.bag.has("sun_shield") and room.story.coins==wallet-price+Story.Goods.ITEMS.sun_shield.sell,"Dain buys his shield back")
	var balance: int = room.story.coins
	room.inventory_action("buy","apple","mara")
	verify(room.story.coins==balance and not room.story.bag.has("apple"),"no buying from Mara at Dain’s desk")

func artisan_visit(capture: bool) -> void:
	var s: Story = room.story
	var plan = Story.Shops
	room._travel(true,false)
	set_shift(10)
	s.coins = Story.START_COIN
	# Two people can pass between the craft booths and the studio.
	for lane in [-14.94,-13.71]:
		var clear := true
		for step in 45:
			var foot := Vector3(78+step*.5,0,lane)
			if not room._free(foot):
				print("LANE ",foot)
				clear = false
		verify(clear,"through lane along Skyglass at "+str(lane))
	if capture:
		room.actor.position = Vector3(88.85,0,-4.73)
		await frames(38)
		await view(19,16,14.7,"artisan_approach")
		await view(0,9,14,"studio_front")
		room.actor.position = Vector3(94,0,-1.7)
		await view(180,13,8.5,"tailor_front")
	for id in plan.ROW:
		var origin: Vector3 = plan.ORIGINS[id]
		var master: String = plan.MASTERS[id]
		var station: String = plan.STATIONS[id]
		var sample: String = plan.SAMPLES[id]
		var north: bool = id in plan.NORTH_FACING
		# Approach Briar & Bloom beside the bench at the music circle.
		var offset := Vector3.LEFT*1.27 if id=="florist" else Vector3.ZERO
		room.actor.position = plan.DOORS[id]+plan.landing(id)*1.95+offset
		verify(room._free(room.actor.position),"clear approach to "+id)
		room.orbit.yaw = PI if north else 0
		await frames(12)
		if capture:
			await view(180 if north else 0,18,7.8,id+"_door")
		await hold(&"move_up",37)
		await frames(6)
		verify(room.town.nearest()==id,"reach "+id+" at "+str(room.actor.position))
		await through_public_door()
		await frames(24)
		verify(room.shop_id==id and room.shops.roots[id].visible,"enter "+id)
		if room.shop_id!=id:
			return
		var interior: Node3D = room.shops.roots[id]
		verify(interior.get_meta(&"pane_count",0)>=6 and interior.get_meta(&"view_sheet","")==id,"only the visitor’s windows load at "+id)
		if capture:
			await view(0,24,13,id)
		await hold(&"move_up",203)
		await frames(8)
		await press(KEY_E)
		verify(room.town.chatting==master,"meet "+master+" at "+str(room.actor.position))
		if capture:
			await frames(8)
			await shot(master)
		var before := s.coins
		var item: String = plan.SUPPLIES[master].keys().front()
		await press(KEY_1)
		verify(s.bag.get(item)==1 and s.coins==before-plan.SUPPLIES[master][item],"buy "+item)
		if room.town.chatting:
			await press(KEY_ESCAPE)
		if master=="dain":
			await _forge_stock(capture)
		for spot in [sample,station]:
			room.actor.position = origin+plan.POINTS[id][spot]+Vector3.BACK*1.78
			await frames(9)
			await press(KEY_E)
			verify(room.town.chatting==spot and not room.hud.speech.text.is_empty(),"inspect "+spot)
			if capture:
				await frames(9)
				await shot(spot)
			if spot=="signboard":
				await press(KEY_2)
				verify(s.bread_sign=="still","choose a bakery sign")
			if room.town.chatting:
				await press(KEY_ESCAPE)
		if station=="bouquet":
			verify(s.act(station,"make").is_empty(),"no apple")
			s.inventory_action("gather","apple")
		var balance := s.coins
		if station=="anvil":
			verify(room.town.sound.surface(room.actor.position,false)=="stone","forge stone footsteps")
			s.coins = 0
			verify(s.act(station,"make").is_empty() and s.bag.has("shell"),"no money for blank")
			s.coins = balance
		var recipe: Dictionary = plan.RECIPES[station]
		s.bag[recipe.product] = Story.Goods.STACK_LIMIT
		verify(s.act(station,"make").is_empty() and s.bag.has(recipe.cost[0]) and s.coins==balance,"full "+station)
		s.bag.erase(recipe.product)
		await press(KEY_E)
		await press(KEY_1)
		verify(s.bag.get(recipe.product)==1 and s.act(station,"make").is_empty() and s.coins==balance-recipe.get("fee",0),"make exactly one "+recipe.product)
		verify(s.page(master).line==plan.CALLBACKS[master],"recognises "+recipe.product)
		if room.town.chatting:
			await press(KEY_ESCAPE)
		if id=="tailor":
			room.inventory_action("equip","satchel","")
			verify(s.equipped=="satchel","wear the courier bag")
		var saved := Story.new()
		saved.restore(temp_path)
		verify(saved.shop_id==id and saved.bag==s.bag and saved.bread_sign==s.bread_sign,"saved "+id)
		room.begin_solo()
		verify(room.shop_id==id and room.shops.target(room)==station,"restore "+station)
		verify(room.shops.chairs[id].is_empty(),"no dining chairs in "+id)
		for title in room.shops.artisan.DISPLAYS[id]:
			var island: Node3D = room.shops.roots[id].get_node_or_null(NodePath(title))
			verify(island and not room._free(island.global_position),title+" stops the player")
			if id=="tailor" and island:
				var mat := island.to_global(Vector3.BACK*1.19)
				var edge := island.to_global(Vector3.BACK*1.39)
				verify(room.town.sound.surface(mat,false)=="rug" and room._free(mat),title+" carpet by the display")
				verify(room.town.sound.surface(edge,false)=="wood",title+" angled edge returns to wood")
				verify(room.town.sound.surface(island.position,false)=="wood",title+" cannot change the lodge floor")
		for lane in [-1.32,0,1.32]:
			var clear := true
			for step in 20:
				# Start one metre in front of the closed door. Its opening
				# and crossing are exercised separately above.
				var foot := Vector3(lane,0,plan.EXIT.z-1.-.48*step)
				if not room._free(origin+foot):
					print("LANE ",id,foot)
					clear = false
			verify(clear,id+" clear access all the way to the counter")
		if id=="smith":
			await _rack_sightline(origin,interior)
		if capture:
			room.actor.position = origin+Vector3(0,0,3.35)
			await frames(19)
			await view(0,20,11.5,id+"_look")
			await view(48,11,6.9,id+"_west")
			await view(-48,11,6.9,id+"_east")
			if id=="smith":
				room.actor.position = origin+Vector3(-5.26,0,4.23)
				await frames(11)
				await view(90,5,3.55,"forge_glass")
				await view(76,6,4.5,"forge_glass_turn")
				set_shift(23,true)
				await frames(4)
				await view(90,5,3.55,"forge_glass_night")
				set_shift(11)
				await view(180,4,4.9,"forge_glass_front")
			room.orbit.yaw = 0
		room.actor.position = origin+plan.EXIT+Vector3.FORWARD*1.45
		await frames(9)
		await through_public_door()
		verify(room.outside and room.town.nearest()==id and room._free(room.actor.position),"exit "+id)
		verify(not interior.has_meta(&"view_sheet"),"release "+id+" views on exit")
	room.guild.place(room,s,true,Vector3.INF,false,"loaf")
	await frames(8)
	verify(room.shops.bread_label.text=="STILL WARM","bakery hangs the studio sign")
	if capture:
		room.actor.position = plan.ORIGINS.loaf+plan.DESK+Vector3.BACK*1.7
		await frames(12)
		await view(0,13,5.2,"bread_sign")

func tea_visit(capture: bool) -> void:
	var tea = room.shops.tearoom
	var plan := Story.Shops
	var origin: Vector3 = plan.ORIGINS.tea
	room._travel(true,false)
	set_shift(9)
	await frames(20)
	room.actor.position = plan.TEA_DOOR+Vector3.FORWARD*3.34
	room.orbit.yaw = PI
	await frames(10)
	if capture:
		await view(180,18,7,"tea_door")
	await hold(&"move_up",39)
	await frames(7)
	verify(room.town.nearest()=="tea","reach harbour door at "+str(room.actor.position))
	await through_public_door()
	await frames(34)
	verify(room.shop_id=="tea" and tea.keeper.visible and not room.town.locals.juno.npc.visible,"one Juno for breakfast")
	if room.shop_id!="tea":
		return
	if capture:
		await view(0,22,12.5,"tea")
	await hold(&"move_up",177)
	await frames(9)
	verify(room.shops.target(room)=="service","reach Juno at "+str(room.actor.position))
	await press(KEY_E)
	verify(room.town.chatting=="service","tea menu")
	if capture:
		await frames(24)
		await shot("juno")
	var balance: int = room.story.coins
	set_shift(11)
	await frames(4)
	verify(tea.keeper.visible,"finish the order before leaving")
	await press(KEY_2)
	await frames(15)
	verify(room.story.tea_order=="mint" and room.story.coins==balance and tea.cups.mint.visible,"served mint tea")
	verify(not tea.keeper.visible and not room.town.juno_inside,"terrace service")
	await press(KEY_E)
	verify(room.hud.nameplate.text=="House pot","self-service keeps the tearoom open")
	await press(KEY_ESCAPE)
	set_shift(11,true)
	await frames(8)
	await press(KEY_E)
	verify(tea.keeper.visible and "Garden mint" in room.hud.speech.text,"rain brings Juno in and she remembers")
	await press(KEY_ESCAPE)
	room.begin_solo()
	verify(room.shop_id=="tea" and room.story.tea_order=="mint","saved tea order and location")
	set_shift(12.5,true)
	for spot in ["spyglass","logbook"]:
		room.actor.position = origin+plan.POINTS.tea[spot]+Vector3.BACK*1.52
		await frames(9)
		await press(KEY_E)
		verify(room.town.chatting==spot,"inspect "+spot)
		if capture:
			await frames(6)
			await shot(spot)
		await press(KEY_ESCAPE)
	set_shift(19.25)
	if capture:
		room.actor.position = origin+Vector3.BACK*4.36
		await frames(13)
		await view(-16,19,10,"tea_evening")
	for seat in room.shops.chairs.tea:
		room.actor.position = seat.global_position+seat.global_basis.x*1.15
		await frames(6)
		await press(KEY_E)
		await frames(95)
		verify(room.occupied==seat and room.sit_amount==1,"take tea at "+str(seat.position))
		await press(KEY_E)
		await frames(40)
		verify(not room.occupied and room._free(room.actor.position),"leave tea seat")
	set_shift(22)
	room.actor.position = origin+plan.EXIT+Vector3.FORWARD*1.38
	await frames(12)
	if capture:
		await view(0,22,12,"tea_night")
	await through_public_door()
	verify(room.outside and room.town.nearest()=="tea" and room._free(room.actor.position),"back on terrace")

func shop_visit(capture: bool) -> void:
	var s: Story = room.story
	room._travel(true,false)
	set_shift(10)
	for id in ["loaf","quill"]:
		var origin: Vector3 = Story.Shops.ORIGINS[id]
		var plan: Dictionary = Story.Shops.POINTS[id]
		var counter := "nia" if id=="loaf" else "scribe"
		var station := "oven" if id=="loaf" else "press"
		var display := "recipe" if id=="loaf" else "orrery"
		room.actor.position = Story.Shops.DOORS[id]+Vector3(.32,0,3.35)
		room.orbit.yaw = 0
		if capture:
			await view(10,22,7.2,id+"_door")
			room.orbit.yaw = 0
		await hold(&"move_up",37)
		await frames(6)
		verify(room.town.nearest()==id,"walk to "+id+" at "+str(room.actor.position))
		await through_public_door()
		verify(room.shop_id==id and room.shops.roots[id].visible and not room.outside,"enter "+id)
		if room.shop_id!=id:
			return
		await frames(24)
		if capture:
			await view(0,26,13,id)
			await view(29,27,10.5,id+"_side")
			room.orbit.yaw = 0
		await hold(&"move_up",203)
		await frames(8)
		verify(room.shops.target(room)==counter and room.vendor_here()==Story.Shops.VENDORS[counter],"walk to counter at "+str(room.actor.position))
		await press(KEY_E)
		verify(room.town.chatting==counter and room.hud.shop.visible,"counter at "+id)
		if capture:
			await frames(8)
			await shot(id+"_counter")
		await press(KEY_ESCAPE)
		room.inventory_action("buy","biscuit" if id=="loaf" else "journal",room.vendor_here())
		if id=="loaf":
			verify(s.bag.get("biscuit")==1,"buy a biscuit")
			s.act("mara","charge")
		else:
			verify(s.bag.get("journal")==1,"buy a journal")
		for which in [display,station]:
			room.actor.position = origin+plan[which]+Vector3.BACK*1.84
			await frames(8)
			await press(KEY_E)
			verify(room.town.chatting==which and not room.hud.speech.text.is_empty(),"inspect "+which)
			if capture:
				await frames(9)
				await shot(which)
			await press(KEY_ESCAPE)
		var recipe: Dictionary = Story.Shops.RECIPES[station]
		verify(s.act(station,"make").is_empty(),"missing ingredients at "+station)
		for item in recipe.cost:
			s.inventory_action("gather",item)
		var count: int = s.bag.get(recipe.product,0)
		s.bag[recipe.product] = Story.Goods.STACK_LIMIT
		verify(s.act(station,"make").is_empty() and s.bag.has(recipe.cost[0]),"full stack keeps ingredients")
		s.bag[recipe.product] = count
		await press(KEY_E)
		await press(KEY_1)
		verify(s.bag.get(recipe.product)==count+1 and s.act(station,"make").is_empty(),"craft exactly once at "+station)
		var saved := Story.new()
		saved.restore(temp_path)
		verify(saved.shop_id==id and saved.bag==s.bag,"saved shop and crafting at "+id)
		room.begin_solo()
		verify(room.shop_id==id and room.shops.target(room)==station,"restore to "+station)
		for chair in room.shops.chairs[id]:
			room.actor.position = chair.global_position+Vector3.BACK*signf(chair.position.z-room.shops.TABLE_Z)*1.15
			await frames(6)
			await press(KEY_E)
			await frames(95)
			verify(room.occupied==chair and room.sit_amount==1,"sit at "+id)
			await press(KEY_E)
			await frames(40)
			verify(not room.occupied and room._free(room.actor.position),"stand at "+id)
		room.actor.position = origin+Story.Shops.EXIT+Vector3.FORWARD*1.45
		await frames(9)
		await through_public_door()
		verify(room.outside and not room.shop_id and room.town.nearest()==id and room._free(room.actor.position),"exit "+id)
		s.coins = 8*Story.Money.GOLD

func starling_visit(capture: bool) -> void:
	var pub = room.tavern
	var day = room.town.schedule
	var s: Story = room.story
	room._travel(true,false)
	room.actor.position = Vector3(12,0,0)
	set_shift(7)
	await wait_stop(day.Stop.BAKER)
	verify(room.town.marker("toma").distance_to(Town.MARA)<2,"visiting Mara")
	room.actor.position = Vector3(5.17,0,-1.06)
	set_shift(7.01)
	await frames(6)
	if capture:
		await view(-24,21,6.5,"breakfast")
	room.actor.position = day.PAVEMENT[day.Stop.BAKER]+Vector3.BACK*1.46
	await frames(4)
	await press(KEY_E)
	verify(room.town.chatting=="toma","talk to Toma by the bakery")
	set_shift(12)
	await frames(15)
	verify(day.at(day.Stop.BAKER),"conversation holds the scheduled departure")
	await press(KEY_ESCAPE)
	room.actor.position = Town.TOMA+Vector3.BACK*1.37
	await wait_stop(day.Stop.FOUNTAIN)
	await frames(3)
	verify(day.walker.model.bread.visible and not day.walker.model.ledger.visible,"Toma sets aside his book for lunch")
	s.act("mara","charge")
	await talk("scribe",KEY_1)
	verify(s.permit==Story.FILED and room.vendor_here()=="toma","clerk files a permit and keeps the shop open")
	s.act("mara","open")
	s.act("stall","buy")
	var florist: Town.Pedestrian = room.town.locals.pella
	room._refresh()
	const MEETING_TICKS := 60*60
	for tick in MEETING_TICKS:
		if florist.index==1 and florist.pause>Town.Pedestrian.STOP_SECONDS:
			break
		await get_tree().physics_frame
	room.actor.position = Vector3(19,0,2.5)
	await frames(50)
	# 12:15 starts a new two-line exchange on the town clock.
	set_shift(12.25)
	await frames(5)
	verify(day.caption.visible and day.caption.text.begins_with("Pella"),"Pella stops to talk by the fountain")
	if capture:
		room.hud.toast.hide()
		await view(-14,21,7,"fountain_break")
	room.town.bee_bags.show()
	set_shift(12.25+day.LINE_SECONDS*room.WorldTime.SPEED/room.WorldTime.HOUR_SECONDS)
	await frames(4)
	verify(day.caption.visible and "preliminary bee" in day.caption.text,"Toma remembers the bee bags")
	room.town.bee_bags.visible = s.bee_bags
	room.actor.position = Town.TOMA+Vector3.BACK*1.37
	set_shift(12.5,true)
	await wait_stop(day.Stop.PUB)
	verify(day.indoors and pub.visitor.visible and not day.walker.npc.visible,"rain moves lunch under cover")
	room.actor.position = Town.PUB_DOOR+Vector3.FORWARD*1.44
	await frames(12)
	await through_public_door()
	verify(room.in_tavern and pub.root.visible and not room.outside and not room.in_guild,"enter The Starling")
	if not room.in_tavern:
		return
	await frames(30)
	if capture:
		await view(0,27,11.5,"starling")
	await hold(&"move_up",176)
	verify(pub.target(room)=="bar","walk straight to bar")
	var balance := s.coins
	await press(KEY_E)
	if capture:
		await frames(6)
		await shot("starling_bar")
	await press(KEY_1)
	verify(s.bag.get("biscuit")==1 and s.coins==balance-Story.BISCUIT_PRICE,"buy biscuit from Pip")
	var saved := Story.new()
	saved.restore(temp_path)
	verify(saved.in_tavern and saved.bag==s.bag and not saved.outside,"tavern checkpoint")
	room.actor.position = pub.ORIGIN+pub.GUEST+Vector3.BACK*1.35
	await frames(10)
	await press(KEY_E)
	verify(room.town.chatting=="toma" and not room.hud.minimap.visible,"speak at bar")
	await press(KEY_1)
	verify(s.deliveries==1,"deliver to Toma indoors")
	await press(KEY_E)
	await press(KEY_1)
	if capture:
		await frames(8)
		await shot("starling_lunch")
	await press(KEY_1)
	await press(KEY_1)
	await press(KEY_E)
	verify(s.toma.habit=="boots","friendship continues at the bar")
	for chair in pub.seats:
		room.actor.position = chair.global_position+Vector3.BACK*signf(chair.position.z-pub.TABLE_Z)*1.15
		await frames(6)
		await press(KEY_E)
		await frames(95)
		verify(room.occupied==chair and room.sit_amount==1,"sit in "+chair.name)
		await press(KEY_E)
		await frames(40)
		verify(not room.occupied and room._free(room.actor.position),"leave "+chair.name)
	for place in ["fire","songs","street"]:
		room.actor.position = pub.ORIGIN+pub.POINTS[place]+Vector3.BACK*(-1.4 if place=="street" else 1.55)
		await frames(8)
		if place=="street":
			await through_public_door()
		else:
			await press(KEY_E)
		if place!="street":
			verify(room.town.chatting==place,"inspect "+place)
			await press(KEY_ESCAPE)
	verify(room.outside and not room.in_tavern and room.town.nearest()=="starling","exit onto the market")
	room.actor.position = Vector3(11,0,0)
	set_shift(15)
	await wait_stop(day.Stop.DESK)
	set_shift(18.5)
	await wait_stop(day.Stop.PUB)
	set_shift(21)
	await wait_stop(day.Stop.DESK)
	verify(not pub.visitor.visible and day.walker.npc.visible,"evening return to Ink & Quill")

func toma_visit(capture: bool) -> void:
	var s: Story = room.story
	s.act("mara","charge")
	s.act("toma","copy")
	s.act("mara","open")
	s.act("stall","buy")
	room._travel(true,false)
	room.actor.position = Town.TOMA+Vector3.BACK*1.29
	await frames(20)
	await talk("toma",KEY_1)
	verify(not room.town.lunch_notice.visible and not room.town.bee_bags.visible,"no lunch props before choices")
	await press(KEY_E)
	await press(KEY_1)
	await frames(10)
	if capture:
		await shot("toma_lunch")
	await press(KEY_3)
	verify(s.toma.sketch and room.town.bee_bags.visible,"closed book puts bees on Mara’s counter")
	await press(KEY_ESCAPE)
	await press(KEY_E)
	await press(KEY_1)
	await press(KEY_2)
	verify(s.toma.club and room.town.lunch_notice.visible,"open lunch posts a notice")
	await press(KEY_ESCAPE)
	for stop in [[Vector3(14,0,-2.85),"toma_notice"],[Vector3(11.4,0,2.52),"toma_bees"]]:
		room.actor.position = stop[0]
		await frames(16)
		await press(KEY_E)
		await frames(10)
		if capture:
			await shot(stop[1])
		await press(KEY_ESCAPE)

func town_visuals() -> void:
	await shot("inside")
	room.orbit.yaw=PI
	await hold(&"move_up",54)
	await doorway(true,true)
	await shot("exit_view")
	room.orbit.reset()
	await frames(28)
	await shot("entry")
	await view(-65,27,8.2,"angle")
	room.actor.position=Vector3(7.3,0,-2.67)
	await frames(30)
	await press(KEY_E)
	await frames(22)
	verify(room.hud.panel.position.y>370 and room.hud.speech.get_global_rect().end.y<690,"dialogue fits in viewport")
	await shot("baker")
	await press(KEY_1)
	await frames(12)
	await shot("earned")
	room.actor.position=Vector3(14,0,-2.85)
	await frames(25)
	await press(KEY_E)
	await frames(8)
	await shot("notice")
	await press(KEY_1)
	room.actor.position=Vector3(23.35,0,-2.83)
	await frames(20)
	await press(KEY_E)
	await frames(14)
	await shot("copyist")
	await press(KEY_1)
	room.actor.position=Vector3(8.2,0,-3.04)
	await frames(19)
	await talk("mara",KEY_1)
	room.actor.position=Vector3(11.4,0,2.52)
	await frames(10)
	await press(KEY_E)
	await frames(10)
	await shot("bread")
	await press(KEY_1)
	room.actor.position=Vector3(22,0,7.9)
	await view(13,31,11,"plaza")
	room.actor.position=Vector3(15,0,11.5)
	await view(-149,19,7.2,"river")
	room.actor.position=Vector3(5,0,1.6)
	await view(-6,19,9.3,"street")
	await view(-36,36,13.5,"aerial")
	room.actor.position=Vector3(17,0,7.3)
	await view(-85,25,13,"canopy")
	room.actor.position=Vector3(32,0,14.3)
	await view(95,25,13,"corner")
	room.actor.position=Vector3(33,0,15)
	await view(90,26,13,"eastwall")
	room.actor.position=Vector3(26,0,12)
	await view(145,22,13,"riverside")
	room.actor.position=Vector3(8.4,0,-4.93)
	await view(160,24,13,"under_bakery")
	await view(85,20,13,"bakery_side")
	room.actor.position=RIVER_LANE
	await view(0,9,11,"riverside_lane")
	room.actor.position=BY_NOTICES
	await view(0,10,10,"beside_notices")
	await view(268,9,13,"below_awning")
	await view(106,15,11,"terrace_corner")
	room.actor.position=Vector3(20.45,0,.1)
	await view(13,13,10,"behind_fountain")
	room.actor.position=Vector3(32,0,14.3)
	await view(-105,30,22,"panorama")
	room.actor.position=Vector3(0,0,-4.7)
	await view(0,18,6.5,"return")
	await doorway(true)
	print("TOWN draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

# A visitor can be indoors for minutes. Warm only a local patch while
# their own door swings and release it if they change their mind.
func street_preview(id: String, distance: int) -> void:
	const LONG_STAY_TICKS := 240
	var stream = room.town.stream
	room.set_view_distance(distance,false)
	await frames(LONG_STAY_TICKS)
	var entry: Vector3 = room.town.entries.outside[id].at
	var at := Vector2(entry.x,entry.z)
	var context := id+" view "+str(distance)
	verify(stream.active.is_empty() and room.shop_id==id,"street unloaded after a long stay at "+context)
	await press(KEY_E)
	await frames(DOOR_TICKS)
	var local: bool = stream._preview and stream._anchor.is_equal_approx(at) and stream.settled()
	for key in stream.active:
		local = local and stream._distance_sq(key)<=stream.CELL_METRES*stream.CELL_METRES
	verify(not room.outside and room.portal.opening and local and not stream.active.is_empty(),
		"street ready before crossing "+context+"   "+str(stream.active.size())+" cells")
	await press(KEY_E)
	await frames(LONG_STAY_TICKS)
	verify(not room.portal.opening and not room.outside and stream.active.is_empty(),"cancel and retire preview "+context)

func through_public_door() -> void:
	var street: bool = room.outside
	var start: Vector3 = room.actor.position
	await press(KEY_E)
	await frames(DOOR_TICKS)
	verify(room.portal.opening and room.portal.swing==1 and room.outside==street and room.actor.position.distance_to(start)<EPS,"latch without travel at "+str(start))
	Input.action_press(&"move_up")
	for step in 110:
		await frames(1)
		if room.outside!=street:
			break
	Input.action_release(&"move_up")
	await frames(4)
	verify(room.outside!=street,"walk over public sill at "+str(room.actor.position))
