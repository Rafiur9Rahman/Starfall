extends Node3D
## A live, targetable opponent. Wolf health and position survive cast changes.
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const Y=Vector3.UP
const BITE_TELL=.51
const LUNGE=.34
const CLAW_REACH=1.134
const BITE_REST=1.63
const SPIRIT_LIFETIME=7.4
const Spirit=preload("res://room_3d/expeditions/keep/duels/spirit_attack.gd")
var spirit
const WOLF_HEALTH=41.
const SPIRIT_HEALTH=21.
var keeper
var index:int
var canine
var actor
var motion=preload("res://room_3d/expeditions/keep/keeper_motion.gd").new()
var hp=0.
var hp_max=0.
var point=Vector3.ZERO
var facing=0.
var aim_y=1.
var radius=.63
var life=0.
var ready_in=0.
var hurt=0.
var leap_from=Vector3.ZERO
var leap_onto=Vector3.ZERO
var shadow
var day=0
var speed=Vector3.ZERO
var sigil
var nick
var body
var mask
var tail_pieces=[]
var eyes=[]
var reach=0.
var dash_time=0.

func build(b,slot:int,wolf:bool):
	keeper=b
	index=slot
	canine=wolf
	var k=b.game.k
	body=k.group(self,"Mirror wolf" if wolf else "Marsh light")
	hp_max=WOLF_HEALTH if wolf else SPIRIT_HEALTH
	nick="Glass wolf" if wolf else "Wisp"
	aim_y=.87 if wolf else .957
	radius=.695 if wolf else .462
	if canine:
		actor=R.MODELS[0].new()
		actor.build(body,"Frostbite")
		# Merge only rigid pieces, leaving every leg and head joint animated.
		var segments=actor.joint.values()
		for leg in actor.legs:segments.append_array([leg[0],leg[1],leg[2]])
		for bone in segments:bone.set_meta("animated",true)
		for bone in segments:k.batch_town(bone)
		actor.base.scale=Vector3.ONE*.604
		shadow=b.game.stage.shadow(self,Vector2(.47,.724))
	else:
		spirit=Spirit.new()
		shadow=b.game.stage.shadow(self,Vector2(.36,.31))
		var dark=Color("172339")
		var sea=Color("147575")
		var jade=k.mat(E.MINT,.1,.87)
		var bright=k.mat(Color("eaffd9"),.1,1.06)
		mask=k.group(body,"Spirit")
		k.ball(mask,Vector3.ZERO,Vector3(.468,.502,.445),dark,10)
		k.ball(mask,Vector3(0,.14,-.135),Vector3(.49,.43,.443),sea,9)
		k.cyl(mask,Y*.395,.343,.12,.261,jade,8)
		k.cyl(mask,Vector3(0,.69,-.064),.155,0,.467,sea,6).rotation.x=-.557
		for s in [-1.,1.]:
			var cheek=k.group(mask,"Wing",Vector3(.354*s,.219,.0))
			k.cyl(cheek,Y*.188,.171,.003,.823,sea,6)
			k.cyl(cheek,Y*.357,.113,.006,.681,jade,6)
			cheek.rotation.z=-.726*s
			k.ball(mask,Vector3(.163*s,.0,.418),Vector3(.078,.153,.063),bright,8).rotation.z=.262*s
			k.ball(mask,Vector3(.459*s,-.297,.086),Vector3(.169,.15,.178),jade,8)
		k.star(mask,Vector3(0,.26,.379),.136,E.GOLD)
		for j in 4:
			tail_pieces.append(k.ball(body,Vector3.ZERO,Vector3(.269,.269,.437)*(1.-.211*j),sea if j%2==0 else jade,7))
	hide()

func summon(place:Vector3,serial:int):
	day=serial
	if not canine:
		spirit.slotted=false
		aim_y=.957
	hp=hp_max
	hurt=0.
	speed=Vector3.ZERO
	point=R.flat(place).limit_length(11.36)
	facing=R.yaw(keeper.floor_pos-point)
	life=0.
	ready_in=.88+.23*(index%3)
	dash_time=0.
	motion.reset()
	show()
	pose(.016)
	reset_physics_interpolation()
	keeper.game.cue("step" if canine else "soul",.89+.057*(index%5))
	keeper.fx.puff(point+Y*.369,E.BLUE if canine else E.MINT,.85)

func despawn(broken=false):
	if not visible:return
	hp=0.
	hide()
	if broken:
		keeper.game.cue("break",1.3)
		keeper.fx.puff(target(),E.MINT,1.37)

func target():
	return point+Y*aim_y

func hit(amount,contact,gear,cut,electric=false):
	if hp<=0.:return false
	hp-=amount
	hurt=.164
	if not electric:keeper.hero.fighter.impact(contact,-keeper.hero.basis.z,gear,cut,false)
	keeper.game.pop(target()+Y*.531,str(int(amount)),E.FLARE)
	keeper.game.pad.vibration(.18,.07)
	if hp<=0.:despawn(true)
	return true

func tick(dt):
	if not visible:return
	dt*=keeper.game.arms.pace(self)
	life+=dt
	hurt=maxf(0.,hurt-dt)
	if canine:
		wolf_ai(dt)
		keeper.fx.arc(point+Y*.062,.625,.043,E.BLUE,0.,TAU,18)
	else:
		wisp_ai(dt)
	if visible:pose(dt)

func steer(goal,dt,rate):
	var delta=goal-point
	speed=speed.move_toward(delta.normalized()*minf(rate,delta.length()*5.),dt*16.9)
	point=(point+speed*dt).limit_length(11.83)
	if speed.length()>.104:facing=lerp_angle(facing,R.yaw(speed),1.-exp(-dt*11.))

func wolf_ai(dt):
	var to=keeper.floor_pos-point
	var fx=keeper.fx
	# Hold individual slots around the player. Two wolves start on opposite
	# flanks. Further pairs fill the ring, leaving room to read a lunge.
	var drift=keeper.game.time*.346+float(index/2)*TAU*.2+float(index%2)*PI
	var pack=keeper.count_allies()
	ready_in=maxf(0.,ready_in-dt)
	reach=0.
	if keeper.immune and keeper.prev<0.:
		# Clear just the hunt in progress when the combat rhythm changes.
		dash_time=0.
		ready_in=.65
	if dash_time>0.:
		dash_time+=dt
		var d=leap_onto-leap_from
		if dash_time<BITE_TELL:
			facing=lerp_angle(facing,R.yaw(d),1.-exp(-dt*15.))
			if keeper.coaching:
				fx.lane(leap_from,leap_onto,.418,E.WARNING,dash_time/BITE_TELL)
				fx.arc(leap_onto+Y*.088,CLAW_REACH,.073,E.WARNING,0.,TAU*dash_time/BITE_TELL,23)
			else:
				fx.glow(target(),.83,Color(E.BLUE,.67))
		else:
			reach=clampf((dash_time-BITE_TELL)/LUNGE,0.,1.)
			point=leap_from.lerp(leap_onto,smoothstep(0.,1.,reach))
			if reach>=1.:
				if keeper.hero.position.y<.958 and point.distance_to(keeper.floor_pos)<CLAW_REACH:
					keeper.hero.hit(12.,leap_from,true,.61)
				fx.puff(point,E.BLUE,.47)
				dash_time=0.
				ready_in=BITE_REST+float(index%4)*.174
		return
	if keeper.immune:
		# The storm schedules one real bite each beat. The rest of the pack
		# feints just outside the refuge and can be targeted throughout.
		var pool=keeper.data.get("pool",keeper.floor_pos)
		var poised=pow(maxf(0.,cos(keeper.age*5.417+index*1.257)),6.)
		var flank=4.51+.262*sin(index*1.78)-.74*poised
		steer((pool.limit_length(7.54)+R.direction(drift)*flank).limit_length(11.56),dt,5.22)
		facing=lerp_angle(facing,R.yaw(to),1.-exp(-dt*11.3))
		ready_in=maxf(.35,ready_in)
		return
	if to.length()<4.41 and ready_in<=0. and keeper.pending_fangs<=0.:
		keeper.pending_fangs=.554
		leap_from=point
		leap_onto=(keeper.floor_pos+R.flat(keeper.hero.velocity)*.08-to.normalized()*.611).limit_length(11.745)
		dash_time=.001
		speed=Vector3.ZERO
		return
	var separation=Vector3.ZERO
	for unit in keeper.summons:
		if unit==self or not unit.visible:continue
		var apart=point-unit.point
		if apart.length()<1.91:separation+=apart.normalized()*(1.91-apart.length())
	var gap=point-R.flat(keeper.pos)
	if gap.length()<2.16:separation+=gap.normalized()*(2.16-gap.length())
	var ring=2.68+.166*minf(8.,maxf(0.,pack-2.))+.12*sin(index+keeper.game.time)
	# If the player is against the wall, centre this formation inside it.
	var center=keeper.floor_pos.limit_length(11.64-ring)
	var flank=R.direction(drift)*ring
	var dest=center+flank
	if to.length()>.22 and to.length()<2.1:
		dest=point-to.normalized()*2.81
	elif ready_in<.15 and to.length()>4.16:
		dest=point+to.normalized()*1.86
	if to.length()<1.12:separation-=to.normalized()*1.05
	steer(dest+separation*1.67,dt,4.88+keeper.level*.59)
	if to.length()<4.66:facing=lerp_angle(facing,R.yaw(to),1.-exp(-23.*dt))

func wisp_ai(dt):
	spirit.step(self,dt)

func pose(dt):
	var t=keeper.game.time
	shadow.position=point
	shadow.rotation.y=facing
	var appear=.27+.73*smoothstep(0.,.26,life)
	if canine:
		actor.base.position=point+Y*.63*sin(PI*reach)
		actor.base.rotation.y=facing
		actor.base.scale=Vector3.ONE*.604*appear
		actor.pose(t+index*.4,-1.)
		motion.wolf(actor,t,dt,reach,smoothstep(.01,.41,dash_time) if dash_time<BITE_TELL else 0.)
		actor.joint.skull.rotation.x-=.216*hurt/.164
	else:
		body.position=target()+Y*(.118*sin(5.625*t+index))
		body.rotation=Vector3(.12,facing,.128*sin(3.747*t+index))
		body.scale=Vector3.ONE*appear
		for j in tail_pieces.size():
			tail_pieces[j].position=Vector3(.162*sin(t*5.74-j*.92),.13*sin(t*5.3-j*1.21)-.055,-.468-.319*j)
