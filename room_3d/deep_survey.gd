extends RefCounted
## Survey edition 1. All coordinates are in metres except the carved tile grid.
## A cell address depends only on site and depth, never on which player arrived.
const Sites := preload("res://room_3d/wild_sites.gd")
const COUNT := Sites.COUNT
const MAX_DEPTH := 4096
const MAX_ROOMS := MAX_DEPTH*COUNT
const NONE := -1
const TILE := 2
const SPAN := 96
const COLS := 192
const FIRST := Vector2(2304,-2304)
const Y := 48.
const TOLL := 3
const ENEMY_BASE := -100
const GUARD := 2
const SEALS := 3
const FOES := 3
const REACH := 2.65
const ARCH_BACK := 1.98
const BACK_LIFT := Vector2(-5.,30.)
const DOOR_Z := -10.
const ALTAR := Vector2(0,-22)
const DOWN := Vector2(0,-30.5)
const HOME := Vector2(0,31)
const HOIST := Vector2(5,-28)
const CACHE := Vector2(-5,-28)
const ENTRY := Vector2(0,27)
const SLOT_GAP := 1.3
const THRESHOLD := 1.35
const SHELTER := 4.
const WING_X := 11.
const TITLES := ["Orchard Mine","The Copper Works","Root Archive","The Coal Choir",
	"Winterglass","The Split Crown","Salt Lanterns","The Drowned Stage"]
const BRANCH := ["Starfall","Suncrest","Mossbell","Cinderstep","Cairnwatch","Crownmere","Tideglass","Driftlight"]
const PAINT := [Color("62edd3"),Color("ff985a"),Color("abed6c"),Color("f7c94c"),
	Color("9addff"),Color("ff8082"),Color("53e5ff"),Color("d2a3ff")]
const WINGS := ["West","East"]
const NAMES := ["Lamp gallery","Bell gallery","The keeper"]
const NICK := ["Slateback","Lantern thief"]
const NICK_GUARD := ["The antler king","Keeper of coals"]
const FINDS := ["glowcap","bell_brass","moth_silk"]
const SEED_MOD := 2147483647
const MULT := 48271
const WING_SIZE := 8
const MIN_BRANCH := 18
const MAX_BRANCH := 26
const BOSS_HALF := 12
const START := Rect2i(-4,10,8,7)
const HUB := Rect2i(-3,-5,6,16)
const LEFT := 0
const RIGHT := 1
var key:int
var site:int
var level:int
var centre:Vector2
var bounds := Rect2i()
var cells := {}
var rooms:Array[Rect2i] = []
var nests:Array[Vector2] = []
var bells:Array[Vector2] = []
var links:Array[Rect2i] = []
var species:Array[int] = []
var decor:int
var reward:String
# Physics, rendering and the chart share the exact same immutable outline.
var _edges:Array = []
var _rng:int

static func id(area:int,depth:int) -> int:
	return area+COUNT*(depth-1)

static func depth(code:int) -> int:
	@warning_ignore("integer_division")
	return code/COUNT+1

static func origin(code:int) -> Vector2:
	@warning_ignore("integer_division")
	return FIRST+Vector2(code%COLS,-(code/COLS))*SPAN

static func at(p:Vector3) -> int:
	if not p.is_finite() or p.x<=FIRST.x-SPAN*.5 or p.z>=FIRST.y+SPAN*.5 or p.x>=FIRST.x+(COLS-.5)*SPAN or p.z<FIRST.y-MAX_ROOMS*SPAN:
		return NONE
	var x := roundi((p.x-FIRST.x)/SPAN)
	var row := roundi((FIRST.y-p.z)/SPAN)
	var offset := row*COLS+x
	return offset if x<COLS and offset<MAX_ROOMS else NONE

static func deck(p:Vector2) -> bool:
	return p.x>=FIRST.x-SPAN*.5 and p.y<=FIRST.y+SPAN*.5

static func feet(p:Vector3) -> Vector2:
	return Vector2(p.x,p.z)

static func world(code:int,local:Vector2) -> Vector3:
	var p := origin(code)+local
	return Vector3(p.x,Y,p.y)

static func spawn(code:int,slot:int) -> Vector3:
	return world(code,ENTRY+Vector2.RIGHT*SLOT_GAP*(slot-1.5))

static func foe(code:int,i:int) -> int:
	return ENEMY_BASE-code*FOES-i

static func is_foe(target:int) -> bool:
	return target<=ENEMY_BASE and target>ENEMY_BASE-MAX_ROOMS*FOES

static func arena(target:int) -> int:
	@warning_ignore("integer_division")
	return (ENEMY_BASE-target)/FOES

static func index(target:int) -> int:
	return (ENEMY_BASE-target)%FOES

static func mouth(area:int) -> Vector2:
	var offset := Vector2(0,-6) if Sites.KIND[area]==Sites.GLADE else Vector2(-6,0)
	return Sites.ENTRY[area]+offset

static func direction(site:int) -> Vector2:
	return Vector2.DOWN if Sites.KIND[site]==Sites.GLADE else Vector2.RIGHT

static func arch(site:int) -> Vector2:
	return mouth(site)-direction(site)*ARCH_BACK

static func landing(site:int,slot:int) -> Vector2:
	var forward := direction(site)
	var across := Vector2.RIGHT if forward.y else Vector2.DOWN
	return mouth(site)+across*SLOT_GAP*(float(slot%2)-.5)+forward*SLOT_GAP*float(slot>=2)

static func maximum(area:int,floor_no:int,i:int) -> int:
	var cycle := mini(floor_no-1,8)
	return 120+cycle*9 if i==GUARD else 56+cycle*4+Sites.KIND[area]*6

static func hp_set(area:int,depth_no:int) -> Array:
	return [maximum(area,depth_no,0),maximum(area,depth_no,1),maximum(area,depth_no,GUARD)]

func _pick(count:int) -> int:
	_rng = (_rng*MULT)%SEED_MOD
	return _rng%count

func _carve(rect:Rect2i) -> void:
	for x in range(rect.position.x,rect.end.x):
		for z in range(rect.position.y,rect.end.y):
			cells[Vector2i(x,z)] = true
	bounds = bounds.merge(rect)

@warning_ignore_start("integer_division")
func _init(world_seed:int,code:int) -> void:
	key = code
	site = code%COUNT
	level = depth(code)
	centre = origin(code)
	_rng = 1+posmod(world_seed+code*104729+1091,SEED_MOD-1)
	_pick(1)
	decor = _pick(SEED_MOD)
	reward = FINDS[_pick(FINDS.size())]
	_carve(START)
	_carve(HUB)
	var early := _pick(2)
	for i in GUARD:
		var side := -1 if i==LEFT else 1
		var radius := WING_SIZE+TILE*_pick(2)
		var x := side*(MIN_BRANCH+TILE*_pick(5))
		var z := (12 if i==early else 0)+TILE*(_pick(3)-1)
		# Leave a wall between the north wing and vault even on the closest roll.
		z = maxi(z,int(DOOR_Z)+WING_SIZE+TILE)
		var offset := TILE*(_pick(3)-1)
		var nest := Vector2(x,z)
		nests.append(nest)
		bells.append(nest+Vector2(side*(radius-2),offset))
		var size := Vector2(radius,WING_SIZE)
		rooms.append(Rect2i(Vector2i((nest-size)/TILE),Vector2i(size*2/TILE)))
		var width := 3+_pick(2)
		links.append(Rect2i(mini(0,x/TILE),(z+offset)/TILE-1,absi(x)/TILE,width))
		_carve(links.back())
		_carve(rooms.back())
		species.append((site+i+level-1)%2)
	nests.append(ALTAR)
	var wide := BOSS_HALF+TILE*_pick(3)
	rooms.append(Rect2i(-wide/TILE,-17,wide,12))
	_carve(rooms.back())
	species.append((site+level-1)%2)

@warning_ignore_restore("integer_division")
func zone(p:Vector2) -> int:
	if p.y<DOOR_Z:
		return GUARD
	for i in GUARD:
		if absf(p.x)>=WING_X and contains(rooms[i],p):
			return i
	return NONE

static func contains(rect:Rect2i,p:Vector2) -> bool:
	return Rect2(rect).grow(.001).has_point(p/TILE)

func passable(local:Vector2) -> bool:
	return cells.has(Vector2i((local/TILE).floor()))

func hint_seal(bells_set:int) -> int:
	if bells_set==0:
		return LEFT if nests[LEFT].y>nests[RIGHT].y else RIGHT
	return LEFT if bells_set==2 else RIGHT

func from_here(p:Vector3) -> Vector2:
	return feet(p)-centre

func next_goal(p:Vector2,foes:Array,lit:int) -> Vector2:
	if lit==SEALS:
		if zone(p)!=GUARD and absf(p.x)>5.:
			return Vector2(0,links[LEFT if p.x<0 else RIGHT].get_center().y*TILE)
		return ALTAR if foes[GUARD]>0 else DOWN
	var i := hint_seal(lit)
	var wing := zone(p)
	if wing>=0 and wing<GUARD and not (lit & (1<<wing)):
		i = wing
	if wing!=i:
		if absf(p.x)>5. and (p.x>0)!=(i==RIGHT):
			return Vector2(0,links[LEFT if p.x<0 else RIGHT].get_center().y*TILE)
		var branch := Vector2(0,links[i].get_center().y*TILE)
		if absf(p.y-branch.y)>2.:
			return branch
	return nests[i] if foes[i]>0 else bells[i]

# Ordered, merged wall runs. Drawing and collision use exactly the same edges.
func walls() -> Array:
	if _edges:
		return _edges
	var runs := []
	for step in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
		var along := Vector2i(absi(step.y),absi(step.x))
		for cell:Vector2i in cells:
			if cells.has(cell+step) or (cells.has(cell-along) and not cells.has(cell+step-along)):
				continue
			var length := 1
			while cells.has(cell+along*length) and not cells.has(cell+along*length+step):
				length += 1
			var middle := Vector2(cell*TILE)+Vector2.ONE+Vector2(step)+Vector2(along)*(length-1)
			runs.append([middle,Vector2(step),length*TILE])
	_edges = runs
	return _edges
