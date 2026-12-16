extends RefCounted
## The raised trim and recessed panes share the painting's projection. Coordinates
## below are atlas landmarks. Depth is the floor row under a vertical surface.

const WALL := 320.0
const SKY := WALL - 10.0
const GLASS := SKY + 2.0
const POST := WALL + 10.0
const LANTERN_DEPTH := 616.0
const CHAIN_DEPTH := LANTERN_DEPTH - 4.0
const POST_RECESS := 6.0
const STAR_OFFSET := 4.0
const STAIR_RISE := 14.0
const FACE_GAP := 0.5
const OAK := Color("36202a")
const STONE := Color("482331")
const NIGHT := Color("14122a")
const WINDOW := Rect2(421, 0, 745, 240)

# A single transparent surface between the skyline and the wooden tracery.
# Its texel grid travels with the building when the camera moves.
const RAIN_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec2 atlas_size;
uniform vec2 spacing = vec2(24.0, 56.0);
uniform float fall_speed = 165.0;
uniform float update_rate = 18.0;
uniform float wind = 0.27;
uniform float drop_length = 12.0;
uniform vec4 ink : source_color = vec4(0.60, 0.82, 1.0, 0.38);

void fragment() {
    vec2 p = floor(UV * atlas_size);
    p.x += p.y * wind;
    p.y -= floor(TIME * update_rate) * (fall_speed / update_rate);
    vec2 cell = floor(p / spacing);
    vec2 local = mod(p, spacing);
    // Incommensurate steps keep adjacent drops out of phase.
    vec2 seed = fract(mat2(vec2(sqrt(2.0), PI), vec2(PI, sqrt(3.0))) * cell);
    vec2 offset = local - seed * (spacing - vec2(1.0, drop_length));
    float tip = clamp(offset.y / drop_length, 0.0, 1.0);
    float streak = float(abs(offset.x) < 0.5 && offset.y < drop_length);
    ALBEDO = ink.rgb;
    ALPHA = ink.a * tip * streak;
}
"""


# The builder is temporary. Let the material own the signal so the connection
# ends when the scene is unloaded and the material goes out of scope.
class RainMaterial extends ShaderMaterial:
	func watch_motion(sheet: MeshInstance3D) -> void:
		sheet.visible = not Settings.reduced_motion
		EventBus.reduced_motion_changed.connect(_set_still.bind(sheet))

	func _set_still(still: bool, sheet: MeshInstance3D) -> void:
		sheet.visible = not still


func build(m) -> void:
	_windows(m)
	_left_wall(m)
	_cupboard(m)
	_map_case(m)
	_archive(m)
	_hearth(m)


# Endpoints are (x, depth) in the ground plane. The receding sides use their
# true depth at each vertex so they remain solid when viewed off-axis.
func _angled(m, label: String, xy: Array, a: Vector2, b: Vector2, uv = null) -> void:
	var verts := []
	for i in range(0, xy.size(), 2):
		var d := remap(xy[i], a.x, b.x, a.y, b.y)
		verts.append(m.pt(xy[i], d, d - xy[i + 1]))
	m.skin(label, verts, uv)


# Extrude the front outline. The exposed top and return edges use the same
# projected texels as the face. The supporting wall closes the back.
func _relief(m, label: String, xy: Array, depth: float, thickness: float) -> void:
	var back: Vector3 = Vector3.FORWARD * (thickness / m.SCALE_Z)
	m.cut(label, xy, depth)
	for i in range(0, xy.size(), 2):
		var j := (i + 2) % xy.size()
		var a: Vector3 = m.pt(xy[i], depth, depth - xy[i + 1])
		var b: Vector3 = m.pt(xy[j], depth, depth - xy[j + 1])
		m.skin(label, [a,b,b+back,a+back])


func _windows(m) -> void:
	m.box("WindowRecess", Rect2(394, 290, 802, SKY - 290 - FACE_GAP), 0, WALL, NIGHT)
	# Replace the part of the center bay hidden by the free-standing high chair
	# with the equivalent glass, sill and wainscot from the unobstructed bay.
	m.cut("RainySkyline", [421,0, 1166,0, 1166,240, 884,240, 884,227,
		760,227, 760,240, 421,240], SKY)
	m.face("SkyBehindChair", Rect2(760,227,124,13), SKY, Rect2(760,213,124,13))
	m.face("WestPanel", Rect2(421,240,339,80), WALL)
	m.face("MiddlePanel", Rect2(760,240,124,80), WALL, Rect2(469,240,124,80))
	m.face("EastPanel", Rect2(884,240,282,80), WALL)
	var sheet: MeshInstance3D = m.face("Rain", WINDOW, GLASS)
	var rain := RainMaterial.new()
	rain.shader = Shader.new()
	rain.shader.code = RAIN_SHADER
	rain.set_shader_parameter("atlas_size", m.CANVAS)
	sheet.material_override = rain
	rain.watch_motion(sheet)

	for x in [494, 552, 764, 1020, 1072]:
		m.face("Mullion", Rect2(x, 0, 10, 240), WALL)
	m.face("Mullion", Rect2(834,0,10,227), WALL)
	m.face("MullionBase", Rect2(834,227,10,13), WALL, Rect2(834,213,10,13))
	m.face("Transom", Rect2(421,64,745,11), WALL + FACE_GAP)
	for post: Rect2 in [Rect2(394,0,30,336), Rect2(647,0,34,330),
			Rect2(934,0,29,330), Rect2(1166,0,30,320)]:
		var d := post.end.y
		var base := Rect2(post.position.x, WALL - POST_RECESS, post.size.x, d - WALL + POST_RECESS)
		m.box("Timber", base, 0, d, OAK)
		m.face("TimberGrain", post, d + FACE_GAP)
		if d > WALL:
			m.block("TimberCollision", base)
	for foot: Rect2 in [Rect2(394,284,41,52), Rect2(641,280,47,50), Rect2(926,280,46,50)]:
		m.face("BrassFoot", foot, foot.end.y + 2 * FACE_GAP)
	# The central candle overlaps the foot in the source painting.
	m.face("OakBehindCandle", Rect2(642,314,15,16), POST + 3 * FACE_GAP,
		Rect2(659,314,15,16))

	# The two sides of each draw curtain flare around their tiebacks.
	m.cut("WestDrape", [421,0, 490,0, 467,91, 444,157, 461,307, 421,307], POST)
	m.cut("DrapeLeft", [575,0, 648,0, 648,301, 608,301, 624,159, 594,85], POST)
	m.cut("DrapeRight", [678,0, 760,0, 740,78, 700,161, 714,303, 679,303], POST)
	m.cut("DrapeLeft", [861,0, 936,0, 936,300, 895,300, 911,157, 880,95], POST)
	m.cut("DrapeRight", [961,0, 1025,0, 1010,81, 982,158, 997,300, 961,300], POST)
	m.cut("EastDrape", [1100,0, 1166,0, 1166,147, 1153,147, 1118,86], POST)
	m.cut("TwinStars", [687,0, 721,0, 721,95, 739,111, 721,136,
		700,112, 713,97, 713,78, 686,87], POST + STAR_OFFSET)


func _left_wall(m) -> void:
	# The return wall fans out towards the camera, including the side window.
	m.box("WestCorner", Rect2(0, WALL, 117, 220), 0, 660, OAK)
	m.box("WindowJamb", Rect2(0, 540, 52, 114), 0, 740, OAK)
	m.block("WestWallCollision", Rect2(50, WALL, 67, 230))
	m.block("WestTrimCollision", Rect2(50, 550, 36, 65))
	_angled(m, "WindowReveal", [0,0, 52,0, 52,657, 13,746, 0,793],
		Vector2(0,793), Vector2(52,657))
	var near := Vector2(52,657)
	var far_end := Vector2(117,548)
	_angled(m, "WestPaneling", [52,0, 117,0, 117,496, 101,510, 79,530,
		87,596, 52,657], near, far_end)
	# Continue the dark paneling behind the loose armchair.
	_angled(m, "PanelBehindSeat", [79,530, 101,510, 117,496, 117,548, 87,596],
		near, far_end, [75,468, 97,448, 113,434, 113,486, 83,534])
	_angled(m, "StarBanner", [7,127, 63,122, 63,147, 56,149, 56,313,
		40,358, 15,318, 15,153, 7,153], Vector2(0,800), Vector2(64,633))
	# Only the hanging mesh carries the lamp image. Patch both sides of the
	# corner with nearby timber where the steeper camera reveals the wall.
	_angled(m, "LampBacking", [110,59, 117,59, 117,219, 103,204, 88,193,
		87,138, 103,120, 103,85, 110,85], near + Vector2.DOWN, far_end + Vector2.DOWN,
		[94,216, 100,216, 100,282, 92,275, 82,270, 82,247, 92,239, 92,227, 94,227])
	m.cut("LampBacking", [117,59, 125,59, 125,85, 133,119, 148,136, 146,196,
		130,203, 117,219], 431, [123,217, 130,217, 130,222, 136,227, 149,230,
		148,244, 134,247, 123,249])
	m.face("LanternChain", Rect2(110,59,15,75), CHAIN_DEPTH)
	m.cut("HangingLantern", [103,85, 123,85, 133,119, 148,136, 146,196,
		130,203, 117,219, 103,204, 88,193, 87,138, 103,120], LANTERN_DEPTH)


func _cupboard(m) -> void:
	m.box("OakBookcase", Rect2(117, WALL, 277, 109), 0, 450, OAK)
	m.hull("CupboardCollision", [117,WALL, 402,WALL, 402,446, 179,518, 117,497])
	m.shadow(245,467,188,44)
	m.face("BookcaseBack", Rect2(117,0,277,345), 430)
	m.face("BookcaseWestPost", Rect2(150,65,34,265), 443)
	m.face("BookcaseEastPost", Rect2(363,58,31,286), 443)
	m.cut("Cornice", [148,64, 394,57, 394,85, 151,103], 446)
	m.cut("UpperBooks", [185,106, 248,106, 258,160, 185,166], 436)
	m.cut("LowerBooks", [184,181, 242,181, 254,230, 184,243], 436)
	m.cut("Vials", [290,102, 341,101, 345,152, 290,157], 436)
	_relief(m, "UpperShelf", [183,164, 361,146, 361,163, 183,183], 447, 17)
	_relief(m, "MiddleShelf", [183,238, 360,212, 360,230, 183,254], 447, 17)
	_relief(m, "BottomShelf", [184,311, 361,280, 361,293, 184,334], 447, 17)
	m.cut("TrailingIvy", [209,27, 262,11, 304,30, 294,93, 276,181,
		260,166, 250,67, 208,69], 451)

	# Casework steps back along the side wall. Split the carcase so the
	# corners of square boxes never protrude through the angled drawers.
	m.box("DrawerChest", Rect2(117,429,283,15), 0, 106, OAK)
	m.box("DrawerReturn", Rect2(120,444,146,40), 0, 106, OAK)
	_angled(m, "DrawerSide", [117,363, 179,388, 179,518, 169,516,
		166,493, 117,493], Vector2(117,497), Vector2(179,518))
	_angled(m, "DrawerBehindSeat", [117,493, 166,493, 169,516, 117,497],
		Vector2(117,497), Vector2(179,518), [117,458, 166,458, 169,481, 117,462])
	_angled(m, "Drawers", [179,388, 402,340, 402,446, 179,518],
		Vector2(179,518), Vector2(402,446))
	m.top("OakCounter", [117,347, 391,308, 402,340, 179,388, 117,363], 130)
	m.cut("FernPot", [101,328, 106,281, 135,251, 180,245, 212,285,
		207,372, 165,374, 130,357, 128,312], 509)
	m.cut("LockBox", [206,334, 237,325, 271,329, 275,364, 226,376, 206,367], 505)
	m.cut("BoundVolumes", [282,308, 365,294, 369,347, 310,358, 282,347], 489)
	m.cut("Armillary", [301,260, 324,229, 345,231, 363,251, 350,305, 317,304], 491)


func _map_case(m) -> void:
	# The crown sits in front of three different backgrounds. Continue each
	# texture behind it where parallax would otherwise reveal a second coffer.
	# Leave overlap above the outlines for the glass-to-post depth difference
	# at the higher pitch. The bright edges of the lids end below that seam.
	var lining := POST + FACE_GAP
	m.face("GlassBehindCase", Rect2(1075,135,32,63), lining, Rect2(1075,80,32,55))
	m.face("GlassBehindCoffer", Rect2(1107,107,59,91), lining, Rect2(1107,71,59,36))
	m.face("OakBehindCase", Rect2(1166,134,57,64), lining, Rect2(1166,102,57,32))
	m.face("OakBehindParcels", Rect2(1223,113,41,85), lining, Rect2(1223,79,41,34))
	m.face("OakBehindFern", Rect2(1264,65,92,133), lining, Rect2(1220,94,46,18))
	m.hull("MapCaseCollision", [1085,WALL, 1365,WALL, 1365,410, 1328,450, 1085,420])
	m.shadow(1212,426,145,28)
	m.box("MapCabinet", Rect2(1090, WALL, 235, 98), 0, 172, OAK)
	m.box("MapCrown", Rect2(1090,404,235,14), 172, 254, OAK)
	_angled(m, "MapCase", [1088,166, 1328,169, 1328,449, 1114,425, 1088,416],
		Vector2(1088,420), Vector2(1328,450))
	_angled(m, "SideOfCase", [1328,168, 1365,167, 1365,409, 1328,449],
		Vector2(1328,450), Vector2(1365,410))
	_relief(m, "AtlasShelf", [1112,361, 1296,376, 1296,393, 1112,375], 452, 15)
	_relief(m, "NoticeFrame", [1111,199, 1297,202, 1297,382, 1111,365], 453, 14)
	m.cut("CoastalMap", [1148,223, 1243,225, 1256,345, 1151,341], 454)
	m.face("MapLight", Rect2(1159,170,39,54), 457)
	m.face("MapFoot", Rect2(1084,373,34,44), 423)
	m.face("MapFoot", Rect2(1292,407,36,42), 452)
	m.top("MapLedge", [1077,144, 1106,139, 1333,146, 1333,157, 1077,153], 286)
	_relief(m, "MapTrim", [1077,153, 1333,157, 1333,177, 1077,172], 454, 13)
	m.face("MapCoffer", Rect2(1108,115,54,30), 426)
	m.cut("Parcels", [1223,134, 1250,118, 1284,116, 1284,151, 1223,151], 436)
	m.cut("TrailingFern", [1263,113, 1286,82, 1322,69, 1362,91, 1362,148,
		1309,150, 1294,219, 1274,219, 1275,151], 458)


func _archive(m) -> void:
	m.box("EastWall", Rect2(1196,290,476,WALL - 290 - FACE_GAP), 0, WALL, OAK)
	m.cut("VaultedCeiling", [1196,0, 1672,0, 1672,153, 1498,153,
		1498,320, 1196,320], WALL)
	m.face("WallBehindHearth", Rect2(1498,153,174,167), WALL, Rect2(1506,130,50,58))
	m.block("ArchiveThreshold", Rect2(1328,WALL,170,95))
	m.block("EastJambCollision", Rect2(1470,415,28,49))
	m.top("ArchiveRug", [1381,402, 1469,410, 1465,461, 1347,447], 1)
	m.box("Stacks", Rect2(1331, WALL, 141, 56), 0, 222, NIGHT)
	m.face("ArchiveInterior", Rect2(1330,172,144,186), 377)
	_angled(m, "RecedingStacks", [1416,180, 1475,189, 1475,359, 1416,340],
		Vector2(1416,378), Vector2(1475,390))
	m.cut("InnerWall", [1327,176, 1416,176, 1416,340, 1367,404, 1327,416], 417)
	m.face("InnerLantern", Rect2(1386,270,25,55), 420)
	m.cut("Portiere", [1331,184, 1411,177, 1395,227, 1354,300,
		1365,406, 1331,410], 432)

	# Three treads and risers ascend from the purple mat.
	m.top("UpperTread", [1415,340, 1475,355, 1475,368, 1390,358], 3 * STAIR_RISE)
	_angled(m, "UpperRiser", [1390,358, 1475,368, 1475,382, 1390,372],
		Vector2(1390,400), Vector2(1475,410))
	m.top("MiddleTread", [1390,372, 1475,382, 1475,385, 1382,374], 2 * STAIR_RISE)
	_angled(m, "MiddleRiser", [1382,374, 1475,385, 1475,399, 1382,388],
		Vector2(1382,402), Vector2(1475,413))
	m.top("LowerTread", [1382,388, 1475,399, 1475,401, 1373,390], STAIR_RISE)
	_angled(m, "LowerRiser", [1373,390, 1475,401, 1475,415, 1373,404],
		Vector2(1373,404), Vector2(1475,415))

	m.box("EastJamb", Rect2(1473,353,28,108), 0, 200, OAK)
	_relief(m, "ArchiveArch", [1318,153, 1507,156, 1507,177, 1500,177,
		1500,464, 1469,464, 1469,239, 1462,214, 1448,196, 1422,183,
		1397,180, 1372,186, 1351,201, 1339,221, 1330,246, 1330,444,
		1318,444], 466, 31)
	m.face("Sconce", Rect2(1474,231,26,89), 473)
	_relief(m, "ClockCase", [1355,31, 1384,29, 1400,14, 1427,6, 1453,13,
		1475,28, 1498,29, 1498,151, 1355,151], 438, 38)
	_relief(m, "ClockDial", [1427,6, 1451,11, 1476,26, 1489,48, 1494,76,
		1487,104, 1470,124, 1449,137, 1428,141, 1400,135, 1379,119,
		1365,97, 1361,71, 1368,44, 1382,24, 1400,12], 444, 6)


func _hearth(m) -> void:
	m.hull("HearthCollision", [1499,WALL, 1672,WALL, 1672,527, 1575,527, 1499,486])
	m.shadow(1585,491,111,27)
	m.box("Flue", Rect2(1562,WALL,71,86), 0, 424, STONE)
	m.face("Chimney", Rect2(1561,0,74,154), 407)
	_relief(m, "Coping", [1553,14, 1650,14, 1650,38, 1553,38], 421, 14)
	m.box("Masonry", Rect2(1511,WALL,161,130), 0, 90, STONE)
	m.box("FireBack", Rect2(1511,450,161,23), 0, 177, STONE)
	m.face("HearthReveal", Rect2(1500,254,11,194), 460)
	# Occluded stone and wooden panelling behind the bottles and orrery.
	m.face("ChimneyBase", Rect2(1561,154,74,117), 451, Rect2(1561,42,74,112))
	m.face("BehindBottles", Rect2(1500,192,61,71), 451, Rect2(1500,132,61,60))
	m.face("BehindOrrery", Rect2(1635,154,37,119), 451, Rect2(1635,132,37,22))
	var firebox: MeshInstance3D = m.face("Firebox", Rect2(1534,303,94,150), 476)
	if not Settings.reduced_motion:
		var fire := ShaderMaterial.new()
		fire.shader = preload("res://prototype_3d/hearth.gdshader")
		fire.set_shader_parameter("atlas", m.ATLAS)
		fire.set_shader_parameter("atlas_size", m.CANVAS)
		firebox.material_override = fire
	_relief(m, "FireplaceArch", [1510,252, 1672,288, 1672,410,
		1626,410, 1626,382, 1622,361, 1611,339, 1595,324,
		1576,317, 1558,322, 1545,336, 1538,357, 1538,455, 1510,450], 500, 24)
	# Continue the brickwork under the apothecary counter and its violet flask.
	m.face("BrickReturn", Rect2(1626,410,46,66), 500, Rect2(1626,344,46,66))
	m.top("Mantelpiece", [1499,230, 1533,226, 1672,246, 1672,267, 1499,249], 247)
	_angled(m, "StoneFascia", [1499,249, 1672,267, 1672,308, 1501,264],
		Vector2(1499,496), Vector2(1672,514))
	m.cut("MantelBottles", [1519,232, 1521,193, 1548,193, 1553,161,
		1583,161, 1585,209, 1609,210, 1609,251], 497)
	m.cut("Orrery", [1608,199, 1618,172, 1646,154, 1672,173,
		1672,259, 1622,259, 1622,226], 508)
	m.top("Hearthstone", [1498,448, 1536,443, 1627,461, 1627,475,
		1575,475, 1575,502, 1498,466], 20)
	_angled(m, "StoneEdge", [1498,466, 1575,502, 1575,527, 1498,486],
		Vector2(1498,486), Vector2(1575,527))
	_angled(m, "StoneBehindCounter", [1575,475, 1672,475, 1672,536, 1575,527],
		Vector2(1575,527), Vector2(1672,536), [1569,499, 1500,466, 1500,486, 1569,523])
	m.face("HearthPost", Rect2(1510,399,29,57), 507)
	m.cut("Andirons", [1534,418, 1556,413, 1628,425, 1628,475,
		1573,475, 1534,454], 513)
