extends RefCounted
## A column tracks the rider, then fixes its position. The marked water is
## the same cylinder used for both the rider and the return strike.
const Light=preload("res://room_3d/expeditions/bay/stormfin/charge.gd")
const Y=Vector3.UP
const IMPACTS=[2.03,4.27]
const TRACK=1.73
const LOCK=.73
# Read a gliding drake's momentum during the tell. At lock, the warning
# and the damaging column both stop. Turning, boosting or diving still wins.
const AIR_LEAD=.52
const AIR_CAP=3.05
const RADIUS=2.15
# The drake's head and the ray's nose hold their two centres 3.445 m
# apart. A lock taken nose to nose must still close the circuit.
const CATCH=3.77
const DAMAGE=27
const OVERLOAD=2.42
const DURATION=5.63
const BURN=.29
const FOE_GAP=5.6

static func tick(b,fish):
	var time:float=b.age
	b.face(b.player,3.8)
	if b.data.has("overload"):
		var after:float=time-b.data.overload
		b.tip="Direct hit! The ray is overloaded."
		if after<BURN:
			b.fx.discharge(b.data.mark,after,7.5,.97)
			Light.sparks(b.fx,b.pos+Y*.69,after/BURN,2.2)
		else:
			b.stun(OVERLOAD,"Overloaded! Fire while its wings are down.")
		return
	for j in IMPACTS.size():
		var d:float=time-IMPACTS[j]
		if d < -TRACK:
			if j==0:b.glide(b.player-b.dir*FOE_GAP,3.3)
			continue
		if d>.48:continue
		if b.cross(IMPACTS[j]-TRACK):b.sound("tell")
		# Stop chasing once the marker is visible. The pilot can thread
		# the wings without the ray moving out from under the strike.
		var pos:Vector3=b.player
		var air:float=smoothstep(1.6,4.8,b.height) if b.hero.motion.flying else 0.
		if d < -LOCK or not b.data.has(j):
			var offset:Vector3=(b.velocity*AIR_LEAD).limit_length(AIR_CAP)*air
			b.data[j]=(pos+offset).limit_length(b.R.RADIUS)
		var mark:Vector3=b.data[j]
		var can_ground:bool=mark.distance_to(b.pos)<=CATCH
		var fixed=d>=-LOCK
		if not fixed:
			b.tip="It leads you. Turn when it locks." if air>.29 else "Bring the ring close to Stormfin."
		elif d<0.:
			b.tip="Locked! Turn or boost." if air>.29 else "Locked! Dive or move out."
		if b.cross(IMPACTS[j]-LOCK):b.game.cue("lock",1.+.14*j)
		if d<0.:
			var amount=clampf(1.+d/TRACK,0.,1.)
			Light.charge(b,fish,amount)
			_mark(b,mark,amount,fixed,can_ground)
		else:
			if b.cross(IMPACTS[j]):
				b.sound("shock")
				b.fx.puff(mark+Y*.36,Light.SKY,1.24)
				if pos.distance_to(mark)<=RADIUS:
					b.hit("thunder%d"%j,mark,DAMAGE,false)
				if can_ground:
					b.data.overload=time
					b.data.mark=mark
				else:b.tip="Wait for the next lock." if j==0 else "Now strike its exposed wings."
			Light.splash(b.fx,mark,RADIUS,d/.45)
			Light.sparks(b.fx,mark+Y*.43,d/.37,1.81)
		b.fx.discharge(mark,d,7.5,1.)
	if time>IMPACTS[-1]+.44:b.factor=1.29

static func _mark(b,mark:Vector3,u:float,fixed:bool,can_ground:bool):
	if not b.fx.enabled:return
	var tint=Light.FIRE if fixed else Light.BLAZE
	var p=mark+Y*.13
	var fx=b.fx
	if not b.coaching:
		# A few rising sparks carry the charge up from the water, also
		# visible to a rider at flight height. No radius or lock-on reticle.
		var y0=clampf(b.height,.0,8.)
		for k in 9:
			var v=fposmod(b.clock*1.78+.28*k,1.)
			var n=Light.outward(k*2.41+b.clock)*(.39+1.46*(1.-v))
			var pt=p+n+Y*(v*3.95+(y0 if k%2 else .0))
			fx.line(pt,pt+Y*.21+n*.09,.059+.039*u,Light.WHITE if k%3 else Light.SKY)
		if fixed:
			fx.glow(p+Y*.34,.99,Color(Light.SKY,.42))
			var air=p+Y*(y0+3.41)
			var seed_value=floor(b.clock*7.)
			fx.glow(air,.61,Color(Light.SKY,.413))
			for s in [-1.,1.]:
				var crackle=air+Vector3(.99*s,.35*sin(b.clock*9.+s),.46*s)
				fx.bolt(air,crackle,Light.BLAZE,.058,seed_value+s,false)
		return
	fx.target(mark,RADIUS,u,tint)
	var y=clampf(b.height+.29,.31,9.)
	# A broken halo marks the hazard at the pilot's altitude as well.
	for k in 4:
		var a=k*PI*.5+.4
		var spoke=Light.outward(a)
		var source=p+spoke*RADIUS
		fx.line(source,source+Y*(y+.54),.039,Color(tint,.57))
		fx.arc(p+Y*y,RADIUS,.059,tint,a-.31,.62,10)
		var point=source+Y*y
		fx.line(point+Y*.43-spoke*.17,point,.046,Light.WHITE)
		fx.line(point+Y*.43+spoke*.17,point,.046,Light.WHITE)
	if can_ground:
		fx.arc(b.pos+Y*.095,CATCH,.076,Light.MINT,.0,TAU,42)
		var dest=b.pos+Y*.9
		fx.bolt(p+Y*.74,dest,Light.MINT,.076,floor(b.clock*9.),false)
		fx.glyph(dest+Y*.61,.28,Light.BLAZE)
