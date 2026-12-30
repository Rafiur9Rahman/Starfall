extends Node3D
const Model=preload("res://room_3d/oracle_model.gd")
const Look=preload("res://room_3d/character_look.gd")
const Fighter=preload("res://room_3d/expeditions/bay/combat_fighter.gd")
const Score=preload("res://room_3d/expeditions/shared/combat_score.gd")
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const Harness=preload("res://room_3d/expeditions/bay/mounts/harness.gd")
const Swim=preload("res://room_3d/expeditions/bay/swim.gd")
const StaffSeat=preload("res://room_3d/expeditions/bay/mounts/staff_seat.gd")
const Wake=preload("res://room_3d/expeditions/bay/mounts/water.gd")
const UP=Vector3.UP
const BOW=1
const STAFF=2
const HEALTH=120.
const DAMAGE=[.0,41.,34.]
const FIRE_RATE=[.0,1.55,1.43]
const BLAST_RADIUS=7.36
const VEIL_RADIUS=8.6
const VEIL_TIME=1.12
const STREAM_TIME=.78
const WIDE_TURN=1.25
var g
var model=Model.new()
var formation=preload("res://room_3d/expeditions/bay/item_formation.gd").new()
var fighter:Fighter
var motion=Swim.new()
var foam=Wake.new()
var sun=preload("res://room_3d/expeditions/bay/mounts/sunburst.gd").new()
var slip=preload("res://room_3d/expeditions/bay/mounts/skywake.gd").new()
var sun_armed=false
var splash_age=100.
var splash_origin=Vector3.ZERO
var powers=preload("res://room_3d/expeditions/bay/mounts/powers.gd").new()
var bodies=[]
var saddles=[]
var creatures=[]
var id=0
var frame:Node3D
var seat
var velocity=Vector3.ZERO
var air:float:
	get:return motion.air
var tint:Color:
	get:return R.COLORS[id]
var hp=HEALTH
var tonic=1
var flask=.0
var flinch=.0
var immune=.0
var deflected=0
var damage_done=.0
var aiming=false
var visor=.0
var s_age=100.
var special_delay=.0
var count=0
var aim_offset=.0
var special_impact=false
var rising_leap=false
var pulse_at=Vector3.ZERO
var draw_after=false
var last_fire=-100.
var landed_hits=0
var run_id=0
var running_time=.0
var demo=false
var spin_sign=1.
func build(game):
	g=game
	foam.fx=g.fx
	powers.build(self)
	for n in 3:
		var body=g.k.group(self,R.MOUNTS[n])
		var animal=load(R.ART[n]).new()
		animal.build(body,g.k)
		var rig=Harness.new()
		rig.build(body,g.k,n)
		creatures.append(animal)
		bodies.append(body)
		saddles.append(rig)
	add_child(model)
	model.build(g.k,0,g.traveller if not g.traveller.is_empty() else Look.preset(Look.NIGHTFALL))
	var score=Score.new()
	var player=AnimationPlayer.new()
	player.name="AnimationPlayer"
	score.add_child(player)
	add_child(score)
	fighter=Fighter.new(0,self,model,g.k,score,g.cam)
	fighter.select(BOW,true)
	reset(0,false)

func reset(next:int,display:bool):
	formation.reset()
	if fighter.gear not in [BOW,STAFF]:fighter.select(BOW,true)
	id=next
	demo=display
	frame=bodies[id]
	seat=saddles[id]
	for item in bodies:item.visible=item==frame
	run_id+=1
	velocity=Vector3.ZERO
	motion.reset(self)
	foam.reset()
	sun.reset()
	slip.reset()
	sun_armed=false
	splash_age=100.
	powers.clear()
	hp=HEALTH
	tonic=1
	flask=.0
	flinch=.0
	immune=.0
	deflected=0
	damage_done=.0
	aiming=false
	s_age=100.
	special_delay=.0
	count=0
	rising_leap=false
	special_impact=false
	aim_offset=.0
	visor=.0
	draw_after=false
	last_fire=-100.
	landed_hits=0
	running_time=.0
	spin_sign=1.
	fighter.clear()
	fighter.shield=false
	fighter.state=Fighter.State.REST
	fighter.cooldown=.0
	fighter.poise=100.
	fighter.frame=Fighter.REST[fighter.gear]
	fighter.moving=Vector3.ZERO
	model.transform=Transform3D.IDENTITY
	model.leave_saddle()
	model._movement=.0
	model._run_mix=.0
	model.visible=not demo
	rotation.y=PI
	fighter.last_position=position
	pose(.001)
	fighter.effects.reset_loaner()

func equip(gear:int):
	if fighter.arts and fighter.arts.busy:return
	if gear not in [BOW,STAFF] or fighter.gear==gear:return
	formation.reset()
	fighter.select(gear,true)
	formation.play(fighter)
	fighter.cooldown=.0
	draw_after=false
	g.cue("equip",1.31)

func skill_ready()->bool:
	return special_delay<=.0 and motion.state!=Swim.State.DIVE and not rising_leap and (id!=0 or motion.state==Swim.State.LEAP or motion.stamina>=Swim.LEAP_COST)

func cancel_input(clear_shot=false):
	aiming=false
	visor=.0
	draw_after=false
	fighter.held=false
	fighter.aiming=false
	fighter.raised=0.
	if clear_shot:fighter.clear()
	elif fighter.state in [Fighter.State.HELD,Fighter.State.DRAW]:fighter.state=Fighter.State.CANCEL
	motion.grace=.0
	motion.pending=""

func hit(amount:float,origin:Vector3,physical:bool,tag:String)->bool:
	if hp<=0. or immune>0.:return false
	var veil=id==1 and s_age<VEIL_TIME
	var deep=motion.intangible and tag!="breach"
	var above=(motion.air>1.32 and tag.begins_with("bite")) or (motion.air>2.21 and tag=="rush")
	if above and tag=="rush" and not veil:
		g.message("Over the crest",.59)
		return false
	if veil or deep or above:
		deflected+=1
		g.message("Moonveil" if veil else ("Slipped below" if deep else "Clear of the jaws"),.64)
		g.pad.vibration(.16,.065)
		return false
	var wave=tag.begins_with("crest") or tag.begins_with("slam") or tag=="wake"
	var missile=tag.begins_with("thunder") or tag.begins_with("wire") or tag.begins_with("shell") or tag=="fork"
	amount=g.arms.incoming(amount,origin,missile,wave)
	if amount<=0.:return false
	var d=R.flat(position-origin).normalized()
	immune=Swim.DAMAGE_GRACE
	hp=maxf(1. if g.practice else 0.,hp-amount)
	motion.knock=d*(6.7 if physical else 4.25)
	motion.jolt=Vector3(d.dot(motion.heading_dir)*.21,-.083,d.dot(UP.cross(motion.heading_dir))*.31)
	flinch=.28
	g.flash=.29
	g.cue("hurt",1.07)
	g.pad.vibration(.52,.158)
	if air<.74:foam.break_at(position,.9)
	elif tag=="skyjaw" or tag.begins_with("thunder") or tag.begins_with("shell"):
		if motion.flying:
			motion.pilot_landing=false
			motion.folding=true
			motion.flight_dive=false
		g.fx.puff(position+UP*.43,Color("ff9477"),1.3)
	g.pop(position+UP*1.43,"−"+str(int(amount)),Color("ff9887"))
	return true

func ride_over(origin):
	motion.wave_clear+=1
	motion.jolt.y=.047
	g.pad.vibration(.092,.064)
	g.cue("chime",1.29)

func _strike(damage:float,location:Vector3):
	if not g.has_target():return
	var before=g.boss.hp
	if g.boss.take_blow(damage,location,fighter.gear,0,true):
		special_impact=true
		damage_done+=before-g.boss.hp
		g.pad.vibration(.27,.075)
		g.fx.puff(location,tint,.9)

func double_takeoff():
	# Both swimmers can spring from the air at any time. X is only spent
	# if Ripplefin's player explicitly armed a Sunburst.
	if id==0:
		rising_leap=false
		sun.launch(self)
	elif id==1:slip.lunar_launch(self)
func break_water():
	slip.breach(self)

func landing_burst():
	if id==0:sun.land(self)
	if not sun_armed:
		foam.wave(position,3.2,tint)
		return
	sun_armed=false
	foam.wave(position,BLAST_RADIUS,tint)
	g.cue("drum",1.22)
	g.pad.vibration(.39,.133)
	splash_origin=R.flat(position)
	splash_age=.0

func _begin_sun():
	sun_armed=true
	s_age=.0
	special_delay=R.COST[id]
	special_impact=false
	count+=1
	g.cue("chime",1.12)

func cast_special():
	if not skill_ready():return
	if id==0:
		_begin_sun()
		if motion.state!=Swim.State.LEAP:
			motion.jump()
			rising_leap=true
		elif motion.double:
			# Power up a natural double without inventing a third jump.
			sun.launch(self)
		elif motion.leap_progress<.17:
			rising_leap=true
		else:motion.jump(true)
		return
	elif id==1:
		pulse_at=R.flat(position)
		foam.wave(position,VEIL_RADIUS,tint)
		g.cue("lunar",1.06)
		g.pad.vibration(.146,.078)
	else:
		g.cue("waterspout",1.24)
	s_age=.0
	special_delay=R.COST[id]
	special_impact=false
	count+=1

func _ability(dt):
	if g.fx.enabled:
		if id==0:sun.tick(self,dt)
		slip.tick(self,dt)
		powers.veil(self)
	# Compare contact to the same moving edge we draw. An enemy that
	# jumped clear of the wave should not take an invisible splash.
	if id==0 and splash_age<.64:
		var old=splash_age
		splash_age+=dt
		if g.has_target() and not special_impact:
			var front=foam.radius_at(BLAST_RADIUS,splash_age)
			var back=foam.radius_at(BLAST_RADIUS,old)
			var distance=splash_origin.distance_to(g.boss.pos)
			if distance<=front+g.boss.hit_radius and distance>=back-g.boss.hit_radius and g.boss.lift<1.54:
				_strike(89.,g.boss.attack_target())
	if id==1 and s_age<VEIL_TIME:
		var front=VEIL_RADIUS*(1.-pow(1.-clampf(s_age/.64,0.,1.),2.))
		if not special_impact and g.has_target() and s_age<.66:
			var d=g.boss.pos.distance_to(pulse_at)
			if d<=front+g.boss.hit_radius:_strike(54.,g.boss.attack_target())
	if id!=2 or s_age>STREAM_TIME:return
	var nozzle=creatures[2].muzzle()
	var p=clampf((s_age-.14)/.27,.0,1.)
	var aim=g.target()
	var stream=(aim-nozzle).normalized()
	if R.flat(stream).dot(motion.heading_dir)<.01 and (not motion.flying or nozzle.distance_to(aim)>11.):
		stream=motion.heading_dir+UP*.012
	var endpoint=nozzle+stream*minf(17.,nozzle.distance_to(aim)) * p
	var intensity=minf(1.,s_age*11.)*minf(1.,(STREAM_TIME-s_age)*5.)
	g.fx.glow(nozzle,.57*intensity,tint)
	if p<=.0:return
	if g.fx.enabled:powers.cannon(nozzle,endpoint,s_age,intensity)
	if not special_impact and g.has_target() and endpoint.distance_to(aim)<1.18:
		_strike(89.,endpoint)
		g.cue("water",1.12)
func _actions(dt):
	var pad=g.pad
	if pad.take("bow"):equip(BOW)
	elif pad.take("staff"):equip(STAFF)
	elif pad.take("cycle"):equip(BOW if fighter.gear==STAFF else STAFF)
	if not g.training and pad.take("tonic") and flask<=0.:
		if hp>=HEALTH:g.message("Already at full health",.65)
		elif tonic==0:g.message("No tonic left",.76)
		else:
			flask=1.22
			hp=minf(HEALTH,hp+42.)
			tonic-=1
			g.cue("heal")
	if pad.take("glide"):
		g.assist=not g.assist
		g.message("Circle while aiming" if g.assist else "Manual swimming",1.)
	aiming=pad.pressed("guard") and motion.state!=Swim.State.DIVE
	if motion.state==Swim.State.DIVE:return
	if pad.take("roll"):
		if skill_ready():cast_special()
		elif not rising_leap:g.message("Skill recovering" if special_delay>0. else "Catch your breath",.57)
	if fighter.arts and fighter.arts.busy:return
	if aiming and not fighter.aiming:fighter.request(Fighter.InputCode.AIM)
	elif not aiming and fighter.aiming:fighter.request(Fighter.InputCode.LOWER)
	var tap=pad.take("attack")
	var down=pad.pressed("attack")
	if (tap or (down and not fighter.held)) and fighter.state in [Fighter.State.REST,Fighter.State.EQUIP]:
		fighter.request(Fighter.InputCode.PRESS)
	if not down:
		if fighter.held and fighter.state==Fighter.State.EQUIP:draw_after=true
		fighter.request(Fighter.InputCode.RELEASE)
	if draw_after and fighter.state==Fighter.State.REST:
		fighter.begin(1)
		fighter.held=false
		draw_after=false
	if down or tap or aiming:visor=.33

func tick(dt:float,d:Vector3):
	running_time+=dt
	for name_ in ["special_delay","flask","flinch","immune","visor"]:
		set(name_,maxf(0.,get(name_)-dt))
	s_age+=dt
	aiming=g.pad.pressed("guard")
	motion.tick(dt,d)
	if rising_leap and motion.can_double and motion.leap_progress>=.445:
		motion.jump(true)
	_actions(dt)
	var target=g.target()
	fighter.target=target
	var trained=g.has_target() and motion.state!=Swim.State.DIVE
	var gap=R.flat(target-position)
	var yaw=R.yaw(gap) if trained and gap.length_squared()>.04 else motion.heading
	var desired=angle_difference(motion.heading,yaw)
	if absf(desired)>2.93:desired=absf(desired)*spin_sign
	elif absf(desired)>.3:spin_sign=signf(desired)
	var at_rest=visor<=.0 and fighter.state==Fighter.State.REST and not fighter.arts.busy
	if at_rest:desired=clampf(desired,-.64,.64)
	aim_offset=lerp_angle(aim_offset,desired,1.-exp(-dt*(7. if at_rest else 17.)))
	rotation.y=motion.heading+aim_offset
	pose(dt)
	_fire(dt)
	fighter.present(dt,DisplayServer.get_name()!="headless" and motion.depth<.64)
	formation.tick(fighter,g.fx,dt)
	_ability(dt)
	foam.tick(dt,g.time,self)

func pose(dt):
	var m=motion
	var lift=smoothstep(.04,1.54,m.air)
	var special=1.-smoothstep(.21,1.06,s_age)
	frame.global_transform=Transform3D(m.frame_basis(),position+UP*m.float_y(g.time))
	if id!=2:creatures[id].float_pose=m.float_mix
	if id==0:
		creatures[0].leap_pose(m.double_mix,m.leap_progress)
		if sun_armed:special=maxf(special,.87)
	if id==2:
		special*=smoothstep(.0,.12,s_age)
		creatures[2].flight_pose(m.wing_mix,m.flight_phase,clampf(m.lift_speed*.165,-1.,1.))
	if id==2:
		var ready_to_fire=not demo and (aiming or visor>0. or fighter.held or fighter.state in [Fighter.State.DRAW,Fighter.State.RELEASE])
		creatures[2].aim_pose(aim_offset,ready_to_fire and fighter.gear==BOW,dt,ready_to_fire and fighter.gear==STAFF)
	creatures[id].animate(g.time,m.phase,m.pace,m.bank,m.pitch,lift,special)
	seat.flow(m.phase,m.pace)
	if demo:return
	# The weapon rig solves the upper body first. Seat and legs stay in
	# saddle space even while the rider twists to cover the opposite side.
	var local_aim=Basis(UP,aim_offset)
	model.global_transform=Transform3D(frame.global_basis*local_aim,frame.global_position)
	model.pose(dt,.0,.0)
	fighter.advance(dt*FIRE_RATE[fighter.gear])
	fighter.pose(dt,true,false)
	fighter.sound.motion.pitch_scale=FIRE_RATE[fighter.gear]
	fighter.sound.motion.unit_size=12.
	fighter.sound.strike.unit_size=13.
	fighter.sound.sustain.unit_size=10.
	var r=model
	var posture=.039*m.pace*sin(m.phase+.4)+.047*lift
	var duck=clampf(m.depth*.69,.0,1.)
	var lean=.11+.116*m.pace+.17*m.surge+.41*duck+.12*lift-.116*m.pitch
	var recoil=.236*sin(flinch*PI/.28)
	var upper=r._body.global_basis.orthonormalized()
	r._hips.position=seat.rider_at+UP*(posture*.25)
	r._hips.basis=local_aim.inverse()
	r._body.global_basis=upper
	if fighter.gear==BOW:lean=lerpf(lean,-.16,smoothstep(71.,105.,minf(fighter.frame,271.-fighter.frame)))
	r._body.rotation.x+=lean-recoil
	r._body.rotation.z-=m.bank*.164
	r._head.rotation.x-=lean*.62
	for j in 2:
		var side=-1. if j==0 else 1.
		var leg=Basis(Quaternion(Vector3.DOWN,Vector3(.299*side,-.138,.088+posture).normalized()))
		var foot=Basis(Quaternion(Vector3.DOWN,Vector3(.04*side,-.211,-.085+.038*m.pitch).normalized()))
		r._thighs[j].basis=leg
		r._shins[j].basis=leg.inverse()*foot
		r._boots[j].basis=foot.inverse()*Basis(UP,.12*side)
		r._tails[j].rotation.y=.51*side
		r._tails[j].scale.y=.49
	if r._garment.trailing_back:
		r._cape.rotation=Vector3(.79+.29*m.pace+.25*lift+.061*sin(m.phase),-m.bank*.29,.072*sin(m.phase*.83))
		r._cape.scale.y=.68+.07*m.pace
	# Effects are drawn in model space after the seat, bank and shoulder
	# adjustments. Read the final attachments in the finished pose.
	var rig=fighter.rig
	if fighter.gear==BOW:
		rig.nock_at=model.to_local(rig.weapon.to_global(rig.bow.nock))
	else:
		StaffSeat.apply(self)
		_align_circle()
		rig.tip=model.to_local(rig.weapon.to_global(rig.focus_tip))
		rig.casting_palm=model.to_local(model._elbows[0].to_global(Vector3.DOWN*Model.WRIST))
		rig.palm_gesture.position=rig.casting_palm
	fighter.rig.weapon.visible=duck<.8 and (fighter.gear!=BOW or fighter.rig.summon.progress>.001)
	if fighter.rig.palm_gesture and duck>.8:fighter.rig.palm_gesture.hide()

# Keep the lower rim above water while the mount is pitched forward.
# Orient the seal in the direction of the bolt, without introducing a
# 180-degree flip when the target brushes the edge of the circle.
func _align_circle():
	var rig=fighter.rig
	var world=model.to_global(rig.spell_launch)
	var flat_dir=R.direction(motion.heading+aim_offset)
	if motion.depth<.38:
		world.y=maxf(world.y,1.02+air)
	if g.has_target() and R.flat(fighter.target-position).length()<3.64:
		var close=1.-smoothstep(2.31,3.64,R.flat(fighter.target-position).length())
		world+=UP*close*.41-flat_dir*close*.64
	rig.spell_launch=model.to_local(world)
	var dir=fighter.target-world
	if dir.length_squared()<.001:dir=flat_dir
	var facing=dir.normalized()
	var course=R.flat(facing)
	var n=flat_dir.lerp(course,clampf(.75*flat_dir.dot(course),.0,.75)).normalized()
	var normal=(n*maxf(.34,course.length())+UP*facing.y).normalized()
	var lateral=UP.cross(normal).normalized()
	var world_frame=Basis(lateral,normal.cross(lateral),normal)
	rig.spell_frame=model.global_basis.inverse()*world_frame

func _fire(dt):
	var arrow=fighter.gear==BOW
	if fighter.state==Fighter.State.RELEASE and not fighter.fired and fighter.frame>=(Score.ARROW_FREE if arrow else Score.CAST):
		fighter.fired=true
		if motion.state!=Swim.State.DIVE:
			var pos=model.to_global(fighter.rig.spell_launch)
			if arrow:pos=fighter.rig.weapon.to_global(fighter.rig.bow.nock+Vector3.LEFT*Fighter.Rig.ARROW_END)
			var aim=fighter.target-pos
			if aim.length_squared()<.001:aim=basis.z
			var drop=id==2 and air>.8 and g.has_target() and aim.y<-.12*R.flat(aim).length() and R.flat(aim).length()>.08
			if drop:aim.y=-.12*R.flat(aim).length()
			last_fire=running_time
			fighter.shot={loft=drop,head=pos,start=pos,velocity=aim.normalized()*(36. if arrow else 26.),age=0.,locked=g.has_target(),generation=g.lock_stamp}
	if fighter.shot.is_empty():return
	var shot=fighter.shot
	var from=shot.head
	var tracking=shot.locked and shot.generation==g.lock_stamp and g.has_target()
	if tracking and shot.age<Score.FPS*.62:
		var offset=g.target()-from
		if offset.length_squared()>.01:
			var swivel=(1.-exp(-16.*dt))
			if shot.get("loft",false):swivel*=smoothstep(1.45,2.85,from.distance_to(shot.start))
			shot.velocity=shot.velocity.normalized().slerp(offset.normalized(),swivel)*shot.velocity.length()
	shot.head+=shot.velocity*dt
	shot.age+=dt*Score.FPS
	if g.has_target():
		var mark=g.target()
		var closest=Geometry3D.get_closest_point_to_segment(mark,from,shot.head)
		if closest.distance_to(mark)<g.boss.hit_radius+.16:
			var before=g.boss.hp
			if g.boss.take_blow(DAMAGE[fighter.gear]+fighter.arts.bonus(g.arms.PRIMARY),closest,fighter.gear,0):
				fighter.arts.strike(g.arms.PRIMARY)
				damage_done+=before-g.boss.hp
				landed_hits+=1
			shot.clear()
			return
	if shot.head.y<-.18:
		foam.break_at(shot.head,.32)
		shot.clear()
	elif shot.age>1.37*Score.FPS:shot.clear()
