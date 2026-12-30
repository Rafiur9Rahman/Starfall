extends Node3D

# Single authority for spatial limits, contact windows, invulnerability, and
# move timing. A species draws its own tells and checks horizontal geometry.
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const SOUNDS={"tell":"tell","splash":"water","thump":"drum","shock":"thunder","snap":"snap","break":"fracture"}
const STAGGER_MULTIPLIER=1.6
const RECOVER_SECONDS=.78
const CIRCLE_SECONDS=1.91
const MAX_SWIM=7.25
const RETREAT_DEPTH=[2.81,2.64,.14]
const SINK_HIDE_DEPTH=.76
const AERIAL=R.MOVES_PER_FOE-1
const ANTI_AIR_START=.21
const ANTI_AIR_CUTOFF=.70
var stalking=false
var flank=1.
const MAX_BODY_TRAVEL=R.RADIUS-1.34
const HIT_OVERLAY_SECONDS=.116
var game
# Only an explicitly selected attack drill has coaching. No-defeat practice
# otherwise reads exactly like a hunt, even with control hints enabled.
var coaching:bool:
	get:return game!=null and game.drill>=0 and game.help
var hero
var fx
var id:int
var species
var model: Node3D
var pos:Vector3
var heading:float
var dir:Vector3:
	get:return R.direction(heading)
var lift:float
var player:Vector3:
	get:return R.flat(hero.position)
var height:float:
	get:return hero.air
var velocity:Vector3:
	get:return R.flat(hero.velocity)
var aim_y:float
var hit_radius:float
var hp:float
var max_hp:float
var immune:bool
var alive:bool
var factor:=1.
var active:bool
var caption:String
var tip:String
var data:Dictionary
var cycle:int
var index:int
var age:float
var dt:float
var length:float
var clock:float
var prev:float
var u:float:
	get:return clampf(age/maxf(length,.01),0.,1.)
var countered:bool
var interlude:bool
var stunned:bool
var contacts:Dictionary
var strides:=0.
var hit_flash:=0.
var deflects:=0
var attacks:=0
var staggered:=0
var windup:=0.
var last_used: Array = [-1,-1,-1,-1]
var lean:=1.
var wounded:=false
func build(g,number:int):
	game=g
	hero=g.hero
	fx=g.fx
	id=number
	name=R.NAMES[id]
	model=g.k.group(self,"Pose")
	species=load(R.SCRIPTS[id]).new()
	species.build(model,g.k)
	hit_radius=R.BODY[id]
	aim_y=R.HEIGHT[id]
	max_hp=R.LIFE[id]
	reset()

func moves()->Array:
	return species.MOVES

func reset():
	stalking=false
	flank=1.
	pos=Vector3(0,0,-4.6)
	heading=0.
	lift=0.
	clock=0.
	cycle=0
	hp=max_hp
	active=false
	alive=true
	immune=false
	stunned=false
	factor=1.
	hit_flash=0.
	strides=0.
	staggered=0
	deflects=0
	attacks=0
	last_used=[-1,-1,-1,-1]
	wounded=false
	index=0
	age=0.
	length=1.
	caption=""
	tip=""
	interlude=false
	contacts={}
	data={}
	pose(-1,0.,0.,0.)
	reset_physics_interpolation()

func cross(at:float)->bool:
	return prev<at and age+0.000001>=at

func clamp_at(point:Vector3,limit:float=MAX_BODY_TRAVEL)->Vector3:
	return R.flat(point).limit_length(limit)

func glide(point:Vector3,speed:float):
	pos=clamp_at(pos.move_toward(clamp_at(point),dt*speed))

func face(point:Vector3,response:float=8.):
	var gap=R.flat(point-pos)
	if gap.length_squared()>.0001:
		heading=lerp_angle(heading,R.yaw(gap),1.-exp(-response*dt))

func sound(key:String):
	game.cue(SOUNDS.get(key,key),[.86,1.13,.76][id])

func attack_target()->Vector3:
	return pos+Vector3.UP*maxf(aim_y+lift,.21)

func take_blow(amount:float,contact:Vector3,gear:int,cut:int,special=false)->bool:
	if not alive or immune or not active:return false
	var damage=maxf(1.,roundf(amount*factor))
	hp=maxf(0.,hp-damage)
	hit_flash=HIT_OVERLAY_SECONDS
	lean=1. if (contact-pos).dot(dir.cross(Vector3.UP))>=0 else -1.
	if not special:hero.fighter.impact(contact,-hero.basis.z,gear,cut,false)
	fx.puff(contact,R.ACCENTS[id],.56 if not special else 1.13)
	var tint=Color("ffe498") if factor>1. or special else Color("c0eaff")
	game.pop(contact,str(int(damage)),tint)
	if factor<.6:game.message("Armour deflected the blow",.55)
	game.pad.vibration(.27 if gear==0 and cut==2 else .15,.066)
	if hp<=0.:
		if game.drill>=0:
			hp=max_hp
			return true
		alive=false
		active=false
		game.cue("win")
		game.pad.vibration(.47,.18)
	return true

func hit(tag:String,origin:Vector3,damage:int,blockable:bool=true,jump_clearance:float=99.)->bool:
	countered=false
	if contacts.has(tag) or not active or interlude or not alive:return false
	contacts[tag]=true
	if height >=jump_clearance:
		countered=true
		deflects+=1
		hero.ride_over(origin)
		game.message("Cleared the claws" if tag in ["grip","shear","guard"] else "Wave cleared",.4)
		return false
	var old=hero.deflected
	var landed=hero.hit(damage,origin,blockable,tag)
	countered=hero.deflected>old
	if countered:deflects+=1
	return landed

func pin(seconds:float):
	# A successful clasp slows propulsion briefly. The rider can still
	# shoot and queue an escape before the second swipe.
	hero.motion.gripped=seconds
	hero.motion.knock*=.12
	hero.velocity*=.17
	game.message("Caught  ·  Jump the return swing" if coaching else "Caught",.93)

func launch():
	active=true
	next_move(game.drill if game.drill>=0 else 0) # Drills start on the selected tell.

func next_move(which:int):
	stalking=false
	index=which
	last_used[index]=cycle
	active=true
	age=0.
	prev=-.01
	immune=false
	interlude=false
	stunned=false
	factor=1.
	lift=0.
	data={}
	contacts={}
	countered=false
	var entry=moves()[index]
	caption=entry[0]
	length=entry[1]
	tip=entry[2]
	attacks+=1

func _intent()->int:
	if game.drill>=0:return game.drill
	if hero.motion.flying and index!=AERIAL:return AERIAL
	# The two newcomers use a fourth move against surface riders as well.
	if id!=R.Foe.REEFJAW:
		if cycle<R.MOVES_PER_FOE and cycle!=index:return cycle
		if cycle-last_used[AERIAL]>=R.MOVES_PER_FOE:return AERIAL
	if cycle<3 and cycle!=index:return cycle
	var gap=pos.distance_to(player)
	var order=[1,2,0] if gap<5.3 else ([0,2,1] if gap>7.5 else [2,1,0])
	for j in 3:
		if cycle-last_used[j]>=4:return j
	for q in order:
		if q!=index:return q
	return (index+1)%3

func _circle():
	stalking=true
	interlude=false
	flank=-flank
	age=0.
	length=CIRCLE_SECONDS
	prev=-.01
	caption="Circling" if id!=R.Foe.IRONCLAW else "Sidestepping"
	tip="Track the shell as it scuttles." if id==R.Foe.IRONCLAW else "Watch the wake. You can draw while it dives."
	var delta=player-pos
	var toward=delta.normalized() if delta.length()>.16 else dir
	var target=clamp_at(player+toward.rotated(Vector3.UP,flank*1.25)*6.8)
	data={start=pos,mid=clamp_at(pos+toward.rotated(Vector3.UP,flank*.82)*6.3),end=target}
	sound("splash")

func _swim():
	var f=smoothstep(.0,1.,u)
	var q=data.start.lerp(data.mid,f).lerp(data.mid.lerp(data.end,f),f)
	face(q,6.8)
	glide(q,MAX_SWIM)
	if u>.68:face(player,4.)
	var below=smoothstep(.0,.26,u)-smoothstep(.71,1.,u)
	lift=-RETREAT_DEPTH[id]*below
	immune=lift < -SINK_HIDE_DEPTH
	if immune:
		for n in 8:
			var fraction=fposmod(age*1.64+n*.125,1.)
			var at=pos-dir*3.3*fraction+R.direction(clock*.8+n*4.3)*(.24+.55*fraction)+Vector3.UP*.06
			fx.arc(at,.046+.136*fraction,.024,Color(Color("aafffe"),.67*(1.-fraction)),.0,TAU,11)
	if id==R.Foe.IRONCLAW:
		if fx.enabled and u<.89:
			for s in [-1.,1.]:
				fx.arc(pos+Vector3.UP*.065+dir.cross(Vector3.UP)*s*1.75,.85,.046,Color("95f8ff85"),heading-.85,1.7,15)
	elif cross(length*.87):sound("splash")

func rest(seconds:float,bonused:bool,reason:String):
	stalking=false
	interlude=true
	stunned=bonused
	windup=seconds
	age=0.
	length=seconds
	prev=-.01
	lift=0.
	immune=false
	factor=STAGGER_MULTIPLIER if stunned else 1.
	caption="Staggered" if stunned else "Recovering"
	tip=reason if stunned else "Fire before the next attack."
	if game.drill>=0 and not stunned:tip="Attack repeats after the break."

func stun(seconds:float,reason:String):
	if interlude or not alive:return
	staggered+=1
	rest(seconds,true,reason)
	sound("break")
	game.pad.vibration(.24,.118)
	fx.puff(attack_target(),Color("ffd47e"),1.4)

func tick(delta:float):
	if not alive:return
	dt=delta*game.arms.rate()
	clock+=dt
	hit_flash=maxf(0.,hit_flash-dt)
	var last=pos
	# Complete a committed tell. Rising early during the setup can instead
	# provoke an aerial breach, with its own full warning and lock.
	if game.drill<0 and not (stalking or interlude) and index!=AERIAL and hero.motion.flying and not hero.motion.folding and hero.motion.hang>ANTI_AIR_START and age<ANTI_AIR_CUTOFF and (last_used[AERIAL]<0 or last_used[AERIAL]!=cycle-1):
		next_move(AERIAL)
		prev=-.01
	if stalking:
		_swim()
	elif interlude:
		if stunned:
			for j in 3:
				var p=attack_target()+Vector3.UP*(aim_y+.61)+R.direction(clock*4.+TAU*j/3.)*.69
				fx.glyph(p,.124,Color("ffee97"))
		else:face(player,2.6)
	else:
		lift=0.
		immune=false
		factor=1.
		species.tick(self)
		if hp<=max_hp*.5 and game.drill<0:wounded=true
	strides=lerpf(strides,pos.distance_to(last)/maxf(.001,dt),.24)
	pose((-2 if stunned else -1) if interlude or stalking else index,u,clock,strides)
	if hit_flash>0.:
		fx.arc(pos+Vector3.UP*.072,hit_radius*.92,.048,Color(Color.WHITE,hit_flash/HIT_OVERLAY_SECONDS))
	prev=age+0.000001
	age+=dt
	if age+.000001>=length:
		if stalking:
			cycle+=1
			next_move(_intent())
		elif interlude and game.drill<0 and not stunned and index!=0:
			_circle()
		elif interlude:
			cycle+=1
			if game.drill>=0:
				hero.hp=hero.HEALTH
				hp=max_hp
			next_move(_intent())
		else:
			rest(1.06 if game.drill>=0 else (.31 if wounded else RECOVER_SECONDS),false,"")

func pose(kind:int,progress:float,t:float,speed:float):
	model.position=pos+Vector3.UP*(lift-(.23 if id==0 else 0.))
	var recoil=sin(clampf(hit_flash/HIT_OVERLAY_SECONDS,0.,1.)*PI) if kind!=-3 else 0.
	model.position-=dir*(.102*recoil)
	model.rotation=Vector3(-.055*recoil,heading,.046*lean*recoil)
	species.pose(kind,progress,t,speed)

func fall(progress:float):
	var sink=smoothstep(.16,1.,progress)
	lift=lerpf(lift,-3.5,sink)
	pose(-3,progress,clock+progress,0.)
	model.rotation.z=.37*sink
