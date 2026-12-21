extends RefCounted
## Shared survey in metres. The two paved routes sit between the reserves.
## The first three mileposts survive from the original 360 m survey.
const Clock := preload("res://room_3d/route_clock.gd")
const World := preload("res://room_3d/world_time.gd")
const Model := preload("res://room_3d/oracle_model.gd")
const MOUTH := Vector2(36,-90)
const SPAN := 18.0
const TRACK_RADIUS := 4.2
const BRIDLE_RADIUS := 3.4
const HALF_DECK := TRACK_RADIUS
const LANDING := MOUTH+Vector2.UP*SPAN
const HALF_VALLEY := 105.0
const LIMIT := -1014.0
const LENGTH_METRES := 1080 # Rounded metres on the surveyed route, including the grade.
const CROSSROADS := Vector2(38,-870)
const WEST_EXIT := Vector2(-69,-870)
const EAST_EXIT := Vector2(141,-870)
const LAND := Rect2(MOUTH.x-HALF_VALLEY,LIMIT,2*HALF_VALLEY,LANDING.y-LIMIT)
# The hedge ends at the trough fields. Above these, both flanks open
# out into the hills all the way to Three Ways. Keep the village paddocks.
const OPEN_SOUTH := -360.
const OPEN_NORTH := CROSSROADS.y-6.
const GATE := Vector2(44,-159)
const FORK := Vector2(36,-240)
const CART := Vector2(45,-256)
const BANK := Vector2(19,-290)
const MERGE := Vector2(38,-328)
const STILE := Vector2(42,-959)
const COURT := Vector2(42,-972)
const MILL := Vector2(43,-998.5)
const MILL_DOOR := MILL+Vector2.DOWN*7.5
const RISE := 18.0
const COURT_RADIUS := 10.0
const POOL := Vector2(6,-285)
const POOL_SIZE := Vector2(14,30)
const OVEN := COURT+Vector2(4.4,-2.3)
const BESS := Vector3(COURT.x+1.76,RISE,COURT.y-.64)
const GATE_HALF := TRACK_RADIUS+.86
const TOWN_RADIUS := 2.8
const WIDTHS := [TRACK_RADIUS,BRIDLE_RADIUS,TOWN_RADIUS,TRACK_RADIUS,TOWN_RADIUS,TOWN_RADIUS]
const APPROACH := [MOUTH,LANDING,Vector2(37,-123),Vector2(43,-140),GATE,Vector2(41,-174),
	Vector2(31,-195),Vector2(28,-209),Vector2(30,-225),FORK]
const CART_LANE := [FORK,CART,Vector2(51,-271),Vector2(53,-284),Vector2(51,-299),Vector2(42,-316),MERGE]
const BANK_LANE := [FORK,Vector2(27,-259),Vector2(21,-274),BANK,Vector2(23,-303),Vector2(34,-321),MERGE]
const CLIMB := [MERGE,Vector2(49,-352),Vector2(53,-374),Vector2(50,-395),Vector2(32,-419),
	Vector2(6,-436),Vector2(-8,-452),Vector2(-13,-476),Vector2(-12,-496),Vector2(4,-519),
	Vector2(32,-540),Vector2(62,-551),Vector2(78,-575),Vector2(82,-596),Vector2(74,-618),
	Vector2(50,-633),Vector2(19,-643),Vector2(2,-655),Vector2(-7,-676),Vector2(-3,-697),
	Vector2(16,-722),Vector2(37,-736),Vector2(55,-741),Vector2(74,-757),Vector2(81,-779),
	Vector2(76,-803),Vector2(58,-826),Vector2(40,-845),CROSSROADS,Vector2(32,-887),
	Vector2(26,-900),Vector2(26,-912),Vector2(32,-930),Vector2(40,-947),STILE,COURT]
const VILLAGE := [COURT,MILL_DOOR]
const ORCHARD := Vector2(-26,-985)
const GRANARY := Vector2(102,-990)
const WEST_LANE := [MILL_DOOR,Vector2(36,-988),Vector2(18,-988),Vector2(8,-985),
	Vector2(-5,-985),ORCHARD,Vector2(-43,-985),Vector2(-49,-976),
	Vector2(-43,-968),Vector2(-5,-968),Vector2(-5,-985)]
const EAST_LANE := [MILL_DOOR,Vector2(68,-991),Vector2(79,-990),GRANARY,
	Vector2(118,-990),Vector2(124,-981),Vector2(118,-971),Vector2(79,-971),Vector2(79,-990)]
const VILLAGE_PLOTS := Rect2(-60,-1009,191,53)
const LANE_TITLE := "Northern Road"
const VILLAGE_TITLE := "Suncrest"
const PIN := "Suncrest Oven"
const PINS := {
	"North Bridge": MOUTH+Vector2.DOWN*2, "Sheep Gate": GATE, "Road Fork": FORK,
	"Parked Cart": CART, "Quiet Bank": BANK, "Watering Trough": MERGE,
	"Pine Rest":Vector2(-13,-476), "Bluebell Hollow":Vector2(82,-596),
	"Beacon Rise":Vector2(37,-736), "Three Ways":CROSSROADS,
	PIN: COURT, "Suncrest Mill": MILL_DOOR, "Suncrest Orchard":ORCHARD,"Millers’ Market":GRANARY
}
# Grade changes happen in the meadows. Level ground at the span, sheep
# gate, fork, trough and village keeps shoulders and furniture on the soil.
const TERRACES := [Vector3(25,68,1.8),Vector3(77,144,3.6),Vector3(216,237,1.6),
	Vector3(265,333,8.),Vector3(420,503,-9.),Vector3(535,610,11.),Vector3(651,744,-10.),
	Vector3(789,873,11.)]

var paths: Array[PackedVector2Array] = []
var journey := Clock.new()

func _init() -> void:
	var main := APPROACH+CART_LANE.slice(1)+CLIMB.slice(1)
	paths.assign([PackedVector2Array(main),PackedVector2Array(BANK_LANE),PackedVector2Array(VILLAGE),
		PackedVector2Array([WEST_EXIT,CROSSROADS,EAST_EXIT]),PackedVector2Array(WEST_LANE),
		PackedVector2Array(EAST_LANE)])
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

static func open_side(z: float, clearance := 0.) -> bool:
	return z>OPEN_NORTH+clearance and z<OPEN_SOUTH-clearance

static func contains(at: Vector2, margin := 0.0) -> bool:
	if at.y>MOUTH.y or at.y<LIMIT+margin:
		return false
	# Allow a capsule to straddle the seam between deck and far bank.
	var half := HALF_DECK if at.y>LANDING.y-margin else HALF_VALLEY
	return absf(at.x-MOUTH.x)<=half-margin

static func district(at: Vector2) -> String:
	if at.y<=STILE.y:
		if at.x<11.:
			return "Suncrest Orchard"
		if at.x>72.:
			return "Millers’ Market"
		return VILLAGE_TITLE
	if at.y<=MERGE.y-10.:
		if at.y<-830.:
			return "Three Ways" if at.y>-887. else "Suncrest Fields"
		if at.y<-670.:
			return "Beacon Rise"
		return "Bluebell Hollow" if at.y<-519. else "Pine Rest"
	if at.y<=FORK.y and at.y>=MERGE.y:
		return "Quiet Bank" if at.x<FORK.x else "Cart Lane"
	return LANE_TITLE
