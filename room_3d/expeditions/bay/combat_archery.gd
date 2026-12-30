extends RefCounted
## A bent bow, with both string halves tied to the same physical nocking point.
const Kit := preload("res://room_3d/kit.gd")
const Samples := preload("res://room_3d/combat_samples.gd")
const RISER := .1
const NOCK_HEIGHT := .088
const REST_SIDE := -.048
const DRAW := .467
const SHAFT := .837
const BEND_LIMIT := .83
const ITERATIONS := 17
var tip: Vector2
var nock := Vector3.ZERO
var limbs: Array[Node3D] = []
var cord: Array[Node3D] = []
var winding: Array[Node3D] = []
var arrow: Node3D
var tension_error := 0.0

func _init(k: Kit, bow: Node3D, family: int) -> void:
	tip = Samples.tip(family)
	limbs = [bow.get_node("Lower"), bow.get_node("Upper")]
	var silk := k.mat(Color("fff1c0") if family!=Samples.MOON else Samples.LILAC, .12, .12)
	for side in 2:
		cord.append(k.cyl(bow, Vector3.ZERO,.005,.005,1.,silk,8))
		winding.append(k.cyl(bow, Vector3.ZERO,.007,.007,1.,Samples.WRAP[family],7))
	arrow = k.group(bow,"Arrow")
	# The shaft lies on the archer-facing side of the rest, above the knuckles.
	k.rod(arrow,Vector3.ZERO,Vector3.LEFT*SHAFT,.012,Color("b9733e"),9)
	var brass:=k.mat(Samples.PALE,.33,.12)
	var steel:=k.mat(Color("b7dceb"),.42,.11)
	var dye:Color=[Samples.RED,Samples.GREEN,Samples.PURPLE][family]
	for x in [.014,.161, SHAFT-.04]:
		k.rod(arrow,Vector3.LEFT*x,Vector3.LEFT*(x+.023),.016,brass,8)
	var head:=k.group(arrow,"Point",Vector3.LEFT*SHAFT)
	head.rotation.z=PI*.5
	k.cyl(head,Vector3.UP*.038,.057,.0008,.121,steel,4).scale.z=.49
	k.cyl(head,Vector3.UP*.008,.022,.014,.065,brass,8)
	for i in 3:
		var vane:=k.group(arrow,"Feather")
		vane.rotation.x=TAU*i/3.
		k.box(vane,Vector3(-.098,.018,0),Vector3(.103,.041,.009),dye,.003).rotation.z=.19
		k.box(vane,Vector3(-.094,.02,0),Vector3(.015,.042,.011),brass,.003).rotation.z=-.39
	fit(0.0)

# The shorter lower limb leaves room for the saddle.
func _span(s:float) -> float:
	return .91 if s>0. else .59

# A hinge at each fadeout leaves the grip stationary. Solve each angle
# separately because the arrow sits a little above the centre of the string.
func _bend(s:float, draw:float) -> float:
	if draw<=0. and is_zero_approx(nock.z):
		return 0.
	var origin:=Vector2(0.,RISER)
	var shoulder:=Vector2(tip.x,RISER+_span(s)*(tip.y-RISER))
	var length:=shoulder.y-s*NOCK_HEIGHT
	var lo:=0.
	var hi:=BEND_LIMIT
	for i in ITERATIONS:
		var angle:float=(lo+hi)*.5
		var end:=origin+(shoulder-origin).rotated(-angle)
		var offset:=Vector3(end.x,s*end.y,0)-nock
		if offset.length_squared()>length*length:
			lo=angle
		else:
			hi=angle
	return (lo+hi)*.5

func _tie(node:Node3D, start:Vector3, end:Vector3) -> void:
	var span:=end-start
	node.position=(start+end)*.5
	node.basis=Basis(Quaternion(Vector3.UP,span.normalized()))*Basis.from_scale(Vector3(1.,span.length(),1.))

func fit(pull:float,form:=0.0) -> void:
	nock=Vector3(lerpf(tip.x,DRAW,pull),NOCK_HEIGHT,REST_SIDE*form)
	arrow.position=nock
	arrow.visible=form>.001
	arrow.scale.x=maxf(.001,form)
	tension_error=0.
	for side in 2:
		var s:=1.0 if side else -1.0
		var limb:=limbs[side]
		limb.basis=Basis(Vector3.RIGHT,0. if side else PI)*Basis(Vector3.BACK,-_bend(s,pull))*Basis.from_scale(Vector3(1.,_span(s),1.))
		limb.position=Vector3.UP*s*RISER-limb.basis.y*RISER
		var end:=limb.transform*Vector3(tip.x,tip.y,0)
		var thread:Vector3=end-nock
		tension_error=maxf(tension_error,absf(thread.length()-(RISER+_span(s)*(tip.y-RISER)-s*NOCK_HEIGHT)))
		_tie(cord[side],nock,end)
		_tie(winding[side],nock,nock+thread.normalized()*.052)
