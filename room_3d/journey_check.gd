extends Node
const Clock := preload("res://room_3d/world_time.gd")
const Route := preload("res://room_3d/route_clock.gd")
const ROAD := "test_lane"
const WALK_MINUTES := 10.0
const WAKE := 90.0
const SLEEP := 120.0
var errors := 0

func verify(ok: bool, message: String) -> void:
	print("PASS " if ok else "FAIL ",message)
	if not ok:
		errors += 1

func _ready() -> void:
	var clock := Clock.new()
	# Set out in the evening so this route exercises the midnight boundary.
	clock.seconds = 17*Clock.HOUR_SECONDS
	var road := PackedVector3Array([Vector3.ZERO,Vector3(0,0,180),Vector3(720,0,180)])
	var route := Route.new()
	var start := clock.elapsed_seconds()
	var duration := WALK_MINUTES*60.*Clock.SPEED
	verify(route.begin(ROAD,road,start,duration),"start a ten minute walk")
	verify(route.position(start-30)==road[0],"wait at departure")
	clock.advance(120.)
	verify(route.position(clock.elapsed_seconds()).is_equal_approx(road[1]),"corner reached by length, not waypoint count")
	var archived := JSON.stringify([clock.snapshot(),route.snapshot()])
	var payload: Array = JSON.parse_string(archived)
	var late := Clock.new()
	var replay := Route.new()
	var fixture: Dictionary = payload[1]
	verify(late.restore(payload[0]) and replay.restore(ROAD,road,fixture),"restore a journey and clock")
	# No intermediate updates on the route. Only the world clock advances.
	late.advance(400.)
	var at := late.elapsed_seconds()
	verify(late.day==2 and replay.position(at).is_equal_approx(Vector3(600,0,180)),"unobserved across midnight")
	var observers := PackedVector3Array([road[0],road[-1]])
	verify(not Route.near_any(replay.position(at),observers,false,WAKE,SLEEP),"outside both players' active areas")
	verify(Route.near_any(replay.position(at),observers,true,WAKE,SLEEP),"wider sleep boundary prevents flicker")
	late.advance(20.)
	at = late.elapsed_seconds()
	verify(Route.near_any(replay.position(at),observers,false,WAKE,SLEEP),"waiting friend sees her approach one minute early")
	verify(not Route.near_any(replay.position(at),PackedVector3Array([road[0]]),false,WAKE,SLEEP),"host back home need not render her")
	verify(replay.position(at).distance_to(road[-1])==WAKE and replay.position(at)==route.position(at),"one location for both players")
	late.advance(60.)
	verify(is_equal_approx(late.elapsed_seconds(),route.arrival()) and replay.position(late.elapsed_seconds())==road[-1],"arrives on time")
	verify(replay.position(late.elapsed_seconds()+Clock.DAY_SECONDS)==road[-1],"no stranded walker after skipped day")
	var detour := Route.new()
	var rest := 45.*Clock.SPEED
	verify(detour.begin(ROAD,road,start,duration,.2,rest),"optional host-chosen delay")
	var midway := start+duration*.2+rest*.5
	verify(detour.position(midway)==road[1],"hold at recorded stop")
	var copy := Route.new()
	verify(copy.restore(ROAD,road,detour.snapshot()) and copy.arrival()==detour.arrival(),"save never rerolls the delay")
	verify(copy.resume(midway,180.,rest*.5) and copy.arrival()==detour.arrival(),"honour only remaining delay")
	verify(copy.resume(midway+rest,240.) and copy.position(midway+rest)==Vector3(60,0,180),"resume from actual visible position")
	verify(copy.arrival()==midway+rest+duration*660./900.,"one event only")
	var lane := Route.Survey.new(ROAD,road)
	var parallel := Route.new()
	verify(parallel.depart(lane,start,duration) and replay.load_trip(lane,route.snapshot()),
			"shared atlas accepts two clocks on one road")
	road[1] = Vector3.UP
	parallel.resume(start+60.,30.)
	verify(replay.position(start+120.*Clock.SPEED).is_equal_approx(Vector3(0,0,180)) and parallel.position(start+60.).is_equal_approx(Vector3(0,0,30)),
			"source edits and delays cannot change a neighbour's distance or timing")
	road[1] = Vector3(0,0,180)
	fixture.wait = -1
	verify(not replay.restore(ROAD,road,fixture) and replay.position(start)==road[0],"reject invalid delay without damaging route")
	verify(not replay.begin(ROAD,PackedVector3Array([Vector3.ZERO,Vector3.ZERO]),0,1),"reject a zero-length road")
	verify(not replay.restore("wrong_road",road,route.snapshot()),"do not interpolate on a different road")
	print("JOURNEY failures: ",errors)
	get_tree().quit(int(errors>0))
