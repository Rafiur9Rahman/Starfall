extends RefCounted
## Stormfin. Angular lightning markings sit over an indigo-to-lagoon manta.
## The outer pair of vanes, the cephalic horns and the tail all trail motion.
const Loft = preload("res://room_3d/expeditions/bay/stormfin/fin_loft.gd")
const INK := Color("151537")
const BERRY := Color("362276")
const SHADE := Color("23285f")
const INDIGO := Color("3a43b3")
const LAPIS := Color("464ed1")
const AZURE := Color("1c93dd")
const TURQUOISE := Color("12c9d6")
const MINT := Color("79ffec")
const ICE := Color("c3f9ed")
const LEMON := Color("ffec68")
const ORANGE := Color("f79739")
const CREAM := Color("fffac5")
const UP := Vector3.UP
const FRONT := Vector3.BACK
const SIDES := [-1.0,1.0]
const HOVER := 0.52
const DIP := 0.224
const RIPPLE_Y := 0.047
const SAIL := [
	# span, elevation, leading edge, trailing edge, camber
	[0.36,0.025,0.68,-0.82,0.257], [0.65,0.060,0.78,-1.14,0.224],
	[0.92,0.070,0.73,-1.30,0.199], [1.15,0.045,0.66,-1.01,0.166],
	[1.41,0.005,0.52,-1.08,0.141], [1.61,-0.024,0.40,-1.27,0.117],
	[1.81,-0.026,0.25,-1.04,0.103], [1.98,-0.015,0.13,-0.97,0.088],
	[2.19,0.026,-0.03,-1.04,0.079], [2.40,0.112,-0.24,-1.20,0.065],
	[2.59,0.236,-0.49,-1.13,0.048], [2.75,0.428,-0.78,-0.98,0.025],
	[2.82,0.582,-0.96,-0.961,0.004]
]
const CHORD := [0.0,0.047,0.113,0.326,0.632,0.765,0.928,1.0]
const CAMBER := [0.0,0.56,0.84,1.0,0.75,0.51,0.22,0.0]
const BANDS := [INK,AZURE,INDIGO,SHADE,BERRY,LAPIS,TURQUOISE]
const UNDER := [INK,TURQUOISE,ICE,MINT,AZURE,BERRY,TURQUOISE]
const BODY := [
	# z, half breadth, elevation, dorsal height, belly depth
	[-1.115,0.115,0.014,0.094,0.090],[-0.86,0.341,0.008,0.210,0.145],
	[-0.49,0.560,0.010,0.342,0.284],[-0.05,0.730,0.022,0.425,0.388],
	[0.40,0.788,0.042,0.451,0.433],[0.71,0.687,0.026,0.408,0.373],
	[0.93,0.527,0.005,0.319,0.312],[1.08,0.328,-0.028,0.235,0.213],
	[1.19,0.122,-0.052,0.087,0.109],[1.20,0.010,-0.064,0.005,0.008]
]
const HULL_SHADE := [LAPIS,INDIGO,SHADE,INK,AZURE,ICE,ICE,ICE]
var g := Loft.new()
var body: Node3D
var eyes: Array[Node3D] = []
var antennae: Array[Node3D] = []
var wakes: Array[Node3D] = []
var lantern: StandardMaterial3D
var cap: StandardMaterial3D

func build(parent: Node3D, k) -> void:
	body = k.group(parent,"Stormfin",UP*HOVER)
	g.setup(body)
	_hull()
	_sail()
	_whip()
	for s in SIDES:
		_wing(s)
		_face(s,k)
		_wash(parent,s)
	g.finish("Velvet and seafoam",Color("31458d"),0.10)
	for s in SIDES:
		_wing_lines(s)
	g.follow = Loft.TAIL
	g.strand([[0,0.15,-1.02,0.051],[0,0.142,-1.31,0.038],[0,0.088,-1.67,0.035],[0,0.058,-2.38,0.026],[0,0.055,-2.72,0]],MINT)
	g.follow = Loft.CENTER
	g.strand([[0,0.496,0.34,0.016],[0,0.472,0.57,0.057],[0,0.394,0.83,0.048],[0,0.215,1.065,0.006]],MINT,Vector3.RIGHT)
	lantern = g.finish("Pulse channels",Color("0de2ff"),0.48).material_override
	for s in SIDES:
		_bolt(s)
	g.follow = Loft.TAIL
	g.strand([[0,0.00,-2.22,0.09],[0,0.093,-2.46,0.132],[0,0.082,-2.52,0.110],[0,0.19,-2.96,0.001]],LEMON,Vector3.RIGHT,0.5,5)
	g.follow = Loft.CENTER
	g.strand([[0,0.56,0.13,0.032],[0,0.742,-0.07,0.068],[0,0.894,-0.36,0.040],[0,1.035,-0.77,0.004]],LEMON,UP,0.76,6)
	cap = g.finish("Live filament",Color("ffd025"),0.34).material_override
	pose(0.0,0.0,0.0,0.0,0.0,0.0,0.0)

func _hull() -> void:
	g.follow = Loft.CENTER
	for s in SIDES:
		var prev := PackedVector3Array()
		for row in BODY:
			var ring := PackedVector3Array()
			for j in 9:
				var a := j*PI/8.0
				ring.append(Vector3(s*sin(a)*row[1],row[2]+cos(a)*(row[3] if j<4 else row[4]),row[0]))
			for j in 8:
				if prev.is_empty():
					continue
				var a := (float(j)+0.5)*PI/8.0
				var tint: Color = HULL_SHADE[j]
				if row[0] > 0.9 and j == 4:
					tint = TURQUOISE
				g.panel(prev[j],ring[j],ring[j+1],prev[j+1],Vector3(s*sin(a),cos(a),0),tint)
			prev = ring
		# Cheek blades and the edges of the mantle.
		g.strand([[s*0.13,0.36,0.84,0.024],[s*0.37,0.313,0.72,0.061],[s*0.59,0.246,0.53,0.055],[s*0.77,0.237,0.28,0.024]],AZURE,UP,1.22)
		g.strand([[s*0.02,-0.147,1.168,0.017],[s*0.16,-0.130,1.161,0.028],[s*0.306,-0.092,1.093,0.017],[s*0.386,-0.071,1.037,0.002]],INK,UP,1.4)
		g.strand([[s*0.255,-0.234,1.034,0.028],[s*0.473,-0.192,0.861,0.040],[s*0.587,-0.218,0.55,0.043],[s*0.488,-0.191,-0.295,0.002]],TURQUOISE)
		for i in 3:
			var z := 0.56-i*0.173
			g.strand([[s*0.386,-0.346,z+0.044,0.009],[s*0.525,-0.293,z,0.032],[s*0.621,-0.253,z-0.096,0.005]],INDIGO,FRONT)

func _sail() -> void:
	# Double crescent dorsal crest. The forward edge crests in lemon light.
	g.strand([[0,0.307,0.49,0.12],[0,0.416,0.172,0.208],[0,0.566,-0.16,0.223],[0,0.723,-0.394,0.161],[0,1.035,-0.77,0.004]],SHADE,UP,0.52)
	g.strand([[0,0.314,0.22,0.065],[0,0.417,-0.14,0.167],[0,0.444,-0.49,0.18],[0,0.721,-0.957,0.0]],AZURE,UP,0.43)
	for s in SIDES:
		g.strand([[s*0.212,0.355,0.36,0.071],[s*0.258,0.424,0.144,0.1],[s*0.271,0.5,-0.16,0.078],[s*0.283,0.533,-0.505,0.0]],INDIGO,UP,0.82)
		g.strand([[s*0.19,0.413,0.315,0.016],[s*0.23,0.468,0.192,0.054],[s*0.268,0.551,-0.129,0.032],[s*0.283,0.533,-0.505,0.0]],TURQUOISE)
		# V-shaped stabilisers overlap the start of the tail.
		g.strand([[s*0.248,0.04,-0.555,0.127],[s*0.381,0.082,-0.982,0.173],[s*0.429,0.162,-1.241,0.116],[s*0.713,0.307,-1.627,0]],LAPIS,Vector3.RIGHT,0.46)
		g.strand([[s*0.398,0.059,-0.66,0.03],[s*0.566,0.089,-0.991,0.054],[s*0.549,0.17,-1.248,0.045],[s*0.713,0.307,-1.627,0]],TURQUOISE,Vector3.RIGHT,0.67)

func _whip() -> void:
	g.follow = Loft.TAIL
	g.strand([[0,0,-0.714,0.207],[0,0.023,-1.05,0.141],[0,0.049,-1.25,0.098],[0,0.018,-1.68,0.073],[0,0.014,-2.29,0.046],[0,0.032,-2.563,0.025]],SHADE,UP,1.2,9)
	for s in SIDES:
		g.strand([[0,0,-2.072,0.032],[s*0.09,0.021,-2.26,0.092],[s*0.17,0.052,-2.38,0.091],[s*0.21,0.114,-2.701,0]],AZURE,Vector3.RIGHT,0.52)
		g.strand([[0,0.048,-2.182,0.02],[s*0.164,0.115,-2.407,0.039],[s*0.21,0.114,-2.701,0]],MINT)

func _p(s: float, r: int, t: float, top: bool = true, lift: float = 0.0) -> Vector3:
	var row: Array = SAIL[r]
	var y: float = row[1]
	for j in CHORD.size()-1:
		if t <= CHORD[j+1]:
			var u := inverse_lerp(CHORD[j],CHORD[j+1],t)
			y += lerpf(CAMBER[j],CAMBER[j+1],u) * row[4] * (1.0 if top else -0.82)
			break
	return Vector3(s*row[0],y+lift,lerpf(row[2],row[3],t))

func _wing(s: float) -> void:
	g.follow = Loft.LEFT if s<0 else Loft.RIGHT
	for r in SAIL.size()-1:
		for j in CHORD.size()-1:
			var a: float = CHORD[j]
			var b: float = CHORD[j+1]
			for top in [true,false]:
				var tone: Color = BANDS[j] if top else UNDER[j]
				if top and j == 3 and r in [1,2,3,6,7]:
					tone = INDIGO
				g.panel(_p(s,r,a,top),_p(s,r,b,top),_p(s,r+1,b,top),_p(s,r+1,a,top),UP if top else -UP,tone)

func _wing_lines(s: float) -> void:
	g.follow = Loft.LEFT if s<0 else Loft.RIGHT
	for r in range(1,SAIL.size()-1):
		var width := 0.033 + 0.025*smoothstep(1,8,r)
		g.panel(_p(s,r,0.034,true,0.006),_p(s,r,0.034+width,true,0.006),_p(s,r+1,0.034+width,true,0.006),_p(s,r+1,0.034,true,0.006),UP,MINT)
	for r in [2,3,4,6,7,8,9]:
		var p := _p(s,r,0.812 if r%3 else 0.718,true,0.01)
		var diff := (_p(s,r+1,0.75)-_p(s,r-1,0.75)).normalized()
		var fwd := (_p(s,r,0.5)-_p(s,r,1)).normalized()
		var d := 0.073 if r in [2,6,9] else 0.036
		g.panel(p-fwd*d*1.6,p+diff*d,p+fwd*d*1.6,p-diff*d,UP,MINT)
	for r in [2,3,5,7,8]:
		var p := _p(s,r,0.212,true,0.013)
		var diff := (_p(s,r+1,0.212)-_p(s,r-1,0.212)).normalized()
		g.panel(p-FRONT*0.044,p+diff*0.026,p+FRONT*0.044,p-diff*0.026,UP,MINT)

func _bolt(s: float) -> void:
	g.follow = Loft.LEFT if s<0 else Loft.RIGHT
	# A lightning stroke with two abrupt reversals from shoulder to wing tip.
	var trace := [[1,0.35,0.01],[3,0.3,0.062],[5,0.388,0.068],[4,0.52,0.1],[7,0.372,0.069],[9,0.40,0.081],[8,0.53,0.074],[11,0.335,0.032],[12,0.44,0.008]]
	for i in trace.size()-1:
		var a: Array = trace[i]
		var b: Array = trace[i+1]
		# Follow every membrane row. Bridging two or more rows lets the
		# yellow band disappear through the blue skin on a downstroke.
		var steps := absi(b[0]-a[0])
		var dir := signi(b[0]-a[0])
		for j in steps:
			var r: int = a[0]+dir*j
			var t0 := float(j)/steps
			var t1 := float(j+1)/steps
			var p0 := lerpf(a[1],b[1],t0)
			var p1 := lerpf(a[1],b[1],t1)
			var w0 := lerpf(a[2],b[2],t0)
			var w1 := lerpf(a[2],b[2],t1)
			g.panel(_p(s,r,p0-w0,true,0.012),_p(s,r,p0+w0,true,0.012),
				_p(s,r+dir,p1+w1,true,0.012),_p(s,r+dir,p1-w1,true,0.012),UP,LEMON)

func _face(s: float, k) -> void:
	var eye: Node3D = k.group(body,"Eye",Vector3(s*0.375,0.095,0.956))
	eye.rotation = Vector3(-0.233,0.515*s,0.165*s)
	eyes.append(eye)
	k.ball(eye,Vector3.ZERO,Vector3(0.231,0.218,0.129),INK,14)
	k.ball(eye,Vector3(0,0.003,0.038),Vector3(0.191,0.182,0.124),k.mat(LEMON,0.08,0.45),14)
	k.ball(eye,Vector3(-0.023*s,-0.002,0.091),Vector3(0.124,0.148,0.097),INK,14)
	k.ball(eye,Vector3(-0.035*s,0.064,0.176),Vector3.ONE*0.046,k.mat(Color.WHITE,0.05,0.42),8)
	k.ball(eye,Vector3(0.036*s,-0.034,0.176),Vector3.ONE*0.022,k.mat(MINT,0.05,0.31),8)
	k.star(eye,Vector3(-0.016*s,-0.062,0.185),0.032,k.mat(MINT,0.04,0.66),4)
	g.follow = Loft.CENTER
	g.strand([[s*0.107,0.276,1.021,0.021],[s*0.283,0.335,0.964,0.081],[s*0.484,0.345,0.829,0.111],[s*0.682,0.379,0.574,0.071],[s*0.893,0.481,0.351,0.0]],SHADE,UP,1.45)
	g.strand([[s*0.131,0.303,1.033,0.019],[s*0.311,0.406,0.967,0.031],[s*0.518,0.441,0.833,0.051],[s*0.742,0.447,0.533,0.034],[s*0.893,0.481,0.351,0.0]],TURQUOISE,UP,1.33)
	var horn: Node3D = k.group(body,"Cephalic horn",Vector3(s*0.515,-0.074,0.746))
	antennae.append(horn)
	# These fins rotate as a pair, independently from the skeleton.
	var vane := Loft.new()
	vane.setup(horn,false)
	vane.strand([[0,0,0,0.081],[s*0.182,0.048,0.169,0.168],[s*0.325,0.054,0.421,0.152],[s*0.363,0.176,0.615,0.102],[s*0.299,0.332,0.759,0.034]],INDIGO,UP,0.74)
	vane.strand([[0,0.032,0.021,0.046],[s*0.137,0.149,0.201,0.089],[s*0.264,0.158,0.424,0.057],[s*0.312,0.245,0.669,0.031]],MINT)
	vane.strand([[s*0.344,0.198,0.583,0.083],[s*0.351,0.293,0.697,0.057],[s*0.264,0.492,0.812,0]],LEMON,UP,0.98)
	vane.finish("Dynamo",Color("338dcc"),0.196)


func pose(clock: float, speed: float, flare: float, dive: float, recoil: float, stunned: float, dead: float, surface := true) -> void:
	# The phase depends only on time, so a sudden speed change never skips a stroke.
	var swim := clampf(speed/6.0,0.0,1.0)
	var calm := (1.0-dead)*(1.0-stunned*0.72)
	var phase := clock*3.46
	var dipping := pow(maxf(0.0,-sin(phase-1.04)),1.42)*(1.0-swim*0.42)*(1.0-flare)*calm
	var heave := (0.096*sin(phase-0.45)+0.047*sin(1.64*clock))*calm
	var lean := 0.047*sin(phase-0.84)+swim*0.09
	body.position.y = HOVER+heave+0.07*flare-0.18*recoil-0.37*stunned-0.31*dead
	body.rotation = Vector3(lean*calm+dive*0.72-0.12*flare+0.219*recoil+0.23*stunned,
		0.072*sin(clock*1.72)*calm,0.075*sin(clock*1.73)*calm-0.46*dead+0.06*stunned*sin(clock*16))
	var lid := 1.0-0.945*pow(maxf(0.0,cos(clock*1.37-2.48)),111.0)
	for i in 2:
		var s: float = SIDES[i]
		eyes[i].scale.y = maxf(0.058,lid*(1.0-dead-0.64*stunned))
		antennae[i].rotation = Vector3(-0.133*sin(phase-0.41)-0.28*flare+0.31*stunned,
			s*(0.081*sin(clock*2.5)+0.19*flare),s*(0.087*cos(phase)+0.31*flare))
		var previous := 0.0
		for j in Loft.SPAN.size():
			var t := float(j)/4.0
			var lag := phase-t*1.9+0.078*s
			var amplitude := 0.281+0.191*t+swim*0.13
			var stroke := amplitude*sin(lag)*calm
			stroke += 0.074+flare*(0.52+t*0.31)-recoil*(0.39+0.13*t)
			stroke -= DIP*dipping
			stroke -= 0.10*dive + 0.32*stunned + 0.45*dead
			g.bend(i+1,j, Vector3(0.026*cos(lag)*calm, s*(0.042*sin(lag)*calm+0.072*absf(dive)), s*(stroke-previous)))
			previous = stroke
		# The outer vane can skim or break the water on its downstroke.
		var at := _vane(i+1,_p(s,8,0.38,false))
		var strength := (1.0-smoothstep(-0.18,0.082,at.y))*(1.0-dead)
		wakes[i].visible = surface and strength>0.01
		wakes[i].position = Vector3(at.x,RIPPLE_Y,at.z)
		wakes[i].scale = Vector3(0.43+0.70*strength,1.0,0.5+0.64*strength)
	for j in Loft.SPINE.size():
		var offset := phase*1.18-float(j)*0.77
		g.bend(Loft.TAIL,j,Vector3(0.073*cos(offset)*calm+0.071*flare,0.139*sin(offset)*calm,0))
	lantern.emission_energy_multiplier = (0.40+0.071*sin(phase)+flare*1.72+recoil*0.6)*calm
	cap.emission_energy_multiplier = (0.37+0.079*cos(phase)+flare*1.23)*calm


func fin_tip(side: float) -> Vector3:
	# The last row lies past the falloff, fully weighted to the last rib.
	var chain: int = Loft.LEFT if side < 0 else Loft.RIGHT
	return _vane(chain,_p(side,SAIL.size()-1,0.44),-1)

func _vane(chain: int, point: Vector3, rib := -2) -> Vector3:
	var index: int = g.joints[chain][rib]
	var skin_to_body := g.rig.get_bone_global_pose(index)*g.skin.get_bind_pose(index)
	return body.transform*(skin_to_body*point)


func _wash(parent: Node3D, s: float) -> void:
	var skim := Loft.new()
	skim.setup(parent,false)
	# Broken wakes sit at the point where each fin cuts the top of the water.
	for row in 2:
		var span := 0.46+0.21*row
		var prev_a := Vector3.ZERO
		var prev_b := Vector3.ZERO
		for j in 14:
			var a := -0.68+0.21*j+0.41*row
			var ray := Vector3(s*sin(a),0,cos(a))
			var point := ray*span
			var inner := point-ray*0.051*sin(PI*j/13)
			if j>0:
				skim.panel(prev_a,point,inner,prev_b,UP,ICE if row==0 else MINT)
			prev_a = point
			prev_b = inner
	var wash := skim.finish("Wash",MINT,0.42)
	wash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wakes.append(wash)
