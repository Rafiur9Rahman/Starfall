extends "res://room_3d/check.gd"
## Replay the host's tray walk against real furniture and a visitor.
## Keep orders, billing, the animation and the real-time player route
## in the dining, publicrooms and Halls party checks.
const Waiter := preload("res://room_3d/waiter.gd")
const Meals := Waiter.Meals
const SAMPLES := [.09,.21,.36,.50,.64,.79,.91]
const DT := 1./60.
const SHORT_LEG := .1
const START_CLEAR := .85
const MOVE_AWAY := 25.
const LEAVE_AFTER := .35
const WALK_LIMIT := 1750
const NEAR_TURN := .74
const PAST_TURN := .53
const TOLERANCE := .0001
enum Cancel { NEVER, BEFORE, AT_TURN, AFTER }
var waits := 0
var detours := 0
var cancelled := 0
var trials := 0
var longest := 0.

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	room.save_path = "user://aisles.json"
	add_child(room)
	await frames(SETTLE_TICKS)
	room.outside = false
	for id:String in Meals.Branch.KITCHENS:
		room.shop_id = id
		room.dining.enter(room)
		var server:Waiter = room.dining.staff[id]
		var before := Vector3i(waits,detours,cancelled)
		for chair:Node3D in server.chairs:
			var result := _chair(server,chair)
			verify(result.is_empty(),"serve and return · %s %s %s"%[id,chair.position,result])
		var counts := Vector3i(waits,detours,cancelled)-before
		verify(counts.x>0 and counts.y>0 and counts.z>0,"%s waited %d · stepped aside %d · cancelled mid-turn %d"%[
			id,counts.x,counts.y,counts.z])
	print("Longest table to bar · %.2f m · %.2f s until the first bite"%[longest,2.*longest/Waiter.WALK+Waiter.PREP])
	print("AISLES ",trials," trials, ",waits," waits, ",detours," detours, ",cancelled," cancellations")
	await finish_audio_check()
	print("AISLES failures: ",errors)
	get_tree().quit(int(errors>0))

func _length(path:PackedVector3Array) -> float:
	var total := 0.
	for i in range(1,path.size()):
		total += path[i].distance_to(path[i-1])
	return total

func _chair(server:Waiter,chair:Node3D) -> String:
	var path := server.route(chair)
	var aisle:PackedVector3Array = chair.get_meta(&"aisle")
	var walked := _length(path)
	var marked := _length(aisle)
	if path[0]!=aisle[0] or path[-1]!=aisle[-1] or walked>marked+TOLERANCE:
		return "changed endpoint or longer than marked aisle"
	longest = maxf(longest,walked)
	print("TRAY %s %d %.2f m to %.2f m · %.2f s"%[
		server.site,server.chairs.find(chair)+1,marked,walked,2.*walked/Waiter.WALK+Waiter.PREP])
	for i in range(1,path.size()):
		if path[i].distance_to(path[i-1])<SHORT_LEG:
			continue
		for f:float in SAMPLES:
			var visitor := path[i-1].lerp(path[i],f)
			if visitor.distance_to(path[0])<START_CLEAR:
				continue
			for stop:Cancel in Cancel.values():
				var error := _walk(server,chair,visitor,stop)
				if error:
					return "leg %d · %.2f · %s · %s"%[i,f,Cancel.keys()[stop],error]
	return "" if server.route(chair)==path else "visitor changed the aisle"

func _walk(server:Waiter,chair:Node3D,visitor:Vector3,stop:Cancel) -> String:
	trials += 1
	var kitchen := server.set_piece
	var lane := kitchen.lane
	var staff := kitchen.staff
	var clearance:float = lane.RADIUS+room.FOOT_RADIUS
	room.actor.global_position = kitchen.root.to_global(visitor)
	staff.position = kitchen.home
	server.visits[chair] = {order=Meals.MENU[server.site][0]}
	server._send(chair,Waiter.Phase.BRING)
	var still := 0.
	var cleared := false
	var bypass := Vector3.INF
	for tick in WALK_LIMIT:
		var from := staff.position
		var done := server._walk(DT)
		var next := staff.position
		if next.distance_to(from)>Waiter.WALK*DT+TOLERANCE:
			return "skipped a step"
		if not cleared and next.distance_to(visitor)<clearance-TOLERANCE:
			return "walked into visitor"
		if next.is_equal_approx(from):
			still += DT
			if not cleared and still>LEAVE_AFTER:
				cleared = true
				waits += 1
				room.actor.position += Vector3.LEFT*MOVE_AWAY
		else:
			still = 0.
			var start := Transform3D(Basis.IDENTITY,kitchen.root.to_global(from))
			if lane.blocker.test_move(start,next-from):
				return "walked into furniture at "+str(next)
		if done:
			if server.state==Waiter.Phase.RETURN:
				return "" if next.is_equal_approx(kitchen.home) else "missed home"
			server.forget(chair)
		if server.state==Waiter.Phase.RETURN:
			continue
		if bypass==Vector3.INF and lane.detour.is_finite():
			detours += 1
			bypass = lane.detour
		if bypass.is_finite() and _cancel(stop,next.distance_to(bypass),lane.detour.is_finite()):
			server.forget(chair)
			cancelled += 1
	return "never returned"

func _cancel(stop:Cancel,gap:float,turning:bool) -> bool:
	match stop:
		Cancel.BEFORE: return gap<NEAR_TURN
		Cancel.AT_TURN: return not turning
		Cancel.AFTER: return not turning and gap>PAST_TURN
	return false
