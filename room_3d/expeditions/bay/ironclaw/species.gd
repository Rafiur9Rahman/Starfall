extends RefCounted
## Ironclaw • the Breakwater. Closing pincers, a flankable guard, two
## successive ground blows. All aim is locked before the damaging frames.
const S = preload("res://room_3d/expeditions/bay/ironclaw/score.gd")
const Shell = preload("res://room_3d/expeditions/bay/ironclaw/shell.gd")
const Wake = preload("res://room_3d/expeditions/bay/ironclaw/wake.gd")
const Volley=preload("res://room_3d/expeditions/bay/ironclaw/volley.gd")
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const MOVES = S.MOVES
const GUARD_EDGE=R.RADIUS-S.CORNER-.32
const FORWARD_EDGE=R.RADIUS-1.15
const GRAB_HEIGHT=1.86
const GRAB_REACH=3.08
const SWEEP_HEIGHT=1.47
const SLAM_HEIGHT=1.83
const GRIP_WIDTH := 1.25
const GRIP_DAMAGE := 24
const SWING_DAMAGE := 16
# Reach includes the drake's long neck with both bodies nose to nose.
# Wake.warn, the visible slash and _sector share this value.
const SWING_REACH := 3.8
const SWING_ANGLE := 1.13
const GUARD_DAMAGE := 27
const GUARD_REACH := 4.08
const SLAM_DAMAGE := 24
const WAVE_DAMAGE := 16
const SPLASH_HEIGHT := Vector3.UP*.17
var shell := Shell.new()

func build(parent: Node3D, _kit) -> void:
	shell.build(parent)
	pose(-1,0.,0.,0.)

func pose(kind: int,u: float,clock: float,speed: float) -> void:
	var t: float = u*MOVES[kind][1] if kind>=0 else u
	shell.pose(kind,t,clock,speed)

func tick(b) -> void:
	match b.index:
		S.GRIP: _grip(b)
		S.BRACE: _guard(b)
		S.TIDE: _slam(b)
		S.SALVO: Volley.tick(b,shell)

# Strafe around the player while correcting the desired attack distance.
# Avoid trading places with a hero currently standing inside the footprint.
func _scuttle(b, sign_x: float, stand: float, pace: float, cap: float = FORWARD_EDGE) -> void:
	var gap: Vector3 = b.player-b.pos
	var distance := gap.length()
	var d: Vector3 = gap/distance if distance>.06 else b.dir
	var across := Vector3.UP.cross(d)*sign_x
	var v := d*clampf((distance-stand)*1.44,-pace,pace)+across*2.71
	b.glide(b.clamp_at(b.pos+v,cap),pace)
	b.face(b.player,10.)

func _snap_to(b,point: Vector3) -> void:
	var d: Vector3 = point-b.pos
	if d.length_squared() > .002:
		b.heading = atan2(d.x,d.z)

func _sector(b,r: float,angle: float) -> bool:
	var d: Vector3 = b.player-b.pos
	return d.length_squared()<=r*r and (d.is_zero_approx() or d.normalized().dot(b.dir)>=cos(angle))

func _grip(b) -> void:
	var t: float = b.age+.000001
	if t<S.MARK:
		_scuttle(b,-1.,4.55,4.36)
		return
	if b.cross(S.MARK):
		# Commit to a point: no steering after the red runway lights up.
		# Cut off steady lateral swimming. A jink, burst, leap or dive
		# after the lock still clears both the lane and the closing tips.
		var lead:Vector3=(b.velocity*.913).limit_length(4.03)
		var aim: Vector3 = b.clamp_at(b.player+lead,R.RADIUS)
		_snap_to(b,aim)
		var reach := clampf(aim.distance_to(b.pos)-S.GRIP_LOCK_DISTANCE,0.,S.RUSH_LIMIT)
		b.data.start = b.pos
		b.data.stop = b.clamp_at(b.pos+b.dir*reach)
		b.sound("tell")
	if t<S.CLASP:
		var u := (t-S.MARK)/(S.LAUNCH-S.MARK)
		Wake.vise(b,b.data.start,b.data.stop,S.GRIP_LOCK_DISTANCE,u,GRIP_WIDTH)
		if t>=S.LAUNCH:
			var a := smoothstep(S.LAUNCH,S.CLASP,t)
			b.pos = b.data.start.lerp(b.data.stop,a)
			if b.cross(S.LAUNCH):
				b.sound("splash")
				b.fx.puff(b.pos+SPLASH_HEIGHT,Wake.FOAM,1.05)
		return
	if t<S.CLASP+.38:
		b.pos = b.data.stop
		var centre: Vector3 = b.pos+b.dir*S.GRIP_LOCK_DISTANCE+Vector3.UP*1.13
		Wake.close(b,centre,t-S.CLASP)
		if b.cross(S.CLASP):
			b.sound("snap")
			b.fx.puff(centre,Wake.HOT,.86)
		var rel: Vector3 = b.player-b.pos
		var under: float = rel.dot(b.dir)
		var side := absf(rel.dot(Vector3.UP.cross(b.dir)))
		# Only the press, never a glancing hit from the wind-up, pins a player.
		if t<S.CLASP+.108 and under>=.26 and under<=GRAB_REACH and side<=GRIP_WIDTH:
			if b.hit("grip",b.pos,GRIP_DAMAGE,false,GRAB_HEIGHT):
				b.pin(S.HOLD)
	elif t<S.ECHO-.57:
		b.face(b.player,4.3)
		b.tip = "Jump or dodge the second claw."
	elif t<S.ECHO:
		Wake.warn(b,SWING_REACH,SWING_ANGLE,(t-S.ECHO+.57)/.57)
		if b.cross(S.ECHO-.57):
			b.sound("tell")
	elif t<S.ECHO+.35:
		if b.cross(S.ECHO):
			b.sound("snap")
		Wake.shear(b,SWING_REACH,SWING_ANGLE,t-S.ECHO,false)
		if t<S.ECHO+.185 and _sector(b,SWING_REACH,SWING_ANGLE):
			b.hit("shear",b.pos,SWING_DAMAGE,true,SWEEP_HEIGHT)
	else:
		b.factor = 1.22
		b.tip = "Its claws are open. Strike now."

func _guard(b) -> void:
	var t: float = b.age+.000001
	if t<S.BRACE_START:
		# Ensure the rear counter is reachable even against the outer breakwater.
		_scuttle(b,1.,3.2,5.48,GUARD_EDGE)
		return
	if t<S.BRACE_LOCK:
		b.face(b.player,6.)
		return
	if t<S.BRACE_FIRE:
		if b.cross(S.BRACE_LOCK):
			b.sound("snap")
		var q := (t-S.BRACE_LOCK)/(S.BRACE_FIRE-S.BRACE_LOCK)
		var gap: Vector3 = b.player-b.pos
		var at_rear: bool = gap.normalized().dot(b.dir) <= -cos(S.OPEN_ARC)
		if at_rear and gap.length() <= S.CORNER and b.height <= SWEEP_HEIGHT and not b.hero.motion.intangible:
			b.fx.puff(b.pos-b.dir*1.24+Vector3.UP*1.21,Wake.SAFE,1.3)
			b.stun(S.EXPOSED_TIME,"The rivet broke. Hit the exposed shell.")
			return
		b.factor = 1. if at_rear else .16
		Wake.brace(b,q)
		Wake.warn(b,GUARD_REACH,S.FAN,q)
		if b.cross(S.BRACE_FIRE-.55):
			b.sound("tell")
		return
	if t<S.BRACE_END:
		b.tip = "Jump over the sweeping claws."
		if b.cross(S.BRACE_FIRE):
			b.sound("thump")
			b.fx.puff(b.pos+b.dir*1.53+Vector3.UP,Wake.HOT,1.)
		Wake.shear(b,GUARD_REACH,S.FAN,t-S.BRACE_FIRE,true)
		if t<S.BRACE_FIRE+.214 and _sector(b,GUARD_REACH,S.FAN):
			b.hit("guard",b.pos,GUARD_DAMAGE,true,SWEEP_HEIGHT)
	else:
		b.factor = 1.2
		b.tip = "Move in while it resets"

func _slam(b) -> void:
	var t: float = b.age+.000001
	if t<S.SET:
		_scuttle(b,-1.,2.86,4.81)
		return
	if b.cross(S.SET):
		_snap_to(b,b.player)
		b.data.origin = b.pos+b.dir*S.REACH
	var p: Vector3 = b.data.origin
	var r := p.distance_to(b.player)
	for i in S.SLAMS.size():
		var at: float = S.SLAMS[i]
		var since := t-at
		if since<0.:
			if since>=-1.:
				if b.cross(at-1.):
					b.sound("tell")
				if b.coaching:b.fx.target(p,S.SLAM_RADIUS,1.+since,Wake.HEAT)
				else:Wake.knuckles(b,1.+since)
			continue
		if since>S.WAVE_TIME:
			continue
		var tag := "anvil A" if i==0 else "anvil B"
		if b.cross(at):
			b.sound("thump")
			b.fx.puff(p+SPLASH_HEIGHT,Wake.FOAM,1.3)
		if since<.45:
			Wake.impact(b,p,since)
		if since<.13 and r<=S.SLAM_RADIUS:
			b.hit(tag,b.pos,SLAM_DAMAGE,false,SLAM_HEIGHT)
		# One contact per slam. Passing a wave with a jump counts as a
		# successful clearance and cannot hit on the back half of the crest.
		var wave := .84+since*S.WAVE_SPEED
		Wake.wave(b,p,wave,since)
		if absf(r-wave)<=.436:
			b.hit(tag,p,WAVE_DAMAGE,false,S.HOP)
	if t>S.SLAMS[1]+.32:
		b.factor = 1.24
		b.tip = "Clear the last wave, then fire."
