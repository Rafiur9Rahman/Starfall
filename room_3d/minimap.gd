extends Control
## North is -Z. Translate the street plan under a fixed dial so turning the
## camera never changes the player's frame of reference.
const DIAMETER := 200
const CENTRE := Vector2.ONE * DIAMETER * .5
const FACE := 84.0
const RANGE_METRES := 20.0
const SCALE := FACE / RANGE_METRES
const CONE_HALF_ANGLE := PI * .18
const MARKER_EDGE := FACE - 14.0
const MARKER_NEAR := 25.0
const MARKER_GAP := 24.0
const PARTY_COLOURS := preload("res://room_3d/party_menu.gd").COLOURS
const BADGE_RADIUS := 10.0
const BADGE_BORDER := 1.5
const BADGE_TEXT_SIZE := 12
const RIM_POINTER := 5.0
const BADGE_EDGE := FACE - RIM_POINTER - BADGE_RADIUS - BADGE_BORDER
const TICKS := 36
const INK := Color("20172f")
const GOLD := Color("ffd17d")
const MINT := Color("96f7e1")
const LILAC := Color("e6caff")
const SHORE := Color("ffce8d")
const ROAD := Color("866975")
const PAVING := Color("a47b72")
const FOREST := Color("325452")
const BLUE := Color("23728a")
const FONT := preload("res://data/theme/shop_serif.tres")

var centre_world := Vector2.ZERO
var heading := Vector2.DOWN
var view_direction := Vector2.UP
var objective := ""
var _home: Vector2
var _guild: Vector2
var _target: Vector2
var _chart := Node2D.new()
var _pins := Node2D.new()
var _trail := Node2D.new()
var _line := PackedVector2Array()
var _last_from := Vector2.INF
var _last_goal := Vector2.INF
var _party := {}

func build(edge: int) -> void:
	hide()
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	offset_left = edge
	offset_right = edge + DIAMETER
	offset_top = -edge - DIAMETER
	offset_bottom = -edge
	var mask := Node2D.new()
	add_child(mask)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.draw.connect(func(): mask.draw_circle(CENTRE,FACE,Color.WHITE))
	mask.add_child(_chart)
	_chart.scale = Vector2.ONE * SCALE
	_chart.add_child(_trail)
	_trail.draw.connect(_draw_trail)
	add_child(_pins)
	_pins.draw.connect(_draw_pins)

func follow(town, actor: CharacterBody3D, yaw: float, destination: String, waypoint := Vector2.INF) -> void:
	if not _chart.draw.has_connections():
		_home = _xz(town.DOOR)
		_guild = _xz(town.North.GUILD)
		_chart.draw.connect(_draw_chart.bind(town.layout,_xz(town.SQUARE)))
		_chart.queue_redraw()
	var here := _xz(actor.position)
	var facing := Vector2.DOWN.rotated(-actor.rotation.y)
	var camera := Vector2.UP.rotated(-yaw)
	var point: Vector2 = waypoint
	if not point.is_finite():
		point = _xz(town.marker(destination)) if not destination.is_empty() else _home
	if point == _target and here == centre_world and heading == facing and view_direction == camera and objective == destination:
		return
	centre_world = here
	heading = facing
	view_direction = camera
	objective = destination
	_target = point
	_chart.position = CENTRE - centre_world * SCALE
	_pins.queue_redraw()

func _xz(at: Vector3) -> Vector2:
	return Vector2(at.x,at.z)

func set_party(points: Dictionary) -> void:
	if points != _party:
		_party = points.duplicate()
		_pins.queue_redraw()

func trail(route, enabled: bool) -> void:
	_trail.visible = enabled
	if enabled and (_last_from!=route._last or _last_goal!=route.goal):
		_last_goal = route.goal
		_last_from = route._last
		# Only draw the part visible in a 40 m disc. A three-kilometre
		# journey must never rebuild thousands of vertices per step.
		_line = route.path.slice(route._cursor,route._cursor+80)
		_trail.queue_redraw()

func _draw_trail() -> void:
	if _line.size()>1:
		_trail.draw_polyline(_line,INK,1.2,true)
		_trail.draw_polyline(_line,MINT,.65,true)

func _draw_chart(layout, fountain: Vector2) -> void:
	# Draw once in metres. Reuse the terrain paths and collider footprints
	# directly so a future road or bridge edit also moves it on the map.
	var limits := Rect2(Vector2(layout.WEST,layout.NORTH),Vector2(layout.EAST-layout.WEST,layout.SOUTH-layout.NORTH))
	const Region := preload("res://room_3d/kingdom.gd")
	_chart.draw_texture_rect(Region.chart(),Region.EXTENT,false,Color(.38,.5,.62))
	for route in Region.HIGHWAYS:
		var line := PackedVector2Array(route)
		_chart.draw_polyline(line,SHORE,2.*Region.ROAD_RADIUS+.64)
		_chart.draw_polyline(line,ROAD,2.*Region.ROAD_RADIUS)
	for p:Vector2 in Region.PLACES.values():
		for lane in Region.lanes(p):
			_chart.draw_line(lane[0],lane[1],ROAD,Region.COURT_LANE*2.)
		_chart.draw_circle(p,Region.COURT,ROAD)
	_chart.draw_rect(limits,FOREST)
	const Road := preload("res://room_3d/suncrest_route.gd")
	_chart.draw_rect(Road.LAND,FOREST)
	_chart.draw_rect(Rect2(Road.LAND.position.x,Road.LANDING.y,Road.LAND.size.x,Road.SPAN),BLUE)
	_chart.draw_rect(Rect2(Road.POOL-Road.POOL_SIZE*.5,Road.POOL_SIZE),BLUE)
	for i in layout.suncrest.paths.size():
		var width:float = Road.WIDTHS[i]*2.
		_chart.draw_polyline(layout.suncrest.paths[i],SHORE,width+.55)
		_chart.draw_polyline(layout.suncrest.paths[i],ROAD,width)
	const Sites := preload("res://room_3d/wild_sites.gd")
	for site in Sites.COUNT:
		_chart.draw_polyline(PackedVector2Array(Sites.PATHS[site]),Color("e48442"),2.85)
		_chart.draw_rect(Sites.RANGE[site],Color(Sites.EDGE[Sites.KIND[site]],.16))
		_chart.draw_rect(Sites.RANGE[site],Sites.EDGE[Sites.KIND[site]],false,.38)
		if Sites.KIND[site]==Sites.GLADE:
			_chart.draw_arc(Sites.HEART+Sites.OFFSET[site],Sites.NEST,0,TAU,24,GOLD,.43)
	_chart.draw_circle(Road.COURT,Road.COURT_RADIUS,PAVING)
	const Yard := preload("res://room_3d/training_yard.gd")
	_chart.draw_polyline(PackedVector2Array(Yard.PATH),PAVING,1.95)
	_chart.draw_rect(Yard.LIMIT,SHORE,false,.28)
	_chart.draw_circle(Yard.RING,Yard.RADIUS,PAVING)
	_chart.draw_arc(Yard.RING,Yard.RADIUS,0,TAU,32,GOLD,.42)
	for target:Vector2 in Yard.POSTS:
		_chart.draw_line(target,Vector2(target.x,Yard.ENTRY.y),PAVING,2.7)
		_chart.draw_circle(target,1.25,INK)
		_chart.draw_circle(target,.94,GOLD)
		_chart.draw_circle(target,.51,Yard.RED)
	_chart.draw_rect(layout.CENTRE,PAVING)
	for road in layout.roads:
		_chart.draw_polyline(road,Color("dfb181"),layout.ROAD_WIDTH+.55)
	for road in layout.roads:
		_chart.draw_polyline(road,ROAD,layout.ROAD_WIDTH)
	for road in layout.BOULEVARDS:
		_chart.draw_polyline(PackedVector2Array(road),ROAD,2.*Road.TRACK_RADIUS)
	for plaza in layout.PLAZAS:
		_chart.draw_circle(plaza,layout.PLAZAS[plaza],ROAD)
	var water: PackedVector2Array = layout.north_bank.duplicate()
	var south: PackedVector2Array = layout.south_bank.duplicate()
	south.reverse()
	water.append_array(south)
	_chart.draw_colored_polygon(water,BLUE)
	for bank in [layout.north_bank,layout.south_bank]:
		_chart.draw_polyline(bank,SHORE,.47)
	for x in layout.BRIDGE_X:
		var span := Rect2(x-layout.BRIDGE_WIDTH*.5,layout.QUAY,layout.BRIDGE_WIDTH,layout.SOUTH_QUAY-layout.QUAY)
		_chart.draw_rect(span,SHORE)
		_chart.draw_rect(span.grow_individual(-.6,0,-.6,0),ROAD)
	_chart.draw_circle(fountain,5.0,ROAD)
	_chart.draw_arc(fountain,4.65,0,TAU,48,Color("ebba74"),.27)
	_chart.draw_circle(fountain,2.25,GOLD)
	_chart.draw_circle(fountain,1.93,BLUE)
	_chart.draw_circle(fountain,.63,MINT)
	for block: Rect2 in layout.buildings:
		var shade := Color("744c64")
		var is_shop := block.grow(.5).has_point(_home)
		if is_shop:
			shade = Color("7147a1")
		elif minf(block.size.x,block.size.y) < 3.0:
			shade = Color("b06450")
		_chart.draw_rect(block,INK)
		_chart.draw_rect(block.grow(-.19),shade)
		_chart.draw_rect(block.grow(-.35),Color("d89f75"),false,.23)
		if is_shop:
			_chart.draw_circle(block.get_center(),1.28,GOLD)
			_chart.draw_circle(block.get_center()+Vector2(.48,-.45),1.07,shade)

func _draw() -> void:
	draw_circle(CENTRE+Vector2.DOWN*3,97,Color("130c204c"),true,-1,true)
	draw_circle(CENTRE,95,INK,true,-1,true)
	for radius in [FACE+1,95]:
		draw_arc(CENTRE,radius,0,TAU,144,GOLD,1.45,true)
	for i in TICKS:
		var spoke := Vector2.UP.rotated(TAU*i/TICKS)
		draw_line(CENTRE+spoke*87,CENTRE+spoke*(92 if i%3==0 else 89),GOLD,1.1,true)
	var north := CENTRE+Vector2.UP*89
	draw_circle(north,10,INK,true,-1,true)
	draw_arc(north,10,0,TAU,40,GOLD,1.2,true)
	draw_string(FONT,north+Vector2(-10,4),"N",HORIZONTAL_ALIGNMENT_CENTER,20,13,GOLD)

func _marker(world: Vector2) -> Vector2:
	var delta := (world-centre_world)*SCALE
	if delta.is_zero_approx():
		return Vector2.UP*MARKER_NEAR
	return delta.normalized()*clampf(delta.length(),MARKER_NEAR,MARKER_EDGE)

func _draw_pins() -> void:
	var beam := PackedVector2Array([CENTRE])
	var colors := PackedColorArray([Color("96f7e1bb")])
	for i in 17:
		beam.append(CENTRE+view_direction.rotated(CONE_HALF_ANGLE*(i/8.0-1.0))*FACE)
		colors.append(Color("96f7e12a"))
	_pins.draw_polygon(beam,colors)
	var shop := _marker(_target if objective=="door" else _home)
	var goal := _marker(_target)
	var guild_goal := objective=="guild"
	var show_goal := not objective.is_empty() and objective!="door" and not guild_goal
	# If both share a bearing, keep the nearest one inside the other.
	if show_goal and shop.distance_to(goal)<MARKER_GAP:
		var outer := maxf(MARKER_NEAR+MARKER_GAP,maxf(shop.length(),goal.length()))
		var home_nearer := centre_world.distance_squared_to(_home)<centre_world.distance_squared_to(_target)
		shop = shop.normalized()*(outer-MARKER_GAP if home_nearer else outer)
		goal = goal.normalized()*(outer if home_nearer else outer-MARKER_GAP)
	var home_color := GOLD if objective=="door" else LILAC
	var used := PackedVector2Array([shop])
	if show_goal:
		used.append(goal)
	var bearing := _marker(_target if guild_goal else _guild).limit_length(BADGE_EDGE)
	var pin := _free_badge(bearing,used)
	used.append(pin)
	if not _party.is_empty():
		_draw_party(used)
	var star := CENTRE+pin
	if pin.distance_to(bearing)>BADGE_RADIUS:
		_pins.draw_line(star,CENTRE+bearing,INK,3.0,true)
		_pins.draw_line(star,CENTRE+bearing,GOLD,1.3,true)
	_pins.draw_circle(star,BADGE_RADIUS+BADGE_BORDER,GOLD if guild_goal else INK)
	_pins.draw_circle(star,BADGE_RADIUS,Color("167476"))
	var points := PackedVector2Array()
	for i in 8:
		points.append(star+Vector2.UP.rotated(i*PI/4)*(9 if i%2==0 else 3))
	_pins.draw_colored_polygon(points,GOLD)
	var h := CENTRE+shop
	_pins.draw_circle(h,10,INK,true,-1,true)
	_pins.draw_arc(h,10,0,TAU,32,home_color,1.5,true)
	_pins.draw_colored_polygon(PackedVector2Array([h+Vector2(-7,-1),h+Vector2(0,-7),h+Vector2(7,-1),
		h+Vector2(7,6),h+Vector2(2,6),h+Vector2(2,1),h+Vector2(-2,1),h+Vector2(-2,6),h+Vector2(-7,6)]),home_color)
	if show_goal:
		var g := CENTRE+goal
		for radius in [11,8]:
			_pins.draw_colored_polygon(PackedVector2Array([g+Vector2.UP*radius,g+Vector2.RIGHT*radius,
				g+Vector2.DOWN*radius,g+Vector2.LEFT*radius]),INK if radius==11 else GOLD)
		_pins.draw_circle(g,2.5,INK)
	_pins.draw_circle(CENTRE,12,INK,true,-1,true)
	_pins.draw_arc(CENTRE,12,0,TAU,36,Color("fff8de"),1.6,true)
	var wing := heading.orthogonal()*7
	_pins.draw_colored_polygon(PackedVector2Array([CENTRE+heading*11,CENTRE-heading*8-wing,
		CENTRE-heading*5,CENTRE-heading*8+wing]),MINT)

func _draw_party(used: PackedVector2Array) -> void:
	# Stable slot order keeps a group arriving at the same doorway legible.
	# Shift only the labels. Leaders point back to each player's true bearing.
	var badges := {}
	for slot in PARTY_COLOURS.size():
		if not _party.has(slot):
			continue
		var dye: Color = PARTY_COLOURS[slot]
		var world := _xz(_party[slot])
		var offset := (world-centre_world)*SCALE
		var badge := _free_badge(_marker(world).limit_length(BADGE_EDGE),used)
		used.append(badge)
		badges[slot] = CENTRE+badge
		var anchor := CENTRE+offset.limit_length(FACE-RIM_POINTER)
		if badge.distance_to(offset)>BADGE_RADIUS:
			_pins.draw_line(anchor,CENTRE+badge,INK,3.0,true)
			_pins.draw_line(anchor,CENTRE+badge,dye,1.4,true)
		if offset.length()>FACE:
			var direction := offset.normalized()
			var tip := CENTRE+direction*FACE
			var wing := direction.orthogonal()*RIM_POINTER
			_pins.draw_colored_polygon(PackedVector2Array([tip,anchor+wing,anchor-wing]),dye)
		elif badge.distance_to(offset)>BADGE_RADIUS:
			_pins.draw_circle(anchor,3.0,INK,true,-1,true)
			_pins.draw_circle(anchor,2.0,dye,true,-1,true)
	for slot: int in badges:
		var at: Vector2 = badges[slot]
		_pins.draw_circle(at,BADGE_RADIUS+BADGE_BORDER,INK,true,-1,true)
		_pins.draw_circle(at,BADGE_RADIUS,PARTY_COLOURS[slot],true,-1,true)
		_pins.draw_string(FONT,at+Vector2(-BADGE_RADIUS,4),"P%d"%(slot+1),
			HORIZONTAL_ALIGNMENT_CENTER,BADGE_RADIUS*2,BADGE_TEXT_SIZE,INK)

func _free_badge(ideal: Vector2, used: PackedVector2Array) -> Vector2:
	# Try adjacent positions on the same ring in increasing angular order.
	var spacing := 2.0*asin((MARKER_GAP+BADGE_BORDER)/(2.0*ideal.length()))
	for step in range(ceili(PI/spacing)+1):
		for side in [-1,1]:
			var candidate := ideal.rotated(step*side*spacing)
			var clear := true
			for point in used:
				if point.distance_to(candidate)<MARKER_GAP:
					clear = false
					break
			if clear:
				return candidate
	return ideal
