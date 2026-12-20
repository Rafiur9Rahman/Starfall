extends RefCounted
## One real minute per lap. Everyone sees the same ferry from the shared
## clock, even if their render distance just brought it into view.
const TimeOfDay := preload("res://room_3d/world_time.gd")
const WEST := -53.
const EAST := 38.
const NORTH := 29.9
const TURN := 2.1
const SOUTH := NORTH+2.*TURN
const STRAIGHT := EAST-WEST
const CURVE := PI*TURN
const LAP := 2.*(STRAIGHT+CURVE)
const LAST_PASS := Vector2(-31.3,NORTH)
const HOUR := TimeOfDay.HOUR_SECONDS
const AT_WARD := HOUR*.25
const BELL_GAP := .56*TimeOfDay.SPEED
const REPLY_LENGTH := .87*BELL_GAP
const NIGHT_START := 18.0
const NIGHT_END := 6.0
const SKIN := Color("b36842")
const NIGHT_COAT := Color("235980")
const CAP := Color("172c52")
const THREAD := Color("f0b449")
const BEARD := Color("e6d2ba")
const NO_BOAT := Vector4(-999.,-999.,1.,0.)
var node: Node3D
var river: ShaderMaterial
var _reaches := 0

# The route crosses several scenery cells. Any one can bring the ferry
# in, but they all share a single pilot, wake and reflected bow lamp.
func reach(root: Node3D,town) -> void:
	_reaches += 1
	root.tree_exiting.connect(_leave_reach,CONNECT_ONE_SHOT)
	if not node:
		town._taxi(town,Transform3D(Basis.IDENTITY,Vector3(WEST,town.WATER_LEVEL,NORTH)),true)

func _leave_reach() -> void:
	_reaches -= 1
	if _reaches==0 and node and node.is_inside_tree():
		node.queue_free()

static func state(seconds: float) -> Vector4:
	var s := fposmod((seconds-AT_WARD)/HOUR*LAP+LAST_PASS.x-WEST,LAP)
	if s<STRAIGHT:
		return Vector4(WEST+s,NORTH,1,0)
	s -= STRAIGHT
	if s<CURVE:
		var theta := s/TURN
		return Vector4(EAST+TURN*sin(theta),NORTH+TURN*(1.-cos(theta)),cos(theta),sin(theta))
	s -= CURVE
	if s<STRAIGHT:
		return Vector4(EAST-s,SOUTH,-1,0)
	var t := (s-STRAIGHT)/TURN
	return Vector4(WEST-TURN*sin(t),NORTH+TURN*(1.+cos(t)),-cos(t),-sin(t))

static func signal_time(seconds: float) -> float:
	var h := seconds/HOUR
	if h<NIGHT_START and h>=NIGHT_END:
		return -HOUR
	return fposmod(seconds,HOUR)-AT_WARD

static func reply(seconds: float) -> float:
	var time := signal_time(seconds)-2.*BELL_GAP
	if time<0. or time>=2.*BELL_GAP or Settings.reduced_motion:
		return 0.
	return sin(PI*clampf(fmod(time,BELL_GAP)/REPLY_LENGTH,0.,1.))

func register(town,boat: Node3D) -> void:
	node = boat
	river = town.weather._river
	node.tree_exiting.connect(_release,CONNECT_ONE_SHOT)
	node.name = "Last Ferry"
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var k = town.kit
	# A seated pilot and tiller under a high striped awning. The stern is -X.
	var pilot: Node3D = k.group(boat,"Pilot",Vector3(-.87,.75,0))
	k.cyl(pilot,Vector3.UP*.165,.197,.144,.314,NIGHT_COAT,10)
	k.cyl(pilot,Vector3.UP*.32,.159,.155,.055,k.WINE,10)
	k.ball(pilot,Vector3(0,.52,0),Vector3(.237,.227,.24),SKIN,12)
	k.ball(pilot,Vector3(.13,.43,0),Vector3(.138,.131,.205),BEARD,10)
	k.ball(pilot,Vector3(.243,.515,0),Vector3(.052,.052,.052),SKIN,8)
	k.cyl(pilot,Vector3.UP*.715,.252,.277,.134,CAP,12)
	k.cyl(pilot,Vector3.UP*.667,.26,.26,.036,THREAD,12)
	k.cyl(pilot,Vector3.UP*.643+Vector3.RIGHT*.098,.23,.23,.032,CAP,10)
	k.star(pilot,Vector3(.278,.724,0),.057,THREAD).rotation.y = PI*.5
	for side in [-1,1]:
		k.ball(pilot,Vector3(.205,.555,side*.116),Vector3(.027,.044,.025),k.DARK,8)
		k.ball(pilot,Vector3(.03,.526,side*.235),Vector3(.057,.063,.047),SKIN,8)
		k.rod(pilot,Vector3(.04,.266,side*.12),Vector3(.27,.166,side*.152),.076,NIGHT_COAT,8)
		k.ball(pilot,Vector3(.275,.166,side*.15),Vector3.ONE*.079,SKIN,8)
		k.rod(pilot,Vector3(.06,.037,side*.092),Vector3(.235,.006,side*.092),.084,CAP,8)
		k.rod(pilot,Vector3(.235,0,side*.092),Vector3(.253,-.18,side*.092),.078,k.DARK,8)
	k.rod(pilot,Vector3(.275,.166,-.246),Vector3(.275,.166,.246),.026,THREAD,8)
	k.rod(pilot,Vector3(.275,.166,0),Vector3(.32,-.23,0),.03,k.WOOD)
	k.cyl(boat,Vector3(-1.88,1.12,0),.038,.037,1.19,k.WOOD,8)
	k.cyl(boat,Vector3(-1.88,1.48,0),.156,.052,.205,THREAD,10)
	k.ball(boat,Vector3(-1.88,1.36,0),Vector3.ONE*.046,k.BRASS,8)
	seek(town.get_parent().world_time.seconds,town.TAXI_LANTERN)

func seek(seconds: float,lantern: Vector3) -> void:
	if not node:
		return
	var p := state(AT_WARD+HOUR*.25 if Settings.reduced_motion else seconds)
	node.position.x = p.x
	node.position.z = p.y
	node.rotation.y = -atan2(p.w,p.z)
	var lamp := node.to_global(lantern)
	river.set_shader_parameter("ferry",p)
	river.set_shader_parameter("ferry_light",Vector2(lamp.x,lamp.z))

func _release() -> void:
	node = null
	river.set_shader_parameter("ferry",NO_BOAT)
	river.set_shader_parameter("ferry_light",Vector2(NO_BOAT.x,NO_BOAT.y))
	river = null
