extends "res://room_3d/town_check.gd"
const Whistle := Story.Whistle
const Stables := preload("res://room_3d/orchard_stables.gd")
const Horse := preload("res://room_3d/trail_horse.gd")
const Yard := Stables.YARD
const STEP := 1.0/60.0
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(12)
	room._travel(true,false)
	room.actor.position = Yard+Vector3.FORWARD*7.52
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = PI
	room.set_view_distance(0,false)
	await frames(114)
	var stable = room.town.stable
	verify(room.atlas.places["Orchard Stables"]==Stables.PIN,"stables connected to the west road")
	verify(stable.horses.size()==4 and not stable.horses.has(null),"four horses")
	if capture:
		await view(180,14,10.4,"stable_front")
		room.actor.position = stable.tie(1)+Vector3(-1.11,0,-1.346)
		room.actor.reset_physics_interpolation()
		await frames(6)
		await view(151,16,4.74,"honey")
		room.actor.position = stable.tie(3)+Vector3(-1.104,0,-1.073)
		room.actor.reset_physics_interpolation()
		await view(123,16,3.72,"ink")
	for i in stable.horses.size():
		var horse: Horse = stable.horses[i]
		verify(horse.visible and horse.position==Stables.tie(i),"tied "+Horse.NAMES[i])
		for velocity in [0.0,Horse.TROT,Horse.GALLOP]:
			var floor_y := INF
			var reach := 0.0
			var clearance := 0.0
			for frame in 95:
				horse.pose(STEP,velocity,.2)
				for boot in horse.hoof:
					var foot := horse.to_local(boot.global_position)
					floor_y = minf(floor_y,foot.y)
					reach = maxf(reach,absf(foot.z))
					clearance = maxf(clearance,foot.y)
			verify(floor_y>=Horse.HEEL-.002 and floor_y<.125 and reach<.99 and (velocity==0 or clearance>.162),
				"%s stride %.2f   low %.3f high %.3f reach %.3f"%[Horse.NAMES[i],velocity,floor_y,clearance,reach])
	await _ride()
	await _boarding()
	await finish_audio_check()
	print("STABLE failures: ",errors)
	get_tree().quit(int(errors>0))

func _ride_bridge() -> void:
	const Plan := Town.Layout
	const TIMEOUT := 180
	var rig: Node3D = room.ride.rig
	for mid: float in [Plan.BRIDGE_X[1],Plan.WILLOW_X]:
		var start := Vector3(mid,0,Plan.SOUTH_QUAY+2.)
		room.actor.position = start
		room.actor.velocity = Vector3.ZERO
		room.actor.rotation.y = PI
		room.orbit.yaw = 0.
		room.actor.reset_physics_interpolation()
		room.orbit.desired_distance = 11.
		room.orbit._frame(1.)
		await frames(5)
		Input.action_press(&"move_up")
		await pad_button(JOY_BUTTON_B,true)
		var peak := 0.
		var worst := 0.
		var match_floor := true
		var before: Vector3 = room.actor.position
		for i in TIMEOUT:
			await frames(1)
			var p: Vector3 = room.actor.position
			worst = maxf(worst,absf(p.y-before.y))
			peak = maxf(peak,p.y)
			match_floor = match_floor and rig.global_basis.y.dot(Plan.bank(p).y)>.9999 and absf(p.y-Plan.street_y(p))<EPS
			before = p
			if p.z<Plan.QUAY-.1:
				break
		Input.action_release(&"move_up")
		await pad_button(JOY_BUTTON_B,false)
		await frames(30)
		verify(is_equal_approx(peak,Plan.WILLOW_RISE) and room.actor.position.z<Plan.QUAY,"gallop over the crown at %.1f"%mid)
		verify(match_floor and worst<Horse.GALLOP*Plan.BRIDGE_GRADE*STEP+.001,"horse follows grade, max rise per tick %.3f m"%worst)
		verify(room.actor.position.y==0 and rig.basis.is_equal_approx(Basis.IDENTITY),"horse settles on level ground")
	var mark := Vector3(Plan.WILLOW_X,0,Plan.QUAY+Plan.WILLOW_RUN*.5)
	mark.y = Plan.street_y(mark)
	room.actor.position = mark
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = 0.
	room.actor.reset_physics_interpolation()
	await frames(5)
	if capture:
		await view(74,17,6.75,"ascent")
	await tap(JOY_BUTTON_A)
	await frames(40)
	var post: Node3D = room.town.stable.posts[1]
	verify(not room.ride.mounted and post.position.distance_to(mark)<EPS and rig.global_basis.y.dot(Plan.bank(mark).y)>.9999,
			"horse waits on the slope without levitating")
	verify(absf(room.actor.position.y-Plan.street_y(room.actor.position))<EPS and room.model.basis.is_equal_approx(Basis.IDENTITY),
			"dismount upright at walking height")
	await tap(JOY_BUTTON_A)
	await frames(40)
	verify(room.ride.mounted and room.actor.position.distance_to(mark)<EPS,"remount on the slope")
	room.orbit.yaw = 0.

# Start with the owned horse already in the saddle from the river test.
# Approach the bends early enough for Honey's steering arc and leave
# braking room in the square. No repositioning between the two banks.
func _ride_north() -> void:
	const Road := Town.Layout.Suncrest
	const RUN_UP := 5.
	var start := Road.MOUTH+Vector2.DOWN*RUN_UP
	room.actor.position = Road.ground(start)
	room.actor.rotation.y = PI
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0.
	room.orbit._frame(1.)
	await frames(SETTLE_TICKS)
	var out: PackedVector2Array = room.town.layout.suncrest.paths[0]
	var back := PackedVector2Array(Road.APPROACH+Road.BANK_LANE.slice(1)+Road.CLIMB.slice(1))
	back.reverse()
	back.append(start)
	if not await _ride_lane(out,"cart lane"):
		return
	verify(room.actor.position.y==Road.RISE and room.ride.mount_name()=="Honey","owned horse reaches Suncrest")
	room.orbit.yaw = PI
	room.orbit._frame(1.)
	# Leave the village on the same road, then take the other fork.
	if not await _ride_lane(back.slice(1),"quiet bank"):
		return
	verify(room.actor.position.z>Town.Layout.NORTH and room.actor.position.y==0. and
			room.ride.mounted and room.ride.rig.basis.is_equal_approx(Basis.IDENTITY),
			"back over North Bridge, level and still mounted")
	room.orbit.yaw = 0.

func _ride_lane(lane: PackedVector2Array, label: String) -> bool:
	const CORNER := 2.2
	const BRAKE_AT := 4.2
	const TICK_LIMIT := 7200 # Includes the full 1,080 m high road.
	const HALT := 36
	var ticks := 0
	var on_grade := true
	await pad_button(JOY_BUTTON_B,true)
	for i in lane.size():
		var radius := BRAKE_AT if i==lane.size()-1 else CORNER
		while ticks<TICK_LIMIT:
			var p: Vector3 = room.actor.position
			var aim := lane[i]-Vector2(p.x,p.z)
			if aim.length()<radius:
				break
			on_grade = on_grade and absf(p.y-Town.Layout.street_y(p))<EPS and (
					room.ride.rig.global_basis.y.dot(Town.Layout.bank(p).y)>.9999)
			steer(aim.normalized().rotated(room.orbit.yaw))
			await frames(1)
			ticks += 1
	steer(Vector2.ZERO)
	await pad_button(JOY_BUTTON_B,false)
	await frames(HALT)
	var end: Vector3 = Town.Layout.Suncrest.ground(lane[-1])
	var arrived: bool = ticks<TICK_LIMIT and room.actor.position.distance_to(end)<CORNER
	verify(arrived,"ride via %s in %d ticks, stopped at %s"%[label,ticks,room.actor.position])
	verify(on_grade,"rider and horse follow the grade via "+label)
	return arrived

func tap(button: JoyButton) -> void:
	await pad_button(button,true)
	await pad_button(button,false)

func _ride() -> void:
	var ride = room.ride
	var stable = room.town.stable
	var initial: int = room.story.coins
	var cues := []
	room.fx.played.connect(func(cue): cues.append(cue))
	room.town.sound.enabled = true
	room.actor.position = stable.tie(1)+Vector3.FORWARD*1.74
	room.actor.reset_physics_interpolation()
	await frames(6)
	verify("Meet Honey" in room.hints.text.text,"browse before buying")
	await tap(JOY_BUTTON_A)
	verify(room.hud.panel.visible and room.hud.choices[0].disabled and not ride.mounted,"meeting a horse does not mount or charge")
	await tap(JOY_BUTTON_B)
	verify(room.story.horse=="" and room.story.coins==initial,"browse for free")
	room.story.coins += Whistle.PRICE
	room._refresh()
	room.inventory_action(Whistle.BOND,"Ink")
	verify(room.story.horse=="" and room.story.coins==initial+Whistle.PRICE,"wrong bay rejected")
	await tap(JOY_BUTTON_A)
	if capture:
		await view(169,15,6.4,"meet_honey")
	await tap(JOY_BUTTON_B)
	verify(room.story.horse=="" and room.story.coins==initial+Whistle.PRICE,"affordable purchase can still be cancelled")
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_A)
	await frames(9)
	verify(room.story.horse=="Honey" and room.story.coins==initial and not ride.mounted,"one permanent bond at the quoted price")
	room.inventory_action(Whistle.BOND,"Honey")
	var saved := Story.new()
	saved.restore(temp_path)
	verify(saved.horse=="Honey" and saved.coins==initial and room.story.coins==initial,"save, reload and duplicate confirmation")
	var old: Dictionary = saved.snapshot()
	old.version = 19
	old.erase("horse")
	Story.upgrade(old)
	verify(saved._valid(old) and old.horse=="","legacy world has no debts or mount")
	old.horse = "NoSuchHorse"
	verify(not saved._valid(old),"unknown horse record fails validation")
	verify("Ride Honey" in room.hints.text.text,"named prompt")
	await tap(JOY_BUTTON_A)
	await frames(38)
	verify(ride.mounted and ride.index==1 and room.body_shape.radius>1.1 and stable.posts[1].collision_layer==0,"pad mounts Honey")
	if not ride.mounted:
		print("FAILED mount ",room.hud.toast.text," ",room.hints.text.text)
		return
	verify(ride.rig.get_parent()==room.actor and ride.blend==1,"move as one")
	verify(room.actor.position.distance_to(stable.tie(1))<.05,"settled at the saddle")
	if capture:
		await view(127,17,4.23,"in_saddle")
		await view(95,13,3.98,"rider")
	room.orbit.yaw = 0
	room.orbit._frame(1)
	Input.action_press(&"move_up")
	await frames(56)
	Input.action_release(&"move_up")
	await frames(11)
	verify(absf(room.actor.position.z+26)<.97 and cues.has("turf"),"trot onto earth with soft footfalls")
	room.orbit.yaw = 0
	Input.action_press(&"move_right")
	await pad_button(JOY_BUTTON_B,true)
	await frames(53)
	verify(room.actor.velocity.length()>Horse.GALLOP-.05,"hold B to gallop")
	if capture:
		await view(0,12,5.35,"gallop")
		await frames(8)
		await shot("gallop_2")
	await pad_button(JOY_BUTTON_B,false)
	Input.action_release(&"move_right")
	await frames(31)
	verify(room.actor.velocity.length()<.1 and not room.model.umbrella.open,"slow and stop")
	var standing: Vector3 = room.actor.position
	await tap(JOY_BUTTON_A)
	await frames(41)
	verify(not ride.mounted and room.body_shape.radius<.5 and room.actor.position.distance_to(standing)<1.6 and room._free(room.actor.position),"land beside the horse")
	verify(stable.posts[1].position.distance_to(standing)<.05 and stable.horses[1].get_parent()==room.town,"horse waits")
	verify("Recall" in room.hints.text.text and cues.has("snort"),"whistle hint and audible response")
	await press(KEY_M)
	verify(room.atlas.visible and "Honey" in room.atlas.titles[0],"find the bonded horse")
	if capture:
		await shot("tether")
	await press(KEY_M)
	await press(KEY_E)
	await frames(38)
	verify(ride.mounted and ride.index==1,"remount with E")
	await _ride_bridge()
	await _ride_north()
	await _inn_wall(cues)
	room.actor.position = room.town.OUTSIDE
	await frames(3)
	await tap(JOY_BUTTON_A)
	verify(ride.mounted and "clear" in room.hud.toast.text,"keep the threshold clear")
	room.actor.position = Vector3(0,0,1)
	room.actor.reset_physics_interpolation()
	await frames(4)
	# The four settling frames after the warp can separate us from a
	# passing resident. Measure the step from the saddle we actually used.
	var city_saddle:Vector3 = room.actor.position
	await tap(JOY_BUTTON_A)
	var city_landing:Vector3 = room.actor.position
	verify(not ride.mounted and city_saddle.distance_to(ride.tied)<.15 and city_landing.distance_to(ride.tied)<1.62,
		"dismount in town at %s, tied %s, landed %s"%[city_saddle,ride.tied,city_landing])
	await frames(33)
	verify(not ride.mounted and ride.grace==0 and room._free(room.actor.position) and
		room.actor.position.distance_to(city_landing)<.45,"settled on clear paving beside the horse")
	await tap(JOY_BUTTON_X)
	verify(ride.index==-1 and stable.posts[1].position==stable.tie(1) and stable.borrowers[1]==null,"return on X")
	verify(room.story.coins==initial and room.model._thighs[0].rotation.z==0,"no ongoing charges and standing gait restored")
	await _whistle(cues)
	await _same_coat()

# After both long rides the market can have a resident crossing this
# particular window. A warp into their capsule can shunt Honey past the
# sill, so wait for a clear lane and require a hit on the inn itself.
func _inn_wall(cues: Array) -> void:
	const RUN_UP := Vector3(-2.7,0,1.21)
	const PUSH_TICKS := 48 # Keep galloping until the first slide, even from rest.
	const SETTLE := 22
	const WAIT_LIMIT := 600
	var ride = room.ride
	var stop := Vector3(RUN_UP.x,0,Town.DOOR.z+Town.SILL_DEPTH+ride.RADIUS)
	var waited := 0
	while not _lane_clear(RUN_UP,stop,PUSH_TICKS+SETTLE) and waited<WAIT_LIMIT:
		await frames(1)
		waited += 1
	verify(waited<WAIT_LIMIT,"clear approach to inn after %d ticks"%waited)
	if waited==WAIT_LIMIT:
		return
	room.actor.position = RUN_UP
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = PI
	room.actor.reset_physics_interpolation()
	room.town.apply_weather(20.75,1,1)
	cues.clear()
	Input.action_press(&"move_up")
	await pad_button(JOY_BUTTON_B,true)
	var touched := false
	for tick in PUSH_TICKS:
		await frames(1)
		for i in room.actor.get_slide_collision_count():
			var hit = room.actor.get_slide_collision(i).get_collider()
			if hit is StaticBody3D and hit.get_parent()==room.town.home_sign.get_parent():
				touched = true
	await pad_button(JOY_BUTTON_B,false)
	Input.action_release(&"move_up")
	await frames(SETTLE)
	var end: Vector3 = room.actor.position
	verify(touched and end.distance_to(stop)<EPS,"mounted stop at inn sill %s, expected %s"%[end,stop])
	verify(end.z>Town.DOOR.z+1.14 and room._free(end) and ride._fits(room,end,true,ride.index),
		"no nose through the inn wall")
	verify(cues.has("clop") and not room.model.umbrella.open,"stone hoof sound and clear reins")

func _lane_clear(start: Vector3, stop: Vector3, ticks: int) -> bool:
	var ride = room.ride
	var gap: float = ride.RADIUS+Town.Pedestrian.RADIUS+Town.Pedestrian.WALK*STEP*ticks
	for walker in room.town.walkers:
		var p: Vector3 = walker.npc.position
		if p.distance_to(Geometry3D.get_closest_point_to_segment(p,start,stop))<gap:
			return false
	return ride._fits(room,start,true,ride.index)

func _whistle(cues: Array) -> void:
	var ride = room.ride
	var stable = room.town.stable
	room.actor.position = Vector3(-132,0,-30)
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = PI*.5
	room.orbit.yaw = 0
	room.actor.reset_physics_interpolation()
	await frames(10)
	var preference: bool = Settings.reduced_motion
	Settings.reduced_motion = true
	var count: int = room.town.get_child_count()
	stable.shimmer(room.actor.position,false)
	verify(room.town.get_child_count()==count,"reduced motion skips whistle glints")
	Settings.reduced_motion = false
	stable.shimmer(room.actor.position,false)
	var sparkle = room.town.get_child(-1)
	verify(room.town.get_child_count()==count+1 and sparkle.get_child_count()==stable.SPARKS,"shimmer has a bounded burst")
	await frames(44)
	verify(not is_instance_valid(sparkle),"shimmer frees its meshes after the burst")
	Settings.reduced_motion = preference
	await tap(JOY_BUTTON_Y)
	await tap(JOY_BUTTON_LEFT_SHOULDER)
	verify(room.bag.tab==room.bag.Tab.WHISTLE and room.bag._action.text=="Call Honey","permanent whistle by controller")
	if capture:
		await frames(10)
		await shot("whistle")
	await tap(JOY_BUTTON_A)
	await frames(7)
	verify(not room.bag.is_open() and ride.index==1 and ride.nearby(room)==1 and cues.has("call"),"call beside the player with a two-note cue")
	if ride.index!=1:
		print("WHISTLE ",room.hud.toast.text," ",ride.tied)
		return
	var first: Vector3 = ride.tied
	var opened := true
	var closest := INF
	Input.action_press(&"move_right")
	for tick in 118:
		await frames(1)
		closest = minf(closest,room.actor.position.distance_to(ride.tied))
		opened = opened and room._free(room.actor.position)
	Input.action_release(&"move_right")
	await frames(100)
	verify(opened and ride.tied.distance_to(first)>5. and closest>1.42 and room.actor.position.distance_to(ride.tied)<ride.REACH,"horse follows and stops within reach "+str(ride.tied)+" "+str(room.actor.position))
	if capture:
		await view(-35,19,7.4,"on_foot")
	await press(KEY_H)
	await frames(6)
	verify(ride.index==-1 and stable.borrowers[1]==null and cues.has("recall"),"H recalls from anywhere")
	await tap(JOY_BUTTON_DPAD_LEFT)
	await frames(8)
	verify(ride.index==1 and room.story.horse=="Honey","D-pad left calls again")
	room._travel(false,false)
	await frames(4)
	verify(ride.index==-1 and room.story.horse=="Honey","crossing inside stores the horse, not the bond")
	await press(KEY_H)
	await frames(4)
	verify(ride.index==-1,"no horse indoors")
	if capture:
		room.fx.CLIPS.snort.save_to_wav("user://nicker.wav")
		Whistle.sound(true).save_to_wav("user://recall.wav")
		Whistle.sound(false).save_to_wav("user://call.wav")
	for cue in [false,true]:
		var sound := Whistle.sound(cue)
		verify(sound.data.size()==2*roundi(Whistle.LENGTH*Whistle.RATE) and sound.data.decode_s16(0)==0 and sound.data.decode_s16(sound.data.size()-2)==0,"whistle has a clean attack and release")

func _same_coat() -> void:
	room._travel(true,false)
	room.actor.position = Vector3(-132,0,-30)
	var stable = room.town.stable
	var friend := preload("res://room_3d/traveller.gd").new()
	room.add_child(friend)
	friend.town = room.town
	friend.kit = room.kit
	friend._player(1)
	friend.outside = true
	friend.actor.position = Vector3(-128,0,-30)
	friend.actor.collision_mask = Town.STREET
	friend.actor.collision_layer = Town.STREET_PLAYER
	var other := Story.new()
	other.horse = "Honey"
	await frames(3)
	room.ride.call_horse(room,1)
	Whistle.request(friend,other,Whistle.CALL,"Honey")
	await frames(3)
	var i: int = friend.ride.index
	verify(room.ride.index==1 and i>3 and stable.borrowers[i]==friend and friend.ride.rig!=room.ride.rig,"two owners of one coat have distinct rigs")
	verify(friend.ride.mount_name()=="Honey" and stable.horses[i].slot==1,"duplicate coat keeps its markings")
	var original: Vector3 = room.ride.tied
	Whistle.request(friend,other,Whistle.RECALL,"Honey")
	await frames(8)
	verify(room.ride.index==1 and room.ride.tied.is_equal_approx(original) and stable.posts[i].collision_layer==0 and not stable.horses[i].visible,"second whistle cannot dismiss first mount and leaves no phantom body")
	friend.queue_free()
	room.ride.release(room)
	room.actor.position = stable.tie(1)+Vector3.FORWARD*1.74
	await frames(4)
	await tap(JOY_BUTTON_A)
	await frames(40)
	verify(room.ride.mounted,"remount at own stall")
	room._save()
	room.begin_solo()
	await frames(8)
	verify(not room.ride.mounted and room.story.horse=="Honey" and room._free(room.actor.position) and room.actor.position.distance_to(stable.tie(1))<2.0,"resume beside the stall with the whistle")

# A new Adventurer has a separate key item, even after returning the room
# key. Use the real Item Box, horse conversation and on-disk solo slot.
func _boarding() -> void:
	var stable = room.town.stable
	var paid = room.story
	var online := preload("res://room_3d/party_market.gd").new()
	online.evening.choose(online,Story.Evening.ADVENTURER)
	verify(not Whistle.included(paid) and not Whistle.included(online),"neither a paid owner nor a hosted Adventurer gets a solo boarding offer")
	for i in Horse.NAMES.size():
		var horse: String = Horse.NAMES[i]
		var other: String = Horse.NAMES[(i+1)%Horse.NAMES.size()]
		var s := Story.new()
		verify(s.start_adventurer(),horse+" starts with the Sleeping Stag whistle")
		if i%2==0:
			room.lodge.check_out(s)
		var balance := 0 if i<2 else Story.START_COIN
		s.coins = balance
		for id in Story.Goods.ITEMS:
			if s.bag.size()==s.box_slots:
				break
			s.bag[id] = 1
		var stock := s.bag.duplicate()
		room.story = s
		room.save_path = temp_path+"-"+horse
		room._travel(true,false)
		room.actor.position = stable.tie(i)+Vector3.FORWARD*1.74
		room.actor.reset_physics_interpolation()
		room._refresh()
		await frames(8)
		room._save()
		if i==0:
			var rail: Vector3 = room.actor.position
			room.actor.position = Yard+Vector3.FORWARD*15.0
			room.actor.reset_physics_interpolation()
			await frames(5)
			await tap(JOY_BUTTON_Y)
			await tap(JOY_BUTTON_LEFT_SHOULDER)
			verify(room.bag.tab==room.bag.Tab.WHISTLE and "Orchard Stables" in room.bag._action.text,"unclaimed whistle offers an optional map pin")
			await tap(JOY_BUTTON_A)
			verify(not room.bag.is_open() and room.atlas.routes.label==Whistle.STABLE and room.atlas.routes.goal.distance_to(stable.PIN)<.75,"whistle marks the nearest walkable cell at Orchard Stables "+str(room.atlas.routes.goal))
			room.actor.position = rail
			room.actor.reset_physics_interpolation()
			await frames(5)
		room.inventory_action(Whistle.BOND,other)
		verify(not s.horse and s.coins==balance,"no wrong-bay claim for "+other)
		await tap(JOY_BUTTON_A)
		verify(room.hud.panel.visible and "Free" in room.hud.choices[0].text and not s.horse,"preview "+horse+" at no cost")
		await tap(JOY_BUTTON_A)
		verify("Confirm "+horse in room.hud.choices[0].text and not s.horse,"explicit confirmation for "+horse)
		await tap(JOY_BUTTON_B)
		verify(room.hud.panel.visible and "Choose" in room.hud.choices[0].text and not s.horse,"back one layer to preview")
		await press(KEY_ESCAPE)
		verify(not room.hud.panel.visible and not s.horse and s.coins==balance,"cancelled "+horse+" without a charge")
		var saved := Story.new()
		saved.restore(room.save_path)
		verify(Whistle.included(saved) and saved.room_key==s.room_key and not saved.horse,"cancelled claim remains available on disk")
		for click in 3:
			await tap(JOY_BUTTON_A)
		await frames(7)
		verify(s.horse==horse and not room.ride.mounted and s.coins==balance and s.bag==stock,"bond "+horse+" with full bag and "+str(balance)+" Coin")
		var restored := Story.new()
		restored.restore(room.save_path)
		verify(not Whistle.included(restored) and restored.horse==horse and restored.coins==balance and restored.bag==stock,horse+" stays bonded across reload")
		room.story = restored
		room.inventory_action(Whistle.BOND,horse)
		room.actor.position = stable.tie((i+1)%Horse.NAMES.size())+Vector3.FORWARD*1.74
		await frames(5)
		room.inventory_action(Whistle.BOND,other)
		verify(restored.horse==horse and restored.coins==balance,"no duplicate grant, free swap or fee")
		room.actor.position = Yard+Vector3.FORWARD*12.0
		room.actor.reset_physics_interpolation()
		await frames(6)
		await tap(JOY_BUTTON_DPAD_LEFT)
		await frames(8)
		verify(room.ride.index==i and room.ride.mount_name()==horse,"call "+horse+" outside after reload")
		await press(KEY_H)
		await frames(7)
		verify(room.ride.index<0 and restored.horse==horse,"recall leaves "+horse+" owned")
	room.story = paid
	room.save_path = temp_path
