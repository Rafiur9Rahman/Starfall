extends RefCounted
## Invitation, not an escort job. A resident keeps their own pace. The host
## checks only participating players on this leg. Partial walks are ephemeral.
const Talk := preload("res://room_3d/life_talk.gd")
const Diary := Talk.Diary
const TOGETHER := 6.
var _walks := {}

func joined(story,d:Diary) -> bool:
	return _walks.has(story) and _walks[story].who==d.who

func begin(world,d:Diary,body,story) -> String:
	if not body.outside or body.ride.mounted or body.occupied:
		return "On foot with me? I’m going the slow way."
	var start:float = world.table.now
	_walks[story] = {who=d.who,leg=d.route,trip=d.round_id,day=world.room.world_time.day,
			metres=d.clock.metres(start)}
	return "Come along. Keep me company for the next %d metres."%int(Talk.WALK_METRES)

func clear() -> void:
	_walks.clear()

# Use the actual server-side story object, never a seat or character name.
func tick(world,jump:bool) -> void:
	if _walks.is_empty():
		return
	if jump:
		clear()
		return
	var room = world.room
	for story in _walks.keys():
		var body = room if story==room.story else null
		var seat := -1
		if world.town.party_active:
			body = null
			for slot in room.party.play.members:
				var member = room.party.play.members[slot]
				if member.story==story:
					body = member.body
					seat = slot
					break
		var walk:Dictionary = _walks[story]
		var d:Diary = world.table.people[walk.who]
		if not body or not body.outside or body.ride.mounted or body.occupied or not d.clock or (
				d.route!=walk.leg or d.round_id!=walk.trip or not world.actors.has(d.who) or
				body.actor.position.distance_to(world.actors[d.who].npc.position)>TOGETHER):
			_walks.erase(story)
			continue
		if d.clock.metres(world.table.now)-walk.metres<Talk.WALK_METRES:
			continue
		_walks.erase(story)
		var r:Dictionary = story.memories.mark(d.who,walk.day)
		r.shared = true
		r.walk = walk.trip
		var note := "%s   ·   Thanks for the company. My feet needed that."%d.who.capitalize()
		if seat<0:
			room.hud.notify(note)
			room._save()
		else:
			room.party.send_market(seat,note)
			room.party.progress.request_save()
