extends RefCounted
## The original file remains slot one. The directory is the index, so a
## damaged list can never hide other journeys or make a slot look vacant.
const Looks := preload("res://room_3d/character_look.gd")
const HOSTED := "user://starfall_coop.json"
const PREFIX := "starfall_market_"
const FIRST := 1
const PER_PAGE := 4

static func path(number: int) -> String:
	if number < FIRST:
		return ""
	return Looks.LEGACY_GAME if number == FIRST else "user://%s%d.json" % [PREFIX,number]

static func occupied(number: int) -> bool:
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path(number)+suffix):
			return true
	return false

static func numbers() -> Array[int]:
	var found: Array[int] = []
	for filename in DirAccess.get_files_at("user://"):
		var base := filename.trim_suffix(".bak").trim_suffix(".tmp")
		var number := FIRST
		if base.begins_with(PREFIX):
			var digits := base.trim_prefix(PREFIX).trim_suffix(".json")
			if not digits.is_valid_int():
				continue
			number = digits.to_int()
		if number >= FIRST and path(number).get_file() == base and number not in found:
			found.append(number)
	found.sort_custom(func(a: int,b: int):
		var left := _modified(a)
		var right := _modified(b)
		return a>b if left==right else left>right)
	return found

static func _modified(number: int) -> int:
	var primary := path(number)
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(primary+suffix):
			return FileAccess.get_modified_time(primary+suffix)
	return 0

static func next_free() -> int:
	var ids := numbers()
	var next := FIRST if ids.is_empty() else int(ids.max())+1
	while occupied(next):
		next += 1
	return next

static func has_host(path_name:=HOSTED) -> bool:
	return FileAccess.file_exists(path_name) or FileAccess.file_exists(path_name+".bak")
