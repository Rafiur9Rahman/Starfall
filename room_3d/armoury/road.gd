extends "res://room_3d/armoury/stage.gd"
## Authority adapter. A request never contains a target, destination, item or
## damage. Resolve them again against the host's live yard, pack or bell room.
const Field := preload("res://room_3d/combat_field.gd")
const Fighter := Field.Fighter
const Map := Field.Map
const Sites := Field.Sites
const Terrain := Field.Wildlife.Terrain
const Yard := Field.Yard
const YARD := -2
const OUTSIDE := -1
const PEER_DISTANCE := 1.
const MIN_CLEARANCE := .32
const MAX_STEP := .28
const LIGHT_BOLT := 24
const WARD_COST := 0
const MIN_LIFE := .01
var game
var field:Field
var room

func build(control) -> void:
	game = control
	room = game.room
	field = game.field
	setup_fx()

func visible_here(f) -> bool:
	return room.outside and region(f)==_zone(room.actor.position) and room.actor.position.distance_to(f.actor.position)<Sites.DRAW

func _zone(p:Vector3) -> int:
	if Yard.contains(p):
		return YARD
	var map := Map.at(p)
	return Sites.COUNT+map if map>=0 else Sites.zone(p)

func region(f) -> int:
	return _zone(f.actor.position)

func forward(f) -> Vector3:
	var yaw:float = f.aim.x
	return Vector3(sin(yaw)*cos(f.aim.y),sin(f.aim.y),cos(yaw)*cos(f.aim.y)).normalized()

func origin(f) -> Vector3:
	return f.actor.position+Vector3.UP*Arts.HEIGHT

func surface(f,at:Vector3) -> Vector3:
	var y:float = Map.Y if Map.at(f.actor.position)>=0 else Terrain.height(Vector2(at.x,at.z))
	return Vector3(at.x,y+Arts.HEIGHT,at.z)

func airborne(_f) -> bool:
	return false

func anchor_ok(f) -> bool:
	return game.eligible(game._body(f.slot))

func enemies(f) -> Array:
	return field._contacts(f) if field._ready_player(f) and not game._guest() else []

func selected(f) -> int:
	return f.subject

func centre(_f,id:int) -> Vector3:
	return field._centre(id)

func size_of(_f,id:int) -> float:
	if Map.is_foe(id):
		return room.depths.size(id).x
	if Sites.wild(id):
		return Sites.RADII[Sites.KIND[Sites.home(id)]].x
	return Field.BODY.x

func trace(f,from:Vector3,to:Vector3) -> bool:
	if not from.is_finite() or not to.is_finite():
		return false
	if from.is_equal_approx(to):
		return true
	var check := PhysicsRayQueryParameters3D.create(from,to,field.yard.town.STREET,field.yard.movement_only)
	check.hit_from_inside = true
	return f.actor.get_world_3d().direct_space_state.intersect_ray(check).is_empty()

func near_friend(f,other) -> bool:
	return (f!=other and other and other.poise>0. and not other.blocked_ui
			and region(other)==region(f) and trace(f,origin(f),origin(other)))

func friend(f,reach:float):
	var best
	for partner in field.fighters.values():
		if not near_friend(f,partner):
			continue
		var distance:float = partner.actor.position.distance_to(f.actor.position)
		if distance<reach and (f.arts.action!=Arts.M.STITCH or partner.poise<Fighter.STAMINA):
			best = partner
			reach = distance
	return best

func heal(f,where:Vector3,amount:int) -> void:
	var patient = f
	for ally in field.fighters.values():
		if near_friend(f,ally) and origin(ally).distance_to(where)<PEER_DISTANCE:
			patient = ally
			break
	patient.poise = minf(Fighter.STAMINA,patient.poise+amount)
	f.arts.message("Poise restored" if patient==f else "Friend restored")

func incoming(f,amount:int,source:Vector3,ranged:=false,wave:=false) -> int:
	if not f.arts or game._guest():
		return amount
	for ally in field.fighters.values():
		if ally!=f and ally.arts and ally.arts.protect_friend(f,source,ranged,wave):
			return WARD_COST
	return f.arts.mitigate(amount,source,ranged,wave)

func hurt(f,id:int,amount:int,move:int) -> bool:
	if amount<=0 or not id in enemies(f):
		return false
	var p := centre(f,id)
	var normal := origin(f).direction_to(p)
	if normal.is_zero_approx():
		normal = f.actor.basis.z
	var guarded := false
	if id==Field.TIDE and field.rival.guarded():
		guarded = field.rival.actor.basis.z.dot(-normal)>=Field.FRONT and move not in [Arts.M.KILN,Arts.M.RIVET,Arts.M.GARDEN]
	var contact := {subject=id,blocked=guarded,normal=normal,point=p}
	field._apply(f,contact,0,normal,amount)
	return not guarded

func rebound(f,id:int) -> void:
	if id in enemies(f) and trace(f,origin(f),centre(f,id)):
		if fx and visible_here(f):
			fx.reflect(origin(f),centre(f,id))
		hurt(f,id,LIGHT_BOLT,Arts.M.FIRST_LIGHT)

func _unit(id:int):
	if Sites.wild(id):
		return field.wildlife.animal(id)
	if Map.is_foe(id):
		var level = room.depths.active.get(Map.arena(id))
		if level:
			return level.enemies[Map.index(id)]
	return null

func snare(_f,id:int,seconds:float) -> void:
	var unit = _unit(id)
	if unit and unit.hp>0:
		unit.brambles = maxf(unit.brambles,seconds)

func tug(f,id:int,d:Vector3) -> bool:
	var unit = _unit(id)
	if not unit or unit.hp<=0 or unit.kind==Sites.GLADE or (Map.is_foe(id) and Map.index(id)==Map.GUARD):
		return false
	var dest:Vector3 = centre(f,id)+d
	if not trace(f,centre(f,id),dest):
		return false
	var next:Vector2 = unit.point+Vector2(d.x,d.z)
	if Sites.wild(id):
		if not Sites.RANGE[unit.site].grow(-unit.MARGIN).has_point(next):
			return false
	else:
		var level = room.depths.active[Map.arena(id)]
		if level.map.zone(next)!=Map.index(id):
			return false
	unit.pull = next-unit.point
	return true

func slide(f,d:Vector3) -> bool:
	if game._guest() or not f.actor is CharacterBody3D or not f.actor.is_inside_tree():
		return false
	# Never teleport, even if a frame takes the entire dash. Limit every
	# physics sweep and keep it on the travel surface, inside one encounter.
	var hops := maxi(1,ceili(d.length()/MAX_STEP))
	var motion := d/hops
	for i in hops:
		var next:Vector3 = f.actor.position+motion
		if _zone(next)!=region(f):
			return false
		var ground := surface(f,next).y-Arts.HEIGHT
		if absf(ground-f.actor.position.y)>MIN_CLEARANCE:
			return false
		motion.y = ground-f.actor.position.y
		if f.actor.move_and_collide(motion):
			return false
	return true

func _drop(f,reach:float):
	var site := Sites.zone(f.actor.position)
	if site==Sites.NONE or game._guest() or not Sites.within(site,f.actor.position):
		return null
	var answer
	for unit in field.wildlife.groups[site].members:
		if not unit.drop.is_finite():
			continue
		var p := Terrain.ground(unit.drop)+Vector3.UP*Arts.HEIGHT
		var distance := origin(f).distance_to(p)
		if distance<=reach and trace(f,origin(f),p):
			answer = unit
			reach = distance
	return answer

func find(f,reach:float) -> Vector3:
	var found = _drop(f,reach)
	return Terrain.ground(found.drop)+Vector3.UP*Arts.HEIGHT if found else origin(f)+forward(f)*2.1

func fetch(f,dest:Vector3,reach:float) -> bool:
	var unit = _drop(f,reach)
	if not unit or unit.drop.distance_to(Vector2(dest.x,dest.z))>.1:
		return false
	field.wildlife.collect(f.slot,game._body(f.slot),unit.site,unit)
	return true

func equipped(f) -> void:
	if f.slot==game.local_slot() and f.sound:
		f.sound.silence()
