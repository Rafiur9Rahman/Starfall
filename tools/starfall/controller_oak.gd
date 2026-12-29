extends "controller_guild.gd"
## Title through the inn door, optional horse, Lighthouse Square and a
## saved meal. Only send input events. Never reposition a body, change a
## clock, set a pin in code or grant supplies. Run again with --resume.
const STABLE := "Orchard Stables"
const TIDE := "Tideglass"
const CLAIM := "Honey"
const WHISTLE := JOY_BUTTON_DPAD_LEFT
const SEARCH := JOY_BUTTON_RIGHT_STICK
const TICK_RATE := 60.
const CITY_LIMIT := 8
const TIDE_LIMIT := 27000
const WALK_CLOSE := .36
const RIDE_CLOSE := 2.15
const BRAKE := 3.85
const RIDE_ARRIVAL := 2.1
const STAG_AIM := 1.25
const STAG_STICK := .82
const STUCK := 140
const STALL_GAP := 1.73
const BRIDLE := 49
const PAUSE := JOY_BUTTON_START
const FOOT := "--walk"
const FAST := "--sprint"
const RETURN_LANE := [Vector2(-136,-26),Vector2(-122,-26),Vector2(-117,-28),
	Vector2(-114,-24),Vector2(-112,-18),Vector2(-109,-14),Vector2(-104,-12),Vector2(-83,-12),Vector2(-66,-6),Vector2(-55,0),Vector2(0,0)]
var on_foot := false
var sprint := false
var pictures := false
var elapsed := 0.

func _hold(button:JoyButton,down:bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = PAD
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)

func _stamp_fare() -> float:
	return (scene.story.satiety-scene.story.appetite_clock)/scene.story.Meals.POINT

# The return from the stables ends on a busy crossing. A pedestrian
# can take away some of Honey's coasting distance after we let go.
# Finish that short gap at a trot before opening the map. Keep the same
# arrival test and include the extra steps in the trip and hunger totals.
func _approach_stag(goal:Vector2) -> Dictionary:
	var here := _feet()
	var distance := 0.
	var slow := 0
	print("STREET ALIGN ",here," to ",goal)
	for i in STUCK:
		if here.distance_to(goal)<=STAG_AIM or not scene.ride.mounted or scene.training.mine():
			break
		_steer(here.direction_to(goal).rotated(scene.orbit.yaw)*STAG_STICK)
		await _tick(1)
		var now := _feet()
		if scene.actor.velocity.length()<.08:
			slow += 1
		distance += here.distance_to(now)
		here = now
	_steer(Vector2.ZERO)
	await _tick(BRIDLE)
	return {metres=distance+here.distance_to(_feet()),slow=slow}

func _travel(lane:PackedVector2Array,title:String,fast:bool) -> bool:
	if not _test(lane.size()>1,"usable trail to "+title):
		return false
	var riding:bool = scene.ride.mounted
	var here := _feet()
	var distance := 0.
	var slow := 0
	var ticks := 0
	var last := Engine.get_physics_frames()
	var start := _stamp_fare()
	var peak := 0.
	if fast:
		_hold(BACK,true)
	for i in lane.size():
		var goal := lane[i]
		var reach := (BRAKE if i==lane.size()-1 else RIDE_CLOSE) if riding else WALK_CLOSE
		var best := here.distance_to(goal)
		var stalled := 0
		while here.distance_to(goal)>reach:
			_steer(here.direction_to(goal).rotated(scene.orbit.yaw))
			await _tick(1)
			var now := _feet()
			var speed:float = scene.actor.velocity.length()
			if speed<.08:
				slow += 1
			peak = maxf(peak,speed)
			distance += here.distance_to(now)
			here = now
			ticks += 1
			var gap := here.distance_to(goal)
			if gap<best-.03:
				best = gap
				stalled = 0
			else:
				stalled += 1
			if stalled>STUCK or ticks>TIDE_LIMIT or riding!=scene.ride.mounted or scene.training.mine():
				_steer(Vector2.ZERO)
				_hold(BACK,false)
				for index in scene.actor.get_slide_collision_count():
					var hit:KinematicCollision3D = scene.actor.get_slide_collision(index)
					print("CONTACT ",hit.get_collider().get_path()," position ",hit.get_position()," normal ",hit.get_normal())
				return _test(false,"%s at %s heading to %s after %.1f m, tick %d, next %s"%[title,here,goal,distance,ticks,lane.slice(i,i+6)])
	_steer(Vector2.ZERO)
	if fast:
		_hold(BACK,false)
	await _tick(BRIDLE if riding else MENU_TICKS)
	distance += here.distance_to(_feet())
	if riding and title=="Inn":
		var remaining := _feet().distance_to(lane[-1])
		if remaining>=RIDE_ARRIVAL and remaining<=BRAKE:
			var approach := await _approach_stag(lane[-1])
			distance += approach.metres
			slow += approach.slow
			if not _test(scene.ride.mounted and not scene.training.mine(),"finish at the Stag on horseback"):
				return false
	var seconds := (Engine.get_physics_frames()-last)/TICK_RATE
	var cost := start-_stamp_fare()
	var mode := "gallop" if riding else ("sprint" if fast else "walk")
	print("TRIP %s %s  %.2f m  %.3f s  peak %.2f  still %d ticks  %.4f -> %.4f  cost %.4f"%[title,mode,distance,seconds,peak,slow,start,_stamp_fare(),cost])
	if riding:
		var expected:float = seconds*scene.story.Meals.RIDE_RATE/scene.story.Meals.POINT
		_test(absf(cost-expected)<.01 and peak>14.,"measured gallop hunger follows elapsed time")
	elapsed += seconds
	return _test(_feet().distance_to(lane[-1])<(RIDE_ARRIVAL if riding else .55),"arrived at "+title+" "+str(_feet()))

func _bond() -> bool:
	for key in [BAG,PREV]:
		await _button(key)
	if not _test(scene.bag.tab==scene.bag.Tab.WHISTLE and "Orchard" in _focus(),"new whistle before seeing Nell or checking out"):
		return false
	await _picture("boarding")
	await _button(ACT)
	if not _test(not scene.bag.is_open() and scene.atlas.routes.label==STABLE,"mark Orchard Stables through the Item Box"):
		return false
	if not await _travel(scene.atlas.routes.path.duplicate(),STABLE,true):
		return false
	var bay:Vector3 = scene.town.stable.tie(scene.ride.Horse.NAMES.find(CLAIM))
	if not await _to(Vector2(bay.x,bay.z-STALL_GAP)):
		return false
	var purse:int = scene.story.coins
	await _button(ACT)
	await _button(ACT)
	await _picture("horse")
	if not _test("Confirm "+CLAIM in _focus() and "Free" in _focus(),"choose "+CLAIM+" for free at the rail"):
		return false
	await _button(BACK)
	await _button(BACK)
	if not _test(not scene.story.horse and scene.story.coins==purse and not scene.hud.panel.visible,"back to the horses without paying"):
		return false
	for key in [ACT,ACT,ACT]:
		await _button(key)
	await _tick(MENU_TICKS)
	if not _test(scene.story.horse==CLAIM and scene.story.coins==purse and scene.story.room_key==scene.lodge.KEY.CARRIED,"permanent choice with the room still mine"):
		return false
	await _button(ACT)
	await _tick(BRIDLE)
	if not _test(scene.ride.mounted,"mount Honey"):
		return false
	return await _travel(PackedVector2Array(RETURN_LANE),"Inn",true)

func _to_tideglass() -> bool:
	for key in [MAP,PREV,PREV,JOY_BUTTON_Y]:
		await _button(key)
	var atlas = scene.atlas
	for i in CITY_LIMIT:
		if atlas.selected>=0 and atlas.titles[atlas.selected]==TIDE:
			break
		await _button(DOWN)
	await _button(ACT)
	if not _test(atlas.visible and atlas.routes.label==TIDE,"mark Tideglass on the kingdom map"):
		return false
	var lane:PackedVector2Array = atlas.routes.path.duplicate()
	await _button(BACK)
	await _tick(MENU_TICKS)
	if not await _travel(lane,TIDE,sprint or not on_foot):
		return false
	if not on_foot:
		await _button(ACT)
		await _tick(BRIDLE)
		if not _test(not scene.ride.mounted and scene.ride.index>=0,"dismount in Lighthouse Square"):
			return false
		await _button(WHISTLE)
		await _tick(MENU_TICKS)
		if not _test(scene.ride.index<0 and scene.story.horse==CLAIM,"send Honey back to the stable"):
			return false
	return true

func _meal() -> bool:
	var s = scene.story
	for key in [MAP,SEARCH]:
		await _button(key)
	var atlas = scene.atlas
	if not _test(atlas.visible and "Harbour chowder" in atlas.food_note,"Find food previews the local chowder"):
		return false
	await _picture("tideglass_map")
	await _button(ACT)
	var lane:PackedVector2Array = atlas.routes.path.duplicate()
	await _button(BACK)
	if not await _travel(lane,"Lighthouse Kitchen",false):
		return false
	await _picture("lighthouse")
	await _button(ACT)
	if not _test(scene.hud.panel.visible and "Harbour chowder" in _focus(),"read the food sign and reach the right menu"):
		return false
	await _picture("chowder")
	var before := _stamp_fare()
	var carried:Dictionary = s.bag.duplicate()
	await _button(ACT)
	await _tick(MENU_TICKS)
	return _test(s.coins==s.START_COIN-s.Money.SILVER and s.bag==carried and absf(_stamp_fare()-minf(before+44.,100.))<.1,
			"one Silver and one bowl, carried goods "+str(s.bag))

func _picture(label:String) -> void:
	if not pictures:
		return
	await _tick(MENU_TICKS)
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	_test(image.save_png("user://"+label+".png")==OK,label+" at "+str(image.get_size()))

func _play(resume:bool) -> void:
	var args := OS.get_cmdline_user_args()
	pictures = "--pictures" in args
	on_foot = FOOT in args or FAST in args
	sprint = FAST in args
	await _solo(resume)
	if failures:
		return
	var s = scene.story
	if resume:
		var kitchen:Vector2 = scene.town.kitchens.pin(TIDE)
		_test(scene.outside and _feet().distance_to(kitchen)<.8 and s.coins==s.START_COIN-s.Money.SILVER and s.bag.get("biscuit")==1 and s.satiety>90*s.Meals.POINT,"Continue at Lighthouse Kitchen, one paid meal")
		_test(s.horse==CLAIM and scene.ride.index<0 and s.room_key==scene.lodge.KEY.CARRIED and not s.evening.pinned,"one stored horse and an unspent room")
		# Walk back to a clear patch in the square within summoning reach.
		if not await _travel(scene.atlas.routes.route(_feet(),scene.town.Layout.Region.TIDE),"square",false):
			return
		await _button(WHISTLE)
		await _tick(BRIDLE)
		_test(scene.ride.index>=0 and scene.ride.mount_name()==CLAIM,"call Honey in Tideglass after Continue")
		await _button(WHISTLE)
		await _tick(BRIDLE)
		_test(scene.ride.index<0 and s.horse==CLAIM,"recall after Continue")
		return
	if not _test(not scene.outside and not scene.orbit.assist_outdoors and int(scene.world_time.hour())==7 and s.arrival and s.bag.has("biscuit") and not s.evening.pinned,"start in Oak at seven, manual camera, optional story"):
		return
	_test(scene.hints.using_pad,"controller guide follows the confirming device")
	await _picture("morning")
	if not await _inn() or (not on_foot and not await _bond()) or not await _to_tideglass() or not await _meal():
		return
	for key in [PAUSE,DOWN,DOWN]:
		await _button(key)
	if not _test(_focus()=="Main menu","choose the solo save and return action"):
		return
	await _button(ACT)
	await _tick(FINISH_TICKS)
	_test(_returned() and "Continue Game" in _focus(),"saved at Lighthouse Kitchen")
