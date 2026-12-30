extends RefCounted
## Four lessons. Counter the charge, stay out of the two overlapping
## jaw arcs, then run from the whirlpool and jump the wake.
const Model=preload("res://room_3d/expeditions/bay/reefjaw/tideback.gd")
const Foam=preload("res://room_3d/expeditions/bay/reefjaw/foam.gd")
const HighBreach=preload("res://room_3d/expeditions/bay/reefjaw/sky_breach.gd")
const MOVES=[
	["Breaker rush",4.17,"Dive under the charge to stun it."],
	["Scissor bite",4.54,"Swim across its line. Watch for a second bite."],
	["Sinkhole",6.24,"Clear the swirl, then leap over the wave."],
	["Sky breach",4.72,"Reefjaw is tracking you. Watch the water."]
]
const WINDUP=1.03
const LOCK=1.63
const RAM=2.22
const BRAKE=3.1
const RUNUP=9.1
const RUSH_SPEED=21.7
const LANE=1.48
const JUT=1.45
const CRASH=32
const STUN=2.23
const SNAPS=[1.675,3.396]
const BITE_POWER=[21,29]
const BITE_LOCK=.42
const BITE_RADIUS=1.62
const INTO_WATER=.52
const SUBMERGED=1.04
const FIX=2.03
const SURFACE=2.81
const BREAK=3.03
const IMPACT=3.94
const BURST_RADIUS=2.73
const WAVE_LENGTH=1.97
const WAVE_SPEED=11.1
const WAVE_WIDTH=.51
const DAMAGE_BREACH=25
const DAMAGE_WAKE=16
const MOVE=Vector3.UP
var animal=Model.new()

func build(parent:Node3D,k):
	animal.build(parent,k)
	pose(-1,0.,0.,0.)

func _window(t:float,begin:float,full:float,drop:float,off:float) -> float:
	return smoothstep(begin,full,t)-smoothstep(drop,off,t)

func pose(kind:int,u:float,clock:float,speed:float):
	var t:float=MOVES[kind][1]*u if kind>=0 else 0.
	var gape=.0
	var coil=.0
	var thrust=.0
	var pitch=.0
	var hurt=.0
	var twist=.0
	match kind:
		-3:
			hurt=1.
			gape=.54
		-2:
			hurt=1.-smoothstep(.66,1.,u)
			twist=.57*sin(u*PI*5.)*hurt
			gape=.27*hurt
		0:
			coil=_window(t,WINDUP,LOCK,RAM-.093,RAM+.109)
			gape=.7*_window(t,WINDUP,LOCK+.241,RAM-.053,RAM+.11)
			thrust=_window(t,RAM-.081,RAM+.084,BRAKE-.156,BRAKE+.137)
			twist=.22*sin(t*31.)*coil
		1:
			for j in 2:
				var since=t-SNAPS[j]
				var load=_window(since,-.811,-.24,-.119,.034)
				twist+=(1. if j==0 else -1.)*.875*load
				gape+=load
				coil+=.88*load
				thrust+=_window(since,-.114,.015,.146,.382)
		2:
			gape=_window(t,FIX,SURFACE,BREAK+.3,IMPACT)
			pitch=.47*_window(t,INTO_WATER,1.14,1.28,1.8)-.74*_window(t,FIX,SURFACE,BREAK,BREAK+.46)
			pitch+=.27*_window(t,BREAK+.16,IMPACT-.126,IMPACT,IMPACT+.34)
			thrust=_window(t,IMPACT-.163,IMPACT,IMPACT+.03,IMPACT+.468)
		3:
			pitch=HighBreach.slope(t)
			gape=_window(t,HighBreach.LOCK,HighBreach.LEAP+.309,HighBreach.LEAP+.812,HighBreach.LAND-.26)
			coil=_window(t,.31,1.27,1.67,HighBreach.LEAP+.035)
			thrust=_window(t,HighBreach.LEAP-.066,HighBreach.LEAP+.05,HighBreach.LEAP+.18,HighBreach.LEAP+.42)
			twist=.56*sin(5.1*t)*_window(t,HighBreach.LEAP,HighBreach.LEAP+.42,HighBreach.LAND-.29,HighBreach.LAND)
	animal.animate(clock,speed,gape,coil,thrust,pitch,hurt,twist)

func tick(b):
	match b.index:
		0:_rush(b)
		1:_scissors(b)
		2:_breach(b)
		3:HighBreach.tick(b)

func _rush(b):
	var t:float=b.age
	# Only the crest is visible along a submerged run-up.
	if t<RAM:
		var depth=smoothstep(.0,.48,t)-smoothstep(LOCK-.22,RAM-.07,t)
		b.lift=-2.15*depth
		b.immune=b.lift<-.76
		if b.immune:
			Foam.bow(b,b.pos,b.dir,.32+.18*sin(t*8.))
		if b.cross(LOCK):b.sound("splash")
	if t<LOCK:
		b.face(b.player,8.3)
		var dir:Vector3=b.pos.direction_to(b.player)
		if dir.is_zero_approx():dir=b.dir
		if t<WINDUP:
			b.glide(b.player-dir*RUNUP,5.42)
		else:
			b.glide(b.pos-dir*.32,1.36*(LOCK-t))
	if b.cross(WINDUP):b.sound("tell")
	if t>=WINDUP and t<LOCK:
		var end=b.clamp_at(b.player+b.dir*3.03)
		Foam.lane(b,b.pos,end,b.dir,LANE,JUT,clampf((t-WINDUP)/(RAM-WINDUP),0.,1.),false)
	if b.cross(LOCK):
		var aim:Vector3=b.pos.direction_to(b.player)
		if aim.is_zero_approx():aim=b.dir
		b.heading=atan2(aim.x,aim.z)
		# Clamp the *jaw* at the rim. Clamping a far runout point instead
		# turns the bolted lane past a stationary target on oblique shores.
		var radius:float=b.clamp_at(aim*99.).length()
		var runout:Vector3=b.player+aim*clampf(radius-b.player.length(),.0,4.32)
		if b.player.length()>radius:runout=b.clamp_at(b.player-aim*JUT)
		var end:Vector3=b.pos.move_toward(runout,RUSH_SPEED*(BRAKE-RAM))
		if (end-b.pos).dot(aim)<=0.:end=b.pos
		b.data.start=b.pos
		b.data.end=end
		b.data.duration=clampf(end.distance_to(b.pos)/RUSH_SPEED,.207,BRAKE-RAM)
		b.sound("snap")
	if t>=LOCK and t<RAM:
		Foam.lane(b,b.data.start,b.data.end,b.dir,LANE,JUT,(t-WINDUP)/(RAM-WINDUP),true)
	if b.cross(RAM):
		b.fx.puff(b.pos+MOVE*.27,Foam.GLINT,1.49)
		b.sound("splash")
	if t<RAM:return
	var f:float=clampf((t-RAM)/b.data.duration,0.,1.)
	# Smooth accelerate and brake over ~1/8th at the endpoints. Capsule sweep
	# prevents tunnelling through a correctly timed counter at 60 Hz.
	var from:Vector3=b.pos+b.dir*.86
	var to:Vector3=b.data.start.lerp(b.data.end,.74*f+.26*smoothstep(0.,1.,f))
	b.pos=to
	var mouth:Vector3=to+b.dir*JUT
	var contact:Vector3=to+b.dir*maxf(JUT,b.hero.motion.reach_to_face(b.dir)+.72)
	var since:float=t-RAM-b.data.duration
	if since<=.051:
		Foam.bow(b,b.pos,b.dir,1.)
		var nearest=Geometry3D.get_closest_point_to_segment(b.player,from,contact)
		if b.player.distance_to(nearest)<=LANE:
			b.hit("rush",b.pos-b.dir*.23,CRASH)
			if b.countered:
				b.stun(STUN,"Its crest is exposed. Strike now!")
				return
	if b.cross(RAM+b.data.duration):
		b.sound("thump")
		b.fx.puff(mouth,Foam.FOAM,1.34)
	if since>=.0 and since<.6:Foam.splash(b,mouth,since/.6,1.94)
	if t>BRAKE:b.face(b.player,3.76)

func _scissors(b):
	var t:float=b.age
	var j=0 if t<SNAPS[0]+.362 else 1
	var since:float=t-SNAPS[j]
	if since< -BITE_LOCK:
		b.face(b.player,10.3)
		var d:Vector3=b.pos.direction_to(b.player)
		if d.is_zero_approx():d=b.dir
		var distance:float=b.pos.distance_to(b.player)
		var speed:float=clampf(distance*1.349,4.05,10.85)
		b.glide(b.player-d*(2.14+b.hero.motion.reach_to_face(d)+1.13),speed)
	if b.cross(SNAPS[j]-.847):b.sound("tell")
	if since>=-.814 and since< -BITE_LOCK:
		Foam.snap_line(b,b.pos,b.player,.31*inverse_lerp(-.814,-BITE_LOCK,since),false)
	if b.cross(SNAPS[j]-BITE_LOCK):
		var dir:Vector3=b.pos.direction_to(b.player)
		if dir.is_zero_approx():dir=b.dir
		b.heading=atan2(dir.x,dir.z)
		var touch=2.14+b.hero.motion.reach_to_face(dir)
		var step=clampf(b.pos.distance_to(b.player)-touch,0.,3.48)
		b.data.end=b.clamp_at(b.pos+dir*step)
		b.data.start=b.pos
		b.data.chomp=b.data.end+dir*touch
		b.data.jaws=b.data.end+dir*1.94
	if since< -BITE_LOCK:return
	if since<0:
		Foam.snap_line(b,b.data.start,b.data.chomp,.31+.69*(1.+since/BITE_LOCK),true)
		if b.coaching:b.fx.target(b.data.chomp,BITE_RADIUS,1.+since/BITE_LOCK,Foam.ALERT)
	if since>=-.191:
		b.pos=b.data.start.lerp(b.data.end,smoothstep(-.191,-.013,since))
	if b.cross(SNAPS[j]):
		b.sound("snap")
		b.fx.puff(b.data.chomp+MOVE*.81,Foam.GLINT,.883)
	if since>=0 and since<.147 and b.player.distance_to(b.data.chomp)<=BITE_RADIUS:
		b.hit("bite"+str(j),b.pos,BITE_POWER[j])
	if since>=-.14 and since<.274:Foam.fangs(b,b.data.jaws,b.dir,(since+.14)/.414)
	if j==1 and since>.25:b.face(b.player,3.08)

func _breach(b):
	var t:float=b.age
	if t<SUBMERGED:
		b.face(b.player,5.64)
		b.glide(b.pos+b.dir,2.6)
		b.lift=.23*sin(PI*clampf(t/INTO_WATER,0.,1.))-3.64*smoothstep(INTO_WATER,SUBMERGED,t)
		if b.cross(INTO_WATER):b.sound("splash")
		if t>INTO_WATER:Foam.splash(b,b.pos,(t-INTO_WATER)/.613,2.12)
		b.immune=t>.84
		return
	if t<FIX:
		b.face(b.player,4.61)
		var target:Vector3=b.clamp_at(b.player+b.velocity*.23)
		b.glide(target,23.4)
		b.lift=-3.64
		b.immune=true
		Foam.vortex(b,b.pos,t-SUBMERGED,BURST_RADIUS,false)
		return
	if b.cross(FIX):
		b.data.at=b.pos
		b.sound("tell")
		b.tip="Swim out of the swirl!"
	var centre:Vector3=b.data.at
	if t<BREAK:
		Foam.vortex(b,centre,(t-FIX)/(BREAK-FIX),BURST_RADIUS,true)
		b.lift=-3.64+4.11*smoothstep(SURFACE-.272,BREAK,t)
		b.immune=t<SURFACE
		b.face(b.player,4.)
	if b.cross(SURFACE):
		b.sound("splash")
		b.fx.puff(centre,Foam.GLINT,1.476)
	if t>=SURFACE and t<SURFACE+.667:
		Foam.splash(b,centre,(t-SURFACE)/.667,2.49)
	if b.cross(BREAK):b.tip="Leap over the wave when Reefjaw lands."
	if t>=BREAK and t<IMPACT:
		var f=(t-BREAK)/(IMPACT-BREAK)
		b.lift=.47*(1.-f)+3.45*4.*f*(1.-f)
		if f<.52 and b.player.distance_to(centre)<=BURST_RADIUS and b.height<b.lift+1.72:
			b.hit("breach",centre,DAMAGE_BREACH,false)
	if b.cross(IMPACT):
		b.sound("thump")
		b.fx.puff(centre,Foam.FOAM,2.03)
	if t<IMPACT:return
	var since=t-IMPACT
	if since<=.685:
		Foam.splash(b,centre,since/.685,3.25)
		b.lift=-.194*sin(PI*since/.685)
	if since<=WAVE_LENGTH:
		var r:float=.57+since*WAVE_SPEED
		Foam.wake(b,centre,r,since)
		if absf(b.player.distance_to(centre)-r)<=WAVE_WIDTH:
			b.hit("wake",centre,DAMAGE_WAKE,false,.73)
	b.face(b.player,2.7)
