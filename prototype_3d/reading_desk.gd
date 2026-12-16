extends RefCounted
## The silhouettes and surface landmarks below are measured in shop_atlas.png.
## Heights and footprints are in the same projected units as ShopMesh.

const DESK := Rect2(588, 498, 482, 74)
const READER := Rect2(747, 428, 153, 66)
const GUEST := [723,646, 752,617, 844,627, 850,637, 817,667, 723,659]
const TABLE_H := 122.0
const APRON_H := 105.0
const READER_H := 206.0
const GUEST_H := 176.0
const SKIN := 0.5
const RUNNER_H := TABLE_H + SKIN
const WOOD := Color("512836")
const VELVET := Color("681934")
const TURN_SIDES := 24
const LATITUDES := 16
const ORB_RADIUS := 25.0
const ORB_CENTER := Vector3(832, 540, 157) # x, depth, height

func build(m) -> void:
	_reader_chair(m)
	_table(m)
	_guest_chair(m)
	_crystal(m)
	_candle(m, 625, 552, 344, 367, 394)
	_candle(m, 649, 548, 318, 345, 379)
	_candle(m, 674, 542, 339, 362, 388)
	_chest(m)
	_journal(m)

func _table(m) -> void:
	m.block("ReadingDesk", DESK, TABLE_H)
	m.shadow(830, 546, 288, 66, 0.7)
	for x in [592, 974]:
		m.box("OakPedestal", Rect2(x, 502, 94, DESK.end.y - 502 - SKIN), 0, APRON_H, WOOD)
		m.face("GiltPanel", Rect2(x, 468, 94, 104), DESK.end.y)
		m.shadow(x + 47, 561, 80, 29)
	# The modesty panel is recessed between the two plinths. Reuse the right
	# carving behind the guest chair so its crest isn't painted onto the desk.
	m.box("OakPanel", Rect2(685, 514, 290, 38 - SKIN), 0, APRON_H, WOOD)
	m.face("RightCarving", Rect2(899, 468, 75, 84), 552)
	m.face("LeftCarving", Rect2(686, 468, 87, 84), 552, [974,468, 899,468, 899,552, 974,552])
	m.face("HiddenPanel", Rect2(773, 468, 126, 84), 552, Rect2(896, 512, 12, 39))
	m.box("WritingSurface", Rect2(623, 499, 416, 73), APRON_H, TABLE_H - SKIN, WOOD)
	m.top("PolishedOak", [600,392, 622,392, 627,376, 1039,376, 1046,392,
		1053,392, 1080,451, 579,451], TABLE_H)
	m.face("Bevel", Rect2(579, 451, 501, 17), 573)
	m.top("SilkRunner", [770,376, 886,376, 899,451, 770,451], RUNNER_H)
	# Reuse neighbouring strips of cloth and wood under the taller pieces.
	# Otherwise tilting the camera reveals the same object twice.
	m.top("UnderCrystal", [807,376, 856,376, 856,405, 807,405], RUNNER_H + SKIN,
		[797,376, 806,376, 806,400, 797,400])
	m.top("UnderCandles", [624,376, 685,376, 685,404, 615,404, 619,392], TABLE_H + SKIN,
		[688,376, 694,376, 694,404, 688,404, 688,392])
	m.top("UnderCoffer", [701,382, 746,382, 746,397, 696,397], TABLE_H + SKIN,
		[713,378, 747,378, 747,382, 713,382])
	m.top("UnderJournal", [911,376, 991,376, 992,383, 911,383], TABLE_H + SKIN,
		[892,376, 909,376, 909,383, 892,383])
	m.top("UnderQuill", [1000,376, 1010,376, 1010,387, 1000,387], TABLE_H + SKIN,
		[1010,376, 1019,376, 1019,387, 1010,387])
	m.cut("HangingSilk", [770,450, 899,450, 899,510, 839,537, 770,504], 574)
	# Mirror the embroidery where the guest chair obscures the left hem.
	m.cut("LeftHem", [770,486, 779,486, 800,492, 824,501, 824,530, 770,505], 574 + SKIN,
		[899,486, 890,486, 869,492, 845,501, 845,530, 899,505])
	for tip in [Vector2(830,536), Vector2(840,546), Vector2(848,549),
			Vector2(861,544), Vector2(874,539), Vector2(888,534)]:
		m.face("Tassel", Rect2(tip.x - 4, tip.y - 20, 8, 21), 574 - SKIN)

func _reader_chair(m) -> void:
	m.block("ReadersChair", READER, READER_H)
	m.shadow(824, 464, 102, 42)
	for x in [764, 867]:
		for d in [435, 480]:
			m.box("ArmchairFoot", Rect2(x, d, 13, 8), 0, 64, WOOD)
	m.box("TuftedSeat", Rect2(758, 437, 129, 54), 57, 71, VELVET)
	m.top("SeatVelvet", [785,368, 859,368, 859,418, 785,418], 71 + SKIN,
		[788,365, 806,365, 806,375, 788,375])
	m.box("HighBack", Rect2(778, 429, 89, 9), 66, 176, WOOD)
	m.cut("StarBack", [762,259, 768,253, 787,253, 790,248, 801,243, 807,243,
		814,235, 834,235, 843,239, 850,243, 855,253, 875,253, 881,259,
		881,290, 877,290, 877,305, 874,306, 869,377, 774,377, 769,306,
		767,306, 767,290, 762,290], 439)
	m.cut("GiltCrest", [762,259, 763,251, 771,246, 788,246, 790,240, 805,235,
		814,230, 834,228, 844,232, 852,238, 855,246, 874,246, 881,252, 881,259,
		875,254, 855,254, 850,244, 843,240, 834,236, 814,236, 807,244,
		801,244, 790,249, 787,254, 768,254], 440)
	# Expose velvet behind the orb if the camera pitch changes.
	m.face("Tuft", Rect2(806, 358, 52, 19), 440, Rect2(806, 337, 52, 19))
	for x in [761, 863]:
		m.box("Armrest", Rect2(x, 459, 22, 17), 66, 118, VELVET)
	m.top("LeftVelvet", [765,337, 780,337, 787,344, 787,358, 746,358, 747,348], 120)
	m.top("RightVelvet", [863,337, 881,337, 895,344, 901,358, 859,358], 120)
	m.cut("LeftScroll", [746,357, 753,351, 774,352, 787,358, 787,376, 752,376, 746,370], 479)
	m.cut("RightScroll", [859,358, 876,352, 894,351, 901,357, 901,370, 895,376, 859,376], 479)

func _guest_chair(m) -> void:
	m.hull("GuestChair", GUEST, GUEST_H)
	m.shadow(799, 646, 104, 33, 0.65)
	# The guest chair is turned slightly. The four feet are at different depths.
	for leg in [Rect2(723,605,15,54), Rect2(802,610,16,57),
			Rect2(750,601,13,28), Rect2(836,578,14,59)]:
		m.box("ChairLeg", Rect2(leg.position.x, leg.end.y - 7, leg.size.x, 7 - SKIN), 0, 57, WOOD)
		m.face("PolishedFoot", leg, leg.end.y)
	m.top("GuestCushion", [754,546, 843,556, 851,561, 850,568, 817,597, 726,590], 70)
	m.skin("SeatRail", [m.pt(817,667,70), m.pt(850,638,70),
		m.pt(850,638,56), m.pt(817,667,51)])
	m.box("GuestBack", Rect2(731, 648, 79, 9), 54, 148, WOOD)
	var back := []
	for p in [Vector2(712,498), Vector2(721,495), Vector2(727,495), Vector2(737,490),
			Vector2(749,490), Vector2(750,487), Vector2(778,487), Vector2(797,493),
			Vector2(821,502), Vector2(823,507), Vector2(817,615), Vector2(724,606)]:
		var d: float = remap(p.x, 730, 810, 659, 667)
		back.append(m.pt(p.x, d, d - p.y))
	m.skin("VelvetAndWalnut", back)

func _crystal(m) -> void:
	var profile := []
	# Model a world-space sphere. A world unit projects to fewer pixels on
	# the vertical axis, so a circular profile in atlas units would bulge.
	for i in LATITUDES + 1:
		var a := PI * i / LATITUDES
		var h: float = ORB_CENTER.z + ORB_RADIUS * cos(a) * m.SCALE_Y / m.SCALE_X
		profile.append(Vector2(ORB_RADIUS * sin(a), ORB_CENTER.y - h))
	_turn(m, "Crystal", ORB_CENTER.x, ORB_CENTER.y, profile)
	_turn(m, "BrassCradle", 832, 540, [Vector2(0,395), Vector2(26,395), Vector2(26,398),
		Vector2(13,406), Vector2(13,412), Vector2(18,415), Vector2(16,417)])
	m.cut("LeftClaw", [816,405, 822,409, 817,424, 811,429, 808,425], 552)
	m.cut("RightClaw", [844,408, 850,405, 856,426, 852,429, 848,424], 552)

func _candle(m, x: float, d: float, tip: float, wax: float, cup: float) -> void:
	var base := d - TABLE_H
	var stem := (cup + base) * 0.5
	_turn(m, "Candle", x, d, [Vector2(0,tip), Vector2(4,tip + 14), Vector2(1,wax - 5),
		Vector2(1,wax), Vector2(8,wax), Vector2(8,cup), Vector2(13,cup),
		Vector2(12,cup + 4), Vector2(6,cup + 8), Vector2(6,stem - 4), Vector2(8,stem),
		Vector2(5,stem + 4), Vector2(8,base - 6), Vector2(13,base - 4), Vector2(13,base)])

func _chest(m) -> void:
	m.box("Coffer", Rect2(701, 540, 38, 9), TABLE_H, 151, WOOD)
	m.face("BrassLatch", Rect2(696, 398, 45, 30), 550)
	m.skin("CofferLid", [m.pt(701,538,155), m.pt(746,538,155),
		m.pt(741,550,152), m.pt(696,550,152)])
	m.skin("CofferEnd", [m.pt(741,550,152), m.pt(746,538,155),
		m.pt(746,538,TABLE_H), m.pt(741,550,TABLE_H)])

func _journal(m) -> void:
	m.top("Binding", [905,386, 991,385, 1008,423, 917,423], 127)
	m.face("Leather", Rect2(917, 423, 91, 5), 550)
	# Each page has a raised shoulder and a valley along the spine.
	const PAGE_EDGE := [Vector2(923,413), Vector2(937,410), Vector2(951,409),
		Vector2(962,415), Vector2(970,410), Vector2(981,408), Vector2(1002,412)]
	const BOOK_FRONT := 548
	const BOOK_DEPTH := 35
	const BOOK_SLANT := 12
	for i in PAGE_EDGE.size() - 1:
		var a: Vector2 = PAGE_EDGE[i]
		var b: Vector2 = PAGE_EDGE[i + 1]
		m.skin("OpenPage", [m.pt(a.x - BOOK_SLANT,BOOK_FRONT - BOOK_DEPTH,BOOK_FRONT - a.y),
			m.pt(b.x - BOOK_SLANT,BOOK_FRONT - BOOK_DEPTH,BOOK_FRONT - b.y),
			m.pt(b.x,BOOK_FRONT,BOOK_FRONT - b.y), m.pt(a.x,BOOK_FRONT,BOOK_FRONT - a.y)])
		m.cut("PageEdges", [a.x,a.y, b.x,b.y, b.x,422, a.x,422], BOOK_FRONT)
	m.skin("GiltEdge", [m.pt(911,513,135), m.pt(923,548,135),
		m.pt(923,548,126), m.pt(911,513,126)])
	_turn(m, "Ink", 1022, 532, [Vector2(0,386), Vector2(8,386), Vector2(7,393),
		Vector2(12,399), Vector2(13,408), Vector2(12,410)])
	_turn(m, "PenRest", 1003, 517, [Vector2(0,387), Vector2(8,389), Vector2(9,395)])
	m.cut("Quill", [999,390, 1003,377, 1003,363, 1009,350, 1017,340, 1033,331,
		1035,333, 1035,343, 1030,348, 1032,351, 1025,355, 1029,356, 1023,362,
		1024,364, 1018,369, 1006,379, 1002,391], 519)

## Revolve (radius, projected centreline y) pairs around world Y. Project
## each vertex back into the atlas so the glints stay on the curved mesh.
func _turn(m, label: String, x: float, d: float, profile: Array) -> void:
	var vertices := PackedVector3Array()
	var texels := PackedVector2Array()
	var indices := PackedInt32Array()
	for ring in profile.size():
		var r: Vector2 = profile[ring]
		for side in TURN_SIDES:
			var angle := TAU * side / TURN_SIDES
			var p: Vector3 = m.pt(x + r.x * cos(angle), d + r.x * sin(angle) * m.SCALE_Z / m.SCALE_X, d - r.y)
			vertices.append(p)
			texels.append(m.project(p) / m.CANVAS)
			if ring == 0:
				continue
			var a := (ring - 1) * TURN_SIDES + side
			var b := (ring - 1) * TURN_SIDES + (side + 1) % TURN_SIDES
			indices.append_array(PackedInt32Array([a, b, b + TURN_SIDES, a, b + TURN_SIDES, a + TURN_SIDES]))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = texels
	data[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var obj := MeshInstance3D.new()
	obj.name = label
	obj.mesh = surface
	obj.material_override = m.paint
	m.add_child(obj)
