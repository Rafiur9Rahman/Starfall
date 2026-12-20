extends RefCounted
## The accessory is a separate layer. Swapping it cannot change a costume,
## restart a stride or replace the physics body.
const Kit := preload("res://room_3d/kit.gd")
const Model := preload("res://room_3d/oracle_model.gd")
const Garment := preload("res://room_3d/character_outfit.gd")
const ITEMS := ["","pin","satchel","wood_blade","sun_shield"]
const CAPES := [Garment.BRIAR, Garment.NIGHTFALL, Garment.PLATE]
const FRONT_TRIM := [Garment.BRIAR, Garment.NIGHTFALL, Garment.TIDEKEEPER, Garment.PLATE]
const PETALS := 12
const MARIGOLD := Color("ff9d26")
const SUN := Color("ffe049")
const SEED := Color("672c26")
const LEAF := Color("53bb69")
const LEATHER := Color("79382a")
const BRASS := Color("c78031")
const PIPING := Color("da8748")
const BLUE := Color("146486")
const LINING := Color("113a54")
const PAPER := Color("fff0bd")
const WAX := Color("c43147")
const ENAMEL_GLOW := .33
var _pieces: Array[Node3D] = []
var _clear_back := false

# Keep the clasp and inventory selection. A strapped practice blade or
# satchel would occupy the same space as the Willowbank harness.
func clear_back(clear: bool) -> void:
	_clear_back = clear
	if _pieces.size()==2 and is_instance_valid(_pieces[1]):
		_pieces[1].visible = not clear

func mount(k: Kit, model: Model, item: String) -> void:
	for old in _pieces:
		if is_instance_valid(old):
			old.free()
	_pieces.clear()
	if item.is_empty():
		return
	var outfit := model._garment.style
	var front := k.group(model._body, "Accessory clasp")
	var draped := outfit in CAPES
	# On a long cape, follow the animated cloth so the detail stays on top
	# as it lifts during a sprint. The bag stays rigid when the cape gathers.
	var back := k.group(model._cape if draped else model._body, "Accessory")
	back.set_disable_scale(true)
	_pieces.assign([front,back])
	back.visible = not _clear_back
	var chest_z := .214 if outfit in FRONT_TRIM else .167
	if item == "pin":
		# The brooch clasps a shoulder ribbon with a matching rosette on the
		# back, visible from the normal playing camera.
		front.position = Vector3(-.154,.168,chest_z)
		front.rotation.y = -.42
		back.position = Vector3(-.156,.117,-.178)
		if draped:
			back.position = Vector3(-.158,-.142,-.175)
		elif outfit == Garment.HOODIE:
			back.position.z = -.287
		back.rotation = Vector3(-.22,PI+.47,0)
		_flower(k,front,.075)
		_flower(k,back,.098)
	else:
		front.position = Vector3(.146,.173,chest_z)
		front.rotation.y = .41
		_clip(k,front)
		back.position = Vector3(0,.076,-.236)
		if draped:
			back.position = Vector3(0,-.211,-.284)
		elif outfit == Garment.HOODIE:
			back.position = Vector3(0,.042,-.286)
		back.rotation = Vector3(-.19 if draped else 0.0,PI,-.09)
		match item:
			"sun_shield":
				_shield(k,back)
			"wood_blade":
				_sheath(k,back)
			_:
				_courier(k,back)
	if model.is_inside_tree():
		k.batch_town(front)
		k.batch_town(back)

func _shield(k: Kit, node: Node3D) -> void:
	# The back faces +Z in this space. Stay inside the player's shoulder width.
	for i in 3:
		var radius := .297-i*.035
		k.cyl(node,Vector3.BACK*(.046+i*.029),radius,radius,.046,[LEATHER,SUN,WAX][i],16).rotation.x = PI*.5
	k.star(node,Vector3.BACK*.133,.195,SUN,8)
	k.ball(node,Vector3.BACK*.136,Vector3(.059,.059,.032),BRASS)
	for i in 8:
		k.ball(node,Vector3(.244*cos(i*PI*.25),.244*sin(i*PI*.25),.108),Vector3.ONE*.012,PAPER,6)

func _sheath(k: Kit, node: Node3D) -> void:
	var sword := k.group(node,"Blunt practice sword",Vector3(-.046,-.044,.087))
	sword.rotation.z = -.723
	k.box(sword,Vector3.DOWN*.119,Vector3(.099,.741,.092),LEATHER,.019)
	k.box(sword,Vector3(0,-.123,.047),Vector3(.012,.713,.009),PIPING)
	for y in [-.459,.214]:
		k.box(sword,Vector3.UP*y,Vector3(.114,.062,.113),BRASS,.015)
	k.box(sword,Vector3.UP*.279,Vector3(.353,.06,.112),SUN,.017)
	k.cyl(sword,Vector3.UP*.436,.039,.039,.263,LINING)
	for i in 5:
		k.cyl(sword,Vector3.UP*(.313+i*.055),.041,.041,.016,PIPING)
	k.ball(sword,Vector3.UP*.586,Vector3.ONE*.056,SUN)

func _flower(k: Kit, root: Node3D, radius: float) -> void:
	var yellow := k.mat(SUN,0,ENAMEL_GLOW)
	var amber := k.mat(MARIGOLD,0,ENAMEL_GLOW)
	for side in [-1,1]:
		var leaf := k.ball(root, Vector3(side*.55,-.78,-.12)*radius,
				Vector3(.26,.63,.13)*radius,LEAF,7)
		leaf.rotation.z = side*.59
	for i in PETALS:
		var a := TAU*i/PETALS
		var radial := Vector3.UP.rotated(Vector3.BACK,a)
		var petal := k.ball(root,radial*radius*.67,Vector3(.19,.43,.14)*radius,
				yellow if i%2 else amber,8)
		petal.rotation.z = a
	k.ball(root,Vector3.BACK*radius*.06,Vector3(.49,.49,.22)*radius,amber)
	k.ball(root,Vector3.BACK*radius*.17,Vector3(.4,.4,.21)*radius,SEED)
	k.star(root,Vector3.BACK*radius*.39,radius*.19,yellow)

func _clip(k: Kit, root: Node3D) -> void:
	k.box(root,Vector3(0,.028,-.014),Vector3(.058,.14,.036),LEATHER,.012)
	k.box(root,Vector3.ZERO,Vector3(.084,.07,.023),k.GOLD,.009)
	k.box(root,Vector3.BACK*.015,Vector3(.057,.043,.014),BLUE,.006)
	k.star(root,Vector3.BACK*.025,.024,PAPER)

func _courier(k: Kit, root: Node3D) -> void:
	# A wax-sealed envelope, piped flap and tied dispatch roll distinguish
	# this blue mail bag from the small leather pocket on the trail tunic.
	var brass := k.mat(k.GOLD,.28,.23)
	k.box(root,Vector3.ZERO,Vector3(.37,.245,.151),LEATHER,.036)
	k.box(root,Vector3.BACK*.033,Vector3(.352,.227,.115),LINING,.029)
	k.box(root,Vector3(0,.042,.085),Vector3(.359,.141,.048),BLUE,.019)
	k.box(root,Vector3(0,.026,.119),Vector3(.179,.106,.02),PAPER,.008)
	for side in [-1,1]:
		k.rod(root,Vector3(side*.168,-.019,.108),Vector3(0,-.058,.102),.009,PIPING)
		k.rod(root,Vector3(side*.083,.07,.131),Vector3(0,.017,.133),.005,PIPING)
		k.box(root,Vector3(side*.128,-.011,.111),Vector3(.034,.169,.025),LEATHER,.009)
		k.box(root,Vector3(side*.128,-.042,.129),Vector3(.048,.033,.018),brass,.006)
	k.ball(root,Vector3(0,.012,.14),Vector3(.031,.031,.012),WAX,10)
	k.star(root,Vector3(0,.012,.154),.019,brass)
	k.rod(root,Vector3(-.195,.138,0),Vector3(.195,.138,0),.043,PAPER,10)
	for side in [-1,1]:
		k.rod(root,Vector3(side*.092,.138,0),Vector3(side*.124,.138,0),.047,LEATHER,10)
		k.rod(root,Vector3(side*.195,.138,0),Vector3(side*.199,.138,0),.024,PIPING,10)
