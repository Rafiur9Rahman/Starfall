extends RefCounted
## Seconds, hips XYZ, torso pitch/yaw/roll, palm XYZ in torso space,
## sword azimuth/elevation/roll, planted stride, shield spread, cape.
## Every pose goes through the actor's own two-link arm and leg solvers.
const Motion=preload("res://room_3d/expeditions/keep/motion.gd")
const LEAP=[
 [0.,0.,.605,0.,1,6,0,-.394,-.012,.102,-26,29,56,0.,0.,0.],
 [.085,-.038,.453,-.042,23,-28,-8,-.409,.137,-.19,-63,32,32,.18,-.63,.31],
 [.18,-.035,.618,.01,-13,-29,-12,-.42,.275,-.195,-101,59,18,.27,-.82,.683],
 [.274,-.02,.603,.046,3,-15,-7,-.43,.327,.071,-44,68,33,.55,.234,1.11],
 [.346,0.,.564,.088,14,8,-1,-.36,.325,.272,-18,41,22,.86,.85,1.29],
 [.417,.017,.525,.138,26,24,7,-.208,.195,.348,4,-20,14,1.,1.,1.28],
 [.49,.023,.475,.152,31,27,7,-.216,.136,.325,9,-16,16,1.,1.,.96],
 [.547,.023,.432,.158,24,28,6,-.218,.173,.294,11,-13,12,1.,.895,.56],
 [.632,.01,.516,.088,12,15,1,-.299,.101,.222,2,3,20,.71,.456,.29],
 [.765,0.,.605,0.,1,6,0,-.394,-.012,.102,-26,29,56,0.,0.,0.]]
const SLASH=[
 [0.,0.,.605,0.,1,6,0,-.394,-.012,.102,-26,29,56,0.,0.,0.],
 [.105,-.057,.531,-.034,11,-42,-10,-.498,.229,-.108,-106,18,67,.23,-.71,.213],
 [.171,-.067,.5,-.014,7,-54,-10,-.48,.256,-.171,-128,12,83,.45,-.93,.39],
 [.211,-.031,.499,.044,12,-27,-4,-.433,.243,.192,-79,11,82,.76,-.51,.66],
 [.267,.012,.51,.153,9,21,3,-.166,.218,.357,4,5,86,1.,.687,.934],
 [.321,.064,.487,.164,11,58,12,-.035,.181,.324,93,0,75,1.,.998,1.04],
 [.397,.067,.501,.128,13,72,13,-.032,.211,.296,122,-8,53,.98,.95,.732],
 [.487,.038,.55,.103,7,54,9,-.122,.243,.321,91,24,42,.84,.91,.491],
 [.588,-.013,.56,.032,3,17,4,-.288,.133,.283,12,39,49,.326,.28,.164],
 [.698,0.,.605,0.,1,6,0,-.394,-.012,.102,-26,29,56,0.,0.,0.]]
const SKY=[
 [0.,0.,.605,0.,1,6,0,-.394,-.012,.102,-26,29,56,0.,0.,0.],
 [.104,-.042,.512,-.033,17,-17,-3,-.428,.092,.037,-56,0,36,.04,-.33,.23],
 [.263,-.043,.56,.0,4,-27,-6,-.466,.356,.026,-62,55,23,.41,.264,.42],
 [.393,-.011,.609,.028,-9,-9,-8,-.418,.494,.131,-49,83,46,.636,.531,.473],
 [.479,-.027,.563,.024,-12,-11,-9,-.437,.48,.113,-37,81,54,.66,.753,.61],
 [.698,-.015,.602,.014,-11,-10,-7,-.397,.499,.119,-35,85,54,.6,.642,.77],
 [.898,-.027,.59,.019,-14,-16,-9,-.431,.497,.11,-40,86,45,.674,.837,.96],
 [.978,-.032,.566,.05,-16,-19,-11,-.441,.471,.111,-16,109,18,.738,.93,1.1],
 [1.036,-.004,.509,.101,6,4,-5,-.343,.401,.3,2,68,5,.953,.984,1.029],
 [1.083,.017,.465,.157,26,24,5,-.197,.213,.346,3,-6,1,1.,1.,.91],
 [1.145,.029,.433,.178,33,29,8,-.208,.167,.307,6,-14.9,6,1.,1.,.84],
 [1.235,.021,.457,.163,27,31,7,-.244,.133,.263,4,-13.8,8,1.,1.,.42],
 [1.395,-.012,.55,.085,9,11,4,-.335,.129,.22,-15,8,24,.654,.55,.18],
 [1.56,0.,.605,0.,1,6,0,-.394,-.012,.102,-26,29,56,0.,0.,0.]]
const KEYS=[LEAP,SLASH,SKY]

# Monotone Hermite curves stop at the apex of each gesture and travel
# cleanly through contact, even with differently spaced action keys.
static func slope(a,b):
	if a*b<=0.:return 0.
	return 2.*a*b/(a+b)

static func sample(frames,t):
	var i=0
	while i+2<frames.size() and frames[i+1][0]<t:i+=1
	var a=frames[i]
	var b=frames[i+1]
	var step=b[0]-a[0]
	var u=clampf((t-a[0])/step,0.,1.)
	var power=u*u*(3.-2.*u)
	var row=[t]
	for j in range(1,a.size()):
		var s=(b[j]-a[j])/step
		var left=0.
		var right=0.
		if i>0:left=slope((a[j]-frames[i-1][j])/(a[0]-frames[i-1][0]),s)
		if i+2<frames.size():right=slope(s,(frames[i+2][j]-b[j])/(frames[i+2][0]-b[0]))
		row.append(a[j]+power*(b[j]-a[j])+step*u*(1.-u)*(left*(1.-u)-right*u))
	return row

# Read the live hand sockets before clearing a guard or combo. Blend in
# actor space so a simultaneous turn to the target never twists the blade.
const ENTRY=.127
static func capture(h,move):
	var rig=h.fighter.rig
	if not rig or not rig.electrified or h.unarmed:return {}
	var m=h.model
	var from_space=m.global_basis.inverse()
	var start=(from_space*rig.weapon.global_basis).get_rotation_quaternion()
	var goal=orientation(rig,sample(KEYS[move],ENTRY)).get_rotation_quaternion()
	return {
		pelvis=m._hips.position,turn=m._hips.rotation.y,body=m._body.quaternion,
		head=m._head.quaternion,shoulders=[m._arms[0].position,m._arms[1].position],
		palm=rig.weapon.position,shield=rig.guard.root.transform,
		boots=[m.to_local(m._boots[0].global_position),m.to_local(m._boots[1].global_position)],
		blade=start,aim=goal,cape=m._cape.rotation,cape_scale=m._cape.scale
	}

static func orientation(rig,r):
	var angles=Vector3(r[10],r[11],r[12])*PI/180.
	var axis=Vector3(sin(angles.x)*cos(angles.y),sin(angles.y),cos(angles.x)*cos(angles.y))
	var face=Vector3.LEFT.rotated(Vector3.UP,angles.x).rotated(axis,angles.z)
	return rig._orient(axis,face)

static func perform(h,move,t,source):
	var r=sample(KEYS[move],t)
	var rig=h.fighter.rig
	var m=h.model
	var core=Vector3(r[4],r[5],r[6])*PI/180.
	var turn=core.y*.365
	var pelvis=Vector3(r[1],r[2],r[3])
	var stride=r[13]
	var spread=r[14]
	var back=r[15]
	var lift=.075*sin(PI*stride)
	var coming=t<ENTRY and not source.is_empty()
	var mix=smoothstep(0.,ENTRY,t) if coming else 1.
	var stance=[pelvis,stride,lift]
	if coming:
		stance[0]=source.pelvis.lerp(pelvis,mix)
		turn=lerp_angle(source.turn,turn,mix)
		stance.append(source.boots)
		stance.append(mix)
	rig._legs(17.,turn,stance)
	if move==0:
		var fly=Motion.curve(t,.086,.191,.351,.495)
		var reach=smoothstep(.243,.458,t)
		Motion.feet(m,0,-1.58+.49*reach,1.84-.845*reach,-.16+.285*reach,.167,fly)
		Motion.feet(m,1,.447-.238*reach,1.03-.48*reach,.61,.122,fly)
	m._body.rotation=Vector3(core.x,core.y-turn,core.z)
	m._head.rotation=Vector3(-.029-core.x*.77,-core.y*.83,-core.z*.76)
	if move==2:m._head.rotation.x-=.146*Motion.curve(t,.122,.374,.939,1.071)
	if m._garment.trailing_back:
		m._cape.rotation=Vector3(back,-.371*core.y,-core.z*.61)
		m._cape.scale=Vector3(1.,1.-.215*back,1.)
	var palm=Vector3(r[7],r[8],r[9])
	var aim=orientation(rig,r)
	if coming:
		m._body.quaternion=source.body.slerp(m._body.quaternion,mix)
		m._head.quaternion=source.head.slerp(m._head.quaternion,mix)
		if m._garment.trailing_back:
			m._cape.rotation=source.cape.lerp(m._cape.rotation,mix)
			m._cape.scale=source.cape_scale.lerp(m._cape.scale,mix)
		palm=source.palm.lerp(palm,mix)
		# A fixed way point avoids a quaternion flip if the incoming
		# swing and our moving wind-up cross 180 degrees.
		var alpha=lerpf(mix,t/ENTRY,.286)
		var seam=source.blade.slerp(source.aim,alpha)
		aim=Basis(seam.slerp(aim.get_rotation_quaternion(),smoothstep(.103,ENTRY,t)))
	var mat=m._body.global_basis.inverse()*m.global_basis*aim
	var above=smoothstep(.32,.486,palm.y)
	var cross=smoothstep(-.31,-.057,palm.x)
	m._arms[0].position+=Vector3(.065*cross-.058*above,.065*above,.102*stride+.041*cross)
	if coming:
		for j in 2:m._arms[j].position=source.shoulders[j].lerp(m._arms[j].position,mix)
	rig._grasp(palm,Vector3(-.85,-.81,-.433).lerp(Vector3(-.91,-.41,.63),above),mat)
	rig.tip=m.to_local(rig.weapon.to_global(rig.edge_tip))
	var counter=maxf(0.,-spread)
	var open=maxf(0.,spread)
	var off=rig.guard.hand(counter,open,0.)
	if coming:off=source.shield.origin.lerp(off,mix)
	var hand=rig._reach(1,off,Vector3(.76,-.76,-.53))
	rig.guard.set_pose(hand,.796+.441*open-.317*counter,core.y,-.157-.148*counter+.304*open)
	if coming:rig.guard.root.quaternion=source.shield.basis.get_rotation_quaternion().slerp(rig.guard.root.quaternion,mix)
