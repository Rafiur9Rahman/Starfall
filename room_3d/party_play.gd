extends RefCounted
## Physical simulation runs once, on the host. A guest renders the latest
## authoritative pose, keeping their own camera, controls and dialogue UI.
const Money := preload("res://room_3d/money.gd")
const Traveller := preload("res://room_3d/traveller.gd")
const Market := preload("res://room_3d/party_market.gd")
const Passage := preload("res://room_3d/passage.gd")
const Menu := preload("res://room_3d/party_menu.gd")
const Goods := preload("res://room_3d/goods.gd")
const INPUT_TTL := .30
# Stop movement quickly. A small hitch must not drop the shield or cancel a
# draw sent on the reliable channel. Leaving the party still clears both.
const TRAINING_TTL := 1.0
const FOLLOW_RATE := 26.0
const LABEL_HEIGHT := 2.08
const LABEL_RANGE := 26.0
const LABEL_SCALE := .0052
const LABEL_MAX_WIDTH := 1.20 # metres, just inside the gap between spawn points
const NO_SEAT := -1
# A fixed-width numeric frame keeps four poses, twelve neighbours and Toma in one packet.
enum Field { SLOT, X, Z, YAW, SPEED, TURN, OUTSIDE, SEAT, SITTING, BLEND, CROSS, HOLD, HEIGHT, OPEN_ROOM, REST, ROOM_ID, KEY_RETURNED, GUILD, TAVERN, SHOP, PUBLIC_DOOR, SWING, FULLNESS, ENERGY, HUNGER, HORSE, RIDING, TIE_X, TIE_Z, TIE_YAW, COUNT }

class Member:
	var number := 0
	var body: Traveller
	var story := Market.new()
	var direction := Vector2.ZERO
	var running := false
	var training_paused := false
	var training_serial := 0
	var training_ttl := 0.
	var ttl := 0.0
	var interact := false
	var speaker := ""
	var food_offer := {}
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
	add_member(session.slot,room.look)
	room._refresh()
	room.orbit._frame(1.0)

func add_member(number: int, appearance: Dictionary) -> void:
	if members.has(number) or number < 0 or number >= Menu.CAPACITY:
		return
	var m := Member.new()
	m.number = number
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
	m.story.room_id = number
	room.lodge.place(m.body,m.story)
	_layers(m.body)
	m.body.actor.reset_physics_interpolation()

func remove_member(number: int) -> void:
	if not members.has(number) or number == session.slot:
		return
	room.training.depart(number)
	room.depths._repeat.erase(number)
	var body: Traveller = members[number].body
	body.ride.release(body)
	room.dining.depart(body)
	room.town.visitors.erase(body.actor)
	body.actor.collision_layer = 0
	body.queue_free()
	members.erase(number)

func _layers(body: Traveller) -> void:
	# Friends can pass each other in a narrow doorway. Furniture and walkers
	# are solid. Only outdoor bodies are visible to pedestrian avoidance.
	body.actor.collision_layer = body.Town.STREET_PLAYER if body.outside else 0
	body.actor.collision_mask = body.Town.STREET if body.outside else body.FURNITURE_LAYER | body.PERIMETER_LAYER | room.Lodging.LOCKS

func controls(number: int, axis: Vector2, run: bool, aim := Vector2.INF, paused := false, serial := 0) -> void:
	var m: Member = members[number]
	m.direction = axis
	m.running = run
	m.ttl = INPUT_TTL
	m.training_ttl = TRAINING_TTL
	# An older camera sample can arrive after a new reliable trigger edge.
	# In particular a closed menu must not cancel that newer cast.
	if aim.is_finite() and serial>=m.training_serial:
		m.training_paused = paused
		room.training.set_aim(number,aim)

func loaner(number:int,code:int,aim:Vector2,serial:int,pad:=false) -> void:
	var m:Member = members[number]
	if serial<=m.training_serial or not aim.is_finite():
		return
	m.training_serial = serial
	m.training_paused = code==room.training.Cmd.CLEAR
	m.training_ttl = TRAINING_TTL
	room.training.command(number,code,aim,pad)

func simulate(delta: float) -> void:
	room.town.visitors.clear()
	room.town.conversations.clear()
	for number in members:
		var m: Member = members[number]
		if m.interact:
			m.interact = false
			_interact(number,m)
	_advance_door(delta)
	for m: Member in members.values():
		_step(m,delta)
		m.body.ride.walk_with(m.body,delta)
		if m.speaker:
			room.town.conversations[m.speaker] = true
		if m.body.outside:
			room.town.visitors.append(m.body.actor)

func join_table(number: int) -> void:
	var m: Member = members[number]
	if not m.speaker and not session.trades.busy(number) and room.town.supper.invited(m.body):
		m.speaker = Market.After.TABLE
		m.body.actor.velocity = Vector3.ZERO
		session.cue(number,"talk",Market.After.TABLE)

func read_note(number: int) -> void:
	var m: Member = members[number]
	if m.speaker or not m.body.outside or m.body.occupied or m.body.ride.mounted or m.body.portal.opening or session.trades.busy(number):
		return
	if room.town.nearest_at(m.body.actor.position)=="guild":
		m.speaker = "guild"
		m.body.actor.velocity = Vector3.ZERO
		session.cue(number,"talk","guild")

func _interact(number: int, m: Member) -> void:
	var body := m.body
	if body.passage.crossing or not m.speaker.is_empty() or session.trades.busy(number) or room.desk.pending.has(number):
		return
	if body.occupied:
		if body.sit_amount == 1.0 and body.sitting:
			body._stand()
		return
	if room.depths.interact(number,body,m.story):
		return
	if room.living.safety.help(body,m.story):
		session.send_market(number,"")
		return
	var ride_note := body.ride.interact(body,m.story)
	if ride_note:
		if ride_note!=body.ride.MOUNTED:
			session.cue(number,"notice",ride_note)
		return
	if body.passage.in_reach(body):
		if room.lodge.needs_checkout(body,m.story):
			session.send_market(number,room.lodge.check_out(m.story))
			session.progress.request_save()
			if room.passage.opening:
				return
		# Two players pressing Open together must not cancel the same swing.
		if room.passage.opening and room.passage.amount < 1.0:
			body.face_door(_wall(body).z)
			session.cue(number,"door")
			return
		if room.passage.opening:
			for other: Member in members.values():
				if _at_sill(other.body):
					session.cue(number,"notice","Give everyone space to cross first")
					return
		room.passage.opening = not room.passage.opening
		if room.passage.opening:
			body.face_door(_wall(body).z)
			session.cue(number,"door")
		return
	var entry: String = room.public_entrance(body)
	if room.housing.use(number,body,m.story,entry):
		return
	if entry:
		if not body.portal.toggle(body,entry):
			session.cue(number,"notice","Step back to close the door")
		elif body==room and body.portal.opening:
			body.portal.look(room)
		return
	if body.shop_id==room.Shops.Stores.ID:
		room.desk.start(number)
		return
	if body.outside or body.in_tavern or body.shop_id: # Visiting on foot
		var who: String
		if body.shop_id:
			who = room.shops.target(body)
		elif body.outside:
			who = room.town.nearest_at(body.actor.position)
		else:
			who = room.tavern.target(body)
		if body.outside and who.is_empty():
			var item: String = room.forage.nearest(body)
			if not item.is_empty():
				inventory_action(number,"eat_here" if m.story.can_eat_here(item) else "gather",item,"")
				return
			if not body.nearest_chair():
				who = room.town.neighbour_at(body.actor.position)
		if who=="seat":
			who = ""
		if not who.is_empty():
			m.speaker = who
			body.actor.velocity = Vector3.ZERO
			var point: Vector3 = room.interaction_point(body,who)
			var toward: Vector3 = point-body.actor.position
			body.actor.rotation.y = atan2(toward.x,toward.z)
			if who==Market.Order.Tin.HOLLOW:
				session.cue(number,"life",JSON.stringify(room.dispatch.post_page(number,m.story)))
			elif room.town.kitchens.owns(who):
				var offer:Dictionary = room.town.kitchens.offer(m.food_offer,who,m.story,room.world_time)
				session.cue(number,"life",JSON.stringify(offer))
			elif room.living.owns(who):
				session.cue(number,"life",JSON.stringify(room.living.page(who,body,m.story)))
			elif who == Market.TOMA:
				m.story.toma.begin(room.world_time.day)
				session.cue(number,"toma_start",str(room.world_time.day))
			else:
				session.cue(number,"talk",who)
			return
	elif body.in_guild:
		var station: String = room.guild.target(body)
		if station in room.Guild.NAMES:
			m.speaker = station
			body.actor.velocity = Vector3.ZERO
			session.cue(number,"hall",station)
			return
		if station!="seat":
			return
	else:
		var furnishing: String = room.lodge.target(body,m.story)
		if furnishing in room.Lodging.DIALOGUES:
			m.speaker = furnishing
			body.actor.velocity = Vector3.ZERO
			if furnishing=="breakfast":
				room.town.kitchens.issue(m.food_offer,furnishing,room.world_time)
				session.cue(number,"breakfast",JSON.stringify(m.food_offer))
			else:
				session.cue(number,"lodge",furnishing)
			return
		if furnishing!=room.Lodging.SEAT:
			var result: String = room.lodge.use(body,m.story,furnishing)
			if result:
				_sound(number,furnishing)
				session.send_market(number,result)
				session.progress.request_save()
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

# Only instantaneous interactions need a cue. Door poses, furniture
# and wallets already arrive as part of the normal world updates.
func _sound(number: int, action: String) -> void:
	if not room.fx.ACTIONS.has(action):
		return
	if action in ["bell","service"]:
		for other in members:
			if room.lodge.same_space(members[number].body,members[other].body):
				session.cue(other,"sound",action)
	else:
		session.cue(number,"sound",action)

func answer(number: int, action: String) -> void:
	var m: Member = members[number]
	var who := m.speaker
	var kitchen = room.town.kitchens
	var food_reply := action.begins_with(kitchen.EAT_TICKET) or action.begins_with(kitchen.PACK_TICKET)
	# No expired offer can close another page or order from it.
	if food_reply and not kitchen.matches(m.food_offer,who,action):
		return
	if kitchen.owns(who):
		if action and not food_reply:
			return
		m.speaker = ""
		var receipt:String = room.town.kitchens.serve(m.food_offer,who,action,m.body,m.story,room.world_time)
		if receipt:
			session.send_market(number,receipt)
			session.progress.request_save()
		elif action:
			session.cue(number,"notice","The offer changed   ·   Check the counter again")
		return
	if who=="breakfast":
		if action in ["eat",room.Lodging.PACK_BREAD]:
			return
		if food_reply:
			action = "eat" if action==m.food_offer.eat else room.Lodging.PACK_BREAD
			if m.food_offer.day!=room.world_time.day:
				session.cue(number,"notice","It’s a new day. Check the table again.")
				action = ""
		m.food_offer.clear()
	m.speaker = ""
	if who in room.Lodging.DIALOGUES:
		if action.is_empty() or m.body.outside or m.body.in_guild or room.lodge.target(m.body,m.story)!=who:
			return
		var notice: String = room.lodge.answer(m.story,who,action)
		if notice:
			var sewing := action.begins_with(Market.Apron.SEW)
			_sound(number,"book" if sewing else ("stay" if action.begins_with(room.Lodging.BOOK) else action))
			if action==Market.Evening.SERVE or sewing:
				# A shared table, not a shared payment or bag.
				for other in members:
					if other!=number:
						members[other].story.evening.share(m.story.evening)
						members[other].story.apron.share(m.story.apron)
						session.send_market(other,"")
			session.send_market(number,notice)
			session.progress.request_save()
		return
	if action.is_empty() or who.is_empty():
		return
	if room.living.owns(who):
		var reply:String = room.living.answer(who,action,m.body,m.story)
		if reply:
			session.send_market(number,reply)
			session.progress.request_save()
		return
	if who in room.Guild.NAMES:
		if room.guild.target(m.body)!=who:
			return
	elif who==Market.After.TABLE:
		if not room.town.supper.invited(m.body):
			return
		m.story.after.context(room,m.body)
	elif m.body.shop_id:
		if room.shops.target(m.body)!=who:
			return
		if who in Market.Ties.PAIR:
			m.story.ties.context(room)
	elif m.body.in_tavern:
		if room.tavern.target(m.body)!=who:
			return
	elif who in Market.Ties.PAIR or who==Market.After.DRUM:
		if not m.body.outside or m.body.actor.position.distance_to(room.town.marker(who))>room.town.Neighbours.CONTACT_RANGE:
			return
		m.story.ties.context(room)
		m.story.after.context(room,m.body)
	elif not m.body.outside or room.town.nearest_at(m.body.actor.position,who)!=who:
		return
	if action.begins_with(Market.Order.Records.ACTION):
		room.dispatch.office(m.body,m.story,who,action,number)
		return
	if action.begins_with(Market.Order.Tin.PREFIX):
		room.dispatch.answer(m.body,m.story,who,action,number)
		return
	var before := m.story.coins
	# act() checks the latest options and balance again. Another friend may
	# have completed this very step while the conversation was open.
	var message := m.story.act(who,action)
	if message and action=="register" and who==Market.Order.DESK:
		m.story.order.book.admitted = room.world_time.day
	if message.is_empty():
		session.cue(number,"notice","The market changed. Talk again for the latest news.")
		return
	if action==Market.Evening.LIGHT or action in Market.After.CHAT:
		_sound(number,action)
	elif who in ["service","press","bouquet","anvil","loom","easel"]:
		_sound(number,who)
	if m.story.coins != before and action not in ["register","collect"]:
		message += "    "+Money.change(m.story.coins-before)
	session.progress.request_save()
	if who=="bess":
		session.send_market(number,message)
		return
	if who in Market.After.PAGES:
		var more := who==Market.After.TABLE and action=="route"
		session.send_market(number,"" if more else message)
		if more:
			m.speaker = who
			session.cue(number,"talk",who)
		return
	if who == Market.TOMA and action.begins_with("lunch_"):
		# Only the public notice and commissioned bags can affect other players.
		m.speaker = who
		if action in ["lunch_table","lunch_sketch"]:
			for other in members:
				if other != number:
					members[other].story.copy_town(m.story)
					session.send_market(other,"")
		session.send_market(number,"")
		session.cue(number,"toma_reply",m.story.toma.step)
		return
	for other in members:
		if other != number:
			members[other].story.copy_town(m.story)
		var personal := message if other==number and not Market.Ward.keep_talking(who,action) else ""
		var recipient: Market = members[other].story
		if recipient.order.pay(recipient):
			personal = "Mara’s order complete   ·   +%s   ·   Fresh tarts!"%Money.amount(Market.Order.REWARD)
		elif action=="apples" and recipient.order.active():
			personal = recipient.order.status()
		session.send_market(other,personal)
	if Market.Ward.keep_talking(who,action):
		m.speaker = who
		session.cue(number,"talk",who)

func inventory_action(number: int, kind: String, item: String, who: String) -> void:
	if room.desk.pending.has(number):
		# An inventory request can cross an issued counter slip in flight.
		# Acknowledge it even on refusal so Item Box doesn't stay busy.
		session.send_market(number,"Finish at the counter first.",true)
		return
	var m: Member = members[number]
	var body := m.body
	# Validate against this traveller's current position and wallet on the host.
	# In particular, an indoor player can share the coordinates of a street shop.
	if kind in room.Lodging.STORAGE_ACTIONS:
		var receipt := ""
		if m.speaker=="chest" and not session.trades.busy(number) and not body.passage.crossing:
			receipt = room.lodge.transfer(body,m.story,kind,item)
		if receipt:
			session.progress.request_save()
		session.send_market(number,receipt if receipt else "Use the luggage desk and check your stack space.",true)
		return
	if session.trades.busy(number) or body.passage.crossing or body.rest_left>0 or body.occupied or not m.speaker.is_empty():
		session.send_market(number,"Finish your current activity first.",true)
		return
	if kind in Market.Whistle.REQUESTS:
		var previous := body.ride.index
		var was: String = m.story.horse
		var receipt := Market.Whistle.request(body,m.story,kind,item)
		if was!=m.story.horse:
			session.progress.request_save()
		if previous!=body.ride.index:
			session.cue(number,"whistle","recall" if body.ride.index<0 else "call")
		session.send_market(number,receipt,true)
		return
	if kind in ["gather","eat_here"] and body.ride.mounted:
		session.send_market(number,"Dismount first.",true)
		return
	if kind=="expand":
		var confirmation: String = m.story.inventory_action(kind,item)
		if confirmation:
			session.progress.request_save()
		session.send_market(number,confirmation if confirmation else "Review your Item Box and balance.",true)
		return
	if kind not in ["buy","sell","equip","unequip","gather","eat","eat_here"] or not Goods.ITEMS.has(item):
		session.send_market(number,"That item is unavailable.",true)
		return
	if kind in ["buy","sell"]:
		var vendor: String = room.vendor_for(body)
		if who.is_empty() or vendor!=who:
			session.send_market(number,"Stand closer to the trader.",true)
			return
	if kind in ["gather","eat_here"]:
		if kind=="eat_here" and not m.story.can_eat_here(item):
			session.send_market(number,"Check your appetite and Item Box.",true)
			return
		# Don't start a cooldown if the bag can't accept another item.
		if kind=="gather" and not Goods.can_add(m.story,item):
			session.send_market(number,"Your Item Box is full. Store or use an item first.",true)
			return
		if not body.outside or item not in Goods.GATHERABLE or not room.forage.take(body,item):
			session.send_market(number,"There’s nothing to gather here right now.",true)
			return
	var previous := m.story.equipped
	var message := m.story.inventory_action(kind,item,who)
	if message.is_empty():
		session.send_market(number,"Check the item, price and space in your Item Box.",true)
		return
	if previous != m.story.equipped:
		session.send_worn(number)
	session.progress.request_save()
	session.send_market(number,message,true,item if kind in ["gather","eat_here"] else "")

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
	b.portal.step(b,delta)
	door.opening = room.passage.opening
	door.amount = room.passage.amount
	door.hold = maxf(0.0,door.hold-delta)
	m.ttl -= delta
	m.training_ttl -= delta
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
	elif not m.speaker.is_empty() or room.desk.pending.has(m.number):
		b.actor.velocity = Vector3.ZERO
	elif b.rest_left>0:
		room.lodge.step(b,delta)
	elif b.occupied:
		m.speed = b._seat_step(delta)
	else:
		var facing := b.actor.rotation.y
		var axis := m.direction if m.ttl > 0.0 else Vector2.ZERO
		m.speed = b.move_body(delta,Vector3(axis.x,0,axis.y),m.running and Market.Meals.can_run(m.story,b.ride.mounted))
		room.lodge.step(b,delta)
		m.turn = angle_difference(facing,b.actor.rotation.y)/(b.TURN_RATE*delta)
		if b.portal.crossed(b) and not b.ride.mounted:
			b.portal.arrive(room,b,m.story)
			m.speed = 0.0
			m.direction = Vector2.ZERO
			session.progress.request_save()
			return
		var gap := b.actor.position.z-Passage.OUTSIDE.z if b.outside else Passage.INSIDE.z-b.actor.position.z
		if not b.in_guild and not b.ride.mounted and is_zero_approx(b.actor.position.y) and door.opening and door.amount >= 1.0 and gap <= Passage.SILL and absf(b.actor.position.x)<Passage.JAMB:
			# Another guest can open the shared door. Only the owner can return a key.
			if room.lodge.needs_checkout(b,m.story):
				b.actor.position.z = Passage.INSIDE.z-Passage.SILL
				b.actor.velocity.z = minf(0.,b.actor.velocity.z)
			else:
				door.crossing = true
				door.shutter = 0.0
	if b.outside == room.outside or b.ride.index>=0:
		b.ride.pose(b,delta,m.speed,smoothstep(0,1,b.sit_amount),m.turn)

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
		m.body.visible = (session.hosting or m.received) and room.lodge.visible_to_guest(m.body) and not in_shot
		if m.body.visible and m.body.outside:
			pins[number] = m.body.actor.position
	room.hud.minimap.set_party(pins)
	if not room.hud.panel.visible and not room.desk.panel.is_open() and not session.menu.is_open() and not room.bag.is_open() and not room.atlas.visible:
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
			b.passage.shutter if b.passage.crossing else -1.0,b.passage.hold,b.actor.position.y,b.open_room,b.rest_left,
			m.story.room_id,float(m.story.room_key==Market.KeyState.RETURNED),float(b.in_guild),float(b.in_tavern),Market.Shops.IDS.find(b.shop_id),
			b.portal.code(),b.portal.swing,m.story.satiety,m.story.rest,m.story.hungry_seconds,b.ride.index,float(b.ride.mounted),
			b.ride.tied.x,b.ride.tied.z,b.ride.yaw]))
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
		m.position = Vector3(data[base+Field.X],data[base+Field.HEIGHT],data[base+Field.Z])
		b.open_room = int(data[base+Field.OPEN_ROOM])
		if b!=room:
			# Only the public key rack is replicated. Personal updates own our key.
			m.story.room_id = int(data[base+Field.ROOM_ID])
			m.story.room_key = Market.KeyState.RETURNED if data[base+Field.KEY_RETURNED] else Market.KeyState.CARRIED
		m.story.satiety = clampi(int(data[base+Field.FULLNESS]),0,Market.Meals.CAP)
		m.story.rest = clampi(int(data[base+Field.ENERGY]),0,Market.Meals.REST_CAP)
		m.story.hungry_seconds = clampi(int(data[base+Field.HUNGER]),0,Market.Meals.GRACE)
		var was_resting := b.rest_left>0
		b.rest_left = data[base+Field.REST]
		var rest_cut := was_resting != (b.rest_left>0)
		if rest_cut:
			room.lodge.pose(b)
		m.yaw = data[base+Field.YAW]
		m.speed = data[base+Field.SPEED]
		m.turn = data[base+Field.TURN]
		m.blend = data[base+Field.BLEND]
		var street := bool(data[base+Field.OUTSIDE])
		var hall := bool(data[base+Field.GUILD])
		var pub := bool(data[base+Field.TAVERN])
		var index := int(data[base+Field.SHOP])
		if index<0 or index>=Market.Shops.IDS.size():
			return
		var shop: String = Market.Shops.IDS[index]
		var cut := street != b.outside or hall != b.in_guild or pub != b.in_tavern or shop!=b.shop_id
		if shop!=b.shop_id:
			room.guild.place(b,m.story,shop!="",Vector3.INF,false,shop if shop else b.shop_id)
		elif pub!=b.in_tavern:
			room.guild.place(b,m.story,pub,Vector3.INF,true)
		elif hall!=b.in_guild:
			room.guild.place(b,m.story,hall)
		elif cut:
			_change_zone(b,street)
		b.portal.sync(room,b,int(data[base+Field.PUBLIC_DOOR]),data[base+Field.SWING])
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
		var ride_cut := b.ride.sync(b,int(data[base+Field.HORSE]),bool(data[base+Field.RIDING]),
			Vector3(data[base+Field.TIE_X],0,data[base+Field.TIE_Z]),data[base+Field.TIE_YAW],
			m.position,m.yaw,not m.received or cut)
		var visit:bool = street and b.actor.position.distance_to(m.position)>room.training.MAX_JUMP and room.training.Yard.contains(m.position)
		var rescue:bool = street and b.actor.position.distance_to(m.position)>room.training.MAX_JUMP and room.training.Sites.zone(m.position)!=room.training.Sites.NONE
		var here := Traveller.Cavern.at(b.actor.position)
		var next := Traveller.Cavern.at(m.position)
		var lift:bool = here!=next or (next>=0 and b.actor.position.distance_to(m.position)>room.training.MAX_JUMP)
		if not m.received or cut or rest_cut or ride_cut or visit or rescue or lift:
			b.actor.position = m.position
			b.actor.rotation.y = m.yaw
			b.sit_amount = m.blend
			b.actor.reset_physics_interpolation()
			m.received = true
			if lift and b==room:
				room.depths.change_of_floor()

func follow(delta: float) -> void:
	var t := 1.0-exp(-FOLLOW_RATE*delta)
	for m: Member in members.values():
		if not m.received:
			continue
		var b := m.body
		var before := b.actor.position
		b.actor.position = before.lerp(m.position,t)
		b.ride.smooth(b,delta)
		# A guest's smoothed height can stay a tiny positive value for
		# seconds after the host reaches the floor. Finish only that axis
		# within the lodge's tolerance so the stair cue ends on time.
		if b.outside and not b.occupied:
			# Restore the shared deck under the interpolated horizontal pose.
			b.actor.position.y = Traveller.Cavern.Y if Traveller.Cavern.at(m.position)>=0 else Traveller.Town.Layout.street_y(b.actor.position)
		elif m.position.y==0.0 and b.actor.position.y>0.0 and b.actor.position.y<=room.Lodging.FLOOR_EPS:
			b.actor.position.y = 0.0
		b.actor.velocity = (b.actor.position-before)/delta
		b.actor.rotation.y = lerp_angle(b.actor.rotation.y,m.yaw,t)
		b.sit_amount = lerpf(b.sit_amount,m.blend,t)
		if is_equal_approx(b.sit_amount,m.blend):
			b.sit_amount = m.blend
		var seated := smoothstep(0,1,b.sit_amount)
		if b.rest_left<=0:
			b.model.position.y = sin(seated*PI)*b.LIFT if not Settings.reduced_motion else 0.0
		if b.outside == room.outside or b.ride.index>=0:
			b.ride.pose(b,delta,m.speed,seated,m.turn)
