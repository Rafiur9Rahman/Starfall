extends RefCounted
## A separate unreliable ordered frame keeps the four-player movement
## packet small. Every snapshot reconstructs the drill, even mid-flight.
## Only the host emits it. The client interpolates poses without hitting.
const Field := preload("res://room_3d/combat_field.gd")
const Fighter := Field.Fighter
const CAPACITY := 4
enum Header { MODE, TIMER, CYCLE, ENEMY, LEFT, RIGHT, AGE_A, AGE_B, COUNT }
enum Key { SLOT, SERIAL, GEAR, SHIELD, BOX, STATE, FRAME, STEPS, POISE, GUARD, RECOIL, SIDE, LIFT,
	BOUNCE, FRAME_HIT, NX, NY, NZ, D, AIM, YAW, X, Y, Z, SUBJECT, FLYING, PX, PY, PZ, VX, VY, VZ, AGE, COUNT }
var elapsed := INF
const STALE := .5

func pack(field:Field) -> PackedFloat32Array:
	var data := PackedFloat32Array([field.mode,field.timer,field.cycle,field.opponent,
		field.yard.hp[0],field.yard.hp[1],field.yard.age[0],field.yard.age[1]])
	for f:Fighter in [field.rival]+field.fighters.values():
		var p:Vector3 = f.shot.get("head",Vector3.ZERO)
		var v:Vector3 = f.shot.get("velocity",Vector3.ZERO)
		data.append_array(PackedFloat32Array([f.slot,f.serial,f.gear,float(f.shield),float(f.item_box),
			f.state,f.frame,f.steps,f.poise,f.raised,f.hit_age,f.defended,f.lift,f.bounced,
			f.bounce_frame,f.bounce_plane.x,f.bounce_plane.y,f.bounce_plane.z,f.bounce_plane.d,float(f.aiming),
			f.actor.rotation.y,f.target.x,f.target.y,f.target.z,f.subject,float(not f.shot.is_empty()),
			p.x,p.y,p.z,v.x,v.y,v.z,f.shot.get("age",0.)]))
	return data

func receive(game,field:Field,data:PackedFloat32Array) -> void:
	var players := data.size()-Header.COUNT
	if players<Key.COUNT or players>Key.COUNT*(CAPACITY+1) or players%Key.COUNT:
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
	for id in field.fighters.keys():
		if id not in included:
			game.depart(id)

func present(field:Field,dt:float,seen:bool) -> void:
	if is_finite(elapsed) and elapsed>STALE:
		elapsed = INF
		for id in field.fighters.keys():
			field.room.training.depart(id)
		field.reset()
	if seen or not field.fighters.is_empty():
		for f:Fighter in [field.rival]+field.fighters.values():
			if elapsed>0. and elapsed<STALE:
				var ticks := dt*Fighter.Score.FPS
				if f.state in [Fighter.State.DRAW,Fighter.State.RELEASE,Fighter.State.STRIKE,Fighter.State.STOW,Fighter.State.EQUIP]:
					f.frame += ticks
				if f.shot:
					f.shot.head += f.shot.velocity*dt
					f.shot.age += ticks
			f.clock += dt
			f.pose(dt,field.visible_to_viewer(f,seen))
	elapsed += dt
