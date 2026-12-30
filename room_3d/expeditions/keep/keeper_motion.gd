extends RefCounted

# Live counterpart of the dungeon film poses. Track actual displacement, so
# a planted foot can stay still even when the player's path changes mid-step.
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const Y=Vector3.UP
const SIDES=[-1.,1.]
var prev=Vector3.ZERO
var angle=0.
var planted={}
var initialized=false
var velocity=Vector3.ZERO
var spin=0.
var cycle=0.
var run=0.
var bank=0.

func reset():
	initialized=false
	planted.clear()
	velocity=Vector3.ZERO
	spin=0.
	cycle=0.
	run=0.
	bank=0.

func measure(node:Node3D,dt:float,stride:float):
	var here=R.flat(node.position)
	var turn=node.rotation.y
	if not initialized or dt<=0. or here.distance_squared_to(prev)>3.24:
		reset()
		prev=here
		angle=turn
		initialized=true
	var rate=1.-exp(-18.*dt)
	velocity=velocity.lerp((here-prev)/maxf(.001,dt),rate)
	spin=lerpf(spin,angle_difference(angle,turn)/maxf(.001,dt),rate)
	var speed=velocity.length()+minf(absf(spin)*1.13,3.95)
	run=smoothstep(.11,1.94,speed)
	cycle=fposmod(cycle+dt*clampf(speed/stride,1.38,3.84),1.)
	bank=lerpf(bank,clampf(spin*.129,-.37,.37),rate)
	prev=here
	angle=turn

func step(node:Node3D,key:int,anchor:Vector3,phase:float,height:float,travel:float)->Vector3:
	var flatbase=Transform3D(node.basis,R.flat(node.position))
	var neutral=flatbase*anchor
	if not planted.has(key):planted[key]=neutral
	var offset=planted[key]-neutral
	var f=fposmod(phase,1.)
	var blend=smoothstep(.47,.98,f)
	# Hold the toe in world space through stance. The other diagonal pair
	# swings to a predicted foothold, with bounded reach around tight turns.
	var wind=(velocity+Y.cross(neutral-flatbase.origin)*spin)*.102
	var reach=travel*flatbase.basis.get_scale().x
	offset=offset.limit_length(reach)
	var target=neutral+wind.limit_length(reach*.75)
	var p=(neutral+offset).lerp(target,blend)
	if run<.15:p=p.lerp(neutral,.34)
	planted[key]=p
	var v=flatbase.affine_inverse()*p
	v.y=anchor.y+height*run*sin(PI*blend)
	return v

func wolf(m,t,dt,leap=0.,crouch=0.,howl=0.,claw=0.,lean=0.,cut=0.):
	measure(m.base,dt,2.5*m.base.scale.x)
	var head=m.joint.skull
	var swing=TAU*cycle
	var lift=sin(PI*leap)
	var gait=run*(1.-lift)*(1.-howl)*(1.-absf(claw))
	var turn=claw*lerpf(.408,-.44,cut)
	m.root.position+=Vector3(.046*gait*sin(swing),.073*gait*sin(2.*swing)-.285*crouch+.133*howl,.18*absf(claw)-.124*crouch)
	m.root.rotation+=Vector3(.126*crouch-.184*howl+.042*gait*cos(swing*2.)-.24*sin(TAU*leap),turn,-bank*.46+claw*.162+.045*gait*cos(swing))
	head.rotation+=Vector3(-.873*howl+.14*crouch-.054*gait*sin(swing*2.),turn*.61+bank*.49+.116,claw*.098)
	m.joint.jaw.rotation.x+=.55*howl+.19*gait+.248*absf(claw)
	m.joint.tail.rotation+=Vector3(-.363*lift-.287*howl+.154*gait*cos(swing),-.36-.41*sin(swing)*gait,lean*.117)
	for s in SIDES:
		m.joint["ear"+str(s)].rotation.x-=.45*crouch+.29*lift
	for j in m.legs.size():
		var l=m.legs[j]
		var side=l[5]
		var front=l[6]
		var phase=cycle+(.5 if (side>0)==front else 0.)
		var foot=step(m.base,j,l[4],phase,.34 if front else .272,.567)
		var swipe=maxf(0.,side*claw) if front else 0.
		var offset=Vector3(side*.085*lift,lift*(.58 if front else .435)+swipe*.72,lift*(.676 if front else -.57)+swipe*.69)
		if swipe>.001:
			var swing_point=Vector3(side*lerpf(1.247,-.851,cut),1.116-.386*cut,1.11+.578*sin(PI*cut))
			foot=foot.lerp(swing_point,swipe)
			offset-=Vector3(0.,swipe*.72,swipe*.69)
		if lift>.05 or swipe>.1:planted.erase(j)
		foot.y=lerpf(foot.y,l[4].y,lift)
		m.place_snow(l,foot+offset,(.388 if front else -.415)*lift-.36*swipe+.123*gait*sin(phase*TAU))

func animate(b,t,dt):
	var m=b.model
	if b.id==0:
		m.pose(t,-1.)
		wolf(m,t,dt,b.leap,b.flex,b.howl,b.swipe,0.,b.claw_phase)
		return
	m.pose(t,b.phase)
	measure(m.base,dt,1.715*b.model.base.scale.x)
	var rock=TAU*cycle
	match b.id:
		1:
			var glide=b.lunge
			m.root.position.y+=.16*sin(t*3.34)+.224*run-.42*glide
			m.root.rotation.z+=bank+.075*sin(t*3.34-.39)
			m.root.rotation.x+=.18*glide+.061*run
			for s in SIDES:
				var n=m.joint["leaf"+str(s)]
				n.rotation.z+=s*(.261*sin(6.17*t)-.142*glide)
				n.rotation.y+=s*(.176*cos(6.17*t-.37)-.31*glide)
				m.joint["tail"+str(s)].rotation.z+=s*.192*cos(t*6.17-1.3)
		2:
			var rise=sin(b.leap*PI)
			var tilt=rise*(b.leap*2.-1.)
			var push=sin(PI*minf(1.,b.leap*3.86))
			var squash=b.flex
			var walk=run*(1.-rise)*(1.-squash)*float(b.interlude)
			m.root.position+=Vector3(.1*walk*sin(rock),-.314*squash+.123*push+.06*walk*sin(2.*rock),.097*squash)
			m.root.rotation+=Vector3(.36*tilt+.106*squash,0.,.075*walk*sin(rock)+.061*tilt)
			m.root.scale=Vector3(1.+.083*squash-.04*push,1.-.18*squash+.12*push,1.+.038*squash)
			m.joint.face.rotation.x-=.177*rise
			m.joint.jaw.rotation.x+=.163*rise+.071*squash
			for s in SIDES:
				var lift_leg=maxf(0.,sin(rock)*s)*walk
				var lift_palm=maxf(0.,-sin(rock)*s)*walk
				var arm=m.joint["arm"+str(s)]
				var rear=m.joint["leg"+str(s)]
				arm.rotation=Vector3(.26*tilt-.17*rise,-s*.173*rise,-s*.074*rise)
				arm.position=Vector3(s*.131*rise,.253*rise+.2*lift_palm,.207*rise-.064*push+.261*walk*s*cos(rock))
				arm.scale=Vector3(1.+.039*squash,1.-.174*squash+.052*push,1.)
				rear.position=Vector3(.147*s*rise,.14*rise+.193*lift_leg-.083*push,-.415*push-.292*rise-.19*walk*s*cos(rock))
				rear.rotation=Vector3(.241*tilt+.286*push,.29*rise*s,.206*rise*s)
				rear.scale=Vector3(1.+.05*squash,1.-.174*squash+.138*rise,1.+.242*push)
				m.joint["lid"+str(s)].scale.y*=1.-.311*squash
		3:
			m.root.position.y+=.054*run*sin(2.*rock)
			m.root.rotation.z+=.071*run*sin(rock)-.19*bank
			m.joint.shop.rotation.z+=.068*run*sin(rock-.714)
			for s in SIDES:
				m.joint["arm"+str(s)].rotation+=Vector3(-.318*b.lunge,-.33*b.lunge*s,.131*b.lunge*s)
				m.joint["finger"+str(s)].rotation.z+=s*(.19-.546*b.lunge)
				for j in 3:
					var n=m.joint["foot"+str(s)+str(j)]
					var rest=n.get_meta("bind")
					var toe=Vector3((1.35-.188*j)*s,-.714,.262+j*.061)
					var phase=cycle+float(j%2)*.5+(.5 if s<0 else 0.)
					var planted_foot=step(m.base,j+(3 if s>0 else 0),rest.origin+toe,phase,.266,.454)
					var delta=planted_foot-rest.origin
					n.basis=Basis(Quaternion(toe.normalized(),delta.normalized()))
					n.position=planted_foot-n.basis*toe
			if b.active_claw!=0.:m.strike_pose(b)
			elif b.cast_side!=0.:
				var scoop=b.cast_side
				m.root.rotation.x+=scoop*.17
				for s in SIDES:
					m.joint["claw"+str(s)].rotation.x+=scoop*.771
					m.joint["arm"+str(s)].rotation.x+=scoop*.352
					m.joint["finger"+str(s)].rotation.z+=s*.848*absf(scoop)
		4:
			m.root.rotation.z-=bank*.57
			m.root.rotation.x+=run*.109
			var tired=0.
			if b.stun_left>0.:
				tired=smoothstep(0.,.233,b.age)*smoothstep(0.,.415,b.stun_left)
			var spectral=m.joint["arm-1.0"]
			spectral.rotation.x-=.56*b.lunge
			if b.index==5 and not b.interlude:
				var turn=b.data.get("sweep_turn",0.)
				m.root.rotation.y+=turn*.67*b.lunge
				m.joint["arm1.0"].rotation.x+=b.lunge*1.09
				spectral.rotation.z-=b.lunge*(.53+turn*.35)
			spectral.scale=Vector3(1.+.19*b.lunge,1.+.146*b.lunge,1.+.469*b.lunge)
			m.root.rotation.x+=tired*.379
			m.root.rotation.z-=tired*.134
			m.root.position.y-=tired*.249
			m.joint.hood.rotation.x+=tired*.465
			m.joint["arm1.0"].rotation.z-=tired*.203
			m.fan(b.back_lights,t,tired)
			for s in SIDES:
				m.joint["tail"+str(s)].rotation.x+=.286*run
		5:
			m.open_case(b.lunge if not b.interlude and b.index==5 else 0.)
			m.root.rotation.z-=bank*.28
			m.root.position.x+=.081*sin(t*1.697)
			for s in SIDES:
				m.joint["mantle"+str(s)].rotation.x+=.26*run
				m.joint["wrist"+str(s)].rotation.x-=.371*b.lunge
				m.joint["arm"+str(s)].rotation+=Vector3(-.34*b.lunge,0.,.175*b.lunge*s)
				m.joint["sash"+str(s)].rotation.z+=s*b.lunge*(.174+.052*sin(t*6.4))
