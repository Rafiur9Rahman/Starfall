extends RefCounted
const Ink=preload("res://room_3d/armoury/vfx/ink.gd")
const Cast=preload("res://room_3d/armoury/vfx/cast.gd")
const U:=Vector3.UP
const CREAM:=Ink.PARCHMENT
const WHITE:=Ink.SNOW
const GOLD:=Ink.GOLD

const TIDE:=Color("1de4e5")
const FOAM:=Color("acfff0")
const DEEP:=Color("0085cc")
const MOLTEN:=Color("ff5e21")
const FLARE:=Color("ffad27")
const OXIDE:=Color("b43241")
const DAWN:=Color("ff87b9")
const WING:=Color("ffe0b2")
const DUSK:=Color("ac91ff")
const ROSE:=Color("ff719b")
const SKY:=Color("60ceff")

static func draw(q:Ink,s:Cast):
	match s.id:
		0:_undertow(q,s)
		1:_slipstream(q,s)
		2:_breaker(q,s)
		3:_temper(q,s)
		4:_driver(q,s)
		5:_kiln(q,s)
		6:
			if s.reflected:_reflect(q,s)
			else:_prism(q,s)
		7:_wing_step(q,s)
		8:_chorus(q,s)

static func mark(q:Ink,s:Cast):
	if s.id==3:
		_vents(q,s.a,s.x,s.z,s.age,s.alpha)
	elif s.id==6 or s.id==8 or s.id==7:
		_screen(q,s.a,s.x,s.z,s.age,s.alpha)
	elif s.id in [0,1,2]:
		var side:=U.cross(s.z)
		q.arc(s.b-U*.66,side*1.1,s.z*.65,s.age,.91*PI,.085,TIDE,s.alpha,12)

# The cutting face is a continuous tapered ribbon and the teeth travel
# with its biting edge. Linger near the widest part to make contact clear.
static func _cut(q:Ink,s:Cast,center:Vector3,f:float,r:float,reverse:bool,alpha:float):
	if f<=0. or alpha<=.005:return
	var width:=.67*r
	var side:=(s.x+U*(.39 if reverse else -.37)).normalized()
	if reverse:side=-side
	var a:=center
	var last:=center
	var n:=22
	var head:=1.-pow(1.-f,2.6)
	for i in range(n+1):
		var u:=float(i)/n
		var t:=maxf(.0,head-(1.-u)*(.63+.22*(1.-f)))
		var phi:=(t-.5)*3.31
		var v:=side*sin(phi)+s.z*cos(phi)
		var p:=center+v*(r+.36*(1.-f))
		var edge:=p-v*width*sin(PI*u)*(.46+.4*f)
		if i>0:
			q.quad(a,last,p,edge,TIDE,alpha,q.Shape.SILK)
			if i%5==2 and not q.reduced:
				q.brush(last+v*.13,p+v*.12,.064,FOAM,alpha*.79)
		a=edge
		last=p
	q.gleam(last,.21,FOAM,alpha,PI*.25)

static func _undertow(q:Ink,s:Cast):
	var t:=s.age
	var u:=s.ease(.15,.35)
	var alpha:=s.fade(.34,.32)
	var hook:=s.b.lerp(s.a,.86*u)+s.z*(.27*(1.-u))+U*(.38*sin(u*PI))
	_cut(q,s,s.a.lerp(s.b,.65)-s.z*.43,s.p(.0,.31),1.48,false,s.fade(.16,.21))
	if t>.12:
		for j in 3:
			var start:=s.b-s.z*(.08*s.d)
			var angle:=TAU*j/3.+.76*t
			var shift:=s.x*cos(angle)+U*sin(angle)
			var p:=hook+shift*.22
			q.trail(start,p,shift*.38,1.,TIDE,.107,alpha)
			q.dart(p,-s.z*.32-shift*.097,.119,FOAM,alpha,q.Shape.FEATHER)
			q.dart(p+s.z*.22,shift*.11,.054,GOLD,alpha)
		q.gleam(hook,.22,FOAM,alpha)
	q.burst(s.b,t-.18,TIDE,.89,1.,11)
	if t>.32:q.ripple(hook-U*.66,.18+s.ease(.32,.45)*.98,TIDE,s.fade(.38,.37)*.85)

static func _slipstream(q:Ink,s:Cast):
	var center:=s.a
	var delta:=s.aim_axis()*2.65
	if s.request.length_squared()>1.3:delta=s.request
	var forward:=delta.normalized() if delta.length_squared()>.01 else s.z
	var cross:=forward.cross(U).normalized()
	var side:=cross if cross.length_squared()>.01 else s.x
	var f:=smoothstep(.0,.20,s.age)
	var alpha:=s.fade(.21,.38)
	for j:float in [-1.,1.]:
		var prev:=s.base
		var prev_inner:=s.base
		for i in 19:
			var u:=float(i)*f/18.
			var swing:=.38+.71*sin(PI*u)-.25*cos(TAU*u)
			var p:=center+delta*u-U*(.67-.25*sin(PI*u)-.34*u)+side*(j*swing+.5*sin(TAU*u))
			var inner:=p-side*j*(.29+.16*sin(PI*u))+U*.23
			if i>0:
				q.quad(prev_inner,prev,p,inner,DEEP if j<0. else TIDE,alpha,q.Shape.SILK)
				q.brush(prev,p,.058,FOAM,alpha)
				if i%4==0:q.pearl(p+U*(s.age*1.27+.08*sin(i*4)),.054,TIDE,alpha)
			prev=p
			prev_inner=inner
		q.gleam(prev,.24,FOAM,alpha)
	# The first sweep skims across the sidestep diagonal. The returning edge
	# cuts the old lane. These follow the damaging motion, with no preview.
	for i in 2:
		var hit:=.22+i*.20
		var d:=s.age-hit
		if d<-.13 or d>.39:continue
		var vector:=delta+s.z*2.15 if i==0 else s.z*3.
		var end:=s.a+vector
		var fwd:=vector.normalized()
		var x:=fwd.cross(U)*(1. if i==0 else -1.)
		var tip:=s.p(hit-.13,.13)
		var fade:=s.fade(hit+.03,.23)
		var sweep:=s.a.lerp(end,tip)
		var left:=s.a
		var mid:=left
		var right:=left
		for j in 11:
			var w:=j/10.
			var u:=w*tip
			var edge:=s.a.lerp(sweep,w)+U*(.26*sin(PI*u))
			var wing:=(x+U*.27)*(.12+.98*sin(PI*u))
			if j:
				q.quad(mid,left,edge+wing,edge,TIDE,fade,Ink.Shape.SILK)
				q.quad(mid,right,edge-wing,edge,DEEP,.79*fade,Ink.Shape.SILK)
			mid=edge
			left=edge+wing
			right=edge-wing
		q.gleam(sweep,.27,FOAM,fade)
		q.burst(end,d,FOAM,.82,.81,8)

static func _breaker(q:Ink,s:Cast):
	# A travelling wall curls over independently on both sides of the blade.
	var t:=s.age
	var p:=s.p(.0,.61)
	var h:=smoothstep(.0,.38,t)*s.fade(.51,.29)
	var reach:=minf(1.,t/.5)
	var base:=s.base.lerp(s.floor_b,reach)+U*.11
	var alpha:=s.fade(.61,.29)
	var c0:=base
	var c1:=base
	var c2:=base
	var c3:=base
	var width:=(.95+.37*clampf(s.request.y,.0,3.))*(.43+.57*s.ease(.0,.50))
	for i in 23:
		var r:=(float(i)/22.-.5)*2.
		var chop:=sin(12.1*r+10.*t)*.075+.064*cos(31.*r-2.8*t)
		var y:=h*(.82+1.24*(1.-r*r)+chop)
		var offset:=base+s.x*width*r-s.z*r*r*.61
		var a:=offset-s.z*(.55+y*.33)
		var b:=offset+U*y*.71-s.z*.31
		var c:=offset+(U+s.z*.27)*y+U*chop
		var d:=offset+(U*.86+s.z*.48)*y+U*chop
		var opacity:=alpha*(1.-pow(absf(r),5.)*.9)
		if i:
			q.quad(c0,c1,b,a,DEEP,opacity*.88,Ink.Shape.SURF)
			q.quad(c1,c2,c,b,TIDE,opacity*.94)
			q.quad(c2,c3,d,c,FOAM,opacity,q.Shape.SILK)
			q.brush(c2,c,.132,FOAM,opacity)
			if not q.reduced:
				q.brush(c3,d,.074,WHITE,opacity)
				q.dart(c+U*(.33+.23*cos(i*1.5))+s.z*(.21+.31*sin(i*6.)),U*(.081+.032*cos(3.6*i))-.08*s.z,.05,FOAM,opacity)
			if i%3==0:q.pearl(d-U*.04,.09,FOAM,opacity)
		c0=a
		c1=b
		c2=c
		c3=d
	q.burst(s.b,t-.50,TIDE,1.45,.95,23)
	if t>.50:
		q.ripple(s.floor_b+U*.13,.52+s.ease(.5,.54)*2.46,TIDE,s.alpha)
		q.ripple(s.floor_b+U*.12,.21+s.ease(.59,.59)*2.28,FOAM,s.alpha*.72)

static func _vents(q:Ink,a:Vector3,x:Vector3,z:Vector3,t:float,alpha:float):
	var c:=a+z*.67
	for i in 3:
		var v:=x*(i-1.)
		var p:=c+v*.207-U*(.056*absf(i-1.))+.02*q.look
		var h:=.23+.03*sin(t*5.-i)
		q.dart(p,U*h-v*.056,.084,OXIDE,alpha)
		q.dart(p+q.look*.012,U*h*.86-v*.054,.054,FLARE,alpha)
	q.arc(c,x*.54,U*.55,PI+.14,2.86,.115,MOLTEN,alpha,9)

static func _temper(q:Ink,s:Cast):
	var a:=s.a+s.z*.69
	var alpha:=s.fade(.37,.39)
	var r:=.19+s.ease(.0,.16)*.69
	var axis:=s.x.lerp(q.right,.42).normalized()
	var y:=U
	for i in 8:
		var w:=PI*(i*.25+.125)
		var from:=axis*cos(w)+y*sin(w)
		var to:=axis*cos(w+PI*.25)+y*sin(w+PI*.25)
		var f:=(.05+.08*sin(s.age*5.+i))
		q.quad(a+from*r*.16,a+from*r,a+to*r,a+to*r*.16,OXIDE,.29*alpha)
		q.brush(a+from*r,a+to*r,.124,FLARE,alpha)
		q.brush(a+from*(r+f),a+to*(r+f),.059,MOLTEN,alpha*.9)
		if i%2==0:q.pearl(a+from*r,.063,GOLD,alpha)
	_vents(q,s.a,s.x,s.z,s.age,alpha)
	q.burst(a+q.look*.07,s.age-.16,FLARE,1.31,1.,16,.31)

static func _driver(q:Ink,s:Cast):
	var f:=s.ease(.01,.21)
	var p:=s.a.lerp(s.b,f)+s.z*.36*s.p(.18,.23)
	var alpha:=s.fade(.22,.29)
	var axis:=s.x.lerp(q.right,.48).normalized()
	var up:=s.z.cross(axis)
	if up.length_squared()<.04:up=U
	up=up.normalized()
	for side:float in [-1.,1.]:
		var start:=s.a+s.x*.37*side
		var v:=p+s.x*side*.125
		q.brush(start,v,.162,OXIDE,alpha)
		q.brush(start+U*.061,v+U*.034,.074,GOLD,alpha)
		var end:=p-side*s.x*.27-s.z*.45
		q.quad(p+s.z*.12,p+s.x*.08*side,p+s.x*.21*side-s.z*.44,end,MOLTEN,alpha)
	q.gleam(p,.34,FLARE,alpha)
	if s.age>.15:
		var r:=.24+s.ease(.15,.28)*.63
		for j in 6:
			var step:=TAU*j/6.+f*1.23
			var face:=axis*cos(step)+up*sin(step)
			var next:=axis*cos(step+PI/3.)+up*sin(step+PI/3.)
			var a:=s.b+face*r
			q.brush(a,s.b+next*r,.133,MOLTEN,alpha*.9)
			q.dart(a+face*s.p(.15,.33)*.37,face*.15,.095,FLARE,alpha)
	q.burst(s.b,s.age-.21,FLARE,1.35,1.,18,.77)

static func _kiln(q:Ink,s:Cast):
	var p:=s.base+U*.087
	var end:=s.floor_b+U*.097
	var alpha:=s.fade(.56,.49)
	var prev:=p
	for i in 16:
		var t:=(i+1.)/16.
		var next:=p.lerp(end,t)+s.x*(.154*sin(i*17.23))
		if s.age>t*.355:
			q.brush(prev,next,.294,OXIDE,alpha)
			q.brush(prev+U*.026,next+U*.026,.149,MOLTEN,alpha)
			if i%3==1:q.brush(next,next+s.x*.38*sin(i)+s.z*.17,.124,FLARE,alpha)
		prev=next
	for i in 3:
		var d:=s.age-(.20+i*.18)
		if d<-.1 or d>.71:continue
		var c:=p.lerp(end,(i+1.)/3.)
		var scale:=.7+i*.21
		var rise:=smoothstep(-.069,.081,d)*(1.-smoothstep(.151,.45,d))
		var hot:=1.-smoothstep(.2,.66,d)
		var h:=rise*(1.18+.51*i)
		q.ripple(c,(.33+.61*smoothstep(-.1,.29,d))*scale,FLARE,hot)
		q.view(c+U*.53*h,1.23*scale,MOLTEN,q.Shape.HALO,.53*rise)
		for j in 7:
			var axis:=s.x*cos(j*TAU/7.)+s.z*sin(j*TAU/7.)
			var center:=c+axis*.33*scale
			var point:=c+U*h*(.67+.24*sin(11.6*j))+axis*.54*scale
			var ember:=.37+.1*sin(j*26.14)
			q.dart(center.lerp(point,.42),(point-center)*.63,ember*scale,OXIDE,hot)
			q.dart(center.lerp(point,.52)-axis*.06+q.look*.035,(point-center)*.54,ember*.65*scale,FLARE,rise)
		q.dart(c+U*.55*h,U*h*.62,.36*scale,CREAM,rise)
		q.burst(c+U*h*.5,d,FLARE,scale*1.47,1.,16,.15+i)

# First light releases as soon as the returning cut connects. No windup.
static func _reflect(q:Ink,s:Cast):
	var f:=s.p(.0,.27)
	var alpha:=s.fade(.054,.225)
	q.brush(s.a,s.b,.278,DUSK,alpha)
	q.brush(s.a,s.b,.115,CREAM,alpha)
	for side:float in [-1.,1.]:
		var v:=(s.x+U*.57)*side*.29
		var gem:=s.a.lerp(s.b,.32+.62*f)+v*.44
		q.trail(s.a,s.b,v,1.,DAWN,.108,alpha)
		q.dart(gem,s.z*.19,.093,DAWN,alpha)
	q.burst(s.b,s.age,DAWN,1.24,s.alpha,13,.47)

static func _prism(q:Ink,s:Cast):
	var alpha:=s.fade(.44,.32)
	var p:=s.a+s.z*.67+U*.4
	var r:=.19+.25*s.ease(.0,.15)
	var x:=q.right*r
	var y:=q.top*r
	var angle:=s.age*3.37
	q.circle(p,x*1.69,y*1.69,DAWN,alpha)
	for j in 4:
		var t:=j*PI*.5+angle
		var prev:=x*cos(t)+y*sin(t)
		var next:=y*cos(t)-x*sin(t)
		q.quad(p,p+prev,p+next,p,DUSK if j%2 else DAWN,alpha)
		q.brush(p+prev,p+next,.081,WING,alpha)
		q.gleam(p+prev*1.68,.17,DAWN,alpha*.86,angle)
	q.burst(p,s.age-.1,DAWN,.93,1.,13)
	q.view(p,.96,ROSE,q.Shape.HALO,.58*alpha)

static func _wing(q:Ink,center:Vector3,x:Vector3,back:Vector3,spread:float,tilt:float,alpha:float):
	if alpha<=.001 or spread<=.001:return
	var last:=center
	for i in 7:
		var v:=i/6.
		var root:=center+x*(v*.61+.18)*spread+U*(.42-.24*v)*spread
		var reach:=(1.72-.38*v)*spread
		var fan:=(.82-v*1.56+tilt)*spread
		var tip:=center+U*fan+x*reach+back*(.16+.32*v)*spread
		var push:=tip-root
		var h:=.164*spread
		var mid:=root.lerp(tip,.53)
		q.dart(mid,push*.55,h*1.2,DUSK,alpha*.77,q.Shape.FEATHER)
		q.dart(mid+U*.051*spread+q.look*.016,push*.54,h,DAWN if i%2 else WING,alpha,q.Shape.FEATHER)
		if i%2==0:q.gleam(tip,.14*spread,WING,alpha*.83)
		q.brush(last,root,h*.48,DAWN,alpha)
		last=root

static func _screen(q:Ink,c:Vector3,x:Vector3,z:Vector3,t:float,opacity:float):
	var v0:=c
	var n:=16
	for i in range(n+1):
		var angle:=(float(i)/n-.5)*2.97
		var v:=c+(cos(angle)*z+sin(angle)*x)*1.23
		if i:
			q.quad(v0-U*.66,v-U*.66,v+U*.76,v0+U*.76,DAWN,opacity*.85,Ink.Shape.GLASS)
			q.brush(v0+U*.69,v+U*.69,.086,WING,opacity)
			q.brush(v0-U*.65,v-U*.65,.092,DUSK,opacity)
		if i%4==0:q.gleam(v+U*(.57+.064*sin(5.*t+i)),.16,DAWN,opacity)
		v0=v

static func _wing_step(q:Ink,s:Cast):
	var alpha:=s.fade(.24,.41)
	var t:=s.ease(.01,.23)
	var dest:=s.b
	if s.request.length_squared()>1.3:dest=s.a+s.request
	var p:=s.a.lerp(dest,t)+U*.38*sin(t*PI)
	var right:=(dest-s.a).cross(U)
	if right.length_squared()<.0001:right=s.x
	right=right.normalized()
	for sign_x:float in [-1.,1.]:
		_wing(q,p,right*sign_x,-s.z,.59+.23*sin(t*PI),.21,alpha)
		q.trail(s.a+right*.32*sign_x,p,U*.32+right*.67*sign_x,1.,DUSK,.092,alpha)
		for i in 5:
			var j:=(i+.5)/5.
			var pos:=s.a.lerp(p,j)+right*sign_x*(.3+sin(PI*j)*.57)+U*(.46-s.age*.88+.124*sin(i*4.8))
			q.dart(pos,U*.114+right*(.056*sign_x),.054,WING,alpha,Ink.Shape.FEATHER)
	q.burst(dest,s.age-.22,DAWN,.96,1.,9)

static func _chorus(q:Ink,s:Cast):
	var alpha:=s.fade(1.24,.46)
	var center:=s.a+s.z*.64
	var light:=s.ease(.0,.22)
	var open:=light*(1.-.21*s.ease(1.17,.18))
	for side:float in [-1.,1.]:
		_wing(q,center,s.x*side,-s.z,open*1.29,.29*(1.-s.p(.0,.44)),alpha)
	_screen(q,s.a,s.x,s.z,s.age,alpha*light)
	q.gleam(center,.41,WING,alpha)
	q.burst(center,s.age-.44,DAWN,.91,1.,9)
	for i in 5:
		var d:=s.age-.97
		if d<0.:continue
		var angle:=acos(.45)*(i-2.)*.5
		var aim:=s.a+(s.z*cos(angle)+s.x*sin(angle))*s.d+U*(.09*(i%2))
		var v:=clampf(d/.28,0.,1.)
		var shaft:=U*(.36+.15*absf(i-2))+s.x*.24*(i-2)
		var tint:=DAWN if i%2 else SKY
		q.trail(center,aim,shaft,v,tint,.145,.84*alpha)
		q.gleam(center.lerp(aim,v)+shaft*(v*(1.-v)*4.),.24,WING,alpha,.68)
		q.burst(aim,d-.28,tint,.87 if i==2 else .59,s.alpha,14 if i==2 else 5)
