extends RefCounted
## One player and one resident. The host dates an exchange when it starts,
## so leaving a dialogue open across midnight cannot count two visits.
const WorldTime := preload("res://room_3d/world_time.gd")
const Goods := preload("res://room_3d/goods.gd")
const FAMILIAR := 3
const FRIEND := 5
const GOOD_FRIEND := 8
const CLOSE := 12
enum Stage { NEW, MET, REGULAR, FRIENDS, TRUSTED, CLOSE_FRIENDS }

var days := 0
var last_day := 0
var visit_day := 1

func contact() -> void:
	if last_day != visit_day:
		days = mini(days + 1, WorldTime.MAX_DAY)
		last_day = visit_day

func stage(shared: bool, followed_through: bool, personal_story: bool) -> Stage:
	if shared and days >= FRIEND:
		if followed_through and days >= GOOD_FRIEND:
			return Stage.CLOSE_FRIENDS if personal_story and days >= CLOSE else Stage.TRUSTED
		return Stage.FRIENDS
	if days >= FAMILIAR:
		return Stage.REGULAR
	return Stage.MET if days else Stage.NEW

static func valid_dates(data: Dictionary) -> bool:
	return Goods.valid_count(data.get("days"),WorldTime.MAX_DAY) and \
		Goods.valid_count(data.get("last_day"),WorldTime.MAX_DAY) and \
		(data.days == 0) == (data.last_day == 0)
