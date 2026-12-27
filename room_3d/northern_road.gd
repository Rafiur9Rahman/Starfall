extends RefCounted
## Public street furniture and a personal route. Geometry may stream out,
## but the arch posts and the bridge parapets stay solid for every player.
const Layout := preload("res://room_3d/town_layout.gd")
const Kit := preload("res://room_3d/kit.gd")
const TEAL := preload("res://room_3d/frontage.gd").GUILD_TEAL
const TILE := Color("37315e")
const FRAME := Color("713738")
const SUN := Layout.Suncrest
const COPING := Color("d59b78")
const PIER := Color("756175")
const GATE_HALF := SUN.GATE_HALF
const ARCH_HEIGHT := 5.2
const POST_WIDTH := .54
const BRIDGE_WIDTH := Layout.NORTH_BANK_GAP*2
const BRIDGE := Vector3(Layout.NORTH_END.x,0,Layout.NORTH+.65)
const GUILD := Vector3(Layout.GUILD_X,0,-5.6)
const REACHED := 1.0
const LANE := Layout.ROAD_WIDTH*.45
const Foliage := preload("res://room_3d/tree_foliage.gd")
# Lateral offsets from the arch, kept outside the walking lane.
const VERGE := [Vector2(-7.4,2.85),Vector2(-5.2,3.49),Vector2(-9.7,.6),Vector2(-4.9,-1.5),
	Vector2(-6.5,-4.8),Vector2(-8.4,-5.25),Vector2(-5.7,-9.68),Vector2(-5.25,-11.1),
	Vector2(6.25,4.74),Vector2(8.45,4.13),Vector2(5.55,1.64),Vector2(6.95,-.11),
	Vector2(8.22,-1.68),Vector2(5.15,-4.49),Vector2(6.78,-5.16),Vector2(5.15,-10.35)]
const AT_DOOR := 1.85
# This pin is on the paving in front of the produce, not on the basket.
const AT_BASKET := .38
const GUILD_ROUTE := [Vector2(16,-2),Vector2(Layout.GUILD_X,-2),Vector2(GUILD.x,GUILD.z)]
const AROUND_BLOCK := [Vector2(Layout.GUILD_X,-2),Vector2(40,-1),Vector2(40,-14),Vector2(34,-18)]
const BAY_COUNT := 6
const BAY_LENGTH := SUN.SPAN/BAY_COUNT
const COURSES := 6
# The joint stagger repeats every two rows and the tint every four.
const STONE_PATTERN := [Color("b58173"),Color("bc887b"),Color("a77974"),Color("c49082")]
const PAVING_ROWS := 4
const STONES_ACROSS := 9
const PARAPET := .5
const BEACON_COLOUR := Color("62dfff")
const BEACON_RANGE := 5.4
const BEACON_ENERGY := 1.45
const BEACON_POINT := BRIDGE+Vector3(-SUN.HALF_DECK,2.44,0)
const GLOW_OFFSET := Vector3.BACK*.60
var _glow: OmniLight3D
var _beacon: Node3D
var _lit := false
var k: Kit
var route := ""
var stops: Array = []
var index := 0
var meters := 0.

func directions(action: String) -> String:
	index = 0
	if action=="find_guild":
		route = "guild"
		stops = GUILD_ROUTE
		return "Turn left out of the lodge. Pass the bakery and look for teal banners beside Toma’s shop."
	route = "bridge"
	stops = AROUND_BLOCK + Layout.NORTH_ROUTE
	stops.append(Vector2(BRIDGE.x,BRIDGE.z))
	return "Go round the east end of the guild. Follow the teal banners to the bridge."

var pending_pin := ""
const MISSIONS := {"guild":"Find the guild by Toma’s shop","bridge":"Follow the banners to the bridge","apple":"Find the apple basket","mara":"Visit Mara at the Honey Loaf"}

func pin(action: String) -> void:
	pending_pin = action

func depart(town, forage) -> void:
	if pending_pin=="road":
		directions("find_bridge")
	elif pending_pin in ["bakery","orchard"]:
		index = 0
		route = "mara" if pending_pin=="bakery" else "apple"
		var end: Vector3 = town.MARA if route=="mara" else forage.spots[0].stand
		stops = [Vector2(GUILD.x,-2),Vector2(end.x,-2),Vector2(end.x,end.z)]
	pending_pin = ""

func mission() -> String:
	return MISSIONS[route]

func waypoint(at: Vector3) -> Vector2:
	var here := Vector2(at.x,at.z)
	# Walking across a junction or taking a shortcut can skip a turn.
	for i in range(stops.size()-1,index-1,-1):
		var end := i==stops.size()-1
		var arrival := AT_BASKET if route=="apple" else AT_DOOR
		if here.distance_to(stops[i]) <= (arrival if end else REACHED):
			index = i+1
			break
	if index>=stops.size():
		route = ""
		return Vector2.INF
	# Accept either side of the road if the player has already rounded a
	# turn. A small arrival radius alone would send them back for a missed pin.
	for i in range(stops.size()-1,index,-1):
		var near := Geometry2D.get_closest_point_to_segment(here,stops[i-1],stops[i])
		if here.distance_to(near)<LANE and near.distance_to(stops[i-1])>REACHED:
			index = i
			break
	return _turn(here,stops,index)

# The compass points to this turn. The HUD quotes the distance to the
# named destination, using the same short chain of turns as the compass.
func _turn(here:Vector2,path:Array,step:int) -> Vector2:
	meters = here.distance_to(path[step])
	for i in range(step+1,path.size()):
		meters += path[i-1].distance_to(path[i])
	return path[step]

func _at(point: Vector2) -> Vector3:
	return Vector3(point.x,0,point.y)

# Door-to-door paths stay on the market paving and round the east end of
# the guild. Project onto the path on every approach so a detour or a
# reconnect can skip turns without replaying a stale sequence of markers.
var _evening_paths := {}

func _evening_routes(town) -> void:
	var mat: Vector3 = town.marker("loaf")
	var lane: float = GUILD_ROUTE[0].y
	var home := Vector2(town.DOOR.x,town.DOOR.z)
	var corner := Vector2(home.x,lane)
	var bakery := [home,corner,Vector2(mat.x,lane),Vector2(mat.x,mat.z)]
	_evening_paths.loaf = bakery
	_evening_paths.door = bakery.duplicate()
	_evening_paths.door.reverse()
	var road := AROUND_BLOCK+Layout.NORTH_ROUTE+[Vector2(BRIDGE.x,BRIDGE.z)]
	_evening_paths.bridge = [home,corner,GUILD_ROUTE[0]]+road
	road.reverse()
	_evening_paths.guild = road+[Vector2(GUILD.x,GUILD.z)]

func evening_turn(position: Vector3, goal: String) -> Vector2:
	if not _evening_paths.has(goal):
		return Vector2.INF
	var here := Vector2(position.x,position.z)
	var path: Array = _evening_paths[goal]
	var nearest := INF
	var next := 1
	for i in range(1,path.size()):
		var point := Geometry2D.get_closest_point_to_segment(here,path[i-1],path[i])
		var gap := here.distance_squared_to(point)
		if gap<=nearest:
			nearest = gap
			next = i
	if here.distance_to(path[next])<=REACHED:
		next += 1
	# In the final stretch use the destination's exact interaction point.
	return _turn(here,path,next) if next<path.size()-1 else Vector2.INF

func build(town) -> void:
	k = town.kit
	_evening_routes(town)
	var gate := _at(Layout.NORTH_GATE)
	for side: int in [-1,1]:
		var post := gate+Vector3.RIGHT*GATE_HALF*side
		town._block(town,Vector3(.9,ARCH_HEIGHT,.9)).position = post
		town._pool(post+Vector3(0,2.4,.65),Color("ffb466"),1.8,5.0)
	town.reserve_plot(Rect2(Layout.NORTH_GATE-Vector2(5,3),Vector2(10,6)))
	town.reserve_plot(Rect2(Layout.NORTH_END-Vector2(6,4),Vector2(12,8)))
	# Keep the full width of the opening. Overlap the end caps on both
	# banks, so a sprint or a dismount cannot slip into the channel.
	for side: int in [-1,1]:
		var rail := Vector3(BRIDGE.x+side*SUN.HALF_DECK,0,Layout.NORTH-SUN.SPAN*.5)
		town._block(town,Vector3(PARAPET,1.2,SUN.SPAN+1.7)).position = rail
		town._pool(rail+Vector3(0,2.1,-SUN.SPAN*.5),Color("ffb466"),1.65,5.)
	# Keep the light with the permanent lamps. It fades before the Low
	# view limit, even when another guest lights it from across town.
	_glow = OmniLight3D.new()
	_glow.name = "North bridge light"
	_glow.light_color = BEACON_COLOUR
	_glow.light_energy = BEACON_ENERGY
	_glow.omni_range = BEACON_RANGE
	_glow.position = BEACON_POINT+GLOW_OFFSET
	_glow.visible = _lit
	town._fade_light(_glow)
	town.add_child(_glow)
	_gate_garden(town)
	_paving(town)
	town.stream.detail(Layout.NORTH_GATE,"Northern gate",_arch)
	town.stream.detail(Layout.NORTH_END,"North Bridge",_crossing.bind(town))
	# Keep the deck, left and right parapets on separate frames.
	for side: int in [-1,1]:
		town.stream.detail(Layout.NORTH_END,"Bridge parapet",_parapet.bind(side))
	for point: Vector2 in [Vector2(28.35,-22),Vector2(27.8,-42.5),Vector2(44.7,-54),Vector2(32.3,-70.5)]:
		town.reserve_plot(Rect2(point,Vector2.ONE))
		town._block(town,Vector3(.45,3,.45)).position = _at(point)
		town.stream.detail(point,"Road pennant",_pennant.bind(point))

func _banner(root: Node3D, at: Vector3, scale: float) -> void:
	var banner := k.group(root,"North star",at)
	banner.scale = Vector3.ONE*scale
	k.rod(banner,Vector3(-.98,0,0),Vector3(.98,0,0),.06,k.BRASS)
	k.box(banner,Vector3.DOWN*.89,Vector3(1.48,1.78,.06),TEAL)
	for side: int in [-1,1]:
		k.box(banner,Vector3(.68*side,-.89,0),Vector3(.05,1.78,.08),k.GOLD)
		k.box(banner,Vector3(.37*side,-1.78,0),Vector3(.52,.52,.06),TEAL).rotation.z=PI*.25
		k.star(banner,Vector3(0,-.93,.06*side),.56,k.GOLD).scale.y=1.23

func _pennant(root: Node3D, point: Vector2) -> void:
	var pole := _at(point)
	k.cyl(root,pole+Vector3.UP*1.82,.13,.1,3.64,FRAME,8)
	k.cyl(root,pole+Vector3.UP*.23,.22,.18,.46,PIER,8)
	k.ball(root,pole+Vector3.UP*3.68,Vector3.ONE*.16,k.BRASS)
	_banner(root,pole+Vector3(0,3.44,.13),.77)
	k.batch_town(root)

func _gate_garden(town) -> void:
	# One wind-responsive model, with the same size and angle at each plot.
	var garden := k.group(town,"Verge prototype")
	var patch := Foliage.new()
	patch.undergrowth()
	patch.plant(k,garden)
	var poses := []
	for i in VERGE.size():
		var scale := .86+.23*sin(i*4.8)
		var basis := Basis(Vector3.UP,i*Foliage.GOLDEN_ANGLE).scaled(Vector3.ONE*scale)
		poses.append(Transform3D(basis,_at(Layout.NORTH_GATE+VERGE[i])))
	town.stream.prepare(k,garden,poses)

func _arch(root: Node3D) -> void:
	var gate := _at(Layout.NORTH_GATE)
	var glow := k.lantern(Color("ffbc50"),1.75)
	for side: int in [-1,1]:
		var foot := gate+Vector3.RIGHT*side*GATE_HALF
		k.box(root,foot+Vector3.UP*ARCH_HEIGHT*.5,Vector3(POST_WIDTH,ARCH_HEIGHT,POST_WIDTH),FRAME)
		for y in [.3,.86]:
			k.box(root,foot+Vector3.UP*y,Vector3(.9,.54,.9),PIER,.06)
		k.box(root,foot+Vector3.UP*1.18,Vector3(.71,.13,.71),k.BRASS)
		var lamp := foot+Vector3(0,2.9,.56)
		k.box(root,lamp,Vector3(.38,.62,.38),glow,.04)
		for y in [-.35,.35]:
			k.box(root,lamp+Vector3.UP*y,Vector3(.48,.11,.48),FRAME)
		k.box(root,foot+Vector3(0,3.48,.3),Vector3(.14,.14,.76),k.BRASS)
		k.rod(root,foot+Vector3.UP*3.61,foot+Vector3(-side*1.66,ARCH_HEIGHT,0),.18,FRAME,8)
		var roof := gate+Vector3(0,ARCH_HEIGHT+.46,.56*side)
		k.box(root,roof,Vector3(2*GATE_HALF+1,.23,1.29),TILE).rotation.x=side*.45
		k.box(root,foot+Vector3.UP*(ARCH_HEIGHT+.77),Vector3.ONE*.43,k.GOLD,.055)
	k.box(root,gate+Vector3.UP*ARCH_HEIGHT,Vector3(2*GATE_HALF+.83,.4,1.95),FRAME)
	k.box(root,gate+Vector3.UP*(ARCH_HEIGHT+.77),Vector3(2*GATE_HALF+1,.15,.25),k.BRASS)
	_banner(root,gate+Vector3(0,ARCH_HEIGHT+.12,1.03),.88)
	k.batch_town(root)

func _planter(root: Node3D, foot: Vector3, foliage: Foliage) -> void:
	k.cyl(root,foot+Vector3.UP*.17,.23,.31,.34,FRAME,8)
	k.cyl(root,foot+Vector3.UP*.33,.33,.33,.1,TEAL,8)
	k.cyl(root,foot+Vector3.UP*.385,.314,.314,.027,k.BRASS,8)
	var soil := foot+Vector3.UP*.398
	foliage.plant(k,root,soil,.44)
	for n in 7:
		var offset := Vector3.FORWARD.rotated(Vector3.UP,n*Foliage.GOLDEN_ANGLE)
		var peak := soil+offset*.236+Vector3.UP*(.14+.139*sin(n*1.9))
		k.rod(root,soil,peak,.019,Color("497344"),5)
		k.ball(root,peak,Vector3(.097,.081,.097),Color("ff6952") if n%2 else Color("ffdf79"),7)

func _paving(town) -> void:
	# Bake one complete colour pattern. The nearest cells then only need
	# instance transforms, even when the player returns from the mill.
	var strip := k.group(town,"Paving prototype")
	var course := BAY_LENGTH/COURSES
	for row in PAVING_ROWS:
		var start := Vector3.FORWARD*(row+.5)*course
		var joints := STONES_ACROSS+row%2
		var width := BRIDGE_WIDTH/joints
		for n in joints:
			var centre := start+Vector3.RIGHT*(width*(n+.5)-BRIDGE_WIDTH*.5)
			var tint: Color = STONE_PATTERN[(row*3+n)%STONE_PATTERN.size()]
			k.box(strip,centre+Vector3.DOWN*.065,Vector3(width-.014,.13,course-.013),tint,.016)
	var poses := []
	assert((BAY_COUNT*COURSES)%PAVING_ROWS==0)
	for row in range(0,BAY_COUNT*COURSES,PAVING_ROWS):
		poses.append(Transform3D(Basis.IDENTITY,_at(SUN.MOUTH)+Vector3.FORWARD*row*course))
	town.stream.prepare(k,strip,poses)

func _crossing(root: Node3D, town) -> void:
	var middle := _at(SUN.MOUTH)+Vector3.FORWARD*SUN.SPAN*.5
	k.box(root,middle+Vector3.DOWN*.33,Vector3(BRIDGE_WIDTH,.55,SUN.SPAN),PIER)
	k.cyl(root,BEACON_POINT+Vector3.DOWN*1.46,.23,.16,1.8,FRAME,8)
	k.batch_town(root)
	_build_beacon(root)
	var post := k.group(root,"Bridge notice",BRIDGE+Vector3(SUN.HALF_DECK+.53,0,.15))
	k.box(post,Vector3.UP*1.08,Vector3(.21,2.16,.24),FRAME)
	k.box(post,Vector3.UP*1.84,Vector3(3.25,.84,.18),k.GOLD,.05)
	for face: int in [-1,1]:
		k.box(post,Vector3(0,1.84,.08*face),Vector3(3.12,.73,.1),TEAL)
		var title := "SUNCREST   1,080 m" if face>0 else "STARFALL"
		var label: Label3D = town._text(post,title,Vector3(0,1.84,.14*face),.0055 if face>0 else .0075,false)
		label.rotation.y = 0 if face>0 else PI
	k.batch_town(post)
	town.valley.roadside.register_sign(post,3.25,2.26)

func _parapet(root: Node3D, side: int) -> void:
	var shore := _at(SUN.MOUTH)
	var foliage := Foliage.new()
	foliage.undergrowth()
	var edge := shore+Vector3.RIGHT*SUN.HALF_DECK*side
	for i in BAY_COUNT:
		var foot := edge+Vector3.FORWARD*BAY_LENGTH*(i+.5)
		k.box(root,foot,Vector3(PARAPET,1.54,BAY_LENGTH),PIER)
		k.box(root,foot+Vector3.UP*.80,Vector3(.61,.16,BAY_LENGTH-.02),COPING,.032)
	for i in BAY_COUNT+1:
		var pier := edge+Vector3.FORWARD*i*BAY_LENGTH
		k.box(root,pier,Vector3(.72,2.06,.69),PIER,.045)
		k.box(root,pier+Vector3.UP*1.06,Vector3(.83,.16,.81),COPING,.025)
		if i==2 or i==BAY_COUNT-2:
			_planter(root,pier+Vector3.UP*1.14,foliage)
		if i==BAY_COUNT:
			k.cyl(root,pier+Vector3.UP*1.42,.12,.081,.6,k.DARK,8)
			k.box(root,pier+Vector3.UP*1.86,Vector3(.38,.51,.38),k.lantern(Color("ffc155"),2.1),.04)
			k.cyl(root,pier+Vector3.UP*2.26,.46,.09,.31,TILE,4)
			for x in [-1,1]:
				for z in [-1,1]:
					k.box(root,pier+Vector3(.19*x,1.86,.19*z),Vector3(.045,.55,.045),k.DARK)
	k.batch_town(root)

func set_beacon(lit: bool) -> void:
	_lit = lit
	if is_instance_valid(_glow):
		_glow.visible = lit
	# The guest who lit the lamp may be outside the host's streaming radius.
	if is_instance_valid(_beacon):
		_beacon.visible = lit

func _build_beacon(root: Node3D) -> void:
	var housing := k.group(root,"North light",BEACON_POINT)
	k.cyl(housing,Vector3.DOWN*.54,.25,.34,.39,FRAME,8)
	for side: int in [-1,1]:
		k.cyl(housing,Vector3.UP*.39*side,.45,.45,.1,k.BRASS,8)
		for z in [-1,1]:
			k.cyl(housing,Vector3(side*.25,0,z*.25),.034,.034,.78,k.GOLD,6)
	k.cyl(housing,Vector3.UP*.62,.55,.08,.37,TILE,8)
	k.ball(housing,Vector3.UP*.84,Vector3.ONE*.1,k.GOLD)
	k.batch(housing)
	_beacon = k.group(housing,"Wick")
	k.ball(_beacon,Vector3.ZERO,Vector3(.25,.36,.25),k.lantern(BEACON_COLOUR,2.4))
	k.star(_beacon,Vector3.BACK*.37,.36,k.lantern(Color("d1ffff"),2.1))
	_beacon.visible = _lit
