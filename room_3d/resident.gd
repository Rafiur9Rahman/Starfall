extends Node3D
## Local, +Z-facing puppet. Town movement and dialogue own the root transform.
## Fixed meshes are batched within their joints. Only pivots move at runtime.

const INK := Color("271623")
const LEATHER := Color("673338")
const CREAM := Color("ffeac2")
const COPPER := Color("be4825")
const CHESTNUT := Color("683434")
const TEAL := Color("167979")
const MOSS := Color("385349")
const BERRY := Color("b42848")
const PEACH := Color("ffb37d")
const UMBER := Color("c57954")
const BREAD := Color("d57327")

# The town supplies the path index. Keep the red courier by the noticeboard
# and the fisherman on the quay. No random appearance changes on reload.
enum Role { SPEAKER, COURIER, FLORIST, FISHERMAN, LAMPLIGHTER, SEAMSTRESS, MECHANIC }
const ROUTE_ROLES := [
	Role.LAMPLIGHTER, Role.FLORIST, Role.COURIER,
	Role.FISHERMAN, Role.MECHANIC, Role.SEAMSTRESS,
]
# Shape only the upper body. Scaling the root would also scale the step
# length and slide the boots relative to the path.
const LOOKS := {
	Role.COURIER: {skin = Color("b66546"), hair = Color("412038"), coat = Color("cd362e"), width = 1.0, height = 1.0},
	Role.FLORIST: {skin = Color("a95337"), hair = Color("48243a"), coat = Color("ffb92f"), width = 1.07, height = 0.96},
	Role.FISHERMAN: {skin = Color("d28450"), hair = Color("ebdccc"), coat = Color("312d51"), width = 1.21, height = 1.0},
	Role.LAMPLIGHTER: {skin = Color("f1a071"), hair = Color("2d233b"), coat = Color("27244c"), width = 0.96, height = 1.09},
	Role.SEAMSTRESS: {skin = Color("ce8057"), hair = Color("ddc5c9"), coat = Color("c5596a"), width = 1.04, height = 0.92},
	Role.MECHANIC: {skin = Color("ffad79"), hair = Color("c64620"), coat = Color("285173"), width = 1.02, height = 1.0},
}
const MARIGOLD := Color("ffa620")
const NAVY := Color("24213d")
const APRON := Color("544375")
const SHAWL := Color("84254b")
const SADDLE := Color("ae582d")
const SILVER := Color("c7c5d6")
const BOOT_GREEN := Color("594333")
const FLOWER := Color("ff604e")
const WALKER_HEAD_Y := 0.614
const WALKER_ARM_SPREAD := 0.37
const WALKER_BOOT_WIDTH := 1.17
const SMILE_Y := -0.148
const CAP_BAND_Y := -0.018
const CURL_COUNT := 10
const BRIM_SIDES := 24
const SKIRT_SWEEP := 0.18
const LANTERN_GLOW := 1.65

# Body lengths and foot travel in metres.
const HIP_Y := 0.59
const SHOULDER_Y := 0.206
const HEAD_Y := 0.64
# Include the cap, hair and bun above the compact walking capsule.
const CROWN_RISE := .126
const CROWN_RADIUS := .518
const THIGH := 0.267
const CALF := 0.251
const SOLE := 0.096
const ELBOW := 0.148
const WRIST := 0.167
var umbrella := preload("res://room_3d/rain_umbrella.gd").new()
const REACH := 0.186
const STEP_LIFT := 0.072
const STEP_DROP := 0.024
const HEM_SWEEP := 0.42
const WALK_SPEED := 1.3
const WALK_BLEND := 0.14
const SPEECH_BLEND := 0.22
const BREATH_PERIOD := 3.65
const GLANCE_PERIOD := 6.8
const BLINK_PERIOD := 3.92
const BLINK_DURATION := 0.145
const GESTURE_PERIOD := 2.6
const SYLLABLE_PERIOD := 0.28
const CROWD_OFFSET := 1.37
const HEAD_TILT := -0.08
const GLANCE_YAW := 0.23
const ARM_SWING := 0.46
const SPEAKING_BEND := 1.36
const CARRY_SHOULDER := -0.28
const CARRY_ELBOW := -1.19
const EYE_Y := -0.028
const EYE_SPACING := 0.126
const MOUTH_Y := -0.166
const ORNAMENT_SIDES := 8

var _hips: Node3D
var _hem: Node3D
var _torso: Node3D
var _head: Node3D
var _eyes: Node3D
var _mouth: Node3D
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _thighs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _feet: Array[Node3D] = []
const DISTANT_POSE_SECONDS := 1.0/12.0
var animate_pose := true
var distant_pose := false
var _pose_elapsed := 0.0
var _clock := 0.0
var _phase := 0.0
var _speech := 0.0
var _walk := 0.0
var _carrying := false
var carrying_tray := false
var ledger: Node3D
var bread: Node3D
var _role := Role.SPEAKER
var _curator := false
var _registrar := false


var uniform := Color.TRANSPARENT

func build(k, who: String, variant := 0) -> void:
	for step in build_steps(k, who, variant):
		step.call()

# Shopkeepers build in one go. A hidden traveller can spread the same
# geometry and batching over several ticks as the local player approaches.
func build_steps(k, who: String, variant := 0) -> Array[Callable]:
	var baker := who == "mara"
	var scribe := who == "toma"
	_carrying = baker or scribe
	var coat := MOSS if baker else TEAL
	var skin := PEACH if baker else UMBER
	var hair := COPPER if baker else CHESTNUT
	if not (baker or scribe):
		_role = ROUTE_ROLES[posmod(variant, ROUTE_ROLES.size())]
		var look: Dictionary = LOOKS[_role]
		coat = look.coat
		skin = look.skin
		hair = look.hair
	if uniform.a>0.:
		coat = uniform
	# Nell shares the curled hair and rolled sleeves, with a guild uniform.
	_curator = who=="safi"
	_registrar = who=="nell"
	if _registrar:
		coat = TEAL
		hair = CHESTNUT
	elif who=="barkeep":
		coat = MOSS
		hair = COPPER
	elif who=="nia":
		coat = BERRY
		hair = Color("983f27")
	elif who=="safi":
		coat = Color("354694")
		hair = Color("c97b52")
		skin = Color("af6251")
	elif who=="alma":
		coat = Color("52bfa9")
		hair = Color("ffe7c2")
		skin = Color("9e573e")
	elif who=="nico":
		coat = Color("6869ab")
		hair = Color("412036")
		skin = Color("e6a469")
	elif who=="bess":
		coat = Color("b84c39")
		hair = Color("57303b")
		skin = Color("ce7452")
	elif who=="sorrel":
		coat = Color("345c66")
		hair = Color("c87045")
		skin = Color("dc8954")
	elif who=="fen":
		coat = Color("ce7b2d")
		hair = Color("713633")
		skin = Color("c97846")
	elif who=="iris":
		coat = Color("ee6180")
		hair = Color("692445")
	elif who=="dain":
		coat = Color("a33824")
		hair = Color("34304a")
		skin = Color("ae6143")
	elif who=="sela":
		coat = Color("6b4492")
		hair = Color("553057")
	elif who=="oriel":
		coat = Color("198e92")
		hair = Color("dd8244")
	elif who=="mina":
		coat = Color("2a7973")
		hair = Color("533139")
		skin = Color("bc6f4e")
	elif who=="bea":
		coat = Color("c45742")
		hair = Color("522738")
		skin = PEACH
	elif who=="orin":
		coat = TEAL
		hair = Color("bdc9dc")
		skin = PEACH
	# Stagger the crowd without consuming the campaign's random stream.
	_clock = fposmod(float(who.hash() + variant) * CROWD_OFFSET, GLANCE_PERIOD)
	_hips = k.group(self, "Hips")
	_torso = k.group(_hips, "Jacket")
	_head = k.group(_torso, "Head", Vector3.UP * HEAD_Y)
	return [
		_build_head.bind(k, skin, hair, coat, baker, scribe),
		_build_outfit.bind(k, who, skin, coat, baker, scribe),
		_batch_head.bind(k),
		_build_limbs.bind(k, skin, coat, baker, scribe),
	]

func _build_head(k, skin: Color, hair: Color, coat: Color, baker: bool, scribe: bool) -> void:
	_face(k, skin, hair, baker, scribe)
	if _role == Role.SPEAKER:
		_hair(k, hair, baker, scribe)
	else:
		_head.position.y = WALKER_HEAD_Y
		_torso.scale = Vector3(LOOKS[_role].width, LOOKS[_role].height, 1.0)
		_neighbour_hair(k, hair, coat)

func _build_outfit(k, who: String, skin: Color, coat: Color, baker: bool, scribe: bool) -> void:
	if _role == Role.SPEAKER:
		_clothes(k, coat, skin, baker, scribe)
	else:
		_outfit(k, skin, coat)
		if _curator:
			var cap: Node3D = k.group(_head,"Navigation cap",Vector3(.025,.366,-.036))
			cap.rotation.z = -.22
			k.ball(cap,Vector3(.032,.118,0),Vector3(.412,.175,.39),coat,20)
			k.cyl(cap,Vector3.UP*.065,.365,.388,.065,k.GOLD,24)
			k.cyl(cap,Vector3.UP*.082,.369,.393,.037,NAVY,24)
			k.star(cap,Vector3(.121,.116,.386),.093,k.GOLD,7)
			k.ball(cap,Vector3(.121,.116,.409),Vector3.ONE*.03,CREAM)
		elif who=="nia":
			k.cyl(_head,Vector3.UP*.46,.358,.38,.13,CREAM,18)
			for i in 7:
				var arc := TAU*i/7
				k.ball(_head,Vector3(cos(arc)*.234,.58,sin(arc)*.234),Vector3(.217,.18,.21),CREAM)
			k.ball(_head,Vector3.UP*.62,Vector3(.31,.193,.31),CREAM)
		elif who=="bess":
			# A flour-dusted apron, wheat pin and tied headscarf.
			k.box(_torso,Vector3(0,.076,.188),Vector3(.32,.39,.042),CREAM,.018)
			k.box(_torso,Vector3(0,-.052,.215),Vector3(.35,.064,.025),TEAL)
			k.star(_torso,Vector3(.083,.16,.216),.047,k.GOLD,7)
			k.ball(_head,Vector3(0,.318,-.082),Vector3(.41,.195,.37),coat,16)
			k.ball(_head,Vector3(.277,.356,-.237),Vector3(.143,.11,.136),CREAM)
		elif who=="orin":
			k.star(_head,Vector3(.16,.405,.337),.074,k.GOLD,8)

func _batch_head(k) -> void:
	k.batch_town(_head)
	# Head and sleeves must stay independent of the jacket's geometry.
	_head.set_meta(&"animated", true)

func _build_limbs(k, skin: Color, coat: Color, baker: bool, scribe: bool) -> void:
	k.batch_town(_torso)
	for side in [-1.0, 1.0]:
		_arm(k, side, skin, coat, baker, scribe)
		_leg(k, side, baker)
	pose(0.0, 0.0, false)


func _face(k, skin: Color, hair: Color, baker: bool, scribe: bool) -> void:
	k.ball(_head, Vector3.ZERO, Vector3(0.338, 0.332, 0.309), skin, 24)
	var blush := skin.lerp(BERRY, 0.31)
	_eyes = k.group(_head, "Blink", Vector3.UP * EYE_Y)
	_eyes.set_meta(&"animated", true)
	var glint = k.mat(Color("fff8df"), 0.0, 0.8)
	var rim = k.mat(k.GOLD, 0.44, 0.15)
	var lens: TorusMesh
	var glasses := scribe or _curator or _role == Role.SEAMSTRESS
	var smiling := _role in [Role.FLORIST, Role.FISHERMAN]
	if glasses:
		lens = TorusMesh.new()
		lens.inner_radius = 0.094
		lens.outer_radius = 0.113
		lens.rings = 22
		lens.ring_segments = 6
		k.rod(_head, Vector3(-0.038, -0.009, 0.325), Vector3(0.038, -0.009, 0.325), 0.012, rim)
	for side in [-1.0, 1.0]:
		var x: float = side * EYE_SPACING
		k.ball(_head, Vector3(side * 0.333, -0.056, 0), Vector3(0.059, 0.078, 0.053), skin)
		k.ball(_head, Vector3(side * 0.35, -0.052, 0.034), Vector3(0.024, 0.042, 0.02), blush)
		var cheek: Node3D = k.group(_head, "Cheek", Vector3(side * 0.182, -0.111, 0.24))
		cheek.rotation = Vector3(0.325, side * 0.545, 0)
		if _role != Role.SPEAKER:
			cheek.scale = Vector3(0.83,0.83,0.72)
			cheek.position.z -= 0.006
		k.ball(cheek, Vector3.ZERO, Vector3(0.061, 0.027, 0.01), blush)
		if baker or _role == Role.MECHANIC:
			for point in [Vector3(-0.036, 0.007, 0.009), Vector3(0.0, -0.006, 0.011), Vector3(0.019, 0.016, 0.009)]:
				k.ball(cheek, point, Vector3.ONE * 0.006, LEATHER, ORNAMENT_SIDES)
		if baker or _role == Role.FLORIST:
			k.ball(_head, Vector3(side * 0.349, -0.131, 0.022), Vector3.ONE * 0.024, rim, ORNAMENT_SIDES)
		var eye: Node3D = k.group(_eyes, "Eye", Vector3(x, 0, 0.282))
		eye.rotation.y = side * 0.34
		if smiling:
			for half in [-1, 1]:
				k.ball(eye, Vector3(half * 0.024, 0, 0.01), Vector3(0.036, 0.014, 0.012), INK).rotation.z = -half * 0.51
		else:
			k.ball(eye, Vector3.ZERO, Vector3(0.048, 0.072, 0.023), INK)
			k.ball(eye, Vector3(0, -0.032, 0.018), Vector3(0.032, 0.023, 0.006), TEAL if scribe else BREAD)
			k.ball(eye, Vector3(-0.013, 0.026, 0.021), Vector3.ONE * 0.016, glint, ORNAMENT_SIDES)
			k.ball(eye, Vector3(0.02, -0.014, 0.022), Vector3.ONE * 0.007, glint, ORNAMENT_SIDES)
		if baker:
			k.rod(eye, Vector3(side * 0.029, 0.037, 0.006), Vector3(side * 0.064, 0.058, 0.004), 0.01, INK)
		var brow: Node3D = k.ball(_head, Vector3(x, 0.078, 0.278), Vector3(0.058, 0.015, 0.015), hair.darkened(0.3))
		brow.rotation = Vector3(0, side * 0.34, side * (-0.21 if baker else 0.1))
		if _role == Role.FISHERMAN:
			brow.scale *= 1.5
		if _role in [Role.LAMPLIGHTER, Role.MECHANIC]:
			brow.rotation.z = side * 0.34
			brow.scale.y *= 1.6
		if glasses:
			var wire := MeshInstance3D.new()
			wire.mesh = lens
			wire.material_override = rim
			wire.position = Vector3(x, EYE_Y, 0.319)
			wire.rotation.x = PI * 0.5
			_head.add_child(wire)
			k.rod(_head, Vector3(side * 0.23, EYE_Y, 0.319), Vector3(side * 0.354, 0.002, 0.021), 0.01, rim)
	k.batch_town(_eyes)
	var nose := Vector3(0.077, 0.049, 0.062) if _role == Role.FISHERMAN else Vector3(0.029, 0.023, 0.024)
	k.ball(_head, Vector3(0, -0.084, 0.298), nose, skin)
	_mouth = k.group(_head, "Smile", Vector3(0, MOUTH_Y, 0.272))
	_mouth.set_meta(&"animated", true)
	if _role in [Role.COURIER, Role.FLORIST]:
		_mouth.position = Vector3(0,SMILE_Y,0.282)
		_mouth.rotation.x = 0.43
		k.ball(_mouth, Vector3.ZERO, Vector3(0.053, 0.029, 0.009), LEATHER)
		k.ball(_mouth, Vector3(0,-0.012,0.008), Vector3(0.033,0.013,0.006), FLOWER)
		for side in [-1,1]:
			k.rod(_mouth, Vector3(side*0.026,0.002,0),Vector3(side*0.059,0.023,0),0.011,LEATHER)
	else:
		k.ball(_mouth, Vector3.ZERO, Vector3(0.04, 0.013, 0.009), LEATHER)
		for side in [-1.0, 1.0]:
			k.rod(_mouth, Vector3(side * 0.027, 0, 0), Vector3(side * 0.05, 0.013, 0), 0.007, LEATHER)
	k.batch_town(_mouth)


func _hair(k, hair: Color, baker: bool, scribe: bool) -> void:
	# A swept fringe leaves space over the eyes. Side locks and the bun
	# carry the silhouette around to the rear view while crossing a street.
	var low := hair.darkened(0.24)
	var high := hair.lightened(0.14)
	k.ball(_head, Vector3(0, 0.033, -0.101), Vector3(0.369, 0.357, 0.302), low, 16)
	k.ball(_head, Vector3(0, 0.198, -0.041), Vector3(0.363, 0.215, 0.329), hair, 16)
	for side in [-1.0, 1.0]:
		var lock_height := 0.167 if baker else 0.115
		k.ball(_head, Vector3(side * 0.309, 0.061, 0.122), Vector3(0.06, lock_height, 0.083), hair).rotation.z = side * 0.11
		k.ball(_head, Vector3(side * 0.265, 0.181, 0.146), Vector3(0.102, 0.176, 0.106), hair).rotation.z = side * 0.49
	var fringe: Node3D = k.group(_head, "Fringe")
	for i in 3:
		var center := Vector3(-0.144 + i * 0.081, 0.22 + i * 0.031, 0.218 - i * 0.018)
		k.ball(fringe, center, Vector3(0.187, 0.086, 0.112), high if i == 1 else hair).rotation.z = 0.568
	k.ball(fringe, Vector3(0.154, 0.241, 0.204), Vector3(0.187, 0.094, 0.103), hair).rotation.z = -0.703
	if baker:
		k.ball(_head, Vector3(0, 0.148, -0.366), Vector3(0.196, 0.185, 0.173), hair)
		for side in [-1.0, 1.0]:
			k.ball(_head, Vector3(side * 0.056, 0.194, -0.404), Vector3(0.101, 0.146, 0.131), high).rotation.z = -0.52
			k.ball(_head, Vector3(side * 0.101, 0.062, -0.487), Vector3(0.107, 0.078, 0.036), BERRY).rotation.z = side * 0.42
			k.box(_head, Vector3(side * 0.064, -0.045, -0.437), Vector3(0.077, 0.23, 0.031), BERRY, 0.011).rotation.z = side * 0.44
		k.ball(_head, Vector3(0, 0.049, -0.509), Vector3.ONE * 0.058, BERRY)
		# Floured cheek and a tiny daisy tucked over one ear.
		k.ball(_head, Vector3(-0.208, -0.15, 0.205), Vector3(0.036, 0.013, 0.014), CREAM).rotation.y = -0.58
		for i in 5:
			var angle := TAU * i / 5.0
			var petal := Vector3(-0.307 + 0.046 * sin(angle), 0.127 + 0.046 * cos(angle), 0.217)
			k.ball(_head, petal, Vector3(0.026, 0.039, 0.026), CREAM, ORNAMENT_SIDES).rotation.z = -angle
		k.ball(_head, Vector3(-0.307, 0.127, 0.239), Vector3.ONE * 0.032, k.GOLD)
	elif scribe:
		var quill: Node3D = k.group(_head, "Quill", Vector3(0.356, 0.01, -0.012))
		quill.rotation = Vector3(-0.38, 0.13, -0.225)
		k.ball(quill, Vector3(0, 0.299, 0), Vector3(0.072, 0.202, 0.028), CREAM)
		k.rod(quill, Vector3(0, -0.072, 0.027), Vector3(0, 0.467, 0.018), 0.009, k.BRASS)
		for i in 3:
			var y := 0.201 + i * 0.068
			k.rod(quill, Vector3(0, y, 0.025), Vector3(0.059, y + 0.065, 0.021), 0.008, k.BRASS)


func _neighbour_hair(k, hair: Color, coat: Color) -> void:
	# The nape and crown meet behind the ears. Build the landmarks above
	# and behind them too, since most encounters start in the rear view.
	var shade := hair.darkened(0.18)
	k.ball(_head, Vector3(0,0.03,-0.102), Vector3(0.361,0.35,0.299), shade, 16)
	k.ball(_head, Vector3(0,0.205,-0.031), Vector3(0.36,0.181,0.311), hair, 16)
	for side in [-1,1]:
		k.ball(_head, Vector3(side*0.303,0.096,0.122), Vector3(0.067,0.148,0.094), hair).rotation.z = side*0.27
	match _role:
		Role.COURIER:
			for i in 8:
				var angle := i * TAU / 8
				k.ball(_head, Vector3(0.293*cos(angle),0.188,0.232*sin(angle)), Vector3(0.108,0.113,0.092), shade)
			for i in 3:
				k.ball(_head, Vector3(-0.171+i*0.122,0.193+i*0.04,0.234),
						Vector3(0.123,0.083,0.093), hair).rotation.z = 0.52
			var cap: Node3D = k.group(_head, "Courier cap", Vector3(0,0.299,0))
			cap.rotation.z = 0.107
			k.ball(cap, Vector3(0.027,0.081,0), Vector3(0.42,0.133,0.376), coat, 20)
			k.cyl(cap, Vector3.UP*CAP_BAND_Y, 0.386,0.396,0.053,k.GOLD,20)
			k.ball(cap, Vector3(0,0.032,0.27), Vector3(0.326,0.032,0.165), coat,16)
		Role.FLORIST:
			k.ball(_head, Vector3(0,0.352,-0.116), Vector3(0.323,0.263,0.31), shade)
			for i in CURL_COUNT:
				var angle := i * TAU / CURL_COUNT
				var curl := Vector3(0.327*cos(angle),0.106+0.157*maxf(sin(angle),0.0),0.28*sin(angle)-0.031)
				k.ball(_head, curl, Vector3.ONE*0.129, hair if i%2 else shade)
			for i in 7:
				var angle := i * TAU / 7
				k.ball(_head, Vector3(0.228*cos(angle),0.347,0.242*sin(angle)-0.062),Vector3.ONE*0.186,hair)
			_flower(k, Vector3(0.172,0.348,0.303),0.142,FLOWER)
			_flower(k, Vector3(0.342,0.231,0.229),0.103,Color("ff9772"))
			_flower(k, Vector3(-0.013,0.292,0.333),0.082,Color("ff9772"))
		Role.FISHERMAN:
			# A sloped sou'wester with a turned lip and a separate crown.
			var hat: Node3D = k.group(_head,"Oilskin",Vector3(0,0.254,-0.027))
			hat.rotation.x = -0.07
			k.cyl(hat,Vector3(0,0.112,0),0.354,0.282,0.259,MARIGOLD,BRIM_SIDES)
			k.ball(hat,Vector3(0,0.231,0),Vector3(0.286,0.086,0.277),MARIGOLD,20)
			k.cyl(hat,Vector3(0,-0.026,0),0.503,0.311,0.179,MARIGOLD,BRIM_SIDES)
			k.cyl(hat,Vector3(0,-0.113,0),0.493,0.506,0.024,k.GOLD,BRIM_SIDES)
			for side in [-1,1]:
				k.ball(_head,Vector3(side*0.284,0.041,0.16),Vector3(0.069,0.106,0.062),hair)
				k.ball(_head,Vector3(side*0.096,-0.147,0.304),Vector3(0.133,0.07,0.052),hair,16).rotation.z = -side*0.305
				k.ball(_head,Vector3(side*0.204,-0.156,0.281),Vector3(0.071,0.041,0.046), hair).rotation.z = side*0.66
		Role.LAMPLIGHTER:
			for side in [-1,1]:
				for row in 3:
					var lock := Vector3(side*(0.273-row*0.027),0.12+row*0.071,0.041)
					k.ball(_head,lock,Vector3(0.183,0.058,0.145),shade if row==0 else hair).rotation.z = side*0.37
			k.ball(_head,Vector3(-0.095,0.309,0.171),Vector3(0.254,0.156,0.153),hair,16).rotation.z = 0.53
			k.ball(_head,Vector3(0.182,0.293,0.182),Vector3(0.212,0.127,0.148),hair,16).rotation.z = -0.41
			k.ball(_head,Vector3(0.081,0.318,0.288),Vector3(0.185,0.061,0.077),SILVER,16).rotation.z = -0.55
			k.ball(_head,Vector3(0.237,0.257,0.285),Vector3(0.142,0.046,0.052),SILVER,16).rotation.z = 0.293
		Role.SEAMSTRESS:
			for side in [-1,1]:
				for i in 3:
					var lock := Vector3(side*(0.157+0.074*i),0.259-0.073*i,0.212-0.071*i)
					k.ball(_head,lock,Vector3(0.221-i*0.027,0.097,0.14),hair,16).rotation.z = -side*0.57
			k.ball(_head,Vector3(0,0.369,-0.151),Vector3(0.261,0.206,0.241),hair,16)
			for side in [-1,1]:
				k.ball(_head,Vector3(side*0.115,0.375,-0.146),Vector3(0.132,0.204,0.228),hair).rotation.z = side*0.43
				var tip := Vector3(0.36+side*0.055,0.514-side*0.044,-0.149)
				k.rod(_head,Vector3(-0.11,0.265,-0.15),tip,0.015,LEATHER)
				k.ball(_head,tip,Vector3.ONE*0.027,SADDLE)
		Role.MECHANIC:
			for i in 11:
				var angle := i * TAU/11
				var curl := Vector3(0.343*cos(angle),0.097+0.113*maxf(sin(angle),0.0),0.247*sin(angle)-0.063)
				k.ball(_head,curl,Vector3(0.126,0.075,0.119),hair).rotation.z = 0.59*cos(angle)
			for side in [-1,1]:
				k.ball(_head,Vector3(side*0.191,0.244,0.219),Vector3(0.192,0.095,0.093),hair).rotation.z = -side*0.52
				k.ball(_head,Vector3(side*0.274,0.182,-0.102),Vector3(0.194,0.073,0.141),hair).rotation.z = side*0.38
			k.ball(_head,Vector3(-0.067,0.218,0.253),Vector3(0.151,0.077,0.098),hair.lightened(0.1)).rotation.z = 0.73
			if _registrar:
				var cap: Node3D = k.group(_head,"Guild beret",Vector3(0,.32,-.02))
				cap.rotation.z = -.17
				k.cyl(cap,Vector3.ZERO,.39,.41,.066,NAVY,24)
				k.cyl(cap,Vector3.UP*.034,.406,.41,.017,k.GOLD,24)
				k.ball(cap,Vector3(-.055,.112,-.04),Vector3(.5,.167,.43),TEAL,20)
				k.star(cap,Vector3(.115,.117,.386),.103,k.GOLD,8)
				return
			var band: Node3D = k.group(_head,"Goggles",Vector3(0,0.224,0))
			band.rotation.x = -0.29
			k.cyl(band,Vector3.ZERO,0.397,0.391,0.062,LEATHER,20)
			for side in [-1,1]:
				var cup: Node3D = k.group(band,"Rim",Vector3(side*0.141,0,0.307))
				cup.rotation = Vector3(-0.25,side*0.28,0)
				k.cyl(cup,Vector3.ZERO,0.128,0.12,0.121,SADDLE,20).rotation.x = PI*0.5
				k.cyl(cup,Vector3(0,0,0.064),0.132,0.123,0.047,k.GOLD,20).rotation.x = PI*0.5
				k.cyl(cup,Vector3(0,0,0.09),0.101,0.101,0.018,k.mat(Color("38416d"),0.39),20).rotation.x = PI*0.5
				k.ball(cup,Vector3(-0.034,0.042,0.102),Vector3(0.037,0.013,0.007),SILVER).rotation.z = 0.58


func _flower(k, at: Vector3, radius: float, color: Color) -> void:
	var blossom: Node3D = k.group(_head,"Blossom",at)
	blossom.rotation.y = at.x
	for i in 5:
		var a := TAU*i/5
		k.ball(blossom,Vector3(sin(a),cos(a),0)*radius*0.58,Vector3(0.34,0.47,0.31)*radius,color).rotation.z = -a
	k.ball(blossom,Vector3(0,0,radius*0.22),Vector3.ONE*radius*0.36,k.GOLD)


func _outfit(k, skin: Color, coat: Color) -> void:
	var shirt := CREAM if _role in [Role.FLORIST, Role.MECHANIC] else coat
	k.cyl(_torso,Vector3.UP*0.258,0.106,0.12,0.177,skin)
	k.ball(_torso,Vector3.UP*0.089,Vector3(0.228,0.22,0.176),shirt,16)
	k.cyl(_torso,Vector3.UP*0.045,0.211,0.224,0.135,shirt,16).scale.z = 0.808
	match _role:
		Role.COURIER:
			_flare(k,coat,0.251,0.126,k.GOLD)
			k.ball(_torso,Vector3.UP*0.242,Vector3(0.254,0.081,0.214),CREAM,16).rotation.z = 0.061
			k.box(_torso,Vector3(-0.023,0.102,0.182),Vector3(0.076,0.177,0.029),CREAM,0.013).rotation.z = -0.154
			for i in 3:
				k.ball(_torso,Vector3(0.098,0.124-i*0.076,0.171+i*0.009),Vector3.ONE*0.024,k.GOLD)
			for z in [-1,1]:
				k.rod(_torso,Vector3(0.151,0.244,z*0.126),Vector3(-0.186,-0.057,z*0.2),0.024,SADDLE)
			var bag: Node3D = k.group(_torso,"Mailbag",Vector3(-0.171,-0.073,0.205))
			bag.rotation = Vector3(-0.19,-0.34,-0.144)
			k.box(bag,Vector3.ZERO,Vector3(0.269,0.209,0.097),SADDLE,0.027)
			k.box(bag,Vector3(0,0.046,0.05),Vector3(0.272,0.105,0.044),Color("d48545"),0.019)
			k.ball(bag,Vector3(0,-0.006,0.078),Vector3.ONE*0.025,k.GOLD)
		Role.FLORIST:
			_flare(k,coat,0.398,0.321,MARIGOLD)
			_straps(k,APRON)
			k.box(_torso,Vector3(0,0.063,0.166),Vector3(0.303,0.191,0.049),APRON,0.02)
			k.box(_hem,Vector3(0,-0.132,0.259),Vector3(0.374,0.313,0.054),APRON,0.026).rotation.x = -0.48
			k.box(_hem,Vector3(0,-0.126,0.304),Vector3(0.19,0.123,0.037),APRON.lightened(0.15),0.018).rotation.x = -0.48
			for side in [-1,1]:
				var bud := Vector3(side*0.062,0.017+side*0.022,0.243)
				k.rod(_hem,Vector3(side*0.024,-0.088,0.28),bud,0.009,MOSS)
				k.ball(_hem,bud,Vector3.ONE*0.029,CREAM)
				k.ball(_hem,Vector3(side*0.088,-0.025,0.262),Vector3(0.02,0.045,0.014),Color("71964f")).rotation.z = -side*0.873
			k.ball(_torso,Vector3(0,0,-0.18),Vector3(0.188,0.036,0.045),APRON)
		Role.FISHERMAN:
			_flare(k,coat,0.31,0.192,NAVY)
			k.box(_torso,Vector3(0,0.166,0.152),Vector3(0.217,0.158,0.05),CREAM,0.015)
			for i in 2:
				k.box(_torso,Vector3(0,0.132+i*0.074,0.181),Vector3(0.215,0.032,0.014),NAVY)
			k.cyl(_torso,Vector3(0,0.22,-0.059),0.234,0.291,0.119,NAVY,16).scale.z = 0.71
			for side in [-1,1]:
				k.box(_torso,Vector3(side*0.146,0.159,0.159),Vector3(0.122,0.248,0.057),coat.lightened(0.11),0.023).rotation.z = -side*0.57
				for i in 2:
					k.ball(_torso,Vector3(side*0.109,0.042-i*0.104,0.18+i*0.027),Vector3.ONE*0.029,k.GOLD)
		Role.LAMPLIGHTER:
			_flare(k,coat,0.327,0.344,k.GOLD)
			k.cyl(_torso,Vector3(0,0.224,-0.103),0.185,0.279,0.125,coat,16).scale.z = 0.58
			for side in [-1,1]:
				var lapel: Node3D = k.group(_torso,"Lapel",Vector3(side*0.158,0.222,0.117))
				lapel.rotation = Vector3(-0.11,side*0.28,-side*0.918)
				k.box(lapel,Vector3.ZERO,Vector3(0.128,0.303,0.117),coat.lightened(0.06),0.024)
				k.box(lapel,Vector3(-side*0.055,0,0.058),Vector3(0.014,0.298,0.016),k.GOLD)
			k.rod(_torso,Vector3(-0.189,0.302,0.168),Vector3(0.082,0.137,0.201),0.013,k.GOLD)
			k.rod(_torso,Vector3(0.082,0.137,0.201),Vector3(-0.115,0,0.179),0.013,k.GOLD)
			k.star(_torso,Vector3(-0.053,0.145,0.213),0.078,k.GOLD,8)
			k.ball(_torso,Vector3(-0.053,0.145,0.232),Vector3.ONE*0.035,MARIGOLD)
			k.cyl(_torso,Vector3.ZERO,0.228,0.226,0.065,LEATHER,16).scale.z = 0.86
			k.box(_torso,Vector3(0,0,0.203),Vector3(0.101,0.074,0.026),k.BRASS,0.01)
			for side in [-1,1]:
				k.rod(_hem,Vector3(0,-0.02,0.195),Vector3(side*0.141,-0.35,0.263),0.012,k.BRASS)
			_lantern(k)
		Role.SEAMSTRESS:
			_flare(k,coat,0.392,0.329,SHAWL)
			k.ball(_torso,Vector3.UP*0.254,Vector3(0.235,0.064,0.196),SHAWL)
			k.cyl(_torso,Vector3.UP*0.164,0.383,0.256,0.205,SHAWL,20).scale.z = 0.775
			k.cyl(_torso,Vector3.UP*0.064,0.388,0.376,0.023,k.GOLD,20).scale.z = 0.775
			for side in [-1,1]:
				var fold := Vector3(side*0.151,0.139,0.237)
				k.rod(_torso,Vector3(0,0.204,0.241),fold,0.013,k.GOLD)
				k.rod(_torso,fold,Vector3(side*0.288,0.078,0.187),0.013,k.GOLD)
			k.ball(_torso,Vector3(0,0.191,0.243),Vector3.ONE*0.048,k.GOLD)
			k.box(_hem,Vector3(0,-0.125,0.259),Vector3(0.349,0.303,0.049),CREAM,0.02).rotation.x = -0.48
			k.ball(_hem,Vector3(0,-0.069,0.299),Vector3.ONE*0.095,MARIGOLD,16)
			for i in range(-2,3):
				var thread: Node3D = k.ball(_hem,Vector3(i*0.025,-0.05,0.331),Vector3(0.012,0.084,0.055),k.GOLD)
				thread.rotation.z = -0.41
			k.box(_hem,Vector3(0,-0.17,0.341),Vector3(0.25,0.166,0.108),Color("f2bf8d"),0.032).rotation.x = -0.24
			k.rod(_hem,Vector3(0.036,-0.024,0.379),Vector3(0.078,-0.146,0.424),0.012,MARIGOLD)
			k.rod(_hem,Vector3(0.078,-0.146,0.424),Vector3(0.057,-0.195,0.421),0.012,MARIGOLD)
		Role.MECHANIC:
			_straps(k,coat)
			k.box(_torso,Vector3(0,0.059,0.155),Vector3(0.292,0.211,0.049),coat,0.018)
			k.box(_torso,Vector3(0,0.083,0.183),Vector3(0.15,0.079,0.024),coat.lightened(0.1),0.01)
			k.ball(_torso,Vector3(0,-0.038,0),Vector3(0.224,0.106,0.176),coat)
			k.cyl(_torso,Vector3.ZERO,0.236,0.23,0.073,LEATHER,16).scale.z = 0.89
			k.box(_torso,Vector3(0,0,0.211),Vector3(0.111,0.086,0.037),k.BRASS,0.015)
			k.box(_torso,Vector3(0,0,0.229),Vector3(0.069,0.047,0.012),LEATHER)
			if _registrar:
				k.star(_torso,Vector3(0,.091,.204),.062,k.GOLD,8)
				_flare(k,NAVY,.3,.32,k.GOLD)
				k.batch_town(_hem)
				return
			var wrench: Node3D = k.group(_torso,"Spanner",Vector3(0.156,-0.019,0.207))
			wrench.rotation.z = 0.316
			k.box(wrench,Vector3.ZERO,Vector3(0.041,0.231,0.034),SILVER,0.013)
			k.ball(wrench,Vector3.UP*0.088,Vector3(0.061,0.031,0.021),SILVER)
			for side in [-1,1]:
				k.box(wrench,Vector3(side*0.049,0.118,0),Vector3(0.03,0.068,0.033),SILVER,0.013).rotation.z = -side*0.289
			k.box(wrench,Vector3(0,0,0.021),Vector3(0.072,0.054,0.018),SADDLE,0.008)
	if _hem:
		k.batch_town(_hem)


func _flare(k, fabric: Color, width: float, drop: float, trim: Color) -> void:
	_hem = k.group(_hips,"Hem")
	k.cyl(_hem,Vector3.DOWN*drop*0.5,width,0.222,drop,fabric,20).scale.z = 0.88
	k.cyl(_hem,Vector3.DOWN*drop,width,width,0.019,trim,20).scale.z = 0.88


func _straps(k, cloth: Color) -> void:
	for side in [-1,1]:
		var shoulder := Vector3(side*0.143,0.261,0)
		for face in [-1,1]:
			var end := Vector3(side*0.117,0.115,face*0.154)
			k.rod(_torso,shoulder,end,0.031,cloth)
		k.rod(_torso,Vector3(side*0.117,0.115,-0.154),Vector3(-side*0.11,-0.01,-0.174),0.028,cloth)
		k.ball(_torso,Vector3(side*0.114,0.131,0.177),Vector3.ONE*0.024,k.GOLD)


func _lantern(k) -> void:
	# An emissive pane reads at street distance without adding a moving light.
	var lamp: Node3D = k.group(_hem,"Lantern",Vector3(0.146,-0.179,0.286))
	var glass = k.mat(Color("ffb536"),0.0,LANTERN_GLOW)
	for side in [-1,1]:
		k.rod(lamp,Vector3(0,0.207,-0.151),Vector3(side*0.039,0.181,-0.058),0.012,k.BRASS)
		k.rod(lamp,Vector3(side*0.039,0.181,-0.058),Vector3.UP*0.119,0.012,k.BRASS)
	k.cyl(lamp,Vector3.UP*0.103,0.112,0.041,0.073,k.BRASS,6)
	k.cyl(lamp,Vector3.DOWN*0.093,0.106,0.11,0.034,LEATHER,6)
	k.cyl(lamp,Vector3.ZERO,0.092,0.092,0.166,glass,6)
	for i in 6:
		var a := (i+0.5)*TAU/6
		var edge := Vector3(sin(a),0,cos(a))*0.091
		k.rod(lamp,edge+Vector3.DOWN*0.081,edge+Vector3.UP*0.08,0.012,LEATHER)
	for side in [-1,1]:
		k.rod(lamp,Vector3(-side*0.045,-0.078,0.094),Vector3(side*0.045,0.078,0.094),0.008,SADDLE)


func _clothes(k, coat: Color, skin: Color, baker: bool, scribe: bool) -> void:
	k.cyl(_torso, Vector3.UP * 0.256, 0.099, 0.115, 0.164, skin)
	k.ball(_torso, Vector3.UP * 0.098, Vector3(0.214, 0.212, 0.162), coat)
	var hem := -0.265 if baker else -0.132
	var width := 0.327 if baker else 0.253
	var fabric: Color = BERRY if baker else coat
	var skirt := _torso
	if not baker:
		_hem = k.group(_hips, "Coattails")
		skirt = _hem
	k.cyl(skirt, Vector3.UP * hem * 0.5, width, 0.185, -hem, fabric, 16).scale.z = 0.87
	k.cyl(skirt, Vector3.UP * hem, width, width, 0.025, CREAM if baker else k.BRASS, 16).scale.z = 0.87
	k.cyl(_torso, Vector3.UP * 0.004, 0.21, 0.212, 0.059, LEATHER, 16).scale.z = 0.86
	if baker:
		# The bib sits above the gathered apron. The bow ties at the back.
		k.box(_torso, Vector3(0, 0.08, 0.166), Vector3(0.256, 0.203, 0.049), CREAM, 0.023)
		k.box(_torso, Vector3(0, -0.109, 0.213), Vector3(0.29, 0.267, 0.056), CREAM, 0.026).rotation.x = -0.418
		k.box(_torso, Vector3(0, -0.136, 0.261), Vector3(0.147, 0.103, 0.022), k.CREAM, 0.01).rotation.x = -0.418
		for side in [-1.0, 1.0]:
			k.rod(_torso, Vector3(side * 0.101, 0.115, 0.163), Vector3(side * 0.135, 0.24, 0.072), 0.024, LEATHER)
			k.ball(_torso, Vector3(side * 0.105, 0.139, 0.192), Vector3.ONE * 0.016, k.GOLD)
			k.ball(_torso, Vector3(side * 0.073, 0, -0.206), Vector3(0.082, 0.05, 0.036), CREAM).rotation.z = side * 0.47
		k.ball(_torso, Vector3.UP * 0.226, Vector3(0.241, 0.069, 0.179), coat)
		k.star(_torso, Vector3(0, 0.223, 0.183), 0.042, k.GOLD)
	else:
		k.box(_torso, Vector3(0, 0, 0.181), Vector3(0.092, 0.062, 0.025), k.GOLD, 0.012)
		for i in 3:
			k.ball(_torso, Vector3(0, 0.067 + i * 0.052, 0.157), Vector3.ONE * 0.016, k.GOLD)
		var scarf: Color = Color("982553") if scribe else k.CREAM
		k.ball(_torso, Vector3.UP * 0.235, Vector3(0.235, 0.067, 0.192), scarf).rotation.z = 0.082
		k.box(_torso, Vector3(-0.121, 0.139, 0.149), Vector3(0.081, 0.203, 0.045), scarf, 0.017).rotation.z = -0.284
		k.star(_torso, Vector3(-0.092, 0.213, 0.185), 0.046, k.GOLD)
		k.rod(_torso, Vector3(-0.149, 0.21, -0.106), Vector3(0.159, -0.033, -0.176), 0.026, LEATHER)
		k.box(_torso, Vector3(0.132, -0.044, -0.162), Vector3(0.173, 0.153, 0.092), LEATHER, 0.024)
		k.box(_torso, Vector3(0.132, -0.035, -0.214), Vector3(0.042, 0.04, 0.017), k.GOLD, 0.006)


func _arm(k, side: float, skin: Color, coat: Color, baker: bool, scribe: bool) -> void:
	var shoulder_x := 0.216 if _role == Role.SPEAKER else 0.235
	var shoulder: Node3D = k.group(_torso, "Shoulder", Vector3(side * shoulder_x, SHOULDER_Y, 0))
	var rolled := _role in [Role.FLORIST,Role.MECHANIC]
	var sleeve := CREAM if baker or scribe or rolled or _role == Role.SEAMSTRESS else coat
	var hand := LEATHER if _role == Role.MECHANIC else skin
	var cuff := BERRY if baker else coat
	if _role == Role.MECHANIC:
		cuff = SADDLE
	elif _role in [Role.FLORIST, Role.SEAMSTRESS]:
		cuff = CREAM
	var upper := SHAWL if _role == Role.SEAMSTRESS else sleeve
	k.ball(shoulder, Vector3.DOWN * 0.055, Vector3(0.094, 0.114, 0.099), upper)
	k.cyl(shoulder, Vector3.DOWN * 0.126, 0.082, 0.093, 0.058, upper)
	k.batch_town(shoulder)
	var forearm: Node3D = k.group(shoulder, "Elbow", Vector3.DOWN * ELBOW)
	k.ball(forearm, Vector3.ZERO, Vector3.ONE * 0.072, skin if rolled else sleeve)
	k.cyl(forearm, Vector3.DOWN * 0.064, 0.062, 0.075, 0.143, skin if baker or rolled else sleeve)
	if _role != Role.FLORIST:
		k.cyl(forearm, Vector3.DOWN * 0.108, 0.071, 0.075, 0.048, cuff)
		k.cyl(forearm, Vector3.DOWN * 0.132, 0.075, 0.075, 0.015, k.GOLD)
	k.ball(forearm, Vector3.DOWN * WRIST, Vector3(0.073, 0.081, 0.066), hand)
	k.ball(forearm, Vector3(-side * 0.046, -WRIST, 0.044), Vector3(0.036, 0.041, 0.032), hand)
	if side > 0 and _carrying:
		var parcel: Node3D = k.group(forearm, "Goods", Vector3(-0.028, -WRIST, 0.092))
		# Counter the bent elbow so the item rides upright in the palm.
		parcel.rotation = Vector3(-CARRY_SHOULDER - CARRY_ELBOW, -0.19, -0.17)
		# Batch each prop separately so a break can change what is in hand.
		if scribe:
			ledger = k.group(forearm,"Register")
			ledger.transform = parcel.transform
			_ledger(k,ledger)
			ledger.set_meta(&"animated",true)
			k.batch_town(ledger)
		bread = parcel
		_loaf(k,bread)
		bread.set_meta(&"animated",true)
		k.batch_town(bread)
		show_bread(baker)
	k.batch_town(forearm)
	_arms.append(shoulder)
	_elbows.append(forearm)


## A small takeaway rides in the right palm. Keep the left hand free
## for a rain canopy, and release the arm when the bag is gone.
func carry_bag(parcel: Node3D, packed: bool) -> void:
	if parcel.get_parent()!=_elbows[1]:
		parcel.reparent(_elbows[1],false)
		parcel.position = Vector3(-.028,-WRIST,.084)
		parcel.rotation = Vector3(-CARRY_SHOULDER-CARRY_ELBOW,-.15,-.16)
	_carrying = packed
	parcel.visible = packed

func show_bread(value: bool) -> void:
	bread.visible = value
	if ledger:
		ledger.visible = not value


func _loaf(k, parcel: Node3D) -> void:
	parcel.rotation.z -= 0.26
	k.ball(parcel, Vector3.UP * 0.103, Vector3(0.111, 0.237, 0.096), BREAD, 16)
	for i in 3:
		var y := 0.085 + 0.066 * i
		k.ball(parcel, Vector3(0, y, 0.089 - i * 0.005), Vector3(0.071, 0.017, 0.014), k.CREAM).rotation.z = 0.31
	k.cyl(parcel, Vector3.DOWN * 0.02, 0.084, 0.122, 0.145, CREAM)
	k.cyl(parcel, Vector3.DOWN * 0.014, 0.113, 0.117, 0.03, BERRY)
	k.star(parcel, Vector3(0, -0.01, 0.123), 0.04, k.GOLD)


func _ledger(k, parcel: Node3D) -> void:
	k.box(parcel, Vector3.UP * 0.071, Vector3(0.215, 0.276, 0.058), CREAM, 0.012)
	for side in [-1.0, 1.0]:
		k.box(parcel, Vector3(0, 0.071, side * 0.041), Vector3(0.236, 0.29, 0.028), k.INDIGO, 0.009)
	k.box(parcel, Vector3(0.101, 0.071, 0), Vector3(0.045, 0.294, 0.114), LEATHER, 0.012)
	k.star(parcel, Vector3(-0.018, 0.071, 0.058), 0.071, k.GOLD, 6)
	for y in [-0.029, 0.166]:
		k.box(parcel, Vector3(0.101, y, 0), Vector3(0.051, 0.021, 0.119), k.GOLD, 0.005)


func _leg(k, side: float, baker: bool, trousers := INK, boots := LEATHER) -> void:
	var leg: Node3D = k.group(_hips, "Leg", Vector3.RIGHT * side * 0.115)
	var knee: Node3D = k.group(leg, "Knee", Vector3.DOWN * THIGH)
	var boot: Node3D = k.group(knee, "Boot", Vector3.DOWN * CALF)
	var cloth := CREAM if baker else trousers
	var leather := BOOT_GREEN if _role == Role.FISHERMAN else boots
	var width := 0.071 if _role == Role.SPEAKER else 0.095
	if _role == Role.MECHANIC:
		cloth = LOOKS[_role].coat
	k.cyl(leg, Vector3.DOWN * THIGH * 0.5, width, width, THIGH, cloth)
	k.ball(knee, Vector3.ZERO, Vector3.ONE * (width + 0.002), cloth)
	k.cyl(knee, Vector3.DOWN * 0.058, 0.066, 0.073, 0.128, cloth)
	k.cyl(knee, Vector3.DOWN * 0.179, 0.077, 0.093, 0.169, leather)
	var trim: Color = cloth.lightened(0.2) if _role == Role.MECHANIC else k.BRASS
	k.cyl(knee, Vector3.DOWN * 0.097, 0.096, 0.096, 0.031, trim)
	k.box(boot, Vector3(0, -0.012, 0.032), Vector3(0.174, 0.145, 0.243), leather, 0.049)
	k.box(boot, Vector3(0, -SOLE + 0.018, 0.032), Vector3(0.177, 0.036, 0.247), INK, 0.014)
	if _role != Role.SPEAKER:
		boot.scale.x = WALKER_BOOT_WIDTH
	# Boots turn independently of the knee during a step.
	k.batch_town(boot)
	boot.set_meta(&"animated",true)
	k.batch_town(knee)
	_thighs.append(leg)
	_knees.append(knee)
	_feet.append(boot)


func head_in_view_line(from:Vector3,to:Vector3) -> bool:
	if not _head or not is_visible_in_tree():
		return false
	var point := _head.global_position+Vector3.UP*CROWN_RISE
	return point.distance_squared_to(Geometry3D.get_closest_point_to_segment(point,from,to))<CROWN_RADIUS*CROWN_RADIUS

func pose(delta: float, speed: float, talking: bool) -> void:
	if not animate_pose:
		_pose_elapsed = 0.0
		return
	_pose_elapsed += delta
	if distant_pose and _pose_elapsed < DISTANT_POSE_SECONDS:
		return
	_apply_pose(_pose_elapsed,speed,talking)
	if umbrella.open:
		umbrella.hold(self,_arms[0],_elbows[0],WRIST)
	_pose_elapsed = 0.0

func _apply_pose(delta: float, speed: float, talking: bool) -> void:
	_clock += delta
	var stride_scale := sqrt(clampf(speed / WALK_SPEED, 0.0, 1.0))
	_walk = move_toward(_walk, stride_scale, delta / WALK_BLEND)
	_speech = move_toward(_speech, float(talking), delta / SPEECH_BLEND)
	# A slower walk has both shorter steps and lower cadence. The product
	# still matches travel over the two grounded half-cycles per stride.
	if stride_scale > 0.0:
		_phase = fposmod(_phase + speed * delta / (4.0 * REACH * stride_scale), 1.0)
	var swing := cos(_phase * TAU) * _walk
	var motion := 0.0 if Settings.reduced_motion else 1.0
	var breath := sin(TAU * _clock / BREATH_PERIOD) * motion
	var glance := sin(TAU * _clock / GLANCE_PERIOD) * motion
	var emphasis := sin(TAU * _clock / GESTURE_PERIOD) * motion * _speech
	var blink := fposmod(_clock, BLINK_PERIOD) / BLINK_DURATION
	_eyes.scale.y = 1.0 - 0.94 * sin(PI * minf(blink, 1.0)) * motion
	_mouth.scale.y = 1.0 + _speech * (1.0 + motion * sin(TAU * _clock / SYLLABLE_PERIOD))
	_hips.position.y = HIP_Y - STEP_DROP * swing * swing
	if _hem:
		# Let the short jacket follow the moving thigh. Shearing keeps the
		# upper seam pinned to the belt while the shoulders counter-rotate.
		var sweep := SKIRT_SWEEP if _role in [Role.FLORIST,Role.SEAMSTRESS,Role.LAMPLIGHTER] else HEM_SWEEP
		_hem.basis.y = Vector3(0, 1, -sweep * _walk)
	_torso.position.y = breath * 0.009
	_torso.rotation = Vector3(_walk * 0.05, -0.11 * swing, 0.02 * breath)
	_head.rotation = Vector3(HEAD_TILT + emphasis * 0.061,
			0.078 * swing + GLANCE_YAW * glance * (1.0 - _speech), -0.064 * emphasis)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var carry := _carrying and i == 1
		if carrying_tray:
			_arms[i].rotation = Vector3(-.53,0,side*.028)
			_elbows[i].rotation.x = -1.08
		elif carry:
			_arms[i].rotation = Vector3(CARRY_SHOULDER + swing * 0.059, 0, 0.18)
			_elbows[i].rotation.x = CARRY_ELBOW - emphasis * 0.066
		else:
			var gesture := _speech if i == 0 else 0.0
			var reach := -0.072 - side * swing * ARM_SWING - gesture * 0.44
			var spread := 0.31 if _role == Role.SPEAKER else WALKER_ARM_SPREAD
			_arms[i].rotation = Vector3(reach, 0, side * (spread + 0.21 * gesture + breath * 0.034))
			_elbows[i].rotation.x = -0.147 - gesture * SPEAKING_BEND - emphasis * 0.29
		_step(i, fposmod(_phase + i * 0.5, 1.0))


func _step(i: int, phase: float) -> void:
	# Lock the stance sole to the ground and solve the bent knee above it.
	var t := maxf(0.0, phase * 2.0 - 1.0)
	var travel := 1.0 - 2.0 * minf(phase * 2.0, 1.0) + 2.0 * smoothstep(0.0, 1.0, t)
	var z := REACH * travel * _walk
	var down := _hips.position.y - SOLE - STEP_LIFT * sin(t * PI) * _walk
	var cos_knee := (down * down + z * z - THIGH * THIGH - CALF * CALF) / (2.0 * THIGH * CALF)
	var bend := acos(clampf(cos_knee, -1.0, 1.0))
	var flex := atan2(z, down) + atan2(CALF * sin(bend), THIGH + CALF * cos(bend))
	_thighs[i].rotation.x = -flex
	_knees[i].rotation.x = bend
	_feet[i].rotation.x = flex - bend

func bandage(k) -> void:
	for band in 4:
		var ring: MeshInstance3D = k.cyl(_knees[0],Vector3.DOWN*(.109+band*.038),.103,.103,.046,CREAM if band%2 else Color("e1cba4"))
		ring.rotation.z = .072 if band%2 else -.072

func rest_ankle(delta: float, talking: bool) -> void:
	cafe_pose(delta,talking)
	_thighs[0].rotation.x = -1.47
	_knees[0].rotation.x = .52
	_feet[0].rotation.x = .38
	for i in 2:
		_arms[i].rotation.x += .28
		_elbows[i].rotation.x += .29

func cafe_pose(delta: float, talking: bool) -> void:
	pose(delta,0,talking)
	_hips.position.y = .68
	_torso.rotation.x = .13
	for i in 2:
		_thighs[i].rotation.x = -1.42
		_knees[i].rotation.x = 1.55
		_feet[i].rotation.x = -.13
		_arms[i].rotation.x -= .38
		_elbows[i].rotation.x -= .88
func counter_work(phase: float) -> void:
	var reach := .5+.5*sin(phase*1.62)
	_torso.rotation.x += reach*.11
	_head.rotation.x -= .16
	_arms[0].rotation.x -= .45+.18*reach
	_arms[1].rotation.x -= .64-.16*reach
	_elbows[0].rotation.x -= .57
	_elbows[1].rotation.x -= .73
