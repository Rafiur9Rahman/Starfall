extends RefCounted
## Reefjaw commits to a point, then breaches along a fixed arc. The
## swept jaws check height and depth as well as distance on the water.
const Foam=preload("res://room_3d/expeditions/bay/reefjaw/foam.gd")
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const UP=Vector3.UP
const LOCK=1.43
const LEAP=2.52
const LAND=4.06
const DAMAGE=34
const MISSED=1.84
const REACH=1.78
const CREAM=Color("fff4c6")
const HOT=Color("ff654b")
const MINT=Color("7cffff")
const SEA=Color("27d9f1")
static func slope(age:float)->float:
	# Open jaws lead the rise, pitch over the apex, enter nose first.
	var t=clampf((age-LEAP)/(LAND-LEAP),.0,1.)
	return -1.05*smoothstep(LOCK+.19,LEAP,age)+1.94*smoothstep(.16,.808,t)-.89*smoothstep(LAND-.09,LAND+.35,age)+.42*(smoothstep(.0,.33,age)-smoothstep(.42,.91,age))
static func warning(b,at:Vector3,t:float,ceiling:float):
	if not b.fx.enabled:return
	var fixed=t>=LOCK
	var countdown=clampf((t-LOCK)/(LEAP-LOCK),.0,1.)
	if not b.coaching:
		if fixed:
			# Spray jets from the launch point as the submerged jaws rise.
			var lip:Vector3=b.data.start+UP*.1
			b.fx.glow(lip,2.58,Color(Foam.AQUA,.713),true)
			for i in 11:
				var age=fposmod(2.7*t+.39*i,1.)
				var n=R.direction(i*2.4)
				var q=lip+n*(.28+1.48*age)+UP*sin(age*PI)*(.45+countdown*1.63)
				var base=lip+n*(.13+1.35*age)
				b.fx.line(base,q,.105*(1.-age),Color(SEA,.57))
				b.fx.line(q-n*.126-UP*.176,q,.056+.088*(1.-age),MINT if i%3 else CREAM)
		return
	var c=HOT if fixed else Foam.GOLD
	var ring=at+UP*.104
	var radius=2.28 if fixed else 2.28+.96*(1.-smoothstep(.46,LOCK,t))
	var spin=.0 if fixed else t*4.
	# The same marker is visible on the sea and at the crossing height.
	for n in 6:
		var a=n*TAU/6.+spin
		var normal=R.direction(a)
		var arm=normal.cross(UP)
		b.fx.arc(ring,radius,.126,Color(c,.92),a+.09,.854,13)
		var p=ring+normal*radius
		var w=.217 if fixed else .164
		b.fx.tri(p-arm*w,p+arm*w,p-normal*.46+UP*.19,c)
		var rise=fposmod(.53*n+1.64*t,1.)
		var top=ring+normal*1.85+UP*(.39+rise*(ceiling-.25))
		if ceiling>2.5:
			b.fx.line(top-UP*.428,top,.051,Color(c,.55*sin(PI*rise)))
			if n%2==1:b.fx.glyph(top,.092*sin(PI*rise),CREAM)
	if fixed:
		b.fx.arc(ring,radius*(1.-countdown),.084,CREAM)
		b.fx.disc(ring,2.13,Color(HOT,.073+.094*countdown))
	if ceiling>2.35:
		for j in 4:
			var a=TAU*j/4.+spin*.51
			var p=ring+UP*(ceiling-.64)
			b.fx.arc(p,1.94,.074,Color(c,.91),a,.981,18)
			var arrow=p+R.direction(a+.49)*1.94
			var tip=arrow+UP*.34
			var right=R.direction(a+.49).cross(UP)*.17
			b.fx.line(arrow-right,tip,.054,CREAM)
			b.fx.line(arrow+right,tip,.054,CREAM)
static func pursuit(b,t):
	var d=b.data
	var point=b.clamp_at(b.player+b.velocity*.24)
	b.face(point,4.51)
	# Approach from behind the crest, without snapping over long distances.
	if t<.59:
		b.lift=-3.34*smoothstep(.02,.55,t)
		b.immune=b.lift<-.76
		if t>.14:Foam.splash(b,b.pos,(t-.14)/.53,1.53)
	else:b.lift=-3.34
	if t>.35:
		b.glide(point-b.dir*2.64,lerpf(8.6,32.,smoothstep(.35,1.,t)))
		var x=b.pos
		for i in 6:
			var f=fposmod(.286*i+t*2.1,1.)
			var q=x+R.direction(1.9*i)*(.34+f)-b.dir*1.64*f+UP*.09
			b.fx.arc(q,.04+.162*f,.034,Color(MINT,.72*(1.-f)),.0,TAU,9)
	if t>=.46:warning(b,point,t,maxf(1.1,b.height))
	if b.cross(.42):b.sound("tell")
	if t>=.51:b.tip="Watch the gold ring. It follows you."
static func commit(b):
	var d=b.data
	var goal:Vector3=b.clamp_at(b.player+b.velocity*.24)
	var forward=goal-b.pos
	if forward.length()<.24:forward=b.dir
	forward=forward.normalized()
	b.heading=atan2(forward.x,forward.z)
	d.mark=goal
	d.dive=b.pos
	d.start=b.clamp_at(goal-forward*2.22)
	d.end=b.clamp_at(goal+forward*3.47)
	d.peak=clampf(maxf(b.height-.15,4.52),4.52,8.54)
	d.aim_alt=maxf(b.height,1.1)
	d.connected=false
	d.last=null
	b.tip="Red ring locked! Bank away or dive."
	b.game.cue("skyjaw",.99)
	b.game.pad.vibration(.14,.108)
static func tick(b):
	var t:float=b.age
	if t<LOCK:
		pursuit(b,t)
		return
	if b.cross(LOCK):commit(b)
	var d=b.data
	if t<LEAP:
		b.pos=d.dive.lerp(d.start,smoothstep(LOCK,LEAP-.1,t))
		b.lift=-3.34+3.54*smoothstep(LEAP-.248,LEAP,t)
		b.immune=b.lift<-.76
		warning(b,d.mark,t,d.aim_alt)
		return
	if b.cross(LEAP):
		b.sound("splash")
		b.fx.puff(d.start+UP*.28,MINT,1.6)
		b.tip="Clear its path. Watch the landing!"
	if t<LEAP+.64:Foam.splash(b,d.start,(t-LEAP)/.64,3.43)
	if t<LAND:
		var u=(t-LEAP)/(LAND-LEAP)
		b.pos=d.start.lerp(d.end,u)
		b.lift=lerpf(.2,.0,u)+4.*d.peak*u*(1.-u)
		var dir:Vector3=b.dir*cos(slope(t))-UP*sin(slope(t))
		var jaw:Vector3=b.pos+UP*(b.lift+.65)+dir*1.43
		if d.last==null:d.last=jaw
		var mark:Vector3=b.hero.position+UP*.58
		var last:Vector3=d.last
		var point=Geometry3D.get_closest_point_to_segment(mark,last,jaw)
		# Contact at the mouth, not an invisible cylinder below the body.
		if not b.contacts.has("skyjaw") and point.distance_to(mark)<REACH:
			d.connected=b.hit("skyjaw",b.pos,DAMAGE)
			if d.connected:
				b.sound("snap")
				b.fx.puff(point,HOT,1.14)
		d.last=jaw
		if b.coaching:b.fx.arc(d.end+UP*.095,1.94,.074,Color(CREAM,.48+.32*u))
		if b.fx.enabled:
			for n in 16:
				var age=fposmod(t*1.59+n*.236,1.)
				var start=b.pos+UP*b.lift-dir*(1.54+1.91*age)+R.direction(2.16*n)*(.75+.4*age)
				start.y-=age*age*2.
				if start.y>.11:
					b.fx.line(start,start-(dir+UP*age)*.23,.063*(1.-age),MINT)
					if n%3==1:b.fx.glyph(start,.095*(1.-age),CREAM)
		return
	b.pos=d.end
	if b.cross(LAND):
		b.sound("thump")
		b.fx.puff(b.pos+UP*.09,Foam.FOAM,2.11)
	var since=t-LAND
	Foam.splash(b,b.pos,minf(1.,since/.65),3.86)
	b.lift=-.39*sin(PI*clampf(since/.43,.0,1.))
	if since>=.41 and not d.connected:
		b.stun(MISSED,"It missed. Hit the exposed crest!")
