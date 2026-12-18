extends RefCounted
## The pier axes follow the surveyed bank. Local +X points to open water,
## +Z follows the quay. All scenery stays beyond its continuous railing.
const Kit := preload("res://room_3d/kit.gd")
const HARBOUR_START := 51.0
const HARBOUR_END := 100.0
const PIER_LENGTHS := [6.8,9.2,7.5,10.2]
const HULL_SIZE := Vector2(3.21,1.15)
const JIB_COLOURS := [Color("d04b47"),Color("168584"),Color("824188"),Color("d05c33")]
const HALF_WIDTH := 1.18
const BERTH_GAP := 1.62
const DECK_Y := .73
const PLANK := .36
const END_INSET := .22
const POST_Y := .98
const LANTERN_RISE := .44
const CEDAR := Color("b36b46")
const LANTERN := Color("ffc15c")
const MAST := Vector3(-.35,6.7,0)
const BOW := Vector3(3.11,DECK_Y,0)
const STERN := Vector3(-2.94,DECK_Y,0)
var k: Kit

func build(town) -> void:
	k = town.kit
	var bank: PackedVector2Array = town.layout.south_bank
	var berth := 0
	for i in range(1,bank.size()):
		var a := bank[i-1]
		var b := bank[i]
		if a.x < HARBOUR_START or b.x > HARBOUR_END:
			continue
		var along := a.direction_to(b)
		var p := a.lerp(b,.5)
		var yaw := atan2(along.x,along.y)
		var placement := Transform3D(Basis(Vector3.UP,yaw),Vector3(p.x,town.WATER_LEVEL,p.y))
		var length: float = PIER_LENGTHS[berth%PIER_LENGTHS.size()]
		# The river bakes its reflections once, before any pier is loaded.
		for side: float in [-HALF_WIDTH,HALF_WIDTH]:
			town.reflect_lantern(town.to_global(placement*_glow(length,side)))
		var axis := Basis(Vector3.UP,yaw-PI*.5)
		var mooring := Transform3D(axis,placement.origin+placement.basis.x*(length+BERTH_GAP))
		town.shadow_hull(mooring,HULL_SIZE)
		var colour: Color = JIB_COLOURS[berth%JIB_COLOURS.size()]
		town.stream.detail(p,"Berth",_berth.bind(town,placement,length,colour))
		berth += 1

func _glow(length: float, side: float) -> Vector3:
	return Vector3(length-END_INSET,POST_Y+LANTERN_RISE,side)

func _berth(root: Node3D, town, placement: Transform3D, length: float, colour: Color) -> void:
	var pier := k.group(root,"Pier")
	pier.transform = placement
	_pontoon(town,pier,length)
	k.batch_town(pier)
	# Keep the boat independent of the static pier so it can ride the tide.
	var mooring := pier.position + pier.basis.x*(length+BERTH_GAP)
	var boat := k.group(root,"Sailing boat",mooring)
	boat.rotation.y = pier.rotation.y-PI*.5
	_boat(boat,colour)
	town.bob(boat)

func _pontoon(town, pier: Node3D, length: float) -> void:
	var count := ceili(length/PLANK)
	var step := length/count
	for i in count:
		k.box(pier,Vector3((i+.5)*step,.37,0),Vector3(step-.019,.17,2*HALF_WIDTH),
			CEDAR if i%3 else k.WOOD)
	for side: float in [-HALF_WIDTH,HALF_WIDTH]:
		k.box(pier,Vector3(length*.5,.13,side*.75),Vector3(length,.42,.34),k.DARK)
		for x: float in [.63,length*.5,length-END_INSET]:
			k.cyl(pier,Vector3(x,.34,side),.14,.14,1.67,k.WOOD,8)
			k.cyl(pier,Vector3(x,1.1,side),.164,.164,.12,k.BRASS,8)
		var post := Vector3(length-END_INSET,POST_Y,side)
		var tie := Vector3(length+BERTH_GAP-.74,DECK_Y,side*1.85)
		k.rod(pier,post,tie,.043,k.CREAM)
		var glow := _glow(length,side)
		k.cyl(pier,glow,.16,.19,.54,k.lantern(LANTERN,1.65),6)
		k.cyl(pier,glow+Vector3.UP*.37,.26,.045,.23,k.DARK,6)
		town._halo(pier,glow,2.5,LANTERN)

func _boat(boat: Node3D, colour: Color) -> void:
	# Extend the keel through the waterline at both ends of the tide cycle.
	var hull := k.cyl(boat,Vector3(0,.23,0),.64,1.0,.98,k.DARK,12)
	hull.scale = Vector3(HULL_SIZE.x,1,HULL_SIZE.y)
	k.cyl(boat,Vector3.UP*DECK_Y,1.,1.,.16,k.BRASS,12).scale = hull.scale
	k.cyl(boat,Vector3.UP*(DECK_Y+.09),.94,.94,.07,CEDAR,12).scale = hull.scale
	for x in [-1.72,1.35]:
		k.box(boat,Vector3(x,1.03,0),Vector3(.46,.29,1.39),k.WOOD,.05)
	k.rod(boat,Vector3(MAST.x,DECK_Y,0),MAST,.088,k.WOOD)
	k.rod(boat,MAST,STERN,.024,k.CREAM)
	k.rod(boat,MAST,BOW,.024,k.CREAM)
	k.rod(boat,Vector3(MAST.x,1.64,0),Vector3(-2.48,1.9,0),.067,k.WOOD)
	_sail(boat,Vector3(-.46,6.04,0),Vector3(-2.46,2,0),Vector3(-.46,1.73,0),k.CREAM)
	_sail(boat,Vector3(-.12,5.77,0),Vector3(-.12,1.67,0),Vector3(2.69,1.67,0),colour)
	_sail(boat,MAST,MAST+Vector3.DOWN*.53,MAST+Vector3(-1.52,-.32,0),colour)
	k.ball(boat,MAST,Vector3.ONE*.12,k.GOLD,8)
	k.batch_town(boat)

func _sail(boat: Node3D, a: Vector3, b: Vector3, c: Vector3, cloth: Color) -> void:
	var fabric := SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := (a+b+c)/3+Vector3.BACK*.23
	for face in [Vector3.BACK,Vector3.FORWARD]:
		k._facet(fabric,[a,b,centre],face)
		k._facet(fabric,[b,c,centre],face)
		k._facet(fabric,[c,a,centre],face)
	k._piece(boat,Vector3.ZERO,fabric.commit(),cloth)
