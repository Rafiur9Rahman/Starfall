extends RefCounted
## Sunwick Bay. Local +Z faces the centre of the water. All distances are
## metres, measured before the whole coast turns with the time of day.
const UP := Vector3.UP
const FRONT := Vector3.BACK
const RIGHT := Vector3.RIGHT
const INK := Color("253154")
const DEEP := Color("263954")
const SHALE := Color("465375")
const BASALT := Color("647493")
const STONE := Color("9696a6")
const WET := Color("bd795d")
const STRAND := Color("efb96f")
const SAND := Color("ffe69c")
const FOREST := Color("15585d")
const JADE := Color("148264")
const LEAF := Color("46aa52")
const GRASS := Color("80be47")
const LIME := Color("bfda50")
const ROSE := Color("f96568")
const CORAL := Color("e34643")
const CREAM := Color("fff0c9")
const WHITE := Color("fffbea")
const HONEY := Color("ffba39")
const TEAL := Color("197581")
const SKY := Color("2aa5b0")
const TRUNK := Color("683938")
const WOOD := Color("9f5438")
const PLANK := Color("d28556")
const WATER := Color("32cce5")
const MIST := Color("b9fffa")
const SIDES := [-1.,1.]
var k
var sea: Node3D
var beacon: Node3D
var flock := []
var falls := []
var rng := RandomNumberGenerator.new()
var terrain: SurfaceTool
var lantern: StandardMaterial3D

func build(parent: Node3D, tool) -> void:
	k = tool
	rng.seed = 48915
	sea = k.group(parent,"Sunwick Bay")
	lantern = k.lantern(Color("ffcd60"),.57)
	# Sawtooth ridges sit behind the shorter islands. Leave gaps to open
	# ocean between headlands, including the channel ahead of the rider.
	for r in [
			[-59.,98.,31.,12.,14.,0],[-23.,104.,24.,11.,7.4,1],
			[32.,99.,29.,14.,12.6,2],[69.,106.,26.,11.,8.7,1],
			[111.,101.,33.,14.,14.4,0],[151.,97.,22.,12.,9.1,2],
			[191.,102.,35.,15.,15.1,1],[232.,99.,19.,9.,9.6,2],
			[271.,103.,29.,12.,12.6,0]]:
		var rock := _island("Distant ridge",r[0],r[1])
		_ridge(r[2],r[3],r[4],r[5],true)
		_finish(rock)
	# Foreshortening changes with the camera. Staggering these three
	# nearer crests leaves a strip of pale stone behind each dark ridge.
	for r in [[-48.,75.,16.,7.,7.5,2],[133.,78.,14.,6.,6.7,0],[208.,75.,19.,8.,8.,1]]:
		var reef := _island("Forest terrace",r[0],r[1])
		_ridge(r[2],r[3],r[4],r[5],false)
		_finish(reef)
	_lightstation()
	_landing()
	_arch()
	_cascade()
	_orchard()
	for b in [[-67.,49.,6.8,1],[-132.,52.,7.6,-1],[161.,51.,8.9,1],
			[82.,49.,5.6,1],[42.,51.,6.1,-1],[-170.,63.,4.9,-1]]:
		_atoll(b[0],b[1],b[2],b[3])
	_gulls()
	update(0.,false)

func _island(label: String, degrees: float, distance: float) -> Node3D:
	var a := deg_to_rad(degrees)
	var group: Node3D = k.group(sea,label,Vector3(sin(a),0,-cos(a))*distance)
	group.rotation.y = -a
	terrain = SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	return group

func _finish(group: Node3D) -> void:
	# Batch architectural details first. Keep the per-vertex paint on
	# the cliffs and foliage in a single additional static surface.
	if group.get_child_count() > 0:
		k.batch_town(group)
	var part: MeshInstance3D = k._piece(group,Vector3.ZERO,terrain.commit(),k.town_paint())
	part.name = "Stone and leaves"
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain = null

func _face(a: Vector3, b: Vector3, c: Vector3, out: Vector3, color: Color) -> void:
	var normal := (b-a).cross(c-a)
	if normal.length_squared() < .00000001:
		return
	var flip := normal.dot(out) > 0.
	normal = normal.normalized()
	terrain.set_normal(normal if flip else -normal)
	terrain.set_color(color)
	terrain.add_vertex(a)
	terrain.add_vertex(c if flip else b)
	terrain.add_vertex(b if flip else c)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, color: Color) -> void:
	_face(a,b,c,out,color)
	_face(a,c,d,out,color)

func _ray(angle: float) -> Vector3:
	return Vector3(sin(angle),0,cos(angle))

func _tone(base: Color, v: float) -> Color:
	return base.lightened(v) if v > 0. else base.darkened(-v)

func _ridge(width: float, depth: float, height: float, shape: int, distant: bool) -> void:
	# Uneven summit profiles with a sloping tree line, eroded shelves
	# and vertical cuts. The two sides share the ridgeline.
	var outline: Array = [
		[.06,.17,.21,.28,.49,.45,.57,.79,.91,.89,1.,.95,.61,.53,.39,.37,.11,.04],
		[.03,.13,.25,.54,.61,.66,.99,.94,.81,.73,.54,.57,.48,.24,.21,.12,.04],
		[.04,.19,.44,.46,.38,.59,.81,.84,.74,.76,.95,1.,.84,.54,.47,.19,.06]][shape]
	var colors := [DEEP,SHALE,BASALT,SHALE,BASALT,FOREST,JADE,LEAF,GRASS]
	if distant:
		colors = [Color("2d5075"),Color("385787"),Color("5370a0"),Color("3b668c"),
			Color("518599"),Color("224d69"),Color("285e69"),Color("337675"),Color("4c9081")]
	var previous := PackedVector3Array()
	var phase := rng.randf()*TAU
	for j in outline.size():
		var t := 2.*j/(outline.size()-1.)-1.
		var x := t*width
		var y: float = height*outline[j]*(.954+.097*cos(j*2.144+phase))
		var crest := cos(j*1.238+phase)
		var z := depth*(.135*sin(j*1.5+phase)+.13*cos(j*.55))
		var deep := depth*sqrt(1.01-t*t)*rng.randf_range(.84,1.14)
		var bank := .73+.15*cos(phase+j*1.6)
		var lip := .48+.134*sin(j*1.81+phase)
		var section := PackedVector3Array([
			Vector3(x,-1.26,z+deep*1.09),Vector3(x,.07*y,z+deep),
			Vector3(x-width*.012,(.211+.071*crest)*y,z+deep*.87),
			Vector3(x,(.249+.067*crest)*y,z+deep*bank),
			Vector3(x+width*.021,lip*y,z+deep*(bank-.083)),
			Vector3(x+width*.021,(lip+.046*absf(crest))*y,z+deep*(bank-.136)),
			Vector3(x,(.693+.166*crest)*y,z+deep*.427),
			Vector3(x,(.768+.143*crest)*y,z+deep*.314),
			Vector3(x-width*.012,.958*y,z+deep*.206),
			Vector3(x,y,z),Vector3(x,.65*y,z-deep*.391),
			Vector3(x,-1.26,z-deep*.951)])
		if j > 0:
			for n in section.size()-1:
				var outward := (FRONT if n<9 else -FRONT)+UP*.515
				var base: Color = colors[n] if n<9 else colors[6]
				if n in [3,4] and sin(j*1.92+phase) > .59:
					base = colors[5]
				var value := .093*sin(j*2.83+phase+n*.41)
				_quad(previous[n],section[n],section[n+1],previous[n+1],outward,_tone(base,value))
		else:
			for n in range(1,section.size()-1):
				_face(section[0],section[n],section[n+1],-RIGHT,colors[2])
		if j == outline.size()-1:
			for n in range(1,section.size()-1):
				_face(section[0],section[n],section[n+1],RIGHT,colors[2])
		if j > 1 and j < outline.size()-2:
			# Grove silhouettes break the contour in groups, with exposed
			# rock at the windward edges. Some hang over the lower shelf.
			var state := rng.state
			var tuft := .75+.62*absf(crest)
			if crest > -.57:
				var foliage: Color = colors[6] if crest<.39 else colors[7]
				_bush(section[8],Vector3(1.23,.868,1.3)*tuft,foliage)
				if crest > .57:
					_bush(section[8]+Vector3(-1.135,.27,-.314),Vector3(.843,.84,1.03)*tuft,colors[6],5)
			if sin(phase+j*2.289) > .386:
				var bluff := section[3]+UP*.126
				_bush(bluff,Vector3(1.944,.914,1.21)*tuft,colors[6])
				_bush(Vector3(x,.26,z+deep),Vector3(1.611,1.062,1.521)*tuft,colors[1],7)
			rng.state = state
		previous = section

# Irregular perimeter with correlated radial seams from bedrock to turf.
# Each contour is [elevation, radius, face colour, height variation].
func _shelf(o: Vector3, rx: float, rz: float, layers: Array, sides := 12) -> void:
	var rim := PackedVector3Array()
	var crags := PackedFloat32Array()
	var bend := rng.randf_range(-.14,.14)
	for j in sides:
		var a := (j+rng.randf_range(-.19,.19))*TAU/sides
		rim.append(Vector3(sin(a)*rx,0,cos(a)*rz)*rng.randf_range(.88,1.089))
		crags.append(rng.randf_range(-1.,1.))
	var prev := PackedVector3Array()
	for i in layers.size():
		var row: Array = layers[i]
		var ring := PackedVector3Array()
		for j in sides:
			var offset: Vector3 = rim[j] * (row[1]*rng.randf_range(.969,1.037))
			offset.y = row[0]+row[3]*crags[j]
			offset.x += offset.y*bend
			ring.append(o+offset)
		for j in sides:
			var out := (ring[j]+ring[j-1])*.5-o
			out.y = .062
			if i:
				var clay := _tone(row[2],crags[j]*.067)
				_quad(prev[j-1],prev[j],ring[j],ring[j-1],out,clay)
			if i == layers.size()-1:
				_face(o+UP*row[0],ring[j],ring[j-1],UP,row[2])
		prev = ring

func _sand(o: Vector3, rx: float, rz: float) -> void:
	_shelf(o,rx,rz,[[-1.1,1.06,WET,.0],[.108,1.,WET,.073],[.315,.967,STRAND,.096],
		[.716,.813,SAND,.145],[.831,.57,GRASS,.08]],16)

func _crag(o: Vector3, rx: float, rz: float, h: float) -> void:
	_shelf(o,rx,rz,[[-1.,1.,DEEP,.0],[.07*h,1.,DEEP,.049*h],
		[.32*h,.88,SHALE,.084*h],[.476*h,.821,BASALT,.065*h],
		[.506*h,.782,STONE,.07*h],[.787*h,.743,BASALT,.098*h],
		[.822*h,.768,FOREST,.1*h],[.936*h,.701,JADE,.047*h],
		[h,.608,GRASS,.016*h]],13)

func _bush(o: Vector3, size: Vector3, color: Color, sides := 6) -> void:
	# Angular crowns and boulders. The underside catches cool skylight.
	var angle := rng.randf()*TAU
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for j in sides:
		var u := _ray(angle+TAU*j/sides)*rng.randf_range(.86,1.13)
		low.append(o+(u+UP*rng.randf_range(-.42,-.12))*size)
		high.append(o+(u*rng.randf_range(.55,.85)+UP*rng.randf_range(.27,.72))*size)
	for j in sides:
		var out := (low[j]+high[j-1])*.5-o
		_face(o-UP*size.y,low[j-1],low[j],-UP,color.darkened(.32))
		_quad(low[j-1],low[j],high[j],high[j-1],out,_tone(color,.076*sin(j*11.+angle)))
		_face(o+UP*size.y,high[j-1],high[j],UP,color.lightened(.123))

func _stones(o: Vector3, rx: float, rz: float, count: int, scale: float) -> void:
	var colors := [BASALT,STONE,SHALE,BASALT]
	for j in count:
		var a := TAU*j/count+rng.randf_range(-.13,.13)
		var pos := o+_ray(a)*Vector3(rx,0,rz)*rng.randf_range(.87,1.05)
		var size := Vector3(1.48,rng.randf_range(.81,1.48),1.36)*scale*rng.randf_range(.4,1.03)
		_bush(pos,size,colors[j%4],7)


func _branch(a: Vector3, b: Vector3, r: float, r2: float, paint: Color) -> void:
	var axis := (b-a).normalized()
	var left := axis.cross(FRONT if absf(axis.z) < .97 else UP).normalized()
	var right := left.cross(axis)
	var prev := left
	for j in range(1,7):
		var f := TAU*j/6.
		var v := left*cos(f)+right*sin(f)
		_quad(a+prev*r,a+v*r,b+v*r2,b+prev*r2,prev+v,paint)
		prev = v

func _leaf(start: Vector3, dir: Vector3, span: float, width: float, fall: float, color: Color) -> void:
	# Folded fronds bow over their central vein and turn at the ends.
	var side := dir.cross(UP)
	var a := start
	var b := start
	var c := start
	for j in 4:
		var u: float = [.21,.53,.81,1.][j]
		var peak := start+dir*span*u+UP*span*(.317*sin(u*PI*.918)-fall*u*u)
		var w: float = width*[.68,1.,.637,0.][j]
		var left := peak+(side-UP*.45)*w-dir*(.179*w)
		var right := peak-(side+UP*.45)*w-dir*(.179*w)
		_quad(a,b,peak,left,UP,color.lightened(.095))
		_quad(b,c,right,peak,UP,color)
		_quad(a,b,peak,left,-UP,color.darkened(.08))
		_quad(b,c,right,peak,-UP,color.darkened(.136))
		a = left
		b = peak
		c = right

func _palm(base: Vector3, size: float, lean: float) -> void:
	var top := base
	for j in 6:
		var end := top+Vector3((.497-.081*j)*lean,.693,.045)*size
		var r := (.197-.011*j)*size
		_branch(top,end,r,r-.011*size,TRUNK if j%2==0 else WOOD)
		top = end
	for j in 3:
		_bush(top+(_ray(2.16*j)*.24-UP*.131)*size,Vector3(.268,.294,.232)*size,
			PLANK if j==2 else WOOD,5)
	var angle := rng.randf()*TAU
	for j in 10:
		var outward := _ray(angle+2.4*j)
		_leaf(top,outward,(2.416+.381*sin(j*2.1))*size,(.391+.048*cos(j))*size,
			.163+cos(j*2.29)*.31,[JADE,LEAF,GRASS,LIME,LEAF][j%5])

func _canopy(o: Vector3, size: float) -> void:
	var top := o+Vector3(.397,2.157,0)*size
	_branch(o,top,.36*size,.216*size,TRUNK)
	for j in 4:
		var limb := top+(_ray(j*2.25)*1.18+UP*(.471+.338*j))*size
		_branch(top-UP*.63*size,limb,.186*size,.082*size,WOOD)
		_bush(limb,Vector3(1.4,.89,1.32)*size,[FOREST,JADE,LEAF,GRASS][j],7)

func _garden(o: Vector3, length: float, height: float, n: int, flowers := false) -> void:
	var colors := [JADE,GRASS,FOREST,LEAF]
	for j in n:
		var p := o+RIGHT*(length*(float(j)/n-.5))+FRONT*rng.randf_range(-.42,.42)
		var b := height*rng.randf_range(.57,1.28)
		_bush(p,Vector3(b*1.24,b,b*.93),colors[j%4])
		if flowers and j%3==2:
			for f in 3:
				var pos := p+Vector3((f-1.)*.263,.514+.21*sin(f*2.),.708)*b
				_bush(pos,Vector3.ONE*b*.242,ROSE if j%2 else HONEY,5)

func _atoll(theta: float, distance: float, width: float, side: float) -> void:
	var island := _island("Coral cay",theta,distance)
	_sand(Vector3.ZERO,width,.587*width)
	_stones(Vector3(0,.023,0),width*.91,width*.51,9,.103*width)
	_garden(Vector3(width*side*.147,.737,-.11),width,.749,6,true)
	_palm(Vector3(.225*width*side,.66,-.4),.177*width,side*.62)
	_palm(Vector3(.021*width*side,.68,-.9),.129*width,-side*.56)
	if width>6.:
		_palm(Vector3(-.24*width*side,.63,.42),.118*width,-side*1.12)
		_bush(Vector3(.358*width*side,.833,.59),Vector3(1.17,.9,.93),BASALT,7)
	var state := rng.state
	var near := width*.434
	var start := Vector3(-width*side*.322,.415,near*.701)
	_bush(start,Vector3(1.04,.883,.778),SHALE,7)
	_bush(start+Vector3(.72*side,-.164,.569),Vector3(.74,.57,.643),BASALT,6)
	_garden(Vector3(width*side*.261,.692,near*.566),width*.476,.532,5,true)
	if width > 6.:
		_canopy(Vector3(side*.415*width,.742,-.87),.601)
	rng.state = state
	_finish(island)

func _lightstation() -> void:
	beacon = _island("Sunwick Light",18.,58.)
	_sand(Vector3(-1.2,0,0),11.6,6.26)
	_crag(Vector3(1.41,0,-.5),6.57,5.74,2.53)
	_stones(Vector3(1.41,.26,-.18),6.29,4.531,14,1.18)
	_palm(Vector3(-5.1,.72,-.63),1.31,-.9)
	_palm(Vector3(-7.36,.56,-.122),.882,-1.07)
	_palm(Vector3(5.728,1.2,-.39),1.065,.8)
	_garden(Vector3(-4.66,.85,.7),5.1,.96,6,true)
	_garden(Vector3(2.28,2.18,2.41),7.35,.772,8,true)
	var tower: Node3D = k.group(beacon,"Daymark",Vector3(1.57,2.47,-.82))
	tower.scale.y = .854
	k.cyl(tower,UP*.113,1.784,1.75,.434,DEEP,12)
	for j in 6:
		var r := 1.49-.094*j
		k.cyl(tower,UP*(.744+j*.959),r,r-.094,.962,CREAM if j%2==0 else CORAL,14)
		if j%2==0:
			for f in 4:
				var angle := f*PI*.5+.26*(j-1)
				var place := _ray(angle)*(r-.048)+UP*(.731+j*.959)
				k.box(tower,place,Vector3(.38,.606,.128),INK,.035).rotation.y=angle
				k.box(tower,place+_ray(angle)*.07,Vector3(.234,.4,.075),TEAL,.027).rotation.y=angle
	for ring in [[6.,1.33,.236],[6.235,1.585,.219],[7.683,1.499,.217]]:
		k.cyl(tower,UP*ring[0],ring[1],ring[1],ring[2],INK,14)
	k.cyl(tower,UP*6.35,1.605,1.605,.074,HONEY,14)
	k.cyl(tower,UP*7.009,1.016,1.016,1.37,lantern,12)
	for j in 10:
		var dir := _ray(TAU*j/10.)
		k.rod(tower,dir*1.056+UP*6.329,dir*1.056+UP*7.762,.047,INK,6)
		k.rod(tower,dir*1.542+UP*6.322,dir*1.542+UP*6.938,.041,DEEP,6)
		k.rod(tower,dir*1.542+UP*6.938,_ray(TAU*(j+1)/10.)*1.542+UP*6.938,.046,DEEP,6)
	k.cyl(tower,UP*8.17,1.529,.28,.892,CORAL,12)
	k.cyl(tower,UP*8.619,.347,.189,.21,HONEY,9)
	k.cyl(tower,UP*9.077,.051,.045,.967,INK,6)
	k.ball(tower,UP*9.562,Vector3.ONE*.172,HONEY,8)
	k.box(tower,Vector3(0,.943,1.439),Vector3(.768,1.367,.217),TRUNK,.044)
	k.box(tower,Vector3(0,.865,1.583),Vector3(.566,1.162,.14),TEAL)
	k.box(tower,Vector3(0,1.647,1.599),Vector3(.971,.166,.49),DEEP,.027)
	k.star(tower,Vector3(0,1.046,1.692),.168,HONEY)
	_flag(Vector3(1.57,10.499,-.82),1.4,-1.,CORAL)
	_finish(beacon)

func _flag(start: Vector3, width: float, side: float, color: Color) -> void:
	var a := start
	var b := a-UP*(.316*width)
	var c := start+Vector3(side*.633,.021,.167)*width
	var d := c-UP*(.239*width)
	var tip := start+Vector3(side*1.32,-.123,.18)*width
	for face in [FRONT,-FRONT]:
		_quad(a,b,d,c,face,color)
		_face(c,d,tip,face,color.lightened(.1))


func _landing() -> void:
	var pier := _island("Bayside landing",-35.,56.)
	_sand(Vector3(-1.13,.01,-.98),12.9,7.08)
	_crag(Vector3(-6.24,0,-2.2),5.847,4.483,2.09)
	_stones(Vector3(-1.23,.17,-1.1),11.477,5.75,14,1.116)
	_palm(Vector3(-7.75,1.876,-1.59),1.396,-1.07)
	_palm(Vector3(-5.86,1.93,-1.75),1.159,-.177)
	_palm(Vector3(6.53,.673,-1.82),1.246,.913)
	_canopy(Vector3(4.61,.74,-3.41),1.192)
	_garden(Vector3(-6.71,1.05,1.47),7.714,1.09,8,true)
	_garden(Vector3(6.28,.701,.768),5.29,.954,7,true)
	_hut(pier,Vector3(-.549,1.057,.27),1.264,CORAL,TEAL)
	_hut(pier,Vector3(-5.76,1.93,-.613),.73,TEAL,WOOD)
	# Dock planking runs across the pier. Alternating piles carry
	# rope, lanterns, and the pennant line in front of the boathouse.
	for j in 29:
		var z := -.365+j*.5
		var wide := 4.328 if j <= 9 else 1.331
		k.box(pier,Vector3(0,.925,z),Vector3(wide*2.,.225,.491),
			PLANK if j%3 else Color("ecab66"))
		if j in [0,4,9,10,16,22,28]:
			for side in SIDES:
				var x: float = (wide-.18)*side
				var top := 4.38 if j==9 else 1.649
				k.cyl(pier,Vector3(x,(top-1.)*.5,z),.16,.148,top+1.,TRUNK,7)
				k.cyl(pier,Vector3(x,top-.123,z),.18,.18,.138,SAND,7)
				if j in [9,16,28]:
					k.cyl(pier,Vector3(x,top+.218,z),.178,.178,.498,lantern,6)
					k.cyl(pier,Vector3(x,top+.525,z),.296,.069,.198,INK,6)
	for side in SIDES:
		_branch(Vector3(1.093*side,1.01,4.611),Vector3(1.093*side,.183,6.713),.124,.124,WOOD)
		for i in 3:
			var box: Vector3 = Vector3((2.179+.734*(i%2))*side,1.386+.686*floori(i/2.),3.848)
			k.box(pier,box,Vector3.ONE*.691,WOOD,.038)
			k.box(pier,box+FRONT*.344,Vector3(.881,.085,.072),STRAND).rotation.z=.766
	_bunting(Vector3(-4.15,4.232,4.14),Vector3(4.15,4.232,4.14),13)
	_finish(pier)

func _hut(parent: Node3D, base: Vector3, size: float, tile: Color, trim: Color) -> void:
	var wall: Node3D = k.group(parent,"Trading post",base)
	wall.scale = Vector3.ONE*size
	k.box(wall,UP*1.188,Vector3(5.046,2.439,3.812),CREAM)
	k.box(wall,UP*.299,Vector3(5.202,.642,3.913),trim)
	k.box(wall,UP*2.263,Vector3(5.393,.277,4.088),TRUNK)
	# Matching gables fill in the two triangular roof ends.
	for s in SIDES:
		var origin: Vector3 = base+FRONT*s*(1.918*size)
		_face(origin+Vector3(-2.539,2.316,0)*size,origin+Vector3(2.539,2.316,0)*size,
			origin+UP*(3.669*size),FRONT*s,trim)
		var x: float = s*1.48
		k.box(wall,Vector3(x,2.854,0),Vector3(3.406,.205,4.836),tile).rotation.z=-s*.514
		for n in 3:
			k.box(wall,Vector3(x,2.851,(n-1.)*2.4),Vector3(3.59,.244,.159),TRUNK).rotation.z=-s*.514
		for n in 2:
			k.box(wall,Vector3(2.464*s,1.247,(2.*n-1.)*1.897),Vector3(.236,2.582,.213),TRUNK)
		k.box(wall,Vector3(x,1.307,1.94),Vector3(1.097,1.166,.156),trim)
		k.box(wall,Vector3(x,1.339,2.033),Vector3(.779,.885,.152),lantern)
		k.box(wall,Vector3(x,1.352,2.12),Vector3(.087,.934,.06),TRUNK)
		k.box(wall,Vector3(x,.81,2.096),Vector3(1.192,.163,.347),WOOD)
		k.box(wall,Vector3(x,1.99,2.127),Vector3(1.274,.109,.671),tile).rotation.x=.31
	k.box(wall,Vector3(0,1.,1.98),Vector3(1.29,2.094,.209),TRUNK)
	k.box(wall,Vector3(0,.927,2.108),Vector3(.994,1.855,.149),trim.darkened(.25))
	k.box(wall,Vector3(0,3.698,0),Vector3(.246,.22,5.075),HONEY)
	k.star(wall,Vector3(0,2.806,1.975),.43,HONEY)
	k.box(wall,Vector3(1.713,3.036,-.719),Vector3(.619,1.796,.651),WOOD)
	k.box(wall,Vector3(1.713,3.923,-.719),Vector3(.759,.227,.826),TRUNK)

func _bunting(a: Vector3, b: Vector3, count: int) -> void:
	var previous := a
	var colors := [ROSE,CREAM,HONEY,SKY]
	for j in count:
		var t := (j+1.)/count
		var p := a.lerp(b,t)-UP*sin(t*PI)*.901
		var center := p.lerp(previous,.5)
		var left := p.lerp(previous,.115)
		var right := p.lerp(previous,.885)
		var end := center+Vector3(.076,-.537,.113)
		_branch(previous,p,.019,.019,TRUNK)
		_face(left,right,end,FRONT,colors[j%4])
		_face(left,right,end,-FRONT,colors[j%4])
		previous = p

func _arch() -> void:
	var bridge := _island("The tide gate",57.,67.)
	for side in SIDES:
		_crag(Vector3(8.409*side,0,-.733),5.577,4.211,7.618+.654*side)
		_crag(Vector3(12.51*side,0,.664),4.71,3.934,3.811+.786*side)
		_stones(Vector3(11.086*side,.207,.118),5.781,3.933,9,1.355)
		_garden(Vector3(9.126*side,7.433+.654*side,-.37),4.78,.834,5)
	# A low, asymmetric span. The central opening is actual water and sky.
	var last := PackedVector3Array()
	for r in [[-6.253,1.951,7.099],[-4.109,2.451,7.977],[-3.367,4.404,8.175],
			[-1.404,5.313,8.539],[.83,5.288,8.333],[2.614,4.184,8.374],
			[3.899,2.33,8.125],[6.183,1.758,7.853]]:
		var x: float = r[0]
		var y: float = r[2]
		var lo: float = r[1]
		var z := 1.43+sin(x*1.4)*.396
		var cur := PackedVector3Array([Vector3(x,lo,-2.4),Vector3(x,lo,z),
			Vector3(x,lerpf(lo,y,.39),z+.45),Vector3(x,y-.747,z+.38),
			Vector3(x,y-.419,z+.449),Vector3(x,y,z-.102),Vector3(x,y,-1.915)])
		if last.size():
			var colors := [DEEP,SHALE,BASALT,FOREST,JADE,GRASS]
			for j in 6:
				var out := -UP if j==0 else (UP if j==5 else FRONT)
				_quad(last[j],cur[j],cur[j+1],last[j+1],out,colors[j])
			_quad(last[6],cur[6],cur[0],last[0],-FRONT,SHALE)
		last = cur
	_garden(Vector3(0,8.18,-.357),10.816,.742,10)
	_canopy(Vector3(-5.461,7.43,-.934),.946)
	_palm(Vector3(5.844,7.974,-.565),.748,-.994)
	_palm(Vector3(7.001,7.874,-.551),.993,.54)
	var state := rng.state
	for j in 9:
		var u := j/8.
		var pos := Vector3(-4.598+8.916*u,7.599+.258*sin(u*PI),1.672+.43*cos(u*6.8))
		_bush(pos,Vector3(.988,.512+.56*absf(cos(u*8.)),.879),LEAF if j%2 else JADE,5)
	rng.state = state
	_finish(bridge)


func _cascade() -> void:
	var island := _island("Orchid falls",111.,62.)
	_crag(Vector3(-.874,0,-3.976),10.852,5.61,7.846)
	_crag(Vector3(4.313,0,-2.18),6.77,4.418,9.19)
	_crag(Vector3(-7.284,0,-.961),6.713,5.612,4.116)
	_crag(Vector3(10.063,0,-.322),4.812,5.548,3.917)
	_stones(Vector3(-.13,.224,-1.439),14.311,6.112,22,1.45)
	_canopy(Vector3(3.43,8.848,-1.679),1.18)
	_canopy(Vector3(-4.091,7.612,-3.087),.924)
	_palm(Vector3(-7.843,3.848,-1.),1.184,-.955)
	_palm(Vector3(10.118,3.646,-.248),.975,1.017)
	_garden(Vector3(-.114,7.616,-2.554),11.25,.9,11,true)
	_garden(Vector3(-8.1,3.873,.697),5.21,1.173,7,true)
	_garden(Vector3(7.444,3.679,.17),5.411,.956,6,true)
	# Three spillways. The central curtain breaks into a fan at the
	# plunge pool, while a thin rivulet tumbles off either side.
	var state := rng.state
	for spill in [[-2.55,.424,2.74,7.68],[-.641,1.19,2.987,7.962],[1.31,.29,2.641,7.41]]:
		var x: float = spill[0]
		var w: float = spill[1]
		var z: float = spill[2]
		var h: float = spill[3]
		var prev := PackedVector3Array()
		var rows := [
			[Vector3(x,h,-.61),w*.818,MIST],[Vector3(x,h+.119,z-.584),w*.922,WATER],
			[Vector3(x,h-.128,z+.074),w,MIST],[Vector3(x,h-.654,z+.342),w,WATER],
			[Vector3(x,h*.472,z+.844),w*.951,Color("1ca4ce")],
			[Vector3(x,.23,z+1.244),w*1.291,WATER]]
		for j in rows.size():
			var ring := PackedVector3Array()
			for u in [-1.,-.785,-.274,.481,.831,1.]:
				ring.append(rows[j][0]+Vector3(u*rows[j][1],0,.116*sin(u*8.)-.185*absf(u)))
			if j:
				for n in range(1,ring.size()):
					var color: Color = rows[j][2]
					if n in [1,5]:
						color=color.lightened(.411)
					elif n==2:
						color=color.darkened(.049)
					_quad(prev[n-1],prev[n],ring[n],ring[n-1],FRONT+UP*.478,color)
			prev=ring
		for j in 5:
			var foot := Vector3(x+(j*.485-1.)*w,.231,z+1.459+.18*sin(j))
			var size := .48+.352*cos(j*2.148)
			_bush(foot,Vector3(.687,.171+size,.821),MIST)
			_bush(foot+FRONT*.62,Vector3(.598,.359,.668),WHITE,5)
	for x in [-3.52,-1.99,.908,1.878]:
		_bush(Vector3(x,.279,4.101),Vector3(.734,.856,.941),SHALE,6)
		_bush(Vector3(x,7.036,2.19),Vector3(.588,1.01,1.047),FOREST,6)
		_bush(Vector3(x,7.556,2.404),Vector3(.639,.608,.693),LEAF,6)
	rng.state=state
	_finish(island)
	for j in 3:
		var stream: Node3D = k.group(island,"Spindrift")
		for i in 4:
			var skew := .879*sin(4.417*i+1.92*j)
			var v := Vector3(-1.655+.524*i+.109*j+.124*skew,skew,.31-.102*skew)
			k.box(stream,v,Vector3(.044+.016*j,.712+.395*skew,.044),MIST).rotation.x=-.152
		k.batch_town(stream)
		falls.append(stream)

func _orchard() -> void:
	var garden := _island("Mango grove",-103.,61.)
	_sand(Vector3.ZERO,13.625,8.01)
	_crag(Vector3(-4.077,0,-2.114),8.934,5.811,4.69)
	_crag(Vector3(3.741,0,-2.342),6.227,4.187,2.153)
	_stones(Vector3(0,.09,0),11.732,6.827,11,.862)
	for j in 4:
		_canopy(Vector3(-8.+j*2.45,4.187,-2.631+.87*sin(j)),.877+.36*sin(j*.946))
	_garden(Vector3(-6.,4.353,-1.635),8.779,1.043,9,true)
	_garden(Vector3(-7.164,.842,2.414),7.436,.961,6,true)
	_garden(Vector3(4.941,.753,3.637),5.718,.814,6,true)
	_palm(Vector3(7.74,.871,1.13),1.417,.86)
	_palm(Vector3(9.546,.711,.514),.936,1.21)
	_hut(garden,Vector3(2.395,2.077,-.921),1.181,TEAL,CORAL)
	_hut(garden,Vector3(-1.69,.809,3.209),.926,WOOD,TEAL)
	_finish(garden)

func _gulls() -> void:
	for i in 4:
		var bird: Node3D = k.group(sea,"Wheeling tern")
		var wings := []
		for s in SIDES:
			var joint: Node3D = k.group(bird,"Pinion")
			terrain = SurfaceTool.new()
			terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
			var heel := Vector3(0,0,-.168)
			var throat := Vector3(0,0,.193)
			var tip := Vector3(1.731*s,-.026,-.262)
			var arc := Vector3(.904*s,.267,.209)
			var edge := Vector3(.901*s,.19,-.143)
			for axis in [UP,-UP]:
				_quad(heel,throat,arc,edge,axis,WHITE)
				_face(edge,arc,tip,axis,CREAM)
			_finish(joint)
			wings.append(joint)
		k.ball(bird,Vector3.ZERO,Vector3(.151,.139,.452),CREAM,7)
		flock.append([bird,wings])

func update(t: float, fresh: bool) -> void:
	if fresh:
		return
	for i in flock.size():
		var pair: Array = flock[i]
		var a := t*.076+2.927+i*.086
		pair[0].position = _ray(a)*(48.+3.*sin(i*2.34))+UP*(6.392+.88*sin(5.*a)+i*.644+.742*cos(i*2.06))
		pair[0].rotation.y = a+1.014+.313*sin(t*.316+i*1.091)
		for j in 2:
			pair[1][j].rotation.z = SIDES[j]*(.064+.48*sin(t*4.553+i))*smoothstep(-.733,.531,cos(.695*t+i))
	for j in falls.size():
		var f := fposmod((.694+.073*j)*t+j/3.,1.)
		falls[j].position = Vector3(0,7.247-f*6.69,3.047+1.061*f)
		falls[j].scale.y = .069+.866*sin(PI*f)

func select_site(fresh: bool) -> void:
	sea.visible = not fresh
