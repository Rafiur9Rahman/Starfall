extends RefCounted
## Ironclaw alternates the two claws. Each shell commits to a point in 3D
## at release. Its visible fuse burns down through the same flight clock.
const S=preload("res://room_3d/expeditions/bay/ironclaw/score.gd")
const W=preload("res://room_3d/expeditions/bay/ironclaw/wake.gd")
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const Y=Vector3.UP
const RADIUS=2.62
const DAMAGE=24
const CROWN=3.14
const LEAD=.34
const LIFT=.53
const AIM=.69
const SUSTAIN=.43
const COAL=Color("652b42")
const BRONZE=Color("ef6530")
const PEARL=Color("fffac8")

static func path(a:Vector3,b:Vector3,u:float)->Vector3:
	return a.lerp(b,u)+Y*(4.*CROWN*u*(1.-u))

static func tick(b,shell):
	# Use the same tolerance as Encounter.cross(). The last fuse ends at
	# exactly 309 fixed steps. Without this, the arc could be selected a
	# fraction of a microsecond after the crossing was already consumed.
	var t:float=b.age+.000001
	b.face(b.player,4.7)
	if t<S.RELEASES[-1]:
		var side:Vector3=b.dir.cross(Y)
		b.glide(b.player-b.dir*7.+side*(3.*sin(t*2.3)),2.85)
	if t>S.RELEASES[-1]+S.TRAVEL+.18:
		b.factor=1.32
		b.tip="Claws empty. Take your shot."
	for i in S.RELEASES.size():
		var d:float=t-S.RELEASES[i]
		if d < -AIM or d>S.TRAVEL+SUSTAIN:continue
		var hand:Node3D=shell.arms[i%2][3]
		var p:Vector3=hand.global_position+Y*.41+b.dir*.43
		if b.cross(S.RELEASES[i]-AIM):b.game.cue("pincer",.98+i*.081)
		if not b.data.has(i) or d<0.:
			var lock:Vector3=b.clamp_at(b.player+b.velocity*LEAD,R.RADIUS)+Y*(b.height+LIFT)
			b.data[i]=[p,lock]
		var start:Vector3=b.data[i][0]
		var target:Vector3=b.data[i][1]
		if d<0.:
			b.tip="Stay moving. Watch the raised claw."
			if b.coaching:_marker(b.fx,target,(AIM+d)/(AIM+S.TRAVEL),false)
			_shell(b.fx,p,smoothstep(-AIM,-.08,d),t)
		elif d<S.TRAVEL:
			if b.cross(S.RELEASES[i]):b.game.cue("toss",1.03)
			b.tip="Move or change height before impact."
			var u=d/S.TRAVEL
			if b.coaching:_marker(b.fx,target,(AIM+d)/(AIM+S.TRAVEL),true)
			if b.fx.enabled:
				var trail=[]
				for j in 9:trail.append(path(start,target,maxf(0.,u-.021*j)))
				b.fx.aura(trail,.216,Color(BRONZE,.87),1.)
				b.fx.line(trail[0],trail[3],.068,W.WHITE)
				_shell(b.fx,trail[0],1.,t)
		else:
			if b.cross(S.RELEASES[i]+S.TRAVEL):
				b.game.cue("boom",1.1-.1*i)
				b.fx.puff(target,W.HOT,1.29)
				var rider:Vector3=b.hero.position+Y*LIFT
				if rider.distance_to(target)<=RADIUS:b.hit("shell%d"%i,target,DAMAGE,true)
			_burst(b,target,d-S.TRAVEL)

static func _marker(fx,target:Vector3,q:float,fixed:bool):
	if not fx.enabled:return
	var tint=W.HEAT if fixed else W.HOT
	if target.y<=LIFT+.24:
		fx.target(target,RADIUS,q,tint)
		return
	# An airburst has a small projection on the sea and a lock in world
	# space so a pilot can tell an altitude change will also dodge it.
	fx.arc(R.flat(target)+W.BASE,.68,.043,Color(tint,.84))
	fx.line(R.flat(target)+W.BASE,target,.032,Color(tint,.56))
	for i in 4:
		var angle=PI*.5*i
		fx.arc(target,RADIUS,.084,tint,angle-.52,1.04,11)
		fx.arc(target,RADIUS,.054,Color(W.WHITE,.82),angle-.35,.70,9,fx.cam.global_basis.z)
	fx.arc(target,maxf(.04,RADIUS*(1.-q)),.04,W.WHITE,.0,TAU,25,fx.cam.global_basis.z)

static func _shell(fx,p:Vector3,scale:float,t:float):
	if not fx.enabled or scale<.01:return
	var r=.35*scale
	fx.glow(p,r*2.6,Color(W.HOT,.65))
	var turn=Basis(Vector3(1.,0.,1.).normalized(),t*6.9)
	var axis=turn.y
	for j in 8:
		var a=turn*R.direction(j*TAU/8.)
		var n=turn*R.direction((j+1)*TAU/8.)
		fx.tri(p+axis*r,p+a*r,p+n*r,BRONZE if j%2 else COAL)
		fx.tri(p-axis*r,p+a*r,p+n*r,COAL if j%2 else BRONZE)
		fx.tri(p+a*r*.93-axis*r*.25,p+a*r*.93+axis*r*.25,p+a*r*1.63,W.HOT)
		fx.line(p+a*r,p+n*r,.052*scale,PEARL)
	fx.spark(p+axis*r,.133*scale,W.HOT)

static func _burst(b,p:Vector3,t:float):
	if not b.fx.enabled:return
	var u=t/SUSTAIN
	var fade=1.-u
	var f=b.fx
	var r=RADIUS*sqrt(u)
	f.glow(p,r*1.32,Color(W.HOT,fade*.92))
	f.arc(p,r,.19*fade,W.HOT,.0,TAU,33)
	f.arc(p,r*.96,.107*fade,PEARL,.0,TAU,37,f.cam.global_basis.z)
	if p.y<=LIFT+.24:W.impact(b,R.flat(p),t)
	for i in 18:
		var dir=(R.direction(i*2.4)+Y*(sin(4.71*i)+.23)).normalized()
		var end=p+dir*r*(1.14+.18*cos(i*2.39))-Y*.86*u*u
		f.line(end-dir*fade*.81,end,.118*fade,W.HEAT if i%2 else W.HOT)
		if i%3==0:f.glyph(end,.146*fade,PEARL)
