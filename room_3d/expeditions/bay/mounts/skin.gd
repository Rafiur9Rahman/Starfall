extends RefCounted
## Faceted patches share one skin. Local +Z points to the nose. Every stripe
## and spot bends on the same rib weights as the membrane below it.
const FIN := [-1.0, 1.0]
const SPAN := [0.42, 0.79, 1.16, 1.57, 2.03]
const SPINE := [0.46, 0.88, 1.28, 1.70, 2.18]
const CENTER := 0
const LEFT := 1
const RIGHT := 2
const TAIL := 3
const UP := Vector3.UP
const FRONT := Vector3.BACK
var rig: Skeleton3D
var skin: Skin
var mount: Node3D
var joints := [[0], [], [], []]
var follow := 0
var builder := SurfaceTool.new()

func setup(parent: Node3D, rigged := true) -> void:
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	mount = parent
	if not rigged:
		return
	rig = Skeleton3D.new()
	skin = Skin.new()
	mount = rig
	rig.name = "Mantle"
	parent.add_child(rig)
	_bone("Crown", -1, Vector3.ZERO, Vector3.ZERO)
	for chain in [LEFT, RIGHT, TAIL]:
		var previous := 0
		var anchor := Vector3.ZERO
		for i in SPAN.size():
			var target: Vector3 = Vector3.RIGHT * FIN[chain-1] * SPAN[i] if chain != TAIL else Vector3.FORWARD * SPINE[i]
			var idx := _bone("Vane%d_%d" % [chain,i], previous, target - anchor, target)
			joints[chain].append(idx)
			previous = idx
			anchor = target
	rig.reset_bone_poses()

func _bone(label: String, parent: int, rest: Vector3, anchor: Vector3) -> int:
	var idx := rig.get_bone_count()
	rig.add_bone(label)
	if parent >= 0:
		rig.set_bone_parent(idx, parent)
	rig.set_bone_rest(idx, Transform3D(Basis.IDENTITY, rest))
	skin.add_bind(idx, Transform3D(Basis.IDENTITY, -anchor))
	return idx

func finish(label: String, glow: Color, brightness: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = builder.commit()
	if rig:
		part.skin = skin
		part.skeleton = NodePath("..")
		part.custom_aabb = AABB(Vector3(-3.8,-3,-4),Vector3(7.6,6,7))
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.56
	paint.metallic = 0.10
	paint.emission_enabled = true
	paint.emission = glow
	paint.emission_energy_multiplier = brightness
	part.material_override = paint
	mount.add_child(part)
	builder = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	return part

func _point(p: Vector3) -> void:
	if not rig:
		builder.add_vertex(p)
		return
	var low := 0
	var high := 0
	var f := 0.0
	if follow != CENTER:
		var marks: Array = SPINE if follow == TAIL else SPAN
		var dist := -p.z if follow == TAIL else absf(p.x)
		var bones: Array = joints[follow]
		high = bones[0]
		for i in marks.size():
			var a: float = marks[i] - 0.19
			if dist <= a:
				break
			low = bones[i-1] if i > 0 else 0
			high = bones[i]
			f = smoothstep(a, a + 0.38, dist)
	builder.set_bones(PackedInt32Array([low, high, 0, 0]))
	builder.set_weights(PackedFloat32Array([1.0-f, f, 0.0, 0.0]))
	builder.add_vertex(p)

func tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, ink: Color) -> void:
	var n := (b-a).cross(c-a)
	if n.length_squared() < 1e-13:
		return
	n = n.normalized()
	var flip := n.dot(out) > 0.0
	builder.set_normal(n if flip else -n)
	builder.set_color(ink)
	_point(a)
	_point(c if flip else b)
	_point(b if flip else c)

func panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, ink: Color) -> void:
	tri(a,b,c,out,ink)
	tri(a,c,d,out,ink)

## Sculpt a ridge, fin, horn or tapering thread along a row of [x, y, z, r].
func strand(path: Array, ink: Color, rib := UP, depth := 0.80, sides := 7) -> void:
	var points := PackedVector3Array()
	for item in path:
		points.append(Vector3(item[0], item[1], item[2]))
	var prev := PackedVector3Array()
	for i in points.size():
		var axis := (points[mini(points.size()-1,i+1)]-points[maxi(i-1,0)]).normalized()
		var normal := axis.cross(rib).normalized()
		if normal.is_zero_approx():
			normal = axis.cross(Vector3.RIGHT).normalized()
		var broad := normal.cross(axis).normalized()
		var ring := PackedVector3Array()
		for j in sides:
			var a := float(j)*TAU/sides
			var radius: float = path[i][3]
			ring.append(points[i]+radius*(broad*cos(a)+normal*sin(a)*depth))
		for j in sides:
			var n := (j+1)%sides
			if i > 0:
				var center := (points[i]+points[i-1])*0.5
				panel(prev[j],ring[j],ring[n],prev[n],(prev[j]+ring[n])*0.5-center,ink)
			if i == 0 or i == points.size()-1:
				tri(points[i],ring[n],ring[j],-axis if i == 0 else axis,ink)
		prev = ring

func bend(side: int, i: int, angles: Vector3) -> void:
	rig.set_bone_pose_rotation(joints[side][i], Quaternion.from_euler(angles))
