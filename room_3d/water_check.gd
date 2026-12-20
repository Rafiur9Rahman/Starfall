extends "res://room_3d/town_check.gd"
const DAY := 12.5
const SUNSET := 17.64
const SHOWER := 20.56
const NIGHT := 23.1
const SEED := 1
const Ferry := Town.Ferry
const SOUND_HOUR := 19.
const SHIP_PASS := SOUND_HOUR*Ferry.HOUR+Ferry.AT_WARD
const COURSE_TICKS := 9600
const JETTY := Vector3(-36.86,0,35.36)
const WATCH := Vector3(-5.25,0,21.04)
const ACROSS := 175.
const YAW := 100.0
const BRIDGE := Vector3(19.76,0,28)
const EAST := Vector3(25.22,0,34)
const SQUARE := Town.SQUARE+Vector3(-.72,0,3.13)
const SAMPLES := 65
const SETTLE := 245
var capture := false
var bench := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	bench = "--bench" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(10)
	room._travel(true,false)
	room.set_physics_process(false)
	room.orbit.set_process(false)
	room.world_time.weather_seed = SEED
	room.hints.hide()
	room.hud.hide()
	await examine("market_pool",DAY,SQUARE,14,26,6.17)
	var spray = room.town.animators.keys().filter(func(n):return n is Town.Props.FountainSpray)[0]
	var start: float = spray.elapsed
	await frames(3)
	verify(spray.elapsed>start and not is_zero_approx(spray.orbit.rotation.z),"drops and moving orrery")
	Settings.reduced_motion = true
	start = spray.elapsed
	await frames(3)
	verify(spray.elapsed==start and is_equal_approx(spray.pool.get_shader_parameter("seconds"),start),"still fountain")
	Settings.reduced_motion = false
	await examine("dusk_pool",19.16,SQUARE,10,18,7.92)
	await examine("bridge",DAY,BRIDGE,YAW,23,7.9)
	await examine("sunset",SUNSET,BRIDGE,YAW,13.5,8.14)
	await examine("shower",SHOWER,EAST,-YAW,28,7.1)
	await examine("wharf",NIGHT,BRIDGE,YAW,21,8.6)
	await examine("pilot",14.25+(WATCH.x-Ferry.LAST_PASS.x)/Ferry.LAP,WATCH,ACROSS,24,7.5)
	await examine("market_ascent",15.8,Vector3(22.5,0,20.7),175.,15,6.2)
	await examine("market_span",16.25+(25.75-Ferry.LAST_PASS.x)/Ferry.LAP,Vector3(35,0,21.5),136.,10.,5.5)
	await examine("willow_span",15.25+(-36.9-Ferry.LAST_PASS.x)/Ferry.LAP,Vector3(-24.5,0,21.5),121.,9.,5.4)
	await examine("approach",17.18,Vector3(-40,0,19.35),172,16,7.4)
	await examine("steps",DAY,Vector3(-43.01,0,24.2),-167,24,5.7)
	await examine("crown",17.54,Vector3(-40,0,32),96,28,11.5)
	await examine("span",18.77,Vector3(-23.18,0,20.63),123.,12,7.3)
	await examine("last_ferry",SOUND_HOUR+.25,JETTY,-103.,30,6.8)
	_sail()
	_ring()
	_climb()
	_crossings()
	Settings.reduced_motion = true
	room.refresh_weather()
	verify(room.town.weather._river.get_shader_parameter("flow")==0.0,"freeze for reduced motion")
	await frames(2)
	var frozen: Transform3D = room.town.ferry.node.transform
	room.world_time.seconds += Ferry.HOUR*.3
	await frames(3)
	verify(frozen==room.town.ferry.node.transform and Ferry.reply(SHIP_PASS+Ferry.BELL_GAP*2.42)==0.,"reduced motion freezes ferry and ward light")
	Settings.reduced_motion = false
	room.refresh_weather()
	verify(room.town.weather._river.get_shader_parameter("flow")==1.0,"flow resumes")
	await frames(3)
	verify(frozen!=room.town.ferry.node.transform,"rejoin clock after reduced motion")
	# _ring calls the ferry directly, even with general ambience muted.
	room.town.sound.life.ship.stop()
	await finish_audio_check()
	print("WATER failures: ",errors)
	get_tree().quit(int(errors>0))

func _climb() -> void:
	const Plan := Town.Layout
	const RUN := preload("res://room_3d/oracle_model.gd").RUN
	const RAIL_TEST := 4.
	const MAX_VERTICAL_SPEED := RUN*Plan.BRIDGE_GRADE+.01
	const VIEW := 12.5
	# This scene freezes automatic physics to keep the sun angle stable.
	# Drive the real traveller to check the surface, handrail and lens.
	var turn = room.orbit
	turn.desired_distance = VIEW
	turn.pitch = deg_to_rad(25)
	for mid: float in Plan.BRIDGE_X:
		for facing in [1.,-1.]:
			var at := Vector3(mid-2.86,0,Plan.QUAY-1. if facing>0 else Plan.SOUTH_QUAY+1.)
			room.actor.position = at
			room.actor.rotation.y = PI if facing<0. else 0.
			room.actor.velocity = Vector3.ZERO
			room.actor.reset_physics_interpolation()
			turn.yaw = PI if facing>0 else 0.
			turn._frame(1.)
			var highest := 0.
			var jump := 0.
			var err := 0.
			var lens := INF
			var dt := 1./Engine.physics_ticks_per_second
			for j in ceili(4./dt):
				var before: Vector3 = room.actor.position
				room.move_body(dt,Vector3.BACK*facing,true)
				turn._frame(1.-exp(-turn.RESPONSE*dt),false,dt)
				var next: Vector3 = room.actor.position
				highest = maxf(highest,next.y)
				jump = maxf(jump,absf(next.y-before.y)/dt)
				err = maxf(err,absf(Plan.street_y(next)-next.y))
				lens = minf(lens,room.town.sight.arm)
				if (next.z-at.z)*facing>Plan.SOUTH_QUAY-Plan.QUAY+1.:
					break
			verify(is_equal_approx(highest,Plan.WILLOW_RISE),"run up bridge at %.1f"%mid)
			verify(jump<MAX_VERTICAL_SPEED and err<EPS and room.actor.position.y==0.,"smooth return to the quay, peak %.2f m/s"%jump)
			verify((room.actor.position.z-at.z)*facing>Plan.SOUTH_QUAY-Plan.QUAY and lens>2.8 and turn.desired_distance==VIEW,
					"clear steps without zoom loss, minimum lens %.2f"%lens)
			room.actor.position = Vector3(mid,Plan.WILLOW_RISE,Plan.WILLOW_MIDDLE+1.)
			verify(room.actor.test_move(room.actor.global_transform,Vector3.RIGHT*facing*RAIL_TEST),"no river exit at the high rail")
	room.actor.velocity = Vector3.ZERO


func _crossings() -> void:
	const Routes := preload("res://room_3d/town_routes.gd")
	const Plan := Town.Layout
	const Field := Town.WalkerField
	var town: Town = room.town
	var saved := town.pack_walkers()
	var crossing := saved.duplicate()
	var at: int = town.walker_ids.find("pella")*Field.COUNT
	for mid: float in Plan.BRIDGE_X:
		var on_stone := true
		for i in 201:
			var z := Plan.QUAY+i*.1
			var aim := Vector2(mid,z)
			var mark := Routes.marker_pose(aim,aim+Vector2.DOWN,aim,1.)
			var incline := Vector3(0.,Plan.willow_y(z+.01)-Plan.willow_y(z-.01),.02)
			if absf(mark.origin.y-Plan.willow_y(z)-Routes.DOT_HEIGHT)>.001 or absf(mark.basis.y.dot(incline.normalized()))>.002:
				on_stone = false
		verify(on_stone,"waypoint trail stays on the slope at %.1f"%mid)
		crossing[at+Field.X] = mid
		crossing[at+Field.Z] = Plan.WILLOW_MIDDLE
		crossing[at+Field.PERFORMING] = 0.
		town.receive_walkers(crossing)
		town._follow_walkers(0.)
		var pella: CharacterBody3D = town.locals.pella.npc
		verify(is_equal_approx(pella.position.y,Plan.WILLOW_RISE),"new guest sees a resident above the ferry")
		crossing[at+Field.Z] = Plan.QUAY
		town.receive_walkers(crossing)
		town._follow_walkers(.05)
		verify(pella.position.y>0. and pella.position.y<Plan.WILLOW_RISE and is_equal_approx(pella.position.y,Plan.street_y(pella.position)),
			"guest follows the slope between updates")
	town.receive_walkers(saved)
	town._follow_walkers(0.)

func examine(label: String, hour: float, p: Vector3, yaw: float, pitch: float, distance: float) -> void:
	p.y = Town.Layout.street_y(p)
	room.actor.position = p
	room.actor.rotation.y = deg_to_rad(yaw)+PI
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = deg_to_rad(yaw)
	room.orbit.pitch = deg_to_rad(pitch)
	room.orbit.desired_distance = distance
	room.orbit._frame(1.0)
	room.world_time.seconds = hour*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	room.hud.fade.hide()
	var river = room.town.weather._river
	for i in SETTLE:
		await frames(1)
		if i>11 and room.town.stream.settled():
			break
	verify(room.town.stream.settled(),"settled "+label)
	if hour==SHOWER:
		verify(river.get_shader_parameter("rain")>.4,"rain reaches water")
	if hour==DAY or hour==NIGHT:
		verify((river.get_shader_parameter("daylight")>.9)==(hour==DAY),"light reaches "+label)
	if capture:
		await shot(label)
	if not bench or label not in ["bridge","market_pool","shower"]:
		return
	var times := PackedInt64Array()
	var prev := Time.get_ticks_usec()
	for i in SAMPLES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append(now-prev)
		prev = now
	times.sort()
	print("WATER BENCH %s median %.3f ms p95 %.3f ms calls %d triangles %d"%[label,times[32]*.001,times[61]*.001,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])


func _sail() -> void:
	const Plan := Town.Layout
	const Shell := preload("res://room_3d/willow_bridge.gd")
	# Test the full swept width of the hull and the rolled, bobbing roof
	# against the actual decks. Include the finial and its radius.
	const HIGH_WATER := Town.WATER_LEVEL+.052
	const ROLL := .033
	const LID := 2.24+ROLL*2.24
	const CANVAS := 1.85+ROLL*1.4
	const BANK_GAP := .25
	var shore := INF
	var overhead := INF
	var moored := INF
	var passes := 0
	var continuous := true
	var prior := Ferry.state(SHIP_PASS)
	for i in range(1,COURSE_TICKS+1):
		var step := Ferry.state(SHIP_PASS+i*Ferry.HOUR/COURSE_TICKS)
		var at := Vector2(step.x,step.y)
		var along := Vector2(step.z,step.w)
		var bow := at+along*Town.SKIFF_SIZE.x
		var stern := at-along*Town.SKIFF_SIZE.x
		for launch: Transform2D in room.town.moorings:
			if absf(launch.origin.x-at.x)>launch.x.length()+8.:
				continue
			var ends := Geometry2D.get_closest_points_between_segments(stern,bow,launch.origin-launch.x,launch.origin+launch.x)
			moored = minf(moored,ends[0].distance_to(ends[1])-launch.y.length()-Town.SKIFF_SIZE.y)
		for pt: Vector2 in [bow,at,stern]:
			var river: Plan = room.town.layout
			shore = minf(shore,minf(pt.y-room.town.meadow._bank(river.north_bank,pt.x),
					room.town.meadow._bank(river.south_bank,pt.x)-pt.y)-Town.SKIFF_SIZE.y)
		for j in Plan.BRIDGE_X.size():
			var mid: float = Plan.BRIDGE_X[j]
			if absf(at.x-mid)>Plan.BRIDGE_WIDTH*.5+Town.SKIFF_SIZE.x:
				continue
			passes |= 1<<(2*j+int(along.x<0.))
			var deck := Plan.willow_y(at.y+signf(at.y-Plan.WILLOW_MIDDLE)*.24)
			var margin := Shell.THICK+Shell.BED+HIGH_WATER+.03
			overhead = minf(overhead,deck-margin-LID)
			var rim := Plan.willow_y(at.y+signf(at.y-Plan.WILLOW_MIDDLE)*.84)
			overhead = minf(overhead,rim-margin-CANVAS)
		continuous = (continuous and at.distance_to(Vector2(prior.x,prior.y))<=Ferry.LAP/COURSE_TICKS+.00002
				and Vector2(prior.z,prior.w).dot(along)>.9999)
		prior = step
	print("FERRY minimum overhead %.3f m, shore %.3f m, other hulls %.3f m"%[overhead,shore,moored])
	verify(passes==15 and overhead>.18,"pass under both arches both ways, even at high water")
	verify(moored>.3 and shore>BANK_GAP,"hull clears the actual quays and every mooring")
	verify(continuous and Vector2(prior.x,prior.y).is_equal_approx(Ferry.LAST_PASS),"continuous lap, west bell at quarter past")
	var boat: Node3D = room.town.ferry.node
	var position := Ferry.state(room.world_time.seconds)
	verify(Vector2(boat.position.x,boat.position.z).distance_to(Vector2(position.x,position.y))<.03,"streamed ferry follows town clock")
	var light := boat.to_global(Town.TAXI_LANTERN)
	var mirror: Vector2 = room.town.weather._river.get_shader_parameter("ferry_light")
	verify(mirror.distance_to(Vector2(light.x,light.z))<.017,"reflected light follows moving bow")

func _ring() -> void:
	var sound = room.town.sound.life
	var where := Ferry.LAST_PASS
	var clock = room.world_time
	var count := 0
	clock.seconds = SHIP_PASS-1.
	for i in range(100):
		count += sound._river_call(where,true)
		clock.seconds += 1.
	verify(count==2,"two rings on the west bridge")
	clock.seconds = SHIP_PASS+Ferry.HOUR+1.
	verify(sound._river_call(where,true)==0,"no late join replay")
	clock.seconds = SHIP_PASS-1.
	sound._river_call(where,true)
	clock.seconds += 1.
	verify(sound._river_call(Vector2(96,93),true)==0,"inaudible in distant districts")
	clock.seconds = SHIP_PASS-Ferry.HOUR*7-1.
	sound._river_call(where,true)
	clock.seconds += 1.
	verify(sound._river_call(where,true)==0,"no daytime bells")
	clock.seconds = SHIP_PASS
	var pulses := 0
	var lit := false
	for i in 180:
		var intensity := Ferry.reply(SHIP_PASS+i)
		if intensity>.01 and not lit:
			pulses += 1
		lit = intensity>.01
	verify(pulses==2 and is_zero_approx(Ferry.reply(SHIP_PASS)),"Nico answers twice after the bells")
