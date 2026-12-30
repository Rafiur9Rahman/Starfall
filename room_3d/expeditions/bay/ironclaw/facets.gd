extends RefCounted
## Ironclaw's moving plates. Build flat-shaded rings once, then leave the
## section meshes unchanged as their joints animate. The hue is per face,
## so gilded seams, enamel and rivets need at most three draws per part.
const ENAMEL := 0
const METAL := 1
const LIGHT := 2
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

var paints: Array[StandardMaterial3D] = []
var brushes: Array[SurfaceTool] = []
var active := [false, false, false]
var part: Node3D

func _init() -> void:
	for i in 3:
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.metallic = .39 if i == METAL else .035
		paint.roughness = .405 if i == METAL else .56
		if i == LIGHT:
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paints.append(paint)
		brushes.append(SurfaceTool.new())

func start(node: Node3D) -> void:
	part = node
	for i in 3:
		active[i] = false
		brushes[i].clear()
		brushes[i].begin(Mesh.PRIMITIVE_TRIANGLES)

func seal() -> void:
	for i in 3:
		if not active[i]:
			continue
		var mesh := MeshInstance3D.new()
		mesh.name = ["Enamel","Gilt","Inlay"][i]
		mesh.mesh = brushes[i].commit()
		mesh.material_override = paints[i]
		if i == LIGHT:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.add_child(mesh)

func _tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, colour: Color, kind: int) -> void:
	var normal := (b-a).cross(c-a)
	if normal.length_squared() < 1.e-16:
		return
	var back := normal.dot(out) < 0.
	var st := brushes[kind]
	active[kind] = true
	st.set_color(colour)
	st.set_normal((-normal if back else normal).normalized())
	st.add_vertex(a)
	st.add_vertex(b if back else c)
	st.add_vertex(c if back else b)

# Each section has a centre, width and depth in the given plane. Corners are
# clocked half a segment so a low-sided piece has a polished flat on top.
func cut(rows: Array, u: Vector3, v: Vector3, tones: Array, kind: int = ENAMEL, n: int = 8, bevel: float = .5) -> void:
	var last := PackedVector3Array()
	var axis := u.cross(v)
	var forward: Vector3 = rows[-1][0]-rows[0][0]
	if axis.dot(forward) < 0.:
		axis = -axis
	for i in rows.size():
		var centre: Vector3 = rows[i][0]
		var ring := PackedVector3Array()
		for j in n:
			var a := (float(j)+bevel)*TAU/float(n)
			ring.append(centre + u*(cos(a)*rows[i][1]) + v*(sin(a)*rows[i][2]))
		if i == 0 or i == rows.size()-1:
			var out: Vector3 = -axis if i == 0 else axis
			for j in n:
				_tri(centre,ring[j-1],ring[j],out,tones[0] if i==0 else tones[-1],kind)
		if i > 0:
			var tint: Color = tones[mini(i-1,tones.size()-1)]
			for j in n:
				var out := (ring[j-1]+ring[j])*.5-centre
				_tri(last[j-1],last[j],ring[j],out,tint,kind)
				_tri(last[j-1],ring[j],ring[j-1],out,tint,kind)
		last = ring

func link(a: Vector3,b: Vector3,r: float,s: float,tint: Color,kind: int = ENAMEL,n: int = 8) -> void:
	var along := (b-a).normalized()
	var cross := along.cross(Z if absf(along.z) < .95 else X).normalized()
	cut([[a,r,r],[b,s,s]],cross,along.cross(cross),[tint],kind,n)

func jewel(p: Vector3, radius: Vector3, tint: Color, kind: int = ENAMEL, n: int = 10) -> void:
	var rows := []
	for i in 7:
		var a := -PI*.5 + PI*float(i)/6.
		rows.append([p+Y*(sin(a)*radius.y),radius.x*cos(a),radius.z*cos(a)])
	cut(rows,X,Z,[tint],kind,n)

func compass(p: Vector3, x: Vector3, y: Vector3, out: Vector3, tint: Color, kind: int = METAL) -> void:
	var edge := PackedVector3Array()
	for i in 8:
		var t := float(i)*PI*.25
		var r := 1. if i%2 == 0 else .346
		edge.append(p + (x*cos(t)+y*sin(t))*r)
	for j in 8:
		_tri(p+out,edge[j-1],edge[j],out,tint,kind)
