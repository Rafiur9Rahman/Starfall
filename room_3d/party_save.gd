extends RefCounted
## One local checkpoint for the whole hosted town. A settled trade is saved on
## both sides together. Slots, peer IDs, seats and pending offers never persist.
const Market := preload("res://room_3d/party_market.gd")
const Goods := preload("res://room_3d/goods.gd")
const Forage := preload("res://room_3d/forage.gd")
const WorldTime := preload("res://room_3d/world_time.gd")
const Index := preload("res://room_3d/save_index.gd")
const SAVE := Index.HOSTED
const VERSION := 31
const FIRST_OAK := 30
const FIRST_WARES := 29
const FIRST_HOMES := 28
const FIRST_DEPTHS := 27
const FIRST_LIVING := 24
const FIRST_HABITATS := 22
const HOST := "host"
const SHA256_LENGTH := 64
const RECORD_KEYS := ["story","position","yaw","cooldowns"]
const WORLD_KEYS := ["day","seconds","seed"]
const SAVE_KEYS := ["version","world","shared","players","habitats","living","depths","homes","wares"]

var path := SAVE
var players: Dictionary = {}
var shared: Dictionary = {}
var world: Dictionary = {}
var habitats := []
var depths := Market.DepthLog.new().snapshot()
var living := {}
var homes := {}
var wares := Market.Store.new().snapshot()
var warning := ""
var _loaded_path := ""
var _recovered := false
var _market := Market.new()

func _valid_id(id: Variant) -> bool:
	# GDScript uses a StringName key for players.host, JSON reads a String.
	if not (id is String or id is StringName):
		return false
	var key := String(id)
	if key == HOST:
		return true
	if key.length() != SHA256_LENGTH:
		return false
	for ch in key:
		if ch not in "0123456789abcdef":
			return false
	return true

func _finite(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)

func _valid_record(record: Variant) -> bool:
	if not record is Dictionary or record.size() != RECORD_KEYS.size() or not record.has_all(RECORD_KEYS):
		return false
	var point = record.position
	if not point is Array or point.size() != 3 or not _finite(record.yaw):
		return false
	for value in point:
		if not _finite(value):
			return false
	# The host also checks floor clearance against the current town geometry.
	return Vector3(point[0],point[1],point[2]).is_finite() and Goods.valid_cooldowns(record.cooldowns)

func _newer(version: Variant, supported: int) -> bool:
	return (version is float or version is int) and version > supported

func _check(data: Dictionary) -> Error:
	if _newer(data.get("version"),VERSION):
		return ERR_FILE_UNRECOGNIZED
	if data.size() != SAVE_KEYS.size() or not data.has_all(SAVE_KEYS) or not (
			Goods.valid_count(data.version,VERSION) and data.version == VERSION):
		return ERR_FILE_CORRUPT
	if not Market.Wildlife.valid(data.habitats) or not Market.Lives.valid(data.living,data.world):
		return ERR_FILE_CORRUPT
	if not Market.DepthLog.valid(data.depths,data.habitats):
		return ERR_FILE_CORRUPT
	if not WorldTime.valid(data.world) or data.world.size() != WORLD_KEYS.size():
		return ERR_FILE_CORRUPT
	if not data.players is Dictionary or not data.players.has(HOST):
		return ERR_FILE_CORRUPT
	if not Market.Homes.valid(data.homes,data.players) or not Market.Store.valid(data.wares,data.world,data.players):
		return ERR_FILE_CORRUPT
	var stories := [data.shared]
	for id in data.players:
		if not _valid_id(id) or not _valid_record(data.players[id]):
			return ERR_FILE_CORRUPT
		stories.append(data.players[id].story)
	var story_fields := _market.snapshot().size()
	for story in stories:
		if not story is Dictionary:
			return ERR_FILE_CORRUPT
		if _newer(story.get("version"),Market.VERSION):
			return ERR_FILE_UNRECOGNIZED
		if story.size() != story_fields or not _market._valid(story):
			return ERR_FILE_CORRUPT
		if not Market.DepthLog.backed(data.depths,story.finds):
			return ERR_FILE_CORRUPT
	var manifests := []
	for record in data.players.values():
		manifests.append(record.story.guild.tin)
	if not Market.Order.Tin.manifest_matches(data.shared.guild.tin,manifests):
		return ERR_FILE_CORRUPT
	return OK

# JSON numbers arrive as floats. Restore native integers only after checking
# the entire file, so malformed quantities cannot be rounded into valid ones.
func _decode_story(data: Dictionary) -> Dictionary:
	_market.apply_personal(data)
	_market.outside = data.outside
	_market.in_guild = data.in_guild
	_market.in_tavern = data.in_tavern
	_market.shop_id = data.shop_id
	return _market.snapshot()

func load_game() -> Error:
	_loaded_path = ""
	_recovered = false
	warning = ""
	players = {}
	shared = {}
	world = {}
	habitats = []
	depths = Market.DepthLog.new().snapshot()
	living = {}
	homes = {}
	wares = Market.Store.new().snapshot()
	if path.is_empty():
		warning = "No co-op save location."
		return ERR_INVALID_PARAMETER
	var found := false
	for file in [path,path+".bak"]:
		if not FileAccess.file_exists(file):
			continue
		found = true
		var reader := FileAccess.open(file,FileAccess.READ)
		if not reader:
			warning = "Couldn't open the co-op save. Check file access before hosting."
			return FileAccess.get_open_error()
		var source := reader.get_as_text()
		reader.close()
		var parser := JSON.new()
		if parser.parse(source) != OK or not parser.data is Dictionary:
			continue
		var data: Dictionary = parser.data
		if Goods.valid_count(data.get("version"),VERSION-1) and data.version >= 1 and (
				data.get("players") is Dictionary and data.get("shared") is Dictionary):
			# A damaged version number must never make us discard an existing
			# till, lease or deed by applying the defaults for an older world.
			if (data.version<FIRST_WARES and data.has("wares")) or (data.version<FIRST_HOMES and data.has("homes")):
				continue
			if data.version==FIRST_WARES and data.shared.get("version")!=Market.FIRST_WARES:
				continue
			# Upgrade in memory. Preserve the original backup until a verified save.
			if data.version==FIRST_OAK and data.shared.get("version")!=Market.FIRST_OAK:
				continue
			if data.version==FIRST_HABITATS:
				if not Market.Wildlife.move_habitats(data.get("habitats")):
					continue
			elif data.version<FIRST_HABITATS:
				data.habitats = []
			if data.version<FIRST_LIVING:
				data.living = {}
			if data.version<FIRST_DEPTHS:
				data.depths = Market.DepthLog.from_trails(data.get("habitats"),data.get("world"))
			if data.version<FIRST_HOMES:
				data.homes = {}
			if data.version<FIRST_WARES:
				data.wares = Market.Store.new().snapshot()
			Market.upgrade(data.shared)
			for record in data.players.values():
				if record is Dictionary and record.get("story") is Dictionary:
					if data.version<=FIRST_HABITATS and record.story.get("outside")==true:
						Market.Wildlife.move_visitor(record.get("position"),2)
					Market.upgrade(record.story)
			data.version = VERSION
		var status := _check(data)
		if status == ERR_FILE_UNRECOGNIZED:
			warning = "This co-op world needs a newer version of Starfall."
			return status
		if status != OK:
			continue
		world = {day=int(data.world.day), seconds=float(data.world.seconds), seed=int(data.world.seed)}
		habitats = data.habitats
		depths = data.depths
		homes = data.homes
		wares = data.wares
		living = data.living
		shared = _decode_story(data.shared)
		players = data.players
		for record in players.values():
			record.story = _decode_story(record.story)
			for item in record.cooldowns:
				record.cooldowns[item] = int(record.cooldowns[item])
		_recovered = file != path
		if _recovered:
			warning = "Restored the previous co-op checkpoint."
		_loaded_path = path
		return OK
	if found:
		warning = "Couldn't read the co-op world or its backup. Both files have been preserved."
		return ERR_FILE_CORRUPT
	_loaded_path = path
	return OK

func save_game() -> Error:
	if _loaded_path.is_empty() or path != _loaded_path:
		warning = "Save location changed. Kept the previous co-op checkpoint."
		return ERR_FILE_NO_PERMISSION
	var data := {version=VERSION,world=world,shared=shared,players=players,habitats=habitats,living=living,depths=depths,homes=homes,wares=wares}
	var err := _check(data)
	if err != OK:
		warning = "Invalid co-op checkpoint. Kept the previous save."
		return err
	warning = "Couldn't write the co-op checkpoint. Check disk space and file access."
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	# Preserve fractional seconds even on the last frame before midnight.
	var written := file.store_string(JSON.stringify(data,"",false,true))
	file.flush()
	err = file.get_error()
	file.close()
	if not written or err != OK:
		return ERR_FILE_CANT_WRITE
	# If recovery used .bak, keep it intact until a good primary exists again.
	if not _recovered and FileAccess.file_exists(path):
		err = DirAccess.rename_absolute(path,path+".bak")
		if err != OK:
			return err
	err = DirAccess.rename_absolute(path+".tmp",path)
	if err == OK:
		_recovered = false
		warning = ""
	return err
