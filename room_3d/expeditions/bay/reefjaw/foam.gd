extends RefCounted
## Ribbons are submitted to the Workshop's transient mesh. No emitters or
## per-frame nodes. Warm marks warn, turquoises show displaced water.
const ALERT=Color("ff684f")
const GOLD=Color("ffe291")
const FOAM=Color("ccfffa")
const GLINT=Color("56fff0")
const AQUA=Color("13cddc")
const DEEP=Color("085482")
const WHITE=Color("fffdeb")
const UP=Vector3.UP
const SHEET=Vector3.UP*.08
const FLANKS=[-1.,1.]

static func _ray(a:float)->Vector3:
	return Vector3(sin(a),0,cos(a))

static func lane(b,start:Vector3,end:Vector3,d:Vector3,width:float,offset:float,u:float,locked:bool):
	if not b.coaching:
		# Water piles up ahead of the head, then peels down its flanks.
		if not b.immune:bow(b,b.pos,d,.4+.5*u)
		if locked:jaw_light(b,d,u)
		return
	var a=start+d*.861
	var z=end+d*offset
	var c=ALERT if locked else GOLD
	b.fx.lane(a,z,width,c,u)
	b.fx.arc(a+SHEET,width,.062,c,b.heading+PI*.5,PI,16)
	b.fx.arc(z+SHEET,width,.062,c,b.heading-PI*.5,PI,16)
	var side=d.cross(UP)
	for i in 4:
		var p=a.lerp(z,fposmod(1.839*u+.25*i,1.))+SHEET
		for s in FLANKS:
			b.fx.band(p-side*s*width*.38-d*.319,p,.094,Color(WHITE,.762 if locked else .425))
	if locked:
		var p=b.pos+UP*1.1+d*1.72
		b.fx.glow(p,.62,Color(ALERT,.192+.293*u))
		b.fx.spark(p,.16*u,GOLD)

static func bow(b,p:Vector3,d:Vector3,u:float):
	var side=d.cross(UP)
	for s in FLANKS:
		for j in 2:
			var q=p+SHEET+d*(1.89-.461*j)
			for i in 8:
				var f=(i+1)*.125
				var n=p+SHEET+d*(1.89-.461*j-3.88*f)+side*s*(1.85+.19*j)*sqrt(f)
				n.y+=.551*(1.-f)*sin(f*PI)
				b.fx.line(q,n,.176*(1.-f*.866)*u,FOAM if j==0 else AQUA)
				b.fx.tri(q,n,n-UP*n.y,Color(AQUA,.51))
				q=n

static func jaw_light(b,d:Vector3,q:float):
	if not b.fx.enabled:return
	var nose:Vector3=b.pos+d*1.69+UP*maxf(.31,b.lift+.78)
	for s in FLANKS:
		var tooth=nose+d.cross(UP)*(.48*s)
		b.fx.glow(tooth,.41+.27*q,Color(ALERT,.2+.47*q))
		b.fx.spark(tooth,.067+.084*q,GOLD)

static func snap_line(b,origin:Vector3,end:Vector3,u:float,locked:bool):
	if not b.coaching:
		jaw_light(b,b.dir,u)
		return
	var nearest:Vector3=origin.lerp(end,.68)
	var d:Vector3=(end-origin).normalized()
	var side=d.cross(UP)
	for s in FLANKS:
		var fin=end+d*.324+side*s*(1.243-.23*u)
		b.fx.band(nearest+SHEET-d*.413,fin+SHEET,.105,ALERT if locked else GOLD)
		b.fx.band(fin+SHEET,fin+SHEET+d*.476-side*s*.425,.094,WHITE)

static func fangs(b,p:Vector3,d:Vector3,u:float):
	var side=d.cross(UP)
	for j in 7:
		var x=(j-3)*.322
		var clench=sin(u*PI)
		for s in FLANKS:
			var at=p+UP*(.8+s*(.94-.67*u))+side*x+d*(.389-.355*x*x)
			var tip=at-UP*s*(.47-.12*x*x)*clench+d*.129
			b.fx.tri(at-side*.149,at+side*.149,tip,Color(FOAM,.78*clench))
			b.fx.tri(at-side*.121,at+side*.029,tip,Color(WHITE,.91*clench))
	for s in FLANKS:
		var last=p+UP*.789-d*.811
		for j in 10:
			var f=(j+1)*.1
			var amp=sin(PI*f)
			var q=p+UP*(.834+s*(.92-1.37*u)*amp)+side*(f-.5)*2.35+d*(.583*amp-.092)
			if j>0:
				b.fx.line(last,q,amp*.207*sin(PI*u),Color(ALERT,.63))
				b.fx.line(last+UP*.038,q+UP*.038,amp*.102*sin(PI*u),WHITE)
			last=q

static func splash(b,p:Vector3,u:float,r:float):
	var fade=1.-u
	if not b.fx.enabled:return
	b.fx.arc(p+SHEET,r*sqrt(u),.241*fade,Color(FOAM,fade),.0,TAU,28)
	for j in 14:
		var d=_ray(j*TAU/14.+.09*sin(j*68.))
		var h=r*(.217+.35*(.5+.5*sin(33.*j)))
		var a=p+d*r*(.266+.411*u)+SHEET
		var tip=p+d*r*(.341+.816*u)+UP*(h*4.*u*fade+.073)
		var side=d.cross(UP)*(.147*fade)
		b.fx.tri(a-side,a+side,tip,Color(AQUA,.77*fade))
		b.fx.line(a.lerp(tip,.54),tip,.113*fade,FOAM)
		b.fx.line(tip+d*.113,tip+d*(.124+.109*fade)+UP*.179*fade,.087*fade,GOLD if j%5==0 else WHITE)

static func vortex(b,p:Vector3,u:float,r:float,locked:bool):
	if b.coaching:
		b.fx.disc(p+UP*.043,r*1.01,Color(DEEP,.336))
		if locked:b.fx.target(p,r,u,ALERT)
		else:
			b.fx.arc(p+SHEET,r,.043,Color(GLINT,.755),b.clock*3.11,PI,23)
			b.fx.arc(p+SHEET,r,.043,Color(GLINT,.755),b.clock*3.11+PI+.34,PI-.89,23)
	else:b.fx.glow(p+UP*.067,r,Color(DEEP,.88),true)
	# Concentric banks spiral into an inky hollow before the breach.
	var spin=b.clock*2.57
	for j in 3:
		var a=TAU*j/3.+spin
		var point=p+SHEET+_ray(a)*.13
		var tail=point+UP*.08
		for i in 17:
			var k=(i+1)/17.
			var next_angle=a+k*2.16
			var head=p+SHEET+_ray(next_angle)*(.13+k*(r-.24))
			var lip=head+_ray(next_angle+1.58)*(.07+.26*k)+UP*.18*sin(PI*k)
			b.fx.quad(point,tail,lip,head,Color(DEEP,.69))
			b.fx.line(tail,lip,.069,Color(FOAM,.81))
			tail=lip
			point=head
	var angle=b.clock*3.441
	for j in 4:
		var a=angle+PI*.5*j
		var last=p+_ray(a)*.24+SHEET
		for i in 9:
			var f=(i+1)/9.
			var point=p+_ray(a+f*1.83)*(.24+f*(r-.24))+SHEET
			point.y+=.111*sin(PI*f)
			b.fx.line(last,point,.14*sin(PI*f)+.021,Color(GOLD if locked else AQUA,.727))
			if i>4 and i<8:b.fx.line(last+UP*.047,point+UP*.047,.057,WHITE)
			last=point
	if not locked:
		# Only the dorsal fin breaches the surface during pursuit.
		var tip=p-b.dir*.638+UP*.794
		var side=b.dir.cross(UP)*.148
		for s in FLANKS:
			b.fx.tri(p-side*s-b.dir*.662,p+b.dir*.353,tip,ALERT)
			b.fx.line(p+b.dir*.353,tip,.048,GOLD)
		bow(b,p,b.dir,.56)

static func wake(b,p:Vector3,r:float,t:float):
	b.fx.rolling_wave(p,r,t,0)
	if not b.fx.enabled:return
	for i in 13:
		var a=TAU*i/13.+.053*sin(t*4.+i)
		var length=.243+.1*sin(t*7.52+i)
		b.fx.arc(p+SHEET,r-.97-.15*sin(t*7.69+i),.057,Color(GLINT,.572),a,length,6)
