extends Node3D
## Outdoor geometry uses its own collision layer and the shop's metre scale.
const Passage := preload("res://room_3d/passage.gd")
const Frontage := preload("res://room_3d/frontage.gd")
const Props := preload("res://room_3d/plaza_props.gd")
const Fade := preload("res://room_3d/life_fade.gd")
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
const North := preload("res://room_3d/northern_road.gd")
const Stream := preload("res://room_3d/scenery_stream.gd")
const Weather := preload("res://room_3d/town_weather.gd")
const Story := preload("res://room_3d/market_story.gd")
const Posts := preload("res://room_3d/guild_posts.gd")
var guild_posts := Posts.new()
const SERIF := preload("res://data/theme/shop_serif.tres")
const STREET := 4
const STREET_PLAYER := 8
const TALK_CLEARANCE := 5.5
const STRAND_HEIGHT := 7.25
const LABEL_MIN_DEPTH := 3.6
const LABEL_INSET := 12.0
const LABEL_HUD_HEIGHT := 76.0
const LABEL_REAR_LIMIT := .50
const NEARBY_LABEL_RANGE := 7.0
const OBJECTIVE_LABEL_RANGE := 18.0
const OUTSIDE := Vector3(0,0,-2.60)
const Shops := preload("res://room_3d/shop_catalog.gd")
const DOOR := Passage.OUTSIDE
const MARA := Vector3(9.6,0,-4.14)
const TOMA := Vector3(25.6,0,-4.12)
const BOARD := Vector3(14,0,-4.5)
const STALL := Vector3(11,0,4.1)
const SQUARE := Vector3(22,0,2.5)
const GARDEN_TREE := Vector2(19.15,-4.5)
const TALK_RADIUS := 2.08
const CHAT_HEIGHT := 1.14
const SOUTH_ROW := 10.5
const STARLING := Vector3(6.5,0,SOUTH_ROW)
const WALK_Z := Layout.RIVER_WALK
const WALL := Vector3(Frontage.WIDTH,7.7,Frontage.DEPTH)
const PUB_DOOR := STARLING+Vector3.FORWARD*WALL.z*.5
const Neighbours := preload("res://room_3d/neighbour_day.gd")
var homes := preload("res://room_3d/home_time.gd").new()
var bakery := preload("res://room_3d/bakery_day.gd").new()
var schedule := preload("res://room_3d/scribe_day.gd").new()
var locals := {}
var life
var walker_ids: Array
var conversations := {}
var juno_inside := false
var tea_service
const SERVICE_FLAG := -1.0
const TERRACE_VIEW := 25.0
const TEA_SHIFTS := [Vector2(6,10),Vector2(12,14),Vector2(18,23.5)]
const BENCH := Vector3(2.3,1.14,.8)
const TRIM := .24
const SILL_DEPTH := .46
const SILL_WIDTH := 2.32
const COUNTER := Vector3(3.4,3.12,1.8)
const LANTERN_Y := 2.88
const LAMP_DIAMETER := .46
const PIER_TOP := 1.14
const LAMP_STEM := .099
const WATER_LEVEL := -.58
const Ferry := preload("res://room_3d/river_ferry.gd")
const SKIFF_SIZE := Vector2(2.56,.91)
var moorings: Array[Transform2D] = []
var ferry := Ferry.new()
const TAXI_LANTERN := Vector3(2,1.9,0)
const ANIMATION_RANGE := 54.0
const MIST_DENSITY := Weather.CLEAR_MIST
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
	Vector2(78,-2.3),Vector2(96.82,3.88),
	# Willowbank, Festival Green and the road to the harbour
	Vector2(-92,79.6),Vector2(-72,71),Vector2(-63,56),Vector2(-48,45.5),
	Vector2(-27,45.5),Vector2(-9,45.5),Vector2(9,45.5),Vector2(-30,65.6),
	Vector2(8,66.65),Vector2(18.9,59),Vector2(35,55.7),Vector2(43,71.6),
	Vector2(53,76.6),Vector2(64,75.7),Vector2(79,94.4)
]
const BENCH_APPROACH_Z := .46
const SIGN := Vector3(0,3.08,3.53)
const SHOP_NAMES := {"guild":"GUILD", "oracle":"SLEEPING STAG", "bakery":"HONEY  LOAF", "scribe":"INK  &  QUILL", "inn":"THE  STARLING"}
const MARKERS := {"bess":Layout.Suncrest.BESS,"guild":North.GUILD,"bridge":North.BRIDGE,"door":DOOR,"mara":MARA,"toma":TOMA,"board":BOARD,"stall":STALL}
const PROMPTS := {"bess":"Talk to Bess by the oven","guild":"Enter the guild","bridge":"Read bridge notice","mara":"Talk to Mara","toma":"Talk to Toma","board":"Read market notices","stall":"Visit the bread stall"}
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
var sound := preload("res://room_3d/town_audio.gd").new()
var wildlife := preload("res://room_3d/wildlife.gd").new()
var promenade := preload("res://room_3d/south_quay.gd").new()
var kitchens := preload("res://room_3d/travel_kitchens.gd").new()
var watch := preload("res://room_3d/road_watch.gd").new()
var frontage := preload("res://room_3d/branch_fronts.gd").new()
var arrivals := preload("res://room_3d/regional_streets.gd").new()
var highlands := preload("res://room_3d/foothills.gd").new()
var meadow := preload("res://room_3d/town_meadow.gd").new()
var layout := Layout.new()
var north := North.new()
var valley := preload("res://room_3d/suncrest_ground.gd").new()
var stream := Stream.new()
var entries := preload("res://room_3d/public_entries.gd").new()
var sight := preload("res://room_3d/street_camera.gd").new()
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
var weather := Weather.new()
var raining := false
const RAIN_THRESHOLD := preload("res://room_3d/world_time.gd").RAIN_THRESHOLD
const UMBRELLA_LABEL_LIFT := .46
var signs := {}
var home_sign: Label3D
const MILLER_COVER := .94
var _miller_view := Fade.new()
var speakers := {}
var workers := {}
var supper := preload("res://room_3d/third_chair.gd").new()
var garden := preload("res://room_3d/community_garden.gd").new()
var stable := preload("res://room_3d/orchard_stables.gd").new()
var mill := preload("res://room_3d/mill_yard.gd").new()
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
var tarts: Node3D
var lunch_notice: Node3D
var bee_bags: Node3D
var target := ""
var _apple_stop: Vector3
var chatting := ""
var contact_name := ""
var player: CharacterBody3D

func build(room) -> void:
	kit = room.kit
	kit.canopy_paint = meadow.canopy
	light = room.light
	player = room.actor
	_apple_stop = room.forage.spots[0].stand
	var ground := Ground.new()
	weather.build(self,room,ground)
	ground.build(self)
	_skiffs()
	harbour.build(self)
	_houses()
	north.build(self)
	_fade_light(facades.door_spill)
	_market()
	districts.build(self)
	_crossroads()
	gardens.build(self)
	mill.build(self)
	stable.build(room)
	garden.build(room)
	fair.build(self)
	quayside.build(self)
	room.forage.reserve_banks(self)
	_path_lights()
	valley.fixtures(self)
	guild_posts.build(self)
	promenade.build(self)
	arrivals.build(self)
	kitchens.build(self)
	frontage.build(self)
	watch.build(self)
	preload("res://room_3d/wayside.gd").build(self)
	_fixtures()
	ground.light_river(water_lights,moorings)
	Scenery.new().build(self)
	for i in meadow.crowns.size():
		sight.crown(self,meadow.crowns[i],meadow.spreads[i])
	meadow.build(self,ground.paving)
	highlands.build(self,ground.river)
	valley.build(self,ground)
	preload("res://room_3d/rural_groves.gd").new().build(self,room.atlas.routes.regions)
	wildlife.build(self,meadow.perches)
	sound.build(room,ground.roads)
	_people(room.FOOT_RADIUS)
	walker_ids = locals.keys()
	add_child(room.forage)
	var glint: ArrayMesh = room.forage.build(room)
	stream.warm_materials(self,sky,ground.paving,ground.river,glint)

func apply_weather(hour: float, cloud: float, rain: float) -> void:
	schedule.hour = hour
	schedule.rain = rain>=RAIN_THRESHOLD
	weather.apply(hour,cloud,rain)
	meadow.weather(cloud,rain,Settings.reduced_motion)
	valley.paint.set_shader_parameter("rain",rain)
	wildlife.weather(hour,rain,Settings.reduced_motion)
	sound.weather(hour,cloud,rain)
	if raining!=(rain>=RAIN_THRESHOLD):
		raining = rain>=RAIN_THRESHOLD
		# A newly opened umbrella adds meshes to the miller's silhouette.
		_miller_view.restore()
		for who in speakers:
			var resident: Resident = speakers[who]
			resident.umbrella.set_open(resident,kit,raining,1 if who=="mara" else 3)
			signs[who].position.y += UMBRELLA_LABEL_LIFT if raining else -UMBRELLA_LABEL_LIFT
		for i in walkers.size():
			# Zella puts her drumsticks away under cover of an umbrella.
			# Other district workers still use both hands for their props.
			if walkers[i]==locals.zella:
				var drummer = walkers[i].actor
				drummer.umbrella.set_open(drummer,kit,raining,2)
				signs.zella.position.y += UMBRELLA_LABEL_LIFT if raining else -UMBRELLA_LABEL_LIFT
			elif not walkers[i] is DistrictWalk:
				var model := walkers[i].model
				model.umbrella.set_open(model,kit,raining,i+2)

func _halo(parent: Node3D, at: Vector3, width: float, color: Color) -> void:
	weather.track_halo(light._halo(parent,at,width,color))

func _pool(at: Vector3, color: Color, energy: float, radius: float, holder: Node3D = null) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.15
	lamp.light_specular = .45
	_fade_light(lamp)
	if holder:
		holder.add_child(lamp)
	else:
		add_child(lamp)
	weather.track_light(lamp,holder!=null)
	return lamp

func _fade_light(lamp: OmniLight3D) -> void:
	preload("res://room_3d/lighting.gd").limit_outdoor_light(lamp)

func _block(root: Node3D, size: Vector3, round_base := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	# Short furniture and pedestrians never pull a player's camera forward.
	body.collision_layer = STREET
	if size.y>1.28 and not root is Resident:
		body.collision_layer |= sight.SHELL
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
	for x: float in [Ferry.WEST,-14.,14.,Ferry.EAST]:
		for z: float in [Ferry.NORTH,Ferry.SOUTH]:
			stream.detail(Vector2(x,z),"Ferry reach",ferry.reach.bind(self))
	for pos: Vector2 in [Vector2(-88,27),Vector2(-60,25),Vector2(3,25),
			Vector2(33,25.6),Vector2(68,48),Vector2(104,64),Vector2(123,86)]:
		var placement := Transform3D(Basis(Vector3.UP,sin(pos.x)*.35),Vector3(pos.x,WATER_LEVEL,pos.y))
		reflect_lantern(to_global(placement*TAXI_LANTERN))
		shadow_hull(placement,SKIFF_SIZE)
		stream.detail(pos,"River taxi",_taxi.bind(placement,false))

func shadow_hull(anchor: Transform3D,size: Vector2) -> void:
	var x := anchor.basis.x
	var along := Vector2(x.x,x.z)
	var at := Vector2(anchor.origin.x,anchor.origin.z)
	moorings.append(Transform2D(along*size.x,along.orthogonal()*size.y,at))

func _taxi(root: Node3D, placement: Transform3D,moving: bool) -> void:
	var boat := kit.group(root,"Skiff")
	boat.transform = placement
	var x := boat.position.x
	var hull := kit.cyl(boat,Vector3(0,.18,0),1.0,.71,.54,kit.DARK,10)
	hull.scale = Vector3(SKIFF_SIZE.x,1,SKIFF_SIZE.y)
	kit.cyl(boat,Vector3(0,.45,0),1.,1.,.095,kit.BRASS,10).scale = hull.scale
	kit.cyl(boat,Vector3(0,.498,0),.92,.92,.04,kit.WOOD,10).scale = hull.scale
	for side in [-1,1]:
		kit.box(boat,Vector3(side*.87,.62,0),Vector3(.44,.24,1.35),kit.WINE,.052)
		for sign_z in [-1,1]:
			kit.cyl(boat,Vector3(side*1.14,1.11,sign_z*.56),.04,.06,1.31,kit.BRASS)
	if x==33. or x==104. or x==-60.:
		_barge_roof(boat,Color("1f4368") if x==33. else Color("802e49"))
	else:
		var fabric := Color("824188") if x>10 else Color("197879")
		for stripe in range(-3,4):
			kit.box(boat,Vector3(stripe*.4,1.76,0),Vector3(.40,.18,1.67),
				kit.CREAM if stripe%2 else fabric,.046)
	kit.cyl(boat,Vector3(2,1.08,0),.037,.05,1.37,kit.WOOD)
	kit.cyl(boat,TAXI_LANTERN,.18,.18,.4,kit.lantern(Color("ffb657"),1.2))
	kit.cyl(boat,Vector3(2,2.16,0),.04,.24,.16,kit.DARK)
	_halo(boat,TAXI_LANTERN,1.5,Color("ffbc63"))
	if moving:
		ferry.register(self,boat)
	kit.batch_town(boat)
	bob(boat)

# Charter launches at the piers. Dark canvas stretched over a bowed
# brass frame, scalloped fringe, velvet backrests and a sun at each end.
func _barge_roof(boat: Node3D, fabric: Color) -> void:
	for i in range(-3,4):
		var angle := i*.215
		var height := 1.76+1.18*(cos(angle)-.75)
		var z := 1.18*sin(angle)
		kit.box(boat,Vector3(0,height,z),Vector3(2.91,.083,.269),fabric,.018).rotation.x = angle
		for edge in [-1.,1.]:
			kit.box(boat,Vector3(edge*1.45,height,z),Vector3(.09,.112,.27),kit.GOLD).rotation.x = angle
	for side in [-1.,1.]:
		for x in [-1.15,1.15]:
			kit.cyl(boat,Vector3(x,1.23,side*.57),.095,.181,.86,fabric,8)
			kit.cyl(boat,Vector3(x,1.08,side*.57),.14,.14,.085,kit.GOLD,8)
		kit.box(boat,Vector3(0,1.69,side*.805),Vector3(2.96,.08,.066),kit.GOLD)
		kit.box(boat,Vector3(side*1.1,.90,0),Vector3(.18,.50,1.18),kit.WINE,.067)
		kit.star(boat,Vector3(side*1.48,1.81,0),.214,kit.GOLD,8).rotation.y = side*PI*.5
		for j in range(-3,4):
			kit.ball(boat,Vector3(j*.404,1.685,side*.81),Vector3(.209,.142,.038),fabric,10)
			kit.ball(boat,Vector3(j*.404,1.54,side*.81),Vector3(.034,.057,.034),kit.GOLD,8)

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
	if kind in ["bakery","scribe","hospital"] or kind in Shops.ROW:
		var colour := Color("af3641") if kind=="bakery" else Color("166966")
		var threshold := Vector3(0,.026,WALL.z*.5+1.06)
		kit.box(house,threshold,Vector3(3.08,.028,1.75),Kit.GOLD)
		kit.box(house,threshold+Vector3.UP*.016,Vector3(2.96,.025,1.64),colour)
		for edge in [-1,1]:
			kit.star(house,threshold+Vector3(edge*1.14,.036,.14),.22,Kit.GOLD,6).rotation.x = -PI*.5
		var plaque := Vector3(0,2.32,WALL.z*.5+.33)
		kit.box(house,plaque,Vector3(1.08,.37,.061),Kit.GOLD,.024)
		kit.box(house,plaque+Vector3.BACK*.043,Vector3(1,.31,.041),colour)
		_text(house,"OPEN",plaque+Vector3.BACK*.076,.0039,false)
	kit.batch_town(house)
	# Low trim wraps the walls. Only the projecting shelves need extra
	# depth. Upper storeys and overhanging canvas affect the camera only.
	var shell := WALL+Vector3(TRIM*2,0,TRIM*2)
	_footprint(house,shell)
	sight.box(self,house.position+Vector3.UP*6.45,Vector3(WALL.x,3.6,WALL.z+1.0))
	if kind not in ["home","guild"]:
		for side in [-1,1]:
			sight.box(self,house.to_global(Vector3(Frontage.BAY*side,2.82,3.49)),Vector3(2.5,.84,1.13))
	# The lintel over the entry is shallower than the canvas on each side.
	sight.box(self,house.to_global(Vector3(0,3.08,3.17)),Vector3(2.5,.72,.45))
	if kind=="oracle":
		sight.box(self,house.position+Vector3.UP*2.15,Vector3(Passage.JAMB*2,4.3,WALL.z-.1))
	if kind=="oracle":
		var width := shell.x*.5-Passage.JAMB
		for side in [-1,1]:
			var wing := _block(house,Vector3(width,shell.y,shell.z))
			wing.position.x = side*(Passage.JAMB+width*.5)
	elif facades.public_arch:
		entries.shop_wall(self,house,shell,kind,facades.public_arch,house.to_global(Vector3.BACK*WALL.z*.5))
		_fade_light(facades.public_arch.door_spill)
	else:
		_block(house,shell)
	for side in [-1,1]:
		var x := float(side)*Frontage.BAY
		var sill := _block(house,Vector3(SILL_WIDTH,1.6,SILL_DEPTH))
		sill.position = Vector3(x,0,(WALL.z+SILL_DEPTH)*.5)
	if SHOP_NAMES.has(kind) or kind in Shops.NAMES:
		var words: String = Shops.NAMES[kind].to_upper() if kind in Shops.NAMES else SHOP_NAMES[kind]
		var shop_sign := _text(house,words,SIGN,.00405 if kind in Shops.NAMES else .0056,false)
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
	var bench := kit.group(self,"%s bench %d" % [district,benches.size()+1],Layout.base(at))
	bench.rotation.y = yaw
	_block(bench,BENCH)
	benches.append(bench)
	# The seat, armrests and standing area must stay clear at any rotation.
	var clearance := maxf(BENCH.x*.5,BENCH.z*.5+BENCH_APPROACH_Z)
	reserve_plot(Rect2(at,Vector2.ZERO).grow(clearance))

func _houses() -> void:
	# The gap behind the notice board opens north onto the upper gardens.
	var row := {-16:"home",-8:"home",0:"oracle",8:"bakery",24:"scribe",Layout.GUILD_X:"guild"}
	for x: int in row:
		_house(Vector3(x,0,DOOR.z-WALL.z*.5),0,row[x],roundi(x/Frontage.LOT_WIDTH)+2)
	_house(Vector3(-33,0,-9),0,"hospital",1)
	_house(Vector3(-33,0,SOUTH_ROW),PI,"home",0)
	_house(Vector3(-15,0,SOUTH_ROW),PI,"home",2)
	_house(Vector3(-7,0,SOUTH_ROW),PI,"home",4)
	_house(STARLING,PI,"inn",3)
	for id in ["florist","tailor","smith"]:
		var north: bool = id in Shops.NORTH_FACING
		var centre: Vector3 = Shops.DOORS[id]+(Vector3.BACK if north else Vector3.FORWARD)*WALL.z*.5
		_house(centre,PI if north else 0,id,0)
		var door: Vector3 = Shops.DOORS[id]+Shops.landing(id)
		var approach := Rect2(Vector2(door.x,door.z),Vector2.ZERO).grow(2)
		reserve_plot(approach)
		meadow.clearings.append(approach)
	# Skyglass uses the gallery already facing the courtyard.
	var gallery := kit.group(self,"Studio entrance",Shops.DOORS.studio)
	kit.box(gallery,Vector3(0,4.28,.18),Vector3(5.12,.73,.18),Kit.GOLD)
	kit.box(gallery,Vector3(0,4.28,.28),Vector3(5,.61,.09),Color("284265"))
	_text(gallery,Shops.NAMES.studio.to_upper(),Vector3(0,4.28,.35),.007,false)
	kit.box(gallery,Vector3(0,.026,1.13),Vector3(3.18,.028,1.84),Kit.GOLD)
	kit.box(gallery,Vector3(0,.042,1.13),Vector3(3.05,.026,1.72),Color("226888"))
	var studio := Frontage.Entry.new()
	studio.k = kit
	studio._door(gallery)
	_fade_light(studio.door_spill)
	var shell := kit.group(self,"Gallery walls",Shops.DOORS.studio-Vector3.BACK*Districts.HALL.z*.5)
	entries.shop_wall(self,shell,Districts.HALL,"studio",studio,Shops.DOORS.studio)
	kit.batch_town(gallery)
	preload("res://room_3d/observatory.gd").portico(self)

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
	sight.drum(self,SQUARE,1.84,1.89)
	sight.crown(self,SQUARE+Vector3.UP*Props.ORRERY_CENTER.y,1.06)
	_pool(SQUARE+Vector3.UP*2.6,Color("67eaff"),2.5,4.9)
	# Only the two craft booths face Artisan Row. Leave a through lane
	# behind them along the studio wall for pedestrians in both directions.
	var stall_poses := {}
	for data in [[Vector3(-10,0,4.8),"flowers",PI],[Vector3(-12,0,-4),"fruit",0.0],
			[Vector3(34,0,4),"fruit",-PI*.5],[Vector3(34,0,10),"flowers",-PI*.5],
			[Vector3(-23,0,78),"flowers",PI*.5],[Vector3(-23,0,86),"fruit",PI*.5],
			[Vector3(3,0,82),"bread",-PI*.5],[Vector3(-109,0,-26),"fruit",-PI*.5]]:
		var stall := kit.group(self,"Stall",data[0])
		stall.rotation.y = data[2]
		if not stall_poses.has(data[1]):
			stall_poses[data[1]] = []
		stall_poses[data[1]].append(stall.transform)
		_block(stall,COUNTER)
		sight.box(self,stall.position+Vector3.UP*2.88,(stall.basis*Vector3(3.95,.86,2.56)).abs())
		_footprint(stall,COUNTER)
	# Same fruit and bread models on the waterfront. Prepare each mesh
	# once, preserving the existing per-cell distance and release rules.
	promenade.register_stalls(self,stall_poses)
	for kind in stall_poses:
		var model := kit.group(self,"Stall model")
		props.stall(kit,model,kind)
		stream.prepare(kit,model,stall_poses[kind])
	_tart_display()
	var bakery := kit.group(self,"The Honey Loaf",STALL)
	bakery.rotation.y = PI
	bakery_open = kit.group(bakery,"Fresh rolls")
	bakery_closed = kit.group(bakery,"Shuttered")
	props.stall(kit,bakery_open,"bread")
	props.stall(kit,bakery_closed,"closed")
	kit.batch_town(bakery_open)
	_bee_bags(bakery_open)
	kit.batch_town(bakery_closed)
	_block(bakery,COUNTER)
	sight.box(self,bakery.position+Vector3.UP*2.88,Vector3(3.95,.86,2.56))
	_footprint(bakery,COUNTER)
	_notice_board()
	for xz in [Vector2(-21,5),Vector2(-12,-4.7),Vector2(-4,15.1),Vector2(4,15.1),
			Vector2(12,15.1),Vector2(14,8.5),Vector2(29,12),Vector2(36.85,-5.45),Vector2(35,15.1),
			GARDEN_TREE,Vector2(-17,15.1),Vector2(-28.6,4),Vector2(-34,15.2),Vector2(-24,-5)]:
		var tree := kit.group(self,"Planter",Vector3(xz.x,0,xz.y))
		var variant := int(absf(xz.x+xz.y))
		props.tree(kit,tree,variant)
		meadow.source(tree.position,4.0,1.45,Props.JADE[3] if variant%2==0 else Props.MAPLE[3])
		kit.batch_town(tree)
		_block(tree,Vector3(1.36,1.6,1.36),true)
		sight.drum(self,tree.position,.29,3.35)
		light._shade(tree,Vector3.ZERO,Vector2(3.2,3.2),.64)
	for xz in [Vector2(28,15.1),Vector2(8,15.1),Vector2(-10,15.1),Vector2(30,-4.9),
			Vector2(-22,15.1)]:
		_bench(xz)
	for xz in [Vector2(-21,-3.5),Vector2(-9,-3),Vector2(-3,4.8),Vector2(3.8,-4.78),
			Vector2(9,3.3),Vector2(13,7),Vector2(29,-4),Vector2(32,7),
			Vector2(-28.7,-4.5),Vector2(-24,5),Vector2(36.5,7)]:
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
		kit.ball(post,Vector3.UP*2.86,Vector3.ONE*.15,kit.lantern(kit.GOLD,1.25))
		for i: int in [1,2]:
			var side := 2*i-3
			var sign_centre := Vector3(side*.99,1.29+i*.58,0)
			kit.box(post,sign_centre,Vector3(2.35,.53,.14),kit.BRASS,.04)
			kit.box(post,sign_centre,Vector3(2.29,.46,.15),kit.INDIGO if i==1 else Color("265463"))
			kit.box(post,sign_centre+Vector3.RIGHT*1.21*side,Vector3(.34,.34,.11),kit.BRASS).rotation.z=PI*.25
			# Keep both faces for the full distance of the local camera.
			for face in [-1,1]:
				var label := _text(post,place[i],sign_centre+Vector3.BACK*.09*face,.0053,false)
				label.rotation.y = 0 if face>0 else PI
		kit.batch_town(post)
	for p: Vector2 in [Vector2(5,-46),Vector2(-5,-46),Vector2(-108,-30),Vector2(83.55,-16.39),Vector2(94,-16.39),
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

func _lamp(at: Vector3, base_diameter := LAMP_DIAMETER, reflect := true) -> void:
	var lamp := kit.group(self,"Gaslight",at)
	lamp_poses.append(lamp.transform)
	sight.crown(self,at+Vector3.UP*LANTERN_Y,.43)
	var blocker := _block(lamp,Vector3(base_diameter,3,base_diameter),true)
	if base_diameter>LAMP_DIAMETER:
		# The pier ends at waist height. Above it the lens can see past
		# the much narrower stem, even when walking up the steps.
		blocker.collision_layer = STREET
		sight.drum(self,at,base_diameter*.5,PIER_TOP)
		sight.drum(self,at,LAMP_STEM,LANTERN_Y)
	var centre := Vector3.UP*LANTERN_Y
	_halo(lamp,centre,2.45,Color("ffb451"))
	_pool(at+centre,Color("ffa84f"),2.8,5.75)
	if reflect:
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
	lunch_notice = kit.group(board,"Toma’s invitation",Vector3(0,.95,.21))
	kit.box(lunch_notice,Vector3.ZERO,Vector3(1.12,.36,.025),Color("24555c"),.02)
	kit.ball(lunch_notice,Vector3(0,.14,.02),Vector3(.04,.04,.02),kit.GOLD)
	_text(lunch_notice,"LATE LUNCH",Vector3(0,-.02,.021),.003,false)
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
				kit.ball(wire,point-Vector3.UP*.31,Vector3(.14,.205,.14),kit.lantern(tint,.95),8)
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
	speakers.mara = _person("mara",MARA,0)
	bakery.block = _block(speakers.mara,Vector3(.61,1.6,.61),true)
	speakers.bess = _person("bess",Layout.Suncrest.BESS,Resident.ROUTE_ROLES.find(Resident.Role.FLORIST))
	_block(speakers.bess,Vector3(.61,1.6,.61),true)
	schedule.build(self,player_radius)
	for who in MARKERS:
		# Guild and bridge have physical signs at eye level.
		if who in ["guild","bridge"]:
			continue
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
		var name_id: String = Neighbours.MARKET[i]
		locals[name_id] = walker
		signs[name_id] = _text(walker.npc,name_id.capitalize(),Vector3.UP*RESIDENT_LABEL_HEIGHT,.0056,true)
		light._shade(walker.npc,Vector3.ZERO,Vector2(.98,.72),.74)
		walkers.append(walker)
	var routes := Routines.routes()
	for who in routes:
		var neighbour := DistrictWalk.new(who,routes[who],self,player_radius,walkers.size())
		locals[who] = neighbour
		light._shade(neighbour.npc,Vector3.ZERO,Vector2(.98,.72),.74)
		signs[who] = _text(neighbour.npc,who.capitalize(),Vector3.UP*RESIDENT_LABEL_HEIGHT,.0056,true)
		walkers.append(neighbour)
		if who=="zella":
			neighbour.actor.drum_hit.connect(sound.life.drum_hit.bind(neighbour.npc))

func _tart_display() -> void:
	tarts = kit.group(self,"Mara’s apple tarts",Vector3(MARA.x-2.36,1.02,DOOR.z+.47))
	kit.box(tarts,Vector3.ZERO,Vector3(2.04,.12,.79),Color("732e29"),.04)
	kit.box(tarts,Vector3.UP*.072,Vector3(1.96,.035,.77),Color("ffdb9e"))
	for x in [-.64,0,.64]:
		var pie := kit.group(tarts,"Lattice tart",Vector3(x,.1,0))
		kit.cyl(pie,Vector3.UP*.07,.23,.304,.14,Color("e18b37"),16)
		kit.cyl(pie,Vector3.UP*.15,.25,.25,.038,Color("ba302a"),16)
		for angle in [-PI*.25,PI*.25]:
			var strips := kit.group(pie,"Pastry")
			strips.rotation.y = angle
			for dx in [-.135,0,.135]:
				kit.box(strips,Vector3(dx,.18,0),Vector3(.044,.028,.51-absf(dx)*.65),Color("ffc262"))
	kit.box(tarts,Vector3(0,-.15,.38),Vector3(1.6,.31,.07),Color("51263a"),.025)
	_text(tarts,"APPLE TARTS",Vector3(0,-.15,.425),.0035,false)
	kit.batch_town(tarts)

func _bee_bags(counter: Node3D) -> void:
	# Face one bag toward each approach to the stall. Leave the crates clear.
	const PAPER := Color("ffe1a3")
	const INK := Color("442641")
	bee_bags = kit.group(counter,"Toma’s bee bags",Vector3(0,Props.COUNTER_Y,.81))
	for side_x in [-1,1]:
		var bag := kit.group(bee_bags,"Honey roll",Vector3(side_x*.63,0,0))
		bag.rotation.y = side_x*.31
		bag.scale.z = .54
		kit.box(bag,Vector3(0,.27,0),Vector3(.37,.54,.22),PAPER,.02)
		kit.box(bag,Vector3(0,.52,0),Vector3(.39,.08,.24),Color("e39c56"),.015)
		kit.box(bag,Vector3(0,.52,.13),Vector3(.09,.085,.018),kit.WINE)
		for side in [-1,1]:
			kit.ball(bag,Vector3(side*.05,.35,.12),Vector3(.045,.075,.012),Color.WHITE,8).rotation.z = -side*.6
		kit.ball(bag,Vector3(0,.24,.125),Vector3(.12,.081,.021),INK,10)
		for stripe in [-.055,.018]:
			kit.ball(bag,Vector3(stripe,.24,.144),Vector3(.021,.071,.009),kit.GOLD,8)
		kit.ball(bag,Vector3(.08,.26,.15),Vector3(.012,.012,.006),Color.WHITE,6)
	kit.batch_town(bee_bags)

func refresh(story) -> void:
	guild_posts.refresh(story.order.tin)
	north.set_beacon(story.evening.beacon)
	lunch_notice.visible = story.late_table
	bee_bags.visible = story.bee_bags
	tarts.visible = story.order.sheet>Story.Order.FIRST
	bakery_open.visible = story.permit == Story.OPEN
	bakery_closed.visible = not bakery_open.visible
	target = story.target()
	for who in signs:
		var label: Label3D = signs[who]
		label.text = {"door":"Lodge","board":"Notices","stall":"Stall 7","honesty":"Honesty tray","paz":"Paz  ·  Mail coach"}.get(who,who.capitalize())
		label.modulate = Color("fff1c6")
		if target == who:
			label.text = "◆  "+label.text
			label.modulate = Color("ffdb71")
		# Measure the icon and outline once when the label changes.
		var metrics := label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size)
		label.set_meta(&"nameplate_size",(metrics+Vector2.ONE*label.outline_size*2)*label.pixel_size)

func _label_rect(camera: Camera3D, label: Label3D) -> Rect2:
	var centre := camera.unproject_position(label.global_position)
	var size_m: Vector2 = label.get_meta(&"nameplate_size",Vector2.ONE)
	var corner := camera.unproject_position(label.global_position+
			(camera.global_basis.x*size_m.x+camera.global_basis.y*size_m.y)*.5)
	var extent := (corner-centre).abs()
	return Rect2(centre-extent,extent*2).grow(LABEL_INSET)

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
		elif room.portal.opening and entries.outside.has(room.portal.id):
			# Public interiors have separate coordinates. Only our own
			# latch warms the single-cell radius at the street threshold.
			approach = true
			focus = entries.outside[room.portal.id].at
	stream.tick(self,focus,delta,approach)
	var here := Vector2(player.position.x,player.position.z)
	for node: Node in animators:
		var near := visible and here.distance_squared_to(animators[node]) <= ANIMATION_RANGE*ANIMATION_RANGE
		if node.is_processing() != near:
			node.set_process(near)
	wildlife.advance(delta,here,visible,meadow.clock)
	sound.advance(delta,here,visible)
	if not visible:
		if _miller_view._fraction>0.:
			_miller_view.restore()
		return
	weather.rain_level(Layout.street_y(player.position))
	highlands.advance(here)
	get_parent().shops.branches.prepare_near(here,delta)
	meadow.advance(delta,here)
	mill.present(delta)
	stable.present(delta)
	garden.present()
	ferry.seek(get_parent().world_time.seconds,TAXI_LANTERN)
	if not Settings.reduced_motion:
		tide += delta
		for boat in skiffs:
			if boat.position.distance_squared_to(player.position) > ANIMATION_RANGE*ANIMATION_RANGE:
				continue
			boat.position.y = WATER_LEVEL+.052*sin(1.4*tide+boat.position.x)
			boat.rotation.z = .033*cos(1.1*tide+boat.position.x)
	var miller: Resident = speakers.bess
	var toward := player.position-miller.position
	if toward.length_squared()<ANIMATION_RANGE*ANIMATION_RANGE:
		var look := atan2(toward.x,toward.z) if toward.length()<TALK_RADIUS*1.5 else -.4
		miller.rotation.y = lerp_angle(miller.rotation.y,look,1.0-exp(-8*delta))
		miller.pose(delta,0.,chatting=="bess")
		# The oven is close enough to put the lens between Bess and the
		# fire. Fade just a foreground silhouette, never her conversation.
		var cover := 0. if chatting=="bess" else Fade.obstruction(self,miller.global_position)
		_miller_view.apply(miller,cover*MILLER_COVER)
	elif _miller_view._fraction>0.:
		_miller_view.restore()
	if bakery.position==0:
		var baker: Resident = speakers.mara
		baker.show_bread(schedule.baking())
		var to := player.position-baker.position
		var visiting := schedule.at(schedule.Stop.BAKER) and schedule.speaking()
		var yaw := -PI*.5 if visiting else 0.0
		baker.rotation.y = lerp_angle(baker.rotation.y,atan2(to.x,to.z) if to.length()<2.35 else yaw,1.0-exp(-8*delta))
		baker.pose(delta,0.0,chatting=="mara" or (visiting and schedule.replying()))
	# Measure discovery from the player so zooming out keeps nearby names.
	# Suppress labels behind the player or too close to the lens.
	var camera := get_viewport().get_camera_3d()
	var ride = get_parent().ride
	valley.roadside.frame(camera.global_position,player.global_position,ride.blend*ride.CAMERA_LIFT)
	valley.windmill.present(camera,here,delta)
	valley.village.present(here,meadow.clock)
	var forward := -camera.global_basis.z
	forward.y = 0
	forward = forward.normalized()
	var safe := get_viewport().get_visible_rect().grow_individual(0,-LABEL_HUD_HEIGHT,0,-LABEL_HUD_HEIGHT)
	var claimed: Array[Rect2] = []
	var order := signs.keys()
	if signs.has(target):
		order.erase(target)
		order.push_front(target)
	# The person on the action prompt gets first choice of space in a crowd.
	if contact_name in signs:
		order.erase(contact_name)
		order.push_front(contact_name)
	for who in order:
		var label: Label3D = signs[who]
		var offset := label.global_position-player.global_position
		offset.y = 0.0
		var selected: bool = who==contact_name
		var reach := OBJECTIVE_LABEL_RANGE if who == target else NEARBY_LABEL_RANGE
		label.visible = (chatting.is_empty() and offset.length() <= reach
				and (who != "door" or (camera.global_position.z > DOOR.z and offset.length() > Passage.REACH))
				and (selected or forward.dot(offset) >= -LABEL_REAR_LIMIT)
				and -camera.to_local(label.global_position).z > LABEL_MIN_DEPTH)
		if _in_shop(who) or (who=="mara" and bakery.position>0):
			label.hide()
		if label.visible:
			var bounds := _label_rect(camera,label)
			label.visible = safe.encloses(bounds)
			if label.visible:
				for prior in claimed:
					if prior.intersects(bounds):
						label.hide()
						break
				if label.visible:
					claimed.append(bounds)
	schedule.present()

func _set_service(inside: bool) -> void:
	if juno_inside==inside:
		return
	juno_inside = inside
	if tea_service:
		tea_service.set_piece.lane.on_shift(inside)
	var juno: DistrictWalk = locals.juno
	juno.npc.collision_layer = 0 if inside else STREET
	juno.npc.visible = not inside
	juno.npc.velocity = Vector3.ZERO
	juno.actor.performing = false
	juno.on_duty = not inside

func _tea_shift(outdoors: bool) -> void:
	if homes.owns("juno"):
		return
	if engaged("juno") or engaged("service") or (juno_inside and tea_service and tea_service.on_round()):
		return
	var due: bool = raining and schedule.hour>=TEA_SHIFTS.front().x and schedule.hour<TEA_SHIFTS.back().y
	for hours in TEA_SHIFTS:
		if schedule.hour>=hours.x and schedule.hour<hours.y:
			due = true
	if due==juno_inside:
		return
	var juno: DistrictWalk = locals.juno
	var door: Vector3 = juno.path.back()
	var near := false
	if outdoors:
		var viewer := _nearest_visitor(door) if party_active else player
		near = viewer.position.distance_to(door)<TERRACE_VIEW
		if not due and viewer.position.distance_to(door)<juno.clearance:
			return
	# While the terrace is in view, finish the round and enter at the door.
	if due and near and juno.npc.position.distance_to(door)>Pedestrian.ARRIVAL:
		return
	if not due:
		juno.npc.position = door
		juno.index = 0
		juno.pause = 0
		juno.npc.reset_physics_interpolation()
	_set_service(due)

func _physics_process(delta: float) -> void:
	# Cull only the local skeletal animation, never the replicated route,
	# activity state or collision motion that a distant guest still needs.
	mill.update()
	for walker in walkers:
		walker.model.animate_pose = visible
		walker.model.distant_pose = walker.npc.position.distance_squared_to(player.position) > ANIMATION_RANGE*ANIMATION_RANGE
	if life:
		life.tick(delta)
	# The host may be inside the shop while a guest is still on the street.
	if party_active and party_guest:
		if not _walker_targets.is_empty():
			_follow_walkers(delta)
	else:
		var outside := not visitors.is_empty() if party_active else visible
		var nearest_player := player
		if outside and party_active:
			nearest_player = _nearest_visitor(schedule.walker.npc.position)
		schedule.update(delta,nearest_player if outside else null,engaged("toma"))
		_tea_shift(outside)
		bakery.advance(delta)
		garden.step(delta)
		supper.update(delta)
		homes.update(delta,outside)
		if outside:
			for who in locals:
				if (life and life.owns(who)) or homes.owns(who) or who in garden.journeys or who in supper.trips:
					continue
				if _in_shop(who):
					continue
				var walker: Pedestrian = locals[who]
				var viewer := _nearest_visitor(walker.npc.position) if party_active else player
				Neighbours.advance(who,walker,delta,viewer,schedule.hour,raining,engaged(who))
		for walker in walkers:
			var p := walker.npc.position
			var height := Layout.street_y(p)
			if height!=p.y:
				walker.npc.position.y = height
	if not visible:
		return
	for who in locals:
		var walker: Pedestrian = locals[who]
		if _in_shop(who) or (life and life.owns(who)):
			continue
		walker.npc.visible = chatting.is_empty() or chatting==who or walker.npc.position.distance_to(player.position)>TALK_CLEARANCE

func _in_shop(who: String) -> bool:
	return who in homes.inside or (who=="juno" and juno_inside) or (who=="wren" and bakery.seated) or supper.indoors.has(who)

func engaged(who: String) -> bool:
	return conversations.has(who) if party_active else chatting==who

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
		var who: String = walker_ids[i]
		if who in homes.inside:
			data[base+WalkerField.PERFORMING] = homes.inside[who]
		elif walker is DistrictWalk:
			data[base+WalkerField.PERFORMING] = SERVICE_FLAG if walker==locals.juno and juno_inside else float(walker.actor.performing)
	data.append_array(schedule.pack())
	data.append_array(bakery.pack())
	data.append_array(supper.pack())
	return data

func receive_walkers(data: PackedFloat32Array) -> void:
	if data.size() != walkers.size()*WalkerField.COUNT+schedule.FRAME_SIZE+bakery.FRAME+supper.FRAME:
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
	var tea_frame := _walker_targets.size()-supper.FRAME
	bakery.follow(_walker_targets,tea_frame-bakery.FRAME,delta)
	supper.receive(_walker_targets,tea_frame)
	schedule.follow(_walker_targets,walkers.size()*WalkerField.COUNT,weight,delta)
	for i in walkers.size():
		var walker := walkers[i]
		var base := i*WalkerField.COUNT
		var target := Vector3(_walker_targets[base+WalkerField.X],0,_walker_targets[base+WalkerField.Z])
		var who: String = walker_ids[i]
		if life and life.owns(who):
			continue
		var status := _walker_targets[base+WalkerField.PERFORMING]
		var hidden := status in [homes.HOME,homes.STUDIO]
		var changed := hidden!=homes.inside.has(who)
		if changed:
			walker.npc.position = target
		homes.state(who,status if hidden else homes.WALKING)
		var foot := walker.npc.position.lerp(target,weight)
		foot.y = Layout.street_y(foot)
		walker.npc.position = foot
		walker.model.rotation.y = lerp_angle(walker.model.rotation.y,_walker_targets[base+WalkerField.YAW],weight)
		if walker is DistrictWalk:
			if walker==locals.juno:
				_set_service(_walker_targets[base+WalkerField.PERFORMING]==SERVICE_FLAG)
			walker.actor.performing = _walker_targets[base+WalkerField.PERFORMING] > 0.0
		if not hidden:
			walker.model.pose(delta,_walker_targets[base+WalkerField.SPEED],false)
		if delta == 0.0:
			walker.npc.reset_physics_interpolation()

func marker(who: String) -> Vector3:
	if who in watch.posts:
		return watch.posts[who].guard
	if kitchens.owns(who):
		return kitchens.counters[who]
	if who in guild_posts.offices:
		return guild_posts.offices[who]
	if who==Posts.Tin.SUNCREST:
		return guild_posts.desk
	if who==Posts.Tin.HOLLOW:
		return guild_posts.post
	if life and who==life.Watch.TRAY:
		return life.Watch.point()
	if life and life.actors.has(who):
		return life.actors[who].npc.position
	if who in workers:
		return workers[who].position
	match who:
		"loaf": return Shops.DOORS.loaf+Shops.landing("loaf")
		"mara": return marker("loaf") if bakery.position>0 else MARA
		"wren": return marker("loaf") if bakery.seated else locals.wren.npc.position
		"apple": return _apple_stop
		"starling": return PUB_DOOR
		"scribe": return TOMA
		"toma": return PUB_DOOR if schedule.indoors else schedule.walker.npc.position
	if who in locals:
		return locals[who].npc.position
	return MARKERS[who]

func nearest() -> String:
	return nearest_at(player.position)

func nearest_at(point: Vector3, speaking_to := "") -> String:
	if point.distance_squared_to(guild_posts.desk)<=TALK_RADIUS*TALK_RADIUS:
		return Posts.Tin.SUNCREST
	if point.distance_squared_to(guild_posts.post)<=TALK_RADIUS*TALK_RADIUS:
		return Posts.Tin.HOLLOW
	var office := guild_posts.near(point,TALK_RADIUS*TALK_RADIUS)
	if office:
		return office
	var counter := kitchens.nearest(point,TALK_RADIUS*TALK_RADIUS)
	if counter:
		return counter
	var worker := mill.nearest(point)
	if worker:
		return worker
	var shop := Shops.entrance(point)
	if shop:
		return shop
	var result := ""
	var best := TALK_RADIUS
	for who in MARKERS:
		if (who=="toma" and schedule.indoors) or (who=="mara" and bakery.position>0):
			continue
		var dist := point.distance_to(marker(who))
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
	# At the shared oven the closest speaker gets A. If Rue arrives during
	# an order, the miller still finishes it after the usual range check.
	if result=="bess" and speaking_to!="bess" and life and life.post_closer(point,best):
		return ""
	if point.distance_to(PUB_DOOR)<best and point.z<PUB_DOOR.z:
		return "starling"
	if result.is_empty() and point.distance_to(TOMA)<TALK_RADIUS:
		return "scribe"
	return result if result else watch.near(point)

func neighbour_at(point: Vector3) -> String:
	var result := ""
	var best := Neighbours.CONTACT_RANGE
	for who in locals:
		if _in_shop(who) or (life and life.owns(who)):
			continue
		var gap := point.distance_to(marker(who))
		if gap<best:
			# A doorway is deeper than the player's reach on either side.
			# Don't talk through a closed door, rail or tree trunk.
			var eye := Vector3.UP*CHAT_HEIGHT
			var ray := PhysicsRayQueryParameters3D.create(point+eye,marker(who)+eye,STREET,[locals[who].npc.get_rid()])
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				continue
			best = gap
			result = who
	if life:
		# Each traveller still has their own validated range in life.in_reach.
		var traveller:String = life.nearest(point,best if result else TALK_RADIUS)
		if traveller:
			return traveller
	return result

