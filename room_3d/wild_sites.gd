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
# Both danger paths peel OUT from the high road. The gap between the
# two paved lanes is public, even when the entire camp is on alert.
const BOUNDS := [Rect2(-54,-226,36,44),Rect2(88,-304,36,38)]
const RANGE := [Rect2(-50,-223,26,37),Rect2(92,-299,28,29)]
const HEART := Vector2(-36,-204)
const NEST := 3.6
const ENTRY := [Vector2(-21.25,-204),Vector2(109,-267)]
const PATHS := [
	[Vector2(29,-204),Vector2(21,-204),Vector2(12,-207),Vector2(5,-207),
		Vector2(-6,-201),Vector2(-13,-201),ENTRY[GLADE],Vector2(-25,-204)],
	[Vector2(51,-271),Vector2(60,-271),Vector2(72,-266),Vector2(80,-257),
		Vector2(91,-253),Vector2(101,-254),Vector2(108,-260),ENTRY[CAMP],Vector2(108,-271)]]
const SIGNS := [Vector2(22,-206.75),Vector2(57.5,-273.75)]
const WARNINGS := ["Danger · Guarded nest","Danger · Goblins"]
const TRACK_WIDTH := 2.85
const DIRTS := [Color("aa5930"),Color("bc4c23")]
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
	[Vector2(-26,-200),Vector2(-29,-195),Vector2(-31,-199),Vector2(-29,-203)],
	[Vector2(-27,-209),Vector2(-25.5,-215),Vector2(-44,-217),Vector2(-39,-211)],
	[Vector2(-36,-208),Vector2(-41,-204),Vector2(-36,-199),Vector2(-32,-204)],
	[Vector2(101,-273),Vector2(104,-272),Vector2(104,-279),Vector2(101,-278)],
	[Vector2(111,-278),Vector2(111,-272),Vector2(107,-273),Vector2(108,-279)],
	[Vector2(96,-283),Vector2(111,-282),Vector2(116,-294),Vector2(98,-296)]]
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

static func by_trail(p:Vector2,margin:float) -> bool:
	for path:Array in PATHS:
		for i in range(1,path.size()):
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i]))<margin*margin:
				return true
	return false

static func reserved(p:Vector2) -> bool:
	for bounds:Rect2 in BOUNDS:
		if bounds.grow(TREE_CLEARANCE).has_point(p):
			return true
	return by_trail(p,TRACK_WIDTH*.5+TREE_CLEARANCE)
