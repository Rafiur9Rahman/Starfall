extends RefCounted
## Survey in metres. Map north is -Z, with the shop on the north side
## of the market. Roads, river meshes, collision and the HUD use this plan.
const Suncrest := preload("res://room_3d/suncrest_route.gd")
const Region := preload("res://room_3d/kingdom.gd")
const WEST := Region.CAPITAL.position.x
const EAST := Region.CAPITAL.end.x
const NORTH := Suncrest.MOUTH.y
const OLD_QUAY := 120.0
const SOUTH := Region.CAPITAL.end.y
const GARDENS := Vector2(-53,151)
const SOUTH_GATE := Vector2(84,151)
# The north-south lane between the bandstand gardens and packing shed.
const QUAY_WEST := -10.
const BOULEVARDS := [
	[Region.WEST,Vector2(-126,78),Vector2(-116,79),Vector2(-112,79),Vector2(-112,76)],
	[Vector2(-141,OLD_QUAY),Vector2(-130,139),Vector2(-116,150),Vector2(-92,151),
		Vector2(-76,151),GARDENS,Vector2(-10,151),Vector2(28,151),Vector2(51,151),SOUTH_GATE,Region.PORT],
	[Vector2(-76,OLD_QUAY),Vector2(-76,151),Vector2(-67,173),Vector2(-53,178),Vector2(-31,176),
		Vector2(-15,167),Vector2(-10,151),Vector2(-11,OLD_QUAY)],
	[Vector2(22,101),Vector2(22,120),Vector2(28,151),Vector2(38,170),Vector2(61,177),
		Vector2(74,175),Vector2(84,165)],
	[Vector2(98,OLD_QUAY),Vector2(96,134),SOUTH_GATE]
]
const SOUTH_HOMES := [
	# Door faces the nearest street. The third coordinate is the street Z.
	Vector3(-127,159,142),Vector3(-117,163,150),Vector3(-107,163,150),Vector3(-97,163,151),
	Vector3(-63,128,151),Vector3(-42,129,151),Vector3(-31,129,151),Vector3(-21,129,151),
	Vector3(2,136,151),Vector3(13,136,151),Vector3(42,136,151),Vector3(54,136,151),
	Vector3(66,136,151),Vector3(78,136,151)
]
const Stores := preload("res://room_3d/quay_walk.gd")
const GARDEN_WALKS := [
	[Vector2(Stores.SHED.x,Stores.SIDEWALK),Vector2(Stores.ADDRESS.x,Stores.SIDEWALK)],
	[Vector2(-53,151),Vector2(-53,138),Vector2(-53,128)],
	[Vector2(-53,151),Vector2(-53,164),Vector2(-53,178)],
	[Vector2(-75,151),Vector2(-68,164),Vector2(-53,164),Vector2(-35,164),Vector2(-26,151)],
	[Vector2(-105,151),Vector2(-89,151),Vector2(-89,174),Vector2(-117,174),
		Vector2(-135,163),Vector2(-135,136)],
	[Vector2(5,151),Vector2(5,172),Vector2(18,181),Vector2(38,170)],
	[Vector2(84,151),Vector2(104,157),Vector2(104,172),Vector2(84,183)]
]
const ROAD_WIDTH := 6.0
const Shops := preload("res://room_3d/shop_catalog.gd")
# Streets meet the safe landing. The moving door leaf belongs to the
# separate walking threshold and needs to stop traffic when closed.
const MUSEUM_MAT := Shops.DOORS.museum+Shops.LANDING
const GUILD_X := 32
const NORTH_TURN := Vector2(GUILD_X,-18)
const NORTH_MERGE := Vector2(GUILD_X,-39.25)
const NORTH_FORK := Vector2(41,-54)
const NORTH_BEND := Vector2(Suncrest.MOUTH.x,-68)
const NORTH_GATE := Vector2(NORTH_BEND.x,-74)
const NORTH_BANK_GAP := Suncrest.HALF_DECK
const NORTH_END := Vector2(NORTH_BEND.x,NORTH+2.5)
const NORTH_ROUTE := [NORTH_TURN,NORTH_MERGE,Vector2(35,-43),NORTH_FORK,NORTH_BEND,NORTH_END]
const QUAY := 22.0
const SOUTH_QUAY := 42.0
const BRIDGE_WIDTH := 8.0
const WILLOW_X := -40.0
const BRIDGE_X := [WILLOW_X,22.5]
const WILLOW_MIDDLE := (QUAY+SOUTH_QUAY)*.5
const WILLOW_RISE := 2.60
const WILLOW_RUN := 8.2
const BRIDGE_EASE := 1.35
const BRIDGE_GRADE := WILLOW_RISE/(WILLOW_RUN-BRIDGE_EASE)
const RIVER_WALK := 18.5
const GARDEN_LANE := 16.35
const WILLOW_LANE := -26.5
const CENTRE := Rect2(-45,-19,90,41)
const LANDMARKS := {
	"Windmill Farm": Vector2(-114,-41.5), "Observatory": Vector2(0,-64),
	"Artisan Row": Vector2(89,-21), "Willowbank": Vector2(-93,57),
	"Festival Green": Vector2(-10,82), "Starfall Harbour": Vector2(88,91)
}
# Arrival points lie on the approach, outside each structure.
const DESTINATIONS := {
	"Windmill Farm": Vector2(-114,-30), "Observatory": Vector2(0,-49),
	"Artisan Row": Vector2(90,-6), "Willowbank": Vector2(-103,76),
	"Festival Green": Vector2(3,70), "Starfall Harbour": Vector2(69,88)
}
const PLAZAS := {
	Vector2(-114,-31): 7.0, Vector2(-83,-12): 6.0, Vector2(-54,-1): 7.0,
	Vector2(0,-49): 9.0, Vector2(89,-6): 12.0, Vector2(-103,76): 7.0,
	Vector2(-40,49): 7.0, Vector2(22.5,49): 7.0, Vector2(-10,82): 14.0,
	Vector2(69,88): 10.0, GARDENS: 11.0, SOUTH_GATE: 10.0
}

# Each straight section between bridge mouths is shared by the quay,
# terrain and physics. A bridge opening is an entire segment of each bank.
var north_bank := PackedVector2Array([
	Vector2(WEST,-7), Vector2(-136,-6), Vector2(-126,-1), Vector2(-114,11),
	Vector2(-100,19), Vector2(-90,20), Vector2(-75,15), Vector2(-63,14),
	Vector2(-55,17), Vector2(-45,QUAY)
])
var south_bank := PackedVector2Array([
	Vector2(WEST,14), Vector2(-138,15), Vector2(-126,23), Vector2(-112,34),
	Vector2(-101,38), Vector2(-89,37), Vector2(-73,34), Vector2(-62,35),
	Vector2(-47,SOUTH_QUAY)
])
var buildings: Array[Rect2] = []
var neighbourhood := preload("res://room_3d/neighbourhood.gd").new()
var roads: Array[PackedVector2Array] = []
var suncrest := Suncrest.new()

static func willow_y(z: float) -> float:
	# Both bridges have a level crest wide enough to pass a boat below.
	# Ease onto the straight ramp and off again, without a kink at the quay.
	var d := clampf(minf(z-QUAY,SOUTH_QUAY-z),0.,WILLOW_RUN)
	if d<BRIDGE_EASE:
		return BRIDGE_GRADE*.5*d*d/BRIDGE_EASE
	if d>WILLOW_RUN-BRIDGE_EASE:
		var rest := WILLOW_RUN-d
		return WILLOW_RISE-BRIDGE_GRADE*.5*rest*rest/BRIDGE_EASE
	return BRIDGE_GRADE*(d-BRIDGE_EASE*.5)

static func on_span(p: Vector3) -> bool:
	return p.z>QUAY and p.z<SOUTH_QUAY and (absf(p.x-BRIDGE_X[0])<=BRIDGE_WIDTH*.5 or absf(p.x-BRIDGE_X[1])<=BRIDGE_WIDTH*.5)

static func base(at:Vector2) -> Vector3:
	var point := Vector3(at.x,0,at.y)
	point.y = street_y(point)
	return point

static func street_y(p: Vector3) -> float:
	var here := Vector2(p.x,p.z)
	if Region.outer(here):
		return Region.height(here)
	if p.z<NORTH:
		return Suncrest.height(p.z)
	return willow_y(p.z) if on_span(p) else 0.

static func bank(p: Vector3) -> Basis:
	# Derivative of the deck curve. Keep the capsule upright.
	var here := Vector2(p.x,p.z)
	if Region.outer(here):
		return Region.grade(here)
	if p.z<NORTH:
		return Suncrest.slope(p.z)
	if not on_span(p):
		return Basis.IDENTITY
	var d := minf(p.z-QUAY,SOUTH_QUAY-p.z)
	var blend := clampf(minf(d,WILLOW_RUN-d)/BRIDGE_EASE,0.,1.)
	var gradient := signf(WILLOW_MIDDLE-p.z)*BRIDGE_GRADE*blend
	return Basis(Vector3.RIGHT,-atan(gradient))

func _init() -> void:
	for x: float in BRIDGE_X:
		for side in [-1.0,1.0]:
			var edge: float = x+side*BRIDGE_WIDTH*0.5
			north_bank.append(Vector2(edge,QUAY))
			south_bank.append(Vector2(edge,SOUTH_QUAY))
	north_bank.append_array(PackedVector2Array([
		Vector2(44,QUAY), Vector2(56,25), Vector2(71,33), Vector2(80,37),
		Vector2(91,37), Vector2(108,32), Vector2(132,21), Vector2(EAST,18)
	]))
	south_bank.append_array(PackedVector2Array([
		Vector2(33,SOUTH_QUAY), Vector2(43,45), Vector2(51,52), Vector2(60,64),
		Vector2(76,74), Vector2(91,81), Vector2(100,94), Vector2(111,OLD_QUAY),
		Vector2(115,154),Vector2(120,SOUTH),
		Vector2(EAST,SOUTH+20)
	]))
	_market()
	_north_roads()
	_south_roads()
	neighbourhood.survey(self)
	for path in BOULEVARDS:
		roads.append(PackedVector2Array(path))
	for path in GARDEN_WALKS:
		neighbourhood.paths.append(PackedVector2Array(path))
	for home:Vector3 in SOUTH_HOMES:
		var door := Vector2(home.x,home.y+signf(home.z-home.y)*2.8)
		neighbourhood.paths.append(PackedVector2Array([door,Vector2(home.x,home.z)]))

func _market() -> void:
	roads.append_array([
		PackedVector2Array([Vector2(-46,0),Vector2(13,0),Vector2(16,-2),Vector2(30,-2),Vector2(45,0)]),
		PackedVector2Array([Vector2(-40,RIVER_WALK),Vector2(-40,-14),Vector2(-37,-18),
			Vector2(34,-18),Vector2(40,-14),Vector2(40,14),Vector2(36,RIVER_WALK),Vector2(-40,RIVER_WALK)]),
		PackedVector2Array([Vector2(WILLOW_LANE,-18),Vector2(WILLOW_LANE,RIVER_WALK)]),
		PackedVector2Array([Vector2(0,0),Vector2(0,RIVER_WALK)]),
		PackedVector2Array([Vector2(GARDEN_LANE,-18),Vector2(GARDEN_LANE,-1),Vector2(16,8),Vector2(22.5,10),Vector2(22.5,RIVER_WALK)]),
		PackedVector2Array([Vector2(30,-2),Vector2(30,6),Vector2(26,10),Vector2(22.5,10)])
	])
	for x: float in BRIDGE_X:
		roads.append(PackedVector2Array([Vector2(x,RIVER_WALK),Vector2(x,62)]))

func _north_roads() -> void:
	roads.append_array([
		# Orchard lane, mill and northern cottages.
		PackedVector2Array([Vector2(WEST,-26),Vector2(-122,-26),Vector2(-114,-30),
			Vector2(-121,-35),Vector2(-123,-42),Vector2(-120,-50),Vector2(-109,-53),Vector2(-82,-53),Vector2(-71,-51),
			Vector2(-55,-34),Vector2(-45,-24),Vector2(-31,-22),Vector2(-29,-18)]),
		PackedVector2Array([Vector2(-114,-30),Vector2(-112,-18),Vector2(-104,-12),
			Vector2(-83,-12),Vector2(-66,-6),Vector2(-55,0),Vector2(-44,0)]),
		PackedVector2Array([Vector2(-83,-12),Vector2(-83,-40),Vector2(-86,-48),Vector2(-90,-53)]),
		PackedVector2Array([Vector2(-62,-5),Vector2(-62,-29),Vector2(-58,-35),
			Vector2(-31,-35),Vector2(-24,-30),Vector2(-23,-18)]),
		PackedVector2Array([Vector2(-83,-21),Vector2(-62,-21)]),
		PackedVector2Array([Vector2(-55,0),Vector2(-62,8),Vector2(-71,10),Vector2(-97,10),
			Vector2(-112,7),Vector2(-124,-4),Vector2(-128,-16),Vector2(-128,-26)]),
		# Upper gardens and Observatory.
		PackedVector2Array([Vector2(-61,-36),Vector2(-69,-49),Vector2(-67,-61),
			Vector2(-56,-69),Vector2(-36,-71),Vector2(-17,-66),Vector2(-11,-53),Vector2(0,-49)]),
		PackedVector2Array([Vector2(-56,-69),Vector2(-49,-78),Vector2(-44,NORTH)]),
		PackedVector2Array([Vector2(-29,-70),Vector2(-30,-53),Vector2(-25,-43),
			Vector2(-15,-40),Vector2(0,-40),Vector2(10,-39),Vector2(16,-33),Vector2(16,-18)]),
		PackedVector2Array([Vector2(0,-40),Vector2(MUSEUM_MAT.x,MUSEUM_MAT.z)]),
		PackedVector2Array([Vector2(16,-33),Vector2(27,-33),Vector2(35,-43),Vector2(41,-54),
			Vector2(53,-64),Vector2(78,-67),Vector2(94,-63),Vector2(114,-44),Vector2(EAST,-50)]),
		PackedVector2Array([Vector2(0,-49),Vector2(12,-53),Vector2(20,-68),Vector2(33,-66),Vector2(41,-54)]),
		# Use the existing garden road between the two new stretches.
		PackedVector2Array([NORTH_TURN,NORTH_MERGE]),
		PackedVector2Array([NORTH_FORK,NORTH_BEND,NORTH_END]),
		# East craft quarter and its lower waterside path.
		PackedVector2Array([Vector2(35,-43),Vector2(48,-35),Vector2(112,-35),Vector2(123,-46)]),
		PackedVector2Array([Vector2(39,-15),Vector2(50,-26),Vector2(60,-27),Vector2(60,-65)]),
		PackedVector2Array([Vector2(44,0),Vector2(53,0),Vector2(72,-6),Vector2(90,-6),
			Vector2(98,-1),Vector2(108,16)]),
		PackedVector2Array([Vector2(42,17),Vector2(60,9),Vector2(73,21),Vector2(90,24),
			Vector2(108,16),Vector2(128,8),Vector2(135,-2),Vector2(133,-13),Vector2(114,-44)]),
		PackedVector2Array([Vector2(58,-1),Vector2(60,9)]),
		PackedVector2Array([Vector2(74,21),Vector2(74,-6),Vector2(77,-35),Vector2(82,-66)]),
		PackedVector2Array([Vector2(93,-63),Vector2(93,-35)]),
		PackedVector2Array([Vector2(90,-6),Vector2(121,-6),Vector2(EAST,-15)]),
		PackedVector2Array([Vector2(114,-6),Vector2(114,-35)])
	])

func _south_roads() -> void:
	roads.append_array([
		PackedVector2Array([Vector2(-103,76),Vector2(-88,76),Vector2(-77,72),Vector2(-69,55),
			Vector2(-57,49),Vector2(31,49),Vector2(41,55),Vector2(48,67),Vector2(58,76),
			Vector2(69,83),Vector2(69,88),Vector2(73,99),Vector2(86,113),Vector2(98,OLD_QUAY)]),
		PackedVector2Array([Vector2(-141,OLD_QUAY),Vector2(-123,86),Vector2(-112,76),
			Vector2(-103,76),Vector2(-113,61),Vector2(-109,53),Vector2(-98,47),
			Vector2(-82,47),Vector2(-73,64)]),
		PackedVector2Array([Vector2(-97,76),Vector2(-95,91),Vector2(-87,100),
			Vector2(-54,100),Vector2(-43,96),Vector2(-40,85),Vector2(-40,62)]),
		PackedVector2Array([Vector2(-76,100),Vector2(-76,OLD_QUAY)]),
		PackedVector2Array([Vector2(-54,49),Vector2(-56,76),Vector2(-61,84),
			Vector2(-73,86),Vector2(-88,76)]),
		PackedVector2Array([Vector2(-40,62),Vector2(-31,69),Vector2(-18,70),Vector2(9,70),Vector2(22.5,62)]),
		PackedVector2Array([Vector2(-23,70),Vector2(-32,80),Vector2(-29,91),
			Vector2(-22,99),Vector2(-9,103),Vector2(4,100),Vector2(13,90),
			Vector2(13,79),Vector2(5,70)]),
		PackedVector2Array([Vector2(-29,91),Vector2(-41,92)]),
		PackedVector2Array([Vector2(-9,103),Vector2(-11,OLD_QUAY)]),
		PackedVector2Array([Vector2(9,95),Vector2(22,101),Vector2(50,99),Vector2(73,99),
			Vector2(86,99),Vector2(96,104)]),
		PackedVector2Array([Vector2(30,100),Vector2(30,77),Vector2(36,69),Vector2(48,67)]),
		PackedVector2Array([Vector2(31,75),Vector2(69,88)])
	])

static func can_stand(at:Vector2, radius:float) -> bool:
	if Region.outer(at):
		return Region.open_ground(at)
	if at.y<NORTH:
		if Suncrest.open_side(at.y,radius):
			return true
		return Suncrest.contains(at,radius)
	return true

static func shore(before:Vector3, actor:CharacterBody3D) -> void:
	# Only the rural coast is open. The parapets, course rails and river
	# bridges use real shapes. Preserve tangential motion along the beach.
	var from := Vector2(before.x,before.z)
	var to := Vector2(actor.position.x,actor.position.z)
	if not (Region.outer(to) or Region.outer(from)):
		return
	if Region.open_ground(to) and (Region.outer(to) or can_stand(to,0.)):
		return
	if Region.open_ground(Vector2(from.x,to.y)) and Region.outer(Vector2(from.x,to.y)):
		actor.position.x = before.x
		actor.velocity.x = 0.
	elif Region.open_ground(Vector2(to.x,from.y)) and Region.outer(Vector2(to.x,from.y)):
		actor.position.z = before.z
		actor.velocity.z = 0.
	else:
		actor.position = before
		actor.velocity = Vector3.ZERO

func district(at: Vector2) -> String:
	if Region.outer(at):
		return Region.district(at)
	if at.y>OLD_QUAY:
		return "Larkspur Gardens" if at.x<QUAY_WEST else "South Quay"
	if at.y<NORTH and Suncrest.contains(at):
		return Suncrest.district(at)
	if at.y >= SOUTH_QUAY:
		if at.x < -43:
			return "Willowbank"
		return "Starfall Harbour" if at.x > 27 else "Festival Green"
	if at.y > QUAY and absf(at.x) < 46:
		return "Willow Bridge" if at.x < 0 else "Market Bridge"
	if at.x < -56:
		return "Windmill Farm"
	if at.x > 46:
		return "Artisan Row"
	if at.y < NORTH_TURN.y:
		for i in range(1,NORTH_ROUTE.size()):
			var nearest := Geometry2D.get_closest_point_to_segment(at,NORTH_ROUTE[i-1],NORTH_ROUTE[i])
			if at.distance_to(nearest) <= ROAD_WIDTH:
				return "Northern Road"
	if at.y < -20:
		return "Observatory"
	if at.y > 14:
		return "Riverside Walk"
	if at.x < -20:
		return "Willow Lane"
	return "Central Square" if at.x > 13 else "Lantern Market"
