extends RefCounted
const Ink=preload("res://room_3d/armoury/vfx/ink.gd")
const Cast=preload("res://room_3d/armoury/vfx/cast.gd")
const U:=Vector3.UP
const CREAM:=Ink.PARCHMENT
const WHITE:=Ink.SNOW
const GOLD:=Ink.GOLD

const STEM:=Color("158463")
const BUD:=Color("a7f69d")
const SCARLET:=Color("ff526c")
const PETAL:=Color("ffb4b0")
const KITE:=Color("ed4539")
const HORIZON:=Color("ffc269")
const GUST:=Color("86f6d8")
const CELADON:=Color("35acac")
const WIRE:=Color("786fff")
const CURRENT:=Color("63e2ff")
const AIR:=Color("d8f5ff")

static func draw(q:Ink,s:Cast):
	match s.id:
		9:_plant(q,s,true)
		10:_bloom(q,s)
		11:_garden(q,s)
		12:_gust(q,s)
		13:_skip(q,s)
		14:_horizon(q,s)
		15:_plant(q,s,false)
		16:_return_stroke(q,s)
		17:_split(q,s)

static func mark(q:Ink,s:Cast):
	match s.id:
		9:_trellis(q,s.base,s.floor_b,s.age,s.alpha)
		10:_floret(q,s.b+U*1.05,.235,s.age,s.alpha)
		15,17:_wire(q,s.base,s.floor_b,s.age,s.alpha)

# Travel, fletching and the head share one curve. The arrow points along
# its tangent including at the first and final frames of a skip.
static func _arrow(q:Ink,a:Vector3,b:Vector3,bend:Vector3,t:float,tint:Color,alpha:float):
	if t<=0. or alpha<.01:return
	var point:=a.lerp(b,t)+bend*(4.*t*(1.-t))
	var direction:=(b-a+bend*(4.-8.*t)).normalized()
	if direction.length_squared()<.1:direction=Vector3.FORWARD
	var cross:=q.axis(direction)
	q.trail(a,b,bend,t,tint,.176,alpha)
	q.brush(point-direction*.91,point,.054,CREAM,alpha)
	q.dart(point-direction*.073,direction*.199,.092,tint,alpha)
	for side:float in [-1.,1.]:
		var feather:=point-direction*.66+cross*.034*side
		q.dart(feather,-direction*.148+cross*.049*side,.042,tint,alpha,Ink.Shape.FEATHER)
	q.gleam(point,.19,tint,alpha,.58)

static func _plant(q:Ink,s:Cast,roses:bool):
	var tint:=PETAL if roses else CURRENT
	var f:=s.p(.09,.23)
	var side:=s.spread()
	var t:=s.age-.32
	for hand:float in [-1.,1.]:
		var point:=s.floor_b+side*hand+U*.27
		var curve:=U*.87+side*(hand*.12)
		_arrow(q,s.a,point,curve,f,tint,s.fade(.28,.18))
		q.burst(point,t,tint,.99,1.,11,hand)
		if t>=0.:
			q.ripple(point-U*.13,.17+s.ease(.32,.32)*.74,tint,s.fade(.37,.32))
			if roses:
				_floret(q,point+U*(.19+s.ease(.32,.34)*.41),.43*s.ease(.31,.18),hand*t*4.,s.fade(.46,.37))
			else:
				q.bolt(point+U*.96,point,t,hand,CURRENT,.13,s.fade(.42,.23),5)
	var y:=s.floor_b+U*.49
	if t>.0:
		var span:=side*s.ease(.32,.14)
		if roses:
			q.brush(y-span,y+span,.119,BUD,s.fade(.36,.25))
		else:
			q.bolt(y-span,y+span,t,.33,WIRE,.178,s.fade(.43,.23))

static func _floret(q:Ink,p:Vector3,r:float,t:float,alpha:float):
	q.dart(p-.73*r*q.right-U*.31*r,(q.right+U*.54)*r*.68,r*.33,STEM,alpha,Ink.Shape.FEATHER)
	q.dart(p+.84*r*q.right-U*.22*r,(q.right-U*.61)*r*.54,r*.27,BUD,alpha,Ink.Shape.FEATHER)
	q.view(p+q.look*.012,r,SCARLET,Ink.Shape.ROSE,alpha,t)
	q.gleam(p+q.look*.025,r*.31,GOLD,alpha,t*1.77)

static func _trellis(q:Ink,l:Vector3,r:Vector3,t:float,alpha:float):
	# Two offset vines with pointed leaves. No static line through a wall.
	var cross:=(r-l).cross(U).normalized()
	var a:=l
	var b:=l
	var raised:=smoothstep(.0,.21,t)
	var n:=16
	for i in range(n+1):
		var f:=float(i)/n
		var twist:=f*TAU*2.+.32*sin(5.1*t)
		var sag:=.55-.24*sin(f*PI)
		var p:=l.lerp(r,f)+U*(.14+sag*raised)
		var shift:=(cross*cos(twist)+U*sin(twist))*.095
		if i:
			var w:=U*.044
			q.quad(a-w,a+w,p+shift+w,p+shift-w,STEM,alpha)
			q.brush(b,p-shift,.079,BUD,alpha*.94)
			if i%2:
				var leaf:=(U*.16+cross*.14*cos(i*.94))
				q.dart(p+leaf*.59,leaf,.091,BUD,alpha,Ink.Shape.FEATHER)
		if i==0 or i==n:
			q.brush(p-U*.53,p+U*.21,.121,STEM,alpha)
			q.dart(p+U*.19,U*.39,.104,STEM,alpha)
			q.ripple(p-U*.5,.24,STEM,alpha)
			_floret(q,p+U*.31,.29*raised,.31*sin(t+i),alpha)
		a=p+shift
		b=p-shift

static func _bloom(q:Ink,s:Cast):
	_arrow(q,s.a,s.b,U*.21,s.p(.09,.20),BUD,s.fade(.25,.17))
	var t:=s.age-.29
	if t<-.042:return
	var f:=s.ease(.259,.27)
	var alpha:=s.fade(.51,.39)
	for i in 12:
		var v:=i*Ink.TURN+t*(2.+sin(i*4.))
		var wave:=q.right*cos(v)+q.top*sin(v)
		var leaf:=q.top*cos(v)-q.right*sin(v)
		var r:=(.61+.56*absf(cos(i*3.11)))*f
		var p:=s.b+wave*r+q.look*.27-U*t*t*1.16
		q.dart(p,(wave*.18+leaf*.15)*f,.125*f,SCARLET if i%3 else PETAL,alpha,Ink.Shape.FEATHER)
		if i%3==0:q.gleam(p,.136,PETAL,alpha)
	_floret(q,s.b+U*(.44+.59*f),.39*f,-.2+f*.56,alpha)
	q.burst(s.b+q.look*.15,t,PETAL,1.33,1.,9)

static func _garden(q:Ink,s:Cast):
	var f:=s.ease(.15,.48)
	var light:=s.ease(.0,.23)
	var alpha:=s.fade(.59,.52)
	var center:=s.floor_b+U*.11
	var radius:=3.25+clampf(s.request.y,.0,3.)*.23
	var stems:=7 if q.reduced else 9
	for i in stems:
		var angle:=i*TAU/stems+s.age*.11
		var axis:=s.x*cos(angle)+s.z*sin(angle)
		var cross:=axis.cross(U)
		var h:=light*(.81+.31*cos(i*2.44)+.53*f)*s.fade(.73,.37)
		var bloom:=center
		var edge:=center
		var side:=center
		# Each vine arches first, then coils inward as the cast flowers.
		for j in 9:
			var u:=j*.125*light
			var fold:=u*u*f
			var p:=center+axis*(radius-.87*f-2.42*fold)-U*(.17*(1.-u))
			p+=cross*(.72*sin(PI*u)+.5*f*u)+U*h*sin(1.94*u+1.11*fold)
			var v:=p+(axis*.18-U*.089)*(1.-.62*u)
			if j:
				q.quad(side,edge,p,v,STEM,alpha)
				q.brush(edge,p,.067,BUD,.96*alpha)
				if j==3 or j==6:
					var spike:=U*.3+cross*(.22 if j==3 else -.22)
					q.dart(p+spike*.48,spike,.132,BUD,alpha,Ink.Shape.FEATHER)
			edge=p
			side=v
			if j==4:bloom=p
		_floret(q,bloom,.32*light,angle+s.age,alpha)
		q.dart(edge,-axis*.31-U*.27,.144,SCARLET,alpha)
		if s.age>.46:
			var drift:=s.p(.46,.64)
			var petal:=center+axis*(.51+drift*1.72)+U*(.31+sin(drift*PI)*2.16)
			q.dart(petal,axis*.18+cross*.144+U*.17*cos(9.*drift+i),.127,PETAL,alpha,Ink.Shape.FEATHER)
	q.burst(s.b,s.age-.52,SCARLET,1.63,alpha,18)
	if s.age<.5:
		q.ripple(center,radius-.88*f,BUD,.8*s.fade(.32,.18)*light)

static func _gust(q:Ink,s:Cast):
	var delta:=s.request if s.request.length_squared()>1.3 else s.aim_axis()*2.3
	var end:=s.a+delta
	var f:=s.ease(.0,.32)
	var alpha:=s.fade(.24,.5)
	_arrow(q,s.a+delta*.166,s.b,U*.2,s.p(.075,.105),GUST,s.fade(.18,.22))
	for j in 3:
		var p:=s.a
		var last:=p
		for i in 15:
			var u:=float(i)/14.
			var t:=f*u
			var angle:=t*TAU*1.09+j*TAU/3.
			var v:=U*cos(angle)+s.z*sin(angle)
			var r:=(.57+.43*sin(t*PI))
			var center:=s.a.lerp(end,t)-U*.22
			var next:=center+v*r
			var inside:=next-v*(.39*sin(u*PI)+.02)
			if i:
				q.quad(last,p,next,inside,GUST if j else KITE,alpha,Ink.Shape.SILK)
				if i%3==2:q.brush(p+v*.06,next+v*.06,.081,CREAM,alpha)
			p=next
			last=inside
	q.burst(s.b,s.age-.18,GUST,1.1,1.,11)

static func _skip(q:Ink,s:Cast):
	var low:=s.a.lerp(s.b,.55)-U*.71
	if s.request!=U:low.y=s.request.y
	var skip:=s.age-.16
	if skip<=0.:
		_arrow(q,s.a,low,U*.04,s.p(.09,.07),KITE,1.)
	else:
		var stretch:=s.b+(s.b-low).normalized()*1.38*s.p(.32,.11)
		_arrow(q,low,stretch,U*.19,s.p(.16,.16),GUST,s.fade(.34,.23))
		q.brush(s.a,low,.067,HORIZON,s.fade(.17,.22))
		q.burst(low,skip,GUST,1.1,1.,10)
		for i in 3:
			var u:=s.ease(.16+i*.054,.43)
			q.ripple(low+U*(.009*i),u*1.1,AIR if i%2 else CELADON,s.fade(.24,.37))
		for side:float in [-1.,1.]:
			var a:=s.x*.32*side+U*.38
			q.dart(low+a*s.ease(.14,.21),a*.6,.11,GUST,s.fade(.23,.25),Ink.Shape.FEATHER)
	q.burst(s.b,s.age-.32,HORIZON,1.13,1.,10)

static func _kite(q:Ink,p:Vector3,prev:Vector3,t:float,f:float,alpha:float):
	if f<.02:return
	var x:=(q.right*.94+q.top*.19)*f
	var y:=(q.top*.94-q.right*.19)*f
	var hub:=p+q.look*.1*f
	for hand:float in [-1.,1.]:
		var side:=p+x*.53*hand
		q.quad(p+y*.44,side,hub,hub,KITE,alpha)
		q.quad(p-y*.81,side,hub,hub,HORIZON if hand>0. else SCARLET,alpha)
		q.brush(p+y*.44,side,.072,GOLD,alpha)
		q.brush(p-y*.81,side,.069,KITE,alpha)
		var last:=side
		for i in 8:
			var u:=(i+1.)*.125
			var r:=side.lerp(prev-y*.61,u*.91)+x*hand*(u*.46)+y*(.14*sin(8.*u+t*13.)-.41*u)
			q.quad(last-x*.061,last+x*.061,r+x*.065,r-x*.065,KITE if i%4 else CREAM,alpha)
			last=r
	q.brush(p-x*.55,p+x*.55,.046,CREAM,alpha)
	q.brush(p+y*.45,p-y*.81,.073,GOLD,alpha)
	q.gleam(hub,.22*alpha,CREAM,alpha,t)

static func _horizon(q:Ink,s:Cast):
	var delta:=s.request if s.request.length_squared()>1.3 else s.aim_axis()*5.4
	var f:=smoothstep(.0,.56,s.age)
	var current:=s.a+delta*f
	var alpha:=s.fade(.51,.36)
	var flight:=s.ease(.0,.23)
	var center:=current+U*(1.28+sin(f*PI)*.69)*flight
	_kite(q,center,center-delta*.24,s.age,flight,alpha)
	q.brush(current,center,.044,GOLD,alpha)
	q.trail(s.a-U*.25,current-U*.14,U*.25+s.z*.33,1.,GUST,.27,alpha)
	for i in 3:
		var hit:=.24+i*.16
		var delay:=hit-.15
		var p:=s.a+delta*smoothstep(.0,.56,delay)+U*.11
		var offset:=s.x*(i-1)*.55+U*(.19+.15*i)
		_arrow(q,p,s.b,offset,s.p(delay,.15),KITE if i==1 else HORIZON,s.fade(hit,.19))
		q.burst(s.b,s.age-hit,HORIZON,.84+.14*i,1.,10,.3*i)

static func _wire(q:Ink,l:Vector3,r:Vector3,t:float,alpha:float):
	var start:=l+U*.72
	var finish:=r+U*.72
	for pin:Vector3 in [start,finish]:
		q.brush(pin-U*.67,pin,.089,WIRE,alpha)
		q.dart(pin-U*.23,U*.36,.087,WIRE,alpha)
		q.dart(pin+U*.089,U*.225,.126,CURRENT,alpha)
		q.gleam(pin,.22,CURRENT,alpha,t)
		q.ripple(pin-U*.61,.32+.034*cos(t*4.),WIRE,alpha)
	var f:=fposmod(t*.81,1.)
	var p:=start.lerp(finish,f)
	var w:=.95+.05*sin(t*5.)
	q.brush(start,finish,.046,WIRE,alpha*w)
	q.bolt(start,finish,t*.46,.37,CURRENT,.081,alpha*.84,14)
	q.gleam(p,.146,WHITE,alpha)
	q.bolt(start.lerp(finish,maxf(f-.16,0.)),p,t,.79,WIRE,.121,alpha*.93,4)

static func _return_stroke(q:Ink,s:Cast):
	if s.age<.09:return
	var f:=s.p(.09,.17)
	var start:=s.a
	var end:=s.b
	var p:=start.lerp(end,f)
	var alpha:=s.fade(.27,.26)
	_arrow(q,start,end,Vector3.ZERO,f,CURRENT,alpha)
	for side:float in [-1.,1.]:
		var prev:=s.a
		for i in 15:
			var v:=i/14.
			var u:=f*(.24+v*.76)
			var w:=u*TAU*2.18-8.*s.age
			var r:=side*.29*sin(PI*v)
			var point:=start.lerp(end,u)+(s.x*cos(w)+U*sin(w))*r
			if i:
				q.brush(prev,point,.097, WIRE if side<0. else CURRENT,alpha)
			prev=point
	q.bolt(s.a,p,s.age,.72,CURRENT,.129,alpha)
	q.burst(end,s.age-.26,WIRE,1.29,1.,13)
	if s.age>.26:
		for i in 4:
			var v:=(q.right*cos(i*PI*.5+.71)+q.top*sin(i*PI*.5+.71))
			q.bolt(s.b,s.b+v*(.16+s.ease(.26,.32)*.89),s.age,i*.54,CURRENT,.095,s.fade(.3,.36),5)

static func _split(q:Ink,s:Cast):
	var offset:=s.spread()
	var l:=s.b-offset
	var r:=s.b+offset
	for i in 2:
		var p:=(l if i==0 else r)-U*.71
		var hit:=.24+i*.08
		var f:=s.p(hit-.104,.104)
		var live:=s.fade(hit+.08,.21)
		var t:=s.age-hit
		var top:=p+U*9.+offset*(.23 if i else -.23)
		if t<0.:
			var power:=s.ease(.0,hit)
			q.gleam(p,.41*power,CURRENT,.95)
			q.brush(p,p+U*.95,.17,WIRE,power)
		if f>0.:
			var tip:=top.lerp(p,f)
			q.bolt(top,tip,t,2.7+i,WIRE,.45,live,16)
			q.bolt(top,tip,t,2.7+i,CURRENT,.213,live,16,2 if q.reduced else 4)
			q.gleam(tip,.28,CURRENT,live)
		q.burst(p,t,CURRENT,1.47,1.,17)
		if t>0.:q.ripple(p,.37+s.ease(hit,.4)*1.14,WIRE,s.fade(hit+.18,.26))
	if s.age>.31:
		var end:=l.lerp(r,s.p(.31,.12))
		var alpha:=s.fade(.49,.34)
		for pin:Vector3 in [l,r]:
			q.bolt(pin,pin-U*.7,s.age,.41,CURRENT,.14,alpha,4)
		q.bolt(l,end,s.age,.49,WIRE,.26,alpha,16)
		q.bolt(l,end,s.age,.48,CURRENT,.143,alpha,16)
		q.burst(s.b,s.age-.43,WIRE,1.47,1.,16)
