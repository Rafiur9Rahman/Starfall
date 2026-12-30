extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const Y=Vector3.UP

const JUMP_PERIOD=3.19
const TAKEOFF=.597
const IMPACT=1.465
const HOOP_SPEED=10.836
const HOOP_DELAY=1.38
const NOTES=2.203
const GATE_HALF=1.714
const LANE=3.927
const EDGE=12.54
const FLIGHT=1.597
const BURST=1.564
const HISTORY=15
const COPPER=Color("c45829")
const HOT=Color("ffa845")
const BRASS=Color("ef9e39")
const LIGHT=Color("ffef9e")

static func play(b):
	var t=b.age
	var d=b.data
	var fx=b.fx
	b.aim(b.floor_pos,4.44)
	match b.index:
		0: bounds(b)
		1: hoops(b)
		2:
			b.phase=fposmod(t*.686,1.)
			predict(b)
			for j in 15:
				var q=.252+j*.36
				var a=t-q
				if a<0. or a>2.01: continue
				if not d.has(j):
					var lead=d.pace*FLIGHT*[0.,.55,1.][j%3]
					d[j]=intercept(b.floor_pos,lead)
					d["spout"+str(j)]=b.model.joint["smoke"+str((j*3)%7)].global_position
					b.game.cue("toss",1.23+.22*sin(j))
				var p=d[j]
				var u=clampf(a/FLIGHT,0.,1.)
				if u<1.:
					var arc=d["spout"+str(j)]
					var point=arc.lerp(p,u)+Y*sin(u*PI)*4.629
					fx.prop("hazard",point,.673,a*3.,a*2.82)
					if b.coaching:
						fx.target(p,BURST,u,E.FLAME)
						fx.arc(p+Y*.131,BURST*.949,.097,E.WHITE,0.,TAU*(1.-u),29)
						for k in j%3+1:
							fx.glyph(p+Y*.178+Vector3.RIGHT*(k-j%3*.5)*.293,.119,E.FLARE)
					fx.glyph(point+Y*.463,.17,E.FLARE)
					var tail=point
					for n in 7:
						var delay=maxf(0.,u-.014*(n+1))
						var v=arc.lerp(p,delay)+Y*sin(delay*PI)*4.629
						var s=1.-n/7.
						fx.line(v,tail,.437*s,Color(E.FLAME,.61*s))
						fx.line(v,tail,.217*s,Color(E.FLARE,s))
						if n%2==0:fx.glyph(v+R.direction(t*6.+n)*.211,.106*s,E.GOLD)
						tail=v
				else:
					if b.passed(q+FLIGHT):
						fx.eruption(p,BURST)
						fx.puff(p+Y*.251,E.FLAME,.654)
						b.game.cue("boom",1.12)
						if b.floor_pos.distance_to(p)<=BURST and b.hero.position.y<1.243:
							b.hero.hit(14.,p,false)
					fx.arc(p+Y*.214,(a-FLIGHT)*4.237,.197,E.FLAME,0,TAU,18)

# Ordinary movement only. Exclude scripted displacements, stagger and dodge
# velocity, then freeze the result when the cinder actually leaves the pipe.
static func predict(b):
	var d=b.data
	if not d.has("recent"):
		d.recent=[]
		d.pace=Vector3.ZERO
		d.last=b.floor_pos
	var delta=(b.floor_pos-d.last)/maxf(.001,b.dt)
	d.last=b.floor_pos
	var ordinary=b.hero.move in [b.hero.Move.GROUND,b.hero.Move.JUMP] and b.hero.impulse.length()<.23
	var v=delta.limit_length(b.hero.SPEED) if ordinary else d.pace
	d.recent.append(v)
	if d.recent.size()>HISTORY:d.recent.pop_front()
	d.pace=Vector3.ZERO
	for velocity in d.recent:d.pace+=velocity
	d.pace/=float(d.recent.size())

static func intercept(from,delta):
	# Clip along the player's line to the rim. A radial clamp would drag
	# the marker sideways over the last available escape route.
	var end=from+delta
	if end.length()<11.969:return end
	if delta.length()<.001:return from.limit_length(11.969)
	var dir=delta.normalized()
	var dot=from.dot(dir)
	var distance=sqrt(maxf(.0,dot*dot+11.969*11.969-from.length_squared()))-dot
	return from+dir*clampf(distance,0.,delta.length())

static func bounds(b):
	var t=b.age
	b.phase=-1.
	for j in 4:
		var base=j*JUMP_PERIOD
		var a=t-base
		if a<0 or a>IMPACT+2.382:continue
		if not b.data.has(j):
			b.data[j]={from=R.flat(b.pos),p=b.floor_pos}
		var jump=b.data[j]
		# Track until the feet leave the floor. Never jump to an arbitrary
		# corner on alternate beats. Warn and hit at the exact same point.
		if a<TAKEOFF:
			var lead=R.flat(b.hero.velocity).limit_length(6.45)*.24
			jump.p=(b.floor_pos+lead).limit_length(R.RADIUS-b.hit_radius)
		var p=jump.p
		if a<JUMP_PERIOD:
			var u=b.unit(base+TAKEOFF,base+IMPACT)
			b.leap=u
			b.flex=smoothstep(.052,.441,a)*(1.-smoothstep(.483,.735,a))
			b.flex+=1.12*smoothstep(IMPACT-.075,IMPACT+.101,a)*(1.-smoothstep(IMPACT+.12,IMPACT+.473,a))
			var move=jump.from.lerp(p,smoothstep(0.,1.,u))
			b.pos=move+Y*(4.*u*(1.-u)*(2.96+.28*(j%2)))
		if b.coaching and a<IMPACT:
			b.fx.target(p,2.576,a/IMPACT,E.WARNING if a>TAKEOFF else E.GOLD)
			b.fx.arc(p+Y*.12,2.751,.061,E.FLARE,0.,TAU*a/IMPACT,38)
		if b.passed(base+TAKEOFF):b.game.cue("jump",.624)
		if b.passed(base+IMPACT):
			b.blast(p,2.576,23.,E.FLAME,true,1.419)
			b.game.cue("drum",1.+j*.054)
		if a>IMPACT:
			var elapsed=a-IMPACT
			var r=elapsed*10.837
			b.wave(p,elapsed,10.837,17.,E.GOLD,.46)
			for i in 32:
				var pt=p+R.direction(i*TAU/32.)*r
				if pt.length_squared()<153.6:
					b.fx.spark(pt+Y*.217,.077+.067*sin(t*6.+i*2.36),E.FLARE)
			if elapsed<.54:
				for n in 15:
					var q=elapsed/.54
					var dirt=p+R.direction(n*2.4)*(1.61+q*1.742)+Y*(.17+sin(PI*q)*(.4+.35*cos(n*1.53)))
					b.fx.line(dirt,dirt+Y*.181,.142*(1.-q),E.FLAME)

static func hoop_hit(b,row,z,safe):
	var resolved="gate"+str(row)
	if b.data.has(resolved) or absf(b.floor_pos.z-z)>.417:return
	var valid=false
	for lane in safe:
		if absf(b.floor_pos.x-LANE*lane)<GATE_HALF:valid=true
	var perfect=valid and b.hero.position.y>=.536
	if perfect:
		b.chimes+=1
		b.game.cue("chime",[1.,1.25992,1.49831][row])
		b.game.pop(b.hero.position+Y*1.57,"In tune!",E.MINT)
		b.fx.puff(b.hero.position+Y*.473,E.MINT,.95)
	else:
		b.hero.hit(19.,Vector3(b.floor_pos.x,0,z-.8),false)
	b.data[resolved]=perfect

static func note(fx,p,v,alpha):
	# Paired eighth notes in local 3D space. Keep the sign readable even
	# from a nearly side-on camera by using the camera's own horizontal.
	var x=fx.cam.global_basis.x
	var y=fx.cam.global_basis.y
	var a=p-x*.231-y*.148
	var b=p+x*.169-y*.051
	fx.glow(p,.833,Color(E.MINT,alpha*.36))
	for j in 2:
		var pt=a if j==0 else b
		var top=pt+y*.626+x*.104
		fx.arc(pt,.143,.196,Color(E.DARK,alpha),0.,TAU,11,v)
		fx.arc(pt,.101,.178,Color(E.WHITE,alpha),0.,TAU,11,v)
		fx.line(pt+x*.127,top,.115,Color(E.MINT,alpha))
		fx.line(pt+x*.127,top,.053,Color(E.WHITE,alpha))
	fx.line(a+x*.104+y*.608,b+x*.104+y*.608,.147,Color(E.MINT,alpha))
	fx.line(a+x*.104+y*.638,b+x*.104+y*.638,.059,Color(E.WHITE,alpha))

static func ember(fx,p,time,u,alpha):
	fx.brazier.flame(p,time,u,alpha)
	# Cinders detach and rise independently from each opening.
	for j in (3 if TrialPrefs.reduced_motion else 8):
		var age=fposmod(time*.96+j*.357+u,1.)
		var side=Vector3.RIGHT*(1.129*sin(11.*j+u+age*1.34))
		var start=p+side+Y*(-.37+age*(2.099+.678*sin(1.147*j)))
		var tip=start+Y*.18+Vector3.RIGHT*.064*sin(time*4.5+j)
		var tint=LIGHT if j%2==0 else HOT
		fx.line(start,tip,.081*sin(PI*age),Color(tint,alpha))
		if j%3==0:fx.glyph(start,.078*sin(PI*age),Color(tint,alpha))

static func hoops(b):
	var t=b.age
	var fx=b.fx
	var anchor=Vector3(0,0,-9.354)
	b.slide(anchor,.243,1.042,2.149)
	b.leap=b.unit(.243,1.042)
	b.flex=smoothstep(0.,.173,t)*(1.-smoothstep(.173,.401,t))+.67*smoothstep(.941,1.091,t)*(1.-smoothstep(1.091,1.33,t))
	b.phase=-1.
	for j in 3:
		var at=HOOP_DELAY+j*NOTES
		var a=t-at
		if a<-.76 or a>2.326:continue
		if not b.data.has(j):
			# One gate is always reachable in a side step plus a jump, even
			# near the south rail. Give the other one to the opposite side.
			var near=clampi(roundi(b.floor_pos.x/LANE),-2,2)
			var far=(-1 if near>=0 else 1)*(1+j%2)
			b.data[j]=[near,far]
		var safe=b.data[j]
		if a<1.046:b.phase=clampf((a+.76)/1.786,0.,1.)
		var z=-EDGE+maxf(0.,a)*HOOP_SPEED
		if b.coaching and a<0.:
			fx.arc(anchor+Y*.07,1.892,.119,E.GOLD,.0,TAU*(a+.76)/.76,38)
		if b.passed(at-.667):b.game.cue("organ",.749153)
		if b.passed(at-.331):b.game.cue("organ",.890899)
		if b.passed(at):
			b.game.cue("drum",1.29+.168*j)
			b.game.cue("organ",[1.,1.25992,1.49831][j])
		for i in range(-3,4):
			var x=LANE*i
			var good=safe.has(i)
			var col=E.MINT if good else LIGHT
			var p=Vector3(x,.157,z)
			var v=p+Y*1.896
			var side=Vector3.RIGHT
			var across=sqrt(maxf(0.,R.RADIUS*R.RADIUS-z*z))
			if b.coaching and good:
				# The floor stays readable even as the hoop enters the arena.
				var start=Vector3(x,.069,maxf(-12.,z))
				var end=Vector3(x,.069,12.)
				fx.band(start,end,GATE_HALF*2.,Color(E.MINT,.138))
				fx.band(start-side*GATE_HALF,end-side*GATE_HALF,.043,Color(E.MINT,.69))
				fx.band(start+side*GATE_HALF,end+side*GATE_HALF,.043,Color(E.MINT,.69))
			if absf(x)>across+1.17 or a<0 or not fx.enabled:continue
			var fade=1.-smoothstep(.762,2.293,z-b.floor_pos.z) if fx.cam.global_basis.z.z>.24 else 1.
			if fade<.015:continue
			fx.arc(v,1.841,.218,Color(COPPER,fade),0.,TAU,34,Vector3.BACK)
			fx.arc(v,1.876,.134,Color(BRASS,fade),0.,TAU,34,Vector3.BACK)
			fx.arc(v,1.931,.041,Color(LIGHT,fade),0.,TAU,34,Vector3.BACK)
			fx.arc(v,1.739,.086,Color(col,fade),0.,TAU,34,Vector3.BACK)
			fx.line(p-side*1.97,p+side*1.97,.143,Color(col,fade))
			if good:
				fx.arc(v,1.617,.071,Color(E.MINT,.84*fade),0.,TAU,31,Vector3.BACK)
				note(fx,v+Y*(2.172+.091*sin(6.3*t+i)),fx.cam.global_basis.z,fade)
			else:ember(fx,v,t,i*.794+j*1.17,fade)
		if a>=0.:hoop_hit(b,j,z,safe)
