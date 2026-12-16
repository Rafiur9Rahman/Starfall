extends RefCounted
## Waiting nook and foreground furniture. Outlines are traced in shop_atlas
## pixels, clockwise from above. Heights use the same projected pixel units.

const EMPTY_CHAIR := [94,645, 156,628, 232,668, 235,682, 162,719, 94,700]
const OCCUPIED_CHAIR := [344,646, 400,629, 477,654, 477,687, 408,711, 344,680]
const TEA_TABLE := Rect2(247, 659, 95, 38)
const SIDEBOARD := Rect2(1575, 646, 97, 119)
const CONSOLE := [1374,760, 1532,743, 1672,877, 1672,915, 1491,915, 1374,777]
const PLANT_STAND := Rect2(0, 880, 264, 154)

const SEAT_H := 76.0
const RAIL_H := 31.0
const ARM_H := 96.0
const BACK_H := 155.0
const BACK_BASE_H := 64.0
const BACK_LEAN := 14.0
const FAR_ARM_BASE_H := 68.0
const FOOT_H := 39.0
const TABLE_H := 78.0
const CONSOLE_H := 159.0
const DRAWERS_H := 196.0
const STAND_H := 52.0
const MARA_DEPTH := 668.0
const APRON_DEPTH := 707.0
const CUP_DEPTH := 672.0
const STEAM_SWAY_PX := 3.0
const STEAM_HALF_PERIOD := 1.9
const ROUND_SEGMENTS := 12
const LANTERN_SEGMENTS := 8
const TEA_TABLE_DEPTH := 678.0
const LANTERN_DEPTH := 774.0


func build(m) -> void:
	_armchairs(m)
	_mara(m)
	_tea_table(m)
	_drawers(m)
	_console(m)
	_plant_stand(m)


func _armchairs(m) -> void:
	m.hull("Empty armchair", EMPTY_CHAIR, BACK_H)
	m.hull("Mara's armchair", OCCUPIED_CHAIR, BACK_H)
	m.shadow(165, 684, 90, 46)
	m.shadow(412, 678, 85, 44)
	for foot in [Vector2(102, 700), Vector2(162, 719), Vector2(231, 681),
			Vector2(350, 680), Vector2(408, 711), Vector2(469, 688)]:
		_leg(m, "Brass foot", foot, 14, 7, FOOT_H)

	# Lean each curved back out over the rear feet. Both chairs use the
	# same dimensions but the painted outlines differ on the two sides.
	_slab(m, "Empty chair back", [78,533, 101,515, 124,502, 145,494, 161,494,
		168,500, 164,510, 147,511, 121,521, 94,540, 82,537], BACK_H, BACK_BASE_H, BACK_LEAN)
	_slab(m, "Occupied chair back", [400,500, 425,495, 446,501, 466,510, 486,523,
		497,532, 486,541, 467,526, 439,515, 421,508, 402,508], BACK_H, BACK_BASE_H, -BACK_LEAN)
	_slab(m, "Empty seat", [98,606, 169,576, 228,596, 240,611, 240,620,
		169,646, 151,640, 98,624], SEAT_H, RAIL_H)
	_slab(m, "Occupied seat", [341,610, 401,578, 471,601, 475,620,
		409,641, 342,627], SEAT_H, RAIL_H)
	_slab(m, "Empty far arm", [169,562, 180,557, 207,562, 232,572, 229,582,
		217,586, 171,574], ARM_H, FAR_ARM_BASE_H)
	_slab(m, "Occupied far arm", [345,575, 384,562, 408,560, 408,575,
		358,590, 345,587], ARM_H, FAR_ARM_BASE_H)
	_slab(m, "Empty near arm", [94,605, 109,598, 143,606, 160,614, 162,624,
		155,629, 137,624, 95,612], ARM_H, RAIL_H)
	_slab(m, "Occupied near arm", [406,612, 449,597, 464,592, 479,599, 479,609,
		419,629, 406,626], ARM_H, RAIL_H)


func _mara(m) -> void:
	# Her upper body sits between the arms. Bring the skirt forward over
	# the seat rail, so it stays on the cushion when the camera tilts.
	m.cut("Mara", [370,503, 375,491, 389,485, 398,481, 415,480, 416,473,
		426,467, 444,467, 445,472, 452,474, 457,482, 457,495, 451,502,
		440,505, 439,522, 428,534, 416,539, 429,545, 435,561, 435,585,
		423,594, 392,606, 361,605, 361,580, 376,560, 383,547, 391,542,
		382,536, 381,517, 373,514], MARA_DEPTH)
	m.cut("Apron", [347,613, 362,601, 390,591, 428,590, 405,610, 400,659,
		382,662, 359,655, 340,647], APRON_DEPTH)
	m.cut("Teacup", [348,555, 354,551, 379,551, 386,557, 382,572, 374,580,
		356,580, 348,570], CUP_DEPTH)
	var steam: MeshInstance3D = m.cut("Steam", [338,504, 350,504, 342,514,
		345,517, 357,520, 363,527, 362,533, 356,537, 356,544, 358,551,
		356,551, 354,547, 345,542, 345,535, 350,531, 350,526, 336,524,
		333,519, 333,512, 336,510], CUP_DEPTH)
	if Settings.reduced_motion:
		return
	# Displace the wisp in world space so it still disappears behind a visitor.
	var drift: Vector3 = m.pt(STEAM_SWAY_PX, 0) - m.pt(0, 0)
	var sway := steam.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	sway.tween_property(steam, ^"position", steam.position + drift, STEAM_HALF_PERIOD)
	sway.tween_property(steam, ^"position", steam.position, STEAM_HALF_PERIOD)


func _tea_table(m) -> void:
	m.block("Tea table", TEA_TABLE, TABLE_H)
	m.shadow(295, 681, 48, 23)
	_slab(m, "Tripod", [282,659, 307,659, 334,671, 334,679, 322,679, 306,674,
		305,693, 290,693, 288,674, 269,679, 257,679, 257,672], 10, 0)
	_turned(m, "Pedestal", 295, TEA_TABLE_DEPTH, [
		[613,19,8], [640,14,6], [646,9,4], [659,9,4], [665,18,8], [672,20,9]])
	_turned(m, "Tea table top", 295, TEA_TABLE_DEPTH, [[600,53,19], [613,52,18]])
	_turned(m, "Teapot", 286, TEA_TABLE_DEPTH, [[546,3,1], [552,5,2], [558,15,5],
		[564,17,6], [573,22,8], [588,22,8], [596,16,6], [600,18,6]])
	m.cut("Spout", [253,564, 261,561, 269,569, 275,571, 269,590,
		262,585, 259,571, 253,568], TEA_TABLE_DEPTH)
	m.cut("Handle", [300,567, 311,560, 319,564, 319,576, 312,587, 305,590,
		304,584, 312,580, 315,568, 311,566, 305,573], TEA_TABLE_DEPTH)


func _drawers(m) -> void:
	const CASE_H := 180.0
	const PLINTH_H := 34.0
	const VENEER_H := DRAWERS_H + 0.5
	const DRAWER_WIDTH := 28
	const DRAWER_HEIGHT := 40
	const DRAWER_DEPTH := 6
	const DRAWER_GAP := 2
	const FIRST_ROW_H := 168.0
	const COLUMN_STEP := Vector2(27, 16)
	const ORIGIN := Vector2(1596, 523)
	const ROWS := 4
	const COLUMNS := 3
	m.block("Apothecary cabinet", SIDEBOARD, DRAWERS_H)
	m.shadow(1630, 704, 81, 69)
	_slab(m, "Walnut case", [1577,497, 1623,481, 1672,493, 1672,552], CASE_H, 0)
	_slab(m, "Cabinet rim", [1571,476, 1672,473, 1672,541, 1571,485],
		DRAWERS_H, CASE_H)
	# The flask and open book hide part of the walnut in the painting.
	# Continue clean strips of grain into the areas revealed by a steeper view.
	m.top("Counter grain", [1571,476, 1672,473, 1672,510, 1631,503, 1624,479],
		VENEER_H, [1571,476, 1625,476, 1625,498, 1619,494, 1612,479])
	m.skin("Cabinet plinth", [m.pt(1577,682,PLINTH_H), m.pt(1672,739,PLINTH_H),
		m.pt(1672,739), m.pt(1577,682)], [1593,640, 1667,699, 1667,708, 1593,652])
	# The drawer bank recedes diagonally, so each drawer face spans two
	# depths. The gilt pulls are painted directly on the fronts.
	for row in ROWS:
		for column in COLUMNS:
			var p: Vector2 = ORIGIN + COLUMN_STEP * column + Vector2.DOWN * DRAWER_HEIGHT * row
			var x_end := minf(p.x + DRAWER_WIDTH, SIDEBOARD.end.x)
			var top: float = FIRST_ROW_H - row * DRAWER_HEIGHT
			var rise := COLUMN_STEP.y * (x_end - p.x) / DRAWER_WIDTH
			_slab(m, "Drawer", [p.x,p.y - DRAWER_DEPTH, x_end,p.y + rise - DRAWER_DEPTH,
				x_end,p.y + rise, p.x,p.y], top, top - DRAWER_HEIGHT + DRAWER_GAP)
	_turned(m, "Violet flask", 1650, 692, [[412,10,4], [416,15,5], [427,15,5],
		[431,10,4], [440,10,4], [451,21,8], [491,21,8], [496,17,7]])


func _console(m) -> void:
	const RIM_H := 137.0
	const RUNNER_H := 160.0
	const FOLIO_H := 184.0
	const PAGE_H := 172.0
	m.hull("Console", CONSOLE, CONSOLE_H)
	m.shadow(1568, 847, 190, 95)
	_leg(m, "Rear stile", Vector2(1390, 761), 40, 27, CONSOLE_H)
	_leg(m, "Left stile", Vector2(1505, 921), 43, 35, CONSOLE_H)
	_leg(m, "Right stile", Vector2(1654, 921), 36, 35, CONSOLE_H)
	_slab(m, "Carved end", [1497,726, 1660,726, 1660,748, 1497,748], CONSOLE_H, 8)
	_slab(m, "Console apron", [1382,611, 1404,612, 1511,746, 1492,746], CONSOLE_H, 75)
	_slab(m, "Console top", [1366,605, 1532,584, 1672,718, 1672,754,
		1491,754, 1366,613], CONSOLE_H, RIM_H)
	m.top("Embroidered runner", [1386,612, 1518,595, 1620,707, 1469,738,
		1421,677], RUNNER_H)
	m.skin("Silk drop", [m.pt(1421,837,CONSOLE_H), m.pt(1469,898,CONSOLE_H),
		m.pt(1469,898,136), m.pt(1453,878,53), m.pt(1437,857,62), m.pt(1421,837,100)])
	_turned(m, "Lantern", 1460, LANTERN_DEPTH, [[489,10,3], [498,14,5],
		[508,10,4], [523,36,13], [530,36,13], [535,33,12], [588,33,12],
		[599,37,14], [609,39,14], [615,36,13]], LANTERN_SEGMENTS)
	_slab(m, "Letters", [1386,576, 1429,567, 1448,581, 1391,590], 183, CONSOLE_H)
	_slab(m, "Green folio", [1436,650, 1483,630, 1521,648, 1473,671], FOLIO_H, RUNNER_H)
	_slab(m, "Botany left", [1499,695, 1556,660, 1595,674, 1548,714], PAGE_H, CONSOLE_H)
	_slab(m, "Botany right", [1548,714, 1595,674, 1640,697, 1599,735], PAGE_H, CONSOLE_H)
	_turned(m, "Crystal bowl", 1533, 805, [[621,30,11], [638,28,10], [646,21,8]])
	m.cut("Amethyst", [1510,625, 1507,597, 1513,588, 1518,600, 1520,589,
		1527,587, 1534,577, 1543,586, 1545,598, 1553,590, 1560,596, 1558,619,
		1550,627, 1531,631], 806)


func _plant_stand(m) -> void:
	m.block("Planter", PLANT_STAND, STAND_H)
	_slab(m, "Plant stand", [0,831, 280,858, 280,871, 235,941, 0,941], STAND_H, 0)
	_turned(m, "Glazed urn", 109, 949, [[855,78,27], [874,76,26], [901,66,23]])
	# Separate front and back leaf clusters straddle the pot rim.
	m.cut("Back fronds", [0,828, 17,791, 48,771, 68,771, 95,791, 108,796,
		96,765, 63,763, 77,752, 113,746, 124,759, 121,785, 131,790, 154,778,
		171,780, 162,803, 186,777, 200,769, 221,777, 241,799, 240,823,
		228,804, 200,799, 175,809, 154,858, 74,866, 50,826, 32,832, 0,875], 944)
	m.cut("Front fronds", [0,860, 23,818, 66,797, 106,806, 135,802, 178,812,
		201,826, 221,846, 215,906, 204,868, 184,848, 183,884, 154,863,
		147,909, 134,938, 122,932, 116,896, 109,904, 109,883, 121,864,
		87,846, 77,880, 65,852, 62,825, 30,851, 23,888, 13,887, 0,933], 980)


func _leg(m, label: String, foot: Vector2, width: float, depth: float, height: float) -> void:
	var left := foot.x - width * 0.5
	var right := foot.x + width * 0.5
	var front := foot.y - height
	_slab(m, label, [left,front - depth, right,front - depth, right,front, left,front], height, 0)


## A thick plank or upholstered part. A top outline supplies the footprint.
## Translating the lower ring permits sloping backs without shearing the UVs.
func _slab(m, label: String, outline: Array, top: float, bottom: float, lean := 0.0) -> void:
	var vertices := PackedVector3Array()
	var base := PackedVector3Array()
	for i in range(0, outline.size(), 2):
		var x: float = outline[i]
		var d: float = outline[i + 1] + top
		vertices.append(m.pt(x, d, top))
		base.append(m.pt(x + lean, d, bottom))
	vertices.append_array(base)
	_join_rings(m, label, vertices, base.size())


## Each profile row is [centre y in the painting, x radius, depth radius].
## Joining elliptical sections keeps the silhouette of the hand-drawn pottery.
func _turned(m, label: String, x: float, depth: float, profile: Array,
		segments := ROUND_SEGMENTS) -> void:
	var vertices := PackedVector3Array()
	for row in profile:
		var height: float = depth - row[0]
		for i in segments:
			var angle: float = TAU * i / segments
			var px: float = x + row[1] * cos(angle)
			var offset: float = row[2] * sin(angle)
			vertices.append(m.pt(px, depth + offset, height))
	_join_rings(m, label, vertices, segments)


## All bands and both caps use the same unlit paint. Share vertices around
## each ring and draw the whole solid with a single indexed surface.
func _join_rings(m, label: String, vertices: PackedVector3Array, stride: int) -> void:
	var outline := PackedVector2Array()
	var texels := PackedVector2Array()
	for i in vertices.size():
		var pixel: Vector2 = m.project(vertices[i])
		if i < stride:
			outline.append(pixel)
		texels.append(pixel / m.CANVAS)

	# Both caps have the same outline up to translation and scaling. Reverse
	# the lower cap's triangle winding and offset it to the final ring.
	var base := vertices.size() - stride
	var cap := Geometry2D.triangulate_polygon(outline)
	var indices := cap.duplicate()
	for i in range(cap.size() - 1, -1, -1):
		indices.append(base + cap[i])
	for ring in range(0, base, stride):
		for side in stride:
			var a := ring + side
			var b := ring + (side + 1) % stride
			indices.append_array(PackedInt32Array([b, a, a + stride, b, a + stride, b + stride]))

	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = texels
	data[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = surface
	part.material_override = m.paint
	m.add_child(part)
