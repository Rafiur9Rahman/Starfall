extends Room
## The walkable oracle shop. The visible concept stays untouched; `_solid`
## supplies art-aligned collision/navigation and `_furnish()` adds interactions.

const T := 16
const COLS := 22
const ROWS := 14
const SOLID := "#="
const LAYOUT := [
	"######################",
	"#....................#",
	"#....................#",
	"#......======........#",
	"#......======........#",
	"#......======........#",
	"#......||||||........#",
	"#......|....|.......  ",
	"#......|....|.......  ",
	"#......||||||........#",
	"#.......~~~~.........#",
	"#.......~~~~.........#",
	"#........mm..........#",
	"##########..##########",
]

const DOOR := preload("res://scenes/world/door.tscn")
const INTER := preload("res://scenes/world/interactable.tscn")
const SEAT := preload("res://scenes/world/seat.tscn")
const SHOP_ATMOSPHERE := preload("res://scripts/world/shop_atmosphere.gd")
const SIGN_WORLD := Vector2(216, 200)

const STREET_DOOR_CELL := Vector2i(10, 13)
const BACK_ROOM_DOOR_CELL := Vector2i(17, 4)
const WAITING_SEAT_LEFT := Vector2i(3, 7)
const WAITING_SEAT_RIGHT := Vector2i(5, 7)
const WEST_AISLE_COLUMN := WAITING_SEAT_LEFT.x - 1
const EAST_AISLE_COLUMN := WAITING_SEAT_RIGHT.x + 1
const ORACLE_DESK_SEAT := Vector2i(10, 4)
const CLIENT_DESK_CHAIR := Vector2i(10, 7)
## The tabletop occupies rows 5-6. Row 4 is the owner-side chair lane shown in
## the concept; the old three-row block made that lane an unreachable pocket.
const DESK_RECT := Rect2i(8, 5, 6, 2)
const LEDGER_INTERACTION_WORLD := Vector2(152, 104)
const CRYSTAL_INTERACTION_WORLD := Vector2(176, 104)
const APPOINTMENTS_INTERACTION_WORLD := Vector2(200, 104)
const CITY_MAP_INTERACTION_WORLD := Vector2(232, 88)
const EVIDENCE_INTERACTION_WORLD := Vector2(312, 104)
const COIN_BOX_INTERACTION_WORLD := Vector2(296, 168)
## The cupboard canvas ends at x=96; the next tile is visible floor.
const CUPBOARD_FOOTPRINT := Rect2i(1, 4, 5, 2)
## The pot is in row 10. Its lower rim overhangs the clear floor in row 11.
const WAITING_PLANTER_CELL := Vector2i(2, 10)
## The console starts directly below the evidence drawer's west approach.
const RIGHT_CONSOLE_FOOTPRINT := Rect2i(18, 7, 2, 3)
const WAITING_RAIL := ^"WaitingNookChunk01/Foreground"
## Foreground rails compare against actor feet, not an unconditional top layer.
const FOREGROUND_DEPTHS := {
	WAITING_RAIL: 128.0,
	^"ConsultationDeskChunk01/Foreground": 128.0,
	^"OracleDeskChairChunk01/Foreground": 74.0,
	^"RightStorageChunk01/Foreground": 160.0,
}
const DEPTH_STEPS_PER_PIXEL := 2
const LIGHT_DEPTH := 1024

var _solid: Dictionary = {}
var _depth_actors: Array[Sprite2D] = []
var _atmosphere := SHOP_ATMOSPHERE.new()

func _ready() -> void:
	_paint()
	_lay_out_collision()
	_build_collision()
	register_seat(WAITING_SEAT_LEFT, &"right")
	register_seat(WAITING_SEAT_RIGHT, &"left")
	_furnish()
	build_nav(COLS, ROWS, func(x: int, y: int) -> bool:
		return _solid.has(Vector2i(x, y)))
	for path: NodePath in FOREGROUND_DEPTHS:
		get_node(path).z_index = int(FOREGROUND_DEPTHS[path] * DEPTH_STEPS_PER_PIXEL) + 1
	for chunk_name in ["ConsultationDeskChunk01", "WaitingNookChunk01", "RightStorageChunk01"]:
		get_node(chunk_name + "/LocalLight").z_index = LIGHT_DEPTH
	$ShopFinishChunk01/AmbientLight.z_index = LIGHT_DEPTH + 1
	_atmosphere.sign_anchor = SIGN_WORLD
	# Between the painted room and the actors, including anyone at the sign.
	_atmosphere.z_index = -1
	add_child(_atmosphere)

func _process(_delta: float) -> void:
	var feet := PackedVector2Array()
	for actor in get_tree().get_nodes_in_group(&"player"):
		if actor is Player and actor.get_viewport() == get_viewport():
			_update_actor_depth(actor)
			if not actor.is_seated() and actor.is_visible_in_tree():
				feet.append(to_local(actor.global_position).round())
	for actor in get_children():
		if actor is ClientActor:
			_update_actor_depth(actor)
			if actor.state in [ClientActor.St.ENTERING, ClientActor.St.TO_WAIT,
					ClientActor.St.TO_DESK, ClientActor.St.LEAVING] and actor.is_visible_in_tree():
				feet.append(actor.position.round())
	_atmosphere.set_standing_feet(feet)

func _update_actor_depth(actor: Node2D) -> void:
	var sprite := actor.get_node(^"Sprite2D") as Sprite2D
	sprite.z_index = int(actor.global_position.y * DEPTH_STEPS_PER_PIXEL)
	# The chair arms extend into both side aisles. At seat height, only the
	# occupants belong behind them. Keep normal depth north of the seat centres.
	var column := cell_of(actor.global_position).x
	if column == WEST_AISLE_COLUMN or column == EAST_AISLE_COLUMN:
		if actor.global_position.y >= world_of(WAITING_SEAT_LEFT).y:
			sprite.z_index = maxi(sprite.z_index, get_node(WAITING_RAIL).z_index + 1)
	sprite.set_meta(&"depth_room", get_instance_id())
	if not _depth_actors.has(sprite):
		_depth_actors.append(sprite)

func _exit_tree() -> void:
	# The persistent player survives room changes. Do not carry shop depth into
	# another map or overwrite a newer shop instance's ownership during a reload.
	for sprite in _depth_actors:
		if is_instance_valid(sprite) and sprite.get_meta(&"depth_room", 0) == get_instance_id():
			sprite.z_index = 0
			sprite.remove_meta(&"depth_room")

## Where a client stands just inside the front door.
func entrance_world() -> Vector2:
	return Vector2(168, 184)

## The client's side of the consultation desk.
func desk_world() -> Vector2:
	return world_of(CLIENT_DESK_CHAIR)

func client_desk_chair_world() -> Vector2:
	return world_of(CLIENT_DESK_CHAIR)

## Clients need navigable seat endpoints; players collide with all chair bases.
## Snapshot each cell before a synchronous query so existing NPC temporary
## occupancy is preserved, not cleared when the player query finishes.
func player_nav_path(from_w: Vector2, to_w: Vector2) -> PackedVector2Array:
	var previous: Dictionary = {}
	var chair_cells: Array[Vector2i] = [CLIENT_DESK_CHAIR, ORACLE_DESK_SEAT,
		WAITING_SEAT_LEFT, WAITING_SEAT_RIGHT]
	for cell in chair_cells:
		previous[cell] = not is_walkable(cell)
		set_temp_solid(cell, true)
	var path := nav_path(from_w, to_w)
	for cell in chair_cells:
		set_temp_solid(cell, previous[cell])
	return path

func oracle_desk_seat_world() -> Vector2:
	return world_of(ORACLE_DESK_SEAT)

## Where a departing client walks to leave.
func exit_world() -> Vector2:
	return Vector2(168, 208)

func back_room_door_world() -> Vector2:
	return world_of(BACK_ROOM_DOOR_CELL)

func desk_rect_world() -> Rect2:
	return Rect2(Vector2(DESK_RECT.position) * T, Vector2(DESK_RECT.size) * T)

func ledger_interaction_world() -> Vector2:
	return LEDGER_INTERACTION_WORLD

func evidence_interaction_world() -> Vector2:
	return EVIDENCE_INTERACTION_WORLD

func coin_box_interaction_world() -> Vector2:
	return COIN_BOX_INTERACTION_WORLD

func _paint() -> void:
	var tiles: TileMapLayer = $Tiles
	for y in LAYOUT.size():
		var line: String = LAYOUT[y]
		for x in line.length():
			var ch: String = line[x]
			tiles.set_cell(Vector2i(x, y), 0, _atlas(ch))

func _lay_out_collision() -> void:
	# The top four rows are the back wall, windows and shelving—not floor. The
	# old greybox left rows 1–3 open, which is why the player could enter them.
	_fill_rect(Rect2i(0, 0, COLS, 4))

	# Side walls and the street-facing wall. The two-cell south opening is the
	# visible front door; the back-room doorway now matches the painted door.
	for y in range(4, ROWS):
		_solid[Vector2i(0, y)] = true
		_solid[Vector2i(COLS - 1, y)] = true
	for x in COLS:
		if x not in [STREET_DOOR_CELL.x, STREET_DOOR_CELL.x + 1]:
			_solid[Vector2i(x, ROWS - 1)] = true

	# Consultation tabletop, wall cabinets and waiting-room tea table. Chair
	# cells remain on the navigation grid because an occupant snaps into them;
	# their small physical bases live on the player-only chair collision layer.
	_fill_rect(DESK_RECT)
	# Individual north-wall fixtures extend below the structural wall. These
	# extra footprints keep the player's feet below their painted bases instead
	# of letting the sprite appear embedded in a cupboard or planter.
	# Stop at x=96, matching the cupboard canvas. Columns 6 and 7 are visible
	# floor beside it; the old extra column blocked the reported northbound walk.
	_fill_rect(CUPBOARD_FOOTPRINT)
	_fill_rect(Rect2i(13, 4, 4, 2))
	_fill_rect(Rect2i(19, 4, 2, 3))
	_fill_rect(RIGHT_CONSOLE_FOOTPRINT)
	_solid[WAITING_PLANTER_CELL] = true
	_fill_rect(Rect2i(1, 4, 1, 8))
	_fill_rect(Rect2i(20, 4, 1, 8))
	_fill_rect(Rect2i(4, 7, 1, 2))
	_solid[Vector2i(1, 11)] = true
	_solid[Vector2i(20, 11)] = true

func _fill_rect(rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			_solid[Vector2i(x, y)] = true

func _build_collision() -> void:
	var walls: StaticBody2D = $Walls
	for cell: Vector2i in _solid:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(T, T)
		var collision := CollisionShape2D.new()
		collision.shape = shape
		collision.position = world_of(cell)
		walls.add_child(collision)

func _atlas(ch: String) -> Vector2i:
	match ch:
		"#": return Vector2i(2, 0)
		"=": return Vector2i(1, 2)
		"~": return Vector2i(0, 1)
		"|": return Vector2i(1, 1)
		"m": return Vector2i(2, 1)
	return Vector2i(0, 0)

func _furnish() -> void:
	_door(Vector2(168, 214), &"lantern_market", &"from_shop", &"up")
	_door(back_room_door_world(), &"back_room", &"from_shop", &"up")

	# These probes sit on the reachable front edges of the objects they name.
	# The previous appointments probe was over the left cupboard, which both
	# looked wrong and encouraged the player to push into that furniture.
	_inter(LEDGER_INTERACTION_WORLD, "Open the ledger", &"prophecies")
	_inter(CRYSTAL_INTERACTION_WORLD, "Gaze into the crystal lens", &"prophecies")
	_inter(APPOINTMENTS_INTERACTION_WORLD, "Review the appointment book", &"appointments")
	_inter(CITY_MAP_INTERACTION_WORLD, "Study the city map", &"city")
	_inter(EVIDENCE_INTERACTION_WORLD, "Check the evidence drawer", &"company")
	_inter(COIN_BOX_INTERACTION_WORLD, "Open the coin box", &"company")

	# Chunk 05 owns both chair-front depth masks. The Seat nodes keep only the
	# sit/stand, facing and occupancy rules, so old whole-room pixels cannot
	# reappear above the new chairs.
	_add_seat(WAITING_SEAT_LEFT, &"right", Vector2(0, 22), Rect2())
	_add_seat(WAITING_SEAT_RIGHT, &"left", Vector2(0, 22), Rect2())
	_add_seat(
		ORACLE_DESK_SEAT,
		&"down",
		Vector2(-18, 0),
		Rect2(),
		"Sit at your desk",
		"OracleDeskSeat",
	)
	$OracleDeskSeat.work_route = &"prophecies"
	# Clients walk to this painted consultation chair and snap into place, so its
	# nav cell must remain open. They ignore layer 6; the player does not. This
	# matches the same split used by Seat without turning a client-only chair into
	# another player interaction.
	_add_player_only_blocker(
		"ClientDeskChairSolid",
		world_of(CLIENT_DESK_CHAIR) + Vector2(0, 2),
		Vector2(14, 10),
	)

	var shop_sign := INTER.instantiate()
	shop_sign.kind = "toggle_shop"
	shop_sign.position = SIGN_WORLD
	add_child(shop_sign)

	_spawn(Vector2(168, 168), &"start", "down")
	_spawn(Vector2(168, 200), &"from_street", "up")
	_spawn(Vector2(280, 88), &"from_back", "down")

func _door(pos: Vector2, loc: StringName, spawn_id: StringName, face: StringName) -> void:
	var d := DOOR.instantiate()
	d.target_location = loc
	d.target_spawn = spawn_id
	d.enter_facing = face
	d.position = pos
	add_child(d)

func _inter(pos: Vector2, label: String, route: StringName) -> void:
	var i := INTER.instantiate()
	i.prompt = label
	i.route = route
	i.position = pos
	add_child(i)

func _add_seat(
	cell: Vector2i,
	facing: StringName,
	exit_offset: Vector2,
	front_region: Rect2,
	prompt: String = Seat.DEFAULT_PROMPT,
	seat_name: String = "") -> void:
	var seat := SEAT.instantiate() as Seat
	seat.name = seat_name if not seat_name.is_empty() else "Seat_%d_%d" % [cell.x, cell.y]
	seat.sit_prompt = prompt
	seat.setup(self, cell, facing, exit_offset, $Background.texture, front_region)
	add_child(seat)

func _spawn(pos: Vector2, id: StringName, face: String) -> void:
	var s := SpawnPoint.new()
	s.name = id
	s.facing = face
	s.position = pos
	$Spawns.add_child(s)

func _add_player_only_blocker(body_name: String, pos: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = body_name
	body.collision_layer = 32
	body.collision_mask = 0
	body.position = pos
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
