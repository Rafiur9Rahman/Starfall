extends RefCounted
## Field ledger. Trees are authored once into the terrain bake. All four
## travellers share the lightweight trunk shapes. Crowns, flowers and scree
## use the existing local streamer, including when other players are far away.
const K := preload("res://room_3d/kingdom.gd")
const Road := K.Road
const Kit := preload("res://room_3d/kit.gd")
const Sites := preload("res://room_3d/wild_sites.gd")
const Foliage := preload("res://room_3d/tree_foliage.gd")
const Groves := preload("res://room_3d/town_scenery.gd")
const Yard := preload("res://room_3d/training_yard.gd")
const SEED := 720681
const STYLE := 1
const CELL := 96.
const PITCH := 10
const CABIN_MARGIN := 60.
const PLANTED_END := -845.
const MIN_MEADOW := -135.
const SHAPE_RADII := [.46,.69,.92,1.22,1.68,2.18]
const WOOD := [Color("164a48"),Color("1a7362"),Color("37a667"),Color("87c849")]
const BLOOM := [Color("4d2d67"),Color("904881"),Color("d6669f"),Color("ffada9")]
const COPPER := [Color("782c35"),Color("ac4232"),Color("d47a31"),Color("ffc453")]
const FIR := [Color("19374e"),Color("284c64"),Color("376779"),Color("77a7bb"),Color("e0efed")]
const GRANITE := [Color("4b455d"),Color("75667a"),Color("9c8090"),Color("b89e9c")]
const MOSS := [Color("314144"),Color("42585a"),Color("57775c"),Color("83a252")]
const HEATH := [Color("48663a"),Color("81a745"),Color("ffcc52")]
const IRIS := [Color("295d54"),Color("629849"),Color("9b91fb")]
enum Kind {PINE,ELM,RED,CHERRY,ICE,ROCK,LICHEN,GOLD,INDIGO}
var _bodies := {}
var _shapes := {}
var _ledger := []
var _rng := RandomNumberGenerator.new()
var _density := FastNoiseLite.new()
var _plan:Road

func plant(heights:Image, paving:Image) -> Array:
	_rng.seed = SEED
	_density.seed = SEED
	_density.frequency = .014
	_density.fractal_octaves = 2
	_plan = Road.new()
	for i in Kind.size():
		_ledger.append(PackedVector4Array())
	var end := K.EXTENT.end-Vector2.ONE*15.
	for x in range(int(K.EXTENT.position.x+15),int(end.x),PITCH):
		for z in range(int(K.EXTENT.position.y+15),int(end.y),PITCH):
			var p := Vector2(x,z)+Vector2(_rng.randf(),_rng.randf())*(PITCH-2.)
			if K.outer(p):
				_country(p,heights,paving)
			elif p.y<MIN_MEADOW and p.y>PLANTED_END:
				_north(p)
	# A blue wash on the banks of the hollow, with breaks in the flowers.
	for i in 170:
		var p := Vector2(78,-596)+Vector2.from_angle(_rng.randf()*TAU)*_rng.randf_range(9.,48.)
		if _lane_gap(p)>1.1 and _density.get_noise_2dv(p*4.)<.21:
			_add(Kind.INDIGO,p,Road.height(p.y),_rng.randf_range(.75,1.54))
	return _ledger

func _add(style:int,p:Vector2,y:float,size:float) -> void:
	_ledger[style].append(Vector4(p.x,y,p.y,size))

func _lane_gap(p:Vector2) -> float:
	var gap := INF
	for n in _plan.paths.size():
		var path := _plan.paths[n]
		for i in range(1,path.size()):
			var near := Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i])
			gap = minf(gap,p.distance_to(near)-Road.WIDTHS[n])
	return gap

func _north(p:Vector2) -> void:
	if Road.VILLAGE_PLOTS.has_point(p):
		return
	if not Road.LAND.grow(-10.).has_point(p) or Yard.LIMIT.grow(15.).has_point(p) or Sites.reserved(p):
		return
	if p.distance_to(Road.POOL)<23. or absf(p.y-Road.GATE.y)<11.:
		return
	for target in ["Pine Rest","Bluebell Hollow","Beacon Rise"]:
		if p.distance_to(Road.PINS[target])<22.:
			return
	var gap := _lane_gap(p)
	if gap<6.8:
		return
	var roll := _density.get_noise_2dv(p)+_rng.randf_range(-.41,.41)
	var weight := -.22 if p.y<-378. and p.y>-519. else .03
	if roll>weight:
		var type := Kind.PINE
		if p.y<-518. and p.y>-659.:
			type = Kind.CHERRY if roll>.22 else Kind.ELM
		elif p.y<-689.:
			type = Kind.RED if roll<.44 else Kind.ELM
		elif p.y>-360.:
			type = Kind.ELM if roll<.47 else Kind.PINE
		_add(type,p,Road.height(p.y),_rng.randf_range(.86,1.85))
	elif roll>weight-.18:
		_add(Kind.LICHEN,p,Road.height(p.y),_rng.randf_range(.69,1.64))
	elif roll<-.47:
		_add(Kind.GOLD,p,Road.height(p.y),_rng.randf_range(.75,1.54))

func _country(p:Vector2,heights:Image,paving:Image) -> void:
	if K.CAPITAL.grow(7.).has_point(p) or Road.LAND.grow(5.).has_point(p):
		return
	var gap := K.MASK_OFFSET-paving.get_pixelv(Vector2i((p-K.EXTENT.position).round())).r*K.MASK_SPAN
	var trail := paving.get_pixelv(Vector2i((p-K.EXTENT.position).round())).g
	if gap<5.8 or trail>.23:
		return
	for site in range(Sites.VALLEY_COUNT,Sites.COUNT):
		if Sites.BOUNDS[site].grow(Sites.TREE_CLEARANCE).has_point(p) or p.distance_squared_to(Sites.SIGNS[site])<24.:
			return
	for site:Vector2 in K.PLACES.values():
		if site.distance_squared_to(p)<CABIN_MARGIN*CABIN_MARGIN:
			return
	var y := K.sample(heights,p)
	if y<.48:
		return
	var roll := _density.get_noise_2dv(p)+_rng.randf_range(-.32,.32)
	var scale := _rng.randf_range(.83,1.93)
	var woods := p.x<-255. and p.y>-900.
	var upland := p.y<-1230. or y>65.
	var fire := p.x<-484. and p.y<-892.
	var threshold := -.28 if woods else .12
	if roll>threshold:
		var kind := Kind.ELM
		if upland:
			kind = Kind.ICE
		elif fire:
			kind = Kind.RED if roll<.38 else Kind.PINE
		elif woods:
			kind = Kind.PINE if roll>.34 else Kind.ELM
			scale *= 1.22
		elif p.x>491.:
			kind = Kind.CHERRY if p.y>-502. else Kind.RED
		elif p.y<-626.:
			kind = Kind.PINE
		_add(kind,p,y,scale)
	elif roll>threshold-.14 or (upland and roll>-.5):
		_add(Kind.LICHEN if woods else Kind.ROCK,p,y,scale*(1.3 if upland else .88))
	elif not upland and roll<-.31:
		_add(Kind.GOLD if p.x<0. else Kind.INDIGO,p,y,scale*.88)

func build(town,routes) -> void:
	var ledger:Array = K.relief().get_meta(&"stands")
	assert(ledger.size()==Kind.size())
	for style in ledger.size():
		var model:Node3D = town.kit.group(town,"Rural grove")
		_model(town.kit,model,style)
		var group := []
		for tree:Vector4 in ledger[style]:
			var p := Vector3(tree.x,tree.y,tree.z)
			if town.watch.reserve_tree(p):
				continue
			var frame := Basis(Vector3.UP,fposmod(p.x+p.z,TAU)).scaled(Vector3.ONE*tree.w)
			group.append(Transform3D(frame,p-Vector3.UP*.07))
			var rock := style==Kind.ROCK or style==Kind.LICHEN
			if style<Kind.GOLD:
				var radius := (1.14 if rock else Groves.TREE_RADIUS)*tree.w
				if K.outer(Vector2(p.x,p.z)):
					_solid(town,p,radius,rock,routes)
				else:
					town._block(town,Vector3(radius*2.,(1.6 if rock else 3.74)*tree.w,radius*2.),true).position = p
					if not rock:
						town.sight.crown(town,p+Vector3.UP*3.7*tree.w,tree.w*1.97)
		town.stream.prepare(town.kit,model,group)
	# Publish only after filling each body. Avoid rebuilding the physics
	# broad phase on every addition.
	for body:StaticBody3D in _bodies.values():
		town.add_child(body)
	_bodies.clear()

func _solid(town,p:Vector3,r:float,rock:bool,routes) -> void:
	var key := Vector2i((Vector2(p.x,p.z)/CELL).floor())
	if not _bodies.has(key):
		var node := StaticBody3D.new()
		node.collision_layer = town.STREET|town.sight.SHELL
		node.collision_mask = 0
		_bodies[key] = node
	var body:StaticBody3D = _bodies[key]
	var index := 0
	while index<SHAPE_RADII.size()-1 and r>(SHAPE_RADII[index]+SHAPE_RADII[index+1])*.5:
		index += 1
	var type := index*2+int(rock)
	if not _shapes.has(type):
		var shape := CylinderShape3D.new()
		shape.radius = SHAPE_RADII[index]
		shape.height = 1.48*shape.radius+.54 if rock else 5.1*shape.radius+1.4
		_shapes[type] = shape
	var form:CylinderShape3D = _shapes[type]
	routes.reserve_tree(Vector2(p.x,p.z),form.radius)
	var owner := body.create_shape_owner(body)
	body.shape_owner_set_transform(owner,Transform3D(Basis.IDENTITY,p+Vector3.UP*(form.height*.5-.45)))
	body.shape_owner_add_shape(owner,form)

func _model(k:Kit,root:Node3D,style:int) -> void:
	if style==Kind.PINE:
		var tree := Foliage.new()
		tree.pine()
		tree.plant(k,root)
	elif style<Kind.ICE:
		var tree := Foliage.new()
		tree.trunk(Groves.TREE_RADIUS,3.87,Vector3(.13,0,.08))
		tree.broadleaf([WOOD,COPPER,BLOOM][style-1],1.79,Groves.GROVE_SPREAD,Groves.GROVE_HEIGHT,.64)
		tree.ground(Groves.TREE_RADIUS,Color("eaa659"))
		tree.plant(k,root)
	elif style==Kind.ICE:
		k.cyl(root,Vector3.UP*2.1,.45,.20,5.6,Color("473843"),8)
		for i in 4:
			var radius := 2.55-.42*i
			var y := 2.68+i*1.44
			k.cyl(root,Vector3.UP*y,radius,.07,2.95,FIR[i],8)
			k.cyl(root,Vector3.UP*(y+.4),radius*.87,.02,2.64,FIR[4],8)
	elif style==Kind.ROCK or style==Kind.LICHEN:
		var paint := MOSS if style==Kind.LICHEN else GRANITE
		for i in 3:
			var p := Vector3(.56*i-.59,.12+i*.16,cos(float(i)*3.)*.37)
			var h := .78 if i!=1 else 1.11
			k.ball(root,p,Vector3(.96,h,.85),paint[i],6).rotation.z = .24-i*.18
		k.ball(root,Vector3(.23,1.21,-.28),Vector3(.62,.32,.53),paint[-1],6)
	else:
		var tint := HEATH if style==Kind.GOLD else IRIS
		for i in 6:
			var side := Vector3(sin(i*2.4),0,cos(i*2.4))*float(i)*.23
			k.ball(root,side,Vector3(.51,.34,.42),tint[i%2],5)
			k.ball(root,side+Vector3.UP*(.35+i*.035),Vector3(.175,.145,.16),tint[2],5)
