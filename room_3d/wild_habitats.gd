extends RefCounted
const Safety := preload("res://room_3d/life_safety.gd")
const Terrain := preload("res://room_3d/kingdom.gd")
## Host simulation is independent of the local camera, scenery cells and
## weather detail. Render only the groups near this machine's traveller.
const Sync := preload("res://room_3d/wild_sync.gd")
const Pack := Sync.Pack
const Sites := Pack.Sites
const Roamer := Pack.Roamer
const Fighter := preload("res://room_3d/combat_fighter.gd")
const Road := preload("res://room_3d/suncrest_route.gd")
const Goods := preload("res://room_3d/goods.gd")
const Views := preload("res://room_3d/wild_views.gd")
const FAR_SCAN_SECONDS := .24
const GUARD_FRONT := .46
const FOOT_GAP := .06
const BLOCK_HEIGHT := 1.08
const RETREAT := "You lost your footing. Rest by the trail. Your belongings are safe."
var groups:Array[Pack] = []
var proxies:Array[StaticBody3D] = []
var sync := Sync.new()
var views := Views.new()
var game
var room
var remaining := 0.
var send := 0.
var now := 0.
var changed := false
var ticks := 0

func build(owner) -> void:
	game = owner
	room = owner.room
	restore([])
	for group in groups:
		for unit in group.members:
			var width:float = Sites.FEET[unit.kind]*2.
			var solid:StaticBody3D = room.town._block(room.town,Vector3(width,BLOCK_HEIGHT,width),true)
			solid.name = "WildBody"+str(unit.index)
			solid.collision_layer = 0
			solid.set_meta(&"mobile",true)
			proxies.append(solid)
			# Shots use the swept hurt volume. This cylinder only blocks feet.
			game.field.yard.movement_only.append(solid.get_rid())
	views.build(owner)

func _time() -> float:
	return room.world_time.elapsed_seconds()/room.world_time.SPEED

func restore(saved:Array) -> void:
	now = _time()
	groups.clear()
	remaining = 0.
	send = 0.
	sync = Sync.new()
	for body in proxies:
		body.collision_layer = 0
	for site in Sites.COUNT:
		var group := Pack.new(site,room.world_time.weather_seed,now)
		if site<saved.size():
			group.restore(saved[site],now)
		groups.append(group)

func snapshot() -> Array:
	var data := []
	for group in groups:
		data.append(group.snapshot(_time()))
	return data

func animal(id:int) -> Roamer:
	if not Sites.wild(id):
		return null
	return groups[Sites.home(id)].members[(Sites.FIRST-id)%Sites.SIZE]

func centre(id:int) -> Vector3:
	var unit := animal(id)
	return Terrain.ground(unit.point)+Vector3.UP*Sites.HEIGHT[unit.kind]

func contacts(f:Fighter,site:int) -> Array:
	var targets := []
	if not Sites.within(site,f.actor.position):
		return targets
	var group := groups[site]
	if group.awake:
		for unit in group.members:
			if unit.hp>0:
				targets.append(unit.id)
	return targets

func hit(f:Fighter,id:int,amount:int) -> void:
	var unit := animal(id)
	if not unit or unit.hp==0 or not Sites.within(unit.site,f.actor.position):
		return
	var p := f.actor.position
	groups[unit.site].hit(unit,f.slot,Vector2(p.x,p.z),amount,now)
	if unit.hp==0:
		proxies[unit.index].collision_layer = 0
		room.depths.fall(unit.site,groups[unit.site].toll,now)
		changed = true
		if game._online():
			room.party.progress.request_save()

func _clear(unit:Roamer,slot:int) -> bool:
	if slot==Safety.KEEPER:
		return room.living.safety.clear_to(unit,centre(unit.id))
	var fighter:Fighter = game.field.fighters.get(slot)
	if not fighter:
		return false
	var a := centre(unit.id)
	var b := fighter.actor.position+Vector3.UP*Fighter.FOCUS_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(a,b,room.town.STREET,game.field.yard.movement_only)
	query.hit_from_inside = true
	return room.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _strike(unit:Roamer,slot:int) -> void:
	if slot==Safety.KEEPER:
		room.living.safety.strike(unit,now)
		return
	var f:Fighter = game.field.fighters.get(slot)
	if not f or f.poise<=0. or not Sites.within(unit.site,f.actor.position):
		return
	var point := f.actor.position+Vector3.UP*Fighter.FOCUS_HEIGHT
	var normal := Vector3(unit.heading.x,0.,unit.heading.y)
	var block := f.guarded() and f.actor.basis.z.dot(-normal)>=GUARD_FRONT
	var damage:int = 0 if block else Roamer.POWER[unit.kind]
	if block:
		f.guard_kick(0)
		point = f.rig.guard.face()
	else:
		damage = game.arms.incoming(f,damage,centre(unit.id))
		block = damage==0
		if damage>0:
			f.hurt(damage)
	game.field.landed.emit(unit.id,slot,Fighter.SWORD,0,damage,point,normal,block)
	if f.poise<=0.:
		_rescue(f,unit.site)

func _rescue(f:Fighter,site:int) -> void:
	var body = game._body(f.slot)
	var safe := Terrain.ground(Sites.landing(site,f.slot))
	body.actor.position = safe
	body.actor.velocity = Vector3.ZERO
	body.actor.reset_physics_interpolation()
	if game._online():
		var member = room.party.play.members[f.slot]
		member.direction = Vector2.ZERO
		room.party.cue(f.slot,"notice",RETREAT)
		room.party.progress.request_save()
	else:
		room.hud.notify(RETREAT)
	changed = true

func find_drop(site:int,p:Vector3) -> Roamer:
	var best := Sites.DROP_REACH
	var answer:Roamer
	for unit in groups[site].members:
		if unit.drop.is_finite():
			var gap := unit.drop.distance_to(Vector2(p.x,p.z))
			if gap<=best:
				best = gap
				answer = unit
	return answer

func nearest_haul(site:int,p:Vector3) -> Roamer:
	var best := Sites.DROP_REACH
	var result:Roamer
	for unit in groups[site].members:
		if unit.haul and not unit.hp:
			var gap := unit.point.distance_to(Vector2(p.x,p.z))
			if gap<=best:
				result = unit
				best = gap
	return result

func collect(slot:int,body,site:int,bee:Roamer=null) -> void:
	if site==Sites.NONE or not groups[site].awake or game._guest():
		return
	# Bee pickup uses an authority-selected loose drop. A haul still needs
	# packing by hand. The ordinary Item Box capacity and save path apply.
	if bee and (bee not in groups[site].members or not bee.drop.is_finite()):
		return
	var found := bee if bee else nearest_haul(site,body.actor.position)
	var packed := not bee and found!=null
	if not found:
		found = find_drop(site,body.actor.position)
	if not found:
		return
	var item:String = Goods.WHOLE if packed else Sites.MATERIAL[Sites.KIND[site]]
	var story = room.party.play.members[slot].story if game._online() else room.story
	var message := "No space. Leave the find here or make room in your Item Box."
	var take := Goods.can_add(story,item)
	if take:
		story.bag[item] = int(story.bag.get(item,0))+1
		if packed:
			found.haul = false
		else:
			found.drop = Vector2.INF
		message = "Whole Bellhorn   ·   Take it to any Guild counter" if packed else Goods.ITEMS[item].name+"   ·   Added to Item Box"
	# The next checkpoint contains both the empty spot and the inventory.
	if game._online():
		if take:
			room.party.progress.request_save()
		room.party.send_market(slot,message)
	else:
		if take:
			room._save()
		room.hud.notify(message)

func _near(group:Pack,body,radius:float) -> bool:
	if not body.outside:
		return false
	var at:Vector3 = body.actor.position
	return Vector2(at.x,at.z).distance_squared_to(Sites.BOUNDS[group.site].get_center())<=radius*radius

func _observer(group:Pack) -> bool:
	var radius := Sites.SLEEP if group.awake else Sites.WATCH
	if _near(group,room,radius):
		return true
	if game._online():
		for member in room.party.play.members.values():
			if _near(group,member.body,radius):
				return true
	return false

func _advance(group:Pack,dt:float) -> void:
	if not _observer(group):
		if group.awake:
			group.sleep_at(now)
			room.town.watch.stand_down(group.site)
			for unit in group.members:
				proxies[unit.index].collision_layer = 0
		return
	group.wake(now)
	ticks += 1
	var players := {}
	var feet := []
	for f:Fighter in game.field.fighters.values():
		var at := f.actor.position
		if Sites.zone(at)==group.site:
			feet.append(Vector3(at.x,room.FOOT_RADIUS+FOOT_GAP,at.z))
			if f.poise>0. and Sites.within(group.site,at):
				players[f.slot] = Vector2(at.x,at.z)
	if group.site==Safety.SITE:
		var visitor:Vector3 = room.living.safety.target(group,now)
		if visitor.is_finite():
			players[Safety.KEEPER] = Vector2(visitor.x,visitor.z)
			feet.append(Vector3(visitor.x,room.FOOT_RADIUS+FOOT_GAP,visitor.z))
	if group.next_think<=dt:
		room.town.watch.check(self,group,now,players)
	group.step(dt,now,room.world_time.day,players,feet,_clear,_strike)
	for unit in group.members:
		var proxy := proxies[unit.index]
		var layer:int = room.town.STREET if unit.hp>0 else 0
		if proxy.collision_layer!=layer:
			proxy.collision_layer = layer
		if layer:
			proxy.position = Terrain.ground(unit.point)

func tick(dt:float) -> void:
	now = _time()
	if game._guest():
		for group in groups:
			if group.awake:
				sync.present(group,dt)
	else:
		remaining -= dt
		send -= dt
		for group in groups:
			if group.awake or remaining<=0.:
				_advance(group,dt)
				if group.awake and send<=0. and game._online():
					room.party.send_wildlife(group.site,sync.pack(group))
		if send<=0.:
			send = Sync.INTERVAL
		if remaining<=0.:
			remaining = FAR_SCAN_SECONDS
	if room.outside or views.showing:
		views.update(self,dt)

func flush() -> void:
	if changed:
		changed = false
		if not game._online():
			room._save()
