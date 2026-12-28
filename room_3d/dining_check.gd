extends "res://room_3d/town_check.gd"
const Meals := preload("res://room_3d/meal_plan.gd")
const Waiter := preload("res://room_3d/waiter.gd")
const Kitchen := preload("res://room_3d/table_service.gd")
var receipts := []
class Diner:
	var occupied: Node3D
	var id: int
	var wallet := Story.new()
const TICK_LIMIT := 900
const MEAL_FRAMES := 150
const LINGER := 360
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(20)
	_records()
	_walks()
	await _bodies()
	_waitlist()
	var server: Waiter = room.dining.staff.inn
	verify(int(room.world_time.hour())==7 and not Meals.guest_morning(room.story,room.world_time),"wake at seven before collecting the key")
	room.lodge.use(room,room.story,"key")
	verify(Meals.guest_morning(room.story,room.world_time) and room.story.checkout_due,"the starter room covers breakfast before checkout")
	room.story.coins = 0
	room._refresh()
	room.story.satiety = Meals.LOW
	room.actor.position = Vector3(-1.36,0,.90)
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0
	room.orbit.desired_distance = 10
	room.orbit._frame(1.0)
	await frames(25)
	if capture:
		await shot("breakfast")
	await press(KEY_E)
	await frames(83)
	verify(room.dining.seat(room) in server.chairs,"sat at a covered place")
	verify(not room.hud.guiding and not room.hud.distance.visible,"no reception distance over breakfast")
	await ask(server)
	if capture:
		await shot("bea")
	await pad(JOY_BUTTON_X)
	verify(room.hud.panel.visible and room.hud.choices.size()==3,"controller dinner menu")
	if room.hud.panel.visible:
		verify(not room.hud.choices[0].disabled and room.hud.choices[1].disabled,"free option when broke")
		if capture:
			await shot("inn_menu")
		await pad(JOY_BUTTON_A)
	await wait_for_food(server,"bread")
	await _finish(server,"bread")
	verify(room.story.coins==0 and room.story.satiety>Meals.LOW,"free breakfast fills up")
	await press(KEY_E)
	await frames(70)
	verify(not room.occupied and server.visits.is_empty(),"release chair on leaving")
	verify(room.hud.guiding and room.hud.distance.visible,"standing restores directions")
	verify(not Meals.guest_morning(room.story,room.world_time),"a guest gets one breakfast per morning")
	room.lodge.place(room,room.story,room.passage.landing(0.,false))
	await frames(4)
	verify(room.hints.text.text==room.lodge.KEY_DROP,"the door says it will check out the room")
	await pad(JOY_BUTTON_A)
	verify(room.passage.opening and not room.outside and not room.story.checkout_due and room.story.room_key==Story.KeyState.RETURNED,"A returns the key and swings the door without taking a step")
	var receipt := Story.new()
	verify(receipt.restore(temp_path)=="" and receipt.room_key==Story.KeyState.RETURNED and not receipt.checkout_due,"checkout is saved even before crossing")
	await frames(DOOR_TICKS)
	await pad(JOY_BUTTON_A)
	await frames(DOOR_TICKS)
	room.guild.place(room,room.story,true,Vector3.INF,false,"loaf")
	room.story.coins = 500
	room._refresh()
	room.story.satiety = 5*Meals.POINT
	var chair: Node3D = room.shops.chairs.loaf[2]
	server = room.dining.staff.loaf
	for id in server.chairs:
		var bare := true
		for plate in server.set_piece.settings[id].values():
			bare = bare and not plate.visible
		verify(bare,"flowers only at "+str(id.position))
	room.actor.position = chair.global_position+Vector3.BACK*1.15
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = .32
	room.orbit.pitch = .40
	room.orbit._frame(1.0)
	await frames(40)
	if capture:
		await shot("cafe")
	await press(KEY_E)
	await frames(96)
	verify(room.occupied==chair,"sat at café")
	verify(not room.hud.distance.visible,"the order does not show the distance to the baker")
	await ask(server)
	if capture:
		await shot("mina")
	await press(KEY_F)
	if capture:
		await shot("loaf_menu")
	var quote: Vector2i = room.dining.quote(chair)
	await press(KEY_2)
	verify(room.story.coins==500 and room.dining.code(chair)<0,"reserve pancakes, no advance charge")
	verify("Check" in room.dining.request(room,room.story,"tart",room.dining.quote(chair)),"one ticket per diner")
	await wait_for_food(server,"stack")
	verify(server.set_piece.settings[chair].stack.visible and not server.set_piece.tray.visible,"handover from tray to the table")
	await _finish(server,"stack")
	verify(room.story.coins==480 and room.story.satiety>Meals.LOW,"pay correct price and refill")
	verify("Check" in room.dining.request(room,room.story,"tart",quote) and room.dining.code(chair)==0,
			"the old quote cannot place another order after payment")
	var saved := Story.new()
	saved.restore(temp_path)
	verify(saved.coins==480 and absi(saved.satiety-room.story.satiety)<3,"save paid once")
	await frames(LINGER)
	verify(room.dining.seat(room)==chair and room.dining.code(chair)==0,"stay seated indefinitely after the last bite")
	await press(KEY_F)
	await press(KEY_1)
	verify(room.dining.code(chair)<0,"order toast in the same visit")
	await wait_for_food(server,"toast")
	await _finish(server,"toast")
	verify(room.story.coins==470,"only the second price on a second serving")
	await press(KEY_E)
	await frames(70)
	verify(not server.set_piece.settings[chair].stack.visible,"empty after leaving")
	room.actor.position = chair.global_position+Vector3.BACK*1.16
	await frames(8)
	await press(KEY_E)
	await frames(94)
	await press(KEY_F)
	await press(KEY_3)
	verify(room.dining.code(chair)<0,"second visit")
	await press(KEY_E)
	await frames(140)
	verify(room.story.coins==470 and room.dining.code(chair)==0,"stand and cancel before delivery")
	await _tea_service()
	verify(room.dining.pack().size()==room.dining.packet_size,"fixed-width service update")
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("DINING failures: ",errors)
	get_tree().quit(int(errors>0))

func _tea_service() -> void:
	room.guild.place(room,room.story,true,Vector3.INF,false,"tea")
	set_shift(18.5)
	var juno: Waiter = room.dining.staff.tea
	var server = room.shops.tearoom.keeper
	var place: Node3D = room.shops.chairs.tea[6]
	var plates: Dictionary = juno.set_piece.settings[place]
	room.actor.position = place.global_position+place.global_basis.x*1.15
	room.actor.reset_physics_interpolation()
	room.story.coins = 42
	room.story.satiety = 240
	room._refresh()
	await frames(12)
	verify(server==juno.set_piece.staff and room.town.juno_inside and juno.chairs.size()==8,"the same Juno serves all eight places")
	verify(plates.values().all(func(dish):return not dish.visible),"unoccupied tea table")
	await press(KEY_E)
	await frames(100)
	verify(room.occupied==place,"the player sits at the window")
	await ask(juno)
	verify(server.position.distance_to(place.position)<1.7,"Juno walked to the correct chair")
	await pad(JOY_BUTTON_X)
	verify(room.hud.panel.visible and room.hud.choices.size()==4,"tea and biscuits menu")
	if capture:
		await frames(15)
		await shot("tea_menu")
	for step in 3:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	verify(room.dining.code(place)<0 and room.story.coins==42,"no advance tea charge")
	for tick in 1800:
		if room.dining.code(place)>0:
			break
		await frames(1)
	verify(not room.story.tea_order and room.story.coins==42 and plates.biscuits.visible,"tea arrives before payment")
	verify(not room.dining.deliver(room,"tea","biscuits") and room.story.coins==42,"no early handover")
	var settings := 0
	for table in juno.set_piece.settings.values():
		for plate in table.values():
			settings += int(plate.visible)
	verify(settings==1,"one guest gets one place setting")
	await frames(2)
	verify(not room.shops.tearoom.cups.lemon.visible,"table service never fills the counter cup")
	if capture:
		await view(-35,22,8,"tea_served")
	await _finish(juno,"biscuits")
	verify(room.story.tea_order=="lemon" and room.story.coins==24 and not plates.biscuits.visible,"charge tea after the last sip")
	verify(not room.shops.tearoom.cups.lemon.visible,"table service never fills the counter cup after payment")
	await press(KEY_F)
	await press(KEY_1)
	await wait_for_food(juno,"lemon")
	room._save()
	var interrupted := Story.new()
	verify(interrupted.restore(temp_path)=="" and interrupted.coins==24 and
			interrupted.satiety==room.story.satiety,"in-flight order cannot save a charge or refill")
	var fullness: int = room.story.satiety
	await press(KEY_E)
	await frames(74)
	verify(not plates.biscuits.visible and not juno.visits.has(place),"clear the guest's place")
	verify(not plates.lemon.visible and not room.dining.bar.visible and room.story.coins==24 and
			room.story.satiety<=fullness,"standing between sips abandons the unpaid order")
	room.actor.position = place.global_position+place.global_basis.x*1.15
	await frames(6)
	await press(KEY_E)
	await frames(92)
	await press(KEY_F)
	await press(KEY_1)
	verify(room.dining.code(place)<0,"tea ticket created")
	await press(KEY_E)
	await frames(90)
	verify(room.story.coins==24 and room.dining.code(place)==0,"standing cancels unpaid tea")

func pad(key: JoyButton) -> void:
	await pad_button(key,true)
	await pad_button(key,false)

func ask(server: Waiter) -> void:
	for i in TICK_LIMIT:
		if server.state==Waiter.Phase.ASK or not room.occupied:
			break
		await frames(1)
	await frames(26)
	verify(server.focus==room.occupied and server.state==Waiter.Phase.ASK,"server comes to the chair at "+server.site)

# An accepted ticket needs one trip back to the bar, prep, then one
# trip out. Allow a handover for alignment and animation. No queue.
func _tray_ticks(server:Waiter) -> int:
	if not room.occupied or server.site not in Meals.Branch.KITCHENS:
		return TICK_LIMIT
	var path := server.route(room.occupied)
	var length := 0.
	for i in range(1,path.size()):
		length += path[i-1].distance_to(path[i])
	var seconds := 2.*length/Waiter.WALK+Waiter.PREP+Waiter.HANDOVER
	return maxi(TICK_LIMIT,ceili(seconds*Engine.physics_ticks_per_second))

func wait_for_food(server: Waiter, dish: String) -> void:
	var tray := false
	for i in _tray_ticks(server):
		if server.state==Waiter.Phase.BRING and not tray:
			tray = server.set_piece.tray.visible and server.to_deliver==dish
			if capture:
				await frames(40)
				await shot("tray_"+dish)
		if not room.occupied or room.dining.code(room.occupied)>0:
			break
		await frames(1)
	await frames(22)
	if capture:
		await shot("served_"+dish)
		await frames(62)
		await shot("bite_"+dish)
	verify(room.model.dining and room.model._elapsed_food>0,"seated diner takes a bite")
	verify(tray or server.site==Meals.TEA,"carry "+dish+" to diner")
	verify(room.occupied!=null and room.dining.code(room.occupied)==Meals.IDS.find(dish),"serve "+dish)

func _finish(server: Waiter, dish: String) -> void:
	var chair: Node3D = room.occupied
	if not chair or room.dining.code(chair)<=0:
		verify(false,"dish reached the table "+dish)
		return
	var before: int = room.story.satiety
	var cash: int = room.story.coins
	var start := Engine.get_physics_frames()
	var initial: float = room.model._elapsed_food
	var portion: Node3D = server.set_piece.settings[chair][dish].get_node("Portion")
	verify(room.dining.bar.visible and initial>0. and room.dining.fraction<1.,"visible progress over "+dish)
	verify(not room.dining.deliver(room,server.site,dish),"reject premature meal "+dish)
	var unpaid := true
	var shrinking := false
	for i in MEAL_FRAMES+2:
		if room.dining.code(chair)==0:
			break
		unpaid = unpaid and room.story.coins==cash and room.story.satiety<=before
		shrinking = shrinking or (portion.visible and portion.scale.x<.9)
		await frames(1)
	var seconds: float = initial+float(Engine.get_physics_frames()-start)/Engine.physics_ticks_per_second
	print("LAST BITE ",dish," ",seconds," s")
	verify(absf(seconds-Meals.EAT_SECONDS)<.04 and seconds>=2 and seconds<=3 and shrinking and unpaid,
			"helping dwindles for the whole interval before payment "+dish)
	verify(room.dining.seat(room)==chair and not room.model.dining and not room.dining.bar.visible and
			room.dining.code(chair)==0 and not server.set_piece.settings[chair][dish].visible and
			room.dining.quote(chair).y>0,"cleared, seated and able to order "+dish)
	verify(room.story.coins==cash-Meals.FARE[dish].price and room.story.satiety>before and
			not room.dining.deliver(room,server.site,dish),"one completion "+dish)

func _bodies() -> void:
	var saved: Vector3 = room.actor.position
	var server: Waiter = room.dining.staff.inn
	var lane = server.set_piece.lane
	var home: Vector3 = server.set_piece.staff.global_position
	var separation: float = lane.RADIUS+room.FOOT_RADIUS
	room.actor.position = home+Vector3.BACK*1.27
	room.actor.reset_physics_interpolation()
	await frames(2)
	var hit := KinematicCollision3D.new()
	verify(room.actor.test_move(room.actor.global_transform,Vector3.FORWARD*.98,hit) and hit.get_collider()==lane.blocker,"Bea is solid by the stove")
	verify(not room.actor.test_move(room.actor.global_transform,Vector3.FORWARD*.28),"can approach Bea without an invisible wall")
	var start := Vector3(-1.66,0,3.4)
	var stop := Vector3(server.INN_EAST,0,3.4)
	var middle := start.lerp(stop,.5)
	room.actor.position = server.set_piece.root.to_global(middle)
	room.actor.reset_physics_interpolation()
	await frames(2)
	for heading in [1,-1]:
		var a := start if heading>0 else stop
		var b := stop if heading>0 else start
		lane.reset()
		var closest := INF
		for t in 200:
			lane.watch(1./60)
			a = lane.toward(a,b,server.WALK/60.)
			closest = minf(closest,a.distance_to(middle))
			if a.is_equal_approx(b):
				break
		verify(closest>=separation and a.is_equal_approx(b),"staff pass a stationary player in both directions "+str(heading)+" minimum "+str(closest))
	lane.reset()
	var blocked := start
	for tick in 120:
		lane.watch(1./60)
		blocked = lane.toward(blocked,middle,server.WALK/60.)
	verify(blocked.distance_to(middle)>=separation,"wait rather than occupy the player's space")
	lane.reset()
	room.actor.position = saved
	room.actor.reset_physics_interpolation()
	await frames(2)

func _walks() -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = .36
	shape.height = 1.42
	query.shape = shape
	query.collision_mask = room.FURNITURE_LAYER|room.PERIMETER_LAYER
	for server: Waiter in room.dining.staff.values():
		query.exclude = [room.actor.get_rid(),server.set_piece.lane.blocker.get_rid()]
		for chair in server.chairs:
			var points := server.route(chair)
			var result := ""
			for i in range(1,points.size()):
				var a: Vector3 = server.set_piece.root.to_global(points[i-1])
				var b: Vector3 = server.set_piece.root.to_global(points[i])
				if sweep(query,Vector2(a.x,a.z),Vector2(b.x,b.z))<1:
					result = str(a)+" to "+str(b)
					break
			verify(result.is_empty(),"server aisle "+str(chair.position)+" "+result)

func _records() -> void:
	var s := Story.new()
	var d := s.snapshot()
	d.version = 10
	d.erase("satiety")
	Story.upgrade(d)
	verify(s._valid(d) and d.satiety==Meals.START,"fullness migration")
	d.satiety = Meals.CAP+1
	verify(not s._valid(d),"reject impossible fullness")
	s.satiety = Meals.LOW+1
	verify(Meals.tick(s,.8,true) and s.satiety==Meals.LOW,"running hunger and boundary")
	Meals.tick(s,900,false)
	verify(s.satiety==0,"floor on hunger")
	s.bag.apple = 1
	verify(s.inventory_action("eat","apple")!="" and s.bag.is_empty() and Meals.percent(s)==15,"eat one apple")
	verify(s.inventory_action("eat","apple")=="" and s.inventory_action("eat","satchel")=="","cannot eat missing or inedible items")
	s.bag.biscuit = 2
	s.satiety = Meals.CAP
	verify(s.inventory_action("eat","biscuit")=="" and s.bag.biscuit==2,"full diner keeps food")
	s.satiety = 1
	var clock := Story.WorldTime.new()
	clock.seconds = 9*clock.HOUR_SECONDS
	s.room_key = Story.KeyState.CARRIED
	for venue in Meals.MENU:
		for id in Meals.MENU[venue]:
			s.coins = 500
			s.satiety = 0
			verify(Meals.serve(s,venue,id,clock)!="" and s.coins==500-Meals.FARE[id].price and Meals.percent(s)==Meals.FARE[id].points,"priced portion "+id)
	verify(Meals.serve(s,Meals.CAFE,"barley")=="" and Meals.serve(s,Meals.LODGE,"stack")=="","menu limited to the kitchen")

# A deterministic kitchen, in addition to the actual P4 loopback order
# tested in party_check. Seat four guests at once and interrupt a delivery.
func _waitlist() -> void:
	var server: Waiter = room.dining.staff.inn
	var diners := []
	for i in server.chairs.size():
		var guest := Diner.new()
		guest.occupied = server.chairs[i]
		guest.id = i
		diners.append(guest)
		server.join(guest.occupied,guest)
		verify(server.queue(guest,guest.wallet,"barley"),"join kitchen queue "+str(i+1))
		verify(not server.queue(guest,guest.wallet,"pie"),"no second ticket "+str(i+1))
	var broke_off := false
	for i in 2900:
		server.advance(1.0/60.0,self)
		if server.focus==diners[1].occupied and server.state==Waiter.Phase.BRING and server.step==2:
			server.forget(diners[1].occupied)
			broke_off = true
		if server.state==Waiter.Phase.HOME and receipts.size()==3:
			break
	verify(broke_off and receipts==[0,2,3],"one cook, cancelled soup, next ticket in order")
	for guest in diners:
		verify(guest.wallet.coins==(500 if guest.id==1 else 490),"only served diner pays "+str(guest.id+1))
		server.forget(guest.occupied)
	verify(server.visits.is_empty() and server.state==Waiter.Phase.HOME,"clear tables and return to kitchen")

func greet(_server) -> void:
	pass

func seat(guest) -> Node3D:
	return guest.occupied

func deliver(guest, site: String, dish: String) -> bool:
	if Meals.serve(guest.wallet,site,dish):
		receipts.append(guest.id)
		return true
	return false
