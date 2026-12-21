extends RefCounted
## The two detailed grids end at the gates. A sparse, bidirectional
## network follows the actual bends outside. No full-world search grid.
const K := preload("res://room_3d/kingdom.gd")
const Road := K.Road
const SPAN := 4.
const PIN_RADIUS := 24.
const STEP := 1.
const NORTH := Road.MOUTH+Vector2.DOWN
const GATES := [K.WEST+Vector2.RIGHT,K.EAST+Vector2.LEFT,K.PORT+Vector2.UP,NORTH]
const START := 0
const FAR := 1
const VALLEY := 2
const CAPITAL := 3
const REST := 8.
var _graph := AStar2D.new()
var _field := AStar2D.new()
var _valley := AStar2D.new()
var _by_point := {}
var _gates := []
var _obstacles := {}
var _crossings := {}

func build(plan) -> void:
	for highway in K.HIGHWAYS:
		_connect(highway,_field)
	for lane:PackedVector2Array in plan.suncrest.paths:
		_connect(Array(lane),_valley)
	for i in GATES.size():
		var point:Vector2 = GATES[i]
		var gate := _id(point)
		_graph.connect_points(gate,_id(K.ENTRIES[i] if i<3 else Road.MOUTH))
		for neighbour in _gates:
			_graph.connect_points(gate,neighbour)
		_gates.append(gate)

func _id(p:Vector2) -> int:
	if not _by_point.has(p):
		var i := _by_point.size()+1
		_graph.add_point(i,p)
		_by_point[p] = i
	return _by_point[p]

func _connect(nodes:Array, index:AStar2D) -> void:
	var last := _id(nodes[0])
	index.add_point(last,nodes[0])
	for i in range(1,nodes.size()):
		var a:Vector2 = nodes[i-1]
		var b:Vector2 = nodes[i]
		var count := ceili(a.distance_to(b)/SPAN)
		for j in range(1,count+1):
			var p := b if j==count else a.lerp(b,float(j)/count)
			var at := _id(p)
			index.add_point(at,p)
			_graph.connect_points(last,at)
			last = at

func reserve(rect:Rect2) -> void:
	# Local obstacle index for free pins at the six approaches.
	for y in range(floori(rect.position.y),ceili(rect.end.y)+1):
		for x in range(floori(rect.position.x),ceili(rect.end.x)+1):
			_obstacles[Vector2i(x,y)] = true

func _clear(p:Vector2) -> bool:
	return K.outer(p) and K.open_ground(p) and not _obstacles.has(Vector2i(p.round()))

func nearest(at:Vector2) -> Vector2:
	if _clear(at):
		return at
	var best := Vector2.INF
	var square := PIN_RADIUS*PIN_RADIUS
	for ring in range(1,int(PIN_RADIUS)+1):
		if ring*ring>square:
			break
		for i in range(-ring,ring):
			for delta in [Vector2(i,-ring),Vector2(-i,ring),Vector2(-ring,-i),Vector2(ring,i)]:
				var p:Vector2 = at+delta
				var d := at.distance_squared_to(p)
				if d<square and _clear(p):
					best = p
					square = d
	return best

func _area(p:Vector2) -> int:
	if K.outer(p):
		return FAR
	return VALLEY if p.y<=Road.MOUTH.y else CAPITAL

func _attachment(p:Vector2, area:int) -> int:
	if area==FAR:
		return _field.get_closest_point(p)
	if area==VALLEY:
		return _valley.get_closest_point(p)
	# The entry cost picks the most convenient city gate. After selection
	# the exact street route replaces the estimate, including both bridges.
	_graph.add_point(START,p)
	for gate in _gates:
		_graph.connect_points(START,gate)
	return START

func _extend(steps:PackedVector2Array, segment:PackedVector2Array) -> void:
	if not steps.is_empty() and steps[-1]==segment[0]:
		steps.append_array(segment.slice(1))
	else:
		steps.append_array(segment)

func _line(steps:PackedVector2Array, b:Vector2) -> void:
	if steps.is_empty():
		steps.append(b)
		return
	var a := steps[-1]
	var count := ceili(a.distance_to(b)/STEP)
	for j in range(1,count+1):
		steps.append(b if j==count else a.lerp(b,float(j)/count))

func _across(service, a:Vector2,b:Vector2) -> PackedVector2Array:
	var key := Vector4(a.x,a.y,b.x,b.y)
	if not _crossings.has(key):
		_crossings[key] = service.local_path(a,b)
	return _crossings[key]

func _access(service, area:int, p:Vector2, anchor:Vector2) -> PackedVector2Array:
	if area==FAR:
		return _cross_field(p,anchor)
	var path:PackedVector2Array = service.local_path(p,anchor.round())
	if not path.is_empty():
		_line(path,anchor)
	return path

func route(service, a:Vector2, b:Vector2) -> PackedVector2Array:
	var first := _area(a)
	var last := _area(b)
	if first==CAPITAL and last==CAPITAL:
		return service.local_path(a,b)
	if first==VALLEY and last==VALLEY and a.distance_to(b)<92.:
		return service.local_path(a,b)
	if first==FAR and last==FAR and a.distance_to(b)<REST*2.:
		return _cross_field(a,b)
	var s := _attachment(a,first)
	var t := _attachment(b,last)
	var nodes := _graph.get_id_path(s,t)
	if _graph.has_point(START):
		_graph.remove_point(START)
	if nodes.is_empty():
		return PackedVector2Array()
	var lo := 1 if s==START else 0
	var hi := nodes.size()-2 if t==START else nodes.size()-1
	var path := _access(service,first,a,_graph.get_point_position(nodes[lo]))
	if path.is_empty():
		return path
	for i in range(lo+1,hi+1):
		var point := _graph.get_point_position(nodes[i])
		if nodes[i] in _gates and nodes[i-1] in _gates:
			var cross := _across(service,path[-1],point)
			if cross.is_empty():
				return cross
			_extend(path,cross)
		else:
			_line(path,point)
	var tail := _access(service,last,b,path[-1])
	if tail.is_empty():
		return tail
	tail.reverse()
	_extend(path,tail)
	return path

func _cross_field(p:Vector2, anchor:Vector2) -> PackedVector2Array:
	var steps := PackedVector2Array([p])
	_line(steps,anchor)
	var clear := true
	for i in range(1,steps.size()-1):
		if not _clear(steps[i]):
			clear = false
			break
	if clear:
		return steps
	# If a lake, cottage or tree cuts the line, survey only this approach.
	# Stride grows for remote pins, keeping a bounded working set.
	const BORDER := 33.
	const CELLS := 120.
	var stride := maxf(1.,ceilf(p.distance_to(anchor)/CELLS))
	var area := Rect2(p,anchor-p).abs().grow(BORDER)
	var base := Vector2i((area.position/stride).floor())
	var end := Vector2i((area.end/stride).ceil())
	var local := AStarGrid2D.new()
	local.region = Rect2i(base,end-base)
	local.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	local.cell_size = Vector2.ONE*stride
	local.update()
	for x in range(base.x,end.x):
		for y in range(base.y,end.y):
			if not _clear(Vector2(x,y)*stride):
				local.set_point_solid(Vector2i(x,y))
	var source := Vector2i((p/stride).round())
	var target := Vector2i((anchor/stride).round())
	local.set_point_solid(source,false)
	local.set_point_solid(target,false)
	var walk := local.get_point_path(source,target)
	if walk.is_empty():
		return walk
	steps = PackedVector2Array([p])
	for q in walk:
		_line(steps,q)
	_line(steps,anchor)
	return steps
