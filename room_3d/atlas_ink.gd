extends Node2D
## The chart is drawn once in survey metres. Pan and zoom move this whole
## canvas item, so the trees and lanes do not need rebuilding under the pins.
const Layout := preload("res://room_3d/town_layout.gd")
const Plot := preload("res://room_3d/neighbourhood.gd")
const Road := Layout.Suncrest
const SAGE := Color("abbe88")
const MOSS := Color("8ba877")
const MEADOW := Color("bfca91")
const INK := Color("415649")
const WATER := Color("519895")
const BORDER := Color("879167")
const BANK := Color("f4d79b")
const PAVING := Color("e4b880")
const ROAD := Color("ffedb9")
const ROOF := Color("ac5741")
const TILE := Color("db8251")
const BOUNDS := Rect2(Layout.WEST,Layout.NORTH,Layout.EAST-Layout.WEST,Layout.SOUTH-Layout.NORTH)
const BLOCK_EDGE := .34
const SEED := 57209
const MOTES := 470
const WASH_SIDES := 48
const TREE_SIDES := 24
var town

# A single coloured triangle list keeps the trees crisp under zoom.
# Hundreds of separate circles would otherwise be submitted every frame
# the map is open. Use a finer rim for the larger meadow washes.
class Dabs:
	var rim := PackedVector2Array()
	var points := PackedVector2Array()
	var shades := PackedColorArray()
	var faces := PackedInt32Array()

	func _init(sides:int) -> void:
		for i in sides:
			rim.append(Vector2.from_angle(TAU*i/sides))

	func circle(at:Vector2,radius:float,tint:Color) -> void:
		var base := points.size()
		for v in rim:
			points.append(at+v*radius)
			shades.append(tint)
		for i in range(2,rim.size()):
			faces.append(base)
			faces.append(base+i-1)
			faces.append(base+i)

	func paint(item:RID) -> void:
		if not faces.is_empty():
			RenderingServer.canvas_item_add_triangle_array(item,faces,points,shades)

func _draw() -> void:
	var plan: Layout = town.layout
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	_world()
	draw_rect(BOUNDS,SAGE)
	var meadow := Dabs.new(WASH_SIDES)
	for i in MOTES:
		var at := Vector2(rng.randf_range(Layout.WEST,Layout.EAST),rng.randf_range(Layout.NORTH,Layout.SOUTH))
		meadow.circle(at,rng.randf_range(3,12),Color(MOSS if i%3==0 else MEADOW,.39))
	meadow.paint(get_canvas_item())
	var tufts:Array[PackedVector2Array] = [PackedVector2Array(),PackedVector2Array()]
	for i in range(0,MOTES*3):
		var at := Vector2(rng.randf_range(Layout.WEST,Layout.EAST),rng.randf_range(Layout.NORTH,Layout.SOUTH))
		var strokes:PackedVector2Array = tufts[i%2]
		strokes.append(at)
		strokes.append(at+Vector2(.56,-.86))
		strokes.append(at)
		strokes.append(at+Vector2(-.49,-.73))
	draw_multiline(tufts[0],Color(INK,.21),.37)
	draw_multiline(tufts[1],Color(ROAD,.21),.37)
	var centre := Layout.CENTRE
	draw_rect(centre.grow(.65),BORDER)
	draw_rect(centre,PAVING)
	for trail in plan.neighbourhood.paths:
		draw_polyline(trail,Color("f9e0a2"),2*Plot.WALK_RADIUS)
	for trail in plan.neighbourhood.aprons:
		draw_polyline(trail,ROAD,2*Plot.SHOP_RADIUS)
	for walk in Plot.PROMENADES:
		draw_line(walk[0],walk[1],ROAD,2*walk[2])
	for road in plan.roads:
		draw_polyline(road,BORDER,Layout.ROAD_WIDTH+.59)
	for p in Layout.PLAZAS:
		draw_circle(p,Layout.PLAZAS[p]+.31,BORDER)
	for road in plan.roads:
		draw_polyline(road,ROAD,Layout.ROAD_WIDTH)
	for p in Layout.PLAZAS:
		draw_circle(p,Layout.PLAZAS[p],ROAD)
	# The river is cut from the same paired curves that guide the walking grid.
	var water := plan.north_bank.duplicate()
	var back := plan.south_bank.duplicate()
	back.reverse()
	water.append_array(back)
	draw_colored_polygon(water,WATER)
	for bank in [plan.north_bank,plan.south_bank]:
		draw_polyline(bank,Color("426f64"),2.75)
		draw_polyline(bank,BANK,1.6)
	for i in 89:
		var x := rng.randf_range(Layout.WEST,Layout.EAST)
		var z := rng.randf_range(town.meadow._bank(plan.north_bank,x)+3.0,town.meadow._bank(plan.south_bank,x)-3.0)
		draw_line(Vector2(x,z),Vector2(x+rng.randf_range(1,4),z),Color("ade2c48a"),.34)
	for x: float in Layout.BRIDGE_X:
		var span := Rect2(x-Layout.BRIDGE_WIDTH*.5,Layout.QUAY,Layout.BRIDGE_WIDTH,Layout.SOUTH_QUAY-Layout.QUAY)
		draw_rect(span.grow(.44),INK)
		draw_rect(span,Color("b77747"))
		draw_rect(span.grow_individual(-.55,0,-.55,0),BANK)
		for z in range(int(Layout.QUAY),int(Layout.SOUTH_QUAY),2):
			draw_line(Vector2(span.position.x,z),Vector2(span.end.x,z),Color("af7739"),.24)
	for path in Layout.BOULEVARDS:
		draw_polyline(PackedVector2Array(path),ROAD,Road.TRACK_RADIUS*2.)
	draw_rect(BOUNDS,INK,false,.6)
	_valley(plan.suncrest)
	for block: Rect2 in plan.buildings:
		var large := minf(block.size.x,block.size.y)>4.0
		if large:
			draw_rect(Rect2(block.position+Vector2(.67,1.04),block.size),Color("273f396b"))
		draw_rect(block,Color("704639") if large else Color("9c6839"))
		var roof := block.grow(-BLOCK_EDGE)
		if roof.has_area():
			draw_rect(roof,TILE if large else Color("bf6c43"))
			if large:
				var ridge := Rect2(roof.position,roof.size*Vector2(1,.48))
				draw_rect(ridge,ROOF)
				draw_line(ridge.end-Vector2(roof.size.x,0),ridge.end,Color("f1b766"),.31)
	var f := Vector2(town.SQUARE.x,town.SQUARE.z)
	draw_circle(f,3.53,INK)
	draw_circle(f,3.17,BANK)
	draw_circle(f,2.55,WATER)
	draw_circle(f,.83,ROAD)
	var trees := Dabs.new(TREE_SIDES)
	for i in town.meadow.crowns.size():
		var crown: Vector3 = town.meadow.crowns[i]
		var r := clampf(town.meadow.spreads[i],.93,2.65)
		var pos := Vector2(crown.x,crown.z)
		trees.circle(pos+Vector2(.44,.59),r,Color("47634688"))
		trees.circle(pos,r,Color("486c49"))
		trees.circle(pos-Vector2(.05,.15),r*.80,Color("739957") if i%3 else Color("91ae5b"))
		trees.circle(pos-Vector2(.29,.41)*r,r*.28,Color("bed279b0"))
	trees.paint(get_canvas_item())

func _world() -> void:
	const K := Layout.Region
	draw_texture_rect(K.chart(),K.EXTENT,false)
	draw_rect(K.EXTENT,INK,false,2.)
	for route in K.HIGHWAYS:
		draw_polyline(PackedVector2Array(route),INK,2.*K.ROAD_RADIUS+2.8)
	for route in K.HIGHWAYS:
		draw_polyline(PackedVector2Array(route),ROAD,2.*K.ROAD_RADIUS)
	for p:Vector2 in K.PLACES.values():
		for lane in K.lanes(p):
			draw_line(lane[0],lane[1],ROAD,K.COURT_LANE*2.)
		draw_circle(p,K.COURT+1.,INK)
		draw_circle(p,K.COURT,PAVING)
		draw_circle(p,K.COURT-2.,ROAD)
	draw_rect(K.NORTH_CHANNEL,WATER)

func _valley(survey: Road) -> void:
	draw_rect(Road.LAND,Color(MOSS,.21))
	const Pastures := preload("res://room_3d/suncrest_pastures.gd")
	var river := Rect2(Road.LAND.position.x,Road.LANDING.y,Road.LAND.size.x,Road.SPAN)
	draw_rect(river,WATER)
	draw_rect(Rect2(Road.POOL-Road.POOL_SIZE*.5,Road.POOL_SIZE),WATER)
	for row in range(int(Road.STILE.y)+4,int(Road.CROSSROADS.y)-8,5):
		var start := Vector2(Road.LAND.position.x+2,row)
		draw_line(start,start+Vector2.RIGHT*(Road.LAND.size.x-4),Color("e3bc5f"),3.9)
	const Sites := preload("res://room_3d/wild_sites.gd")
	for tree: Vector3 in Pastures.SENTINELS:
		var at := Vector2(tree.x,tree.y)
		if Sites.reserved(at):
			continue
		draw_circle(at,tree.z*1.9,INK)
		draw_circle(at-Vector2(.3,.5),tree.z*1.46,Color("62964b"))
	for i in survey.paths.size():
		var width:float = Road.WIDTHS[i]*2.
		draw_polyline(survey.paths[i],BORDER,width+.7)
		draw_polyline(survey.paths[i],ROAD,width)
	for site in Sites.COUNT:
		draw_polyline(PackedVector2Array(Sites.PATHS[site]),Color("a44a28"),2.85)
		draw_rect(Sites.RANGE[site],Color(Sites.EDGE[Sites.KIND[site]],.21))
		draw_rect(Sites.RANGE[site],INK,false,.52)
		if Sites.KIND[site]==Sites.GLADE:
			draw_arc(Sites.HEART+Sites.OFFSET[site],Sites.NEST,0,TAU,24,ROAD,.85)
	draw_circle(Road.COURT,Road.COURT_RADIUS,PAVING)
	var span := Rect2(Road.LANDING-Vector2.RIGHT*Road.HALF_DECK,Vector2(Road.HALF_DECK*2,Road.SPAN))
	draw_rect(span.grow(.4),INK)
	draw_rect(span,BANK)
