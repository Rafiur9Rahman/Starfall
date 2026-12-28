extends "controller_oak.gd"
## Real title, stables, east gate, meal, membership and ride back. Drive
## only through Godot input. No clock changes, position fixes or grants.
const SUPPER := "light_kitchen"
const OFFICE := "chart_hall"
const HOME := "Sleeping Stag"
const ORDER_FOOD := JOY_BUTTON_X
const SERVE_LIMIT := 60*31
const CLEARING := 60*6
const CHAIR := 5
const ROAD_BACK := 45.
const AT_DOOR := Vector3(0,0,5.92)
const FAR_TURN := Vector2(0.,-9.)
const BEHIND_BAR := Vector3(0,0,1.67)
const ARM := Vector3.BACK*1.27
const CLOSE_NOTCHES := 5
const TABLE_VIEW := Vector2(6.,-8.)
const TURN_SEATED := 48
var sites
var paid := 0

func _play(resume:bool) -> void:
	pictures = "--pictures" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	await _solo(resume)
	if failures:
		return
	sites = scene.Shops.Branch
	if resume:
		var s = scene.story
		_test(scene.outside and _feet().x<scene.town.Layout.Region.EAST.x and scene._free(scene.actor.position),
				"Continue after the return, on the capital side of Eastgate")
		_test(s.order.member and s.coins==s.START_COIN-s.Money.SILVER-s.order.FEE,
				"one card, one meal and the remaining purse")
		_test(s.horse==CLAIM and scene.ride.index<0 and s.bag.get("biscuit")==1 and
				s.room_key==scene.lodge.KEY.CARRIED and s.satiety>85*s.Meals.POINT,
				"Honey in the whistle, unused biscuit, Oak key and supper")
		return
	if pictures:
		RenderingServer.force_draw(false)
	if not await _inn() or not await _bond() or not await _to_tideglass():
		return
	if not await _find_supper() or not await _dine() or not await _papers():
		return
	if not await _return_trip():
		return
	for key in [PAUSE,DOWN,DOWN]:
		await _button(key)
	if not _test(_focus()=="Main menu","save the return trip from the pause menu"):
		return
	await _button(ACT)
	await _tick(FINISH_TICKS)
	_test(_returned() and "Continue Game" in _focus(),"back at the title with a valid save")

# The original instrument gallops after each map dot. A 45-degree
# bend at full speed can carry the horse past the dot and into a loop.
# Ease the simulated stick during turns. No change to riding physics.
const BEND_DOT := .976
const STICK_ON_BEND := .79

func _steer(v:Vector2) -> void:
	if not v.is_zero_approx() and scene.ride.mounted:
		var speed:Vector3 = scene.actor.velocity
		var heading := Vector2(speed.x,speed.z).normalized()
		if heading.dot(v.rotated(-scene.orbit.yaw))<BEND_DOT:
			v *= STICK_ON_BEND
	super._steer(v)

# Pause halfway along the selected map route, leaving the pin intact.
const BREAK_POST := "post/Pier Orchard"
const SIT_TICKS := 95
const BENCH_FRONT := 1.34
const ROAD_MARGIN := 3.

func _travel(lane:PackedVector2Array,title:String,fast:bool) -> bool:
	if title!=TIDE:
		return await super._travel(lane,title,fast)
	var watch = scene.town.watch
	var stop = watch.posts[BREAK_POST]
	var split := 0
	var best := INF
	var at := Vector2.ZERO
	for i in range(1,lane.size()):
		var sample := Geometry2D.get_closest_point_to_segment(stop.mark,lane[i-1],lane[i])
		var gap := sample.distance_to(stop.mark)
		if gap<best:
			split = i
			at = sample
			best = gap
	if not _test(split>0 and best<ROAD_MARGIN,"Tideglass trail passes Pier Orchard"):
		return false
	var first := lane.slice(0,split)
	first.append(at)
	if not await super._travel(first,stop.title,fast) or not await _break(stop):
		return false
	var second := lane.slice(split)
	second.insert(0,at)
	return await super._travel(second,title,fast)

func _turn_camera(at:Vector2) -> bool:
	var orbit = scene.orbit
	var delta := _feet()-at
	var angle := atan2(delta.x,delta.y)
	for step in TURN_LIMIT/BUTTON_TICKS:
		var difference := angle_difference(orbit.yaw,angle)
		if absf(difference)<LOOK_EPS:
			break
		var fraction := clampf(absf(difference)*TURN_RESPONSE/orbit.STICK_RADIANS_PER_SECOND.x,0.,1.)
		var turn := lerpf(orbit.STICK_DEADZONE,1.,pow(fraction,1./orbit.STICK_CURVE))
		await _axis(JOY_AXIS_RIGHT_X,-signf(difference)*turn)
	await _axis(JOY_AXIS_RIGHT_X,0.)
	await _tick(MENU_TICKS)
	return _test(absf(angle_difference(orbit.yaw,angle))<LOOK_EPS,"face the landmark with the right stick")

func _break(post) -> bool:
	var watch = scene.town.watch
	var stops = watch.Plan.Wayside
	var before:int = scene.story.coins
	var pin:String = scene.atlas.routes.label
	var duty = watch.active.get(post.key)
	if not _test(duty and duty.keeper.is_visible_in_tree() and duty.bow.is_visible_in_tree(),"both sentries streamed before dismount"):
		return false
	if not await _turn_camera(post.feet):
		return false
	await _picture("pier_watch")
	await _button(ACT)
	await _tick(BRIDLE)
	if not _test(not scene.ride.mounted and scene.ride.index>=0,"dismount at Pier Orchard"):
		return false
	await _button(WHISTLE)
	await _tick(MENU_TICKS)
	if not await _to(post.approach()):
		return false
	await _button(ACT)
	if not _test(scene.town.chatting==post.key and scene.hud.panel.visible,"ask Fia about fruit and the Ashwood spur"):
		return false
	await _picture("fia")
	await _button(BACK)
	var seat:Vector2 = stops.seat(post.route)
	if not await _to(seat-stops.away(post.route)*BENCH_FRONT):
		return false
	await _button(ACT)
	await _tick(SIT_TICKS)
	if not _test(scene.sitting and scene.occupied in scene.town.benches,"sit opposite the watch"):
		return false
	await _picture("orchard")
	await _button(ACT)
	await _tick(SIT_TICKS)
	if not await _to(post.mark):
		return false
	await _button(WHISTLE)
	await _tick(BRIDLE)
	await _button(ACT)
	await _tick(BRIDLE)
	return _test(scene.ride.mounted and scene.ride.mount_name()==CLAIM and scene.story.coins==before and scene.atlas.routes.label==pin,"remount Honey with the same purse and pin")

func _to_marker(point:Vector2,title:String) -> bool:
	return await _travel(scene.atlas.routes.route(_feet(),point),title,false)

func _find_supper() -> bool:
	var atlas = scene.atlas
	if not await _to(sites.centre(SUPPER)+FAR_TURN):
		return false
	if not _test(scene.outside and not scene.portal.opening and not scene.hud.panel.visible,"wrong turn toward Crownmere, no forced entry"):
		return false
	for key in [MAP,SEARCH]:
		await _button(key)
	if not _test(atlas.visible and "Harbour chowder" in atlas.food_note,"find the local menu with R3"):
		return false
	await _button(ACT)
	var lane:PackedVector2Array = atlas.routes.path.duplicate()
	await _button(BACK)
	if not await _travel(lane,"Lighthouse Kitchen",false):
		return false
	# Back out of express service, then walk over to the adjacent latch.
	await _button(ACT)
	if not _test("chowder" in _focus(),"takeaway stays at the old pin"):
		return false
	await _button(BACK)
	if not await _to(sites.step(SUPPER)):
		return false
	var zoom:float = scene.orbit.desired_distance
	if not await _through(SUPPER):
		return false
	return _test(scene.shop_id==SUPPER and is_equal_approx(zoom,scene.orbit.desired_distance),"arrival without a forced zoom")

func _wait_for(done:Callable,title:String) -> bool:
	for tick in SERVE_LIMIT:
		if done.call():
			return _test(true,title+" after "+str(tick)+" ticks")
		await _tick(1)
	return _test(false,"timed out waiting for "+title+" at "+str(_feet())+" "+_focus())

func _local(at:Vector3) -> bool:
	return await _indoor(sites.origin(scene.shop_id)+at)

func _dine() -> bool:
	var s = scene.story
	var kitchen = scene.dining
	var server = kitchen.staff[SUPPER]
	var seat:Node3D = server.chairs[CHAIR]
	var before:int = s.coins
	var items:Dictionary = s.bag.duplicate()
	await _picture("lighthouse_in")
	if not await _local(seat.position+ARM):
		return false
	await _button(ACT)
	# Leave space for both faces and the bowl at the end of the table.
	await _tick(TURN_SEATED)
	if not await _turn_camera(_feet()+TABLE_VIEW):
		return false
	if not await _wait_for(func():return scene.occupied==seat and kitchen.waiter_near()!=null and server.state==server.Phase.ASK,"Della walks to the chair"):
		return false
	for notch in CLOSE_NOTCHES:
		await _button(NEXT)
	await _tick(MENU_TICKS)
	var greeting = scene.hud.hearth.greeting
	if not _test(greeting.visible and greeting.nameplate.text=="Della","read Della’s greeting at the table"):
		return false
	await _picture("welcome_seat")
	await _button(ORDER_FOOD)
	if not _test(scene.hud.panel.visible and "chowder" in _focus() and s.coins==before,"read the seated order before paying"):
		return false
	await _picture("harbour_order")
	await _button(ACT)
	if not await _wait_for(func():return server.state==server.Phase.BRING and server.set_piece.tray.visible,"carry the order from the kitchen"):
		return false
	await _tick(60)
	await _picture("tray")
	if not await _wait_for(func():return kitchen.code(seat)>0,"deliver to the reserved place"):
		return false
	var start := Engine.get_physics_frames()
	var start_elapsed:float = server.visits[seat].elapsed
	var early := false
	var portion := 1.
	var captured := false
	var plate:Node3D = server.set_piece.settings[seat].chowder
	for tick in CLEARING:
		if kitchen.code(seat)==0:
			break
		early = early or s.coins!=before
		if pictures and not captured and kitchen.fraction>.23:
			await _picture("tasting")
			captured = true
		portion = minf(portion,plate.get_node("Liquid").position.y)
		await _tick(1)
	var duration := start_elapsed+(Engine.get_physics_frames()-start)/TICK_RATE
	print("CHOWDER last bite after ",duration," s, coins ",before," -> ",s.coins)
	paid = before-s.Money.SILVER
	if not _test(absf(duration-s.Meals.EAT_SECONDS)<.05 and portion<0. and not early and s.coins==paid and s.bag==items and not plate.visible,"single settlement and clear bowl"):
		return false
	await _tick(CLEARING)
	if not _test(scene.sitting and scene.occupied==seat and kitchen.code(seat)==0,"stay seated after supper"):
		return false
	await _button(ORDER_FOOD)
	_test("chowder" in _focus(),"open another order at the same seat")
	await _button(BACK)
	await _button(ACT)
	if not await _wait_for(func():return not scene.occupied,"stand by choice"):
		return false
	for notch in CLOSE_NOTCHES:
		await _button(PREV)
	if not await _local(Vector3(0,0,scene.actor.position.z)):
		return false
	return await _local(AT_DOOR) and await _through(SUPPER)

func _papers() -> bool:
	if not await _to_marker(sites.step(OFFICE),"Guild doors") or not await _through(OFFICE):
		return false
	var desk = scene.hud.papers.desk
	var s = scene.story
	await _picture("chart_hall")
	if not await _local(sites.desk(OFFICE)+BEHIND_BAR):
		return false
	await _button(ACT)
	if not _test(desk.active and desk.city==TIDE,"Elian opens the local register"):
		return false
	for key in [ACT,BACK,ACT,ACT]:
		await _button(key)
	if not _test(s.order.member and s.coins==paid-s.order.FEE and not desk.active,"cancel, then register once in Tideglass"):
		return false
	var west:Vector3 = sites.board(OFFICE)+BEHIND_BAR
	if not await _local(Vector3(west.x,0,-3.14)) or not await _local(west):
		return false
	await _button(ACT)
	if not _test(desk.active and desk.city==TIDE,"read the notice board"):
		return false
	await _picture("jobs")
	for tab in range(1,desk.TABS.size()):
		await _button(NEXT)
		if not _test(desk.active and desk.tab==tab and desk.rows.size()>0,desk.TABS[tab]+" at the same branch"):
			return false
	await _button(BACK)
	if not await _local(sites.chart(OFFICE)+Vector3.FORWARD*3.016):
		return false
	await _button(ACT)
	if not _test(scene.hud.panel.visible and scene.town.chatting==sites.CHART,"ask about safe roads at the chart"):
		return false
	await _picture("directions")
	await _button(DOWN)
	await _button(ACT)
	if not _test(scene.atlas.routes.label==HOME,"choose the west road to the Stag"):
		return false
	if not await _local(Vector3(0,0,-2.42)) or not await _local(AT_DOOR):
		return false
	return await _through(OFFICE)

func _return_trip() -> bool:
	var atlas = scene.atlas
	if not await _to_marker(sites.centre(OFFICE),"Lighthouse Square"):
		return false
	await _button(WHISTLE)
	await _tick(BRIDLE)
	if not _test(scene.ride.index>=0 and scene.ride.mount_name()==CLAIM,"summon the same horse for the way back"):
		return false
	print("HONEY ",_feet()," ",scene.ride.index)
	await _button(ACT)
	await _tick(BRIDLE)
	if not _test(scene.ride.mounted,"remount for Starfall"):
		return false
	var lane:PackedVector2Array = atlas.routes.route(_feet(),atlas.places[HOME])
	# The Stag mat is for pedestrians. Stop in the square before it.
	while lane.size()>2 and lane[-1].x<ROAD_BACK:
		lane.remove_at(lane.size()-1)
	if not await _travel(lane,"Starfall east",true):
		return false
	await _button(ACT)
	await _tick(BRIDLE)
	return _test(not scene.ride.mounted and _feet().x<scene.town.Layout.Region.EAST.x and scene.story.horse==CLAIM,"return through the east gate")
