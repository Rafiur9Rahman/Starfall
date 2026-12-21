extends RefCounted
## GeometryInstance3D.transparency is ignored by Compatibility. Give each
## visible traveller their own temporary set of translucent materials through
## the outer six metres. Never change the shared Kit paints or ArrayMeshes.
const OVERRIDE := -1
var _pieces := []
var _paints := {}
var _fraction := 0.

func _paint(original:StandardMaterial3D) -> StandardMaterial3D:
	if not _paints.has(original):
		var local := original.duplicate() as StandardMaterial3D
		if original.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
			local.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_paints[original] = local
	return _paints[original]

func _prepare(root:Node3D) -> void:
	for piece:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if piece.material_override is StandardMaterial3D:
			_pieces.append([piece,OVERRIDE,piece.material_override])
			piece.material_override = _paint(piece.material_override)
		elif not piece.material_override and piece.mesh:
			for i in piece.mesh.get_surface_count():
				var paint := piece.get_active_material(i) as StandardMaterial3D
				if paint:
					_pieces.append([piece,i,piece.get_surface_override_material(i)])
					piece.set_surface_override_material(i,_paint(paint))

func restore() -> void:
	for entry in _pieces:
		var piece:MeshInstance3D = entry[0]
		if not is_instance_valid(piece):
			continue
		if entry[1]==OVERRIDE:
			piece.material_override = entry[2]
		else:
			piece.set_surface_override_material(entry[1],entry[2])
	_pieces.clear()
	_paints.clear()
	_fraction = 0.

func apply(root:Node3D,amount:float) -> void:
	if is_equal_approx(_fraction,amount):
		return
	if is_zero_approx(amount):
		restore()
		return
	if _pieces.is_empty():
		_prepare(root)
	_fraction = amount
	for original:StandardMaterial3D in _paints:
		var faded:StandardMaterial3D = _paints[original]
		faded.albedo_color.a = original.albedo_color.a*(1.-amount)
