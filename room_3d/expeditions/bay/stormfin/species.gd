extends RefCounted
## Stormfin, the ray at Beacon Reef. The electricity discharges through water.
## Two moving crests teach the jump timing used for the live-wire counter.
const Shape = preload("res://room_3d/expeditions/bay/stormfin/manta.gd")
const Vfx = preload("res://room_3d/expeditions/bay/stormfin/charge.gd")
const Thunder=preload("res://room_3d/expeditions/bay/stormfin/thunderhead.gd")
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const MOVES = [
	["Skip Current",5.26,"Jump both electric crests."],
	["Cloudbreak",5.42,"Move off the mark. Jump the spokes."],
	["Reverse Circuit",6.06,"Jump the gold wire to stun Stormfin."],
	["Thunderhead",Thunder.DURATION,"Lure the lightning onto Stormfin."]
]
const PULSES := [1.21,2.64]
const PULSE_HALF := 0.32
const PULSE_SPEED := 13.7
const PULSE_HEIGHT := 0.77
const PULSE_DAMAGE := 19
const DIVE_DOWN := 0.56
const BREACH := 1.38
const LOCK := 2.21
const LAND := 2.94
const SHOCK := 4.22
const DIVE_RADIUS := 2.81
const DIVE_DAMAGE := 27
const DIVE_HEIGHT := 2.1
const SURFACE_REACH := 3.5
const SPIKES := 6
const REACH := 9.25
const SPIKE_HALF := 0.54
const SPIKE_DAMAGE := 18
const WIRES := [1.63,3.29,4.95]
const WIDTH := 0.73
const WIRE_SPAN := 3.51
const HOLD := 1.01
const TRIP := 0.68
const WIRE_DAMAGE := 21
const STUN := 2.44
const UP := Vector3.UP
var mesh := Shape.new()

func build(parent: Node3D, k) -> void:
	mesh.build(parent, k)

func pose(kind: int, u: float, clock: float, speed: float) -> void:
	var t: float = MOVES[kind][1]*u if kind >= 0 else 0.0
	var flare := 0.0
	var dive := 0.0
	var recoil := 0.0
	match kind:
		0,2:
			for stamp in (PULSES if kind==0 else WIRES):
				var d: float = t-stamp
				flare += smoothstep(-0.86,-0.11,d)*(1.0-smoothstep(-0.12,0.09,d))
				recoil += smoothstep(-0.10,0.09,d)*(1.0-smoothstep(0.12,0.46,d))
		3:
			for hit in Thunder.IMPACTS:
				flare += smoothstep(hit-Thunder.TRACK,hit-.23,t)*(1.-smoothstep(hit-.11,hit+.08,t))
				recoil += smoothstep(hit-.05,hit+.03,t)*(1.-smoothstep(hit+.09,hit+.49,t))
		1:
			dive = smoothstep(0,DIVE_DOWN,t)
			dive -= 1.92*smoothstep(0.88,1.63,t)
			dive += 1.72*smoothstep(1.66,2.92,t)
			dive -= 0.80*smoothstep(LAND,LAND+0.45,t)
			recoil = smoothstep(LAND-0.12,LAND+0.01,t)*(1.0-smoothstep(LAND+0.06,LAND+0.42,t))
			flare = smoothstep(LAND+0.24,SHOCK-0.19,t)*(1.0-smoothstep(SHOCK-0.06,SHOCK+0.22,t))
	mesh.pose(clock,speed,flare,dive,recoil,(1.0-smoothstep(0.79,1.0,u)) if kind == -2 else 0.0,
		smoothstep(0,0.56,u) if kind == -3 else 0.0, kind != 1 and kind != -3)

func tick(b) -> void:
	match b.index:
		0: _pulse(b)
		1: _dive(b)
		2: _circuit(b)
		3: Thunder.tick(b,mesh)

func _swim(b, distance: float, sign_v: float, rate: float) -> void:
	var dir: Vector3 = b.player-b.pos
	if dir.length_squared() < 0.001:
		dir = b.dir
	dir = dir.normalized()
	b.face(b.player,6.7)
	var aim: Vector3 = b.player-dir*distance+dir.cross(UP)*sign_v*1.72
	b.glide(aim,rate)

func _pulse(b) -> void:
	var t: float = b.age
	if t < PULSES[0]:
		_swim(b,6.1,-1.0,3.21)
	elif t < PULSES[1]:
		_swim(b,5.1,1.0,2.91)
	elif t > 3.1:
		_swim(b,4.2,0.2,1.52)
	for j in PULSES.size():
		var d: float = t-PULSES[j]
		if d < -0.85 or d > 2.23:
			continue
		if b.cross(PULSES[j]-0.77):
			b.sound("tell")
		if d < -0.000001:
			Vfx.charge(b,mesh,smoothstep(-0.85,0.0,d))
			continue
		if not b.data.has(j):
			b.data[j] = b.pos
			b.sound("shock")
			b.fx.puff(b.pos+UP*0.21,Vfx.SKY,1.31)
		var source: Vector3 = b.data[j]
		b.fx.discharge(source,d,3.25+j,.53)
		var r := maxf(0,d)*PULSE_SPEED
		Vfx.ripple(b.fx,source,r,d)
		Vfx.splash(b.fx,source,1.49,d/0.46)
		if absf(source.distance_to(b.player)-r) <= PULSE_HALF:
			b.hit("crest%d"%j,source,PULSE_DAMAGE,false,PULSE_HEIGHT)
	if t > 3.39:
		b.factor = 1.22

func _dive(b) -> void:
	var t: float = b.age
	var f = b.fx
	if not b.data.has("start"):
		b.data.start = b.pos
		b.sound("splash")
	if t < BREACH:
		_swim(b,4.82,-1.0,5.16)
		b.lift = -2.65*smoothstep(0.07,DIVE_DOWN,t)
		b.immune = t > 0.39
		Vfx.wake(b,t)
		Vfx.splash(f,b.data.start,2.02,(t-0.19)/0.52)
		return
	if not b.data.has("breach"):
		b.data.breach = b.pos
		b.sound("splash")
	var jump := smoothstep(BREACH,LOCK-0.18,t)
	var rush := smoothstep(LOCK,LAND,t)
	b.lift = lerpf(-2.65,2.51,jump)*(1.0-rush) - 0.29*sin(smoothstep(LAND-0.08,LAND+0.24,t)*PI)
	b.immune = t < 1.66
	Vfx.splash(f,b.data.breach,1.73,(t-1.54)/0.55)
	if t < LOCK or not b.data.has("lock"):
		b.data.lock = b.clamp_at(b.player+b.velocity.limit_length(6.0)*0.09)
		var path: Vector3 = b.player-b.pos
		b.data.angle = atan2(path.x,path.z) if path.length_squared()>0.0001 else b.heading
	if t < LOCK:
		b.face(b.data.lock,8.1)
		# Make the overhead wind-up readable even at the arena rim.
		f.glow(b.pos+Vfx.SURFACE,1.81,Color(Vfx.DEEP,0.51),true)
	if t < LAND:
		b.pos = b.data.breach.lerp(b.data.lock,rush)
		if b.coaching:f.target(b.data.lock,DIVE_RADIUS,clampf((t-1.63)/(LAND-1.63),0,1),Vfx.FIRE if t >= LOCK else Vfx.SKY)
		if b.cross(LOCK):
			b.sound("tell")
			b.tip="Move out of the red ring."
		return
	if b.cross(LAND):
		b.sound("thump")
		f.puff(b.data.lock,Vfx.MINT,1.72)
	if t <= LAND+0.14:
		b.pos = b.data.lock
		if b.pos.distance_to(b.player) <= DIVE_RADIUS:
			b.hit("cloudbreak",b.pos,DIVE_DAMAGE,true,DIVE_HEIGHT)
	Vfx.splash(f,b.data.lock,DIVE_RADIUS,(t-LAND)/0.58)
	if t < LAND+0.28:
		return
	var d: float = t-SHOCK
	if d <= 0.34:
		b.tip="Jump the electric spokes."
		if b.cross(SHOCK-0.71):
			b.sound("tell")
		if b.cross(SHOCK):
			b.sound("shock")
		_spokes(b,d)
	else:
		b.face(b.player,3.1)
		b.factor = 1.30

func _spokes(b, d: float) -> void:
	var base: Vector3 = b.data.lock
	var power := smoothstep(-0.97,0,d)
	b.fx.discharge(base,d,3.32,1.)
	for i in SPIKES:
		var axis := Vfx.outward(b.data.angle+TAU*i/SPIKES)
		var end := base+axis*REACH
		if d < -0.000001:
			if b.coaching:b.fx.lane(base,end,SPIKE_HALF,Vfx.FIRE,power)
			else:b.fx.bolt(base+UP*.28,base+UP*.19+axis*(1.41+1.04*power),Vfx.BLAZE,.028+.037*power,i+floor(d*9.),false)
		else:
			var f := 1.0-smoothstep(0.013,0.34,d)
			b.fx.band(base+Vfx.SURFACE,end+Vfx.SURFACE,2*SPIKE_HALF,Color(Vfx.SKY,0.57*f))
			b.fx.bolt(base+UP*0.34,end+UP*0.14,Vfx.BLAZE,f*0.104,i*2.34,false)
			var foot := Geometry3D.get_closest_point_to_segment(b.player,base,end)
			if d <= 0.12 and foot.distance_to(b.player)<=SPIKE_HALF:
				b.hit("fork",base,SPIKE_DAMAGE,false,0.78)

func _circuit(b) -> void:
	var t: float = b.age
	_swim(b,4.82,0.62*sin(t*2.7),1.78 if t>=0.68 else 3.22)
	for j in WIRES.size():
		var d: float = t-WIRES[j]
		if d < -HOLD or d > 0.351:
			continue
		if not b.data.has(j):
			# Keep the charge tangent to the shoreline at the arena edge,
			# so neither terminal can drift out of reach.
			var center: Vector3 = b.clamp_at(b.player,R.RADIUS-.34)
			var aim: Vector3 = center.normalized() if center.length()>8.1 else b.dir.rotated(UP,0.62*float(j))
			var delta: Vector3 = aim.cross(UP)*WIRE_SPAN
			b.data[j] = [center-delta,center+delta]
			b.sound("tell")
		var left: Vector3 = b.data[j][0]
		var right: Vector3 = b.data[j][1]
		var progress := clampf(1+d/HOLD,0,1)
		if d < 0:
			Vfx.charge(b,mesh,progress)
			if d < -0.64:
				for p in [left,right]:
					b.fx.bolt(b.pos+UP*1.57,p+UP*0.45,Vfx.SKY,0.052,1.93*j,false)
		Vfx.link(b.fx,left,right,WIDTH,progress,maxf(d,0.0) if d>=-0.000001 else d,b.coaching)
		if not b.cross(WIRES[j]):
			continue
		b.sound("shock")
		var foot: Vector3 = Geometry3D.get_closest_point_to_segment(b.player,left,right)
		if foot.distance_to(b.player) <= WIDTH:
			if b.height >= TRIP and (not b.hero.motion.flying or b.height<=SURFACE_REACH):
				b.fx.bolt(foot+UP*0.16,b.pos+UP*1.1,Vfx.BLAZE,0.194,0.572,true)
				b.fx.puff(foot+UP*0.39,Vfx.BLAZE,1.52)
				b.stun(STUN,"Circuit reversed! Strike while it is grounded.")
				return
			b.hit("wire%d"%j,b.pos,WIRE_DAMAGE,false,TRIP)
	if t > 5.29:
		b.factor = 1.22
