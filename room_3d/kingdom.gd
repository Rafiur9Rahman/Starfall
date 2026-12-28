extends RefCounted
## One survey in metres for terrain, walking, wayfinding and the paper atlas.
## Negative Z is north. The capital and Suncrest retain their hand-built ground.
const Road := preload("res://room_3d/suncrest_route.gd")
const Sites := preload("res://room_3d/wild_sites.gd")
const CAPITAL := Rect2(-150,-90,300,282)
const NORTH_CHANNEL := Rect2(-150,-108,300,18)
const EXTENT := Rect2(-1128,-1752,2256,2472)
const STEP := 3.0
const ROAD_RADIUS := 4.6
const COURT := 15.
const GATE_HALF := 6.
const WATERLINE := -.58
const SHORE_FLOOR := -.23
const RELIEF := "res://room_3d/kingdom_relief.res"
const CHART := "res://room_3d/kingdom_chart.res"
const STONES := "res://room_3d/kingdom_roads.res"
const WEST := Vector2(-150,78)
const EAST := Vector2(150,-15)
const PORT := Vector2(84,192)
const ENTRIES := [WEST,EAST,PORT,Road.WEST_EXIT,Road.EAST_EXIT]
const INWARDS := [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.LEFT]
const MOSS := Vector2(-780,72)
const CINDER := Vector2(-798,-1068)
const CAIRN := Vector2(24,-1482)
const CROWN := Vector2(810,-1056)
const TIDE := Vector2(876,0)
const DRIFT := Vector2(606,474)
const PLACES := {
	"Mossbell":MOSS,"Cinderstep":CINDER,"Cairnwatch":CAIRN,
	"Crownmere":CROWN,"Tideglass":TIDE,"Driftlight":DRIFT
}
const HIGHWAYS := [
	[WEST,Vector2(-204,78),Vector2(-282,113),Vector2(-357,122),Vector2(-456,85),
		Vector2(-530,44),Vector2(-621,25),Vector2(-687,45),Vector2(-738,72),MOSS],
	[MOSS,Vector2(-780,18),Vector2(-750,-64),Vector2(-686,-142),Vector2(-669,-198),
		Vector2(-681,-258),Vector2(-750,-315),Vector2(-864,-390),Vector2(-922,-482),
		Vector2(-919,-548),Vector2(-859,-636),Vector2(-733,-741),Vector2(-712,-808),
		Vector2(-726,-882),Vector2(-780,-956),Vector2(-798,-1008),CINDER],
	[CINDER,Vector2(-798,-1122),Vector2(-842,-1218),Vector2(-842,-1312),Vector2(-786,-1380),
		Vector2(-714,-1398),Vector2(-632,-1377),Vector2(-516,-1329),Vector2(-433,-1338),
		Vector2(-374,-1383),Vector2(-305,-1499),Vector2(-225,-1542),Vector2(-111,-1517),
		Vector2(-36,-1482),CAIRN],
	[CAIRN,Vector2(84,-1482),Vector2(174,-1518),Vector2(269,-1512),Vector2(358,-1464),
		Vector2(427,-1360),Vector2(515,-1320),Vector2(635,-1327),Vector2(720,-1290),
		Vector2(790,-1218),Vector2(810,-1130),CROWN],
	[CROWN,Vector2(810,-999),Vector2(772,-897),Vector2(786,-844),Vector2(879,-731),
		Vector2(928,-632),Vector2(931,-532),Vector2(885,-441),Vector2(788,-343),
		Vector2(763,-271),Vector2(783,-191),Vector2(854,-105),Vector2(876,-54),TIDE],
	[TIDE,Vector2(816,0),Vector2(730,-37),Vector2(645,-42),Vector2(555,-8),
		Vector2(499,32),Vector2(410,43),Vector2(331,5),Vector2(246,-15),EAST],
	[CINDER,Vector2(-732,-1068),Vector2(-657,-1017),Vector2(-594,-943),Vector2(-502,-920),
		Vector2(-418,-943),Vector2(-362,-942),Vector2(-284,-911),Vector2(-225,-871),
		Vector2(-166,-855),Vector2(-118,-870),Road.WEST_EXIT],
	[Road.EAST_EXIT,Vector2(201,-870),Vector2(268,-834),Vector2(357,-837),
		Vector2(435,-870),Vector2(506,-936),Vector2(566,-1017),Vector2(631,-1056),
		Vector2(701,-1065),Vector2(751,-1056),CROWN],
	[PORT,Vector2(84,252),Vector2(168,336),Vector2(279,336),Vector2(417,474),DRIFT],
	[DRIFT,Vector2(693,474),Vector2(798,369),Vector2(798,255),Vector2(876,177),TIDE]
]
const LANDINGS := {
	"Mossbell":"Bell Landing", "Cinderstep":"Public Forge", "Cairnwatch":"Beacon Hearth",
	"Crownmere":"Arch Court", "Tideglass":"Lighthouse Square", "Driftlight":"Star Pier"
}
const ENDPOINTS := [
	["Starfall","Mossbell"],["Mossbell","Cinderstep"],["Cinderstep","Cairnwatch"],
	["Cairnwatch","Crownmere"],["Crownmere","Tideglass"],["Tideglass","Starfall"],
	["Cinderstep","Suncrest"],["Suncrest","Crownmere"],["Starfall","Driftlight"],["Driftlight","Tideglass"]
]
const MILE_NAMES := ["Bellwood Way","Forest Pass","Copper Ascent","The High Pass",
	"The Old Road","Pier Walk","Foundry Trail","Kingsway","Lantern Causeway","Island Steps"]
const SEA_START := 8
const ISLAND_RADII := Vector2(132,105)
const CITY_REACH := 58.0
const COURT_LANE := 2.85
const LANDMARK := Vector2(11,-11)
const INNER := 19.
const ROW := 30.
const FACADES := [-30.,-20.,-10.,10.,20.,30.]
const STREET := 24.
# All approaches meet an open court. Rows face its side streets with
# a walk to each door and an outer bypass around the feature tower.
static func lanes(centre:Vector2) -> Array:
	var paths := []
	for side:float in [-1.,1.]:
		var near := centre+Vector2(0.,side*INNER)
		paths.append([centre,near])
		paths.append([near-Vector2.RIGHT*ROW,near+Vector2.RIGHT*ROW])
		for x:float in FACADES:
			paths.append([near+Vector2.RIGHT*x,centre+Vector2(x,side*(ROW-2.))])
		var cross := centre+Vector2(side*STREET,0.)
		paths.append([centre,cross])
		paths.append([cross-Vector2.DOWN*INNER,cross+Vector2.DOWN*INNER])
		for z in [-10.,10.]:
			paths.append([cross+Vector2.DOWN*z,centre+Vector2(side*31.,z)])
	return paths
const RELIEF_VERSION := 6
const CLIFF_GRADE := 1.16
const FIELD_SIZE := Vector2i(EXTENT.size)+Vector2i.ONE
const MASK_OFFSET := 8.
const MASK_SPAN := 16.
static var _land: Image
static var _pavers: Image
static var _paper: Texture2D
static var _limits:Image

static func survey_key() -> int:
	return hash([RELIEF_VERSION,CLIFF_GRADE,SHORE_FLOOR,STEP,EXTENT,HIGHWAYS,ROAD_RADIUS,COURT,PLACES,Road.TERRACES,Road.VILLAGE_PLOTS,Road.WEST_LANE,Road.EAST_LANE,CAPITAL,
			COURT_LANE,lanes(Vector2.ZERO),ISLAND_RADII,Sites.OFFSET,Sites.PATHS,Sites.SIGNS,Sites.TRACK_WIDTH])

static func chart() -> Texture2D:
	if _paper==null:
		_paper = ImageTexture.create_from_image(load(CHART))
	return _paper

static func relief() -> Image:
	if _land == null:
		_land = load(RELIEF)
	return _land

static func stones() -> Image:
	if _pavers == null:
		_pavers = load(STONES)
	return _pavers

static func central(p: Vector2) -> bool:
	return absf(p.x)<=CAPITAL.end.x and p.y>=NORTH_CHANNEL.position.y and p.y<=CAPITAL.end.y

static func outer(p: Vector2) -> bool:
	if central(p):
		return false
	return p.y>CAPITAL.end.y or p.x<Road.LAND.position.x or p.x>Road.LAND.end.x or p.y<Road.LIMIT

static func margin(p: Vector2) -> float:
	if not EXTENT.has_point(p):
		return MASK_OFFSET
	return MASK_OFFSET-stones().get_pixelv(Vector2i((p-EXTENT.position).round())).r*MASK_SPAN

# Small additions to the stone distance field for public porches, made
# before the foothills texture and local grass are created. Preserve the
# danger track channel and the baked map on disk. Half extents in metres.
const PAVE_MARGIN := 2.
static func pave(centre:Vector2,forward:Vector2,half:Vector2) -> void:
	if not outer(centre):
		return
	var mask := stones()
	var radius := half.length()+PAVE_MARGIN
	var right := forward.orthogonal()
	for x in range(floori(centre.x-radius),ceili(centre.x+radius)+1):
		for z in range(floori(centre.y-radius),ceili(centre.y+radius)+1):
			var delta := Vector2(x,z)-centre
			var depth := maxf(absf(delta.dot(right))-half.x,absf(delta.dot(forward))-half.y)
			if depth>PAVE_MARGIN:
				continue
			var cell := Vector2i(x,z)-Vector2i(EXTENT.position)
			var tile := mask.get_pixelv(cell)
			tile.r = maxf(tile.r,(MASK_OFFSET-depth)/MASK_SPAN)
			mask.set_pixelv(cell,tile)

static func ground(p:Vector2) -> Vector3:
	return Vector3(p.x,height(p),p.y) if outer(p) else Road.ground(p)

static func height(p: Vector2) -> float:
	return sample(relief(),p)

static func sample(map:Image,p:Vector2) -> float:
	# Same NW–SE diagonal as the moving terrain mesh. Bilinear height
	# would lift a planted foot away from the rock at a sharp crease.
	var uv := (p-EXTENT.position)/STEP
	var cell := Vector2i(uv.floor())
	if cell.x<0 or cell.y<0 or cell.x>=map.get_width()-1 or cell.y>=map.get_height()-1:
		return WATERLINE-3.
	var f := uv-Vector2(cell)
	var a := map.get_pixelv(cell).r
	var c := map.get_pixelv(cell+Vector2i.ONE).r
	if f.x>f.y:
		return a*(1.-f.x)+c*f.y+map.get_pixelv(cell+Vector2i.RIGHT).r*(f.x-f.y)
	return a*(1.-f.y)+c*f.x+map.get_pixelv(cell+Vector2i.DOWN).r*(f.y-f.x)

static func grade(p: Vector2) -> Basis:
	const SAMPLE := .25
	var right := Vector3(2*SAMPLE,height(p+Vector2.RIGHT*SAMPLE)-height(p-Vector2.RIGHT*SAMPLE),0)
	var back := Vector3(0,height(p+Vector2.DOWN*SAMPLE)-height(p-Vector2.DOWN*SAMPLE),2*SAMPLE)
	var up := back.cross(right).normalized()
	return Basis(Quaternion(Vector3.UP,up))

static func limits() -> Image:
	if not _limits:
		_limits = Image.create_from_data(FIELD_SIZE.x,FIELD_SIZE.y,false,Image.FORMAT_R8,relief().get_meta(&"limits"))
	return _limits

static func open_ground(at: Vector2) -> bool:
	if not EXTENT.grow(-STEP).has_point(at):
		return false
	return limits().get_pixelv(Vector2i((at-EXTENT.position).round())).r==0. and height(at)>=SHORE_FLOOR

static func district(at: Vector2) -> String:
	for key in PLACES:
		if at.distance_squared_to(PLACES[key])<=CITY_REACH*CITY_REACH:
			return key
	if at.y>225.:
		return "Driftlight Isle" if ((at-DRIFT)/ISLAND_RADII).length()<1. else "Lantern Sea"
	if at.y<-1248.:
		return "Beacon Heights"
	if at.x<-380.:
		return "Iron Hills" if at.y<-790. else "Bellwood Forest"
	if at.x>420.:
		return "The Old March" if at.y<-573. else "Tideglass Downs"
	return "Starfall Wilds"
