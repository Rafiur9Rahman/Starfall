extends RefCounted
## A single, opt-in hazard, on Fern Hollow's dirt trail. The herd's own
## senses, pursuit, committed strike and alarm remain the only source of harm.
const Diary := preload("res://room_3d/life_diary.gd")
const Plan := Diary.Plan
const Sites := Diary.Paths.K.Sites
const Pack := preload("res://room_3d/wild_pack.gd")
const FENN := Plan.BELL
const SITE := Plan.HOLLOW
# Only a target to the herd. This is never a player, fighter or loot owner.
const KEEPER := 100
const AID_RANGE := 2.85
const WITNESS := 18.
const EYE := 1.2
const NEARBY := "Fenn is hurt   ·   Get close and press A or E to help"
const SAVED := "Fenn’s on the mend. The bell can wait."
const DEATH := "Fenn has died. Orla will tend the bell and the stall."
var world

func build(life) -> void:
	world = life

func known(time:float) -> bool:
	var herd:Pack = world.room.training.field.wildlife.groups[SITE]
	var at := time/Plan.Day.SPEED
	return herd.alarm_until-Pack.ALERT<=at and herd.disturbed(at) and herd.living()>0

# The endangered target only exists in an observed, agitated clearing.
# A passer-by on the stone road cannot bring danger into town.
func target(group:Pack,now:float) -> Vector3:
	if group.site!=SITE or not group.disturbed(now) or not world.actors.has(FENN):
		return Vector3.INF
	var d:Diary = world.table.people[FENN]
	if d.stage!=Diary.RING and (d.stage!=Diary.HURT or d.care.observed<Plan.AID_SECONDS):
		return Vector3.INF
	var p:Vector3 = world.actors[FENN].npc.position
	if not Sites.within(SITE,p) or not _observed(p):
		return Vector3.INF
	return p

func _clear(a:Vector3,b:Vector3) -> bool:
	var actor:CharacterBody3D = world.actors[FENN].npc
	var excludes:Array[RID] = [actor.get_rid()]
	for body in world.room.training.field.wildlife.proxies:
		excludes.append(body.get_rid())
	var query := PhysicsRayQueryParameters3D.create(a,b,world.town.STREET,excludes)
	return actor.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func clear_to(unit,origin:Vector3) -> bool:
	return unit.site==SITE and world.actors.has(FENN) and _clear(origin,
			world.actors[FENN].npc.position+Vector3.UP*EYE)

func _observed(at:Vector3) -> bool:
	for viewer:Vector3 in world._viewers:
		if at.distance_squared_to(viewer)<=WITNESS*WITNESS and _clear(at+Vector3.UP*EYE,viewer+Vector3.UP*EYE):
			return true
	return false

func _notify(at:Vector3,text:String) -> void:
	var room = world.room
	if world.town.party_active:
		for slot in room.party.play.members:
			var body = room.party.play.members[slot].body
			if body.outside and at.distance_to(body.actor.position)<WITNESS:
				room.party.cue(slot,"notice",text)
		room.party.progress.request_save()
	else:
		room.hud.notify(text)
		room._save()

func strike(unit,now:float) -> void:
	if unit.site!=SITE or not unit.strike or unit.hp<=0 or world.town.party_guest:
		return
	var pack:Pack = world.room.training.field.wildlife.groups[SITE]
	var p := target(pack,now)
	if not p.is_finite() or unit.target!=KEEPER:
		return
	var d:Diary = world.table.people[FENN]
	var at:float = world.room.world_time.elapsed_seconds()
	if d.stage==Diary.RING:
		d.hurt(at)
		_notify(p,NEARBY)
	elif d.stage==Diary.HURT and d.care.observed>=Plan.AID_SECONDS:
		# A timer alone cannot kill. A second real strike is required
		# after 35 observed seconds in a still-hostile clearing.
		d.lost(at)
		world.public_life.refresh(world.table)
		_notify(p,DEATH)

func observe(d:Diary,dt:float) -> void:
	if d.stage!=Diary.HURT or dt<=0. or not world.actors.has(FENN):
		return
	var p:Vector3 = world.actors[FENN].npc.position
	if _observed(p) and known(world.room.world_time.elapsed_seconds()):
		d.care.observed = minf(d.care.observed+dt,Plan.AID_SECONDS)

func reachable(body) -> bool:
	if not body.outside or body.ride.mounted or body.occupied or not world.actors.has(FENN):
		return false
	var actor = world.actors[FENN]
	if actor.stage!=Diary.HURT or actor.npc.position.distance_to(body.actor.position)>AID_RANGE:
		return false
	return _clear(body.actor.position+Vector3.UP*EYE,actor.npc.position+Vector3.UP*EYE)

func help(body,story) -> bool:
	if world.town.party_guest or not reachable(body):
		return false
	var d:Diary = world.table.people[FENN]
	if d.stage!=Diary.HURT:
		return false
	var room = world.room
	for f in room.training.field.fighters.values():
		if f.actor==body.actor and f.poise<=0.:
			return false
	d.assisted(room.world_time.elapsed_seconds(),true)
	var record:Dictionary = story.memories.mark(FENN,room.world_time.day)
	record.shared = true
	record.rescue = d.round_id
	_notify(body.actor.position,SAVED)
	return true
