extends RefCounted
## One north-up survey in world metres. The first segment fits the existing
## gap in the capital's parapet. Only the strip beyond it is new land.
const Clock := preload("res://room_3d/route_clock.gd")
const World := preload("res://room_3d/world_time.gd")
const Model := preload("res://room_3d/oracle_model.gd")
const MOUTH := Vector2(36,-90)
const SPAN := 18.0
const HALF_DECK := 3.0
const LANDING := MOUTH+Vector2.UP*SPAN
const HALF_VALLEY := 33.0
const LIMIT := -474.0
const LAND := Rect2(MOUTH.x-HALF_VALLEY,LIMIT,2*HALF_VALLEY,LANDING.y-LIMIT)
const GATE := Vector2(44,-159)
const FORK := Vector2(36,-240)
const CART := Vector2(45,-256)
const BANK := Vector2(19,-290)
const MERGE := Vector2(38,-328)
const STILE := Vector2(42,-419)
const COURT := Vector2(42,-432)
const MILL := Vector2(43,-457)
const MILL_DOOR := MILL+Vector2.DOWN*6
const RISE := 18.0
const COURT_RADIUS := 10.0
const POOL := Vector2(9,-285)
const POOL_SIZE := Vector2(14,30)
const OVEN := COURT+Vector2(4.4,-2.3)
const BESS := Vector3(COURT.x+1.76,RISE,COURT.y-.64)
const TRACK_RADIUS := 2.8
const BRIDLE_RADIUS := 2.1
const APPROACH := [MOUTH,LANDING,Vector2(37,-123),Vector2(43,-140),GATE,Vector2(41,-174),
	Vector2(31,-195),Vector2(28,-209),Vector2(30,-225),FORK]
const CART_LANE := [FORK,CART,Vector2(51,-271),Vector2(53,-284),Vector2(51,-299),Vector2(42,-316),MERGE]
const BANK_LANE := [FORK,Vector2(27,-259),Vector2(21,-274),BANK,Vector2(23,-303),Vector2(34,-321),MERGE]
const CLIMB := [MERGE,Vector2(32,-347),Vector2(26,-360),Vector2(26,-372),Vector2(32,-390),
	Vector2(40,-407),STILE,COURT]
const VILLAGE := [COURT,MILL_DOOR]
const LANE_TITLE := "Northern Road"
const VILLAGE_TITLE := "Suncrest"
const PIN := "Suncrest Oven"
const PINS := {
	"North Bridge": MOUTH+Vector2.DOWN*2, "Sheep Gate": GATE, "Road Fork": FORK,
	"Parked Cart": CART, "Quiet Bank": BANK, "Watering Trough": MERGE,
	PIN: COURT, "Suncrest Mill": MILL_DOOR
}
# Grade changes happen in the meadows. Level ground at the span, sheep
# gate, fork, trough and village keeps shoulders and furniture on the soil.
const TERRACES := [Vector3(25,68,1.8),Vector3(77,144,3.6),Vector3(216,237,1.6),Vector3(249,333,11.0)]

var paths: Array[PackedVector2Array] = []
var journey := Clock.new()

func _init() -> void:
	var main := APPROACH+CART_LANE.slice(1)+CLIMB.slice(1)
	paths.assign([PackedVector2Array(main),PackedVector2Array(BANK_LANE),PackedVector2Array(VILLAGE)])
	# Distance along the actual grade, independent of the number of bends.
	# The route clock places mileposts. Players always move under input.
	var points := PackedVector3Array()
	var length := 0.0
	for p: Vector2 in main:
		var at := ground(p)
		if not points.is_empty():
			length += points[-1].distance_to(at)
		points.append(at)
	journey.begin("starfall_suncrest",points,0.,length/Model.WALK*World.SPEED)

static func height(z: float) -> float:
	var depth := MOUTH.y-z
	var y := 0.0
	for step: Vector3 in TERRACES:
		y += step.z*smoothstep(step.x,step.y,depth)
	return y

static func slope(z: float) -> Basis:
	const SAMPLE := .05
	var grade := (height(z-SAMPLE)-height(z+SAMPLE))/(2.0*SAMPLE)
	return Basis(Vector3.RIGHT,atan(grade))

static func ground(at: Vector2) -> Vector3:
	return Vector3(at.x,height(at.y),at.y)

static func on_deck(at: Vector2) -> bool:
	return at.y>=LANDING.y and at.y<=MOUTH.y and absf(at.x-MOUTH.x)<=HALF_DECK

static func contains(at: Vector2, margin := 0.0) -> bool:
	if at.y>MOUTH.y or at.y<LIMIT+margin:
		return false
	# Allow a capsule to straddle the seam between deck and far bank.
	var half := HALF_DECK if at.y>LANDING.y-margin else HALF_VALLEY
	return absf(at.x-MOUTH.x)<=half-margin

static func district(at: Vector2) -> String:
	if at.y<=STILE.y:
		return VILLAGE_TITLE
	if at.y<=FORK.y and at.y>=MERGE.y:
		return "Quiet Bank" if at.x<FORK.x else "Cart Lane"
	return LANE_TITLE
