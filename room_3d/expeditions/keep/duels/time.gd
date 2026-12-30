extends RefCounted
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const Y=Vector3.UP
const Watch=preload("res://room_3d/expeditions/keep/timepiece.gd")

static func play(b):
	var d=b.data
	var t=b.age
	var fx=b.fx
	b.aim(b.floor_pos)
	if b.index not in [0,4,5]:fragments(b)
	match b.index:
		0,4: embers(b,b.index==4)
		1: aster(b)
		2: stars(b)
		3:
			if not d.has("dest"):
				# A floor position only. No inventory, inputs, damage, status
				# timers or charge states are ever read from the past.
				d.dest=b.record[maxi(0,b.record.size()-153)] if b.record.size()>0 else b.floor_pos
				d.dest=R.flat(d.dest).limit_length(12.055)
				d.path=b.record.slice(maxi(0,b.record.size()-153))
				b.game.cue("rewind",1.154)
			var p=d.dest
			b.lunge=b.unit(1.94,3.794)*(1.-smoothstep(3.84,4.203,t))
			if t<3.84:
				if b.coaching:
					fx.disc(p+Y*.064,.888,Color(E.BLUE,.368))
					fx.arc(p+Y*.097,1.079,.081,E.BLUE)
					fx.arc(p+Y*.129,1.29,.079,E.WHITE,0,TAU*b.unit(0.,3.84))
				b.echo.show()
				b.echo.position=p
				b.echo.rotation.y=R.yaw(b.pos-p)
				b.echo.pose(b.dt,0.,0.)
				if b.coaching:
					var prev=p
					for i in range(0,d.path.size(),5):
						fx.line(prev+Y*.167,d.path[i]+Y*.167,.048,Color(E.BLUE,.714))
						prev=d.path[i]
					fx.line(prev+Y*.167,b.floor_pos+Y*.167,.048,E.BLUE)
					var trail=b.hero.position.lerp(p,fposmod(t*1.267,1.))+Y*.764
					fx.glyph(trail,.263,E.WHITE)
			if b.passed(3.84):
				b.echo.hide()
				b.hero.position=p
				b.hero.velocity=Vector3.ZERO
				b.hero.impulse=Vector3.ZERO
				b.hero.move=b.hero.Move.GROUND
				b.hero.clock=0.
				b.hero.fighter.last_position=p
				b.game.correct_position()
				b.hero.reset_physics_interpolation()
				fx.puff(p+Y*.727,E.BLUE,1.461)
				b.game.cue("rewind",.795)
				b.game.message("Recalled   ·   Move!" if b.coaching else "Recalled",.764)
				b.cleared.append("Recall")
			if t>=3.84 and t<4.69:
				if b.coaching:
					fx.target(p,2.08,b.unit(3.84,4.69),E.BLUE)
					fx.arc(p+Y*.11,.24+.85*b.unit(3.84,4.69),.069,E.WHITE)
				else:fx.glow(p+Y*.51,1.43,Color(E.BLUE,.63))
			if b.passed(4.69):b.blast(p,2.08,16.,E.BLUE)
			if t>=4.69 and t<5.1:
				fx.arc(p+Y*.15,2.08,.123,Color(E.BLUE,1.-b.unit(4.69,5.1)))
				fx.glow(p+Y*.857,(1.-b.unit(4.69,5.1))*2.71,Color(E.BLUE,.61))
		5: hands(b)
		6:
			if not d.has("heal"):
				var center=b.pos+Y*1.441
				b.tip="Land a hit to stop the heal"
				if b.coaching:
					fx.arc(b.pos+Y*.187,2.41,.087,E.MINT)
					fx.arc(b.pos+Y*.263,2.183,.113,E.WHITE,0.,TAU*b.unit(0.,3.287),48)
				for j in 8:
					var orb=center+R.direction(t*2.946+j*PI*.25)*(3.-t*.753)+Y*sin(t*3.+j)
					fx.glyph(orb,.218,E.MINT)
				if b.passed(3.287):
					var amt=minf(62.,b.max_hp-b.hp)
					b.hp+=amt
					d.heal=true
					b.game.cue("heal",.8)
					b.game.pop(center,"+"+str(int(amt)),E.MINT)
			else:
				b.tip="Healed" if d.heal else "Healing interrupted"

static func scar(b,p):
	if not b.coaching:
		# The remains can be rewound. Leave a few charred pieces of brass.
		if not b.fx.enabled:return
		var soot=p+Y*.071
		b.fx.glow(soot,.91,Color(E.DARK,.72),true)
		for i in 3:
			var n=R.direction(i*2.39+p.x)*(.21+.073*i)
			b.fx.tri(soot+n,soot+n*.53,soot+n*.74+n.cross(Y)*.22,Color("945645"))
		return
	b.fx.arc(p+Y*.067,.738,.064,Color("cc9658"),0.,TAU,8)
	for j in 4:
		var n=R.direction(j*.5*PI+.426)
		b.fx.band(p+n*.151+Y*.071,p+n*.603+Y*.071,.13,Color("af8856"))

static func fragments(b):
	for p in b.cast_slots: scar(b,p)

static func embers(b,restore):
	var fx=b.fx
	var t=b.age
	for i in b.cast_slots.size():
		var p=b.cast_slots[i]
		var fuse=(2.21 if restore else 1.51)+float(i%5)*.49
		var u=clampf(t/fuse,0.,1.)
		if restore and t<1.427:
			scar(b,p)
			var target=p+Y*.459
			var key=b.pos+Y*2.376
			for j in 3:
				var a=b.unit(.144*j,1.092+.132*j)
				var point=key.lerp(target,a)+Y*sin(a*PI)*2.981
				fx.line(point,point.lerp(key,.12),.111,E.GOLD)
				fx.glyph(point,.198,E.FLARE)
			if i<5 and b.passed(.172*i+.473):b.game.cue("lock",1.+i*.112)
		if u<1:
			if b.coaching:
				if fuse-t<1.4:fx.target(p,2.19,1.-(fuse-t)/1.4,E.GOLD if restore else E.WARNING)
				else:fx.arc(p+Y*.072,.747,.059,Color(E.GOLD,.72),0.,TAU,16)
			elif fuse-t<.86:
				var ember=p+Y*(.94+.06*sin(9.*t+i))
				fx.glow(ember,.83,Color(E.FLAME,.62))
				fx.spark(ember,.133,E.FLARE)
			fx.prop("trap",p+Y*.513,(1.+.093*sin(t*18.))* (smoothstep(.8,1.324,t) if restore else 1.),t*1.332)
		else:
			if b.passed(fuse):
				b.blast(p,2.19,20.,E.FLAME)
				if restore:b.cleared.append("Trap "+str(i))
			scar(b,p)
			if t-fuse<.367:fx.arc(p+Y*.295,(t-fuse)*7.183,.136,E.FLARE,0.,TAU,26)

static func aster(b):
	preload("res://room_3d/expeditions/keep/duels/dragons.gd").play(b)

static func stars(b):
	var t=b.age
	b.lunge=smoothstep(0.,.93,t)*(1.-smoothstep(3.3,3.87,t))
	var base=b.start+Y*1.184
	var fx=b.fx
	if b.passed(.735) or b.passed(1.539) or b.passed(2.36):
		b.game.cue("lock",.811+t*.183)
	if t<3.294:b.tip="Find a gap before the third tick"
	else:b.tip="Keep moving through the gaps"
	# Brass pocket watches hang still, then fan outward on the beat.
	for i in range(-5,6):
		var dir=b.dir.rotated(Y,float(i)*.259)
		var span=3.327*smoothstep(0.,.711,t)+maxf(t-3.294,0.)*12.94
		var p=base+dir*span+Y*(.182*cos(1.733*i+t*3.11))
		if R.flat(p).length()>13.516:continue
		var scale=(.369+(.028 if i%2==0 else 0.))*smoothstep(.0,.597,t)
		var dial=fx.prop("clock",p,scale)
		if dial:
			dial.quaternion=fx.cam.global_basis.get_rotation_quaternion()*Quaternion(Vector3.BACK,.075*sin(i+t*3.))
			Watch.move_hands(dial,t+i*.252,4.34)
		if t<3.294:
			if b.coaching:fx.band(R.flat(p)+Y*.083,R.flat(p+dir*18.)+Y*.083,.068,Color(E.BLUE,.5))
			fx.glow(p,.811,Color(E.BLUE,.178))
		else:
			fx.line(p,p-dir*.998,.152,E.BLUE)
		if t>.69 and b.floor_pos.distance_to(R.flat(p))<.574 and b.hero.position.y<1.26 and not b.data.has(i):
			b.data[i]=true
			if b.hero.hit(17.,b.pos,true):b.hero.chill()
	if b.passed(3.294):b.game.cue("slash")

static func hands(b):
	b.slide(Vector3.ZERO,0.,1.051,.941)
	var t=b.age
	var fx=b.fx
	var grow=smoothstep(.0,1.146,t)*(1.-smoothstep(8.137,8.634,t))
	var radius=maxf(.043,12.411*grow)
	b.lunge=grow
	b.dial.show()
	b.dial.scale=Vector3(radius,radius,.406)
	Watch.assemble(b.dial,t,grow)
	var plate=Y*.154
	fx.arc(plate,radius*.97,.061,Color(E.GOLD,.82),0.,TAU,96)
	fx.arc(plate,radius*.695,.055,Color(E.FLARE,.694),0.,TAU,72)
	fx.arc(plate,radius*.658,.044,Color(E.BLUE,.583),0.,TAU,75)
	for j in 12:
		var p=R.direction(j*TAU/12.)*radius*.671+Y*.166
		fx.glyph(p,.072 if j%3 else .136,E.GOLD)
	for i in 2:
		var omega=1.842 if i==0 else -.963
		var a=(1.41 if i==0 else -1.914)+maxf(0.,t-1.345)*omega
		var tint=E.GOLD if not i else E.BLUE
		var span=(12.294 if i==0 else 9.462)*grow
		var dir=R.direction(a)
		var depth=Y*(.272+.118*i)
		var start=dir*.824+depth
		var finish=dir*span+depth
		if t<1.345:
			fx.band(start,finish,.221,Color(tint,.619))
			if b.coaching:fx.band(start,start.lerp(finish,t/1.345),.124,E.WHITE)
		elif t<8.137:
			for j in 6:
				var past=R.direction(a-omega*.024*(j+1))
				var now=R.direction(a-omega*.024*j)
				fx.quad(past*1.33+plate,past*span+plate,now*span+plate,now*1.33+plate,Color(tint,.342-j*.054))
			var shade=plate+dir.cross(Y)*.159
			fx.band(R.flat(start)+shade,R.flat(finish)+shade,.578,Color("120e25e6"))
			fx.band(start,finish,.517,Color("442944"))
			fx.band(start,finish,.398,tint)
			fx.band(start,finish,.091,E.WHITE)
			var side=dir.cross(Y)*.383
			var point=finish-dir*.746
			fx.quad(finish,point+side,finish-dir*1.46,point-side,tint)
			fx.glyph(point,.194,E.WHITE)
			var ring=finish-dir*2.126
			fx.disc(ring,.341,E.DARK,24)
			fx.arc(ring,.314,.093,tint,0.,TAU,24)
			fx.glyph(ring,.122,tint)
			var near=Geometry3D.get_closest_point_to_segment(b.floor_pos,R.flat(start),R.flat(finish))
			if b.floor_pos.distance_to(near)<=.423 and b.hero.position.y<.499:
				b.hero.hit(16.,start,false)
			# Tick when that hand advances to the next engraved division.
			var beat=PI/(2. if i==0 else 3.)
			if floori(a/beat)!=floori((a-b.dt*omega)/beat):
				b.game.cue("tick" if i==0 else "tock")
				fx.spark(finish,.218,tint)
