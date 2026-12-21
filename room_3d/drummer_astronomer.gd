extends "res://room_3d/district_resident.gd"
## The festival drummer and the observatory's stargazer.
signal drum_hit(accent: bool)
const HITS_PER_BAR := 4
var at_supper := false
var _last_beat := -1
const HONEY := Color("ffae29")
const PLUM := Color("503058")
const MIDNIGHT := Color("322445")
const LILAC := Color("d39dec")
const DRUM := Vector3(0,-.065,.392)
const DRUM_RADIUS := .195
const RIM_Y := .103
const SKIN_DEPTH := .026
const MALLET_LENGTH := .268
const MALLET_TIP := .035
const MALLET_LIFT := .95
const ELBOW_LIFT := .44
const HEAD_NOD := .075
const BAR_SECONDS := 1.16
const SKY_PITCH := .29
const SKY_SCAN := .11
const SCAN_SECONDS := 6.4
const EYEPIECE := Vector3(-EYE_SPACING,EYE_Y,.314)
const GRIP_OFFSET := .066
const ARM_RAISE := Vector3(0,.058,.098)
const CARRY_ANGLE := Vector3(-.43,0,-.258)
const OBSERVE_ANGLE := Vector3(-1.51,.192,-.258)
const FOLDED_AXIS := Vector3(-.41,.82,.39)
const TWISTS := 6

var _mallets: Array[Node3D] = []
var _scope: Node3D
var _handle: Node3D
var _shoulder: Vector3


func _dress(k) -> void:
	k.cyl(_torso,Vector3.UP*.258,.106,.12,.177,skin)
	k.ball(_torso,Vector3.UP*.089,Vector3(.229,.22,.176),coat,16)
	k.cyl(_torso,Vector3.UP*.045,.214,.223,.135,coat,16).scale.z = .81
	k.ball(_head,Vector3(0,.071,-.071),Vector3(.374,.321,.326),hair,20)
	for side in [-1,1]:
		k.ball(_head,Vector3(side*.347,-.134,.056),Vector3.ONE*.038,k.GOLD)
	if identity == "zella":
		_curls(k)
		_uniform(k)
		if not at_supper:
			_snare(k)
	else:
		_shoulder = _arms[0].position
		_waves(k)
		_mantle(k)
		if not at_supper:
			_telescope(k)
	k.batch(_hem)


func _curls(k) -> void:
	var puff := Vector3(-.381,.349,-.157)
	var shade := hair.lightened(.053)
	k.ball(_head,puff,Vector3(.266,.234,.244),hair,16)
	for i in CURL_COUNT:
		var a := TAU*i/CURL_COUNT
		var offset := Vector3(.22*cos(a),.189*sin(a),.06*cos(a*3))
		k.ball(_head,puff+offset,Vector3(.136,.139,.148),shade if i%3 == 0 else hair)
		k.ball(_head,puff+offset*.66+Vector3.BACK*.142,Vector3.ONE*.119,hair)
	for i in 9:
		var a := (i-4)*.38
		var edge := Vector3(.31*sin(a),.042+.218*cos(a)-.064*absf(sin(a*2)),.081+.109*cos(a))
		k.ball(_head,edge,Vector3(.108,.129,.112),hair if i%2 else shade).rotation.z = -a
	k.ball(_head,Vector3(-.076,.252,.205),Vector3(.214,.096,.117),shade).rotation.z = .56
	var ribbon: Node3D = k.group(_head,"Encore",Vector3(-.277,.308,.184))
	ribbon.rotation.z = .56
	for side in [-1,1]:
		k.ball(ribbon,Vector3(side*.095,0,0),Vector3(.101,.081,.054),HONEY).rotation.z = side*.35
	k.ball(ribbon,Vector3.ZERO,Vector3.ONE*.056,k.GOLD)
	k.box(ribbon,Vector3(-.118,-.126,-.012),Vector3(.084,.232,.036),HONEY,.014).rotation.z = -.62
	k.star(_head,Vector3(-.257,.194,.313),.098,k.GOLD)


func _uniform(k) -> void:
	_flare(k,coat,.273,.15,k.GOLD)
	k.cyl(_torso,Vector3.UP*.272,.14,.128,.084,coat)
	k.cyl(_torso,Vector3.UP*.311,.136,.137,.018,k.GOLD)
	k.rod(_torso,Vector3(0,.303,.133),Vector3(0,-.01,.19),.013,k.GOLD)
	for side in [-1,1]:
		k.ball(_torso,Vector3(side*.211,.258,0),Vector3(.094,.032,.106),k.GOLD)
	for i in 3:
		var y := .228-.069*i
		var z := .148+.022*i
		k.rod(_torso,Vector3(-.082,y,z),Vector3(.082,y,z),.013,HONEY)
		for side in [-1,1]:
			k.ball(_torso,Vector3(side*.082,y,z),Vector3.ONE*.029,k.GOLD)
	# The sling wraps behind the shoulder, with a brass buckle at the rim.
	var strap := [Vector3(-.18,.023,.248),Vector3(-.239,.055,0),Vector3(-.084,.115,-.181),Vector3(.15,.278,-.09),
		Vector3(.152,.275,.105),Vector3(.121,.21,.188),Vector3(.026,.032,.264)]
	for i in range(1,strap.size()):
		k.rod(_torso,strap[i-1],strap[i],.031,CREAM)
	k.box(_torso,strap.back(),Vector3(.077,.049,.039),k.GOLD,.008)


func _snare(k) -> void:
	var shell: Node3D = k.group(_torso,"Festival snare",DRUM)
	k.cyl(shell,Vector3.ZERO,DRUM_RADIUS,DRUM_RADIUS,RIM_Y*2,coat,24)
	k.cyl(shell,Vector3.UP*RIM_Y,DRUM_RADIUS,DRUM_RADIUS,SKIN_DEPTH,CREAM,24)
	for side in [-1,1]:
		k.cyl(shell,Vector3.UP*(RIM_Y*side),.207,.207,.024,HONEY,24)
	for i in 16:
		var a := TAU*(i+.5)/16
		var b := TAU*(i+1.5)/16
		var y := RIM_Y if i%2 else -RIM_Y
		var bolt := Vector3(.205*sin(a),y,.205*cos(a))
		k.ball(shell,bolt,Vector3.ONE*.016,k.GOLD,8)
		if i not in [7,15]:
			k.rod(shell,bolt,Vector3(.205*sin(b),-y,.205*cos(b)),.008,k.GOLD)
	k.star(shell,Vector3.BACK*.202,.07,k.GOLD)
	for i in 2:
		var stick: Node3D = k.group(_torso,"Mallet")
		stick.set_meta(&"animated",true)
		k.cyl(stick,Vector3.UP*.083,.017,.021,MALLET_LENGTH+.102,SADDLE)
		k.ball(stick,Vector3.UP*MALLET_LENGTH,Vector3.ONE*MALLET_TIP,CREAM)
		k.cyl(stick,Vector3.UP*.222,.022,.022,.023,k.GOLD)
		k.batch(stick)
		_mallets.append(stick)


func _waves(k) -> void:
	var shade := hair.darkened(.15)
	k.ball(_head,Vector3(0,-.056,-.212),Vector3(.379,.272,.207),shade,16)
	for side in [-1,1]:
		k.ball(_head,Vector3(side*.299,-.024,-.104),Vector3(.146,.212,.201),hair)
		k.ball(_head,Vector3(side*.313,.084,.128),Vector3(.097,.166,.128),shade).rotation.z = side*.54
		k.ball(_head,Vector3(side*.238,.229,.169),Vector3(.235,.112,.113),hair,16).rotation.z = -side*.73
	k.ball(_head,Vector3(-.103,.255,.227),Vector3(.263,.107,.102),hair,16).rotation.z = .665
	k.ball(_head,Vector3(-.225,.221,.251),Vector3(.19,.066,.063),hair.lightened(.105)).rotation.z = .564
	# The braid is attached below the moving head so it stays on her shoulder.
	for i in TWISTS:
		var centre := Vector3(.296+.014*i,.472-.062*i,.004+.031*i)
		for side in [-1,1]:
			var offset := Vector3(side*.04,side*.013,0)
			k.ball(_torso,centre+offset,Vector3(.069,.096,.082),hair if i%2 else shade).rotation.z = side*.67
	k.cyl(_torso,Vector3(.382,.113,.182),.081,.084,.047,k.GOLD).rotation.z = .31
	k.ball(_torso,Vector3(.408,.032,.195),Vector3(.087,.081,.077),hair)
	# Taper the tips of an open arc for the crescent pin.
	for i in 16:
		var a := 1.51+4.62*i/15
		var point := Vector3(.205+.068*cos(a),.235+.068*sin(a),.304)
		k.ball(_head,point,Vector3.ONE*(.008+.025*sin(PI*i/15)),k.GOLD,8)


func _mantle(k) -> void:
	_flare(k,PLUM,.297,.239,LILAC)
	k.box(_hem,Vector3(0,-.119,.23),Vector3(.063,.248,.025),LILAC,.01).rotation.x = -.299
	k.cyl(_torso,Vector3.UP*.03,.238,.237,.063,LEATHER,16).scale.z = .834
	k.box(_torso,Vector3(0,.031,.202),Vector3(.096,.081,.027),k.GOLD,.009)
	k.box(_torso,Vector3(0,.031,.216),Vector3(.051,.043,.011),LEATHER)
	k.ball(_torso,Vector3(0,.25,0),Vector3(.268,.081,.207),MIDNIGHT)
	k.ball(_torso,Vector3(0,.077,-.154),Vector3(.336,.247,.11),MIDNIGHT)
	for side in [-1,1]:
		var panel: Node3D = k.group(_torso,"Cape",Vector3(side*.166,.166,.132))
		panel.rotation = Vector3(-.16,side*.361,side*.333)
		k.box(panel,Vector3.ZERO,Vector3(.255,.233,.092),MIDNIGHT,.036)
		k.rod(panel,Vector3(-side*.113,.111,.045),Vector3(-side*.113,-.102,.045),.009,k.GOLD)
		k.rod(panel,Vector3(-side*.113,-.102,.045),Vector3(side*.109,-.102,.045),.009,k.GOLD)
		if side > 0:
			var stars := [Vector3(-.046,.059,.055),Vector3(.023,.006,.055), Vector3(-.023,-.064,.055),Vector3(.081,-.048,.055)]
			for point in stars:
				k.star(panel,point,.029 if point == stars[1] else .019,k.GOLD)
				if point != stars[1]:
					k.rod(panel,stars[1],point,.005,k.GOLD)
	k.star(_torso,Vector3(0,.248,.218),.068,k.GOLD)


func _telescope(k) -> void:
	_scope = k.group(_torso,"Skyglass")
	_scope.set_meta(&"animated",true)
	var brass = k.mat(k.GOLD,.43,.1)
	k.rod(_scope,Vector3.ZERO,Vector3.BACK*.407,.056,LEATHER,16)
	for ring in [Vector3(.023,.059,.046),Vector3(.126,.065,.058),Vector3(.263,.074,.103),Vector3(.39,.093,.064)]:
		k.cyl(_scope,Vector3.BACK*ring.x,ring.y,ring.y,ring.z,brass,16).rotation.x = PI*.5
	k.ball(_scope,Vector3.BACK*.421,Vector3(.075,.075,.026),k.mat(Color("409ae4"),.3,.42),16)
	k.ball(_scope,Vector3(-.027,.034,.442),Vector3(.019,.013,.007),CREAM)
	k.batch(_scope)
	_handle = k.cyl(_torso,Vector3.ZERO,.022,.024,1.0,brass)
	_handle.set_meta(&"animated",true)


func _perform(amount: float, time: float) -> void:
	if at_supper:
		return
	if identity == "zella":
		for stick in _mallets:
			stick.visible = not umbrella.open
		if not umbrella.open:
			_drum(amount,time)
	else:
		_stargaze(amount,time)


func _palm(i: int) -> Vector3:
	return _arms[i].transform * (_elbows[i].transform * (Vector3.DOWN*WRIST))


func _drum(amount: float, time: float) -> void:
	var beat := TAU*time/BAR_SECONDS
	var hit := floori(time*HITS_PER_BAR/BAR_SECONDS)
	if hit!=_last_beat and is_equal_approx(amount,1.0):
		drum_hit.emit(hit%HITS_PER_BAR==0)
	_last_beat = hit
	_head.rotation.x += amount*HEAD_NOD*cos(beat*4)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var lift := absf(sin(beat+i*PI*.5))
		_arms[i].rotation = Vector3(-.395,0,side*.4)
		_elbows[i].rotation.x = -1.148-ELBOW_LIFT*lift*amount
		var stick := _mallets[i]
		stick.position = _palm(i)
		# Aim from the animated palm to a pad on the skin at each downbeat.
		var pad := DRUM+Vector3(side*.102,RIM_Y+SKIN_DEPTH*.5+MALLET_TIP,.013)
		var strike := (pad-stick.position).normalized().rotated(Vector3.RIGHT,-lift*MALLET_LIFT)
		var rest := Vector3(.205*side,1,.22).normalized()
		stick.quaternion = Quaternion(Vector3.UP,rest.slerp(strike,amount))


func _stargaze(amount: float, time: float) -> void:
	var pitch := SKY_PITCH+SKY_SCAN*sin(TAU*time/SCAN_SECONDS)
	_head.rotation = _head.rotation.lerp(Vector3(-pitch,0,0),amount)
	_arms[0].position = _shoulder+ARM_RAISE*amount
	_arms[0].rotation = CARRY_ANGLE.lerp(OBSERVE_ANGLE,amount)
	_elbows[0].rotation.x = CARRY_ELBOW-.041*amount
	var hand := _palm(0)
	var folded := Quaternion(Vector3.BACK,FOLDED_AXIS.normalized())
	_scope.quaternion = folded.slerp(_head.quaternion,amount)
	_scope.position = (hand-_scope.basis.z*.112).lerp(_head.transform*EYEPIECE,amount)
	# A sliding brass handle keeps the raised glass steady at eye level.
	var joint := _scope.transform*Vector3(0,-.028,GRIP_OFFSET)
	_handle.position = (joint+hand)*.5
	_handle.quaternion = Quaternion(Vector3.UP,(joint-hand).normalized())
	_handle.scale.y = joint.distance_to(hand)
