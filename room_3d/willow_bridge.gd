extends RefCounted
## The stepped pavements and the sloping cart lane share a smooth walking
## surface. The view follows the climb, never the lip of each stone.
const Plan := preload("res://room_3d/town_layout.gd")
const Kit := preload("res://room_3d/kit.gd")
const SPAN := Plan.SOUTH_QUAY-Plan.QUAY
const HALF := Plan.BRIDGE_WIDTH*.5
const WALK := 1.52
const LANE := Plan.BRIDGE_WIDTH-WALK*2.
const TREADS := 40
const TREAD := SPAN/TREADS
const SHELL_COUNT := 10
const SHELL_LENGTH := SPAN/SHELL_COUNT
const RAIL_SECTIONS := 8
const JOINT := .013
const THICK := .33
const BED := .14
const PILLAR := .51
const PIER := Color("69475b")
const ARCH := Color("976055")
const CROWN := Color("ffc07b")
const PATH := [Color("cb936e"),Color("c08362"),Color("d79d73")]
const PALE := Color("f2bf8a")
const JADE := Color("207377")
const DEEP := Color("19384b")
const WALKING_LIP := .004
const VERMILION := Color("a5383d")
var k: Kit
var enamel := JADE

func build(town, x_centre: float) -> void:
	k = town.kit
	var centre := Vector3(x_centre,0,Plan.WILLOW_MIDDLE)
	var west := x_centre==Plan.WILLOW_X
	enamel = JADE if west else VERMILION
	var deck := k.group(town,"Willow Bridge" if west else "Market Bridge",centre)
	for i in TREADS:
		_course(deck,i)
	for side in [-1.,1.]:
		var x: float = side*HALF
		# The solid rail also covers the ends where it meets the quay.
		# Keep the camera shell low. The space between the spindles is open.
		var rail := k.group(deck,"Stone coping",Vector3(x,0,0))
		var wall: StaticBody3D = town._block(rail,Vector3(.34,Plan.WILLOW_RISE+1.18,SPAN+.09))
		wall.collision_layer = town.STREET
		_balustrade(rail)
		for z in [-SPAN*.5,0.,SPAN*.5]:
			var at := Vector3(x,_rise(z),z)
			town._lamp(centre+at,2.*PILLAR)
			k.cyl(deck,at+Vector3.UP*.16,PILLAR,.43,1.85,PIER,8)
			k.cyl(deck,at+Vector3.UP*1.09,.46,.46,.11,k.GOLD,8)
			k.cyl(deck,at+Vector3.UP*.32,.49,.49,.098,enamel,8)
			if is_zero_approx(z):
				continue
			k.box(deck,Vector3(side*(HALF-.30),-.81,z*.84),Vector3(.95,1.48,3.04),PIER,.05)
	# Camera only, thick enough to keep a close view above the arch.
	for j in SHELL_COUNT:
		var z := -SPAN*.5+SHELL_LENGTH*(j+.5)
		town.sight.box(town,centre+Vector3(0,_rise(z)-THICK*.5,z),Vector3(2*HALF,THICK,SHELL_LENGTH))
	_inlay(deck)
	k.batch_town(deck)

func _rise(z: float) -> float:
	return Plan.willow_y(z+Plan.WILLOW_MIDDLE)

func _course(deck: Node3D, i: int) -> void:
	var z := -SPAN*.5+TREAD*(i+.5)
	var y0 := _rise(z-TREAD*.5)
	var y1 := _rise(z+TREAD*.5)
	var slope := -atan2(y1-y0,TREAD)
	var slope_length := Vector2(TREAD,y1-y0).length()
	var slab := k.group(deck,"Arch stone",Vector3(0,(y0+y1)*.5,z))
	slab.rotation.x = slope
	k.box(slab,Vector3(0,-THICK*.5-BED,0),Vector3(HALF*2,THICK,slope_length+.076),ARCH if i%2 else PIER)
	# A small recessed mortar bed closes the seam between courses.
	k.box(slab,Vector3(0,-.113,0),Vector3(LANE,.118,slope_length+.02),PIER)
	for s in [-1.,1.]:
		k.box(slab,Vector3(s*LANE*.25,-.064,0),Vector3(LANE*.5-JOINT,.128,slope_length-JOINT),PATH[(i+int(s>0))%3],.012)
		k.box(slab,Vector3(s*(LANE*.5-.112),.003,0),Vector3(.054,.012,slope_length-JOINT),k.GOLD)
		k.box(slab,Vector3(s*(HALF-.02),-.32,0),Vector3(.119,.137,slope_length-JOINT),CROWN)
		# The top is horizontal across the whole tread. The overlap
		# underneath carries the next riser on the steep part of the arch.
		var step := Vector3(s*(HALF-WALK*.5),_rise(z)-.115+WALKING_LIP,z)
		k.box(deck,step,Vector3(WALK,.23,TREAD-.004),PALE if i%2 else CROWN,.013)

func _balustrade(rail: Node3D) -> void:
	const BAY := SPAN/RAIL_SECTIONS
	const IRON := Color("4f344b")
	for i in RAIL_SECTIONS+1:
		var z := -SPAN*.5+i*BAY
		var post := Vector3(0,_rise(z),z)
		k.box(rail,post+Vector3.UP*.505,Vector3(.33,1.09,.33),PIER)
		k.box(rail,post+Vector3.UP*1.06,Vector3(.425,.116,.425),PALE,.023)
		if i==RAIL_SECTIONS:
			continue
		var end := Vector3(0,_rise(z+BAY),z+BAY)
		for j in 5:
			var foot := post.lerp(end,j*.20)
			var next := post.lerp(end,(j+1)*.20)
			var at := (foot+next)*.5
			var pitch := -atan2(next.y-foot.y,BAY/5)
			var length := foot.distance_to(next)+.004
			k.box(rail,at+Vector3.UP*.077,Vector3(.417,.246,length),PIER).rotation.x = pitch
			k.box(rail,at+Vector3.UP*.22,Vector3(.493,.097,length),CROWN).rotation.x = pitch
			k.box(rail,at+Vector3.UP*.93,Vector3(.151,.103,length),k.BRASS).rotation.x = pitch
			k.box(rail,at+Vector3.UP*.567,Vector3(.063,.692,.06),IRON)
			if j==2:
				k.box(rail,at+Vector3.UP*.571,Vector3(.103,.37,.37),k.GOLD).rotation.x = PI*.25
				k.box(rail,at+Vector3.UP*.571,Vector3(.115,.254,.254),enamel).rotation.x = PI*.25

func _inlay(deck: Node3D) -> void:
	var west := enamel==JADE
	var stone := k.group(deck,"Ferryman’s star" if west else "Market sun",Vector3(0,Plan.WILLOW_RISE+.01,0))
	k.cyl(stone,Vector3.ZERO,1.41,1.41,.031,DEEP,32)
	k.cyl(stone,Vector3.UP*.019,1.35,1.35,.018,k.GOLD,32)
	k.cyl(stone,Vector3.UP*.026,1.27,1.27,.013,enamel,32)
	if not west:
		k.star(stone,Vector3.UP*.041,1.135,k.GOLD,12).rotation.x = -PI*.5
		k.cyl(stone,Vector3.UP*.056,.60,.60,.027,enamel,32)
		k.cyl(stone,Vector3.UP*.075,.52,.52,.022,k.CREAM,32)
		k.cyl(stone,Vector3.UP*.09,.44,.44,.02,k.GOLD,32)
		return
	k.star(stone,Vector3.UP*.041,1.12,k.CREAM,8).rotation.x = -PI*.5
	k.cyl(stone,Vector3.UP*.048,.224,.224,.023,k.GOLD,12)
	for i in 8:
		var dir := Vector3.BACK.rotated(Vector3.UP,TAU*(i+.5)/8.)
		k.cyl(stone,dir*.973+Vector3.UP*.041,.067,.067,.021,k.GOLD,8)
