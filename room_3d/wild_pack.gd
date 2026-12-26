extends RefCounted
## One shared population per habitat. Only the host mutates this record.
## Empty records are the pristine, seeded world used by older checkpoints.
const Roamer := preload("res://room_3d/wild_roamer.gd")
const Sites := Roamer.Sites
const Mode := Roamer.Mode
const DAY := 1440. # A day on the world clock, in running seconds.
const ALERT := 105.
const BASE_RETURN := [240.,300.]
const STAGGER := 75.
const SIGHT := [7.5,9.25]
const LEASH := 2.0
const HEARING := 3.5
const ALERT_REACH := 2.4
const FORGET := 1.8
const THINK := .15
const FRONT := .51
const MAX_TOLL := 1_000_000
const MAX_DAY := 2147483647
const FIELDS := ["hp","return_at","heal","day","drop","leg","start","departed"]
var site:int
var members:Array[Roamer] = []
var awake := false
var alarm_until := 0.
var toll := 0
var next_think := 0.
var next_return := 0.

func _init(place:int,seed:int,now:float) -> void:
	site = place
	for i in Sites.SIZE:
		var unit := Roamer.new(site,i,seed)
		unit.schedule(now)
		members.append(unit)

static func _number(value:Variant,lo:float,hi:float,whole:=false) -> bool:
	return (value is int or value is float) and is_finite(value) and value>=lo and value<=hi and (not whole or value==floor(value))

# The 0.16.0 clearings moved to opposite sides of the high road. The
# glade is reflected east to west so visitors approach from the road.
const OLD_RANGE := [Rect2(42,-218,16,25),Rect2(30,-288,14,18)]
const MIRROR_SUM := 18.
const CAMP_SHIFT := 69.

static func _remap(point:Array,site:int) -> void:
	point[0] = MIRROR_SUM-point[0] if Sites.KIND[site]==Sites.GLADE else point[0]+CAMP_SHIFT

static func move_visitor(point:Variant,axis:int) -> void:
	if not point is Array or point.size()!=3 or not _number(point[0],-500,500) or not _number(point[axis],-500,500):
		return
	# Keep a traveller at the mill, stalls or wheat field when the longer
	# road is inserted between the trough and the last climb.
	if point[axis]<=-340. and point[axis]>=-474. and point[0]>=3. and point[0]<=69.:
		point[axis] -= 540.
		return
	for site in OLD_RANGE.size():
		if OLD_RANGE[site].has_point(Vector2(point[0],point[axis])):
			# restore_street resolves this to a safe, per-player landing.
			_remap(point,site)
			return

static func move_habitats(saved:Variant) -> bool:
	# Reject malformed records before mutating any nested arrays. Preserve
	# patrol leg, health, drops, alarm, time away and population.
	if not valid(saved,OLD_RANGE):
		return false
	for site in saved.size():
		for entry in saved[site].members:
			_remap(entry.start,site)
			if not entry.drop.is_empty():
				_remap(entry.drop,site)
	return valid(saved)

static func _location(p:Variant,area:Rect2) -> bool:
	if not (p is Array and p.size()==2 and _number(p[0],area.position.x,area.end.x) and _number(p[1],area.position.y,area.end.y)):
		return false
	return area.has_point(Vector2(p[0],p[1]))

static func valid(saved:Variant,areas:Array=[]) -> bool:
	# 0.16.0 saves contain only the two founding groups. Missing outlying
	# populations are seeded on first entry, never cloned from the valley.
	if areas.is_empty():
		areas = Sites.RANGE
	if not saved is Array or saved.size() not in [0,Sites.VALLEY_COUNT,areas.size()]:
		return false
	const LAST := (MAX_DAY+1)*DAY
	for place in saved.size():
		var herd = saved[place]
		if not herd is Dictionary or herd.size()!=3 or not _number(herd.get("alert"),0,LAST) or not _number(herd.get("toll"),0,MAX_TOLL,true):
			return false
		if not herd.get("members") is Array or herd.members.size()!=Sites.SIZE:
			return false
		for entry in herd.members:
			if not entry is Dictionary or entry.size()!=FIELDS.size()+int(entry.has("haul")) or not entry.has_all(FIELDS):
				return false
			if not _number(entry.hp,0,Sites.MAX_HP[Sites.KIND[place]],true) or not _number(entry.return_at,0,LAST) or (entry.hp==0)!=(entry.return_at>0):
				return false
			if entry.has("haul") and (not entry.haul is bool or not entry.haul or Sites.KIND[place]!=Sites.GLADE or entry.hp!=0):
				return false
			if not _number(entry.heal,0,LAST) or not _number(entry.day,0,MAX_DAY,true) or not _number(entry.leg,0,Sites.TURNS[0].size()-1,true):
				return false
			if not _number(entry.departed,-DAY,LAST) or not _location(entry.start,areas[place]):
				return false
			if not entry.drop is Array or (not entry.drop.is_empty() and not _location(entry.drop,areas[place])):
				return false
	return true

func snapshot(now:float) -> Dictionary:
	var list := []
	for unit in members:
		list.append(unit.snapshot(now,awake))
	return {alert=alarm_until,toll=toll,members=list}

func restore(data:Dictionary,now:float) -> void:
	toll = int(data.toll)
	alarm_until = float(data.alert)
	for i in members.size():
		var unit := members[i]
		unit.restore(data.members[i],now)
		next_return = maxf(next_return,unit.come_back)

func wake(now:float) -> void:
	if awake:
		return
	awake = true
	next_think = 0.
	for unit in members:
		unit.recover(now,true)
		unit.schedule(now)

func sleep_at(now:float) -> void:
	if not awake:
		return
	for unit in members:
		unit.sleep_at(now)
	awake = false

func living() -> int:
	var n := 0
	for unit in members:
		if unit.hp>0:
			n += 1
	return n

func disturbed(now:float) -> bool:
	return now<alarm_until

func hit(unit:Roamer,slot:int,where:Vector2,amount:int,now:float) -> void:
	if unit.hp<=0:
		return
	alarm_until = now+ALERT
	var due := maxf(next_return+STAGGER,now+BASE_RETURN[Sites.KIND[site]])
	if unit.hit(amount,now,due):
		toll = mini(MAX_TOLL,toll+1)
		next_return = due
	else:
		unit.notice(slot,where)
	next_think = 0.

# Sensors run less often than the feet. Losing sight leaves the last seen
# position intact. An unseen player can never receive a committed strike.
func _sense(unit:Roamer,players:Dictionary,now:float,clear:Callable) -> void:
	if unit.hp<=0 or now<unit.shelter:
		return
	unit.enraged = disturbed(now)
	var nearest := INF
	var chosen := Roamer.NO_SLOT
	var seen := Vector2.ZERO
	for slot:int in players:
		var at:Vector2 = players[slot]
		var nest:bool = Sites.KIND[site]==Sites.GLADE and at.distance_to(Sites.HEART+Sites.OFFSET[site])<=Sites.NEST
		if Sites.KIND[site]==Sites.GLADE and not unit.enraged and not nest:
			continue
		var to := at-unit.point
		var gap := to.length()
		var sticky := unit.target==slot
		var radius:float = SIGHT[Sites.KIND[site]]+(ALERT_REACH if unit.enraged else 0.)+(LEASH if sticky else 0.)
		if gap>radius or (not nest and not sticky and not unit.enraged and gap>HEARING and unit.heading.dot(to.normalized())<-.35):
			continue
		var score := gap-(LEASH if sticky else 0.)
		if score<nearest and clear.call(unit,slot):
			chosen = slot
			nearest = score
			seen = at
	if chosen!=Roamer.NO_SLOT:
		unit.notice(chosen,seen)
	elif unit.target!=Roamer.NO_SLOT:
		unit.obscured += THINK
		if unit.obscured>=FORGET or not players.has(unit.target):
			unit.return_home(now)

func step(dt:float,now:float,day:int,players:Dictionary,feet:Array,clear:Callable,strike:Callable) -> void:
	next_think -= dt
	var sense := next_think<=0.
	if sense:
		next_think = THINK
	for unit in members:
		if sense:
			unit.recover(now,false)
			_sense(unit,players,now,clear)
		var before := unit.point
		unit.step(dt,now,day)
		if unit.hp<=0:
			continue
		for other in members:
			if other!=unit and other.hp>0:
				unit.separate(other.point,2.*Sites.FEET[Sites.KIND[site]]+.13)
		for foot:Vector3 in feet:
			unit.separate(Vector2(foot.x,foot.z),Sites.FEET[Sites.KIND[site]]+foot.y)
		unit.settle(before,dt,now)
		if unit.strike and players.has(unit.target):
			var to:Vector2 = players[unit.target]-unit.point
			if to.length()<=Roamer.REACH[Sites.KIND[site]] and unit.heading.dot(to.normalized())>=FRONT and clear.call(unit,unit.target):
				strike.call(unit,unit.target)
