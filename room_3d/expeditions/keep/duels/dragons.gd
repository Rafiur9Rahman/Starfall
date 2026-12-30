extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## Charged attacks share an aim snapshot. The second dragon can neither
## reacquire the hero on the way out nor fill the first one's exit.
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const Y=Vector3.UP
const FIRE=0
const ICE=1
const STORM=2
const INHALE=1.319
const LOCK=.611
const OFFSET=.963
const TINT=[E.FLAME,Color("82f8ff"),Color("da9aff")]
const ICE_WIDTH=.671
const CHANNEL=.841
const LANE_PITCH=5.78
const STEP=3.226

static func play(b):
	var t=b.age
	var fx=b.fx
	var d=b.data
	var duo=d.types.size()==2
	b.slide(Vector3(0.,0.,-7.847) if duo else Vector3(2.4,0.,-6.76),0.,1.31,1.52)
	b.has_dragon=t>.524 and t<8.17
	var start=1.262 if duo else 1.492
	var beat=2.71 if duo else 2.586
	for which in 2:
		var dt=t-(start+which*beat)
		if dt>=LOCK and not d.has(which):
			d[which]=plan(b,d.types,b.floor_pos)
		if b.coaching and duo and d.has(which) and dt<3.262:
			var exit=d[which].exit
			var v=(exit-d[which].mark).normalized()
			var s=v.cross(Y)
			var center=exit+Y*.106
			fx.arc(center,.738,.067,Color(E.MINT,.928),0.,TAU,27)
			fx.disc(center,.728,Color(E.MINT,.187),20)
			for j in 2:
				var p=center+v*(j-.5)*.262
				fx.line(p-s*.217-v*.183,p+v*.023,.079,E.MINT)
				fx.line(p+s*.217-v*.183,p+v*.023,.079,E.MINT)
	b.tip="Use the marked escape" if duo else ["Leave the burning path","Step between ice lanes","Leave the charged line"][d.types[0]]
	for order in d.types.size():
		var kind=d.types[order]
		var drake=b.drakes[kind]
		var tint=TINT[kind]
		var sign_x=-1. if order==0 else 1.
		var portal=Vector3(5.911*sign_x,3.56,-5.86)
		if t<2.025:
			var iris=1.-smoothstep(1.25,2.025,t)
			fx.arc(portal,1.864*iris,.156,E.INDIGO,t*2.,TAU,42,Vector3.BACK)
			fx.arc(portal,1.739*iris,.102,tint,t*4.,PI*1.527,38,Vector3.BACK)
			fx.glow(portal,2.871*iris,Color(tint,.516))
		drake.base.visible=b.has_dragon
		if not b.has_dragon:continue
		var launch=smoothstep(.52,1.894,t)
		var leave=smoothstep(7.25 if duo else 6.53,8.19,t)
		var size=(1.028 if duo else 1.11)*smoothstep(.513,1.529,t)*(1.-smoothstep(7.429,8.21,t))
		var site=perch(duo,order)
		drake.base.scale=Vector3.ONE*maxf(.002,size)
		drake.base.position=portal.lerp(site,launch)+Y*(.616*sin(PI*launch)+5.43*leave)+Vector3(2.*sign_x,0.,-3.)*leave
		var need=start+order*OFFSET
		var number=1 if t>need+beat else 0
		var onset=need+number*beat
		var a=t-onset
		var target=d[number].mark if d.has(number) else b.floor_pos
		var face=R.flat(target-drake.base.position)
		if face.length_squared()>.02:drake.base.rotation.y=lerp_angle(drake.base.rotation.y,R.yaw(face),1.-exp(-10.8*b.dt))
		var power=smoothstep(1.16,1.375,a)*(1.-smoothstep(2.059,2.505,a))
		var inhale=smoothstep(.012,1.059,a)*(1.-smoothstep(1.072,1.317,a))
		drake.step(b.game.time+kind*.741,power,1.-launch+leave,inhale,0.)
		b.lunge=maxf(b.lunge,inhale)
		var mouth=drake.muzzle.global_position
		if order==0:d.mouth=mouth
		d["mouth"+str(order)]=mouth
		fx.disc(R.flat(drake.base.position)+Y*.076,1.313*size,Color(E.DARK,.448))
		if a<0. or a>2.531:continue
		var info=d[number] if d.has(number) else plan(b,d.types,target)
		if b.passed(onset+LOCK):b.game.cue("soul",1.03+.252*kind)
		if a<INHALE:
			var hue=Color(tint,.361+inhale*.473)
			fx.glow(mouth,.57+inhale*.687,hue)
			if kind==STORM:
				orb(fx,mouth,a,.18+.581*inhale,.73)
			else:fx.spark(mouth,.08+inhale*.213,tint)
			if b.coaching:
				var crest=drake.joint.Mask.global_position+Y*1.623
				fx.arc(crest,.431,.081,tint,0.,TAU*a/INHALE,19,fx.cam.global_basis.z)
				fx.glyph(crest,.184,tint)
		var volley=info.trace[order]
		match kind:
			FIRE:flame(b,drake,volley,mouth,a,power,target)
			ICE:ice(b,drake,volley,mouth,a,info)
			STORM:bolt(b,drake,volley,mouth,a,info)

static func perch(duo,i):
	return Vector3((-4.387 if i==0 else 4.387) if duo else -3.53,.071,-3.19)

static func plan(b,types,target):
	var duo=types.size()==2
	var flame_site=R.flat(perch(duo,maxi(0,types.find(FIRE))))
	var away=(target-flame_site).normalized()
	if away.length_squared()<.1:away=Vector3.BACK
	var exit_dir=away.cross(Y)
	if duo:
		var best=-INF
		for j in 24:
			var dir=R.direction(TAU*j/24.)
			var candidate=target+dir*STEP
			if candidate.length()>11.649 or candidate.distance_to(R.flat(b.pos))<2.21:continue
			if R.flat(b.pos).distance_to(Geometry3D.get_closest_point_to_segment(R.flat(b.pos),target,candidate))<1.5:continue
			var score=2.1-absf(dir.dot(away))
			if types.has(FIRE):
				var near=Geometry3D.get_closest_point_to_segment(candidate,flame_site,target)
				score+=candidate.distance_to(near)*1.3
			score+=minf(1.6,12.-candidate.length())*.347
			if score>best:
				exit_dir=dir
				best=score
	var axis=Y.cross(exit_dir)
	var across=axis.rotated(Y,.384 if duo else .732)
	var result={mark=target,exit=target+exit_dir*STEP,trace=[{},{}],frost=[],storm=line_through(target,across)}
	for i in [-1,0,1]:
		var center=target+float(i)*LANE_PITCH*exit_dir
		if center.length()>12.38:continue
		result.frost.append(line_through(center,axis))
	return result

static func line_through(center,axis):
	var mid=center-center.dot(axis)*axis
	var extent=sqrt(maxf(.0,12.41*12.41-mid.length_squared()))
	return [mid-axis*extent,mid+axis*extent]

static func flame(b,dragon,d,mouth,a,fire,target):
	var t=b.age
	var fx=b.fx
	var focus=target+Y*.211
	var rise=clampf(a/1.319,0.,1.)
	if a<1.319:
		if b.coaching:
			fx.target(target,1.86,rise,E.WARNING)
			fx.lane(mouth,target,.842,E.FLAME,rise)
		fx.glow(mouth,.36+rise*.847,Color(E.FLAME,.874))
		fx.spark(mouth,.11+rise*.211,E.FLARE)
		return
	if a>=1.319 and a-b.dt<1.319:b.game.cue("thunder",1.487)
	var reach=minf(1.,(a-1.319)*7.7)
	var impact=mouth.lerp(focus,reach)
	var points=[]
	var side=R.flat(focus-mouth).normalized().cross(Y)
	for j in 13:
		var u=j/12.
		var p=mouth.lerp(impact,u)+sin(u*PI)*(.126*side*cos(15.*u-16.4*t)+Y*(.128+.083*sin(21.*u-19.2*t)))
		points.append(p)
		if j%2==0:fx.glow(p,(.623+.82*u)*fire,Color(E.FLAME,.47))
	fx.aura(points,1.23*fire,Color(E.FLAME,.493))
	fx.filament(points,.834*fire,Color("fb573bc8"))
	fx.filament(points,.488*fire,E.FLAME)
	fx.filament(points,.188*fire,E.FLARE)
	fx.glow(mouth,.743*fire,Color(E.FLARE,.72))
	for j in 13:
		var u=fposmod(2.21*t+j*.309,1.)
		var spark=mouth.lerp(impact,u)+(Y*(sin(6.62*j+3.*t)+.58)+side*cos(4.231*j+5.*t))*u*.62
		fx.prop("mote",spark,fire*(.359+u*.684),t+j,PI)
	if reach<1.:return
	if not d.has("lit"):
		fx.eruption(target,1.86,FIRE)
		d.lit=true
	fx.disc(target+Y*.096,1.86,Color(E.FLAME,.527*fire),24)
	fx.arc(target+Y*.17,1.86,.122*fire,E.FLARE,0.,TAU,34)
	for j in 9:
		var p=target+R.direction(j*TAU/9.+t*.91)*(1.173+.37*sin(6.*t+j))
		fx.prop("mote",p+Y*(.301+.23*sin(10.*t+j)),1.221*fire,t+j,PI)
	if fire>.381 and not d.has("spent"):

		var victim=b.hero.position+Y*.69
		var nearest=Geometry3D.get_closest_point_to_segment(victim,mouth,focus)
		if victim.distance_to(nearest)<.882 or (b.floor_pos.distance_to(target)<1.86 and b.hero.position.y<1.23):
			d.spent=true
			b.hero.hit(22.,dragon.base.position,false)


static func ice(b,drake,d,mouth,a,info):
	var fx=b.fx
	var t=a-INHALE
	var rise=smoothstep(-.08,.168,t)*(1.-smoothstep(.774,1.16,t))
	if t>=0. and t<b.dt:b.game.cue("break",.67)
	for lane in info.frost:
		var start=lane[0]
		var finish=lane[1]
		var edge=R.flat(finish-start).normalized().cross(Y)
		var center=Geometry3D.get_closest_point_to_segment(info.mark,start,finish)
		if t<0.:
			if b.coaching:
				fx.lane(start,finish,ICE_WIDTH,E.BLUE,a/INHALE)
				for j in 9:
					var p=start.lerp(finish,(j+.5)/9.)+Y*.123
					fx.glyph(p,.114,E.WHITE)
			else:
				# Rime condenses nearby, without tracing the future lanes.
				for j in 5:
					var chip=center+R.direction(j*2.45)*(.69+.15*j)+Y*(.19+fposmod(a+j*.74,1.))
					fx.spark(chip,.103,E.BLUE)
			continue
		var color=Color(E.BLUE,rise*.91)
		if rise>.045 and fx.enabled:
			var reach=clampf(t/.16,0.,1.)
			var tip=mouth.lerp(center+Y*.19,reach)
			if t>=.16 and t-b.dt<.16:fx.eruption(center,ICE_WIDTH*1.166,4)
			var mid=mouth.lerp(tip,.486)+Y*.31
			fx.filament([mouth,mid,tip],.297*rise,E.BLUE)
			fx.filament([mouth,mid,tip],.104*rise,E.WHITE)
			fx.band(start+Y*.092,finish+Y*.092,ICE_WIDTH*2.,Color(E.BLUE,.527*rise))
			var count=maxi(2,int(start.distance_to(finish)*1.563))
			for j in count:
				var c=start.lerp(finish,(j+.5)/count)+Y*.089
				var h=(.546+.359*sin(j*1.94)+.119*cos(7.*t+j))*rise
				var across=edge.cross(Y)*.241
				var peak=c+Y*h+edge*.125
				fx.tri(c-edge*.334,c+edge*.336,peak,color)
				fx.tri(c+edge*.336,c+across,peak,Color(E.INDIGO,.82*rise))
				fx.tri(c+across,c-edge*.334,peak,Color(E.WHITE,.894*rise))
				if j%3==0:fx.glyph(peak,.102*rise,E.WHITE)
		if t>=.16 and t<.911 and not d.has("spent") and b.hero.position.y<.977:
			if R.flat(b.floor_pos).distance_to(Geometry3D.get_closest_point_to_segment(b.floor_pos,start,finish))<=ICE_WIDTH:
				d.spent=true
				if b.hero.hit(17.,drake.base.position,true,.527,true):b.hero.chill()

# A stable white kernel and three individual ribbons turn around one point.
# Travel continues on the long arcs. Only the corona changes direction.
static func orb(fx,p,t,r,power):
	if r<.012 or not fx.enabled:return
	var small=TrialPrefs.reduced_motion
	var lavender=TINT[STORM]
	fx.glow(p,r*2.43,Color(E.INDIGO,.527*power))
	fx.glow(p,r*1.32,Color(lavender,.809*power))
	fx.spark(p,r*.308,E.WHITE)
	var turn=t*(1.93 if small else 5.1)
	var camera=fx.cam.global_basis
	for i in (2 if small else 3):
		var angle=i*TAU/3.+turn*.431
		var axis=camera.x*cos(angle)+camera.y*sin(angle)
		var alt=camera.y*cos(angle)-camera.x*sin(angle)
		var y=alt*cos(.8+1.999*i)+camera.z*sin(.8+1.999*i)
		var arc=[]
		for j in 23:
			var u=j/22.
			var phi=turn*1.613+TAU*(.784*u+i*.291)
			var radius=r*(.911+.078*cos(j*2.13+turn*2.)+.074*sin(j*13.29))
			var q=p+(axis*cos(phi)+y*sin(phi))*radius+alt*(r*.084*sin(j*4.18+turn))
			arc.append(q)
		var hue=lavender if i==0 else E.BLUE if i==1 else E.INDIGO
		fx.aura(arc,.191*r,Color(hue,.673*power),.58)
		fx.filament(arc,.084*r,Color(hue,power))
		fx.filament(arc,.039*r,Color(E.WHITE,power))
		fx.glyph(arc[0],r*.123,hue)
		if not small:
			var tip=p+(arc[6]-p)*1.54
			fx.bolt(arc[6],tip,hue,.047*r,i*.88,false)

static func bolt(b,drake,d,mouth,a,info):
	var fx=b.fx
	var t=a-INHALE
	var start=info.storm[0]
	var finish=info.storm[1]
	var rise=clampf(a/INHALE,0.,1.)
	var current=smoothstep(.0,.111,t)*(1.-smoothstep(.419,.81,t))
	var col=TINT[STORM]
	if b.coaching and t<=.139:fx.lane(start,finish,CHANNEL,col,rise)
	for pt in info.storm:
		var cap=pt+Y*1.026
		if t>.807:continue
		fx.line(pt,cap,.176,E.INDIGO)
		if b.coaching:fx.arc(pt+Y*.116,.598,.084,col,0.,TAU*rise,21)
		orb(fx,cap,a+pt.x*.214,(.533+.341*current)*rise,1.-smoothstep(.537,.799,t))
		if t>0. and current>0.01:
			fx.bolt(mouth,cap.lerp(mouth,1.-minf(1.,t*7.47)),col,.111*current,8.5+pt.x,false)
		elif b.coaching and t<0.:
			var bead=mouth.lerp(cap,fposmod(a*1.94,1.))
			fx.glyph(bead,.18,col)
	if t>=.138 and t-b.dt<.138:
		b.game.cue("thunder",1.198)
		for pt in info.storm:fx.eruption(pt,.83,2)
	if t<.138 or t>.789:return
	var v=(finish-start).normalized().cross(Y)
	var path=[]
	for j in 39:
		var h=sin(j*4.61)*cos(j*11.6)*.483
		var p=start.lerp(finish,j/38.)+Y*(.711+h)+v*(.233*sin(j*4.135+floor(t*9.)))
		path.append(p)
		if j%3==1:fx.line(p,R.flat(p)+v*.237,.066*current,col)
	fx.aura(path,.787*current,Color(E.INDIGO,.751))
	fx.filament(path,.271*current,col)
	fx.filament(path,.148*current,E.WHITE)
	if not TrialPrefs.reduced_motion and fx.enabled:
		for j in 2:
			var u=fposmod(.5*j+(t-.138)*1.89,1.)
			orb(fx,path[roundi(u*38.)],a+j,.556*current,.894)
	fx.band(start+Y*.081,finish+Y*.081,CHANNEL*2.,Color(col,.326*current))
	if t<.574 and not d.has("spent") and b.hero.position.y<1.045:
		if b.floor_pos.distance_to(Geometry3D.get_closest_point_to_segment(b.floor_pos,start,finish))<=CHANNEL:
			d.spent=true
			b.hero.hit(23.,drake.base.position,true,1.,true)
