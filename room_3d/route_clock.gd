extends RefCounted
## A host-owned journey has no Node, per-frame timer or global random stream.
## Routes live in the atlas. One small record per traveller stores progress.
## Time is in shared game seconds. Distances are metres along the road.
const VERSION := 1
const FIELDS := ["version","route","depart","duration","from_m","stop_m","wait"]
const MAX_ROUTE_ID := 64
const MIN_STEP := .001
var _points := PackedVector3Array()
var _lengths := PackedFloat64Array()
var _state := {}
var length := 0.0

# The atlas owns one immutable distance table in each direction. Packed
# arrays are shared by reference. Each journey owns only its own timer.
class Survey:
	var route:String
	var points:PackedVector3Array
	var distances := PackedFloat64Array([0.])
	var length := 0.

	func _init(id:String,waypoints:PackedVector3Array) -> void:
		if id.is_empty() or id.length()>MAX_ROUTE_ID or waypoints.size()<2:
			return
		for i in range(1,waypoints.size()):
			var step := waypoints[i-1].distance_to(waypoints[i])
			if not is_finite(step) or step<MIN_STEP:
				return
			distances.append(distances[-1]+step)
		route = id
		points = waypoints.duplicate()
		length = distances[-1]

func begin(id: String, points: PackedVector3Array, at: float, duration: float,
		stop_fraction := .5, wait := 0.0) -> bool:
	return depart(Survey.new(id,points),at,duration,stop_fraction,wait)

func depart(road:Survey,at:float,duration:float,stop_fraction:=.5,wait:=0.) -> bool:
	if not is_finite(stop_fraction) or stop_fraction < 0 or stop_fraction > 1:
		return false
	return load_trip(road,{version=VERSION,route=road.route,depart=at,duration=duration,
			from_m=0.0,stop_m=road.length*stop_fraction,wait=wait})

func snapshot() -> Dictionary:
	return _state.duplicate()

func restore(id: String, points: PackedVector3Array, data: Dictionary) -> bool:
	return load_trip(Survey.new(id,points),data)

func load_trip(road:Survey,data:Dictionary) -> bool:
	if road.length<=0. or not data.has_all(FIELDS) or data.size()!=FIELDS.size():
		return false
	if data.version!=VERSION or data.route!=road.route:
		return false
	for key in ["depart","duration","from_m","stop_m","wait"]:
		var value = data[key]
		if not (value is float or value is int) or not is_finite(value) or value<0:
			return false
	if data.duration<=0 or data.from_m>road.length or data.stop_m>road.length or not is_finite(data.depart+data.duration+data.wait):
		return false
	_points = road.points
	_lengths = road.distances
	length = road.length
	_state = data.duplicate()
	return true

func arrival() -> float:
	return _state.depart+_state.duration*(1.0-_state.from_m/length)+_state.wait

func _stop_time() -> float:
	return _state.depart+maxf(0,_state.stop_m-_state.from_m)*_state.duration/length

func speed() -> float:
	return length/_state.duration

func wait_left(now:float) -> float:
	return clampf(_stop_time()+_state.wait-now,0.,_state.wait)

func stopped(now:float) -> bool:
	return _state.wait>0 and now>=_stop_time() and now<_stop_time()+_state.wait

func metres(now: float) -> float:
	var moving := maxf(0,now-_state.depart)-clampf(now-_stop_time(),0,_state.wait)
	return minf(length,_state.from_m+moving*length/_state.duration)

# Index of the next waypoint on the original route. A nearby observer
# should never cause a walker to backtrack to the nearest grid cell.
func next_index(now: float) -> int:
	return clampi(_lengths.bsearch(metres(now),false),1,_lengths.size()-1)

func position_at(distance: float) -> Vector3:
	var m := clampf(distance,0,length)
	var i := clampi(_lengths.bsearch(m),1,_points.size()-1)
	return _points[i-1].lerp(_points[i],inverse_lerp(_lengths[i-1],_lengths[i],m))

func position(now: float) -> Vector3:
	return position_at(metres(now))

# When the final observer leaves, carry the actual walker position forward.
# If the stop has already happened, do not repeat it after unloading.
func resume(now: float, walked: float, remaining_wait := 0.0) -> bool:
	if not is_finite(now) or now<_state.depart or not is_finite(walked) or walked<0 or walked>length:
		return false
	if not is_finite(remaining_wait) or remaining_wait<0 or remaining_wait>_state.wait:
		return false
	if walked>=_state.stop_m-MIN_STEP:
		_state.wait = remaining_wait
	_state.from_m = walked
	_state.depart = now
	return true

# The union of nearby players determines simulation. A client's graphics
# setting can never suspend a walker another player is looking at.
static func near_any(point: Vector3, observers: PackedVector3Array, active: bool,
		wake_metres: float, sleep_metres: float) -> bool:
	var radius := maxf(sleep_metres,wake_metres) if active else wake_metres
	for p in observers:
		if p.distance_squared_to(point) <= radius*radius:
			return true
	return false
