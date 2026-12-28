extends RefCounted
const Meals := preload("res://room_3d/meal_plan.gd")
const Waiter := preload("res://room_3d/waiter.gd")
const TAG := &"meal_table"
const ORDER := "meal"
const EARLY := 30*Meals.POINT
const REMINDER := 15*Meals.POINT
const HUNGRY := "Hungry   ·   Eat something to sprint again"
const TIRED := "Feeling tired   ·   Rest at home or at The Sleeping Stag"
const STARVING := "Starving   ·   Find fruit or eat from your Item Box in %d minutes"
const REVIVED := "You starved   ·   You woke at Lantern Hospital with all your belongings"
const SPRINT_SPEED := 4.8
const NEAR := 3.0
const WELCOME_TIME := 3.3
const VENUES := [Meals.LODGE,Meals.CAFE,Meals.TEA]
const ALL := VENUES + Meals.Branch.KITCHENS
var room
var staff := {}
var _working:Array[Waiter] = []
var packet_size := 0
var _old_mouse := Input.MOUSE_MODE_CAPTURED
var _offer := Vector2i.ZERO
var _level := 0
var _suggestion := false
var bar: Control
var fraction := 0.
const BAR_WIDTH := 92.
const DOT_RADIUS := 7.
const BAR_EXTENT := Vector2(BAR_WIDTH+DOT_RADIUS*2.,DOT_RADIUS*2.)+Vector2.ONE*2.
const LIFT := .48
const RIM := Color("231937")
const GOLD := Color("ffcc76")
const MINT := Color("8debd0")

func build(host) -> void:
	room = host
	bar = Control.new()
	bar.name = "LastBite"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.hide()
	room.hud.add_child(bar)
	bar.draw.connect(_draw)
	for venue in ALL:
		var server := Waiter.new()
		server.build(room,venue)
		staff[venue] = server
		if venue==Meals.TEA:
			room.town.tea_service = server
		if venue in VENUES:
			packet_size += server.packet_size()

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

# A quote belongs to this actual seating, on this kitchen's clock.
# Another order or standing up invalidates even a delayed reliable RPC.
func quote(chair: Node3D) -> Vector2i:
	var site: String = chair.get_meta(TAG)
	var server: Waiter = staff[site]
	return Vector2i(ALL.find(site),server.quotes[server.chairs.find(chair)])

func _present(body) -> void:
	var chair := seat(body)
	var eating := chair!=null and code(chair)>0
	body.model.dining = eating
	if not eating:
		body.model._elapsed_food = 0.
		if body==room and bar.visible:
			bar.hide()
		return
	var server: Waiter = staff[chair.get_meta(TAG)]
	var index := server.chairs.find(chair)
	var progress := server.fractions[index]
	body.model._elapsed_food = progress*Meals.EAT_SECONDS
	if body!=room:
		return
	var plate: Node3D = server.set_piece.settings[chair][Meals.IDS[server.codes[index]]]
	var point := plate.global_position+Vector3.UP*LIFT
	var eye: Camera3D = room.orbit.lens
	bar.visible = not eye.is_position_behind(point) and not room.hud.panel.visible
	if bar.visible:
		fraction = progress
		if server.site in Meals.Branch.KITCHENS:
			var anchor:Vector2 = room.hud.hearth.meal_marker(room,server.set_piece.staff,BAR_EXTENT)
			if not anchor.is_finite():
				bar.hide()
				return
			bar.position = anchor
		else:
			bar.position = eye.unproject_position(point).round()
		bar.queue_redraw()

func _draw() -> void:
	var half := Vector2.RIGHT*BAR_WIDTH*.5
	var tip := -half+half*2.*fraction
	bar.draw_line(-half,half,RIM,13.,true)
	bar.draw_line(-half,tip,GOLD,6.,true)
	for i in range(Meals.BITES+1):
		var point := -half+half*2.*i/Meals.BITES
		bar.draw_circle(point,DOT_RADIUS,RIM,true,-1,true)
		bar.draw_circle(point,3.,MINT if point.x<=tip.x else Color("796480"),true,-1,true)

func hint() -> String:
	var chair := seat(room)
	if not chair:
		return ""
	var progress := code(chair)
	if progress<0:
		return "Cancel "+Meals.FARE[Meals.IDS[-progress]].title.to_lower()+" by standing"
	if progress>0:
		return "Cancel meal by standing"
	if room.shop_id in Meals.Branch.KITCHENS and Meals.packed(room.world_time):
		return "Night parcels at the counter   ·   Tables from 06:00"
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
	_offer = quote(chair)
	if _offer.y==0:
		room.hud.notify("One moment while we set your place.")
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
	var accepted := _offer
	_offer = Vector2i.ZERO
	if id=="":
		return
	if room.party and room.party.active:
		room.party.dine(id,accepted)
	else:
		room.hud.notify(request(room,room.story,id,accepted))

func request(body, story, id: String, offer: Vector2i) -> String:
	var chair := seat(body)
	if chair and offer.y>0 and offer==quote(chair):
		if body.shop_id==Meals.TEA and not room.town.juno_inside:
			return "Table service has finished. No charge."
		var server: Waiter = staff[chair.get_meta(TAG)]
		if server.queue(body,story,id,room.world_time):
			if id=="bread":
				return "Your roll is on the way   ·   Included with your room"
			return "Order taken   ·   Pay when you finish"
	if id=="bread":
		return Meals.hours(story,room.world_time)
	return "Check your seat, balance and appetite."

func greet(server: Waiter) -> void:
	if server.site in Meals.Branch.KITCHENS and Meals.packed(room.world_time):
		return
	if server.focus and server.focus==seat(room) and not room.hud.panel.visible and not room.town.supper.invited(room):
		var host:String = Meals.HOSTS[server.site]
		var words:String = Meals.GREETING[server.site]
		if server.site in Meals.Branch.KITCHENS:
			words = host+"   ·   "+words
		room.hud.hearth.welcome(server.set_piece.staff,host,words,WELCOME_TIME)

# Evaluate the local player's authoritative fullness, including a low
# Continue or reconnect. A quest pin and the road caption stay untouched.
# Wait out any transaction notice. No route search runs in the frame loop.
func suggest() -> void:
	var value:int = room.story.satiety
	var band := 0
	if value>0 and value<=EARLY:
		band = 3 if value<=REMINDER else 2 if value<=Meals.LOW else 1
	if band!=_level:
		_suggestion = band>_level
		_level = band
	if not _suggestion or room.hud.toast.visible or not room.hud.visible or room.hud.panel.visible or room.bag.is_open() or room.atlas.visible or (room.party and room.party.menu.is_open()):
		return
	_suggestion = false
	room.hud.notify(suggestion())

func suggestion() -> String:
	var s = room.story
	var pad:bool = room.hints.using_pad
	for id in Meals.RESTORE:
		if s.bag.get(id,0)>0:
			var prefix := "Step away from the shop" if room.vendor_here() else "Low fullness"
			return "%s   ·   %s Item Box   ·   %s +%d%%"%[prefix,"Y" if pad else "I",s.Goods.ITEMS[id].name,Meals.RESTORE[id]]
	if room.depths.local()>=0:
		return "Low fullness   ·   Take the lift, then choose Food on the map"
	var controls := "View → R3" if pad else "M → F"
	var kitchens = room.town.kitchens
	if s.coins<kitchens.PRICE:
		return "Pick free fruit   ·   %s   Find food on the map"%controls
	var here:Vector2 = room.atlas.location(room)
	var nearest:String = kitchens.OAK
	var best := here.distance_squared_to(room.atlas.places["Sleeping Stag"])
	for city in kitchens.RECIPES:
		var distance := here.distance_squared_to(kitchens.pin(city))
		if distance<best:
			nearest = city
			best = distance
	return "%s   ·   1 Silver   ·   %s   Find food"%[kitchens.name_for(nearest),controls]

func _visit(body, story, delta: float, number: int) -> void:
	var before: int = story.satiety
	var was_fresh: bool = story.rest>Meals.TIRED
	var hungry := Meals.tick(story,delta,body.actor.velocity.length()>SPRINT_SPEED,body.ride.mounted)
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
	if chair:
		staff[chair.get_meta(TAG)].join(chair,body)

func solo(delta: float) -> void:
	_visit(room,room.story,delta,-1)
	_advance(delta)
	_present(room)

func host(delta: float, members: Dictionary) -> void:
	for number in members:
		var member = members[number]
		_visit(member.body,member.story,delta,number)
	_advance(delta)
	for member in members.values():
		_present(member.body)

# Activate physical service before checking a saved landing. On the host
# this includes remote diners even when their room has never been drawn.
func enter(body) -> void:
	if body.shop_id not in Meals.Branch.KITCHENS or (body!=room and room.town.party_guest):
		return
	var server:Waiter = staff[body.shop_id]
	if server not in _working:
		server.set_piece.lane.on_shift(true)
		_working.append(server)

func _occupied(site:String) -> bool:
	if room.shop_id==site:
		return true
	if room.town.party_active and not room.town.party_guest:
		var members:Dictionary = room.party.play.members
		for slot in members:
			if members[slot].body.shop_id==site:
				return true
	return false

func _close(index:int) -> void:
	var server := _working[index]
	server.speed = 0.
	server.set_piece.close_room()
	_working.remove_at(index)

func _advance(delta:float) -> void:
	for site in VENUES:
		staff[site].advance(delta,self)
	for i in range(_working.size()-1,-1,-1):
		var server := _working[i]
		if server.visits.is_empty() and server.state==Waiter.Phase.HOME and not _occupied(server.site):
			_close(i)
		else:
			# Visitors on foot can still see the last few steps and the turn
			# back to face the room after the last seated diner stands up.
			server.advance(delta,self)

func visit(site:String) -> void:
	if site not in Meals.Branch.KITCHENS:
		return
	var server:Waiter = staff[site]
	server.set_piece.furnish(room)
	if room.party and room.party.active and not room.party.hosting:
		server.begin_view()
		return
	for i in server.chairs.size():
		var dish:String = Meals.IDS[maxi(0,server.codes[i])]
		server.set_piece.show_plate(server.chairs[i],dish)
		if dish:
			server.set_piece.portion(server.chairs[i],dish,server.fractions[i])
	server.set_piece.pose(0.,server.speed,false,server.to_deliver)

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
		# Recovery leaves the interaction entirely, even from a price review.
		room._respond("",true)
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
	if ticket.get("body")!=body or not id or ticket.get("served")!=id or not is_equal_approx(ticket.elapsed,Meals.EAT_SECONDS):
		return false
	var reserved_day: int = ticket.reserved_day
	ticket.served = ""
	if room.party and room.party.active:
		for number in room.party.play.members:
			var member = room.party.play.members[number]
			if member.body==body:
				var receipt := Meals.serve(member.story,venue,id,room.world_time,reserved_day)
				if receipt:
					room.party.send_market(number,receipt)
					room.party.cue(number,"meal_done")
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
		finish_sound()
		room._save()
		return true
	room.hud.notify("Your order was cancelled. No charge.")
	return false

func finish_sound() -> void:
	room.fx.play("bell",1.35,.58)

func pack() -> PackedFloat32Array:
	var packet := PackedFloat32Array()
	for venue in VENUES:
		packet.append_array(staff[venue].pack())
	return packet

# Regional service is local to one room. Keep the capital frame fixed
# and append only the kitchen visible to this player. No remote crowds.
func for_viewer(capital:PackedFloat32Array,body) -> PackedFloat32Array:
	if body.shop_id not in Meals.Branch.KITCHENS:
		return capital
	var data := capital.duplicate()
	data.append(ALL.find(body.shop_id))
	data.append_array(staff[body.shop_id].pack())
	return data

func receive(data: PackedFloat32Array) -> void:
	if data.size()<packet_size:
		return
	var offset := 0
	for venue in VENUES:
		var server: Waiter = staff[venue]
		server.receive(data,offset,self)
		offset += server.packet_size()
	receive_kitchen(data,offset)

func receive_kitchen(data:PackedFloat32Array,offset:=0) -> void:
	if room.shop_id in Meals.Branch.KITCHENS:
		var local:Waiter = staff[room.shop_id]
		if data.size()==offset+1+local.packet_size() and int(data[offset])==ALL.find(room.shop_id):
			local.receive(data,offset+1,self)

func follow(delta: float) -> void:
	for m in room.party.play.members.values():
		_present(m.body)
	for site in VENUES:
		staff[site].follow(delta)
	for i in range(_working.size()-1,-1,-1):
		if _working[i].site==room.shop_id:
			_working[i].follow(delta)
		else:
			_close(i)
