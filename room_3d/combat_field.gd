extends RefCounted
## Host-only resolution. Never mix yard subjects, wildlife or player slots.
## The active clearing and host position select the complete contact list.
## A visitor never supplies an origin, victim, impact point or damage number.
signal landed(source:int,subject:int,kind:int,cut:int,damage:int,at:Vector3,normal:Vector3,blocked:bool)
const Wildlife := preload("res://room_3d/wild_habitats.gd")
const Map := preload("res://room_3d/deep_survey.gd")
const Sites := Wildlife.Sites
const Fighter := preload("res://room_3d/combat_fighter.gd")
const Yard := preload("res://room_3d/training_yard.gd")
const Score := Fighter.Score
const Road := Yard.Road
const TIDE := -1
const POST := -2
const TIDE_HP := 150
const HURT := [18,22,34]
const STRAW := [22,28,44]
const RANGED := [0,35,50]
const ARROW_SPEED := 16.
const SPELL_SPEED := 12.
const LEAD_LIMIT := 1.25 # seconds of motion at release
const LEAD_STEPS := 2
const GRAVITY := 4.8
const MAX_RANGE := 24.
const AIM_RANGE := 9.
const AIM_HELP := .066
# Half angles in degrees. Keep an acquired opponent a little longer when
# strafing, but release promptly when the player looks down or away.
const PAD_FAR := 28.
const PAD_NEAR := 68.
const PAD_BLADE := 85.
const PAD_VERTICAL := 36.
const STICKINESS := 9.
const SWITCH_BIAS := 7.
const DISTANCE_WEIGHT := .62
const MELEE_FOCUS := 2.7
const MAX_FOCUS := 20.
const MIN_FOCUS := .35
const BODY := Vector3(.41,.69,.41)
const TARGET := Vector3(Yard.POST_RADIUS,Yard.POST_RADIUS,.278)
const SHIELD := Vector3(.37,.425,.145)
const BLADE_RADIUS := .074
const MISSILE_RADIUS := [.0,.024,.1]
const CONTACT_STEPS := 3
const FRONT := .46
const SENSE := 3.85
const SWING_REACH := 2.12
const TURN_RATE := 4.4
const BRACED_TURN := .42
const GUARD_TIME := 2.36
const WARN_TIME := .79
const OPEN_TIME := 2.16
const RESET_TIME := 5.
const RESET_DELAY := .85
enum Mode { WAIT, GUARD, WARN, CUT, OPEN, DOWN }
var wildlife := Wildlife.new()
var fighters:Dictionary = {}
var rival:Fighter
var yard:Yard
var room
var mode := Mode.WAIT
var timer := 0.
var cycle := 1
var opponent := -1
var reset_delay := 0.
var hits := 0
var last := {}

func setup(scene,score:Score) -> void:
	room = scene
	yard = scene.town.valley.yard
	yard.wake()
	rival = Fighter.new(TIDE,yard.fighter_root,yard.partner,scene.kit,score,room.orbit.lens,true)
	reset()

func reset() -> void:
	rival.select(Fighter.SWORD)
	rival.shield = true
	rival.poise = TIDE_HP
	rival.rest = 0.
	rival.actor.rotation.y = 0.
	yard.hp.fill(Yard.HP)
	yard.age.fill(Yard.RESET_AFTER)
	mode = Mode.WAIT
	timer = 0.
	cycle = 1
	opponent = -1
	reset_delay = RESET_DELAY
	last.clear()

func _ready_player(f:Fighter) -> bool:
	return f.gear!=Fighter.NONE and not f.blocked_ui and f.poise>0. and (Yard.contains(f.actor.position) or Sites.zone(f.actor.position)!=Sites.NONE or Map.at(f.actor.position)>=0)

func _partner(dt:float) -> void:
	# Tidekeeper follows the closest armed participant, then commits to
	# the warned direction. Circling behind the shield is intentional.
	var focus:Fighter
	var gap := SENSE
	for f:Fighter in fighters.values():
		if not _ready_player(f) or not Yard.contains(f.actor.position):
			continue
		var d := f.actor.position.distance_to(rival.actor.position)
		if d<gap:
			gap = d
			focus = f
	timer -= dt
	if mode==Mode.DOWN:
		if timer<=0.:
			rival.poise = TIDE_HP
			mode = Mode.WAIT
		else:
			return
	if mode==Mode.CUT:
		if rival.state==Fighter.State.REST:
			mode = Mode.OPEN
			timer = OPEN_TIME
			cycle = cycle%3+1
		return
	if not focus:
		mode = Mode.WAIT
		rival.aiming = false
		opponent = -1
		return
	opponent = focus.slot
	if mode==Mode.WAIT or (mode==Mode.OPEN and timer<=0.):
		mode = Mode.GUARD
		timer = GUARD_TIME
		rival.aiming = true
	if mode==Mode.GUARD:
		var to := focus.actor.position-rival.actor.position
		var speed := BRACED_TURN if rival.guarded() else TURN_RATE
		rival.actor.rotation.y = rotate_toward(rival.actor.rotation.y,atan2(to.x,to.z),dt*speed)
		if timer<=0. and gap<=SWING_REACH:
			mode = Mode.WARN
			timer = WARN_TIME
			rival.aiming = false
		elif timer<=-GUARD_TIME:
			mode = Mode.OPEN
			timer = OPEN_TIME
			rival.aiming = false
	elif mode==Mode.WARN and timer<=0.:
		mode = Mode.CUT
		rival.begin(cycle)

func _lift(defender:Fighter,threat:Fighter) -> float:
	if not defender.aiming or not threat or threat.state!=Fighter.State.STRIKE or threat.steps<3:
		return 0.
	if threat.actor.position.distance_squared_to(defender.actor.position)>SENSE*SENSE:
		return 0.
	return Fighter.Rig.pulse(threat.frame,95.,113.,117.,130.)

func tick(dt:float,visible:bool) -> void:
	reset_delay = maxf(0.,reset_delay-dt)
	_partner(dt)
	for i in yard.hp.size():
		if yard.hp[i]<=0 and yard.age[i]>=Yard.RESET_AFTER:
			yard.hp[i] = Yard.HP
	rival.advance(dt)
	rival.lift = _lift(rival,fighters.get(opponent))
	rival.pose(dt,visible,false)
	for f:Fighter in fighters.values():
		if f.arts:
			f.arts.tick(dt)
		f.advance(dt)
		f.lift = _lift(f,rival)
		aim_at(f)
		f.pose(dt,visible_to_viewer(f,visible),false)
	# Solve both wrists and guards before resolving either direction.
	if mode!=Mode.DOWN:
		_blade(rival)
	for f:Fighter in fighters.values():
		if not _ready_player(f):
			continue
		if f.gear==Fighter.SWORD:
			_blade(f)
		else:
			_projectile(f,dt)
	# Sample effects last, after solving the physical rebound. This keeps
	# the leading end of a trail on the redirected tip on the impact tick.
	rival.present(dt,visible)
	for f:Fighter in fighters.values():
		f.present(dt,visible_to_viewer(f,visible))

func visible_to_viewer(f:Fighter,yard_visible:bool) -> bool:
	if f==rival or Yard.contains(f.actor.position):
		return yard_visible
	return room.outside and room.actor.position.distance_squared_to(f.actor.position)<Sites.DRAW*Sites.DRAW

func _centre(id:int) -> Vector3:
	if Map.is_foe(id):
		return room.depths.centre(id)
	if Sites.wild(id):
		return wildlife.centre(id)
	if id==TIDE:
		return rival.actor.position+Vector3.UP*Fighter.FOCUS_HEIGHT
	return yard.targets[POST-id]

func _clear_lane(f:Fighter,id:int,origin:Vector3,end:Vector3) -> bool:
	# Consider only physical obstacles and intact faces between the two.
	# Foot blockers are wider than the target artwork and never eat shots.
	var ray := PhysicsRayQueryParameters3D.create(origin,end,yard.town.STREET,yard.movement_only)
	ray.hit_from_inside = true
	if f.actor.get_world_3d().direct_space_state.intersect_ray(ray):
		return false
	for other:int in _contacts(f):
		if other==id:
			continue
		var extent:Vector3 = BODY if other==TIDE else TARGET
		if Map.is_foe(other):
			extent = room.depths.size(other)
		elif Sites.wild(other):
			extent = Sites.RADII[Sites.KIND[Sites.home(other)]]
		if _fraction(origin,end,_centre(other),extent)<1.:
			return false
	return true

func facing(f:Fighter) -> float:
	var prior := f.subject
	f.subject = Fighter.FREE_AIM
	if not f.pad_assist or not _ready_player(f) or f.state in [Fighter.State.STOW,Fighter.State.STORED,Fighter.State.CANCEL]:
		return f.aim.x
	var blade := f.gear==Fighter.SWORD
	# The left trigger always keeps the shield under the player’s direction.
	if blade and f.aiming:
		return f.aim.x
	var origin := f.actor.position+Vector3.UP*Fighter.FOCUS_HEIGHT
	var best := INF
	var heading := f.aim.x
	for id:int in _contacts(f):
		var point := _centre(id)
		var offset := point-origin
		var gap := offset.length()
		if gap<MIN_FOCUS or gap>(MELEE_FOCUS if blade else MAX_FOCUS):
			continue
		var yaw := atan2(offset.x,offset.z)
		var angle := absf(rad_to_deg(angle_difference(f.aim.x,yaw)))
		var vertical := absf(rad_to_deg(f.aim.y-asin(offset.y/gap)))
		var cone := PAD_BLADE if blade else lerpf(PAD_NEAR,PAD_FAR,smoothstep(MELEE_FOCUS,AIM_RANGE,gap))
		if id==prior:
			cone += STICKINESS
		if angle>cone or (not blade and vertical>PAD_VERTICAL):
			continue
		# Score from the camera heading. Running sideways must not throw
		# the lock to whatever direction the feet faced on the last tick.
		var score := angle+gap*DISTANCE_WEIGHT-(SWITCH_BIAS if id==prior else 0.)
		if score<best and _clear_lane(f,id,origin,point):
			f.subject = id
			heading = yaw
			best = score
	return heading

func aim_at(f:Fighter) -> Vector3:
	if f.subject!=Fighter.FREE_AIM and f.subject in _contacts(f) and _ready_player(f):
		f.target = _centre(f.subject)
		return f.target
	f.subject = Fighter.FREE_AIM
	var origin := f.actor.position+Vector3.UP*Fighter.FOCUS_HEIGHT
	var straight := f.actor.basis.z
	var ray := straight*cos(f.aim.y)+Vector3.UP*sin(f.aim.y)
	var aim := origin+ray*AIM_RANGE
	var best := INF
	# Preserve fine mouse aiming. A pad with no valid lock fires freely.
	if not f.pad_assist and f.gear in [Fighter.BOW,Fighter.STAFF]:
		for id:int in _contacts(f):
			var point := _centre(id)
			var along := (point-origin).dot(ray)
			if along<MIN_FOCUS or along>MAX_RANGE:
				continue
			var miss := (point-origin).cross(ray).length()
			if miss<.24+AIM_HELP*along and miss<best:
				best = miss
				aim = point
	f.target = aim
	return aim

# Transform the swept segment into a unit sphere. The resulting fraction
# also orders a shield, a nearer target, terrain and the far end of a shot.
static func _fraction(a:Vector3,b:Vector3,centre:Vector3,radii:Vector3) -> float:
	var p := (a-centre)/radii
	var d := (b-a)/radii
	var c := p.length_squared()-1.
	if c<=0.:
		return 0.
	var length_sq := d.length_squared()
	if length_sq<.0000001:
		return INF
	var along := p.dot(d)
	var disc := along*along-length_sq*c
	if disc<0. or along>0.:
		return INF
	var t := (-along-sqrt(disc))/length_sq
	return t if t>=0. and t<=1. else INF

func _defender(id:int) -> Fighter:
	return rival if id==TIDE else fighters.get(id)

func _contacts(f:Fighter) -> Array:
	var ids := []
	if f==rival:
		for slot:int in fighters:
			if Yard.contains(fighters[slot].actor.position):
				ids.append(slot)
		return ids
	if Map.at(f.actor.position)>=0:
		return room.depths.contacts(f)
	var site := Sites.zone(f.actor.position)
	if site!=Sites.NONE:
		return wildlife.contacts(f,site)
	if not Yard.contains(f.actor.position):
		return ids
	for i in yard.hp.size():
		if yard.hp[i]>0:
			ids.append(POST-i)
	if mode!=Mode.DOWN:
		ids.append(TIDE)
	return ids

func _test(f:Fighter,id:int,a:Vector3,b:Vector3,radius:float,from:Vector3) -> Dictionary:
	var pad := Vector3.ONE*radius
	var t := INF
	var shielded := false
	var normal := f.actor.basis.z
	if Map.is_foe(id):
		t = _fraction(a,b,room.depths.centre(id),room.depths.size(id)+pad)
	elif Sites.wild(id):
		t = _fraction(a,b,wildlife.centre(id),Sites.RADII[Sites.KIND[Sites.home(id)]]+pad)
	elif id<=POST:
		t = _fraction(a,b,yard.targets[POST-id],TARGET+pad)
	else:
		var target := _defender(id)
		if not target or not _ready_player(target):
			return {}
		var centre := target.actor.position+Vector3.UP*Fighter.FOCUS_HEIGHT
		t = _fraction(a,b,centre,BODY+pad)
		var incoming := from-centre
		incoming.y = 0.
		if target.guarded() and target.actor.basis.z.dot(incoming.normalized())>=FRONT:
			var guard := target.rig.guard
			var axes := guard.root.global_basis
			var inv := axes.inverse()
			var face := guard.face()
			var shield_t := _fraction(inv*(a-face),inv*(b-face),Vector3.ZERO,SHIELD+pad)
			if is_finite(shield_t) and (shield_t<=t or radius==BLADE_RADIUS):
				t = shield_t
				shielded = true
				normal = axes.z
	if not is_finite(t):
		return {}
	return {weight=t,point=a.lerp(b,t),blocked=shielded,subject=id,normal=normal}

func _apply(f:Fighter,contact:Dictionary,cut:int,direction:Vector3,special_power:=0) -> void:
	var id:int = contact.subject
	var guard:bool = contact.blocked
	var amount:int = STRAW[cut] if f.gear==Fighter.SWORD else RANGED[f.gear]
	if special_power>0:
		amount = special_power
	elif f.arts and not guard:
		amount += f.arts.bonus(id)
	if Map.is_foe(id):
		room.depths.hit(f,id,amount)
	elif Sites.wild(id):
		wildlife.hit(f,id,amount)
	elif id<=POST:
		yard.age[POST-id] = 0.
		yard.hp[POST-id] = maxi(0,yard.hp[POST-id]-amount)
	else:
		var victim := _defender(id)
		if guard:
			victim.guard_kick(cut)
			amount = 0
			if f.gear==Fighter.SWORD and not special_power:
				f.rebound(cut,Plane(contact.normal.normalized(),victim.rig.guard.face()))
		else:
			if f==rival:
				amount = room.training.arms.incoming(victim,HURT[cut],f.actor.position)
				guard = amount==0
			if amount>0:
				victim.hurt(amount)
			if id==TIDE and victim.poise<=0.:
				mode = Mode.DOWN
				timer = RESET_TIME
	if not special_power and not guard and f.arts:
		f.arts.strike(id)
	hits += 1
	var normal:Vector3 = contact.normal if guard else direction
	last = {source=f.slot,subject=id,kind=f.gear,cut=cut,blocked=guard,at=contact.point,damage=amount,frame=f.frame}
	landed.emit(f.slot,id,f.gear,cut,amount,contact.point,normal,guard)

func _blade(f:Fighter) -> void:
	var inner := f.rig.weapon.to_global(Vector3.UP*.13)
	var outer := f.model.to_global(f.rig.tip)
	var cut := f.active_cut()
	if cut>=0 and f.bounced!=cut:
		for id:int in _contacts(f):
			var key := Vector2i(id,cut)
			if f.hit.has(key):
				continue
			# The blade moves almost half a metre in one 60 Hz tick. Sweep
			# between the actual previous and current hand and tip positions.
			for j in range(1,CONTACT_STEPS+1):
				var w := float(j)/CONTACT_STEPS
				var start := f.last_inner.lerp(inner,w)
				var end := f.last_outer.lerp(outer,w)
				var contact := _test(f,id,start,end,BLADE_RADIUS,f.actor.position)
				if contact:
					f.hit[key] = true
					_apply(f,contact,cut,f.actor.basis.z)
					break
			if f.bounced==cut:
				break
	f.last_inner = inner
	f.last_outer = outer

func _launch(f:Fighter) -> void:
	var arrow := f.gear==Fighter.BOW
	var pos := f.model.to_global(f.rig.spell_launch)
	if arrow:
		pos = f.rig.bow.arrow.to_global(Vector3.LEFT*Fighter.Rig.ARROW_END)
	var destination := f.target
	if f.pad_assist and Map.is_foe(f.subject):
		var speed := ARROW_SPEED if arrow else SPELL_SPEED
		for iteration in LEAD_STEPS:
			var delay := minf(LEAD_LIMIT,destination.distance_to(pos)/speed)
			destination = room.depths.centre(f.subject,delay)
	elif f.pad_assist and Sites.wild(f.subject):
		var unit := wildlife.animal(f.subject)
		var speed := ARROW_SPEED if arrow else SPELL_SPEED
		for iteration in LEAD_STEPS:
			var delay := minf(LEAD_LIMIT,destination.distance_to(pos)/speed)
			destination = Wildlife.Terrain.ground(unit.intercept(delay))+Vector3.UP*Sites.HEIGHT[unit.kind]
	var span := destination-pos
	var flat := Vector2(span.x,span.z).length()
	var travel := maxf(.01,flat/ARROW_SPEED)
	var velocity := span.normalized()*SPELL_SPEED
	if arrow:
		velocity = span/travel+Vector3.UP*(.5*GRAVITY*travel)
	if span.dot(f.actor.basis.z)<.1:
		velocity = f.actor.basis.z*(ARROW_SPEED if arrow else SPELL_SPEED)
	f.shot = {head=pos,start=pos,velocity=velocity,age=0.}
	f.fired = true

func _projectile(f:Fighter,dt:float) -> void:
	var arrow := f.gear==Fighter.BOW
	var release := Score.ARROW_FREE if arrow else Score.CAST
	if f.state==Fighter.State.RELEASE and not f.fired and f.frame>=release:
		_launch(f)
		# Sweep through anything closer than the launching hand or circle.
		_flight(f,f.actor.position+Vector3.UP*Fighter.FOCUS_HEIGHT,f.shot.head)
		return
	if f.shot.is_empty():
		return
	var previous:Vector3 = f.shot.head
	var fall := Vector3.DOWN*GRAVITY if arrow else Vector3.ZERO
	f.shot.head += (f.shot.velocity+.5*fall*dt)*dt
	f.shot.velocity += fall*dt
	f.shot.age += dt*Score.FPS
	_flight(f,previous,f.shot.head)

func _flight(f:Fighter,a:Vector3,b:Vector3) -> void:
	var best := INF
	var nearest := {}
	var direction:Vector3 = f.shot.velocity.normalized()
	# Only solid street scenery can cut a shot short. Friendly avatars
	# live on STREET_PLAYER and the training proxies are tested below.
	var query := PhysicsRayQueryParameters3D.create(a,b,yard.town.STREET,yard.movement_only)
	query.hit_from_inside = true
	var obstacle := f.actor.get_world_3d().direct_space_state.intersect_ray(query)
	if obstacle:
		best = a.distance_to(obstacle.position)/maxf(.00001,a.distance_to(b))
	for id:int in _contacts(f):
		var contact := _test(f,id,a,b,MISSILE_RADIUS[f.gear],a-direction)
		if contact and contact.weight<best:
			best = contact.weight
			nearest = contact
	# Shots end at the same boundary that permits contact. No travelling
	# bolt can leave a clearing and find a target on another trail.
	var impact:Vector3 = nearest.point if nearest else b
	var site := Sites.zone(f.actor.position)
	var inside := Yard.contains(impact) if site==Sites.NONE else Sites.within(site,impact)
	var key := Map.at(f.actor.position)
	if key>=0:
		inside = Map.at(impact)==key and room.depths.active.has(key) and room.depths.active[key].map.passable(Map.feet(impact)-Map.origin(key))
	var ground := Map.Y if key>=0 else Road.height(impact.z)
	if (obstacle and not nearest) or not inside or impact.y<=ground or f.shot.start.distance_to(impact)>MAX_RANGE:
		f.shot.clear()
	elif nearest:
		_apply(f,nearest,0,direction)
		f.shot.clear()
