extends Node3D

const Model = preload("res://room_3d/oracle_model.gd")
const Look = preload("res://room_3d/character_look.gd")
const Fighter = preload("res://room_3d/expeditions/keep/combat_fighter.gd")
const Score = preload("res://room_3d/expeditions/shared/combat_score.gd")
const Motion = preload("res://room_3d/expeditions/keep/motion.gd")
const R = preload("res://room_3d/expeditions/keep/roster.gd")
const SPEED = 6.45
const RECOVER = 38.
const STEP_COST = 17.
# Extra time after landing. Evasion protects for the same frames as 1.1.
const STEP_RECOVERY=.20
const ROLL_RECOVERY=.25
# A lock is a fixed, close target. Shorten the draw and follow-through only
# while firing on its links. Real arrow release and hit checks still apply.
const WARD_DRAW=1.33
var link_queue=false
const CHILL_SECONDS=1.6
const CHILLED_SPEED=.45
const ROLL_COST = 28.
const HEALTH = 120.
const BUFFER = .155
const RATE = [1.32,1.55,1.33]
const DAMAGE = [21.,41.,32.]
const LIMIT = R.RADIUS-.36
enum Move {GROUND, JUMP, STEP, ROLL}

var storm=preload("res://room_3d/expeditions/keep/lightning/grozabrand.gd").new()
var model = Model.new()
var fighter:Fighter
var game
var move=Move.GROUND
var clock=0.
var motion_heading=Vector3.FORWARD
var velocity=Vector3.ZERO
var impulse=Vector3.ZERO
var hp=HEALTH
var stamina=100.
var rest=0.
var damage_cool=0.
var slow=0.
var thaw=0.
var freeze=0.
var tonic=3
var flask=0.
var flinch=0.
var side=0
var queued=""
var window=0.
var evade_delay=0.
var previous_roll=false
var streak=0
var count=[0,0,0,0]
var landed=0
var deflected=0
var received=0.
var last_strike=-1
var release_again=false
var face_time=0.
var unarmed=false
var hood_cloud=PackedVector3Array()

func build(g):
	game=g
	storm.build(self)
	add_child(model)
	model.build(g.k,0,g.traveller if not g.traveller.is_empty() else Look.preset(Look.NIGHTFALL))
	# Roll contact uses the actual hood, hair and head, in head-local space.
	var head_inverse=model._head.global_transform.affine_inverse()
	var points={}
	for piece:MeshInstance3D in model._head.find_children("*","MeshInstance3D",true,false):
		if piece.mesh==null or not piece.visible: continue
		var local=head_inverse*piece.global_transform
		for surface in piece.mesh.get_surface_count():
			for point in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				points[local*point]=true
	hood_cloud=PackedVector3Array(points.keys())
	var score=Score.new()
	var player=AnimationPlayer.new()
	player.name="AnimationPlayer"
	score.add_child(player)
	add_child(score)
	fighter=Fighter.new(0,self,model,g.k,score,g.cam)
	equip(0)
	reset()

func reset():
	storm.reset()
	hp=HEALTH
	unarmed=false
	stamina=100.
	impulse=Vector3.ZERO
	velocity=Vector3.ZERO
	move=Move.GROUND
	clock=0.
	damage_cool=0.
	slow=0.
	thaw=0.
	freeze=0.
	rest=0.
	tonic=3
	flask=0.
	flinch=0.
	queued=""
	window=0.
	evade_delay=0.
	face_time=0.
	streak=0
	count=[0,0,0,0]
	landed=0
	received=0.
	deflected=0
	last_strike=-1
	release_again=false
	link_queue=false
	fighter.clear()
	fighter.cooldown=0.
	fighter.poise=100.
	fighter.state=Fighter.State.REST
	fighter.frame=Fighter.REST[fighter.gear]
	model.transform=Transform3D.IDENTITY
	model._movement=0.
	model._run_mix=0.
	fighter.last_position=position
	pose(.001)

func equip(index:int):
	if fighter.arts and fighter.arts.busy:return
	unarmed=false
	if fighter.gear==index: return
	fighter.select(index,true)
	fighter.shield=true
	fighter.cooldown=0.
	last_strike=-1
	release_again=false
	link_queue=false
	if fighter.rig: game.cue("equip",1.+.12*index)

func swap_blade():
	if fighter.arts and fighter.arts.busy:return
	var had_groza=fighter.has_grozabrand()
	if fighter.arts:
		fighter.arts.clean()
		fighter.arts.variants[0]=0
		if fighter.gear==0:fighter.variant=0
	var chosen=fighter.Blade.CINDERBELL if had_groza else fighter.Blade.GROZABRAND
	fighter.clear()
	fighter.blade=chosen
	equip(0)
	unarmed=false
	last_strike=-1
	fighter.cooldown=0.
	game.cue("equip",1.32 if fighter.has_grozabrand() else .89)
	game.message("Grozabrand" if fighter.has_grozabrand() else "Cinderbell",.84)

func cancel_input():
	storm.clear_buffer()
	fighter.held=false
	fighter.aiming=false
	fighter.raised=0.
	if fighter.state in [Fighter.State.HELD,Fighter.State.DRAW]:
		fighter.state=Fighter.State.CANCEL
	release_again=false
	link_queue=false
	queued=""
	window=0.

func spend(cost:float):
	stamina=clampf(stamina-cost,0.,100.)
	rest=.51

func chill():
	if slow>0. or thaw>0. or hp<=0.: return
	thaw=CHILL_SECONDS+.79
	slow=CHILL_SECONDS
	game.cue("slow")

func evade_readiness():
	if move==Move.STEP:return clock/(Motion.SIDE+STEP_RECOVERY)
	if move==Move.ROLL:return clock/(Motion.ROLL+ROLL_RECOVERY)
	if evade_delay<=0.:return 1.
	return 1.-evade_delay/(Motion.ROLL+ROLL_RECOVERY if previous_roll else Motion.SIDE+STEP_RECOVERY)

func invulnerable():
	if move==Move.STEP: return clock>=.019 and clock<=.224
	if move==Move.ROLL: return clock>=.056 and clock<=.455
	return false

func start(action:String,d:Vector3) -> bool:
	if move!=Move.GROUND: return false
	if action!="jump" and evade_delay>0: return false
	var cost=STEP_COST if action=="step" else (ROLL_COST if action=="roll" else 0.)
	if stamina<cost:
		game.message("Catch your breath",.54)
		return false
	if action=="jump":
		move=Move.JUMP
		game.cue("jump")
		side=1-side
	else:
		spend(cost)
		move=Move.STEP if action=="step" else Move.ROLL
		fighter.clear()
		fighter.cooldown=0.
		release_again=false
		face_time=0.
		motion_heading=d.normalized() if d.length()>.12 else (-basis.z if move==Move.STEP else basis.z)
		if move==Move.ROLL:
			rotation.y=R.yaw(motion_heading)
			if not unarmed:game.fx.puff(position+Vector3.UP*.79,Color("ffcf82"),.564)
		game.cue(action)
		game.fx.puff(position,Color("85f7ef"),.68)
	count[move]+=1
	clock=0.
	return true

func hit(amount:float,origin:Vector3,blockable:bool=true,push:float=1.0,projectile:=false,wave:=false) -> bool:
	if hp<=0. or damage_cool>0: return false
	if invulnerable():
		damage_cool=.14
		deflected+=1
		game.message("Evaded",.38)
		game.pad.vibration(.11,.056)
		return false
	amount=game.arms.incoming(amount,origin,projectile,wave)
	if amount<=0.:return false
	var dir=(R.flat(origin)-R.flat(position)).normalized()
	if blockable and fighter.guarded() and (dir.dot(basis.z)>.15 or dir.is_zero_approx()):
		if stamina>=11:
			spend(11.)
			fighter.guard_kick(0)
			fighter.impact(position+basis.z*.53+Vector3.UP*.82,-basis.z,0,0,true)
			game.message("Blocked",.54)
			game.pad.vibration(.24,.087)
			damage_cool=.27
			deflected+=1
			impulse=-dir*push*2.
			return false
		fighter.aiming=false
		fighter.raised=0.
		game.message("Guard broken",.65)
	received+=amount
	hp=maxf(1. if game.practice else 0.,hp-amount)
	damage_cool=.62
	flinch=.27
	impulse=-dir*push*5.2
	game.flash=.3
	game.cue("hurt")
	game.fx.puff(position+Vector3.UP*.9,Color("ff7358"),1.2)
	game.pop(position+Vector3.UP*1.38,"−"+str(int(amount)),Color("ff9b86"))
	game.pad.vibration(.55,.162)
	return true

func tick(dt:float,d:Vector3):
	var pad=game.pad
	clock+=dt
	rest=maxf(0.,rest-dt)
	damage_cool=maxf(0.,damage_cool-dt)
	slow=maxf(0.,slow-dt)
	thaw=maxf(0.,thaw-dt)
	freeze=maxf(0.,freeze-dt)
	flask=maxf(0.,flask-dt)
	flinch=maxf(0.,flinch-dt)
	face_time=maxf(0.,face_time-dt)
	evade_delay=maxf(0.,evade_delay-dt)
	window=maxf(0.,window-dt)
	if rest<=0 and move not in [Move.STEP,Move.ROLL]:
		stamina=minf(100.,stamina+dt*RECOVER*(.47 if fighter.guarded() else 1.))
	if move!=Move.GROUND:
		var duration=[0.,Motion.JUMP,Motion.SIDE,Motion.ROLL][move]
		if clock>=duration:
			if move==Move.JUMP: landed+=1
			else:
				previous_roll=move==Move.ROLL
				evade_delay=ROLL_RECOVERY if previous_roll else STEP_RECOVERY
			move=Move.GROUND
			clock=0.
			position.y=0.
	if storm.update(dt,d):
		fighter.advance(dt*RATE[0])
		pose(dt)
		fighter.present(dt,DisplayServer.get_name()!="headless")
		return
	for key in ["jump","step","roll"]:
		if pad.take(key):
			queued=key
			window=BUFFER
	if freeze>0.:
		d=Vector3.ZERO
		window=0.
	elif window>0 and start(queued,d): window=0.
	if move not in [Move.ROLL,Move.STEP]:
		if pad.take("sword"): equip(0)
		elif pad.take("bow"): equip(1)
		elif pad.take("staff"): equip(2)
		elif pad.take("cycle"):
			if game.dojo:
				unarmed=not unarmed
				fighter.clear()
				game.cue("equip")
				game.message("Hands free" if unarmed else "Weapon drawn",.84)
			else: equip((fighter.gear+1)%3)
		if pad.take("tonic") and flask<=0:
			if hp>=HEALTH: game.message("Already at full health",.75)
			elif tonic<=0: game.message("No tonics left",.8)
			else:
				tonic-=1
				flask=1.2
				var gain=minf(42.,HEALTH-hp)
				hp+=gain
				game.cue("heal")
				game.pop(position+Vector3.UP*1.4,"+"+str(int(gain)),Color("80ffd7"))
				game.fx.puff(position+Vector3.UP*.69,Color("75ffad"),1.4)
		if unarmed and (pad.pressed("attack") or pad.pressed("guard")):unarmed=false
		if not unarmed and not fighter.arts.busy:_attack_input(pad)
	var tgt:Vector3=game.target()
	fighter.target=tgt
	var speed=SPEED*(CHILLED_SPEED if slow>0 else 1.)
	if fighter.guarded(): speed*=.64
	elif fighter.state in [Fighter.State.STRIKE,Fighter.State.DRAW,Fighter.State.HELD]: speed*=.8
	var step=Vector3.ZERO
	# A sword strike against a distant lock includes a short approach, so
	# players inside Seven locks can still break it with the starter weapon.
	if game.boss.ward and not game.dojo and fighter.gear==0 and fighter.state==Fighter.State.STRIKE and move==Move.GROUND:
		var chase=R.flat(game.target()-position)
		if chase.length()>1.976 and d.length()<.2:d=chase.normalized()
	if move in [Move.ROLL,Move.STEP]:
		var roll=move==Move.ROLL
		var u=Motion.ease_travel(clock,roll)-Motion.ease_travel(clock-dt,roll)
		step=motion_heading*u*(Motion.ROLL_D if roll else Motion.STEP_D)
		velocity=motion_heading*minf(speed,step.length()/dt)
		if move==Move.STEP: position.y=.119*sin(PI*clock/Motion.SIDE)
	else:
		velocity=velocity.move_toward(d*speed,dt*(29. if move==Move.JUMP else 57.))
		step=velocity*dt
		var face=d
		if (fighter.focused() or fighter.state==Fighter.State.STRIKE or face_time>0.) and game.has_target():
			face=R.flat(tgt-position)
		if face.length_squared()>.013:
			rotation.y=lerp_angle(rotation.y,R.yaw(face),1.-exp(-23.*dt))
		if move==Move.JUMP:
			var air=Motion.height(clock)
			if air<=.001 and position.y>.002:
				game.cue("land")
				game.fx.puff(R.flat(position),Color("91c0e2"),.7)
			position.y=air
	position=R.flat(position+step+impulse*dt).limit_length(LIMIT)+Vector3.UP*position.y
	impulse*=exp(-12.*dt)
	game.correct_position()
	var draw=WARD_DRAW if game.boss.ward and not game.dojo and fighter.gear!=0 else 1.
	fighter.advance(dt*RATE[fighter.gear]*draw)
	pose(dt)
	_damage(dt)
	if DisplayServer.get_name()=="headless":fighter.present(dt,false)
	else:fighter.present(dt,true)

func _attack_input(pad):
	var guard=pad.pressed("guard") and stamina>=2.
	if guard and not fighter.aiming: fighter.request(Fighter.InputCode.AIM)
	if not guard: fighter.request(Fighter.InputCode.LOWER)
	var press=pad.take("attack")
	var down=pad.pressed("attack")
	if game.dojo or not game.boss.ward or fighter.gear==0:link_queue=false
	elif press and fighter.state==Fighter.State.RELEASE and fighter.fired:
		# One fresh input after the last shot can queue the following link.
		link_queue=true
	elif link_queue and fighter.state==Fighter.State.REST:
		link_queue=false
		press=true
	if fighter.gear==0:
		# A held trigger completes the combo. A tap only commits one cut.
		if press or down:
			if fighter.state==Fighter.State.REST and not fighter.aiming and fighter.raised<=.1:
				fighter.held=false
				fighter.request(Fighter.InputCode.PRESS)
			elif fighter.state==Fighter.State.STRIKE and fighter.steps<3:
				if press or fighter.frame>Score.JOIN[fighter.steps-1]-10.:
					fighter.held=false
					fighter.request(Fighter.InputCode.PRESS)
		if not down: fighter.request(Fighter.InputCode.RELEASE)
	else:
		# Tap to fire, hold to keep a charge until the trigger is released.
		if (press or (down and not fighter.held)) and fighter.state in [Fighter.State.REST,Fighter.State.EQUIP]:
			fighter.request(Fighter.InputCode.PRESS)
		if not down:
			if fighter.held and fighter.state==Fighter.State.EQUIP: release_again=true
			fighter.request(Fighter.InputCode.RELEASE)
		if release_again and fighter.state==Fighter.State.REST:
			fighter.begin(1)
			fighter.held=false
			release_again=false
	if down or press: face_time=.25

func _damage(dt:float):
	var cut=fighter.active_cut()
	if cut>=0 and fighter.serial*4+cut!=last_strike:
		var contact=game.melee_point()
		if contact!=null and game.hurt_boss([21.,23.,36.][cut],contact,fighter.gear,cut):
			last_strike=fighter.serial*4+cut
			streak+=1
	if fighter.gear==0: return
	var arrow=fighter.gear==1
	if fighter.state==Fighter.State.RELEASE and not fighter.fired and fighter.frame>=(Score.ARROW_FREE if arrow else Score.CAST):
		var pos=model.to_global(fighter.rig.spell_launch)
		if arrow: pos=fighter.rig.bow.arrow.to_global(Vector3.LEFT*Fighter.Rig.ARROW_END)
		var aim=fighter.target-pos
		if aim.dot(basis.z)<.05: aim=basis.z
		fighter.shot={head=pos,start=pos,velocity=aim.normalized()*(36. if arrow else 26.),age=0.,unit=game.aim_unit,stamp=game.aim_stamp,ward=game.boss.ward,locked=game.has_target()}
		fighter.fired=true
		if game.ray_hit(position+Vector3.UP*.96,pos,arrow): fighter.shot.clear()
	if not fighter.shot.is_empty():
		var shot=fighter.shot
		var prev=shot.head
		# A shot already in flight cannot open a newly cast prison. Lead the
		# marked target gently during launch, without snapping to another unit.
		if shot.ward!=game.boss.ward or (shot.unit and not game.flight_valid(shot)):
			shot.clear()
			return
		if game.flight_valid(shot) and shot.age<Score.FPS*.52:
			var at=shot.unit.target() if shot.unit else game.boss.attack_target()
			var lock=(at-prev).normalized()
			if lock.dot(shot.velocity.normalized())>.44:
				shot.velocity=shot.velocity.normalized().slerp(lock,1.-exp(-13.*dt))*shot.velocity.length()
		shot.head+=shot.velocity*dt
		shot.age+=dt*Score.FPS
		if game.ray_hit(prev,shot.head,arrow) or shot.age>1.34*Score.FPS or R.flat(shot.head).length()>R.RADIUS+1.8:
			shot.clear()

func pose(dt:float):
	model.transform=Transform3D.IDENTITY
	var speed=velocity.length() if move in [Move.GROUND,Move.JUMP] else 0.
	model.pose(dt,speed,0.)
	fighter.pose(dt,true,false)
	fighter.sound.motion.pitch_scale=RATE[fighter.gear]
	fighter.sound.motion.unit_size=12.
	fighter.sound.strike.unit_size=13.
	fighter.sound.sustain.unit_size=10.
	var rig=fighter.rig
	var folding=move==Move.ROLL and clock>=.052 and clock<Motion.ROLL-.065
	rig.weapon.visible=not (folding or unarmed) and (fighter.gear!=1 or not fighter.item_box or rig.summon.progress>.001)
	if rig.guard: rig.guard.root.visible=not (folding or unarmed) and fighter.shield
	if unarmed:
		model.pose(0.,speed,0.)
		rig.grip.rotation=Vector3.ZERO
		if rig.palm_gesture:rig.palm_gesture.hide()
	if move in [Move.JUMP,Move.STEP] and not unarmed and fighter.state==Fighter.State.REST and not fighter.aiming and not (fighter.arts and fighter.arts.busy):
		Motion.carry(model,rig,move,clock,motion_heading)
	match move:
		Move.JUMP: Motion.spring(model,clock,side,not unarmed)
		Move.STEP: Motion.sidestep(model,clock,basis.inverse()*motion_heading,unarmed)
		Move.ROLL:
			Motion.tumble(model,clock)
			Motion.plant_roll(model,clock,hood_cloud)
			if not unarmed and clock>=Motion.ROLL-.066 and clock<Motion.ROLL-.066+dt:
				game.fx.puff(position+Vector3.UP*.731,Color("ffcf82"),.534)
	if flinch>0 and move==Move.GROUND:
		model._body.rotation.x-=.21*sin(flinch*PI/.27)
	if model._garment.trailing_back and move==Move.GROUND:
		var run=clampf(speed/SPEED,0.,1.)
		model._cape.rotation.x+=run*(.615+.121*sin(model._stride*TAU))
		model._cape.scale.y*=1.-.21*run
	if rig.electrified and rig.weapon.visible:
		if storm.active():storm.pose()
		rig.weapon.illuminate(game.cam,game.time,storm.charge())
