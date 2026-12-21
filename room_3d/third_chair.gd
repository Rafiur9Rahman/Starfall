extends RefCounted
## One late table for the entire party. Players choose whether to take part,
## even if they're already drinking tea when the others come in.
const After := preload("res://room_3d/after_hours.gd")
const Trip := preload("res://room_3d/social_walk.gd")
const Plan := preload("res://room_3d/shop_catalog.gd")
const Performer := preload("res://room_3d/drummer_astronomer.gd")
const START := 21.0
const END := 23.5
const DEPART := {"lyra":18.85,"zella":20.16}
const DOOR := Plan.TEA_DOOR+Vector3.FORWARD*1.36
const GROUP := 4
const FRAME := 4
const TABLE_FOCUS := .94
const VIEW_OFFSET := Vector3(3.92,3.53,3.96)
const TABLE_VIEW_SCALE := 1.10
const VIEW_SHIFT := .172
const FAR := 37.0
const ALONE := -1
const PERSONS := ["zella","lyra"]
const ROOM := "tea"
const INVITE := "tea_invitation"
var offered_seat: Node3D
var captured := false
const THANK_YOU := "Zella finds her rhythm   ·   Ask her about the new verse"
var game
var town
var chairs: Array
var models := {}
var trips := {}
var indoors := {}
var seats := PackedInt32Array([ALONE,ALONE])
var table := ALONE
var boot: Node3D

func build(room) -> void:
	game = room
	town = game.town
	var root: Node3D = room.shops.roots.tea
	chairs = room.shops.chairs.tea
	for who in PERSONS:
		var guest := Performer.new()
		guest.at_supper = true
		root.add_child(guest)
		guest.build(room.kit,who,town.locals.keys().find(who))
		guest.hide()
		models[who] = guest
	var k = room.kit
	boot = k.group(root,"Missing boot")
	k.ball(boot,Vector3(.058,.105,0),Vector3(.207,.108,.12),Color("6e3a34"))
	k.cyl(boot,Vector3(-.038,.19,0),.12,.142,.29,Color("9c5036"))
	k.cyl(boot,Vector3(-.038,.311,0),.146,.15,.07,k.GOLD)
	k.cyl(boot,Vector3(-.038,.35,0),.111,.111,.01,Color("51252c"))
	k.batch(boot)
	boot.hide()

func _inside(who: String, value: bool) -> void:
	if indoors.has(who)==value:
		return
	if value:
		indoors[who] = true
	else:
		indoors.erase(who)
	var walker = town.locals[who]
	walker.npc.visible = not value
	walker.npc.collision_layer = 0 if value else town.STREET
	walker.npc.velocity = Vector3.ZERO
	walker.npc.reset_physics_interpolation()
	walker.actor.performing = false

func _attend(who: String, dt: float, hour: float, wait: bool) -> void:
	var walker = town.locals[who]
	var npc: CharacterBody3D = walker.npc
	var due: bool = (hour>=DEPART[who] and hour<END) or wait
	if not due and who not in trips:
		_inside(who,false)
		return
	if town.engaged(who):
		return
	var at_door := DOOR+Vector3.RIGHT*(.69 if who=="zella" else -.69)
	var town_walk = town.bakery
	if due and not trips.has(who):
		var resume: Vector3 = town.homes.hand_over(who)
		if not resume.is_finite():
			return
		game.atlas.routes.build(town)
		trips[who] = Trip.new(walker,game.atlas.routes,at_door)
		trips[who].home = resume
	var trip: Trip = trips[who]
	if not due:
		if indoors.has(who) and town_walk._street_busy(at_door,.98):
			return
		_inside(who,false)
		if town.homes.shelter_after_supper(who,trip.home):
			trips.erase(who)
			return
		if not trip.returning:
			trip.returning = true
			trip.start(trip.home)
	elif indoors.has(who):
		return
	elif trip.returning:
		trip.returning = false
		trip.start(at_door)
	# When there is nobody in either neighbourhood a clock jump (joining
	# after closing, sleeping) can settle directly into the correct scene.
	if not (game._solo_running or town.party_active) and not town_walk._street_busy(npc.position,FAR) and not town_walk._street_busy(trip.target,FAR) and (not due or hour>=START):
		npc.position = trip.target
		npc.reset_physics_interpolation()
	if trip.arrived():
		if due:
			_inside(who,true)
		else:
			trips.erase(who)
			npc.velocity = Vector3.ZERO
		return
	if not trip.from_clock(town,dt):
		trip.advance(dt,false,trip.target)

func _arrange(new_seats: PackedInt32Array) -> void:
	if seats==new_seats:
		return
	for index in seats:
		if index>=0:
			chairs[index].set_meta(&"reserved",false)
			game.dining.staff.tea.set_piece.show_plate(chairs[index],"")
	seats = new_seats
	table = ALONE if seats[0]<0 else floori(float(seats[0])/GROUP)
	for i in PERSONS.size():
		var model: Performer = models[PERSONS[i]]
		model.visible = table!=ALONE
		if model.visible:
			var seat: Node3D = chairs[seats[i]]
			seat.set_meta(&"reserved",true)
			game.dining.staff.tea.set_piece.show_plate(seat,"mint" if i else "biscuits")
			model.transform = seat.transform
			model.position += model.basis.z*.06
	if table!=ALONE:
		boot.position = center()+Vector3(-.48,.012,1.18)
	else:
		boot.hide()

func center() -> Vector3:
	return Vector3(game.shops.tearoom.TABLE_X*(1 if table==1 else -1),0,game.shops.tearoom.TABLE_Z)

func _find_places() -> void:
	var taken := [game.occupied]
	if town.party_active:
		for m in game.party.play.members.values():
			taken.append(m.body.occupied)
	for group in [1,0]:
		var available := PackedInt32Array()
		for priority in [1,0,3,2]:
			var i: int = group*GROUP+priority
			if not chairs[i] in taken:
				available.append(i)
			if available.size()==2:
				_arrange(available)
				return

func update(dt: float) -> void:
	var hour: float = town.schedule.hour
	var wait: bool = town.engaged(After.TABLE)
	for who in PERSONS:
		_attend(who,dt,hour,wait)
	if (hour>=START and hour<END and indoors.size()==2) or wait:
		if table==ALONE:
			_find_places()
	elif table!=ALONE:
		_arrange(PackedInt32Array([ALONE,ALONE]))
	var drum: CharacterBody3D = town.locals.zella.npc
	# Time spent accompanying Zella back from the café is still a walk together.
	var here: bool = not town.homes.owns("zella") and not indoors.has("zella")
	if town.party_active:
		for number in game.party.play.members:
			var m = game.party.play.members[number]
			if m.story.after.follow(m.body,drum,here,dt):
				game.party.send_market(number,THANK_YOU)
				game.party.progress.request_save()
	elif game._solo_running and game.story.after.follow(game,drum,here,dt):
		game.hud.notify(THANK_YOU)
		game._save()

func ask_first(body) -> bool:
	if table==ALONE or body.shop_id!=ROOM or body.occupied or game.shops.target(body)!="seat":
		return false
	var index := chairs.find(body.nearest_chair())
	return index>=0 and floori(float(index)/GROUP)==table and index not in seats

func offer() -> void:
	offered_seat = game.nearest_chair()
	game.actor.velocity = Vector3.ZERO
	town.chatting = INVITE
	captured = Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.hints.hide()
	game.hud.show_page("board",{line="We're trying to settle a debate. Can you see a shooting star through a teapot?",
		options=[["join","Mind if I join you?"]],cancel="Give them space"})
	game.hud.nameplate.text = "Zella"
	game.hud.role.text = "Tide & Tea"

func accept(choice: String) -> void:
	town.chatting = ""
	game.hud.panel.hide()
	game.hints.show()
	if captured and game.get_window().has_focus():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if choice=="join":
		if ask_first(game) and offered_seat==game.nearest_chair():
			# Both modes use the usual seat request. The host still checks
			# the physical chair and any competing players before seating.
			game.interact_queued = true
			game.hud.hearth.welcome(models.zella,"Zella","Of course. I'll move my things. Mind the boot!",3.2)
		else:
			game.hud.notify("That place is taken. Try another chair.")
	offered_seat = null

func invited(body) -> bool:
	if table==ALONE or body.shop_id!=ROOM or not body.occupied or not body.sitting or body.sit_amount<1.0:
		return false
	var index := chairs.find(body.occupied)
	return index>=0 and floori(float(index)/GROUP)==table and index not in seats

func pack() -> PackedFloat32Array:
	return PackedFloat32Array([float(indoors.has("zella")),float(indoors.has("lyra")),seats[0],seats[1]])

func receive(data: PackedFloat32Array, base: int) -> void:
	for i in PERSONS.size():
		_inside(PERSONS[i],data[base+i]>.5)
	var a := int(data[base+2])
	var b := int(data[base+3])
	if a==ALONE and b==ALONE or (a>=0 and b>=0 and a<chairs.size() and b<chairs.size() and a!=b):
		_arrange(PackedInt32Array([a,b]))

func present(dt: float) -> void:
	if table==ALONE:
		return
	var chat: bool = town.chatting==After.TABLE
	var speaker: String = game.story.after.speaker()
	boot.visible = not game.story.after.supper
	for who in PERSONS:
		var model: Performer = models[who]
		model.cafe_pose(dt,chat and who==speaker)
	if not chat:
		return
	var lens: Camera3D = game.orbit.lens
	var focus: Vector3 = Plan.ORIGINS.tea+center()+Vector3.UP*TABLE_FOCUS
	# Leave space alongside the whole group for the current speaker's
	# words. This angle stays fixed as the conversation changes hands.
	var side := 1. if table==1 else -1.
	var boom := VIEW_OFFSET*Vector3(-side,1,1)*TABLE_VIEW_SCALE
	var view := lens.get_viewport().get_visible_rect().size
	var span := 2.*boom.length()*tan(deg_to_rad(lens.fov)*.5)*view.aspect()
	lens.position = focus+boom
	lens.look_at(focus)
	lens.position += lens.basis.x*span*VIEW_SHIFT*side
	for wall in game.lodge.house.walls:
		wall.visible = wall.to_local(lens.position).z>game.orbit.CUT_DISTANCE
