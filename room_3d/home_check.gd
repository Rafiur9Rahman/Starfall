extends "res://room_3d/town_check.gd"
const Homes := preload("res://room_3d/home_time.gd")
const Shop := preload("res://room_3d/shop_catalog.gd")
const NIGHT := .55
const CLEAR_SKY := 17.50
const WINDOW := 3550
const WATCH := "lyra"
# Day one, opposite ends of the nine-minute variation after night watch.
const EARLY_RISE := 9
const LATE_RISE := 14
var town: Town
var homes: Homes
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(12)
	town = room.town
	homes = town.homes
	room._solo_running = false
	_reopen_today()
	set_shift(CLEAR_SKY)
	room._travel(true,false)
	await frames(10)
	await _conversation()
	await _square()
	await _sleep()
	_unobserved()
	await _rain()
	await finish_audio_check()
	print("HOMES failures: ",errors)
	get_tree().quit(int(errors>0))

# The direct room menu runs the town before choosing Continue or Host.
# Keep the day and hour the same. Only the saved seed should decide
# whether Lyra is still asleep. Nobody has entered the street yet.
func _reopen_today() -> void:
	var first:Dictionary = room.world_time.snapshot()
	var saved:Dictionary = first.duplicate()
	var wake_hour:float = Homes.ROOMS[WATCH][2]
	saved.seconds = wake_hour*room.WorldTime.HOUR_SECONDS
	var earlier := {}
	for which:int in [EARLY_RISE,LATE_RISE,EARLY_RISE]:
		saved.seed = which
		verify(room.world_time.restore(saved),"load first day with seed "+str(which))
		room.refresh_weather()
		town.schedule.update(0,null,false)
		homes.settle()
		var outside := which==EARLY_RISE
		var body:CharacterBody3D = town.locals[WATCH].npc
		verify((homes.shifts[WATCH].y<wake_hour)==outside and body.visible==outside
				and (body.collision_layer!=0)==outside,"wake from the loaded shift, seed "+str(which))
		if earlier.is_empty():
			earlier = homes.shifts.duplicate()
		elif outside:
			verify(earlier==homes.shifts,"reopening the same world restores every shift")
		else:
			verify(earlier!=homes.shifts,"a different first day has its own household hours")
	verify(room.world_time.restore(first),"return to the original morning")
	room.refresh_weather()
	town.schedule.update(0,null,false)
	homes.settle()

func _conversation() -> void:
	var tips := {}
	for who in town.locals:
		var first := Town.Neighbours.greeting(who,CLEAR_SKY,false)
		var talk: Dictionary = room.Chat.follow(who,first,"")
		var all_good: bool = talk.options.size()==2
		for choice in talk.options:
			var answer: Dictionary = room.Chat.follow(who,first,choice[0])
			all_good = all_good and choice[0] in room.Chat.ANSWERS and not answer.line.is_empty() and answer.options.back()[0]=="" and not tips.has(answer.line)
			tips[answer.line] = true
		verify(all_good,"personal replies and exit for "+who)
	var lyra: CharacterBody3D = town.locals.lyra.npc
	var start := lyra.position
	room.actor.position = lyra.position+Vector3.FORWARD*1.34
	room.actor.reset_physics_interpolation()
	room._talk("lyra")
	await frames(4)
	var coins: int = room.story.coins
	await pad_button(JOY_BUTTON_A,true)
	await pad_button(JOY_BUTTON_A,false)
	await frames(20)
	verify("stars" in room.hud.speech.text and town.chatting=="lyra","controller asks Lyra about her watch")
	if capture:
		await shot("ask_lyra")
	await press(KEY_1)
	verify("Observatory" in room.hud.speech.text and lyra.position==start,"ask about the museum without losing the speaker")
	await press(KEY_2)
	verify(town.chatting=="" and room.story.coins==coins,"end a conversation without buying or accepting a task")

func _square() -> void:
	var pella := town.locals.pella as Town.Pedestrian
	room.actor.position = Vector3(18,0,6.66)
	room.actor.velocity = Vector3.ZERO
	room.orbit.yaw = 0
	place_walker(pella,Vector3(18,0,1.05))
	room.actor.reset_physics_interpolation()
	room.orbit._frame(1.0)
	await frames(3)
	await pad_button(JOY_BUTTON_B,true)
	Input.action_press(&"move_up")
	var closest := INF
	var visible := false
	for i in 84:
		await frames(1)
		closest = minf(closest,pella.npc.position.distance_to(room.actor.position))
		visible = visible or (town.signs.pella.visible and town.contact_name=="pella")
	Input.action_release(&"move_up")
	await pad_button(JOY_BUTTON_B,false)
	verify(closest>=Town.Pedestrian.RADIUS+room.FOOT_RADIUS-.002 and closest<1.62,"moving Pella, minimum gap %.3f m"%closest)
	verify(visible,"name as Pella steps aside by the west rim")
	room.actor.position = Vector3(15.24,0,2.51)
	room.actor.velocity = Vector3.ZERO

func _sleep() -> void:
	verify(town.locals.keys()==town.walker_ids and homes.inside.is_empty(),"all twelve active before sunset")
	var pella: CharacterBody3D = town.locals.pella.npc
	var origin := pella.position
	set_shift(NIGHT)
	await frames(6)
	verify(homes.trips.has("pella") and pella.visible and origin.distance_to(pella.position)<.3,"Pella leaves the square on foot")
	var before := pella.position
	var max_step := 0.0
	for tick in WINDOW:
		await frames(1)
		max_step = maxf(max_step,before.distance_to(pella.position))
		before = pella.position
		if homes.inside.size()==town.locals.size()-1:
			break
	verify(max_step<.04,"a continuous walk home %.4f m per tick"%max_step)
	for who in town.locals:
		var npc: CharacterBody3D = town.locals[who].npc
		if who==WATCH:
			verify(not town._in_shop(who) and npc.collision_layer==town.STREET,"Lyra takes night watch")
			continue
		if not homes.inside.has(who):
			print("LATE ",who," ",npc.position," ",homes.origins.get(who))
			if homes.trips.has(who):
				var trip = homes.trips[who]
				print("PATH ",trip.points[trip.cursor]," ",trip.target," ",trip.stalled)
		verify(homes.inside.has(who) and npc.position.distance_to(Homes.ROOMS[who][0])<.19,"arrived at "+who+"’s front door")
		verify(not npc.visible and not npc.collision_layer and not town.signs[who].visible and town.neighbour_at(npc.position)!=who,"quiet night for "+who)
	if capture:
		await view(20,24,11.8,"after_midnight")
	var night := town.pack_walkers()
	room.actor.position = pella.position+Vector3.BACK*.95
	room.actor.reset_physics_interpolation()
	set_shift(CLEAR_SKY)
	await frames(30)
	verify(not pella.visible and not pella.collision_layer,"resident waits for a clear doorstep")
	room.actor.position = Vector3(14.82,0,2.39)
	await frames(4)
	verify(pella.visible and pella.collision_layer==town.STREET and homes.trips.has("pella"),"return through the same front door")
	for tick in WINDOW:
		if homes.origins.is_empty():
			break
		await frames(1)
	for who in homes.origins:
		print("LATE RETURN ",who," ",town.locals[who].npc.position," ",homes.origins[who])
	verify(homes.origins.is_empty() and homes.inside.is_empty(),"all routes resume")
	var day := town.pack_walkers()
	town.receive_walkers(night)
	town._follow_walkers(0)
	verify(homes.inside.size()==11 and not pella.visible and not pella.collision_layer,"late arrival sees a sleeping town")
	town.receive_walkers(day)
	town._follow_walkers(.016)
	verify(homes.inside.is_empty() and pella.visible and pella.collision_layer==town.STREET,"guest sees the same return")
	town._walker_targets.clear()

func _unobserved() -> void:
	# Host at the harbour, a guest keeping an eye on a real homeward walk.
	town.set_physics_process(false)
	var far := Vector3(63,0,85)
	var keeper: Town.Pedestrian = town.locals.otis
	var before := keeper.npc.position
	var door: Vector3 = Homes.ROOMS.otis[0]
	var trip := Homes.Walk.new(keeper,room.atlas.routes,door)
	var spectator := CharacterBody3D.new()
	spectator.position = far
	var original: Vector3 = room.actor.position
	room.actor.position = far
	town.party_active = true
	town.visitors.assign([room.actor,spectator])
	var dt := 1.0/Engine.physics_ticks_per_second
	verify(trip.from_clock(town,dt) and trip.clock!=null,"no players nearby, Otis has a timed route")
	var now: float = room.world_time.elapsed_seconds()
	var duration: float = trip.clock.arrival()-now
	room.world_time.advance(duration*.33/room.WorldTime.SPEED)
	var predicted := trip.clock.position(room.world_time.elapsed_seconds())
	spectator.position = predicted+Vector3.RIGHT*10
	verify(trip.from_clock(town,dt) and trip.clock==null,"friend wakes the walker even with the host away")
	verify(predicted.distance_to(keeper.npc.position)<.01 and before.distance_to(predicted)>.1,"appears at the expected point")
	var start := keeper.npc.position
	verify(not trip.from_clock(town,dt),"live near either player")
	trip.advance(dt,false,door)
	verify(start.distance_to(keeper.npc.position)<.04,"no jump at handover")
	spectator.position = far
	verify(trip.from_clock(town,dt) and trip.clock!=null,"last observer leaves")
	room.world_time.advance(duration/room.WorldTime.SPEED)
	verify(trip.from_clock(town,dt) and trip.arrived(),"arrival after no intermediate updates")
	keeper.npc.position = before
	keeper.npc.velocity = Vector3.ZERO
	room.actor.position = original
	spectator.free()
	town.visitors.clear()
	town.party_active = false
	town.set_physics_process(true)

func _rain() -> void:
	var painter: CharacterBody3D = town.locals.kit.npc
	room.actor.position = Shop.DOORS.studio+Vector3(3.54,0,4.36)
	room.actor.reset_physics_interpolation()
	set_shift(CLEAR_SKY,true)
	await frames(50)
	var zella = town.locals.zella
	verify(homes.owns("zella") and zella.model.umbrella.open and not zella.actor.performing,"Zella stops drumming immediately and takes shelter under her umbrella")
	verify(not homes.owns("kit"),"drizzle does not send Kit running")
	for tick in 1150:
		if homes.in_studio():
			break
		await frames(1)
	for tick in WINDOW:
		if homes.inside.has("zella"):
			break
		await frames(1)
	verify(homes.inside.has("zella") and not zella.npc.visible and zella.npc.collision_layer==0,"Zella reaches home and leaves no invisible obstacle on the Green at "+str(zella.npc.position))
	verify(homes.in_studio() and painter.position.distance_to(Homes.ROOMS.kit[0])<.19,"Kit walks to Skyglass in rain at "+str(painter.position))
	verify(not painter.visible and not painter.collision_layer and homes.artist.visible,"one painter, inside")
	room.guild.place(room,room.story,true,Vector3.INF,false,"studio")
	var place: Vector3 = Shop.ORIGINS.studio+Shop.POINTS.studio.kit+Vector3.BACK*1.35
	room.actor.position = place
	room.actor.reset_physics_interpolation()
	await frames(8)
	verify(room.shops.target(room)=="kit" and room._free(place),"reach Kit at the left side")
	await press(KEY_E)
	await frames(16)
	verify(town.chatting=="kit" and room.hud.hearth._speaker(room)==homes.artist,"Kit speaks at Skyglass")
	if capture:
		await shot("kit_studio")
	set_shift(CLEAR_SKY)
	await frames(28)
	verify(homes.in_studio(),"clear skies never interrupt a conversation")
	await press(KEY_ESCAPE)
	await frames(12)
	verify(not zella.actor.umbrella.open,"Zella puts away her umbrella when it clears")
	verify(not homes.in_studio() and painter.visible and painter.collision_layer==town.STREET,"Kit returns once the rain clears")
	verify(room.shops.target(room)!="kit","no empty counter conversation")
