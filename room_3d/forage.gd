extends Node3D
## The host can validate any traveller against fixed baskets and fruit trees even
## when the host's own camera is indoors or the destination is unloaded.
const Kit := preload("res://room_3d/kit.gd")
const Traveller := preload("res://room_3d/traveller.gd")
const Goods := preload("res://room_3d/goods.gd")
const DIRECTIONS := {
	"apple": "East of the lodge door or at Windmill Farm’s orchard",
	"pear": "Yellow-green fruit at Windmill Farm. Pick one near a tree trunk.",
	"orange": "Orchard Lane, just south of the mill. Look for orange branches.",
	"lavender": "By the west flower stall or at Festival Green",
	"shell": "South on Riverside Walk or at Starfall Harbour",
}
const COOLDOWN_SECONDS := 20.0
const COOLDOWN_MS := int(COOLDOWN_SECONDS*1000)
const SPARKLE_RANGE := 28.0
const SPARKLE_HEIGHT := 1.48
const BASKET_SIZE := Vector3(.96,.55,.96)
const REACH_SQ := Traveller.REACH*Traveller.REACH
const WICKER := Color("bc693a")
const STRAW := Color("ffa94d")
const LEAF := Color("77dc60")
const STEM := Color("299268")
const CORAL := Color("ff433e")
const VIOLET := Color("9359ff")
const LILAC := Color("eaaaff")
const SEA := Color("1b97a1")
const PEARL := Color("fff0bb")
const SHELL := Color("ff9978")
const PRODUCE_GLOW := .35
const STAR_GLOW := 1.9

# A standing point faces each basket from a clear approach along the road.
var spots: Array[Dictionary] = [
	{item="apple",position=Vector3(2.65,0,-4.7),stand=Vector3(2.65,0,-3.65)},
	{item="lavender",position=Vector3(-7.45,0,4.65),stand=Vector3(-7.45,0,3.6)},
	{item="shell",position=Vector3(4.8,0,21.1),stand=Vector3(4.8,0,20.05)},
	{item="apple",position=Vector3(-108.6,0,-7.2),stand=Vector3(-108.6,0,-8.25)},
	{item="lavender",position=Vector3(-21.45,0,78),stand=Vector3(-20.4,0,78)},
	{item="shell",position=Vector3(75.1,0,82.1),stand=Vector3(75.1,0,83.15)},
]
var _local: Traveller
var _stars: Dictionary = {}
var _kit: Kit

func build(room: Traveller) -> void:
	_local = room
	_kit = room.kit
	spots.append_array(room.town.gardens.harvest)
	var glint := _sparkles()
	for item in Goods.GATHERABLE:
		var points := _kit.group(self,item.capitalize()+" ready")
		_stars[item] = points
		var poses := []
		for spot in spots:
			if spot.item != item:
				continue
			var facing: Vector3 = spot.stand-spot.position
			# Like other street props, keep the small physical footprint on the
			# host even when only a distant guest can see the basket.
			var at: Vector3 = spot.position+Vector3.UP*SPARKLE_HEIGHT
			if spot.get("tree",false):
				# The orchard survey already placed a solid trunk and fruit.
				at += facing*.53
			else:
				room.town._block(self,BASKET_SIZE,true).position = spot.position
				poses.append(Transform3D(Basis(Vector3.UP,atan2(facing.x,facing.z)),spot.position))
			var star := _kit._piece(points,at,glint,null)
			star.visibility_range_end = SPARKLE_RANGE
			star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if poses.is_empty():
			continue
		var prototype := _kit.group(self,item.capitalize())
		_basket(prototype,item)
		# Stream the meshes in the same 32-m cells as trees and stalls.
		room.town.stream.prepare(_kit,prototype,poses)

func nearest(body: Traveller) -> String:
	if not body.outside or body.occupied or body.sitting or body.passage.crossing:
		return ""
	var now := Time.get_ticks_msec()
	var best := REACH_SQ
	var item := ""
	for spot in spots:
		var distance := body.actor.position.distance_squared_to(spot.position)
		if distance <= best and now >= body.gather_until_ms.get(spot.item,0):
			best = distance
			item = spot.item
	return item

func take(body: Traveller, item: String) -> bool:
	if item.is_empty() or nearest(body) != item:
		return false
	mark(body,item)
	return true

# Also called on the guest after a successful host response. A personal
# cooldown applies to every source of the same item. Other players can pick
# immediately, and a late response still works if the guest has moved.
func mark(body: Traveller, item: String, remaining_ms := COOLDOWN_MS) -> void:
	if item not in Goods.GATHERABLE or remaining_ms <= 0 or remaining_ms > COOLDOWN_MS:
		return
	var deadline := Time.get_ticks_msec()+remaining_ms
	body.gather_until_ms[item] = deadline
	if body == _local:
		_stars[item].hide()
		var timer := get_tree().create_timer(remaining_ms/1000.0,true,false,true)
		timer.timeout.connect(_ready_again.bind(item,deadline))

func _ready_again(item: String, deadline: int) -> void:
	if _local.gather_until_ms.get(item) == deadline:
		_stars[item].show()

func _sparkles() -> ArrayMesh:
	var group := _kit.group(self,"Glint")
	var glow: StandardMaterial3D = _kit.mat(Color("ffdb70"),0,STAR_GLOW).duplicate()
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_kit.star(group,Vector3.ZERO,.168,glow)
	_kit.star(group,Vector3(-.17,.13,0),.057,glow)
	_kit.star(group,Vector3(.17,-.064,0),.072,glow)
	var mesh := _kit.town_mesh(group)
	group.free()
	return mesh

func _basket(root: Node3D, item: String) -> void:
	const PAIL_SIDES := 12
	var trim := SEA if item == "shell" else STRAW
	_kit.cyl(root,Vector3.UP*.255,.338,.458,.51,WICKER,PAIL_SIDES)
	for i in PAIL_SIDES:
		var radial := Vector3.BACK.rotated(Vector3.UP,TAU*i/PAIL_SIDES)
		_kit.rod(root,radial*.338+Vector3.UP*.04,radial*.456+Vector3.UP*.47,.023,_kit.WOOD,6)
	_kit.cyl(root,Vector3.UP*.071,.37,.382,.065,trim)
	_kit.cyl(root,Vector3.UP*.462,.467,.48,.091,trim)
	_kit.cyl(root,Vector3.UP*.515,.44,.44,.02,STEM if item != "shell" else SEA)
	match item:
		"apple": _apples(root)
		"lavender": _lavender(root)
		"shell": _shells(root)

func _apples(root: Node3D) -> void:
	const RING := 6
	var red := _kit.mat(CORAL,0,PRODUCE_GLOW)
	var blush := _kit.mat(Color("ff7352"),0,PRODUCE_GLOW)
	for i in RING+1:
		var radial := Vector3.BACK.rotated(Vector3.UP,TAU*i/RING)
		var p := radial*.285+Vector3.UP*.596 if i < RING else Vector3.UP*.758
		_kit.ball(root,p,Vector3(.158,.147,.158),red if i%2==0 else blush,10)
		_kit.rod(root,p+Vector3.UP*.115,p+Vector3(.022,.202,0),.016,_kit.DARK,6)
		_kit.ball(root,p+Vector3(.082,.169,0),Vector3(.087,.033,.046),LEAF,7).rotation.z = .44

func _lavender(root: Node3D) -> void:
	const STALKS := 9
	var purple := _kit.mat(VIOLET,0,PRODUCE_GLOW)
	var lilac := _kit.mat(LILAC,0,PRODUCE_GLOW)
	for i in STALKS:
		var radial := Vector3.BACK.rotated(Vector3.UP,TAU*i/STALKS)
		var base := radial*.17+Vector3.UP*.51
		var tip := radial*(.403 if i%2 else .204)+Vector3.UP*(.94 if i%2 else 1.13)
		var sprig := tip-base
		_kit.rod(root,base,tip,.024,LEAF,5)
		_kit.rod(root,base,base+radial*.29+Vector3.UP*.195,.063,STEM,6)
		for j in 4:
			_kit.ball(root,tip-sprig.normalized()*.077*j,Vector3.ONE*(.06+j*.013),lilac if j<2 else purple,7)

func _shells(root: Node3D) -> void:
	const RIBS := 7
	var pearl := _kit.mat(PEARL,0,PRODUCE_GLOW)
	var peach := _kit.mat(SHELL,0,PRODUCE_GLOW)
	for side in [0,-1,1]:
		var fan := _kit.group(root,"Scallop",Vector3(side*.23,.536,.172 if side else -.16))
		fan.rotation = Vector3(-.14,side*.64,-side*.31)
		if side:
			fan.scale = Vector3.ONE*.74
		for i in RIBS:
			var spoke := Vector3.UP.rotated(Vector3.BACK,lerpf(-.84,.84,float(i)/(RIBS-1)))
			_kit.rod(fan,Vector3.ZERO,spoke*.41,.066,pearl if i%2 else peach)
			_kit.ball(fan,spoke*.41,Vector3.ONE*.067,pearl if i%2 else peach,8)
		_kit.ball(fan,Vector3.BACK*.063,Vector3.ONE*.077,pearl)
