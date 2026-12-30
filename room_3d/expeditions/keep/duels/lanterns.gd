extends RefCounted

const R=preload("res://room_3d/expeditions/keep/roster.gd")
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const Y=Vector3.UP
const TIP_RADIUS=.94
const Trials=preload("res://room_3d/expeditions/keep/duels/lantern_trials.gd")
const FIRST_CHARGE=2.14
const NEXT_PAIR=3.31
const PARTNER_DELAY=.375
const LATCH_VOLLEY=5.99

static func play(b):
	var t=b.age
	var d=b.data
	var fx=b.fx
	if b.index==3:
		if t<1.39:b.aim(b.floor_pos)
		b.phase=minf(.119,t*.154)*(1.-smoothstep(7.26,8.3,t))
	elif b.index==5:
		if t<.568:b.aim(b.floor_pos)
	elif b.index!=0 or t<1.81:
		b.aim(b.floor_pos)
	match b.index:
		5: Trials.sweep(b)
		6: Trials.exchange(b)
		0: hook(b)
		1,4: prison(b,b.index==4)
		2:
			b.slide(Vector3(0,0,-8.968),0.,.794,1.113)
			if t<.941:
				var fade=sin(PI*t/.941)
				for n in 9:
					var whorl=b.pos.lerp(b.start,.037*n)+R.direction(t*4.+n*2.4)*.63
					fx.glow(whorl+Y*(.37+n*.186),1.81*fade,Color(E.DARK,.267))
					fx.spark(whorl+Y*.622,.073*fade,E.MINT)
				b.tip="Watch the floor chains"
			else:b.tip="Jump the two chains"
			for j in 2:
				var a=t-1.098-j*1.783
				if a<-.648 or a>=2.469: continue
				var z=-12.5+maxf(0.,a)*10.93
				var p=Vector3(0,.269,z)
				var left=p-Vector3.RIGHT*12.416
				var right=p+Vector3.RIGHT*12.416
				var extent=sqrt(maxf(0.,156.25-z*z))
				if a<0:
					if b.coaching:fx.band(left,right+Vector3(0,0,1.),.573,Color(E.MINT,.65))
				else:
					if b.passed(1.098+j*1.783):b.game.cue("slash",.681)
					fx.chain(p-Vector3.RIGHT*extent,p+Vector3.RIGHT*extent,t)
					if b.coaching:fx.band(left-Y*.163,right-Y*.163,.49,Color(E.MINT,.38))
					for s in [-1.,1.]:
						fx.prop("lamp",p+Vector3.RIGHT*extent*s+Y*.41,.854,t*3.156)
					if absf(b.floor_pos.z-z)<.358 and b.hero.position.y<.5:
						b.hero.hit(19.,b.pos,false)
		3:
			b.back_lights=smoothstep(.0,.562,t)*(1.-smoothstep(1.527,2.253,t))
			for i in 4:
				var depart=.607+i*.197
				if b.passed(depart):
					var lock=FIRST_CHARGE+float(i/2)*NEXT_PAIR+float(i%2)*PARTNER_DELAY
					release_spirit(b,i,lock-depart)
			rack(b)

static func rack(b):
	if b.back_lights<.2:return
	for j in 4:
		var light=b.model.joint["beacon"+str(j)]
		if not light.visible:continue
		var pt=light.global_position
		var start=b.model.joint.chest.global_position+Y*2.554
		var crook=start.lerp(pt,.564)+Y*.261
		b.fx.filament([start,crook,pt],.052,Color(E.GOLD,b.back_lights*.87))
		b.fx.glow(pt,.828*b.back_lights,Color(E.MINT,.518))

static func release_spirit(b,i,delay):
	var lamp=R.flat(b.lamp_point())
	var origin=b.model.joint["beacon"+str(i)].global_position
	# Launch for where the hook is taking the player. Aiming for their
	# old position here leaves the lead ghost stranded behind the camera.
	var mark=b.data.get("landing",b.floor_pos)
	var axis=(mark-lamp).normalized()
	if axis.length_squared()<.5:axis=R.direction(b.heading)
	var turn=[.0,-1.93,.732,2.276][i]
	var dest=(mark+axis.rotated(Y,turn)*6.2).limit_length(11.29)
	if i%2==1 and dest.distance_to(mark)<2.9:
		dest=R.flat(mark*.387-axis.cross(Y)*3.733).limit_length(10.98)
	var s=b.call_ally(origin)
	if s:
		s.spirit.setup(origin,dest,delay,i%2==0)
		if i%2==1:b.spirit_pairs+=1

static func shattered(b):
	var fx=b.fx
	var t=b.age
	var fraction=b.stun_left/b.STAGGER
	var at=b.pos+Y*.105
	var lamp=b.fracture
	if b.coaching:
		fx.arc(at,1.64,.105,Color(E.DARK,.836))
		fx.arc(at,1.64,.113,E.GOLD,-PI*.5,TAU*fraction,58)
	for j in 3:
		var top=b.model.joint.hood.global_position+Y*1.381
		var trail=R.direction(t*3.917+j*TAU/3.)
		var pt=top+trail*.742+Y*.094*cos(t*4.5+j)
		fx.glyph(pt,.143+.051*sin(j*2.+t*4.8),E.GOLD)
		fx.arc(top,.742,.048,Color(E.GOLD,.528),R.yaw(trail)-.731,.63,8)
	if t<.65:
		var f=t/.65
		var cam=fx.cam.global_basis
		fx.glow(lamp,2.67*(1.-f),Color(E.GOLD,.71*(1.-f)))
		fx.arc(lamp,.24+f*1.82,.16*(1.-f),Color(E.MINT,1.-f),0.,TAU,28,cam.z)
		for j in 14:
			var dir=R.direction(2.39996*j)
			var pt=lamp+dir*t*(1.41+j*.203)+Y*t*(4.27+.086*j-8.43*t)
			var side=cam.x.rotated(cam.z,6.26*f+j)*(.124-.091*f)
			var up=cam.z.cross(side)*1.925
			fx.tri(pt+side,pt-side,pt+up,Color(E.GOLD if j%2 else E.MINT,1.-f*f))
			fx.tri(pt+side,pt-side,pt-up,Color(E.WHITE if j%2 else E.INDIGO,1.-f*f))
			fx.line(pt,pt.lerp(lamp,.193),.063*(1.-f),E.MINT)
	elif b.stun_left<.49:
		var point=b.lamp_point()
		fx.glow(point,.851,Color(E.MINT,.41))
		for j in 7:
			fx.glyph(point+R.direction(j*.897+t*2.)*b.stun_left*1.456,.078,E.GOLD)

# The chain and the hit test use the same tip. A successful catch terminates
# outward travel immediately, even at close range or between two ticks.
const SEND=1.237
const OUT=.688
const PULL=.765
const START_TUG=.142

static func hook(b):
	var fx=b.fx
	var d=b.data
	var t=b.age
	var hand=b.model.joint.mote.global_position
	b.lunge=smoothstep(.391,SEND,t)*(1.-smoothstep(2.252,3.097,t))
	if t<.988 or not d.has("end"):
		b.chase(1.34,4.986)
		d.locked=b.floor_pos
	if t<=SEND+b.dt or not d.has("origin"):
		var v=d.locked-R.flat(hand)
		d.dir=v.normalized() if v.length()>.02 else R.direction(b.heading)
		d.end=(R.flat(hand)+d.dir*minf(25.,v.length()+3.38)).limit_length(12.6)
		d.origin=hand
	if t<SEND:
		if b.coaching:fx.lane(hand,d.end,TIP_RADIUS,E.WARNING,t/SEND)
		fx.spark(hand,.18+.27*t,E.MINT)
		d.origin=hand
		return
	if b.passed(SEND):b.game.cue("snap",.731)
	var u=b.unit(SEND,SEND+OUT)
	var p=d.origin.lerp(d.end+Y*.817,u)+Y*(.454*sin(PI*u))
	if t<SEND+OUT+.018 and not d.has("caught"):
		var near=Geometry3D.get_closest_point_to_segment(b.floor_pos,R.flat(d.get("tip",d.origin)),R.flat(p))
		if near.distance_to(b.floor_pos)<=TIP_RADIUS and b.hero.position.y<1.18:
			near.y=.812
			var dodge=b.hero.invulnerable()
			var blocked=b.hero.fighter.guarded() and b.hero.damage_cool<=0.
			d.caught=b.hero.hit(18.,b.pos,true,.036)
			d.contact=t
			d.pivot=R.flat(b.hero.position)
			if d.caught:
				b.hook_result="Caught"
				b.length=LATCH_VOLLEY
				b.hero.impulse=Vector3.ZERO
				b.game.message("Hooked",.872)
				b.game.cue("lock",.761)
			else:
				d.stop=near
				b.hook_result="Dodge" if dodge else ("Block" if blocked else "Protected")
	d.tip=p
	if d.get("caught",false):
		b.phase=.119+.132*(1.-smoothstep(d.contact,d.contact+.83,t))
		b.back_lights=smoothstep(d.contact,d.contact+.35,t)*(1.-smoothstep(d.contact+.993,d.contact+1.49,t))
		rack(b)
		var source=R.flat(b.pos)
		var anchor=source+(d.pivot-source).normalized()*(b.hit_radius+.971)
		d.landing=anchor
		for j in 2:
			var launch=d.contact+.39+j*.16
			if b.passed(launch):release_spirit(b,j,1.164+j*.26)
		var drag=smoothstep(d.contact+START_TUG,d.contact+START_TUG+PULL,t)
		if t<d.contact+START_TUG+PULL:
			var height=b.hero.position.y
			b.hero.position=d.pivot.lerp(anchor,drag)+Y*height
			b.hero.velocity=Vector3.ZERO
			b.game.correct_position()
			p=b.hero.position+Y*.812
			d.anchor=p
			d.latched=true
		else:
			d.latched=false
			p=d.get("anchor",b.hero.position+Y*.812).lerp(hand,smoothstep(d.contact+.907,d.contact+1.29,t))
	elif d.has("stop"):
		p=d.stop.lerp(hand,smoothstep(d.contact,d.contact+.395,t))
	elif t>SEND+OUT:
		if b.hook_result=="":
			b.hook_result="Miss"
			b.game.pop(p,"Miss",E.MINT)
		p=p.lerp(hand,smoothstep(SEND+OUT,SEND+OUT+.673,t))
	d.tip=p
	if p.distance_to(hand)>.083:
		var danger=t<=SEND+OUT and not d.has("caught")
		var color=E.GOLD if d.get("latched",false) else (E.MINT if danger else Color("6c869086"))
		var floor_pt=R.flat(p)+Y*.092
		if b.coaching and danger:
			fx.disc(floor_pt,TIP_RADIUS,Color(E.DARK,.727))
			fx.arc(floor_pt,TIP_RADIUS,.093,E.MINT)
			fx.line(floor_pt,p,.037,E.MINT)
		fx.line(b.model.joint["arm-1.0"].global_position,hand,.22,Color(E.MINT,.173))
		fx.chain(hand,p,t,color)
		fx.line(hand,p,.044,Color(color,.611))
		var eye=fx.cam.global_basis
		fx.arc(p,.373,.108,color,-.82,PI*1.617,20,eye.z)
		fx.arc(p,.372,.039,E.WHITE if danger else color,-.82,PI*1.617,20,eye.z)
		fx.spark(p,.292,color)

static func prison(b,ring):
	var t=b.age
	var fx=b.fx
	var d=b.data
	if not d.has("init"):
		d.init=true
		b.links=b.RING_LINKS if ring else b.JAIL_LINKS
		# Only a deliberate strike after the cage has formed opens its lock.
		b.hero.fighter.clear()
		b.hero.face_time=0.
		b.hero.release_again=false
		if b.game.pad.pressed("attack"):b.game.pad.held_block.attack=true
		b.game.clear_aim()
		if not ring:
			b.hero.freeze=.69
			b.hero.impulse=Vector3.ZERO
			b.hero.velocity=Vector3.ZERO
			b.game.message("Frozen  ·  Strike the lantern" if b.coaching else "Frozen",.913)
		d.pick=(b.cycle*3+1)%7
		b.cage_at=b.floor_pos.limit_length(9.415 if ring else 10.786)
		d.dir=R.yaw(b.pos-b.cage_at)+(.548 if ring else 0.)
		# Pick a reachable lock, especially near the rim or inside melee range.
		if b.pos.distance_to(b.cage_at)<4.51:d.dir+=PI*.563
		b.game.cue("lock")
		b.cage_extent=2.865 if ring else 1.525
		b.cage=true
		b.ward=true
		var r=2.96 if ring else 1.59
		d.aim=R.direction(d.dir)*r
		b.lock_pos=b.cage_at+d.aim+Y*.914
	if not b.ward:
		if d.has("burst"):
			b.tip="Cage burst   ·   Watch the fire"
			var u=smoothstep(d.burst,d.burst+.672,t)
			for j in 11:
				var point=b.cage_at+R.direction(j*2.399)*sqrt((j+.1)/11.)*(2.57 if ring else 1.31)
				fx.prop("mote",point+Y*(.39+1.09*u),1.27*(1.-u),t*2.,PI)
				fx.spark(point+Y*(.68+u),.236*(1.-u),E.FLAME)
		else:
			b.length=minf(b.length,t+.874)
			b.tip="Lock broken   ·   Strike Wickveil"
		return
	var pct=clampf(t/(b.length-.709),0.,1.)
	var radius=2.96 if ring else 1.59
	var p=b.cage_at+Y*.107
	var heat=smoothstep(.34,1.,pct)
	if not ring and b.hero.freeze>0:
		for n in 5:
			var base=b.cage_at+R.direction(n*1.257)*.533+Y*.097
			fx.tri(base-Vector3.RIGHT*.164,base+Vector3.RIGHT*.164,base+Y*(.513+b.hero.freeze),Color(E.BLUE,.743))
	if ring:
		fx.disc(p,radius,Color(E.FLAME,.08+.24*heat))
		for i in 14:
			var angle=i*TAU/14.
			var pt=p+R.direction(angle)*(radius-.18-heat*.514)
			var h=(.239+.636*heat)*(.83+.177*cos(10.65*t+4.1*i))
			fx.prop("mote",pt+Y*h*.52,h*1.131,angle,PI)
			fx.spark(pt+Y*h,.128*heat,E.FLARE)
	else:
		var apex=p+Y*2.72
		var source=b.model.joint.flame.global_position
		fx.line(source,apex,.052,E.MINT)
		fx.spark(apex,.241,E.MINT)
		fx.arc(p+Y*1.94,1.56,.048,E.MINT)
		for i in 4:
			var u=R.direction(PI*.5*i+t*.477)
			fx.filament([p+u*1.56+Y*1.93,p+u*1.18+Y*2.47,apex],.049,E.MINT)
	fx.arc(p,radius,.074,E.MINT)
	if b.coaching:fx.arc(p+Y*.054,radius+.109,.115,E.WARNING,0.,TAU*(1.-minf(pct,1.)),52)
	for j in 7:
		var step=(j-d.pick)*TAU/7.
		var n=p+R.direction(d.dir+step)*radius
		var joint=p+R.direction(d.dir+step+TAU/7.)*radius
		if ring:
			fx.prop("lock" if j==d.pick else "lamp",n+Y*.85,.971,t*.967)
		elif j==d.pick:
			fx.prop("lock",n+Y*.839,1.128,t*.867)
		else:
			fx.line(n,n+Y*1.929,.063,Color(E.MINT,.7))
		fx.chain(n+Y*.301,joint+Y*.301,t,Color(E.MINT,.68))
		if not ring:
			fx.line(n+Y*1.929,joint+Y*1.929,.055,Color(E.MINT,.74))
	var eye=fx.cam.global_basis
	var total=b.RING_LINKS if ring else b.JAIL_LINKS
	b.tip="Strike the gold lantern   ·   %d/%d"%[b.links,total]
	for i in total:
		var pt=b.lock_pos+Y*1.361+eye.x*(i-(total-1.)*.5)*.392
		var col=E.GOLD if i<b.links else Color(E.DARK,.652)
		fx.arc(pt,.156,.091,E.DARK,0.,TAU,13,eye.z)
		fx.arc(pt,.156,.065,col,0.,TAU,13,eye.z)
		if i==b.links-1:
			fx.glyph(pt,.094,E.WHITE)
			if b.link_fx>0.:
				fx.glow(pt,.744,Color(E.GOLD,b.link_fx*3.7))
				fx.arc(pt,.217+(.23-b.link_fx)*.98,.072,Color(E.WHITE,b.link_fx*4.),0.,TAU,17,eye.z)
	fx.arc(b.lock_pos,.841,.077,E.GOLD,t*2.,TAU,32,fx.cam.global_basis.z)
	fx.arc(b.lock_pos,.967,.056,E.WHITE,t*2.,PI*1.26,18,fx.cam.global_basis.z)
	fx.arc(R.flat(b.lock_pos)+Y*.073,.574,.096,E.GOLD,0,TAU,18)
	if b.passed(b.length-.709):
		d.burst=t
		b.game.cue("boom",.82)
		b.game.message("Cage burst",1.123)
		b.hero.hit(30. if ring else 25.,b.lock_pos,false)
		if not ring:b.hero.freeze=.762
		b.ward=false
		b.cage=false
		fx.puff(p,E.MINT,2.343)
