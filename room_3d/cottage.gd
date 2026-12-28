extends RefCounted
## A 7.8 × 6 m cottage facing +Z. Leave 15 cm on every side for trim.
const WALL := Vector3(7.5,4.72,5.7)
const LEDGE := 2.51
const BAY := 2.34
const TIMBER := Color("48283b")
const COPPER := Color("c3794b")
const STONE := Color("715066")
const SHADE := Color("514664")
const LEAVES := Color("357965")
const TILE_ROWS := 5
const BRICK := 0
const SLATE := 1
const GARDEN := 2
const IVY := [Color("1d4c51"),Color("267361"),Color("56903d"),Color("90b544")]
const BUTTER := Color("ffdb95")
const SHINGLES := Color("783942")
const PLANKS := Color("915140")
const GLASS := [Color("ffab5a"),Color("ffbd64"),Color("ffce77")]
const FLOWERS := [Color("ff997d"),Color("ffda95"),Color("bb9cfc")]
const HALF_THICK := WALL.z*.5
# Plaster, tiles, ridge, gable rise and chimney location.
const STYLES := [
	[Color("efaf7e"),Color("a43c49"),Color("d75d43"),2.12,Vector2(-2.36,-1.4)],
	[Color("bdc0da"),Color("3d457d"),Color("6375aa"),2.82,Vector2(2.18,.94)],
	[Color("f0c891"),Color("216065"),Color("398785"),2.49,Vector2(-1.64,1.35)]
]

# Both the rail and the sloping door hood overhang the foot collision.
# The two ports also have a low cloth canopy on this side. Keep it
# out of the sightline across the road without changing the footpath.
const LEDGE_MIDDLE := Vector3(0,2.69,3.37)
const LEDGE_SIZE := Vector3(6.91,1.63,.78)
const SHADE_MIDDLE := Vector3(0,2.09,3.72)
const SHADE_SIZE := Vector3(4.15,.64,.77)

static func porch_sight(town,wall:Node3D,height:=1.,cloth:=false) -> void:
	var scale_y := Vector3(1.,height,1.)
	town.sight.box(town,wall.transform*(LEDGE_MIDDLE*scale_y),LEDGE_SIZE*scale_y,wall.basis)
	if cloth:
		town.sight.box(town,wall.transform*(SHADE_MIDDLE*scale_y),SHADE_SIZE*scale_y,wall.basis)

func build(k, root: Node3D, variant: int, palette := []) -> void:
	var style: Array = STYLES[posmod(variant,STYLES.size())] if palette.is_empty() else palette
	var glow = k.lantern(GLASS[variant],.74,true)
	var lit_side := 1 if variant%2==0 else -1
	k.box(root,Vector3.UP*WALL.y*.5,WALL,style[0])
	for band in [[.19,.38,.25,STONE],[.42,.09,.19,TIMBER],[LEDGE,.22,.23,TIMBER],
			[LEDGE+.06,.052,.27,COPPER],[WALL.y-.08,.19,.22,TIMBER]]:
		k.box(root,Vector3(0,band[0],0),Vector3(WALL.x+band[2],band[1],WALL.z+band[2]),band[3])
	for side in [-1,1]:
		for end in [-1,1]:
			k.box(root,Vector3(side*3.7,WALL.y*.5,end*2.8),Vector3(.26,WALL.y,.26),TIMBER)
		k.box(root,Vector3(side*1.11,WALL.y*.5,0),Vector3(.16,WALL.y,5.82),TIMBER)
		k.box(root,Vector3(side*3.43,3,0),Vector3(.13,1.34,5.8),TIMBER).rotation.z=side*.62
		k.box(root,Vector3(0,3,side*2.51),Vector3(7.6,1.34,.13),TIMBER).rotation.x=-side*.62
		_window(k,root,side*BAY,1.43,glow)
		_window(k,root,side*BAY,3.61,glow if side==lit_side else SHADE)
		_window(k,root,side*1.36,1.43,glow if side!=lit_side else SHADE,true)
		_window(k,root,side*1.36,3.61,glow if side==lit_side else SHADE,true)
		k.box(root,Vector3(side*BAY,.72,0),Vector3(1.39,.19,5.96),TIMBER)
		k.box(root,Vector3(side*BAY,.86,0),Vector3(1.31,.16,5.98),LEAVES)
		for i in [-1,0,1]:
			k.box(root,Vector3(side*BAY+i*.42,.94,0),Vector3(.15,.15,6),k.GOLD if i else style[2]).rotation.z=PI*.25
	k.box(root,Vector3(0,WALL.y*.5,0),Vector3(7.62,WALL.y,.18),TIMBER)
	_window(k,root,0,3.61,SHADE if variant%3==2 else glow)
	_porch(k,root,style,glow,variant)
	_roof(k,root,style,glow,variant)
	_front(k,root,variant,style)
	_back(k,root,variant,style)

func _porch(k, root: Node3D, style: Array, glow: Material, variant: int) -> void:
	var face: Node3D = k.group(root,"Front step",Vector3.BACK*2.9)
	k.box(face,Vector3(0,1.21,0),Vector3(1.83,2.42,.15),TIMBER)
	k.box(face,Vector3(0,1.15,.075),Vector3(1.49,2.3,.08),style[1])
	# The front doors echo each gable. Keep all glass on this face only.
	if variant==GARDEN:
		for part in [[.48,.13,TIMBER],[.427,.152,COPPER],[.37,.175,glow]]:
			k.cyl(face,Vector3(0,1.64,part[1]),part[0],part[0],.047,part[2],12).rotation.x=PI*.5
		for angle in [-PI*.25,PI*.25]:
			k.box(face,Vector3(0,1.64,.205),Vector3(.052,.79,.04),TIMBER).rotation.z=angle
	elif variant==BRICK:
		k.box(face,Vector3(0,1.64,.128),Vector3(.97,.93,.06),TIMBER)
		k.box(face,Vector3(0,1.64,.156),Vector3(.82,.77,.035),glow)
		for x in [-.14,.14]:
			k.box(face,Vector3(x,1.64,.186),Vector3(.061,.81,.047),TIMBER)
		k.box(face,Vector3(0,1.62,.197),Vector3(.91,.056,.045),TIMBER)
	else:
		k.box(face,Vector3(0,1.64,.12),Vector3(.81,.81,.055),TIMBER).rotation.z=PI*.25
		k.box(face,Vector3(0,1.64,.15),Vector3(.57,.57,.049),glow).rotation.z=PI*.25
		k.star(face,Vector3(0,1.64,.198),.216,k.GOLD)
	# A brass letter slot so that these read as private homes.
	k.box(face,Vector3(0,.929,.167),Vector3(.55,.128,.052),k.GOLD)
	k.box(face,Vector3(0,.929,.205),Vector3(.46,.049,.024),TIMBER)
	k.ball(face,Vector3(.52,.98,.2),Vector3.ONE*.093,k.GOLD,8)
	for x in [-.286,.286]:
		k.box(face,Vector3(x,.53,.118),Vector3(.52,.55,.05),style[2])
		k.box(face,Vector3(x,.53,.15),Vector3(.422,.443,.025),style[1])
	for y in [.77,1.84]:
		k.box(face,Vector3(-.59,y,.16),Vector3(.43,.079,.066),TIMBER)
		k.ball(face,Vector3(-.412,y,.206),Vector3.ONE*.035,k.GOLD,5)
	# The last step is flush with the collision line. The sill and mat are
	# inside the porch so boots never disappear into an unreachable stair.
	k.box(face,Vector3(0,.057,.15),Vector3(2.25,.115,.62),Color("dab493"))
	k.box(face,Vector3(0,.122,.18),Vector3(1.42,.026,.45),style[1])
	k.box(face,Vector3(0,.14,.32),Vector3(1.25,.012,.026),k.GOLD)
	k.box(face,Vector3(0,2.65,.32),Vector3(2.62,.14,.95),TIMBER).rotation.x=.17
	k.box(face,Vector3(0,2.57,.78),Vector3(2.64,.06,.07),COPPER)
	for side in [-1,1]:
		k.rod(face,Vector3(side,2.1,0),Vector3(side,2.56,.65),.054,TIMBER,5)
	var lantern := Vector3(1.18,1.85,.33)
	k.rod(face,lantern+Vector3(0,.36,-.32),lantern+Vector3(0,.36,.04),.04,TIMBER)
	k.cyl(face,lantern,.127,.15,.34,k.lantern(Color("ffb247"),1.4),6)
	for side in [-1,1]:
		k.cyl(face,lantern+Vector3(0,side*.19,0),.177,.153,.09,TIMBER,6)
	k.cyl(face,lantern+Vector3.UP*.27,.15,.054,.12,COPPER,6)
	for side in [-1,1]:
		var spot := Vector3(1.48*side,0,.27)
		k.cyl(face,spot+Vector3.UP*.21,.19,.27,.42,Color("b2624a"),8)
		k.cyl(face,spot+Vector3.UP*.38,.28,.29,.09,k.GOLD,8)
		k.ball(face,spot+Vector3.UP*.53,Vector3(.36,.25,.32),LEAVES,6)
		for i in 4:
			var bud := spot+Vector3(cos(i*1.56)*.18,.73,sin(i*1.56)*.16)
			k.ball(face,bud,Vector3.ONE*.105,k.GOLD if i%2==0 else Color("ff8099"),5)

# Height offset, width, height, projection and finish. Open buildings
# can use the same panes with a gap for their entrance.
static func window_parts(glass) -> Array:
	return [[0,1.4,1.67,.05,TIMBER],[0,1.14,1.44,.1,glass],
		[0,.085,1.48,.16,TIMBER],[.17,1.16,.081,.17,TIMBER],[-.8,1.57,.12,.29,COPPER]]

func _window(k, root: Node3D, x: float, y: float, glass, end_wall := false) -> void:
	# One mullion spans both opposing faces. The middle is inside the house.
	var depth := WALL.x if end_wall else WALL.z
	var turn := PI*.5 if end_wall else 0.0
	for part in window_parts(glass):
		var centre := Vector3(x,y+part[0],0).rotated(Vector3.UP,turn)
		k.box(root,centre,Vector3(part[1],part[2],depth+part[3]),part[4]).rotation.y=turn

func _roof(k, root: Node3D, style: Array, glow, variant: int) -> void:
	var rise: float = style[3]
	var peak := WALL.y+rise
	var gable := PrismMesh.new()
	gable.size = Vector3(WALL.x,rise,WALL.z)
	k._piece(root,Vector3.UP*(WALL.y+rise*.5),gable,style[0])
	k.box(root,Vector3.UP*(WALL.y+rise*.5),Vector3(.18,rise,5.81),TIMBER)
	var eye := Vector3.UP*(WALL.y+rise*.38)
	if variant==GARDEN:
		for part in [[.733,5.84,TIMBER],[.64,5.89,COPPER],[.539,5.94,glow]]:
			k.cyl(root,eye,part[0],part[0],part[1],part[2],16).rotation.x=PI*.5
		for i in 4:
			k.box(root,eye,Vector3(.065,1.12,5.97),TIMBER).rotation.z=i*PI*.25
		k.cyl(root,eye,.141,.141,6.04,k.GOLD,8).rotation.x=PI*.5
	elif variant==SLATE:
		k.box(root,eye,Vector3(1.04,1.04,5.87),TIMBER).rotation.z=PI*.25
		k.box(root,eye,Vector3(.75,.75,5.93),glow).rotation.z=PI*.25
		k.box(root,eye,Vector3(.07,1.08,5.96),TIMBER)
		k.box(root,eye,Vector3(1.08,.07,5.97),TIMBER)
	else:
		for x in [-.535,0,.535]:
			var at := eye+Vector3(x,.14-absf(x)*.29,0)
			var span := 1.19-absf(x)*.666
			k.box(root,at,Vector3(.47,span,5.86),TIMBER)
			k.box(root,at,Vector3(.315,span-.154,5.919),glow)
			k.box(root,at,Vector3(.386,.064,5.96),TIMBER)
	for side in [-1,1]:
		var slope := Vector3(side*WALL.x*.5,-rise,0)
		var pitch: float = -side*atan2(rise,WALL.x*.5)
		var middle := Vector3.UP*peak+slope*.5
		# Give each elevation its own timber truss.
		if variant==SLATE:
			for i in [1,2]:
				var h: float = rise*(1.-.311*i)
				k.box(root,Vector3(side*1.17*i,WALL.y+h*.5,0),Vector3(.118,h,5.83),TIMBER)
		elif variant==GARDEN:
			k.box(root,Vector3(side*1.58,WALL.y+.49,0),Vector3(.132,1.31,5.84),TIMBER).rotation.z=-side*.65
		else:
			k.box(root,Vector3(side*1.38,WALL.y+.58,0),Vector3(.16,1.31,5.82),TIMBER)
		k.box(root,middle,Vector3(slope.length()+.12,.2,6),TIMBER).rotation.z=pitch
		k.box(root,middle+Vector3.UP*.14,Vector3(slope.length()+.08,.17,5.93),style[1]).rotation.z=pitch
		for i in range(1,TILE_ROWS+1):
			var seam := Vector3.UP*(peak+.255)+slope*float(i)/TILE_ROWS
			k.box(root,seam,Vector3(.092,.07,5.95),style[2]).rotation.z=pitch
	k.box(root,Vector3.UP*(peak+.24),Vector3(.31,.28,6),style[2])
	var flue: Vector2 = style[4]
	k.box(root,Vector3(flue.x,peak-.97,flue.y),Vector3(.8,2.43,.77),STONE)
	k.box(root,Vector3(flue.x,peak+.04,flue.y),Vector3(.86,.1,.82),TIMBER)
	k.box(root,Vector3(flue.x,peak+.24,flue.y),Vector3(.99,.21,.94),COPPER)
	k.box(root,Vector3(flue.x,peak+.36,flue.y),Vector3(.61,.04,.57),TIMBER)

func _front(k, root: Node3D, variant: int, style: Array) -> void:
	var face := k.group(root,"Lane side",Vector3.BACK*HALF_THICK) as Node3D
	match variant:
		BRICK:
			for side in [-1,1]:
				for x in [-.952,.952]:
					var shutter := Vector3(side*BAY+x,3.59,.105)
					k.box(face,shutter,Vector3(.421,1.61,.084),style[1])
					for y in [-.526,.526]:
						k.box(face,shutter+Vector3(0,y,.051),Vector3(.456,.103,.065),style[2])
					k.box(face,shutter+Vector3(0,0,.051),Vector3(.043,1.59,.023),SHINGLES)
				for h in [1.3,3.5]:
					k.box(face,Vector3(3.55*side,h,.096),Vector3(.124,1.94,.08),PLANKS)
			_rail(k,face,0.,1.91,PLANKS)
			# A pair of terracotta chimney pots are visible over the warm roof.
			var spot: Vector2 = style[4]
			for x in [-.185,.185]:
				var p := Vector3(spot.x+x,WALL.y+float(style[3])+.578,spot.y)
				k.cyl(root,p,.135,.145,.395,SHINGLES,7)
				k.cyl(root,p+Vector3.UP*.18,.175,.175,.104,COPPER,7)
		SLATE:
			_rail(k,face,0.,6.55,style[1])
			for x in [-BAY,BAY]:
				k.box(face,Vector3(x,2.87,.547),Vector3(1.28,.263,.213),PLANKS)
				k.box(face,Vector3(x,3.,.547),Vector3(1.35,.061,.24),COPPER)
				for i in 5:
					var p := Vector3(x+(i-2)*.235,3.084+.042*(i%2),.548)
					k.box(face,p,Vector3(.27,.19,.24),IVY[i%4]).rotation.z=i*.35
					k.box(face,p+Vector3(0,.11,.062),Vector3.ONE*.171,FLOWERS[i%3]).rotation.z=PI*.25
			_vines(k,face,Vector3(-3.42,4.46,.142),6)
		GARDEN:
			for x in [-BAY,BAY]:
				for i in 7:
					var shade: Color = BUTTER if i%2 else style[1]
					var start := Vector3(x+(i-3)*.278,2.23,.326)
					k.box(face,start,Vector3(.281,.061,.731),shade).rotation.x=.416
					k.box(face,start+Vector3(0,-.234,.328),Vector3(.281,.183,.067),shade)
			for side in [-1,1]:
				var start := Vector3(side*1.18,3.57,.154)
				k.box(face,start,Vector3(.226,1.98,.114),style[1])
				for y in [-.674,0,.674]:
					k.box(face,start+Vector3(0,y,.077),Vector3(.174,.174,.06),k.GOLD).rotation.z=PI*.25
			_vines(k,face,Vector3(3.44,4.54,.2),9)

func _rail(k, face: Node3D, x: float, width: float, paint: Color) -> void:
	# A shallow upper rail leaves the whole footpath and lantern free.
	var floor_at := Vector3(x,2.671,.279)
	k.box(face,floor_at,Vector3(width+.16,.108,.642),TIMBER)
	k.box(face,floor_at+Vector3(0,.645,.273),Vector3(width+.112,.095,.116),COPPER)
	var posts := ceili(width/.28)
	for i in posts+1:
		var post := floor_at+Vector3((float(i)/posts-.5)*width,.322,.266)
		k.box(face,post,Vector3(.067,.59,.083),paint)
		if i==0 or i==posts:
			k.box(face,post+Vector3.UP*.418,Vector3.ONE*.127,k.GOLD).rotation.z=PI*.25
	for side in [-1,1]:
		k.box(face,floor_at+Vector3(side*width*.5,.645,-.032),Vector3(.079,.092,.602),TIMBER)

func _vines(k, face: Node3D, start: Vector3, drop: int) -> void:
	# Small faceted clusters are merged into the same opaque mesh as the wall.
	for strand in [0,1]:
		for i in drop-3*strand:
			var point := start+Vector3(-signf(start.x)*(.312*strand+.081*sin(i*1.7)),i*-.244,.058*cos(i))
			var size: float = 1.-.35*i/drop
			var leaf: MeshInstance3D = k.cyl(face,point,.034,.24,.386,IVY[(i+strand)%IVY.size()],5)
			leaf.scale = Vector3(size,size,.61*size)
			leaf.rotation = Vector3(-.33,.11,.72*sin(i*2.63+strand))
			if i%3==strand:
				k.star(face,point+Vector3(.028,.058,.158),.107,FLOWERS[(i+strand+1)%3],5)

func _back(k, root: Node3D, variant: int, style: Array) -> void:
	var wall := k.group(root,"Kitchen",Vector3.FORWARD*HALF_THICK) as Node3D
	wall.rotation.y = PI
	# The common back wall has a kitchen trellis, never a false entrance.
	for i in [-1,0,1]:
		k.box(wall,Vector3(.63*i,1.424,.061),Vector3(.066,1.856,.072),PLANKS)
	for i in 4:
		k.box(wall,Vector3(0,.739+i*.483,.081),Vector3(1.602,.061,.052),COPPER)
	_vines(k,wall,Vector3(-.492 if variant==BRICK else .525,2.326,.153),7)
	for i in [-1,1]:
		k.box(wall,Vector3(i*1.124,3.553,.096),Vector3(.17,1.98,.08),style[1])
