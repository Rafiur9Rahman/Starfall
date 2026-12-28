extends RefCounted
## Local directions for a walker. Rasterise once at startup from the
## real street colliders (including planters and trees) and the same road
## survey as the renderer. The map is not an authority on player movement.
const Layout := preload("res://room_3d/town_layout.gd")
const Ground := preload("res://room_3d/town_ground.gd")
const AREA := Rect2i(int(Layout.WEST)+1,int(Layout.NORTH)+1,
	int(Layout.EAST-Layout.WEST)-1,int(Layout.SOUTH-Layout.NORTH)-1)
const Road := Layout.Suncrest
# Two bounded grids share exactly one clear cell on the capital side.
# Do not rasterise hundreds of metres of fictitious sea or unbuilt towns.
const LINK := Vector2i(Road.MOUTH)+Vector2i.DOWN
const VALLEY := Rect2i(int(Road.LAND.position.x)+1,int(Road.LIMIT)+1,
	int(Road.LAND.size.x)-1,LINK.y-int(Road.LIMIT))
const FOOT_ROOM := .69
const Sites := preload("res://room_3d/wild_sites.gd")
const TERRITORY_COST := 50. # Can enter on request, never a shortcut.
const OFF_ROAD := 3.8
const THRESHOLD_COST := 6.0
const DOOR_RUN := 4
const DOOR_SIDES := 1
const COUNTER_CLEARANCE := 1.35
const RELOCATE := 24
const UPDATE_DISTANCE := .33
const REJOIN_DISTANCE := 2.15
const ARRIVE := 1.8
const SERVICE_REACH := .25
# Exact picking spots sit just inside the deliberately conservative
# forest mask. Keep the through road clear of every trunk. Only the
# requested destination gets this short final approach from the verge.
var picking := {}
const LOOK_AHEAD := 4
const AHEAD_SAMPLES := 15
const STONE := .49
const DOT_HEIGHT := .115
const DOT_COUNT := 9
const DOT_SPACE := 1.45
const DOT_RISE := .015
var grid: AStarGrid2D
var road_grid: AStarGrid2D
var regions := preload("res://room_3d/world_paths.gd").new()
var goal := Vector2.INF
var label := ""
var path := PackedVector2Array()
var _last := Vector2.INF
var _cursor := 0
var _markers: MultiMeshInstance3D
var _travelled := PackedFloat32Array()
var meters := 0.0
var _next := Vector2.INF
var _arrival := ""
var _reach := ARRIVE

static func flat(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)

func _grid(area: Rect2i) -> AStarGrid2D:
	var result := AStarGrid2D.new()
	result.region = area
	result.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	result.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	result.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	result.update()
	return result

func build(town) -> void:
	if grid:
		return
	grid = _grid(AREA)
	var mask: Image = town.sound._mask
	var plan: Layout = town.layout
	for x in range(AREA.position.x,AREA.end.x):
		var top := floori(town.meadow._bank(plan.north_bank,x)-FOOT_ROOM)
		var bottom := ceili(town.meadow._bank(plan.south_bank,x)+FOOT_ROOM)
		var bridge := false
		for mid in Layout.BRIDGE_X:
			if absf(x-mid)<Layout.BRIDGE_WIDTH*.5-FOOT_ROOM:
				bridge = true
		for z in range(AREA.position.y,AREA.end.y):
			var cell := Vector2i(x,z)
			if z>top and z<bottom:
				if not bridge:
					grid.set_point_solid(cell)
				continue
			if not Layout.CENTRE.has_point(Vector2(cell)):
				var uv := (cell-Vector2i(Layout.WEST,Layout.NORTH))*Ground.TEXELS_PER_METRE
				if mask.get_pixelv(uv).r<STONE:
					grid.set_point_weight_scale(cell,OFF_ROAD)
	_obstacles(town,grid)
	# Mara's solid body now moves to shelter. Always route around her
	# usual pitch instead of baking her current position into the grid.
	_mark(grid,town.bakery.block.get_child(0),flat(town.MARA))
	# Give arrivals room to step clear before anyone crosses the lane.
	# A destination at the door itself is still reachable from either side.
	_reserve_approach(flat(town.DOOR),Vector2.DOWN)
	for id in town.Shops.DOORS:
		_reserve_approach(flat(town.Shops.DOORS[id]),flat(town.Shops.landing(id)).normalized())
	# The turn from the shell bank to Ink & Quill used to cross Toma's
	# standing spot. Prefer the open side of the mat even before his shift.
	prefer_clear_lane(flat(town.TOMA))
	# Prepare both small walking grids together while the town loads.
	# A first waypoint outside the gate then needs only a path search.
	_build_road(town)
	regions.build(plan)
	# Snap to the open approach, then keep the actual latch as the final
	# step. A metre grid alone can stop beyond reach of the handle.
	for id:String in town.Shops.Branch.IDS:
		var branch = town.Shops.Branch
		picking[branch.step(id)] = branch.step(id)+branch.facing(id)*FOOT_ROOM
	_place_markers(town)

func _obstacles(town, map: AStarGrid2D) -> void:
	# Never walk through a hollow facade to get to the road on the other side.
	for block: Rect2 in town.layout.buildings:
		var rect := block.grow(FOOT_ROOM)
		var start := Vector2i(rect.position.ceil())
		var stop := Vector2i(rect.end.floor())+Vector2i.ONE
		var clipped := Rect2i(start,stop-start).intersection(map.region)
		if clipped.has_area():
			map.fill_solid_region(clipped)
	for node in town.find_children("*","StaticBody3D",true,false):
		var body := node as StaticBody3D
		if body.collision_layer&town.STREET==0 or body.has_meta(&"mobile"):
			continue
		for child in body.get_children():
			if child is CollisionShape3D and not child.disabled:
				_mark(map,child)

func _map(point: Vector2) -> AStarGrid2D:
	return grid if point.y>Layout.NORTH else road_grid

func _build_road(town) -> void:
	road_grid = _grid(VALLEY)
	for x in range(VALLEY.position.x,VALLEY.end.x):
		for z in range(VALLEY.position.y,VALLEY.end.y):
			var cell := Vector2i(x,z)
			if z>=Road.LANDING.y:
				if absf(x-Road.MOUTH.x)>Road.HALF_DECK-FOOT_ROOM:
					road_grid.set_point_solid(cell)
			else:
				var path_weight: float = town.valley.weight(Vector2(cell))
				if path_weight<.15:
					road_grid.set_point_weight_scale(cell,OFF_ROAD)
				elif path_weight<.55:
					road_grid.set_point_weight_scale(cell,1.25)
	for site in Sites.VALLEY_COUNT:
		var territory:Rect2 = Sites.RANGE[site]
		for x in range(int(territory.position.x)-1,int(territory.end.x)+2):
			for z in range(int(territory.position.y)-1,int(territory.end.y)+2):
				road_grid.set_point_weight_scale(Vector2i(x,z),TERRITORY_COST)
	_obstacles(town,road_grid)

func prefer_clear_lane(at:Vector2) -> void:
	# Keep through traffic clear of a resident's usual pitch. A direct
	# pin on them should still work, even in a narrow lane.
	var map := _map(at)
	var low := Vector2i((at-Vector2.ONE*COUNTER_CLEARANCE).ceil())
	var high := Vector2i((at+Vector2.ONE*COUNTER_CLEARANCE).floor())
	for x in range(low.x,high.x+1):
		for z in range(low.y,high.y+1):
			var cell := Vector2i(x,z)
			if map.is_in_boundsv(cell) and Vector2(cell).distance_to(at)<COUNTER_CLEARANCE:
				map.set_point_weight_scale(cell,maxf(THRESHOLD_COST,map.get_point_weight_scale(cell)))

func _reserve_approach(door: Vector2, toward: Vector2) -> void:
	for z in range(1,DOOR_RUN+1):
		for x in range(-DOOR_SIDES,DOOR_SIDES+1):
			var cell := Vector2i((door+toward*z+toward.orthogonal()*x).round())
			if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):
				grid.set_point_weight_scale(cell,THRESHOLD_COST)

func _mark(map: AStarGrid2D, collider: CollisionShape3D, anchor := Vector2.INF) -> void:
	var shape := collider.shape
	var transform := collider.global_transform
	var at := anchor if anchor.is_finite() else flat(transform.origin)
	var axis := flat(transform.basis.x).normalized()
	var extent := Vector2.ZERO
	var radius := 0.0
	if shape is BoxShape3D:
		extent = flat(shape.size)*.5*flat(transform.basis.get_scale()).abs()+Vector2.ONE*FOOT_ROOM
	elif shape is CylinderShape3D or shape is CapsuleShape3D:
		radius = shape.radius*transform.basis.x.length()+FOOT_ROOM
		extent = Vector2.ONE*radius
	else:
		return
	var bounds := axis.abs()*extent.x+axis.orthogonal().abs()*extent.y
	if Layout.Region.outer(at):
		if map==grid:
			regions.reserve(Rect2(at-bounds,bounds*2.))
		return
	var low := Vector2i((at-bounds).floor()).max(map.region.position)
	var high := Vector2i((at+bounds).ceil()).min(map.region.end-Vector2i.ONE)
	for x in range(low.x,high.x+1):
		for y in range(low.y,high.y+1):
			var d := Vector2(x,y)-at
			if radius>0:
				if d.length_squared()<=radius*radius:
					map.set_point_solid(Vector2i(x,y))
			elif absf(d.dot(axis))<=extent.x and absf(d.dot(axis.orthogonal()))<=extent.y:
				map.set_point_solid(Vector2i(x,y))

func nearest(point: Vector2) -> Vector2:
	if not point.is_finite():
		return Vector2.INF
	if Layout.Region.outer(point):
		return regions.nearest(point)
	var map := _map(point)
	var cell := Vector2i(point.round()).clamp(map.region.position,map.region.end-Vector2i.ONE)
	if point.distance_to(Vector2(cell))>RELOCATE:
		return Vector2.INF
	if not map.is_point_solid(cell):
		return Vector2(cell)
	# A click on a roof or river should return the closest reachable spot,
	# never a mark inside the wall. Named places already use the front mat.
	var best := Vector2.INF
	var score := INF
	for r in range(1,RELOCATE+1):
		if r-.71>score:
			break
		for i in range(-r,r):
			for d: Vector2i in [Vector2i(i,-r),Vector2i(r,i),Vector2i(-i,r),Vector2i(-r,-i)]:
				var p := cell+d
				if map.region.has_point(p) and not map.is_point_solid(p):
					var dist := point.distance_to(Vector2(p))
					if dist<score:
						best = Vector2(p)
						score = dist
	return best

func route(a: Vector2, b: Vector2) -> PackedVector2Array:
	var start := nearest(a)
	var end := nearest(picking.get(b,b))
	if not start.is_finite() or not end.is_finite():
		return PackedVector2Array()
	var steps := regions.route(self,start,end)
	if picking.has(b) and not steps.is_empty():
		regions._line(steps,b)
	return steps

func local_path(a:Vector2, b:Vector2) -> PackedVector2Array:
	var start := nearest(a)
	var end := nearest(b)
	if not start.is_finite() or not end.is_finite():
		return PackedVector2Array()
	var from := _map(start)
	var to := _map(end)
	if from==to:
		return from.get_point_path(Vector2i(start),Vector2i(end))
	var before := from.get_point_path(Vector2i(start),LINK)
	var after := to.get_point_path(LINK,Vector2i(end))
	if before.is_empty() or after.is_empty():
		return PackedVector2Array()
	before.append_array(after.slice(1))
	return before

func set_pin(from: Vector2, point: Vector2, title: String, precise := false) -> bool:
	var steps := route(from,point)
	if steps.is_empty():
		return false
	goal = steps[-1]
	# A counter or tree needs a closer approach than a town or district.
	_reach = SERVICE_REACH if precise or picking.has(goal) else ARRIVE
	label = title
	_arrival = ""
	_start(steps)
	_last = Vector2.INF
	return true

func _start(steps: PackedVector2Array) -> void:
	path = steps
	_cursor = 0
	_travelled.resize(steps.size())
	_travelled[0] = 0.0
	for i in range(1,steps.size()):
		_travelled[i] = _travelled[i-1]+_step_length(i)
	meters = _travelled[-1]
	_next = path[mini(path.size()-1,LOOK_AHEAD)]

# The sparse survey retains each bend. Measure along the road surface.
func _step_length(i: int) -> float:
	if Layout.Region.outer(path[i]) or Layout.Region.outer(path[i-1]):
		return Vector3(path[i].x,Layout.Region.height(path[i]),path[i].y).distance_to(
				Vector3(path[i-1].x,Layout.Region.height(path[i-1]),path[i-1].y))
	if path[i-1].y>=Layout.NORTH and path[i].y>=Layout.NORTH:
		return path[i-1].distance_to(path[i])
	return Road.ground(path[i-1]).distance_to(Road.ground(path[i]))

func clear() -> void:
	goal = Vector2.INF
	label = ""
	path.clear()
	_last = Vector2.INF
	_next = Vector2.INF
	_travelled.clear()
	_cursor = 0
	meters = 0.0
	if _markers:
		_markers.hide()

func follow(here: Vector2) -> Vector2:
	if not goal.is_finite():
		return Vector2.INF
	if here.distance_to(goal)<=_reach:
		_arrival = label
		clear()
		return Vector2.INF
	if _last.is_finite() and here.distance_squared_to(_last)<UPDATE_DISTANCE*UPDATE_DISTANCE:
		return _next
	_last = here
	var nearest_index := _cursor
	var distance := INF
	for j in range(maxi(_cursor-2,0),mini(path.size(),_cursor+AHEAD_SAMPLES)):
		var d := here.distance_to(path[j])
		if d<distance:
			nearest_index = j
			distance = d
	var reconnect := Layout.Region.ROAD_RADIUS if Layout.Region.outer(here) else REJOIN_DISTANCE
	if distance>reconnect:
		var new_path := route(here,goal)
		if new_path.is_empty():
			_markers.hide()
			_next = Vector2.INF
			return _next
		_start(new_path)
	else:
		_cursor = nearest_index
	_next = path[mini(_cursor+LOOK_AHEAD,path.size()-1)]
	meters = _travelled[-1]-_travelled[_cursor]+here.distance_to(path[_cursor])
	_show_route()
	return _next

func take_arrival() -> String:
	var result := _arrival
	_arrival = ""
	return result

func remaining() -> PackedVector2Array:
	return path.slice(_cursor)

static func make_markers(count:int) -> MultiMeshInstance3D:
	# Reuse one inlaid lozenge. Depth-tested directions belong on the paving.
	var piece := SurfaceTool.new()
	piece.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var r := .155 if i==0 else .112
		var y := i*DOT_RISE
		piece.set_color(Color("174956") if i==0 else Color("ffe28b"))
		for uv: Vector2 in [Vector2.UP,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
			piece.add_vertex(Vector3(uv.x*r,y,uv.y*r*1.32))
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	piece.set_material(paint)
	var dots := MultiMesh.new()
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.mesh = piece.commit()
	dots.instance_count = count
	var markers := MultiMeshInstance3D.new()
	markers.name = "Personal directions"
	markers.multimesh = dots
	markers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return markers

func _place_markers(town) -> void:
	_markers = make_markers(DOT_COUNT)
	town.add_child(_markers)
	_markers.hide()

func _show_route() -> void:
	var shown := 0
	var i := _cursor+1
	while i<path.size() and shown<DOT_COUNT:
		var along := minf(_travelled[-1],_travelled[_cursor]+(shown+1)*DOT_SPACE)
		while i<path.size()-1 and _travelled[i]<along:
			i += 1
		var a := path[i-1]
		var b := path[i]
		var p := a.lerp(b,inverse_lerp(_travelled[i-1],_travelled[i],along))
		var scale := 1.35 if along==_travelled[-1] else 1.0
		_markers.multimesh.set_instance_transform(shown,marker_pose(a,b,p,scale))
		shown += 1
		if along==_travelled[-1]:
			break
	_markers.multimesh.visible_instance_count = shown
	_markers.visible = shown>0

static func marker_pose(a: Vector2,b: Vector2,p: Vector2,scale: float) -> Transform3D:
	var turn := Basis(Vector3.UP,atan2(b.x-a.x,b.y-a.y)).scaled(Vector3.ONE*scale)
	var point := Vector3(p.x,DOT_HEIGHT,p.y)
	point.y += Layout.street_y(point)
	return Transform3D(Layout.bank(point)*turn,point)
