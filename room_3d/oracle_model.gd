extends Node3D
## Floor origin, facing +Z. The controller owns translation and facing. All
## animation here is local to the puppet, including the shift onto the seat.

signal landed(boot: Node3D, speed: float)

const Looks := preload("res://room_3d/character_look.gd")
const Head := preload("res://room_3d/character_head.gd")
const Garment := preload("res://room_3d/character_outfit.gd")
const INK := Color("120c26")
const NIGHT := Color("211946")
const TROUSERS := Color("373369")
const SADDLE := Color("984737")
const LEATHER := Color("642e37")
const EYE := Color("ffae2b")
const LIGHT := Color("fff9b5")

# Bone lengths and the seated pose in metres. The hips move toward the
# front of the cushion to give the shins room to hang over its edge.
const HIP_HEIGHT := 0.62
const HIP_WIDTH := 0.131
const THIGH := 0.315
const SHIN := 0.236
const SOLE := 0.11
const NECK := 0.308
const HOOD_SCALE := 0.92
const SHOULDER_Y := 0.212
const SEAT_OFFSET := Vector3(0, 0.61, 0.267)
const SEATED_KNEE := 1.2
const SEATED_TOE := 0.47
const ELBOW := 0.127
const WRIST := .179
var umbrella := preload("res://room_3d/rain_umbrella.gd").new()
const SEATED_ARM := -1.02
const SEATED_SPREAD := 0.13
const LAP_DIRECTION := Vector3(-0.78, 0.22, 0.62)
const SEATED_LEAN := -0.073
const SEATED_COAT_DROP := 0.37
const SEATED_CAPE_DROP := 0.47
# Forearm directions in local torso space for a seated guest taking a bite.
const Meals := preload("res://room_3d/meal_plan.gd")
const BITE_TIME := Meals.EAT_SECONDS/Meals.BITES
const REACH_PLATE := Vector3(-.36,.57,.75)
const TO_FACE := Vector3(-.72,.64,.31)
var dining := false
var _elapsed_food := 0.0

const DANGLE_AMOUNT := 0.049
const DANGLE_SECONDS := 2.73

# Gait distances are measured from the standing ankle. Stance is the
# fraction of one full left/right cycle that each sole spends grounded.
const WALK := 2.65
const BASE_RUN := 4.9
const RUN_MULTIPLIER := 1.5
const RUN := BASE_RUN * RUN_MULTIPLIER
const GAIT_BLEND_SECONDS := 0.105
const RUN_BLEND_SECONDS := 0.18
# Steps per second = speed * stance / reach. The long rolling walk has a
# brief double support. Only the run has a flight between successive steps.
const WALK_REACH := 0.38
const RUN_REACH := 0.29
const WALK_STANCE := 0.51
# A shorter ground contact gives a longer stride at the same full-run
# cadence. Otherwise the faster run would jump from four to six steps/s.
const RUN_STANCE := 0.236 / RUN_MULTIPLIER
const WALK_DIP := 0.058
const RUN_HIP_CENTER := 0.59
const RUN_HIP_BOUNCE := 0.043
const HEEL := -0.0925
const TOE := 0.1805
const LAND_PITCH := -0.35
const PUSH_PITCH := 0.61
const FOOT_FLAT := 0.22
const PUSH_START := 0.65
# Swing keys are (ankle forward in metres, sole clearance, boot pitch).
# Contact is solved separately so the planted heel or toe stays put.
const WALK_KICK := Vector3(-0.247,0.043,0.58)
const WALK_PASS := Vector3(0.018,0.073,0.1)
const WALK_EXTEND := Vector3(0.347,0.042,-0.35)
const KICK := Vector3(-0.368,0.188,1.0)
const KNEE_DRIVE := Vector3(0.067,0.117,0.33)
const REACH_OUT := Vector3(0.343,0.089,-0.35)
const KICK_TIME := 0.21
const DRIVE_TIME := 0.56
const EXTEND_TIME := 0.835
# Tangent rates in metres per normalized swing, independent of frame rate.
const WALK_RECOVERY_RATE := 0.59
const PASS_RATE := 1.31
const DRIVE_RATE := 1.67
const LAND_DROP_RATE := 0.46
const ARM_SWING := 0.5
const ARM_REST := -0.104
const ARM_SPREAD := 0.236
const ARM_BREATH := 0.044
const WALK_ARM_REST := 0.105
const WALK_ARM_SPREAD := 0.35
const WALK_ELBOW := -0.25
const WALK_PUMP := 0.13
const RUN_ARM_SWING := 0.83
const RUN_ARM_REST := 0.37
const RUN_ARM_SPREAD := 0.51
const RUN_ELBOW := -1.05
const RUN_PUMP := 0.275
const ELBOW_LAG := 0.38
const RUN_LEAN := 0.2
const RUN_TWIST := 0.156
const RUN_CLOAK_LIFT := 0.125
const RUN_CLOAK_WAVE := 0.032
const WALK_CLOAK_LENGTH := 0.91
const RUN_CLOAK_LENGTH := 0.855
const CLOAK_WIDTH := 0.91
const CLOAK_LAG := 0.93
const COAT_OPEN := 0.49
const COAT_KNEE_START := 0.26
const COAT_KNEE_FULL := 1.08
const COAT_DROP := 0.211
const COAT_WIDTH := 0.317
const COAT_DEPTH := 0.225
const COAT_WAIST := 0.02
const SHOULDER_TURN := 0.135
const SHOULDER_LEAD := 0.28
const HIP_SWAY := 0.026
const WEIGHT_ROLL := 0.05
# Turn response is visual only. Positive yaw steers toward local +X.
const TURN_RESPONSE := 16.0
const TURN_BANK := 0.19
const TURN_LOOK := 0.28
const TURN_CAPE := 0.24
const HEAD_STABILIZATION := 0.72
const HEAD_TILT := -0.028
const HEAD_NOD := 0.025
const HEAD_ROLL := 0.036
const CAPE_FLARE := 0.37
const CAPE_BREATH := 0.043
const CAPE_SWING := 0.049
const BREATH_SECONDS := 3.4
const BREATH_RISE := 0.009
const BLINK_SECONDS := 4.65
const BLINK_DURATION := 0.15

# Half contour, from the point above the eyes to the chin. Sweeping this
# contour over the crown makes one closed hood, including the inset face.
const ARCH := [
	Vector2(0, 1), Vector2(0.23, 0.958), Vector2(0.46, 0.878),
	Vector2(0.71, 0.738), Vector2(0.91, 0.56), Vector2(1, 0.352),
	Vector2(0.978, 0.218), Vector2(0.85, 0.118), Vector2(0.59, 0.042),
	Vector2(0.31, 0.012), Vector2(0, 0),
]
const MOON_STEPS := 20
const MOON_TIP := PI * 0.67
const MOON_CURVE := 0.017
const MOON_DEPTH := 0.018
const PANEL_SEGMENTS := 8
const CAPE_PLEATS := 12

var _hips: Node3D
var _body: Node3D
var _head: Node3D
var _eyes: Node3D
var _tails: Array[Node3D] = []
var _cape: Node3D
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _lap_poses: Array[Quaternion] = []
var _thighs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _boots: Array[Node3D] = []
var _gold: StandardMaterial3D
var _dye: Dictionary
var _garment: Garment
var _clock := 0.0
var _stride := 0.0
var _movement := 0.0
var _run_mix := 0.0
var _turn := 0.0


func build(k, slot := 0, look: Dictionary = {}) -> void:
	if look.is_empty():
		look = Looks.fallback(slot)
	_dye = Looks.DYES[look.dye]
	_gold = k.mat(k.GOLD, 0.37, 0.22)
	_garment = Garment.new(k, look.outfit, _dye, Looks.SKIN[look.skin], _gold)
	_hips = k.group(self, "Hips")
	_body = k.group(_hips, "Body")
	_cape = k.group(_body, "Cape", Vector3(0, 0.238, -0.054))
	_head = k.group(_body, "Hood", Vector3.UP * NECK)
	_head.scale = Vector3.ONE * HOOD_SCALE
	if look.hair == Looks.HOOD:
		_hood(k)
	else:
		_eyes = Head.new().build(k, _head, look)
	_clothes(k)
	for side: float in [-1.0, 1.0]:
		_coat_tail(k,side)
		_arm(k, side)
		_leg(k, side)
	pose(0.0, 0.0, 0.0)


func _hood(k) -> void:
	var face := _arch(0.277, 0.031, 0.432, 0.349, 0.066)
	var shadow := _arch(0.288, 0.025, 0.45, 0.385, 0.077)
	var braid := _arch(0.305, 0.018, 0.472, 0.401, 0.08)
	var edge := _arch(0.324, 0.011, 0.495, 0.396, 0.083)
	var brow := _arch(0.398, -0.014, 0.653, 0.283, 0.047)
	var crown := _arch(0.449, -0.019, 0.752, 0.113, 0.013)
	var fold := _arch(0.411, 0.002, 0.782, -0.085, -0.011)
	var back := _arch(0.324, 0.047, 0.674, -0.252, -0.038)
	var nape := _arch(0.195, 0.151, 0.549, -0.344, -0.028)
	var hood := _panel(_head, "Cowl")
	_band(hood, _point(face.size(), Vector3(0, 0.235, 0.37)), face, k.mat(INK))
	_band(hood, face, shadow, k.mat(NIGHT))
	_band(hood, shadow, braid, k.mat(k.BRASS))
	_band(hood, braid, edge, _gold)
	var cloth: Material = k.mat(_dye.cloth)
	_band(hood, edge, brow, cloth)
	_band(hood, brow, crown, cloth)
	_band(hood, crown, fold, cloth)
	_band(hood, fold, back, cloth)
	_band(hood, back, nape, cloth)
	_band(hood, nape, _point(nape.size(), Vector3(0, 0.354, -0.363)), cloth)

	_eyes = k.group(_head, "Eyes", Vector3(0, 0.234, 0.359))
	for side: int in [-1, 1]:
		var eye := Vector3(side * 0.11, 0, 0)
		k.ball(_eyes, eye, Vector3(0.05, 0.083, 0.027), k.mat(EYE, 0.0, 1.1))
		k.ball(_eyes, eye + Vector3(0, 0.004, 0.014), Vector3(0.039, 0.068, 0.02), k.mat(LIGHT, 0.0, 2.1))
		_pin(k, edge, brow, side * 3, 0.049)
		_pin(k, brow, crown, side * 2, 0.026)
		_pin(k, crown, fold, side * 5, 0.057)
		_pin(k, fold, back, side * 3, 0.038)
		_pin(k, back, nape, side * 5, 0.033)
	_moon(k, Vector3(0, 0.585, 0.342), Vector3(-0.62, 0, 0), 0.089)
	_moon(k, Vector3(0, 0.349, -0.361), Vector3(0, PI, 0), 0.136)


func _arch(width: float, low: float, high: float, depth: float, sweep: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	var count := (ARCH.size() - 1) * 2
	for i in count:
		var uv: Vector2 = ARCH[mini(i, count - i)]
		var x := uv.x if i < ARCH.size() else -uv.x
		points.append(Vector3(x * width, lerpf(low, high, uv.y), depth - sweep * x * x))
	return points


# The stars sit on the actual facets so the embroidery stays flush in profile.
func _pin(k, a: PackedVector3Array, b: PackedVector3Array, i: int, radius: float) -> void:
	var normal := (a[i+1] - a[i-1]).cross(b[i] - a[i]).normalized()
	var pin: Node3D = k.star(_head, (a[i] + b[i]) * 0.5 + normal * 0.005, radius, _gold)
	pin.basis = Basis.looking_at(normal, Vector3.UP, true)


func _moon(k, centre: Vector3, tilt: Vector3, radius: float) -> void:
	var emblem: Node3D = k.group(_head, "Crescent", centre)
	emblem.rotation = tilt
	var outer := PackedVector3Array()
	var inner := PackedVector3Array()
	for i in MOON_STEPS + 1:
		var t := 1.0 - 2.0 * i / MOON_STEPS
		var angle := MOON_TIP * t
		var tip := Vector3(sin(angle), -cos(angle), 0)
		# Keep the same tips but hollow out the lower arc.
		var inset := Vector3(sin(MOON_TIP) * sin(PI * t / 2.0), -cos(MOON_TIP) - cos(PI * t / 2.0), 0)
		# Both edges turn back into the fabric as the hood curves away.
		outer.append(tip * radius + Vector3.FORWARD * MOON_CURVE * tip.x * tip.x)
		inner.append(inset * radius + Vector3.FORWARD * MOON_CURVE * inset.x * inset.x)
	var moon := _panel(emblem, "Moon")
	var underside := PackedVector3Array()
	var inside := PackedVector3Array()
	for p in outer:
		underside.append(p + Vector3.FORWARD * MOON_DEPTH)
	for p in inner:
		inside.append(p + Vector3.FORWARD * MOON_DEPTH)
	_band(moon, inner, outer, _gold, false)
	_band(moon, outer, underside, k.mat(k.BRASS), false)
	_band(moon, underside, inside, k.mat(k.BRASS), false)
	_band(moon, inside, inner, k.mat(k.BRASS), false)
	k.star(emblem, Vector3.UP * radius * 0.27, radius * 0.42, _gold)


func _panel(parent: Node3D, label: String) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = ArrayMesh.new()
	parent.add_child(piece)
	return piece


func _point(count: int, p: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	points.resize(count)
	points.fill(p)
	return points


# Stitch matching cross sections. One end can collapse to a single point,
# giving a triangle fan instead of a row of quads.
func _band(panel: MeshInstance3D, a: PackedVector3Array, b: PackedVector3Array, material: Material, closed := true) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	var count := a.size() if closed else a.size() - 1
	for i in count:
		var j := (i + 1) % a.size()
		if b[i] != b[j] and not a[i].is_equal_approx(b[i]):
			_triangle(surface, a[i], b[i], b[j])
		if a[i] != a[j] and not a[j].is_equal_approx(b[j]):
			_triangle(surface, a[i], b[j], a[j])
	surface.commit(panel.mesh as ArrayMesh)


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surface.set_normal((c - a).cross(b - a).normalized())
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func _clothes(k) -> void:
	# The belted jacket ends at the hips. Both trouser legs can now move
	# through the opening without carrying a solid hem in front of the body.
	k.ball(_hips, Vector3.DOWN * 0.043, Vector3(0.232,0.122,0.156), TROUSERS, 16)
	if _garment.style != Looks.NIGHTFALL:
		_garment.dress(_body, _hips, _cape)
		if _garment.style in [Garment.BRIAR, Garment.PLATE]:
			_mantle(k)
		return
	k.ball(_body, Vector3.UP * 0.126, Vector3(0.23,0.228,0.173), _dye.cloth, 16)
	k.cyl(_body, Vector3.UP * 0.118, 0.214,0.233,0.202,_dye.cloth,16).scale.z = 0.8
	for side in [-1,1]:
		k.rod(_body,Vector3(side*0.143,0.234,0.152),Vector3(0,0.069,0.188),0.01,_gold)
		k.ball(_body,Vector3(side*0.104,0.099,0.16),Vector3.ONE*0.016,_gold)
	k.cyl(_hips, Vector3.UP * 0.022, 0.247,0.233,0.078,LEATHER,20).scale.z = 0.81
	k.box(_hips, Vector3(0,0.024,0.195), Vector3(0.122,0.084,0.033), _gold,0.015)
	k.box(_hips, Vector3(0,0.024,0.211), Vector3(0.082,0.049,0.018), NIGHT,0.006)
	# Crossing folds and a faceted clasp stay on the chest as the hood turns.
	k.ball(_body, Vector3(0,0.258,0), Vector3(0.306,0.092,0.247), _dye.mantle,16).rotation.z = -0.15
	k.ball(_body, Vector3(0,0.289,0.044), Vector3(0.311,0.084,0.223), _dye.scarf,16).rotation.z = 0.12
	k.ball(_body, Vector3(0,0.257,0.166), Vector3(0.201,0.054,0.109), _dye.silk,16).rotation.z = -0.196
	k.star(_body, Vector3(0,0.197,0.261),0.107,_gold,8)
	k.ball(_body, Vector3(0,0.197,0.266),Vector3(0.059,0.061,0.027),_gold)
	k.ball(_body, Vector3(0,0.197,0.281),Vector3(0.043,0.046,0.029),k.mat(Color("7eedfa"),0.15,0.44),8)

	_mantle(k)


func _mantle(k) -> void:
	var cloak := _panel(_cape, "Mantle")
	var fringe := _pleats(-0.517, 0.366, 0.292)
	var seam := _pleats(-0.493, 0.362, 0.289)
	var trim := _pleats(-0.474, 0.359, 0.284)
	var collar := _pleats(0.0, 0.249, 0.166)
	_band(cloak, fringe, seam, k.mat(_dye.lining), false)
	_band(cloak, seam, trim, _gold, false)
	_band(cloak, trim, collar, k.mat(_dye.mantle), false)
	_band(cloak, collar, trim, k.mat(_dye.lining), false)
	_band(cloak, trim, fringe, k.mat(_dye.lining), false)
	if _garment.style != Looks.NIGHTFALL:
		_garment.crest(_cape)
		return
	k.star(_cape, Vector3(0,-0.295,-0.249),0.108,_gold,8).rotation = Vector3(-0.23,PI,0)
	for side in [-1,1]:
		var crest: Node3D = k.star(_cape,Vector3(side*0.14,-0.375,-0.248),0.039,_gold)
		crest.rotation = Vector3(-0.23,PI-side*0.5,0)


func _coat_tail(k, side: float) -> void:
	var tail: Node3D = k.group(_hips,"Coattail",Vector3.UP*COAT_WAIST)
	_tails.append(tail)
	var panel := _panel(tail,"Split coat")
	var waist := PackedVector3Array()
	var trim := PackedVector3Array()
	var hem := PackedVector3Array()
	var cut := _garment.cut(Vector3(COAT_WIDTH, COAT_DROP, COAT_DEPTH))
	for i in PANEL_SEGMENTS + 1:
		# Wind both panels the same way. Cut high at the front, longer at
		# the back and leave an opening for each leg in either direction.
		var t := float(i) / PANEL_SEGMENTS
		if side < 0.0:
			t = 1.0 - t
		var top := lerpf(_garment.top_front, PI - _garment.top_back, t)
		var bottom := lerpf(_garment.hem_front, PI - _garment.hem_back, t)
		var belt := Vector3(side*0.226*sin(top),0,0.177*cos(top))
		var edge := Vector3(side*cut.x*sin(bottom),-cut.y*(0.67+0.33*t),cut.z*cos(bottom))
		waist.append(belt)
		trim.append(edge.lerp(belt,0.118))
		hem.append(edge)
	_band(panel,hem,trim,_garment.edging,false)
	_band(panel,trim,waist,k.mat(_garment.fabric),false)
	_band(panel,waist,hem,k.mat(_garment.lining),false)
	var front := 0 if side > 0.0 else PANEL_SEGMENTS
	k.rod(tail,waist[front],hem[front],0.009,_garment.edging)
	_garment.trim_panel(tail, side)


func _pleats(y: float, width: float, depth: float) -> PackedVector3Array:
	var row := PackedVector3Array()
	for i in CAPE_PLEATS + 1:
		var angle := PI * i / CAPE_PLEATS
		var pleat := 0.034 if i % 2 else 0.0
		row.append(Vector3(width * cos(angle), y * (1.0 - pleat * 2.0), (pleat - depth) * sin(angle)))
	return row


func _arm(k, side: float) -> void:
	var arm: Node3D = k.group(_body, "Shoulder", Vector3(side * 0.233, SHOULDER_Y, 0))
	var elbow: Node3D = k.group(arm, "Elbow", Vector3.DOWN * ELBOW)
	_arms.append(arm)
	_elbows.append(elbow)
	# Aim each forearm inward in body space. Convert to the elbow's frame
	# once so the seated bend can blend with the moving shoulder.
	var seated := Basis.from_euler(Vector3(SEATED_ARM, 0, side * SEATED_SPREAD))
	var inward := LAP_DIRECTION * Vector3(side, 1, 1)
	_lap_poses.append(Quaternion(Vector3.DOWN, seated.inverse() * inward.normalized()))
	if _garment.style == Looks.NIGHTFALL:
		_nightfall_sleeve(k, arm, elbow)
	else:
		_garment.sleeve(arm, elbow, side)
	k.ball(elbow, Vector3(0, -WRIST, 0.004), Vector3(0.071, 0.078, 0.078), _garment.skin)
	k.ball(elbow, Vector3(-side * 0.044, -0.167, 0.058), Vector3(0.032, 0.044, 0.035), _garment.skin)


func _nightfall_sleeve(k, arm: Node3D, elbow: Node3D) -> void:
	k.ball(arm, Vector3.ZERO, Vector3(0.105, 0.097, 0.112), _dye.shoulder)
	k.cyl(arm, Vector3.DOWN * 0.043, 0.108, 0.106, 0.03, _gold)
	k.cyl(arm, Vector3.DOWN * ELBOW * 0.5, 0.091, 0.091, ELBOW, _dye.cloth)
	k.ball(elbow, Vector3.ZERO, Vector3.ONE * 0.091, _dye.cloth)
	k.cyl(elbow, Vector3.DOWN * 0.057, 0.096, 0.091, 0.114, NIGHT)
	k.cyl(elbow, Vector3.DOWN * 0.093, 0.103, 0.096, 0.067, SADDLE)
	k.cyl(elbow, Vector3.DOWN * 0.121, 0.103, 0.096, 0.022, _gold)
	k.cyl(elbow, Vector3.DOWN * 0.139, 0.085, 0.097, 0.022, NIGHT)


func _leg(k, side: float) -> void:
	var thigh: Node3D = k.group(_hips, "Thigh", Vector3(side * HIP_WIDTH, 0, 0))
	var shin: Node3D = k.group(thigh, "Knee", Vector3.DOWN * THIGH)
	var boot: Node3D = k.group(shin, "Ankle", Vector3.DOWN * SHIN)
	_thighs.append(thigh)
	_shins.append(shin)
	_boots.append(boot)
	k.ball(thigh,Vector3.ZERO,Vector3.ONE*0.104,TROUSERS)
	k.cyl(thigh, Vector3.DOWN * THIGH * 0.5, 0.096, 0.113, THIGH, TROUSERS)
	k.ball(shin, Vector3.ZERO, Vector3.ONE * 0.097, TROUSERS)
	_garment.leg(thigh, shin)
	k.cyl(shin, Vector3.DOWN * SHIN * 0.5, 0.074, 0.082, SHIN, NIGHT)
	k.cyl(shin, Vector3.DOWN * (SHIN - 0.068), 0.086, 0.094, 0.163, LEATHER)
	k.cyl(shin, Vector3.DOWN * (SHIN - 0.136), 0.101, 0.105, 0.061, SADDLE)
	k.cyl(shin, Vector3.DOWN * (SHIN - 0.124), 0.102, 0.104, 0.018, _gold)
	k.box(shin,Vector3(side*0.078,-0.108,0.066),Vector3(0.047,0.045,0.02),_gold,0.006).rotation.y = side*0.77
	k.box(boot, Vector3(0, -SOLE + 0.022, 0.044), Vector3(0.199, 0.044, 0.273), INK, 0.02)
	k.box(boot, Vector3(0, -0.021, 0.032), Vector3(0.193, 0.125, 0.248), LEATHER, 0.041)
	k.box(boot, Vector3(0, -0.034, 0.133), Vector3(0.19, 0.098, 0.102), SADDLE, 0.032)


# Normal walking only animates one axis on several joints. The training
# stance uses all three. Restore neutral sockets before the next stride.
var training_pose := false

func clear_training_pose() -> void:
	if not training_pose:
		return
	training_pose = false
	_hips.basis = Basis.IDENTITY
	_head.position = Vector3.UP * NECK
	for i in 2:
		_arms[i].basis = Basis.IDENTITY
		_arms[i].position = Vector3(.233*(2*i-1),SHOULDER_Y,0)
	leave_saddle()

func pose(delta: float, speed: float, sitting: float, steering := 0.0) -> void:
	clear_training_pose()
	_clock += delta
	# At slow speeds both the stride length and cadence shrink. Their product
	# still matches the travelled distance, even on a partial stick tilt.
	var length_scale := sqrt(clampf(speed / WALK, 0.0, 1.0))
	var previous_stance := lerpf(WALK_STANCE, RUN_STANCE, _run_mix)
	var target_run := smoothstep(WALK, RUN, speed)
	if _movement == 0.0:
		_run_mix = target_run
	elif speed > 0.0:
		_run_mix = move_toward(_run_mix, target_run, delta / RUN_BLEND_SECONDS)
	_movement = move_toward(_movement, length_scale, delta / GAIT_BLEND_SECONDS)
	_turn = lerpf(_turn, steering, 1.0 - exp(-TURN_RESPONSE * delta))
	var moving := _movement * (1.0 - sitting)
	var running := _run_mix * moving
	var corner := 0.0 if Settings.reduced_motion else _turn * moving
	var reach := lerpf(WALK_REACH, RUN_REACH, _run_mix)
	var stance := lerpf(WALK_STANCE, RUN_STANCE, _run_mix)
	var advance := 0.0
	if length_scale > 0.0:
		# Keep the middle of the support phase aligned when the contact
		# duration changes. Otherwise both arms jump ahead on a run press.
		var travel := speed * delta * stance / (2.0 * reach * length_scale)
		advance = travel + (stance - previous_stance) * 0.5
		_stride = fposmod(_stride + advance, 1.0)
	var step_angle := TAU * (_stride - stance * 0.5)
	var passing := cos(step_angle)
	var swing := sin(step_angle)
	var walk_height := HIP_HEIGHT - WALK_DIP * swing * swing
	# The hips absorb weight over the planted boot and rise between steps.
	var run_height := RUN_HIP_CENTER - RUN_HIP_BOUNCE * cos(2.0 * step_angle)
	var hip_height := lerpf(HIP_HEIGHT, lerpf(walk_height,run_height,_run_mix),moving)
	var breath := sin(TAU * _clock / BREATH_SECONDS) * (1.0 - moving)
	# Start with eyes open when a player tries on several looks in a row.
	var blink := fposmod(_clock + BLINK_DURATION, BLINK_SECONDS) / BLINK_DURATION
	if Settings.reduced_motion:
		breath = 0.0
		blink = 0.0
	_eyes.scale.y = 1.0 - 0.95 * sin(PI * minf(blink, 1.0))

	# The host advances all three gestures, even when this rig was hidden.
	var progress := fposmod(_elapsed_food,BITE_TIME)/BITE_TIME if dining and sitting>.95 else 0.
	var dip := (smoothstep(.02,.24,progress)-smoothstep(.42,.68,progress))*sitting
	var taste := (smoothstep(.32,.57,progress)-smoothstep(.69,.94,progress))*sitting
	if Settings.reduced_motion:
		dip = 0.0
		taste = 0.0
	var standing := Vector3.UP * hip_height
	_hips.position = standing.lerp(SEAT_OFFSET, sitting)
	# Sway the torso only, keeping the support foot still in world space.
	_body.position.x = -HIP_SWAY * passing * moving
	_body.position.y = BREATH_RISE * breath
	_body.rotation.x = RUN_LEAN * running + SEATED_LEAN * sitting + dip*.13 + taste*.04
	_body.rotation.y = lerpf(SHOULDER_TURN,RUN_TWIST,_run_mix) * sin(step_angle + SHOULDER_LEAD) * moving
	_body.rotation.z = WEIGHT_ROLL * passing * moving - TURN_BANK * corner
	_head.rotation = Vector3(HEAD_TILT - _body.rotation.x * HEAD_STABILIZATION + HEAD_NOD * breath,
			TURN_LOOK * corner - _body.rotation.y * HEAD_STABILIZATION,
			HEAD_ROLL * passing * moving - _body.rotation.z * HEAD_STABILIZATION)
	_head.rotation.x += dip*.23+taste*.10
	if _garment.trailing_back:
		var flare := (moving + running) * 0.5
		var wave := sin(2.0 * step_angle - CLOAK_LAG)
		_cape.rotation.x = CAPE_FLARE * flare + CAPE_BREATH * breath + running * (RUN_CLOAK_LIFT + RUN_CLOAK_WAVE * wave)
		_cape.rotation.y = -TURN_CAPE * corner
		_cape.rotation.z = CAPE_SWING * sin(step_angle - CLOAK_LAG) * moving
		# Gather the cloth as it trails behind the shoulders. Keep the rear
		# boot and the driving elbow visible from the normal elevated view.
		var drape := lerpf(WALK_CLOAK_LENGTH, RUN_CLOAK_LENGTH, _run_mix)
		_cape.scale.x = lerpf(1.0, CLOAK_WIDTH, moving)
		_cape.scale.y = lerpf(1.0, drape, moving) + (SEATED_CAPE_DROP - 1.0) * sitting

	for i in _arms.size():
		var side := -1.0 if i == 0 else 1.0
		var arc := lerpf(ARM_SWING,RUN_ARM_SWING,_run_mix) * swing * moving * side
		var shoulder := lerpf(ARM_REST, lerpf(WALK_ARM_REST,RUN_ARM_REST,_run_mix), moving)
		_arms[i].rotation.x = lerpf(arc + shoulder, SEATED_ARM, sitting)
		var spread := lerpf(ARM_SPREAD,lerpf(WALK_ARM_SPREAD,RUN_ARM_SPREAD,_run_mix),moving)
		spread += ARM_BREATH * breath
		_arms[i].rotation.z = side * lerpf(spread, SEATED_SPREAD, sitting)
		var pump := side * sin(step_angle - ELBOW_LAG)
		var flex := lerpf(WALK_ELBOW + WALK_PUMP * pump, RUN_ELBOW + RUN_PUMP * pump, _run_mix)
		var bend := Quaternion(Vector3.RIGHT, flex * moving)
		_elbows[i].quaternion = bend.slerp(_lap_poses[i], sitting)
		if i==1 and (dip>0.0 or taste>0.0):
			_arms[i].rotation.x -= .94*dip+.82*taste
			_arms[i].rotation.z -= .23*taste
			var direction := REACH_PLATE.lerp(TO_FACE,taste).normalized()
			var lift := Quaternion(Vector3.DOWN,_arms[i].basis.inverse()*direction)
			_elbows[i].quaternion = _elbows[i].quaternion.slerp(lift,clampf(dip+taste,0,1))
		var phase := fposmod(_stride + i * 0.5, 1.0)
		var step := _foot_path(phase,stance,reach) * moving
		# Apply the pivot after blending. Interpolating already-rolled
		# ankles makes the toes skid during a walk-to-run transition.
		step.x += _roll_offset(step.z)
		var down := hip_height - _sole_height(step.z) - step.y
		_step(i, step.x, down, sitting, step.z)
		# Phase zero is heel contact. Use the same stride wrap as the IK,
		# including stick tilt and the walk-to-sprint blend.
		if phase < advance and sitting==0.0:
			landed.emit(_boots[i],speed)

		# Open only the side next to the raised thigh, around the waist.
		# The belt stays level even during a high knee drive or a reversal.
		var rise := smoothstep(COAT_KNEE_START,COAT_KNEE_FULL,-_thighs[i].rotation.x)
		_tails[i].rotation.y = side * COAT_OPEN * rise
		_tails[i].scale.y = lerpf(1.0,SEATED_COAT_DROP,sitting)
	if umbrella.open:
		umbrella.hold(self,_arms[0],_elbows[0],WRIST)


func _sole_height(pitch: float) -> float:
	var pivot := TOE if pitch > 0.0 else HEEL
	return SOLE * cos(pitch) + pivot * sin(pitch)


func _roll_offset(pitch: float) -> float:
	var pivot := TOE if pitch > 0.0 else HEEL
	return pivot * (1.0 - cos(pitch)) + SOLE * sin(pitch)


func _contact(t: float, reach: float) -> Vector3:
	var pitch := LAND_PITCH * (1.0 - smoothstep(0.0,FOOT_FLAT,t))
	pitch += PUSH_PITCH * smoothstep(PUSH_START,1.0,t)
	return Vector3(lerpf(reach,-reach,t), 0.0, pitch)


func _ankle(key: Vector3) -> Vector3:
	return key + Vector3.UP * _sole_height(key.z)


# Cubic controls carry the ankle through each pose without freezing at the
# knee drive. The endpoint derivatives of a cubic are 3x the handle length.
func _arc(a: Vector3, b: Vector3, start_rate: Vector3, end_rate: Vector3,
		start: float, end: float, t: float) -> Vector3:
	var handle := (end - start) / 3.0
	return a.bezier_interpolate(a + start_rate * handle, b - end_rate * handle,
			b, inverse_lerp(start, end, t))


func _foot_path(phase: float, stance: float, reach: float) -> Vector3:
	if phase < stance:
		return _contact(phase / stance, reach)
	var t := (phase - stance) / (1.0 - stance)
	# Match ground speed at lift-off and touchdown. During flight work in
	# ankle space so changing the heel/toe pivot cannot jolt the knee.
	var ground := Vector3.LEFT * (2.0 * reach * (1.0 - stance) / stance)
	# A walking boot passes under the hip without hanging at the heel kick.
	var recovery := Vector3.RIGHT * WALK_RECOVERY_RATE * (1.0 - _run_mix)
	var kick := _ankle(WALK_KICK.lerp(KICK,_run_mix))
	var knee := _ankle(WALK_PASS.lerp(KNEE_DRIVE,_run_mix))
	var extended := _ankle(WALK_EXTEND.lerp(REACH_OUT,_run_mix))
	var drive := Vector3.RIGHT * lerpf(PASS_RATE,DRIVE_RATE,_run_mix)
	var ankle: Vector3
	if t < KICK_TIME:
		var push := _ankle(_contact(1.0,reach)) + Vector3.RIGHT * _roll_offset(PUSH_PITCH)
		ankle = _arc(push, kick, ground, recovery, 0.0, KICK_TIME, t)
	elif t < DRIVE_TIME:
		ankle = _arc(kick, knee, recovery, drive, KICK_TIME, DRIVE_TIME, t)
	elif t < EXTEND_TIME:
		ankle = _arc(knee, extended, drive, Vector3.ZERO, DRIVE_TIME, EXTEND_TIME, t)
	else:
		var land := _ankle(_contact(0.0,reach)) + Vector3.RIGHT * _roll_offset(LAND_PITCH)
		ankle = _arc(extended, land, Vector3.ZERO, ground + Vector3.DOWN * LAND_DROP_RATE, EXTEND_TIME, 1.0, t)
	return ankle - Vector3(_roll_offset(ankle.z), _sole_height(ankle.z), 0.0)


func _step(i: int, forward: float, down: float, sitting: float, pitch: float) -> void:
	# Two-link inverse kinematics keeps the ankle on its stride path.
	# The seated angles override that floor constraint so the feet dangle.
	var distance_sq := forward * forward + down * down
	var knee_cos := (distance_sq - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN)
	var bend := acos(clampf(knee_cos, -1.0, 1.0))
	var flex := atan2(forward, down) + atan2(SHIN * sin(bend), THIGH + SHIN * cos(bend))
	var dangle := DANGLE_AMOUNT * sin(TAU * _clock / DANGLE_SECONDS + i * PI)
	if Settings.reduced_motion:
		dangle = 0.0
	_thighs[i].rotation.x = -lerpf(flex, PI * 0.5, sitting)
	_shins[i].rotation.x = lerpf(bend, SEATED_KNEE + dangle, sitting)
	_boots[i].rotation.x = lerpf(flex - bend + pitch, SEATED_TOE, sitting)

# A saddle pose uses the joints and clothes of the player's current look.
# Keep the weight in the pelvis and absorb the horse's rise in the knees.
func ride_pose(delta: float, horse, amount: float, step: Vector3, side: float) -> void:
	pose(delta,0.0,0.0)
	var fast: float = horse._fast
	var sway: float = horse.lean
	var post: float = 0.0 if Settings.reduced_motion else horse.surge
	var level: Vector3 = horse.saddle()+Vector3.UP*(.052-.02*post)
	_hips.position = _hips.position.lerp(level,amount)+step
	_body.rotation.x = lerpf(_body.rotation.x,.105+fast*.176-.04*post,amount)
	_body.rotation.z = -.112*sway*amount
	_head.rotation.x = -.091*amount-fast*.14*amount
	_head.rotation.y = .19*sway*amount
	var swing := sin(PI*amount)
	if _garment.trailing_back:
		_cape.rotation.x = (.55+fast*.415+post*.036)*amount
		_cape.rotation.y = -.21*sway*amount
		_cape.scale.y = 1-.32*amount
	for i in 2:
		var sign_x := -1.0 if i==0 else 1.0
		var thigh := Basis(Quaternion(Vector3.DOWN,Vector3(.201*sign_x,-.192,.153).normalized()))
		var shin := Basis(Quaternion(Vector3.DOWN,Vector3(.025*sign_x,-.23,-.047).normalized()))
		_thighs[i].rotation.z = 0.0
		_shins[i].rotation = Vector3(_shins[i].rotation.x,0,0)
		_thighs[i].quaternion = _thighs[i].quaternion.slerp(thigh.get_rotation_quaternion(),amount)
		_thighs[i].rotation.z += sign_x*swing*(.15 if side==sign_x else .52)
		_shins[i].quaternion = _shins[i].quaternion.slerp((thigh.inverse()*shin).get_rotation_quaternion(),amount)
		_boots[i].rotation = Vector3(_boots[i].rotation.x,0,0)
		_boots[i].quaternion = _boots[i].quaternion.slerp(shin.inverse().get_rotation_quaternion(),amount)
		_arms[i].rotation = _arms[i].rotation.lerp(Vector3(-.597,0,sign_x*.116),amount)
		_elbows[i].rotation = _elbows[i].rotation.lerp(Vector3(-.973,0,-sign_x*.357),amount)
		if amount>.9:
			var hand := _elbows[i].to_global(Vector3.DOWN*WRIST)
			horse.hold_rein(i,horse.body.to_local(hand))
		_tails[i].rotation.y = sign_x*.536*amount
		_tails[i].scale.y = 1.0-.56*amount

func leave_saddle() -> void:
	for i in 2:
		_thighs[i].rotation = Vector3.ZERO
		_shins[i].rotation = Vector3.ZERO
		_boots[i].rotation = Vector3.ZERO
