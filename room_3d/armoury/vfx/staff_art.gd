extends RefCounted
const Ink=preload("res://room_3d/armoury/vfx/ink.gd")
const Cast=preload("res://room_3d/armoury/vfx/cast.gd")
const U:=Vector3.UP
const CREAM:=Ink.PARCHMENT
const WHITE:=Ink.SNOW
const GOLD:=Ink.GOLD

const AZURE:=Color("4787d7")
const SHELL:=Color("de99ec")
const FOAM:=Color("b5fff7")
const MINT:=Color("4cf6ba")
const AMBER:=Color("ff9835")
const HONEY:=Color("fff0a3")
const INK:=Color("683444")
const PEACH:=Color("ff965c")
const NIGHT:=Color("6353ca")
const STAR:=Color("a696ff")
const MOON:=Color("78deff")

static func draw(q:Ink,s:Cast):
	if s.age<.09:return
	match s.id:
		18:_catch(q,s)
		19:_stitch(q,s)
		20:_ebb(q,s)
		21:_trail(q,s)
		22:_errand(q,s)
		23:_jelly(q,s)
		24:_chart(q,s)
		25:_home(q,s)
		26:_conjunction(q,s)

static func mark(q:Ink,s:Cast):
	match s.id:
		20:_walls(q,s,1.,s.alpha)
		21:_honey(q,s.base,s.floor_b,s.age,s.alpha)
		23:_hive(q,s.b,s.age,1.,s.alpha)
		24:_orrery(q,s,1.,s.alpha)

# Pearlsong. A folded sea fan catches the ripple, with a real opening
# between its wings. Healing pearls can also rise and fall in place.
static func _shell(q:Ink,p:Vector3,r:float,t:float,alpha:float):
	var h:=q.top
	var x:=q.right
	var root:=p-h*.34*r
	for i in 11:
		var a:=(i-5.)*.235
		var v:=(h*cos(a)+x*sin(a))
		var ray:=v*r*(.84+cos(a)*.15+.058*sin(t*9.+i))
		q.dart(root+ray*.47,ray*.56,r*.148,SHELL if i%2 else AZURE,alpha,Ink.Shape.FEATHER)
		q.brush(root,root+ray,.042*r,CREAM,alpha)
		if i%2==1:q.pearl(root+ray,r*.057,FOAM,alpha)
	q.pearl(p+q.look*.17,r*.22,FOAM,alpha)
	q.gleam(p+q.look*.41-q.right*r*.094+q.top*r*.096,r*.22,WHITE,alpha,.68)

static func _catch(q:Ink,s:Cast):
	var t:=s.age
	var c:=s.a+s.z*1.01
	var f:=s.ease(.09,.11)
	var alpha:=s.fade(.71,.21)
	q.ripple(s.base+U*.19,.22+1.57*f,FOAM,alpha)
	q.circle(c,s.x*(.39+.61*f),U*(.39+.61*f),AZURE,alpha)
	_shell(q,c,1.04*f,t,alpha)
	for hand:float in [-1.,1.]:
		var v:=s.z*.73
		var root:=c+s.x*.76*hand+v*.37
		var coil:=s.x*hand*(.58+.4*f)
		q.arc(root,coil,v+U*.56,-1.62,f*3.44,.128,FOAM,alpha,11)
		q.dart(root+coil*.89+U*.44*f,U*.19+hand*s.x*.114,.144,FOAM,alpha,Ink.Shape.DROP)
	q.burst(c,t-.20,FOAM,.89,.93,12)

static func _stitch(q:Ink,s:Cast):
	var k:=s.p(.09,.25)
	var alpha:=s.fade(.36,.49)
	var p:=s.a.lerp(s.b,k)+U*(.23+1.4*4.*k*(1.-k))
	for side:float in [-1.,1.]:
		var prev:=s.a
		for i in 15:
			var phase:=k*(1.-i/14.)
			var f:=1.-i/14.
			var arc:=sin(phase*PI)
			var spin:=TAU*1.5*phase
			var v:=(q.right*cos(spin)+q.top*sin(spin))*side*.31*arc
			var next:=s.a.lerp(s.b,phase)+U*(.23+1.4*4.*phase*(1.-phase))+v
			if i:q.brush(prev,next,.108,SHELL if side<0. else FOAM,f*alpha)
			if i%3==1:q.pearl(next,.072,FOAM,f*alpha)
			prev=next
	q.pearl(p,.21,FOAM,alpha)
	q.burst(s.b+U*.16,s.age-.34,MINT,1.11,1.,14)
	if s.age<.29:return
	for i in 5:
		var f:=s.p(.27+.036*i,.44)
		var angle:=i*Ink.TURN+3.22*f
		var v:=s.x*cos(angle)+s.z*sin(angle)
		var center:=s.b+v*.78+U*(f*1.5-.46)
		var r:=.15*sin(PI*f)
		q.sheet(center,q.right*r,q.top*.3*r,MINT,Ink.Shape.SOLID,s.alpha)
		q.sheet(center,q.right*.3*r,q.top*r,MINT,Ink.Shape.SOLID,s.alpha)
	q.ripple(s.floor_b+U*.14,.15+.91*s.ease(.29,.43),MINT,s.alpha)

static func _walls(q:Ink,s:Cast,f:float,alpha:float):
	if f<=0. or alpha<=.0:return
	for hand:float in [-1.,1.]:
		var c0:=s.a
		var c1:=s.a
		var c2:=s.a
		var n:=14 if q.reduced else 18
		for i in range(n+1):
			var u:=float(i)/n
			var wave:=sin((u*f)*10.1-4.8*s.age+hand*.61)
			var crest:=cos(u*f*14.4-3.7*s.age)
			var x:=s.x*hand
			var v:=s.base.lerp(s.floor_b,u*f)+x*1.61+U*.11
			var h:=(.68+.23*wave+.16*crest)*sin(u*PI)*(.86+.19*f)
			var p:=v+x*(.089*h)+U*(h+.08)
			var lip:=p+x*.13+U*.121
			if i:
				q.quad(c0,c1,p,v,AZURE,alpha*.91,Ink.Shape.SURF)
				q.quad(c1,c2,lip,p,FOAM,alpha,Ink.Shape.SILK)
				q.brush(c1,p,.109,FOAM,alpha)
				if i%3==0:
					q.pearl(lip+U*(.08+.17*wave),.075,SHELL,alpha)
			c0=v
			c1=p
			c2=lip

static func _ebb(q:Ink,s:Cast):
	var f:=s.p(.09,.37)
	var alpha:=s.fade(.43,.25)
	_walls(q,s,f,alpha)
	var p:=s.a.lerp(s.b,f)
	var y:=U*f
	q.circle(p,s.x*1.6,y,FOAM,alpha)
	for i in 5:
		var w:=i*PI*.25
		q.pearl(p+s.x*1.61*cos(w)+y*sin(w),.18,FOAM,alpha)
	q.burst(s.b,s.age-.46,SHELL,1.32,1.,14)

# Apiary. Each scout has striped brass segments and two beating wings.
static func _bee(q:Ink,p:Vector3,dir:Vector3,t:float,r:float,alpha:float):
	var x:=q.right*(1. if q.right.dot(dir)>=0. else -1.)*r
	var y:=q.top*r
	var lean:=.16*sin(t*14.)
	x+=y*lean
	var flap:=.5+.31*sin(t*52.)
	for hand:float in [-1.,1.]:
		var wing:=y*(.49+flap)+x*(hand*.65-.34)
		q.dart(p+wing*.52,wing*.62,.34*r,FOAM,alpha*.9,Ink.Shape.FEATHER)
	q.dart(p-x*.84,-x*.44,.17*r,INK,alpha)
	for stripe in 4:
		var at:=p+x*(stripe*.298-.69)
		q.view(at,r*.32,INK if stripe%2 else AMBER,Ink.Shape.GEM,alpha,lean,1.31 if stripe==1 else 1.12)
	q.view(p+x*.53,r*.39,GOLD,Ink.Shape.GEM,alpha)
	q.view(p+x*.74+y*.07,r*.108,INK,Ink.Shape.GEM,alpha)
	q.brush(p+x*.46+y*.24,p+x*.69+y*.57,.039,INK,alpha)
	q.pearl(p+x*.69+y*.57,.093*r,AMBER,alpha)

static func _honey(q:Ink,l:Vector3,r:Vector3,t:float,alpha:float):
	var n:=clampi(ceili(l.distance_to(r)*1.18),2,7)
	for i in range(n+1):
		var f:=float(i)/n
		var center:=l.lerp(r,f)+U*.12
		var a:=.31+.056*cos(i*2.1)+.037*sin(i*5.321+t*3.71)
		var tip:=(r-l).cross(U).normalized()
		center+=tip*(.118*sin(i*5.67)+.13*cos(i*2.57))
		q.sheet(center,Vector3.RIGHT*a,Vector3.BACK*a,AMBER,Ink.Shape.GEM,alpha*.93)
		q.ripple(center,a*1.18,HONEY,alpha*.66)
		var strays:=Vector3(cos(i*Ink.TURN),.013,sin(i*Ink.TURN))
		q.sheet(center+strays*a*1.44,Vector3.RIGHT*a*.33,Vector3.BACK*a*.32,GOLD,Ink.Shape.GEM,alpha*.89)
		var k:=fposmod(t*1.6+i*.34,1.)
		q.dart(center+U*(.58-.41*k),-U*.137,.099,AMBER,alpha*sin(k*PI),Ink.Shape.DROP)

static func _trail(q:Ink,s:Cast):
	var f:=s.p(.09,.23)
	var center:=s.a.lerp(s.b,f)+U*(.27+.69*4.*f*(1.-f))
	var alpha:=s.fade(.31,.39)
	q.trail(s.a+U*.27,s.b+U*.27,U*.69,f,AMBER,.19,alpha)
	for i in 5:
		var u:=maxf(.0,f-i*.083)
		var v:=s.a.lerp(s.b,u)+U*(.23+.69*4.*u*(1.-u)-.064*i)
		q.dart(v,-U*.087,.069,GOLD,alpha,Ink.Shape.DROP)
	_bee(q,center,s.b-s.a,s.age,.32,alpha)
	q.burst(s.b,s.age-.32,GOLD,1.04,1.,12)
	if s.age<.29:return
	for i in 8:
		var k:=s.ease(.29+i*.013,.36)
		var v:=s.x*cos(i*Ink.TURN)+s.z*sin(i*Ink.TURN)
		var pos:=s.b+v*.82*k+U*(.21+.68*sin(k*PI)-.87*k)
		q.dart(pos,-U*.216,.173,AMBER,s.fade(.54,.25),Ink.Shape.DROP)
		if i%2==0:q.view(pos+U*.041,.22+sin(PI*k)*.09,GOLD,Ink.Shape.CELL,s.fade(.46,.28))

static func _errand(q:Ink,s:Cast):
	var t:=s.age
	var out:=t<.39
	var f:=s.p(.09,.30) if out else s.p(.39,.40)
	var l:=s.a if out else s.b
	var r:=s.b if out else s.a
	var bend:=(s.x if out else -s.x)*.81+U*(1.15 if out else .64)
	var p:=l.lerp(r,f)+bend*4.*f*(1.-f)+U*.31
	var alpha:=s.fade(.81,.28)
	q.trail(l+U*.31,r+U*.31,bend,f,GOLD,.13,alpha)
	_bee(q,p,r-l,t,.38,alpha)
	q.burst(s.b,t-.39,AMBER,.71,.86,8)
	if not out:
		q.pearl(p-U*.31,.16,AMBER,alpha)
		q.gleam(p-U*.33,.22,GOLD,alpha,t)
	q.burst(s.a,t-.79,GOLD,.8,1.,13)

static func _hive(q:Ink,c:Vector3,t:float,r:float,alpha:float):
	for row:int in [-1,0,1]:
		var radius:float=(1.29-.23*absf(row))*r
		for i in 11:
			var angle:float=(i+.5*absf(row))*TAU/11.+t*.36
			var v:=Vector3(cos(angle),0.,sin(angle))
			var p:Vector3=c+v*radius+U*(row*.57*r)
			var shine:=.61+.29*cos(6.*angle-5.*t)
			q.sheet(p,v.cross(U)*.433*r,U*.474*r,GOLD if row==0 else AMBER,Ink.Shape.CELL,alpha*shine)
	q.ripple(c-U*.67,.98*r,AMBER,alpha)
	for i in 2:
		var a:=t*2.6+i*PI
		var dir:=Vector3(cos(a),0.,sin(a))
		var p:=c+dir*1.36*r+U*(.49+.21*sin(7.*t+i))
		_bee(q,p,dir.cross(U),t+i,.167*r,alpha)

static func _jelly(q:Ink,s:Cast):
	var f:=s.ease(.09,.06)
	var alpha:=s.fade(.14,.19)
	_hive(q,s.a,s.age,f,alpha)
	q.burst(s.a+U*.31,s.age-.15,HONEY,1.3,.93,12)
	q.ripple(s.base+U*.16,.51+s.ease(.07,.54)*1.41,AMBER,s.fade(.28,.37))

# Northstar. An eclipse happens once per 2.4 seconds. The cast clock is
# independent of field duration, so anchor it to replicated time remaining.
static func _orrery(q:Ink,s:Cast,f:float,alpha:float):
	var remaining:=s.life-s.age
	var phase:=fposmod(12.-remaining,2.4)
	var angle:=phase*TAU/2.4
	var alignment:=minf(phase,2.4-phase)<.15
	var p:=s.floor_b+U*.188
	q.ripple(p,.87*f,STAR,alpha)
	q.ripple(p,.59*f,GOLD,alpha)
	var center:=p+U*(.64+.08*cos(angle))
	q.gleam(center,(.41 if alignment else .28)*f,CREAM,alpha)
	q.circle(center,q.right*.96*f,q.top*.29*f,GOLD,alpha*.74)
	q.circle(center,q.right*.66*f+q.top*.21*f,q.top*.33*f-q.right*.086*f,STAR,alpha*.79)
	for i in 2:
		var w:=angle*(1.+float(i))
		var delta:=q.right*cos(w)*.96+(q.top*.29+q.look*.64)*sin(w)
		if i==1:
			delta=q.right*(.66*cos(w)-.086*sin(w))+q.top*(.21*cos(w)+.33*sin(w))+q.look*.56*sin(w)
			delta=delta.lerp(q.right*.96,1.-smoothstep(.0,.28,minf(phase,2.4-phase)))
		var planet:=center+delta*f
		q.pearl(planet,(.177-.046*i)*f,PEACH if i==0 else MOON,alpha)
		if alignment:q.gleam(planet,.34,CREAM,alpha)
	for i in 8:
		var a:=PI*.25*i
		var v:=Vector3(cos(a),0.,sin(a))
		q.dart(p+v*.41*f,v*f*(.41 if i%2==0 else .23),.146*f,GOLD if i%2==0 else NIGHT,alpha)

static func _chart(q:Ink,s:Cast):
	var f:=s.ease(.09,.21)
	var alpha:=s.fade(.3,.32)
	var p:=s.floor_b+U*.19
	for i in 5:
		var w:=TAU*i/5.+s.age*1.21
		var v:=Vector3(cos(w),0.,sin(w))
		var end:=p+v*.72
		var a:=end+v*1.1+U*1.93
		q.trail(a,end,v*.21,f,MOON,.102,alpha)
		q.gleam(a.lerp(end,f)+v*.84*f*(1.-f),.21,GOLD,alpha,w)
	q.ripple(p,f*.91,STAR,alpha)
	q.burst(p,s.age-.3,STAR,1.13,1.,11)

static func _home(q:Ink,s:Cast):
	var f:=smoothstep(.3,.68,s.age)
	var t:=s.p(.09,.21)
	var alpha:=s.fade(.67,.28)
	var hub:=s.a.lerp(s.b,f)
	var guide:=s.a.lerp(s.b,t)
	q.brush(s.a,guide,.095,MOON,alpha)
	q.gleam(guide,.57,CREAM,alpha)
	q.circle(hub,s.x*.8,U*.97,STAR,alpha*maxf(.0,sin(PI*f)))
	for i in 3:
		var a:=TAU*i/3.+s.age*7.
		var axis:=s.x*cos(a)+U*sin(a)
		q.trail(s.a,hub+axis*.68,axis*.34,1.,STAR if i else GOLD,.176,alpha)
		q.gleam(hub+axis*.68,.22,GOLD,alpha,a)
	q.burst(s.b,s.age-.3,MOON,.89,1.,11)
	q.burst(s.b,s.age-.68,STAR,1.18,.88,15)

static func _conjunction(q:Ink,s:Cast):
	var t:=s.age
	var f:=s.p(.09,.32)
	var alpha:=s.fade(.52,.49)
	var collimated:=s.request.y>1.5
	var radius:=.39 if collimated else 1.19
	var fade:=s.fade(.46,.31)
	var center:=s.a+U*.23
	for i in 2:
		var angle:=TAU*f+i*PI
		var delta:=q.right*cos(angle)+q.top*.53*sin(angle)
		var planet:=center+delta*(1.29-1.21*f)
		var shade:=MOON if i==0 else PEACH
		q.pearl(planet,.26,shade,alpha)
		q.circle(planet,(q.right+q.top*.21)*.52,q.top*.153,shade,alpha)
	q.gleam(center,.26+.57*f,GOLD,alpha)
	if t<.32:return
	var k:=s.ease(.32,.12)
	var end:=s.a.lerp(s.b,k)
	for i in 6:
		var angle:=i*TAU/6.+s.age*3.8
		var v:=s.x*cos(angle)+U*sin(angle)
		var r:=v*radius*fade
		q.trail(s.a+r*.66,end+r,r*.48,1.,STAR if i%2 else MOON,.107,fade)
		q.gleam(end+r,.18,GOLD,fade)
	for i in 3:
		var ring:=s.a.lerp(end,(i+.5)/3.)
		var r:=radius*(.84+.09*sin(t*14.+i*3.))
		q.circle(ring,s.x*r,U*r,STAR,fade*.81)
	q.brush(s.a,end,radius*1.32,NIGHT,fade,Ink.Shape.BEAM)
	q.brush(s.a,end,radius*.68,MOON,fade,Ink.Shape.BEAM)
	q.brush(s.a,end,.129,GOLD,fade)
	q.burst(s.b,t-.44,STAR,1.54,1.,19)
