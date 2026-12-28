extends RefCounted
## Each atlas has a row per wall and columns for noon and night.
const SHOPS := ["florist","smith","tailor","studio","loaf","quill","hospital"]
const TILE := Vector2i(512,288)
const FOV := 84.

static func sheet(id: String) -> String:
	return "res://room_3d/view_"+id+".res"

const PANE := preload("res://room_3d/glass.gdshader")
const VIEW := preload("res://room_3d/street_glass.gdshader")
const EYE := 2.32
const FRONT_DISTANCE := 20.
const SIDE_DISTANCE := 12.

# The buildings are separate interiors at different world coordinates.
# Project in wall-local metres so the two panes agree on the horizon.
static func wire(id: String, root: Node3D, weather=null) -> void:
	if id not in SHOPS and not weather:
		return
	var glasses: Array[ShaderMaterial] = []
	var half_y := tan(deg_to_rad(FOV)*.5)
	var tangent := Vector2(half_y*float(TILE.x)/TILE.y,half_y)
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		var pane := mesh.material_override as ShaderMaterial
		if not pane or pane.shader!=PANE:
			continue
		var local: Transform3D = root.global_transform.affine_inverse()*mesh.global_transform
		var row := posmod(roundi(local.basis.get_euler().y*2./PI),4)
		var offset := Vector2(local.origin.dot(local.basis.x),local.origin.y-EYE)
		pane.shader = VIEW
		pane.set_shader_parameter("pane_origin",offset)
		pane.set_shader_parameter("wall_row",float(row))
		pane.set_shader_parameter("tan_half_fov",tangent)
		pane.set_shader_parameter("range_m",FRONT_DISTANCE if row%2==0 else SIDE_DISTANCE)
		pane.set_shader_parameter("still",Settings.reduced_motion)
		glasses.append(pane)
	if weather:
		weather.indoor_windows(root,glasses)
	root.visibility_changed.connect(_visible.bind(root,id,glasses))
	root.set_meta(&"pane_count",glasses.size())

# Only the current room holds the texture. The weather system still supplies
# light level, rain, sunset colour and the reduced-motion preference.
static func _visible(root: Node3D, id: String, panes: Array[ShaderMaterial]) -> void:
	var tex: Texture2D
	if root.is_visible_in_tree():
		tex = load(sheet(id))
		root.set_meta(&"view_sheet",id)
	elif root.has_meta(&"view_sheet"):
		root.remove_meta(&"view_sheet")
	for pane in panes:
		pane.set_shader_parameter("street",tex)
