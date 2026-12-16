extends Node3D
## Outdoor geometry uses its own collision layer and the shop's metre scale.
const Passage := preload("res://room_3d/passage.gd")
const Frontage := preload("res://room_3d/frontage.gd")
const Props := preload("res://room_3d/plaza_props.gd")
const Resident := preload("res://room_3d/resident.gd")
const Pedestrian := preload("res://room_3d/pedestrian.gd")
const DistrictWalk := preload("res://room_3d/district_walk.gd")
const Routines := preload("res://room_3d/routines.gd")
const RESIDENT_LABEL_HEIGHT := 2.16
# Walking order is fixed by _people(). Only the host runs routes and avoidance.
enum WalkerField { X, Z, YAW, SPEED, PERFORMING, COUNT }
const WALKER_FOLLOW_RATE := 18.0
const Layout := preload("res://room_3d/town_layout.gd")
const Ground := preload("res://room_3d/town_ground.gd")
const Districts := preload("res://room_3d/district_forms.gd")
const Harbour := preload("res://room_3d/harbour.gd")
const Gardens := preload("res://room_3d/gardens.gd")
const Fair := preload("res://room_3d/fair.gd")
const Quayside := preload("res://room_3d/quayside.gd")
const Scenery := preload("res://room_3d/town_scenery.gd")
const Stream := preload("res://room_3d/scenery_stream.gd")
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
const GARDEN_TREE := Vector2(19.15,-4.5)
const TALK_RADIUS := 2.08
const SOUTH_ROW := 10.5
const WALK_Z := Layout.RIVER_WALK
const WALL := Vector3(Frontage.WIDTH,7.7,Frontage.DEPTH)
const BENCH := Vector3(2.3,1.14,.8)
const TRIM := .24
const SILL_DEPTH := .46
const SILL_WIDTH := 2.32
const COUNTER := Vector3(3.4,3.12,1.8)
const LANTERN_Y := 2.88
const LAMP_DIAMETER := .46
const WATER_LEVEL := -.58
const TAXI_LANTERN := Vector3(2,1.9,0)
const ANIMATION_RANGE := 54.0
const LIGHT_FADE_START := 36.0
const LIGHT_FADE_LENGTH := 14.0
const TWILIGHT_FILL := .40
const SETTING_SUN := .39
const MIST_DENSITY := .0038
const SKY_HAZE := .16
const PERFORMANCE_LIGHTS := [Vector3(-9.1,2.7,71.65),Vector3(64.2,2.55,87.9)]
const PERFORMANCE_COLOUR := Color("ffdaae")
const PERFORMANCE_ENERGY := 1.65
const PERFORMANCE_RADIUS := 4.9
# One pool of light at each turn. Leave the full width of the roads free.
const PATH_LIGHTS := [
	# Windmill and orchard walk
	Vector2(-50,3.55),Vector2(-66,-2),Vector2(-79,-15.5),Vector2(-91,-8.4),
	Vector2(-110,-11.35),Vector2(-118,-23.5),Vector2(-124.4,-33.7),
	# The north fork and Artisan Row
	Vector2(12.6,-24),Vector2(6,-35.9),Vector2(49,3.45),Vector2(65,-7.7),
	Vector2(78,-2.3),Vector2(95.5,1.95),
	# Willowbank, Festival Green and the road to the harbour
	Vector2(-92,79.6),Vector2(-72,71),Vector2(-63,56),Vector2(-48,45.5),
	Vector2(-27,45.5),Vector2(-9,45.5),Vector2(9,45.5),Vector2(-30,65.6),
	Vector2(8,66.65),Vector2(18.9,59),Vector2(35,55.7),Vector2(43,71.6),
	Vector2(53,76.6),Vector2(64,75.7),Vector2(79,94.4)
]
const BENCH_APPROACH_Z := .46
const SIGN := Vector3(0,3.08,3.53)
const SHOP_NAMES := {"oracle":"ORACLE  INC.", "bakery":"HONEY  LOAF", "scribe":"INK  &  QUILL", "inn":"THE  STARLING"}
const MARKERS := {"door":DOOR,"mara":MARA,"toma":TOMA,"board":BOARD,"stall":STALL}
const PROMPTS := {"mara":"Talk to Mara","toma":"Talk to Toma","board":"Read market notices","stall":"Visit the bread stall"}
const WAYPOINTS := [
	[Vector3(-16,0,-1.7),Vector3(9,0,-1.7)],
	[Vector3(18,0,0),Vector3(18,0,7),Vector3(26,0,7),Vector3(26,0,0)],
	[Vector3(29,0,-2.45),Vector3(13.2,0,-2.45)],
	[Vector3(11,0,WALK_Z),Vector3(31,0,WALK_Z)],
	[Vector3(7,0,.65),Vector3(-10,0,.65)],
	[Vector3(-14,0,WALK_Z),Vector3(-1,0,WALK_Z),Vector3(-1,0,5.5),Vector3(-1,0,WALK_Z)]
]
const Kit := preload("res://room_3d/kit.gd")
var kit: Kit
var layout := Layout.new()
var stream := Stream.new()
# Deferred callables need their builders to live for the lifetime of the town.
var districts := Districts.new()
var harbour := Harbour.new()
var gardens := Gardens.new()
var fair := Fair.new()
var quayside := Quayside.new()
var animators := {}
var lamp_poses: Array[Transform3D] = []
var light
var facades := Frontage.new()
var props := Props.new()
var sky := Environment.new()
var signs := {}
var home_sign: Label3D
var speakers := {}
var benches: Array[Node3D] = []
var reserved_plots: Array[Rect2] = []
var skiffs: Array[Node3D] = []
var water_lights := PackedVector2Array()
var tide := 0.0
var walkers: Array[Pedestrian] = []
var party_active := false
var party_guest := false
var visitors: Array[CharacterBody3D] = []
var _walker_targets := PackedFloat32Array()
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
	var ground := Ground.new()
	ground.build(self)
	_skiffs()
	harbour.build(self)
	_houses()
	_fade_light(facades.door_spill)
	_market()
	districts.build(self)
	_crossroads()
	gardens.build(self)
	fair.build(self)
	quayside.build(self)
	_path_lights()
	_fixtures()
	ground.light_river(water_lights)
	Scenery.new().build(self)
	_people(room.FOOT_RADIUS)
	stream.warm_materials(self,sky,ground.paving,ground.river)

func _lighting() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://room_3d/dusk.gdshader")
	sky.sky = Sky.new()
	sky.sky.sky_material = material
	sky.background_mode = Environment.BG_SKY
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("b2beff")
	sky.ambient_light_energy = TWILIGHT_FILL
	sky.fog_enabled = true
	sky.fog_light_color = Color("7761b0")
	sky.fog_density = MIST_DENSITY
	sky.fog_sky_affect = SKY_HAZE
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48,37,0)
	key.light_color = Color("ffcfac")
	key.light_energy = SETTING_SUN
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
	_fade_light(lamp)
	add_child(lamp)

func _fade_light(lamp: OmniLight3D) -> void:
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = LIGHT_FADE_START
	lamp.distance_fade_length = LIGHT_FADE_LENGTH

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

func _skiffs() -> void:
	for pos: Vector2 in [Vector2(-88,27),Vector2(-60,25),Vector2(-11,31),Vector2(3,27),
			Vector2(33,29),Vector2(68,48),Vector2(104,64),Vector2(123,86)]:
		var placement := Transform3D(Basis(Vector3.UP,sin(pos.x)*.35),Vector3(pos.x,WATER_LEVEL,pos.y))
		reflect_lantern(to_global(placement*TAXI_LANTERN))
		stream.detail(pos,"River taxi",_taxi.bind(placement))

func _taxi(root: Node3D, placement: Transform3D) -> void:
	var boat := kit.group(root,"Skiff")
	boat.transform = placement
	var x := boat.position.x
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
	kit.cyl(boat,TAXI_LANTERN,.18,.18,.4,kit.mat(Color("ffb657"),0,1.2))
	kit.cyl(boat,Vector3(2,2.16,0),.04,.24,.16,kit.DARK)
	light._halo(boat,TAXI_LANTERN,1.5,Color("ffbc63"))
	kit.batch_town(boat)
	bob(boat)

func bob(boat: Node3D) -> void:
	skiffs.append(boat)
	boat.tree_exiting.connect(func(): skiffs.erase(boat),CONNECT_ONE_SHOT)

func animate_near(node: Node, at: Vector2) -> void:
	animators[node] = at
	node.tree_exiting.connect(func(): animators.erase(node),CONNECT_ONE_SHOT)

func _house(at: Vector3, angle: float, kind: String, variant: int) -> void:
	var house := kit.group(self,kind.capitalize(),at)
	house.rotation.y = angle
	facades.build(kit,house,kind,variant)
	kit.batch_town(house)
	# Low trim wraps the walls. Only the projecting shelves need extra
	# depth. Upper storeys and overhanging canvas affect the camera only.
	var shell := WALL+Vector3(TRIM*2,0,TRIM*2)
	_footprint(house,shell)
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
		var shop_sign := _text(house, SHOP_NAMES[kind], SIGN, .0056, false)
		if kind == "oracle":
			home_sign = shop_sign
		_pool(house.to_global(Vector3(0,2.5,4.18)),Color("ffb466"),1.8,4.9)

func _footprint(node: Node3D, size: Vector3) -> void:
	var span := Vector2(size.x,size.z)
	if absf(sin(node.rotation.y))>.5:
		span = Vector2(size.z,size.x)
	layout.buildings.append(Rect2(Vector2(node.position.x,node.position.z)-span*.5,span))

# Garden beds and furnished terraces need a gap in the trees without
# appearing as buildings on the map. Walkability comes from actual props.
func reserve_plot(area: Rect2) -> void:
	reserved_plots.append(area.grow(Scenery.CANOPY_CLEARANCE))

func _bench(at: Vector2, yaw := 0.0) -> void:
	var district := layout.district(at)
	var bench := kit.group(self,"%s bench %d" % [district,benches.size()+1],Vector3(at.x,0,at.y))
	bench.rotation.y = yaw
	_block(bench,BENCH)
	benches.append(bench)
	# The seat, armrests and standing area must stay clear at any rotation.
	var clearance := maxf(BENCH.x*.5,BENCH.z*.5+BENCH_APPROACH_Z)
	reserve_plot(Rect2(at,Vector2.ZERO).grow(clearance))

func _houses() -> void:
	# The gap behind the notice board opens north onto the upper gardens.
	var row := {-16:"home",-8:"home",0:"oracle",8:"bakery",24:"scribe",32:"home"}
	for x: int in row:
		_house(Vector3(x,0,DOOR.z-WALL.z*.5),0,row[x],roundi(x/Frontage.LOT_WIDTH)+2)
	_house(Vector3(-33,0,-9),0,"home",1)
	_house(Vector3(-33,0,SOUTH_ROW),PI,"home",0)
	_house(Vector3(-15,0,SOUTH_ROW),PI,"home",2)
	_house(Vector3(-7,0,SOUTH_ROW),PI,"home",4)
	_house(Vector3(6.5,0,SOUTH_ROW),PI,"inn",3)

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
	animate_near(props.fountain(kit,jet),Vector2(SQUARE.x,SQUARE.z))
	kit.batch_town(jet)
	_block(jet,Vector3(4.3,.7,4.3),true)
	_pool(SQUARE+Vector3.UP*2.6,Color("67eaff"),2.5,4.9)
	var stall_poses := {}
	for data in [[Vector3(-10,0,4.8),"flowers",PI],[Vector3(-15,0,-4),"fruit",0.0],
			[Vector3(34,0,4),"fruit",-PI*.5],[Vector3(34,0,10),"flowers",-PI*.5],
			[Vector3(-23,0,78),"flowers",PI*.5],[Vector3(-23,0,86),"fruit",PI*.5],
			[Vector3(3,0,82),"bread",-PI*.5],[Vector3(81,0,-16),"flowers",0.0],
			[Vector3(97,0,-16),"fruit",0.0],[Vector3(-109,0,-26),"fruit",-PI*.5]]:
		var stall := kit.group(self,"Stall",data[0])
		stall.rotation.y = data[2]
		if not stall_poses.has(data[1]):
			stall_poses[data[1]] = []
		stall_poses[data[1]].append(stall.transform)
		_block(stall,COUNTER)
		_footprint(stall,COUNTER)
	for kind in stall_poses:
		var model := kit.group(self,"Stall model")
		props.stall(kit,model,kind)
		stream.prepare(kit,model,stall_poses[kind])
	var bakery := kit.group(self,"The Honey Loaf",STALL)
	bakery.rotation.y = PI
	bakery_open = kit.group(bakery,"Fresh rolls")
	bakery_closed = kit.group(bakery,"Shuttered")
	props.stall(kit,bakery_open,"bread")
	props.stall(kit,bakery_closed,"closed")
	kit.batch_town(bakery_open)
	kit.batch_town(bakery_closed)
	_block(bakery,COUNTER)
	_footprint(bakery,COUNTER)
	_notice_board()
	for xz in [Vector2(-21,5),Vector2(-12,-4.7),Vector2(-4,15.1),Vector2(4,15.1),
			Vector2(12,15.1),Vector2(14,8.5),Vector2(29,12),Vector2(34,-4.6),Vector2(35,15.1),
			GARDEN_TREE,Vector2(-17,15.1),Vector2(-33,4),Vector2(-34,15.2),Vector2(-24,-5)]:
		var tree := kit.group(self,"Planter",Vector3(xz.x,0,xz.y))
		props.tree(kit,tree,int(absf(xz.x+xz.y)))
		kit.batch_town(tree)
		_block(tree,Vector3(1.36,1.6,1.36),true)
		light._shade(tree,Vector3.ZERO,Vector2(3.2,3.2),.64)
	for xz in [Vector2(28,15.1),Vector2(8,15.1),Vector2(-10,15.1),Vector2(30,-4.9),
			Vector2(-22,15.1)]:
		_bench(xz)
	for xz in [Vector2(-21,-3.5),Vector2(-9,-3),Vector2(-3,4.8),Vector2(3.8,-4.78),
			Vector2(9,3.3),Vector2(13,7),Vector2(29,-4),Vector2(32,7),
			Vector2(-33,-4.5),Vector2(-24,5),Vector2(36.5,7)]:
		_lamp(Vector3(xz.x,0,xz.y))
	for x in [-31,-17,-5,8,32]:
		_lamp(Vector3(x,0,Layout.QUAY-.33))
	_strands()

func _crossroads() -> void:
	# Signs are readable from either bank. Reversing the text on the back
	# keeps each name on the same geographical side of the pole.
	for place in [[Vector2(0,21.55),"Willowbank","Harbour"],
			[Vector2(3.5,3.95),"Windmill","Square"],
			[Vector2(-36,53),"Willowbank","Festival Green"],
			[Vector2(19,53),"Festival Green","Harbour"],
			[Vector2(18,-14.4),"Observatory","Artisan Row"]]:
		var p: Vector2 = place[0]
		var post := kit.group(self,"Directions",Vector3(p.x,0,p.y))
		_block(post,Vector3(.4,2.6,.4),true)
		kit.cyl(post,Vector3.UP*1.4,.13,.10,2.8,kit.WOOD,8)
		kit.cyl(post,Vector3.UP*.22,.20,.18,.44,kit.DARK,8)
		kit.ball(post,Vector3.UP*2.86,Vector3.ONE*.15,kit.mat(kit.GOLD,0,1.25))
		for i: int in [1,2]:
			var side := 2*i-3
			var sign_centre := Vector3(side*.99,1.29+i*.58,0)
			kit.box(post,sign_centre,Vector3(2.35,.53,.14),kit.BRASS,.04)
			kit.box(post,sign_centre,Vector3(2.29,.46,.15),kit.INDIGO if i==1 else Color("265463"))
			kit.box(post,sign_centre+Vector3.RIGHT*1.21*side,Vector3(.34,.34,.11),kit.BRASS).rotation.z=PI*.25
			for face in [-1,1]:
				var label := _text(post,place[i],sign_centre+Vector3.BACK*.09*face,.0053,false)
				label.rotation.y = 0 if face>0 else PI
				label.visibility_range_end = 32
		kit.batch_town(post)
	for p: Vector2 in [Vector2(5,-46),Vector2(-5,-46),Vector2(-108,-30),Vector2(86,-12),Vector2(92,-12),
			Vector2(-19,74),Vector2(-1,74),Vector2(-19,90),Vector2(-1,90),Vector2(72,84),
			Vector2(73,94),Vector2(-98,72),Vector2(26,52.5),Vector2(-44,53)]:
		_lamp(Vector3(p.x,0,p.y))

func reflect_lantern(at: Vector3) -> void:
	water_lights.append(Vector2(at.x,at.z))

func _path_lights() -> void:
	# Light the performers from the street. At dusk the marquee and café
	# cast deep shadows across both the drum and tea service.
	for point: Vector3 in PERFORMANCE_LIGHTS:
		_pool(point,PERFORMANCE_COLOUR,PERFORMANCE_ENERGY,PERFORMANCE_RADIUS)
	for p: Vector2 in PATH_LIGHTS:
		_lamp(Vector3(p.x,0,p.y))
		reserve_plot(Rect2(p,Vector2.ZERO))
	# Keep a sightline down the orchard lane from its eastern junction.
	reserve_plot(Rect2(-82,-14,12,6))

func _lamp(at: Vector3, base_diameter := LAMP_DIAMETER) -> void:
	var lamp := kit.group(self,"Gaslight",at)
	lamp_poses.append(lamp.transform)
	_block(lamp,Vector3(base_diameter,3,base_diameter),true)
	var centre := Vector3.UP*LANTERN_Y
	light._halo(lamp,centre,2.45,Color("ffb451"))
	_pool(at+centre,Color("ffa84f"),2.8,5.75)
	reflect_lantern(at)

func _fixtures() -> void:
	# The shared seat anchors, lamp glow and collision remain independent
	# of each device's view distance. Build each repeating model only once.
	var lamp := kit.group(self,"Lamp model")
	props.lamp(kit,lamp)
	stream.prepare(kit,lamp,lamp_poses)
	lamp_poses.clear()
	var bench := kit.group(self,"Bench model")
	props.bench(kit,bench)
	var poses := []
	for seat in benches:
		poses.append(seat.transform)
	stream.prepare(kit,bench,poses)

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
	kit.batch_town(board)
	_block(board,Vector3(2.12,2.1,.28))

func _strands() -> void:
	var garland := kit.group(self,"Lantern strings")
	var colors := [Color("ffb947"),Color("ed5651"),Color("ffdd98")]
	var opposite := SOUTH_ROW-WALL.z*.5
	for x: float in [-12.0,-6.0,3.5,8.7]:
		var wire := kit.group(garland,"Wire",Vector3(x,0,0))
		# Carry the string above the street camera on posts at the eaves.
		for z: float in [DOOR.z,opposite]:
			var tip := Vector3(0,STRAND_HEIGHT,z)
			kit.rod(wire,Vector3(0,Frontage.EAVES,z),tip,.045,kit.DARK,6)
			kit.ball(wire,tip,Vector3.ONE*.09,kit.BRASS,6)
		var prev := Vector3(x,STRAND_HEIGHT,DOOR.z)
		for j in range(1,13):
			var t := float(j)/12
			var pos := Vector3(x,STRAND_HEIGHT-1.16*sin(t*PI),lerpf(DOOR.z,opposite,t))
			kit.rod(wire,prev-Vector3.RIGHT*x,pos-Vector3.RIGHT*x,.017,kit.DARK,5)
			if j%2:
				var tint: Color = colors[(j+int(absf(x)))%3]
				var point := pos-Vector3.RIGHT*x
				kit.cyl(wire,point-Vector3.UP*.10,.05,.05,.21,kit.DARK,6)
				kit.ball(wire,point-Vector3.UP*.31,Vector3(.14,.205,.14),kit.mat(tint,0,.95),8)
				kit.cyl(wire,point-Vector3.UP*.51,.08,.08,.076,kit.BRASS,6)
			prev = pos
		kit.batch_town(wire)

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
	var routes := Routines.routes()
	for who in routes:
		var neighbour := DistrictWalk.new(who,routes[who],self,player_radius,walkers.size())
		light._shade(neighbour.npc,Vector3.ZERO,Vector2(.98,.72),.74)
		signs[who] = _text(neighbour.npc,who.capitalize(),Vector3.UP*RESIDENT_LABEL_HEIGHT,.0056,true)
		walkers.append(neighbour)

func refresh(story) -> void:
	bakery_open.visible = story.permit == Story.OPEN
	bakery_closed.visible = not bakery_open.visible
	target = story.target()
	for who in signs:
		var label: Label3D = signs[who]
		label.text = {"door":"Home","board":"Notices","stall":"Stall 7"}.get(who,who.capitalize())
		label.modulate = Color("fff1c6")
		if target == who:
			label.text = "◆  "+label.text
			label.modulate = Color("ffdb71")

func district() -> String:
	return layout.district(Vector2(player.position.x,player.position.z))

func _process(delta: float) -> void:
	# Friends share the hinge. Only the player standing at this side of
	# the door needs street geometry before crossing it.
	var approach := false
	var focus := player.position
	if not visible:
		var room := get_parent()
		var door: Passage = room.passage
		approach = door.crossing or (door.opening and door.in_reach(room))
		if approach:
			focus = door.landing(player.position.x,true)
	stream.tick(self,focus,delta,approach)
	var here := Vector2(player.position.x,player.position.z)
	for node: Node in animators:
		var near := visible and here.distance_squared_to(animators[node]) <= ANIMATION_RANGE*ANIMATION_RANGE
		if node.is_processing() != near:
			node.set_process(near)
	if not visible:
		return
	if not Settings.reduced_motion:
		tide += delta
		for boat in skiffs:
			if boat.position.distance_squared_to(player.position) > ANIMATION_RANGE*ANIMATION_RANGE:
				continue
			boat.position.y = WATER_LEVEL+.052*sin(1.4*tide+boat.position.x)
			boat.rotation.z = .033*cos(1.1*tide+boat.position.x)
	for who in speakers:
		var npc: Resident = speakers[who]
		var to := player.position - npc.position
		if to.length_squared() > ANIMATION_RANGE*ANIMATION_RANGE:
			continue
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
	# Cull only the local skeletal animation, never the replicated route,
	# activity state or collision motion that a distant guest still needs.
	for walker in walkers:
		walker.model.animate_pose = visible
		walker.model.distant_pose = walker.npc.position.distance_squared_to(player.position) > ANIMATION_RANGE*ANIMATION_RANGE
	# The host may be inside the shop while a guest is still on the street.
	if party_active:
		if party_guest:
			if not _walker_targets.is_empty():
				_follow_walkers(delta)
		elif not visitors.is_empty():
			for walker in walkers:
				walker.step(delta,_nearest_visitor(walker.npc.position))
	elif visible:
		for walker in walkers:
			walker.step(delta,player)
	if not visible:
		return
	for walker in walkers:
		walker.npc.visible = chatting.is_empty() or walker.npc.position.distance_to(player.position)>TALK_CLEARANCE

func _nearest_visitor(point: Vector3) -> CharacterBody3D:
	var closest := visitors[0]
	var best := INF
	for visitor in visitors:
		var distance := point.distance_squared_to(visitor.position)
		if distance < best:
			closest = visitor
			best = distance
	return closest

func pack_walkers() -> PackedFloat32Array:
	var data := PackedFloat32Array()
	data.resize(walkers.size()*WalkerField.COUNT)
	for i in walkers.size():
		var walker := walkers[i]
		var base := i*WalkerField.COUNT
		data[base+WalkerField.X] = walker.npc.position.x
		data[base+WalkerField.Z] = walker.npc.position.z
		data[base+WalkerField.YAW] = walker.model.rotation.y
		data[base+WalkerField.SPEED] = walker.npc.velocity.length() if not visitors.is_empty() else 0.0
		if walker is DistrictWalk:
			data[base+WalkerField.PERFORMING] = float(walker.actor.performing)
	return data

func receive_walkers(data: PackedFloat32Array) -> void:
	if data.size() != walkers.size()*WalkerField.COUNT:
		return
	for value in data:
		if not is_finite(value):
			return
	var first := _walker_targets.is_empty()
	_walker_targets = data
	if first:
		_follow_walkers(0.0)

func _follow_walkers(delta: float) -> void:
	# Snap late joiners to the current positions, then smooth between updates.
	var weight := 1.0 if delta == 0.0 else 1.0-exp(-WALKER_FOLLOW_RATE*delta)
	for i in walkers.size():
		var walker := walkers[i]
		var base := i*WalkerField.COUNT
		var target := Vector3(_walker_targets[base+WalkerField.X],0,_walker_targets[base+WalkerField.Z])
		walker.npc.position = walker.npc.position.lerp(target,weight)
		walker.model.rotation.y = lerp_angle(walker.model.rotation.y,_walker_targets[base+WalkerField.YAW],weight)
		if walker is DistrictWalk:
			walker.actor.performing = _walker_targets[base+WalkerField.PERFORMING] > 0.0
		walker.model.pose(delta,_walker_targets[base+WalkerField.SPEED],false)
		if delta == 0.0:
			walker.npc.reset_physics_interpolation()

func nearest() -> String:
	return nearest_at(player.position)

func nearest_at(point: Vector3) -> String:
	var result := ""
	var best := TALK_RADIUS
	for who in MARKERS:
		var dist := point.distance_to(MARKERS[who])
		if dist > best:
			continue
		if who=="door":
			continue
		if who=="board" and point.z<BOARD.z:
			continue
		if who=="stall" and point.z>STALL.z:
			continue
		best = dist
		result = who
	return result

