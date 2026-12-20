extends RefCounted
## The original file remains slot one. The directory is the index, so a
## damaged list can never hide other journeys or make a slot look vacant.
const Looks := preload("res://room_3d/character_look.gd")
const Story := preload("res://room_3d/market_story.gd")
const Clock := preload("res://room_3d/world_time.gd")
const PREFIX := "starfall_market_"
const FIRST := 1
const PER_PAGE := 4

static func path(number: int) -> String:
	if number < FIRST:
		return ""
	return Story.SAVE if number == FIRST else "user://%s%d.json" % [PREFIX,number]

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

static func describe(number: int, fallback: Dictionary) -> Dictionary:
	var save := Story.new()
	var message := save.restore(path(number))
	var slot := "Save %d" % number
	if not occupied(number) or save.save_locked or message == "" and not FileAccess.file_exists(path(number)):
		var reason := "Needs a newer version" if message.begins_with("Newer") else "Couldn’t read this save"
		return {title=slot,detail=reason+"   ·   Files kept safe",locked=true}
	var clock := Clock.new()
	if save.saved_time:
		clock.restore(save.saved_time)
	var appearance: Dictionary = save.traveller
	if appearance.is_empty():
		appearance = Looks.legacy_player() if number==FIRST else fallback
	var who: String = appearance.name
	var origin: String = Story.Evening.BACKGROUNDS.get(save.evening.origin,"New arrival")
	var where := "Lantern Market" if save.outside else "Sleeping Stag"
	if save.outside and save.street_point.size()==3:
		var p := Vector2(save.street_point[0],save.street_point[1])
		const Road := preload("res://room_3d/suncrest_route.gd")
		if Road.contains(p):
			where = Road.district(p)
	if save.in_guild:
		where = "Guild"
	elif save.in_tavern:
		where = "Starling"
	elif save.shop_id:
		where = Story.Shops.NAMES.get(save.shop_id,save.shop_id.capitalize())
	if save.recovered:
		where = "Backup"
	var title := "%s   ·   %s" % [who,origin]
	var detail := "%s   ·   Day %d, %02d:%02d   ·   %s" % [slot,clock.day,
			int(clock.hour()),int(clock.seconds/60.0)%60,where]
	return {title=title,detail=detail,locked=false,look=appearance,coins=save.coins}
