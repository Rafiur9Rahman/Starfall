extends RefCounted
## Local coordinates are centred on the cheeks. All hair shares the player's neck joint.
const Looks := preload("res://room_3d/character_look.gd")
const CENTRE := Vector3(0, 0.336, 0.02)
const EYE_Y := -0.028
const EYE_SPACING := 0.123
const INK := Color("27192b")
const BRASS := Color("e69a42")
const LOCK_SIDES := 7
const LOCK_PROFILE := [0.55, 1.0, 0.89, 0.53, 0.0]
const CURL_COUNT := 13

enum Style { WINDSWEPT, PUFF, GOGGLES, BRAIDS, SWEPT, HOOD, BOB, CROP }

var _kit
var _root: Node3D
var _hair: Color
var _shade: Color
var _gleam: Color
var _gold: StandardMaterial3D


func build(k, parent: Node3D, look: Dictionary) -> Node3D:
	_kit = k
	_root = k.group(parent, "Portrait", CENTRE)
	_hair = Looks.HAIR_COLOURS[look.hair_colour]
	_shade = _hair.darkened(0.24)
	_gleam = _hair.lightened(0.09)
	_gold = k.mat(BRASS, 0.48, 0.12)
	var style: int = look.hair
	var eyes := _face(Looks.SKIN[look.skin], style)
	# The nape and crown cover the same scalp under every cut.
	k.ball(_root, Vector3(0, 0.053, -0.112), Vector3(0.359, 0.32, 0.259), _shade, 16)
	k.ball(_root, Vector3(0, 0.183, -0.006), Vector3(0.36, 0.205, 0.33), _hair, 16)
	match style:
		Style.WINDSWEPT, Style.SWEPT, Style.BRAIDS:
			_sweep(style)
		Style.PUFF, Style.GOGGLES:
			_curls(style)
		Style.BOB, Style.CROP:
			_short_cut(style)
	k.batch_town(eyes)
	k.batch_town(_root)
	return eyes


func _face(skin: Color, style: int) -> Node3D:
	var blush := skin.lerp(Color("b64544"), 0.35)
	var ink := INK.lerp(_shade, 0.15)
	var glint = _kit.mat(Color("fff2d3"), 0.0, 0.72)
	var eyes: Node3D = _kit.group(_root, "Blink", Vector3.UP * EYE_Y)
	eyes.set_meta(&"animated", true)
	_kit.ball(_root, Vector3.ZERO, Vector3(0.338, 0.332, 0.309), skin, 24)
	for s: float in [-1.0, 1.0]:
		var x := s * EYE_SPACING
		var eye: Node3D = _kit.group(eyes, "Eye", Vector3(x, 0, 0.283))
		eye.rotation.y = s * 0.34
		_kit.ball(eye, Vector3.ZERO, Vector3(0.042, 0.071, 0.021), ink)
		_kit.ball(eye, Vector3(0, -0.035, 0.016), Vector3(0.028, 0.019, 0.006), Color("865137"))
		_kit.ball(eye, Vector3(-0.012, 0.025, 0.02), Vector3.ONE * 0.013, glint, 8)
		var brow: Node3D = _kit.ball(_root, Vector3(x, 0.08, 0.274), Vector3(0.065, 0.02, 0.018), _shade.lerp(INK, 0.45))
		brow.rotation = Vector3(0, s * 0.34, -s * 0.11)
		_kit.ball(_root, Vector3(s * 0.332, -0.068, 0), Vector3(0.063, 0.086, 0.054), skin)
		_kit.ball(_root, Vector3(s * 0.351, -0.067, 0.036), Vector3(0.028, 0.046, 0.02), blush)
		if style in [Style.SWEPT, Style.PUFF, Style.BOB]:
			_kit.cyl(_root, Vector3(s * 0.356, -0.155, 0.03), 0.021, 0.019, 0.068, _gold, 8)
		var cheek: Node3D = _kit.group(_root, "Blush", Vector3(s * 0.186, -0.117, 0.233))
		cheek.rotation = Vector3(0.326, s * 0.55, 0)
		_kit.ball(cheek, Vector3.ZERO, Vector3(0.049, 0.028, 0.012), blush)
		if style in [Style.BRAIDS, Style.GOGGLES, Style.WINDSWEPT]:
			for dot: Vector3 in [Vector3(-0.029, 0.007, 0.011), Vector3(0, -0.009, 0.012), Vector3(0.023, 0.012, 0.011)]:
				_kit.ball(cheek, dot, Vector3.ONE * 0.006, blush.darkened(0.37), 6)
		_kit.rod(_root, Vector3(0, -0.164, 0.272), Vector3(s * 0.039, -0.159, 0.272), 0.007, ink)
		_kit.rod(_root, Vector3(s * 0.037, -0.159, 0.272), Vector3(s * 0.062, -0.144, 0.277), 0.007, ink)
	_kit.ball(_root, Vector3(0, -0.093, 0.296), Vector3(0.032, 0.025, 0.027), skin)
	return eyes


# Each lock follows a curved centre line. Its cross sections turn with the
# tangent so the tip retains its shape both in profile and from behind.
func _lock(start: Vector3, bend: Vector3, tip: Vector3, radius: float, tint: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis := (bend - start).cross(tip - bend).normalized()
	var previous: Array[Vector3] = []
	var last_centre := start
	var steps := LOCK_PROFILE.size() - 1
	for i in steps:
		var t := float(i) / steps
		var a := start.lerp(bend, t)
		var b := bend.lerp(tip, t)
		var centre := a.lerp(b, t)
		var across := (b - a).normalized().cross(axis)
		var ring: Array[Vector3] = []
		for j in LOCK_SIDES:
			var angle := TAU * j / LOCK_SIDES
			var radial := axis * cos(angle) + across * sin(angle)
			ring.append(centre + radial * radius * LOCK_PROFILE[i])
		for j in LOCK_SIDES:
			var n := (j + 1) % LOCK_SIDES
			if i > 0:
				_kit._facet(st, [previous[j], previous[n], ring[n], ring[j]], previous[j] - last_centre)
			if i == steps - 1:
				_kit._facet(st, [ring[j], ring[n], tip], ring[j] - centre)
		previous = ring
		last_centre = centre
	_kit._piece(_root, Vector3.ZERO, st.commit(), tint)


func _sweep(style: int) -> void:
	var silver := style == Style.SWEPT
	# Offset part, a long forelock and two smaller overlapping tips.
	_lock(Vector3(0.11, 0.295, 0.15), Vector3(-0.013, 0.27, 0.354), Vector3(-0.219, 0.058, 0.263), 0.1, _hair)
	_lock(Vector3(0.045, 0.273, 0.212), Vector3(-0.175, 0.1, 0.358), Vector3(-0.466, 0.076, 0.166), 0.11, _hair)
	_lock(Vector3(0.109, 0.267, 0.118), Vector3(-0.029, 0.4, 0.242), Vector3(-0.321, 0.24, 0.169), 0.105, _gleam)
	_lock(Vector3(0.118, 0.254, 0.153), Vector3(0.279, 0.183, 0.267), Vector3(0.424, 0.181, 0.097), 0.084, _hair)
	_lock(Vector3(0.127, 0.323, 0.061), Vector3(0.076, 0.47, 0.057), Vector3(-0.1, 0.474, 0.013), 0.068, _gleam)
	for s: float in [-1.0, 1.0]:
		var short_side := silver and s > 0
		var wing := 0.38 if short_side else 0.489
		var drop := 0.115 if short_side else 0.007
		_lock(Vector3(s * 0.213, 0.216, 0.16), Vector3(s * 0.314, 0.06, 0.214), Vector3(s * wing, drop, 0.026), 0.096, _shade)
		_lock(Vector3(s * 0.22, 0.22, -0.064), Vector3(s * 0.326, 0.047, -0.187), Vector3(s * wing, drop - 0.095, -0.136), 0.122, _hair)
		_lock(Vector3(s * 0.091, 0.27, -0.16), Vector3(s * 0.249, 0.13, -0.366), Vector3(s * 0.345, -0.149, -0.197), 0.116, _hair)
		_lock(Vector3(0.05, 0.24, -0.195), Vector3(s * 0.078, 0.029, -0.389), Vector3(s * 0.172, -0.249, -0.205), 0.12, _shade)
		if style == Style.BRAIDS:
			_braid(s)
	if silver:
		_lock(Vector3(-0.202, 0.15, 0.14), Vector3(-0.287, -0.013, 0.231), Vector3(-0.391, -0.164, 0.119), 0.082, _hair)


func _braid(s: float) -> void:
	var start := Vector3(s * 0.291, -0.079, -0.097)
	var end := Vector3(s * 0.378, -0.511, 0.191)
	const PLAITS := 6
	for i in PLAITS:
		var p := start.lerp(end, float(i) / PLAITS)
		var odd := i % 2 == 1
		p.x += s * (0.024 if odd else -0.024)
		var plait: Node3D = _kit.ball(_root, p, Vector3(0.096, 0.078, 0.102), _hair if odd else _shade, 10)
		plait.rotation.z = s * (0.57 if odd else -0.57)
	_kit.cyl(_root, end, 0.069, 0.068, 0.053, _gold, 10).rotation.z = 0.19 * s
	_lock(end, end + Vector3(s * 0.013, -0.089, 0.017), end + Vector3(s * 0.122, -0.16, 0.021), 0.067, _hair)


func _curls(style: int) -> void:
	for i in CURL_COUNT:
		var a := TAU * i / CURL_COUNT
		var curl := Vector3(sin(a) * 0.309, 0.133 + cos(a) * 0.092, cos(a) * 0.249)
		_kit.ball(_root, curl, Vector3(0.108, 0.12, 0.114), _shade if i % 3 == 0 else _hair, 9)
		_kit.ball(_root, curl * 0.71 + Vector3.UP * 0.143, Vector3.ONE * 0.134, _hair, 9)
	if style == Style.GOGGLES:
		_goggles()
		return
	var puff := Vector3(-0.163, 0.319, -0.085)
	_kit.ball(_root, puff, Vector3(0.292, 0.251, 0.271), _shade, 10)
	for i in CURL_COUNT:
		var a := TAU * i / CURL_COUNT
		var p := puff + Vector3(0.192 * sin(a), 0.15 * cos(a), 0.112 * sin(2.0 * a))
		_kit.ball(_root, p, Vector3.ONE * 0.144, _gleam if i % 4 == 0 else _hair, 9)
	for point: Vector3 in [Vector3(-0.222, 0.209, 0.205), Vector3(-0.305, 0.11, 0.199), Vector3(-0.326, -0.039, 0.181)]:
		_kit.ball(_root, point, Vector3.ONE * 0.119, _hair, 9)
	_kit.cyl(_root, Vector3(-0.327, -0.17, 0.191), 0.068, 0.072, 0.113, _gold)
	_kit.ball(_root, Vector3(-0.328, -0.286, 0.199), Vector3.ONE * 0.091, _shade, 9)
	_kit.ball(_root, Vector3(-0.323, -0.365, 0.202), Vector3(0.052, 0.082, 0.063), _hair, 9)


func _goggles() -> void:
	const LEATHER := Color("6a382b")
	_kit.cyl(_root, Vector3(0, 0.196, -0.014), 0.408, 0.397, 0.069, LEATHER, 20).scale.z = 0.94
	_kit.rod(_root, Vector3(-0.082, 0.26, 0.363), Vector3(0.082, 0.26, 0.363), 0.025, _gold)
	for s: float in [-1.0, 1.0]:
		var lens: Node3D = _kit.group(_root, "Lens", Vector3(s * 0.169, 0.257, 0.323))
		lens.rotation = Vector3(-0.3, s * 0.282, 0)
		_kit.cyl(lens, Vector3.ZERO, 0.14, 0.137, 0.116, LEATHER, 16).rotation.x = PI * 0.5
		_kit.cyl(lens, Vector3(0, 0, 0.062), 0.132, 0.129, 0.049, _gold, 16).rotation.x = PI * 0.5
		_kit.ball(lens, Vector3(0, 0, 0.085), Vector3(0.105, 0.105, 0.029), Color("373553"), 16)
		_kit.ball(lens, Vector3(-0.035, 0.045, 0.108), Vector3(0.034, 0.013, 0.008), Color("aba3cf"), 8).rotation.z = 0.53


func _short_cut(style: int) -> void:
	if style == Style.BOB:
		_kit.ball(_root, Vector3(0, -0.029, -0.146), Vector3(0.386, 0.354, 0.235), _shade, 16)
		for s: float in [-1.0, 1.0]:
			_kit.ball(_root, Vector3(s * 0.334, 0.004, 0.052), Vector3(0.093, 0.309, 0.156), _hair)
			_lock(Vector3(s * 0.261, 0.213, 0.133), Vector3(s * 0.407, -0.041, 0.184), Vector3(s * 0.268, -0.255, 0.133), 0.083, _hair)
		_kit.star(_root, Vector3(0.306, 0.116, 0.248), 0.075, _gold)
	for i in range(-2, 3):
		var x := i * 0.105
		var y := 0.112 if style == Style.BOB else 0.168
		_lock(Vector3(x, 0.252, 0.101), Vector3(x, 0.214, 0.324), Vector3(x - 0.036, y, 0.291 - x * x), 0.082, _hair)
