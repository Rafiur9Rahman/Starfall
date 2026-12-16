extends RefCounted
## Physical simulation runs once, on the host. A guest renders the latest
## authoritative pose, keeping their own camera, controls and dialogue UI.
const Traveller := preload("res://room_3d/traveller.gd")
const Market := preload("res://room_3d/party_market.gd")
const Passage := preload("res://room_3d/passage.gd")
const Menu := preload("res://room_3d/party_menu.gd")
const Goods := preload("res://room_3d/goods.gd")
const SPAWN_X := [0.0,-1.26,1.26,2.52]
const INPUT_TTL := .30
const FOLLOW_RATE := 26.0
const LABEL_HEIGHT := 2.08
const LABEL_RANGE := 26.0
const LABEL_SCALE := .0052
const LABEL_MAX_WIDTH := 1.20 # metres, just inside the gap between spawn points
const NO_SEAT := -1
# A fixed-width numeric frame keeps four poses and twelve walkers in one packet.
enum Field { SLOT, X, Z, YAW, SPEED, TURN, OUTSIDE, SEAT, SITTING, BLEND, CROSS, HOLD, COUNT }

class Member:
	var body: Traveller
	var story := Market.new()
	var direction := Vector2.ZERO
	var running := false
	var ttl := 0.0
	var interact := false
	var speaker := ""
	var speed := 0.0
	var turn := 0.0
	var received := false
	var position := Vector3.ZERO
	var yaw := 0.0
	var blend := 0.0

var room
var session
var members := {}

func begin(scene, network) -> void:
	room = scene
	session = network
	room.save_path = ""
	room.town.party_active = true
	room.town.party_guest = not session.hosting
	room.town.home_sign.text = "MARKET  HOUSE"
	add_member(session.slot,room.look)
	room._refresh()
	room.orbit._frame(1.0)

func add_member(number: int, appearance: Dictionary) -> void:
	if members.has(number) or number < 0 or number >= Menu.CAPACITY:
		return
	var m := Member.new()
	members[number] = m
	if number == session.slot:
		m.body = room
		room.story = m.story
	else:
		var visitor := Traveller.new()
		room.add_child(visitor)
		visitor.kit = room.kit
		visitor.town = room.town
		visitor.chairs = room.chairs
		visitor._player(number,appearance)
		visitor.seat_notice.connect(func(message): session.cue(number,"notice",message))
		m.body = visitor
		var label := "P%d · %s"%[number+1,visitor.look.name]
		var tag: Label3D = room.town._text(visitor.actor,label,Vector3.UP*LABEL_HEIGHT,LABEL_SCALE,true)
		tag.name = "PlayerTag"
		var width := tag.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,tag.font_size).x
		tag.pixel_size = minf(LABEL_SCALE,LABEL_MAX_WIDTH/maxf(width,1.0))
		tag.modulate = Menu.COLOURS[number]
		tag.visibility_range_end = LABEL_RANGE
		visitor.visible = session.hosting and not room.outside
		if session.hosting:
			m.story.copy_town(room.story)
	m.body.wear(m.story.equipped)
	m.body.actor.position.x = SPAWN_X[number]
	_layers(m.body)
	m.body.actor.reset_physics_interpolation()

func remove_member(number: int) -> void:
	if not members.has(number) or number == session.slot:
		return
	var body: Traveller = members[number].body
	room.town.visitors.erase(body.actor)
	body.actor.collision_layer = 0
	body.queue_free()
	members.erase(number)

func _layers(body: Traveller) -> void:
	# Friends can pass each other in a narrow doorway. Furniture and walkers
	# are solid. Only outdoor bodies are visible to pedestrian avoidance.
	body.actor.collision_layer = body.Town.STREET_PLAYER if body.outside else 0
	body.actor.collision_mask = body.Town.STREET if body.outside else body.FURNITURE_LAYER | body.PERIMETER_LAYER

func controls(number: int, axis: Vector2, run: bool) -> void:
	var m: Member = members[number]
	m.direction = axis
	m.running = run
	m.ttl = INPUT_TTL

func simulate(delta: float) -> void:
	room.town.visitors.clear()
	for number in members:
		var m: Member = members[number]
		if m.interact:
			m.interact = false
			_interact(number,m)
	_advance_door(delta)
	for m: Member in members.values():
		_step(m,delta)
		if m.body.outside:
			room.town.visitors.append(m.body.actor)

func _interact(number: int, m: Member) -> void:
	var body := m.body
	if body.passage.crossing or not m.speaker.is_empty() or session.trades.busy(number):
		return
	if body.occupied:
		if body.sit_amount == 1.0 and body.sitting:
			body._stand()
		return
	if body.passage.in_reach(body):
		# Two players pressing Open together must not cancel the same swing.
		if room.passage.opening and room.passage.amount < 1.0:
			session.cue(number,"door")
			return
		if room.passage.opening:
			for other: Member in members.values():
				if _at_sill(other.body):
					session.cue(number,"notice","Give everyone space to cross first")
					return
		room.passage.opening = not room.passage.opening
		if room.passage.opening:
			session.cue(number,"door")
		return
	if body.outside:
		var who: String = room.town.nearest_at(body.actor.position)
		if not who.is_empty():
			m.speaker = who
			body.actor.velocity = Vector3.ZERO
			var toward: Vector3 = room.town.MARKERS[who]-body.actor.position
			body.actor.rotation.y = atan2(toward.x,toward.z)
			session.cue(number,"talk",who)
			return
		var item: String = room.forage.nearest(body)
		if not item.is_empty():
			inventory_action(number,"gather",item,"")
			return
	var seat := body.nearest_chair()
	if not seat:
		return
	for other: Member in members.values():
		if other.body.occupied == seat:
			session.cue(number,"notice","Someone’s already using this seat")
			return
	body.actor.velocity = Vector3.ZERO
	body.occupied = seat
	body.sitting = true
	body._plan_approach()
	if body == room and body.occupied:
		room.orbit.show_seat(seat)

func answer(number: int, action: String) -> void:
	var m: Member = members[number]
	var who := m.speaker
	m.speaker = ""
	if who.is_empty() or action.is_empty() or not m.body.outside or room.town.nearest_at(m.body.actor.position) != who:
		return
	var before := m.story.coins
	# act() checks the latest options and balance again. Another friend may
	# have completed this very step while the conversation was open.
	var message := m.story.act(who,action)
	if message.is_empty():
		session.cue(number,"notice","The market changed. Talk again for the latest news.")
		return
	if m.story.coins != before:
		message += "    %+d Coin"%(m.story.coins-before)
	session.progress.request_save()
	for other in members:
		if other != number:
			members[other].story.copy_town(m.story)
		session.send_market(other,message if other == number else "")

func inventory_action(number: int, kind: String, item: String, who: String) -> void:
	var m: Member = members[number]
	var body := m.body
	# Validate against this traveller's current position and wallet on the host.
	# In particular, an indoor player can share the coordinates of a street shop.
	if session.trades.busy(number) or body.passage.crossing or body.occupied or not m.speaker.is_empty():
		session.send_market(number,"Finish your current activity first.",true)
		return
	if kind not in ["buy","sell","equip","unequip","gather"] or not Goods.ITEMS.has(item):
		session.send_market(number,"That item is unavailable.",true)
		return
	if kind in ["buy","sell"] and (not body.outside or who.is_empty() or room.town.nearest_at(body.actor.position) != who):
		session.send_market(number,"Stand closer to the trader.",true)
		return
	if kind == "gather":
		# Don't start a cooldown if the bag can't accept another item.
		if m.story.bag.get(item,0) >= Goods.STACK_LIMIT:
			session.send_market(number,"You’re carrying the maximum already.",true)
			return
		if not body.outside or item not in Goods.GATHERABLE or not room.forage.take(body,item):
			session.send_market(number,"There’s nothing to gather here right now.",true)
			return
	var previous := m.story.equipped
	var message := m.story.inventory_action(kind,item,who)
	if message.is_empty():
		session.send_market(number,"Check the item, price and space in your bag.",true)
		return
	if previous != m.story.equipped:
		session.send_worn(number)
	session.progress.request_save()
	session.send_market(number,message,true,item if kind == "gather" else "")

func _wall(body: Traveller) -> Vector3:
	return Passage.OUTSIDE if body.outside else Passage.INSIDE

func _at_sill(body: Traveller) -> bool:
	var diff := body.actor.position-_wall(body)
	return body.passage.crossing or (absf(diff.x) <= Passage.JAMB and absf(diff.z) < body.FOOT_RADIUS+Passage.HANDLE_REACH)

func _advance_door(delta: float) -> void:
	var door: Passage = room.passage
	if door.opening:
		var nearby := false
		for m: Member in members.values():
			var b := m.body
			if _at_sill(b) or b.actor.position.distance_to(_wall(b)) <= Passage.WALK_AWAY:
				nearby = true
				break
		door.opening = nearby
	door.set_amount(room,move_toward(door.amount,float(door.opening),delta/Passage.SWING_TIME))

func _step(m: Member, delta: float) -> void:
	var b := m.body
	var door := b.passage
	door.opening = room.passage.opening
	door.amount = room.passage.amount
	door.hold = maxf(0.0,door.hold-delta)
	m.ttl -= delta
	m.speed = 0.0
	m.turn = 0.0
	if door.crossing:
		door.shutter = minf(door.shutter+delta/Passage.CROSS_TIME,1.0)
		if b == room:
			_fade(door.shutter)
		if door.shutter >= 1.0:
			door.crossing = false
			door.hold = Passage.ARRIVAL_HOLD
			_change_zone(b,not b.outside)
			m.story.outside = b.outside
			session.progress.request_save()
	elif not m.speaker.is_empty():
		b.actor.velocity = Vector3.ZERO
	elif b.occupied:
		m.speed = b._seat_step(delta)
	else:
		var facing := b.actor.rotation.y
		var axis := m.direction if m.ttl > 0.0 else Vector2.ZERO
		m.speed = b.move_body(delta,Vector3(axis.x,0,axis.y),m.running)
		m.turn = angle_difference(facing,b.actor.rotation.y)/(b.TURN_RATE*delta)
		var gap := b.actor.position.z-Passage.OUTSIDE.z if b.outside else Passage.INSIDE.z-b.actor.position.z
		if door.opening and door.amount >= 1.0 and gap <= Passage.SILL and absf(b.actor.position.x)<Passage.JAMB:
			door.crossing = true
			door.shutter = 0.0
	if b.outside == room.outside:
		b.model.pose(delta,m.speed,smoothstep(0,1,b.sit_amount),m.turn)

func _fade(amount: float) -> void:
	if not Settings.reduced_motion:
		room.hud.fade.show()
		room.hud.fade.modulate.a = smoothstep(0.0,1.0,amount)

func _change_zone(b: Traveller, street: bool) -> void:
	if b == room:
		if street:
			room.exit_input = room.read_axis().normalized()
			room.exit_walk_yaw = room.orbit.yaw
		room._travel(street)
	else:
		b.outside = street
		b.actor.position = b.passage.landing(b.actor.position.x,street)
		b.actor.reset_physics_interpolation()
	_layers(b)

func present() -> void:
	var pins := {}
	for number in members:
		if number == session.slot:
			continue
		var m: Member = members[number]
		var in_shot: bool = room.hud.panel.visible and m.body.actor.position.distance_to(room.actor.position) < room.town.TALK_CLEARANCE
		m.body.visible = (session.hosting or m.received) and m.body.outside == room.outside and not in_shot
		if m.body.visible and m.body.outside:
			pins[number] = m.body.actor.position
	room.hud.minimap.set_party(pins)
	if not room.hud.panel.visible and not session.menu.is_open() and not room.bag.is_open():
		room.nearby = room.nearest_chair()
		room.update_prompts()

func pack_players() -> PackedFloat32Array:
	var data := PackedFloat32Array()
	for number in members:
		var m: Member = members[number]
		var b := m.body
		var seat := NO_SEAT
		if b.occupied:
			seat = (b.town.benches if b.outside else b.chairs).find(b.occupied)
		data.append_array(PackedFloat32Array([number,b.actor.position.x,b.actor.position.z,
			b.actor.rotation.y,m.speed,m.turn,float(b.outside),seat,float(b.sitting),b.sit_amount,
			b.passage.shutter if b.passage.crossing else -1.0,b.passage.hold]))
	return data

func receive(data: PackedFloat32Array) -> void:
	if data.size()%Field.COUNT != 0:
		return
	for base in range(0,data.size(),Field.COUNT):
		var number := int(data[base+Field.SLOT])
		if not members.has(number):
			continue
		var m: Member = members[number]
		var b := m.body
		m.position = Vector3(data[base+Field.X],0,data[base+Field.Z])
		m.yaw = data[base+Field.YAW]
		m.speed = data[base+Field.SPEED]
		m.turn = data[base+Field.TURN]
		m.blend = data[base+Field.BLEND]
		var street := bool(data[base+Field.OUTSIDE])
		var cut := street != b.outside
		if cut:
			_change_zone(b,street)
		var seat := int(data[base+Field.SEAT])
		var chairs := b.town.benches if street else b.chairs
		var previous := b.occupied
		b.occupied = chairs[seat] if seat >= 0 and seat < chairs.size() else null
		b.sitting = bool(data[base+Field.SITTING])
		if b == room and b.occupied and previous != b.occupied:
			room.orbit.show_seat(b.occupied)
		b.passage.hold = data[base+Field.HOLD]
		b.passage.crossing = data[base+Field.CROSS] >= 0
		if b.passage.crossing and b == room:
			_fade(data[base+Field.CROSS])
		if not m.received or cut:
			b.actor.position = m.position
			b.actor.rotation.y = m.yaw
			b.sit_amount = m.blend
			b.actor.reset_physics_interpolation()
			m.received = true

func follow(delta: float) -> void:
	var t := 1.0-exp(-FOLLOW_RATE*delta)
	for m: Member in members.values():
		if not m.received:
			continue
		var b := m.body
		var before := b.actor.position
		b.actor.position = before.lerp(m.position,t)
		b.actor.velocity = (b.actor.position-before)/delta
		b.actor.rotation.y = lerp_angle(b.actor.rotation.y,m.yaw,t)
		b.sit_amount = lerpf(b.sit_amount,m.blend,t)
		if is_equal_approx(b.sit_amount,m.blend):
			b.sit_amount = m.blend
		var seated := smoothstep(0,1,b.sit_amount)
		b.model.position.y = sin(seated*PI)*b.LIFT if not Settings.reduced_motion else 0.0
		if b.outside == room.outside:
			b.model.pose(delta,m.speed,seated,m.turn)
