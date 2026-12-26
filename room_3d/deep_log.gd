extends RefCounted
## Public part of one world. Each shaft stores only its deepest unfinished
## gallery. The lift can reconstruct every lower-numbered landing by address.
const Map := preload("res://room_3d/deep_survey.gd")
const Habitat := preload("res://room_3d/wild_pack.gd")
const Goods := preload("res://room_3d/goods.gd")
const Sites := Map.Sites
const Clock := preload("res://room_3d/world_time.gd")
const CREWS := ["Second Bell","Brass Ducks","Low Tide"]
const CAPTAINS := ["Senna","Isha","Nessa"]
const COATS := [Color("28755c"),Color("df8432"),Color("34669b")]
# Keep the sale price identical to the player's offer at any Guild.
const CARGO := ["bell_brass","glowcap","moth_silk"]
const FEES := [42,29,53]
const CHANCE := [84,54,71]
const DAY := Clock.REAL_MINUTES_PER_DAY*60.
const FIRST_TRIP := 180.
const BETWEEN := 300.
const WALK_IN := 32.
const FIGHT := 14.
const WALK_OUT := 32.
const TO_TOWN := 36.
const SETTLE := WALK_IN+FIGHT
const SALE := SETTLE+WALK_OUT+TO_TOWN
const INN := 32.
const PAUSE := 1.
const LAST_TIME := (Clock.MAX_DAY+1)*DAY
const MAX_TRIPS := 1000000
const VERSION := 1
const ZERO := [0,0,0]
const FIELDS := ["edition","shafts","outfit","bank","runs","failures","sales","next","last","supper"]
const MISSION := ["crew","site","floor","post","start","result"]
const FRESH := 0
const CLEAR := 1
const RETURN := 2
const HELP := 3
const BEACON := 4
const OUTCOME := ["Going in","Cleared","Retreated","Stood watch","Rang the bell"]
var shafts := []
var outfit := {}
var bank := [0,0,0]
var runs := 0
var failures := 0
var sales := 0
var supper := {}
var due := 0.
var last := {}
var rev := 0
var world_seed := 1

func _init() -> void:
	for i in Map.COUNT:
		shafts.append({floor=0,hp=ZERO.duplicate(),bells=0})

func snapshot() -> Dictionary:
	return {edition=VERSION,shafts=shafts.duplicate(true),outfit=outfit.duplicate(),bank=bank.duplicate(),
		runs=runs,failures=failures,sales=sales,next=due,last=last.duplicate(),supper=supper.duplicate()}

static func _time(t:Variant) -> bool:
	return (t is int or t is float) and is_finite(t) and t>=0 and t<=LAST_TIME

static func _crew(c:Variant,states:Array,finished:bool) -> bool:
	if not c is Dictionary or (c and (c.size()!=MISSION.size() or not c.has_all(MISSION))):
		return false
	if not c:
		return true
	if not Goods.valid_count(c.crew,CREWS.size()-1) or not Goods.valid_count(c.site,Map.COUNT-1):
		return false
	var s:Dictionary = states[int(c.site)]
	if not Goods.valid_count(c.floor,int(s.floor)) or c.floor<1 or not _time(c.start):
		return false
	if not Goods.valid_count(c.post,Map.GUARD) or not Goods.valid_count(c.result,BEACON):
		return false
	if finished and c.result==FRESH:
		return false
	if c.result==BEACON and (c.post>=Map.GUARD or (c.floor==s.floor and not (int(s.bells)&(1<<int(c.post))))):
		return false
	if c.floor==s.floor and c.result==CLEAR and s.hp[int(c.post)]>0:
		return false
	return true

static func from_trails(habitats:Variant,world:Variant) -> Dictionary:
	# Only called by the previous writer's migration. A damaged current
	# record must never silently replace surveyed levels with a fresh one.
	var ledger = new()
	var now := 0.
	if Clock.valid(world):
		now = (float(world.day)-1.)*DAY+float(world.seconds)/Clock.SPEED
	if habitats is Array and habitats.size()==Map.COUNT:
		for site in Map.COUNT:
			var group = habitats[site]
			if group is Dictionary and Goods.valid_count(group.get("toll"),Habitat.MAX_TOLL):
				ledger.open(site,int(group.toll),now)
	return ledger.snapshot()

static func backed(record:Dictionary,awards:Dictionary) -> bool:
	# Enforce bounds even if one visitor joins deep into an existing world.
	var total := 0
	var best := 0
	for shaft in record.shafts:
		var cleared := maxi(0,int(shaft.floor)-int(shaft.hp[Map.GUARD]>0))
		best = maxi(best,cleared)
		total += cleared
	return awards.cleared<=total and awards.best<=best

static func valid(data:Variant,habitats:Variant=null) -> bool:
	if not data is Dictionary:
		return false
	if data.size()!=FIELDS.size() or not data.has_all(FIELDS) or data.edition!=VERSION:
		return false
	if not data.shafts is Array or data.shafts.size()!=Map.COUNT or not _time(data.next):
		return false
	var active := false
	for i in Map.COUNT:
		var f = data.shafts[i]
		if not f is Dictionary or f.size()!=3 or not Goods.valid_count(f.get("floor"),Map.MAX_DEPTH):
			return false
		if not Goods.valid_count(f.get("bells"),Map.SEALS) or not f.get("hp") is Array or f.hp.size()!=Map.FOES:
			return false
		if habitats!=null:
			var opened:bool = i<habitats.size() and habitats[i].toll>=Map.TOLL
			if opened!=(f.floor>0):
				return false
		if f.floor==0:
			if f.bells!=0:
				return false
			for hp in f.hp:
				if not Goods.valid_count(hp,0):
					return false
			continue
		active = true
		for j in Map.FOES:
			var maximum := Map.maximum(i,int(f.floor),j)
			if not Goods.valid_count(f.hp[j],maximum):
				return false
			if j<Map.GUARD and int(f.bells)&(1<<j) and f.hp[j]>0:
				return false
			if j==Map.GUARD and ((f.bells!=Map.SEALS and f.hp[j]!=maximum) or (f.hp[j]==0 and f.floor<Map.MAX_DEPTH)):
				return false
	if not Goods.valid_count(data.runs,MAX_TRIPS) or not Goods.valid_count(data.sales,MAX_TRIPS) or not Goods.valid_count(data.failures,MAX_TRIPS):
		return false
	if data.sales+data.failures>data.runs or not data.bank is Array or data.bank.size()!=CREWS.size():
		return false
	var sold := 0
	for i in CREWS.size():
		var amount = data.bank[i]
		if not Goods.valid_count(amount,MAX_TRIPS*FEES[i]) or int(amount)%FEES[i]:
			return false
		sold += int(amount)/FEES[i]
	if sold!=data.sales or not _crew(data.outfit,data.shafts,false) or not _crew(data.last,data.shafts,true):
		return false
	if not data.supper is Dictionary or data.supper.size()>data.sales:
		return false
	for city in data.supper:
		if city not in Map.BRANCH or not Goods.valid_count(data.supper[city],Clock.MAX_DAY) or not data.supper[city]:
			return false
	if data.outfit:
		var step_time:float = SETTLE if data.outfit.result==FRESH else SALE
		if absf(data.next-data.outfit.start-step_time)>.01:
			return false
	if data.last and data.last.crew!=(int(data.runs)-1)%CREWS.size():
		return false
	if not active and (data.next>0 or data.runs or data.outfit or data.last):
		return false
	return (data.runs>0)==(not data.last.is_empty()) and (not data.outfit or data.outfit.crew==int(data.runs)%CREWS.size())

static func _restore_crew(data:Dictionary) -> Dictionary:
	var result := {}
	for k in data:
		result[k] = float(data[k]) if k=="start" else int(data[k])
	return result

func restore(data:Dictionary,seed_no:int) -> void:
	world_seed = seed_no
	if data.is_empty():
		return
	for i in Map.COUNT:
		var s:Dictionary = data.shafts[i]
		shafts[i] = {floor=int(s.floor),bells=int(s.bells),hp=s.hp.map(func(v): return int(v))}
	runs = int(data.runs)
	failures = int(data.failures)
	sales = int(data.sales)
	due = float(data.next)
	supper = _restore_crew(data.supper)
	bank = data.bank.map(func(n): return int(n))
	last = _restore_crew(data.last)
	outfit = _restore_crew(data.outfit)

func _new_level(site:int,level:int) -> void:
	shafts[site] = {floor=level,hp=Map.hp_set(site,level),bells=0}
	rev += 1

func open(site:int,toll:int,now:float) -> bool:
	if site<0 or site>=Map.COUNT or toll<Map.TOLL or shafts[site].floor:
		return false
	_new_level(site,1)
	if due<=0.:
		due = now+FIRST_TRIP
	return true

func accessible(key:int) -> bool:
	return key>=0 and key<Map.MAX_ROOMS and Map.depth(key)<=shafts[key%Map.COUNT].floor

func at_front(key:int) -> bool:
	return accessible(key) and Map.depth(key)==shafts[key%Map.COUNT].floor and shafts[key%Map.COUNT].hp[Map.GUARD]>0

func lit(key:int) -> int:
	return shafts[key%Map.COUNT].bells if at_front(key) else Map.SEALS

func health(key:int) -> Array:
	return shafts[key%Map.COUNT].hp if at_front(key) else ZERO

func ring(key:int,i:int) -> bool:
	if not at_front(key) or i<0 or i>=Map.GUARD:
		return false
	var s:Dictionary = shafts[key%Map.COUNT]
	if s.hp[i] or s.bells & (1<<i):
		return false
	s.bells |= 1<<i
	rev += 1
	return true

func hit(key:int,i:int,damage:int) -> bool:
	if not at_front(key) or i<0 or i>=Map.FOES or damage<=0:
		return false
	var site := key%Map.COUNT
	var s:Dictionary = shafts[site]
	if not s.hp[i] or (i==Map.GUARD and s.bells!=Map.SEALS):
		return false
	s.hp[i] = maxi(0,s.hp[i]-damage)
	rev += 1
	if i==Map.GUARD and s.hp[i]==0 and s.floor<Map.MAX_DEPTH:
		_new_level(site,s.floor+1)
	return true

func _assign(at:float) -> void:
	# One single expedition across the kingdom. A crew is never at two
	# offices at once, even when four players are in four different sites.
	var first := posmod(world_seed+runs,Map.COUNT)
	for j in Map.COUNT:
		var i := (j+first)%Map.COUNT
		var s:Dictionary = shafts[i]
		if s.floor==0 or not s.hp[Map.GUARD]:
			continue
		var target := (world_seed+runs)%2
		if s.bells & (1<<target) or (not s.hp[target] and s.hp[1-target]):
			target = 1-target
		if s.bells==Map.SEALS:
			target = Map.GUARD
		outfit = {crew=runs%CREWS.size(),site=i,floor=s.floor,post=target,start=at,result=FRESH}
		due = at+SETTLE
		return
	due = 0.

func _contest(observed:bool) -> void:
	var key := Map.id(outfit.site,outfit.floor)
	var post:int = outfit.post
	# Never steal a battle witnessed by a player. On an observed floor
	# crews wait at the perimeter and offer a clue. An offscreen visit
	# contests the original room once, even if another floor has opened.
	if observed or not at_front(key) or (lit(key)&(1<<post)):
		outfit.result = HELP
		return
	if not health(key)[post]:
		outfit.result = BEACON if ring(key,post) else HELP
		return
	var roll := posmod(world_seed+97*key+37*runs+13*post,100)
	var difficulty := mini(24,(outfit.floor-1)*2)+12*int(post==Map.GUARD)
	if roll>=CHANCE[outfit.crew]-difficulty:
		outfit.result = RETURN
		return
	hit(key,post,health(key)[post])
	ring(key,post)
	outfit.result = CLEAR

func step(now:float,occupied:Dictionary) -> void:
	# The clock usually advances by one frame. Sleeping through a visit
	# settles the same deadlines as watching it. Limit catch-up per tick.
	for _event in 12:
		if due<=0. or now<due or runs>=MAX_TRIPS:
			break
		if not outfit:
			_assign(due)
		elif outfit.result==FRESH:
			_contest(occupied.has(Map.id(outfit.site,outfit.floor)))
			due = outfit.start+SALE
		else:
			last = outfit
			if last.result==CLEAR:
				sales += 1
				supper[Map.BRANCH[last.site]] = mini(Clock.MAX_DAY,floori(due/DAY)+1)
				bank[last.crew] += FEES[last.crew]
			elif last.result==RETURN:
				failures += 1
			runs += 1
			outfit = {}
			due += BETWEEN
		rev += 1

func meal(city:String,day:int) -> bool:
	return supper.get(city,0)==day
