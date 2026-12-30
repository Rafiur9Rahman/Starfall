extends RefCounted
## A separate unreliable ordered frame keeps the four-player movement
## packet small. Every snapshot reconstructs the drill, even mid-flight.
## Only the host emits it. The client interpolates poses without hitting.
const Field := preload("res://room_3d/combat_field.gd")
const Fighter := Field.Fighter
const CAPACITY := 4
enum Header { MODE, TIMER, CYCLE, ENEMY, LEFT, RIGHT, AGE_A, AGE_B, COUNT }
enum Key { SLOT, SERIAL, GEAR, SHIELD, BOX, STATE, FRAME, STEPS, POISE, GUARD, RECOIL, SIDE, LIFT,
	BOUNCE, FRAME_HIT, NX, NY, NZ, D, AIM, YAW, X, Y, Z, SUBJECT, FLYING, PX, PY, PZ, VX, VY, VZ, AGE, KIT, SERIES, CLOCKS, REFRESH,
	AX, AY, AZ, BX, BY, BZ, COUNT }
# PackedFloat32 holds integers through 24 bits exactly. Only presentation
# clocks are quantised. World positions stay full precision even underground.
const MASK := 31
const TIMER := 4095
const TIMER_HZ := 200.
const RECHARGE_HZ := 20.
const RECHARGE := 255
const KIT_VARIANT := 3
const MAX_ART := 27

static func _kit(f:Fighter) -> int:
	var art = f.arts
	if not art:
		return 0
	return f.variant | ((art.action+1)<<2) | ((art.mark+1)<<7) | (art.cells<<12) | (art.spent<<14)

static func _clocks(art) -> int:
	if not art:
		return 0
	return clampi(roundi(art.time*TIMER_HZ),0,TIMER) | (clampi(roundi(art.life*TIMER_HZ),0,TIMER)<<12)

static func _refresh(art) -> int:
	if not art or art.weapon<0:
		return 0
	var packed := 0
	for slot in 3:
		var wait:float = art.cooldown[art.weapon*3+slot]
		packed |= clampi(ceili(wait*RECHARGE_HZ),0,RECHARGE)<<(slot*8)
	return packed

var elapsed := INF
const STALE := .5

func pack(field:Field) -> PackedFloat32Array:
	var data := PackedFloat32Array([field.mode,field.timer,field.cycle,field.opponent,
		field.yard.hp[0],field.yard.hp[1],field.yard.age[0],field.yard.age[1]])
	for f:Fighter in [field.rival]+field.fighters.values():
		var p:Vector3 = f.shot.get("head",Vector3.ZERO)
		var v:Vector3 = f.shot.get("velocity",Vector3.ZERO)
		# A cast and an ordinary projectile are mutually exclusive. Use
		# those six floats for its endpoints. A four-player frame is 892 B.
		var art = f.arts
		var normal := f.bounce_plane.normal
		if art and art.busy:
			p = art.start
			v = art.end
			# The rebound plane only applies during a normal sword swing.
			normal = art.lateral
		data.append_array(PackedFloat32Array([f.slot,f.serial,f.gear,float(f.shield),float(f.item_box),
			f.state,f.frame,f.steps,f.poise,f.raised,f.hit_age,f.defended,f.lift,f.bounced,
			f.bounce_frame,normal.x,normal.y,normal.z,f.bounce_plane.d,float(f.aiming),
			f.actor.rotation.y,f.target.x,f.target.y,f.target.z,f.subject,float(not f.shot.is_empty()),
			p.x,p.y,p.z,v.x,v.y,v.z,f.shot.get("age",0.),
			_kit(f),art.sequence if art else 0,_clocks(art),_refresh(art),
			art.a.x if art else 0.,art.a.y if art else 0.,art.a.z if art else 0.,
			art.b.x if art else 0.,art.b.y if art else 0.,art.b.z if art else 0.]))
	return data

func receive(game,field:Field,data:PackedFloat32Array) -> void:
	var players := data.size()-Header.COUNT
	if players<Key.COUNT or players>Key.COUNT*(CAPACITY+1) or players%Key.COUNT:
		return
	# Reject a malformed packet as a whole, before mutating a rig or pool.
	for n in data:
		if not is_finite(n):
			return
	for offset in range(Header.COUNT,data.size(),Key.COUNT):
		var gear := int(data[offset+Key.GEAR])
		var packed := int(data[offset+Key.KIT])
		var choice := packed & KIT_VARIANT
		var skill := ((packed>>2)&MASK)-1
		if gear not in [-1,0,1,2] or choice<0 or choice>3 or (gear<0 and choice!=0):
			return
		if skill!=-1 and (choice==0 or skill<0 or floori(skill/3.)!=gear*3+choice-1 or data[offset+Key.FLYING]):
			return
		if ((packed>>7)&MASK)>MAX_ART:
			return
	elapsed = 0.
	field.mode = int(data[Header.MODE]) as Field.Mode
	field.timer = data[Header.TIMER]
	field.cycle = int(data[Header.CYCLE])
	field.opponent = int(data[Header.ENEMY])
	field.yard.hp.assign([int(data[Header.LEFT]),int(data[Header.RIGHT])])
	field.yard.age.assign([data[Header.AGE_A],data[Header.AGE_B]])
	var included := []
	for offset in range(Header.COUNT,data.size(),Key.COUNT):
		var id := int(data[offset+Key.SLOT])
		var f := field.rival
		if id!=Field.TIDE:
			var body = game._body(id)
			if not body:
				continue
			included.append(id)
			f = game._enter(id,body)
			body.training_gear = int(data[offset+Key.GEAR])!=Fighter.NONE
		else:
			f.actor.rotation.y = data[offset+Key.YAW]
		f.gear = int(data[offset+Key.GEAR])
		f.variant = int(data[offset+Key.KIT])&KIT_VARIANT
		f.serial = int(data[offset+Key.SERIAL])
		f.shield = bool(data[offset+Key.SHIELD])
		f.item_box = bool(data[offset+Key.BOX])
		f.state = int(data[offset+Key.STATE]) as Fighter.State
		f.frame = data[offset+Key.FRAME]
		f.steps = int(data[offset+Key.STEPS])
		f.poise = data[offset+Key.POISE]
		f.raised = data[offset+Key.GUARD]
		f.hit_age = data[offset+Key.RECOIL]
		f.defended = int(data[offset+Key.SIDE])
		f.lift = data[offset+Key.LIFT]
		f.bounced = int(data[offset+Key.BOUNCE])
		f.bounce_frame = data[offset+Key.FRAME_HIT]
		f.bounce_plane = Plane(data[offset+Key.NX],data[offset+Key.NY],data[offset+Key.NZ],data[offset+Key.D])
		f.aiming = bool(data[offset+Key.AIM])
		f.target = Vector3(data[offset+Key.X],data[offset+Key.Y],data[offset+Key.Z])
		f.subject = int(data[offset+Key.SUBJECT])
		if data[offset+Key.FLYING]:
			f.shot = {head=Vector3(data[offset+Key.PX],data[offset+Key.PY],data[offset+Key.PZ]),
				velocity=Vector3(data[offset+Key.VX],data[offset+Key.VY],data[offset+Key.VZ]),age=data[offset+Key.AGE]}
		else:
			f.shot.clear()
		if f.arts:
			_apply_art(f,data,offset)
	for id in field.fighters.keys():
		if id not in included:
			game.depart(id)

func _apply_art(f:Fighter,data:PackedFloat32Array,i:int) -> void:
	var art = f.arts
	var series := int(data[i+Key.SERIES])
	var fresh:bool = series!=art.sequence
	art.sequence = series
	var packed := int(data[i+Key.KIT])
	var time := int(data[i+Key.CLOCKS])
	var refresh := int(data[i+Key.REFRESH])
	art.action = ((packed>>2)&MASK)-1
	art.time = (time&TIMER)/TIMER_HZ
	art.cells = (packed>>12)&KIT_VARIANT
	art.spent = (packed>>14)&KIT_VARIANT
	if art.weapon>=0:
		for slot in 3:
			art.cooldown[art.weapon*3+slot] = ((refresh>>(8*slot))&RECHARGE)/RECHARGE_HZ
	if art.busy:
		art.start = Vector3(data[i+Key.PX],data[i+Key.PY],data[i+Key.PZ])
		art.end = Vector3(data[i+Key.VX],data[i+Key.VY],data[i+Key.VZ])
		art.lateral = Vector3(data[i+Key.NX],data[i+Key.NY],data[i+Key.NZ])
		art.ward = maxf(0.,art.Book.LENGTH[art.action]-art.time)
		if fresh:
			art.world.cast_fx(f,art.action,art.start,art.end,art.lateral,art.time)
	var last:int = art.mark
	art.mark = ((packed>>7)&MASK)-1
	art.life = ((time>>12)&TIMER)/TIMER_HZ
	art.a = Vector3(data[i+Key.AX],data[i+Key.AY],data[i+Key.AZ])
	art.b = Vector3(data[i+Key.BX],data[i+Key.BY],data[i+Key.BZ])
	if art.mark>=0 or last>=0:
		art.world.draw_mark(f,art.mark,art.a,art.b,art.life)

func present(field:Field,dt:float,seen:bool) -> void:
	if is_finite(elapsed) and elapsed>STALE:
		elapsed = INF
		for id in field.fighters.keys():
			field.room.training.depart(id)
		field.reset()
	if seen or not field.fighters.is_empty():
		for f:Fighter in [field.rival]+field.fighters.values():
			if elapsed>0. and elapsed<STALE:
				if f.arts and f.arts.busy:
					f.arts.time += dt
				var ticks := dt*Fighter.Score.FPS
				if f.state in [Fighter.State.DRAW,Fighter.State.RELEASE,Fighter.State.STRIKE,Fighter.State.STOW,Fighter.State.EQUIP]:
					f.frame += ticks
				if f.shot:
					f.shot.head += f.shot.velocity*dt
					f.shot.age += ticks
			f.clock += dt
			f.pose(dt,field.visible_to_viewer(f,seen))
	elapsed += dt
