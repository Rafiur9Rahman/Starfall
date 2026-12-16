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
const TEMP := "user://town_regression_"
var temp_path := TEMP + str(Time.get_ticks_usec()) + ".json"

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(8)
	await story_checks()
	if "--visibility" in OS.get_cmdline_user_args():
		await rendered_visibility()
	elif "--capture" in OS.get_cmdline_user_args():
		await town_visuals()
	elif "--expedition" in OS.get_cmdline_user_args():
		await expedition()
	elif "--routines" in OS.get_cmdline_user_args():
		await routines()
	else:
		await traverse()
		await pedestrian_checks()
	for path in [temp_path,temp_path+".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("TOWN failures: ",errors)
	get_tree().quit(int(errors>0))

func story_checks() -> void:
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

func talk(who: String, key: Key) -> void:
	await press(KEY_E)
	verify(room.hud.panel.visible and room.town.chatting==who,"talk to "+who)
	if room.hud.panel.visible:
		verify(not room.hud.minimap.visible,"conversation hides minimap")
		verify(get_viewport().gui_get_focus_owner()!=null,"choice focused")
		await press(key)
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
					"held movement continues straight out of the shop")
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
	# and next to the riverside corner. Obstacles must never steer the orbit.
	for zoom: float in [orbit.MIN_DISTANCE,orbit.START_DISTANCE,orbit.MAX_DISTANCE]:
		orbit.desired_distance=zoom
		for tilt: float in [orbit.MIN_PITCH,orbit.START_PITCH,orbit.MAX_PITCH]:
			orbit.pitch=deg_to_rad(tilt)
			orbit._frame(1.)
			var expected: float = orbit.lens.rotation.x
			for point in [Vector3(0,0,-5),Vector3(8,0,-5),Vector3(18,0,-3),Vector3(16,0,6.4),
					Vector3(32,0,13),Vector3(0,0,15),Vector3(-17,0,12),BY_NOTICES,RIVER_LANE]:
				room.actor.position=point
				for step in ANGLES:
					var heading := TAU*step/ANGLES
					orbit.yaw=heading
					orbit._frame(1.)
					stable = stable and stable_view(zoom,expected)
					stable = stable and absf(angle_difference(orbit.lens.rotation.y,heading)) < EPS
	verify(stable,"camera keeps the chosen distance, tilt and heading through full orbits across town")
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
	verify(loaded.snapshot()==room.story.snapshot() and not loaded.outside,"home checkpoint")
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
	for bench: Node3D in room.town.benches:
		# Outdoor seats face different views, including across the water.
		room.actor.position = bench.to_global(Vector3(.6,0,1.2))
		await press(KEY_E)
		await frames(SEAT_TICKS)
		verify(room.occupied==bench and room.sit_amount==1.0,"rest on "+bench.name)
		await press(KEY_E)
		await frames(SEAT_TICKS)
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
	query.transform.origin = Vector3(start.x,room.BODY_HEIGHT*.5,start.y)
	query.motion = Vector3.ZERO
	# cast_motion ignores an initial overlap.
	if not space.intersect_shape(query,1).is_empty():
		return 0.0
	query.motion = Vector3(finish.x-start.x,0,finish.y-start.y)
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
			var clear := true
			for i in walker.path.size():
				var a: Vector3 = walker.path[i-1]
				var b: Vector3 = walker.path[i]
				clear = clear and sweep(query,Vector2(a.x,a.z),Vector2(b.x,b.z))==1.0
			verify(clear,"clear full walking circuit for "+who)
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
	for edge in [Vector2(layout.WEST,-26),Vector2(layout.EAST,-15),Vector2(-44,layout.NORTH),Vector2(-11,layout.SOUTH)]:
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
		# The bench faces northeast. Pass the end of the backrest first.
		"harbour view":[Vector2(69,83),Vector2(76.5,78.3),Vector2(77.9,80.1)]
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
	# end stops at the four town limits have their own tests above.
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

# These cases run after the timed story route so its normal walker timings
# and input distances remain a separate regression check.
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
	# The actor stays put. Only a manual turn should reveal them again.
	const PIXEL_STRIDE := 3
	const MAX_BLOCKED_FRACTION := .30
	const MIN_CLEAR_FRACTION := .95
	room._travel(true,false)
	room.hints.hide()
	room.hud.hide()
	room.process_mode = Node.PROCESS_MODE_DISABLED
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
			var samples := 0
			var seen := 0
			for y in range(0,img.get_height(),PIXEL_STRIDE):
				for x in range(0,img.get_width(),PIXEL_STRIDE):
					if marker_pixel(reference.get_pixel(x,y)):
						samples += 1
						seen += int(marker_pixel(img.get_pixel(x,y)))
			var fraction := float(seen)/maxi(samples,1)
			var expected := fraction <= MAX_BLOCKED_FRACTION if blocked else fraction >= MIN_CLEAR_FRACTION
			verify(samples > 0 and expected,"%s %s, %.1f%% visible" %
					[pose[0],"obstructed" if blocked else "clear",fraction*100])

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
