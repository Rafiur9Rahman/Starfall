extends Node3D
## The North Bridge mail coach. The passenger remains Rue's existing model.
## Paz and the vehicle share one road position, including empty runs.
const Horse := preload("res://room_3d/trail_horse.gd")
const Layout := preload("res://room_3d/town_layout.gd")
const TIMBER := Color("542439")
const VARNISH := Color("b75432")
const SEA := Color("0b6169")
const SUN := Color("ffc665")
const CREAM := Color("fff2c9")
const WHEEL := .48
const DRIVER := Vector3(0,.62,.76)
const SEAT := Vector3(0,.61,-.42)
const SHAFT := Vector3(0,0,2.45)
const LANTERN := Color("ff8723")
var horse := Horse.new()
var wheels:Array[Node3D] = []

func build(k) -> void:
	var shell:Node3D = k.group(self,"Mail coach")
	k.box(shell,Vector3(0,.59,0),Vector3(1.37,.24,2.14),TIMBER,.045)
	k.box(shell,Vector3(0,.89,-.31),Vector3(1.35,.43,1.36),SEA,.04)
	k.box(shell,Vector3(0,1.05,.79),Vector3(1.24,.35,.42),VARNISH,.05)
	for s:float in [-1.,1.]:
		k.box(shell,Vector3(0,1.19,s*.6-.32),Vector3(1.31,.18,.16),VARNISH,.032)
		k.rod(shell,Vector3(s*.45,.62,1.),Vector3(s*.38,.95,2.93),.041,TIMBER)
		k.rod(shell,Vector3(s*.21,1.57,.99),Vector3(s*.24,1.34,3.1),.014,TIMBER)
		for z:float in [-.94,.32]:
			k.cyl(shell,Vector3(s*.61,1.68,z),.056,.044,1.35,SUN,8)
		k.box(shell,Vector3(s*.64,1.08,-.32),Vector3(.09,.064,1.35),SUN)
		k.cyl(shell,Vector3(s*.63,1.43,.61),.081,.072,.19,k.lantern(LANTERN,1.33),8)
		k.cyl(shell,Vector3(s*.63,1.56,.61),.108,.04,.089,TIMBER,8)
		for z:float in [-.72,.69]:
			_wheel(k,s,z)
	# Segmented cloth roof and scalloped brass fringe leave the sides open.
	for i in range(-4,5):
		var p := Vector3(i*.166,2.48-.012*i*i,-.32)
		k.box(shell,p,Vector3(.193,.079,1.63),SEA if i%2==0 else CREAM,.022).rotation.z = -i*.131
		for s:float in [-1.,1.]:
			k.ball(shell,p+Vector3(0,-.048,s*.79),Vector3(.092,.106,.043),SUN,8)
	k.batch_town(shell)
	add_child(horse)
	horse.build(k,0)
	horse.position = SHAFT

func _wheel(k,side:float,z:float) -> void:
	var wheel:Node3D = k.group(self,"Spokes",Vector3(side*.745,WHEEL,z))
	wheels.append(wheel)
	k.cyl(wheel,Vector3.ZERO,.119,.119,.16,SUN).rotation.z = PI*.5
	for i in 16:
		var p := Vector3.UP.rotated(Vector3.RIGHT,TAU*i/16.)*WHEEL
		var q := p.rotated(Vector3.RIGHT,TAU/16.)
		k.rod(wheel,p,q,.048,TIMBER,6)
		if i%2==0:
			k.rod(wheel,Vector3.ZERO,p,.032,VARNISH,6)
	k.batch_town(wheel)

func pose(dt:float,speed:float) -> void:
	for wheel in wheels:
		wheel.rotate_x(dt*speed/WHEEL)
	var p := to_global(SHAFT)
	horse.position.y = Layout.street_y(p)-global_position.y
	horse.pose(dt,speed)
