extends RefCounted
## Moonray. The back stays level under the rider while the wide fins ripple
## from shoulder to tip. All dimensions are in metres, facing local +Z.
const Mantle = preload("res://room_3d/expeditions/bay/mounts/skin.gd")
const MOONVEIL = preload("res://room_3d/expeditions/bay/mounts/moonray_veil.gdshader")
const UP := Vector3.UP
const FACE := Vector3.BACK
const SIDES := [-1.0, 1.0]
const PUPIL := Color("111035")
const NIGHT := Color("191c4c")
const DEEP := Color("1c3468")
const INLET := Color("175375")
const JADE := Color("0c929e")
const SURF := Color("19c8c2")
const FOAM := Color("77ffe7")
const VIOLET := Color("6351b4")
const LILAC := Color("b490ff")
const PEARL := Color("d4fbf6")
const IVORY := Color("fff6ca")
const HONEY := Color("ffd675")
const AMBER := Color("ed9644")

# Each rib gives x, waterline height, front z, rear z and thickness.
# Three rounded lobes on the back edge fold into a curled outer tip.
const RIBS := [
	[0.22,0.064,0.61,-0.61,0.112], [0.45,0.067,0.79,-0.87,0.115],
	[0.61,0.076,0.92,-1.00,0.123], [0.80,0.096,0.96,-1.06,0.142],
	[0.98,0.119,0.95,-1.02,0.147], [1.15,0.133,0.90,-0.89,0.142],
	[1.26,0.142,0.85,-0.72,0.133], [1.40,0.156,0.78,-0.85,0.122],
	[1.56,0.163,0.68,-0.93,0.111], [1.73,0.166,0.55,-0.91,0.097],
	[1.88,0.164,0.42,-0.78,0.084], [1.99,0.169,0.31,-0.57,0.078],
	[2.12,0.183,0.16,-0.65,0.069], [2.24,0.220,0.01,-0.67,0.057],
	[2.34,0.282,-0.15,-0.63,0.045], [2.41,0.368,-0.32,-0.55,0.030],
	[2.43,0.445,-0.47,-0.47,0.0]
]
const CHORD := [0.0,0.038,0.092,0.182,0.32,0.54,0.706,0.806,0.880,0.944,0.984,1.0]
const ARCH := [0.0,0.51,0.79,0.96,1.0,0.94,0.74,0.54,0.33,0.18,0.068,0.0]
const UPPER := [NIGHT,FOAM,JADE,INLET,DEEP,NIGHT,DEEP,VIOLET,LILAC,SURF,NIGHT]
const LOWER := [NIGHT,SURF,JADE,PEARL,PEARL,FOAM,SURF,JADE,VIOLET,LILAC,NIGHT]
# Z, half width, centre height, dorsal and ventral radii.
const BODY := [
	[-1.09,0.11,0.105,0.081,0.078], [-0.89,0.252,0.087,0.176,0.145],
	[-0.64,0.382,0.077,0.272,0.235], [-0.43,0.408,0.065,0.407,0.422],
	[0.0,0.415,0.066,0.414,0.450], [0.43,0.417,0.067,0.404,0.433],
	[0.62,0.560,0.098,0.369,0.310], [0.81,0.625,0.108,0.390,0.293],
	[1.00,0.595,0.112,0.380,0.263], [1.14,0.517,0.127,0.342,0.228],
	[1.26,0.412,0.139,0.273,0.180], [1.346,0.290,0.148,0.183,0.123],
	[1.393,0.160,0.151,0.095,0.079], [1.410,0.0,0.152,0.0,0.0]
]
const STRATA := [INLET,DEEP,DEEP,NIGHT,INLET,SURF,FOAM,PEARL,PEARL,PEARL]

# Rest coordinates travel with the weighted vertices. No second layer of
# geometry needs to be kept above the bending skin for the constellations.
class PaintedMantle extends "res://room_3d/expeditions/bay/mounts/skin.gd":
	func _point(p: Vector3) -> void:
		builder.set_uv(Vector2(absf(p.x),p.z))
		super._point(p)

var mantle := PaintedMantle.new()
var float_pose := 0.
var veil := ShaderMaterial.new()
var eyes: Array[Node3D] = []
var irises: Array[Node3D] = []
var lids: Array[Node3D] = []
var fins: Array[Node3D] = []
var whiskers: Array[Node3D] = []
var starshine: StandardMaterial3D
var moonlight: StandardMaterial3D

func build(parent: Node3D, k) -> void:
	var ray: Node3D = k.group(parent,"Moonray")
	mantle.setup(ray)
	for side in SIDES:
		_wing(side)
	veil.shader = MOONVEIL
	mantle.finish("Lunar mantle",NIGHT,0.0).material_override = veil
	_body()
	_comet()
	for side in SIDES:
		_face(ray,k,side)
		_feeler(ray,k,side)
	mantle.finish("Pelagic velvet",DEEP,0.085)
	_coronet()
	_stardust()
	starshine = mantle.finish("Harvest moon",HONEY,0.27).material_override
	mantle.follow = Mantle.TAIL
	mantle.strand([[0,0.258,-0.88,0.014],[0,0.215,-1.06,0.043],[0,0.195,-1.34,0.038],
		[0,0.176,-1.71,0.026],[0,0.183,-2.08,0.021],[0,0.223,-2.46,0.016],
		[0,0.236,-2.61,0.003]],FOAM,Vector3.RIGHT)
	moonlight = mantle.finish("Comet thread",FOAM,0.24).material_override
	animate(0.0,0.0,0.0,0.0,0.0,0.0,0.0)

func _wing(side: float) -> void:
	mantle.follow = Mantle.LEFT if side < 0 else Mantle.RIGHT
	for top in [true,false]:
		var last := PackedVector3Array()
		for i in RIBS.size():
			var rib: Array = RIBS[i]
			var row := PackedVector3Array()
			for j in CHORD.size():
				var chord: float = CHORD[j]
				var z := lerpf(rib[2],rib[3],chord)
				var y: float = rib[1] + rib[4]*ARCH[j]*(1.0 if top else -0.87)
				y += 0.045*smoothstep(0.62,1.0,chord)*smoothstep(0.2,0.75,rib[0])*(1.0-smoothstep(2.2,2.43,rib[0]))
				row.append(Vector3(side*rib[0],y,z))
				if i == 0 or j == 0:
					continue
				var ink: Color = UPPER[j-1] if top else LOWER[j-1]
				if i >= 14 and j in [4,5,6,7]:
					ink = VIOLET if top else JADE
				mantle.builder.set_uv2(Vector2(float(j),1.0 if top else 0.0))
				mantle.panel(last[j-1],last[j],row[j],row[j-1],UP if top else -UP,ink)
			last = row

func _hull_point(row: Array, j: int) -> Vector3:
	var angle := PI*float(j)/10.0
	# A flatter back under the rug, narrowing to the girth below.
	var width: float = row[1]
	if absf(row[0]) <= 0.43 and j in [2,3]:
		width *= 1.052
	return Vector3(width*sin(angle),row[2]+cos(angle)*(row[3] if j < 5 else row[4]),row[0])

# Map a marking to the same two triangles used for a body panel. Fractional
# row and facet indices keep the delicate gills and crown flush at any angle.
func _inlay(row: float, facet: float) -> Vector3:
	var i := floori(row)
	var j := floori(absf(facet))
	var u := row-i
	var v := absf(facet)-j
	var a := _hull_point(BODY[i],j)
	var b := _hull_point(BODY[i+1],j)
	var c := _hull_point(BODY[i+1],j+1)
	var d := _hull_point(BODY[i],j+1)
	var p := a.lerp(c,minf(u,v))+(b-a)*maxf(u-v,0.0)+(d-a)*maxf(v-u,0.0)
	p.x *= signf(facet)
	p.y += 0.012 if j < 5 else -0.006
	return p

func _body() -> void:
	mantle.follow = Mantle.CENTER
	for s in SIDES:
		var last := PackedVector3Array()
		for row in BODY:
			var loop := PackedVector3Array()
			for j in 11:
				var a := PI*float(j)/10.0
				loop.append(_hull_point(row,j)*Vector3(s,1,1))
				if j == 0 or last.is_empty():
					continue
				var ink: Color = STRATA[j-1]
				if row[0] > 1.34 and j in [4,5]:
					ink = INLET
				mantle.panel(last[j-1],loop[j-1],loop[j],last[j],Vector3(s*sin(a),cos(a),0),ink)
			last = loop
		# Layered eyebrow fins sweep all the way back into the shoulders.
		mantle.strand([[0.14*s,0.407,1.17,0.012],[0.26*s,0.453,1.09,0.051],
			[0.40*s,0.458,0.972,0.082],[0.54*s,0.411,0.818,0.078],
			[0.61*s,0.328,0.683,0.040],[0.62*s,0.249,0.53,0.0]],JADE,UP,1.44)
		mantle.strand([[0.16*s,0.419,1.172,0.008],[0.28*s,0.490,1.085,0.026],
			[0.42*s,0.527,0.952,0.031],[0.54*s,0.483,0.822,0.020],
			[0.606*s,0.375,0.69,0.0]],FOAM,UP,1.44)
		# Gill slits are visible from below on a breach.
		for j in 4:
			var row := 7.56-0.55*j
			var gill := PackedVector3Array()
			for n in 7:
				var u := float(n)/6.0
				var f: float = s*lerpf(7.04,8.91,u)
				var middle := row-0.31*(1.0-u)*(1.0-u)
				var width := 0.103*sin(u*PI)
				gill.append(_inlay(middle-width,f))
				gill.append(_inlay(middle+width,f))
				if n > 0:
					mantle.panel(gill[-4],gill[-3],gill[-1],gill[-2],-UP,JADE)
	# A shallow smile follows the snout instead of hovering over it.
	mantle.strand([[-0.175,0.178,1.384,0.002],[-0.144,0.150,1.395,0.011],
		[-0.082,0.128,1.400,0.013],[0,0.121,1.406,0.014],
		[0.082,0.128,1.400,0.013],[0.144,0.150,1.395,0.011],
		[0.175,0.178,1.384,0.002]],PUPIL,UP,1.05)

func _comet() -> void:
	mantle.follow = Mantle.TAIL
	mantle.strand([[0,0.084,-0.65,0.186],[0,0.104,-0.92,0.133],
		[0,0.11,-1.10,0.093],[0,0.111,-1.34,0.075],[0,0.113,-1.72,0.060],
		[0,0.131,-2.07,0.049],[0,0.172,-2.43,0.043],[0,0.19,-2.70,0.013]],DEEP,UP,1.48,10)
	for s in SIDES:
		# Two soft-edged rudders share the first two tail joints.
		mantle.strand([[0.12*s,0.096,-0.668,0.099],[0.227*s,0.138,-0.861,0.164],
			[0.332*s,0.157,-1.069,0.155],[0.416*s,0.165,-1.259,0.106],
			[0.429*s,0.190,-1.406,0.053],[0.395*s,0.244,-1.544,0.0]],
			VIOLET,Vector3.RIGHT,0.42)
		mantle.strand([[0.137*s,0.155,-0.79,0.024],[0.203*s,0.200,-0.886,0.052],
			[0.298*s,0.219,-1.092,0.056],[0.384*s,0.210,-1.264,0.036],
			[0.424*s,0.204,-1.41,0.016],[0.395*s,0.244,-1.544,0.0]],
			LILAC,Vector3.RIGHT,0.51)
		# Paired vanes frame the terminal star.
		mantle.strand([[0,0.155,-2.012,0.022],[0.073*s,0.186,-2.257,0.069],
			[0.198*s,0.194,-2.427,0.085],[0.307*s,0.206,-2.59,0.063],
			[0.338*s,0.242,-2.778,0.033],[0.304*s,0.316,-2.965,0.0]],
			VIOLET,Vector3.RIGHT,0.60)
		mantle.strand([[0.023*s,0.190,-2.121,0.010],[0.083*s,0.218,-2.25,0.039],
			[0.20*s,0.237,-2.426,0.042],[0.318*s,0.237,-2.607,0.031],
			[0.343*s,0.258,-2.788,0.020],[0.304*s,0.316,-2.965,0.0]],
			FOAM,Vector3.RIGHT,0.59)

func _face(ray: Node3D, k, s: float) -> void:
	var eye: Node3D = k.group(ray,"Eye",Vector3(s*0.354,0.309,1.195))
	eye.rotation = Vector3(-0.282,s*0.400,s*0.08)
	eyes.append(eye)
	k.ball(eye,Vector3.ZERO,Vector3(0.195,0.181,0.104),PUPIL,20)
	k.ball(eye,FACE*0.024,Vector3(0.170,0.154,0.099),k.mat(SURF,0.04,0.28),24)
	k.ball(eye,Vector3(0,-0.019,0.043),Vector3(0.151,0.129,0.093),k.mat(FOAM,0.03,0.29),24)
	var iris: Node3D = k.group(eye,"Pupil",Vector3(-0.012*s,0.002,0.078))
	irises.append(iris)
	k.ball(iris,Vector3.ZERO,Vector3(0.118,0.114,0.080),PUPIL,24)
	k.ball(iris,Vector3(-0.035,0.039,0.075),Vector3(0.035,0.037,0.016),k.mat(Color.WHITE,0.0,0.39),10)
	k.star(iris,Vector3(-s*0.023,-0.042,0.077),0.033,k.mat(IVORY,0.0,0.52))
	k.ball(iris,Vector3(-0.004,0.077,0.063),Vector3.ONE*0.013,PEARL,8)
	var lid := Mantle.new()
	lid.setup(ray,false)
	var arc := []
	for point in [[10.62,1.91,0.003],[10.25,1.95,0.014],[9.82,2.07,0.021],
			[9.35,2.29,0.020],[8.81,2.76,0.016],[8.44,3.31,0.002]]:
		var p := _inlay(point[0],point[1])
		arc.append([p.x*s,p.y,p.z+0.006,point[2]])
	lid.strand(arc,PUPIL,UP,0.89)
	lids.append(lid.finish("Closed eye",PUPIL,0.0))
	# A row of opalescent cheek spots just below the eyes.
	for j in 3:
		var mark: Node3D = k.ball(ray,Vector3(s*(0.25+0.06*j),0.123+0.009*j,1.356-0.031*j),
			Vector3(0.025,0.017,0.014)*(1.0-0.145*j),k.mat(LILAC,0.02,0.21),8)
		mark.rotation.y = s*0.49

func _feeler(ray: Node3D, k, s: float) -> void:
	var root: Node3D = k.group(ray,"Cephalic fin",Vector3(0.485*s,0.108,0.811))
	fins.append(root)
	var fan := Mantle.new()
	fan.setup(root,false)
	fan.strand([[0,0,0,0.133],[s*0.122,0.011,0.136,0.163],
		[s*0.203,0.032,0.313,0.145],[s*0.249,0.073,0.474,0.101],
		[s*0.303,0.134,0.609,0.049],[s*0.346,0.178,0.664,0.0]],INLET,Vector3.RIGHT,0.80,9)
	fan.strand([[s*0.017,0.067,0.036,0.054],[s*0.12,0.117,0.16,0.078],
		[s*0.211,0.126,0.332,0.063],[s*0.26,0.146,0.516,0.041],
		[s*0.328,0.17,0.648,0.0]],SURF,Vector3.RIGHT,0.68)
	fan.strand([[s*0.098,-0.089,0.113,0.063],[s*0.198,-0.060,0.327,0.108],
		[s*0.243,0.004,0.459,0.078],[s*0.287,0.103,0.606,0.0]],PEARL,Vector3.RIGHT,0.54)
	fan.finish("Sea silk",JADE,0.075)
	var tip: Node3D = k.group(root,"Light organ",Vector3(0.266*s,0.102,0.526))
	whiskers.append(tip)
	var thread := Mantle.new()
	thread.setup(tip,false)
	thread.strand([[0,0,0,0.052],[0.086*s,0.069,0.117,0.047],
		[0.14*s,0.151,0.175,0.035],[0.164*s,0.253,0.202,0.029],
		[0.145*s,0.346,0.188,0.021],[0.105*s,0.406,0.145,0.014]],LILAC,Vector3.RIGHT,1.1)
	thread.finish("Tendril",LILAC,0.23)
	var bud := Vector3(0.104*s,0.405,0.144)
	k.ball(tip,bud,Vector3(0.076,0.087,0.076),k.mat(HONEY,0.07,0.46),10)
	k.ball(tip,bud+UP*0.015,Vector3(0.065,0.077,0.066),k.mat(IVORY,0.03,0.44),10)

func _coronet() -> void:
	mantle.follow = Mantle.CENTER
	var ring := PackedVector3Array()
	for j in 17:
		var a := PI*float(j)/16.0
		var f := 0.96*cos(a)
		ring.append(_inlay(8.84+1.83*sin(a),f))
		ring.append(_inlay(8.84+1.02*sin(a),f))
		if j > 0:
			mantle.panel(ring[-4],ring[-2],ring[-1],ring[-3],UP,HONEY)
	var rise := Vector3(0,0.382,-0.924)
	_star(_inlay(8.78,0.0),Vector3.RIGHT*0.068,rise*0.097,Vector3(0,0.924,0.382)*0.033)

func _star(center: Vector3, x: Vector3, y: Vector3, normal: Vector3) -> void:
	var last := center + y
	for j in range(1,9):
		var a := PI*float(j)/4.0
		var p := center + (sin(a)*x+cos(a)*y)*(1.0 if j%2 == 0 else 0.382)
		mantle.tri(last,p,center+normal,normal,IVORY if j%2 else HONEY)
		mantle.tri(last,p,center-normal,-normal,HONEY if j%2 else AMBER)
		last = p

func _stardust() -> void:
	mantle.follow = Mantle.TAIL
	_star(Vector3(0,0.232,-2.711),Vector3.RIGHT*0.231,Vector3(0,-0.061,0.397),UP*0.105)
	for s in SIDES:
		_star(Vector3(0.318*s,0.249,-1.082),Vector3.RIGHT*0.054,FACE*0.112,UP*0.023)

func animate(t: float, phase: float, pace: float, bank: float, pitch: float, soar: float, power: float) -> void:
	# Short, unevenly spaced blinks and a glance into the next turn.
	var blink := pow(maxf(0.0,cos(1.49*t+0.34*sin(0.89*t)-2.02)),128.0)
	for i in 2:
		var s: float = SIDES[i]
		eyes[i].scale.y = maxf(0.06,1.0-1.13*blink)
		eyes[i].position.y = 0.309+0.029*blink
		eyes[i].position.z = 1.195-0.058*blink
		eyes[i].visible = blink < 0.80
		lids[i].visible = blink >= 0.80
		irises[i].position.x = -0.017*s + 0.014*bank + 0.005*sin(t*1.73)
		irises[i].position.y = 0.002 + 0.006*pitch + 0.003*sin(t*1.22+0.7)
		fins[i].rotation = Vector3(-0.066*sin(phase+0.39)-0.16*power-0.069*soar,
			s*(0.048*sin(1.84*t)+0.092*power)+0.079*bank,s*0.089*cos(phase))
		whiskers[i].rotation = Vector3(0.118*cos(phase-0.83)-0.21*pace,
			s*0.109*sin(phase*0.82),s*(0.141*cos(phase-0.69)-0.25*power))
		# These are absolute rib angles. Pass on only the change from the
		# preceding rib so curling a tip doesn't over-rotate the shoulder.
		var prev := Vector3.ZERO
		for j in Mantle.SPAN.size():
			var u := float(j)/float(Mantle.SPAN.size()-1)
			var lag := phase-2.73*u+0.13*s*sin(t*1.38)
			var stroke := (0.117+0.455*u+pace*(0.044+0.195*u))*(1.0-0.76*soar)
			var lift := 0.063 + stroke*sin(lag) + (0.086+u*0.26)*power
			lift += u*(0.202*soar+0.134*bank*s+0.053*pitch)
			# A relaxed, cupped wing keeps its area during a long glide.
			lift = lerpf(lift,0.050+u*(0.345+0.085*bank*s+0.08*sin(lag))+power*0.16,float_pose)
			var aim := Vector3((0.034+0.123*u)*cos(lag-0.47)+0.04*pitch,
				s*u*(0.094*pace+0.105*soar+0.060*sin(lag-0.89)),s*lift)
			mantle.bend(i+1,j,aim-prev)
			prev = aim
	var last := Vector3.ZERO
	for j in Mantle.SPINE.size():
		var u := float(j)/float(Mantle.SPINE.size()-1)
		var wave := phase-0.96*j
		var aim := Vector3((0.057+0.113*u)*sin(wave)-pitch*0.16*u+0.075*power,
			(0.075+u*(0.28+0.16*pace))*sin(wave+1.12)+0.48*bank*u,0.112*u*cos(wave))
		mantle.bend(Mantle.TAIL,j,aim-last)
		last = aim
	veil.set_shader_parameter(&"seconds",t)
	veil.set_shader_parameter(&"moonveil",power)
	starshine.emission_energy_multiplier = 0.27+0.061*sin(t*2.16)+0.69*power
	moonlight.emission_energy_multiplier = 0.26+0.071*cos(phase)+0.99*power
