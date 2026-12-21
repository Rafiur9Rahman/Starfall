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
const Sites := K.Sites
const PASS := .78
const GRID_ORIGIN := Vector2i(K.EXTENT.position)
const ACCESS_CLEARANCE := 14.
const PASSAGE := 2.
const DETOUR_VERGE := 27
const FIELD_LIMIT := 446
const CROSS_FOOT := 84.
var _graph := AStar2D.new()
var _field := AStar2D.new()
var _valley := AStar2D.new()
var _by_point := {}
var _gates := []
# One byte per metre. Native multi-shape trunks publish their exact
# collision radius while being created, before any client streams the art.
var _blocked:Image = K.limits().duplicate()
var _side := {}
var _crossings := {}

func build(plan) -> void:
	# Ignore the detailed town and valley grids when searching a field.
	# The entrances themselves are available to a route at either end.
	for rect:Rect2 in [K.CAPITAL,K.NORTH_CHANNEL,Road.LAND]:
		_blocked.fill_rect(Rect2i(Vector2i(rect.position)-GRID_ORIGIN,Vector2i(rect.size)+Vector2i.ONE),Color.WHITE)
	for highway in K.HIGHWAYS:
		_connect(highway,_field)
	# These are spurs, never through roads. Stop at the warning stones.
	for site in range(Sites.VALLEY_COUNT,Sites.COUNT):
		var trail:Array = Sites.PATHS[site].slice(0,-1)
		if trail[-1]!=Sites.ENTRY[site]:
			trail.append(Sites.ENTRY[site])
		assert(_by_point.has(trail.front()))
		_connect(trail,_field)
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

func reserve_tree(p:Vector2,radius:float) -> void:
	reserve(Rect2(p,Vector2.ZERO).grow(radius+PASS))

func reserve(rect:Rect2) -> void:
	# Half a cell for a diagonal between two safe centres. Retain a
	# continuous footprint even at the edge of a streamed forest.
	var first := Vector2i((rect.position-Vector2.ONE*.5).ceil())
	var end := Vector2i((rect.end+Vector2.ONE*.5).floor())+Vector2i.ONE
	_blocked.fill_rect(Rect2i(first-GRID_ORIGIN,end-first),Color.WHITE)

func _clear(p:Vector2) -> bool:
	return K.outer(p) and K.open_ground(p) and _blocked.get_pixelv(Vector2i(p.round())-GRID_ORIGIN).r==0.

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
		var node := _field.get_closest_point(p)
		# From open country, climb straight back into the nearest meadow
		# instead of routing past Cinderstep or Crownmere to reach Suncrest.
		var edge := _verge(p)
		if edge.is_finite():
			var limit := p.distance_to(_graph.get_point_position(node))
			var shoulder := _valley.get_closest_point(edge)
			if p.distance_to(edge)<limit:
				_side[p] = edge
				return shoulder
		return node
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

func _verge(p:Vector2) -> Vector2:
	if p.y>Road.LANDING.y or p.y<Road.LIMIT or absf(p.x-Road.MOUTH.x)<Road.HALF_VALLEY:
		return Vector2.INF
	var x := Road.LAND.position.x if p.x<Road.MOUTH.x else Road.LAND.end.x
	return Vector2(x,clampf(p.y,Road.OPEN_NORTH+ACCESS_CLEARANCE,Road.OPEN_SOUTH-ACCESS_CLEARANCE)).round()

func _meadow(service,p:Vector2,edge:Vector2,anchor:Vector2) -> PackedVector2Array:
	var step := Vector2(PASSAGE*signf(edge.x-Road.MOUTH.x),0)
	var head := _cross_field(p,edge+step)
	if head.is_empty():
		return head
	var tail:PackedVector2Array = service.local_path(edge-step,anchor.round())
	if tail.is_empty():
		return tail
	_line(head,tail[0])
	_extend(head,tail)
	_line(head,anchor)
	return head

func _access(service, area:int, p:Vector2, anchor:Vector2) -> PackedVector2Array:
	if area==FAR:
		return _meadow(service,p,_side[p],anchor) if _side.has(p) else _cross_field(p,anchor)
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
	_side.clear()
	if a.distance_to(b)<CROSS_FOOT:
		var nearby := PackedVector2Array()
		if first==FAR and last==FAR:
			nearby = _cross_field(a,b)
		elif first+last==FAR+VALLEY and first!=last:
			var outside := a if first==FAR else b
			var edge := _verge(outside)
			if edge.is_finite():
				nearby = _meadow(service,outside,edge,b if first==FAR else a)
				if last==FAR:
					nearby.reverse()
		if not nearby.is_empty():
			return nearby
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
	# A free pin between camps must not cut across the guarded interior.
	var avoid:Array[Rect2] = []
	var extent := Rect2(p,anchor-p).abs().grow(1.)
	for site in range(Sites.VALLEY_COUNT,Sites.COUNT):
		var bounds:Rect2 = Sites.RANGE[site].grow(1.)
		if not bounds.has_point(p) and not bounds.has_point(anchor):
			avoid.append(bounds)
			if clear and extent.intersects(bounds):
				for at in steps:
					if bounds.has_point(at):
						clear = false
						break
	if clear:
		return steps
	# Keep metre cells even for a long approach. Sampling every fourth
	# metre can put a trunk between two apparently clear cells. Copy just
	# this rectangle from the pre-surveyed occupancy image.
	var source := Vector2i(p.round())
	var target := Vector2i(anchor.round())
	var window := Rect2i(source,Vector2i.ONE).expand(target)
	var bounds := Rect2i(GRID_ORIGIN,K.FIELD_SIZE)
	if maxf(window.size.x,window.size.y)>FIELD_LIMIT:
		var middle := nearest(p.lerp(anchor,.5))
		if not middle.is_finite():
			return PackedVector2Array()
		var front := _cross_field(p,middle)
		var back := _cross_field(middle,anchor)
		if front.is_empty() or back.is_empty():
			return PackedVector2Array()
		_extend(front,back)
		return front
	for margin:int in [DETOUR_VERGE,DETOUR_VERGE*4]:
		var region := window.grow(margin).intersection(bounds)
		var local := AStarGrid2D.new()
		local.region = region
		local.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		local.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		local.update()
		var mask := _blocked.get_region(Rect2i(region.position-GRID_ORIGIN,region.size)).get_data()
		var index := 0
		for y in range(region.position.y,region.end.y):
			for x in range(region.position.x,region.end.x):
				if mask[index]:
					local.set_point_solid(Vector2i(x,y))
				index += 1
		for guard in avoid:
			var pen := Rect2i(guard).intersection(region)
			if pen.has_area():
				local.fill_solid_region(pen)
		local.set_point_solid(source,false)
		local.set_point_solid(target,false)
		var walk := local.get_point_path(source,target)
		if not walk.is_empty():
			steps = PackedVector2Array([p])
			_extend(steps,walk)
			_line(steps,anchor)
			return steps
	return PackedVector2Array()
