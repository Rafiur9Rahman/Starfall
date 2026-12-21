extends "res://room_3d/town_check.gd"
const Mill := preload("res://room_3d/mill_yard.gd")
const Goods := preload("res://room_3d/goods.gd")

func _ready() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(12)
	room._travel(true,false)
	room.story.coins = 0
	room.story.satiety = 1
	room._refresh()
	room.set_view_distance(0,false)
	var trees := {}
	for tree in room.town.gardens.harvest:
		trees[tree.item] = tree
	verify(trees.size()==3 and room.town.gardens.harvest.size()==14,"three fruits across fourteen trees")
	for id in ["orange","pear","apple"]:
		var tree: Dictionary = trees[id]
		await place(tree.stand)
		verify(room.forage.nearest(room)==id and room.town.nearest()=="","reach "+id)
		if capture and id=="orange":
			await view(23,22,8.2,"orchard")
		await pad(JOY_BUTTON_A)
		verify(room.story.bag.get(id)==1 and room.forage.nearest(room)=="","one pick "+id)
		room.inventory_action("gather",id)
		verify(room.story.bag.get(id)==1 and not room.forage._stars[id].visible,"no duplicate "+id)
	verify(not room.story.act("fen",Mill.ROUTE) and room.story.coins==0,"wrong counter")
	await place(Mill.POS+Vector3(-1.04,0,1.58))
	if capture:
		await frames(170)
		await view(-17,24,12.3,"weigh_house")
	await pad(JOY_BUTTON_A)
	verify(room.town.chatting=="sorrel" and room.hud.hearth.bubble.visible,"talk to Sorrel at mill")
	if capture:
		await shot("sorrel")
	await pad(JOY_BUTTON_A)
	verify(room.story.bag=={"apple":1} and room.story.coins==Mill.FEE,"press A to sell a pair, keeping apple")
	verify(not room.story.act("sorrel",Mill.ROUTE),"cannot replay fruit receipt")
	await place(Mill.POS+Vector3(1.04,0,1.58))
	await pad(JOY_BUTTON_A)
	verify(room.town.chatting=="fen","ask Fen")
	if capture:
		await shot("fen")
	await pad(JOY_BUTTON_A)
	verify(room.story.coins==Mill.FEE-Mill.PRICE and room.story.satiety>300,"eat seed cake")
	var loaded := Story.new()
	loaded.restore(temp_path)
	verify(loaded.coins==room.story.coins and loaded.bag==room.story.bag,"saved receipt")
	for id in ["pear","orange"]:
		loaded.inventory_action("gather",id)
		var before := loaded.satiety
		loaded.inventory_action("eat",id)
		verify(not loaded.bag.has(id) and loaded.satiety>before,"eat "+id)
	room._solo_running = false
	room.town.apply_weather(23,0,0)
	await frames(7)
	verify(room.town.nearest()=="" and not room.town.mill.staff.fen.visible,"shift ends")
	room.town.apply_weather(7,1,1)
	await frames(6)
	verify(room.town.nearest()=="fen" and room.town.mill.staff.fen.visible,"serves under the awning")
	var orchard := {}
	for tree in room.town.gardens.suncrest_harvest:
		orchard[tree.item] = tree
	verify(orchard.size()==3 and room.town.gardens.suncrest_harvest.size()==12,"mixed Suncrest orchard")
	for fruit in ["apple","orange","pear"]:
		room.gather_until_ms.erase(fruit)
		await place(orchard[fruit].stand)
		var carried: int = room.story.bag.get(fruit,0)
		verify(room.forage.nearest(room)==fruit,"reach Suncrest "+fruit)
		await pad(JOY_BUTTON_A)
		verify(room.story.bag.get(fruit)==carried+1 and room.forage.nearest(room)=="","one Suncrest "+fruit)
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("FARM failures: ",errors)
	get_tree().quit(int(errors>0))

func pad(key: JoyButton) -> void:
	await pad_button(key,true)
	await pad_button(key,false)

func place(at: Vector3) -> void:
	room.actor.position = at
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0
	room.orbit._frame(1.0)
	await frames(35)
	verify(room._free(at),"open working space at "+str(at))
