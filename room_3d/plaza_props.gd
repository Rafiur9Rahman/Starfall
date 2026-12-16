extends RefCounted
## Market fixtures. Origins sit on the paving, with counters facing +Z.
## The host owns collisions and batches each fixture after assembly.

const IRON := Color("292941")
const CEDAR := Color("aa5736")
const HONEY := Color("d68a46")
const LIMESTONE := Color("c5b3ad")
const SLATE := Color("756a85")
const LAPIS := Color("304679")
const VERDIGRIS := Color("207374")
const LAMPLIGHT := Color("ffb343")
const POOL := Color("199cca")
const SPRAY := Color("6ce3ff")
const DROPLET := Color("baffff")
const MAPLE := [Color("ad4538"), Color("db5a30"), Color("ed8537"), Color("feb854")]
const JADE := [Color("165253"), Color("1a7762"), Color("459951"), Color("8bbc54")]
const FRUITS := [Color("ef373f"), Color("ff9731"), Color("9fcc42")]
const FLOWERS := [Color("ed4675"), Color("ffd13f"), Color("be82ff")]
const BAKERY_CANVAS := Color("d34b45")
const LAMP_Y := 2.88
const POOL_RADIUS := 2.15
const RIM_BLOCKS := 24
const ORRERY_CENTER := Vector3(0, 2.6, 0)
const ORRERY_SEGMENTS := 28
const CROWN_CLUMPS := 7
const CROWN_LIFT := .7
const PLANTER_RADIUS := 0.68
const CANOPY_STRIPES := 11
const COUNTER_Y := 0.91
const STALL_WIDTH := 3.4
const STALL_DEPTH := 1.8
const RIDGE_Y := 3.0
const EAVE_Y := 2.24
const BENCH_SEAT_Y := 0.52
var _crown_mesh: ArrayMesh


class FountainSpray extends MultiMeshInstance3D:
	## The streams and bright moving beads share the same parabolic arc.
	## Group beads into one draw call and keep them out of the static batch.
	const JETS := 8
	const SECTIONS := 12
	const BEADS := 5
	const START := Vector3(0, 1.52, 0.74)
	const END := Vector3(0, 0.548, 1.69)
	const ARC := 1.6
	const TRAVEL_SECONDS := 0.58
	var phase := 0.0

	func _point(t: float) -> Vector3:
		return START.lerp(END, t) + Vector3.UP * (ARC * t * (1.0 - t))

	func build(k, parent: Node3D) -> void:
		set_meta(&"animated", true)
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var water: Material = k.mat(SPRAY, 0.0, 0.52)
		var pearl := SphereMesh.new()
		pearl.radius = 0.035
		pearl.height = 0.07
		pearl.radial_segments = 6
		pearl.rings = 3
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = pearl
		multimesh.instance_count = JETS * BEADS
		material_override = k.mat(DROPLET, 0.0, 1.0)
		for i in JETS:
			var outlet: Node3D = k.group(parent, "Spout")
			outlet.rotation.y = i * TAU / JETS
			k.ball(outlet, START, Vector3(0.11, 0.1, 0.11), k.GOLD, 8)
			k.ball(outlet, END, Vector3(0.15, 0.035, 0.15), water, 8)
			for j in SECTIONS:
				var t := float(j) / SECTIONS
				k.rod(outlet, _point(t), _point(float(j + 1) / SECTIONS),
					lerpf(0.037, 0.018, t), water, 6)
		_process(0.0)

	func _process(delta: float) -> void:
		if Settings.reduced_motion and delta > 0.0:
			return
		phase = fposmod(phase + delta / TRAVEL_SECONDS, 1.0)
		for i in JETS:
			var yaw := i * TAU / JETS
			for j in BEADS:
				var t := fposmod(phase + float(j) / BEADS + 0.33 * i, 1.0)
				var point := _point(t)
				point.x += sin(i * 2 + j * 4) * 0.068 * t
				point.y += sin(t * PI) * 0.048 * cos(j)
				var pos := point.rotated(Vector3.UP, yaw)
				multimesh.set_instance_transform(i * BEADS + j, Transform3D(Basis.IDENTITY, pos))


func fountain(k, parent: Node3D) -> FountainSpray:
	var gilded: Material = k.mat(k.GOLD, 0.36, 0.12)
	var blue: Material = k.mat(POOL, 0.16, 0.38)
	k.cyl(parent, Vector3.UP * 0.075, POOL_RADIUS, 2.06, 0.15, SLATE, RIM_BLOCKS)
	k.cyl(parent, Vector3.UP * 0.196, 2.06, 1.97, 0.092, LIMESTONE, RIM_BLOCKS)
	k.cyl(parent, Vector3.UP * 0.36, 1.97, 2.015, 0.24, LAPIS, RIM_BLOCKS)
	k.cyl(parent, Vector3.UP * 0.475, 2.062, 2.062, 0.045, gilded, RIM_BLOCKS)
	k.cyl(parent, Vector3.UP * 0.515, 1.96, 1.96, 0.068, blue, RIM_BLOCKS)
	for i in RIM_BLOCKS:
		var angle := TAU * (i + 0.5) / RIM_BLOCKS
		var radial := Vector3.BACK.rotated(Vector3.UP, angle)
		k.box(parent, radial * 1.98 + Vector3.UP * 0.569, Vector3(0.507, 0.166, 0.302),
			LIMESTONE, 0.028).rotation.y = angle
		k.star(parent, radial * 1.979 + Vector3.UP * 0.356, 0.098, gilded).rotation = Vector3(-0.185, angle, 0)
	# Pedestal, flared upper cup and tapering axis of the little orrery.
	for band in [
		[0.61, 0.65, 0.57, 0.17, SLATE], [0.74, 0.57, 0.39, 0.11, gilded],
		[0.96, 0.39, 0.285, 0.35, LAPIS], [1.16, 0.35, 0.38, 0.09, gilded],
		[1.3, 0.38, 0.72, 0.22, LIMESTONE], [1.44, 0.72, 0.79, 0.09, LAPIS],
		[1.505, 0.8, 0.8, 0.057, gilded], [1.532, 0.73, 0.73, 0.032, blue],
		[1.695, 0.285, 0.12, 0.33, VERDIGRIS], [1.88, 0.135, 0.135, 0.075, gilded],
	]:
		k.cyl(parent, Vector3.UP * band[0], band[1], band[2], band[3], band[4], 16)
	var streams := FountainSpray.new()
	parent.add_child(streams)
	streams.build(k, parent)
	# The inclined orbital rings read from both street level and overhead.
	for ring in [Vector2(0.7, 0.0), Vector2(0.58, 1.04)]:
		var orbit: Node3D = k.group(parent, "Orbit", ORRERY_CENTER)
		orbit.rotation = Vector3(ring.y, ring.y * 0.74, 0)
		for i in ORRERY_SEGMENTS:
			var a := Vector3.UP.rotated(Vector3.FORWARD, TAU * i / ORRERY_SEGMENTS)
			var b := a.rotated(Vector3.FORWARD, TAU / ORRERY_SEGMENTS)
			k.rod(orbit, a * ring.x, b * ring.x, 0.026, gilded, 6)
			if i % 7 == 0:
				k.ball(orbit, a * ring.x, Vector3.ONE * 0.078, gilded, 8)
	var sun: Material = k.mat(Color("ffcf51"), 0.0, 0.68)
	k.ball(parent, ORRERY_CENTER, Vector3.ONE * 0.218, sun, 12)
	for i in 3:
		k.star(parent, ORRERY_CENTER, 0.485, sun, 8).rotation.y = PI * i / 3
	return streams


func _foliage() -> ArrayMesh:
	if _crown_mesh == null:
		# Perturb a single low-poly shell and split its normals at the faces.
		# Reusing this shape at several angles gives the crowns uneven edges.
		var shell := SphereMesh.new()
		shell.radius = 1.0
		shell.height = 2.0
		shell.radial_segments = 8
		shell.rings = 4
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		for p: Vector3 in shell.get_faces():
			var bulge := 1.0 + 0.09 * sin(p.dot(Vector3(7, 9, 11)))
			surface.add_vertex(p * bulge)
		surface.generate_normals()
		_crown_mesh = surface.commit()
	return _crown_mesh


func _clump(k, parent: Node3D, pos: Vector3, size: Vector3, tint: Color, yaw: float) -> void:
	var leaves := MeshInstance3D.new()
	leaves.mesh = _foliage()
	leaves.material_override = k.mat(tint)
	leaves.scale = size
	leaves.rotation.y = yaw
	leaves.position = pos
	parent.add_child(leaves)


func tree(k, parent: Node3D, variant: int) -> void:
	var colours := JADE if variant % 2 == 0 else MAPLE
	k.cyl(parent, Vector3.UP * 0.063, PLANTER_RADIUS, 0.62, 0.126, SLATE)
	k.cyl(parent, Vector3.UP * 0.292, 0.53, 0.62, 0.345, LAPIS)
	k.cyl(parent, Vector3.UP * 0.459, PLANTER_RADIUS, 0.665, 0.081, k.BRASS)
	k.cyl(parent, Vector3.UP * 0.504, 0.64, 0.64, 0.05, LIMESTONE)
	k.cyl(parent, Vector3.UP * 0.531, 0.559, 0.559, 0.02, k.DARK)
	for i in 6:
		var angle := TAU * i / 6
		var radial := Vector3.BACK.rotated(Vector3.UP, angle)
		k.star(parent, radial * 0.585 + Vector3.UP * 0.295, 0.113, k.GOLD).rotation = Vector3(-0.25, angle, 0)
		_clump(k, parent, radial * 0.394 + Vector3.UP * 0.574,
			Vector3(0.27, 0.156, 0.23), JADE[1 + i % 2], angle)
	var bark: Color = k.WOOD
	k.cyl(parent, Vector3.UP * (1.56 + CROWN_LIFT * .5), 0.257, 0.133, 2.08 + CROWN_LIFT, bark, 8)
	parent = k.group(parent, "Crown", Vector3.UP * CROWN_LIFT)
	for i in CROWN_CLUMPS:
		var angle := TAU * i / CROWN_CLUMPS + variant * 1.43
		var radial := Vector3.BACK.rotated(Vector3.UP, angle)
		var joint := radial * 0.597 + Vector3.UP * (2.333 + i * 0.096)
		var end := radial * 0.94 + Vector3.UP * (3.3 + 0.17 * (i % 3))
		k.rod(parent, Vector3.UP * (1.73 + i * 0.12), joint, 0.113, bark, 7)
		k.rod(parent, joint, end, 0.084, bark, 7)
		_clump(k, parent, end, Vector3(0.95, 0.712, 0.863), colours[i % 3], angle)
		if i % 2 == 0:
			_clump(k, parent, radial * 0.65 + Vector3.UP * 4.088,
				Vector3(0.913, 0.764, 0.938), colours[1 + i % 3], -angle)
	_clump(k, parent, Vector3(0, 4.49, 0), Vector3(1.026, 0.831, 1.148), colours[3], float(variant))


func lamp(k, parent: Node3D) -> void:
	for band in [
		[0.07, 0.23, 0.215, 0.14, IRON], [0.157, 0.215, 0.202, 0.035, k.BRASS],
		[0.357, 0.183, 0.125, 0.366, IRON], [0.564, 0.142, 0.142, 0.059, k.BRASS],
		[0.669, 0.137, 0.077, 0.154, IRON], [1.54, 0.073, 0.055, 1.6, IRON],
		[0.75, 0.095, 0.095, 0.05, k.GOLD], [2.28, 0.085, 0.085, 0.054, k.GOLD],
		[2.418, 0.064, 0.12, 0.235, IRON], [2.529, 0.113, 0.212, 0.078, k.BRASS],
	]:
		k.cyl(parent, Vector3.UP * band[0], band[1], band[2], band[3], band[4], 8)
	var head: Node3D = k.group(parent, "Lantern", Vector3.UP * LAMP_Y)
	k.cyl(head, Vector3.DOWN * 0.288, 0.245, 0.245, 0.058, IRON, 6)
	k.cyl(head, Vector3.ZERO, 0.194, 0.297, 0.523, k.mat(LAMPLIGHT, 0, 1.62), 6)
	for i in 6:
		var angle := TAU * i / 6
		var axis := Vector3.BACK.rotated(Vector3.UP, angle)
		k.rod(head, axis * 0.2 + Vector3.DOWN * 0.27, axis * 0.302 + Vector3.UP * 0.273, 0.024, IRON, 6)
		k.ball(head, axis * 0.302 + Vector3.UP * 0.248, Vector3.ONE * 0.039, k.GOLD, 6)
	k.cyl(head, Vector3.UP * 0.268, 0.319, 0.34, 0.033, k.BRASS, 6)
	k.cyl(head, Vector3.UP * 0.312, 0.371, 0.371, 0.059, IRON, 6)
	k.cyl(head, Vector3.UP * 0.429, 0.369, 0.119, 0.186, VERDIGRIS, 6)
	k.cyl(head, Vector3.UP * 0.585, 0.116, 0.016, 0.145, IRON, 6)
	k.ball(head, Vector3.UP * 0.676, Vector3.ONE * 0.064, k.GOLD, 8)


func bench(k, parent: Node3D) -> void:
	for i in 4:
		k.box(parent, Vector3(0, BENCH_SEAT_Y - 0.036, i * 0.175 - 0.221),
			Vector3(2.23, 0.072, 0.159), CEDAR, 0.015)
	for i in 3:
		k.box(parent, Vector3(0, 0.694 + i * 0.168, -0.29 - i * 0.02),
			Vector3(2.3, 0.147, 0.067), CEDAR, 0.012).rotation.x = -0.12
	for side in [-1, 1]:
		var x: float = side * 1.008
		for z in [-1, 1]:
			var foot := Vector3(x, 0.044, z * 0.3)
			k.box(parent, foot, Vector3(0.165, 0.085, 0.156), IRON, 0.019)
			k.rod(parent, foot, Vector3(x, 0.424, z * 0.18), 0.049, IRON)
		k.box(parent, Vector3(x, 0.416, 0.04), Vector3(0.124, 0.076, 0.68), IRON, 0.017)
		k.rod(parent, Vector3(x, 0.407, -0.227), Vector3(x, 1.14, -0.314), 0.053, IRON)
		k.rod(parent, Vector3(x, 0.515, 0.217), Vector3(x, 0.769, 0.217), 0.04, IRON)
		k.box(parent, Vector3(x, 0.793, 0.008), Vector3(0.139, 0.074, 0.607), IRON, 0.025)
		k.ball(parent, Vector3(x, 1.14, -0.314), Vector3.ONE * 0.068, k.GOLD, 8)
		k.ball(parent, Vector3(x, 0.776, 0.298), Vector3.ONE * 0.046, k.BRASS, 8)
	k.star(parent, Vector3(0, 0.868, -0.269), 0.122, k.GOLD, 8).rotation.x = -0.12


func stall(k, parent: Node3D, kind: String) -> void:
	# The locked and open stalls both carry the bakery's coral colours.
	var shade: Color = BAKERY_CANVAS
	if kind == "fruit":
		shade = VERDIGRIS
	elif kind == "flowers":
		shade = k.PURPLE
	var post_x := STALL_WIDTH * 0.5 - 0.11
	var post_z := STALL_DEPTH * 0.5 - 0.126
	k.box(parent, Vector3.UP * 0.074, Vector3(STALL_WIDTH, 0.148, STALL_DEPTH), k.WOOD, 0.032)
	for x in [-post_x, post_x]:
		for z in [-post_z, post_z]:
			k.box(parent, Vector3(x, 1.18, z), Vector3(0.142, 2.36, 0.142), CEDAR, 0.014)
			k.box(parent, Vector3(x, 0.22, z), Vector3(0.182, 0.29, 0.182), k.DARK, 0.017)
			k.box(parent, Vector3(x, 0.397, z), Vector3(0.18, 0.067, 0.18), k.BRASS)
			k.rod(parent, Vector3(x, 1.836, z), Vector3(x * 0.72, 2.296, z), 0.044, k.WOOD, 6)
		k.rod(parent, Vector3(x, 2.276, -post_z), Vector3(x, 2.276, post_z), 0.083, k.WOOD)
		k.rod(parent, Vector3(x, 2.286, 0), Vector3(x, RIDGE_Y, 0), 0.076, k.WOOD)
		k.ball(parent, Vector3(x, RIDGE_Y + 0.09, 0), Vector3.ONE * 0.084, k.GOLD, 8)
	# Panels all around, so the stall also reads from the path behind it.
	k.box(parent, Vector3(0, 0.48, 0), Vector3(3.178, 0.747, 1.566), k.WOOD, 0.016)
	for z in [-1, 1]:
		for i in 10:
			k.box(parent, Vector3((i - 4.5) * 0.301, 0.48, z * 0.81),
				Vector3(0.293, 0.7, 0.067), CEDAR, 0.009)
		for y in [0.218, 0.761]:
			k.box(parent, Vector3(0, y, z * 0.842), Vector3(3.081, 0.074, 0.042), k.WOOD, 0.008)
		k.box(parent, Vector3(0, 0.561, z * 0.868), Vector3(0.616, 0.63, 0.025), shade)
		k.box(parent, Vector3(0, 0.299, z * 0.886), Vector3(0.617, 0.04, 0.016), k.GOLD)
		if kind in ["bread", "closed"]:
			k.ball(parent, Vector3(0, 0.572, z * 0.876), Vector3(0.23, 0.123, 0.037), k.GOLD, 10)
			for j in [-1, 0, 1]:
				k.ball(parent, Vector3(j * 0.094, 0.608, z * 0.909),
					Vector3(0.018, 0.066, 0.009), k.CREAM, 6).rotation.z = -0.36
		else:
			k.star(parent, Vector3(0, 0.578, z * 0.884), 0.203, k.GOLD, 8)
	k.box(parent, Vector3(0, COUNTER_Y - 0.046, 0), Vector3(STALL_WIDTH, 0.092, STALL_DEPTH), HONEY, 0.018)
	_awning(k, parent, shade)
	if kind == "closed":
		_shutters(k, parent)
		return
	for x in [-1.32, 1.32]:
		k.rod(parent, Vector3(x, 2.61, 0.293), Vector3(x, 1.94, 0.293), 0.009, k.BRASS)
		k.cyl(parent, Vector3(x, 1.852, 0.293), 0.079, 0.119, 0.192, k.mat(LAMPLIGHT, 0, 1.28), 6)
		k.cyl(parent, Vector3(x, 1.969, 0.293), 0.146, 0.045, 0.073, IRON, 6)
		k.cyl(parent, Vector3(x, 1.752, 0.293), 0.072, 0.102, 0.039, k.BRASS, 6)
	match kind:
		"fruit": _fruit(k, parent)
		"flowers": _flowers(k, parent)
		"bread": _bread(k, parent)


func _awning(k, parent: Node3D, shade: Color) -> void:
	const OVERHANG := 0.18
	var pitch := RIDGE_Y - EAVE_Y
	var run := STALL_DEPTH * 0.5 + OVERHANG
	var width := (STALL_WIDTH + 2.0 * OVERHANG) / CANOPY_STRIPES
	var slope := atan2(pitch, run)
	var span := Vector2(pitch, run).length()
	k.rod(parent, Vector3(-1.92, RIDGE_Y, 0), Vector3(1.92, RIDGE_Y, 0), 0.07, k.WOOD)
	for i in CANOPY_STRIPES:
		var x := (i - 0.5 * (CANOPY_STRIPES - 1)) * width
		var dye: Color = shade if i % 2 == 0 else k.CREAM
		for side in [-1, 1]:
			k.box(parent, Vector3(x, EAVE_Y + pitch * 0.5, side * run * 0.5),
				Vector3(width, 0.075, span), dye, 0.009).rotation.x = side * slope
			k.box(parent, Vector3(x, EAVE_Y - 0.038, side * run), Vector3(width, 0.123, 0.05), dye)
			var fringe := Vector3(x, EAVE_Y - 0.079, side * run)
			k.rod(parent, fringe + Vector3.FORWARD * 0.022, fringe + Vector3.BACK * 0.022,
				width * 0.491, dye, 12)
			k.ball(parent, fringe + Vector3.DOWN * 0.167, Vector3(0.028, 0.048, 0.028), k.GOLD, 6)


func _shutters(k, parent: Node3D) -> void:
	for i in 6:
		k.box(parent, Vector3(0, 1.028 + i * 0.222, 0), Vector3(3.147, 0.218, 1.52), CEDAR, 0.011)
	for z in [-1, 1]:
		for x in [-0.92, 0.92]:
			k.box(parent, Vector3(x, 1.528, z * 0.778), Vector3(0.141, 1.202, 0.081), k.WOOD, 0.009)
		k.box(parent, Vector3(0, 1.501, z * 0.819), Vector3(2.93, 0.178, 0.072), k.DARK, 0.012)
		k.box(parent, Vector3(0, 1.445, z * 0.874), Vector3(0.238, 0.325, 0.078), k.BRASS, 0.017)
		k.ball(parent, Vector3(0, 1.462, z * 0.916), Vector3(0.038, 0.064, 0.012), IRON, 6)


func _crate(k, parent: Node3D, x: float) -> Node3D:
	var crate: Node3D = k.group(parent, "Crate", Vector3(x, COUNTER_Y + 0.188, 0))
	crate.rotation.x = 0.181
	k.box(crate, Vector3.ZERO, Vector3(0.918, 0.124, 1.294), k.WOOD, 0.013)
	for sign_x in [-1, 1]:
		k.box(crate, Vector3(sign_x * 0.432, 0.11, 0), Vector3(0.046, 0.198, 1.297), CEDAR, 0.007)
		k.box(crate, Vector3(0, 0.11, sign_x * 0.627), Vector3(0.928, 0.198, 0.057), HONEY, 0.009)
	return crate


func _fruit(k, parent: Node3D) -> void:
	for i in 3:
		var tray := _crate(k, parent, i - 1.0)
		for row in 5:
			for col in 3:
				var pos := Vector3((col - 1) * 0.264, 0.182, (row - 2) * 0.239)
				k.ball(tray, pos, Vector3(0.131, 0.125, 0.124), FRUITS[i], 7)
				if (row + col) % 2 == 0:
					var leaf := pos + Vector3(0.036, 0.122, 0)
					k.ball(tray, leaf, Vector3(0.064, 0.024, 0.032), JADE[1], 6).rotation.z = 0.463


func _flowers(k, parent: Node3D) -> void:
	for i in 6:
		var pot := Vector3(float(i % 3 - 1), COUNTER_Y, 0.339 if i < 3 else -0.34)
		var height := 0.285 if i < 3 else 0.47
		k.cyl(parent, pot + Vector3.UP * height * 0.5, 0.153, 0.251, height, VERDIGRIS, 8)
		k.cyl(parent, pot + Vector3.UP * height, 0.272, 0.272, 0.041, k.BRASS, 8)
		var cluster := pot + Vector3.UP * (height + 0.144)
		k.ball(parent, cluster + Vector3.DOWN * 0.058, Vector3(0.326, 0.185, 0.264), JADE[1], 8)
		for j in 5:
			var axis := Vector3.BACK.rotated(Vector3.UP, j * TAU / 5)
			var flower := cluster + Vector3.UP * 0.072 + axis * 0.224
			var colour: Color = FLOWERS[(i + int(i / 3)) % FLOWERS.size()]
			k.ball(parent, flower, Vector3(0.116, 0.119, 0.116), colour, 6)
			k.ball(parent, flower + (Vector3.UP + axis) * 0.07, Vector3.ONE * 0.055, k.CREAM, 6)
		k.ball(parent, cluster + Vector3.UP * 0.134, Vector3.ONE * 0.148, k.CREAM, 8)


func _bread(k, parent: Node3D) -> void:
	var rolls := _crate(k, parent, -1.0)
	for i in 3:
		for j in 2:
			var bun := Vector3((j - 0.5) * 0.398, 0.202, (i - 1) * 0.393)
			k.ball(rolls, bun, Vector3(0.196, 0.153, 0.19), HONEY, 9)
			for tilt in [-0.785, 0.785]:
				k.ball(rolls, bun + Vector3.UP * 0.138, Vector3(0.035, 0.02, 0.119),
					k.CREAM, 6).rotation.y = tilt
	var tray := _crate(k, parent, 0.0)
	for i in 3:
		var loaf := Vector3(0, 0.193, (i - 1) * 0.393)
		k.ball(tray, loaf, Vector3(0.41, 0.184, 0.184), HONEY, 10)
		for score in [-1, 0, 1]:
			var cut := loaf + Vector3(score * 0.144, 0.169 - 0.01 * absf(score), 0)
			k.ball(tray, cut, Vector3(0.029, 0.022, 0.124), k.CREAM, 6).rotation.y = -0.32
	var basket := Vector3(1.01, COUNTER_Y + 0.255, 0)
	k.cyl(parent, basket, 0.245, 0.356, 0.51, CEDAR, 10)
	for i in 4:
		var radius := 0.277 + 0.03 * i
		k.cyl(parent, basket + Vector3.UP * (i * 0.14 - 0.19), radius, radius, 0.038, HONEY, 10)
	for i in 6:
		var yaw := i * TAU / 6
		var loaf: Node3D = k.group(parent, "Baguette", basket + Vector3.BACK.rotated(Vector3.UP, yaw) * 0.233)
		loaf.rotation = Vector3(0.218, yaw, 0)
		k.ball(loaf, Vector3.UP * 0.343, Vector3(0.105, 0.558, 0.109), HONEY, 8)
		for j in 3:
			k.ball(loaf, Vector3(0, 0.431 + j * 0.146, 0.102 - 0.012 * j),
				Vector3(0.078, 0.026, 0.016), k.CREAM, 6).rotation.z = 0.38
