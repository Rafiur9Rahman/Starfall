extends "res://room_3d/district_resident.gd"
## The orchard grower and Willowbank's duck keeper. Prop offsets are
## measured from the palms in jacket space, so a stride moves the whole grip.
const STRAW := Color("ffbd52")
const WICKER := Color("d47c37")
const PIPPIN := Color("ed3930")
const RIB := Color("3e5231")
const DOWN := Color("fff6d9")
const BILL := Color("ff9619")
const APPLE_TURN := 3.4
const NESTLE := 3.8
const QUACK := 1.54
const BASKET_GRIP := Vector3(-.104,-.071,.112)
const DUCK_GRIP := Vector3(0,.001,.081)
var _basket: Node3D
var _fruit: Node3D
var _duck: Node3D
var _duck_head: Node3D

func _dress(k) -> void:
	k.cyl(_torso,Vector3.UP*.261,.109,.126,.176,skin)
	if identity=="bram":
		_grower(k)
		_harvest(k)
	else:
		_keeper(k)
		_duckling(k)

func _grower(k) -> void:
	var dark := hair.darkened(.22)
	k.ball(_head,Vector3(0,.022,-.115),Vector3(.37,.317,.291),dark,16)
	for i in 9:
		var a := PI*i/8
		k.ball(_head,Vector3(cos(a)*.322,-.066,-sin(a)*.31-.039),Vector3(.109,.127,.111),hair,10)
	# Five scallops around the chin leave the rosy nose above a swept moustache.
	for i in range(-2,3):
		var p := Vector3(i*.102,-.276+.018*i*i,.205-.018*i*i)
		k.ball(_head,p,Vector3(.117,.129,.104),dark,14)
	for side in [-1,1]:
		k.ball(_head,Vector3(side*.259,.1,.14),Vector3(.103,.151,.099),hair).rotation.z = side*.67
		k.ball(_head,Vector3(side*.131,.088,.278),Vector3(.092,.043,.035),dark).rotation.z = -side*.33
		k.ball(_head,Vector3(side*.099,-.145,.301),Vector3(.124,.062,.059),hair,16).rotation.z = -side*.32
	k.ball(_head,Vector3(0,-.069,.32),Vector3(.074,.054,.06),skin.lerp(PIPPIN,.37),16)
	var hat: Node3D = k.group(_head,"Straw boater",Vector3.UP*.221)
	hat.rotation = Vector3(-.112,0,.053)
	k.cyl(hat,Vector3.DOWN*.038,.537,.331,.102,STRAW,BRIM_SIDES)
	k.cyl(hat,Vector3.DOWN*.099,.537,.542,.034,STRAW,BRIM_SIDES)
	k.ball(hat,Vector3.UP*.068,Vector3(.337,.205,.332),STRAW,BRIM_SIDES)
	k.cyl(hat,Vector3.UP*.06,.348,.341,.076,OLIVE,BRIM_SIDES)
	for i in 3:
		k.cyl(hat,Vector3.UP*(.122+i*.045),.331-i*.036,.297-i*.036,.053,STRAW,BRIM_SIDES)
	k.ball(hat,Vector3(.326,.128,.172),Vector3(.123,.05,.032),OLIVE).rotation.z = .69
	k.rod(hat,Vector3(.244,.064,.2),Vector3(.397,.19,.19),.009,RIB)
	k.ball(_torso,Vector3.UP*.115,Vector3(.251,.21,.188),coat,16)
	k.ball(_torso,Vector3.DOWN*.055,Vector3(.275,.162,.21),OLIVE,16)
	k.cyl(_torso,Vector3.UP*.03,.266,.247,.158,OLIVE,16).scale.z = .794
	k.box(_torso,Vector3(0,-.006,.203),Vector3(.197,.152,.047),OLIVE.lightened(.1),.023)
	k.star(_torso,Vector3(0,-.006,.229),.055,k.GOLD)
	for side in [-1,1]:
		var buckle := Vector3(side*.133,.112,.176)
		k.rod(_torso,Vector3(side*.166,.279,.04),buckle,.041,OLIVE)
		k.rod(_torso,Vector3(side*.166,.279,.04),Vector3(-side*.128,.078,-.177),.04,OLIVE)
		k.box(_torso,buckle,Vector3(.091,.092,.041),k.GOLD,.012)
		k.box(_torso,buckle+Vector3.BACK*.023,Vector3(.057,.056,.016),OLIVE,.006)
		k.ball(_torso,buckle+Vector3(0,-.043,.024),Vector3.ONE*.016,k.GOLD,8)

func _apple(k, parent: Node3D, at: Vector3, size: float, red: Color) -> void:
	k.ball(parent,at,Vector3(1,.946,1)*size,red,12)
	k.rod(parent,at+Vector3.UP*size*.71,at+Vector3(.18,1.36,0)*size,size*.097,k.WOOD,6)
	k.ball(parent,at+Vector3(.44,1.09,0)*size,Vector3(.51,.182,.21)*size,OLIVE,8).rotation.z = .47

func _harvest(k) -> void:
	_basket = k.group(_torso,"Apple basket")
	_basket.set_meta(&"animated",true)
	_fruit = k.group(_torso,"Picked apple")
	_fruit.set_meta(&"animated",true)
	_apple(k,_fruit,Vector3.ZERO,.092,PIPPIN)
	k.batch(_fruit)
	# Stagger each course of wicker over the one below it.
	const COURSES := 4
	const WEAVE := 16
	k.cyl(_basket,Vector3.ZERO,.119,.161,.173,k.WOOD,WEAVE)
	for layer in COURSES:
		var radius := .126+layer*.011
		for i in WEAVE:
			var a := TAU*(i+.5*(layer%2))/WEAVE
			var p := Vector3(sin(a)*radius,layer*.043-.063,cos(a)*radius)
			k.ball(_basket,p,Vector3(.044,.028,.016),WICKER if layer<3 else STRAW,8).rotation.y = a
	for i in 12:
		var a := PI*i/12
		var b := PI*(i+1)/12
		k.rod(_basket,Vector3(.144*cos(a),.074+.15*sin(a),-.045),
				Vector3(.144*cos(b),.074+.15*sin(b),-.045),.014,WICKER,6)
	for side in [-1,1]:
		_apple(k,_basket,Vector3(side*.071,.089,.046),.071,PIPPIN)
	_apple(k,_basket,Vector3(.001,.126,-.052),.077,BERRY)
	k.batch(_basket)

func _keeper(k) -> void:
	var silver := hair.lightened(.37)
	k.ball(_head,Vector3(0,-.047,-.178),Vector3(.353,.195,.209),hair,16)
	for side in [-1,1]:
		for i in 3:
			var curl := Vector3(side*(.364+.038*sin(i*1.65)),.086-.084*i,-.073)
			k.ball(_head,curl,Vector3(.111,.098,.119),hair).rotation.z = side*.52
		k.ball(_head,Vector3(side*.321,.037,.093),Vector3(.06,.116,.068),silver).rotation.z = side*.4
		k.ball(_head,Vector3(side*.133,.104,.28),Vector3(.087,.042,.035),silver).rotation.z = -side*.37
		k.ball(_head,Vector3(side*.072,-.188,.269),Vector3(.089,.076,.07),hair).rotation.z = -side*.58
		k.ball(_head,Vector3(side*.031,-.211,.293),Vector3(.056,.081,.063),silver)
	k.ball(_head,Vector3(0,-.085,.327),Vector3(.078,.067,.069),skin.lerp(PIPPIN,.31),16)
	k.ball(_torso,Vector3.UP*.066,Vector3(.279,.253,.22),coat,16)
	k.cyl(_torso,Vector3.UP*.024,.269,.274,.195,coat,16).scale.z = .795
	# Raised chevrons around the entire jumper, including the back.
	const STITCHES := 14
	for i in STITCHES:
		var a := TAU*i/STITCHES
		var cable: Node3D = k.group(_torso,"Cable",Vector3(.256*sin(a),.032,.205*cos(a)))
		cable.rotation.y = a
		for side in [-1,1]:
			for j in range(-1,2):
				k.ball(cable,Vector3(side*.022,j*.083,0),Vector3(.023,.064,.026),coat,8).rotation.z = -side*.55
		k.ball(cable,Vector3.DOWN*.159,Vector3(.071,.057,.038),RIB,10)
		k.ball(cable,Vector3.UP*.237+Vector3.FORWARD*.044,Vector3(.067,.067,.067),RIB,10)
	for arm in _elbows:
		k.cyl(arm,Vector3.DOWN*.103,.086,.084,.084,RIB)
		k.ball(arm,Vector3.DOWN*.023,Vector3(.091,.111,.098),coat)
		k.batch(arm)

func _duckling(k) -> void:
	_duck = k.group(_torso,"Duckling")
	_duck.set_meta(&"animated",true)
	k.ball(_duck,Vector3.ZERO,Vector3(.178,.114,.117),DOWN,16)
	k.ball(_duck,Vector3(-.151,.039,0),Vector3(.084,.04,.067),DOWN).rotation.z = -.71
	for side in [-1,1]:
		k.ball(_duck,Vector3(-.047,.006,side*.099),Vector3(.109,.064,.039),CREAM).rotation.z = -.17
	_duck_head = k.group(_duck,"Duck bill",Vector3(.117,.053,.021))
	_duck_head.set_meta(&"animated",true)
	k.ball(_duck_head,Vector3.UP*.074,Vector3(.093,.096,.089),DOWN,16)
	k.ball(_duck_head,Vector3(.094,.055,0),Vector3(.067,.026,.051),BILL)
	k.ball(_duck_head,Vector3(.099,.038,0),Vector3(.051,.017,.044),BREAD)
	for side in [-1,1]:
		for half in [-1,1]:
			var eye := Vector3(.028+.01*half,.086,side*(.085-.003*half))
			k.ball(_duck_head,eye,Vector3(.017,.006,.006),INK,8).rotation.z = -half*.69
	k.batch(_duck_head)
	k.batch(_duck)

func _palm(i: int, upper: Vector3, lower: Vector3) -> Vector3:
	var shoulder := _arms[i]
	var elbow := _elbows[i]
	shoulder.quaternion = Quaternion(Vector3.DOWN,upper.normalized())
	elbow.quaternion = shoulder.quaternion.inverse()*Quaternion(Vector3.DOWN,lower.normalized())
	return shoulder.transform*(elbow.transform*(Vector3.DOWN*WRIST))

func _perform(amount: float, time: float) -> void:
	if identity=="bram":
		var turn := sin(TAU*time/APPLE_TURN)*amount
		_basket.position = _palm(1,Vector3(.76,-.61,.21),Vector3(.37,-.35,.88))+BASKET_GRIP
		var upper := Vector3(-.38,-.89,.26).lerp(Vector3(-.51,.18,.84),amount)
		var lower := Vector3(-.18,-.61,.77).lerp(Vector3(-.19,.66+turn*.11,.73),amount)
		_fruit.position = _palm(0,upper,lower)+Vector3(.009,.037+.064*amount,.072-.014*amount)
		_fruit.rotation = Vector3(.14*turn,.85*turn,-.24+.31*turn)
		_head.rotation = _head.rotation.lerp(Vector3(.16,-.58,.08+.069*turn),amount)
	else:
		var cuddle := amount*(.5-.5*cos(TAU*time/NESTLE))
		var bob := amount*sin(TAU*time/QUACK)
		var centre := Vector3.ZERO
		for i in 2:
			var side := -1.0 if i==0 else 1.0
			centre += _palm(i,Vector3(side*.18,-.6+.21*cuddle,.77),Vector3(-side*.62,-.23+.15*cuddle,.75))
		_duck.position = centre*.5+DUCK_GRIP
		_duck.rotation.z = .081*bob
		_duck_head.rotation = Vector3(0,-.22+.27*bob,.09+.24*bob)
		_head.rotation = _head.rotation.lerp(Vector3(.11+.065*cuddle,-.04,-.155*cuddle),amount)
