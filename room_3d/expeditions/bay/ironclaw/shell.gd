extends RefCounted
## The carapace, paired mandibles and piston legs are built in bind space.
## All contact rotations are driven by the same clock as the game hit tests.
const Cut = preload("res://room_3d/expeditions/bay/ironclaw/facets.gd")
const M := Cut.METAL
const E := Cut.ENAMEL
const L := Cut.LIGHT
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const HULL_Y := 1.055
const WATER_Y := -.047
const TOES_Y := WATER_Y - .18
const WADING := preload("res://room_3d/expeditions/bay/ironclaw/wade.gdshader")
const IRON := Color("30344c")
const BLUE := Color("484c63")
const SLATE := Color("6f8294")
const PITCH := Color("211e37")
const COAL := Color("541e37")
const OXIDE := Color("922237")
const ROSE := Color("ca3434")
const VERMILION := Color("ed5030")
const CARMINE := Color("ff7840")
const PEACH := Color("ffba75")
const BRASS := Color("c87632")
const GOLD := Color("ffc357")
const SAND := Color("ffe3a0")
const BONE := Color("fff1d1")
const CYAN := Color("66f8eb")
const PETROL := Color("236074")

var c := Cut.new()
var body: Node3D
var lid: Node3D
var arms := []
var legs := []
var eyes := []
var fangs := []
var core: Node3D
var contact_mesh := PlaneMesh.new()
var contact := ShaderMaterial.new()

func _part(parent: Node3D, title: String, at: Vector3 = O) -> Node3D:
	var joint := Node3D.new()
	joint.name = title
	joint.position = at
	parent.add_child(joint)
	c.start(joint)
	return joint

func build(parent: Node3D) -> void:
	contact_mesh.size = Vector2(.796,.71)
	contact.shader = WADING
	contact.render_priority = 0
	body = _part(parent,"Hull",Y*HULL_Y)
	_chest()
	c.seal()
	lid = _part(body,"Mantle",Vector3(0,.24,.22))
	_mantle()
	c.seal()
	core = _part(body,"Bell bearing",Vector3(0,.055,-.978))
	# Suspended rear lock. Its aqua inlay is revealed when the guard opens.
	c.link(Z*.04,-Z*.06,.337,.289,IRON,M,8)
	c.link(-Z*.05,-Z*.106,.29,.245,GOLD,M,8)
	c.link(-Z*.105,-Z*.137,.24,.202,PETROL,E,8)
	c.compass(-Z*.14,X*.172,Y*.194,-Z*.048,CYAN,L)
	c.seal()
	for i in 2:
		var s := -1. if i == 0 else 1.
		_eye(s)
		_mouth(s)
		_arm(s)
		for j in 4:
			_leg(parent,s,j)

func _chest() -> void:
	# Blue-black soft joints, three overlapping pale sternites and cheek scales.
	c.cut([[Vector3(0,-.59,-.08),.43,.49],[Vector3(0,-.435,-.03),.89,.74],
		[Vector3(0,-.23,-.03),1.101,.89],[O,1.236,1.006],
		[Vector3(0,.304,0),1.08,.957]],X,Z,[PITCH,IRON,PITCH,COAL],E,14)
	for i in 3:
		var a := .48+.07*i
		var p := Vector3(0,-.504+.152*i,.484+.097*i)
		c.cut([[p,.44,.181],[p+Y*.05,a,.249],
			[p+Y*.18+Z*.068,a+.054,.262]],X,Z,[BRASS,[PEACH,SAND,BONE][i]],E,10)
	for s in [-1.,1.]:
		for j in 3:
			var d := Vector3(s*(.48+.22*j),-.207+.065*j,.767-.17*j)
			var a := Vector3(.73*s,0,-.67)
			c.cut([[d-Y*.19,.015,.042],[d,.173,.178],
				[d+Y*.246,.19,.222]],a,a.cross(Y),[ROSE,OXIDE],E,6)
		c.jewel(Vector3(s*.62,.029,.697),Vector3(.332,.258,.269),IRON,E,10)
		c.link(Vector3(s*.57,.01,.747),Vector3(s*.614,.142,.779),.249,.252,BRASS,M,9)
		c.link(Vector3(s*.616,.133,.78),Vector3(s*.61,.172,.771),.259,.236,GOLD,M,9)
	c.cut([[Vector3(0,-.219,1.002),.036,.031],[Vector3(0,.056,1.011),.281,.106],
		[Vector3(0,.22,.92),.173,.092]],X,Z,[IRON,PITCH],M,6)
	c.compass(Vector3(0,.032,1.113),X*.12,Y*.152,Z*.025,GOLD)

func _mantle() -> void:
	# Layered steel rim and a rounded iron-red shell with keel, flanges and
	# pale sunset chips. Crown profile sweeps to the rear over the counter lock.
	c.cut([[Vector3(0,-.176,-.234),1.17,.991],[Vector3(0,-.135,-.247),1.305,1.139],
		[Vector3(0,-.015,-.247),1.344,1.187],[Vector3(0,.037,-.247),1.378,1.195],
		[Vector3(0,.078,-.247),1.344,1.158]],X,Z,[PITCH,IRON,BRASS,GOLD],M,18)
	c.cut([[Vector3(0,.065,-.247),1.307,1.147],[Vector3(0,.145,-.213),1.377,1.183],
		[Vector3(0,.265,-.201),1.299,1.151],[Vector3(0,.454,-.246),1.042,.962],
		[Vector3(0,.579,-.288),.673,.627],[Vector3(0,.612,-.307),.361,.376]],
		X,Z,[OXIDE,ROSE,VERMILION,ROSE,OXIDE],E,18)
	for side in [-1.,1.]:
		# Each horn is a bent, tapered strip, not a repeated straight cone.
		var lateral := Vector3(side,0,0)
		for j in 3:
			var base := Vector3(side*(1.014-.076*j),.133,-.669+.481*j)
			var back := -.514+.105*j
			var tip := Vector3(side*(.602-.034*j),.435-.061*j,back)
			c.cut([[base-lateral*.225,.285,.26],[base+lateral*.054,.271,.255],
				[base+tip*.51,.178,.161],[base+tip*.67,.142,.117],
				[base+tip+Y*.125,.004,.005]],Z,Y,[OXIDE,ROSE,VERMILION,SAND],E,7)
		for j in 3:
			var pin := Vector3(side*(1.191-.031*j),-.048,.332-.374*j)
			c.jewel(pin+X*side*[.013,.139,.087][j],Vector3.ONE*.056,GOLD,M,6)
		# Paired ridges running from the brow to the back frame the crest.
		for j in 2:
			var start := Vector3(side*(.34+.34*j),.539-.099*j,-.88+.061*j)
			c.cut([[start,.02,.053],[start+Vector3(side*.094,.058,.373),.113,.131],
				[start+Vector3(side*.143,.029,.641),.12,.135],
				[start+Vector3(side*.161,-.116,.973),.07,.073],
				[start+Vector3(side*.138,-.213,1.12),.014,.019]],X,Y,
				[OXIDE,VERMILION,CARMINE,PEACH],E,6)
			c.cut([[start+Vector3(side*.047,.102,.178),.013,.016],
				[start+Vector3(side*.094,.164,.373),.051,.036],
				[start+Vector3(side*.143,.146,.641),.047,.036],
				[start+Vector3(side*.166,-.063,.973),.008,.017]],X,Y,[BRASS,GOLD,PEACH],M,6)
		for j in 3:
			var p := Vector3(side*(.515+.141*j),.429-.058*j,.601-.029*j)
			c.jewel(p,Vector3(.063-.008*j,.028,.083-.009*j),SAND,E,7)
	c.cut([[Vector3(0,.282,-1.288),.069,.116],[Vector3(0,.502,-1.031),.253,.168],
		[Vector3(0,.573,-.66),.294,.208],[Vector3(0,.606,-.19),.28,.143],
		[Vector3(0,.491,.328),.184,.169],[Vector3(0,.322,.681),.133,.114],
		[Vector3(0,.132,.989),.033,.043]],X,Y,[IRON,BLUE,IRON,BLUE,IRON,BRASS],M,6)
	# The high crest is a forged three-stage swept spike rather than a roof.
	c.cut([[Vector3(0,.64,-.238),.182,.283],[Vector3(0,.724,-.294),.167,.247],
		[Vector3(0,.817,-.409),.119,.206],[Vector3(0,.95,-.573),.085,.113],
		[Vector3(0,1.027,-.812),.004,.003]],X,Z,[BRASS,GOLD,PEACH,BONE],M,7)
	c.compass(Vector3(0,.616,.301),X*.144,Vector3(0,.118,-.208),Vector3(0,.069,.041),GOLD)
	c.compass(Vector3(0,.683,.342),X*.078,Vector3(0,.043,-.071),Y*.019,CYAN,L)

func _eye(s: float) -> void:
	var stalk := _part(body,"Eye stem",Vector3(s*.554,.161,.863))
	c.link(O,Vector3(s*.073,.447,.212),.123,.103,PITCH,E,8)
	c.link(Y*.014,Vector3(s*.047,.223,.114),.177,.132,OXIDE,E,8)
	c.link(Vector3(s*.047,.21,.104),Vector3(s*.053,.259,.129),.142,.128,PEACH,E,8)
	c.seal()
	var socket := _part(stalk,"Lookout",Vector3(s*.072,.478,.208))
	c.jewel(O,Vector3(.259,.287,.254),PITCH,E,12)
	c.jewel(Vector3(0,.011,.096),Vector3(.225,.249,.214),GOLD,L,12)
	c.jewel(Vector3(-s*.024,.007,.22),Vector3(.144,.169,.102),PITCH,E,10)
	c.jewel(Vector3(-s*.024,.004,.295),Vector3(.079,.104,.045),IRON,E,9)
	c.jewel(Vector3(-s*.024-.042,.081,.323),Vector3(.045,.054,.028),BONE,L,8)
	c.jewel(Vector3(-s*.032+.053,-.056,.332),Vector3.ONE*.023,CYAN,L,7)
	c.seal()
	var brow := _part(stalk,"Visor",Vector3(s*.072,.522,.206))
	c.cut([[Vector3(-s*.281,.012,.218),.072,.024],[Vector3(-s*.074,.148,.115),.253,.113],
		[Vector3(s*.189,.189,.046),.286,.128],[Vector3(s*.283,.232,-.04),.175,.093],
		[Vector3(s*.463,.355,-.132),.004,.003]],Z,Y,[ROSE,VERMILION,CARMINE,PEACH],E,7)
	c.cut([[Vector3(-s*.276,-.007,.241),.071,.019],[Vector3(-s*.091,.101,.271),.097,.051],
		[Vector3(s*.147,.149,.243),.075,.058],[Vector3(s*.269,.204,.116),.059,.015]],Z,Y,[BRASS,GOLD,SAND],M,6)
	c.seal()
	eyes.append([s,stalk,socket,brow])

func _mouth(s: float) -> void:
	var fang := _part(body,"Palp",Vector3(s*.292,-.031,.981))
	c.cut([[Vector3(0,.097,-.024),.101,.084],[Vector3(s*.079,-.013,.031),.12,.148],
		[Vector3(s*.055,-.147,.094),.093,.123],[Vector3(-s*.059,-.214,.115),.045,.079],
		[Vector3(-s*.187,-.183,.13),.002,.004]],X,Z,[OXIDE,VERMILION,PEACH,BONE],E,7)
	c.link(Vector3(s*.124,.036,.01),Vector3(s*.366,.092,.203),.031,.022,BRASS,M,6)
	c.link(Vector3(s*.363,.092,.202),Vector3(s*.537,.184,.306),.024,.002,SAND,M,6)
	c.seal()
	fangs.append([s,fang])


# Every section runs along local +Y, from 0 (hinge) to 1 (next hinge).
# Stretch length only so every joint stays connected as feet and hands swing.
func _segment(parent: Node3D, label: String, r: float, kind: int) -> Node3D:
	var leg := _part(parent,label)
	if kind == 0:
		c.cut([[O,.74*r,.74*r],[Y*.13,.84*r,.84*r],[Y*.28,1.05*r,r],
			[Y*.64,1.15*r,1.19*r],[Y*.84,r,r],[Y,.77*r,.72*r]],
			X,Z,[PITCH,BLUE,OXIDE,ROSE,IRON],E,7)
		c.link(Y*.238,Y*.322,1.102*r,1.11*r,BRASS,M,7)
	elif kind == 1:
		c.cut([[O,.907*r,.941*r],[Y*.087,1.08*r,1.08*r],[Y*.332,1.109*r,1.183*r],
			[Y*.397,1.10*r,1.17*r],[Y*.797,.665*r,.691*r],[Y*.927,.603*r,.644*r],
			[Y,.741*r,.717*r]],X,Z,[IRON,ROSE,PEACH,OXIDE,PITCH,BLUE],E,7)
		c.link(Y*.073,Y*.177,1.125*r,1.16*r,BRASS,M,7)
		c.link(Y*.176,Y*.223,1.16*r,1.156*r,GOLD,M,7)
	else:
		c.cut([[O,.93*r,.906*r],[Y*.12,r,1.07*r],[Y*.354,.847*r,.983*r],
			[Y*.551,.693*r,.687*r],[Y*.724,.431*r,.394*r],[Y,.016,.014]],
			X,Z,[COAL,IRON,BLUE,SAND,PETROL],E,6)
		c.link(Y*.416,Y*.492,.898*r,.808*r,BRASS,M,6)
	c.seal()
	return leg

func _leg(parent: Node3D, s: float, j: int) -> void:
	var thick := [1.,.95,.944,.919]
	var h := Vector3(s*(.886-.047*j),-.156,.521-.354*j)
	var knee := Vector3(s*[1.521,1.776,1.652,1.364][j], [1.238,1.408,1.344,1.112][j], .531-.546*j)
	var toe := Vector3(s*[2.098,2.446,2.358,1.928][j],TOES_Y,.749-.895*j)
	var contact_patch := MeshInstance3D.new()
	contact_patch.name = "Wading"
	contact_patch.mesh = contact_mesh
	contact_patch.material_override = contact
	contact_patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(contact_patch)
	var t: float = thick[j]
	legs.append([s,j,h,knee,toe,
		_segment(parent,"Merus",.174*t,0), _segment(parent,"Shin",.173*t,1),
		_segment(parent,"Dactyl",.147*t,2), contact_patch])

func _arm(s: float) -> void:
	var root := body.get_parent() as Node3D
	var elbow := _segment(root,"Brachium",.263,0)
	var forearm := _segment(root,"Gauntlet",.284,1)
	var palm := _part(root, "Breaker" if s>0. else "Shear")
	# Broader, heavier crusher vs. narrow, fast cutting claw. The red stays
	# on the upper shell and the moving thumb has a steel cap.
	var a := Vector3(-s,0,0)
	var heavy := s>0.
	var h := 1.155 if heavy else .94
	var reach := 1.142 if heavy else 1.207
	var crest := .141 if heavy else .08
	c.cut([[-a*.584+Y*.037,.037,.083],[-a*.492+Y*.043,.304,.375*h],
		[-a*.228+Y*.041,.416,.513*h],[a*.047,.451,.526*h],
		[a*.275-Y*.033,.383,.443*h],[a*.406-Y*.047,.255,.338*h],
		[a*.476-Y*.017,.107,.131*h]],Z,Y,[COAL,OXIDE,ROSE,VERMILION,OXIDE,COAL],E,11)
	# A protective lengthwise rim and swept horn over the upper cutter.
	var path := [
		[-a*.165+Y*(.339*h),.321,.166],
		[a*.176+Y*(.382*h)+Z*.04,.366,.221],
		[a*.457+Y*(.436*h)+Z*.129,.278,.183],
		[a*.574+Y*(.432*h)+Z*.191,.235,.175],
		[a*.812+Y*(.443*h)+Z*.248,.19,.158],
		[a*.998+Y*(.331*h)+Z*.314,.12,.117],
		[a*reach+Y*(.049*h)+Z*.367,.004,.005]]
	c.cut(path,Z,Y,[ROSE,VERMILION,PEACH,BLUE,SAND,BONE],E,9)
	c.cut([[-a*.432+Y*(.257*h)-Z*.072,.171,.108],[-a*.221+Y*(.531*h)-Z*.063,.19,.119],
		[a*.057+Y*(.592*h)-Z*.063,.159,.094],[a*.284+Y*(.599*h),.121,.066],
		[a*.553+Y*(.556*h)+Z*.188,.022,.019]],Z,Y,[IRON,BLUE,BRASS,GOLD],M,7)
	# Saw teeth taper toward the middle of the gap; hinge opens only below.
	for i in 2:
		var tooth := a*(.53+.241*i) + Y*.377*h + Z*(.138+.085*i)
		c.link(tooth,tooth-Y*(.247-.05*i)-a*.043,.133-.027*i,.007,SAND,E,5)
	# Spiny knuckles and overlapping dark and brass boss with luminous inlay.
	for i in 3:
		var origin := -a*(.331+.05*i)+Y*(-.084+.195*i)-Z*.071
		var point := origin-a*(.226+crest-.031*i)+Y*(.175+.046*i)-Z*.058
		c.link(origin,origin.lerp(point,.53),.182-.018*i,.112,OXIDE,E,6)
		c.link(origin.lerp(point,.49),point,.119,.005,PEACH,E,6)
	var p := -a*.059+Y*.012
	c.link(p+Z*.332,p+Z*.431,.359,.329,IRON,M,10)
	c.link(p+Z*.428,p+Z*.479,.337,.272,GOLD,M,10)
	c.link(p+Z*.476,p+Z*.498,.258,.222,BLUE,M,10)
	c.compass(p+Z*.501,X*.205,Y*.209,Z*.061,SAND,M)
	c.compass(p+Z*.562,X*.087,Y*.09,Z*.011,CYAN,L)
	for i in 4:
		var ang := (i+.5)*PI*.5
		c.jewel(p+Z*.489+(X*cos(ang)+Y*sin(ang))*.238,Vector3(.032,.032,.023),SAND,M,6)
	c.seal()
	var thumb := _part(palm,"Hinged finger",a*.17-Y*.202+Z*.061)
	c.cut([[-a*.068,.207,.113],[a*.126-Y*.103,.277,.193],[a*.356-Y*.153+Z*.076,.233,.165],
		[a*.416-Y*.097+Z*.111,.199,.136],[a*.725+Y*.019+Z*.179,.137,.116],
		[a*.856+Y*.096+Z*.204,.066,.07],[a*(reach-.151)+Y*.21+Z*.281,.004,.004]],
		Z,Y,[OXIDE,ROSE,PEACH,IRON,SLATE,BONE],E,8)
	for j in 2:
		var p0 := a*(.283+.199*j)+Z*(.08+j*.063)-Y*.036
		c.link(p0,p0+Y*(.179-.02*j)-a*.026,.084,.007,BONE,E,5)
	c.seal()
	arms.append([s,elbow,forearm,palm,thumb])

func _bind(part: Node3D, base: Vector3, end: Vector3) -> void:
	var span := end-base
	var size := span.length()
	# Rotate from the horizontal instead of flipping about a nearly downward
	# leg. The local +Z basis is projected through the knee to keep its seam.
	var y := span / maxf(.00001,size)
	var x := y.cross(Z).normalized()
	part.transform = Transform3D(Basis(x,span,x.cross(y)),base)


const Score := preload("res://room_3d/expeditions/bay/ironclaw/score.gd")

func _pulse(t: float,a: float,b: float,d: float,e: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(d,e,t))

func pose(kind: int, t: float, clock: float, speed: float) -> void:
	# An envelope per separate mechanical action. The right claw leads the
	# strike by a fraction; the shell and eye sockets overshoot a little later.
	var grip := kind == Score.GRIP
	var lock := kind == Score.BRACE
	var tired := kind == -2
	var fallen := kind == -3
	var wind := 0.
	var lunge := 0.
	var catch := 0.
	var sweep := 0.
	var high := 0.
	var impact := 0.
	var defend := 0.
	var flex := 0.
	if grip:
		wind = _pulse(t,Score.MARK-.18,Score.LAUNCH-.1,Score.LAUNCH,Score.CLASP-.029)
		lunge = _pulse(t,Score.LAUNCH-.061,Score.CLASP-.015,Score.REOPEN-.1,Score.REOPEN+.35)
		catch = _pulse(t,Score.CLASP-.148,Score.CLASP,Score.REOPEN,Score.REOPEN+.252)
		sweep = _pulse(t,Score.ECHO-.57,Score.ECHO-.183,Score.ECHO-.135,Score.ECHO)
		flex = _pulse(t,Score.ECHO-.141,Score.ECHO,Score.ECHO+.129,Score.RELEASE+.29)
	elif lock:
		defend = _pulse(t,Score.BRACE_START,Score.BRACE_LOCK,Score.BRACE_FIRE-.146,Score.BRACE_FIRE+.025)
		flex = _pulse(t,Score.BRACE_FIRE-.136,Score.BRACE_FIRE+.094,Score.BRACE_END,Score.BRACE_END+.48)
	elif kind == Score.TIDE:
		for time: float in Score.SLAMS:
			wind += _pulse(t,time-1.047,time-.83,time-.74,time-.421)
			high += _pulse(t,time-.821,time-.348,time-.198,time)
			impact += _pulse(t,time-.178,time,time+.094,time+.558)
	elif kind==Score.SALVO:
		for shot:float in Score.RELEASES:
			var d=t-shot
			wind+=_pulse(d,-.74,-.39,-.25,.01)
			high+=_pulse(d,-.48,-.14,-.07,.39)
			flex+=_pulse(d,-.16,-.035,.025,.28)
			impact+=.7*_pulse(d,-.04,.04,.14,.34)
	if tired:
		# A counter always starts mid-brace. Peel the claws apart instead of
		# popping into the exhausted pose when the encounter starts its rest.
		defend = 1.-smoothstep(0.,.092,t)
	var worn := _pulse(t,0.,.084,.762,1.) if tired else 0.
	var dead := smoothstep(0.,.75,t) if fallen else 0.
	var breath := sin(clock*2.45)
	var step := clock*12.52
	var gait := smoothstep(.06,3.1,speed)*(1.-maxf(dead,worn))
	var side := 1. if lock else -1.
	var tension := maxf(impact, maxf(defend, wind))
	body.position = Vector3(
		.076*gait*sin(step)+.104*worn*sin(clock*8.),
		HULL_Y + .034*breath + .049*gait*sin(step*2.)-.169*tension+.27*high-.22*impact-.282*worn-.435*dead,
		-.168*wind+.066*lunge+.092*flex-.072*defend-.078*high)
	body.rotation = Vector3(.029*sin(clock*2.71)+.094*tension+.158*impact-.19*high+.203*worn-.247*dead,
		.037*gait*cos(step)+.069*worn*cos(clock*10.),
		.044*gait*side*sin(step)+.022*breath+.047*impact+.105*worn*sin(clock*7.13)+.294*dead)
	lid.rotation.x = -.023*breath+.255*defend+.21*worn+.063*impact+.115*dead
	core.scale = Vector3.ONE*(1.+.251*defend+.147*worn)
	for eye: Array in eyes:
		var s: float = eye[0]
		var stem: Node3D = eye[1]
		var orb: Node3D = eye[2]
		var brow: Node3D = eye[3]
		var blink := 1.-.912*pow(maxf(0.,cos(clock*1.77+.131)),189.)
		stem.rotation.x = .046*breath-.147*high+.292*impact+.09*defend+.447*worn+.692*dead
		stem.rotation.z = s*(.041*sin(clock*2.03+s)-.08*wind-.321*worn-.55*dead)
		orb.scale.y = maxf(.079,blink*(1.-.468*defend-.131*tension-.911*dead))
		orb.rotation.x = -.126
		orb.rotation.y = .148*sin(clock*1.58)+s*(worn*.255+.03)
		brow.rotation.z = s*(.056*breath+.227*wind-.149*worn+.115*defend)
		brow.position.y = .522 + .041*high-.029*wind-.079*defend-.104*(1.-blink)
	for fang: Array in fangs:
		fang[1].rotation.z = fang[0]*(.099*sin(clock*7.)+.242*wind-.086*catch+.267*high+.19*dead)
	for leg: Array in legs:
		var s: float = leg[0]
		var j: int = leg[1]
		var a := step + PI*float(j%2) + (PI if s<0. else 0.)
		var stride := .234*gait*sin(a)
		var lift := .297*gait*maxf(0.,cos(a))
		var reach := .137*tension-.113*high+.115*worn-.238*dead
		var hip: Vector3 = body.transform*leg[2]
		var knee: Vector3 = leg[3]+Vector3(stride*.55*side+s*reach*.36,
			lift*.42+.026*breath-.119*impact+.061*high-.403*dead, -.064*stride)
		var toe: Vector3 = leg[4]+Vector3(stride*side+s*reach,lift+.196*dead,.218*stride-.051*high)
		var ankle := toe.lerp(knee,.362)+Vector3(s*.152,.028,-.09)
		var film: MeshInstance3D = leg[8]
		film.visible = not fallen
		var centre := toe.lerp(ankle,clampf((WATER_Y-toe.y)/maxf(.01,ankle.y-toe.y),0.,1.))
		film.position = Vector3(centre.x, WATER_Y+.008, centre.z)
		film.rotation.y = j*1.717+s*(.42+.27*sin(clock*2.55+.9*j))
		film.scale = Vector3.ONE*(.934+.066*sin(clock*2.+s*j)+lift*1.09+.37*impact)
		_bind(leg[5],hip,knee)
		_bind(leg[6],knee,ankle)
		_bind(leg[7],ankle,toe)
	for arm: Array in arms:
		var s: float = arm[0]
		var palm: Node3D = arm[3]
		var thumb: Node3D = arm[4]
		var idle := .076*sin(clock*2.45+.87*s)
		var hip := body.transform * Vector3(s*.904,-.118,.331)
		var elbow := Vector3(s*(1.488+.178*wind-.07*defend-.174*catch),
			.704+.057*breath+.631*high-.204*impact-.181*worn-.222*dead,
			.524-.124*defend+.323*lunge+.058*flex)
		var relaxed := 1.-maxf(maxf(defend,catch),maxf(impact,flex))
		var width := 1.89 + .122*relaxed + .142*wind - .911*catch -.894*defend+.13*high-.35*impact+.106*worn-.071*dead
		var y := 1.181+idle+.073*gait*sin(step+s)+.119*wind+.409*sweep+.192*defend-.107*catch+.983*high-.593*impact-.527*worn-.62*dead
		var z := 1.157+.148*relaxed+.026*s-.227*wind+.443*lunge-.054*defend+.286*impact-.104*high+.391*flex-.172*sweep-.168*worn
		if grip and s<0.:
			width += .15*sweep-.811*flex
			z += .474*flex
		if grip and s>0.:
			z -= .238*flex
			y -= .21*sweep
		if kind==Score.SALVO:
			for i in Score.RELEASES.size():
				var d:float=t-Score.RELEASES[i]
				var firing=1. if (i%2==0)==(s<0.) else -.4
				y+=firing*.72*_pulse(d,-.71,-.16,.025,.34)
				z+=firing*.74*_pulse(d,-.21,.0,.06,.31)
		palm.position = Vector3(s*width,y,z)
		palm.rotation = Vector3(-.106*wind-.761*high+.116*impact+.038*sin(clock*1.86+s)+.147*dead,
			s*(.187+.164*wind+.397*catch-.273*defend+.288*flex-.031*high+.272*worn),
			s*(-.167+idle-.176*wind+.027*catch+.225*defend-.459*high+.041*impact+.218*worn+.357*dead))
		var opening :=  .572 + idle+.313*wind+.144*lunge+.218*sweep-1.04*catch-.731*flex-.572*defend-.518*impact-.318*high+.312*worn
		thumb.rotation.z = s*maxf(-.014,opening)*(1.-dead)
		_bind(arm[1],hip,elbow)
		_bind(arm[2],elbow,palm.position)
