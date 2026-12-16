extends RefCounted
## Parts of the carpet and floor that are behind the furniture in the painting
## need their own texture coordinates. The exposed boards and woven borders
## supply the missing parts. All four floor layers receive moving shadows.
const PLANK := 0.0
const RUNNER := 0.48
const CARPET := 0.78
const WEAVE := 1.02

var room
var textile: StandardMaterial3D

func build(m) -> void:
	room = m
	textile = m.paint.duplicate()
	textile.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	textile.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	textile.roughness = 1.0
	_boards()
	_runner()
	_consultation_rug()
	_tea_rug()

func _lay(label: String, xy: Array, h: float, uv = null) -> void:
	var mesh: MeshInstance3D = room.top(label, xy, h, uv)
	mesh.material_override = textile

func _boards() -> void:
	var oak := ShaderMaterial.new()
	oak.shader = preload("res://prototype_3d/oak.gdshader")
	oak.set_shader_parameter("atlas", room.ATLAS)
	oak.set_shader_parameter("atlas_size", room.CANVAS)
	var floor_mesh: MeshInstance3D = room.top("Floorboards",
		[-10,300, 1682,300, 1682,961, -10,961], PLANK)
	floor_mesh.material_override = oak

func _runner() -> void:
	# Mirror velvet from between the left braid and the embroidered stars.
	const REPEAT := 29
	for i in 6:
		var x := 748 + REPEAT * i
		var edge := x + REPEAT
		var a := 748 if i % 2 == 0 else 777
		var b := 777 if i % 2 == 0 else 748
		_lay("ProcessionalVelvet", [x,660, edge,660, edge,870, x,870], RUNNER,
			[a,670, b,670, b,866, a,866])
	_lay("TopBraid", [721,648, 898,648, 898,671, 721,671], RUNNER + 0.1,
		[852,651, 894,651, 894,674, 852,674])
	_lay("BraidWest", [697,648, 722,648, 721,662, 760,662, 766,941, 673,941], CARPET)
	_lay("BraidEast", [876,648, 938,648, 997,941, 946,941, 910,864, 880,831], CARPET)
	# Reflect just the clean half of the star under the painted shadow.
	_lay("CompassWest", [756,865, 832,865, 832,941, 749,941], WEAVE)
	_lay("CompassEast", [832,865, 919,865, 945,941, 832,941], WEAVE,
		[832,865, 755,865, 748,941, 832,941])

func _consultation_rug() -> void:
	_lay("ReadingRug", [583,455, 1076,455, 1144,650, 523,650], CARPET,
		[881,579, 997,579, 997,620, 881,620])
	_lay("WesternKnot", [571,465, 590,468, 592,574, 718,575, 721,649, 523,649], WEAVE)
	_lay("EasternKnot", [1078,481, 1144,649, 853,649, 853,574, 1071,574], WEAVE)
	_lay("KnotJoin", [718,617, 854,617, 854,649, 718,649], WEAVE,
		[855,617, 991,617, 991,649, 855,649])

func _tea_rug() -> void:
	const CENTER := Vector2(296, 705)
	const RADII := Vector2(238, 113)
	const STITCHES := 16
	# Only the southeast quarter is free of chair legs and plant leaves.
	# Give each quarter its own centre vertex, preserving the radial pattern.
	for quarter in 4:
		var rim := [CENTER.x, CENTER.y]
		var sample := [293, 716]
		for i in STITCHES + 1:
			var unit := Vector2.from_angle(PI * 0.5 * (quarter + float(i)/STITCHES))
			var p := CENTER + RADII * unit
			var uv := Vector2(293,716) + Vector2(240,101) * unit.abs()
			rim.append_array([p.x,p.y])
			sample.append_array([uv.x,uv.y])
		_lay("TeaCarpet", rim, CARPET, sample)
