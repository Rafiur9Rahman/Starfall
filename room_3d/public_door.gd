extends RefCounted
## One visitor's intent at a public threshold. Only pressing the latch
## authorises that visitor to cross. The host samples each arrival separately.
const Plan := preload("res://room_3d/shop_catalog.gd")
const Arch := preload("res://room_3d/architecture.gd")
const Passage := preload("res://room_3d/passage.gd")
const IDS := Plan.RETAIL + ["guild","starling"] + Plan.Row.IDS + [Plan.Stores.ID] + Plan.Branch.IDS
const SHUT := .32
const OPEN := .52
const HANDLE := 2.36
const BACK_OUT := 3.2
const ANGLED_APPROACH := .78
const CENTRE := .18
const THRESHOLD := .09
const ALIGN := .44
const DOOR_PITCH := 17.0
const GATE_DEPTH := .28
var id := ""
var opening := false
var swing := 0.0
var origin := Vector3.ZERO
var normal := Vector3.BACK
var saved_pitch := INF
var heading := 0.0
var jamb := Passage.JAMB
var _gate: StaticBody3D

func bind(body, key: String) -> void:
	var data: Dictionary = body.town.entries.outside[key] if body.outside else body.town.entries.inside[key]
	id = key
	origin = data.at
	normal = data.normal
	jamb = data.jamb
	heading = 0.0 if normal.z>0 else PI

func toggle(body, key: String) -> bool:
	if opening and key==id:
		if depth(body)<body.FOOT_RADIUS+GATE_DEPTH:
			return false
		close(body)
		return true
	if key!=id:
		close(body)
		swing = 0
	bind(body,key)
	opening = true
	body.actor.velocity = Vector3.ZERO
	body.face_door(origin.z)
	return true

func close(body) -> void:
	if is_instance_valid(_gate):
		body.actor.remove_collision_exception_with(_gate)
	_gate = null
	opening = false

func reset(body) -> void:
	close(body)
	id = ""
	swing = 0.0

func look(body) -> void:
	if not body.orbit.guide_entries:
		saved_pitch = INF
		return
	saved_pitch = body.orbit.pitch
	body.orbit._pan_to(heading,deg_to_rad(DOOR_PITCH))
	body.orbit.lodge_camera.take_control()

func depth(body) -> float:
	return normal.dot(body.actor.position-origin)

func step(body, dt: float) -> void:
	if id.is_empty():
		return
	if opening and (body.actor.position.distance_to(origin)>BACK_OUT or body.occupied):
		close(body)
	swing = move_toward(swing,1.0 if opening else 0.0,dt/(OPEN if opening else SHUT))
	if swing<=0:
		id = ""
	elif swing>=1 and opening and not is_instance_valid(_gate):
		var entries = body.town.entries
		_gate = (entries.outside if body.outside else entries.inside)[id].gate
		body.actor.add_collision_exception_with(_gate)

func guide(body, motion: Vector3) -> Vector3:
	if not opening or depth(body)>HANDLE or motion.normalized().dot(-normal)<ANGLED_APPROACH:
		return motion
	var dx: float = body.actor.position.x-origin.x
	if absf(dx)<=CENTRE:
		return motion
	# Forward on a shop mat means pass between the jambs. A sidestep,
	# retreat, or neutral stick remains entirely the player's decision.
	return (-normal*ALIGN-Vector3.RIGHT*dx).normalized()*motion.length()

func crossed(body) -> bool:
	if not opening or swing<1 or depth(body)>THRESHOLD:
		return false
	return absf(body.actor.position.x-origin.x)<jamb

func arrive(room, body, story) -> void:
	var key := id
	var entering: bool = body.outside
	close(body)
	room.guild.place(body,story,entering,Vector3.INF,key=="starling",key if key in Plan.NAMES else "")
	# The door swings shut after the guest has cleared its path.
	id = key
	swing = 1.0

func prompt() -> String:
	return "Opening…" if swing<1 else "Close door   ·   Walk through to cross"

func code() -> int:
	var number := IDS.find(id)
	return number if opening else -number

func sync(room, body, number: int, amount: float) -> void:
	if absi(number)>=IDS.size():
		return
	var key: String = IDS[absi(number)]
	var animate := number>0 and (not opening or key!=id)
	if number>0:
		bind(body,key)
	else:
		id = key
	opening = number>0
	swing = clampf(amount,0,1)
	if animate and body==room:
		look(body)
