extends RefCounted
const Meals := preload("res://room_3d/meal_plan.gd")
const Waiter := preload("res://room_3d/waiter.gd")
const TAG := &"meal_table"
const ORDER := "meal"
const HUNGRY := "Hungry   ·   Eat something to sprint again"
const TIRED := "Feeling tired   ·   Sleep in your room at The Sleeping Stag"
const STARVING := "Starving   ·   Find fruit or eat from your Item Box in %d minutes"
const REVIVED := "You starved   ·   You woke at Lantern Hospital with all your belongings"
const SPRINT_SPEED := 4.8
const NEAR := 3.0
const WELCOME_TIME := 3.3
const VENUES := [Meals.LODGE,Meals.CAFE,Meals.TEA]
var room
var staff := {}
var packet_size := 0
var _old_mouse := Input.MOUSE_MODE_CAPTURED

func build(host) -> void:
	room = host
	for venue in VENUES:
		var server := Waiter.new()
		server.build(room,venue)
		staff[venue] = server
		if venue==Meals.TEA:
			room.town.tea_service = server
		packet_size += Waiter.Field.COUNT+server.chairs.size()

func seat(body) -> Node3D:
	if body.outside or not body.occupied or body.sit_amount<1.0 or not body.sitting:
		return null
	if not body.occupied.has_meta(TAG):
		return null
	var venue: String = body.occupied.get_meta(TAG)
	if (venue!=Meals.LODGE and body.shop_id!=venue) or (venue==Meals.LODGE and (body.shop_id or body.in_guild or body.in_tavern)):
		return null
	return body.occupied

func code(chair: Node3D) -> int:
	var waiter: Waiter = staff[chair.get_meta(TAG)]
	return waiter.codes[waiter.chairs.find(chair)]

func hint() -> String:
	var chair := seat(room)
	if not chair:
		return ""
	var progress := code(chair)
	if progress<0:
		return "Cancel "+Meals.FARE[Meals.IDS[-progress]].title.to_lower()+" by standing"
	if progress>0:
		return ""
	if room.shop_id==Meals.TEA:
		if not room.town.juno_inside:
			return "Table service   ·   06–10, 12–14, 18–23:30"
		return "X   Order tea" if room.hints.using_pad else "F   Order tea"
	return "X   Order food" if room.hints.using_pad else "F   Order food"

func waiter_near() -> Node3D:
	var chair := seat(room)
	if not chair:
		return null
	var server: Waiter = staff[chair.get_meta(TAG)]
	var actor := server.set_piece.staff
	return actor if server.focus==chair and actor.global_position.distance_to(room.actor.position)<=NEAR else null

func menu() -> void:
	var chair := seat(room)
	if not chair or code(chair)!=0:
		return
	var site: String = chair.get_meta(TAG)
	if site==Meals.TEA and not room.town.juno_inside:
		room.hud.notify("Juno is on the terrace. Try the house pot at the counter.")
		return
	var hud = room.hud
	room.town.chatting = ORDER
	_old_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	room.hints.hide()
	room.fx.play("paper")
	hud.show_page("board",Meals.page(room.story,site,room.world_time))
	hud.nameplate.text = Meals.HOSTS[site]
	hud.role.text = Meals.NAMES[site]

func choose(id: String) -> void:
	room.town.chatting = ""
	room.hud.panel.hide()
	room.hints.show()
	Input.mouse_mode = _old_mouse
	if id=="":
		return
	if room.party and room.party.active:
		room.party.dine(id)
	else:
		room.hud.notify(request(room,room.story,id))

func request(body, story, id: String) -> String:
	var chair := seat(body)
	if chair:
		if body.shop_id==Meals.TEA and not room.town.juno_inside:
			return "Table service has finished. No charge."
		var server: Waiter = staff[chair.get_meta(TAG)]
		server.join(chair,body)
		if server.queue(body,story,id,room.world_time):
			if id=="bread":
				return "Your roll is on the way   ·   Included with your room"
			return "Order taken   ·   Pay when it arrives"
	if id=="bread":
		return Meals.hours(story,room.world_time)
	return "Check your seat, balance and appetite."

func greet(server: Waiter) -> void:
	if server.focus and server.focus==seat(room) and not room.hud.panel.visible and not room.town.supper.invited(room):
		room.hud.hearth.welcome(server.set_piece.staff,Meals.HOSTS[server.site],Meals.GREETING[server.site],WELCOME_TIME)

func _visit(body, story, delta: float, number: int) -> void:
	var before: int = story.satiety
	var was_fresh: bool = story.rest>Meals.TIRED
	var hungry := Meals.tick(story,delta,not body.ride.mounted and body.actor.velocity.length()>SPRINT_SPEED)
	Meals.rest_tick(story,delta,body.rest_left,room.Lodging.SLEEP_SECONDS)
	var message := ""
	if was_fresh and story.rest<=Meals.TIRED:
		message = TIRED
	if hungry:
		message = HUNGRY
	if before>0 and story.satiety==0:
		message = STARVING%(Meals.GRACE/60)
	if story.hungry_seconds>=Meals.GRACE and not body.passage.crossing:
		_recover(body,story,number)
		return
	if message:
		if body==room:
			room.hud.notify(message)
		else:
			room.party.cue(number,"notice",message)
	var chair := seat(body)
	body.model.dining = chair!=null and code(chair)>0
	if chair:
		staff[chair.get_meta(TAG)].join(chair,body)

func solo(delta: float) -> void:
	_visit(room,room.story,delta,-1)
	for server in staff.values():
		server.advance(delta,self)

func host(delta: float, members: Dictionary) -> void:
	for number in members:
		var member = members[number]
		_visit(member.body,member.story,delta,number)
	for server in staff.values():
		server.advance(delta,self)

func _recover(body, story, number: int) -> void:
	# Respawn is a normal saved location. No money transfers, deleted
	# characters, advances to the world clock or charges to other players.
	depart(body)
	if room.desk.pending.has(maxi(number,0)):
		room.desk.finish(maxi(number,0))
	if number>=0:
		var member = room.party.play.members[number]
		member.speaker = ""
		member.direction = Vector2.ZERO
		member.speed = 0.0
		member.interact = false
		room.party.trades.departed(number)
	body.occupied = null
	body.sitting = false
	body.sit_amount = 0.0
	body.model.dining = false
	body.rest_left = 0.0
	body.ride.release(body)
	room.lodge.pose(body)
	Meals.restore(story,Meals.RECOVERY)
	room.guild.place(body,story,true,Vector3.INF,false,"hospital")
	if number<0:
		recovery_notice()
		room._save()
	else:
		room.party.send_market(number,"")
		room.party.cue(number,"revive")
		room.party.progress.request_save()

func recovery_notice() -> void:
	if room.atlas.visible:
		room.atlas.close()
	if room.bag.is_open():
		room.bag.close()
	if room.hud.panel.visible:
		room._respond("")
	room.interact_queued = false
	room.hud.reveal()
	room.hud.notify(REVIVED)

func depart(body) -> void:
	for server in staff.values():
		for chair in server.visits.keys():
			if server.visits[chair].body==body:
				server.forget(chair)

func deliver(body, venue: String, id: String) -> bool:
	var chair := seat(body)
	if not chair or chair.get_meta(TAG)!=venue:
		return false
	var ticket: Dictionary = staff[venue].visits.get(chair,{})
	if ticket.get("body")!=body or ticket.get("order")!=id:
		return false
	var reserved_day: int = ticket.reserved_day
	if room.party and room.party.active:
		for number in room.party.play.members:
			var member = room.party.play.members[number]
			if member.body==body:
				var receipt := Meals.serve(member.story,venue,id,room.world_time,reserved_day)
				if receipt:
					room.party.send_market(number,receipt)
					room.party.progress.request_save()
				else:
					room.party.cue(number,"notice","Your order was cancelled. No charge.")
				return receipt!=""
		return false
	if body!=room:
		return false
	var receipt := Meals.serve(room.story,venue,id,room.world_time,reserved_day)
	if receipt:
		room._refresh()
		room.hud.notify(receipt)
		room._save()
		return true
	room.hud.notify("Your order was cancelled. No charge.")
	return false

func pack() -> PackedFloat32Array:
	var packet := PackedFloat32Array()
	for venue in VENUES:
		packet.append_array(staff[venue].pack())
	return packet

func receive(data: PackedFloat32Array) -> void:
	if data.size()!=packet_size:
		return
	var offset := 0
	for venue in VENUES:
		var server: Waiter = staff[venue]
		server.receive(data,offset,self)
		offset += Waiter.Field.COUNT+server.chairs.size()

func follow(delta: float) -> void:
	for m in room.party.play.members.values():
		var chair := seat(m.body)
		m.body.model.dining = chair!=null and code(chair)>0
	for server in staff.values():
		server.follow(delta)
