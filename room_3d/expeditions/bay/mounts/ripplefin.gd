extends RefCounted
## Ripplefin, the sun-kite koi. A single skin carries the painted flank,
## folded flight vanes and the two lobes of the scissor tail.
const Loft = preload("res://room_3d/expeditions/bay/mounts/skin.gd")
const UP := Vector3.UP
const FORE := Vector3.BACK
const RIGHT := Vector3.RIGHT
const SIDES := [-1.0, 1.0]
const INK := Color("301530")
const BERRY := Color("8a1840")
const RUBY := Color("c41f37")
const RED := Color("ef3627")
const TANGERINE := Color("ff662b")
const APRICOT := Color("ff9750")
const GOLD := Color("ffc34e")
const LEMON := Color("ffed93")
const PEACH := Color("ffcd99")
const CREAM := Color("fff1cc")
const PEARL := Color("fffbee")
const PORCELAIN := Color("dfb5b7")
const SEA := Color("187993")
const AQUA := Color("62efd7")

# z, radius, upper and lower contours, extent of the red dorsal patch in degrees.
# At the saddle the spine stays at .48 m and both wings pass below the feet.
const RIBS := [
	[-1.57,.026,.127,.044,76.], [-1.45,.083,.197,-.042,87.],
	[-1.33,.097,.215,-.066,72.], [-1.20,.126,.241,-.103,43.],
	[-1.05,.164,.285,-.151,35.], [-.92,.203,.322,-.186,66.],
	[-.81,.237,.353,-.210,77.], [-.69,.268,.383,-.232,72.],
	[-.56,.304,.416,-.263,54.], [-.41,.341,.444,-.292,52.],
	[-.22,.373,.467,-.318,70.], [0.,.395,.480,-.337,82.],
	[.15,.408,.484,-.345,76.], [.30,.425,.501,-.347,61.],
	[.45,.447,.532,-.343,58.], [.61,.475,.569,-.325,69.],
	[.75,.486,.589,-.290,72.], [.89,.472,.588,-.242,58.],
	[1.01,.436,.558,-.196,54.], [1.11,.389,.515,-.153,52.],
	[1.20,.332,.451,-.106,40.], [1.28,.271,.374,-.064,21.],
	[1.34,.209,.311,-.019,0.], [1.388,.143,.244,.026,0.],
	[1.415,.077,.198,.064,0.], [1.423,.014,.156,.108,0.]
]

var cloth := Loft.new()
var eyes: Array[Node3D] = []
var irises: Array[Node3D] = []
var whiskers: Array[Node3D] = []
var hair: Node3D
var sunfire: StandardMaterial3D
var amber: StandardMaterial3D
var float_pose := 0.
var launch_mix := 0.
var launch_phase := 0.

func build(parent: Node3D, k) -> void:
	var body: Node3D = k.group(parent,"Ripplefin")
	cloth.setup(body)
	_hull()
	_head()
	_fins(false)
	cloth.finish("Vermilion brocade", Color("cf4123"),.038)
	_fins(true)
	sunfire = cloth.finish("Sunlit scales", Color("ffb13f"),.24).material_override
	amber = sunfire.duplicate()
	for s in SIDES:
		_eye(k,body,s)
		_barbel(k,body,s)
	_crest(k,body)
	animate(0.,0.,0.,0.,0.,0.,0.)

# Separate colour at each corner lets a whole facet grade from coral to apricot.
# The painter and the skin share the same vertex weights, including the gold inlay.
func _triangle(a: Vector3,b: Vector3,c: Vector3,out: Vector3,ca: Color,cb: Color,cc: Color) -> void:
	var n := (b-a).cross(c-a)
	if n.length_squared() < 1e-13:
		return
	n = n.normalized()
	var flip := n.dot(out)>0.
	cloth.builder.set_normal(n if flip else -n)
	cloth.builder.set_color(ca)
	cloth._point(a)
	cloth.builder.set_color(cc if flip else cb)
	cloth._point(c if flip else b)
	cloth.builder.set_color(cb if flip else cc)
	cloth._point(b if flip else c)

func _band(a: Vector3,b: Vector3,c: Vector3,d: Vector3,out: Vector3,ca: Color,cb: Color) -> void:
	_triangle(a,b,c,out,ca,ca,cb)
	_triangle(a,c,d,out,ca,cb,cb)

func _rib(s: float, row: Array, angle: float, lift: float = 0.) -> Vector3:
	var a := deg_to_rad(angle)
	var height: float = (row[2]-row[3])*.5
	return Vector3(s*sin(a)*(row[1]+lift), row[3]+height+cos(a)*(height+lift),row[0])

# Paint in (longitudinal distance, polar angle) so each detail wraps around
# the actual cheek, including in profile and when viewed directly from above.
func _on(s: float,z: float,a: float,lift: float = .006) -> Vector3:
	for i in range(1,RIBS.size()):
		if z <= RIBS[i][0]:
			var f := inverse_lerp(RIBS[i-1][0],RIBS[i][0],z)
			return _rib(s,RIBS[i-1],a,lift).lerp(_rib(s,RIBS[i],a,lift),f)
	return _rib(s,RIBS.back(),a,lift)

func _hull() -> void:
	cloth.follow = Loft.TAIL
	for s in SIDES:
		var last := PackedVector3Array()
		for row in RIBS:
			var patch: float = row[4]
			var cur := PackedVector3Array()
			var colors: Array[Color] = []
			var pearl := PEARL.lerp(CREAM,.55)
			for j in 7:
				cur.append(_rib(s,row,patch*j/6.))
				colors.append(TANGERINE.lerp(RED,j/6.))
			colors.append(APRICOT)
			colors.append(pearl)
			for j in 10:
				var angle := lerpf(patch+minf(3.,patch),126.,j/9.)
				cur.append(_rib(s,row,angle))
				colors.append(pearl.lerp(PEACH,smoothstep(91.,138.,angle)))
			for j in 5:
				cur.append(_rib(s,row,126.+54.*(j+1)/5.))
				colors.append(PEACH.lerp(PORCELAIN,(j+1)/5.))
			var ctr := Vector3(0.,(row[2]+row[3])*.5,row[0])
			for j in cur.size()-1:
				var start: int = j + (1 if j>=6 else 0)
				if last.is_empty() or row == RIBS.back():
					cloth.tri(ctr,cur[j],cur[j+1],-FORE if last.is_empty() else FORE,CREAM)
				if not last.is_empty():
					var out := (cur[j]+cur[j+1])*.5-ctr
					_band(last[j],cur[j],cur[j+1],last[j+1],out,colors[start],colors[start+1])
			last = cur
		# Large and small scattered scales break up the paired red patches.
		for p in [[-.78,80.,.151,23.],[-.59,86.,.073,12.],[-1.25,84.,.049,13.],[.735,92.,.165,21.]]:
			_spot(s,p[0],p[1],p[2],p[3],RED,.008)
		for p in [[-.74,76.,.063,9.],[-.89,69.,.028,6.],[-.36,79.,.043,7.],[-.25,88.,.020,4.],[-1.06,66.,.037,11.],[.68,91.,.06,8.]]:
			_spot(s,p[0],p[1],p[2],p[3],GOLD,.014)
		for i in 3:
			var z := -.46-.207*i
			var a := 28.+i*3.
			var p := _on(s,z,a,.011)
			var d := _on(s,z,a-11.,.011)
			var e := _on(s,z,a+11.,.011)
			cloth.panel(_on(s,z+.068,a,.011),d,_on(s,z-.094,a,.011),e,p-FORE*z,APRICOT)
	# Combed dorsal rays sit behind the saddle.
	_leaf([[0,.343,-.46,.075,.043],[0,.461,-.64,.109,.055],
		[0,.488,-.81,.086,.041],[0,.474,-1.03,.042,.025],
		[0,.503,-1.23,.003,.002]],RIGHT,[BERRY,RUBY,RED,APRICOT,GOLD])
	_leaf([[0,.304,-.58,.079,.049],[0,.366,-.855,.092,.049],
		[0,.349,-1.075,.053,.028],[0,.392,-1.312,.002,.002]],RIGHT,[RUBY,RED,TANGERINE,GOLD])

func _spot(s: float,z: float,angle: float,width: float,radius: float,ink: Color,lift: float) -> void:
	var center := _on(s,z,angle,lift+.003)
	var out := Vector3(s*sin(deg_to_rad(angle)),cos(deg_to_rad(angle)),0.)
	var prev := _on(s,z+width,angle,lift)
	for i in range(1,15):
		var a := TAU*i/14.
		var p := _on(s,z+width*cos(a),angle+radius*sin(a),lift)
		cloth.tri(center,prev,p,out,ink)
		prev = p

# A tapered oval section swept along knots [x, y, z, breadth, thickness].
func _leaf(path: Array,thin: Vector3,inks: Array) -> void:
	var points := PackedVector3Array()
	for p in path:
		points.append(Vector3(p[0],p[1],p[2]))
	var last := PackedVector3Array()
	var side := Vector3.ZERO
	for i in points.size():
		var axis := (points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		var wide := axis.cross(thin).normalized()
		if wide.dot(side)<0.:
			wide = -wide
		side = wide
		var narrow := wide.cross(axis).normalized()
		var ring := PackedVector3Array()
		for j in 10:
			var a := TAU*j/10.
			ring.append(points[i]+wide*path[i][3]*cos(a)+narrow*path[i][4]*sin(a))
		for j in 10:
			if i>0:
				var out := ring[j]+ring[j-1]-points[i]*2.
				_band(last[j],last[j-1],ring[j-1],ring[j],out,inks[i-1],inks[i])
			if i == 0 or i == points.size()-1:
				cloth.tri(ring[j],ring[j-1],points[i],axis if i>0 else -axis,inks[i])
		last = ring


func _head() -> void:
	cloth.follow = Loft.CENTER
	for s in SIDES:
		# Curved mouth and the paired dimples above it.
		cloth.strand([[0,.102,1.426,.009],[s*.074,.099,1.413,.010],
			[s*.139,.103,1.391,.011],[s*.207,.118,1.344,.013],
			[s*.249,.146,1.305,.012],[s*.261,.157,1.293,.003]],INK,UP,1.28)
		_spot(s,1.346,51.,.023,6.8,BERRY,.009)
		# Raised cream brow and vermilion trim.
		_leaf([[s*.162,.453,1.161,.008,.007],[s*.222,.489,1.098,.026,.019],
			[s*.288,.499,1.014,.031,.023],[s*.347,.464,.931,.022,.016],
			[s*.394,.432,.857,.003,.002]],Vector3(s,1,1),[LEMON,PEARL,CREAM,GOLD,TANGERINE])
		for d in [[.974,93.,.028,3.6],[.937,98.,.018,2.7],[.915,91.,.021,3.2]]:
			_spot(s,d[0],d[1],d[2],d[3],TANGERINE,.012)
		# Gill cover, with three pearl rays laid over a scarlet cheek.
		_leaf([[s*.352,.389,.882,.011,.014],[s*.457,.316,.782,.055,.039],
			[s*.509,.215,.747,.084,.047],[s*.510,.117,.777,.061,.042],
			[s*.463,.023,.854,.008,.004]],RIGHT,[APRICOT,RED,RUBY,RED,TANGERINE])
		for i in 3:
			var h := .327-i*.074
			_leaf([[s*(.405+.025*i),h,.806,.013,.013],
				[s*(.498+.014*i),h+.026,.678,.048,.032],
				[s*(.553+.010*i),h+.049,.552,.036,.024],
				[s*(.614+.012*i),h+.105-.033*i,.445-.030*i,.002,.002]],
				RIGHT,[RUBY,RED,TANGERINE,GOLD] if i!=1 else [TANGERINE,GOLD,LEMON,PEARL])
	# A four-point sun sits on the brow, between the two cream eye masks.
	var center := _on(1.,1.114,0.,.012)
	for s in SIDES:
		var waist := _on(s,1.114,15.,.010)
		var a := _on(s,1.069,6.,.012)
		var b := _on(s,1.156,6.,.012)
		cloth.panel(center,_on(s,.978,0.,.011),a,waist,UP,LEMON)
		cloth.panel(center,_on(s,1.243,0.,.011),b,waist,UP,GOLD)

func _eye(k,body: Node3D,s: float) -> void:
	var seat := _on(s,1.124,68.,.005)
	var across := _on(s,1.135,68.)-_on(s,1.113,68.)
	var down := _on(s,1.124,69.)-_on(s,1.124,67.)
	var n := across.cross(down).normalized()*s
	var socket: Node3D = k.group(body,"Ink eye",seat)
	socket.rotation = Vector3(-asin(n.y),atan2(n.x,n.z)-s*.060,0)
	var eye: Node3D = k.group(socket,"Lid")
	eyes.append(eye)
	k.ball(eye,Vector3(0,0,-.017),Vector3(.145,.150,.053),INK,24)
	var iris: Node3D = k.group(eye,"Pool")
	irises.append(iris)
	# One continuous glass dome. The lower crescent reflects the lagoon while
	# the dark pupil sits toward the snout. No overlapping colour shells.
	var skin := cloth
	cloth = Loft.new()
	cloth.setup(iris,false)
	var prev := PackedVector3Array()
	var prev_color := PackedColorArray()
	const PUPIL := Color("100e29")
	const OCEAN := Color("101737")
	for row in [[.149,.156,-.008,.0,.0,INK,INK],
			[.144,.152,.024,.0,.0,INK,INK],
			[.127,.133,.058,-.002,-.002,OCEAN,OCEAN],
			[.119,.126,.067,-.004,-.004,OCEAN,SEA],
			[.109,.118,.075,-.006,-.005,OCEAN,AQUA],
			[.085,.096,.092,-.014,.010,OCEAN,SEA],
			[.081,.092,.095,-.014,.011,PUPIL,PUPIL],
			[.045,.053,.108,-.014,.011,PUPIL,PUPIL],
			[0.,0.,.113,-.014,.011,PUPIL,PUPIL]]:
		var ring := PackedVector3Array()
		var colors := PackedColorArray()
		for j in 32:
			var a := TAU*j/32.
			ring.append(Vector3(row[0]*cos(a)+s*row[3],row[1]*sin(a)+row[4],row[2]))
			colors.append(row[5].lerp(row[6],smoothstep(-.08,.85,-sin(a))))
		if not prev.is_empty():
			for j in 32:
				_triangle(prev[j-1],prev[j],ring[j],FORE,prev_color[j-1],prev_color[j],colors[j])
				_triangle(prev[j-1],ring[j],ring[j-1],FORE,prev_color[j-1],colors[j],colors[j-1])
		prev = ring
		prev_color = colors
	var lens: StandardMaterial3D = cloth.finish("Tidepool",Color("193a69"),.025).material_override
	lens.metallic = .0
	lens.roughness = .41
	cloth = skin
	k.ball(iris,Vector3(-.043,.059,.105),Vector3(.033,.031,.014),k.mat(PEARL,0.,.86),14)
	k.ball(iris,Vector3(.045,-.044,.105),Vector3(.014,.014,.008),k.mat(CREAM,0.,.71),10)
	k.ball(iris,Vector3(.011,.077,.106),Vector3(.010,.010,.006),k.mat(PEARL,0.,.86),10)

func _crest(k,body: Node3D) -> void:
	hair = k.group(body,"Flame crest",Vector3(0,.525,.797))
	var skin := cloth
	cloth = Loft.new()
	cloth.setup(hair,false)
	_leaf([[0,-.032,.144,.100,.084],[0,.092,.072,.143,.107],
		[0,.203,-.052,.102,.075],[0,.255,-.178,.054,.042],
		[0,.314,-.260,.027,.020],[0,.395,-.295,.002,.002]],
		RIGHT,[RUBY,RED,TANGERINE,APRICOT,GOLD,LEMON])
	for s in SIDES:
		_leaf([[s*.060,-.021,.087,.065,.057],[s*.131,.053,-.022,.100,.069],
			[s*.188,.116,-.146,.079,.047],[s*.206,.146,-.255,.036,.026],
			[s*.228,.215,-.323,.002,.002]],RIGHT,[BERRY,RUBY,RED,TANGERINE,GOLD])
		cloth.strand([[s*.077,.030,.175,.006],[s*.092,.133,.079,.018],
			[s*.074,.208,-.044,.018],[s*.043,.251,-.171,.012],[s*.013,.339,-.274,.001]],LEMON)
	cloth.finish("Flicker",Color("e84313"),.075)
	cloth = skin

func _barbel(k,body: Node3D,s: float) -> void:
	var anchor: Node3D = k.group(body,"Golden barbel",Vector3(.238*s,.142,1.294))
	whiskers.append(anchor)
	var skin := cloth
	cloth = Loft.new()
	cloth.setup(anchor,false)
	_leaf([[0,0,0,.019,.019],[s*.075,-.007,.029,.025,.024],
		[s*.180,-.038,.038,.022,.021],[s*.309,-.067,.001,.019,.018],
		[s*.437,-.065,-.089,.017,.016],[s*.510,-.025,-.206,.015,.013],
		[s*.553,.055,-.325,.014,.012],[s*.564,.118,-.402,.012,.012]],
		UP,[RUBY,RED,TANGERINE,APRICOT,GOLD,GOLD,GOLD,LEMON])
	_leaf([[s*.557,.081,-.357,.012,.010],[s*.566,.126,-.419,.034,.022],
		[s*.572,.165,-.488,.037,.024],[s*.566,.172,-.558,.017,.011],
		[s*.548,.161,-.631,.002,.002]],RIGHT,[APRICOT,TANGERINE,GOLD,LEMON,PEARL])
	cloth.finish("Floating gold",Color("ff912c"),.14).material_override = amber
	cloth = skin


# The knots follow the free edges in winding order. Each pair of rays folds
# back into a shallow notch. Both faces share a pinched seam at the edge.
enum Fan { FLIGHT, PELVIC, CAUDAL }
const EDGES := [
	[Vector3(2.234,.522,-.483),Vector3(1.830,.347,-.555),
	 Vector3(1.882,.372,-.862),Vector3(1.548,.223,-.733),
	 Vector3(1.532,.244,-1.044),Vector3(1.252,.145,-.797),
	 Vector3(1.158,.193,-.942),Vector3(.858,.104,-.699),Vector3(.716,.156,-.749)],
	[Vector3(1.115,.212,-1.683),Vector3(.768,.106,-1.524),
	 Vector3(.754,.144,-1.828),Vector3(.547,.087,-1.593),Vector3(.460,.128,-1.844)],
	[Vector3(.112,.913,-2.469),Vector3(.069,.581,-2.253),
	 Vector3(.046,.520,-2.415),Vector3(.014,.345,-2.094),
	 Vector3(.0,.152,-1.885),Vector3(-.014,-.057,-2.025),
	 Vector3(-.041,-.214,-2.326),Vector3(-.054,-.303,-2.185),Vector3(-.097,-.606,-2.386)]
]
const DISTANCES := [.0,.155,.33,.52,.68,.785,.867,.960,1.]
const FACE := [BERRY,RUBY,RED,TANGERINE,APRICOT,PEACH,CREAM,LEMON,GOLD]
const LOWER := [BERRY,BERRY,RUBY,RED,TANGERINE,APRICOT,PEACH,PEACH,TANGERINE]

func _fan_point(kind: int,s: float,u: float,v: float,face: float,lift: float = .0) -> Vector3:
	var edge: Array = EDGES[kind]
	var high := edge.size()-1
	var index := v*high
	var j := mini(int(index),high-1)
	var start: Vector3 = edge[j]
	var end := start.cubic_interpolate(edge[j+1],edge[maxi(0,j-1)],edge[mini(high,j+2)],index-j)
	var ridge := cos(PI*index)
	var bow := sin(PI*u)
	var skin := ((.052*(1.-u)+.004)+lift)*face
	if kind == Fan.CAUDAL:
		var tail := Vector3(.0,.192-.234*v,-1.346).lerp(end,u)
		tail.y += (.163-.325*v)*bow
		tail.z += .056*bow*(1.-2.*v)*(1.-2.*v)
		tail.x += skin*1.16+.021*bow*ridge
		return tail
	var front := kind==Fan.FLIGHT
	var root := Vector3(.342,.141-.105*v,.545-.568*v) if front else Vector3(.121,.047-.040*v,-.852-.165*v)
	var p := root.lerp(end,u)
	p.x = s*(p.x+bow*(.100-.063*v)*(1. if front else .38))
	p.y += (skin+.024*bow*ridge + (.098-.116*v)*bow)*(1. if front else .71)
	p.z += (.331-.441*v)*bow*(1. if front else -.18)
	return p

func _ray(kind: int,s: float,v: float,width: float,ink: Color) -> void:
	var ribs := []
	for i in 14:
		var u := i/13.
		var p := _fan_point(kind,s,u,v,.0)
		var r := width*(1.-.91*u)
		ribs.append([p.x,p.y,p.z,r])
	cloth.strand(ribs,ink,RIGHT if kind==Fan.CAUDAL else UP,1.,7)

func _fan(kind: int,s: float) -> void:
	var count: int = (EDGES[kind].size()-1)*3
	var normal := RIGHT if kind==Fan.CAUDAL else UP
	var first := PackedVector3Array()
	for face in SIDES:
		var palette := FACE if face>0. or kind==Fan.CAUDAL else LOWER
		var prev := PackedVector3Array()
		for j in count+1:
			var cur := PackedVector3Array()
			var v := float(j)/count
			var f := sin(v*PI*(count/3.)*.5)
			for i in DISTANCES.size():
				var u: float = DISTANCES[i]
				u -= .073*f*f*sin(PI*u)
				cur.append(_fan_point(kind,s,u,v,face))
			var shade := .00 if j%6 in [0,1] else .105
			for i in range(1,cur.size()):
				if j>0:
					var a: Color = palette[i-1].lerp(RUBY,shade)
					var b: Color = palette[i].lerp(RUBY,shade)
					# Ivory washes return to red before the gilt hems.
					if i==6:
						b = CREAM
					if i==7:
						a = TANGERINE
						b = RED
					if i==8:
						a = GOLD
						b = LEMON
					_band(prev[i-1],cur[i-1],cur[i],prev[i],normal*face,a,b)
			if face<0.:
				first.append(cur[-1])
			elif j>0:
				cloth.panel(first[j-1],first[j],cur[-1],prev[-1],cur[-1]-cur[0],GOLD)
			prev = cur
	var width := .072 if kind==Fan.FLIGHT else .064
	_ray(kind,s,0.,width,APRICOT)
	_ray(kind,s,1.,width*.85,TANGERINE)

func _fan_light(kind: int,s: float) -> void:
	var normal := RIGHT if kind==Fan.CAUDAL else UP
	var lobes: int = (EDGES[kind].size()-1) >> 1
	var faces := SIDES if kind==Fan.CAUDAL else [1.]
	for face in faces:
		for j in lobes+1:
			var v := float(j)/lobes
			var line := []
			for i in 11:
				var u := .09+i*.089
				var p := _fan_point(kind,s,u,v,face,.006)
				var w := (.013 if kind==Fan.FLIGHT else .009)*(1.3-u)
				if j==0 or j==lobes:
					w *= 1.68
				line.append([p.x,p.y,p.z,w])
			cloth.strand(line,GOLD,normal,.82,6)
		# Pearl markings broaden toward the edge like the spots of a silk moth.
		for j in lobes:
			var v := (j+.5)/lobes
			var center := .57-.10*j/lobes
			var f := .216/lobes
			var fore := _fan_point(kind,s,center-.198,v,face,.014)
			var a := _fan_point(kind,s,center+.034,v-f,face,.015)
			var b := _fan_point(kind,s,center+.034,v+f,face,.015)
			var c := _fan_point(kind,s,center+.092,v,face,.015)
			_triangle(fore,a,b,normal*face,GOLD,LEMON,LEMON)
			cloth.tri(a,b,c,normal*face,PEARL)
			var d := _fan_point(kind,s,center+.122,v,face,.015)
			var e := _fan_point(kind,s,center+.154,v-f*.53,face,.015)
			var h := _fan_point(kind,s,center+.154,v+f*.53,face,.015)
			var g := _fan_point(kind,s,center+.186,v,face,.015)
			cloth.panel(d,e,g,h,normal*face,PEARL)

func _fins(lit: bool) -> void:
	for s in SIDES:
		for kind in [Fan.FLIGHT,Fan.PELVIC]:
			cloth.follow = Loft.TAIL if kind==Fan.PELVIC else (Loft.LEFT if s<0 else Loft.RIGHT)
			if lit:
				_fan_light(kind,s)
			else:
				_fan(kind,s)
	cloth.follow = Loft.TAIL
	if lit:
		_fan_light(Fan.CAUDAL,1.)
	else:
		_fan(Fan.CAUDAL,1.)

# The rider owns flight time. The stroke travels out along each wing
# a fraction behind the shoulder, then vanishes into the regular swim pose.
func leap_pose(blend: float,progress: float) -> void:
	launch_mix = clampf(blend,0.,1.)
	launch_phase = clampf(progress,0.,1.)

# The outer point is bound entirely to the last rib. Read its actual pose
# after animation, so the water leaving it doesn't drift during banks.
func fin_tip(index: int) -> Vector3:
	var chain := Loft.LEFT if index==0 else Loft.RIGHT
	var bone: int = cloth.joints[chain][-1]
	var point: Vector3 = EDGES[Fan.FLIGHT][0]
	point.x *= SIDES[index]
	return cloth.rig.to_global(cloth.rig.get_bone_global_pose(bone) * (cloth.skin.get_bind_pose(bone) * point))

func animate(t: float,phase: float,pace: float,bank: float,pitch: float,soar: float,power: float) -> void:
	var glide := smoothstep(.0,.86,soar)
	var flap := ((1.-glide)*(.115+.099*pace)+.042)*(1.-.64*launch_mix)
	var open := launch_mix*(1.-smoothstep(.68,.91,launch_phase))
	var dive := launch_mix*smoothstep(.64,.94,launch_phase)*(1.-float_pose)
	var recoil := launch_mix*(1.-smoothstep(.87,1.,launch_phase))
	var dash := open*(1.-smoothstep(.11,.42,launch_phase))
	var lift_off := glide*(1.-launch_mix)*pitch
	var descent := glide*smoothstep(.08,.85,-pitch)
	var turn := .091*bank
	var strength := (.092+.146*pace+.021*power)*(1.-.54*glide)
	var fold := maxf(-.30,.68-.46*pace-.38*glide-.14*power-.34*absf(bank))
	for i in Loft.SPINE.size():
		var wave := phase-.71*i-.5
		var side := strength*(.36+.28*i)*sin(wave)+turn*(.61+.17*sin(i*1.2))
		var beat := launch_phase-.034*i
		var curl := -.108*cos(beat*TAU*2.4)*(1.-smoothstep(.05,.53,beat))
		curl -= .055*smoothstep(.56,.80,beat)
		var lift := .033*cos(wave-.64)-.031*pitch+.021*glide+launch_mix*curl-.119*descent
		cloth.bend(Loft.TAIL,i,Vector3(lift,side,.033*sin(wave-.2)))
	var blink_t := fposmod(t,4.95)
	var blink := smoothstep(4.35,4.45,blink_t)-smoothstep(4.47,4.59,blink_t)
	for j in SIDES.size():
		var s: float = SIDES[j]
		var chain := Loft.LEFT if s<0. else Loft.RIGHT
		for i in Loft.SPAN.size():
			var lag := phase-.58*i+s*.214
			var reach := .28-.055*i
			var sweep := lerpf(fold,-.30,open)*reach+.39*dive*reach
			# Hold the span open. Lift the tip a little later than the root.
			sweep = lerpf(sweep,-.32*reach,float_pose)
			var beat := (.7-.099*i)*flap*sin(lag)
			beat += (.03+.024*sin(lag-.8))*float_pose
			var flare := (.145*glide-.104+.147*power+.19*lift_off)*reach
			var stroke := launch_phase-.021*i
			var flex := .61*(1.-smoothstep(.028,.17,stroke))
			flex -= .91*(smoothstep(.07,.19,stroke)-smoothstep(.20,.425,stroke))
			flex += .23*(smoothstep(.24,.43,stroke)-smoothstep(.45,.70,stroke))
			flare += reach*(launch_mix*flex+.48*dive)
			var arch := .054*cos(lag-.25)+.024*s*bank+.076*dash-.056*dive
			cloth.bend(chain,i,Vector3(arch,s*(sweep+.027*cos(lag)),s*(beat+flare)-.03*bank))
		eyes[j].scale.y = (1.-.93*blink)*(1.-.16*dash-.20*dive)
		irises[j].position = Vector3(.005*bank,.005*pitch+.002*sin(t*1.83),0.)
		whiskers[j].rotation = Vector3(.095*cos(phase+.53*s)+.113*glide,
			s*(.142*pace+.071*sin(phase-.59)+.22*dash+.11*dive)+.085*bank,
			s*(.117*sin(phase+.16*s)+.127*glide+.075*power))
	hair.rotation = Vector3(.164*pace+.071*sin(phase-.38)-.18*power+.21*recoil,.0,.083*bank+.045*cos(phase))
	sunfire.emission_energy_multiplier = .17+.098*glide+maxf(power*(.96+.2*sin(t*9.)),launch_mix*.52)+dash*.42+dive*.29
	amber.emission_energy_multiplier = .12+.31*power+.21*launch_mix
