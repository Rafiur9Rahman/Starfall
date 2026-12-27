extends RefCounted
## Local modelling coordinates are in metres. Origins sit on the floor, with
## the desk's guest side and the front of each chair facing +Z.

const DESK_SIZE := Vector3(3.35, 1.02, 1.28)
const CABINET_OFFSET := 1.25
const RUNNER_WIDTH := 0.88
const RUNNER_HEM := 0.61
const RUNNER_TIP := 0.44
const RUNNER_FRINGE := 9
const CRYSTAL_CENTRE := Vector3(0, 1.42, 0)
const CRYSTAL_RADIUS := 0.217
const CRYSTAL_CLAWS := 4
const CANDLES := Vector3(-1.29, DESK_SIZE.y, 0.09)
# The house editor and the traveller use the same approach geometry.
const FOOT_RADIUS := .47
const SEAT_CLEARANCE := .055
const SEAT_STEP_FORWARD := .18
const SEAT_HEIGHT := 0.51
const SEAT_WIDTH := 0.92
const SEAT_FRONT := 0.47
const BACK_FACE := -0.37
const READING_SIZE := Vector3(1.08, 1.76, 0.96)
const LOUNGE_SIZE := Vector3(1.22, 1.35, 1.04)
const BENCH_FOOTPRINT := Vector2(2.8, 1.0)
const PETROL := Color("156279")
const TEAL := Color("22858b")
const ARM_HEIGHT := 0.79
const TEA_RADIUS := 0.52
const TEA_HEIGHT := 0.68

const OAK := Color("995034")
const CARVING := Color("703430")
const SATIN := Color("b7284d")
const PIPING := Color("e36163")
const SILK := Color("6433a4")
const PORCELAIN := Color("3456a0")
const INK := Color("35304a")
const GILT := Color("ffca60")


# The placement check and the sit animation use the same front and
# arm clearances. Fixed benches can also use the two front corners.
static func seat_steps(size: Vector3, corners := false) -> Array[Vector3]:
	var front := size.z*.5+FOOT_RADIUS+SEAT_CLEARANCE
	var arm := size.x*.5+FOOT_RADIUS+SEAT_CLEARANCE
	var steps: Array[Vector3] = [Vector3(0,0,front),Vector3(arm,0,SEAT_STEP_FORWARD),Vector3(-arm,0,SEAT_STEP_FORWARD)]
	if corners:
		steps.append(Vector3(arm,0,front))
		steps.append(Vector3(-arm,0,front))
	return steps

func desk(k, parent: Node3D) -> void:
	var gold: Material = k.mat(GILT, 0.38, 0.08)
	var width := DESK_SIZE.x
	var depth := DESK_SIZE.z
	var top := DESK_SIZE.y
	for side in [-1.0, 1.0]:
		var cabinet: Node3D = k.group(parent, "Pedestal", Vector3(side * CABINET_OFFSET, 0, 0))
		_pedestal(k, cabinet, gold)
	k.box(parent, Vector3(0, 0.88, 0), Vector3(width - 0.18, 0.06, depth - 0.12), k.DARK, 0.018)
	k.box(parent, Vector3(0, 0.935, 0), Vector3(width, 0.075, depth), CARVING, 0.02)
	k.box(parent, Vector3(0, 0.97, 0), Vector3(width - 0.014, 0.014, depth - 0.014), gold)
	k.box(parent, Vector3(0, top - 0.023, 0), Vector3(width, 0.046, depth), OAK, 0.015)
	_runner(k, parent, gold)
	_crystal(k, parent, gold)
	var lights: Node3D = k.group(parent, "Candlesticks", CANDLES)
	_candle(k, lights, Vector3(-0.15, 0, 0.09), 0.40, gold)
	_candle(k, lights, Vector3(0, 0, -0.09), 0.57, gold)
	_candle(k, lights, Vector3(0.16, 0, 0.07), 0.45, gold)
	var coffer: Node3D = k.group(parent, "Keepsake", Vector3(-0.745, top, 0.05))
	coffer.rotation.y = -0.1
	_coffer(k, coffer, gold)
	var book: Node3D = k.group(parent, "Ephemeris", Vector3(0.845, top, -0.04))
	book.rotation.y = -0.16
	_book(k, book, gold)
	_quill(k, k.group(parent, "Inkwell", Vector3(1.375, top, 0.1)), gold)


func _pedestal(k, p: Node3D, gold: Material) -> void:
	for x in [-0.23, 0.23]:
		for z in [-0.405, 0.405]:
			k.cyl(p, Vector3(x, 0.055, z), 0.07, 0.09, 0.11, k.DARK, 8)
			k.cyl(p, Vector3(x, 0.035, z), 0.081, 0.084, 0.027, gold, 8)
	k.box(p, Vector3(0, 0.145, 0), Vector3(0.695, 0.11, 1.1), CARVING, 0.026)
	k.box(p, Vector3(0, 0.202, 0), Vector3(0.665, 0.022, 1.068), k.BRASS)
	k.box(p, Vector3(0, 0.53, 0), Vector3(0.61, 0.65, 0.96), k.WOOD, 0.018)
	# Drawer pulls face the reader. The client sees a carved sun panel.
	for y in [0.32, 0.53, 0.74]:
		k.box(p, Vector3(0, y, -0.492), Vector3(0.57, 0.191, 0.056), CARVING, 0.018)
		k.box(p, Vector3(0, y, -0.522), Vector3(0.474, 0.131, 0.029), OAK, 0.014)
		k.box(p, Vector3(0, y, -0.558), Vector3(0.188, 0.035, 0.056), gold, 0.012)
	k.box(p, Vector3(0, 0.53, 0.485), Vector3(0.48, 0.51, 0.048), CARVING, 0.021)
	k.box(p, Vector3(0, 0.53, 0.507), Vector3(0.395, 0.425, 0.032), k.WOOD, 0.012)
	k.star(p, Vector3(0, 0.53, 0.53), 0.18, gold, 8)
	for x in [-0.274, 0.274]:
		k.box(p, Vector3(x, 0.53, 0.495), Vector3(0.084, 0.65, 0.086), OAK, 0.01)
		k.box(p, Vector3(x, 0.809, 0.495), Vector3(0.102, 0.036, 0.103), gold, 0.006)
		var side := signf(x)
		k.box(p, Vector3(side * 0.31, 0.53, 0), Vector3(0.045, 0.52, 0.81), CARVING, 0.021)
		k.box(p, Vector3(side * 0.33, 0.53, 0), Vector3(0.024, 0.445, 0.73), k.WOOD, 0.01)
		k.star(p, Vector3(side * 0.348, 0.53, 0), 0.149, gold, 8).rotation.y = side * PI / 2.0


func _runner(k, parent: Node3D, gold: Material) -> void:
	var half := RUNNER_WIDTH / 2.0
	var top := DESK_SIZE.y + 0.01
	var edge := DESK_SIZE.z / 2.0 + 0.01
	var hem := RUNNER_HEM
	k.box(parent, Vector3(0, top, 0), Vector3(RUNNER_WIDTH, 0.02, edge * 2.0 - 0.016), SILK, 0.008)
	# The two ends have the same embroidery so the reader gets a finished view too.
	for side in [-1.0, 1.0]:
		var x: float = side * (half - 0.045)
		k.box(parent, Vector3(x, top + 0.012, 0), Vector3(0.021, 0.005, edge * 2.0), gold)
		for z in [-0.42, -0.14, 0.14, 0.42]:
			k.star(parent, Vector3(x * 0.83, top + 0.014, z), 0.041, gold).rotation.x = -PI / 2.0
		var end: Node3D = k.group(parent, "DrapedSilk", Vector3(0, 0, side * edge))
		end.rotation.y = PI if side < 0 else 0.0
		# A solid section keeps the hem visible from the side and below the desk.
		_hem(k, end, half, top + 0.01)
		k.star(end, Vector3(0, 0.776, 0.017), 0.146, gold, 8)
		for sign_x in [-1.0, 1.0]:
			var corner := Vector3(absf(x) * sign_x, hem + 0.036, 0.012)
			k.rod(end, Vector3(corner.x, top + 0.01, corner.z), corner, 0.011, gold)
			k.rod(end, corner, Vector3(0, RUNNER_TIP + 0.063, corner.z), 0.011, gold)
			k.star(end, Vector3(sign_x * 0.247, 0.776, 0.017), 0.053, gold)
		for i in RUNNER_FRINGE:
			var t := remap(float(i), 0, RUNNER_FRINGE - 1, -0.88, 0.88)
			var drop := lerpf(RUNNER_TIP, hem, absf(t))
			k.cyl(end, Vector3(half * t, drop - 0.032, 0), 0.021, 0.009, 0.086, gold, 7)


func _hem(k, p: Node3D, half: float, top: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front := [Vector3(-half, top, 0.01), Vector3(half, top, 0.01),
			Vector3(half, RUNNER_HEM, 0.01), Vector3(0, RUNNER_TIP, 0.01),
			Vector3(-half, RUNNER_HEM, 0.01)]
	var back := []
	for point in front:
		back.append(point + Vector3.FORWARD * 0.018)
	k._facet(st, front.duplicate(), Vector3.BACK)
	k._facet(st, back.duplicate(), Vector3.FORWARD)
	for i in front.size():
		var next := (i + 1) % front.size()
		var edge: Vector3 = front[next] - front[i]
		k._facet(st, [front[i], front[next], back[next], back[i]], Vector3.BACK.cross(edge))
	k._piece(p, Vector3.ZERO, st.commit(), SILK)


func _crystal(k, parent: Node3D, gold: Material) -> void:
	var p: Node3D = k.group(parent, "Astrolabe", CRYSTAL_CENTRE)
	k.cyl(p, Vector3(0, -0.356, 0), 0.19, 0.164, 0.048, k.BRASS, 16)
	k.cyl(p, Vector3(0, -0.337, 0), 0.167, 0.167, 0.016, gold, 16)
	k.cyl(p, Vector3(0, -0.283, 0), 0.11, 0.078, 0.098, k.INDIGO)
	k.cyl(p, Vector3(0, -0.204, 0), 0.106, 0.201, 0.082, k.BRASS, 16)
	k.cyl(p, Vector3(0, -0.16, 0), 0.204, 0.221, 0.021, gold, 16)
	for i in CRYSTAL_CLAWS:
		var claw: Node3D = k.group(p, "Claw")
		claw.rotation.y = (i + 0.5) * TAU / CRYSTAL_CLAWS
		k.rod(claw, Vector3(0, -0.368, 0.198), Vector3(0, -0.19, 0.107), 0.027, gold)
		k.ball(claw, Vector3(0, -0.356, 0.19), Vector3(0.038, 0.025, 0.037), gold, 8)
		k.rod(claw, Vector3(0, -0.20, 0.164), Vector3(0, -0.08, 0.211), 0.02, gold)
		k.ball(claw, Vector3(0, -0.079, 0.211), Vector3.ONE * 0.027, gold, 8)
	# Use an opaque, luminous shell. GL Compatibility can render the inner
	# swirl and view-dependent glass rim without a screen-space refraction pass.
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;
uniform float drift_speed = 0.48;
varying vec3 sphere;
void vertex() {
	sphere = VERTEX;
}
void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float t = TIME * drift_speed;
	float cloud = sin(7.0 * sphere.y + sin(sphere.x * 4.0 + t) + 2.0 * sphere.z);
	float band = smoothstep(0.54, 1.0, cloud);
	vec3 glass = mix(vec3(0.095, 0.026, 0.50), vec3(0.78, 0.08, 1.0), 0.50 - sphere.y * 0.50);
	glass += band * vec3(0.21, 0.08, 0.31);
	glass += vec3(0.65, 0.82, 1.0) * smoothstep(0.34, 0.92, rim);
	glass += vec3(1.0, 0.45, 0.78) * pow(1.0 - rim, 5.0);
	float glint = max(dot(n, normalize(vec3(-0.45, 0.55, 0.80))), 0.0);
	ALBEDO = glass + vec3(1.7) * pow(glint, 64.0);
}
"""
	var glass := ShaderMaterial.new()
	glass.shader = shader
	var orb: MeshInstance3D = k.ball(p, Vector3.ZERO, Vector3.ONE * CRYSTAL_RADIUS, glass, 32)
	orb.set_meta(&"animated", true)


func _candle(k, parent: Node3D, base: Vector3, height: float, gold: Material) -> Node3D:
	var p: Node3D = k.group(parent, "Taper", base)
	var stem := height * 0.48
	k.cyl(p, Vector3(0, 0.021, 0), 0.098, 0.072, 0.042, gold)
	k.cyl(p, Vector3(0, stem / 2.0, 0), 0.042, 0.029, stem, k.BRASS)
	k.ball(p, Vector3(0, stem * 0.58, 0), Vector3.ONE * 0.053, gold)
	k.cyl(p, Vector3(0, stem, 0), 0.057, 0.09, 0.05, gold)
	k.cyl(p, Vector3(0, (height + stem) / 2.0, 0), 0.055, 0.052, height - stem, k.CREAM)
	k.ball(p, Vector3(0.013, height - 0.046, 0.049), Vector3(0.012, 0.046, 0.01), k.CREAM, 8)
	k.cyl(p, Vector3(0, height + 0.012, 0), 0.008, 0.008, 0.03, INK, 6)
	var flame: Material = k.mat(Color("ffb33f"), 0.0, 2.0)
	var glow: Node3D = k.group(p,"Flame",Vector3.ZERO)
	k.ball(glow, Vector3(0, height + 0.05, 0), Vector3(0.027, 0.037, 0.027), flame, 8)
	k.cyl(glow, Vector3(0, height + 0.093, 0), 0.026, 0.0, 0.09, flame, 8).rotation.z = -0.09
	return glow


func _coffer(k, p: Node3D, gold: Material) -> void:
	k.box(p, Vector3(0, 0.08, 0), Vector3(0.345, 0.16, 0.238), CARVING, 0.017)
	k.cyl(p, Vector3(0, 0.132, 0), 0.118, 0.118, 0.344, OAK).rotation.z = PI / 2.0
	for x in [-0.13, 0.13]:
		k.cyl(p, Vector3(x, 0.132, 0), 0.125, 0.125, 0.026, gold).rotation.z = PI / 2.0
		k.box(p, Vector3(x, 0.064, 0), Vector3(0.026, 0.128, 0.248), k.BRASS)
	k.box(p, Vector3(0, 0.139, 0), Vector3(0.35, 0.016, 0.248), k.DARK)
	k.box(p, Vector3(0, 0.116, 0.133), Vector3(0.066, 0.077, 0.025), gold, 0.009)
	k.ball(p, Vector3(0, 0.114, 0.148), Vector3.ONE * 0.012, INK, 8)
	k.star(p, Vector3(0, 0.255, 0), 0.059, gold).rotation.x = -PI / 2.0


func _book(k, p: Node3D, gold: Material) -> void:
	const LINE_WIDTHS := [0.201, 0.168, 0.191, 0.209, 0.182, 0.125]
	k.box(p, Vector3(0, 0.021, 0), Vector3(0.674, 0.042, 0.48), k.INDIGO, 0.012)
	k.box(p, Vector3(0, 0.048, 0), Vector3(0.642, 0.037, 0.46), Color("c38e59"), 0.009)
	# Each stack tilts away from the gutter, carrying the ink and gold leaf.
	for side in [-1.0, 1.0]:
		var page: Node3D = k.group(p, "Leaf", Vector3(side * 0.157, 0.079, 0))
		page.rotation.z = side * 0.097
		k.box(page, Vector3.ZERO, Vector3(0.31, 0.061, 0.449), k.CREAM, 0.011)
		k.box(page, Vector3(0, 0.032, -0.163), Vector3(0.236, 0.005, 0.011), gold)
		for i in LINE_WIDTHS.size():
			if side > 0 and i < 3:
				continue
			var width: float = LINE_WIDTHS[i]
			k.box(page, Vector3(width / 2.0 - 0.104, 0.032, -0.111 + i * 0.054),
					Vector3(width, 0.004, 0.011), INK)
		if side > 0:
			k.star(page, Vector3(0, 0.034, -0.056), 0.075, k.PURPLE, 8).rotation.x = -PI / 2.0
	k.box(p, Vector3(0, 0.094, 0.094), Vector3(0.028, 0.006, 0.4), SATIN)


func _quill(k, p: Node3D, gold: Material) -> void:
	k.cyl(p, Vector3(0, 0.024, 0), 0.105, 0.106, 0.048, gold, 8)
	k.cyl(p, Vector3(0, 0.079, 0), 0.113, 0.086, 0.081, k.INDIGO, 8)
	k.cyl(p, Vector3(0, 0.136, 0), 0.066, 0.066, 0.04, gold, 8)
	k.cyl(p, Vector3(0, 0.156, 0), 0.046, 0.046, 0.004, INK, 8)
	var quill: Node3D = k.group(p, "Feather", Vector3(0, 0.15, 0))
	quill.rotation.z = -0.44
	quill.rotation.y = -0.38
	k.rod(quill, Vector3.ZERO, Vector3(0, 0.461, 0), 0.008, k.BRASS)
	for side in [-1.0, 1.0]:
		var wing: MeshInstance3D = k.ball(quill, Vector3(side * 0.026, 0.306, 0),
				Vector3(0.031, 0.178, 0.011), k.CREAM, 10)
		wing.rotation.z = -side * 0.041
		for y in [0.213, 0.274, 0.335]:
			k.rod(quill, Vector3(0, y, 0.009), Vector3(side * 0.047, y + 0.054, 0.009),
					0.004, gold, 6)


func chair(k, parent: Node3D, lounge: bool) -> void:
	var size := LOUNGE_SIZE if lounge else READING_SIZE
	var gold: Material = k.mat(GILT, 0.38, 0.08)
	# Keep the lip behind the shins in both seats. The extra depth on the
	# lounge chair belongs to the padded arms and rear frame.
	var seat := Vector3(SEAT_WIDTH, 0.16, SEAT_FRONT - BACK_FACE)
	var centre_z := BACK_FACE + seat.z / 2.0
	var seat_y := SEAT_HEIGHT - seat.y / 2.0
	var rail_depth := minf(SEAT_FRONT * 2.0, size.z - 0.05)
	for side in [-1.0, 1.0]:
		for end in [-1.0, 1.0]:
			var foot := Vector3(side * (size.x / 2.0 - 0.08), 0, end * (size.z / 2.0 - 0.084))
			k.cyl(parent, foot + Vector3.UP * 0.162, 0.043, 0.065, 0.324, k.DARK, 8)
			k.cyl(parent, foot + Vector3.UP * 0.052, 0.048, 0.052, 0.04, gold, 8)
		_armrest(k, parent, size, side, lounge, gold)
	k.box(parent, Vector3(0, 0.289, 0), Vector3(size.x - 0.05, 0.152, rail_depth), CARVING, 0.027)
	k.box(parent, Vector3(0, 0.32, 0), Vector3(size.x - 0.04, 0.016, rail_depth + 0.01), k.BRASS)
	k.box(parent, Vector3(0, seat_y, centre_z), seat, SATIN, 0.063)
	k.box(parent, Vector3(0, seat_y, centre_z), Vector3(seat.x + 0.004, 0.014, seat.z + 0.004), PIPING)
	_backrest(k, parent, size, lounge, gold)


func _armrest(k, p: Node3D, size: Vector3, side: float, lounge: bool, gold: Material) -> void:
	var width := (size.x - SEAT_WIDTH) / 2.0
	var x := side * (SEAT_WIDTH + width) / 2.0
	var front := size.z / 2.0 - 0.049
	var roll_y := ARM_HEIGHT - width / 2.0
	if lounge:
		k.box(p, Vector3(x, 0.492, 0), Vector3(width - 0.014, 0.47, size.z - 0.098), k.WINE, 0.042)
	else:
		k.cyl(p, Vector3(x, 0.515, front - 0.049), 0.038, 0.031, 0.451, CARVING)
		k.cyl(p, Vector3(x, 0.643, front - 0.049), 0.04, 0.04, 0.031, gold)
		k.box(p, Vector3(x, roll_y - 0.043, 0), Vector3(width, 0.059, front * 2.0), CARVING, 0.013)
	k.box(p, Vector3(x, roll_y, 0), Vector3(width, width, front * 2.0), SATIN, width * 0.35)
	k.ball(p, Vector3(x, roll_y, front), Vector3(width * 0.42, width * 0.42, 0.029), gold)


func _backrest(k, p: Node3D, size: Vector3, lounge: bool, gold: Material) -> void:
	const TUFT_RISE := 0.035
	const PANEL_WIDTH := 0.84
	var front := BACK_FACE - TUFT_RISE
	var rear := -size.z / 2.0
	var z := (front + rear) / 2.0
	var thickness := front - rear
	var top := size.y - (0.115 if lounge else 0.48)
	var height := top - SEAT_HEIGHT
	var y := SEAT_HEIGHT + height / 2.0
	k.box(p, Vector3(0, y - 0.065, z), Vector3(PANEL_WIDTH + 0.055, height + 0.155, thickness),
			k.WINE, 0.026)
	k._piece(p, Vector3(0, SEAT_HEIGHT, front), _quilting(PANEL_WIDTH, height, TUFT_RISE), SATIN)
	# Frame the back as well. This side is prominent on the near chair at spawn.
	k.box(p, Vector3(0, y, rear + 0.006), Vector3(PANEL_WIDTH - 0.02, height, 0.017), CARVING)
	k.box(p, Vector3(0, y, rear), Vector3(PANEL_WIDTH - 0.11, height - 0.09, 0.017), k.WINE)
	k.star(p, Vector3(0, y, rear - 0.012), 0.142, gold, 8).rotation.y = PI
	var post_top := top - 0.021 if lounge else top + 0.146
	var post_base := SEAT_HEIGHT - 0.149
	for side in [-1.0, 1.0]:
		var x: float = side * (PANEL_WIDTH / 2.0 + 0.029)
		k.box(p, Vector3(x, (post_base + post_top) / 2.0, z),
				Vector3(0.09, post_top - post_base, thickness + 0.026), OAK, 0.017)
		k.box(p, Vector3(x, post_top - 0.033, z), Vector3(0.096, 0.066, thickness + 0.032), gold, 0.015)
	if not lounge:
		var crown := Vector3(0, top + 0.194, z)
		k.box(p, crown, Vector3(0.975, 0.388, thickness + 0.011), CARVING, 0.04)
		k.box(p, crown, Vector3(0.886, 0.323, thickness + 0.03), k.INDIGO, 0.038)
		for side in [-1.0, 1.0]:
			var badge: Node3D = k.group(p, "RoyalStar", crown + Vector3(0, 0, side * (thickness / 2.0 + 0.02)))
			badge.rotation.y = PI if side < 0 else 0.0
			k.star(badge, Vector3.ZERO, 0.157, gold, 8)
			for x in [-0.291, 0.291]:
				k.star(badge, Vector3(x, 0, 0), 0.055, gold)
	var rail_y := size.y - 0.119
	for side in [-1.0, 1.0]:
		var rail: Node3D = k.group(p, "Crest", Vector3(side * 0.234, rail_y, z))
		rail.rotation.z = -side * 0.219
		k.box(rail, Vector3.ZERO, Vector3(0.5, 0.096, thickness + 0.045), OAK, 0.018)
		k.box(rail, Vector3(0, 0.049, 0), Vector3(0.5, 0.022, thickness + 0.052), gold, 0.008)


func _quilting(width: float, height: float, rise: float) -> ArrayMesh:
	# Crossing diagonal seams depress the velvet. A continuous surface gives
	# each diamond a rounded profile, without spawning separate cushion nodes.
	const DIAMONDS := Vector2i(3, 2)
	const STEPS := DIAMONDS * 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in STEPS.y + 1:
		for column in STEPS.x + 1:
			var u := float(column) / STEPS.x
			var v := float(row) / STEPS.y
			var x := u * DIAMONDS.x
			var y := v * DIAMONDS.y
			var puff := absf(sin((x + y) * PI) * sin((x - y) * PI))
			st.add_vertex(Vector3((u - 0.5) * width, v * height, rise * puff))
			if column > 0 and row > 0:
				var corner := row * (STEPS.x + 1) + column
				var lower := corner - STEPS.x - 1
				for index in [lower - 1, corner - 1, corner, corner, lower, lower - 1]:
					st.add_index(index)
	st.generate_normals()
	st.deindex()
	return st.commit()


func bench(k, parent: Node3D) -> void:
	const ARM_WIDTH := 0.15
	const ROLL_RADIUS := 0.163
	const CUSHION_HEIGHT := 0.18
	var gold: Material = k.mat(GILT, 0.38, 0.08)
	var width := BENCH_FOOTPRINT.x
	var depth := BENCH_FOOTPRINT.y
	var span := width - ARM_WIDTH * 2.0
	var seat := Vector3(0, SEAT_HEIGHT - CUSHION_HEIGHT / 2.0, 0)
	k.box(parent, Vector3(0, 0.27, 0), Vector3(width - 0.058, 0.144, depth - 0.10), OAK, 0.032)
	k.box(parent, Vector3(0, 0.256, 0), Vector3(width - 0.076, 0.069, depth - 0.091), CARVING, 0.015)
	k.box(parent, seat, Vector3(span, CUSHION_HEIGHT, SEAT_FRONT * 2.0), TEAL, 0.073)
	k.box(parent, seat, Vector3(span, 0.018, SEAT_FRONT * 2.0 + 0.006), gold, 0.008)
	for side: float in [-1.0, 1.0]:
		var x := side * (width - ARM_WIDTH) / 2.0
		var arm := Vector3(x, ARM_HEIGHT - 0.06, 0)
		for end: float in [-1.0, 1.0]:
			var post := Vector3(x, 0, end * (depth / 2.0 - 0.094))
			k.cyl(parent, post + Vector3.UP * 0.119, 0.038, 0.073, 0.238, CARVING, 8)
			k.cyl(parent, post + Vector3.UP * 0.041, 0.049, 0.057, 0.043, gold, 8)
			k.cyl(parent, post + Vector3.UP * 0.495, 0.059, 0.046, 0.404, OAK, 8)
			k.ball(parent, post + Vector3.UP * 0.595, Vector3(0.065, 0.05, 0.065), gold)
		k.box(parent, arm, Vector3(ARM_WIDTH, 0.12, depth), OAK, 0.04)
		k.box(parent, arm + Vector3.UP * 0.057, Vector3(0.128, 0.022, depth - 0.057), gold, 0.01)
		# A pair of low rolls leaves the window glass clear behind the sitter.
		var roll := Vector3(side * span / 4.0, SEAT_HEIGHT + ROLL_RADIUS - 0.015,
				ROLL_RADIUS - depth / 2.0 + 0.005)
		k.cyl(parent, roll, ROLL_RADIUS, ROLL_RADIUS, span / 2.0 - 0.005, PETROL, 16).rotation.z = PI / 2.0
		for band: float in [-0.51, 0.51]:
			var trim := roll + Vector3.RIGHT * band
			k.cyl(parent, trim, ROLL_RADIUS + 0.004, ROLL_RADIUS + 0.004, 0.02, gold, 16).rotation.z = PI / 2.0
		var pillow: Node3D = k.group(parent, "Star cushion", Vector3(side * 0.925, SEAT_HEIGHT + 0.25, -0.02))
		pillow.rotation = Vector3(-0.28, -side * 0.29, -side * 0.12)
		k.box(pillow, Vector3.ZERO, Vector3(0.495, 0.478, 0.192), k.INDIGO, 0.086)
		k.box(pillow, Vector3.ZERO, Vector3(0.499, 0.482, 0.017), gold, 0.008)
		k.star(pillow, Vector3(0, 0, 0.101), 0.141, gold, 8)
		for i in 4:
			var angle := (i + 0.5) * PI / 2.0
			k.star(pillow, Vector3(cos(angle) * 0.161, sin(angle) * 0.161, 0.101), 0.029, TEAL)


func tea(k, parent: Node3D) -> void:
	const FEET := 4
	var gold: Material = k.mat(GILT, 0.38, 0.08)
	for i in FEET:
		var foot: Node3D = k.group(parent, "Foot")
		foot.rotation.y = (i + 0.5) * TAU / FEET
		k.rod(foot, Vector3(0, 0.084, 0.306), Vector3(0, 0.144, 0.052), 0.05, OAK)
		k.cyl(foot, Vector3(0, 0.051, 0.303), 0.051, 0.062, 0.102, k.BRASS, 8)
	k.cyl(parent, Vector3(0, 0.167, 0), 0.149, 0.093, 0.124, CARVING)
	k.cyl(parent, Vector3(0, 0.234, 0), 0.12, 0.111, 0.038, gold)
	k.ball(parent, Vector3(0, 0.355, 0), Vector3(0.107, 0.144, 0.107), OAK)
	k.cyl(parent, Vector3(0, 0.493, 0), 0.075, 0.207, 0.153, CARVING)
	k.cyl(parent, Vector3(0, 0.565, 0), 0.41, 0.49, 0.056, k.DARK, 24)
	k.cyl(parent, Vector3(0, 0.618, 0), TEA_RADIUS - 0.004, TEA_RADIUS - 0.004, 0.058, OAK, 24)
	k.cyl(parent, Vector3(0, 0.649, 0), TEA_RADIUS, TEA_RADIUS, 0.021, gold, 24)
	k.cyl(parent, Vector3(0, TEA_HEIGHT - 0.011, 0), TEA_RADIUS, TEA_RADIUS - 0.02, 0.022, CARVING, 24)
	var pot: Node3D = k.group(parent, "TeaService", Vector3(0, TEA_HEIGHT, -0.107))
	_teapot(k, pot, gold)
	for side in [-1.0, 1.0]:
		var cup: Node3D = k.group(parent, "Cup", Vector3(0.221 * side, TEA_HEIGHT, 0.196))
		cup.rotation.y = PI if side < 0 else 0.0
		k.cyl(cup, Vector3(0, 0.011, 0), 0.101, 0.134, 0.022, k.CREAM, 16)
		k.cyl(cup, Vector3(0, 0.021, 0), 0.134, 0.132, 0.007, gold, 16)
		k.cyl(cup, Vector3(0, 0.069, 0), 0.055, 0.087, 0.096, k.CREAM, 16)
		k.cyl(cup, Vector3(0, 0.116, 0), 0.087, 0.087, 0.009, gold, 16)
		k.cyl(cup, Vector3(0, 0.121, 0), 0.075, 0.075, 0.003, Color("632922"), 16)
		_handle(k, cup, Vector3(0.074, 0.077, 0), 0.039, 0.009, gold)


func _teapot(k, p: Node3D, gold: Material) -> void:
	k.cyl(p, Vector3(0, 0.023, 0), 0.115, 0.099, 0.046, gold, 16)
	k.ball(p, Vector3(0, 0.139, 0), Vector3(0.163, 0.138, 0.163), PORCELAIN, 16)
	k.cyl(p, Vector3(0, 0.237, 0), 0.121, 0.116, 0.02, gold, 16)
	k.cyl(p, Vector3(0, 0.267, 0), 0.119, 0.059, 0.049, PORCELAIN, 16)
	k.ball(p, Vector3(0, 0.304, 0), Vector3.ONE * 0.035, gold)
	for side in [-1.0, 1.0]:
		k.star(p, Vector3(0, 0.14, 0.164 * side), 0.068, gold, 8)
	_handle(k, p, Vector3(0.146, 0.167, 0), 0.087, 0.019, gold)
	k.rod(p, Vector3(-0.11, 0.105, 0), Vector3(-0.209, 0.162, 0), 0.045, PORCELAIN, 10)
	var tip := Vector3(-0.267, 0.241, 0)
	var direction := Vector3(-0.058, 0.079, 0).normalized()
	k.rod(p, tip - direction * 0.116, tip, 0.031, PORCELAIN, 10)
	k.rod(p, tip - direction * 0.017, tip, 0.038, gold, 10)
	k.rod(p, tip, tip + direction * 0.002, 0.023, INK, 10)


func _handle(k, p: Node3D, centre: Vector3, radius: float, wire: float, gold: Material) -> void:
	const SEGMENTS := 8
	const SWEEP := PI * 0.73
	var previous := Vector3.ZERO
	for i in SEGMENTS + 1:
		var angle := lerpf(-SWEEP, SWEEP, float(i) / SEGMENTS)
		var point := centre + Vector3(cos(angle), sin(angle), 0) * radius
		if i > 0:
			var overlap := (point - previous).normalized() * wire * 0.2
			k.rod(p, previous - overlap, point + overlap, wire, gold)
		previous = point
