extends RefCounted
## Original South Quay plots and garden paths. Stream the roof and shell as
## one prepared mesh per address. The latch and its collision live separately.
const Shops := preload("res://room_3d/shop_catalog.gd")
const Plan := Shops.Row
const Titles := preload("res://room_3d/cottage_book.gd")
const Shell := preload("res://room_3d/cottage.gd")
const Arch := preload("res://room_3d/architecture.gd")
const Kit := preload("res://room_3d/kit.gd")
const PLACE := "Clover Row"
const QUAY_Z := 136
const NAME_DISTANCE := 29.0
const WIDTH := 7.7
const HEIGHT := 5.04
const DEPTH := 6.18
const SIGN_FACE := 1.196
const LETTER_LIFT := .067
var plaques := {}
var k: Kit

func build(town, pos: Vector3, size: Vector3) -> bool:
	if pos.y!=QUAY_Z:
		return false
	for id in Plan.IDS:
		var at: Vector3 = Shops.DOORS[id]
		if pos.x!=at.x:
			continue
		k = town.kit
		var i := Plan.IDS.find(id)
		var where := Vector3(pos.x,0,pos.y)
		var shell := k.group(town,Shops.NAMES[id],where)
		var door := k.group(shell,"Paved step",at-where)
		var arch := Arch.new()
		arch.k = k
		arch._door(door,true)
		town.entries.shop_wall(town,shell,size,id,arch,at)
		town._fade_light(arch.door_spill)
		town._footprint(shell,size)
		town.sight.box(town,where+Vector3(0,HEIGHT*.5,0),Vector3(WIDTH,HEIGHT,DEPTH))
		town._pool(at+Vector3(1.52,2.13,.7),Color("ffae52"),1.54,4.35)
		plaques[id] = town._text(door,"TO LET",Vector3(2.64,1.54,.224),.0058,false)
		plaques[id].visibility_range_end = NAME_DISTANCE
		# The door sits proud of the plaster. Measure the lettering and
		# painted face from the same wall to keep the type in front.
		var letters := Vector3(0,3.47,DEPTH*.5+SIGN_FACE+LETTER_LIFT)
		var sign: Label3D = town._text(shell,id.to_upper(),letters,.008,false)
		sign.visibility_range_end = NAME_DISTANCE
		k.batch_town(door)
		var mesh := k.group(town,"Painted gable")
		_front(mesh,i)
		town.stream.prepare(k,mesh,[Transform3D(Basis.IDENTITY,where)])
		return true
	return false

func refresh(data: Dictionary) -> void:
	for id in plaques:
		plaques[id].text = "TO LET" if not data.has(id) else "YOURS" if data[id].role==Titles.OWNER else "INVITED" if data[id].role else "PRIVATE"

func _front(root: Node3D, index: int) -> void:
	var variant := index%Shell.STYLES.size()
	var style: Array = Shell.STYLES[variant]
	var paint: Color = Plan.TINT[index]
	var glow := k.lantern(Shell.GLASS[variant],.92,true)
	var lit := k.lantern(Color("ffd48a"),1.55)
	var plaster: Color = style[0]
	Arch.wall_course(k,root,Vector3.UP*HEIGHT*.5,Vector3(WIDTH,HEIGHT,DEPTH),plaster,Arch.INSIDE_LINTEL)
	k.box(root,Vector3(0,1.5,-DEPTH*.5),Vector3(2,3,.1),plaster)
	for band in [[.18,.36,Shell.STONE],[.37,.08,k.BRASS],[2.95,.16,k.DARK],[4.88,.19,k.DARK]]:
		Arch.wall_course(k,root,Vector3.UP*band[0],Vector3(WIDTH+.14,band[1],DEPTH+.12),band[2],Arch.INSIDE_LINTEL)
	var gable := k.group(root,"Slate and terracotta",Vector3.UP*(HEIGHT-Shell.WALL.y))
	gable.scale = Vector3(1.03,1.0,1.08)
	Shell.new()._roof(k,gable,style,glow,variant)
	var wall := k.group(root,"Flower boxes",Vector3.BACK*DEPTH*.5)
	for side in [-1,1]:
		for x in [1.28,3.73]:
			k.box(root,Vector3(side*x,HEIGHT*.5,0),Vector3(.17,HEIGHT,DEPTH+.14),k.DARK)
		var centre := Vector3(side*2.58,1.76,.0)
		for row in [0,1]:
			var v: Vector3 = centre+Vector3.UP*row*2.13
			k.box(wall,v,Vector3(1.48,1.54,.16),k.DARK)
			k.box(wall,v,Vector3(1.27,1.36,.18),glow)
			k.box(wall,v,Vector3(.083,1.41,.23),k.WOOD)
			k.box(wall,v+Vector3.UP*.07,Vector3(1.37,.083,.23),k.WOOD)
			for s in [-1,1]:
				k.box(wall,v+Vector3.RIGHT*s*.88,Vector3(.27,1.55,.21),paint)
		k.box(wall,centre+Vector3(0,-.87,.21),Vector3(1.78,.32,.59),k.WOOD)
		k.box(wall,centre+Vector3(0,-.73,.21),Vector3(1.82,.049,.61),k.BRASS)
		for i in 7:
			var pt := centre+Vector3((i-3)*.214,-.65,.29)
			k.ball(wall,pt,Vector3(.19,.18,.18),Shell.IVY[i%4],5)
			k.ball(wall,pt+Vector3(0,.13-.09*(i%2),.12),Vector3.ONE*.099,Shell.FLOWERS[(i+index)%3],6)
		var lamp := Vector3(side*1.4,2.24,.38)
		k.rod(wall,lamp+Vector3(0,.32,-.38),lamp+Vector3.UP*.27,.042,k.DARK)
		k.cyl(wall,lamp,.12,.16,.39,lit,6)
		for y in [-.23,.23]:
			k.cyl(wall,lamp+Vector3.UP*y,.193,.15,.093,k.BRASS,6)
		k.rod(wall,Vector3(1.2*side,2.66,.0),Vector3(side*1.2,3.89,1.19),.065,k.WOOD)
		k.box(wall,Vector3(1.18*side,3.84,1.08),Vector3(.056,.43,.072),k.BRASS)
		k.ball(wall,Vector3(1.315*side,3.46,SIGN_FACE+.025),Vector3(.058,.058,.032),k.GOLD,6)
		# Make the garden legible from both approaches. Plant within the
		# surveyed footprint so there is no new invisible fence on the path.
		for row in [0,1]:
			var bay := k.group(root,"Side lintel",Vector3(WIDTH*.5*side,1.62+row*2.21,0))
			bay.rotation.y = side*PI*.5
			k.box(bay,Vector3.ZERO,Vector3(1.69,1.68,.21),k.DARK)
			k.box(bay,Vector3.ZERO,Vector3(1.42,1.4,.23),glow)
			k.box(bay,Vector3.ZERO,Vector3(.12,1.48,.3),k.WOOD)
			k.box(bay,Vector3.ZERO,Vector3(1.6,.12,.3),k.WOOD)
	for i in range(-4,5):
		var cover := k.CREAM if i%2 else paint
		k.box(wall,Vector3(i*.35,4.23,.62),Vector3(.353,.102,1.44),cover).rotation.x=.32
		k.ball(wall,Vector3(i*.35,4.,1.29),Vector3(.182,.14,.06),cover,6)
	k.box(wall,Vector3(0,3.46,1.09),Vector3(2.94,.63,.22),k.DARK)
	k.box(wall,Vector3(0,3.45,SIGN_FACE),Vector3(2.83,.54,.042),paint)
	k.box(wall,Vector3(2.64,1.54,.19),Vector3(1.78,.52,.18),k.DARK)
	k.box(wall,Vector3(0,.014,.67),Vector3(2.2,.029,1.07),paint)
	k.box(wall,Vector3(0,.034,.99),Vector3(2,.009,.042),k.GOLD)
