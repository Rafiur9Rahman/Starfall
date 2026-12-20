extends Node
## Autoload in disposable playtests only. Measurements reset after each read.
const Story := preload("res://room_3d/market_story.gd")
const PRECISION := .01
const IDLE_TIMEOUT := 100
var closest := INF
var farthest := 0.0
var peak_speed := 0.0
var nearest_walker := INF
var idle := 0.0

func _ready() -> void:
	var story := Story.new()
	story.outside = OS.get_environment("ORACLE_MCP_START") == "street"
	# Door routes begin on the reception rug, one floor below the new start.
	var rug := preload("res://room_3d/traveller.gd").SPAWN
	story.indoor_point = [rug.x,rug.y,rug.z]
	story.save(Story.SAVE)

func _process(delta: float) -> void:
	idle += delta
	if idle >= IDLE_TIMEOUT:
		get_tree().quit()
		return
	var room = get_tree().current_scene
	if not room or not room.is_node_ready():
		return
	var distance := _distance(room)
	closest = minf(closest, distance)
	farthest = maxf(farthest, distance)
	peak_speed = maxf(peak_speed, room.actor.velocity.length())
	if room.outside:
		for person in room.town.walkers:
			nearest_walker = minf(nearest_walker, room.actor.position.distance_to(person.npc.position))

func _distance(room) -> float:
	var aim: Vector3 = room.orbit.focus + Vector3.UP * room.orbit.TARGET_Y
	return room.orbit.lens.position.distance_to(aim)

func sample() -> Dictionary:
	var room = get_tree().current_scene
	if not room or not room.is_node_ready():
		return {"loading":true}
	var cam = room.orbit
	var p: Vector3 = room.actor.position
	var current := _distance(room)
	var data := {
		"scene":room.name, "area":room.town.district() if room.outside else "Shop",
		"x":snappedf(p.x,PRECISION), "z":snappedf(p.z,PRECISION),
		"peakSpeed":snappedf(peak_speed,PRECISION), "yaw":roundi(rad_to_deg(cam.yaw)),
		"pitch":roundi(-cam.lens.rotation_degrees.x), "zoom":snappedf(cam.desired_distance,PRECISION),
		"actual":snappedf(current,PRECISION), "min":snappedf(minf(closest,current),PRECISION),
		"max":snappedf(maxf(farthest,current),PRECISION), "door":snappedf(room.passage.amount,PRECISION),
		"seated":room.sitting, "talk":room.town.chatting, "coins":room.story.coins,"wallet":room.Story.Money.wallet(room.story.coins),
		"hint":room.hints.text.text if room.hints.bar.visible else ""
	}
	if nearest_walker != INF:
		data["npcMin"] = snappedf(nearest_walker,PRECISION)
	closest = INF
	farthest = 0
	peak_speed = 0
	nearest_walker = INF
	idle = 0
	return data
