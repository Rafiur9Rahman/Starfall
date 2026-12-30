extends RefCounted
## All times use the running world's clock divided by WorldTime.SPEED.
## Sleeping creatures keep the origin, destination and start of their leg.
## A whole day away therefore costs at most one circuit on return.
const Sites := preload("res://room_3d/wild_sites.gd")
enum Mode { WALK, FEED, LOOK, BED, WARN, PURSUE, WINDUP, SWING, RECOVER, DOWN, RETURN }
const DWELL := [4.8,1.6,3.6,5.1]
const RESTS := [Mode.FEED,Mode.LOOK,Mode.FEED,Mode.BED]
const WALK := [.89,1.21]
const CHASE := [3.55,3.08]
const WINDUP := [1.03,.86]
const SWING := [.34,.25]
const STRIKE_INSET := .31
const REACH := [1.98,1.84]
const POWER := [34,28]
const WARN := 1.07
const REST := 1.95
const ARRIVE := .08
const TURN := 5.2
const MARGIN := .84
const RENEW := 45.0
const VANISH := .62
const SHED := 2.45
const SHED_AHEAD := 1.02 # Clear the front hooves and muzzle while feeding.
const NO_SLOT := -1
const HIT_FLASH := .25
const STUCK := 2.0
const OFFSET := 1.17
const BASE_SCALE := [.95,1.04,1.]
const SNARED_RATE := .36
const PULL_SPEED := 13.
var brambles := 0.
var pull := Vector2.ZERO
var index:int
var id:int
var site:int
var kind:int
var route:Array
var cycle := 0.
var point := Vector2.ZERO
var heading := Vector2.DOWN
var pace := 0.
var hp:int
var come_back := 0.
var heal_at := 0.
var drop := Vector2.INF
# A shed flower may still be lying beside a defeated Bellhorn. A sealed
# haul uses the animal's own resting point, never the flower's position.
var haul := false
var flower_day := 0
var leg := 0
var origin:Vector2
var departed:float
var mode := Mode.WALK
var target := NO_SLOT
var last_seen := Vector2.ZERO
var clock := 0.
var flash := 0.
var obscured := 0.
var stuck := 0.
var shelter := 0.
var strike := false
var enraged := false

func _init(place:int,number:int,seed:int) -> void:
	site = place
	index = site*Sites.SIZE+number
	id = Sites.FIRST-index
	kind = Sites.KIND[place]
	route = Sites.turns(index)
	leg = (seed+index)%route.size()
	origin = route[wrapi(leg-1,0,route.size())]
	departed = -OFFSET*number
	hp = Sites.MAX_HP[kind]
	for i in route.size():
		cycle += route[i].distance_to(route[wrapi(i-1,0,route.size())])/WALK[kind]+DWELL[i]

func snapshot(now:float,awake:bool) -> Dictionary:
	# No target player, animation, missile or pending swing survives a save.
	# A returning hunter must have a chance to see the new warning.
	# A sleeping traveller already handed the journey to its timetable.
	# Saving from town must never start that leg again.
	var interrupt := awake and (mode==Mode.WALK or (mode>=Mode.WARN and mode!=Mode.DOWN))
	var start := point if interrupt else origin
	var data := {hp=hp,return_at=come_back,heal=heal_at,day=flower_day,
		drop=[drop.x,drop.y] if drop.is_finite() else [],leg=leg,
		start=[start.x,start.y],departed=now if interrupt else departed}
	if haul:
		data.haul = true
	return data

func restore(data:Dictionary,now:float) -> void:
	haul = data.get("haul",false)
	hp = int(data.hp)
	come_back = float(data.return_at)
	heal_at = float(data.heal)
	flower_day = int(data.day)
	drop = Vector2(data.drop[0],data.drop[1]) if data.drop.size() else Vector2.INF
	leg = int(data.leg)
	origin = Vector2(data.start[0],data.start[1])
	departed = float(data.departed)
	point = origin
	mode = Mode.WALK if hp else Mode.DOWN
	clock = 0. if hp else VANISH
	if hp:
		schedule(now)

func change(next:Mode) -> void:
	if mode!=next:
		mode = next
		clock = 0.
		stuck = 0.
		pace = 0.

func _next_leg() -> void:
	origin = route[leg]
	leg = (leg+1)%route.size()

func schedule(now:float) -> void:
	if hp==0:
		return
	var since := maxf(0.,now-departed)
	for i in route.size()+2:
		var destination:Vector2 = route[leg]
		var length:float = origin.distance_to(destination)/WALK[kind]
		if since<length+DWELL[leg]:
			heading = origin.direction_to(destination) if length>0. else Vector2.DOWN
			point = origin.move_toward(destination,since*WALK[kind])
			mode = Mode.WALK if since<length else RESTS[leg]
			pace = WALK[kind] if mode==Mode.WALK else 0.
			clock = since if mode==Mode.WALK else since-length
			return
		# The first leg may be partial after a skirmish. Only skip complete
		# circuits after reaching a known waypoint.
		since = fposmod(since-length-DWELL[leg],cycle)
		departed = now-since
		_next_leg()

func return_home(now:float) -> void:
	target = NO_SLOT
	obscured = 0.
	strike = false
	origin = point
	departed = now
	change(Mode.RETURN)

func sleep_at(now:float) -> void:
	brambles = 0.
	pull = Vector2.ZERO
	if hp==0:
		clock = VANISH
		return
	if mode>=Mode.WARN or mode==Mode.WALK:
		return_home(now)
	flash = 0.

func hit(damage:int,now:float,until:float) -> bool:
	if hp<=0:
		return false
	flash = HIT_FLASH
	hp = maxi(0,hp-damage)
	heal_at = now+RENEW
	if hp>0:
		return false
	change(Mode.DOWN)
	target = NO_SLOT
	strike = false
	come_back = until
	origin = point
	departed = now
	if kind==Sites.GLADE:
		haul = true
	elif not drop.is_finite():
		drop = point
	return true

func recover(now:float,unseen:bool) -> void:
	if hp==0 and unseen and now>=come_back:
		haul = false
		hp = Sites.MAX_HP[kind]
		come_back = 0.
		heal_at = 0.
		origin = route[wrapi(leg-1,0,route.size())]
		schedule(now)
	elif hp>0 and hp<Sites.MAX_HP[kind] and now>=heal_at and target==NO_SLOT:
		hp = Sites.MAX_HP[kind]
		heal_at = 0.

func notice(slot:int,where:Vector2) -> void:
	if hp<=0 or mode in [Mode.WINDUP,Mode.SWING,Mode.RECOVER]:
		return
	if target==NO_SLOT:
		change(Mode.WARN)
	target = slot
	last_seen = where
	obscured = 0.

# Predict only the current leg. Committed attacks, waiting and sharp
# turns stay at the current position. Never chase the target after release.
func intercept(seconds:float) -> Vector2:
	if pace<=0. or mode not in [Mode.WALK,Mode.RETURN,Mode.PURSUE]:
		return point
	var to:Vector2 = last_seen if mode==Mode.PURSUE else route[leg]
	var distance := pace*seconds
	if mode==Mode.PURSUE:
		distance = minf(distance,maxf(0.,point.distance_to(to)-(REACH[kind]-STRIKE_INSET)))
	return point.move_toward(to,distance)

func _turn(dt:float,to:Vector2) -> void:
	if to.length_squared()>.0001:
		heading = Vector2.from_angle(rotate_toward(heading.angle(),to.angle(),TURN*dt))

func _move(dt:float,goal:Vector2,speed:float) -> void:
	var to := goal-point
	_turn(dt,to)
	if heading.dot(to.normalized())<.25:
		return
	var previous := point
	point = point.move_toward(goal,speed*dt*(SNARED_RATE if brambles>0. else 1.))
	pace = point.distance_to(previous)/dt

func _wander(dt:float,now:float,day:int) -> void:
	if mode==Mode.WALK or mode==Mode.RETURN:
		_move(dt,route[leg],WALK[kind])
		if point.distance_to(route[leg])<ARRIVE:
			change(RESTS[leg])
			departed = now-origin.distance_to(route[leg])/WALK[kind]
		return
	if mode==Mode.FEED and clock>=SHED and kind==Sites.GLADE and flower_day!=day and not drop.is_finite():
		var pen:Rect2 = Sites.RANGE[site].grow(-MARGIN)
		drop = (point+heading*SHED_AHEAD).clamp(pen.position,pen.end)
		flower_day = day
	if clock>=DWELL[leg]:
		_next_leg()
		origin = point
		departed = now
		change(Mode.WALK)

func step(dt:float,now:float,day:int) -> void:
	brambles = maxf(0.,brambles-dt)
	if not pull.is_zero_approx() and hp>0:
		var move := pull.limit_length(PULL_SPEED*dt)
		point += move
		pull -= move
	flash = maxf(0.,flash-dt)
	strike = false
	clock += dt
	pace = 0.
	match mode:
		Mode.DOWN:
			clock = minf(clock,VANISH)
		Mode.WARN:
			_turn(dt,last_seen-point)
			if clock>=WARN:
				change(Mode.PURSUE)
		Mode.PURSUE:
			var gap := point.distance_to(last_seen)
			if gap<REACH[kind]-STRIKE_INSET and obscured==0.:
				heading = point.direction_to(last_seen) if gap>0. else heading
				change(Mode.WINDUP)
			else:
				_move(dt,last_seen,CHASE[kind]*(1.08 if enraged else 1.))
		Mode.WINDUP:
			# Commit the direction for the entire tell. A sidestep can dodge.
			if clock>=WINDUP[kind]:
				change(Mode.SWING)
				strike = true
		Mode.SWING:
			if clock>=SWING[kind]:
				change(Mode.RECOVER)
		Mode.RECOVER:
			if clock>=REST:
				change(Mode.PURSUE)
		_:
			_wander(dt,now,day)

func separate(centre:Vector2,radius:float) -> void:
	var away := point-centre
	if away.length_squared()>=radius*radius:
		return
	var side := away.normalized() if away.length_squared()>.00001 else -heading
	point = centre+radius*side

func settle(previous:Vector2,dt:float,now:float) -> void:
	var pen:Rect2 = Sites.RANGE[site].grow(-MARGIN)
	point = point.clamp(pen.position,pen.end)
	if pace>0.:
		var forward := (point-previous).dot(heading)
		stuck = stuck+dt if forward<dt*.15 else 0.
		pace = clampf(forward/dt,0.,CHASE[kind])
		if stuck>=STUCK:
			# A visitor can stand on a berry patch. Skip it rather than
			# marching in place, or release the pursuit to clear a crowded path.
			_next_leg()
			return_home(now)
			stuck = 0.
			shelter = now+STUCK
