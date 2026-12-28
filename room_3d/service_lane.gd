extends RefCounted
## Guests and host share a single kitchen route. A visitor can block it,
## even if their body is invisible to the other player characters.
const RADIUS := .35
const HEIGHT := 1.54
const SPACE := .065
const TURN_AHEAD := 2.55
const STEP_OUT := 1.12
const RETRY := .25
var blocker := CharacterBody3D.new()
var room
var floor_root: Node3D
var gap := 0.0
var detour := Vector3.INF
var cooldown := 0.0
var visitors := PackedVector3Array()

func attach(scene, parent: Node3D, person: Node3D, working := true) -> void:
	room = scene
	floor_root = parent
	gap = room.FOOT_RADIUS+RADIUS+SPACE
	blocker.name = "PersonalSpace"
	blocker.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var hit := CollisionShape3D.new()
	var body := CapsuleShape3D.new()
	body.height = HEIGHT
	body.radius = RADIUS
	hit.position.y = HEIGHT*.5
	hit.shape = body
	blocker.add_child(hit)
	person.add_child(blocker)
	on_shift(working)

func on_shift(value: bool) -> void:
	blocker.collision_layer = room.FURNITURE_LAYER if value else 0
	blocker.collision_mask = (room.FURNITURE_LAYER|room.PERIMETER_LAYER) if value else 0

func reset() -> void:
	detour = Vector3.INF
	cooldown = 0.0

func _add(body) -> void:
	if body.outside or (body.occupied and body.sitting and body.sit_amount>=1.0):
		return
	# Reserve the landing as soon as the player gets up. A retreating
	# server must not sweep it during the stand animation.
	var leaving: bool = body.occupied!=null and not body.sitting
	var point := floor_root.to_local(body.standing_point if leaving else body.actor.global_position)
	if absf(point.y)<HEIGHT:
		point.y = 0
		visitors.append(point)

func watch(delta: float) -> void:
	cooldown = maxf(0,cooldown-delta)
	visitors.clear()
	if room.party and room.party.active:
		for member in room.party.play.members.values():
			_add(member.body)
	else:
		_add(room)

func _first(start: Vector3, finish: Vector3) -> Vector3:
	var result := Vector3.INF
	var nearest := INF
	for point in visitors:
		var d := start.distance_squared_to(point)
		if d>=nearest:
			continue
		var approach := (finish-start).dot(point-start)
		if approach<=0:
			continue
		var closest := Geometry3D.get_closest_point_to_segment(point,start,finish)
		if closest.distance_squared_to(point)<gap*gap:
			result = point
			nearest = d
	return result

func _clear(start: Vector3, finish: Vector3) -> bool:
	if _first(start,finish)!=Vector3.INF:
		return false
	var transform := Transform3D(Basis.IDENTITY,floor_root.to_global(start))
	return not blocker.test_move(transform,floor_root.to_global(finish)-transform.origin)

func toward(start: Vector3, finish: Vector3, amount: float) -> Vector3:
	if detour!=Vector3.INF and start.is_equal_approx(detour):
		reset()
	if detour!=Vector3.INF and _first(start,detour)!=Vector3.INF:
		return start
	if detour==Vector3.INF and cooldown==0:
		var other := _first(start,finish)
		if other!=Vector3.INF and start.distance_to(other)<TURN_AHEAD:
			# A blocked end stop stays reserved. Wait there until it clears.
			cooldown = RETRY
			var across := (finish-start).normalized().cross(Vector3.UP)
			for side in [1,-1]:
				var candidate: Vector3 = other+across*STEP_OUT*side
				if _clear(start,candidate) and _clear(candidate,finish):
					detour = candidate
					break
	var next := start.move_toward(finish if detour==Vector3.INF else detour,amount)
	return next if _first(start,next)==Vector3.INF else start
