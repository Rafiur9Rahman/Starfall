extends RefCounted
## The two side trails are a short walk from the Suncrest road. Positions
## are horizontal world metres. The outer ring lets visitors equip and watch.
const GLADE := 0
const CAMP := 1
const COUNT := 2
const NONE := -1
const SIZE := 3
const FIRST := -10 # Training uses -1 through -3. Player slots start at zero.
const TITLES := ["Bellhorn Glade","Ember Camp"]
const SPECIES := ["Bellhorn","Ember goblin"]
const MATERIAL := ["moonbell","ember_badge"]
const BOUNDS := [Rect2(38,-221,23,32),Rect2(28,-291,18,25)]
const RANGE := [Rect2(42,-218,16,25),Rect2(30,-288,14,18)]
const HEART := Vector2(54,-204)
const NEST := 3.6
const ENTRY := [Vector2(39.25,-204),Vector2(40,-267)]
const PATHS := [
	[Vector2(29,-204),Vector2(34,-205),ENTRY[GLADE],Vector2(43,-204)],
	[Vector2(45,-256),Vector2(43,-261),ENTRY[CAMP],Vector2(39,-271)]]
const SIGNS := [Vector2(34,-200.74),Vector2(41.1,-260.7)]
const EDGE := [Color("71e9cd"),Color("ff9a55")]
const DEN_TINT := Color("ffdd87")
const WATCH := 52.
const SLEEP := 66.
const DRAW := 42.
const FADE := 35.
const WARM := 63.
const TREE_CLEARANCE := 3.2
const DROP_REACH := 2.5
const MAX_HP := [78,92]
const RADII := [Vector3(.60,.58,.60),Vector3(.45,.68,.45)]
const HEIGHT := [.81,.79]
const FEET := [.54,.42]
const TURNS := [ # Forage, lookout, forage, bed. Corridors do not cross.
	[Vector2(44,-200),Vector2(47,-195),Vector2(49,-199),Vector2(47,-203)],
	[Vector2(45,-209),Vector2(43.5,-215),Vector2(52,-216),Vector2(50,-211)],
	[Vector2(54,-208),Vector2(56,-204),Vector2(54,-197),Vector2(52.5,-203)],
	[Vector2(32,-273),Vector2(35,-272),Vector2(35,-279),Vector2(32,-278)],
	[Vector2(42,-278),Vector2(42,-272),Vector2(38,-273),Vector2(39,-279)],
	[Vector2(33,-282),Vector2(40,-282),Vector2(42,-286),Vector2(32,-286)]]
const RESCUE_SPACING := 1.34

static func zone(p:Vector3) -> int:
	if p.z>BOUNDS[GLADE].end.y or p.z<BOUNDS[CAMP].position.y:
		return NONE
	var flat := Vector2(p.x,p.z)
	for site in COUNT:
		if BOUNDS[site].has_point(flat):
			return site
	return NONE

static func within(site:int,p:Vector3) -> bool:
	return site>=0 and site<COUNT and RANGE[site].has_point(Vector2(p.x,p.z))

static func landing(site:int,slot:int) -> Vector2:
	var lateral := Vector2.DOWN if site==GLADE else Vector2.RIGHT
	return ENTRY[site]+lateral*RESCUE_SPACING*(slot-1.5)

static func wild(id:int) -> bool:
	return id<=FIRST and id>FIRST-SIZE*COUNT

static func home(id:int) -> int:
	@warning_ignore("integer_division")
	return (FIRST-id)/SIZE

static func reserved(p:Vector2) -> bool:
	for bounds:Rect2 in BOUNDS:
		if bounds.grow(TREE_CLEARANCE).has_point(p):
			return true
	return false
