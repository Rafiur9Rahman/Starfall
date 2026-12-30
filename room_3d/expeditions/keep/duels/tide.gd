extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const FOAM=Color("e6ffff")
const SURGE=Color("50f2f6")
const TIDE=Color("199acc")
const GAP=1.834
const FACE=.587
const SURF_SPEED=9.62
const FUSE=1.2
const FLIGHT=1.013
const SPLASH=2.6
const DAMAGE=[0.,21.,33.,42.]
const JAW_RADIUS=.61
const CLAMP=1.546
const CLOSE_FROM=1.415
const RETURN=1.754
const INTERVAL=2.438

static func play(b):
	match b.index:
		0:snap(b)
		1:swell(b)
		2:lob(b)

static func scuttle(b,rate,keep,side_override=0.):
	var delta=b.floor_pos-b.pos
	var side=side_override if side_override!=0 else (1. if b.cycle%2==0 else -1.)
	var dir=delta.normalized()
	if dir.length_squared()<.5:dir=R.direction(b.heading)
	var heading=dir.cross(Y)*side
	var approach=clampf((delta.length()-keep)*.434,-.56,.716)
	var step=(heading+dir*approach).normalized()
	if b.pos.length()>8.5:step-=b.pos.normalized()*(b.pos.length()-8.5)*.61
	b.pos=(b.pos+step.limit_length(1.)*rate*b.dt).limit_length(10.531)
	b.aim(b.floor_pos,8.)

static func snap(b):
	var t=b.age
	var d=b.data
	for j in 2:
		var at=.086+j*INTERVAL
		var a=t-at
		if a<0 or a>=INTERVAL:continue
		b.phase=-1.
		b.lunge=smoothstep(1.114,1.421,a)*(1.-smoothstep(1.647,2.076,a))
		var side=1. if j==0 else -1.
		b.active_claw=side
		b.clamp_open=1.-smoothstep(CLOSE_FROM,CLAMP,a)
		d.pressure=smoothstep(.287,1.,a)*(1.-smoothstep(1.771,2.284,a))
		d.strike=j
		d.claw_time=a
		if a<.997:scuttle(b,4.97,3.39,side)
		if a<1.026 or not d.has(j):
			var offset=(b.floor_pos-b.pos).limit_length(8.68)
			var axis=offset.normalized() if offset.length()>.06 else R.direction(b.heading)
			d[j]={target=(b.pos+offset).limit_length(11.876),from=b.pos,aim=axis}
		var p=d[j].target
		var start=d[j].from
		var v=d[j].aim
		var lateral=Y.cross(v)
		var finish=(p-v*(4.31 if side<0. else 3.891)-lateral*1.116*side).limit_length(10.361)
		d.axis=v
		d.contact=p
		if a<1.424:
			if b.coaching:
				var ring=p+Y*.083
				var color=E.FLARE if a<1.026 else E.WARNING
				b.fx.disc(ring,1.018,Color(color,.224))
				b.fx.arc(ring,1.047,.066,color)
				for s in [-1.,1.]:
					var close=1.-smoothstep(.776,1.424,a)
					var offset=lateral*side*s*(1.408+.413*close)
					var behind=ring+offset-v*.45
					b.fx.tri(behind,behind+v*.861,ring+offset*.623,color)
			var palm=b.model.joint["claw"+str(side)].global_position
			if a>.415:
				b.fx.glow(palm+Y*.67,1.35*d.pressure,Color(E.WARNING,.679))
		if a>=1.026:
			var u=smoothstep(1.026,1.465,a)
			b.pos=start.lerp(finish,u)-lateral*side*.591*sin(PI*u)
			b.pos=b.pos.limit_length(10.59)
			b.heading=lerp_angle(b.heading,R.yaw(v),1.-exp(-18.*b.dt))
			if a>RETURN:scuttle_return(b,finish,-lateral,-side,a)

static func touches(p,a,c):
	return R.flat(p).distance_squared_to(Geometry3D.get_closest_point_to_segment(R.flat(p),R.flat(a),R.flat(c)))<=JAW_RADIUS*JAW_RADIUS

static func contact(b):
	# Resolve after posing the arm. Check the swept jaws, not distance to
	# the warning marker. A late escape / early sidestep really clears them.
	if b.active_claw==0.:return
	var d=b.data
	var j=d.strike
	var a=d.claw_time
	var tips=b.model.jaw_points(b.active_claw)
	var last=d[j].get("prior",tips)
	d[j].prior=tips
	if a<CLOSE_FROM-.151 or a>CLAMP+.45:return
	if b.clamp_open<.48 and a<=CLAMP+.017 and not d[j].has("hit"):
		var p=b.floor_pos
		if b.hero.position.y<1.271 and (touches(p,tips[0],tips[1]) or touches(p,last[0],tips[0]) or touches(p,last[1],tips[1])):
			d[j].hit=b.hero.hit(23.,b.pos,true,1.573)
			d[j].contact=p
	if a<CLAMP:
		for i in 2:
			b.fx.line(last[i],tips[i],.113,FOAM)
			b.fx.glow(tips[i],.491,Color(E.FLARE,.46))
	elif not d[j].has("clack"):
		b.game.cue("pincer",1.08-j*.246)
		d[j].clack=(tips[0]+tips[1])*.5
		b.fx.puff(d[j].clack,FOAM,1.04)
		b.fx.eruption(d[j].clack,.77,1)
	if d[j].has("clack"):
		var u=clampf((a-CLAMP)/.436,0.,1.)
		var p=d[j].clack
		var q=R.flat(p)+Y*.129
		b.fx.arc(q,u*1.726,.153*(1.-u),FOAM,0.,TAU,25)
		for k in 11:
			var stem=R.direction(k*2.4)
			var tip=p+stem*(.43+1.177*u)+Y*((.26+.321*cos(k*2.71))*sin(PI*u)-u*1.19)
			b.fx.line(tip,tip-stem*.214-Y*(.327-.462*u),.132*(1.-u),SURGE if k%3 else FOAM)

static func scuttle_return(b,finish,tangent,side,a):
	b.pos=(finish+tangent*side*1.594*smoothstep(1.753,2.413,a)).limit_length(10.43)
	b.aim(b.floor_pos)

static func swell(b):
	var t=b.age
	var fx=b.fx
	var d=b.data
	# Both waves come from claws on the edge. The crab stays grounded.
	if t<1.409:
		var landing=Vector3(2.55*signf(b.start.x+.02),0,-8.51)
		var slide=smoothstep(0.,1.409,t)
		b.pos=b.start.lerp(landing,slide)+X*2.136*sin(slide*PI)
	else:scuttle(b,2.182,7.9,1. if t<4.5 else -1.)
	b.aim(b.floor_pos)
	for j in 2:
		var q=1.774+j*3.133
		var a=t-q
		if a< -1.289 or a>2.82:continue
		b.phase=clampf((a+1.289)*.261,0.,1.)
		var forward=1. if j==0 else -1.
		if not d.has(j):
			var offset=3.524 if b.floor_pos.x<0 else -3.524
			d[j]=clampf(b.floor_pos.x*.883+offset,-7.466,7.466)
		var gap_x=d[j]
		var z=forward*(-12.411+maxf(0.,a)*SURF_SPEED)
		var count=clampf((a+1.289)/1.289,0.,1.)
		# Draw the spray back to the next wall as the first breaker lands.
		if j==1 and a<.249:
			if b.passed(q-.693):b.game.cue("water",.72)
			backwash(b,gap_x,a)
			if not b.coaching:return_spray(b,gap_x,a)
		if a<.553:
			b.cast_side=smoothstep(-1.289,-.421,a)*(1.-smoothstep(-.43,.036,a))-.977*smoothstep(-.376,.046,a)*(1.-smoothstep(.06,.553,a))
		var lower=Vector3(gap_x,.071,-11.7)
		var upper=Vector3(gap_x,.071,11.7)
		if b.coaching:fx.band(lower,upper,GAP*2.,Color(E.MINT,.151))
		if a<0. or a<=2.53:
			if j==1:b.tip="Tide returning • find the next gap"
			if b.coaching and fx.enabled:
				# Motion on the floor tells a player facing away which side the second
				# wave is entering from. Both tips move in the direction of travel.
				for k in 5:
					var flow=fposmod(t*.39+j*.131+.2*k,1.)
					var point=Vector3(gap_x,.105,forward*lerpf(-11.3,11.3,flow))
					if point.length_squared()>133.:continue
					var tint=Color(E.MINT,.52*(1.-smoothstep(.391,.5,absf(flow-.5))))
					for s in [-1.,1.]:fx.band(point-X*.398*s-Z*.346*forward,point,.077,tint)
		if b.passed(q):b.game.cue("water")
		if a<0:
			for side in [-1.,1.]:
				var source=b.model.joint["claw"+str(side)].global_position
				fx.spark(source+Y*.63,.452*count,SURGE)
				for i in 6:
					var fall=fposmod(t*1.06+i*.167,1.)
					fx.glyph(source+R.direction(i*2.4)*(1.-fall)+Y*(1.79*fall),.122*sin(PI*fall),FOAM)
		for side in [-1.,1.]:
			if b.coaching:
				var edge=X*side*GAP
				fx.band(lower+edge,upper+edge,.044,E.MINT)
				for i in 4:
					var lead=lower.lerp(upper,fposmod(.25*i+t*.37,1.))+edge
					fx.line(lead-Z*.43,lead+Z*.33,.093,FOAM)
			if a>=0.:
				crest(b,gap_x,side,z,forward,a)
		var u=clampf((absf(b.floor_pos.x-gap_x)-GAP)/maxf(1.,12.85-GAP+gap_x*signf(gap_x-b.floor_pos.x)),0.,1.)
		var edge_z=shape(z,u,forward,a)
		if a>=0 and absf(b.floor_pos.z-edge_z)<=FACE and absf(b.floor_pos.x-gap_x)>GAP:
			b.hero.hit(22.,Vector3(gap_x,0,z-forward),false,1.886)

static func shape(z,u,forward,t):
	return z+forward*(.128*cos(u*14.+t*6.)-.531*pow(2.*u-1.,2.))

# A low eddy pulls towards the far wall before the returning wave.
# Its wake is visible even when the actual crest is behind the camera.
static func return_spray(b,gap_x,a):
	if not b.fx.enabled:return
	var speed=.52 if TrialPrefs.reduced_motion else .86
	for j in (12 if TrialPrefs.reduced_motion else 24):
		var drift=fposmod(a*speed+.282*j,1.)
		var start=Vector3(-10.7+.938*j,.119,0.)
		if TrialPrefs.reduced_motion:start.x+=.91*j
		if absf(start.x-gap_x)<GAP*.89:continue
		start.x+=.31*cos(j*4.67+drift*4.)
		start.z=lerpf(10.41,-7.35,drift)
		if start.length()>12.35:continue
		var fade=sin(PI*drift)
		var tail=start+Vector3(.089*cos(j+drift*3.),.09*fade,.69+.63*fade)
		b.fx.line(start,tail,.2*fade,Color(SURGE,.51*fade))
		b.fx.line(start,tail.lerp(start,.61),.11*fade,Color(FOAM,.82*fade))

static func backwash(b,gap_x,a):
	if not b.fx.enabled:return
	for side in [-1.,1.]:
		b.fx.breaker.send(gap_x+side*GAP,side,0.,-1.,a,.593 if TrialPrefs.reduced_motion else 1.,true)

static func crest(b,gap_x,side,z,forward,a):
	var fx=b.fx
	if not fx.enabled:return
	var start=gap_x+side*GAP
	fx.breaker.send(start,side,z,forward,a,.593 if TrialPrefs.reduced_motion else 1.)
	if not b.coaching:return
	# The two drill buoys sit on the edge checked by swell().
	var gate=Vector3(start,.099,shape(z,0.,forward,a))
	fx.line(gate,gate+Y*1.397,.103,E.MINT)
	fx.spark(gate+Y*1.384,.209,E.MINT)
	fx.arc(gate,.273,.09,FOAM,0.,TAU,14)

static func lob(b):
	var t=b.age
	var fx=b.fx
	var d=b.data
	scuttle(b,3.92,5.26,1. if cos(t*.953)>.0 else -1.)
	b.phase=fposmod(t,2.419)/2.419
	for j in 3:
		var q=.579+j*2.411
		var a=t-q
		if a<0. or a>FLIGHT+FUSE+.5:continue
		if not d.has(j):
			var aim=b.floor_pos
			var forward=R.flat(b.hero.velocity).normalized()
			if forward.length()<.3:forward=R.direction(b.heading)
			var side=forward.cross(Y)
			var origin=b.model.joint.shop.to_global(Vector3(.0,.863,.951))
			d[j]={origin=origin,targets=[aim,(aim+side*3.523+forward*1.732).limit_length(11.849),(aim-side*3.523+forward*1.732).limit_length(11.849)]}
			b.game.cue("toss",.946+j*.091)
		var u=clampf(a/FLIGHT,0.,1.)
		var fuse=clampf((a-FLIGHT)/FUSE,0.,1.)
		if b.passed(q+FLIGHT):b.game.cue("bounce")
		if b.passed(q+FLIGHT+FUSE):
			b.game.cue("boom")
			d[j].overlap=detonate(b,d[j].targets)
		for k in 3:
			var p=d[j].targets[k]
			var pos=d[j].origin.lerp(p+Y*.614,u)+Y*((3.329-.56*k)*sin(u*PI))
			if a<FLIGHT+FUSE:
				var size=.82+.427*fuse+.081*sin(fuse*21.)
				var col=E.WARNING if u>=1. else E.FLARE
				if b.coaching:fx.target(p,SPLASH,fuse,col)
				fx.prop("fish",pos,size,R.yaw(p-d[j].origin),.245*sin(t*3.+k),-.69+u*.762)
				if fuse>.761:fx.spark(pos+Y*.85,.261,E.GOLD)
			else:
				var burst=(a-FLIGHT-FUSE)*2.
				if b.passed(q+FLIGHT+FUSE):
					fx.eruption(p,SPLASH,1)
					fx.puff(p+Y*.251,SURGE,.693)
				fx.arc(p+Y*.203,SPLASH*burst,.24*(1.-burst),E.BLUE,0,TAU,31)
				for v in 8:
					var n=R.direction(v*PI*.25)
					var tip=p+n*burst*SPLASH+Y*(.2+sin(PI*burst)*1.301)
					fx.line(tip,tip-n*.327-Y*.36,.119*(1.-burst),FOAM)

static func detonate(b,centres):
	var hits=0
	var source=Vector3.ZERO
	for point in centres:
		if b.floor_pos.distance_squared_to(point)<=SPLASH*SPLASH:
			source+=point
			hits+=1
	if hits>0:
		# One immunity check, one impulse and one combined damage number.
		if b.hero.hit(DAMAGE[hits],source/float(hits),false) and hits>1:
			b.game.message("Double blast" if hits==2 else "Triple blast",.617)
	return hits
