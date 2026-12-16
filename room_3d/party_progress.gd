extends RefCounted
## Map this visit's seats to persistent player records only on the host.
const Store := preload("res://room_3d/party_save.gd")
const Layout := preload("res://room_3d/town_layout.gd")
const Building := preload("res://room_3d/architecture.gd")
const Traveller := preload("res://room_3d/traveller.gd")
const SAVE_INTERVAL := 15.0
const CHANGE_DELAY := 0.25
var store := Store.new()
var _identities := {}
var _save_in := SAVE_INTERVAL
var _offline_since := {}

func exists() -> bool:
	return FileAccess.file_exists(store.path) or FileAccess.file_exists(store.path+".bak")

func open(room) -> Error:
	var result := store.load_game()
	_offline_since.clear()
	if result == OK and not store.world.is_empty():
		room.world_time.restore(store.world)
		room.refresh_weather()
		for key in store.players:
			if not store.players[key].cooldowns.is_empty():
				_offline_since[key] = Time.get_ticks_msec()
	return result

func present(key: String) -> bool:
	return _identities.values().has(key)

func _safe_point(body: Traveller, point: Vector3) -> bool:
	var inside := absf(point.x) < Building.WIDTH*0.5 and absf(point.z) < Building.DEPTH*0.5
	if body.outside:
		inside = point.x > Layout.WEST and point.x < Layout.EAST and point.z > Layout.NORTH and point.z < Layout.SOUTH
	return inside and body._free(point)

func _cooldowns(body: Traveller) -> Dictionary:
	var result := {}
	var now := Time.get_ticks_msec()
	for item in body.gather_until_ms:
		var remaining: int = body.gather_until_ms[item]-now
		if remaining > 0:
			result[item] = remaining
	return result

func arrive(session, number: int, key: String) -> Dictionary:
	_identities[number] = key
	var member = session.play.members[number]
	var body: Traveller = member.body
	if store.players.has(key):
		var record: Dictionary = store.players[key]
		_age_cooldowns(key,Time.get_ticks_msec())
		member.story.apply_personal(record.story)
		if record.story.outside:
			if body == session.room:
				session.room._travel(true,false)
				session.play._layers(body)
			else:
				session.play._change_zone(body,true)
		member.story.outside = body.outside
		var point := Vector3(record.position[0],0,record.position[2])
		if _safe_point(body,point):
			body.actor.position = point
		body.actor.rotation.y = record.yaw
		body.actor.reset_physics_interpolation()
		body.wear(member.story.equipped)
		for item in record.cooldowns:
			session.room.forage.mark(body,item,record.cooldowns[item])
	_offline_since.erase(key)
	# An absent friend's copy of the permit may be several visits old.
	if key == Store.HOST:
		if not store.shared.is_empty():
			member.story.copy_town(store.shared)
		session.room._refresh()
		session.room.orbit._frame(1.0)
	else:
		member.story.copy_town(session.room.story)
	request_save()
	return _cooldowns(body)

func _capture(member) -> Dictionary:
	var body: Traveller = member.body
	var point := body.actor.position
	# Resume beside a seat. Never reserve it across disconnects.
	if body.occupied and not body.approach.is_empty():
		point = body.approach[-1] if body.sitting else body.standing_point
	if body.passage.crossing:
		point = body.passage.landing(point.x,body.outside)
	var data: Dictionary = member.story.snapshot()
	data.outside = body.outside
	return {story=data,position=[point.x,0,point.z],yaw=body.actor.rotation.y,cooldowns=_cooldowns(body)}

func departed(session, number: int) -> void:
	var key: String = _identities[number]
	store.players[key] = _capture(session.play.members[number])
	_offline_since[key] = Time.get_ticks_msec()
	_identities.erase(number)
	save(session)

func request_save() -> void:
	# Multiple messages can describe one completed trade or permit change.
	_save_in = minf(_save_in,CHANGE_DELAY)

func tick(session, delta: float) -> void:
	_save_in -= delta
	if _save_in <= 0.0:
		save(session)

func _age_cooldowns(key: String, now: int) -> void:
	if not _offline_since.has(key):
		return
	var times: Dictionary = store.players[key].cooldowns
	for item in times.keys():
		times[item] -= now-_offline_since[key]
		if times[item] <= 0:
			times.erase(item)
	if times.is_empty():
		_offline_since.erase(key)
	else:
		_offline_since[key] = now

func save(session) -> Error:
	_save_in = SAVE_INTERVAL
	if _identities.is_empty():
		return OK
	store.world = session.room.world_time.snapshot()
	store.shared = session.room.story.snapshot()
	for number in _identities:
		store.players[_identities[number]] = _capture(session.play.members[number])
	var now := Time.get_ticks_msec()
	for key in _offline_since.keys():
		_age_cooldowns(key,now)
	var result := store.save_game()
	if result != OK:
		push_warning(store.warning)
		if session.room.hud.is_inside_tree():
			session.room.hud.notify(store.warning)
	return result
