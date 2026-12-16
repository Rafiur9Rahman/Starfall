extends RefCounted
## Local dimensions in metres. Each origin is the centre of the footprint.
## The positive Z side faces the room.

const STONE := [Color("785965"), Color("957078"), Color("84616c"), Color("a07c7d")]
const MORTAR := Color("362434")
const IRON := Color("271925")
const DIAL := Color("22204e")
const LACQUER := Color("8a4530")
const COVERS := [Color("452677"), Color("922c47"), Color("273674"),
	Color("23635e"), Color("8c4933"), Color("612862")]
const GLASS := [Color("7547cc"), Color("245eb5"), Color("bd307c"), Color("25898c")]
const LEAVES := [Color("387647"), Color("71a34c"), Color("4f9152"), Color("8cb955")]

const HEARTH_FLOOR := 0.18
const ARCH_SPRING := 0.87
const OPENING_RADIUS := 0.69
const ARCH_RADIUS := 0.94
const ARCH_STONES := 11
const ARCH_TOP := 1.84
const MANTEL := 2.06
const CLOCK_CENTER := Vector3(0.0, 2.99, 0.04)
const DIAL_RADIUS := 0.637
const HOUR_MARKS := 12
const HOUR_LENGTH := 0.30
const MINUTE_LENGTH := 0.445
var hour_hand: Node3D
var minute_hand: Node3D
const SHELVES := [0.81, 1.35, 1.89, 2.43]
const BOOK_HEIGHTS := [0.37, 0.405, 0.35, 0.426, 0.39, 0.32, 0.368]
const BOOK_WIDTHS := [0.119, 0.102, 0.086, 0.095, 0.113, 0.09, 0.106]
const BOOK_GAP := 0.007
const BOOK_DEPTH := 0.302
const BOOKS_PER_ROW := 8
const BOOK_LEAN := 0.18
const COVER_THICKNESS := 0.009
const STACK_THICKNESS := 0.084
const SOIL_HEIGHT := 0.618
const LEAF_COUNT := 15
const GOLDEN_ANGLE := 2.39996323


class Fire extends Node3D:
	## One shared mesh and clock for all the flames. Displace the rings of
	## each cone progressively more towards its tip, keeping its base fixed.
	const FLAME_SHADER := """
		shader_type spatial;
		render_mode unshaded;
		uniform float seconds;
		uniform float sway_speed = 5.7;
		uniform float height_variation = 0.14;
		varying float height;
		void vertex() {
			height = VERTEX.y + 0.5;
			float phase = dot(MODEL_MATRIX[3].xz, vec2(10.0, 17.0));
			float beat = seconds * sway_speed + phase;
			VERTEX.xz *= 0.75 + 0.65 * sin(PI * height);
			VERTEX.x += 0.46 * height * sin(beat - height * 5.0);
			VERTEX.z += 0.23 * height * cos(beat - height * 4.0);
			VERTEX.y += height_variation * height * sin(1.6 * beat);
		}
		void fragment() {
			vec3 base = vec3(1.5, 1.0, 0.34);
			vec3 middle = vec3(1.3, 0.55, 0.045);
			vec3 tip = vec3(1.1, 0.15, 0.02);
			ALBEDO = mix(mix(base, middle, smoothstep(0.08, 0.5, height)),
				tip, smoothstep(0.5, 1.0, height));
		}
	"""
	const TONGUES := [Vector3(-0.43, 0.47, 0.01), Vector3(-0.26, 0.68, -0.07),
		Vector3(-0.10, 0.54, 0.09), Vector3(0.0, 0.93, -0.04),
		Vector3(0.19, 0.62, -0.01), Vector3(0.35, 0.72, 0.02),
		Vector3(0.46, 0.42, 0.06), Vector3(0.13, 0.40, 0.13)]
	const LOG_HEIGHT := 0.36
	const SPARK_COUNT := 10
	const RISE_RATE := 0.74
	var shader_mat := ShaderMaterial.new()
	var elapsed := 0.0
	var sparks: Array[Node3D] = []

	func build(k) -> void:
		set_meta(&"animated", true)
		shader_mat.shader = Shader.new()
		shader_mat.shader.code = FLAME_SHADER
		var flame := CylinderMesh.new()
		flame.top_radius = 0.0
		flame.bottom_radius = 1.0
		flame.height = 1.0
		flame.radial_segments = 8
		flame.rings = 8
		for size in TONGUES:
			var tongue := MeshInstance3D.new()
			tongue.mesh = flame
			tongue.material_override = shader_mat
			tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tongue.position = Vector3(size.x, LOG_HEIGHT + 0.5 * size.y, size.z)
			tongue.scale = Vector3(0.171, size.y, 0.132)
			add_child(tongue)
		var glow: Material = k.mat(Color("ff982f"), 0, 1.1)
		for i in SPARK_COUNT:
			var spark: Node3D = k.ball(self, Vector3.ZERO, Vector3.ONE, glow, 6)
			sparks.append(spark)
		_process(0.0)

	func _process(delta: float) -> void:
		if not Settings.reduced_motion:
			elapsed += delta
		shader_mat.set_shader_parameter("seconds", elapsed)
		for i in SPARK_COUNT:
			var age := fposmod(elapsed * RISE_RATE + float(i) / SPARK_COUNT, 1.0)
			var x := 0.475 * sin(7.0 * i) + 0.06 * sin(age * TAU + i)
			sparks[i].position = Vector3(x, LOG_HEIGHT + age * 0.96, 0.14)
			sparks[i].scale = Vector3(0.012, 0.025, 0.012) * maxf(0.01, sin(age * PI))


func hearth(k, parent: Node3D) -> void:
	k.box(parent, Vector3(0, 0.04, 0), Vector3(2.65, 0.08, 1.02), STONE[0], 0.02)
	k.box(parent, Vector3(0, 0.13, 0), Vector3(2.59, 0.10, 1.0), STONE[3], 0.018)
	k.box(parent, Vector3(0, 1.01, -0.38), Vector3(2.38, 1.66, 0.22), MORTAR)
	for row in 8:
		for column in 5:
			var x := (column - 2) * 0.39 + (row % 2) * 0.19
			var brick := Vector3(x, HEARTH_FLOOR + 0.1 + row * 0.2, -0.25)
			k.box(parent, brick, Vector3(0.38, 0.19, 0.076), Color("5c2d35"), 0.009)
	for side in [-1.0, 1.0]:
		var pier := Vector3(side * 1.07, 1.01, -0.04)
		k.box(parent, pier, Vector3(0.26, 1.66, 0.76), STONE[0], 0.015)
		for row in 3:
			var block := Vector3(side * 0.94, HEARTH_FLOOR + 0.115 + row * 0.23, 0.075)
			k.box(parent, block, Vector3(0.5, 0.23, 0.685), STONE[row], 0.012)
		k.box(parent, Vector3(side * 1.075, 1.22, 0.35), Vector3(0.21, 0.7, 0.14), STONE[2], 0.014)
		k.box(parent, Vector3(side * 1.075, 1.59, 0.35), Vector3(0.24, 0.065, 0.17), k.BRASS, 0.009)
		k.box(parent, Vector3(side * 1.075, 1.71, 0.34), Vector3(0.3, 0.19, 0.23), STONE[1], 0.015)
		k.star(parent, Vector3(side * 1.075, 1.22, 0.428), 0.087, k.GOLD)
	_arch(k, parent)
	k.box(parent, Vector3(0, 1.87, -0.02), Vector3(2.49, 0.09, 0.92), STONE[0], 0.018)
	k.box(parent, Vector3(0, 1.93, 0), Vector3(2.53, 0.03, 0.95), k.BRASS, 0.006)
	k.box(parent, Vector3(0, 2.0, 0), Vector3(2.65, 0.12, 1.02), STONE[3], 0.021)
	for row in 8:
		var y := MANTEL + 0.135 + row * 0.27
		var seam := 0.17 if row % 2 == 0 else -0.17
		for side in [-1.0, 1.0]:
			var width: float = 0.8 - side * seam
			var center := Vector3(seam + side * width / 2.0, y, -0.26)
			k.box(parent, center, Vector3(width, 0.27, 0.47), STONE[row % 3], 0.012)
	k.box(parent, Vector3(0, 4.25, -0.23), Vector3(1.69, 0.06, 0.54), k.BRASS, 0.01)
	k.box(parent, Vector3(0, 4.34, -0.2), Vector3(1.82, 0.12, 0.62), STONE[1], 0.022)
	_clock(k, parent)
	_vial(k, parent, Vector3(-1.04, MANTEL, 0.02), 0.58, 0)
	_vial(k, parent, Vector3(-0.84, MANTEL, 0.27), 0.34, 1)
	_vial(k, parent, Vector3(1.07, MANTEL, 0.08), 0.43, 3)
	_vial(k, parent, Vector3(0.86, MANTEL, 0.26), 0.32, 2)
	_grate(k, parent)


func _arch(k, parent: Node3D) -> void:
	var spring := Vector2(0, ARCH_SPRING)
	var step := PI / ARCH_STONES
	for i in ARCH_STONES:
		var a := Vector2.from_angle(i * step)
		var b := Vector2.from_angle((i + 1) * step)
		var inner_a := spring + a * OPENING_RADIUS
		var inner_b := spring + b * OPENING_RADIUS
		var outer_a := spring + a * ARCH_RADIUS
		var outer_b := spring + b * ARCH_RADIUS
		var key := i == (ARCH_STONES >> 1)
		# The second prism closes the space between the arch and the flat shelf.
		_stone(parent, [inner_a, inner_b, outer_b, outer_a], 0.45 if key else 0.414,
			k.mat(STONE[3] if key else STONE[i % 3]))
		_stone(parent, [outer_a, outer_b, Vector2(outer_b.x, ARCH_TOP),
			Vector2(outer_a.x, ARCH_TOP)], 0.32, k.mat(STONE[0]))
		k.rod(parent, Vector3(inner_a.x, inner_a.y, 0.417),
			Vector3(inner_b.x, inner_b.y, 0.417), 0.013, k.GOLD)
	k.star(parent, Vector3(0, ARCH_SPRING + 0.8, 0.457), 0.102, k.GOLD, 8)


func _stone(parent: Node3D, profile: Array, front: float, material: Material) -> void:
	# A real wedge leaves the arch hollow when looking up from a low camera.
	var points: Array[Vector3] = []
	for depth in [front, -0.26]:
		for p: Vector2 in profile:
			points.append(Vector3(p.x, p.y, depth))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in [[0,1,2,3], [7,6,5,4], [0,4,5,1], [1,5,6,2], [2,6,7,3], [3,7,4,0]]:
		for index in [0,1,2,0,2,3]:
			surface.add_vertex(points[face[index]])
	surface.generate_normals()
	var block := MeshInstance3D.new()
	block.mesh = surface.commit()
	block.material_override = material
	parent.add_child(block)


func _clock(k, parent: Node3D) -> void:
	var clock: Node3D = k.group(parent, "MoonClock", CLOCK_CENTER)
	k.box(clock, Vector3(0, -0.765, 0.08), Vector3(1.28, 0.33, 0.29), k.WOOD, 0.04)
	k.box(clock, Vector3(0, -0.855, 0.08), Vector3(1.41, 0.06, 0.34), k.BRASS, 0.014)
	for side in [-1.0, 1.0]:
		k.box(clock, Vector3(side * 0.535, -0.535, 0.064), Vector3(0.196, 0.54, 0.24), k.WOOD, 0.03)
		k.star(clock, Vector3(side * 0.535, -0.673, 0.232), 0.062, k.GOLD)
	for layer in [[0.0, 0.768, 0.17, k.WOOD], [0.096, 0.733, 0.095, k.BRASS],
			[0.15, 0.68, 0.036, k.GOLD], [0.17, DIAL_RADIUS, 0.02, DIAL]]:
		k.cyl(clock, Vector3(0, 0, layer[0]), layer[1], layer[1], layer[2], layer[3], 48).rotation.x = PI / 2
	for i in HOUR_MARKS:
		var angle := TAU * i / HOUR_MARKS
		var point := Vector3(sin(angle), cos(angle), 0) * 0.551
		point.z = 0.188
		if i % 3 == 0:
			k.star(clock, point, 0.066, k.GOLD)
		else:
			k.box(clock, point, Vector3(0.023, 0.063, 0.016), k.GOLD).rotation.z = -angle
	# Two offset discs give the moon its crescent silhouette.
	k.cyl(clock, Vector3(-0.28, 0.10, 0.19), 0.134, 0.134, 0.012, k.GOLD, 28).rotation.x = PI / 2
	k.cyl(clock, Vector3(-0.22, 0.15, 0.20), 0.117, 0.117, 0.012, DIAL, 28).rotation.x = PI / 2
	for point in [Vector2(0.31, 0.14), Vector2(-0.16, -0.32), Vector2(0.09, 0.34)]:
		k.star(clock, Vector3(point.x, point.y, 0.19), 0.043, k.GOLD)
	var pin := Vector3(0, 0, 0.23)
	hour_hand = _hand(k,clock,pin,HOUR_LENGTH)
	minute_hand = _hand(k,clock,pin+Vector3.BACK*0.02,MINUTE_LENGTH)
	k.ball(clock, pin, Vector3.ONE * 0.057, k.BRASS)
	k.star(clock, Vector3(0, 0.778, 0.06), 0.124, k.GOLD, 8)

func _hand(k, clock: Node3D, pin: Vector3, length: float) -> Node3D:
	var hand: Node3D = k.group(clock,"Hand",pin)
	hand.set_meta(&"animated",true)
	k.rod(hand,Vector3.ZERO,Vector3.UP*length,0.018,k.GOLD)
	k.star(hand,Vector3.UP*length,0.054,k.GOLD)
	return hand

func set_hour(hour: float) -> void:
	hour_hand.rotation.z = -TAU*hour/HOUR_MARKS
	minute_hand.rotation.z = -TAU*fmod(hour,1.0)


func _grate(k, parent: Node3D) -> void:
	var coals: Material = k.mat(Color("fa4219"), 0.0, 0.75)
	k.ball(parent, Vector3(0, 0.253, 0.056), Vector3(0.607, 0.085, 0.248), coals)
	for side in [-1.0, 1.0]:
		var start := Vector3(side * 0.542, 0.32, 0.206)
		var end := Vector3(-side * 0.535, 0.43, -0.093)
		k.rod(parent, start, end, 0.101, Color("44202a"), 9)
		k.rod(parent, start, start + (start - end) * 0.012, 0.071, k.BRASS, 9)
		var x: float = side * 0.604
		k.cyl(parent, Vector3(x, 0.394, 0.341), 0.047, 0.032, 0.43, IRON)
		k.ball(parent, Vector3(x, 0.615, 0.341), Vector3.ONE * 0.062, k.BRASS)
	for y in [0.246, 0.425]:
		k.box(parent, Vector3(0, y, 0.359), Vector3(1.23, 0.032, 0.042), IRON, 0.008)
	for i in range(-3, 4):
		var x := i * 0.152
		k.cyl(parent, Vector3(x, 0.362, 0.351), 0.021, 0.021, 0.266, IRON, 8)
		k.cyl(parent, Vector3(x, 0.524, 0.351), 0.031, 0.0, 0.061, k.BRASS, 6)
	var flame := Fire.new()
	parent.add_child(flame)
	flame.build(k)


func _vial(k, parent: Node3D, base: Vector3, height: float, tint: int) -> void:
	var flask: Node3D = k.group(parent, "Elixir", base)
	flask.scale = Vector3.ONE * height
	var glass: Material = k.mat(GLASS[tint % GLASS.size()], 0.24, 0.17)
	k.cyl(flask, Vector3(0, 0.06, 0), 0.201, 0.26, 0.12, glass)
	k.cyl(flask, Vector3(0, 0.31, 0), 0.26, 0.26, 0.38, glass)
	k.cyl(flask, Vector3(0, 0.58, 0), 0.26, 0.112, 0.16, glass)
	k.cyl(flask, Vector3(0, 0.74, 0), 0.112, 0.112, 0.16, glass)
	k.cyl(flask, Vector3(0, 0.853, 0), 0.144, 0.144, 0.071, k.GOLD)
	k.cyl(flask, Vector3(0, 0.942, 0), 0.104, 0.126, 0.115, LACQUER)
	k.star(flask, Vector3(0, 0.316, 0.264), 0.144, k.GOLD)
	k.rod(flask, Vector3(-0.186, 0.33, 0.18), Vector3(-0.186, 0.47, 0.18), 0.014, k.CREAM)


func bookcase(k, parent: Node3D, variant: int) -> void:
	k.box(parent, Vector3(0, 1.54, -0.242), Vector3(2.25, 2.95, 0.094), k.DARK, 0.012)
	k.box(parent, Vector3(0, 0.082, 0), Vector3(2.42, 0.164, 0.589), k.WOOD, 0.016)
	k.box(parent, Vector3(0, 0.44, -0.024), Vector3(2.12, 0.58, 0.436), k.DARK)
	for side in [-1.0, 1.0]:
		var x: float = 1.103 * side
		k.box(parent, Vector3(x, 1.553, -0.022), Vector3(0.154, 2.87, 0.51), k.WOOD, 0.013)
		k.box(parent, Vector3(x, 1.584, 0.228), Vector3(0.107, 2.65, 0.063), LACQUER, 0.01)
		k.box(parent, Vector3(x, 1.584, 0.264), Vector3(0.014, 2.65, 0.012), k.BRASS)
		for y in [0.206, 2.87]:
			k.box(parent, Vector3(x, y, 0.205), Vector3(0.217, 0.217, 0.151), k.WOOD, 0.017)
			k.star(parent, Vector3(x, y, 0.285), 0.082, k.GOLD)
	for column in range(-1, 2):
		for y in [0.308, 0.583]:
			var x := column * 0.676
			k.box(parent, Vector3(x, y, 0.197), Vector3(0.66, 0.26, 0.078), k.WOOD, 0.013)
			k.box(parent, Vector3(x, y, 0.234), Vector3(0.57, 0.186, 0.027), LACQUER, 0.01)
			k.box(parent, Vector3(x, y, 0.264), Vector3(0.172, 0.036, 0.044), k.GOLD, 0.006)
	k.box(parent, Vector3(0, 2.992, 0), Vector3(2.36, 0.132, 0.544), k.WOOD, 0.017)
	k.box(parent, Vector3(0, 3.066, 0), Vector3(2.39, 0.019, 0.562), k.BRASS)
	k.box(parent, Vector3(0, 3.111, 0), Vector3(2.45, 0.078, 0.6), LACQUER, 0.014)
	k.star(parent, Vector3(0, 2.992, 0.277), 0.093, k.GOLD, 8)
	for row in SHELVES.size():
		var y: float = SHELVES[row]
		k.box(parent, Vector3(0, y - 0.042, 0), Vector3(2.08, 0.084, 0.5), k.WOOD, 0.013)
		k.box(parent, Vector3(0, y - 0.028, 0.25), Vector3(2.06, 0.012, 0.005), k.BRASS)
		_stock(k, parent, y, row + variant)


func _stock(k, parent: Node3D, y: float, layout: int) -> void:
	# Alternate which end supports the upright books. The same layout is
	# deterministic across room loads, including the individual bindings.
	var side := 1.0 if layout % 2 == 0 else -1.0
	var edge := 1.014
	for i in BOOKS_PER_ROW:
		var index := (i + layout) % BOOK_WIDTHS.size()
		var width: float = BOOK_WIDTHS[index]
		var height: float = BOOK_HEIGHTS[index]
		var z := 0.022 + (index % 3) * 0.017
		# Keep the bottom corner of a leaning volume on the shelf and
		# its upper corner against its neighbour.
		var lean := BOOK_LEAN if i == BOOKS_PER_ROW - 1 and layout % 2 == 0 else 0.0
		var span := width * cos(lean) + height * sin(lean)
		var rise := height * cos(lean) + width * sin(lean)
		var center := Vector3(side * (edge - span * 0.5), y + rise * 0.5, z)
		_volume(k, parent, center, width, height, i + 2 * layout).rotation.z = -side * lean
		edge -= width + BOOK_GAP
	match layout % 4:
		0:
			_stack(k, parent, Vector3(-side * 0.753, y, 0.02), layout, 4)
			_vial(k, parent, Vector3(-side * 0.354, y, 0.043), 0.403, 1)
			_vial(k, parent, Vector3(-side * 0.122, y, 0.106), 0.317, 0)
		1:
			var pot: Node3D = k.group(parent, "Fern", Vector3(-side * 0.818, y, 0.048))
			pot.scale = Vector3.ONE * 0.284
			plant(k, pot)
			_stack(k, parent, Vector3(-side * 0.317, y, 0.04), layout, 3)
		2:
			for i in 4:
				var h := 0.293 + ((i + 1) % 3) * 0.064
				_vial(k, parent, Vector3(-side * (0.116 + i * 0.25), y, 0.052), h, i)
		3:
			_stack(k, parent, Vector3(-side * 0.674, y, 0.044), layout, 3)
			_stack(k, parent, Vector3(-side * 0.166, y, 0.02), layout + 2, 5)


func _stack(k, parent: Node3D, position: Vector3, color: int, count: int) -> void:
	for i in count:
		var center := position + Vector3.UP * (i + 0.5) * STACK_THICKNESS
		var book := _volume(k, parent, center, STACK_THICKNESS, 0.438 - i * 0.014, color + i)
		book.rotation.z = PI / 2
		book.rotation.y = -0.12 + 0.1 * ((i + color) % 3)


func _volume(k, parent: Node3D, center: Vector3, width: float, height: float, tint: int) -> Node3D:
	var book: Node3D = k.group(parent, "Almanac", center)
	var leather: Color = COVERS[tint % COVERS.size()]
	var front := BOOK_DEPTH * 0.5
	var pages := Vector3(width - COVER_THICKNESS * 2, height - 0.014, BOOK_DEPTH - 0.018)
	k.box(book, Vector3.ZERO, pages, k.CREAM)
	k.box(book, Vector3(0, 0, front - 0.01), Vector3(width, height, 0.02), leather, 0.006)
	for end in [-1.0, 1.0]:
		var cover := Vector3(end * (width - COVER_THICKNESS) * 0.5, 0, -0.008)
		k.box(book, cover, Vector3(COVER_THICKNESS, height, BOOK_DEPTH - 0.016), leather)
		k.box(book, Vector3(0, end * height * 0.369, front), Vector3(width, 0.017, 0.01), k.BRASS)
	k.star(book, Vector3(0, height * 0.106, front + 0.004), width * 0.325, k.GOLD)
	return book


func plant(k, parent: Node3D) -> void:
	var ceramic: Material = k.mat(Color("384487"), 0.212)
	k.cyl(parent, Vector3(0, 0.043, 0), 0.236, 0.198, 0.086, k.BRASS)
	k.cyl(parent, Vector3(0, 0.207, 0), 0.176, 0.311, 0.242, ceramic)
	k.cyl(parent, Vector3(0, 0.433, 0), 0.311, 0.237, 0.21, ceramic)
	k.cyl(parent, Vector3(0, 0.334, 0), 0.317, 0.314, 0.029, k.GOLD)
	k.cyl(parent, Vector3(0, 0.574, 0), 0.241, 0.291, 0.08, k.BRASS)
	k.cyl(parent, Vector3(0, SOIL_HEIGHT - 0.005, 0), 0.253, 0.253, 0.01, k.DARK)
	for i in 6:
		var angle := i * TAU / 6
		var position := Vector3(sin(angle) * 0.279, 0.428, cos(angle) * 0.279)
		k.star(parent, position, 0.075, k.GOLD).rotation = Vector3(-0.328, angle, 0)
	# Spiral spacing fills the crown naturally. Older, outer leaves droop.
	for i in LEAF_COUNT:
		var age := float(i) / (LEAF_COUNT - 1)
		var frond := MeshInstance3D.new()
		frond.mesh = _leaf(age)
		frond.material_override = k.mat(LEAVES[i % LEAVES.size()])
		frond.position.y = SOIL_HEIGHT - 0.015
		frond.rotation.y = GOLDEN_ANGLE * i
		parent.add_child(frond)


func _leaf(age: float) -> ArrayMesh:
	# Sweep a lozenge cross-section to give the leaf a raised midrib and
	# a shaded underside. The narrow ends stay inside the soil or at the tip.
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radius := lerpf(0.155, 0.4, age)
	var height := lerpf(0.958, 0.367, age)
	var last: Array[Vector3] = []
	const SEGMENTS := 6
	for step in SEGMENTS + 1:
		var t := float(step) / SEGMENTS
		var width := 0.104 * sin(PI * t) + 0.001
		var y := height * sin(t * (1.625 + age * 1.365))
		var center := Vector3(radius * t, y, 0)
		var ring: Array[Vector3] = [center + Vector3.FORWARD * width,
			center + Vector3.UP * width * 0.36, center + Vector3.BACK * width,
			center + Vector3.DOWN * width * 0.18]
		if not last.is_empty():
			for i in ring.size():
				var j := (i + 1) % ring.size()
				for point in [last[i], ring[i], ring[j], last[i], ring[j], last[j]]:
					blade.add_vertex(point)
		last = ring
	blade.generate_normals()
	return blade.commit()
