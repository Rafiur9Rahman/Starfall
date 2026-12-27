extends RefCounted
## Threshold planes share a heading. +Z leaves the shop, -Z goes home.
## Both landings keep the lateral position and walking speed.
const Building := preload("res://room_3d/architecture.gd")
const INSIDE := Vector3.BACK * Building.DEPTH * .5
const OUTSIDE := Vector3.FORWARD * 6.0
const JAMB := Building.DOOR_HALF_WIDTH-Building.JAMB_INSET
const REACH := 1.85
const HANDLE_REACH := .36
const WALK_AWAY := 2.8
const SWING_TIME := .56
const ARRIVAL_HOLD := .21
const CLEARANCE := .99
const CROSS_TIME := .12
const SILL := .06
const STRAIGHT_AHEAD := .98
const ALIGN_DISTANCE := .52

var amount := 0.0
var opening := false
var crossing := false
var shutter := 0.0
var hold := 0.0
var gates: Array[StaticBody3D] = []

func build(room) -> void:
	# The two wall bodies leave a permanent doorway. Block only that
	# opening while its hinged panel is closed or mid-swing.
	for wall in [INSIDE,OUTSIDE]:
		var gate: StaticBody3D = room._block(room,Vector3(JAMB*2,2.6,HANDLE_REACH))
		gate.collision_layer = room.PERIMETER_LAYER if wall==INSIDE else room.Town.STREET
		gate.collision_mask = 0
		gate.position = wall-wall.normalized()*HANDLE_REACH*.5
		gates.append(gate)

func in_reach(room) -> bool:
	var point: Vector3 = room.actor.position-(OUTSIDE if room.outside else INSIDE)
	return is_zero_approx(point.y) and absf(point.x)<=JAMB and absf(point.z)<=REACH and not crossing and hold<=0.0

func prompt() -> String:
	if not opening:
		return "Open door"
	return "Close door     ·     Walk through to cross" if amount>=1.0 else "Opening…"

func toggle(room) -> void:
	if opening:
		var wall := OUTSIDE if room.outside else INSIDE
		if absf(room.actor.position.z-wall.z)<room.FOOT_RADIUS+HANDLE_REACH:
			room.hud.notify("Step back to close the door")
			return
	opening = not opening
	if opening:
		room.face_door((OUTSIDE if room.outside else INSIDE).z)
		room.orbit.show_door(room.outside)

func landing(x: float, outside: bool) -> Vector3:
	var point := OUTSIDE if outside else INSIDE
	return point+Vector3(x,0,CLEARANCE if outside else -CLEARANCE)

func through_door(room, motion: Vector3) -> Vector3:
	# A straight approach from the edge of the handle's reach can
	# catch the jamb. Steer only while walking into this open doorway.
	var forward := Vector3.FORWARD if room.outside else Vector3.BACK
	if motion.normalized().dot(forward)<STRAIGHT_AHEAD or not in_reach(room):
		return motion
	var x: float = room.actor.position.x
	if absf(x)<(JAMB-room.FOOT_RADIUS)*.5:
		return motion
	return (forward*ALIGN_DISTANCE-Vector3.RIGHT*x).normalized()*motion.length()

func check_crossing(room) -> void:
	if not opening or amount < 1.0 or crossing:
		return
	var pos: Vector3 = room.actor.position
	var gap := pos.z-OUTSIDE.z if room.outside else INSIDE.z-pos.z
	if is_zero_approx(pos.y) and gap<=SILL and absf(pos.x)<JAMB:
		if room.lodge.needs_checkout(room,room.story):
			room.actor.position.z = INSIDE.z-SILL
			room.actor.velocity.z = minf(0.,room.actor.velocity.z)
			return
		crossing = true
		shutter = 0.0
		room.hud.fade.show()

func advance(room, delta: float) -> void:
	if crossing:
		# Conceal the footprint change only after walking over the sill.
		shutter = minf(shutter+delta/CROSS_TIME,1.0)
		room.hud.fade.modulate.a = smoothstep(0,1,shutter)
		if shutter >= 1.0:
			crossing = false
			opening = false
			hold = ARRIVAL_HOLD
			_set_gate(room,true)
			room._travel(not room.outside)
			if Settings.reduced_motion:
				room.hud.fade.hide()
		return
	if hold>0.0:
		hold = maxf(hold-delta,0.0)
		return
	if opening and room.actor.position.distance_to(OUTSIDE if room.outside else INSIDE)>WALK_AWAY:
		opening = false
	var next := move_toward(amount,1.0 if opening else 0.0,delta/SWING_TIME)
	set_amount(room,next)

func set_amount(room, next: float) -> void:
	if next==amount:
		return
	amount = next
	var eased := smoothstep(0.0,1.0,amount)
	room.architecture.set_door_open(eased)
	room.town.facades.set_door_open(eased)
	_set_gate(room,amount<1.0)

func _set_gate(room, closed: bool) -> void:
	gates[0].collision_layer = room.PERIMETER_LAYER if closed else 0
	gates[1].collision_layer = room.Town.STREET if closed else 0
