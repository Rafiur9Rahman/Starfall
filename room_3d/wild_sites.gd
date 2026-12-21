extends RefCounted
## A stable site ID owns a save, three combat IDs and its own activity clock.
## KIND selects species rules. OFFSET places that species' patrol and retreat
## formation on a level clearing. The first two IDs belong to the old valley.
const GLADE := 0
const CAMP := 1
const VALLEY_COUNT := 2
const KIND := [GLADE,CAMP,GLADE,CAMP,GLADE,CAMP,GLADE,CAMP]
const COUNT := 8
const NONE := -1
const SIZE := 3
const FIRST := -10 # Training uses -1 through -3. Player slots start at zero.
const TITLES := ["Bellhorn Glade","Ember Camp","Fern Hollow","Coal Stockade",
	"Rimebell Ring","Red Flint Hold","Sunreed Hollow","Ashwood Camp"]
const SPECIES := ["Bellhorn","Ember goblin"]
const MATERIAL := ["moonbell","ember_badge"]
const HEART := Vector2(-36,-204)
const STANDARD := Vector2(106,-285)
const NEST := 3.6
const OFFSET := [Vector2.ZERO,Vector2.ZERO,
	Vector2(-490,-48)-HEART,Vector2(-813,-575)-STANDARD,
	Vector2(-586,-1458)-HEART,Vector2(565,-1475)-STANDARD,
	Vector2(622,-325)-HEART,Vector2(427,-97)-STANDARD]
const RINGS := [Rect2(-54,-226,36,44),Rect2(88,-304,36,38)]
const INTERIORS := [Rect2(-50,-223,26,37),Rect2(92,-299,28,29)]
const ENTRIES := [Vector2(-21.25,-204),Vector2(109,-267)]
static var BOUNDS := _places(RINGS)
static var RANGE := _places(INTERIORS)
static var ENTRY := _landings()
const PATHS := [
	[Vector2(29,-204),Vector2(21,-204),Vector2(12,-207),Vector2(5,-207),
		Vector2(-6,-201),Vector2(-13,-201),ENTRIES[GLADE],Vector2(-25,-204)],
	[Vector2(51,-271),Vector2(60,-271),Vector2(72,-266),Vector2(80,-257),
		Vector2(91,-253),Vector2(101,-254),Vector2(108,-260),ENTRIES[CAMP],Vector2(108,-271)],
	[Vector2(-456,85),Vector2(-461,67),Vector2(-489,48),Vector2(-483,24),
		Vector2(-460,-10),Vector2(-453,-42),Vector2(-469,-48),Vector2(-479,-48)],
	[Vector2(-922,-482),Vector2(-900,-478),Vector2(-858,-497),Vector2(-838,-537),
		Vector2(-815,-543),Vector2(-810,-557),Vector2(-810,-561)],
	[Vector2(-516,-1329),Vector2(-491,-1368),Vector2(-535,-1406),Vector2(-525,-1436),
		Vector2(-552,-1458),Vector2(-575,-1458)],
	[Vector2(515,-1320),Vector2(525,-1344),Vector2(510,-1375),Vector2(546,-1418),
		Vector2(565,-1426),Vector2(568,-1457),Vector2(568,-1461)],
	[Vector2(788,-343),Vector2(756,-357),Vector2(717,-325),Vector2(691,-342),
		Vector2(659,-325),Vector2(633,-325)],
	[Vector2(410,43),Vector2(402,17),Vector2(429,-14),Vector2(444,-42),
		Vector2(430,-72),Vector2(430,-83)]]
const SIGNS := [Vector2(22,-206.75),Vector2(57.5,-273.75),Vector2(-462,74),Vector2(-910,-483),
	Vector2(-514,-1340),Vector2(523,-1330),Vector2(778,-351),Vector2(403,32)]
# Sign faces for the outgoing traveller. Each arrow indicates the first turn.
const SIGN_YAW := [.43,-.43,1.3,.14,.45,-.35,-.63,1.06]
const RIGHT_TURN := [false,true,true,true,false,false,true,false]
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

static func _places(templates:Array) -> Array[Rect2]:
	var list:Array[Rect2] = []
	for i in COUNT:
		var area:Rect2 = templates[KIND[i]]
		area.position += OFFSET[i]
		list.append(area)
	return list

static func _landings() -> Array[Vector2]:
	var list:Array[Vector2] = []
	for i in COUNT:
		list.append(ENTRIES[KIND[i]]+OFFSET[i])
	return list

static func turns(index:int) -> Array:
	@warning_ignore("integer_division")
	var site := index/SIZE
	var path:Array = TURNS[KIND[site]*SIZE+index%SIZE].duplicate()
	for i in path.size():
		path[i] += OFFSET[site]
	return path

static func zone(p:Vector3) -> int:
	if p.z>0.:
		return NONE
	var flat := Vector2(p.x,p.z)
	for site in COUNT:
		if BOUNDS[site].has_point(flat):
			return site
	return NONE

static func within(site:int,p:Vector3) -> bool:
	return site>=0 and site<COUNT and RANGE[site].has_point(Vector2(p.x,p.z))

static func landing(site:int,slot:int) -> Vector2:
	var lateral := Vector2.DOWN if KIND[site]==GLADE else Vector2.RIGHT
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
