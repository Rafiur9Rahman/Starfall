extends Node
## File-level co-op checks. Run only in a fresh StarfallChecks- profile.
const Save := preload("res://room_3d/party_save.gd")
const Solo := preload("res://room_3d/market_story.gd")
const Market := preload("res://room_3d/party_market.gd")
const Goods := preload("res://room_3d/goods.gd")
const Clock := preload("res://room_3d/world_time.gd")
const SLOT := "user://party_save_check.json"
const BACKUP := SLOT+".bak"
var guest := "private guest key".sha256_text()
var failures := 0

func verify(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		failures += 1

func _slot() -> Save:
	var store := Save.new()
	store.path = SLOT
	return store

func _write(file: String, contents: String) -> void:
	var out := FileAccess.open(file,FileAccess.WRITE)
	if not out or not out.store_string(contents):
		verify(false,"write test fixture")
		return
	out.close()

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").contains("/StarfallChecks-") or (
			FileAccess.file_exists(SLOT) or FileAccess.file_exists(BACKUP)):
		print("Use a fresh temporary StarfallChecks- profile.")
		get_tree().quit(2)
		return
	_round_trip()
	_titles()
	_wares()
	_damaged_version()
	if failures == 0:
		_recovery()
	verify(not FileAccess.file_exists(Market.SAVE) and not FileAccess.file_exists(Save.SAVE),
			"neither the solo slot nor the real hosted slot was used")
	print("PARTY SAVE failures: ",failures)
	get_tree().quit(int(failures>0))

func _before_homes(original: String) -> Dictionary:
	var old: Dictionary = JSON.parse_string(original)
	for field in ["homes","wares"]:
		old.erase(field)
	return old

func _round_trip() -> void:
	var store := _slot()
	verify(store.load_game() == OK and store.players.is_empty() and store.world.is_empty(),
			"a missing file starts a fresh world")
	var host := Market.new()
	var visitor := Market.new()
	host.act(Market.MARA,"gift")
	host.bag = {"apple":2}
	visitor.copy_town(host)
	visitor.outside = true
	visitor.bag = {"pin":1}
	visitor.equipped = "pin"
	store.world = {day=7, seconds=Clock.DAY_SECONDS-0.00001, seed=Clock.MAX_SEED}
	store.shared = host.snapshot()
	store.players.host = {story=host.snapshot(),position=[0,0,2.83],yaw=0.0,cooldowns={}}
	store.players[guest] = {story=visitor.snapshot(),position=[-2.5,0,17],yaw=0.125,cooldowns={"shell":700}}
	var first := store.save_game()
	verify(first == OK,"save the host and guest together (%s)"%error_string(first))
	verify(Goods.exchange(host,visitor,{item="apple",qty=1,coins=0},{item="",qty=0,coins=200}),
			"apply a confirmed trade")
	store.players.host.story = host.snapshot()
	store.shared = host.snapshot()
	store.players[guest].story = visitor.snapshot()
	verify(store.save_game() == OK and FileAccess.file_exists(BACKUP) and not FileAccess.file_exists(SLOT+".tmp"),
			"commit a second checkpoint and retain the first")
	var fresh := _slot()
	if fresh.load_game() != OK or not fresh.players.has(guest):
		verify(false,"read both records")
		return
	var a: Dictionary = fresh.players.host.story
	var b: Dictionary = fresh.players[guest]
	verify(a.coins == 700 and b.story.coins == 300 and a.bag.apple == 1 and b.story.bag.apple == 1 and
			b.story.bag.apple is int and b.story.coins is int,"both sides of the trade survive together")
	verify(fresh.shared.permit == Market.READING and a.gifted and not b.story.gifted and
			b.story.equipped == "pin","shared permit and independent ownership")
	verify(b.story.outside and b.position[0] == -2.5 and b.yaw == 0.125 and b.cooldowns.shell == 700 and
			b.cooldowns.shell is int,"location, facing and remaining gathering cooldown")
	verify(fresh.world.day is int and fresh.world.seed is int and fresh.world.day == 7 and
			fresh.world.seed == Clock.MAX_SEED and absf(fresh.world.seconds-store.world.seconds)<0.000001,
			"forecast and time just before midnight")
	var original := FileAccess.get_file_as_string(SLOT)
	var damaged:Dictionary = JSON.parse_string(original)
	verify(store._check(damaged)==OK,"baseline before checking the vault records")
	damaged.depths = {}
	verify(store._check(damaged)==ERR_FILE_CORRUPT,"an empty present-day dungeon log cannot reroll a host")
	damaged = JSON.parse_string(original)
	damaged.players[guest].story.finds = {held={glowcap=1},best=1,cleared=1}
	verify(store._check(damaged)==ERR_FILE_CORRUPT,"a guest cannot have a chest share before any world clear")
	damaged = JSON.parse_string(original)
	damaged.depths.shafts[0].bells = 3
	verify(store._check(damaged)==ERR_FILE_CORRUPT,"a sealed mine cannot have two ringing bells")
	var before_road: Dictionary = _before_homes(original)
	before_road.version = 19
	for story in [before_road.shared,before_road.players.host.story,before_road.players[guest].story]:
		story.version = 20
		story.erase("flour")
	_write(SLOT,JSON.stringify(before_road))
	var unsealed := _slot()
	verify(unsealed.load_game()==OK and unsealed.players==fresh.players and unsealed.shared==fresh.shared and
			unsealed.world==fresh.world and unsealed.warning.is_empty(),
			"upgrade the last pre-Suncrest host, guest and public town without recovery")
	var bad_order: Dictionary = b.story.duplicate(true)
	bad_order.flour.stage = 2.5
	verify(not Market.new()._valid(bad_order),"reject a malformed delivery in a personal snapshot")
	var pre_register: Dictionary = _before_homes(original)
	pre_register.version = 7
	for story in [pre_register.shared,pre_register.players.host.story,pre_register.players[guest].story]:
		story.coins = int(story.coins/100.0)
		story.version = 8
		story.erase("evening")
	_write(SLOT,JSON.stringify(pre_register))
	var previous_town := _slot()
	verify(previous_town.load_game()==OK and previous_town.players==fresh.players and previous_town.shared==fresh.shared,
			"upgrade both players and the public town from the pre-register version")
	var before_row: Dictionary = _before_homes(original)
	before_row.version = 6
	for story in [before_row.shared,before_row.players.host.story,before_row.players[guest].story]:
		story.coins = int(story.coins/100.0)
		story.version = 7
		story.erase("bread_sign")
	_write(SLOT,JSON.stringify(before_row))
	var row_slot := _slot()
	verify(row_slot.load_game()==OK and row_slot.players[guest].story==b.story,"upgrade before Artisan Row")
	var bad_sign: Dictionary = b.story.duplicate(true)
	bad_sign.bread_sign = "unknown"
	verify(not Market.new()._valid(bad_sign),"reject unknown studio sign")
	var before_shops: Dictionary = _before_homes(original)
	before_shops.version = 5
	for story in [before_shops.shared,before_shops.players.host.story,before_shops.players[guest].story]:
		story.coins = int(story.coins/100.0)
		story.version = 6
		story.erase("shop_id")
		story.erase("tea_order")
	_write(SLOT,JSON.stringify(before_shops))
	var migrated_shop := _slot()
	verify(migrated_shop.load_game()==OK and migrated_shop.warning.is_empty() and
			migrated_shop.players[guest].story==b.story,"keep existing guest on shop upgrade")
	var bad_shop: Dictionary = b.story.duplicate(true)
	bad_shop.shop_id = "loaf"
	verify(not Market.new()._valid(bad_shop),"reject shop and street together")
	bad_shop.outside = false
	bad_shop.shop_id = "unknown"
	verify(not Market.new()._valid(bad_shop),"reject unknown shop")
	var before_pub: Dictionary = _before_homes(original)
	before_pub.version = 4
	for story in [before_pub.shared,before_pub.players.host.story,before_pub.players[guest].story]:
		story.coins = int(story.coins/100.0)
		story.version = 5
		story.erase("in_tavern")
	_write(SLOT,JSON.stringify(before_pub))
	var pub_upgrade := _slot()
	verify(pub_upgrade.load_game()==OK and pub_upgrade.warning.is_empty() and
			pub_upgrade.players[guest].story==b.story,"existing guest keeps location and memories after tavern upgrade")
	var invalid: Dictionary = b.story.duplicate(true)
	invalid.in_tavern = true
	verify(not Market.new()._valid(invalid),"cannot be in tavern and street together")
	invalid.outside = false
	invalid.in_guild = true
	verify(not Market.new()._valid(invalid),"cannot be in tavern and guild together")
	var previous: Dictionary = _before_homes(original)
	previous.version = 3
	for story in [previous.shared,previous.players.host.story,previous.players[guest].story]:
		story.coins = int(story.coins/100.0)
		story.version = 4
		for field in ["toma","late_table","bee_bags"]:
			story.erase(field)
	_write(SLOT,JSON.stringify(previous))
	var before_friendships := _slot()
	verify(before_friendships.load_game()==OK and before_friendships.warning.is_empty() and
			before_friendships.players[guest].story==b.story,"upgrade existing co-op guest before friendships")
	var old: Dictionary = _before_homes(original)
	old.version = 1
	for story in [old.shared,old.players.host.story,old.players[guest].story]:
		story.coins = int(story.coins/100.0)
		story.version = 2
		for field in ["room_id","room_key","chest","candle_lit","guild","in_guild"]:
			story.erase(field)
	_write(SLOT,JSON.stringify(old))
	var migrated := _slot()
	verify(migrated.load_game()==OK and migrated.warning.is_empty() and
			not migrated.players[guest].story.outside and migrated.players[guest].story.equipped=="pin" and
			migrated.players.host.story.coins==700 and migrated.players[guest].story.room_key==Market.KeyState.ON_DESK,
			"pre-lodge guests keep belongings and start beside their keys")
	var lodge: Dictionary = _before_homes(original)
	lodge.version = 2
	for story in [lodge.shared,lodge.players.host.story,lodge.players[guest].story]:
		story.coins = int(story.coins/100.0)
		story.version = 3
		story.erase("guild")
		story.erase("in_guild")
	_write(SLOT,JSON.stringify(lodge))
	var upgraded := _slot()
	verify(upgraded.load_game()==OK and upgraded.warning.is_empty() and upgraded.players[guest].story==b.story,
			"pre-guild guest keeps outdoor location and belongings")
	_write(SLOT,original)
	_absent_signer()
	var unloaded := _slot()
	unloaded.players = fresh.players
	unloaded.shared = fresh.shared
	unloaded.world = fresh.world
	verify(unloaded.save_game() != OK,"only a successfully loaded slot can be written")
	for key in ["P2","Sam",guest.to_upper()]:
		fresh.players[key] = b
		verify(fresh.save_game() != OK,"reject invalid player ID "+key.left(5))
		fresh.players.erase(key)
	b.trade = {"approved":true}
	verify(fresh.save_game() != OK,"never persist pending trades")
	b.erase("trade")
	b.cooldowns.shell = Save.Forage.COOLDOWN_MS+1
	verify(fresh.save_game() != OK,"reject cooldown in the wrong time base")
	b.cooldowns.clear()
	b.yaw = NAN
	verify(fresh.save_game() != OK,"reject a non-finite facing")
	verify(FileAccess.get_file_as_string(SLOT) == original,"invalid snapshots leave the primary intact")

func _absent_signer() -> void:
	var first := Market.new()
	var second := Market.new()
	const Rules := Market.Order
	first.act(Rules.DESK,"register")
	first.act(Rules.BOARD,"sign")
	second.copy_town(first)
	second.act(Rules.DESK,"register")
	second.act(Rules.BOARD,"sign")
	first.copy_town(second)
	var absent := second.snapshot()
	first.bag["apple"] = Rules.REQUIRED
	first.act("mara","apples")
	var returning := Market.new()
	returning.apply_personal(absent)
	returning.copy_town(first)
	verify(returning.order.pay(returning) and returning.coins==Market.START_COIN-Rules.FEE+Rules.REWARD,
			"disconnected signer paid on return")
	var paid: Dictionary = JSON.parse_string(JSON.stringify(returning.snapshot()))
	var again := Market.new()
	again.apply_personal(paid)
	again.copy_town(first)
	verify(again.order.signed_sheet==Rules.PAID and not again.order.pay(again) and again.act(Rules.BOARD,"sign")=="",
			"paid signer cannot repeat after reload")
	paid.guild.delivered = Rules.REQUIRED
	verify(not again._valid(paid),"reject impossible apple total")

func _titles() -> void:
	# A damaged deed invalidates the same file as its corresponding
	# payment. Never recover the contents and the wallet independently.
	var store := Save.new()
	store.path = SLOT+".cottages"
	verify(store.load_game()==OK,"new property test world")
	var host := Market.new()
	var visitor := Market.new()
	visitor.bag = {"print":1}
	store.shared = host.snapshot()
	store.world = Clock.new().snapshot()
	store.players.host = {story=host.snapshot(),position=[0,0,2.83],yaw=0.,cooldowns={}}
	store.players[guest] = {story=visitor.snapshot(),position=[1,0,2.83],yaw=0.,cooldowns={}}
	var deeds := Market.Homes.new()
	verify(deeds.claim(guest,"primrose",visitor,store.world.day,false),"rent for an identified guest")
	verify(deeds.display(guest,visitor,"print") and deeds.invite(guest,"primrose","host",Market.Homes.VISIT),"save a deposited print and a host invitation")
	store.homes = deeds.records
	store.players[guest].story = visitor.snapshot()
	verify(store.save_game()==OK,"tenant balance and contents together")
	var before := FileAccess.get_file_as_string(store.path)
	# Exercise the immediately preceding writer after JSON conversion,
	# including every personal version. It has homes and no trade ledger.
	var old: Dictionary = JSON.parse_string(before)
	old.erase("wares")
	old.version = Save.FIRST_HOMES
	old.shared.version = Market.FIRST_HOMES
	for entry in old.players.values():
		entry.story.version = Market.FIRST_HOMES
	var previous := Save.new()
	previous.path = store.path+".previous"
	_write(previous.path,JSON.stringify(old))
	verify(previous.load_game()==OK and not previous.warning and previous.homes[guest].display=="print" and
		previous.players[guest].story.coins==visitor.coins and previous.wares==Market.Store.new().snapshot(),
		"0.21 keeps every guest’s lease and wallet with a fresh till")
	verify(deeds.claim(guest,"primrose",visitor,store.world.day,true),"guest pays the remainder")
	store.players[guest].story = visitor.snapshot()
	verify(store.save_game()==OK,"owner and title checkpoint")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(store.path))
	data.homes[guest].guests["missing"] = Market.Homes.HELP
	verify(store._check(data)==ERR_FILE_CORRUPT,"unknown key holder cannot be admitted from a save")
	_write(store.path,JSON.stringify(data))
	verify(store.load_game()==OK and not store.warning.is_empty(),"recover a damaged tenancy from backup")
	var person: Dictionary = store.players[guest].story
	verify(person.coins==Market.START_COIN-Market.Homes.RENT and person.bag.is_empty() and
			store.homes[guest].until and store.homes[guest].display=="print" and store.homes[guest].guests.host==Market.Homes.VISIT,
			"recover lease, correct wallet, single print and only the real key")
	verify(store.save_game()==OK and FileAccess.get_file_as_string(store.path+".bak")==before,"keep the prior property backup")

func _wares() -> void:
	# Reopen a busy shop. Damage only the till after a sale. The buyer,
	# seller, supply and moving customer must go back to the same instant.
	var store := Save.new()
	store.path = SLOT+".wares"
	verify(store.load_game()==OK,"empty trade fixture")
	var host := Market.new()
	var seller := Market.new()
	var sky := Clock.new()
	sky.seconds = Market.Store.BREAK
	var shop := Market.Store.new()
	seller.bag = {"apple":1,"nuts":1}
	verify(shop.act(guest,seller,"slice","",sky),"guest owns an unfinished dried fruit batch")
	sky.seconds = shop.account(guest).ready
	verify(shop.act(guest,seller,"lift","",sky) and shop.act(guest,seller,"claim","",sky)
		and shop.act(guest,seller,"stock","nuts",sky) and shop.act(guest,seller,"stock","rings",sky)
		and shop.act(guest,seller,"bell","",sky),"guest opens for both customers")
	sky.seconds = shop.due+1
	shop.advance(sky)
	store.world = sky.snapshot()
	store.shared = host.snapshot()
	store.players.host = {story=host.snapshot(),position=[0,0,2.83],yaw=0.,cooldowns={}}
	store.players[guest] = {story=seller.snapshot(),position=[1,0,2.83],yaw=0.,cooldowns={}}
	store.wares = shop.snapshot()
	verify(store.save_game()==OK,"hosted shift saved while Willa walks")
	var before := FileAccess.get_file_as_string(store.path)
	verify(shop.act("host",host,"buy","nuts",sky),"one purchase from the guest")
	sky.seconds = Market.Store.Walk.arrival(shop.order)+Market.Store.SELF_SERVICE
	shop.advance(sky)
	store.world = sky.snapshot()
	store.shared = host.snapshot()
	store.players.host.story = host.snapshot()
	store.wares = shop.snapshot()
	verify(store.save_game()==OK and store.load_game()==OK and not store.warning and
		store.wares.accounts[guest].sales==2 and store.wares.order.paid and store.players.host.story.bag.nuts==1,
		"real hosted file after buyer and honesty bell settle")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(store.path))
	data.wares.accounts[guest].log[0].left += 1
	_write(store.path,JSON.stringify(data))
	verify(store.load_game()==OK and not store.warning.is_empty(),"recover the damaged guest till")
	sky.restore(store.world)
	shop.restore(store.wares,sky)
	verify(shop.active().stock=={"nuts":1,"rings":1} and not shop.active().sales and not shop.porter.spent
		and shop.order.stage==Market.Store.Walk.WALK and not store.players.host.story.bag
		and store.players.host.story.coins==Market.START_COIN,"goods, customer, clock and both sides of the trade roll back")
	verify(store.save_game()==OK and FileAccess.get_file_as_string(store.path+".bak")==before,"keep the pre-sale backup intact")

# Change only the version in a funded checkpoint. An older writer
# could not have produced these fields. Do not erase a book while
# keeping the corresponding debit or a bag with its stock removed.
func _damaged_version() -> void:
	var owner := Solo.new()
	var leases := Solo.Homes.new()
	var shop := Solo.Store.new()
	var sky := Clock.new()
	sky.seconds = Solo.Store.BREAK
	owner.bag = {"nuts":1}
	verify(leases.claim("host","clover",owner,sky.day,false) and shop.act("host",owner,"claim","",sky)
		and shop.act("host",owner,"stock","nuts",sky),"one lease and one stocked unit for version recovery")
	owner.saved_homes = leases.records.duplicate(true)
	owner.saved_wares = shop.snapshot()
	owner.saved_time = sky.snapshot()
	var path := SLOT+".solo"
	verify(owner.save(path)==OK,"make a coherent personal checkpoint")
	var solo := FileAccess.get_file_as_string(path)
	var world := Save.new()
	world.path = SLOT+".party"
	verify(world.load_game()==OK,"fresh hosted checkpoint")
	world.shared = owner.snapshot()
	world.world = sky.snapshot()
	world.homes = owner.saved_homes
	world.wares = owner.saved_wares
	world.players.host = {story=owner.snapshot(),position=[0,0,2.83],yaw=0.,cooldowns={}}
	verify(world.save_game()==OK,"make a matching hosted checkpoint")
	var hosted := FileAccess.get_file_as_string(world.path)
	# Oak uses identical ledger fields. Its records must continue to load.
	# Test the three incompatible formats by their actual writer versions.
	for offset in [0,1,2]:
		var personal: Dictionary = JSON.parse_string(solo)
		var group: Dictionary = JSON.parse_string(hosted)
		personal.version = Solo.FIRST_WARES-offset
		group.version = Save.FIRST_WARES-offset
		for home_only in [false,true] if offset==2 else [false]:
			if home_only:
				personal.erase("wares")
				group.erase("wares")
			var sample := path+str(offset)+str(home_only)
			var store := Save.new()
			store.path = sample+".coop"
			_write(sample,JSON.stringify(personal))
			_write(store.path,JSON.stringify(group))
			var bad := Solo.new()
			bad.restore(sample)
			verify(bad.save_locked and bad.save(sample)!=OK and store.load_game()==ERR_FILE_CORRUPT and store.save_game()!=OK,
				"inconsistent ledger versions lock both primaries without backups")
			_write(sample+".bak",solo)
			_write(store.path+".bak",hosted)
			var restored := Solo.new()
			restored.restore(sample)
			verify(restored.recovered and restored.coins==owner.coins and restored.bag.is_empty()
				and restored.saved_homes.host.id=="clover" and restored.saved_wares.accounts.host.stock.nuts==1
				and restored.save(sample)==OK and FileAccess.get_file_as_string(sample+".bak")==solo,
				"restore the personal wallet, key and stock without rotating the good backup")
			verify(store.load_game()==OK and store._recovered and store.players.host.story.coins==owner.coins
				and store.homes.host.id=="clover" and store.wares.accounts.host.stock.nuts==1
				and store.save_game()==OK and FileAccess.get_file_as_string(store.path+".bak")==hosted,
				"restore the hosted wallet, key and stock without rotating the good backup")
	for invalid in [[],{"rings":1},{"apple":-1},{"shell":.5},{"lavender":Goods.GATHER_MS+1}]:
		var edited: Dictionary = JSON.parse_string(solo)
		edited.cooldowns = invalid
		_write(path,JSON.stringify(edited))
		var damaged := Solo.new()
		damaged.restore(path)
		verify(damaged.save_locked,"reject invalid personal pickup timers "+str(invalid))

func _recovery() -> void:
	var previous := FileAccess.get_file_as_string(BACKUP)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	var store := _slot()
	data.players[guest].story.bag.apple = 1.5
	_write(SLOT,JSON.stringify(data))
	verify(store.load_game() == OK and not store.warning.is_empty() and store.players.host.story.coins == 500 and
			not store.players[guest].story.bag.has("apple"),"a corrupt guest restores the whole pre-trade backup")
	verify(store.save_game() == OK and FileAccess.get_file_as_string(BACKUP) == previous,
			"recovery keeps the good backup intact")
	data = JSON.parse_string(previous)
	data.world.seconds = Clock.DAY_SECONDS
	_write(SLOT,JSON.stringify(data))
	verify(store.load_game() == OK and not store.warning.is_empty(),"recover invalid clock from backup")
	data = JSON.parse_string(previous)
	data.players[guest].story.version = Market.VERSION+1
	_write(SLOT,JSON.stringify(data))
	verify(store.load_game() != OK and store.save_game() != OK,
			"a newer character format also protects the entire world")
	data.version = Save.VERSION+1
	var newer := JSON.stringify(data)
	_write(SLOT,newer)
	verify(store.load_game() != OK and store.save_game() != OK and store.players.is_empty() and
			FileAccess.get_file_as_string(SLOT) == newer,"newer primary blocks rollback and writes")
	_write(SLOT,"{")
	_write(BACKUP,"{")
	verify(store.load_game() != OK and store.save_game() != OK and not store.warning.is_empty() and
			FileAccess.get_file_as_string(SLOT) == "{" and FileAccess.get_file_as_string(BACKUP) == "{",
			"two damaged files stay untouched")
