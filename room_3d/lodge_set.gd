extends RefCounted
## The Sleeping Stag. The main game builds all four guest rooms. All distances are metres.
const Architecture := preload("res://room_3d/architecture.gd")
const Fixtures := preload("res://room_3d/fixtures.gd")
const Furniture := preload("res://room_3d/furniture.gd")
const Kit := preload("res://room_3d/kit.gd")
const Resident := preload("res://room_3d/resident.gd")
const HALF_WIDTH := Architecture.WIDTH * .5
const HALF_DEPTH := Architecture.DEPTH * .5
const RISE := Architecture.HEIGHT
const WALL_DEPTH := .24
const WALL_OFFSET := -.045
const WALL_INSET := WALL_DEPTH*.5+WALL_OFFSET
const STAIR_WIDTH := 2.4
const STAIR_LEFT := HALF_WIDTH - STAIR_WIDTH
const STAIR_X := STAIR_LEFT + STAIR_WIDTH * .5
const HALL_DEPTH := 2.9
const TOP := -HALF_DEPTH + HALL_DEPTH
const FOOT := 3.3
const HALL_Z := TOP - HALL_DEPTH * .5
const BAY := (Architecture.WIDTH - STAIR_WIDTH) * .5
const FIRST_X := -HALF_WIDTH + BAY * .5
const BEDROOM_WIDTH := 6.8
const BEDROOM := Vector3(FIRST_X,RISE,-HALF_DEPTH-BEDROOM_WIDTH*.5)
const ENTRY := Vector3(FIRST_X,RISE,-HALF_DEPTH)
const DOOR_HALF := Architecture.DOOR_HALF_WIDTH
const DOOR_HEIGHT := Architecture.INSIDE_LINTEL
const STEPS := 22
const TREAD := (FOOT-TOP)/STEPS
const HIGH := RISE/STEPS
const POST_INTERVAL := 2
const RAIL_HEIGHT := 1.04
const COUNTER_HEIGHT := .86
const RISER_HEIGHT := .26
const MOSS := Color("445f3b")
const SAGE := Color("81984b")
const LINEN := Color("ffe3b6")
const PLASTER := Color("d19864")
const WALNUT := Color("552c28")
const INDIGO := Color("373155")
const OAK := Architecture.OAK
const EDGE := Architecture.EDGE
const TIMBER := Architecture.PANEL
const GOLD := Kit.GOLD
const DESK := Vector3(-4.26,0,1.08)
const KEEPER := DESK + Vector3(0,0,-1.13)
const DINING := Vector3(.22,0,-1.08)
const HEARTH := Vector3(0,0,-HALF_DEPTH+.61)
const HOUR := 7.5
const MORNING := Color("ffbf7c")
const DOOR_NAMES := ["Oak", "Acorn", "Sun", "Moon"]

var kit: Kit
var architecture := Architecture.new()
var furniture := Furniture.new()
var fixtures := Fixtures.new()
var keeper := Resident.new()
var room: Node3D
var hall: Node3D
var downstairs: Node3D
var stairs: Node3D
var hall_end: Node3D
var flights: Array[Node3D] = []
var landing: Node3D
var door: Node3D
var portal: Node3D
var gate: StaticBody3D
var doors: Array[Vector3] = []
var walls: Array[Node3D] = []
var returned_key: Node3D
var room_key: Node3D
var supper_tray: Node3D
var runner := preload("res://room_3d/lodge_runner.gd").new()
const FIRST_LOCK_LAYER := 16 # layers 1 and 2 are furniture and walls, 4 and 8 belong to town
const BED_AT := Vector3(-2.10,0,-.86)
const DESK_CHAIR := Vector3(1.04,0,-.95)
const BAGGAGE := DESK+Vector3.RIGHT*1.26
const BAGGAGE_STAND := BAGGAGE+Vector3.BACK*1.42
const JOURNAL_AT := Vector3(1.94,0,-2.08)
var live := false
const RUG_BOUNDS := AABB(-Vector3.ONE*.5,Vector3.ONE)
var rug_frames: Array[Transform3D] = []
var rooms: Array[Node3D] = []
var keys: Array[Node3D] = []
var rack_keys: Array[Node3D] = []
var gates: Array[Node3D] = []
var leaves: Array[Node3D] = []
var stools: Array[Node3D] = []
var flames: Array[Node3D] = []
var shadow := GradientTexture2D.new()

func build(host, main_game := false) -> void:
	live = main_game
	kit = host.kit
	architecture.k = kit
	shadow.fill = GradientTexture2D.FILL_RADIAL
	shadow.fill_from = Vector2(.5,.5)
	shadow.fill_to = Vector2(1,.5)
	shadow.gradient = Gradient.new()
	shadow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	_lighting(host)
	downstairs = kit.group(host,"Common room")
	room = kit.group(host,"Oak bedroom",BEDROOM)
	# The guest looks across the bed and writing desk towards a side window.
	room.rotation.y = -PI*.5
	hall = kit.group(host,"Upper landing",Vector3(0,RISE,HALL_Z))
	stairs = kit.group(host,"Staircase")
	if live:
		for i in DOOR_NAMES.size():
			if i>0:
				room = kit.group(host,DOOR_NAMES[i]+" bedroom",Vector3(
					FIRST_X+BAY*(i%2),RISE,BEDROOM.z if i<2 else TOP+BEDROOM_WIDTH*.5))
				room.rotation.y = -PI*.5 if i<2 else PI*.5
			rooms.append(room)
			_bedroom()
			keys.append(room_key)
		room = rooms[0]
		room_key = keys[0]
	else:
		_bedroom()
	_hall()
	_stairs()
	_common(host)
	if live:
		host.chairs.append_array(stools)
		for seat in host.chairs:
			seat.set_meta(&"lodge_chair",true)
	_shade(host.actor,Vector2(1.12,1.12))
	keeper.build(kit,"innkeeper",Resident.ROUTE_ROLES.find(Resident.Role.SEAMSTRESS))
	keeper.pose(0,0,false)

func _lighting(host) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1d142b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e8dcff")
	env.ambient_light_energy = .5
	world.environment = env
	host.add_child(world)
	var sun := DirectionalLight3D.new()
	host.add_child(sun)
	sun.rotation_degrees = Vector3(-58,-140,0)
	sun.light_color = Color("ffebd3")
	sun.light_energy = .68
	sun.shadow_enabled = true
	sun.shadow_opacity = .7
	sun.directional_shadow_max_distance = 32

func _lamp(root: Node3D, at: Vector3, power := 1.6, reach := 4.4, tint := MORNING) -> void:
	var light := OmniLight3D.new()
	root.add_child(light)
	light.position = at
	light.light_color = tint
	light.light_energy = power
	light.omni_range = reach
	light.omni_attenuation = 1.25
	light.light_specular = .35

func _shade(root: Node3D, size: Vector2) -> void:
	var disk := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = shadow
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(.085,.026,.026,.72)
	disk.material_override = mat
	disk.mesh = plane
	disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disk)
	disk.position.y = .035

func _block(root: Node3D, size: Vector3, at := Vector3.ZERO, perimeter := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var hit := CollisionShape3D.new()
	hit.shape = shape
	hit.position = at + Vector3.UP*size.y*.5
	body.add_child(hit)
	root.add_child(body)
	if perimeter:
		body.collision_layer = 2
	return body

func _floor(root: Node3D, size: Vector2) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://room_3d/floor.gdshader")
	mat.set_shader_parameter("room",size)
	architecture._plane(root,Vector3.ZERO,size,mat)
	kit.box(root,Vector3.DOWN*.115,Vector3(size.x,.20,size.y),TIMBER,.035)
	kit.box(root,Vector3.DOWN*.105,Vector3(size.x+.015,.025,size.y+.015),kit.BRASS)
	return mat

func _rug(root: Node3D, at: Vector3, size: Vector2, tint := MOSS) -> void:
	architecture._carpet(root,at+Vector3.UP*.013,size,tint)
	# Map a boot in game coordinates back to the actual carpet. The tailor's
	# displays are angled and nested under a shop, unlike the inn bedrooms.
	# Bake the inverse once before mesh batching. A narrow band separates floors.
	const RUG_BAND := .09
	var frame := Transform3D(Basis.from_scale(Vector3(size.x,RUG_BAND,size.y)),at)
	var part := root
	while part and part!=downstairs.get_parent():
		frame = part.transform*frame
		part = part.get_parent_node_3d()
	rug_frames.append(frame.affine_inverse())

func on_rug(point: Vector3) -> bool:
	for local in rug_frames:
		if RUG_BOUNDS.has_point(local*point):
			return true
	return false

func _window(wall: Node3D, x: float) -> MeshInstance3D:
	var pane := architecture._window(wall,x,architecture.windows.size(),false)
	var glass: ShaderMaterial = architecture.windows.back()
	glass.set_shader_parameter("sky_top",Color("667ec2"))
	glass.set_shader_parameter("horizon",Color("ffb584"))
	for side in [-1,1]:
		var drape := kit.group(wall,"Moss curtain",Vector3(x+side*1.02,0,.21))
		for fold in range(-2,3):
			var tie := Vector3(fold*.034,1.95,0)
			var top := Vector3(fold*.142,4.22,0)
			var tint := MOSS if fold%2 else SAGE
			kit.rod(drape,tie,top,.096,tint)
			kit.rod(drape,tie,Vector3(fold*.072,1.07,.05),.083,tint)
		kit.cyl(drape,Vector3(0,1.94,0),.18,.18,.10,GOLD)
	return pane

# Each wall faces local +Z. Orbit can cut away the whole wall with its fittings.
func _wall(parent: Node3D, at: Vector3, yaw: float, width: float, tint: Color,
		opening := false, scenery_only := false, half_width := DOOR_HALF, panels:Mesh = null) -> Node3D:
	var wall := kit.group(parent,"Wall",at)
	wall.rotation.y = yaw
	walls.append(wall)
	var gap := half_width if opening else 0.0
	var span := width*.5-gap
	for side in [-1,1]:
		var centre: float = side*(gap+span*.5)
		kit.box(wall,Vector3(centre,RISE*.5,-.11),Vector3(span,RISE,.22),tint)
		if not scenery_only:
			_block(wall,Vector3(span,RISE,WALL_DEPTH),Vector3(centre,0,WALL_OFFSET),true)
	if opening:
		kit.box(wall,Vector3(0,(RISE+DOOR_HEIGHT)*.5,-.11),Vector3(gap*2,RISE-DOOR_HEIGHT,.22),tint)
	if panels:
		kit._piece(wall,Vector3.ZERO,panels,null)
	else:
		_panelling(wall,width,gap)
	return wall

# Only unpainted timber and brass. Different wall colours and light rigs
# can use the same mouldings, even on opposite sides of the room.
func _panelling(wall:Node3D,width:float,gap:float) -> void:
	var span := width*.5-gap
	for side in [-1,1]:
		var centre:float = side*(gap+span*.5)
		kit.box(wall,Vector3(centre,.57,.01),Vector3(span,1.14,.10),TIMBER)
		var count := maxi(1,roundi(span/.68))
		var step := span/count
		for i in count:
			var px := centre-span*.5+step*(i+.5)
			kit.box(wall,Vector3(px,.55,.078),Vector3(step-.04,.86,.055),OAK,.025)
		for trim in [[.12,.13,.16,OAK],[1.05,.10,.16,EDGE],[1.12,.035,.17,GOLD]]:
			kit.box(wall,Vector3(centre,trim[0],.04),Vector3(span,trim[1],trim[2]),trim[3],.012)
		architecture._pillar(wall,side*(width*.5-.09))
	for trim in [[4.18,.14,OAK],[4.28,.045,kit.BRASS],[4.46,.30,TIMBER],[4.62,.06,EDGE]]:
		kit.box(wall,Vector3(0,trim[0],0),Vector3(width,trim[1],.27),trim[2],.014)

func _table(root: Node3D, at: Vector3, size: Vector3) -> Node3D:
	var table := kit.group(root,"Oak table",at)
	_block(table,size)
	var top := kit.group(table,"Tabletop",Vector3.UP*size.y)
	kit.box(top,Vector3.DOWN*.08,Vector3(size.x,.16,size.z),kit.WOOD,.04)
	kit.box(top,Vector3.DOWN*.16,Vector3(size.x-.035,.036,size.z-.035),GOLD)
	for x in [-1,1]:
		for z in [-1,1]:
			var foot := Vector3(x*(size.x*.5-.15),0,z*(size.z*.5-.15))
			kit.box(table,foot+Vector3.UP*(size.y*.5-.08),Vector3(.17,size.y-.16,.17),WALNUT,.026)
			kit.box(table,foot+Vector3.UP*.16,Vector3(.21,.065,.21),kit.BRASS,.012)
	_shade(table,Vector2(size.x+.25,size.z+.24))
	return top

func _ledger(top: Node3D, writing := false) -> Node3D:
	var brass := kit.mat(GOLD,.38,.08)
	furniture._book(kit,top,brass)
	furniture._quill(kit,kit.group(top,"Ink",Vector3(.58,0,.14) if writing else Vector3(-.56,0,-.12)),brass)
	var flame := furniture._candle(kit,top,Vector3(.77,0,-.14),.53,brass)
	_lamp(flame,Vector3.UP*.72,.67,2.3)
	return flame

func _key(parent: Node3D, at: Vector3) -> Node3D:
	var key := kit.group(parent,"Room key",at)
	var brass := kit.mat(GOLD,.5,.24)
	const LINKS := 12
	for i in LINKS:
		var a := Vector2.from_angle(i*TAU/LINKS)*.082
		var b := Vector2.from_angle((i+1)*TAU/LINKS)*.082
		kit.rod(key,Vector3(a.x,a.y,0),Vector3(b.x,b.y,0),.017,brass)
	kit.cyl(key,Vector3(0,-.21,0),.017,.017,.27,brass)
	for y in [-.30,-.34]:
		kit.box(key,Vector3(.035,y,0),Vector3(.086,.024,.034),brass)
	kit.box(key,Vector3(-.082,-.09,-.024),Vector3(.13,.19,.034),MOSS,.014).rotation.z = -.52
	return key

func _bedroom() -> void:
	_floor(room,Vector2(BEDROOM_WIDTH,BAY))
	var back := _wall(room,Vector3.FORWARD*BAY*.5,0,BEDROOM_WIDTH,INDIGO)
	_window(back,0)
	architecture._lantern(back,2.34,2.55)
	kit.batch(back)
	var left := _wall(room,Vector3.LEFT*BEDROOM_WIDTH*.5,PI*.5,BAY,INDIGO)
	architecture._lantern(left,.48,2.7)
	kit.batch(left)
	kit.batch(_wall(room,Vector3.BACK*BAY*.5,PI,BEDROOM_WIDTH,PLASTER))
	_lamp(room,Vector3(-2.53,2.55,-.5))
	_lamp(room,Vector3(2.28,2.55,-1.95))
	_lamp(room,Vector3(0,2.65,-2.11),1.05,4.2,Color("b2ceff"))
	_rug(room,Vector3(-1.76,0,-.14),Vector2(2.65,4.72))
	var bed := kit.group(room,"Oak bed",BED_AT)
	_block(bed,Vector3(1.76,.85,3.14))
	kit.box(bed,Vector3(0,.43,0),Vector3(1.73,.32,3.10),WALNUT,.048)
	kit.box(bed,Vector3(0,.64,0),Vector3(1.64,.27,2.96),LINEN,.12)
	for side in [-1,1]:
		var h := 1.36 if side < 0 else .79
		var end := Vector3(0,0,side*1.5)
		kit.box(bed,end+Vector3.UP*(h*.5+.12),Vector3(1.68,h-.24,.14),kit.WOOD,.043)
		kit.box(bed,end+Vector3.UP*h,Vector3(1.73,.085,.17),EDGE,.025)
		for x in [-.84,.84]:
			var post: Vector3 = end+Vector3.RIGHT*x
			kit.box(bed,post+Vector3.UP*(h+.15)*.5,Vector3(.15,h+.15,.15),WALNUT,.025)
			kit.box(bed,post+Vector3.UP*(h+.15),Vector3(.18,.07,.18),GOLD,.018)
	kit.box(bed,Vector3(0,.865,-1.05),Vector3(1.18,.24,.59),LINEN,.11)
	kit.box(bed,Vector3(0,.76,.41),Vector3(1.79,.22,2.05),MOSS,.09)
	const PATCH := Vector3(.337,.075,.388)
	for i in range(-2,3):
		for j in 5:
			kit.box(bed,Vector3(i*.34,.87,-.39+j*.39),PATCH,SAGE,.036)
	kit.box(bed,Vector3(0,.855,-.60),Vector3(1.81,.17,.33),LINEN,.075)
	kit.batch(bed)
	_shade(bed,Vector2(2.32,3.8))
	var top := _table(room,JOURNAL_AT,Vector3(2.13,1.02,1.03))
	flames.append(_ledger(top,true))
	# Stand the key upright on the bed side of the desk. The chair back
	# hides small, flat objects from the wake-up view.
	const HOOK := Vector3(-.66,0,-.086)
	var holder := kit.group(top,"Key stand",HOOK)
	holder.rotation.y = -PI*.29
	kit.box(holder,Vector3.UP*.044,Vector3(.51,.08,.29),WALNUT,.024)
	kit.box(holder,Vector3.UP*.431,Vector3(.48,.759,.08),GOLD,.026)
	kit.box(holder,Vector3(0,.431,.040),Vector3(.434,.71,.028),INDIGO,.012)
	kit.ball(holder,Vector3(0,.658,.095),Vector3(.047,.047,.076),GOLD)
	room_key = _key(holder,Vector3(0,.576,.106))
	room_key.scale = Vector3.ONE*1.35
	var tag := Label3D.new()
	tag.text = "Room key\n▾"
	tag.name = "Key marker"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color("ffdf87")
	tag.outline_modulate = Color("321d2b")
	tag.font_size = 42
	tag.outline_size = 11
	tag.pixel_size = .003
	room_key.add_child(tag)
	tag.global_position = holder.to_global(Vector3.UP*1.066)
	var seat := kit.group(room,"Writing chair",DESK_CHAIR)
	stools.append(seat)
	seat.rotation.y = PI*.79
	furniture.chair(kit,seat,false)
	_block(seat,Furniture.READING_SIZE)
	kit.batch(seat)

func _door_face(wall: Node3D, index: int, inside := false) -> void:
	var frame := kit.group(wall,"Door frame")
	if inside:
		frame.rotation.y = PI
		frame.position.z = -.22
	for side in [-1,1]:
		kit.box(frame,Vector3(side*(DOOR_HALF+.085),1.5,.03),Vector3(.20,3,.27),WALNUT,.028)
		kit.box(frame,Vector3(side*(DOOR_HALF+.085),2.7,.03),Vector3(.23,.088,.30),GOLD,.015)
	kit.box(frame,Vector3(0,DOOR_HEIGHT+.08,0),Vector3(2.35,.22,.32),OAK,.034)
	var plaque := kit.group(frame,"Room number",Vector3(0,3.41,.12))
	kit.box(plaque,Vector3.ZERO,Vector3(2.08,.57,.12),kit.BRASS,.045)
	kit.box(plaque,Vector3(0,0,.06),Vector3(2.02,.51,.09),MOSS if index==0 else TIMBER,.042)
	var number := Label3D.new()
	number.font = preload("res://data/theme/shop_serif.tres")
	number.font_size = 48
	number.pixel_size = .0056
	number.text = "%02d  ·  %s"%[index+1,DOOR_NAMES[index]]
	number.modulate = LINEN
	number.outline_size = 0
	number.position.z = .12
	plaque.add_child(number)

func _door(wall: Node3D, index: int) -> void:
	_door_face(wall,index)
	# Hang the door opposite the desk so the entire sweep clears the chair.
	var hinge := kit.group(wall,"Hinge",Vector3(-DOOR_HALF,0,-.11))
	var leaf := kit.group(hinge,DOOR_NAMES[index],Vector3.RIGHT*DOOR_HALF)
	const PLANKS := 9
	var width := DOOR_HALF*2/PLANKS
	for i in PLANKS:
		kit.box(leaf,Vector3((i-4)*width,DOOR_HEIGHT*.5,0),
				Vector3(width-.003,DOOR_HEIGHT,.13),OAK,.015)
	for side in [-1,1]:
		for h in [.35,2.54]:
			kit.box(leaf,Vector3(0,h,side*.077),Vector3(1.82,.15,.065),WALNUT,.016)
			for x in [-.76,.76]:
				kit.ball(leaf,Vector3(x,h,side*.116),Vector3.ONE*.037,GOLD)
		kit.ball(leaf,Vector3(.68,1.04,side*.15),Vector3.ONE*.092,GOLD)
		if index==0:
			for j in range(-1,2):
				for x in [-1,1]:
					kit.ball(leaf,Vector3(.082*x,1.91+j*.138,side*.08),
							Vector3(.117,.171,.046),GOLD).rotation.z = -.69*x
			kit.rod(leaf,Vector3(0,1.55,side*.12),Vector3(0,2.16,side*.12),.021,kit.BRASS)
		else:
			kit.star(leaf,Vector3(0,1.9,side*.085),.28,kit.BRASS,index+4)
	var block: StaticBody3D
	if live:
		# A fixed latch per doorway. Only its guest may pass, even mid-swing.
		block = _block(wall,Vector3(2*DOOR_HALF,DOOR_HEIGHT,.16),Vector3(0,0,-.11))
		block.collision_layer = FIRST_LOCK_LAYER<<index
		leaves.append(hinge)
		gates.append(wall)
		if index != 0:
			_door_face(wall,index,true)
	else:
		block = _block(leaf,Vector3(2*DOOR_HALF,DOOR_HEIGHT,.13))
	if index==0:
		door = hinge
		gate = block
		_door_face(wall,index,true)
	kit.batch(hinge)

func _hall() -> void:
	_floor(hall,Vector2(Architecture.WIDTH,HALL_DEPTH))
	_rug(hall,Vector3.ZERO,Vector2(Architecture.WIDTH-.35,1.65))
	for i in DOOR_NAMES.size():
		var back := i<2
		var centre := Vector3(FIRST_X+BAY*(i%2),0,(-1 if back else 1)*HALL_DEPTH*.5)
		var wall := _wall(hall,centre,0.0 if back else PI,BAY,PLASTER,true)
		architecture._lantern(wall,1.83,2.48)
		kit.batch(wall)
		_door(wall,i)
		doors.append(hall.to_global(centre))
		_lamp(hall,centre+Vector3(0,2.49,1 if back else -1),1.08)
	var end := _wall(hall,Vector3(STAIR_X,0,-HALL_DEPTH*.5),0,STAIR_WIDTH,INDIGO)
	_window(end,0)
	kit.batch(end)
	for side in [-1,1]:
		var wall := _wall(hall,Vector3.RIGHT*HALF_WIDTH*side,-side*PI*.5,HALL_DEPTH,INDIGO)
		if side>0:
			hall_end = wall
			kit.box(wall,Vector3(0,2.49,.06),Vector3(2.24,.67,.14),kit.BRASS,.035)
			kit.box(wall,Vector3(0,2.49,.14),Vector3(2.16,.59,.06),MOSS,.023)
			var signpost := Label3D.new()
			signpost.font = preload("res://data/theme/shop_serif.tres")
			signpost.font_size = 48
			signpost.text = "Reception"
			signpost.pixel_size = .0066
			signpost.modulate = LINEN
			signpost.outline_size = 0
			signpost.position = Vector3(-.22,2.49,.19)
			wall.add_child(signpost)
			var point := Vector3(.92,2.49,.2)
			kit.rod(wall,point-Vector3.RIGHT*.40,point,.021,GOLD)
			for up in [-1,1]:
				kit.rod(wall,point+Vector3(-.15,.12*up,0),point,.025,GOLD)
			architecture._lantern(wall,0,3.57)
		else:
			architecture._lantern(wall,0,2.55)
		kit.batch(wall)
	_lamp(hall,Vector3(STAIR_X,2.6,0))
	# The guest sees the inner face from the bed and the outer face from the hall.
	# Unlike the other doors the occupied doorway is shared by both sets.
	portal = door.get_parent()
	if live:
		# Keep the reception end wall when the hall floor cuts away over
		# the player's head. Its visibility is shared with the staircase.
		hall_end.reparent(room.get_parent())
		walls.erase(hall_end)
		for frame in gates:
			frame.reparent(room.get_parent())
			walls.erase(frame)
	else:
		portal.reparent(room.get_parent())
		walls.erase(portal)

func _stairs() -> void:
	const RUN := FOOT-TOP
	if live:
		# The rear view can see above the common-room wall beside the
		# flight. Finish its upper face without adding a gameplay collider.
		const SPAN := HALF_DEPTH-TOP
		var upper := _wall(stairs,Vector3(HALF_WIDTH,RISE,TOP+SPAN*.5),-PI*.5,SPAN,INDIGO,false,true)
		_window(upper,-SPAN*.24)
		_window(upper,SPAN*.24)
		kit.batch(upper)
	# Keep the landing lip when looking up from the hearth, without drawing
	# the full upper floor through the ground-floor camera.
	landing = kit.group(stairs,"Top landing",Vector3(STAIR_X,RISE,HALL_Z))
	_floor(landing,Vector2(STAIR_WIDTH,HALL_DEPTH))
	_rug(landing,Vector3.ZERO,Vector2(1.58,HALL_DEPTH))
	for side in [-1,1]:
		var edge: Vector3 = Vector3.RIGHT*(STAIR_WIDTH*.5-.078)*side
		kit.rod(landing,edge+Vector3(0,RAIL_HEIGHT,HALL_DEPTH*.5),
				edge+Vector3(0,RAIL_HEIGHT,-HALL_DEPTH*.5),.082,EDGE)
		for i in 4:
			kit.box(landing,edge+Vector3(0,RAIL_HEIGHT*.5,-HALL_DEPTH*.5+i*.71),
					Vector3(.12,RAIL_HEIGHT,.12),WALNUT,.012)
	kit.batch(landing)
	for i in STEPS:
		if i%POST_INTERVAL == 0:
			flights.append(kit.group(stairs,"Steps"))
		var segment: Node3D = flights.back()
		var h := (i+1)*HIGH
		var z := FOOT-(i+.5)*TREAD
		kit.box(segment,Vector3(STAIR_X,h*.5,z),Vector3(STAIR_WIDTH,h,TREAD),OAK)
		kit.box(segment,Vector3(STAIR_X,h-.035,z),Vector3(STAIR_WIDTH,.07,TREAD+.032),EDGE,.014)
		kit.box(segment,Vector3(STAIR_X,h+.01,z),Vector3(1.58,.026,TREAD+.005),MOSS)
		for side in [-1,1]:
			kit.box(segment,Vector3(STAIR_X+side*.74,h+.026,z),Vector3(.032,.008,TREAD),GOLD)
	for side in [-1,1]:
		var x: float = STAIR_X+side*(STAIR_WIDTH*.5-.078)
		# Full-height side guards keep a floating traveller on the run.
		_block(stairs,Vector3(.15,RISE*2,RUN),Vector3(x,0,(TOP+FOOT)*.5),true)
		for i in range(0,STEPS+1,POST_INTERVAL):
			var segment: Node3D = flights[mini(i/POST_INTERVAL,flights.size()-1)]
			var point := Vector3(x,HIGH*i,FOOT-i*TREAD)
			var cap := point+Vector3.UP*RAIL_HEIGHT
			kit.box(segment,point+Vector3.UP*.47,Vector3(.12,1.14,.12),WALNUT,.018)
			kit.ball(segment,cap,Vector3.ONE*.097,GOLD)
			if i<STEPS:
				kit.rod(segment,cap,cap+Vector3(0,HIGH,-TREAD)*POST_INTERVAL,.082,EDGE)
	_block(stairs,Vector3(STAIR_WIDTH,RISE-RAIL_HEIGHT,.14),Vector3(STAIR_X,0,TOP),true)
	for segment in flights:
		kit.batch(segment)

func reveal_stairs(p: Vector3, lens: Vector3) -> void:
	# Sightline to the guest's feet. Cut above them when the lens is
	# looking down a steeper slope than it can see over, including rails.
	var looking_down := lens.z < p.z and p.x > STAIR_LEFT and p.z >= TOP
	var cut := false
	if looking_down:
		var slope := (lens.y-p.y)/(p.z-lens.z)
		# A centred rear camera looks *between* the rails. Keep every
		# tread in view when the sightline already clears the stair slope.
		var between := maxf(absf(lens.x-STAIR_X),absf(p.x-STAIR_X))<STAIR_WIDTH*.5-WALL_DEPTH
		var clearance := HIGH if between else RAIL_HEIGHT
		cut = p.y + slope*(p.z-TOP) < RISE+clearance
	for i in flights.size():
		flights[i].visible = not cut or i*POST_INTERVAL*HIGH <= p.y+HIGH
	landing.visible = not hall.visible and not cut

# A shared supper remains visible when the cook leaves the lodge.
func _supper(table: Node3D) -> void:
	supper_tray = kit.group(table,"Late shift",Vector3.UP*.026)
	kit.cyl(supper_tray,Vector3.UP*.035,.31,.37,.06,GOLD,16)
	kit.cyl(supper_tray,Vector3.UP*.07,.35,.33,.028,MOSS,16)
	for i in 6:
		var biscuit := Vector3(.19,.115,0).rotated(Vector3.UP,i*TAU/6)
		kit.cyl(supper_tray,biscuit,.098,.09,.062,Color("b75829"),9)
		kit.cyl(supper_tray,biscuit+Vector3.UP*.036,.09,.081,.02,Color("f9b453"),9)
		kit.ball(supper_tray,biscuit+Vector3.UP*.05,Vector3(.038,.012,.038),Color("ad3841"))
	var pot := Vector3.UP*.14
	kit.cyl(supper_tray,pot,.069,.08,.11,LINEN)
	kit.cyl(supper_tray,pot+Vector3.UP*.068,.096,.066,.03,GOLD)
	kit.ball(supper_tray,pot+Vector3.UP*.1,Vector3.ONE*.035,kit.BRASS)
	kit.batch(supper_tray)
	supper_tray.hide()

func _common(host) -> void:
	_floor(downstairs,Vector2(Architecture.WIDTH,Architecture.DEPTH))
	_rug(downstairs,DINING,Vector2(5.5,5.4))
	_rug(downstairs,Vector3(0,0,4.45),Vector2(2.26,2.7))
	_rug(downstairs,Vector3(-4.3,0,2.5),Vector2(3.45,1.66),Color("8a373b"))
	var back := _wall(downstairs,Vector3.FORWARD*HALF_DEPTH,0,Architecture.WIDTH,PLASTER)
	for side in [-1,1]:
		if side>0:
			_window(back,side*3.47)
		architecture._lantern(back,side*1.89,2.63)
		var wall := _wall(downstairs,Vector3.RIGHT*HALF_WIDTH*side,-PI*.5*side,Architecture.DEPTH,PLASTER)
		# The right wall borders the flight. Keep fittings away from its rail.
		if side < 0:
			_window(wall,-2.38)
			_window(wall,2.38)
			architecture._lantern(wall,0,2.7)
		else:
			_window(wall,(FOOT+HALF_DEPTH)*.5)
			architecture._lantern(wall,HALL_Z,2.7)
		kit.batch(wall)
		_lamp(downstairs,Vector3(side*5.6,2.65,0))
		_lamp(downstairs,Vector3(side*3.22,2.5,-4.4),1.5,5.6)
	kit.batch(back)
	var front := _wall(downstairs,Vector3.BACK*HALF_DEPTH,PI,Architecture.WIDTH,PLASTER,true)
	architecture._door(front)
	var box := kit.group(front,"Key return",Vector3(DOOR_HALF+.85,1.12,.24))
	kit.box(box,Vector3.ZERO,Vector3(.69,.66,.24),WALNUT,.045)
	kit.box(box,Vector3(0,.27,0),Vector3(.76,.09,.29),kit.BRASS,.018)
	kit.box(box,Vector3(0,.11,.125),Vector3(.50,.083,.02),Color("1b1018"))
	var label := Label3D.new()
	label.text = "KEYS"
	label.font = preload("res://data/theme/shop_serif.tres")
	label.position = Vector3(0,-.115,.133)
	label.font_size = 46
	label.pixel_size = .0037
	label.modulate = LINEN
	label.outline_size = 0
	box.add_child(label)
	if not live:
		_block(front,Vector3(2*DOOR_HALF,DOOR_HEIGHT,.24),Vector3.ZERO,true)
	for x in [-3.8,3.8]:
		_window(front,x)
	kit.batch(front)
	var fire := kit.group(back,"Stone fireplace",back.to_local(HEARTH))
	fixtures.hearth(kit,fire)
	fixtures.set_hour(HOUR)
	_block(fire,Vector3(2.65,4.4,1.02))
	kit.batch(fire)
	_lamp(back,back.to_local(HEARTH)+Vector3(0,.84,.8),3.05,4.95,Color("ff873f"))
	var library := kit.group(back,"Library",Vector3(-5.46,0,.47))
	fixtures.bookcase(kit,library,1)
	_block(library,Vector3(2.45,3.15,.6))
	kit.batch(library)
	for point in [Vector3(-5.95,0,4.74),Vector3(3.13,0,-5.02)]:
		var pot := kit.group(downstairs,"Fern",point)
		fixtures.plant(kit,pot)
		_block(pot,Vector3(.73,1.55,.73))
		kit.batch(pot)
	var table := _table(downstairs,DINING,Vector3(1.67,.94,3.22))
	kit.box(table,Vector3(0,.009,0),Vector3(.60,.016,3.22),LINEN)
	for z in [-.94,.94]:
		furniture._candle(kit,table,Vector3(0,0,z),.47,kit.mat(GOLD,.38))
		for side in [-1,1]:
			var chair := kit.group(host,"Dining chair",DINING+Vector3(1.58*side,0,z*.79))
			chair.set_meta(&"meal_table","inn")
			chair.rotation.y = -side*PI*.5
			furniture.chair(kit,chair,false)
			_block(chair,Furniture.READING_SIZE)
			kit.batch(chair)
			_shade(chair,Vector2(1.45,1.34))
			host.chairs.append(chair)
	_supper(table)
	runner.build(kit,table)
	_lamp(downstairs,DINING+Vector3.UP*2.38,1.45,5.1)
	var desk := _table(downstairs,DESK,Vector3(3.42,COUNTER_HEIGHT,1.16))
	kit.box(desk,Vector3(0,-.50,0),Vector3(3.13,.72,.94),WALNUT,.03)
	for x in [-1,0,1]:
		kit.box(desk,Vector3(x,-.50,.48),Vector3(.93,.55,.023),OAK)
		kit.star(desk,Vector3(x,-.50,.51),.19,GOLD,8)
	kit.box(desk,Vector3(.05,.008,0),Vector3(1.53,.012,1.16),MOSS)
	_ledger(desk)
	_luggage(desk)
	kit.cyl(desk,Vector3(-1.10,.053,0),.17,.16,.106,WALNUT)
	kit.ball(desk,Vector3(-1.1,.118,0),Vector3(.14,.125,.14),GOLD)
	kit.ball(desk,Vector3(-1.10,.253,0),Vector3.ONE*.046,kit.BRASS)
	downstairs.add_child(keeper)
	var platform := kit.group(downstairs,"Clerk's step",KEEPER)
	kit.box(platform,Vector3.UP*RISER_HEIGHT*.5,Vector3(1.3,RISER_HEIGHT,1.0),OAK,.035)
	_block(platform,Vector3(1.3,RISER_HEIGHT,1.0))
	keeper.position = KEEPER + Vector3.UP*RISER_HEIGHT
	_block(keeper,Vector3(.68,1.63,.68))
	_shade(keeper,Vector2(1.25,1.25))
	var rack := kit.group(downstairs,"Room keys",KEEPER+Vector3.FORWARD*.81)
	_block(rack,Vector3(2.93,2.49,.18))
	kit.box(rack,Vector3(0,1.21,0),Vector3(2.93,2.42,.18),WALNUT,.035)
	kit.box(rack,Vector3(0,1.82,.1),Vector3(2.75,1,.045),OAK)
	kit.box(rack,Vector3(0,2.45,0),Vector3(3.02,.14,.29),EDGE,.04)
	for i in DOOR_NAMES.size():
		var hook := Vector3((i-1.5)*.65,2.12,.18)
		kit.ball(rack,hook,Vector3.ONE*.046,GOLD)
		var key := _key(rack,hook+Vector3.DOWN*.055)
		rack_keys.append(key)
		if i==0:
			returned_key = key
			key.hide()
	_lamp(downstairs,DESK+Vector3(0,2.67,.18),1.34)

func _luggage(desk: Node3D) -> void:
	# A strapped case and brass tag identify the right side of reception.
	# A player's actual goods are independent of the room number.
	var case := kit.group(desk,"Left luggage",BAGGAGE-DESK+Vector3.BACK*.14)
	kit.box(case,Vector3(0,.165,0),Vector3(.66,.33,.39),Color("784330"),.042)
	kit.box(case,Vector3(0,.294,0),Vector3(.675,.093,.41),Color("954b32"),.039)
	for x in [-.214,.214]:
		kit.box(case,Vector3(x,.176,0),Vector3(.063,.353,.418),WALNUT,.016)
		kit.box(case,Vector3(x,.23,.21),Vector3(.085,.092,.023),GOLD,.006)
		kit.rod(case,Vector3(.46*x,.31,0),Vector3(.46*x,.435,0),.021,GOLD,5)
	kit.rod(case,Vector3(-.12,.435,0),Vector3(.12,.435,0),.033,WALNUT,7)
	kit.box(case,Vector3(0,.15,.204),Vector3(.185,.13,.032),LINEN,.013)
	kit.star(case,Vector3(0,.15,.224),.056,kit.BRASS,6)
	kit.batch(case)
