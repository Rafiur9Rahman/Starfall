extends "res://room_3d/public_rooms_check.gd"
## Walk from the inside mat to each seat and back. Relocate between
## buildings only. Give the fixture just enough for one meal at every
## dining chair. No credit, quest, lodging, membership or second till.
const PLACES := 8
const CENTRE_AISLE := 0.
const SETTLE := 12
const TURN_MARGIN := .108
const TURN_SAMPLES := [-TURN_MARGIN,TURN_MARGIN]
const STRIDE := 1.47
const SLOW := .67
const WALK_TARGET := .073
const WALK_TICKS := 450

var dinners := 0
var pages := 0
var walked := 0.

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	room.save_path = temp_path
	add_child(room)
	await frames(SETTLE)
	room.setup_menu(false)
	room.party._resume()
	room.begin_solo()
	room.set_view_distance(0,false)
	room.lodge.check_out(room.story)
	room._travel(true,false)
	var selected := OS.get_cmdline_user_args()
	var addresses:Array = Sites.IDS.filter(func(id):return "--only" not in selected or id in selected)
	var meals := 0
	for id:String in addresses:
		if id in Sites.KITCHENS:
			meals += PLACES
	room.story.coins = BAR_FEE*meals
	for id:String in addresses:
		print("TOUR ",id,"  ",Engine.get_physics_frames())
		# A morning for each kitchen. Never roll the host clock back.
		if id in Sites.KITCHENS:
			if room.world_time.hour()>=DAY:
				room.world_time.day += 1
			room.world_time.seconds = DAY*Clock.HOUR_SECONDS
			room.refresh_weather()
		room.guild.place(room,room.story,true,Vector3.INF,false,id)
		await frames(SETTLE)
		for chair:Node3D in room.shops.chairs[id]:
			var label := "%s %s"%[id,chair.position]
			var ok := await _visit_seat(id,chair)
			verify(ok,"walk, sit and return · "+label)
			if not ok or errors:
				print("STOP ",label," at ",room.actor.position-Sites.origin(id)," prompt ",room.shops.target(room))
				break
		if errors:
			break
		room.guild.place(room,room.story,false,Vector3.INF,false,id)
	verify(not addresses.is_empty() and dinners==meals and dinners+pages==addresses.size()*PLACES,
		"every dining and reading place")
	verify(room.story.coins==0 and not room.story.order.member,"only the meals used the purse")
	print("TOUR ",dinners," meals ",pages," readings, %.1f m"%walked,"  ",Engine.get_physics_frames()," ticks")
	await finish_audio_check()
	print("SEAT TOUR failures: ",errors)
	get_tree().quit(int(errors>0))

func _visit_seat(id:String,chair:Node3D) -> bool:
	var start:Vector3 = room.actor.position
	var best := PackedVector3Array()
	for side:float in [-1.,1.]:
		var arm := chair.global_position+chair.global_basis.x*side*ARM
		if not _selectable(id,arm,chair):
			continue
		var lane := _lane(start,arm,chair.global_basis.x*side)
		if lane.is_empty():
			lane = _lane(start,arm,chair.global_basis.x*side,false)
		if not lane.is_empty() and (best.is_empty() or _length(lane)<_length(best)):
			best = lane
	if best.is_empty() or not await _follow(best):
		return false
	if room.shops.target(room)!="seat" or room.nearest_chair()!=chair:
		return false
	room.story.satiety = TARGET
	await pad(JOY_BUTTON_A)
	await frames(SEAT_TICKS)
	if room.occupied!=chair:
		return false
	var old:int = room.story.coins
	if id in Sites.KITCHENS:
		var server:Waiter = room.dining.staff[id]
		await ask(server)
		await pad(JOY_BUTTON_X)
		if not room.hud.panel.visible or room.story.coins!=old:
			return false
		await pad(JOY_BUTTON_A)
		var dish:String = Meals.MENU[id][0]
		await wait_for_food(server,dish)
		_bite_views(server)
		await _finish(server,dish)
		if room.occupied!=chair or room.story.coins!=old-BAR_FEE:
			return false
		dinners += 1
	else:
		var menu = room.party.menu
		await pad(JOY_BUTTON_X)
		if not menu.is_open() or menu._page!=menu.Page.ROADS or menu._road_page!=chair.get_meta(&"road_page"):
			return false
		await pad(JOY_BUTTON_B)
		if menu.is_open() or room.occupied!=chair or room.story.coins!=old:
			return false
		pages += 1
	await pad(JOY_BUTTON_A)
	await frames(SEAT_TICKS)
	if room.occupied or not room._free(room.actor.position):
		print("STOP occupied ",room.occupied," blocked ",not room._free(room.actor.position))
		return false
	if id in Sites.KITCHENS:
		var waiter:Waiter = room.dining.staff[id]
		for i in TICK_LIMIT:
			if _waiting_at_bar(waiter):
				break
			await frames(1)
		if not _waiting_at_bar(waiter):
			var worker := waiter.set_piece.staff
			print("STOP server ",waiter.state," speed ",waiter.speed," angle ",worker.rotation.y," walk ",worker._walk,
				" feet ",worker.position," home ",waiter.set_piece.home," step ",waiter.step," of ",waiter.trail)
			return false
	best.reverse()
	best[-1] = Sites.origin(id)+Doors.ENTRY
	return await _follow(best)

func _selectable(id:String,at:Vector3,seat:Node3D) -> bool:
	if not room._free(at):
		return false
	for other:Node3D in room.shops.chairs[id]:
		if other!=seat and at.distance_to(other.global_position)<ARM+TURN_MARGIN:
			return false
	return true

# Prefer an open aisle to cutting a corner. These are test inputs.
# No navigation mesh, extra physics nodes or game steering required.
func _lane(start:Vector3,end:Vector3,axis:Vector3,margin:=true) -> PackedVector3Array:
	var best := PackedVector3Array()
	for stride:float in TABLE_ENDS:
		var tip := end+axis*(stride-ARM)
		if not _both_ways(end,tip):
			continue
		for z:float in [tip.z,FRONT_AISLE,SIDE_AISLE,DESK_AISLE,STACKS,CENTRE_AISLE]:
			var corner := Vector3(start.x,0,z)
			var turn := Vector3(tip.x,0,z)
			var points := PackedVector3Array([start,corner,turn,tip,end])
			if not best.is_empty() and _length(points)>=_length(best):
				continue
			if _wide(start,corner,margin) and _wide(corner,turn,margin) and _wide(turn,tip,margin):
				best = points
	return best

func _wide(a:Vector3,b:Vector3,margin:bool) -> bool:
	if not _both_ways(a,b):
		return false
	if not margin:
		return true
	var across := a.direction_to(b).cross(Vector3.UP)
	for width:float in TURN_SAMPLES:
		var off := across*width
		if not _both_ways(a+off,b+off):
			return false
	return true

func _length(lane:PackedVector3Array) -> float:
	var amount := 0.
	for i in lane.size()-1:
		amount += lane[i].distance_to(lane[i+1])
	return amount

func _follow(lane:PackedVector3Array) -> bool:
	for point in lane:
		var start:Vector3 = room.actor.position
		if start.distance_to(point)<WALK_TARGET:
			continue
		for i in WALK_TICKS:
			var delta:Vector3 = point-room.actor.position
			if delta.length()<WALK_TARGET:
				break
			var speed := SLOW if delta.length()<STRIDE else 1.
			steer(Vector2(delta.x,delta.z).normalized().rotated(room.orbit.yaw)*speed)
			await frames(1)
		steer(Vector2.ZERO)
		await frames(SETTLE)
		if room.actor.position.distance_to(point)>WALK_TARGET*2.:
			print("STOP step ",point-Sites.origin(room.shop_id)," from ",start-Sites.origin(room.shop_id))
			return false
		walked += start.distance_to(room.actor.position)
	return true
