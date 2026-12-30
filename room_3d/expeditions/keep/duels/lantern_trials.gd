extends RefCounted
## Extra attacks to try independently before adding either to the normal fight.
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const Y=Vector3.UP
const SWEEP=1.354
const FINISH=2.904
const LOW=.62
const SWAP=3.175

static func sweep(b):
	var t=b.age
	var d=b.data
	var fx=b.fx
	if t<.568 or not d.has("mid"):
		d.mid=R.yaw(b.gap)
		d.grip=clampf(b.gap.length()-.93,2.7,6.31)
		d.turn=-1. if b.cycle%2 else 1.
	b.lunge=smoothstep(.06,.88,t)*(1.-smoothstep(FINISH,FINISH+.67,t))
	var phase=b.unit(SWEEP,FINISH)
	d.sweep_turn=(phase-.5)*d.turn
	var a=d.mid+PI*d.sweep_turn
	var axis=R.direction(a)
	var floor=R.flat(b.pos)
	var range_r=12.46
	var reach=-floor.dot(axis)+sqrt(maxf(.01,pow(floor.dot(axis),2.)+range_r*range_r-floor.length_squared()))
	var tip=floor+reach*axis
	var palm=b.model.joint.mote.global_position
	var foot=floor+axis*1.17
	var progress=b.unit(.431,SWEEP)
	var draw=smoothstep(.33,1.138,t)*(1.-smoothstep(FINISH,FINISH+.34,t))
	var finger=foot.lerp(tip,draw)
	if b.passed(.776):b.game.cue("lock",.8)
	if b.passed(SWEEP):b.game.cue("slash",.655)
	if b.coaching and t<SWEEP:
		fx.band(foot+Y*.08,tip+Y*.08,.87,Color(E.MINT,.29))
		fx.arc(floor+Y*.072,3.12,.11,Color(E.GOLD,.833),d.mid-d.turn*PI*.5,PI*d.turn,33)
		# Curling chevrons show direction of travel in either rotation.
		for i in 6:
			var dir=R.direction(d.mid+d.turn*(i/5.-.5)*PI*.834)
			var lat=Y.cross(dir)*d.turn
			var p=floor+dir*3.12+Y*.077
			fx.tri(p+lat*.332,p-lat*.223+dir*.258,p-lat*.223-dir*.258,E.MINT)
		fx.arc(palm,.652,.087,E.GOLD,0,progress*TAU,22,fx.cam.global_basis.z)
	if draw<=.01:return
	var wrist=foot+Y*.41
	var end=finger+Y*.41
	var mantle=palm.lerp(wrist,.5)+axis*.57
	var dart=axis.cross(Y)*d.turn
	for k in [-1.,0.,1.]:
		var edge=dart*.189*k
		fx.filament([palm,palm.lerp(mantle,.583)+edge,mantle+edge,mantle.lerp(wrist,.437)+edge,wrist],.115 if k else .264,Color(E.BLUE if k else E.MINT,.622))
	for i in 5:
		var p=palm.lerp(wrist,(i+1)/6.)+axis*.45*sin((i+1)*PI/6.)
		fx.arc(p,.27-.016*i,.042,E.GOLD,0.,TAU,12,(wrist-palm).normalized())
	fx.glow(wrist,.94,Color(E.MINT,.44))
	fx.chain(wrist,end,t,E.GOLD)
	fx.line(wrist,end,.122,E.WHITE)
	var remaining=wrist.distance_to(end)
	if remaining>1.4:
		var center=wrist+axis*minf(d.grip-1.22,remaining-1.024)
		gauntlet(fx,wrist,center,axis,dart,t,phase)
	if b.coaching:fx.band(foot+Y*.09,finger+Y*.09,.84,Color(E.MINT,.563))
	for i in 4:
		var pt=wrist.lerp(end,(i+1.)/4.)
		fx.arc(pt,.287+.055*cos(8.*t+i),.047,E.GOLD,0.,TAU,12,axis)
		var nail=axis.cross(Y)*(.39*d.turn)
		fx.tri(pt,pt+Y*.346,pt+nail+axis*.176,Color(E.MINT,.821))
	if t<SWEEP or t>FINISH:return
	# A low fan trails the live edge. Only the bright moving chain has contact.
	var prev=axis
	for i in 5:
		var dir=R.direction(a-minf(phase*PI,.043*(i+1))*d.turn)
		fx.quad(floor+prev*1.19+Y*.39,floor+reach*prev+Y*.39,floor+reach*dir+Y*.39,
			floor+dir*1.19+Y*.39,Color(E.MINT,.32-i*.055))
		prev=dir
	if d.has("contact"):return
	var near=Geometry3D.get_closest_point_to_segment(b.floor_pos,foot,tip)
	if near.distance_to(b.floor_pos)>.42:return
	d.contact=true
	if b.hero.position.y>LOW:
		fx.filament([near+Y*.32,b.hero.position-Y*.18,b.lamp_point()],.138,E.GOLD)
		b.break_lantern()
		return
	b.hero.hit(22.,b.pos,false)
	b.tip="Jump over the bright edge"

# A spectral forearm grows outward along the chain, then the fingers curl.
# The tall cuff stays close to the base, away from the contact height.
static func gauntlet(fx,wrist,p,dir,side,t,phase):
	var curl=smoothstep(.32,.59,phase)
	var hull=Color("187c87cf")
	var shade=Color("0d3b63ed")
	for axis in [side,Y]:
		var wing=axis*.311
		var middle=wrist.lerp(p,.632)
		fx.quad(wrist-wing*.13,wrist+wing*.13,middle+wing,middle-wing,hull)
		fx.quad(middle-wing,middle+wing,p+wing*.54,p-wing*.54,shade)
		fx.line(wrist,middle-wing,.058,E.MINT)
		fx.line(middle-wing,p,.058,E.BLUE)
	for i in 3:
		fx.arc(p-dir*(.178+.093*i),.247+i*.043,.075,E.GOLD if i!=1 else shade,0.,TAU,12,dir)
	var knuckle=p+dir*.51
	fx.quad(p-side*.19,p+side*.19,knuckle+side*.378,knuckle-side*.378,hull)
	fx.line(p,knuckle,.273,E.MINT)
	for i in 4:
		var k=i-1.5
		var a=knuckle+side*k*.187
		var b=a+dir*(.427-.075*absf(k))+Y*.114+side*k*.04
		var c=b+dir*(.32-curl*.249)-Y*(.154+.102*curl)
		var tip=c+dir*(.138-curl*.267)-Y*.194
		fx.line(p+k*.077*side,a,.074,E.MINT)
		fx.line(a,b,.121,E.BLUE)
		fx.line(b,c,.107,E.MINT)
		fx.glyph(a,.093,E.WHITE)
		fx.tri(c+side*.074,c-side*.074,tip,E.GOLD)
	fx.glyph(p+dir*.228+Y*.107,.124,E.GOLD)

static func exchange(b):
	var t=b.age
	var d=b.data
	var fx=b.fx
	b.back_lights=smoothstep(.03,.41,t)*(1.-smoothstep(.901,1.49,t))
	if b.passed(.436):
		var origin=b.model.joint.beacon1.global_position
		var aim=(b.floor_pos-b.pos).normalized()
		if aim.length()<.3:aim=Vector3.BACK
		var side=aim.cross(Y)*(1. if b.cycle%2==0 else -1.)
		var goal=(b.floor_pos*.44+side*6.16).limit_length(9.84)
		if goal.distance_to(b.pos)<4.85:goal=-goal
		var ghost=b.call_ally(origin)
		if ghost==null:return
		ghost.spirit.setup(origin,goal,6.5,false)
		d.mark=ghost
	if not d.has("mark") or d.get("swapped",false):return
	var spirit=d.mark
	if not spirit.visible:
		b.break_lantern()
		return
	if b.passed(1.091):
		b.game.cue("align")
		if not b.game.pinned:
			b.game.aim_unit=spirit
			b.game.aim_stamp=spirit.day
			b.game.pinned=true
		if b.coaching:b.game.pop(spirit.target()+Y*.79,"Break the link",E.GOLD)
	var f=b.unit(.436,SWAP)
	var src=b.lamp_point()
	var dst=spirit.target()
	var side=R.flat(src-dst).normalized().cross(Y)*.197
	for signum in [-1.,1.]:
		var last=src
		for i in range(1,21):
			var u=i/20.
			var peak=sin(PI*u)
			var n=src.lerp(dst,u)+peak*(Y*.716+side*signum+Y*.21*sin(t*7.-u*10.)*signum)
			fx.line(last,n,.077,Color(E.GOLD if signum<0. else E.MINT,.714))
			if int(i+int(t*25.)*signum+30)%6==0:fx.glyph(n,.158,E.FLARE)
			last=n
	for pt in [src,dst]:
		if b.coaching:
			fx.arc(pt,.764,.104,E.DARK,0.,TAU,28,fx.cam.global_basis.z)
			fx.arc(pt,.764,.087,E.GOLD,-PI*.5,TAU*(1.-f),28,fx.cam.global_basis.z)
		fx.prop("mote",pt+Y*.931,1.,2.*t,PI)
		if b.coaching:fx.arc(R.flat(pt)+Y*.092,.824,.076,E.GOLD,0.,TAU,21)
	if t<SWAP:return
	var old=b.pos
	b.pos=spirit.point
	b.heading=R.yaw(b.floor_pos-b.pos)
	spirit.point=old
	spirit.life=0.
	spirit.spirit.setup(old+Y*1.14,old,.811,false)
	spirit.reset_physics_interpolation()
	b.model.base.position=b.pos
	b.model.base.reset_physics_interpolation()
	d.swapped=true
	b.tip="Swapped   ·   Dodge the spirit"
	for pt in [old,b.pos]:
		fx.puff(pt+Y*.94,E.GOLD,1.64)
		fx.puff(pt+Y*1.26,E.MINT,1.926)
	b.game.cue("rewind",1.37)
