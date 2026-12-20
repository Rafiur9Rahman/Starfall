extends "res://room_3d/town_check.gd"
const Shop := preload("res://room_3d/shop_catalog.gd")
const Lunch := 12.68
const Evening := 17.0

func _ready() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(20)
	# Freeze the clock while testing both sides of a sudden downpour.
	room._solo_running = false
	var town: Town = room.town
	var shift = town.bakery
	room._travel(true,false)
	room.actor.position = town.MARA+Vector3.BACK*1.22
	room.actor.reset_physics_interpolation()
	await frames(25)
	await press(KEY_E)
	verify(town.chatting=="mara","caught Mara outside before the storm")
	town.apply_weather(Evening,1,1)
	await frames(112)
	verify(shift.position==0.0 and town.chatting=="mara","rain waits for the conversation")
	await press(KEY_ESCAPE)
	await frames(40)
	verify(shift.position>0 and shift.position<1 and shift.block.collision_layer==town.STREET,"Mara walks towards shelter with solid feet")
	await frames(80)
	verify(not town.speakers.mara.visible and shift.inside and not shift.block.collision_layer,"Mara took the tray in")
	verify(town.nearest()!="mara" and not room.vendor_here(),"no invisible vendor")
	verify(town.marker("mara")==town.marker("loaf") and room.hud.goal.text.contains("inside"),"directions point indoors")
	room.guild.place(room,room.story,true,Vector3.INF,false,"loaf")
	room.actor.position = Shop.ORIGINS.loaf+Shop.POINTS.loaf.mara+Vector3.BACK*1.54
	room.actor.reset_physics_interpolation()
	await frames(24)
	verify(room.shops.target(room)=="mara" and room.vendor_here()=="mara","reach the second counter")
	verify(shift.mara.visible and not shift.mara.umbrella.open,"umbrella put away")
	await press(KEY_E)
	await frames(26)
	verify(town.chatting=="mara" and room.hud.hearth._speaker(room)==shift.mara,"conversation belongs to Mara")
	if capture:
		await shot("shelter")
	town.apply_weather(Evening,.22,0)
	await frames(12)
	verify(shift.inside,"holds her place at the indoor counter")
	await press(KEY_1)
	await frames(7)
	verify(room.story.permit==Story.READING and not shift.inside,"actual market quest from inside the bakery")
	verify(shift.mara.visible and shift.position>shift.AT_DOOR and shift.mara.position.z<Shop.POINTS.loaf.mara.z+shift.COUNTER.z,"Mara walks away from the counter before reappearing outside")
	room.actor.position = Shop.ORIGINS.loaf+Shop.DESK+Vector3.BACK*1.64
	verify(room.shops.target(room)=="nia","Nia keeps her station")
	room.actor.position = shift.seat.global_position+Vector3.BACK*1.22
	room.actor.reset_physics_interpolation()
	await frames(20)
	await press(KEY_E)
	await frames(100)
	verify(room.occupied==shift.seat,"player takes Wren’s favourite café seat")
	town.apply_weather(Lunch,.22,0)
	await frames(30)
	verify(not shift.seated and room.occupied==shift.seat,"a break never displaces a player")
	await press(KEY_E)
	await frames(90)
	verify(not room.occupied and shift.seated and shift.wren.visible and shift.cup.visible,"Wren sits down once the seat is free")
	verify(not town.locals.wren.npc.visible and not town.locals.wren.npc.collision_layer,"one Wren")
	room.actor.position = shift.seat.global_position+Vector3.BACK*1.32
	room.actor.reset_physics_interpolation()
	await frames(28)
	verify(room.nearest_chair()!=shift.seat and room.shops.target(room)=="wren","join him instead of sitting on him")
	await press(KEY_E)
	await frames(20)
	verify(town.chatting=="wren" and room.hud.hearth._speaker(room)==shift.wren,"different conversation over tea")
	if capture:
		await shot("clockwork")
	town.apply_weather(Evening,.22,0)
	await frames(16)
	verify(shift.seated,"finish chatting before resuming the route")
	await press(KEY_ESCAPE)
	await frames(12)
	verify(not shift.seated and not shift.cup.visible and town.locals.wren.npc.collision_layer==town.STREET,"clears the table before returning to work")
	room.guild.place(room,room.story,false,Vector3.INF,false,"loaf")
	room.actor.position = Vector3(13,0,-.2)
	var walker = town.locals.wren
	await frames(355)
	verify(walker.path==shift.regular_route,"Wren rejoins the street")
	town.apply_weather(Lunch,1,1)
	for i in 2350:
		if shift.seated:
			break
		await frames(1)
	verify(shift.seated,"walk from market route to bakery in view")
	var packet := town.pack_walkers()
	town.apply_weather(Evening,.22,0)
	await frames(133)
	verify(not shift.inside and not shift.seated,"second change of shift")
	town.receive_walkers(packet)
	town._follow_walkers(0)
	verify(shift.inside and shift.seated and not shift.block.collision_layer,"join mid-service")
	room.actor.position = Shop.DOORS.loaf+Shop.landing("loaf")
	town.apply_weather(Evening,.22,0)
	await frames(126)
	verify(not shift.inside and shift.position==0.0 and shift.block.collision_layer==town.STREET,"player on the landing leaves space for Mara to exit")
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("SHIFTS failures: ",errors)
	get_tree().quit(int(errors>0))
