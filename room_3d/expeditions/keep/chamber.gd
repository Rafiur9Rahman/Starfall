extends RefCounted
## Starfall's dungeon masonry and settlement exhibits, isolated from adventure
## state. A handful of MultiMeshes per room instead of hundreds of arch pieces.
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const SIDES=6
const SITES=[4,2,3,6,7,5]
const PAINT=[Color("62edd3"),Color("ff985a"),Color("abed6c"),Color("f7c94c"),
	Color("9addff"),Color("ff8082"),Color("53e5ff"),Color("d2a3ff")]
const EDGE=Color("9385a0")
const FLOOR=[Color("665d79"),Color("62627d"),Color("606888"),Color("716784"),Color("646682")]
const AZURE=Color("4d5081")
const Y=Vector3.UP
var shape={}
var chunks={}
var ground: Node3D
var hot
var pale
const AIR := [Color("3d445d"), Color("72443a"), Color("335d57"), Color("62374a"),
	Color("3d5477"), Color("56354b"), Color("215269"), Color("563864")]
const DYE := [Color("51658a"), Color("985735"), Color("4e8068"), Color("835261"),
	Color("668cca"), Color("a0506a"), Color("28759a"), Color("84537c")]
const HIDE := Color("532938")
const WOOD := Color("944933")
const BARK := Color("623537")
const BRASS := Color("f5b65d")
const TIN := Color("d2c5bb")
const STEEL := Color("393552")
const SKY := Color("e6fdff")
const GREEN := Color("85b648")
const LEMON := Color("ffe775")
const BERRY := Color("e94548")
const EMBER := Color("ff7436")
const INKS := [Color("8d2f38"),Color("294775"),Color("27756b"),Color("bb7e37"),Color("6e4367")]
const CLEARANCE := 2.3
const BERTH := 1.87
const PLINTH_Y := .54
var marks:Array[Vector2] = []
var pos:Vector3
var turn:float
var axis:Basis
var light:Color
var cuts=[]
var slot:=-1

func zone(p:Vector3):
	slot=cuts.size()
	cuts.append({axis=R.flat(p).normalized(),inner=INF,top=.01,drop=0.,items=[]})

# For each sector, the line joining the eye to the nearest playable point on
# the floor bounds all sightlines to the arena. Keep the foreground below it,
# including when the camera orbits at minimum pitch. No camera or FOV changes.
static func clear_view(chamber:Node3D,eye:Vector3):
	for cell in chamber.get_meta("cutaways"):
		var d:float=eye.dot(cell.axis)
		var drop:=0.
		if d>cell.inner-1.7:
			var clearance:=maxf(0.,eye.y)*maxf(.001,cell.inner-12.60)/maxf(.02,d-12.60)
			drop=maxf(0.,cell.top+.46-clearance)*smoothstep(cell.inner-1.7,cell.inner-.1,d)
		if absf(drop-cell.drop)<.018 and (drop>0. or cell.drop==0.): continue
		cell.drop=drop
		for entry in cell.items:
			var place:Transform3D=entry[2]
			place.origin.y-=drop
			entry[0].set_instance_transform(entry[1],place)



func build(kit,stage,idx):
	ground=kit.group(stage,"Vault"+str(idx))
	cuts=[]
	slot=-1
	marks.clear()
	var site=SITES[idx]
	light=PAINT[site]
	var rng=RandomNumberGenerator.new()
	rng.seed=813+site
	hot=mineral(true)
	pale=mineral(false)
	shape.tile = kit._chamfer(Vector3(1.983,.38,1.983),.025)
	shape.paver = kit._chamfer(Vector3(1.981,.38,.973),.035)
	shape.box = BoxMesh.new()
	shape.box.size = Vector3.ONE
	shape.column = _prism(.45,.5,SIDES)
	shape.point = _prism(.5,0.,SIDES)
	shape.stem = _prism(.25,.20,7)
	shape.hat = _prism(.53,.26,9)
	shape.medal = _prism(.5,.5,4)
	shape.plinth = kit._chamfer(Vector3(1.,1.,1.),.075)
	var make=[_frost,_library,_organ,_wharf,_stage,_bastion][idx]
	var colors=DYE[site]
	# The square slab pattern gives a steady visual cue for speed and distance.
	for x in range(-7,7):
		for z in range(-7,7):
			var p=Vector3(2*x+1,-.19,2*z+1)
			if p.length()>13.99: continue
			var tint=FLOOR[rng.randi_range(0,4)].lerp(colors,.152).darkened(.11)
			_put("tile",p,Vector3.ONE,tint)
			if rng.randf()<.42:
				for k in 2:
					var at=p+Vector3(rng.randf_range(-.83,.83),.191,rng.randf_range(-.84,.84))
					_put("box",at,Vector3(.12+.13*rng.randf(),.003,.04),tint.lightened(.11),rng.randf_range(-.37,.37))
	for sign_x in [-1,1]:
		_moor(Vector2(sign_x*7.8,-13.56),-.29*sign_x,make)
		_moor(Vector2(sign_x*14.62,-3.1),-sign_x*1.36,make)
		_moor(Vector2(sign_x*9.5,12.41),PI+sign_x*.55,make)
	for i in 52:
		var a=TAU*i/52.
		var dir=R.direction(a)
		var p=dir*13.71
		zone(p)
		var tint=Color("413854").lerp(colors,.21)
		_put("plinth",p-Y*.36,Vector3(1.71,1.39,.84),tint,a)
		_put("box",p+Y*.342,Vector3(1.67,.091,.865),EDGE,a)
		if i%2==1:
			_put("column",p+Y*.522,Vector3(.39,.28,.39),BRASS,a)
			_put("column",p+Y*.725,Vector3(.325,.151,.325),WOOD,a)
			_put("point",p+Y*.961,Vector3(.263,.453,.263),Color("ffe8a0"),a,0.,true)
		else:
			for j in 3:
				var off=dir.cross(Y)*(.35*(j-1))
				var height=rng.randf_range(.14,.81)
				_put("point",p+off+Y*(.367+height*.5),Vector3(.33,height,.33),light.darkened(rng.randf_range(.17,.47)),a,rng.randf_range(-.29,.29))
	# Faceted cave walls, beyond the longest useful camera orbit.
	for i in 62:
		var a=i*TAU/62.
		var dir=R.direction(a)
		var p=dir*rng.randf_range(36.,42.)
		zone(p)
		var size=rng.randf_range(7.,10.)
		var tint=Color("1b1635").lerp(colors,rng.randf_range(.06,.32))
		_put("column",p,Vector3(size,63.,size),tint,a,rng.randf_range(-.15,.15))
		_put("point",p*.756+Y*1.81,Vector3(size*.77,32.,size*.7),tint.lightened(.038),a,.12)
		var h=rng.randf_range(2.,12.)
		_put("point",p*.794+Y*(.41+h*.42),Vector3(size*.079,h,size*.09),colors.darkened(.39),a,.265)
		_put("point",p*.7-Y*(4.+rng.randf_range(0,5)),Vector3(size*.87,10.,size*.65),tint,a,-.1)
	_commit()
	ground.set_meta("cutaways",cuts)
	return ground

static func mineral(unlit:bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .91
	if unlit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

func _prism(base:float,tip:float,n:int) -> CylinderMesh:
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = n
	cylinder.rings = 0
	cylinder.height = 1.
	cylinder.bottom_radius = base
	cylinder.top_radius = tip
	return cylinder

func _put(kind:String,at:Vector3,size:Vector3,c:Color,angle:=0.,lean:=0.,lit:=false) -> void:
	var name := kind+"+" if lit else kind
	if not chunks.has(name):
		chunks[name] = {mesh=shape[kind],moves=[],ink=[],slots=[],glow=lit}
	var basis := Basis(Vector3.UP,angle)*Basis(Vector3.BACK,lean)*Basis.from_scale(size)
	chunks[name].moves.append(Transform3D(basis,at))
	chunks[name].ink.append(c)
	chunks[name].slots.append(slot)
	if slot>=0:
		var cell=cuts[slot]
		var r:Vector3=cell.axis
		var box:AABB=shape[kind].get_aabb()
		var middle:=at+basis*box.get_center()
		var span:=box.size*.5
		cell.inner=minf(cell.inner,middle.dot(r)-span.dot(Vector3(basis.x.dot(r),basis.y.dot(r),basis.z.dot(r)).abs()))
		cell.top=maxf(cell.top,middle.y+span.dot(Vector3(basis.x.y,basis.y.y,basis.z.y).abs()))

func _commit() -> void:
	for name:String in chunks:
		var batch:Dictionary = chunks[name]
		var group := MultiMesh.new()
		group.mesh = batch.mesh
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.use_colors = true
		group.instance_count = batch.moves.size()
		for n in group.instance_count:
			group.set_instance_transform(n,batch.moves[n])
			group.set_instance_color(n,batch.ink[n])
			var id:int=batch.slots[n]
			if id>=0: cuts[id].items.append([group,n,batch.moves[n]])
		var node := MultiMeshInstance3D.new()
		node.name = "Stone_"+name
		node.multimesh = group
		node.material_override = hot if batch.glow else pale
		if batch.glow or name in ["tile","paver"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ground.add_child(node)
	chunks.clear()

func _moor(p:Vector2,angle:float,make:Callable) -> void:
	p+=p.normalized()*1.236
	marks.append(p)
	turn = angle
	axis = Basis(Vector3.UP,angle)
	pos = Vector3(p.x,PLINTH_Y,p.y)
	zone(pos)
	_add("plinth",0,-2.,0,3.64,4.,2.05,STEEL)
	_add("plinth",0,-.12,0,3.8,.26,2.18,EDGE)
	_add("box",0,-.18,1.105,3.66,.036,.025,BRASS)
	make.call()

func _add(kind:String,x:float,y:float,z:float,w:float,h:float,d:float,paint:Color,tilt:=0.,glow:=false) -> void:
	_put(kind,pos+axis*Vector3(x,y,z),Vector3(w,h,d),paint,turn,tilt,glow)

func _library() -> void:
	_add("box",0,1.519,-.51,3.54,3.04,.14,HIDE)
	for i in 4:
		_add("box",0,.13+.97*i,0,3.62,.12,1.05,WOOD)
		_add("box",0,.119+.97*i,.535,3.61,.042,.042,BRASS)
	for i in 3:
		for j in 9:
			var x := (j-4)*.34
			var h := .81-.076*((3*i+5*j)%4)
			_add("box",x,.20+i*.97+h*.5,0,.31,h,.85,INKS[(j+i)%5])
			_add("box",x,.20+i*.97+h*.75,.428,.318,.056,.036,BRASS if j!=3 else light,0.,j==3)
	for side in [-1.,1.]:
		_add("column",1.64*side,1.68,0,.32,3.33,.46,BARK)
		for i in 6:
			_add("medal",side*(1.56-.15*sin(i)),3.11-i*.35,.58,.43,.59,.34,GREEN,side*(.05 if i%2==0 else .94))
		_add("hat",side*1.59,3.35,.18,.52,.28,.55,light,0.,true)

func _organ() -> void:
	_add("plinth",0,.6,-.07,3.52,1.19,1.7,HIDE)
	for i in 9:
		var x := (i-4)*.362
		var h := 1.63+1.27*absf(x)
		_add("column",x,1.1+h*.5,-.29,.33,h,.34,BRASS)
		_add("column",x,.95+h,-.29,.364,.2,.36,WOOD)
		_add("box",x,1.78,-.11,.21,.318,.045,HIDE)
		_add("box",x,.62,.82,.214,.629,.08,EMBER,0.,true)
	for side in [-1.,1.]:
		_add("hat",side*1.25,1.28,.55,.74,.52,.7,STEEL,PI)
		for j in range(-1,2):
			_add("point",1.25*side+j*.17,1.91-absf(j)*.11,.58,.338,1.-.26*absf(j),.36,LEMON if j==0 else EMBER,-j*.21,true)

func _frost() -> void:
	for j in range(-2,3):
		var h := 1.1+.93*(2-absf(j))
		var lean := -j*.35
		var x := j*.45
		_add("column",x,h*.5,0,.727,h,.77,light.darkened(.28),lean)
		_add("point",x-sin(lean)*h*.68,.5*h+cos(lean)*h*.68,0,.727,.39*h,.77,light,lean,true)
		_add("hat",j*.65,.39,.61,.72,.78,.59,SKY)
	for arm in 6:
		var a := TAU*arm/6.
		var dx := cos(a)
		var dy := sin(a)
		_add("box",dx*.51,1.88+dy*.51,.938,1.05,.077,.065,SKY,a,true)
		for side in [-1.,1.]:
			_add("box",dx*.71+dy*.14*side,1.88+dy*.71-dx*.14*side,.938,.407,.065,.06,SKY,a-side*.68,true)

func _bastion() -> void:
	_add("box",0,.88,-.23,3.47,1.74,1.39,STEEL)
	for j in range(-2,3):
		_add("box",j*.74,1.9,-.23,.45,.48,1.39,EDGE)
		_add("box",j*.74,1.26,.49,.12,.44,.07,light,0.,true)
	for n in [-1.,1.]:
		_add("box",n*.85,2.39,.02,.082,2.77,.14,BRASS)
		_add("point",n*.85,3.92,.02,.28,.45,.24,BRASS)
		_add("box",n*1.36,3.23,.02,1.,.71,.097,BERRY)
		_add("box",n*1.22,3.23,.08,.32,.32,.045,BRASS,.785)
	_add("box",0,1.01,.62,1.06,1.06,.23,HIDE,PI*.25)
	for n in [-1,0,1]:
		_add("point",n*.29,1.23,.831,.49,.636,.32,BRASS,-n*.27)
	_add("box",0,.92,.82,1.03,.22,.23,BRASS)
	_add("box",0,.926,.956,.18,.18,.1,light,PI*.25,true)

func _wharf() -> void:
	for side in [-1.,1.]:
		_add("box",1.41*side,1.69,0,.19,3.38,.19,BARK)
		_add("box",1.41*side,3.3,0,.26,.28,.26,BRASS)
	_add("box",0,3.06,0,3.68,.24,.28,BARK)
	for j in range(-1,2):
		var y := 1.52+.53*absf(j)
		var tint := light if j else LEMON
		_add("stem",j*.94,(y+3.)*.5,0,.081,3.-y,.09,BRASS)
		_add("column",j*.94,y,0,.736,1.14,.736,tint,0.,true)
		for i in range(-2,3):
			_add("column",j*.94,y+.25*i,0,.777,.056 if absi(i)<2 else .16,.777,BARK)
		_add("box",j*.94,y-.78,0,.078,.39,.08,EMBER)

func _stage() -> void:
	_add("box",0,1.574,-.4,3.15,3.15,.16,STEEL)
	for i in 12:
		var x := (i-5.5)*.26
		_add("box",x,.39,.11,.23,.75,1.22,SKY)
		if i%7 not in [2,6]:
			_add("box",x+.13,.54,-.13,.15,.71,.83,STEEL)
		_add("column",x,2.95+absf(x)*.153,0,.335,.47,.41,HIDE)
	for side in [-1.,1.]:
		for i in 4:
			_add("column",side*(1.19+.155*i),1.69,0,.39,3.23,.36,BERRY if i%2 else HIDE,side*.061*i)
		_add("box",side*1.302,1.71,0,.71,.16,.61,BRASS)
		var y:float = 1.43+side*.21
		_add("medal",side*.449,y,0,.66,.41,.24,light,.317,true)
		_add("box",side*.449+.25,y+.5,0,.075,1.01,.1,light,0.,true)
	_add("box",.25,2.43,0,1.043,.17,.16,light,.418,true)
