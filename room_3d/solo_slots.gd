extends "res://room_3d/save_index.gd"
## Only validating and presenting a slot needs the story and road libraries.
const Story := preload("res://room_3d/market_story.gd")
const Clock := preload("res://room_3d/world_time.gd")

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
