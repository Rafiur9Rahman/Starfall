extends RefCounted
## Only changes the bow's private material overrides during the formation.
## At full draw it uses the original Willowbank surfaces and rig.
const Weave:=preload("res://room_3d/combat_call.gdshader")
const Archery:=preload("res://room_3d/expeditions/bay/combat_archery.gd")
var weapon:Node3D
var materials:Dictionary={}
var originals:Array[Material]=[]
var parts:Array[MeshInstance3D]=[]
var illuminated:Array[ShaderMaterial]=[]
var partial:=false
var progress:=0.
var silk:=0.
var amount:=0.

func _init(model:Node3D,bow:Archery) -> void:
	weapon=model
	_register(model,bow)

func _register(root:Node3D,bow:Archery) -> void:
	for piece in root.get_children():
		if piece==bow.arrow:continue
		if piece is MeshInstance3D:
			var from_paint:=piece.material_override as StandardMaterial3D
			var cord:bool=piece in bow.cord or piece in bow.winding
			var code:=from_paint.get_instance_id()*2+int(cord)
			if not materials.has(code):
				var shader:=ShaderMaterial.new()
				shader.shader=Weave
				shader.set_shader_parameter("thread",cord)
				shader.set_shader_parameter("spark",weapon.get_meta(&"armoury_ink",Color(.034,.93,.67)))
				shader.set_shader_parameter("vertex_paint",from_paint.vertex_color_use_as_albedo)
				shader.set_shader_parameter("unlit_inlay",from_paint.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED)
				shader.set_shader_parameter("pigment",from_paint.albedo_color)
				shader.set_shader_parameter("metal",from_paint.metallic)
				shader.set_shader_parameter("gloss",from_paint.roughness)
				shader.set_shader_parameter("warmth",from_paint.emission_energy_multiplier if from_paint.emission_enabled else 0.)
				materials[code]=shader
			parts.append(piece)
			originals.append(from_paint)
			illuminated.append(materials[code])
		_register(piece,bow)

func set_form(use_box:bool,f:float) -> void:
	var time:=minf(f,271.-f)
	progress=smoothstep(19.,38.,time) if use_box else 1.
	silk=smoothstep(34.,42.,time) if use_box else 1.
	amount=smoothstep(11.,21.,time)*(1.-smoothstep(36.,48.,time)) if use_box else 0.
	weapon.visible=progress>.001
	var changing:bool=weapon.visible and silk<1.
	if changing!=partial:
		for i in parts.size():
			parts[i].material_override=illuminated[i] if changing else originals[i]
		partial=changing
	if not partial:return
	for mat:ShaderMaterial in materials.values():
		mat.set_shader_parameter("origin",weapon.global_position)
		mat.set_shader_parameter("axis",weapon.global_basis.y.normalized())
		mat.set_shader_parameter("extent",progress*.828)
		mat.set_shader_parameter("silk",silk*1.28)
