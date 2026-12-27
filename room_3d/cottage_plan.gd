extends RefCounted
## Clover Row. A saved placement is [half metres east, half metres south,
## clockwise quarter turns]. All four shells have the same usable floor, so
## a lease ending never strands a piece in a room where it can't be unpacked.
const Goods := preload("res://room_3d/goods.gd")
const Furniture := preload("res://room_3d/furniture.gd")
const IDS := ["clover","primrose","mallow","poppy"]
const TINT := [Color("268579"),Color("da862b"),Color("89528f"),Color("c3434d")]
const SIZE := Vector2(12,10)
const EXIT := Vector3.BACK*SIZE.y*.5
const ENTRY := EXIT+Vector3.FORWARD*2.24
const BED := Vector3(-3.75,0,-3.34)
const BED_SIZE := Vector3(2.12,1.18,2.75)
const PILLOW := BED+Vector3.BACK*.84
const STOVE := Vector3(2.85,0,-4.19)
const STOVE_SIZE := Vector3(2.42,2.81,1.32)
const STEP := .5
const TURNS := 4
const LIMIT := Vector2i(10,8)
const WALK := .50
const GAP := .045
const EDGE := .29
# One blocked guard cell on each side means no branches at the edge
# during the flood. Size the stencil from standing room, not prop limits.
const REACH := Vector2i((SIZE*.5-Vector2.ONE*(EDGE+WALK))/STEP)
const STRIDE := 2*REACH.x+3
const ROWS := 2*REACH.y+3
const CENTRE := (REACH.y+1)*STRIDE+REACH.x+1
const DELTAS := [-STRIDE,1,STRIDE,-1]
const SHUT := 1
const VISITED := 2
const AISLE := Rect2(-.82,-5,1.64,10)
const BEDSIDE := Rect2(-6,-5,6,4.75)
const MANTEL := Rect2(0,-5,6,2.62)
const PIECES := {
	"rush":{name="Rush chair",size=Furniture.READING_SIZE,price=0},
	"linen":{name="Linen chair",size=Furniture.READING_SIZE,price=0},
	"table":{name="Supper table",size=Vector3(1.8,.87,1.08),price=0},
	"fern":{name="Quayside fern",size=Vector3(.78,1.29,.78),price=12},
	"light":{name="Glass lamp",size=Vector3(.68,1.91,.68),price=25},
	"books":{name="Map cabinet",size=Vector3(1.72,1.7,.63),price=40}}
const SEATS := ["rush","linen"]
const FIRST := {"rush":[-9,4,1],"linen":[-3,4,3],"table":[-6,4,1]}
const SUGGEST := {"fern":[9,-3,0],"light":[-10,1,0],"books":[10,0,3]}

static func point(cell: Array) -> Vector3:
	return Vector3(cell[0],0,cell[1])*STEP

static func yaw(cell: Array) -> float:
	return cell[2]*TAU/TURNS

static func footprint(item: String, cell: Array) -> Rect2:
	var v: Vector3 = PIECES[item].size
	var extent := Vector2(v.x,v.z) if int(cell[2])%2==0 else Vector2(v.z,v.x)
	return Rect2(Vector2(cell[0],cell[1])*STEP-extent*.5,extent)

static func valid_cell(cell: Variant) -> bool:
	return cell is Array and cell.size()==3 and Goods.valid_count(cell[2],TURNS-1) and (
		(cell[0] is float or cell[0] is int) and Goods.valid_count(abs(cell[0]),LIMIT.x) and
		(cell[1] is float or cell[1] is int) and Goods.valid_count(abs(cell[1]),LIMIT.y))

static func _clear(point_2d: Vector2, boxes: Dictionary) -> bool:
	if absf(point_2d.x)>SIZE.x*.5-EDGE-WALK or absf(point_2d.y)>SIZE.y*.5-EDGE-WALK:
		return false
	for rect: Rect2 in boxes.values():
		if rect.grow(WALK).has_point(point_2d):
			return false
	return true

# Changes are rare. Flood a room-sized grid on edits, never every frame.
# Keep a real step off either chair, and don't wall another visitor in.
static func _reachable(boxes: Dictionary) -> PackedByteArray:
	# Occupancy is also checked on autosave. Rasterise once per floor
	# instead of visiting every piece for every adjacent grid cell.
	var seen := PackedByteArray()
	seen.resize(STRIDE*ROWS)
	for i in STRIDE:
		seen[i] = SHUT
		seen[seen.size()-1-i] = SHUT
	for i in ROWS:
		seen[i*STRIDE] = SHUT
		seen[(i+1)*STRIDE-1] = SHUT
	for box: Rect2 in boxes.values():
		var area := box.grow(WALK)
		# Like Rect2.has_point, include the near edge and exclude the far one.
		var start := Vector2i((area.position/STEP).ceil()).max(-REACH)
		var end := Vector2i((area.end/STEP).ceil()).min(REACH+Vector2i.ONE)
		for z in range(start.y,end.y):
			for x in range(start.x,end.x):
				seen[CENTRE+z*STRIDE+x] = SHUT
	var queue := PackedInt32Array([CENTRE])
	var next := 0
	seen[CENTRE] = VISITED
	while next<queue.size():
		var here := queue[next]
		next += 1
		for delta: int in DELTAS:
			var cell := here+delta
			if seen[cell]==0:
				queue.append(cell)
				seen[cell] = VISITED
	return seen

static func _connected(p: Vector2, seen: PackedByteArray) -> bool:
	for x: int in [floori(p.x/STEP),ceili(p.x/STEP)]:
		for z: int in [floori(p.y/STEP),ceili(p.y/STEP)]:
			if absi(x)<=REACH.x and absi(z)<=REACH.y and seen[CENTRE+z*STRIDE+x]==VISITED:
				return true
	return false

static func _fixed(boxes: Dictionary) -> void:
	for pair in [[BED,BED_SIZE],[STOVE,STOVE_SIZE]]:
		var v := Vector2(pair[1].x,pair[1].z)
		boxes[pair[0]] = Rect2(Vector2(pair[0].x,pair[0].z)-v*.5,v)

static func _steps(id: String, cell: Array, boxes: Dictionary, seen: PackedByteArray) -> Array[Vector3]:
	var exits: Array[Vector3] = []
	var centre := Vector2(cell[0],cell[1])*STEP
	for local in Furniture.seat_steps(PIECES[id].size):
		var at := centre+Vector2(local.x,local.z).rotated(-yaw(cell))
		if _clear(at,boxes) and _connected(at,seen):
			exits.append(local)
	return exits

# A physically empty landing can be cut off behind another piece.
# Cache only steps that lead back to the aisle whenever the plan changes.
static func seat_exits(layout: Dictionary) -> Dictionary:
	var boxes := {}
	for id in layout:
		boxes[id] = footprint(id,layout[id])
	_fixed(boxes)
	var seen := _reachable(boxes)
	var exits := {}
	for id in SEATS:
		if layout.has(id):
			exits[id] = _steps(id,layout[id],boxes,seen)
	return exits

static func obstruction(layout: Dictionary, people := []) -> String:
	var boxes := {}
	for id in layout:
		if not PIECES.has(id) or not valid_cell(layout[id]):
			return "Outside the room"
		var box := footprint(id,layout[id])
		if not Rect2(-SIZE*.5,SIZE).grow(-EDGE).encloses(box):
			return "Too close to the wall"
		if box.intersects(AISLE):
			return "Keep the door and centre aisle clear"
		if box.intersects(BEDSIDE):
			return "Leave a path to the bed"
		if box.intersects(MANTEL):
			return "Keep clear of the stove"
		for other in boxes:
			if box.grow(GAP).intersects(boxes[other]):
				return "Overlaps the "+PIECES[other].name.to_lower()
		boxes[id] = box
	for p: Vector2 in people:
		for box: Rect2 in boxes.values():
			if box.grow(Furniture.FOOT_RADIUS).has_point(p):
				return "Give everyone room to stand"
	_fixed(boxes)
	var seen := _reachable(boxes)
	for p: Vector2 in people:
		if not _connected(p,seen):
			return "Keep a path open for everyone"
	for id in SEATS:
		if layout.has(id) and _steps(id,layout[id],boxes,seen).is_empty():
			return "Leave a way out of the "+PIECES[id].name.to_lower()
	return ""
