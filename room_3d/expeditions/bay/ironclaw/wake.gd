extends RefCounted
## Tells and impacts go into the Workshop's shared world-space batch. Rust
## and ivory mark active attacks. Precise sectors are restricted to drills.
const Y := Vector3.UP
const BASE := Y*.074
const HEAT := Color("ff7042")
const HOT := Color("ffce58")
const WHITE := Color("fff2cc")
const FOAM := Color("affbff")
const SAFE := Color("51ffcf")
const REEF := Color("1391ba")
const RED := Color("df373f")
const Score := preload("res://room_3d/expeditions/bay/ironclaw/score.gd")
const SIDES := [-1.,1.]
const RIM=preload("res://room_3d/expeditions/bay/roster.gd").RADIUS+.6

static func _rad(a: float) -> Vector3:
	return Vector3(sin(a),0.,cos(a))

static func _fan(fx, p: Vector3, angle: float, half: float, radius: float, start: float, tint: Color) -> void:
	var prev := _rad(angle-half)
	var turn := Basis(Y,half*2./24.)
	for j in 24:
		var d := turn*prev
		fx.quad(p+prev*start, p+prev*radius, p+d*radius, p+d*start,tint)
		prev = d

static func _chevron(fx,p: Vector3,forward: Vector3, size: float, colour: Color) -> void:
	var right := Y.cross(forward)
	for side in SIDES:
		fx.band(p+forward*size*.32,p-forward*size*.36+right*size*side,size*.302,colour)

# Hot sparks shed by the two knuckles. Never project the swing on the sea.
static func knuckles(b,charge:float):
	if not b.fx.enabled:return
	var power=clampf(charge,0.,1.)
	for side in SIDES:
		var hand:Vector3=b.pos+b.dir*1.561+Y*(1.41+b.lift)+Y.cross(b.dir)*side
		b.fx.glow(hand,1.04,Color(HEAT,.23+.47*power))
		for n in 5:
			var age=fposmod(b.clock*1.7+n*.37,1.)
			var trail=_rad(b.heading+side*(n-1.5))*(.13+.64*age)
			var ember=hand+trail+Y*(.62*age*power)
			b.fx.line(ember,ember+trail*.23+Y*.14,.086*(1.-age),HOT if n%2 else WHITE)

static func vise(b, start: Vector3, end: Vector3, at: float, fraction: float, width: float) -> void:
	if not b.coaching:
		knuckles(b,fraction)
		return
	var mid: Vector3 = end+b.dir*at+BASE
	var ortho: Vector3 = Y.cross(b.dir)
	var time := clampf(fraction,0.,1.)
	b.fx.lane(start,end+b.dir*(at+1.03),width,HEAT,time)
	for side in SIDES:
		var v: Vector3 = ortho*side
		var corner: Vector3 = mid+v*width
		b.fx.arc(corner,.48,.088,HOT,b.heading-.64-PI*.5*side,1.28,11)
		_chevron(b.fx,mid+v*(1.276-time*.91)+Y*.01,-v,.427,WHITE)
	if time>.61:
		b.fx.arc(mid, .98-.49*time,.036,WHITE,0.,TAU,20)

static func close(b, centre: Vector3, t: float) -> void:
	var power := maxf(0.,1.-t/.38)
	var perp: Vector3 = Y.cross(b.dir)
	b.fx.glow(centre,.864*power,Color(HOT,.629*power))
	for s in SIDES:
		var d: Vector3 = perp*s
		for j in 2:
			var angle: float = b.heading+PI*.5*s-1.1+.11*j
			var p: Vector3 = centre+d*(.18+t*.62)+Y*(.08+.143*j)
			b.fx.arc(p,.45+1.49*t,(.067+.031*j)*power,Color(HOT if j==0 else WHITE,power),angle,2.2,13)

static func warn(b, radius: float, half: float, t: float) -> void:
	var p: Vector3 = b.pos+BASE
	var frac := clampf(t,0.,1.)
	if not b.coaching:
		knuckles(b,frac)
		return
	_fan(b.fx,p,b.heading,half,radius,.35,Color(RED,.117+.278*frac))
	for side in SIDES:
		var d := _rad(b.heading+side*half)
		b.fx.band(p+.35*d,p+radius*d,.069,HEAT)
	b.fx.arc(p,radius,.087,HEAT,b.heading-half,2.*half,31)
	b.fx.arc(p,maxf(.08,frac*radius),.048,WHITE,b.heading-half,2.*half,31)

static func brace(b,t: float) -> void:
	var p: Vector3 = b.pos+BASE
	var pulse := .5+.5*sin(t*3.*TAU)
	var rear: float = b.heading+PI
	var r := Score.CORNER
	var a := Score.OPEN_ARC
	var fx = b.fx
	if b.coaching:
		_fan(fx,p,rear,a,r,.91,Color(SAFE,.184+.056*pulse))
		fx.arc(p,r,.099,SAFE,rear-a,2.*a,27)
		fx.arc(p,r-.157,.045,WHITE,rear-a,2.*a,27)
		for side in SIDES:
			var d := _rad(rear+side*a)
			fx.band(p+d,p+d*r,.059,SAFE)
			var arch := p + _rad(rear+.36*side)*(3.38-.35*t)
			_chevron(fx,arch,b.dir,.296,WHITE)
	var spot: Vector3 = p-b.dir*1.405+Y*(1.37+.084*pulse)
	fx.spark(spot,.12+.033*pulse,SAFE)
	# Two tall arcs follow the twin plated knuckles. Leave the eyes clear.
	for side in SIDES:
		var hand: Vector3 = b.pos+b.dir*1.561+Y*1.38+Y.cross(b.dir)*side
		var from := -PI*.5 if side>0. else PI*.5
		fx.arc(hand,.68,.062,Color(HOT,.72),from,PI,19,b.dir)

static func shear(b,radius: float,half: float,t: float,burst: bool) -> void:
	var fade := maxf(0.,1.-t/.346)
	var p: Vector3 = b.pos+BASE
	var rise := Y*(.84 if burst else .929)
	var first := _rad(b.heading-half)
	var turn := Basis(Y,half*2./26.)
	var r := radius*(.638+.362*smoothstep(0.,.18,t))
	for j in 26:
		var v := turn*first
		var a := p+first*r+rise*fade
		var d := p+v*r+rise*fade
		b.fx.quad(a,d,d-v*.67-Y*.407*fade,a-first*.67-Y*.407*fade,Color(HEAT,.56*fade))
		b.fx.line(a,d,.118*fade,Color(WHITE,fade))
		if j%3==0:
			b.fx.line(p+v*r,p+v*(r+.213)+Y*(.348+.252*cos(float(j)*2.)),.111*fade,Color(FOAM,fade))
		first = v
	b.fx.arc(p,r,.097*fade,Color(HOT,fade),b.heading-half,2.*half,33)

static func impact(b,p: Vector3,t: float) -> void:
	var k := clampf(t/.45,0.,1.)
	var amplitude := 1.-k
	var fx = b.fx
	for s in SIDES:
		var hand: Vector3 = p+Y.cross(b.dir)*(s*1.43)+BASE
		fx.glow(hand,1.343*amplitude,Color(HOT,.591*amplitude))
		for j in 9:
			var a := float(j)*TAU/9.
			var v := _rad(a)
			var side := v.cross(Y)*amplitude*.196
			var toe := hand+v*(.31+1.04*k)
			var h := (.59+.494*sin(a*4.07))*4.*k*(1.-k)
			var tip := toe+v*.355+Y*h
			fx.tri(toe-side,tip,toe+side,Color(FOAM,.917*amplitude))
			fx.line(toe+v*.124,tip,.046*amplitude,WHITE)
	fx.arc(p+BASE,Score.SLAM_RADIUS,.125*amplitude,Color(HOT,amplitude))

static func wave(b, p: Vector3, r: float, t: float) -> void:
	b.fx.rolling_wave(p,r,t,2)
	if not b.fx.enabled:return
	# Ironwork punches up between the two waves. Each tooth strikes
	# at the precise crest and drops away on its sheltered side.
	for j in 24:
		var a=TAU*j/24.
		var d=_rad(a)
		var q=p+BASE+r*d
		if q.length_squared()>RIM*RIM:continue
		var side=d.cross(Y)*minf(.27,.089*r)
		var heat=.50+.50*cos(9.46*t+2.77*j)
		var foot=q-d*.39+Y*.18
		var tooth=q-d*(.21-.14*heat)+Y*(.41+.23*heat)
		var back=q-d*.61+Y*.11
		var front=q+Y*.12
		b.fx.tri(foot+side,front,tooth,Color("ffc973"))
		b.fx.tri(foot-side,front,tooth,Color("bd4230"))
		b.fx.tri(foot+side,back,tooth,Color("f78b3c"))
		b.fx.tri(foot-side,back,tooth,Color("833943"))
		b.fx.line(front,tooth,.044,Color("ffe592"))
		if heat>.42:b.fx.glyph(tooth+Y*.073,.13*heat,HOT)
