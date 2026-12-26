extends RefCounted
## Stonework for the Underways. Identical stones share mesh and material,
## and a floor costs one draw per shape even on compatibility rendering.
const Kit := preload("res://room_3d/kit.gd")
const Floor := preload("res://room_3d/deep_floor.gd")
const Map := Floor.Map
const Relics := preload("res://room_3d/deep_relic.gd")
const DARK := Color("181930")
const SEA := Color("193452")
const FLOOR := [Color("665d79"),Color("62627d"),Color("606888"),Color("716784"),Color("646682")]
const WALL := Color("403b59")
const EDGE := Color("9385a0")
const DETAIL := Color("302943")
const METAL := Color("bd7547")
const GILT := Color("f1c277")
const LIME := Color("beffe4")
const AMBER := Color("ffad51")
const SIGNAL := Color("ff5360")
const COAL := Color("291f37")
const SILVER := Color("b9afbf")
const PIER := Color("485171")
const STONE := Color("343454")
const CAVE := Color("262442")
const GLOW := 1.24
const SIDES := 6
const SETBACK := 7.
const LONG := 4.0
const LAKE_Y := -3.1
const WATER := Color("193450")
const TORCH := Color("fff39f")
const BEAM := Color("663b36")
const QUIZ := Color("47314c")
const MOSS := [Color("53838a"),Color("3b5e78"),Color("569189")]
const SHADES := [Color("323651"),Color("403653"),Color("303353")]
var kit:Kit
var accent:Color
var map:Map
var paving_us := 0
var random := RandomNumberGenerator.new()
var chunks := {}
var shape := {}
var ground:Node3D
var reserved:Array[Vector2] = []
var pale:StandardMaterial3D
var hot:StandardMaterial3D

func begin(game,m:Map,parent:Node3D) -> void:
	map = m
	ground = parent
	kit = game.kit
	random.seed = m.decor
	accent = Map.PAINT[map.site]
	pale = _paint(0.)
	hot = _paint(GLOW)
	shape.tile = kit._chamfer(Vector3(1.983,.38,1.983),.052)
	shape.paver = kit._chamfer(Vector3(1.981,.38,.973),.035)
	shape.box = BoxMesh.new()
	shape.box.size = Vector3.ONE
	shape.column = _prism(.45,.5,SIDES)
	shape.point = _prism(.5,0.,SIDES)
	shape.stem = _prism(.25,.20,7)
	shape.hat = _prism(.53,.26,9)
	shape.medal = _prism(.5,.5,4)
	shape.plinth = kit._chamfer(Vector3(1.,1.,1.),.075)
	var ms := Time.get_ticks_usec()
	_deck()
	paving_us = Time.get_ticks_usec()-ms

func finish() -> void:
	var ms := Time.get_ticks_usec()
	reserved = Relics.new().dress(self,map)
	ground.set_meta("displays",reserved)
	_rail()
	_chasm()
	_commit()
	ground.set_meta("stones_us",Time.get_ticks_usec()-ms+paving_us)

func _paint(power:float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .91
	if power>0:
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
		chunks[name] = {mesh=shape[kind],moves=[],ink=[],glow=lit}
	var basis := Basis(Vector3.UP,angle)*Basis(Vector3.BACK,lean)*Basis.from_scale(size)
	chunks[name].moves.append(Transform3D(basis,at))
	chunks[name].ink.append(c)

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
		var node := MultiMeshInstance3D.new()
		node.name = "Stone_"+name
		node.multimesh = group
		node.material_override = hot if batch.glow else pale
		if batch.glow or name in ["tile","paver"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ground.add_child(node)
	chunks.clear()

func _deck() -> void:
	for cell:Vector2i in map.cells:
		var p := Vector2(cell*Map.TILE)+Vector2.ONE
		var at := Floor.plane(p,-.19)
		var corridor := absf(p.x)<5. and p.y>Map.DOOR_Z
		var edge := not map.cells.has(cell+Vector2i.LEFT) or not map.cells.has(cell+Vector2i.RIGHT)
		var tint:Color = FLOOR[random.randi_range(0,FLOOR.size()-1)]
		tint = tint.lerp(Relics.DYE[map.site],.35).lerp(accent,.055).darkened(.2 if edge else 0.)
		if corridor and absf(p.x)>2. or random.randf()<.23:
			var turn := PI*.5 if absi(cell.x+cell.y)%2==0 else 0.
			for side in [-1.,1.]:
				var offset:Vector3 = Vector3.BACK.rotated(Vector3.UP,turn)*.5*side
				_put("paver",at+offset,Vector3.ONE,tint.lightened(.025*side),turn)
		else:
			_put("tile",at,Vector3.ONE,tint)
		if corridor and absf(p.x)<2.:
			var side := signf(p.x)
			var rail := Vector3(side*1.56,.014,p.y)
			_put("box",rail,Vector3(.29,.018,2.),DETAIL)
			_put("box",rail+Vector3.UP*.014,Vector3(.055,.024,2.),METAL)
			_put("medal",rail+Vector3.UP*.025,Vector3(.23,.018,.33),GILT)
			_put("medal",rail+Vector3.UP*.039,Vector3(.10,.018,.19),accent,0,0,true)
		elif random.randf()<.32:
			# Short chips and mineral threads, clear of the route inlay.
			for j in random.randi_range(1,3):
				var d := Vector3(random.randf_range(-.8,.8),.009,random.randf_range(-.78,.78))
				_put("box",at+Vector3.UP*.19+d,Vector3(random.randf_range(.06,.29),.018,.049),tint.lightened(.145),random.randf_range(-.37,.37))
	for i in Map.GUARD:
		var wing := map.links[i]
		var start := Vector2(0,wing.get_center().y*Map.TILE)
		var dir := Vector2(signf(map.nests[i].x),0.)
		var middle := start+dir*(absf(map.bells[i].x)+2.)*.5
		for side in [-1.,1.]:
			var point := Floor.plane(middle+Vector2.DOWN*side*1.25,.021)
			var span := absf(map.bells[i].x)-2.
			_put("box",point,Vector3(span,.018,.14),DETAIL)
			_put("box",point+Vector3.UP*.01,Vector3(span,.018,.054),METAL)
			for j in range(4,int(span),4):
				var mark := Floor.plane(start+dir*j+Vector2.DOWN*side*1.25,.04)
				_put("medal",mark,Vector3(.46,.025,.24),GILT)
		for j in range(4,10,3):
			var v := Floor.plane(start+dir*j,.042)
			for side in [-1.,1.]:
				_put("box",v+Vector3.BACK*.18*side,Vector3(.58,.022,.12),accent,.85*side*dir.x,0,true)
	for i in Map.FOES:
		_sigils(map.nests[i],6.7 if i==Map.GUARD else 3.3,32 if i==Map.GUARD else 16)

func _sigils(point:Vector2,radius:float,sides:int) -> void:
	var step := TAU/sides
	for i in sides:
		var a := step*i
		var ray := Vector3(sin(a),0,cos(a))
		var v := Floor.plane(point,.024)+ray*radius
		_put("box",v,Vector3(2*radius*tan(step*.5),.035,.14),DETAIL,a)
		_put("box",v+Vector3.UP*.015,Vector3(1.96*radius*tan(step*.5),.025,.055),METAL,a)
		if i%4==0:
			_put("medal",v+Vector3.UP*.025,Vector3(.48,.03,.84),GILT,a)
			_put("medal",v+Vector3.UP*.048,Vector3(.26,.03,.47),accent,a,0,true)
		else:
			_put("box",v-ray*.22,Vector3(.085,.014,.17),GILT,a)

func _near_display(p:Vector2) -> bool:
	for mark in reserved:
		if p.distance_squared_to(mark)<Relics.CLEARANCE*Relics.CLEARANCE:
			return true
	return false

func _rail() -> void:
	for run in map.walls():
		var normal:Vector2 = run[1]
		var angle := atan2(normal.x,normal.y)
		var centre:Vector2 = run[0]+normal*.38
		var tangent := Vector2(cos(angle),-sin(angle))
		var length:float = run[2]
		_put("box",Floor.plane(centre,-1.64),Vector3(length+.74,3.48,.92),DETAIL,angle)
		_put("box",Floor.plane(centre,-.58),Vector3(length+.79,.16,.97),METAL,angle)
		var n := ceili(length/2.)
		for j in n:
			var p := centre+tangent*((float(j)+.5)/n-.5)*length
			_put("plinth",Floor.plane(p,.17),Vector3(length/n-.028,.49,.76),WALL.lightened(.05*(j%2)),angle)
			_put("plinth",Floor.plane(p,.46),Vector3(length/n-.024,.14,.82),EDGE,angle)
			if j%3==0:
				_put("box",Floor.plane(p,.56),Vector3(.58,.065,.26),GILT,angle)
				_put("box",Floor.plane(p,.6),Vector3(.36,.045,.14),accent,angle,0,true)
			var odds := random.randf()
			if _near_display(p):
				continue
			if odds<.39:
				_growth(p+normal*.45,angle,random.randf_range(.75,1.55))
			elif odds<.65:
				_mushrooms(p+normal*.20,angle)
		var count := maxi(1,roundi(length/7.))
		for j in count:
			var p := centre+tangent*((float(j)+.5)/count-.5)*length
			_post(p,angle)
			var out := p+normal*random.randf_range(3.8,8.)
			if not _near_display(out) and not map.passable(out) and not map.passable(out+normal) and not map.passable(out-normal*1.8):
				_spire(out,random.randf_range(1.15,2.7),random.randf_range(1.4,4.4))

func _post(p:Vector2,a:float) -> void:
	_put("plinth",Floor.plane(p,.46),Vector3(.93,1.23,.93),PIER,a)
	_put("plinth",Floor.plane(p,1.01),Vector3(1.,.16,1.),METAL,a)
	_put("plinth",Floor.plane(p,1.13),Vector3(.83,.14,.83),GILT,a)
	_put("column",Floor.plane(p,1.29),Vector3(.41,.32,.41),COAL,a)
	_put("column",Floor.plane(p,1.63),Vector3(.29,.44,.29),TORCH,a,0.,true)
	_put("point",Floor.plane(p,1.98),Vector3(.68,.34,.68),METAL,a)
	_put("point",Floor.plane(p,2.2),Vector3(.16,.17,.16),GILT,a)

func _growth(p:Vector2,a:float,height:float) -> void:
	var base := Floor.plane(p,.24)
	for j in range(-1,2):
		var slide := Vector3.RIGHT.rotated(Vector3.UP,a)*j*.35
		var tilt := -j*.49
		var stem := height*random.randf_range(.75,1.05)
		var tint := accent.lerp(MOSS[random.randi_range(0,2)],.32)
		var spine := (Basis(Vector3.UP,a)*Basis(Vector3.BACK,tilt))*Vector3.UP*stem
		_put("column",base+slide+spine*.5,Vector3(.49,stem,.49),tint,a,tilt)
		_put("point",base+slide+spine*1.19,Vector3(.49,stem*.39,.49),accent,a,tilt,true)

func _mushrooms(p:Vector2,a:float) -> void:
	for j in 4:
		var pos := p+Vector2.from_angle(j*1.46)*random.randf_range(.04,.29)
		var h := random.randf_range(.14,.66)
		_put("stem",Floor.plane(pos,.50+h*.5),Vector3(.16,h,.16),SILVER,a)
		_put("hat",Floor.plane(pos,.50+h),Vector3(.35+h*.16,.14,.35+h*.16),AMBER if j%3 else accent,a,0.,true)

func _spire(p:Vector2,width:float,h:float) -> void:
	var base := Floor.plane(p,LAKE_Y)
	var size := h-LAKE_Y
	var a := random.randf()*PI
	var tint:Color = SHADES[random.randi_range(0,2)]
	_put("column",base+Vector3.UP*size*.5,Vector3(width,size,width),tint,a)
	_put("point",base+Vector3.UP*size*1.16,Vector3(width,size*.34,width),tint.lightened(.045),a)

func _chasm() -> void:
	_put("box",Vector3(0,LAKE_Y,0),Vector3(Map.SPAN,.55,Map.SPAN),WATER.lerp(Relics.AIR[map.site],.35))
	for i in 78:
		var point := Vector2.from_angle(TAU*i/78.)
		point *= random.randf_range(39.,45.)/maxf(absf(point.x),absf(point.y))
		_spire(point,random.randf_range(4.,8.),random.randf_range(8.,26.))
		if i%3==0:
			_growth(point*.96,point.angle(),random.randf_range(4.,12.))
	for i in 210:
		var p := Vector2(random.randf_range(-39.,39.),random.randf_range(-39.,39.))
		if not map.passable(p):
			_put("box",Floor.plane(p,LAKE_Y+.282),Vector3(random.randf_range(.25,1.8),.024,.09),accent.darkened(.39),.26,0,true)
