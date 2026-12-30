extends RefCounted
## The authority owns eight small shaft records and at most one physical
## floor per distinct occupied address. Guests materialise only their own.
const Floor := preload("res://room_3d/deep_floor.gd")
const Book := Floor.Book
const Map := Floor.Map
const Keepers := preload("res://room_3d/expeditions/keeper_sites.gd")
const Sites := Map.Sites
const Unit := Floor.Unit
const Fighter := Floor.Fighter
const Terrain := preload("res://room_3d/kingdom.gd")
const UP := Map.BACK_LIFT
const INTERACTION_GAP := .4
const WIRE_RATE := 12.
const DISMOUNT := "Dismount to take the lift."
const READY := "Clear both galleries and ring their bells."
const RETREAT := "The lift caught you. Rest at the landing. Your finds are safe."
enum Action { NONE, ENTER, HOME, UP_ONE, WEST, EAST, OPEN, LOWER, LOCKED, CHALLENGE, CREW }
var room
var book := Book.new()
var active := {}
var counts := PackedInt32Array()
var _repeat := {}
var _last_sent := 0
var _send := 0.
var _dirty := false
var _announce := false
var thresholds := {}

func build(owner) -> void:
	room = owner
	counts.resize(Map.COUNT)

func clock() -> float:
	return room.world_time.elapsed_seconds()/room.world_time.SPEED

func restore(data:Dictionary) -> void:
	for level:Floor in active.values():
		level.retire(room)
	active.clear()
	_repeat.clear()
	book = Book.new()
	book.restore(data,room.world_time.weather_seed)
	_dirty = false
	_last_sent = book.rev
	for pack in room.training.field.wildlife.groups:
		counts[pack.site] = mini(pack.toll,Map.TOLL)
		book.open(pack.site,pack.toll,clock())
	_rebuild_thresholds()
	_announce = true

func _rebuild_thresholds() -> void:
	# Each unlocked verge has a small static footprint, even if its nearest
	# observer is a guest. Only a local approach needs a decorative model.
	for site in Map.COUNT:
		if not book.shafts[site].floor:
			if thresholds.has(site):
				thresholds[site].queue_free()
				thresholds.erase(site)
		elif not thresholds.has(site):
			var door:Node3D = room.kit.group(room.town,"Archway",Terrain.ground(Map.arch(site)))
			door.rotation.y = 0. if Map.direction(site).y else PI*.5
			var arch:StaticBody3D = room.town._block(door,Vector3(3.48,2.36,.42))
			arch.position.z = -.13
			for side in [-1.,1.]:
				var flank:StaticBody3D = room.town._block(door,Vector3(1.64,1.22,1.72))
				flank.position.x = side*2.39
			thresholds[site] = door

func local() -> int:
	return Map.at(room.actor.position) if room.outside else Map.NONE

func floor_at(key:int) -> Floor:
	if not book.accessible(key):
		return null
	if not active.has(key):
		var f := Floor.new()
		f.build(room,book,key)
		active[key] = f
	return active[key]

func change_of_floor() -> void:
	room.orbit.lodge_camera.take_control()
	room.orbit.pan_time = room.orbit.PAN_TIME
	room.orbit.yaw = 0.
	room.orbit._frame(1.)

func _place(body,slot:int,where:Vector3) -> void:
	var f:Fighter = room.training.field.fighters.get(slot)
	if f:
		f.clear()
	body.ride.release(body)
	body.actor.position = where
	body.actor.velocity = Vector3.ZERO
	body.actor.rotation.y = PI
	body.actor.reset_physics_interpolation()
	if room.training._online():
		room.party.play.members[slot].direction = Vector2.ZERO
	if body==room:
		change_of_floor()

func resume(body,where:Vector3,slot:int) -> bool:
	if not where.is_finite():
		return false
	var key := Map.at(where)
	if not book.accessible(key):
		return false
	# Landing instead of a vulnerable first frame beside a monster.
	floor_at(key)
	_place(body,slot,Map.spawn(key,slot))
	return true

func _note(slot:int,text:String,personal:=false) -> void:
	if room.training._online():
		if personal:
			room.party.send_market(slot,text)
		else:
			room.party.cue(slot,"notice",text)
	else:
		room.hud.notify(text)

func _nearby(site:int,text:String) -> void:
	if room.training._online():
		for slot:int in room.party.play.members:
			var b = room.party.play.members[slot].body
			if b.outside and Sites.zone(b.actor.position)==site:
				_note(slot,text)
	elif room.outside and Sites.zone(room.actor.position)==site:
		_note(0,text)

func fall(site:int,toll:int,now:float) -> void:
	if room.training._guest():
		return
	counts[site] = mini(toll,Map.TOLL)
	_announce = true
	if book.open(site,toll,now):
		_rebuild_thresholds()
		_nearby(site,"The ground rings. "+Map.TITLES[site]+" has opened by the trail.")
	elif toll<Map.TOLL:
		_nearby(site,"A chime underfoot   ·   %d / %d in %s"%[toll,Map.TOLL,Sites.TITLES[site]])

func _mark() -> void:
	_dirty = true
	if room.training._online():
		room.party.progress.request_save()

func _move(slot:int,body,key:int) -> void:
	floor_at(key)
	_place(body,slot,Map.spawn(key,slot))
	var objective := READY
	if not book.at_front(key):
		objective = "Cleared"
	elif book.lit(key)==Map.SEALS:
		objective = "Vault open. Head north."
	elif book.lit(key):
		objective = ("West" if book.lit(key)==2 else "East")+" bell remaining."
	_note(slot,"%s   ·   Floor %d   ·   "%[Map.TITLES[key%Map.COUNT],Map.depth(key)]+objective)
	_mark()

# Normal clears, rewards and lifts stay authoritative. A star only
# appears once this vault is already clear in a single-player room.
func challenge(key:int) -> int:
	if not room.party or room.party.active or not room._solo_running:
		return Keepers.NONE
	if not book.accessible(key) or book.at_front(key):
		return Keepers.NONE
	return Keepers.for_site(key%Map.COUNT)

func _action(body) -> int:
	if not body.outside or body.occupied or body.passage.crossing or body.portal.opening:
		return Action.NONE
	var p:Vector3 = body.actor.position
	var key := Map.at(p)
	if key==Map.NONE:
		var site := Sites.zone(p)
		if site>=0 and Map.feet(p).distance_to(Map.mouth(site))<=Map.REACH and book.shafts[site].floor:
			return Action.ENTER
		return Action.NONE
	if not active.has(key):
		return Action.NONE
	var level:Floor = active[key]
	var here := level.map.from_here(p)
	if here.distance_to(Map.HOME)<=Map.REACH:
		return Action.HOME
	if level.map.level>1 and here.distance_to(UP)<=Map.REACH:
		return Action.UP_ONE
	for i in Map.GUARD:
		if here.distance_to(level.map.bells[i])<=Map.REACH and not book.lit(key)&(1<<i):
			return Action.WEST+i
	if book.lit(key)!=Map.SEALS and absf(here.x)<=Map.HUB.size.x and absf(here.y-Map.DOOR_Z)<=Map.REACH:
		return Action.LOCKED
	if not book.at_front(key):
		if here.distance_to(Map.ALTAR)<=Map.REACH and challenge(key)>=0:
			return Action.CHALLENGE
		if here.distance_to(Map.CACHE)<=Map.REACH:
			return Action.OPEN
		if here.distance_to(Map.HOIST)<=Map.REACH:
			return Action.HOME
		if here.distance_to(Map.DOWN)<=Map.REACH and level.map.level<Map.MAX_DEPTH:
			return Action.LOWER
	var guide := level.company.near(here)
	return Action.CREW+guide if guide>=0 else Action.NONE

func prompt(body,story) -> String:
	var action := _action(body)
	if not action:
		return ""
	var key := Map.at(body.actor.position)
	if action>=Action.CREW:
		var crew = active[key].company
		return "Talk to "+crew.name_of(action-Action.CREW)+"   ·   "+Book.CREWS[crew.crew]
	match action:
		Action.CHALLENGE:
			return "Challenge "+Keepers.NAMES[challenge(key)]+"   ·   Optional"
		Action.ENTER:
			var site := Sites.zone(body.actor.position)
			if body.ride.mounted or body.ride.grace>0.:
				return ""
			return "Enter %s  ·  F%d"%[Map.TITLES[site],book.shafts[site].floor]
		Action.UP_ONE:
			return "Return to F%d"%(Map.depth(key)-1)
		Action.HOME:
			if room.party and room.party.touring:
				return "Dungeon travel"
			return "Lift to "+Sites.TITLES[key%Map.COUNT]
		Action.LOWER:
			return "Descend to F%d"%(Map.depth(key)+1)
		Action.OPEN:
			return "Collect your finds" if story.finds.held else "Inspect empty chest"
		Action.WEST,Action.EAST:
			var i := action-Action.WEST
			return "Ring the "+Map.WINGS[i].to_lower()+" bell" if not book.health(key)[i] else "Inspect the guarded bell"
		Action.LOCKED:
			return "Read the gate inscription"
	return ""

func interact(slot:int,body,story) -> bool:
	if room.training._guest():
		return false
	var action := _action(body)
	var key := Map.at(body.actor.position)
	if not action:
		return key>=0
	if action==Action.ENTER and (body.ride.mounted or body.ride.grace>0.):
		return false
	# Use simulation steps. A slow render or accelerated check must not
	# change how long two distinct interactions are held apart.
	var tick := Engine.get_physics_frames()
	if _repeat.get(slot,0)>tick:
		return true
	_repeat[slot] = tick+ceili(INTERACTION_GAP*Engine.physics_ticks_per_second)
	if action>=Action.CREW:
		_note(slot,active[key].company.greeting(action-Action.CREW))
		return true
	match action:
		Action.ENTER:
			var site := Sites.zone(body.actor.position)
			_move(slot,body,Map.id(site,book.shafts[site].floor))
		Action.CHALLENGE:
			if slot==0 and body==room:
				room.party.challenge(challenge(key))
		Action.UP_ONE:
			_move(slot,body,key-Map.COUNT)
		Action.HOME:
			if room.party and room.party.touring:
				room.party._pause()
				return true
			var site := key%Map.COUNT
			_place(body,slot,Terrain.ground(Map.landing(site,slot)))
			_note(slot,"Back at "+Sites.TITLES[site])
			_mark()
		Action.LOWER:
			_move(slot,body,key+Map.COUNT)
		Action.OPEN:
			if story.finds.held.is_empty():
				_note(slot,"No unclaimed finds. Only those in the vault at the fall of the keeper earn a share.")
			else:
				_note(slot,story.finds.collect(story),true)
				_mark()
		Action.WEST,Action.EAST:
			var i := action-Action.WEST
			if book.ring(key,i):
				active[key].refresh(room,book)
				_report(key,"The vault gate has opened." if book.lit(key)==Map.SEALS else Map.WINGS[i]+" bell lit. One to go.")
				_mark()
			else:
				_note(slot,"Defeat the "+active[key].name_of(i)+" first.")
		Action.LOCKED:
			_note(slot,"Two bells hold this gate. One stands in each side gallery.")
	return true

func _report(key:int,note:String) -> void:
	for slot:int in room.training.field.fighters:
		if Map.at(room.training.field.fighters[slot].actor.position)==key:
			_note(slot,note)

func contacts(f:Fighter) -> Array:
	var p := f.actor.position
	var key := Map.at(p)
	var level:Floor = active.get(key)
	if level:
		var i := level.map.zone(level.map.from_here(p))
		if i>=0 and level.accessible(i,p):
			return [Map.foe(key,i)]
	return []

func centre(id:int,lead:=0.) -> Vector3:
	var level:Floor = active.get(Map.arena(id))
	return level.centre(Map.index(id),lead) if level else Vector3.ZERO

func size(id:int) -> Vector3:
	return active[Map.arena(id)].size(Map.index(id))

func name_of(id:int) -> String:
	var level:Floor = active.get(Map.arena(id))
	return level.name_of(Map.index(id)) if level else "Keeper"

func hit(f:Fighter,id:int,amount:int) -> void:
	if room.training._guest() or id not in contacts(f):
		return
	var key := Map.arena(id)
	var i := Map.index(id)
	if not book.hit(key,i,amount):
		return
	var level:Floor = active[key]
	level.refresh(room,book)
	if book.health(key)[i]:
		return
	_mark()
	if i!=Map.GUARD:
		_report(key,"The "+Map.WINGS[i].to_lower()+" bell is free. Ring it to lift the gate.")
		return
	for slot:int in room.training.field.fighters:
		var fighter:Fighter = room.training.field.fighters[slot]
		var p := fighter.actor.position
		if Map.at(p)!=key:
			continue
		if level.map.zone(level.map.from_here(p))!=Map.GUARD or fighter.poise<=0.:
			_note(slot,"The guardian fell. The vault is safe.")
			continue
		var story = room.party.play.members[slot].story if room.training._online() else room.story
		story.finds.earn(level.map)
		_note(slot,"Vault clear   ·   Your "+Book.Goods.ITEMS[level.map.reward].name+" awaits in the chest.",true)

func strike(level:Floor,unit:Unit,slot:int,direction:Vector2,power:int,echo:=false) -> void:
	var f:Fighter = room.training.field.fighters.get(slot)
	if not f or f.poise<=0. or Map.at(f.actor.position)!=level.map.key:
		return
	var normal := Floor.plane(direction)
	var point := f.actor.position+Vector3.UP*Fighter.FOCUS_HEIGHT
	var block := f.guarded() and f.actor.basis.z.dot(-normal)>=Floor.FRONT
	if block:
		f.guard_kick(0)
		point = f.rig.guard.face()
	else:
		power = room.training.arms.incoming(f,power,point-normal,echo,echo)
		block = power==0
		if power>0:
			if room.party and room.party.touring and room.party.protected and slot==0:
				power = mini(power,maxi(0,ceili(f.poise)-1))
			f.hurt(power)
	room.training.field.landed.emit(unit.id,slot,Fighter.SWORD,0,0 if block else power,point,normal,block)
	if f.poise<=0.:
		_place(room.training._body(slot),slot,Map.spawn(level.map.key,slot))
		_note(slot,RETREAT)
		_mark()

func packet() -> Dictionary:
	return {log=book.snapshot(),counts=counts.duplicate(),seed=book.world_seed}

func receive(data:Dictionary) -> void:
	if not room.training._guest() or not data.get("counts") is PackedInt32Array or data.counts.size()!=Map.COUNT:
		return
	if not data.get("seed") is int or data.seed<1 or data.seed>Book.Clock.MAX_SEED:
		return
	if not data.get("log") or not Book.valid(data.log):
		return
	for i in Map.COUNT:
		if data.counts[i]<0 or data.counts[i]>Map.TOLL or (data.counts[i]==Map.TOLL)!=(data.log.shafts[i].floor>0):
			return
	counts = data.counts
	# A travel cut and the clock replicate on different channels. A
	# late weather update must never change an already surveyed floor.
	book.restore(data.log,data.seed)
	_rebuild_thresholds()
	room.hud.papers.update_posting()
	for level:Floor in active.values():
		level.refresh(room,book)

func receive_pose(key:int,data:PackedFloat32Array) -> void:
	if room.training._guest() and local()==key and book.accessible(key):
		floor_at(key).receive(data)

func _occupied() -> Dictionary:
	var result := {}
	if room.training._guest():
		var key := local()
		if book.accessible(key):
			result[key] = {}
	else:
		for slot:int in room.training.field.fighters:
			var f:Fighter = room.training.field.fighters[slot]
			var key := Map.at(f.actor.position)
			if not book.accessible(key):
				continue
			if not result.has(key):
				result[key] = {}
			result[key][slot] = f
	return result

func tick(dt:float) -> void:
	var present := _occupied()
	var guest:bool = room.training._guest()
	if not guest and book.due>0. and clock()>=book.due:
		book.step(clock(),present)
		_mark()
	for key:int in active.keys():
		if not present.has(key):
			active[key].retire(room)
			active.erase(key)
	_send -= dt
	for key:int in present:
		var level := floor_at(key)
		if level.waiting:
			level.raise_furniture(room)
		if book.outfit or level.company.crew>=0:
			level.company.tick(room,level,dt)
		if guest:
			level.follow(dt)
		else:
			level.advance(self,dt,present[key])
			if _send<=0. and room.training._online() and book.at_front(key):
				room.party.send_cavern(key,level.pack())
	if _send<=0.:
		_send = 1./WIRE_RATE

func flush() -> void:
	if book.rev!=_last_sent or _announce:
		if room.training._online():
			room.party.send_depths(packet())
			room.party.progress.request_save()
		room.hud.papers.update_posting()
		_last_sent = book.rev
		_announce = false
	if _dirty:
		_dirty = false
		if not room.training._online():
			room._save()
