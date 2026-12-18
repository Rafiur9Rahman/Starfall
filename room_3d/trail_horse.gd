extends Node3D
## Four cob-sized horses for Starfall's compact travellers. Pose space has
## forward on +Z, sole on Y=0 and the rider anchored to the moving saddle.
signal contact(index: int, speed: float)
const Kit := preload("res://room_3d/kit.gd")
const NAMES := ["Bramble","Honey","Lark","Ink"]
# Coat, mane, muzzle, blanket and the four stocking flags, in stride order.
const MARKS := [
	["b54f2d","471f29","713329","247e77",9],
	["e69436","ffda87","9a5237","934355",15],
	["d3d4de","6d6380","82778e","346ab1",3],
	["332d48","201b32","4d4053","78358a",12]
]
const SOCK := Color("fff0cf")
const SOLE := Color("372b37")
const TACK := Color("542c31")
const STRAP := Color("874131")
const GOLD := Color("ffc260")
const EYE := Color("131328")
const BELLY := .91
const BACK := .364
const FRONT := .388
const SEAT := Vector3(0,.34,-.048)
const HINGE := .96
const HEEL := .085
const UPPER := .449
const LOWER := .434
const FLANK := .162
const GROUND := .001
const RINGS := 14
const BLINK_TIME := .174
const MOVE_START := .15
const TROT := 4.45
const GALLOP := 14.7
const HOOVES := [Vector2(-1,1),Vector2(1,1),Vector2(-1,-1),Vector2(1,-1)]
# Horizontal slices from the tail to the breast. The two axes are
# centre height and half spans across and upward.
const BARREL := [
	[-.677,.05,.017,.035],[-.635,.033,.166,.177],[-.519,.019,.261,.267],
	[-.373,.011,.295,.286],[-.17,-.01,.284,.254],[.048,-.018,.288,.252],
	[.298,-.003,.269,.285],[.431,.013,.243,.274],[.55,.013,.176,.208],[.624,.027,.016,.059]
]
var k: Kit
var slot := 0
var coat: Color
var mane: Color
var nose: Color
var dye: Color
var body: Node3D
var neck: Node3D
var tail: Node3D
var eyes: Node3D
var ears: Array[Node3D] = []
var upper: Array[Node3D] = []
var lower: Array[Node3D] = []
var hoof: Array[Node3D] = []
var reins: Array[Node3D] = []
var head: Node3D
var phase := .36
var _time := 0.0
var _power := 0.0
var _fast := 0.0
var _idle := 0.0
var _last := PackedFloat32Array([0,0,0,0])
var _turn := 0.0
var lean := 0.0
var surge := 0.0
var tilt := 0.0

func _bone(root: Node3D, label: String, at := Vector3.ZERO) -> Node3D:
	var joint := k.group(root,label,at)
	joint.set_meta(&"animated",true)
	return joint

func build(kit: Kit, index: int) -> void:
	k = kit
	slot = index
	name = NAMES[slot]
	coat = Color(MARKS[slot][0])
	mane = Color(MARKS[slot][1])
	nose = Color(MARKS[slot][2])
	dye = Color(MARKS[slot][3])
	_idle = index*2.4
	body = _bone(self,"Withers",Vector3.UP*BELLY)
	_loft(body,BARREL,coat,false)
	_tack()
	_crest()
	_tail()
	for i in HOOVES.size():
		_leg(i)
	k.batch_town(body)
	pose(0,0)

# Sweep a closed elliptical profile. Normals come from neighbouring rings
# so the shoulder and muzzle appear continuous under a moving lamp.
func _loft(root: Node3D, profile: Array, colour: Color, upright := true) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shape := PackedVector3Array()
	for row in profile:
		for i in RINGS:
			var a := TAU*i/RINGS
			var across: float = row[2]*cos(a)
			var out: float = row[1]+row[3]*sin(a)
			shape.append(Vector3(across,row[0],out) if upright else Vector3(across,out,row[0]))
	for j in profile.size():
		for i in RINGS:
			var n := (i+1)%RINGS
			var p := (i+RINGS-1)%RINGS
			var along := shape[mini(profile.size()-1,j+1)*RINGS+i]-shape[maxi(0,j-1)*RINGS+i]
			var round_edge := shape[j*RINGS+n]-shape[j*RINGS+p]
			var normal := along.cross(round_edge).normalized()
			st.set_normal(normal if upright else -normal)
			st.add_vertex(shape[j*RINGS+i])
			if j==profile.size()-1:
				continue
			var a := j*RINGS+i
			var b := j*RINGS+n
			for q in ([a,b,a+RINGS,b,b+RINGS,a+RINGS] if upright else [a,a+RINGS,b,b,a+RINGS,b+RINGS]):
				st.add_index(q)
	for i in range(1,RINGS-1):
		var last := (profile.size()-1)*RINGS
		for q in ([0,i,i+1,last,last+i+1,last+i] if not upright else [0,i+1,i,last,last+i,last+i+1]):
			st.add_index(q)
	k._piece(root,Vector3.ZERO,st.commit(),colour)

func _tack() -> void:
	# The panels fall away from the seat on both sides of the girth.
	k.ball(body,Vector3(0,.225,-.044),Vector3(.285,.074,.334),dye)
	k.ball(body,Vector3(0,.285,-.045),Vector3(.207,.061,.199),TACK)
	for z in [-.208,.105]:
		k.ball(body,Vector3(0,.298,z),Vector3(.166,.066,.052),STRAP)
	for s in [-1,1]:
		var blanket := k.group(body,"Saddle cloth",Vector3(.268*s,.077,-.048))
		blanket.rotation.z = s*.258
		k.box(blanket,Vector3.ZERO,Vector3(.048,.33,.594),dye,.024)
		for y in [-.131,-.099]:
			k.box(blanket,Vector3(.025*s,y,0),Vector3(.009,.013,.585),GOLD)
		k.star(blanket,Vector3(.029*s,-.01,-.189),.072,SOCK).rotation.y = PI*.5*s
		k.box(blanket,Vector3(.026*s,.053,.125),Vector3(.019,.38,.048),TACK)
		k.box(blanket,Vector3(.039*s,.121,.125),Vector3(.009,.047,.058),GOLD)
		for j in 2:
			k.rod(blanket,Vector3(.028*s,.141,.058),Vector3(.152*s,-.271,.082+j*.115),.012,STRAP)
		k.rod(blanket,Vector3(.152*s,-.271,.078),Vector3(.152*s,-.271,.202),.018,GOLD)
		if slot==2:
			for spot in [Vector3(.254,.092,-.489),Vector3(.269,.009,-.465),Vector3(.244,.024,-.531),Vector3(.269,.077,-.441)]:
				k.ball(body,Vector3(s*spot.x,spot.y,spot.z),Vector3(.021,.044,.039),Color("9997ad"),8)

func _crest() -> void:
	neck = _bone(body,"Neck",Vector3(0,.071,.341))
	_loft(neck,[[-.11,.021,.158,.17],[.05,.049,.201,.237],[.211,.098,.19,.226],
			[.36,.167,.148,.203],[.545,.242,.114,.15],[.641,.284,.099,.069]],coat)
	for j in 7:
		var t := float(j)/6.0
		var at := Vector3(-.06,.221+.42*t,-.102+.296*t*t)
		var lock := k.ball(neck,at,Vector3(.09,.141,.078),mane,10)
		lock.rotation.x = .67
		lock.rotation.z = -.48
		if j%2==0:
			k.ball(neck,at+Vector3(-.029,.029,-.009),Vector3(.07,.13,.075),mane.lightened(.073),10).rotation.x = .52
	head = _bone(neck,"Cheeks",Vector3(0,.515,.294))
	_loft(head,[[-.293,.243,.1,.112],[-.225,.204,.114,.133],[-.118,.126,.157,.179],
			[.018,.069,.183,.203],[.133,.029,.168,.15],[.202,.01,.118,.098],[.236,.017,.029,.019]],coat)
	k.ball(head,Vector3(0,-.311,.25),Vector3(.137,.122,.142),nose)
	k.ball(head,Vector3(0,-.391,.228),Vector3(.101,.056,.098),nose)
	k.ball(head,Vector3(0,-.293,.357),Vector3(.065,.066,.036),SOCK if slot==0 else nose)
	var face := k.group(head,"Blaze",Vector3(0,.025,.266))
	face.rotation.x = -.486
	if slot==0:
		k.ball(face,Vector3(0,-.092,-.017),Vector3(.037,.168,.029),SOCK,10)
	if slot!=1:
		k.star(face,Vector3(0,.037,.003),.07,SOCK,slot+4)
	k.rod(head,Vector3(-.116,-.17,.297),Vector3(.116,-.17,.297),.024,STRAP)
	k.rod(head,Vector3(-.142,.109,.19),Vector3(.142,.109,.19),.023,dye)
	k.ball(head,Vector3(0,.111,.211),Vector3.ONE*.029,GOLD,8)
	eyes = _bone(head,"Blink",Vector3.UP*.012)
	for s in [-1,1]:
		var ear := _bone(head,"Ear",Vector3(.114*s,.155,.022))
		ears.append(ear)
		_loft(ear,[[-.011,0,.04,.045],[.079,0,.064,.041],[.169,.005,.034,.027],[.219,.021,.006,.006]],coat)
		k.ball(ear,Vector3(0,.094,.032),Vector3(.03,.074,.011),Color("c4776d"),8)
		k.batch_town(ear)
		var eye := k.group(eyes,"Eye",Vector3(s*.145,0,.181))
		eye.rotation.y = s*.872
		k.ball(eye,Vector3.ZERO,Vector3(.055,.066,.029),EYE)
		k.ball(eye,Vector3(.012,.023,.024),Vector3.ONE*.017,Color.WHITE,8)
		k.ball(eye,Vector3(-.012,-.026,.018),Vector3(.024,.013,.009),Color("935337"),8)
		k.ball(head,Vector3(s*.091,-.31,.35),Vector3(.028,.025,.018),EYE,8)
		k.rod(head,Vector3(s*.124,-.254,.197),Vector3(s*.174,.04,-.009),.019,STRAP)
		k.rod(head,Vector3(s*.174,.04,-.009),Vector3(s*.114,.195,-.04),.018,STRAP)
		k.rod(head,Vector3(s*.113,-.171,.306),Vector3(s*.124,-.254,.197),.021,STRAP)
		k.ball(head,Vector3(s*.174,.048,-.012),Vector3.ONE*.031,GOLD,8)
		k.ball(head,Vector3(s*.129,-.248,.195),Vector3.ONE*.027,GOLD,8)
		for segment in 2:
			var rein := k.rod(body,Vector3.DOWN*.5,Vector3.UP*.5,.012,TACK)
			rein.set_meta(&"animated",true)
			reins.append(rein)
	for i in 3:
		var curl := k.ball(head,Vector3(-.104+i*.074,.197,.119),Vector3(.06,.079,.119),mane,10)
		curl.rotation.x = .44
		curl.rotation.z = -i*.24
	k.batch_town(eyes)
	k.batch_town(head)
	k.batch_town(neck)

func _tail() -> void:
	tail = _bone(body,"Brush",Vector3(0,.139,-.586))
	_loft(tail,[[-.78,-.261,.023,.021],[-.69,-.243,.09,.061],[-.47,-.214,.129,.095],
		[-.208,-.171,.126,.128],[-.069,-.106,.108,.123],[.047,-.026,.074,.085]],mane)
	for s in [-1,1]:
		k.ball(tail,Vector3(s*.082,-.393,-.259),Vector3(.033,.249,.033),mane.lightened(.054)).rotation.x = .064
	k.batch_town(tail)

func _leg(i: int) -> void:
	var front: bool = HOOVES[i].y>0
	var sock: bool = (int(MARKS[slot][4]) & (1<<i))!=0
	var thigh := _bone(self,"Shoulder" if front else "Haunch")
	var calf := _bone(thigh,"Knee" if front else "Hock",Vector3.DOWN*UPPER)
	var toe := _bone(calf,"Fetlock",Vector3.DOWN*LOWER)
	upper.append(thigh)
	lower.append(calf)
	hoof.append(toe)
	_loft(thigh,[[-UPPER,0,.065,.076],[-.359,.004,.071,.088],[-.255,.02,.095,.116],
			[-.133,.011,.115,.15 if front else .173],[.016,0,.126,.165 if front else .195],
			[.128,0,.079,.095],[.166,0,.025,.041]],coat)
	k.ball(calf,Vector3.ZERO,Vector3(.074,.089,.084),coat,10)
	var base := SOCK if sock else coat.darkened(.21)
	k.cyl(calf,Vector3.DOWN*.124,.048,.069,.245,coat,10)
	k.cyl(calf,Vector3.DOWN*.322,.054,.052,.22,base,10)
	k.ball(calf,Vector3.DOWN*.386,Vector3(.069,.078,.07),base,10)
	k.cyl(toe,Vector3(0,-.017,.018),.088,.065,.132,SOLE,10).scale.z = 1.22
	k.cyl(toe,Vector3(0,-.071,.02),.089,.088,.022,Color("ae794b"),10).scale.z = 1.22
	k.batch_town(toe)
	k.batch_town(calf)
	k.batch_town(thigh)

func saddle() -> Vector3:
	return body.transform*SEAT

func _strap(node: Node3D, start: Vector3, end: Vector3) -> void:
	node.position = (end+start)*.5
	node.quaternion = Quaternion(Vector3.UP,(end-start).normalized())
	node.scale.y = end.distance_to(start)

func _bridle() -> void:
	for i in 2:
		hold_rein(i,Vector3((-.211 if i==0 else .211),.395,.183))

func hold_rein(i: int, grip: Vector3) -> void:
	var s := -1 if i==0 else 1
	var bit := neck.transform*head.transform*Vector3(s*.129,-.248,.195)
	var curve := neck.transform*Vector3(.222*s,.249,.181)
	_strap(reins[i*2],bit,curve)
	_strap(reins[i*2+1],curve,grip)

func pose(dt: float, speed: float, steering := 0.0) -> void:
	_time += dt
	var idle := _time+_idle
	var relaxed := Settings.reduced_motion
	_power = move_toward(_power,clampf(sqrt(speed/TROT),0.0,1.0),dt*7)
	_fast = lerpf(_fast,smoothstep(TROT,TROT*2.65,speed),1-exp(-dt*12))
	_turn = lerpf(_turn,steering,1-exp(-dt*9.5))
	var cadence := lerpf(1.61,2.52,_fast)*sqrt(clampf(speed/TROT,0,1))
	phase = fposmod(phase+dt*cadence,1.0)
	var step := phase*TAU
	var lift := lerpf(-cos(step*2-.96),-cos(step-1.66),_fast)
	surge = _power*lift
	lean = 0.0 if relaxed else _power*_turn
	var breath := sin(2.07*idle)*(1.0-_power) if not relaxed else 0.0
	tilt = _power*(.032*sin(step)+.076*_fast*sin(step+.74)) if not relaxed else 0.0
	body.position.y = BELLY+(.004*breath+surge*lerpf(.026,.063,_fast)-.042*_power)*(.36 if relaxed else 1.0)
	body.rotation = Vector3(tilt,0,-.083*lean)
	var glance := smoothstep(.7,.96,sin(.9*idle))*(1.0-_power) if not relaxed else 0.0
	neck.rotation.x = .19*glance+.02*breath+.087*_power+tilt*.85
	neck.rotation.y = sin(idle*.61)*.42*glance+.118*lean
	head.rotation.x = -.032+tilt*.64-.084*glance
	var blink := fposmod(idle,4.23)/BLINK_TIME
	eyes.scale.y = 1.0 if relaxed else 1.0-.92*sin(clampf(blink,0.0,1.0)*PI)
	for i in ears.size():
		ears[i].rotation.z = (.22+.25*glance)*(1 if i==0 else -1)
		ears[i].rotation.x = .21 if relaxed else .22-.16*sin(idle*2.2+i*2.1)-.5*_fast
	tail.rotation.x = .052+.54*_power+.16*_fast+tilt
	tail.rotation.z = 0.0 if relaxed else .12*sin(idle*2.63)+.2*lean+.39*glance*sin(idle*6.8)
	_bridle()
	for i in HOOVES.size():
		_stride(i,speed,cadence)

func _stride(i: int, speed: float, cadence: float) -> void:
	# The outside rear hoof leads into a gallop, followed by the inside
	# hind and the fore pair. At a trot the diagonal pairs arrive together.
	const TROT_TIME := [0.0,.5,.5,0.0]
	const FAST_TIME := [.40,.56,.03,.215]
	var advance := lerpf(TROT_TIME[i],FAST_TIME[i],_fast)
	var t := fposmod(phase-advance,1.0)
	if t<_last[i] and _last[i]-t>.5 and speed>MOVE_START:
		contact.emit(i,speed)
	_last[i] = t
	var leg: Vector2 = HOOVES[i]
	var front := leg.y>0.0
	var travel := speed/maxf(.01,cadence)
	var support := minf(.46,lerpf(.621,.883,_fast)/maxf(.01,travel))
	var span := .5*travel*support
	var z := lerpf(span,-span,minf(1,t/support))
	var rise := 0.0
	var pitch := 0.0
	if t>support:
		var swing := (t-support)/(1.0-support)
		rise = sin(PI*swing)*lerpf(.125,.29,_fast)*_power
		# Flex the fetlock before reaching ahead for the next contact.
		var push := sin(TAU*swing)
		z = lerpf(-span,span,smoothstep(.14,.86,swing))-.048*push*_power
		pitch = (sin(PI*swing)*.55+.32*push)*_power
	var centre := FRONT if front else -BACK
	var joint := body.transform*Vector3(leg.x*FLANK,HINGE-BELLY,centre)
	var wish := Vector3(joint.x,HEEL+GROUND+rise,centre+z)
	# The scapula slides with the reach. Keep the planted hoof at its
	# target even at the longest extension of the leading foreleg.
	joint = wish+(joint-wish).limit_length(UPPER+LOWER-.0015)
	var extension := wish-joint
	var l := clampf(extension.length(),.12,UPPER+LOWER-.001)
	var a := acos(clampf((UPPER*UPPER+l*l-LOWER*LOWER)/(2.0*UPPER*l),-1,1))
	var b := acos(clampf((LOWER*LOWER+l*l-UPPER*UPPER)/(2.0*LOWER*l),-1,1))
	var angle := -atan2(extension.z,-extension.y)
	upper[i].position = joint
	upper[i].rotation.x = angle-leg.y*a
	lower[i].rotation.x = leg.y*(a+b)
	hoof[i].rotation.x = pitch-angle-leg.y*b
