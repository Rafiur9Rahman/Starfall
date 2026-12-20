extends Node
const Story := preload("res://room_3d/market_story.gd")
const Inn := preload("res://room_3d/lodging.gd")
const Store := preload("res://room_3d/party_save.gd")
const Money := Story.Money
const Goods := Story.Goods
const SLOT := "user://test_market_v16.json"
const COOP := "user://test_market_party_v15.json"
var errors := 0

func verify(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	errors += int(not ok)

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	verify(Money.wallet(0)=="0g  0s  0c" and Money.amount(0)=="0 Copper","empty wallet")
	verify(Money.amount(10)=="1 Silver" and Money.amount(100)=="1 Gold","ten to one")
	verify(Money.amount(149)=="1 Gold 4 Silver 9 Copper" and Money.change(-14)=="−1 Silver 4 Copper","mixed change")
	verify(Money.pieces(1000)==[10,0,0] and Money.pieces(99)==[0,9,9],"carry and borrow")
	_upgrade()
	_host()
	_pay()
	print("ECONOMY failures: ",errors)
	get_tree().quit(int(errors>0))

func _v16(n: int) -> Dictionary:
	var data := Story.new().snapshot()
	data.coins = n
	data.version = 16
	data.bag = {"apple":4,"pin":1}
	data.equipped = "pin"
	data.chest = {"orange":3}
	data.room_id = 2
	data.room_key = Story.KeyState.CARRIED
	return data

func _write(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()

func _upgrade() -> void:
	for n in [0,1,37,Money.OLD_LIMIT]:
		var data := _v16(n)
		_write(SLOT,data)
		var story := Story.new()
		var result := story.restore(SLOT)
		verify(not story.save_locked and story.coins==n*Money.GOLD and result=="" and story.equipped=="pin","restore "+str(n))
		verify(story.chest==data.chest and story.bag==data.bag and story.room_id==2,"all belongings and key "+str(n))
		verify(story.save(SLOT)==OK,"write updated wallet "+str(n))
		var next := Story.new()
		next.restore(SLOT)
		verify(not next.save_locked and next.coins==story.coins and next.snapshot()==story.snapshot(),"second launch never multiplies again")
	for bad in [-1,2.5,Money.OLD_LIMIT+1,false,[],null]:
		var raw := _v16(0)
		raw.coins = bad
		Story.upgrade(raw)
		verify(not Story.new()._valid(raw),"reject malformed legacy balance "+str(bad))

func _host() -> void:
	var world := Store.new()
	world.path = COOP
	var guests := {}
	for i in 4:
		var key := "host" if i==0 else str(i).sha256_text()
		guests[key] = {story=_v16(i),position=[3,0,-1],yaw=0,cooldowns={}}
	_write(COOP,{version=15,players=guests,shared=_v16(0),world={day=3,seconds=43456,seed=591}})
	verify(world.load_game()==OK and world.players.size()==4 and world.warning=="","migrate four separate wallets")
	for i in 4:
		var key := "host" if i==0 else str(i).sha256_text()
		verify(world.players[key].story.coins==100*i,"correct owner "+str(i))
	verify(world.save_game()==OK and world.load_game()==OK and world.players["3".sha256_text()].story.coins==300,"no second hosted migration")

func _pay() -> void:
	var player := Story.new()
	player.coins = 100
	verify(player.inventory_action("buy","apple","mara")!="" and player.coins==90,"Gold pays one Silver")
	verify(player.inventory_action("sell","apple","toma")!="" and player.coins==96,"sale returns Copper")
	player.coins = 0
	verify(player.inventory_action("buy","apple","mara")=="" and player.coins==0,"no credit")
	player.inventory_action("gather","apple")
	verify(player.inventory_action("sell","apple","mara")!="" and player.coins==6,"earn from zero")
	var lodge := Inn.new()
	for id in Story.ROOMS:
		var cost := [100,70,100,70][id] as int
		player.coins = 110
		player.room_key = Story.KeyState.RETURNED
		var action := "book_"+str(id)
		var quote := lodge._quote(player,id)
		verify(quote.options[0][0]==action and player.coins==110,"no charge for a quote")
		verify(lodge.answer(player,"desk",action)!="" and player.room_id==id and player.coins==110-cost,"price for "+str(id))
		verify(lodge.answer(player,"desk",action)=="" and player.coins==110-cost,"one charge per stay")
	player.room_key = Story.KeyState.RETURNED
	for bad in ["book_01","book_4","book_-1","book_","book_a"]:
		verify(not lodge.answer(player,"desk",bad) and player.room_key==Story.KeyState.RETURNED,"invalid key "+bad)
	var other := Story.new()
	other.room_key = Story.KeyState.RETURNED
	other.room_id = 1
	player.coins = Money.GOLD
	lodge.game = {party={active=true,play={members={0:{story=player},1:{story=other}}}}}
	verify(lodge.vacant(player,1),"checked out guest frees bed")
	other.room_key = Story.KeyState.CARRIED
	verify(not lodge.vacant(player,1) and "taken" in lodge.answer(player,"desk","book_1") and
			player.coins==Money.GOLD and player.room_key==Story.KeyState.RETURNED,"a stale quote never books a substitute")
	lodge.house.keeper.free()
