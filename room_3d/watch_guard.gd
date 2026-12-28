extends "res://room_3d/resident.gd"
## Keep the resident's gait, reach, blink and greeting. A field cap,
## tabard and a bow or buckler identify the two duties even at dusk.
const STEEL := Color("506586")
const SKY := Color("9fd6e4")
const SHAFT := Color("f3c061")
const PLUME := Color("ff8030")
const FRONT := Color("1c2340")
var archer := false
var aim := 0.
var _grip:Node3D

func _neighbour_hair(k,hair:Color,coat:Color) -> void:
	k.ball(_head,Vector3(0,.036,-.098),Vector3(.36,.35,.299),hair,16)
	for side:float in [-1.,1.]:
		k.ball(_head,Vector3(side*.308,.087,.125),Vector3(.068,.143,.095),hair)
		k.box(_head,Vector3(side*.365,.046,-.036),Vector3(.056,.294,.205),STEEL,.022)
		k.ball(_head,Vector3(side*.392,.109,.001),Vector3.ONE*.049,k.GOLD,8)
	k.ball(_head,Vector3(0,.239,-.04),Vector3(.419,.284,.391),STEEL,18)
	for h in [.173,.258]:
		k.cyl(_head,Vector3(0,h,-.02),.424,.419,.036,k.GOLD,20)
	k.cyl(_head,Vector3(0,.211,-.019),.428,.425,.067,coat,20)
	k.cyl(_head,Vector3(0,.16,.019),.475,.444,.043,FRONT,20)
	k.star(_head,Vector3(0,.232,.418),.109,k.GOLD)
	k.ball(_head,Vector3(0,.504,-.054),Vector3.ONE*.101,k.GOLD,10)
	var tint := PLUME if archer else coat.lightened(.32)
	k.ball(_head,Vector3(.005,.613,-.187),Vector3(.088,.129,.252),tint).rotation.x = .46
	k.ball(_head,Vector3(.006,.602,-.436),Vector3(.063,.079,.193),tint).rotation.x = -.78

func _outfit(k,skin:Color,coat:Color) -> void:
	k.cyl(_torso,Vector3.UP*.258,.106,.12,.177,skin)
	k.ball(_torso,Vector3.UP*.089,Vector3(.239,.229,.19),STEEL,16)
	_flare(k,coat,.252,.177,k.GOLD)
	k.box(_torso,Vector3(0,.083,.171),Vector3(.238,.359,.054),coat,.019)
	k.cyl(_torso,Vector3.UP*.231,.266,.217,.103,coat,14)
	k.cyl(_torso,Vector3.UP*.206,.268,.264,.037,k.GOLD,14)
	k.star(_torso,Vector3(0,.118,.215),.085,k.GOLD)
	k.cyl(_torso,Vector3.DOWN*.038,.248,.247,.068,LEATHER,14)
	k.box(_torso,Vector3(0,-.041,.254),Vector3(.089,.073,.024),k.GOLD)
	if archer:
		var tube:Node3D = k.group(_torso,"Quiver",Vector3(-.212,.196,-.28))
		tube.rotation.z = .562
		k.cyl(tube,Vector3.ZERO,.091,.13,.656,LEATHER,9)
		for height in [-.311,.304]:
			k.cyl(tube,Vector3.UP*height,.143,.145,.045,k.GOLD,9)
		for i in 4:
			var at := Vector3(sin(i*1.6)*.081,.44+.038*i,cos(i*1.6)*.081)
			k.cyl(tube,at,.014,.014,.442,SHAFT,6)
			k.box(tube,at+Vector3.UP*.128,Vector3(.064,.153,.066),PLUME if i%2 else CREAM)
	else:
		k.box(_torso,Vector3(.164,-.113,.183),Vector3(.21,.162,.082),SADDLE,.034)
		k.ball(_torso,Vector3(.161,-.101,.231),Vector3.ONE*.026,k.GOLD)

func arm(k) -> void:
	_grip = k.group(_elbows[1],"Bow" if archer else "Buckler",Vector3(0,-WRIST,.061))
	if archer:
		_bow(k)
	else:
		for data in [[.39,.01,FRONT],[.36,.026,k.GOLD],[.312,.043,uniform]]:
			k.cyl(_grip,Vector3.BACK*data[1],data[0],data[0],.055,data[2],12).rotation.x = PI*.5
		k.star(_grip,Vector3.BACK*.092,.215,k.GOLD)
		for i in 8:
			var edge := Vector2.from_angle(i*PI*.25)*.323
			k.ball(_grip,Vector3(edge.x,edge.y,.074),Vector3.ONE*.028,CREAM,6)
	k.batch_town(_grip)

func _bow(k) -> void:
	var wood := Color("d37839")
	for hand:float in [-1.,1.]:
		var previous := Vector3.ZERO
		for i in range(1,8):
			var theta := float(i)/7.
			var point := Vector3(0,hand*theta*.908,.151*sin(theta*PI)-.214*theta)
			k.rod(_grip,previous,point,.047-theta*.022,k.GOLD if i in [2,6] else wood)
			k.ball(_grip,point,Vector3.ONE*(.05-theta*.024),k.GOLD if i==7 else wood,7)
			previous = point
	k.rod(_grip,Vector3(0,-.908,-.214),Vector3(0,.908,-.214),.008,CREAM,5)
	k.cyl(_grip,Vector3.ZERO,.062,.061,.266,LEATHER,9)

func _apply_pose(delta:float,speed:float,talking:bool) -> void:
	super(delta,speed,talking)
	if not _grip:
		return
	var shoulder := lerpf(-.22,-1.2,aim)
	var elbow := lerpf(-.67,-.38,aim)
	_arms[1].rotation = Vector3(shoulder,0,.31-aim*.29)
	_elbows[1].rotation.x = elbow
	_grip.rotation = Vector3(-shoulder-elbow,.23-.25*aim,-.43+aim*.35)
	if archer:
		_grip.rotate_object_local(Vector3.FORWARD,.42)
		_arms[0].rotation.x = -.341-.473*aim
		_elbows[0].rotation.x = -.61-aim*1.24
