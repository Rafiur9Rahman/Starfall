extends RefCounted
## Shared by the road, Keeper Arena and the sea. Only the authority calls tick,
## react, hit and cast. Replicas receive a short pose/effects snapshot.
const Book := preload("res://room_3d/armoury/catalogue.gd")
const M := Book.Move
const HEIGHT := .85
const UP := Vector3.UP
const NONE := -1
const FOCUS_COS := .57
const MIN_FOCUS := .24
const TRACK_LIMIT := 1.85
const WIRE_HALF := 3.
const WIRE_REACH := 1.12
const CROSS_TIME := .08
const DRIFT := .22
const SPAN := 12.
const ORBIT := 2.4
const ECLIPSE := .15
const DASH_RADIUS := 2.65
const WAVE_RADIUS := 1.6
const BREAK_DURATION := 3.2
const KEEP := 5.5
const HOME_TIME := .38
const MAX_CATCH := 3
const HIVE_COST := 21.
const BARRIER := 1.25
const FAN_COS := .45
const STRAFE_GAP := 1.6
const HIT_EPS := .05
const RADIUS := 2.15
const TIER_CUTS := [.20,.38,.56]
const SALVO := [.24,.40,.56]
const ARC := [.24,.32,.43]
const CUTS := [.22,.42]
const PULL := [.18,.36]
const BEE_TIME := [.39,.79]

# Adapter is a child of the game node. The fighter owns this book, not vice versa.
var world:Node
var holder:WeakRef
var f:
	get: return holder.get_ref()
var variants := [0,0,0]
var cooldown := PackedFloat32Array()
var cells := 0
var spent := 0
var action := NONE
var sequence := 0
var time := 0.
var stage := 0
var start := Vector3.ZERO
var end := Vector3.ZERO
var aim := Vector3.FORWARD
var lateral := Vector3.RIGHT
var mark := NONE
var a := Vector3.ZERO
var b := Vector3.ZERO
var life := 0.
var crossing := 0.
var snagged := {}
var tagged := {}
var tether := 0
var trail_foe := 0
var bitten := false
var rush := Vector3.ZERO
var rush_left := 0.
var duration := DRIFT
var grace := 0.
var ward := 0.
var cached := false
var light := 0
var refilled := 0.
var note := ""
var note_time := 0.
var region := 0
var weapon:int:
	get: return Book.weapon(f.gear,f.variant)
var busy:bool:
	get: return action>=0

func _init(owner,adapter:Node) -> void:
	holder = weakref(owner)
	world = adapter
	cooldown.resize(Book.TITLES.size())
	region = world.region(owner)

func cancel() -> void:
	action = NONE
	rush = Vector3.ZERO
	rush_left = 0.
	ward = 0.
	grace = 0.
	light = 0

func _expire() -> void:
	if mark>=0:
		world.draw_mark(f,mark,a,b,0.)
	mark = NONE
	life = 0.
	snagged.clear()

func clean() -> void:
	cancel()
	_expire()
	tagged.clear()
	cells = 0
	cached = false
	refilled = 0.
	tether = 0
	note_time = 0.

func reset() -> void:
	clean()
	cooldown.fill(0.)
	sequence += 1

func message(words:String) -> void:
	note = words
	note_time = 1.3

func cycle(step:int) -> bool:
	if f.gear<0 or busy or f.poise<=0. or not f.shot.is_empty() or f.state not in [f.State.REST,f.State.EQUIP,f.State.STORED]:
		return false
	clean()
	var next := posmod(f.variant+step,Book.CHOICES+1)
	f.clear()
	variants[f.gear] = next
	f.variant = next
	f._rest()
	if f.gear==f.BOW and f.item_box:
		f.state = f.State.EQUIP
		f.frame = f.EQUIP_BEGIN
	f.serial += 1
	world.equipped(f)
	return true

func _mark(kind:int,left:Vector3,right:Vector3,seconds:float) -> void:
	_expire()
	mark = kind
	a = left
	b = right
	life = seconds
	crossing = 0.
	world.draw_mark(f,kind,a,b,life)

func ring_ready() -> bool:
	var phase := fposmod(SPAN-life,ORBIT)
	return mark==M.CHART and minf(phase,ORBIT-phase)<ECLIPSE

func _closest(range_m:float) -> int:
	var answer := 0
	var best := INF
	for id:int in world.enemies(f):
		var dest:Vector3 = world.centre(f,id)
		var delta := dest-start
		var distance := delta.length()
		if distance<MIN_FOCUS or distance>range_m+world.size_of(f,id):
			continue
		var facing := aim.dot(delta.normalized())
		var chosen:bool = world.selected(f)==id
		if facing<FOCUS_COS and not chosen:
			continue
		var rank := distance*(1.-facing+.12)
		if chosen:
			rank -= range_m
		if rank<best and world.trace(f,start,dest):
			answer = id
			best = rank
	return answer

func _clipped(from:Vector3,to:Vector3) -> Vector3:
	if world.trace(f,from,to):
		return to
	var hi := 1.
	var lo := 0.
	for i in 8:
		var t := (lo+hi)*.5
		if world.trace(f,from,from.lerp(to,t)):
			lo = t
		else:
			hi = t
	return from.lerp(to,lo)

func _clip_wire() -> void:
	# Clip both tips. If just one strikes scenery, the midpoint moves too.
	var left := _clipped(end,end-lateral*WIRE_HALF)
	var right := _clipped(end,end+lateral*WIRE_HALF)
	end = (left+right)*.5
	lateral = right-left

func _target(side:float) -> void:
	start = world.origin(f)
	aim = world.forward(f)
	var reach:float = Book.REACH[action]
	tether = _closest(reach) if reach>0. else 0
	var dest:Vector3 = world.centre(f,tether) if tether else start+aim*reach
	end = _clipped(start,dest)
	if end.distance_squared_to(start)>.01:
		aim = start.direction_to(end)
	lateral = UP.cross(aim).normalized()
	if lateral.is_zero_approx():
		lateral = Vector3.RIGHT
	if side<0.:
		lateral *= -1.
	match action:
		M.STITCH,M.WING_STEP:
			var friend = world.friend(f,reach)
			end = world.origin(friend) if friend else (start if action==M.STITCH else start+lateral*DASH_RADIUS)
		M.TRELLIS,M.PINS:
			end = world.surface(f,end)
			_clip_wire()
		M.GARDEN:
			if mark==M.TRELLIS:
				end = (a+b)*.5
		M.SPLIT:
			if mark==M.PINS:
				end = (a+b)*.5
				lateral = b-a
			else:
				end = world.surface(f,end)
				_clip_wire()
		M.KILN,M.EBB:
			end = world.surface(f,_clipped(start,start+flat(aim)*reach))
		M.BEE:
			end = world.find(f,reach)
		M.HOME:
			end = _clipped(start,a) if mark==M.CHART else start
		M.CHART:
			end = world.surface(f,start)
		M.CONJUNCTION:
			if mark==M.CHART:
				start = a
				aim = start.direction_to(end) if start.distance_to(end)>.1 else aim
				end = _clipped(start,start+aim*reach)
		M.DAWN:
			end = _clipped(start,start+flat(aim)*reach)
		M.CATCH,M.FIRST_LIGHT,M.TEMPER:
			end = start+flat(aim)*1.2

func cast(slot:int,side:=1.) -> bool:
	if slot<0 or slot>=Book.CHOICES or weapon<0 or busy or f.blocked_ui or f.poise<=0. or f.cooldown>0. or not f.shot.is_empty():
		return false
	if f.state not in [f.State.REST,f.State.HELD,f.State.DRAW]:
		return false
	var id := weapon*Book.CHOICES+slot
	if cooldown[id]>.0:
		message(Book.TITLES[id]+" is recovering")
		return false
	if id==M.HOME and mark!=M.CHART:
		message("Place a star first")
		return false
	if id==M.CHART and not world.anchor_ok(f):
		message("Land before placing a star")
		return false
	note_time = 0.
	action = id
	_target(side)
	if id in [M.PINS,M.TRELLIS,M.SPLIT] and lateral.length()<.8:
		action = NONE
		message("Aim for open ground")
		return false
	if id==M.HOME and start.distance_to(a) > Book.REACH[id]:
		action = NONE
		message("Move closer to your star")
		return false
	cooldown[id] = Book.RELOAD[id]
	stage = 0
	time = 0.
	spent = cells
	bitten = false
	if action==M.CONJUNCTION:
		spent = int(ring_ready())
	if action in [M.HIGH_WATER,M.SPLIT,M.STITCH,M.GARDEN]:
		cells = 0
	if action==M.RIVET:
		cells = maxi(0,cells-1)
	if action in [M.CROSSWIND,M.RETURN]:
		spent = maxi(spent,int(world.airborne(f)))
		cells = 0
	f.held = false
	f.aiming = false
	f.raised = 0.
	f._rest()
	f.serial += 1
	sequence += 1
	match action:
		M.SLIPSTREAM:
			_dash(lateral*DASH_RADIUS,.2,true)
		M.WING_STEP:
			_dash(flat(end-start)*minf(start.distance_to(end),4.2),.22,true)
			ward = .68
		M.CROSSWIND:
			_dash(lateral*(4.3 if spent else 2.3),.29,false)
		M.HORIZON:
			_dash(lateral*5.4,.56,false)
		M.TEMPER,M.FIRST_LIGHT,M.CATCH,M.DAWN:
			ward = Book.LENGTH[id]
	if action==M.HIGH_WATER:
		end = _clipped(start,start+aim*float(Book.REACH[id]))
	elif action==M.CONJUNCTION:
		lateral.y = 2. if spent else 0.
	elif action==M.SKIP:
		lateral.y = world.surface(f,start.lerp(end,.55)).y-.71
	elif not rush.is_zero_approx():
		lateral = rush
	if action in [M.HIGH_WATER,M.GARDEN]:
		lateral.y = spent
	world.cast_fx(f,id,start,end,lateral)
	return true

static func flat(v:Vector3) -> Vector3:
	return Vector3(v.x,0.,v.z).normalized()

func _gain(n:=1) -> void:
	cells = mini(Book.CELLS,cells+n)

func _dash(d:Vector3,seconds:float,dodge:bool) -> void:
	rush = Vector3(d.x,0.,d.z)
	duration = seconds
	rush_left = seconds
	if dodge:
		grace = seconds

func _travel(dt:float) -> void:
	if rush_left<=0.:
		return
	var next := maxf(0.,rush_left-dt)
	var t0 := 1.-rush_left/duration
	var t1 := 1.-next/duration
	var motion := rush*(smoothstep(0.,1.,t1)-smoothstep(0.,1.,t0))
	if not world.slide(f,motion):
		next = 0.
	rush_left = next

func bonus(id:int) -> int:
	return 13 if tagged.has(id) else 0

func strike(id:int) -> void:
	# Called once per normal contact, after existing guard and collision tests.
	if weapon==NONE:
		return
	match weapon:
		0,3,4,5,7:
			_gain()
		2:
			if cached:
				cached = false
				cells = 0
				world.rebound(f,id)
		8:
			if ring_ready():
				_gain()

func mitigate(power:int,source:Vector3,ranged:bool,wave:=false) -> int:
	if power<=0 or f.poise<=0. or f.blocked_ui or weapon<0:
		return power
	if grace>0.:
		return 0
	if mark==M.EBB and (ranged or wave) and near_line(world.origin(f),a,b,WAVE_RADIUS):
		if not bitten:
			_gain()
			bitten = true
		return 0
	if mark==M.JELLY and cells>0:
		var used := mini(cells,ceili(power/HIVE_COST))
		cells -= used
		if not cells:
			_expire()
		return maxi(0,power-roundi(HIVE_COST*used))
	if ward>0. and busy:
		var toward := flat(source-world.origin(f))
		var facing := toward.is_zero_approx() or flat(aim).dot(toward)>=FAN_COS
		match action:
			M.TEMPER:
				ward = 0.
				if time<=.34:
					_gain()
					message("Tempered")
					return 0
				return ceili(power*.52)
			M.FIRST_LIGHT:
				if ranged or wave:
					cached = true
					cells = 1
					ward = 0.
					message("Light stored")
					return 0
			M.WING_STEP:
				ward = 0.
				return 0
			M.DAWN:
				if facing and light<MAX_CATCH:
					light += 1
					return 0
			M.CATCH:
				ward = 0.
				_gain(2 if wave else 1)
				message("Pearl caught")
				return 0
	if weapon==5:
		cells = 0
		if action==M.RETURN:
			spent = 0
	return power

func protect_friend(patient,source:Vector3,ranged:bool,wave:bool) -> bool:
	if f.blocked_ui or f.poise<=0. or not world.near_friend(f,patient):
		return false
	var pos:Vector3 = world.origin(patient)
	if mark==M.EBB and (ranged or wave) and near_line(pos,a,b,WAVE_RADIUS):
		return true
	if ward<=0. or world.origin(f).distance_to(pos)>RADIUS:
		return false
	if action==M.WING_STEP:
		ward = 0.
		return true
	if action==M.DAWN and light<MAX_CATCH and flat(source-world.origin(f)).dot(flat(aim))>=FAN_COS:
		light += 1
		return true
	return false

static func near_line(pos:Vector3,left:Vector3,right:Vector3,radius:float) -> bool:
	var closest := Geometry3D.get_closest_point_to_segment(pos,left,right) if not left.is_equal_approx(right) else right
	return pos.distance_squared_to(closest)<=radius*radius

func _can_hit(id:int,from:Vector3) -> bool:
	return id!=0 and id in world.enemies(f) and world.trace(f,from,world.centre(f,id))

func _deal(id:int,amount:int,from:Vector3) -> bool:
	if not _can_hit(id,from):
		return false
	return world.hurt(f,id,amount+bonus(id),action)

func _single(amount:int,tracking:=TRACK_LIMIT) -> bool:
	if not _can_hit(tether,start):
		return false
	if end.distance_to(world.centre(f,tether))>tracking+world.size_of(f,tether):
		return false
	return _deal(tether,amount,start)

func _circle(p:Vector3,r:float,amount:int,ground_only:=false) -> void:
	for id:int in world.enemies(f):
		var spot:Vector3 = world.centre(f,id)
		if spot.distance_to(p)<=r+world.size_of(f,id):
			if ground_only and absf(spot.y-world.surface(f,spot).y)>WAVE_RADIUS:
				continue
			if _deal(id,amount,p) and ground_only:
				world.snare(f,id,1.15)

func _line(left:Vector3,right:Vector3,r:float,amount:int) -> void:
	for id:int in world.enemies(f):
		if near_line(world.centre(f,id),left,right,r+world.size_of(f,id)):
			_deal(id,amount,left)

func _barrier(lo:Vector3,hi:Vector3,kind:int) -> void:
	_mark(kind,_clipped(end,lo),_clipped(end,hi),KEEP)
	_crossings()

func _crossings() -> void:
	if mark not in [M.TRELLIS,M.PINS,M.HONEY]:
		return
	for id:int in world.enemies(f):
		var p:Vector3 = world.centre(f,id)
		if not near_line(p,a,b,WIRE_REACH+world.size_of(f,id)) or not world.trace(f,a,p):
			continue
		if mark==M.HONEY:
			world.snare(f,id,.58)
			continue
		if snagged.has(id):
			continue
		if world.hurt(f,id,Book.POWER[mark],mark):
			snagged[id] = true
			if mark==M.TRELLIS:
				world.snare(f,id,2.1)
			_gain()

func _tick_mark(dt:float) -> void:
	if mark<0:
		return
	life -= dt
	crossing -= dt
	if life<=0.:
		_expire()
		return
	if crossing<=0.:
		crossing = CROSS_TIME
		if mark==M.HONEY and trail_foe in world.enemies(f):
			b = world.centre(f,trail_foe)
			if b.distance_to(a)>5.:
				a = b.move_toward(a,5.)
		_crossings()
	if mark==M.JELLY:
		b = world.origin(f)
	world.draw_mark(f,mark,a,b,life)

func _emit(n:int) -> void:
	var power:int = Book.POWER[action]
	var here:Vector3 = world.origin(f)
	match action:
		M.UNDERTOW:
			if n==0:
				bitten = _single(power,1.15)
				if bitten:
					_gain()
			elif bitten and _can_hit(tether,here):
				var point:Vector3 = world.centre(f,tether)
				var gap := minf(3.8,point.distance_to(here)-STRAFE_GAP)
				if gap>0. and not world.tug(f,tether,flat(here-point)*gap):
					_dash(flat(point-here)*gap,DRIFT,false)
		M.SLIPSTREAM:
			if n==0:
				_line(start,here+flat(aim)*2.15,.97,power)
			else:
				_line(start,start+flat(aim)*3.,1.12,power)
		M.HIGH_WATER:
			_line(start,_clipped(start,start+aim*Book.REACH[action]),.95+.37*spent,power+spent*14)
			if spent==Book.CELLS:
				_dash(aim*3.2,DRIFT,true)
		M.TEMPER,M.FIRST_LIGHT,M.CATCH:
			# Their impact occurs on an incoming hit, not on a timer.
			pass
		M.RIVET:
			if _single(power+12*mini(spent,1),1.05) and spent:
				tagged[tether] = BREAK_DURATION
		M.KILN:
			_circle(start.lerp(end,(n+1.)/TIER_CUTS.size()),1.53,power)
		M.WING_STEP:
			_circle(here,1.8,power)
		M.DAWN:
			ward = 0.
			for id:int in world.enemies(f):
				var to:Vector3 = world.centre(f,id)-start
				if to.length()<=Book.REACH[action] and flat(aim).dot(flat(to))>FAN_COS:
					_deal(id,power+light*19,start)
		M.TRELLIS,M.PINS:
			_barrier(end-lateral*.5,end+lateral*.5,action)
		M.BLOOM:
			if _single(power+(18 if snagged.has(tether) else 0)):
				tagged[tether] = BREAK_DURATION*(1.5 if snagged.has(tether) else .75)
		M.GARDEN:
			_circle(end,3.25+spent*.23,power+spent*8,true)
			_expire()
		M.CROSSWIND:
			_single(power+(12 if spent else 0))
		M.SKIP:
			var bounce:Vector3 = world.surface(f,start.lerp(end,.55))-UP*.71
			if world.trace(f,start,bounce) and world.trace(f,bounce,end):
				_line(bounce,end+aim*1.5,.81,power)
		M.HORIZON:
			var release := start+lateral*smoothstep(0.,.56,SALVO[n]-.15)
			if world.trace(f,start,release):
				_line(release,end,.53,power)
		M.RETURN:
			_single(power+mini(1,spent)*24)
		M.SPLIT:
			var l := end-lateral*.5
			var r := end+lateral*.5
			if n<2:
				_circle(l if n==0 else r,1.45,power)
			else:
				_line(l,r,1.18,power+spent*11)
				_expire()
		M.STITCH:
			world.heal(f,end,12+spent*12)
		M.EBB:
			_mark(action,start,end,4.5)
		M.HONEY:
			if _single(power):
				_gain()
			trail_foe = tether
			_mark(action,end-flat(aim)*2.6,end,KEEP)
		M.BEE:
			if n==1 and not world.fetch(f,end,Book.REACH[action]):
				_gain()
				message("Nectar gathered")
		M.JELLY:
			if not cells:
				_gain()
			_mark(action,start,here,6.)
		M.CHART:
			_mark(action,end,end,SPAN)
		M.HOME:
			if mark==M.CHART:
				_dash(end-here,HOME_TIME,false)
				_expire()
		M.CONJUNCTION:
			_line(start,end,.48 if spent else 1.46,power+(43 if spent else cells*4))
			if spent:
				message("Eclipse")
			_expire()

func _beats() -> Array:
	match action:
		M.UNDERTOW: return PULL
		M.SLIPSTREAM: return CUTS
		M.KILN: return TIER_CUTS
		M.HORIZON: return SALVO
		M.SPLIT: return ARC
		M.BEE: return BEE_TIME
		M.DAWN: return [BARRIER]
	return [Book.CONTACT[action]]

func tick(dt:float) -> void:
	if region!=world.region(f):
		clean()
		region = world.region(f)
	for i in cooldown.size():
		if cooldown[i]>0.:
			cooldown[i] = maxf(0.,cooldown[i]-dt)
	for id:int in tagged.keys():
		tagged[id] -= dt
		if tagged[id]<=0.:
			tagged.erase(id)
	note_time = maxf(0.,note_time-dt)
	if f.poise<=0. or f.blocked_ui:
		cancel()
		if mark>=0:
			_expire()
		return
	if weapon<0:
		return
	ward = maxf(0.,ward-dt)
	grace = maxf(0.,grace-dt)
	_travel(dt)
	_tick_mark(dt)
	if weapon==7 and not cells and not busy:
		refilled += dt
		if refilled>KEEP:
			refilled = 0.
			_gain()
	if not busy:
		return
	time += dt
	var beats := _beats()
	while stage<beats.size() and time>=beats[stage]:
		_emit(stage)
		stage += 1
	if time>=Book.LENGTH[action]:
		action = NONE
		light = 0

func frame() -> float:
	# Retiming the hand poses is presentation only. Ordinary hit detection
	# continues to see the fighter at rest, avoiding a second free hit.
	if not busy:
		return f.frame
	var contact:float = Book.CONTACT[action]
	var total:float = Book.LENGTH[action]
	var pose_in:float = f.REST[f.gear]
	var pose_mid:float = [40.,153.,74.][f.gear]
	var pose_out:float = [92.,206.,139.][f.gear]
	if action in [M.TEMPER,M.FIRST_LIGHT,M.DAWN]:
		return lerpf(pose_in,30.,sin(PI*clampf(time/total,0.,1.)))
	if action in [M.HIGH_WATER,M.KILN]:
		pose_mid = 117.
		pose_out = 164.
	if action==M.SLIPSTREAM:
		if time<.42 and time>contact:
			return lerpf(40.,76.,(time-contact)/(.42-contact))
		if time>=.42:
			contact = .42
			pose_mid = 76.
			pose_out = 123.
	if f.gear!=f.SWORD:
		contact = .075 if action==M.CROSSWIND else .09
	if action==M.HORIZON:
		var last_release:float = SALVO.back()-.15
		if time>contact and time<last_release:
			return lerpf(119.,153.,absf(cos((time-contact)*PI/.16)))
		if time>=last_release:
			contact = last_release
	if time<contact:
		return lerpf(pose_in,pose_mid,smoothstep(0.,contact,time))
	return lerpf(pose_mid,pose_out,smoothstep(contact,total,time))
