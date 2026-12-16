extends Node
## File-level co-op checks. Run only in a fresh StarfallChecks- profile.
const Save := preload("res://room_3d/party_save.gd")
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
	if failures == 0:
		_recovery()
	verify(not FileAccess.file_exists(Market.SAVE) and not FileAccess.file_exists(Save.SAVE),
			"neither the solo slot nor the real hosted slot was used")
	print("PARTY SAVE failures: ",failures)
	get_tree().quit(int(failures>0))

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
	verify(Goods.exchange(host,visitor,{item="apple",qty=1,coins=0},{item="",qty=0,coins=2}),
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
	verify(a.coins == 7 and b.story.coins == 3 and a.bag.apple == 1 and b.story.bag.apple == 1 and
			b.story.bag.apple is int and b.story.coins is int,"both sides of the trade survive together")
	verify(fresh.shared.permit == Market.READING and a.gifted and not b.story.gifted and
			b.story.equipped == "pin","shared permit and independent ownership")
	verify(b.story.outside and b.position[0] == -2.5 and b.yaw == 0.125 and b.cooldowns.shell == 700 and
			b.cooldowns.shell is int,"location, facing and remaining gathering cooldown")
	verify(fresh.world.day is int and fresh.world.seed is int and fresh.world.day == 7 and
			fresh.world.seed == Clock.MAX_SEED and absf(fresh.world.seconds-store.world.seconds)<0.000001,
			"forecast and time just before midnight")
	var original := FileAccess.get_file_as_string(SLOT)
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

func _recovery() -> void:
	var previous := FileAccess.get_file_as_string(BACKUP)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	var store := _slot()
	data.players[guest].story.bag.apple = 1.5
	_write(SLOT,JSON.stringify(data))
	verify(store.load_game() == OK and not store.warning.is_empty() and store.players.host.story.coins == 5 and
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
