extends "res://room_3d/town_check.gd"
## Run with -- --capture on a disposable rendering profile for the visual tour.
const Road := Town.Layout.Suncrest

const Flour := Story.Flour
const Whistle := Story.Whistle
const Slots := preload("res://room_3d/solo_slots.gd")
const SLOT := 2
const TOLERANCE := .16
const LEGACY := 20
const STALL_TICKS := 90
const WALK_LIMIT := 52_000
const COUNTER := Vector2(-4.26,2.5)
var walked := 0.
var ground_error := 0.
var ticks := 0

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	var capture := "--capture" in OS.get_cmdline_user_args()
	var resume := "--resume" in OS.get_cmdline_user_args()
	room.save_path = temp_path if capture else Slots.path(SLOT)
	if not capture and not resume:
		if not Slots.numbers().is_empty():
			get_tree().quit(2)
			return
		_legacy()
	add_child(room)
	await frames(7)
	if capture:
		await _tour()
	elif resume:
		await _return_to_stag()
	else:
		await _outbound()
	await finish_audio_check()
	print("SUNCREST failures: ",errors)
	get_tree().quit(int(errors>0))

func _full() -> Dictionary:
	var bag := {}
	for id in Story.Goods.ITEMS.keys().slice(0,Story.Goods.BASE_SPACE):
		bag[id] = Story.Goods.STACK_LIMIT
	return bag

func _legacy() -> void:
	var s := Story.new()
	s.evening.choose(s,Story.Evening.CITIZEN)
	s.coins = 0
	s.horse = "Bramble"
	s.bag = _full()
	s.equipped = "pin"
	s.room_key = Story.KeyState.CARRIED
	s.chest = {pear=3}
	var data := s.snapshot()
	data.version = LEGACY
	data.erase("flour")
	var file := FileAccess.open(room.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func _check_belongings() -> void:
	var s: Story = room.story
	verify(s.bag==_full() and s.box_slots==Story.Goods.BASE_SPACE and s.equipped=="pin",
			"twelve full stacks and equipped pin unchanged")
	verify(s.room_key==Story.KeyState.CARRIED and s.chest=={pear=3} and s.horse=="Bramble",
			"luggage, key and owned horse retained")
	verify(s.evening.origin==Story.Evening.CITIZEN and s.evening.pinned==Story.Evening.TRAY and
			not s.evening.beacon and s.permit==Story.FIRST,"origin and unfinished town errands retained")

func _survey() -> void:
	var town = room.town
	var road: Road = town.layout.suncrest
	var path := road.journey
	print("MEASURE northern road %.2f m   %.2f s walking   %.2f s running"%[
			path.length,path.arrival()/Road.World.SPEED,path.length/room.Model.RUN])
	verify(absf(path.length-Road.LENGTH_METRES)<2. and path.position_at(path.length).is_equal_approx(Road.ground(Road.COURT)),
			"surveyed route ends at the court")
	var stops := [Road.GATE,Road.FORK,Road.MERGE]
	for i in stops.size():
		verify(path.position_at(town.valley.roadside.MARKS[i]).distance_to(Road.ground(stops[i]))<2.5,
				"stone %d close to landmark"%i)
	verify(town.stream.active.is_empty(),"unloaded world before departure")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room.body_shape
	query.collision_mask = Town.STREET
	query.exclude = [room.actor.get_rid()]
	var blocked := []
	var count := 0
	for lane in road.paths:
		for j in range(1,lane.size()):
			var from := lane[j-1]
			var end := lane[j]
			var side := from.direction_to(end).orthogonal()
			for offset: float in [-.82,0.,.82]:
				var a := from+side*offset
				var b := end+side*offset
				if sweep(query,a,b)<1. or sweep(query,b,a)<1.:
					blocked.append([a,b])
				count += 2
	verify(blocked.is_empty(),"%d capsule sweeps before loading the road %s"%[count,str(blocked)])
	verify(sweep(query,Road.BANK,Road.POOL)<1. and sweep(query,Road.COURT,Road.OVEN)<1.,
			"pond edge and oven solid on a distant host")
	var centre := Road.MOUTH.lerp(Road.LANDING,.5)
	for side: float in [-1.,1.]:
		var rail := centre+Vector2.RIGHT*side*(Road.HALF_DECK+1.)
		var hit := sweep(query,centre,rail)
		verify(hit>.3 and hit<.8,"deck parapet holds a moving capsule "+str(side))
		var rim := Road.LANDING+Vector2.RIGHT*side*(Road.HALF_DECK+1.)
		verify(sweep(query,rim+Vector2.UP*2.,rim+Vector2.DOWN*2.)<1.,"no walk into northern channel "+str(side))
	for point: Vector2 in [Vector2(36,-99),Vector2(5,-212),Vector2(-45,-251),Vector2(42,-972)]:
		verify(Road.contains(point,room.FOOT_RADIUS),"valid crossing or field "+str(point))
	for point: Vector2 in [Vector2(12,-99),Vector2(Road.LAND.position.x-1,-251),Vector2(42,Road.LIMIT-1)]:
		verify(not Road.contains(point,room.FOOT_RADIUS),"reject sea and unbuilt land "+str(point))

func _outbound() -> void:
	var s: Story = room.story
	var town = room.town
	_check_belongings()
	verify(not s.save_locked and s.coins==0 and s.flour.stage==Flour.Stage.OFFERED,"version 20 migrated in slot two")
	_survey()
	room.set_view_distance(0,false)
	room.lodge.place(room,s,room.SPAWN)
	await enter_street()
	town.north.directions("find_guild")
	await frames(4)
	if not await follow_markers("guild",false):
		return
	await press(KEY_F)
	await press(KEY_1)
	if not await follow_markers("bridge",false):
		return
	verify(not room.restore_street(Vector3(7,0,-96)) and not room.restore_street(Road.ground(Road.POOL)),
			"unsafe checkpoints rejected without moving the traveller")
	await press(KEY_E)
	await press(KEY_1)
	var atlas = room.atlas
	verify(atlas.routes.label==Road.PIN and atlas.routes.meters>Road.LENGTH_METRES*.95,"bridge notice marks the oven")
	await _map()
	var windmill = town.valley.windmill
	verify(windmill.skyline.visible and not is_instance_valid(windmill.mill),"Low shows the sails without loading the village")
	await _bridge_view(windmill)
	var bearing: float = room.orbit.yaw
	room.set_camera_assist(false,false)
	room.orbit.pitch = deg_to_rad(12.)
	room.orbit._frame(1.)
	await frames(2)
	verify(room.orbit.lens.is_position_in_frustum(windmill.silhouette.global_position) and
			is_equal_approx(bearing,room.orbit.yaw),"sails framed at a manual road pitch")
	walked = 0.
	ticks = 0
	if not await _walk(town.layout.suncrest.paths[0]):
		return
	print("MEASURE from the notice to Bess %.2f m   %.2f s under walk input"%[walked,float(ticks)/Engine.physics_ticks_per_second])
	verify(absf(walked-Road.LENGTH_METRES)<6. and ground_error<EPS,"walked the measured grade on foot")
	verify(s.coins==0 and s.flour.stage==Flour.Stage.OFFERED and not s.evening.beacon,"free travel without lighting the lamp")
	verify(town.district()==Road.VILLAGE_TITLE and town.nearest()=="bess" and not atlas.routes.goal.is_finite(),
			"road and minimap arrive in range of the miller")
	await _village()
	if not s.flour.carrying():
		return
	_check_belongings()
	room.set_camera_assist(true,false)
	var climb := PackedVector2Array(Road.CLIMB)
	climb.reverse()
	var shore := PackedVector2Array(Road.BANK_LANE).slice(Road.BANK_LANE.find(Road.BANK))
	shore.reverse()
	# Call the saved horse halfway down the slope. Continue on foot to
	# exercise the real follower at two very different elevations.
	var bend := climb.find(Vector2(26,-912))
	if not await _walk(climb.slice(0,bend+1)):
		return
	var answer := Whistle.request(room,s,Whistle.CALL,s.horse)
	var ride = room.ride
	verify("heard" in answer and ride.mount_name()==s.horse and ride.tied.y>7. and
			is_equal_approx(ride.tied.y,Road.height(ride.tied.z)),"owned horse arrives on the slope")
	if not await _walk(climb.slice(bend+1)):
		return
	verify(not ride.mounted and ride.tied.distance_to(room.actor.position)<3.5 and
			is_equal_approx(ride.tied.y,Road.height(ride.tied.z)),"horse follows downhill to the trough")
	verify("returns" in Whistle.request(room,s,Whistle.RECALL,s.horse) and ride.index<0,"recall keeps the bond")
	if not await _walk(shore):
		return
	verify(town.district()=="Quiet Bank" and not is_instance_valid(windmill.mill),"detour streamed the village out")
	_check_belongings()
	room._save()
	verify(Slots.numbers()==[SLOT] and "Quiet Bank" in Slots.describe(SLOT,room.look).detail,
			"mid-route slot labelled with quiet bank")
	var copy := Story.new()
	verify(copy.restore(room.save_path)=="" and copy.flour.carrying() and copy.coins==0,"unpaid flour checkpoint")

func _bridge_view(mill) -> void:
	const CLEAR_TOP := .07
	var view = room.orbit
	var prior: bool = Settings.reduced_motion
	Settings.reduced_motion = false
	room.set_camera_assist(true,false)
	view.yaw = 0.
	view.pitch = deg_to_rad(room.STREET_PITCH)
	view.desired_distance = view.START_DISTANCE
	view._frame(1.)
	await frames(3)
	var tip: Vector3 = mill.skyline.to_global(mill.HUB+Vector3.UP*mill.BLADE)
	var y: float = view.lens.unproject_position(tip).y/get_viewport().get_visible_rect().size.y
	verify(view.lens.is_position_in_frustum(tip) and y>CLEAR_TOP and
			is_equal_approx(view.pitch,deg_to_rad(room.STREET_PITCH)) and view.desired_distance==view.START_DISTANCE,
			"assisted approach frames the full sail and preserves the requested pitch and zoom")
	room.set_camera_assist(false,false)
	view._frame(1.)
	var manual: Transform3D = view.lens.transform
	var angle: float = view.pitch-deg_to_rad(view.COMPOSITION)
	verify(is_equal_approx(manual.basis.get_euler().x,-angle),"manual approach holds the outdoor angle")
	Settings.reduced_motion = true
	room.set_camera_assist(true,false)
	view._frame(1.)
	verify(view.lens.transform.is_equal_approx(manual),"reduced motion skips the bridge tilt")
	Settings.reduced_motion = prior

func _map() -> void:
	var atlas = room.atlas
	var lens: float = room.orbit.desired_distance
	await pad_button(JOY_BUTTON_BACK,true)
	await pad_button(JOY_BUTTON_BACK,false)
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,true)
	await pad_button(JOY_BUTTON_LEFT_SHOULDER,false)
	var page := Rect2(Vector2.ZERO,atlas.WINDOW.size)
	verify(atlas.visible and atlas.zoom==atlas.REGION and page.has_point(atlas.at(Road.MILL)) and
			page.has_point(atlas.at(Vector2(0,Town.Layout.SOUTH))),"whole road and town on the wide map")
	for entry in atlas.sheet.MILESTONES:
		var area: Rect2 = atlas.sheet._label_area(entry)
		var pos: int = atlas.sheet.place_at(area.get_center())
		verify(page.encloses(area) and pos>=0 and atlas.titles[pos]==entry[0],"regional key finds "+entry[0])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var bank: Rect2 = atlas.sheet._label_area(atlas.sheet.MILESTONES[2])
	click.position = atlas.sheet.position+(atlas.WINDOW.position+bank.get_center())*atlas.sheet.scale
	atlas.handle(click)
	verify(atlas.routes.goal==Road.BANK and atlas.routes.path.has(Road.MOUTH),"wide map marks the bank across North Bridge")
	atlas._step(atlas.titles.find(Road.PIN))
	atlas._choose()
	await pad_button(JOY_BUTTON_B,true)
	await pad_button(JOY_BUTTON_B,false)
	verify(not atlas.visible and room.orbit.desired_distance==lens and atlas.routes.goal==Road.COURT and
			room.hud.minimap.objective=="pin","map leaves zoom and pin intact")

func _village() -> void:
	var s: Story = room.story
	var town = room.town
	var mill = town.valley.windmill
	verify(is_instance_valid(mill.mill) and mill.mill.visible and not mill.skyline.visible and
			town.stream.loaded_details<town.stream.detail_count,"physical mill replaces skyline with distant town unloaded")
	var prior: bool = Settings.reduced_motion
	Settings.reduced_motion = true
	var start: float = mill.angle
	await frames(6)
	verify(is_equal_approx(start,mill.angle),"reduced motion holds the linen sails")
	Settings.reduced_motion = false
	await frames(6)
	verify(not is_equal_approx(start,mill.angle) and is_zero_approx(angle_difference(mill.sails.rotation.z,mill.angle)),
			"mill turns again with motion enabled")
	Settings.reduced_motion = prior
	town.apply_weather(21.,.92,.91)
	verify(town.speakers.bess.umbrella.open and town.raining and town.valley.paint.get_shader_parameter("rain")>.9,
			"rain reaches the hill and Bess")
	room.refresh_weather()
	if town.nearest()!="bess":
		return
	await press(KEY_E)
	verify(town.chatting=="bess" and room.hud.panel.visible and "Edge or middle" in s.page("bess").line,"greet Bess")
	verify(town._miller_view._pieces.is_empty(),"Bess is clear during her reply")
	await press(KEY_ESCAPE)
	verify(not s.flour.carrying() and s.coins==0,"leaving is free")
	await press(KEY_E)
	await press(KEY_2)
	verify(s.flour.slice=="edge" and not s.flour.carrying() and s.coins==0,"bread choice is separate")
	await press(KEY_E)
	await press(KEY_1)
	verify(s.flour.carrying() and s.coins==0 and s.act("bess",Flour.TAKE).is_empty(),"one flour sack with no payment in advance")
	verify(room.atlas.routes.label=="Sleeping Stag" and s.target()=="door","suggest a route home")
	var maxed := Story.new()
	maxed.flour.restore(s.flour.snapshot())
	maxed.coins = Story.Goods.MAX_COIN
	verify(room.lodge.answer(maxed,"desk",Flour.GIVE)=="" and maxed.flour.carrying() and
			maxed.coins==Story.Goods.MAX_COIN,"keep the sack if payment cannot fit")
	for bad in [{stage=-1,slice=""},{stage=1.5,slice="edge"},{stage=3,slice="edge"},{stage=1,slice="farm"},{}]:
		var data := s.snapshot()
		data.flour = bad
		verify(not s._valid(data),"reject bad delivery state "+str(bad))

func _tour() -> void:
	room._travel(true,false)
	room.set_process(false)
	room.set_physics_process(false)
	room.orbit.set_process(false)
	room.hud.hide()
	room.hints.hide()
	room.town.apply_weather(15.5,.14,0.)
	var args := OS.get_cmdline_user_args()
	if "--evening" in args:
		await _first_night()
		return
	if "--hud" in args:
		await _screens()
		return
	for mode in 3:
		room.set_view_distance(mode,false)
		await _view("span-%d"%mode,Vector2(36,-98),0,12,9)
	if "--span" in args:
		return
	if "--hill" in args:
		for mode in 3:
			room.set_view_distance(mode,false)
			await _view("trough-%d"%mode,Vector2(38,-324),0,10,9)
			await _view("crest-%d"%mode,Vector2(26,-912),-10,10,9)
		return
	room.set_view_distance(1,false)
	await _view("landing",Vector2(36,-114),-8,12,8)
	await _view("gate",Vector2(43,-151),0,14,8)
	await _view("fork",Vector2(35,-238),-5,19,10)
	await _view("cart",Vector2(44,-254),-53,15,7)
	await _view("bank",Vector2(20,-282),44,16,9)
	await _view("trough",Vector2(39,-324),-17,15,9)
	await _view("fields",Vector2(26,-908),-13,12,9)
	await _view("court",Vector2(42,-964),-3,10,7)
	await _view("oven",Vector2(42,-971),-38,13,6)
	await _view("mill",Vector2(42,-980),-3,9,9)
	room.town.apply_weather(18.8,.28,0.)
	await _view("sunset",Vector2(42,-969),-9,14,8)
	room.town.apply_weather(21.,.8,.92)
	await _view("rain",Vector2(42,-967),-6,12,8)

# Low, normal walking zoom, the real opening forecast. Move the camera
# between stops for the lighting review. _outbound and _return_to_stag
# exercise movement and recovery separately.
func _first_night() -> void:
	room.hud.show()
	room.hints.show()
	room.hud.fade.hide()
	room.set_view_distance(0,false)
	room.world_time.day = 1
	room.atlas.mark(Road.COURT,Road.PIN)
	await _evening_view(18.54,"sundown",Vector2(36,-98))
	await _evening_view(19.19,"sheep",Vector2(44,-152))
	await _evening_view(19.66,"lanes",Vector2(36,-235))
	await _evening_view(20.31,"shower",Vector2(39,-325),-17.)
	await _evening_view(20.68,"wheat",Vector2(26,-908),-13.)
	await _evening_view(21.13,"arrival",Vector2(42,-964))
	await _evening_view(21.15,"hearth",Road.COURT)
	room.story.flour.choose(Flour.TAKE)
	room._refresh()
	await frames(2)
	await _evening_view(21.85,"homeward",Vector2(38,-332),180.)
	await _evening_view(22.14,"pond",Vector2(19,-288),186.)
	await _evening_view(22.9,"south",Vector2(36,-111),180.)

func _evening_view(hour: float, label: String, p: Vector2, yaw := 0.) -> void:
	room.world_time.seconds = hour*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	await _view(label,p,yaw,room.STREET_PITCH,room.orbit.START_DISTANCE)

func _screens() -> void:
	room.hud.show()
	room.hints.show()
	room.hud.fade.hide()
	room.set_view_distance(1,false)
	room.story.coins = 0
	room.story.bag = _full()
	room._refresh()
	await _view("north",Vector2(36,-87.86),0.,room.STREET_PITCH,room.orbit.START_DISTANCE)
	room.atlas.mark(Road.COURT,Road.PIN)
	await _view("bridge",Vector2(36,-98),0.,room.STREET_PITCH,room.orbit.START_DISTANCE)
	room.atlas._open()
	await frames(2)
	await shot("atlas-road")
	room.atlas._zoom(-1)
	await frames(2)
	await shot("atlas-region")
	room.atlas.close()
	await _view("map-fork",Vector2(36,-240),0.,room.STREET_PITCH,room.orbit.START_DISTANCE)
	await _view("map-court",Road.COURT,0,room.STREET_PITCH,room.orbit.START_DISTANCE)
	room.interact()
	# The reading card follows the speaker in Room._process, frozen for
	# the survey above. Leave physics paused for this conversation.
	room.set_process(true)
	await frames(6)
	await shot("bess")
	room.set_process(false)
	room._respond(Flour.TAKE)
	await frames(3)
	await shot("flour")
	await _view("return-merge",Vector2(38,-331),180.,14.,8.)
	await _view("return-bank",Vector2(19,-290),177.,18.,9.)
	await _view("return-bridge",Vector2(36,-110),180.,12.,8.)

func _view(label: String, p: Vector2, yaw: float, pitch: float, zoom: float) -> void:
	# Staged stops skip the walk between them. Expire any message from
	# the previous stop before the next location generates its own.
	room.hud._process(room.hud.NOTICE_TIME)
	var town = room.town
	var stream = town.stream
	room.actor.position = Road.ground(p)
	room.actor.rotation.y = PI+deg_to_rad(yaw)
	room.actor.reset_physics_interpolation()
	for tick in stream.catalog.size()+stream.detail_count+2:
		stream.tick(town,room.actor.position,1./60)
		if stream.settled():
			break
	room.orbit.yaw = deg_to_rad(yaw)
	room.orbit.pitch = deg_to_rad(pitch)
	room.orbit.desired_distance = zoom
	room.orbit._frame(1.)
	if room.hud.visible:
		room.update_prompts()
	await frames(2)
	await shot(label)

func _walk(points: PackedVector2Array) -> bool:
	var last: Vector3 = room.actor.position
	for goal: Vector2 in points:
		var stuck := 0
		while Vector2(last.x,last.z).distance_to(goal)>TOLERANCE:
			var axis := Vector2(last.x,last.z).direction_to(goal)
			steer(axis.rotated(room.orbit.yaw))
			await frames(1)
			var next: Vector3 = room.actor.position
			var step := last.distance_to(next)
			ticks += 1
			walked += step
			if room.outside:
				ground_error = maxf(ground_error,absf(next.y-Town.Layout.street_y(next)))
			stuck = stuck+1 if step<.001 else 0
			if stuck>STALL_TICKS or ticks>WALK_LIMIT:
				steer(Vector2.ZERO)
				verify(false,"walking to %s stopped at %s after %d ticks"%[goal,next,ticks])
				return false
			last = next
	steer(Vector2.ZERO)
	await frames(SETTLE_TICKS)
	return true

func _return_to_stag() -> void:
	var s: Story = room.story
	var town = room.town
	var atlas = room.atlas
	_check_belongings()
	verify(room.outside and room.actor.position.distance_to(Road.ground(Road.BANK))<.3 and
			is_equal_approx(room.actor.position.y,Road.height(Road.BANK.y)),"new Godot process restores the actual grade")
	verify(s.flour.carrying() and s.coins==0 and s.flour.slice=="edge" and "heel" in s.page("bess").line,
			"Bess remembers the slice and unpaid order")
	verify(atlas.routes.label=="Sleeping Stag" and atlas.routes.path.has(Road.MOUTH),"return pin restored through the bridge")
	await press(KEY_M)
	await press(KEY_X)
	await press(KEY_M)
	room._refresh()
	await frames(2)
	verify(not atlas.routes.goal.is_finite() and s.flour.carrying(),"clearing guidance keeps the flour")
	if not room.outside:
		return
	room.set_view_distance(0,false)
	room.orbit.yaw = PI
	room.orbit.pitch = deg_to_rad(17.)
	room.orbit._frame(1.)
	var shore := PackedVector2Array(Road.BANK_LANE).slice(0,Road.BANK_LANE.find(Road.BANK)+1)
	shore.reverse()
	var approach := PackedVector2Array(Road.APPROACH)
	approach.reverse()
	if not await _walk(shore) or not await _walk(approach):
		return
	verify(town.nearest()=="bridge" and ground_error<EPS,"quiet bank to southern end of span with assisted view")
	var south := PackedVector2Array(Town.North.AROUND_BLOCK+Town.Layout.NORTH_ROUTE)
	south.reverse()
	south.append_array(PackedVector2Array([Vector2(16,-2),Vector2(0,-2),Vector2(0,-4.72)]))
	if not await _walk(south):
		return
	verify(room.outside and room.passage.in_reach(room) and s.coins==0,"walked across the old boundary and back to the lodge")
	room.orbit.yaw = 0.
	room.orbit._frame(1.)
	await doorway()
	if room.outside:
		return
	room.set_entry_guidance(false,false)
	room.orbit.yaw = 0.
	if not await _walk(PackedVector2Array([Vector2(0,2.5),COUNTER])):
		return
	verify(room.lodge.target(room,s)=="desk" and s.flour.carrying(),"innkeeper in reach")
	await press(KEY_E)
	await press(KEY_2)
	verify(room.lodge.focus=="desk" and s.coins==0 and s.flour.carrying(),"room options still available")
	await press(KEY_ESCAPE)
	await press(KEY_E)
	await press(KEY_1)
	verify(s.coins==Flour.PAY and s.flour.stage==Flour.Stage.PAID,"hand over the flour for one payment")
	verify(s.target()==s.evening.target(s.bag) and room.lodge.answer(s,"desk",Flour.GIVE).is_empty() and
			s.act("bess",Flour.TAKE).is_empty() and s.coins==Flour.PAY,"old objective restored and replay rejected")
	_check_belongings()
	var restored := Story.new()
	verify(restored.restore(room.save_path)=="" and restored.coins==Flour.PAY and restored.flour.stage==Flour.Stage.PAID and
			restored.flour.slice=="edge" and room.lodge.answer(restored,"desk",Flour.GIVE)=="" and
			restored.coins==Flour.PAY,"first payment persisted and duplicate blocked after reload")
	verify(not Slots.occupied(Slots.FIRST),"first slot untouched")
	print("MEASURE return from the bank %.2f m in %d ticks"%[walked,ticks])
