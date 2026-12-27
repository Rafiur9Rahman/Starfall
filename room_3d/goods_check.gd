extends RefCounted
## Data checks use a disposable slot. No player save or network is needed.
const Story := preload("res://room_3d/market_story.gd")
const PartyStory := preload("res://room_3d/party_market.gd")
const Goods := preload("res://room_3d/goods.gd")
const EMPTY := {item="",qty=0,coins=0}


static func run(verify: Callable) -> void:
	_inventory(verify)
	_trades(verify)
	_checkpoints(verify)
	_box(verify)


static func _box(verify: Callable) -> void:
	var a := PartyStory.new()
	var b := PartyStory.new()
	var old := a.snapshot()
	old.version = 17
	old.erase("box_slots")
	old.bag = {"pin":1}
	old.equipped = "pin"
	Story.upgrade(old)
	a.apply_personal(old)
	verify.call(a.box_slots==12 and a.equipped=="pin" and a.bag.pin==1 and a.coins==500,"old wallet gains 12 spaces, no second conversion")
	for item in Goods.ITEMS:
		if a.bag.size()>=a.box_slots:
			break
		if item not in ["apple","loaf"]:
			a.bag[item] = 1
	verify.call(a.bag.size()==12 and a._valid(a.snapshot()),"full legal box")
	var before := a.snapshot()
	verify.call(a.inventory_action("buy","loaf","mara")=="" and a.inventory_action("gather","apple")=="" and a.snapshot()==before,"impossible purchase and pick-up leave everything intact")
	verify.call(a.inventory_action("gather","shell")!="" and a.bag.shell==2,"can grow existing stack")
	var full := a.snapshot()
	full.bag["apple"] = 1
	verify.call(not a._valid(full),"reject over-capacity save")
	for size in [0,13,21,33,12.5,"32",true]:
		var malformed := a.snapshot()
		malformed.box_slots = size
		verify.call(not a._valid(malformed),"reject unearned size "+str(size))
	var at := a.satiety
	verify.call(a.inventory_action("eat_here","apple")!="" and a.satiety>at and not a.bag.has("apple"),"eat fruit when box full")
	verify.call(a.inventory_action("eat_here","loaf")=="" and a.inventory_action("eat_here","shell")=="","cannot invent food")
	b.bag = {"apple":1}
	var apple := {item="apple",qty=1,coins=0}
	var offered := {item="shell",qty=1,coins=12}
	var held := a.snapshot()
	var other := b.snapshot()
	verify.call(not Goods.exchange(a,b,offered,apple) and a.snapshot()==held and b.snapshot()==other,"net trade full, neither side pays")
	offered.qty = 2
	verify.call(Goods.exchange(a,b,offered,apple) and a.bag.apple==1 and not a.bag.has("shell") and a.bag.size()==12,"trade releases a space in same transaction")
	verify.call(a.inventory_action("expand","20")=="" and a.inventory_action("expand","012")=="","capacity quote must match")
	a.coins = 199
	verify.call(a.inventory_action("expand","12")=="" and a.coins==199,"no credit")
	a.coins = 700
	verify.call(a.inventory_action("expand","12")!="" and a.inventory_action("expand","12")=="" and a.coins==500 and a.box_slots==20,"no replay of quote")
	b.apply_personal(a.snapshot())
	verify.call(b.box_slots==20 and b.equipped=="pin" and b.coins==500,"hosted inventory round trip")
	verify.call(a.inventory_action("expand","20")!="" and a.inventory_action("expand","32")=="" and a.box_slots==32 and a.coins==0 and b.box_slots==20,"private upgrades stop at 32")
	var maker := Story.new()
	maker.bag = held.bag.duplicate()
	maker.bag.erase("print")
	maker.bag.apple = 1
	maker.bag.posy = 2
	maker.bag.journal = 2
	verify.call(maker.act("easel","make")=="" and maker.bag.posy==2 and maker.bag.journal==2,"refuse craft without space")
	maker.bag.posy = 1
	verify.call(maker.act("easel","make")!="" and maker.bag.print==1,"use space freed by last ingredient")


static func _inventory(verify: Callable) -> void:
	for item in Goods.ITEMS:
		var entry: Dictionary = Goods.ITEMS[item]
		for vendor in [Story.MARA,Story.TOMA,"dain"]:
			var buyer := Story.new()
			var other := Story.TOMA if entry.vendor == Story.MARA else Story.MARA
			verify.call(buyer.inventory_action("buy",item,other) == "","only the listed seller stocks "+item)
			if item in Goods.GATHERABLE:
				buyer.coins = 0
				verify.call(entry.buy >= 0 and buyer.inventory_action("buy",item,entry.vendor) == "" and
					buyer.inventory_action("gather",item) != "","gather without Coin "+item)
			elif item in Goods.WILD_FINDS:
				buyer.coins = 0
				verify.call(entry.buy==0 and entry.sell>0 and buyer.inventory_action("buy",item,vendor)=="" and
					buyer.inventory_action("gather",item)=="" and Goods.can_add(buyer,item),"only a field pickup grants "+item)
				buyer.bag[item] = 1
			elif item==Story.Store.RINGS:
				buyer.bag[item] = 1
				var before := buyer.snapshot()
				verify.call(entry.buy==0 and entry.sell==0 and buyer.inventory_action("gather",item)=="" and
					buyer.inventory_action("buy",item,vendor)=="" and buyer.inventory_action("sell",item,vendor)=="" and
					buyer.snapshot()==before,"Quay preserves stay out of "+vendor+"’s till")
				continue
			elif entry.vendor.is_empty():
				var station := ""
				for key in Story.Shops.RECIPES:
					if Story.Shops.RECIPES[key].product==item:
						station = key
				verify.call(station!="" and buyer.inventory_action("buy",item,vendor)=="" and
					buyer.inventory_action("gather",item)=="","craft only "+item)
				var recipe: Dictionary = Story.Shops.RECIPES[station]
				for part in recipe.cost:
					buyer.bag[part] = 1
				buyer.coins = recipe.get("fee",0)
				verify.call(buyer.act(station,"make")!="","craft "+item)
			else:
				buyer.coins = entry.buy
				verify.call(entry.buy > entry.sell and buyer.inventory_action("gather",item) == "" and
					buyer.inventory_action("buy",item,entry.vendor) != "","pay the listed price for "+item)
			verify.call(buyer.coins == 0 and Goods.available(buyer,item) == 1 and
				buyer.inventory_action("sell",item,Story.BOARD) == "","one item and no remote sale")
			verify.call(buyer.inventory_action("sell",item,vendor) != "" and buyer.coins == entry.sell and
				buyer.bag.is_empty() and buyer.permit == Story.FIRST,"both shops buy "+item+" before the quest")
	var s := Story.new()
	verify.call(s.inventory_action("buy","pin",Story.MARA) != "" and s.inventory_action("equip","pin") != "",
		"starting Coin buys the first accessory")
	s.coins = Goods.ITEMS.biscuit.buy-1
	var before := s.snapshot()
	verify.call(s.inventory_action("buy","biscuit",Story.MARA) == "" and s.inventory_action("equip","satchel") == "" and
		s.inventory_action("sell","pin",Story.TOMA) == "" and s.inventory_action("unequip","satchel") == "" and
		s.inventory_action("gather","unknown") == "" and s.inventory_action("drop","pin") == "" and
		s.snapshot() == before,"invalid actions leave the bag and wallet untouched")
	s.bag.satchel = 1
	s.bag.pin = 2
	verify.call(Goods.available(s,"pin") == 1 and s.inventory_action("sell","pin",Story.MARA) != "" and
		s.equipped == "pin" and s.bag.pin == 1,"sell only a spare accessory")
	verify.call(s.inventory_action("equip","satchel") != "" and Goods.available(s,"pin") == 1 and
		s.inventory_action("unequip","satchel") != "" and s.equipped == "","change and put away accessories")
	s.coins = Goods.MAX_COIN
	s.bag["apple"] = Goods.STACK_LIMIT
	s.bag["journal"] = Goods.STACK_LIMIT
	before = s.snapshot()
	verify.call(s.inventory_action("sell","apple",Story.MARA) == "" and s.inventory_action("gather","apple") == "" and
		s.inventory_action("buy","journal",Story.TOMA) == "" and s.inventory_action("equip","apple") == "" and
		s.act(Story.MARA,"charge") == "" and s.snapshot() == before,"wallet and stack limits reject excess")


static func _trades(verify: Callable) -> void:
	var a := PartyStory.new()
	var b := PartyStory.new()
	a.bag = {"pin":2,"apple":3}
	a.equipped = "pin"
	b.bag = {"shell":2}
	var spare := {item="pin",qty=1,coins=2}
	var shells := {item="shell",qty=2,coins=1}
	var gift := {item="",qty=0,coins=1}

	verify.call(Goods.valid_offer(a,EMPTY) and not Goods.exchange(a,b,EMPTY,EMPTY) and
		not Goods.exchange(a,a,spare,EMPTY),"one giver required and no self-trading")
	for bad in [{}, {item="pin",qty=1}, {item="pin",qty=1,coins=0,extra=1},
			{item="apple",qty=0,coins=1},{item="",qty=1,coins=0},{item="apple",qty=-1,coins=0},
			{item="apple",qty=4,coins=0},{item="pin",qty=2,coins=0},{item="roll",qty=1,coins=0},
			{item="apple",qty=1.0,coins=0},{item="apple",qty=true,coins=0},{item=1,qty=1,coins=0},
			{item="",qty=0,coins=-1},{item="",qty=0,coins=1.1},{item="",qty=0,coins=Goods.MAX_COIN+1}]:
		verify.call(not Goods.valid_offer(a,bad),"reject malformed or unfunded offer "+str(bad))
	verify.call(Goods.exchange(a,b,spare,shells) and a.bag == {"pin":1,"apple":3,"shell":2} and b.bag == {"pin":1} and
		a.coins == Story.START_COIN-1 and b.coins == Story.START_COIN+1,"exchange items and Coin together")
	var maker := Story.new()
	maker.bag = {"posy":1}
	var artist := Story.new()
	artist.bag = {"journal":1}
	verify.call(Goods.exchange(maker,artist,{item="posy",qty=1,coins=0},EMPTY) and
		maker.bag.is_empty() and artist.act("easel","make")!="" and artist.bag=={"print":1},"press a friend's flowers")
	var after := a.snapshot()
	verify.call(not Goods.exchange(a,b,spare,EMPTY) and a.snapshot() == after,"recheck worn goods on acceptance")
	verify.call(Goods.exchange(a,b,EMPTY,gift) and a.coins == Story.START_COIN,"one-sided Coin gift")
	b.bag["apple"] = Goods.STACK_LIMIT
	var apple := {item="apple",qty=1,coins=0}
	after = a.snapshot()
	var other := b.snapshot()
	verify.call(not Goods.exchange(a,b,apple,gift) and a.snapshot() == after and b.snapshot() == other,
		"no partial sale to a full stack")
	verify.call(Goods.exchange(a,b,apple,{item="apple",qty=2,coins=0}) and b.bag.apple == Goods.STACK_LIMIT-1,
		"exchange against final stack sizes")
	b.coins = Goods.MAX_COIN
	after = a.snapshot()
	other = b.snapshot()
	verify.call(not Goods.exchange(a,b,gift,apple) and a.snapshot() == after and b.snapshot() == other,
		"no partial exchange into a full wallet")


static func _write(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		return false
	var ok := file.store_string(JSON.stringify(data))
	file.close()
	return ok


static func _checkpoints(verify: Callable) -> void:
	var path := "user://goods_check_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var source := Story.new()
	source.act(Story.MARA,"gift")
	source.act(Story.BOARD,"notice")
	source.act(Story.TOMA,"witness")
	source.act(Story.MARA,"open")
	source.act(Story.STALL,"buy")
	source.coins = 4*Story.Money.GOLD
	source.outside = true
	var legacy := source.snapshot()
	legacy.version = 1
	legacy.coins = 4
	legacy.erase("bag")
	legacy.erase("equipped")
	for field in ["room_id","room_key","chest","candle_lit"]:
		legacy.erase(field)
	verify.call(_write(path,legacy),"write old checkpoint")
	var s := Story.new()
	s.restore(path)
	source.outside = false # The old outdoor checkpoint moves beside the room key once.
	verify.call(s.carrying_roll and s.snapshot() == source.snapshot() and not s.save_locked,
		"migrate the permit, wallet and quest roll with an empty bag")
	verify.call(s.inventory_action("sell","roll",Story.TOMA) == "" and s.carrying_roll,
		"delivery is never for sale")
	s.inventory_action("gather","apple")
	s.inventory_action("sell","apple",Story.TOMA)
	s.inventory_action("buy","pin",Story.MARA)
	s.inventory_action("equip","pin")
	s.inventory_action("gather","lavender")
	verify.call(s.save(path) == OK,"write new inventory checkpoint")
	var loaded := Story.new()
	loaded.restore(path)
	verify.call(loaded.snapshot() == s.snapshot() and loaded.bag.get("pin") is int and loaded.equipped == "pin" and
		loaded.carrying_roll,"restore integer counts and equipment alongside the quest roll")
	var guest := PartyStory.new()
	guest.copy_town(s)
	verify.call(guest.permit == s.permit and guest.bag.is_empty() and not guest.carrying_roll,"shared permit only")
	var message := s.snapshot()
	guest.apply_personal(message)
	message.bag.clear()
	verify.call(guest.bag == {"pin":1,"lavender":1} and guest.equipped == "pin" and guest.carrying_roll and
		not guest.outside and s.bag == guest.bag,"personal snapshots copy stacks and preserve movement")
	var before := guest.snapshot()
	for invalid in [{"pin":0},{"pin":-1},{"pin":1.5},{"pin":true},{"pin":"1"},{"pin":Goods.STACK_LIMIT+1},
			{"pin":1,"roll":1},{"apple":1},{}]:
		message = s.snapshot()
		message.bag = invalid
		guest.apply_personal(message)
		verify.call(not s._valid(message) and guest.snapshot() == before,"reject invalid stacks or missing equipment")
	message = s.snapshot()
	message.equipped = "lavender"
	verify.call(not s._valid(message) and _write(path,message),"reject wearing a non-wearable")
	var recovered := Story.new()
	recovered.restore(path)
	verify.call(recovered.recovered and recovered.snapshot() == source.snapshot(),"recover old backup after invalid bag")
	verify.call(_write(path,{version=Story.VERSION+1}),"write a newer checkpoint")
	var future := Story.new()
	future.restore(path)
	verify.call(future.save_locked and future.save(path) != OK,"protect a newer checkpoint even with a valid backup")
	for file in [path,path+".bak",path+".tmp"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
