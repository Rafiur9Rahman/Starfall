extends Node3D
## Outdoor geometry uses its own collision layer and the shop's metre scale.
const Passage := preload("res://room_3d/passage.gd")
const Frontage := preload("res://room_3d/frontage.gd")
const Props := preload("res://room_3d/plaza_props.gd")
const Resident := preload("res://room_3d/resident.gd")
const Pedestrian := preload("res://room_3d/pedestrian.gd")
const Story := preload("res://room_3d/market_story.gd")
const SERIF := preload("res://data/theme/shop_serif.tres")
const STREET := 4
const STREET_PLAYER := 8
const TALK_CLEARANCE := 5.5
const STRAND_HEIGHT := 7.25
const LABEL_MIN_DEPTH := 3.6
const LABEL_REAR_LIMIT := .50
const NEARBY_LABEL_RANGE := 7.0
const OBJECTIVE_LABEL_RANGE := 18.0
const OUTSIDE := Vector3(0,0,-2.60)
const DOOR := Passage.OUTSIDE
const MARA := Vector3(8,0,-4.14)
const TOMA := Vector3(24,0,-4.12)
const BOARD := Vector3(14,0,-4.5)
const STALL := Vector3(11,0,4.1)
const SQUARE := Vector3(22,0,2.5)
const TALK_RADIUS := 2.08
const WEST := -20.0
const EAST := 36.0
const RAIL := 16.0
const WALL := Vector3(Frontage.WIDTH,7.7,Frontage.DEPTH)
const BENCH := Vector3(2.3,1.14,.8)
const TRIM := .24
const SILL_DEPTH := .46
const SILL_WIDTH := 2.32
const COUNTER := Vector3(3.4,3.12,1.8)
const LANTERN_Y := 2.88
const SKYLINE_DISTANCE := 45.0
const QUAY_DISTANCE := 33.0
const FAR_BANK := 30.0
const WATER_LEVEL := -.58
const BENCH_APPROACH_Z := .46
const SIGN := Vector3(0,3.08,3.53)
const SHOP_NAMES := {"oracle":"ORACLE  INC.", "bakery":"HONEY  LOAF", "scribe":"INK  &  QUILL", "inn":"THE  STARLING"}
const MARKERS := {"door":DOOR,"mara":MARA,"toma":TOMA,"board":BOARD,"stall":STALL}
const PROMPTS := {"mara":"Talk to Mara","toma":"Talk to Toma","board":"Read market notices","stall":"Visit the bread stall"}
const WAYPOINTS := [
	[Vector3(-16,0,-1.7),Vector3(9,0,-1.7)],
	[Vector3(18,0,0),Vector3(18,0,7),Vector3(26,0,7),Vector3(26,0,0)],
	[Vector3(29,0,-2.45),Vector3(13.2,0,-2.45)],
	[Vector3(11,0,13.3),Vector3(31,0,13.3)],
	[Vector3(7,0,.65),Vector3(-10,0,.65)],
	[Vector3(-14,0,14.2),Vector3(-1,0,14.2),Vector3(-1,0,5.5),Vector3(-1,0,14.2)]
]
const Kit := preload("res://room_3d/kit.gd")
var kit: Kit
var light
var facades := Frontage.new()
var props := Props.new()
var sky := Environment.new()
var signs := {}
var speakers := {}
var benches: Array[Node3D] = []
var skiffs: Array[Node3D] = []
var tide := 0.0
var walkers: Array[Pedestrian] = []
var bakery_open: Node3D
var bakery_closed: Node3D
var target := ""
var chatting := ""
var player: CharacterBody3D

func build(room) -> void:
	kit = room.kit
	light = room.light
	player = room.actor
	_lighting()
	_landscape()
	_houses()
	_market()
	_people(room.FOOT_RADIUS)

func _lighting() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://room_3d/dusk.gdshader")
	sky.sky = Sky.new()
	sky.sky.sky_material = material
	sky.background_mode = Environment.BG_SKY
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("c0c2fe")
	sky.ambient_light_energy = .49
	sky.fog_enabled = true
	sky.fog_light_color = Color("9273ba")
	sky.fog_density = .003
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48,37,0)
	key.light_color = Color("ffdccc")
	key.light_energy = .53
	key.shadow_enabled = true
	key.shadow_opacity = .74
	key.directional_shadow_max_distance = 42
	key.shadow_normal_bias = .59
	add_child(key)

func _pool(at: Vector3, color: Color, energy: float, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.15
	lamp.light_specular = .45
	add_child(lamp)

func _plane(at: Vector3, size: Vector2, material: Material) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var piece := MeshInstance3D.new()
	piece.mesh = plane
	piece.position = at
	piece.material_override = material
	add_child(piece)

func _block(root: Node3D, size: Vector3, round_base := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = STREET
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	if round_base:
		var drum := CylinderShape3D.new()
		drum.height = size.y
		drum.radius = size.x*.5
		shape.shape = drum
	else:
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
	shape.position.y = size.y*.5
	body.add_child(shape)
	root.add_child(body)
	return body

func _landscape() -> void:
	var paving := ShaderMaterial.new()
	paving.shader = preload("res://room_3d/cobbles.gdshader")
	paving.set_shader_parameter("square", Vector2(SQUARE.x,SQUARE.z))
	# Compatibility renderer selects a few lights per mesh. Tile the street
	# so the closest shop windows light each patch of stone.
	for x in range(-30,49,6):
		for z in range(-11,14,6):
			_plane(Vector3(x,0,z),Vector2(6,6),paving)
	var water := ShaderMaterial.new()
	water.shader = preload("res://room_3d/river.gdshader")
	water.set_shader_parameter("flow",0.0 if Settings.reduced_motion else 1.0)
	_plane(Vector3(8,WATER_LEVEL,32.5),Vector2(140,33),water)
	var quay := kit.group(self,"Embankment")
	var brick := Color("594358")
	var cap := Color("aa7c71")
	kit.box(quay,Vector3(8,-.52,15.8),Vector3(63,1,.48),brick)
	for i in range(-8,19):
		var x := float(i*2)
		kit.box(quay,Vector3(x,.52,RAIL),Vector3(.35,1.04,.35),brick,.025)
		kit.box(quay,Vector3(x,1.05,RAIL),Vector3(.45,.12,.45),cap,.03)
		if i == 18:
			continue
		for h in [.24,.9]:
			kit.box(quay,Vector3(x+1,h,RAIL),Vector3(1.8,.12,.15),kit.BRASS)
		for dx in [.5,1,1.5]:
			kit.box(quay,Vector3(x+dx,.57,RAIL),Vector3(.056,.62,.056),kit.DARK)
	kit.batch(quay)
	# Backstops close the narrow architectural seams and the river edge.
	_block(kit.group(self,"Rail boundary",Vector3(8,0,RAIL)),Vector3(57,2,.34))
	for x in [WEST-.1,EAST+.1]:
		_block(kit.group(self,"Street end",Vector3(x,0,5)),Vector3(.24,2,23))
	_skyline()
	_quayside()

func _quayside() -> void:
	var bank := kit.group(self,"Opposite quay",Vector3(8,0,FAR_BANK))
	kit.box(bank,Vector3.ZERO,Vector3(105,2.25,10),Color("51435c"))
	kit.box(bank,Vector3(0,1.12,-5),Vector3(105,.25,.49),Color("ae766a"),.04)
	for i in range(-6,7):
		var x := float(i*8)
		kit.box(bank,Vector3(x,0,-5),Vector3(.78,2.73,.67),Color("725065"),.08)
		var post := kit.group(bank,"Lamp",Vector3(x,1.3,-5))
		props.lamp(kit,post)
		light._halo(post,Vector3.UP*LANTERN_Y,3,Color("ffb76e"))
		if i%2==0:
			var tree := kit.group(bank,"Willow",Vector3(x+4,1.12,-4))
			props.tree(kit,tree,i+6)
	kit.batch(bank)
	for x in [-11.,3.,21.,31.]:
		var boat := kit.group(self,"River taxi",Vector3(x,WATER_LEVEL,19+sin(x)))
		skiffs.append(boat)
		boat.rotation.y = sin(x)*.35
		var hull := kit.cyl(boat,Vector3(0,.18,0),1.0,.71,.54,kit.DARK,10)
		hull.scale = Vector3(2.56,1,.91)
		kit.cyl(boat,Vector3(0,.45,0),1.,1.,.095,kit.BRASS,10).scale = hull.scale
		kit.cyl(boat,Vector3(0,.498,0),.92,.92,.04,kit.WOOD,10).scale = hull.scale
		for side in [-1,1]:
			kit.box(boat,Vector3(side*.87,.62,0),Vector3(.44,.24,1.35),kit.WINE,.052)
			for sign_z in [-1,1]:
				kit.cyl(boat,Vector3(side*1.14,1.11,sign_z*.56),.04,.06,1.31,kit.BRASS)
		var fabric := Color("824188") if x>10 else Color("197879")
		for stripe in range(-3,4):
			kit.box(boat,Vector3(stripe*.4,1.76,0),Vector3(.40,.18,1.67),
				kit.CREAM if stripe%2 else fabric,.046)
		kit.cyl(boat,Vector3(2,1.08,0),.037,.05,1.37,kit.WOOD)
		kit.cyl(boat,Vector3(2,1.9,0),.18,.18,.4,kit.mat(Color("ffb657"),0,1.2))
		kit.cyl(boat,Vector3(2,2.16,0),.04,.24,.16,kit.DARK)
		light._halo(boat,Vector3(2,1.9,0),1.5,Color("ffbc63"))
		kit.batch(boat)

func _skyline() -> void:
	# Distant silhouettes across the water and beyond the market roofs.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1793
	var lantern = kit.mat(Color("ffbc65"),0,1.2)
	for side in 4:
		var distant := kit.group(self,"Distant spires",Vector3(8,0,5))
		distant.rotation.y = side*PI*.5
		for i in range(-10,11):
			var x := float(i)*4.8
			# Keep the side skyline beyond the camera even at the limits of
			# the promenade. The far bank of the river can be much closer.
			var z := (QUAY_DISTANCE if side%2==0 else SKYLINE_DISTANCE)+rng.randf_range(0.,5.)
			var h := rng.randf_range(4.4,10.0)
			var shade := Color("3a305a") if i%2 else Color("514069")
			kit.box(distant,Vector3(x,h*.5-1,z),Vector3(4.68,h+2,5),shade)
			kit.cyl(distant,Vector3(x,h+1.63,z),.02,3.58,3.28,Color("252449"),4).rotation.y = PI*.25
			kit.box(distant,Vector3(x,h-.09,z),Vector3(4.83,.22,5.24),Color("271d40"))
			for level in range(1,int(h/2)):
				kit.box(distant,Vector3(x,h-level*1.85,z),Vector3(4.72,.15,5.1),Color("2f2149"))
			for j in 4:
				for col in [-1.3,0.0,1.3]:
					if rng.randf()>.42:
						kit.box(distant,Vector3(x+col,h-1.1-j*1.8,z-2.51),Vector3(.5,.78,.1),lantern)
		kit.batch(distant)

func _house(at: Vector3, angle: float, kind: String, variant: int) -> void:
	var house := kit.group(self,kind.capitalize(),at)
	house.rotation.y = angle
	facades.build(kit,house,kind,variant)
	kit.batch(house)
	# Low trim wraps the walls. Only the projecting shelves need extra
	# depth. Upper storeys and overhanging canvas affect the camera only.
	var shell := WALL+Vector3(TRIM*2,0,TRIM*2)
	if kind=="oracle":
		var width := shell.x*.5-Passage.JAMB
		for side in [-1,1]:
			var wing := _block(house,Vector3(width,shell.y,shell.z))
			wing.position.x = side*(Passage.JAMB+width*.5)
	else:
		_block(house,shell)
	for side in [-1,1]:
		var x := float(side)*Frontage.BAY
		var sill := _block(house,Vector3(SILL_WIDTH,1.6,SILL_DEPTH))
		sill.position = Vector3(x,0,(WALL.z+SILL_DEPTH)*.5)
	if SHOP_NAMES.has(kind):
		_text(house, SHOP_NAMES[kind], SIGN, .0056, false)
		_pool(house.to_global(Vector3(0,2.5,4.18)),Color("ffb466"),1.8,4.9)

func _houses() -> void:
	var row := ["home","home","oracle","bakery","home","scribe","home"]
	for i in row.size():
		_house(Vector3(-16+i*8,0,DOOR.z-WALL.z*.5),0,row[i],i)
	for i in 3:
		_house(Vector3(WEST-3,0,-2+i*8),PI*.5,"home",i+3)
		_house(Vector3(EAST+3,0,-2+i*8),-PI*.5,"home",i)
	_house(Vector3(-15,0,8),PI,"home",2)
	_house(Vector3(-7,0,8),PI,"home",4)
	_house(Vector3(5.5,0,8),PI,"inn",3)

func _text(parent: Node3D, words: String, at: Vector3, scale_m: float, floats: bool) -> Label3D:
	var tag := Label3D.new()
	tag.position = at
	tag.text = words
	tag.font = SERIF
	tag.font_size = 48
	tag.pixel_size = scale_m
	tag.double_sided = floats
	tag.outline_size = 10 if floats else 4
	tag.modulate = Color("fff1c6")
	tag.outline_modulate = Color("211127")
	if floats:
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(tag)
	return tag

func _market() -> void:
	var jet := kit.group(self,"Celestial fountain",SQUARE)
	props.fountain(kit,jet)
	kit.batch(jet)
	_block(jet,Vector3(4.3,.7,4.3),true)
	_pool(SQUARE+Vector3.UP*2.6,Color("67eaff"),2.5,4.9)
	for data in [[Vector3(-10,0,3.3),"flowers",PI],[Vector3(-14,0,-4),"fruit",0.0],
			[Vector3(31,0,4),"fruit",-PI*.5],[Vector3(30,0,9),"flowers",-PI*.5]]:
		var stall := kit.group(self,"Stall",data[0])
		stall.rotation.y = data[2]
		props.stall(kit,stall,data[1])
		kit.batch(stall)
		_block(stall,COUNTER)
	var bakery := kit.group(self,"The Honey Loaf",STALL)
	bakery.rotation.y = PI
	bakery_open = kit.group(bakery,"Fresh rolls")
	bakery_closed = kit.group(bakery,"Shuttered")
	props.stall(kit,bakery_open,"bread")
	props.stall(kit,bakery_closed,"closed")
	kit.batch(bakery_open)
	kit.batch(bakery_closed)
	_block(bakery,COUNTER)
	_notice_board()
	for xz in [Vector2(-18,2),Vector2(-12,-4.7),Vector2(-4,12.6),Vector2(4,12.6),
			Vector2(12,11.1),Vector2(16,7.6),Vector2(28,10),Vector2(33,-3.6),Vector2(33,13.2),
			Vector2(18,-4.5),Vector2(-17,13.4)]:
		var tree := kit.group(self,"Planter",Vector3(xz.x,0,xz.y))
		props.tree(kit,tree,int(absf(xz.x+xz.y)))
		kit.batch(tree)
		_block(tree,Vector3(1.36,1.6,1.36),true)
		light._shade(tree,Vector3.ZERO,Vector2(3.2,3.2),.64)
	for xz in [Vector2(22,10.8), Vector2(8,12.1),Vector2(-10,12.1),Vector2(30,-4.9)]:
		var bench := kit.group(self,"Quay bench",Vector3(xz.x,0,xz.y))
		props.bench(kit,bench)
		kit.batch(bench)
		_block(bench,BENCH)
		benches.append(bench)
	for xz in [Vector2(-18,-2.8),Vector2(-9,-3),Vector2(-3,3),Vector2(3.8,-4.78),
			Vector2(10,1.95),Vector2(16,-3.7),Vector2(16,6),Vector2(28,-3.6),Vector2(28,6),
			Vector2(-15,15.67),Vector2(0,15.67),Vector2(15,15.67),Vector2(30,15.67)]:
		var lamp := kit.group(self,"Gaslight",Vector3(xz.x,0,xz.y))
		props.lamp(kit,lamp)
		kit.batch(lamp)
		_block(lamp,Vector3(.46,3,.46),true)
		var centre := Vector3.UP*LANTERN_Y
		light._halo(lamp,centre,2.45,Color("ffb451"))
		_pool(lamp.position+centre,Color("ffa84f"),2.8,5.75)
	_strands()

func _notice_board() -> void:
	var board := kit.group(self,"Town notices",BOARD)
	for x in [-.92,.92]:
		kit.box(board,Vector3(x,1,0),Vector3(.135,2,.16),kit.WOOD,.02)
		kit.cyl(board,Vector3(x,2.12,0),0,.165,.29,kit.GOLD)
	kit.box(board,Vector3(0,1.27,0),Vector3(2.1,1.36,.18),kit.DARK,.04)
	kit.box(board,Vector3(0,1.25,.09),Vector3(1.84,1.12,.04),kit.WOOD)
	for i in 4:
		var pin := Vector3((i-1.5)*.435,1.29+i%2*.12,.13+i*.004)
		kit.box(board,pin,Vector3(.36,.51,.02),kit.CREAM).rotation.z = -.15+i*.105
		kit.ball(board,pin+Vector3(0,.188,.03),Vector3(.048,.048,.025),kit.WINE)
		for h in [.06,-.04,-.14]:
			kit.box(board,pin+Vector3(0,h,.015),Vector3(.25,.017,.012),kit.BRASS)
	kit.box(board,Vector3(0,2.02,0),Vector3(2.36,.16,.46),kit.WINE,.05)
	kit.batch(board)
	_block(board,Vector3(2.12,2.1,.28))

func _strands() -> void:
	var garland := kit.group(self,"Lantern strings")
	var colors := [Color("ffb947"),Color("ed5651"),Color("ffdd98")]
	for x: float in [-12.0,-6.0,3.5,8.7]:
		var wire := kit.group(garland,"Wire",Vector3(x,0,0))
		# Carry the string above the street camera on posts at the eaves.
		for z: float in [DOOR.z,5.0]:
			var tip := Vector3(0,STRAND_HEIGHT,z)
			kit.rod(wire,Vector3(0,Frontage.EAVES,z),tip,.045,kit.DARK,6)
			kit.ball(wire,tip,Vector3.ONE*.09,kit.BRASS,6)
		var prev := Vector3(x,STRAND_HEIGHT,-6)
		for j in range(1,13):
			var t := float(j)/12
			var pos := Vector3(x,STRAND_HEIGHT-1.16*sin(t*PI),lerpf(-6,5,t))
			kit.rod(wire,prev-Vector3.RIGHT*x,pos-Vector3.RIGHT*x,.017,kit.DARK,5)
			if j%2:
				var tint: Color = colors[(j+int(absf(x)))%3]
				var point := pos-Vector3.RIGHT*x
				kit.cyl(wire,point-Vector3.UP*.10,.05,.05,.21,kit.DARK,6)
				kit.ball(wire,point-Vector3.UP*.31,Vector3(.14,.205,.14),kit.mat(tint,0,.95),8)
				kit.cyl(wire,point-Vector3.UP*.51,.08,.08,.076,kit.BRASS,6)
			prev = pos
		kit.batch(wire)

func _person(who: String, pos: Vector3, variant: int) -> Node3D:
	var resident := Resident.new()
	add_child(resident)
	resident.position = pos
	resident.build(kit,who,variant)
	light._shade(resident,Vector3.ZERO,Vector2(.98,.72),.74)
	return resident

func _people(player_radius: float) -> void:
	for who in ["mara","toma"]:
		var npc := _person(who,MARKERS[who],0)
		_block(npc,Vector3(.61,1.6,.61),true)
		speakers[who] = npc
	for who in MARKERS:
		var height := 2.15
		match who:
			"door": height = 3.86
			"board": height = 2.5
			"stall": height = 3.5
		var mark: Vector3 = MARKERS[who]+Vector3.UP*height
		if who == "door":
			mark.z += .59
		signs[who] = _text(self,"",mark,.0065,true)
	for i in WAYPOINTS.size():
		var walker := Pedestrian.new(WAYPOINTS[i],STREET,STREET_PLAYER,player_radius)
		add_child(walker.npc)
		walker.model.build(kit,"neighbour",i)
		light._shade(walker.npc,Vector3.ZERO,Vector2(.98,.72),.74)
		walkers.append(walker)

func refresh(story) -> void:
	bakery_open.visible = story.permit == Story.OPEN
	bakery_closed.visible = not bakery_open.visible
	target = story.target()
	for who in signs:
		var label: Label3D = signs[who]
		label.text = {"door":"Home","mara":"Mara","toma":"Toma","board":"Notices","stall":"Stall 7"}[who]
		label.modulate = Color("fff1c6")
		if target == who:
			label.text = "◆  "+label.text
			label.modulate = Color("ffdb71")

func district() -> String:
	if player.position.z > 11:
		return "Riverside Walk"
	if player.position.x > 13:
		return "Central Square"
	return "Lantern Market"

func _process(delta: float) -> void:
	if not visible:
		return
	if not Settings.reduced_motion:
		tide += delta
		for boat in skiffs:
			boat.position.y = WATER_LEVEL+.052*sin(1.4*tide+boat.position.x)
			boat.rotation.z = .033*cos(1.1*tide+boat.position.x)
	for who in speakers:
		var npc: Resident = speakers[who]
		var to := player.position - npc.position
		var yaw := atan2(to.x,to.z) if to.length()<3.1 else 0.0
		npc.rotation.y = lerp_angle(npc.rotation.y,yaw,1.0-exp(-8*delta))
		npc.pose(delta,0.0,chatting == who)
	# Measure discovery from the player so zooming out keeps nearby names.
	# Suppress labels behind the player or too close to the lens.
	var camera := get_viewport().get_camera_3d()
	var forward := -camera.global_basis.z
	forward.y = 0
	forward = forward.normalized()
	for who in signs:
		var label: Label3D = signs[who]
		var offset := label.global_position-player.global_position
		offset.y = 0.0
		var reach := OBJECTIVE_LABEL_RANGE if who == target else NEARBY_LABEL_RANGE
		label.visible = (chatting.is_empty() and offset.length() <= reach
				and (who != "door" or (camera.global_position.z > DOOR.z and offset.length() > Passage.REACH))
				and forward.dot(offset) >= -LABEL_REAR_LIMIT
				and -camera.to_local(label.global_position).z > LABEL_MIN_DEPTH)

func _physics_process(delta: float) -> void:
	if not visible:
		return
	for walker in walkers:
		walker.step(delta,player)
		walker.npc.visible = chatting.is_empty() or walker.npc.position.distance_to(player.position)>TALK_CLEARANCE

func nearest() -> String:
	var result := ""
	var best := TALK_RADIUS
	for who in MARKERS:
		var dist := player.position.distance_to(MARKERS[who])
		if dist > best:
			continue
		if who=="door":
			continue
		if who=="board" and player.position.z<BOARD.z:
			continue
		if who=="stall" and player.position.z>STALL.z:
			continue
		best = dist
		result = who
	return result

