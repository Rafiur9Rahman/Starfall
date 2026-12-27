extends RefCounted
## Map this visit's seats to persistent player records only on the host.
const Store := preload("res://room_3d/party_save.gd")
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
		room.town.schedule.update(0,null,false)
		room.town.homes.settle()
		for key in store.players:
			if not store.players[key].cooldowns.is_empty():
				_offline_since[key] = Time.get_ticks_msec()
	if result==OK:
		room.training.field.wildlife.restore(store.habitats)
		room.depths.restore(store.depths)
		room.housing.restore(store.homes)
		room.retail.restore(store.wares)
		if not room.living.start(store.living):
			store.warning = "Couldn’t read the travel ledger. Both saves have been preserved."
			return ERR_FILE_CORRUPT
	return result

func identity(number: int) -> String:
	return _identities.get(number,"")

func present(key: String) -> bool:
	return _identities.values().has(key)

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
	# Guest identities keep their key and chest across party slot changes. If
	# a former room is occupied, reassign the guest and translate their bed.
	var free := range(member.story.ROOMS)
	for other in session.play.members:
		if other!=number and session.play.members[other].story.room_key!=session.room.Story.KeyState.RETURNED:
			free.erase(session.play.members[other].story.room_id)
	if store.players.has(key):
		var record: Dictionary = store.players[key]
		_age_cooldowns(key,Time.get_ticks_msec())
		member.story.apply_personal(record.story)
		var previous: int = member.story.room_id
		if previous not in free and member.story.room_key!=member.story.KeyState.RETURNED:
			member.story.room_id = free.front()
		if record.story.outside:
			if body == session.room:
				session.room._travel(true,false)
				session.play._layers(body)
			else:
				session.play._change_zone(body,true)
		member.story.outside = body.outside
		var point := Vector3(record.position[0],record.position[1],record.position[2])
		if record.story.in_guild or record.story.in_tavern or record.story.shop_id:
			session.room.housing.resume(body,member.story,key,point,record.story.in_tavern,record.story.shop_id)
		elif body.outside:
			if not session.room.depths.resume(body,point,number):
				body.restore_street(point,number)
		else:
			if member.story.room_key==member.story.KeyState.ON_DESK and session.room.lodge.bedroom(point)!=previous:
				# Pre-lodge coordinates are unrelated to the new rooms.
				point = Vector3.INF
			elif previous != member.story.room_id and session.room.lodge.bedroom(point)==previous:
				var rooms = session.room.lodge.house.rooms
				point = rooms[member.story.room_id].to_global(rooms[previous].to_local(point))
			session.room.lodge.place(body,member.story,point)
		body.actor.rotation.y = record.yaw
		body.actor.reset_physics_interpolation()
		body.wear(member.story.equipped)
		for item in record.cooldowns:
			session.room.forage.mark(body,item,record.cooldowns[item])
	else:
		member.story.room_id = number if number in free else free.front()
		session.room.lodge.place(body,member.story)
	_offline_since.erase(key)
	# An absent friend's copy of the permit may be several visits old.
	if key == Store.HOST:
		if not store.shared.is_empty():
			member.story.copy_town(store.shared)
		session.room._refresh()
		session.room.orbit._frame(1.0)
	else:
		member.story.copy_town(session.room.story)
	# A signer who was away for the hand-in gets exactly one credit.
	if member.story.order.pay(member.story) and body==session.room:
		session.room._refresh()
	request_save()
	return _cooldowns(body)

func _capture(member) -> Dictionary:
	var body: Traveller = member.body
	var point := body.rest_origin if body.rest_left>0 else body.actor.position
	# Resume beside a seat. Never reserve it across disconnects.
	if body.occupied and not body.approach.is_empty():
		point = body.approach[-1] if body.sitting else body.standing_point
	if body.passage.crossing:
		point = body.passage.landing(point.x,body.outside)
	if body.outside:
		point = body.street_checkpoint(point)
	var data: Dictionary = member.story.snapshot()
	data.outside = body.outside
	return {story=data,position=[point.x,point.y,point.z],yaw=body.actor.rotation.y,cooldowns=_cooldowns(body)}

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
	store.habitats = session.room.training.field.wildlife.snapshot()
	store.depths = session.room.depths.book.snapshot()
	store.homes = session.room.housing.book.records.duplicate(true)
	store.wares = session.room.retail.book.snapshot()
	store.living = session.room.living.snapshot()
	store.shared = session.room.story.snapshot()
	# The host, too, owns a private record. Never file their introductions,
	# receipts or confidences with the common town state.
	store.shared.memories = session.room.Story.Memories.new().snapshot()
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
