extends RefCounted
const Meals := preload("res://room_3d/meal_plan.gd")
const Waiter := preload("res://room_3d/waiter.gd")
const TAG := &"meal_table"
const ORDER := "meal"
const HUNGRY := "Feeling hungry   ·   Eat from your bag or have breakfast at the lodge"
const NEAR := 3.0
const WELCOME_TIME := 3.3
const BOTH := [Meals.LODGE,Meals.CAFE]
var room
var staff := {}
var packet_size := 0
var _old_mouse := Input.MOUSE_MODE_CAPTURED

func build(host) -> void:
	room = host
	for venue in BOTH:
		var server := Waiter.new()
		server.build(room,venue)
		staff[venue] = server
		packet_size += Waiter.Field.COUNT+server.chairs.size()

func seat(body) -> Node3D:
	if body.outside or not body.occupied or body.sit_amount<1.0 or not body.sitting:
		return null
	if not body.occupied.has_meta(TAG):
		return null
	var venue: String = body.occupied.get_meta(TAG)
	if (venue==Meals.CAFE and body.shop_id!=Meals.CAFE) or (venue==Meals.LODGE and (body.shop_id or body.in_guild or body.in_tavern)):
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
	var hud = room.hud
	room.town.chatting = ORDER
	_old_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	room.hints.hide()
	room.fx.play("paper")
	hud.show_page("board",Meals.page(room.story,site))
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
		var server: Waiter = staff[chair.get_meta(TAG)]
		server.join(chair,body)
		if server.queue(body,story,id):
			return "Order taken   ·   Pay when it arrives"
	return "Check your seat, Coin and fullness."

func greet(server: Waiter) -> void:
	if server.focus and server.focus==seat(room) and not room.hud.panel.visible:
		room.hud.hearth.welcome(server.set_piece.staff,Meals.HOSTS[server.site],Meals.GREETING[server.site],WELCOME_TIME)

func _visit(body, story, delta: float) -> void:
	if Meals.tick(story,delta,body.actor.velocity.length()>4.8) and body==room:
		room.hud.notify(HUNGRY)
	var chair := seat(body)
	body.model.dining = chair!=null and code(chair)>0
	if chair:
		staff[chair.get_meta(TAG)].join(chair,body)

func solo(delta: float) -> void:
	_visit(room,room.story,delta)
	for server in staff.values():
		server.advance(delta,self)

func host(delta: float, members: Dictionary) -> void:
	for number in members:
		var member = members[number]
		var before: int = member.story.satiety
		_visit(member.body,member.story,delta)
		if before>Meals.LOW and member.story.satiety<=Meals.LOW and member.body!=room:
			room.party.cue(number,"notice",HUNGRY)
	for server in staff.values():
		server.advance(delta,self)

func depart(body) -> void:
	for server in staff.values():
		for chair in server.visits.keys():
			if server.visits[chair].body==body:
				server.forget(chair)

func deliver(body, venue: String, id: String) -> bool:
	var chair := seat(body)
	if not chair or chair.get_meta(TAG)!=venue:
		return false
	if room.party and room.party.active:
		for number in room.party.play.members:
			var member = room.party.play.members[number]
			if member.body==body:
				var receipt := Meals.serve(member.story,venue,id)
				if receipt:
					room.party.send_market(number,receipt)
					room.party.progress.request_save()
				else:
					room.party.cue(number,"notice","Your order was cancelled. No charge.")
				return receipt!=""
		return false
	if body!=room:
		return false
	var receipt := Meals.serve(room.story,venue,id)
	if receipt:
		room._refresh()
		room.hud.notify(receipt)
		room._save()
		return true
	room.hud.notify("Your order was cancelled. No charge.")
	return false

func pack() -> PackedFloat32Array:
	var packet := PackedFloat32Array()
	for venue in BOTH:
		packet.append_array(staff[venue].pack())
	return packet

func receive(data: PackedFloat32Array) -> void:
	if data.size()!=packet_size:
		return
	var offset := 0
	for venue in BOTH:
		var server: Waiter = staff[venue]
		server.receive(data,offset,self)
		offset += Waiter.Field.COUNT+server.chairs.size()

func follow(delta: float) -> void:
	for m in room.party.play.members.values():
		var chair := seat(m.body)
		m.body.model.dining = chair!=null and code(chair)>0
	for server in staff.values():
		server.follow(delta)
