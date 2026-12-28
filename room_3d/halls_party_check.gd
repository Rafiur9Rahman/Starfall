extends "living_party_check.gd"
## Four independent games, one host. Move the fixtures between landmarks
## and up to the furniture. Use the real portal, seats, RPCs and menus.
const Food := preload("res://room_3d/travel_kitchens.gd")
const Meals := Food.Meals
const Sites := Meals.Branch
const Waiter := preload("res://room_3d/waiter.gd")
const LIGHT := "light_kitchen"
const DEST := {"host":"star_pier","guest":"shift_kitchen","late":"reading_hall","fourth":"mill_bakery"}
const NIGHT := {"host":"cap_terrace","guest":"beacon_inn","late":"sail_hall","fourth":"arch_kitchen"}
const HATCH := Vector3(1.41,0.,1.41)
const SWAP := ["host","fourth","guest","late"]
const HUNGER := 19*Meals.POINT
const LUNCH := 12.*H
const SITTING := 1.27
const APPROACH := 1.67
const RETURN := Vector3(0.,0.,5.92)
const COST := Food.PRICE
const ORDER_TIME := 85.
const PORTAL_TIME := 26.
const SETTLE := .36
var ticket := Vector2i.ZERO

func _sessions() -> void:
	room.set_camera_assist(true,false)
	if scene_id:
		# The first packet can snap a returning guest from the invisible
		# hatch pose to a server who is already walking. Query the physics
		# space after that transform has had one complete physics step.
		await get_tree().physics_frame
		await get_tree().physics_frame
		var staff:Node3D = room.dining.staff[LIGHT].set_piece.staff
		verify(staff.is_visible_in_tree() and not room._free(staff.global_position),
				"one solid Lighthouse server on restore")
		if not failed:
			print("HALLS first view ",_awake()," solid after the first physics step")
	match scene_id:
		"": await _together()
		"rejoin":
			await _ready_at(LIGHT)
			await until(func():return room.dining.code(_chair(LIGHT,3))==0,"old place cleared")
			_signal("back-in-room")
		"regional": await _apart()

func _verify_owner() -> void:
	var slots := FIRST_PARTY if scene_id=="rejoin" else SWAP
	verify(party.slot==slots.find(role) and not room.story.arrival and not room.occupied,
			"restored without solo bonuses or a reserved seat")
	verify(room.story.coins==_balance() and room.story.bag.is_empty() and not room.story.order.member,
			"private balance after return")
	verify(not room.outside and room.shop_id==LIGHT and room._free(room.actor.position),
			"safe landing inside Lighthouse Kitchen")
	var footnote := RoadBook.margin(RoadBook.Leaf.PASS,party.menu.road_reader.call())
	verify(("promised to meet Tess" in footnote) if role=="late" else footnote.is_empty(),
			"only the reader keeps a promise after changing slots")
	var blocker:CharacterBody3D = room.dining.staff[LIGHT].set_piece.lane.blocker
	verify(room.dining.staff[LIGHT].set_piece.staff.is_visible_in_tree(),
			"the first reliable view includes the server")
	verify(blocker.collision_layer==room.FURNITURE_LAYER and blocker.collision_mask!=0 and _awake()==1,
			"only this kitchen is active on the first frame")
	print("HALLS slot ",party.slot+1," on ",scene_id," · ",room.story.coins," Copper")

func _balance() -> int:
	return START if role=="fourth" else START-COST

func _ready_at(site:String) -> void:
	await until(func():return room.shop_id==site and not room.outside and not room.occupied and room.dining.staff[site].set_piece.furnished,"a local kitchen at "+site,PORTAL_TIME)

func _cross(id:String,entering:bool) -> void:
	if entering:
		await until(func():return room.outside and room.town.nearest()==id,"on the mat at "+id,PORTAL_TIME)
	else:
		var door := Sites.origin(id)+RETURN
		await until(func():return room.shop_id==id and room.actor.position.distance_to(door)<NEAR,
				"by the exit at "+id,PORTAL_TIME)
	await press()
	await until(func():return room.portal.id==id and room.portal.swing==1. and room.portal.opening,
			"open the door by hand · "+id)
	verify(room.outside==entering and room.occupied==null,"opening the door does not cross it")
	Input.action_press(&"move_up")
	await until(func():return room.outside!=entering,"walk across "+id,PORTAL_TIME)
	# On the split legs the host and guests face both kinds of door.
	# Keep sending movement until the host has walked us off the mat.
	var stride := not entering and id!=LIGHT
	var start := BridgePlan.base(Sites.step(id))
	var outward := Sites.facing(id).y
	if stride:
		await until(func():return (room.actor.position.z-start.z)*outward>.83,
				"one continuous stride out of "+id,PORTAL_TIME)
	Input.action_release(&"move_up")
	await get_tree().create_timer(SETTLE).timeout
	verify(room.shop_id==(id if entering else "") and not room.portal.opening,"arrive on the other side")
	if not entering:
		verify(room.actor.position.distance_to(start)<3.,"exit into the right town · "+id)
		if stride:
			var travel:Vector3 = room.actor.position-start
			verify(travel.z*outward>.82 and absf(travel.x)<.17 and room.exit_input.is_zero_approx(),
					"held input and release outside "+id)
			print("HALLS stride ",role," ",id," ",travel)

func _chair(id:String,index:int) -> Node3D:
	return room.dining.staff[id].chairs[index]

func _position(number:int,id:String,index:int) -> void:
	var seat := _chair(id,index)
	place(number,seat.global_position+Vector3.BACK*SITTING)
	verify(members[number].body.nearest_chair()==seat,"a clear approach to seat "+str(index))

func _sit(id:String,index:int) -> void:
	var chair := _chair(id,index)
	await until(func():return room.nearest_chair()==chair and not room.occupied,"in front of chair "+str(index))
	await pad(JOY_BUTTON_A)
	await until(func():return room.sit_amount==1. and room.occupied==chair and room.dining.quote(chair).y>0,
			"sit at "+id+" seat "+str(index))
	verify(room.dining.code(chair)==0 and not room.model.dining,"start without a plate")

func _order(id:String) -> void:
	var chair:Node3D = room.occupied
	ticket = room.dining.quote(chair)
	await pad(JOY_BUTTON_X)
	await until(func():return room.hud.panel.visible and room.town.chatting=="meal","menu from the seat")
	verify(Food.fare(Sites.town(id),false).title in room.hud.choices[0].text,"the local recipe")
	await pad(JOY_BUTTON_A)
	await until(func():return room.dining.code(chair)<0 and room.dining.quote(chair).y==0,
			"one order in the kitchen")
	party.dine(Meals.MENU[id][0],ticket)
	print("HALLS queued ",id," ",Meals.MENU[id][0]," · ",room.story.coins)

func _eat(id:String,balance:int,interrupt:=false) -> void:
	var chair:Node3D = room.occupied
	var server:Waiter = room.dining.staff[id]
	var dish:String = Meals.MENU[id][0]
	await until(func():return server.focus==chair and server.to_deliver==dish and server.set_piece.tray.visible,
			"the server brings the right dish",ORDER_TIME)
	await until(func():return room.model.dining and room.dining.code(chair)>0 and server.set_piece.settings[chair][dish].visible,"a bite from the right plate",ORDER_TIME)
	verify(room.story.coins==balance and room.story.satiety<=HUNGER,"no charge on the first bite")
	if interrupt:
		print("HALLS left during chowder, still unpaid")
		party.leave()
		return
	await until(func():return room.story.coins==balance-COST and room.dining.code(chair)==0 and room.dining.quote(chair).y>0,"paid at the last bite")
	party.dine(dish,ticket)
	await until(func():return "Check your seat" in room.hud.toast.text,"decline the previous bill")
	verify(room.sitting and room.occupied==chair and not room.model.dining and
			not server.set_piece.settings[chair][dish].visible and room.story.satiety>Meals.LOW and
			room.story.bag.is_empty(),"finished once and stayed seated")
	print("HALLS finished ",dish," still seated · ",room.story.coins)

func _together() -> void:
	if role=="host":
		await until(func():return marker("lighthouse"),"admission",GROUP_WAIT)
		verify_roster()
		_time(LUNCH)
		# A previous promise in this traveller's margin. Check it again
		# after the host reopens and the traveller moves from P3 to P4.
		var previous:Dictionary = members[FIRST_PARTY.find("late")].story.memories.mark(Plan.WEAVER,sky.day)
		previous.named = true
		previous.promise = 1
		for number in 4:
			members[number].story.satiety = HUNGER
			_point(number,Sites.step(LIGHT))
			party.send_market(number,"")
		_signal("by-the-light")
	else:
		await until(func():return marker("by-the-light"),"group by the door",GROUP_WAIT)
	await _cross(LIGHT,true)
	_signal(role+"-inside")
	if role=="host":
		await until(func():return _all("inside"),"four arrivals",PORTAL_TIME)
		for number in 4:
			_position(number,LIGHT,0 if number==1 else number)
		_signal("at-table")
	else:
		await until(func():return marker("at-table"),"gather by the table")
	if role=="guest":
		await until(func():return marker("claimed") and room.nearest_chair()==_chair(LIGHT,0),
				"arrive at the host's seat")
		await press()
		await until(func():return "using this seat" in room.hud.toast.text,"host refuses second occupant")
		verify(not room.occupied,"no second body sat")
		_signal("another-place")
	await _sit(LIGHT,party.slot)
	_signal(role+"-seated")
	if role=="host":
		_signal("claimed")
		await until(func():return marker("another-place"),"seat conflict")
		_position(1,LIGHT,1)
		await until(func():return _all("seated"),"four ready at once")
		verify(room.dining.staff[LIGHT].visits.size()==4,"one room, four customers")
		_signal("supper")
	else:
		await until(func():return marker("supper"),"four at table",PORTAL_TIME)
	if role!="fourth":
		await until(func():return marker("first-ticket"),"first order on its way")
	await _order(LIGHT)
	if role=="fourth":
		_signal("first-ticket")
		await _eat(LIGHT,START,true)
		return
	if role=="host":
		await until(func():return room.dining.staff[LIGHT].arrivals==4,"four orders, no duplicate")
		await until(func():return not members.has(3),"vacate during the first bite",ORDER_TIME)
		var seat := _chair(LIGHT,3)
		verify(room.dining.code(seat)==0 and room.dining.quote(seat).y==0 and
				not room.dining.staff[LIGHT].visits.has(seat),"clear the abandoned place")
		_signal("vacant")
	await _eat(LIGHT,START)
	if role!="host":
		_signal(role+"-paid")
		return
	await until(func():return marker("guest-paid") and marker("late-paid") and marker("back-in-room"),
			"three receipts, fourth reconnected",RALLY)
	for i in 4:
		var m = members[i]
		verify(m.body.sitting==(i!=3) and m.story.coins==START-(COST if i!=3 else 0) and m.story.bag.is_empty(),
				"private final charge "+str(i))
	verify(room.dining.staff[LIGHT].arrivals==4,"replays never created an order")
	print("HALLS three paid meals, live reconnect, everyone in Tideglass")
	party.leave()

func _apart() -> void:
	var id:String = DEST[role]
	if role=="host":
		await until(func():return marker("regional"),"travellers return",GROUP_WAIT)
		for i in 4:
			place(i,Sites.origin(LIGHT)+RETURN)
		_signal("leave-light")
	else:
		await until(func():return marker("leave-light"),"back at the entrance",GROUP_WAIT)
	await _cross(LIGHT,false)
	_signal(role+"-outside")
	if role=="host":
		await until(func():return _all("outside"),"friends made it out")
		_time(maxf(sky.elapsed_seconds(),LUNCH+H))
		for number in 4:
			members[number].story.satiety = HUNGER
			_point(number,Sites.step(DEST[SWAP[number]]))
			party.send_market(number,"")
		_signal("divided")
	else:
		await until(func():return marker("divided"),"meet again in four towns")
	await _cross(id,true)
	_signal(role+"-there")
	if role=="host":
		await until(func():return _all("there"),"split party")
		for number in 4:
			var site:String = DEST[SWAP[number]]
			if site in Sites.HALLS:
				place(number,Sites.origin(site)+Sites.desk(site)+Sites.beside(site,"Registrar",Vector3.BACK*APPROACH))
			else:
				_position(number,site,0)
				verify(room.dining.staff[site].set_piece.furnished==(number==0),
						"host has no remote dining scenery for "+site)
		verify(_awake()==3,"host covers all three kitchens, including both remote diners")
		_signal("dinner")
	else:
		await until(func():return marker("dinner"),"local seats and desk")
	if role!="host":
		verify(_awake()==(0 if role=="late" else 1),"only the local server is solid on a guest")
	if role=="late":
		await _register_at(id)
		await _read_at(id)
	else:
		await _sit(id,0)
		if role=="host":
			await _offer_chair()
		await _order(id)
		await _eat(id,_balance())
		if role=="host":
			var reader = members[SWAP.find("late")]
			verify(reader.body.occupied==_reading_chair() and not reader.speaker and reader.story.order.member,
				"the reader keeps a seat and no conversation while lunch is served")
			_signal("finish-page")
		await press()
		await until(func():return not room.occupied,"get up by choice")
	_signal(role+"-settled")
	if role=="host":
		await until(func():return _all("settled"),"everyone finished",ORDER_TIME)
		for i in 4:
			var shop:String = DEST[SWAP[i]]
			var m = members[i]
			verify(m.story.order.member==(shop in Sites.HALLS) and not m.speaker and not m.body.occupied,
					"individual membership and no stranded interaction")
			place(i,Sites.origin(shop)+RETURN)
		_signal("depart")
	else:
		await until(func():return marker("depart"),"host ready for closing",ORDER_TIME)
	await _cross(id,false)
	_signal(role+"-done")
	if role=="host":
		await until(func():return _all("done"),"safe exit for all")
		print("HALLS three kitchens and the reading hall settled, four landing points")
	await _second_visit()
	await _four_roads()
	await _shelter()

func _awake() -> int:
	var count := 0
	for site:String in Sites.KITCHENS:
		var node:CharacterBody3D = room.dining.staff[site].set_piece.lane.blocker
		if node.collision_mask and node.collision_layer:
			count += 1
	return count

# Return after the last observer left this kitchen. No service packets
# for it went to this guest during the interval in the street.
func _second_visit() -> void:
	var site:String = DEST.guest
	var server:Waiter = room.dining.staff[site]
	if role=="host":
		var number := SWAP.find("guest")
		await until(func():return server.state==Waiter.Phase.HOME and server.visits.is_empty(),
				"server returns after the last diner",PORTAL_TIME)
		await get_tree().create_timer(SETTLE*3.).timeout
		await until(func():return _awake()==0,"release all three after the return journeys",PORTAL_TIME)
		_point(number,Sites.step(site))
		_signal("return-to-forge")
		await until(func():return marker("kitchen-again"),"back through the latch",ORDER_TIME)
		verify(_awake()==1 and not server.set_piece.furnished and members[number].body.shop_id==site,
			"no remote preparation or host actor duplication on revisit")
		place(number,Sites.origin(site)+RETURN)
		_signal("forge-exit")
		await until(func():return marker("forge-out"),"revisit complete",ORDER_TIME)
		_signal("next-shelter")
	elif role=="guest":
		await until(func():return marker("return-to-forge"),"away from the server",ORDER_TIME)
		verify(_awake()==0,"no stale server on the guest after leaving")
		var balance:int = room.story.coins
		await _cross(site,true)
		var seat := _chair(site,0)
		var tray:Node3D = server.set_piece.settings[seat][Meals.MENU[site][0]]
		await until(func():return server.set_piece.staff.is_visible_in_tree(),"fresh service view")
		verify(is_zero_approx(server.speed) and is_zero_approx(angle_difference(server.set_piece.staff.rotation.y,Sites.angle(site,"Bar"))) and
			server.set_piece.staff.position.distance_to(server.set_piece.home)<NEAR and
			not tray.visible and not server.set_piece.tray.visible and server.focus==null and
			room.dining.code(seat)==0 and room.dining.quote(seat).y==0 and room.story.coins==balance,
			"empty table, no bill and one server at the hatch")
		print("HALLS revisited Forge Kitchen with a clean table at ",balance," Copper")
		_signal("kitchen-again")
		await until(func():return marker("forge-exit"),"return by door")
		await _cross(site,false)
		_signal("forge-out")
	else:
		await until(func():return marker("next-shelter"),"after the Forge revisit",RALLY)

func _register_at(id:String) -> void:
	var desk = room.hud.papers.desk
	await until(func():return room.shops.target(room)==room.shops.branches.office(id),"regional registrar")
	await pad(JOY_BUTTON_A)
	await until(func():return desk.active and desk.city==Sites.town(id),"Crownmere desk")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	await until(func():return room.story.order.member and not room.hud.panel.visible,"real registration")
	verify(room.story.coins==_balance()-StartStory.Order.FEE,"one membership fee")
	print("HALLS Crownmere registrar issued one card")

func _reading_chair() -> Node3D:
	return room.shops.chairs[DEST.late].front()

func _offer_chair() -> void:
	var slot := SWAP.find("late")
	await until(func():return marker("has-card") and members[slot].story.order.member and not members[slot].speaker,
			"the new member left the desk",ORDER_TIME)
	var chair := _reading_chair()
	place(slot,chair.global_position+chair.global_basis.x*SITTING)
	_signal("at-chart")
	await until(func():return marker("reading"),"road book open while the host dines",ORDER_TIME)

func _read_at(id:String) -> void:
	_signal("has-card")
	var chair := _reading_chair()
	await until(func():return marker("at-chart") and room.nearest_chair()==chair,"at the reading bench",ORDER_TIME)
	await press()
	await until(func():return room._can_read_here() and room.occupied==chair,"visitor sits at the chart")
	var before:String = room.atlas.routes.label
	await pad(JOY_BUTTON_X)
	var menu = party.menu
	await until(func():return menu.is_open() and menu._page==menu.Page.ROADS,"read on a guest")
	var promise := false
	for row in menu._column.get_children():
		if row is Label and "promised to meet Tess" in row.text:
			promise = row.is_visible_in_tree()
	verify(room.shop_id==id and promise and menu._road_page==RoadBook.Leaf.PASS,
			"the book opens at Tess and the visitor's private promise")
	print("HALLS reading Tess’s page in Crownmere after the slot change")
	_signal("reading")
	var clock := sky.elapsed_seconds()
	await until(func():return marker("finish-page"),"lunch finishes while the guest reads",ORDER_TIME)
	verify(sky.elapsed_seconds()>clock and room.occupied==chair,"an open book never stops a hosted shift")
	await pad(JOY_BUTTON_B)
	await until(func():return not menu.is_open(),"back to the chair")
	verify(room.occupied==chair and room.atlas.routes.label==before and room.story.coins==_balance()-StartStory.Order.FEE,
		"no charge, new mark or desk request for reading")
	await press()
	await until(func():return not room.occupied,"stand after reading")

# The host places each player at a different point in the road survey.
# From that point to the lookout, every step uses the normal input and
# ENet path. Each client turns its own camera at bends in the centre line.
const Posts := preload("res://room_3d/watch_plan.gd")
const SENTRIES := {"host":"Pier Orchard","guest":"Foxglove Bend","late":"Snowcap","fourth":"Quartz Ridge"}
const ROAD_RUN := 322.
const DRILL_MARK := Vector3(9.,1.2,7.)
const CORNER := 2.8
const WALK_IN := 4.
const CLOSE_ENOUGH := 2.
const CLEAR_VIEW := 36.
const FAR_APART := 600.

func _route_to(post:Posts.Post) -> PackedVector2Array:
	var course := PackedVector2Array()
	var travelled := 0.
	var start := post.distance-ROAD_RUN
	var lane:Array = K.HIGHWAYS[post.route]
	for i in range(1,lane.size()):
		var a:Vector2 = lane[i-1]
		var b:Vector2 = lane[i]
		var end := travelled+a.distance_to(b)
		if course.is_empty() and start<end:
			course.append(a.move_toward(b,start-travelled))
		if end>=post.distance:
			break
		if not course.is_empty():
			course.append(b)
		travelled = end
	course.append(post.mark)
	course.append(post.approach())
	return course

func _here() -> Vector2:
	return Vector2(room.actor.position.x,room.actor.position.z)

func _meet(post:Posts.Post,lane:PackedVector2Array) -> void:
	var watch = room.town.watch
	var stream = room.town.stream
	var index := 1
	var previous := _here()
	var length := 0.
	var ready_at := 0.
	var active := 0
	var ticks := 0
	var peak_step := 0.
	var begin := Time.get_ticks_msec()
	var wallet:int = room.story.coins
	var pin:String = room.atlas.routes.label
	# All four hold sprint. The reader chose registration instead of
	# dinner. The host must keep this one player at walking speed.
	verify(not room.ride.mounted and Meals.can_run(room.story,false)==(role!="late"),
			"the reading hall visitor still needs a meal")
	Input.action_press(&"sprint")
	Input.action_press(&"move_up")
	while Time.get_ticks_msec()-begin<RALLY*1000.:
		var at := _here()
		var step := previous.distance_to(at)
		length += step
		peak_step = maxf(peak_step,step)
		previous = at
		active = maxi(active,watch.active.size())
		var duty = watch.active.get(post.key)
		if not ready_at and duty and duty.keeper.is_visible_in_tree() and duty.bow.is_visible_in_tree():
			ready_at = at.distance_to(post.feet)
		if index<lane.size()-1 and at.distance_to(lane[index])<CORNER:
			index += 1
		var toward := lane[index]-at
		if index==lane.size()-1:
			if toward.length()<WALK_IN:
				Input.action_release(&"sprint")
			if room.actor.position.distance_to(post.guard)<CLOSE_ENOUGH and room.town.nearest()==post.key:
				break
		room.orbit.yaw = atan2(-toward.x,-toward.y)
		ticks += 1
		await get_tree().process_frame
	Input.action_release(&"move_up")
	Input.action_release(&"sprint")
	await get_tree().create_timer(SETTLE).timeout
	var distance:float = stream.FAR_METRES[stream.distance]
	print("HALLS watch ",post.title," · ",distance," m · ",snappedf(length,.01)," m on foot · ",ticks,
			" frames · largest step ",snappedf(peak_step,.001)," · ready at ",snappedf(ready_at,.01),
			" m · peak local posts ",active," · ms ",Time.get_ticks_msec()-begin)
	verify(length>=ROAD_RUN-CORNER and length<ROAD_RUN+post.offset+CORNER,
			"walk the survey and the turn to the shelter")
	verify(stream.distance==DISTANCES[role] and ready_at>CLEAR_VIEW,
			"local sentries in view on the approach")
	verify(room.town.nearest()==post.key,"arrive on foot beside the guard")
	for name in SENTRIES:
		var key:String = Posts.PREFIX+SENTRIES[name]
		verify(watch.active.has(key)==(name==role),"only the local post of four at "+post.title)
	await pad(JOY_BUTTON_A)
	await until(func():return room.town.chatting==post.key and room.hud.panel.visible,"speak to the watch")
	verify(room.hud.nameplate.text==post.sentry,"meet "+post.sentry)
	_signal(role+"-talking")
	if role=="host":
		await until(func():return _all("talking"),"four concurrent conversations",GROUP_WAIT)
		for i in 4:
			var m = members[i]
			verify(m.speaker==Posts.PREFIX+SENTRIES[SWAP[i]],"the host validates even a distant guard")
			for j in i:
				verify(m.body.actor.position.distance_to(members[j].body.actor.position)>FAR_APART,
						"distinct settlements and scenery")
		_signal("answers")
	else:
		await until(func():return marker("answers"),"four directions",GROUP_WAIT)
	await pad(JOY_BUTTON_B)
	await until(func():return not room.hud.panel.visible and not room.town.chatting,"leave the guard")
	verify(room.story.coins==wallet and room.atlas.routes.label==pin and room.story.bag.is_empty(),
			"no fee, goods or replacement trail")
	_signal(role+"-road-clear")
	if role=="host":
		await until(func():return _all("road-clear") and _clear_watch(),"all conversations released",PORTAL_TIME)

# The real habitats do not touch a post. The tower scene tests a hostile
# and the host's decision. Here exercise only the two visual messages
# with a fixed, empty point off to the side. No encounter or combat RPC.
func _test_watch_messages(post:Posts.Post) -> void:
	var watch = room.town.watch
	var duty = watch.active[post.key]
	var target:Posts.Post = watch.posts[Posts.PREFIX+SENTRIES.guest]
	var point := target.rise*DRILL_MARK
	verify(watch._range.is_empty() and not duty.alarmed(),"no roaming camp at any post")
	if role=="host":
		var wild = room.training.field.wildlife
		verify(not watch.active.has(target.key),"send an alert outside the host view")
		for m in members.values():
			verify(point.distance_to(m.body.actor.position)>CLOSE_ENOUGH,"clear test mark")
		watch._signal(wild,target,point,false)
		await until(func():return marker("watch-drawn"),"remote lookout has the cue",PORTAL_TIME)
		watch._signal(wild,target,point,true)
		await until(func():return marker("watch-released"),"remote lookout stood down",PORTAL_TIME)
		_signal("watch-finished")
	elif role=="guest":
		await until(func():return duty.alarmed() and duty._draw==1.,"host signals this lookout",PORTAL_TIME)
		verify(duty.to_global(duty._target).distance_to(point)<NEAR,"alert at the intended local mark")
		_signal("watch-drawn")
		await until(func():return duty.alarmed() and duty._draw==0.,"host releases the lookout",PORTAL_TIME)
		_signal("watch-released")
	else:
		await until(func():return marker("watch-finished"),"the other lookout returned to watch",PORTAL_TIME)
	if role!="guest":
		verify(not duty.alarmed() and duty._target==Vector3.ZERO,"unrelated post remains quiet")
	_signal(role+"-watch-done")
	if role=="host":
		await until(func():return _all("watch-done"),"one remote signal, three quiet posts",PORTAL_TIME)
		print("HALLS fixture · draw and release at Foxglove Bend, three quiet posts")

func _clear_watch() -> bool:
	for m in members.values():
		if m.speaker:
			return false
	return true

func _four_roads() -> void:
	var watch = room.town.watch
	var post:Posts.Post = watch.posts[Posts.PREFIX+SENTRIES[role]]
	var lane := _route_to(post)
	if role=="host":
		for i in 4:
			var tower:Posts.Post = watch.posts[Posts.PREFIX+SENTRIES[SWAP[i]]]
			_point(i,_route_to(tower)[0])
		_signal("roads")
	else:
		await until(func():return marker("roads"),"reached road survey")
	await until(func():return _here().distance_to(lane[0])<NEAR and room.town.stream.settled(),"distant start",PREPARE)
	verify(not watch.active.has(post.key),"start without this lookout or its staff loaded")
	_signal(role+"-poised")
	if role=="host":
		await until(func():return _all("poised"),"all four ready",PREPARE)
		_signal("walk")
	else:
		await until(func():return marker("walk"),"leave together",PREPARE)
	await _meet(post,lane)
	await _test_watch_messages(post)

# Day one has rain between the evening lamps and the clearing at ten.
# Split again and check all three remaining menus and a second branch.
func _shelter() -> void:
	var id:String = NIGHT[role]
	if role=="host":
		_time(RAIN_HOUR*H)
		for i in 4:
			members[i].story.satiety = HUNGER
			_point(i,Sites.step(NIGHT[SWAP[i]]))
			party.send_market(i,"")
		_signal("shower")
	else:
		await until(func():return marker("shower"),"evening")
	await until(func():return room.outside and room.town.raining and Meals.packed(sky),
			"rain and the night shift")
	var key:String = Posts.PREFIX+SENTRIES[role]
	await until(func():return not room.town.watch.active.has(key),"retire the watch on leaving the road",PORTAL_TIME)
	await _cross(id,true)
	_signal(role+"-shelter")
	if role=="host":
		await until(func():return _all("shelter"),"four shelters")
		for i in 4:
			var site:String = NIGHT[SWAP[i]]
			var target := Sites.board(site)+Sites.beside(site,"Board",Vector3.BACK*APPROACH)
			if site in Sites.KITCHENS:
				target = Sites.bar(site)+Sites.beside(site,"Bar",HATCH)
			place(i,Sites.origin(site)+target)
		_signal("lamps")
	else:
		await until(func():return marker("lamps"),"ready at the hatches")
	if role=="late":
		var desk = room.hud.papers.desk
		await until(func():return room.shops.target(room)==room.shops.branches.office(id),"second board")
		await press()
		await until(func():return desk.active and desk.city==Sites.town(id),"Driftlight notice board")
		verify(room.story.order.member and room.story.coins==_balance()-StartStory.Order.FEE,
				"Crownmere card still valid on the island")
		await pad(JOY_BUTTON_B)
		await until(func():return not room.hud.panel.visible,"leave the board")
		print("HALLS one card from Crownmere to Driftlight")
	else:
		await _night_meal(id)
	_signal(role+"-dry")
	if role=="host":
		await until(func():return _all("dry"),"night purchases settled")
		for i in 4:
			var m = members[i]
			var site:String = NIGHT[SWAP[i]]
			verify(not m.speaker and not m.body.occupied,"no counter held")
			place(i,Sites.origin(site)+RETURN)
		_signal("goodnight")
	else:
		await until(func():return marker("goodnight"),"leave together")
	await _cross(id,false)
	_signal(role+"-street")
	if role=="host":
		await until(func():return _all("street"),"outside in the rain")
		print("HALLS seven kitchens, two Guilds, no separate visit to the capital")
		party.leave()

func _night_meal(id:String) -> void:
	var counter := Food.COUNTER+Sites.town(id)
	await until(func():return room.shops.target(room)==counter,"night counter")
	var replies := []
	room.hud.chosen.connect(func(action:String):replies.append(action))
	await press()
	await until(func():return room.town.chatting==counter and room.hud.panel.visible,"late offer "+counter)
	verify(Food.fare(Sites.town(id),true).title in room.hud.choices[0].text,"correct late portion")
	var pack := role=="guest"
	if pack:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	var price:int = StartStory.Goods.ITEMS.loaf.buy if pack else COST
	var balance:int = _balance()-COST-price
	await until(func():return room.story.coins==balance and not room.hud.panel.visible,"late charge")
	verify(not replies.is_empty(),"observed the hatch reply")
	party.respond(replies.back())
	await get_tree().create_timer(SETTLE).timeout
	verify(room.story.coins==balance and room.story.bag==({loaf=1} if pack else {}) and
			(room.story.satiety>Meals.LOW)!=pack,"replay and inventory at the indoor hatch")
	print("HALLS rain · ",id," ",room.story.bag," · ",balance)
