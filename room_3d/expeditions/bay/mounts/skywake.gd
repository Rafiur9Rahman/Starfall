extends RefCounted
## Airborne strokes and a charged breach leave wakes at the point where
## they displaced water. Only the slipstream follows a moving animal.
const UP=Vector3.UP
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const SALT=Color("ecfffc")
const POOL=Color("49e5ec")
const IRIS=Color("ac8dff")
const SUN=Color("ffdd95")
var vent=Vector3.ZERO
var rising=10.
var moon=Vector3.ZERO
var axis=Vector3.BACK
var lunar=10.
var sail=0.
func reset():
	rising=10.
	lunar=10.
	sail=.0
func breach(h):
	vent=R.flat(h.position)
	rising=.0
func lunar_launch(h):
	moon=h.position-UP*.15
	axis=h.motion.heading_dir
	lunar=.0
func tick(h,dt):
	var m=h.motion
	var fx=h.g.fx
	var p=R.flat(h.position)+UP*.13
	var t=h.g.time
	if m.state==m.State.DIVE and m.charge>.01:
		# Two converging spirals of bubbles turn gold when the current
		# is strong enough to throw the rider up.
		var tint=SUN if m.breach_ready else POOL
		for j in 2:
			var a=t*5.+j*PI
			var r=1.69-.61*m.charge
			fx.arc(p,r,.068,Color(tint,m.charge*.85),a,2.37,21)
			fx.spark(p+R.direction(a)*r,.119*m.charge,SALT)
		for j in 16:
			var f=fposmod(j*.753+t*2.,1.)
			var q=p+R.direction(j*2.4+t*.8)*(1.33-.55*f)+UP*.57*f*f
			fx.glyph(q,.09*(1.-f)*m.charge,tint)
	if rising<.78:
		rising+=dt
		# A broken cone of spray. Gravity bends individual strands back
		# toward the bay after the leading edge climbs past the saddle.
		for j in 13:
			var d=R.direction(j*TAU/13.)
			var hor=UP.cross(d)
			var u=clampf((rising-.034*(j%4))/.624,.0,1.)
			if u<=.0 or u>=1.:continue
			var last=vent+d*.44
			var last_width=hor*.04
			var high=(1.57+.93*cos(2.8*j))*(.83 if h.id==0 else 1.)
			for k in 7:
				var s=float(k+1)/7.
				var a=s*u
				var q=vent+d*(.44+1.93*a)+hor*.26*sin(a*PI)+UP*(.08+high*4.*a*(1.-a))
				var width=hor*(.045+.136*sin(PI*s))*(1.-u)
				fx.quad(last-last_width,last+last_width,q+width,q-width,Color(POOL,.46*(1.-u)))
				fx.line(last+last_width,q+width,.064*(1.-u),Color(SALT,.76*(1.-u)))
				last=q
				last_width=width
			fx.glyph(last+UP*.168,.135*(1.-u),SALT)
			if j%3==0:fx.spark(last+d*.11,.113*(1.-u),SUN)
	if lunar<.86:
		lunar+=dt
		var f=clampf(lunar/.86,.0,1.)
		var r=1.49+1.61*(1.-pow(1.-f,3.))
		var side=UP.cross(axis)
		var strength=1.-smoothstep(.23,1.,f)
		# A crescent, seen tilted against the dark water, fans into
		# several smaller silver diadems after the ray has left it.
		var at=moon-UP*(.59*f)
		var edge=at
		var prev=at
		for i in 33:
			var a=(float(i)/32.-.5)*PI*1.09
			var section=side*sin(a)-axis*.47*cos(a)-UP*.39*cos(a)
			var point=at+section*r
			var inner=point+(axis*.44+UP*.12)*sin(i*PI/32.)*strength
			if i:
				fx.quad(edge,point,inner,prev,Color(IRIS,.7*strength))
				fx.line(edge,point,.083*strength,Color(SALT,strength))
			if i%4==0:fx.spark(point+UP*f*(.61+.47*sin(i)),.169*strength,SUN if i%8==0 else SALT)
			prev=inner
			edge=point
		for sign_ in [-1.,1.]:
			fx.arc(at+axis*.23,r*.41,.063*strength,Color(POOL,strength),.88+sign_*PI*.5-f,2.4,26,(UP-axis*.31).normalized())
	if h.id==1 and m.double:
		for sign_ in [-1.,1.]:
			var side=UP.cross(m.heading_dir)*sign_
			for j in 8:
				var s=fposmod(t*1.49+j*.125,1.)
				var q=h.position+side*(1.58+s*.96)-m.heading_dir*s*2.41-UP*.59*s
				fx.glyph(q,(1.-s)*.112,IRIS if j%2==0 else SALT)
	sail=move_toward(sail,m.wing_mix,dt*4.4)
	if h.id!=2 or sail<.001:return
	# The air peels back along the wing paths, stronger in a bank.
	var wind=.13+.44*m.pace+.42*m.surge
	for sign_ in [-1.,1.]:
		var s=sign_*UP.cross(m.heading_dir)
		for j in 6:
			var f=fposmod(j*.2917+t*1.46,1.)
			var q=h.position+s*(2.88+j*.31)-m.heading_dir*(f*4.2-1.2)+UP*(.65*cos(j*2.1)-.29*f)
			var a=sin(f*PI)*sail*wind
			fx.line(q,q-m.heading_dir*a*.95,.025*a,Color(SALT,.61*a))
