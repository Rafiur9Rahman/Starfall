extends RefCounted

# Poses are layered after the Starfall foot solver. Gameplay owns height and
# displacement. The local shoulder pivot never changes the camera or hurtbox.
const JUMP = .84
const CROUCH = .067
const FLY = .64
const APEX = 1.53
const SIDE = .362
const ROLL = .652
const STEP_D = 3.02
const ROLL_D = 4.62

static func height(t:float) -> float:
	var u=clampf((t-CROUCH)/FLY,0,1)
	return APEX*4.*u*(1.-u)

static func curve(t:float,begin:float,peak:float,fall:float,end:float) -> float:
	return smoothstep(begin,peak,t)*(1.-smoothstep(fall,end,t))

static func ease_travel(t:float,roll:bool) -> float:
	var f=clampf(t/(ROLL if roll else SIDE),0,1)
	if roll: return .8*smoothstep(.02,.95,f)+.2*f
	return 1.-pow(1.-f,2.35)

static func bone(n:Node3D,x:float,y:float,z:float,p:float):
	n.quaternion=n.quaternion.slerp(Quaternion.from_euler(Vector3(x,y,z)),p)

static func feet(m,i,thigh,knee,toe,spread,p):
	var side=-1. if i==0 else 1.
	bone(m._thighs[i],thigh,side*.08,side*spread,p)
	bone(m._shins[i],knee,0.,0.,p)
	bone(m._boots[i],toe-thigh-knee,0.,0.,p)

static func spring(m,t:float,side:int,loaded:bool):
	var lift=curve(t,0.,CROUCH,.09,.235)
	var land=curve(t,CROUCH+FLY-.061,CROUCH+FLY+.035,CROUCH+FLY+.045,JUMP)
	var air=curve(t,CROUCH-.011,.271,.46,CROUCH+FLY)
	var wind=curve(t,.05,.32,.62,JUMP)
	var fall=smoothstep(.325,.69,t)
	var weight=maxf(lift,land)
	m._hips.position.y-=weight*.135
	m._body.rotation.x+=weight*.39+air*(.17-.29*fall)
	m._head.rotation.x-=weight*.24+air*.115
	m._cape.rotation.x+=wind*(.57+fall*.48)
	m._cape.scale.y*=1.-wind*.22
	for i in 2:
		feet(m,i,-.756,1.554,.025,.105,weight)
		if i==side: feet(m,i,-1.47+fall*.9,1.61-.815*fall,-.17+fall*.31,.153,air)
		else: feet(m,i,.383-.98*fall,1.06,.685-fall*.47,.094,air)
		if not loaded:
			var lead=1. if i!=side else -1.
			bone(m._arms[i],-.29-lead*.82,0.,(.71-.132*lead)*(2*i-1.),air)
			bone(m._elbows[i],-.93-lead*.26,0.,0.,air)

static func sidestep(m,t:float,dir:Vector3,hands_free:bool):
	var u=t/SIDE
	var rush=curve(u,0,.195,.54,1.)
	var lift=sin(PI*clampf(u,0,1))
	var l=dir.x
	var f=dir.z
	m._hips.position.y-=rush*.148
	m._body.rotation.z-=l*rush*.485
	m._body.rotation.x+=rush*(.184+.573*f)
	m._body.rotation.y+=l*rush*.348
	m._head.rotation.x-=rush*(.103+.368*f)
	m._head.rotation.y-=l*rush*.25
	m._head.rotation.z+=l*rush*.36
	m._cape.rotation.x+=lift*.77
	m._cape.rotation.z-=l*lift*.63
	m._cape.scale.y*=1.-.31*lift
	for i in 2:
		var s=2*i-1.
		var extend=clampf((1.+s*l)*.5,0,1)
		var stride=f*s*(1.-.42*u)
		feet(m,i,-.788-.758*stride,.999+.321*stride+.438*(1.-extend),.147-.122*stride,.161+extend*.38,rush)
		if hands_free:
			bone(m._arms[i],-.425+.787*stride,.08,-l*.321+s*.829,rush)
			bone(m._elbows[i],-.9,.14,.065*s,rush)

static func tumble(m,t:float):
	var u=clampf(t/ROLL,0,1)
	var fold=curve(u,.0,.236,.731,1.)
	var wind=curve(u,0.,.135,.82,1.)
	var dip=curve(u,0.,.149,.9,1.)
	var angle=TAU*(smoothstep(.083,.908,u)*.82+.18*u)
	var axis=Vector3(1.,0.,-.182).normalized()
	var radius=.642
	var q=Quaternion(axis,angle)
	var v=Vector3.UP*radius
	m.quaternion=q
	m.position=v-q*v+Vector3.UP*(.058*sin(u*PI)-.059*dip)
	m._hips.position.y=lerpf(m._hips.position.y,.489,wind)
	m._body.rotation= m._body.rotation.lerp(Vector3(.83,.29,-.09),fold)
	m._body.position.y-=.079*fold
	bone(m._head,.477,.06,-.107,fold)
	m._cape.rotation.x=lerpf(m._cape.rotation.x,.05,fold)
	m._cape.scale.y*=1.-wind*.66
	m._cape.scale.x*=1.-fold*.4
	for i in 2:
		var s=2.*i-1.
		feet(m,i,-1.13,1.87,.096,.1,wind)
		feet(m,i,-1.78+s*.12,2.40,.4,.189,fold)
		bone(m._arms[i],-.986-.24*s,.132*s,.174*s,wind)
		bone(m._elbows[i],-1.46,0.,s*.204,fold)

# Re-solve the carry sockets from the arm lengths instead of detaching the
# weapon during the run-up. Casting and nocking own their own hand positions.
static func carry(m,rig,move:int,t:float,dir:Vector3):
	var jump=move==1
	var k=curve(t,.021,.245,.463,.76) if jump else curve(t,0.,.102,.225,SIDE)
	var low=curve(t,0.,.055,.089,.237)+curve(t,.652,.728,.776,JUMP) if jump else k
	var tilt= -.343*k-.499*low
	if rig.kind==0:
		var target=rig.weapon.position+Vector3(-.13*k,.206*k+.059*low,-.206*k)
		var frame=Basis(Vector3.UP,-.396*k)*Basis(Vector3.RIGHT,tilt)*rig.weapon.basis
		rig._grasp(target,Vector3(-.734,-.841,-.536),frame)
		var hand=rig.guard.root.position+Vector3(.122*k,.215*k+.089*low,-.183*k)
		rig.guard.root.position=rig._reach(1,hand,Vector3(.701,-.85,-.516))
		rig.guard.root.rotation.y+=k*.346
		rig.guard.root.rotation.x-=k*.354
		rig.guard.root.rotation.z+=.185*k
	else:
		var frame=Basis(Vector3.RIGHT,.565*k+.203*low)*rig.weapon.basis
		var goal=rig.weapon.position+Vector3(.08*k,.143*k+.134*low,-.144*k)
		if rig.kind==2: goal-=rig.weapon.basis.y*rig.STAFF_SEAT
		rig._grasp(goal,Vector3(.728,-.67,-.677),frame)
		if rig.kind==2:rig.weapon.position+=frame.y*rig.STAFF_SEAT
		bone(m._arms[0],-.808*k,.121,-.766,k)
		bone(m._elbows[0],-.968,0.,0.,k)

# Find the support point of the rotating hood and boots in player space.
# A centred capsule would visibly bury this oversized hood halfway through.
static func plant_roll(m,t:float,samples:PackedVector3Array):
	var u=t/ROLL
	var blend=curve(u,0.,.14,.866,1.)
	if blend<.002:return
	var xform=m.transform*m._hips.transform
	var head=xform*m._body.transform*m._head.transform
	var floor_y=4.
	var row=head.basis.transposed().y
	for v in samples:
		floor_y=minf(floor_y,row.dot(v)+head.origin.y)
	for i in 2:
		var shin=xform*m._thighs[i].transform*m._shins[i].transform
		var boot=shin*m._boots[i].transform
		floor_y=minf(floor_y,shin.origin.y-.102)
		for side in [-.09,.09]:
			for z in [-.079,.17]:
				floor_y=minf(floor_y,(boot*Vector3(side,-.107,z)).y)
				floor_y=minf(floor_y,(boot*Vector3(side,.015,z)).y)
		var elbow=xform*m._body.transform*m._arms[i].transform*m._elbows[i].transform
		floor_y=minf(floor_y,elbow.origin.y-.084)
		floor_y=minf(floor_y,(elbow*Vector3.DOWN*.16).y-.06)
	floor_y=minf(floor_y,xform.origin.y-.206)
	var gap=.027+.046*sin(u*PI)
	m.position.y+=(gap-floor_y)*blend
