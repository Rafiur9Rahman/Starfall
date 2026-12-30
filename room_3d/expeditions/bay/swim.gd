extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## One physics clock, independent aim. Heading responds before the tail
## catches up. The only lateral impulses come from contact or braking.
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const UP=Vector3.UP
const DAMAGE_GRACE=.62
const BOOST_COST=31.
const BOOST_MIN=7.
const DIVE_COST=19.
const LEAP_COST=14.
const REGEN=24.
const DIVE_DEPTH=2.37
const DESCENT=.309
const SUBMERGED=.297
const SURFACE=.323
const REENTRY=.21
const QUEUE=.145
const CIRCLE_RADIUS=8.7
const INERTIA=9.35
const SLOW_TURN=5.6
const TILT=.35
enum State {SWIM,LEAP,DIVE,FLIGHT}
var state=State.SWIM
var h
var id=0
var age=.0
var pace=.0
var bank=.0
var pitch=.0
var surge=.0
var angular=.0
var phase=.0
var heading=PI
var depth=.0
var air=.0
var stamina=100.
var delay=.0
var cooldown=.0
var ascent_at=.0
var lift_start=.0
var leap_progress=.0
var hang=.0
var double=false
var boosting=false
var exhausted=false
var orbit=false
var gripped=.0
var circle_sign=1.
var pending=""
var grace=.0
var knock=Vector3.ZERO
var jolt=Vector3.ZERO
var recovery=.0
var wave_clear=0
var landings=0
var dives=0
var jumps=0
var max_altitude=.0
var deepest=.0
var heading_dir:Vector3:
	get:return R.direction(heading)
var intangible:bool:
	get:return depth>1.24
func reset(rider):
	h=rider
	id=h.id
	state=State.SWIM
	age=.0
	bank=.0
	pitch=.0
	pace=.0
	surge=.0
	angular=.0
	phase=.0
	heading=PI
	depth=.0
	air=.0
	stamina=100.
	delay=.0
	cooldown=.0
	hang=.0
	leap_progress=.0
	double=false
	boosting=false
	exhausted=false
	orbit=false
	circle_sign=1.
	pending=""
	grace=.0
	knock=Vector3.ZERO
	jolt=Vector3.ZERO
	recovery=.0
	gripped=.0
	wave_clear=0
	landings=0
	dives=0
	jumps=0
	max_altitude=.0
	deepest=.0
	_reset_lift()
func spend(cost):
	stamina=maxf(.0,stamina-cost)
	delay=.53
# A leap has two continuous arcs. The second impulse starts exactly where
# the swimmer is, retaining its vertical velocity at the instant of launch.
const WING_HEIGHT=8.4
const FLIGHT_START=.31
const MIN_FLIGHT=9.
const SCOOP_COST=10.
const SWELL_HIGH=[6.05,5.86,6.37]
const DOUBLE_RISE=[3.52,3.41]
const WING_COST=11.8
# The first press determines takeoff. After the crest, run a separate
# fall clock. One full stroke is one landing even when A changes midair.
const SOFT_FALL_BASE=.535
const SOFT_FALL_PER_METRE=.049
const FLOAT_APEX=.46
const FLOAT_SPEED=[2.95,2.64]
const FIN_OPEN_SECONDS=.16
const FIN_CLOSE_SECONDS=.225
const FLOAT_PITCH=-.024
const FLOAT_SHALLOW=.86
const DRAKE_LANDING_SPEED=9.26
const DRAKE_SKIM_SPEED=3.38
const DRAKE_GLIDE_SPEED=2.72
const DRAKE_GLIDE_SPREAD=.90
const DRAKE_FOLDED_SPREAD=.42
const DRAKE_DIVE_SPEED=15.7
const DRAKE_DIVE_ACCEL=47.
const DRAKE_FOLD_ACCEL=42.
const DRAKE_BRAKE_HEIGHT=2.14
const TUCK_SECONDS=.105
const TUCK_RATE=1.66
const FASTEST_DIVE_SPEED=19.
var pilot_landing=false
var tuck=.0
var fall_progress=.0
var fall_time=.0
var float_time=.0
var fin_open=.0
var float_mix=.0
var gliding:bool:
	get:return float_mix>.18 and ((state==State.LEAP and id!=2 and age>=crest) or (flying and pilot_landing))
var lift_speed=.0
var lift_in=.0
var peak=.0
var duration=.0
var crest=.0
var hold_time=.0
var flight_phase=.0
var wing_mix=.0
var flight_floor=.0
var folding=false
var flight_dive=false
var touchdown=false
var double_mix=.0
var charge=.0
var breach_ready=false
var tidal=false
var request_breach=false
var fly_count=0
var tidal_count=0
var flying:bool:
	get:return state==State.FLIGHT
var can_double:bool:
	get:return id!=2 and state==State.LEAP and not double
func _reset_lift():
	pilot_landing=false
	tuck=.0
	fall_progress=.0
	fall_time=.0
	float_time=.0
	fin_open=.0
	float_mix=.0
	lift_speed=0.
	lift_in=0.
	peak=0.
	duration=0.
	crest=0.
	hold_time=0.
	flight_phase=0.
	wing_mix=0.
	folding=false
	flight_dive=false
	touchdown=false
	double_mix=0.
	charge=0.
	breach_ready=false
	tidal=false
	request_breach=false
	fly_count=0
	tidal_count=0
func jump(again=false,tide=false):
	if again and not can_double:return
	if not again and state not in [State.SWIM,State.DIVE]:return
	if not again:tidal=tide
	tuck=.0
	double=again
	lift_start=air
	lift_in=lift_speed if again or tide else .0
	leap_progress=.0
	hang=.0
	state=State.LEAP
	pending=""
	grace=.0
	age=.0
	hold_time=.0
	jumps+=1
	if again:
		# Catch a quick double tap as well as a precisely timed apex. The
		# minimum reward also allows a last-moment save on the way down.
		var base=SWELL_HIGH[id] if tidal else R.LEAP_HEIGHT[id]
		peak=maxf(base+2.57,lift_start+DOUBLE_RISE[id])
		crest=.425+.024*(peak-lift_start)
		if tidal:crest+=.078*smoothstep(4.,8.,peak-lift_start)
		duration=crest+.65+.027*(peak-6.)
		h.double_takeoff()
		h.g.cue("chime",1.17 if id==0 else .91)
		h.g.pad.vibration(.211,.074)
	elif tide:
		peak=SWELL_HIGH[id]
		crest=.567
		duration=1.274
		tidal_count+=1
		h.g.pad.vibration(.244,.092)
		h.g.cue("waterspout",1.28)
		h.foam.break_at(h.position,1.57)
		h.foam.wave(h.position,3.17,Color("73efff"))
		h.break_water()
		h.velocity+=heading_dir*1.95
	else:
		peak=R.LEAP_HEIGHT[id]
		duration=R.LEAP_TIME[id]
		crest=duration*.47
		spend(LEAP_COST)
		h.foam.break_at(h.position,.91)
	fall_progress=.0
	fall_time=maxf(duration-crest,SOFT_FALL_BASE+peak*SOFT_FALL_PER_METRE)
	float_time=FLOAT_APEX+peak/FLOAT_SPEED[id] if id!=2 else fall_time
	h.g.cue("updraft" if again or tide else "surge",1.1 if again else 1.05)
	if not again:h.g.cue("water",1.36)
func dive(from_air=false):
	state=State.DIVE
	spend(DIVE_COST)
	age=.0
	charge=.0
	breach_ready=false
	request_breach=false
	ascent_at=INF
	dives+=1
	h.g.cue("plunge",.83 if from_air else .94)
	h.foam.break_at(h.position,1.27 if from_air else .91)
	h.cancel_input(false)
func _land(dive_after=false):
	pilot_landing=false
	var soft=fin_open if not dive_after and not h.sun_armed else .0
	fin_open=.0
	float_mix=.0
	state=State.SWIM
	air=.0
	recovery=.41
	age=.0
	cooldown=.102
	landings+=1
	touchdown=true
	h.g.cue("spindrift",.87 if double or tidal else .97)
	h.g.pad.vibration(lerpf(.28 if double or tidal else .175,.09,soft),lerpf(.117 if double or tidal else .054,.046,soft))
	h.foam.break_at(h.position,lerpf(1.42 if double or tidal else 1.,.77,soft))
	if dive_after and stamina>=DIVE_COST:
		pending=""
		grace=.0
		dive(true)
func _sail(dt:float,pad):
	hang+=dt
	if pending=="dive" and grace>0.:
		if not folding:pilot_landing=true
		folding=true
		grace=.0
		pending=""
	if folding:
		flight_dive=pad.pressed("step")
		# A controlled flare is only available after a voluntary landing.
		# Fatigue and knockdowns still bring the rider straight down.
		var steady=pilot_landing and not flight_dive and pad.pressed("jump") and (h.g.training or stamina>.0)
		fin_open=move_toward(fin_open,1. if steady else .0,dt/(FIN_OPEN_SECONDS if steady else FIN_CLOSE_SECONDS))
		float_mix=smoothstep(.0,1.,fin_open)*smoothstep(.0,FLOAT_SHALLOW,air)
		if steady and not h.g.training:spend(WING_COST*dt)
		# Tap to flare and skim the water. Holding B must still dive
		# fast enough to escape a committed sky breach.
		var sink=lerpf(DRAKE_SKIM_SPEED,DRAKE_LANDING_SPEED,smoothstep(.0,DRAKE_BRAKE_HEIGHT,air))
		sink=lerpf(sink,DRAKE_GLIDE_SPEED,smoothstep(.0,1.,fin_open))
		var accel=DRAKE_FOLD_ACCEL
		if flight_dive:
			sink=minf(DRAKE_DIVE_SPEED,3.2+8.4*sqrt(maxf(.0,air)))
			accel=DRAKE_DIVE_ACCEL
		lift_speed=move_toward(lift_speed,-sink,dt*accel)
	else:
		var rising=pad.pressed("jump")
		var goal=WING_HEIGHT if rising else flight_floor
		var aim_speed=clampf((goal-air)*4.4,-4.46,5.6)
		lift_speed=move_toward(lift_speed,aim_speed,dt*17.)
		if rising:flight_floor=clampf(air+.18*maxf(.0,lift_speed),R.LEAP_HEIGHT[id],WING_HEIGHT)
		if not h.g.training:spend(WING_COST*dt)
		if stamina<=.01 and not h.g.training:
			folding=true
			h.g.message("Wings tired  ·  Landing",.73)
	air=clampf(air+lift_speed*dt,.0,WING_HEIGHT)
	if air<=.0001:_land(flight_dive)
func _open_wings():
	pilot_landing=false
	state=State.FLIGHT
	folding=false
	flight_dive=false
	fly_count+=1
	flight_floor=clampf(peak,3.56,WING_HEIGHT)
	hang=.001
	flight_phase=.0
	lift_speed=clampf(lift_speed,-1.,5.67)
	gust()
func gust():
	h.g.cue("wingbeat",1.02)
func _in_air(dt:float,pad):
	# On the two swimmers A only opens the fins. A second *press*
	# is still a jump. Sustaining the first press never consumes it.
	var dive_input=pending=="dive" and pad.pressed("step")
	tuck=move_toward(tuck,1. if dive_input else .0,dt/TUCK_SECONDS)
	var catch_air=id!=2 and pad.pressed("jump") and not dive_input and age>=crest-FIN_OPEN_SECONDS
	fin_open=move_toward(fin_open,1. if catch_air else .0,dt/(FIN_OPEN_SECONDS if catch_air else FIN_CLOSE_SECONDS))
	if age<crest:
		leap_progress=age/duration
		var t=age/crest
		var d=peak-lift_start
		# A short, smooth push out of the water. The descending branch
		# meets this parabola with zero speed at the crest.
		var inertia=1.-minf(1.,t/.31)
		var approach=maxf(lift_in,-minf(10.,lift_start*24.))
		air=lift_start+d*t*(2.-t)+(approach*crest-2.*d)*t*inertia*inertia
	else:
		# Advance only the part of this tick spent past the crest.
		# Vary the rate, never remap elapsed time to a different height.
		var step=minf(dt,age-crest)
		var rate=lerpf(1./fall_time,1./float_time,smoothstep(.0,1.,fin_open))
		# Fold the fins to cut into the water on purpose. Limit the
		# fastest descent at maximum height, even after a charged jump.
		var tuck_rate=minf(TUCK_RATE/fall_time,FASTEST_DIVE_SPEED/(1.5*peak))
		rate=lerpf(rate,tuck_rate,smoothstep(.0,1.,tuck))
		fall_progress=minf(1.,fall_progress+step*rate)
		leap_progress=lerpf(crest/duration,1.,fall_progress)
		var fall=fall_progress
		var sink=smoothstep(.0,1.,fall)
		air=peak*(1.-sink)+peak*.33*fall*fall*(1.-fall)*(1.-fall)
	float_mix=smoothstep(.0,1.,fin_open)*(1.-smoothstep(.0,1.,tuck))*smoothstep(.0,FLOAT_SHALLOW,air)
	if id==2 and pad.pressed("jump"):
		hold_time+=dt
		if hold_time>=FLIGHT_START and age>=crest*.77 and (h.g.training or stamina>MIN_FLIGHT):
			_open_wings()
			return
	else:hold_time=.0
	if fall_progress>=1.:
		# If the rider has already held dive through the descent, catch the
		# landing. A charged leap never redips on the old held button.
		_land(pending=="dive" and pad.pressed("step"))
func _below(dt:float,pad):
	if pad.pressed("boost") and depth>.7 and not breach_ready and age<ascent_at and stamina>=SCOOP_COST:
		charge=minf(1.,charge+dt/.155)
		if charge>=1.:
			breach_ready=true
			spend(SCOOP_COST)
			h.g.cue("lift",1.12)
			h.g.pad.vibration(.123,.052)
	if not pad.pressed("step") or age>=R.DIVE_SECONDS[id] or request_breach:
		ascent_at=minf(ascent_at,maxf(DESCENT+(.055 if request_breach else SUBMERGED),age))
	var time=SURFACE if not breach_ready else .262
	var rising=clampf((age-ascent_at)/time,.0,1.) if ascent_at!=INF else .0
	var rise=smoothstep(.0,1.,rising) if not breach_ready else rising*rising
	depth=DIVE_DEPTH*(smoothstep(.0,DESCENT,age)-rise)
	deepest=maxf(deepest,depth)
	if rising>=1.:
		state=State.SWIM
		depth=.0
		age=.0
		cooldown=REENTRY
		if breach_ready:
			lift_speed=2.*DIVE_DEPTH/time
			jump(false,true)
		elif request_breach and stamina>=LEAP_COST:
			lift_speed=.0
			jump()
		else:
			h.foam.break_at(h.position,.89)
			h.g.cue("spindrift",1.24)
		request_breach=false
		charge=.0
		breach_ready=false
func _motion(dt:float):
	var pad=h.g.pad
	age+=dt
	cooldown=maxf(.0,cooldown-dt)
	recovery=maxf(.0,recovery-dt)
	delay=maxf(.0,delay-dt)
	grace=maxf(.0,grace-dt)
	if pad.take("step"):
		pending="dive"
		grace=QUEUE
	if pad.take("jump") and not flying and not (state==State.LEAP and double):
		pending="jump"
		grace=.24 if can_double else QUEUE
	if grace>.0:
		if state==State.SWIM and cooldown<=0.:
			if stamina<(LEAP_COST if pending=="jump" else DIVE_COST):
				h.g.message("Catch your breath",.53)
			elif pending=="jump":jump()
			else:dive()
			grace=.0
		elif state==State.DIVE and pending=="jump":
			request_breach=true
			grace=.0
		elif can_double and pending=="jump" and age>=.195:
			jump(true)
	var previous=air-depth
	match state:
		State.LEAP:_in_air(dt,pad)
		State.DIVE:_below(dt,pad)
		State.FLIGHT:_sail(dt,pad)
	var velocity=(air-depth-previous)/maxf(dt,.001)
	if not flying:lift_speed=velocity
	max_altitude=maxf(air,max_altitude)
	var nose=lerpf(clampf(velocity*.089,-1.,1.),FLOAT_PITCH,float_mix)
	pitch=lerpf(pitch,nose,1.-exp(-9.52*dt))
	var spread=1. if flying else .0
	if flying and folding:spread=lerpf(DRAKE_FOLDED_SPREAD,DRAKE_GLIDE_SPREAD,float_mix)
	wing_mix=move_toward(wing_mix,spread,dt*4.6)
	if flying:
		var prev_phase=flight_phase
		flight_phase+=dt*(5.82+2.54*surge+clampf(lift_speed*.39,-.28,2.))
		if not folding and fmod(prev_phase,TAU)>fmod(flight_phase,TAU):gust()
	double_mix=move_toward(double_mix,1. if double and state==State.LEAP else .0,dt*7.)
func _assisted_direction(d:Vector3):
	orbit=false
	if h.g.training or not h.g.boss.alive:return d
	var near=R.flat(h.g.boss.pos-h.position)
	var towards=near.normalized()
	var right=UP.cross(towards)
	if d.length()>.14:
		if absf(d.dot(right))>.42:circle_sign=signf(d.dot(right))
		return d
	if not h.g.assist or not h.aiming:return d
	if near.length_squared()<.01:return heading_dir*.58
	orbit=true
	if h.id==2 and h.s_age<.54:return (towards+.32*right*circle_sign).normalized()*.53
	var inward=clampf((near.length()-CIRCLE_RADIUS)*.28,-.94,1.09)
	return (right*circle_sign+inward*towards).normalized()*.46
func tick(dt:float,d:Vector3):
	_motion(dt)
	var input=_assisted_direction(d)
	gripped=maxf(0.,gripped-dt)
	if gripped>.0:input*=.08
	var speed=input.length()
	if stamina>BOOST_MIN*1.8:exhausted=false
	boosting=h.g.pad.pressed("boost") and speed>.12 and state!=State.DIVE and not exhausted and stamina>(.0 if boosting else BOOST_MIN)
	if boosting:
		spend(BOOST_COST*dt)
		if stamina<=0.:exhausted=true
	if delay<=0. and (not flying or h.g.training):stamina=minf(100.,stamina+REGEN*dt)
	surge=lerpf(surge,1. if boosting else .0,1.-exp(-7.2*dt))
	var turn=0.
	if speed>.05:
		var error=angle_difference(heading,R.yaw(input))
		var turn_limit=lerpf(SLOW_TURN,R.TURN[id],pace)*(.86 if state==State.LEAP else (.95 if flying else 1.))
		if absf(error)>3.09 and absf(angular)>.9:error=signf(angular)*absf(error)
		turn=clampf(error*9.2,-turn_limit,turn_limit)
		speed*=lerpf(.18,1.,smoothstep(-.93,.69,cos(error)))
	angular=lerpf(angular,turn,1.-exp(-13.6*dt))
	heading=wrapf(heading+angular*dt,-PI,PI)
	bank=lerpf(bank,clampf(-angular*.24,-1.,1.)*clampf(pace+.25,.0,1.),1.-exp(-6.93*dt))
	var cadence=(3.11 if id==1 else 3.78)+pace*(3.85 if id==1 else 5.89)+surge*.94
	phase+=dt*lerpf(cadence,2.94 if id==1 else 3.44,float_mix)
	var forward=heading_dir
	var propulsion=lerpf(R.CRUISE[id],R.BOOST_SPEED[id],surge)
	if flying:propulsion*=1.28
	if state==State.DIVE:propulsion*=1.+.26*charge
	var carry=.0
	if state==State.LEAP:carry=h.velocity.length()*(.835 if double or tidal else .91)
	var goal=forward*maxf(speed*propulsion,carry)
	var response=INERTIA if speed>.07 else (1.8 if state==State.LEAP else 4.27)
	h.velocity=h.velocity.lerp(goal,1.-exp(-dt*response))
	if h.velocity.length_squared()<.0004:h.velocity=Vector3.ZERO
	pace=lerpf(pace,minf(1.,h.velocity.length()/R.CRUISE[id]),1.-exp(-7.8*dt))
	knock*=exp(-5.7*dt)
	jolt*=exp(-6.42*dt)
	var ground=R.flat(h.position)+(knock+h.velocity)*dt
	var radius=R.TRAIN_RADIUS if h.g.training else R.RADIUS
	ground=_brush_past(ground,dt)
	if ground.length()>radius:
		var normal=ground.normalized()
		ground=normal*radius
		h.velocity-=normal*maxf(.0,h.velocity.dot(normal))
	h.position=ground+UP*(air-depth)
	if touchdown:
		if double:h.landing_burst()
		double=false
		tidal=false
		touchdown=false

func reach_to_face(toward_rider:Vector3)->float:
	# The face of a long-necked drake is well forward of the saddle.
	# Allow the tips of fins and the tail to flex beside a passing fish.
	var angle=heading_dir.dot(-toward_rider)
	var side=[.765,.92,.748][id]
	var length=[1.46,1.32,2.025][id] if angle>.0 else 1.13
	return sqrt(side*side+(length*length-side*side)*angle*angle)

func _brush_past(point:Vector3,dt:float)->Vector3:
	# Displace the swimmer only when the two *bodies* share a depth.
	# The extended jaw tell has already sampled contact in encounter.tick.
	var fish=h.g.boss
	if h.g.training or not fish.alive:return point
	var separation=absf((air-depth)-maxf(-4.,fish.lift+.13))
	var fraction=1.-smoothstep(.52,1.66,separation)
	if fraction<.002:return point
	var offset=point-fish.pos
	var length=offset.length()
	var normal=offset/length if length>.001 else fish.dir
	var nose=maxf(.0,fish.dir.dot(normal))
	var jaw=lerpf(fish.hit_radius,[2.14,1.42,1.61][fish.id],nose*nose)
	if fish.id==R.Foe.IRONCLAW and nose>.48 and fish.index==0 and not (fish.interlude or fish.stalking):
		# The animal slides into the open grip. Resolve contact against
		# the saddle as the claws close, then let the rider clear them.
		var snap=fish.species.S.CLASP
		var k=smoothstep(snap-.41,snap,fish.age)*(1.-smoothstep(snap+.12,snap+.44,fish.age))
		jaw=lerpf(jaw,.98,k)
	var gap=(jaw+reach_to_face(normal))*fraction
	if length>=gap:return point
	var forward=normal.dot(h.velocity)
	if forward<0.:h.velocity-=normal*forward
	var fixed=fish.pos+normal*gap
	if fixed.length_squared()>R.RADIUS*R.RADIUS:
		# Slide around the arc of the body at a buoy instead of pushing
		# the mount through the rim or sending it to the opposite side.
		var r=fish.pos.length()
		if r>.01:
			var out=fish.pos/r
			var edge=out.cross(UP)
			var plane=(R.RADIUS*R.RADIUS+r*r-gap*gap)/(2.*r)
			var side=sqrt(maxf(.0,R.RADIUS*R.RADIUS-plane*plane))
			var sign_=1. if offset.dot(edge)>=0. else -1.
			fixed=out*plane+edge*side*sign_
	return point.move_toward(fixed,23.8*dt)

func level(p:Vector3,t:float)->float:
	return -.047+.041*sin(p.x*.52+p.z*.66+t*1.83)+.031*cos(p.z*.88-t*1.6)
func frame_basis()->Basis:
	var amount=.37 if TrialPrefs.reduced_motion else 1.
	var heel=bank*TILT+.026*sin(phase*.64)+jolt.z
	var tip=-pitch*.371+.024*sin(phase-.83)+jolt.x-.048*pace
	return Basis(UP,heading)*Basis.from_euler(Vector3(tip,0.,heel)*amount)
func float_y(t:float)->float:
	var wet=1.-smoothstep(.0,.42,absf(air-depth))
	return wet*(level(h.position,t)+.064+.039*sin(phase)+.041*surge-.076*sin(recovery*PI/.41))+jolt.y+sin(flight_phase-.4)*wing_mix*.082
