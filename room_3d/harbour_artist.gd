extends "res://room_3d/district_resident.gd"
## The tea hostess and the painter. Pose targets are local to the jacket,
## so the props share the same breath, body scale and stride as their hands.

const RIBBON := Color("ee3744")
const CELADON := Color("85d9b4")
const SUN := Color("ffb526")
const PALETTE_WOOD := Color("dc8544")
const COBALT := Color("217df4")
const VIOLET := Color("9941ac")
const POUR_PERIOD := 3.8
const POUR_ANGLE := 0.76
const POT_SCALE := 0.765
const POT_REST := Vector3(-0.099, 0.125, 0.332)
const POT_RAISED := Vector3(-0.080, 0.201, 0.332)
const POT_HANDLE := Vector3(-0.199, -0.016, -0.070)
const SPOUT := Vector3(0.268, 0.125, 0)
const CUP_REST := Vector3(0.185, 0.037, 0.325)
const CUP_LOWERED := Vector3(0.159, 0.003, 0.325)
const CUP_HANDLE := Vector3(0.068, 0.017, -0.085)
const TEA := Color("b3551a")
const TEA_LEVEL := 0.049
const DAB_PERIOD := 1.25
const PAINT_POINT := Vector3(-0.083, 0.068, 0.047)
const BRUSH_REACH := 0.262
const PALETTE_GRIP := Vector3(-0.046, -0.012, -0.084)

var _vessel: Node3D
var _cup: Node3D
var _stream: Node3D
var _board: Node3D
var _brush: Node3D


func _dress(k) -> void:
	k.cyl(_torso, Vector3.UP * 0.265, 0.113, 0.115, 0.174, skin)
	k.ball(_torso, Vector3.UP * 0.092, Vector3(0.23, 0.222, 0.18), coat, 16)
	k.cyl(_torso, Vector3.UP * 0.049, 0.222, 0.213, 0.134, coat, 16).scale.z = 0.81
	for elbow in _elbows:
		k.ball(elbow, Vector3.DOWN * 0.106, Vector3(0.092, 0.046, 0.092), CREAM)
	if identity == "juno":
		_bob(k)
		_pinafore(k)
		_teapot(k)
	else:
		_curls(k)
		_smock(k)
		_paintbox(k)
	k.batch(_hem)


func _bob(k) -> void:
	k.ball(_head, Vector3(0, 0, -0.118), Vector3(0.411, 0.391, 0.294), hair, 20)
	k.ball(_head, Vector3(0, 0.169, -0.009), Vector3(0.369, 0.248, 0.342), hair, 20)
	for side in [-1, 1]:
		for i in 3:
			var centre := Vector3(side * (0.334 - i * 0.099), -0.108, -0.088 - i * 0.104)
			k.ball(_head, centre, Vector3(0.143, 0.215, 0.14), hair, 16).rotation.z = side * 0.27
		k.ball(_head, Vector3(side * 0.293, 0.098, 0.151), Vector3(0.083, 0.208, 0.108), hair).rotation.z = side * 0.17
		k.ball(_head, Vector3(side * 0.35, -0.137, 0.057), Vector3.ONE * 0.038, k.GOLD)
	for i in range(-2, 3):
		var angle := i * 0.32
		var lock_at := Vector3(0.324 * sin(angle), 0.203, 0.291 * cos(angle))
		var fringe: Node3D = k.box(_head, lock_at, Vector3(0.124, 0.202, 0.093), hair, 0.041)
		fringe.rotation = Vector3(-0.33, angle, i * 0.034)
	var bow: Node3D = k.group(_head, "Cherry ribbon", Vector3(-0.251, 0.346, 0.227))
	bow.scale = Vector3.ONE * 1.23
	bow.rotation = Vector3(-0.32, -0.47, 0.37)
	for side in [-1, 1]:
		k.ball(bow, Vector3(side * 0.141, 0, 0), Vector3(0.126, 0.111, 0.057), RIBBON).rotation.z = side * 0.27
		k.box(bow, Vector3(side * 0.096, -0.093, -0.02), Vector3(0.093, 0.268, 0.054), RIBBON, 0.025).rotation.z = side * 0.66
	k.box(bow, Vector3(0, 0, 0.047), Vector3(0.108, 0.126, 0.087), RIBBON, 0.038)


func _pinafore(k) -> void:
	_flare(k, coat, 0.411, 0.338, coat)
	for side in [-1, 1]:
		k.ball(_torso, Vector3(side * 0.083, 0.244, 0.146), Vector3(0.116, 0.041, 0.071), CREAM).rotation.z = side * 0.26
		k.ball(_torso, Vector3(side * 0.073, 0, -0.198), Vector3(0.112, 0.061, 0.046), CREAM).rotation.z = side * 0.3
	k.star(_torso, Vector3(0, 0.208, 0.205), 0.061, k.GOLD)
	k.cyl(_torso, Vector3.UP * 0.027, 0.234, 0.231, 0.058, CREAM, 16).scale.z = 0.86
	var apron: Node3D = k.group(_hem, "Scalloped linen", Vector3(0, -0.092, 0.242))
	apron.rotation.x = -0.46
	k.ball(apron, Vector3.ZERO, Vector3(0.252, 0.171, 0.05), CREAM, 20)
	for i in range(-3, 4):
		var a := i * 0.45
		k.ball(apron, Vector3(sin(a) * 0.219, -cos(a) * 0.149, -0.016),
				Vector3(0.066, 0.064, 0.028), CREAM)


func _teapot(k) -> void:
	_vessel = k.group(_torso, "Tide and Tea")
	_vessel.set_meta(&"animated", true)
	k.ball(_vessel, Vector3.ZERO, Vector3(0.156, 0.127, 0.132), CELADON, 20)
	k.cyl(_vessel, Vector3.DOWN * 0.114, 0.094, 0.103, 0.025, k.GOLD, 16)
	k.ball(_vessel, Vector3.UP * 0.107, Vector3(0.106, 0.038, 0.102), k.GOLD, 16)
	k.ball(_vessel, Vector3.UP * 0.163, Vector3.ONE * 0.032, k.GOLD)
	var previous := Vector3(-0.121, 0.061, 0)
	for i in range(1, 9):
		var a := i * PI / 8
		var point := Vector3(-0.121 - 0.091 * sin(a), 0.061 * cos(a), 0)
		k.rod(_vessel, previous, point, 0.019, k.GOLD)
		previous = point
	k.ball(_vessel, Vector3(0.178, 0.042, 0), Vector3(0.044, 0.109, 0.045), CELADON).rotation.z = -0.56
	k.rod(_vessel, Vector3(0.21, 0.111, 0), SPOUT, 0.03, CELADON)
	# Porcelain wave motif wrapping the belly.
	previous = Vector3(-0.113, 0, 0.091)
	for i in range(1, 15):
		var a := (i - 7) * 0.116
		var point := Vector3(0.156 * sin(a), 0.021 * sin(a * 7), 0.13 * cos(a))
		k.rod(_vessel, previous, point, 0.013, CREAM)
		previous = point
	k.batch(_vessel)
	_vessel.scale = Vector3.ONE * POT_SCALE
	_cup = k.group(_torso, "Matching teacup")
	_cup.set_meta(&"animated", true)
	k.cyl(_cup, Vector3.ZERO, 0.054, 0.088, 0.096, CREAM, 16)
	k.cyl(_cup, Vector3.DOWN * 0.047, 0.053, 0.054, 0.014, CELADON, 16)
	k.cyl(_cup, Vector3.UP * 0.045, 0.09, 0.09, 0.012, k.GOLD, 16)
	k.cyl(_cup, Vector3.UP * TEA_LEVEL, 0.079, 0.079, 0.006, TEA, 16)
	k.star(_cup, Vector3(0, 0, 0.073), 0.037, CELADON).rotation.x = 0.34
	k.ball(_cup, Vector3(0.086, 0, -0.018), Vector3(0.041, 0.039, 0.021), k.GOLD)
	k.batch(_cup)
	_stream = k.cyl(_torso, Vector3.ZERO, 0.009, 0.014, 1.0, Color("e48b32"), 8)
	_stream.set_meta(&"animated", true)


func _curls(k) -> void:
	var low := hair.darkened(0.17)
	k.ball(_head, Vector3(0, 0.136, -0.062), Vector3(0.385, 0.306, 0.343), low, 20)
	for i in 11:
		var a := TAU * i / 11
		var lock_at := Vector3(0.31 * sin(a), 0.171 + 0.151 * cos(a), 0.281 * cos(a) - 0.044)
		k.ball(_head, lock_at, Vector3(0.168, 0.148, 0.151), hair, 16)
		k.ball(_head, lock_at - Vector3.UP * 0.127, Vector3.ONE * 0.116, low)
	# Crescent-shaped forelocks leave the eyes and pencil exposed.
	for i in 4:
		var curl: Node3D = k.group(_head, "Forelock", [
			Vector3(-0.31, 0.178, 0.15), Vector3(-0.206, 0.32, 0.238),
			Vector3(-0.026, 0.303, 0.296), Vector3(0.104, 0.258, 0.253)][i])
		curl.rotation.z = [0.67, 0.36, -0.24, -1.49][i]
		for j in 6:
			var a := j * 0.68 - 1.4
			k.ball(curl, Vector3(-0.09 * cos(a), -0.112 * sin(a), 0.01 * j),
					Vector3.ONE * (0.101 - 0.012 * j), hair)
	var pencil: Node3D = k.group(_head, "Pencil", Vector3(0.36, 0.096, 0.138))
	pencil.rotation.z = -0.61
	k.cyl(pencil, Vector3.ZERO, 0.03, 0.03, 0.272, SUN, 6)
	k.cyl(pencil, Vector3.UP * 0.162, 0.029, 0.007, 0.06, CREAM, 6)
	k.ball(pencil, Vector3.UP * 0.192, Vector3.ONE * 0.012, INK)
	k.ball(_head, Vector3(0.35, -0.132, 0.031), Vector3.ONE * 0.029, SUN)


func _smock(k) -> void:
	_flare(k, coat, 0.302, 0.219, coat)
	k.box(_torso, Vector3(0, 0.109, 0.167), Vector3(0.096, 0.252, 0.041), CREAM, 0.017)
	k.box(_hem, Vector3(0, -0.114, 0.224), Vector3(0.051, 0.232, 0.037), INK, 0.015).rotation.x = -0.31
	k.ball(_torso, Vector3.UP * 0.254, Vector3(0.254, 0.056, 0.191), SUN, 16)
	for side in [-1, 1]:
		k.ball(_torso, Vector3(side * 0.059, 0.155, 0.193), Vector3(0.044, 0.113, 0.033), SUN).rotation.z = side * 0.49
	k.ball(_torso, Vector3(0, 0.227, 0.215), Vector3.ONE * 0.057, SUN)
	for side in [-1, 1]:
		var pigment := RIBBON if side < 0 else COBALT
		var spot := Vector3(side * 0.157, -0.127, 0.201)
		k.ball(_hem, spot, Vector3(0.057, 0.051, 0.021), pigment)
		for i in 3:
			var a: float = i * TAU / 3 + side * 0.27
			var edge := Vector3(0.052 * cos(a), 0.046 * sin(a), -side * 0.026 * cos(a) - 0.014 * sin(a))
			k.ball(_hem, spot + edge, Vector3.ONE * 0.026, pigment)
	k.ball(_arms[0], Vector3(-0.05, -0.046, 0.06), Vector3(0.054, 0.051, 0.036), SUN)


func _paintbox(k) -> void:
	_board = k.group(_torso, "Palette")
	_board.set_meta(&"animated", true)
	k.ball(_board, Vector3.ZERO, Vector3(0.214, 0.157, 0.038), PALETTE_WOOD, 20)
	k.ball(_board, Vector3(-0.132, -0.029, 0.029), Vector3(0.032, 0.039, 0.009), LEATHER)
	var paints := [PAINT_POINT, Vector3(0.063, 0.093, 0.033), Vector3(0.121, 0, 0.034), Vector3(0.048, -0.084, 0.033)]
	for i in paints.size():
		k.ball(_board, paints[i], Vector3(0.047, 0.037, 0.021), [RIBBON, SUN, COBALT, VIOLET][i])
	k.batch(_board)
	_brush = k.group(_torso, "Sable brush")
	_brush.set_meta(&"animated", true)
	k.cyl(_brush, Vector3.UP * 0.033, 0.013, 0.018, 0.265, SADDLE)
	k.cyl(_brush, Vector3.UP * 0.169, 0.022, 0.025, 0.052, k.GOLD)
	k.ball(_brush, Vector3.UP * 0.216, Vector3(0.033, 0.043, 0.033), CREAM)
	k.ball(_brush, Vector3.UP * 0.245, Vector3.ONE * 0.022, RIBBON)
	k.batch(_brush)


# Solve each arm on the plane from shoulder to grip. The wrist is the
# last joint, so each hand stays on its handle as the pot and cup move.
func _reach_grip(index: int, grip: Vector3) -> void:
	var delta := grip - _arms[index].position
	var yaw := atan2(delta.x, delta.z)
	var elevation := atan2(Vector2(delta.x, delta.z).length(), -delta.y)
	var bend := acos(clampf((delta.length_squared() - ELBOW * ELBOW - WRIST * WRIST) / (2 * ELBOW * WRIST), -1, 1))
	var pitch := atan2(WRIST * sin(bend), ELBOW + WRIST * cos(bend)) - elevation
	_arms[index].rotation = Vector3(pitch, yaw, 0)
	_elbows[index].rotation = Vector3(-bend, 0, 0)


func painting_tools(show: bool) -> void:
	_board.visible = show
	_brush.visible = show

func _perform(amount: float, time: float) -> void:
	if _vessel:
		var tip := amount * smoothstep(0.12, 0.83, 0.5 - 0.5 * cos(TAU * time / POUR_PERIOD))
		_vessel.position = POT_REST.lerp(POT_RAISED, tip)
		_vessel.rotation.z = -POUR_ANGLE * tip
		_cup.position = CUP_REST.lerp(CUP_LOWERED, tip)
		_reach_grip(0, _vessel.transform * POT_HANDLE)
		_reach_grip(1, _cup.transform * CUP_HANDLE)
		# Build the stream once and stretch it from the moving spout to the tea.
		var flow := smoothstep(0.68, 0.91, tip)
		_stream.visible = flow > 0.0
		if _stream.visible:
			var start := _vessel.transform * SPOUT
			var pour := _cup.position + Vector3.UP * TEA_LEVEL - start
			_stream.position = start + 0.5 * pour
			_stream.quaternion = Quaternion(Vector3.DOWN, pour.normalized())
			_stream.scale = Vector3(flow, pour.length(), flow)
		_head.rotation.y += 0.28 * tip
		_head.rotation.x += 0.16 * tip
	elif _board and _board.visible:
		var dip := 0.5 - 0.5 * cos(TAU * time / DAB_PERIOD)
		_board.position = Vector3(0.269 - amount * 0.053, 0.085 + amount * 0.032, 0.301)
		_board.rotation = Vector3(-0.54 - 0.21 * amount, -0.19, 0.24)
		_reach_grip(1, _board.transform * PALETTE_GRIP)
		var paint := _board.transform * PAINT_POINT
		var tip := paint + Vector3(-0.021, 0.098, 0.041) * (1.0 - dip)
		var dab := tip - Vector3(0.238, 0.101, 0.043).normalized() * BRUSH_REACH
		var hand := Vector3(-0.265, -0.033, 0.184).lerp(dab, amount)
		_reach_grip(0, hand)
		_brush.position = hand
		_brush.quaternion = Quaternion(Vector3.UP, Vector3(0.23, 1, 0.17).lerp((tip - hand).normalized(), amount).normalized())
		_head.rotation.x += amount * (0.21 + 0.063 * dip)
		_head.rotation.y += amount * 0.19
