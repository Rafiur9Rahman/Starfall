extends RefCounted
## Host snapshots for nearby guests. No messages from guests can supply
## an animal, a hit, departure time or a reward. Each update stands alone.
const Pack := preload("res://room_3d/wild_pack.gd")
const Sites := Pack.Sites
const Mode := Pack.Mode
const INTERVAL := 1./12.
const STALE := .95
const FOLLOW := 16.
const WARP := 4.
enum Key { X, Z, FACE_X, FACE_Z, PACE, HP, STATE, SECONDS, FLASH, TARGET, HAS_DROP, DROP_X, DROP_Z, HAUL, COUNT }
const HEAD := 2
const LENGTH := HEAD+Sites.SIZE*Key.COUNT
var latest := {}
var age := {}

func pack(group:Pack) -> PackedFloat32Array:
	var data := PackedFloat32Array([group.site,group.alarm_until])
	for unit in group.members:
		var loot := unit.drop if unit.drop.is_finite() else Vector2.ZERO
		data.append_array(PackedFloat32Array([unit.point.x,unit.point.y,unit.heading.x,unit.heading.y,
			unit.pace,unit.hp,unit.mode,unit.clock,unit.flash,unit.target,
			float(unit.drop.is_finite()),loot.x,loot.y,float(unit.haul)]))
	return data

func receive(groups:Array,data:PackedFloat32Array) -> void:
	if data.size()!=LENGTH or not is_finite(data[0]) or data[0]!=floorf(data[0]):
		return
	if data[0]<0. or data[0]>=mini(groups.size(),Sites.COUNT):
		return
	var site := int(data[0])
	var group:Pack = groups[site]
	for i in Sites.SIZE:
		var k := HEAD+i*Key.COUNT
		if not Sites.RANGE[site].has_point(Vector2(data[k],data[k+1])) or data[k+Key.STATE]<0 or data[k+Key.STATE]>Mode.RETURN:
			return
	var initial := not group.awake
	group.awake = true
	group.alarm_until = data[1]
	for i in Sites.SIZE:
		var k := HEAD+i*Key.COUNT
		var unit := group.members[i]
		var destination := Vector2(data[k],data[k+1])
		if initial or unit.hp<=0 or unit.point.distance_to(destination)>WARP:
			unit.point = destination
			unit.heading = Vector2(data[k+Key.FACE_X],data[k+Key.FACE_Z])
		unit.mode = int(data[k+Key.STATE]) as Mode
		unit.pace = data[k+Key.PACE]
		unit.hp = int(data[k+Key.HP])
		unit.haul = data[k+Key.HAUL]==1. and not unit.hp and unit.kind==Sites.GLADE
		unit.clock = data[k+Key.SECONDS]
		unit.flash = data[k+Key.FLASH]
		unit.target = int(data[k+Key.TARGET])
		unit.drop = Vector2(data[k+Key.DROP_X],data[k+Key.DROP_Z]) if data[k+Key.HAS_DROP] else Vector2.INF
	age[site] = 0.
	latest[site] = data

func present(group:Pack,dt:float) -> void:
	var site := group.site
	age[site] = age.get(site,STALE)+dt
	if age[site]>STALE:
		latest.erase(site)
		group.awake = false
		return
	var data:PackedFloat32Array = latest[site]
	var blend := 1.-exp(-dt*FOLLOW)
	for i in Sites.SIZE:
		var unit := group.members[i]
		var k := HEAD+i*Key.COUNT
		var forward := Vector2(data[k+Key.FACE_X],data[k+Key.FACE_Z])
		var p := Vector2(data[k],data[k+1])+forward*unit.pace*minf(age[site],INTERVAL)
		unit.point = unit.point.lerp(p,blend)
		unit.heading = Vector2.from_angle(lerp_angle(unit.heading.angle(),forward.angle(),blend))
		unit.clock += dt
		unit.flash = maxf(0.,unit.flash-dt)
