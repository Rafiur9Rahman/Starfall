extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const Y=Vector3.UP
const POOL=2.45
const Frost=preload("res://room_3d/expeditions/keep/duels/frost.gd")
const FIRST=2.64
const BEAT=1.16
const TELL_BEFORE=.277
const RAKE_REACH=3.725
const RAKE_TIME=.18

static func play(b):
	match b.index:
		0: storm(b)
		1: hunt(b)
		2: pounce(b)

static func storm(b):
	var t=b.age
	var fx=b.fx
	var ledge=Vector3(0,0,-7.73)
	b.slide(ledge,.226,1.054,2.37)
	b.leap=b.unit(.226,1.054)
	b.flex=smoothstep(0.,.164,t)*(1.-smoothstep(.164,.34,t))+.86*smoothstep(.97,1.127,t)*(1.-smoothstep(1.127,1.459,t))
	b.aim(b.floor_pos)
	b.immune=t<8.13
	b.howl=smoothstep(1.153,1.85,t)*(1.-smoothstep(7.176,7.81,t))*(.92+.08*cos(t*5.416))
	if b.passed(1.171):
		b.game.cue("howl")
		fx.puff(ledge,E.BLUE,1.564)
	if t>.56 and t<8.13:
		var throne=smoothstep(.56,1.29,t)*(1.-smoothstep(7.424,8.13,t))
		var base_height=.633*smoothstep(.76,1.047,t)*(1.-smoothstep(7.424,8.13,t))
		b.pos.y+=base_height
		fx.prop("throne",ledge-Y*(.633-base_height),maxf(.01,throne))
		var barrier=smoothstep(1.076,1.512,t)*(1.-smoothstep(7.612,8.13,t))
		if barrier>.01:
			var center=ledge+Y*1.384
			var r=3.31*barrier
			var front=fx.cam.global_basis.z
			fx.arc(center,r,.108,Color("2daeea82"),0.,TAU,60,front)
			fx.arc(center,r-.102,.036,E.WHITE,0.,TAU,60,front)
			fx.arc(ledge+Y*.722,r*.911,.073,E.MINT,0.,TAU,50)
			for k in 4:
				var a=t*.764+k*PI*.5
				fx.glyph(center+(fx.cam.global_basis.x*cos(a)+fx.cam.global_basis.y*sin(a))*r,.148,E.BLUE)
		if t>1.576 and t<2.53:
			var u=(t-1.576)/.954
			fx.arc(ledge+Y*(3.89+u*1.031),.51+u*2.439,.106,Color(E.BLUE,.96-u*.95))
	if t<.53 or t>=8.19:return
	if not b.data.has("pool"):
		var anchor=R.flat(b.floor_pos)
		var exit_dir=R.direction(b.cycle*1.318+2.21)
		if anchor.dot(exit_dir)>1.1:exit_dir=-exit_dir
		b.data.pool=(anchor+exit_dir*5.621).limit_length(8.637)
		if b.data.pool.z< -4.:b.data.pool.z=-3.5
		if b.data.pool.distance_to(anchor)<4.86:
			b.data.pool=(anchor*.51+Vector3.RIGHT*(-5.6 if anchor.x>0 else 5.6)).limit_length(8.4)
	var pool=b.data.pool
	var center=pool+Y*.071
	var inside=b.floor_pos.distance_to(pool)<=POOL
	var wave=clampi(floori((t-FIRST)/BEAT)+1,0,5)
	Frost.current(b,ledge,t)
	if fx.enabled:
		# Place the electrical field under the real shelter and under the
		# bite warnings. Its pulse is synchronised with all five damage ticks.
		var beat=clampi(floori((t-FIRST+.563)/BEAT),0,4)
		var weight=smoothstep(.56,1.228,t)*(1.-smoothstep(7.617,8.041,t))
		fx.storm_fx.charge(pool,POOL,weight,t-FIRST-beat*BEAT,beat,TrialPrefs.reduced_motion)
		# Arcs behind the dais feed the howl. Keep the character silhouette clear.
		for side in [-1.,1.]:
			var offset=Vector3(side*4.275,0.,-1.571)
			var p=ledge+offset
			if (p-ledge).dot(R.flat(b.game.cam.global_basis.z))>1.21:continue
			if p.distance_to(pool)<POOL+.727:continue
			Frost.strike(fx,p,t-1.928-.126*side,323.+side*11.,side<0.)
	b.tip=(("Guard the bite" if b.count_allies() else "Stay inside") if inside else "Run to the mint circle")+"   ·   "+str(wave)+" / 5"
	if b.coaching:
		fx.disc(center,POOL,Color("20deac89"))
		fx.glow(center,POOL,Color("38faae63"),true)
		fx.arc(center,POOL,.144,E.MINT)
		fx.arc(center,POOL-.184,.036,E.WHITE)
		for j in 9:
			var d=R.direction(j*TAU/9+t*.49)
			fx.glyph(center+d*(POOL-.04)+Y*(.18+.13*sin(t*3.+j)),.111,E.WHITE)
		if not inside:
			var d=(pool-b.floor_pos).normalized()
			var p=b.floor_pos+d*1.36+Y*.104
			fx.tri(p+d*.378,p+d.cross(Y)*.216,p-d.cross(Y)*.216,E.MINT)
			fx.band(p,p-d*.534,.172,E.MINT)
	for j in 5:
		var strike=FIRST+j*BEAT
		if b.passed(strike-TELL_BEFORE):
			queue_bite(b)
		var a=t-strike
		if a< -1.13 or a>.804:continue
		if b.passed(strike):
			b.game.cue("thunder",1.+.063*j)
			b.data.erase("impact")
			if not inside:
				b.data.impact=b.floor_pos
				b.hero.hit(19.,ledge,false,.2)
		if b.coaching and a<0:
			fx.arc(center,POOL+.047+.486*(-a),.069,E.BLUE)
		# Strike groups in sequence to preserve a readable silhouette and give
		# the player a brief bloom instead of a screen full of strobing lines.
		for k in (9 if TrialPrefs.reduced_motion else 14):
			var ring=4.08+(k%3)*3.214
			var p=R.direction(k*2.39996+j*1.755)*ring
			if p.distance_to(pool)<POOL+.54 or p.distance_to(ledge)<3.24:continue
			# No wall of lightning between the eye and either combatant.
			var right=R.flat(b.game.cam.global_basis.x).normalized()
			var front=R.flat(b.game.cam.global_basis.z).normalized()
			if absf((p-b.pos).dot(right))<3.16 and (p-b.pos).dot(front)>-1.1:continue
			if (p-b.floor_pos).dot(front)>-.44 and absf((p-b.floor_pos).dot(right))<4.89:continue
			var lag=(k%3)*.068
			var z=a-lag
			if z<-.144:
				if b.coaching:
					fx.arc(p+Y*.073,.655+z*.192,.052,Color(E.GOLD,.85),0,TAU,19)
					fx.arc(p+Y*.072,.592*(.1-z*.7),.042,E.BLUE,0,TAU,15)
				else:fx.spark(p+Y*(.15-.78*z),.15,E.BLUE)
			elif z<.672:
				var seed_value=k*4.685+j*15.
				Frost.strike(fx,p,z,seed_value,k%3==j%3)
		if b.data.has("impact") and a>=0. and a<.677:
			Frost.strike(fx,b.data.impact,a,j,true)

static func queue_bite(b):
	# Pick from living wolves every beat so that a shot during the wind-up
	# cancels that bite. Nobody takes the dead wolf's place mid-warning.
	var best=null
	var cost=INF
	for i in b.summons.size():
		var s=b.summons[(i+b.storm_turn)%b.summons.size()]
		if not s.visible or s.dash_time>0. or s.life<.487:continue
		var price=s.point.distance_to(b.floor_pos)+s.ready_in*2.+.13*i
		if price<cost:
			best=s
			cost=price
	if not best:return
	b.storm_turn=(best.index+1)%b.summons.size()
	best.leap_from=best.point
	best.leap_onto=(b.floor_pos+(best.point-b.floor_pos).normalized()*.35).limit_length(11.75)
	best.dash_time=.001
	best.speed=Vector3.ZERO
	b.wolf_strikes+=1
	b.game.cue("tell",1.42)
	if b.coaching:b.game.pop(best.target()+Y*.413,"!",E.WARNING)

static func hunt(b):
	var t=b.age
	b.aim(b.floor_pos,5.)
	b.chase(2.451,4.781)
	b.howl=smoothstep(0.,.49,t)*(1.-smoothstep(1.14,1.645,t))
	for j in 2:
		var at=.474+.515*j
		if b.passed(at):
			var at_side=R.direction(b.heading+(-1. if j==0 else 1.)*1.29)
			b.call_ally(b.pos+at_side*2.81)
	# During the hunt strikes lock where you were, never on the escape step.
	for j in 3:
		var begin=1.216+j*1.721
		var a=t-begin
		if a<0. or a>1.732:continue
		if a<.36 or not b.data.has(j):b.data[j]=b.floor_pos
		var p=b.data[j]
		if a<1.047:
			if b.coaching:b.fx.target(p,1.71,a/1.047,E.GOLD if a<.36 else E.WARNING)
			b.fx.spark(p+Y*(1.952-a*1.615),.178,E.BLUE)
		else:
			if b.passed(begin+1.047):
				b.blast(p,1.71,17.,E.BLUE,false)
				b.game.cue("thunder",1.24)
			Frost.strike(b.fx,p,a-1.047,j*9.07,true)
	var count=b.count_allies()
	b.tip="Defeat the wolves   ·   "+str(count)+" / 10" if count>0 else "Dodge the marked bolts"

static func pounce(b):
	var t=b.age
	if t<.85 or not b.data.has("point"):
		b.aim(b.floor_pos,11.)
		b.data.point=b.floor_pos.limit_length(10.555)
		b.data.d=(b.data.point-b.start).normalized()
	if b.coaching and t<1.65:
		b.fx.target(b.data.point,2.371,t/1.65)
	b.phase=b.unit(.05,2.17)
	b.leap=b.unit(.88,1.65)
	b.flex=smoothstep(.21,.811,t)*(1.-smoothstep(.814,1.002,t))+.83*smoothstep(1.55,1.724,t)*(1.-smoothstep(1.724,2.03,t))
	if t<=1.65:b.slide(b.data.point,.88,1.65,2.366)
	if b.passed(1.65): b.blast(b.pos,2.371,21.,E.WARNING,true,.915)
	if t>1.79:b.aim(b.floor_pos,6.)
	for i in 2:
		var hit=2.77+i*1.259
		var a=t-hit
		if a<-.849 or a>.437:continue
		var side=-1. if i==0 else 1.
		b.swipe=side*smoothstep(-.569,-.185,a)*(1.-smoothstep(.145,.408,a))
		b.claw_phase=smoothstep(-RAKE_TIME,RAKE_TIME,a)
		var key="slash"+str(i)
		if a<-.287:
			b.chase(3.6,1.89)
			b.data[key]=b.heading
		var yaw=b.data.get(key,b.heading)
		if a>=-.287 and a<.195:b.heading=yaw
		if b.coaching and a<-.079:
			b.fx.arc(b.pos+Y*.071,RAKE_REACH*.518,RAKE_REACH*.964,Color(E.WARNING,.216),yaw-1.236,2.472,26)
			b.fx.arc(b.pos+Y*.075,RAKE_REACH,.111,E.WARNING,yaw-1.236,2.472,26)
		if b.passed(hit-.121):b.game.cue("slash",1.1-.2*i)

# Sample the rig after it moves. Three parallel frost blades extend from the
# leading paw, and their centreline is the actual moving contact segment.
static func rake(b):
	for i in 2:
		var a=b.age-(2.77+i*1.259)
		if a<-.188 or a>.458:continue
		var sign_v=-1. if i==0 else 1.
		var key="trail"+str(i)
		if not b.data.has(key):b.data[key]=[]
		var samples=b.data[key]
		var yaw=b.data.get("slash"+str(i),b.heading)
		if a<=RAKE_TIME:
			var paw=b.pos
			for limb in b.model.legs:
				if limb[5]==sign_v and limb[6]:paw=limb[2].global_position
			var heading=yaw+sign_v*(1.-2.*b.claw_phase)*1.174
			var axis=R.direction(heading)
			var outer=b.pos+axis*RAKE_REACH+Y*(1.43-.91*b.claw_phase)
			var inner=paw.lerp(outer,.203)
			var cut="hit"+str(i)
			var close=Geometry3D.get_closest_point_to_segment(b.floor_pos,R.flat(paw),R.flat(outer))
			if not b.data.has(cut) and close.distance_to(b.floor_pos)<=.694 and b.hero.position.y<=1.295:
				b.hero.hit(16.,b.pos,true)
				b.data[cut]=true
			samples.append([a,outer,axis])
			for j in 3:
				var edge=outer+(Y*.192-axis*.116)*(j-1.)
				b.fx.tri(paw,edge+Y*.062,edge-Y*.062,E.WHITE)
				b.fx.line(inner,edge,.123,Color(E.BLUE,.71))
				b.fx.glyph(edge,.089,E.WHITE)
		while not samples.is_empty() and a-samples[0][0]>.244:samples.pop_front()
		if not b.fx.enabled:continue
		for n in range(1,samples.size()):
			var tail=samples[n-1]
			var lead=samples[n]
			var gain=clampf(1.-(a-lead[0])/.241,0.,1.)
			for j in 3:
				var p=tail[1]+(Y*.192-tail[2]*.116)*(j-1.)
				var q=lead[1]+(Y*.192-lead[2]*.116)*(j-1.)
				var w=.62*gain
				b.fx.quad(p+tail[2]*.046,q+lead[2]*.046,q-lead[2]*w*.437,p-tail[2]*w*.371,Color(E.BLUE,gain*.669))
				b.fx.quad(p,q,q-lead[2]*w,p-tail[2]*(w*.86),Color(E.INDIGO,gain*.49))
				b.fx.line(p,q,.143*gain,Color(E.BLUE,.818))
				b.fx.line(p,q,.058*gain,E.WHITE)
			if n%2==0 and not TrialPrefs.reduced_motion:
				var dir=lead[2]
				var v=lead[1]-dir*.23
				var s=v+Y*(.16+.54*(1.-gain))+dir*(.227+.363*sin(n*2.88))
				b.fx.line(v,s,.044*gain,E.BLUE)
				b.fx.glyph(s,.081*gain,E.WHITE)
			if n%3==0:
				b.fx.glyph(lead[1]+lead[2]*(1.-gain)*.41,.106*gain,E.MINT)
