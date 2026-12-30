extends RefCounted
## Wake samples stay at the place where the companion pushed the water.
## No frame-time mesh allocation or independent particle timers.
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const UP=Vector3.UP
const WHITE=Color("e8fff8")
const MINT=Color("89f5ec")
const HISTORY=24
var fx
var points=[]
var sprays=[]
var pulses=[]
var frame=0
var clock=0.
func reset():
	points.clear()
	sprays.clear()
	pulses.clear()
	frame=0
func break_at(point:Vector3,size:float):
	if not fx.enabled:return
	if sprays.size()>=6:sprays.pop_front()
	sprays.append({at=R.flat(point)+UP*.053,size=size,t=.0})
func radius_at(limit:float,elapsed:float)->float:
	return lerpf(.43,limit,1.-pow(1.-clampf(elapsed/.64,.0,1.),2.))
func wave(at:Vector3,capacity:float,colour:Color):
	if not fx.enabled:return
	pulses.append({at=R.flat(at)+UP*.086,t=.0,r=capacity,c=colour})
func _scatter(p:Vector3,size:float,life:float):
	var tail=1.-life
	for n in 28:
		var d=R.direction(2.39996*n)
		var v=clampf((life-.045*cos(71.*n))/(.53+.27*sin(n*13.)),.0,1.)
		if v<=.0 or v>=1.:continue
		var head=p+(d*(.56+v*(1.31+.58*sin(n*17.)))+UP*(.92+.47*cos(8.*n))*sin(v*PI))*size
		var tip=(d+UP*(1.-2.*v)*2.4).normalized()
		fx.line(head,head-tip*size*(.06+.18*(1.-v)),.078*size*(1.-v),Color(MINT,tail))
		fx.glyph(head,.072*size*tail,WHITE)
	for n in 12:
		var f=clampf(life*1.83,.0,1.)
		var d=R.direction(TAU*n/12.)
		var half=UP.cross(d)*.22*tail*size
		var heel=p+d*(.47+.59*f)*size
		var top=heel+(d*.36+UP*(.37+.3*sin(n*8.3))*sin(f*PI))*size
		if f<1.:
			fx.tri(heel-half,heel+half,top,Color(Color("41ccdc"),.7*tail))
			fx.line(top-.36*half,top+.36*half,.052*tail,WHITE)
		fx.arc(p,size*(.71+2.07*life+.1*cos(n*6.9)),tail*.112,Color(MINT,.67*tail),n*PI/6.,.42,6)
func _wake(h):
	var motion=h.motion
	var here=R.flat(h.position)+UP*.059
	var drive=clampf(motion.pace+.27*motion.surge,.0,1.)
	var contact=1.-smoothstep(.15,.75,absf(h.position.y))
	var front=motion.heading_dir
	var across=UP.cross(front)
	var width=[.46,1.26,.62][h.id]
	var beat=motion.phase
	frame+=1
	if frame%2==0:
		points.push_front([here-front*.53,across,drive*contact,width])
		if points.size()>HISTORY:points.pop_back()
	for side in [-1.,1.]:
		var prev=here-front*.53+side*across*width
		var prev_o=across*.22*drive*contact
		var last=drive*contact
		for n in points.size():
			var t=(n+1.)/HISTORY
			var origin=points[n]
			var surf=origin[2]*(1.-t)
			var s=.5+.26*sin(t*22.-clock*5.+side)+.21*sin(t*48.+clock*4.)
			var at=origin[0]+origin[1]*side*(origin[3]+1.67*t+.15*s)
			var edge=origin[1]*(.23+.24*s)*surf
			if last>.014 and surf>.014:
				fx.quad(prev-prev_o,prev+prev_o,at+edge,at-edge,Color(MINT,.26*surf))
				fx.line(prev,at,(.051+.109*s)*surf,Color(WHITE,surf*s))
				fx.glyph(at+origin[1]*(s-.54)*.93,.084*surf,Color(WHITE,.8*surf))
			last=surf
			prev=at
			prev_o=edge
		if contact>.01:
			var start=here+front*1.14
			for j in 10:
				var u=(j+1.)/10.
				var point=here+front*(1.14-u*1.88)+across*side*(.21+(width+.19)*sqrt(u))
				var fade=(.23+.59*drive)*contact*(1.-.61*u)
				fx.line(start,point,.12,Color(MINT,fade*.62))
				fx.line(start+UP*.029,point+UP*.029,.062,Color(WHITE,fade))
				start=point
			for n in 9:
				var s=fposmod(n/9.+clock*2.47,1.)
				var point=here+front*(.91-1.64*s)+side*across*(width+.06+.69*s)
				point.y+=drive*sin(PI*s)*(.29+.15*cos(19.*n))
				fx.glyph(point,.068*contact*drive,WHITE)
		if h.position.y>.14:
			for n in 4:
				var v=fposmod(clock*1.24+n*.25,1.)
				var at=h.position+across*width*side-front*(.57+.53*v)-UP*(.12+.96*v*v)
				if at.y>.0:fx.line(at,at-UP*.119,.039,Color(WHITE,.71*(1.-v)))
		elif h.position.y<-.32:
			for n in 11:
				var v=fposmod(clock*.94+n/11.,1.)
				var at=here+across*side*(.45+.39*sin(n*23.)+.45*v)-front*(v*2.54-.95)
				fx.arc(at,.033+.13*v,.029,Color(MINT,.79*(1.-v)),0.,TAU,9)
	if motion.intangible:
		for n in 3:
			fx.arc(here,.95+.052*sin(clock*4.),.05,Color(h.tint,.86),motion.heading+TAU*n/3.,1.7,16)
		fx.tri(here+front*1.48,here+front*1.07+across*.21,here+front*1.07-across*.21,h.tint)
func tick(dt,t,h):
	if not fx.enabled:return
	clock=t
	_wake(h)
	for j in range(sprays.size()-1,-1,-1):
		var hit=sprays[j]
		hit.t+=dt
		if hit.t>=1.:sprays.remove_at(j)
		else:_scatter(hit.at,hit.size,hit.t)
	for j in range(pulses.size()-1,-1,-1):
		var p=pulses[j]
		p.t+=dt/.64
		if p.t>=1.:
			pulses.remove_at(j)
			continue
		var radius=radius_at(p.r,p.t*.64)
		fx.arc(p.at,radius,.469*(1.-p.t),Color(p.c,.67*(1.-p.t)),0.,TAU,80)
		fx.arc(p.at,radius-.28,.079,Color(WHITE,.96*(1.-p.t)),0.,TAU,80)
		for n in 27:
			var p2=p.at+R.direction(TAU*n/27.)*radius+UP*(.36+.32*cos(n*1.7))*sin(p.t*PI)
			fx.glyph(p2,.129*(1.-p.t),p.c)
