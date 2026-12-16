extends Node3D
## Model dimensions use the painting's ground plane. d is the depth in floor
## pixels and h is the projected height in pixels. One conversion keeps feet,
## solid volumes and the artwork registered at the default camera angle.
const ATLAS := preload("res://prototype_3d/shop_atlas.png")
const CANVAS := Vector2(1672, 941)
const ORIGIN := Vector2(836, 500)
const PITCH := 30.0
const SCALE_X := 100.0
const SCALE_Z := SCALE_X * sin(deg_to_rad(PITCH))
const SCALE_Y := SCALE_X * cos(deg_to_rad(PITCH))
const SHADOW_HEIGHT := 1.5
const DEFAULT_BLOCK_HEIGHT := 100.0

var paint := StandardMaterial3D.new()
var shade := GradientTexture2D.new()

func _init() -> void:
	paint.albedo_texture = ATLAS
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	paint.texture_repeat = false
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1, 0.5)
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1,1,1,0)])
	shade.gradient.offsets = PackedFloat32Array([0.0, 0.38, 1.0])

static func pt(x: float, d: float, h: float = 0.0) -> Vector3:
	return Vector3((x - ORIGIN.x) / SCALE_X, h / SCALE_Y, (d - ORIGIN.y) / SCALE_Z)

static func project(p: Vector3) -> Vector2:
	return ORIGIN + Vector2(p.x * SCALE_X, p.z * SCALE_Z - p.y * SCALE_Y)

func _size(rect: Rect2, height: float) -> Vector3:
	return Vector3(rect.size.x / SCALE_X, height / SCALE_Y, rect.size.y / SCALE_Z)

func box(label: String, rect: Rect2, bottom_h: float, top_h: float, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = _size(rect, top_h - bottom_h)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mesh.material = mat
	var c := rect.get_center()
	var obj := MeshInstance3D.new()
	obj.name = label
	obj.mesh = mesh
	obj.position = pt(c.x, c.y, (bottom_h + top_h) * 0.5)
	add_child(obj)
	return obj

func block(label: String, rect: Rect2, top_h := DEFAULT_BLOCK_HEIGHT) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	var c := rect.get_center()
	body.position = pt(c.x, c.y, top_h * 0.5)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = _size(rect, top_h)
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body

## A single sloping contact face lets the feet follow a turned chair or
## angled counter without catching on steps between rectangular colliders.
func hull(label: String, outline: Array, top_h := DEFAULT_BLOCK_HEIGHT) -> void:
	var verts := PackedVector3Array()
	for i in range(0, outline.size(), 2):
		verts.append(pt(outline[i], outline[i+1]))
		verts.append(pt(outline[i], outline[i+1], top_h))
	var volume := ConvexPolygonShape3D.new()
	volume.points = verts
	var collision := CollisionShape3D.new()
	collision.shape = volume
	var body := StaticBody3D.new()
	body.name = label
	body.add_child(collision)
	add_child(body)

func _corners(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.end.x, rect.position.y,
		rect.end.x, rect.end.y, rect.position.x, rect.end.y]

func face(label: String, rect: Rect2, d: float, uv = null) -> MeshInstance3D:
	return cut(label, _corners(rect), d, _corners(uv) if uv is Rect2 else uv)

func cut(label: String, xy: Array, d: float, uv = null) -> MeshInstance3D:
	var verts := []
	for i in range(0, xy.size(), 2):
		verts.append(pt(xy[i], d, d - xy[i + 1]))
	return skin(label, verts, uv)

func top(label: String, xy: Array, h: float, uv = null) -> MeshInstance3D:
	var verts := []
	for i in range(0, xy.size(), 2):
		verts.append(pt(xy[i], xy[i + 1] + h, h))
	return skin(label, verts, uv)

func skin(label: String, verts: Array, uv = null) -> MeshInstance3D:
	var points := PackedVector2Array()
	var texels := PackedVector2Array()
	for i in verts.size():
		var p := project(verts[i])
		points.append(p)
		var texel := p if uv == null else Vector2(uv[2*i], uv[2*i+1])
		texels.append(texel / CANVAS)
	var indices := Geometry2D.triangulate_polygon(points)
	# A return on a cabinet can be perfectly edge-on at the design pitch.
	if indices.is_empty() and verts.size() == 4:
		indices = PackedInt32Array([0,1,2, 0,2,3])
	if indices.is_empty():
		push_error("Invalid shop polygon: " + label)
		return null
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	var normal := Plane(verts[0], verts[1], verts[2]).normal
	normals.fill(-normal if normal.y < 0.0 else normal)
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_VERTEX] = PackedVector3Array(verts)
	data[Mesh.ARRAY_TEX_UV] = texels
	data[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var obj := MeshInstance3D.new()
	obj.name = label
	obj.mesh = surface
	obj.material_override = paint
	# The solid interior volumes cast shadows. Painting the relief on top
	# should never project a second, paper-thin shadow onto nearby furniture.
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	return obj

func shadow(x: float, d: float, rx: float, rd: float, opacity := 0.45) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2 * rx / SCALE_X, 2 * rd / SCALE_Z)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = shade
	mat.albedo_color = Color(0.045, 0.012, 0.083, opacity)
	mat.render_priority = -2
	plane.material = mat
	var obj := MeshInstance3D.new()
	obj.name = "ContactShadow"
	obj.mesh = plane
	obj.position = pt(x, d, SHADOW_HEIGHT)
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	return obj
