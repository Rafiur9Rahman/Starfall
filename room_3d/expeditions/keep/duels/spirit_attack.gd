extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## A spirit is a single shootable actor from launch to impact. Its final
## heading is recorded once so a sidestep actually opens a path to the lamp.
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const Y=Vector3.UP
const EXIT_TIME=.73
const LOCK_TIME=.70
const CHARGE_SPEED=14.45
const BITE=.73
const LIGHT_RADIUS=1.075
const LAUNCH_HEIGHT=1.14
const RANGE_LIMIT=12.87
const DAMAGE=15.
const REACH=6.2
var depart=Vector3.ZERO
var goal=Vector3.ZERO
var ready=0.
var lane_start=Vector3.ZERO
var axis=Vector3.FORWARD
var travel=0.
var past=0.
var active=false
var locked=false
var marked=false
var passed_player=false
var color=E.MINT
var first=true
var slotted=false
var wait=0.
var lined=false
var intercept=Vector3.ZERO

func setup(spawn,dest,delay,lead):
	depart=spawn
	goal=dest
	first=lead
	ready=maxf(EXIT_TIME,delay)
	wait=0.
	locked=false
	active=false
	passed_player=false
	marked=false
	lined=false
	travel=0.
	slotted=true

static func finish_on_rim(from,dir):
	var proj=from.dot(dir)
	return from+dir*(sqrt(maxf(.001,proj*proj+RANGE_LIMIT*RANGE_LIMIT-from.length_squared()))-proj)

static func hit_segment(a,b,p,r):
	return p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,a,b))<=r*r

func step(s,dt):
	var boss=s.keeper
	var hero=boss.hero
	var lamp=R.flat(boss.lamp_point())
	var fx=boss.fx
	var clock=s.life
	if not slotted:
		setup(s.point+Y*LAUNCH_HEIGHT,s.point,1.,false)
	var u=clampf(clock/EXIT_TIME,0.,1.)
	if u<1.:
		var p=depart.lerp(goal+Y*LAUNCH_HEIGHT,smoothstep(0.,1.,u))
		s.point=R.flat(p)
		s.aim_y=p.y+1.32*sin(PI*u)
		s.facing=R.yaw(goal-R.flat(depart))
		# Trail from the rack. It does not hurt during flight.
		var tail=maxf(0.,u-.135)
		var prev=depart.lerp(goal+Y*LAUNCH_HEIGHT,smoothstep(0.,1.,tail))+Y*1.32*sin(PI*tail)
		fx.line(prev,s.target(),.205,Color(E.MINT,.31))
		fx.glow(s.target(),.93,Color(E.MINT,.46))
		return
	if boss.cage or hero.freeze>0. or boss.data.get("latched",false):
		wait+=dt
		# Never spend a warning while the hook is still in control.
		ready=maxf(ready,clock-wait+.24)
	var timer=clock-wait-ready
	s.aim_y=LAUNCH_HEIGHT+.138*sin(s.index+clock*4.6)
	if timer<0.:
		# Move the lead spirit opposite the player for an achievable first
		# parry. After lock there is no correction, even for moving players.
		var offset=goal
		if first:
			var v=(boss.floor_pos-lamp).normalized()
			if v.length_squared()>.6:
				offset=(boss.floor_pos+v*REACH).limit_length(11.36)
		s.steer(offset,dt,5.6)
		s.facing=R.yaw(boss.floor_pos-s.point)
		if boss.coaching:fx.arc(s.point+Y*.07,.527,.049,Color(E.MINT,.82))
		return
	if not locked:
		locked=true
		lane_start=s.point
		var path=boss.floor_pos-lane_start
		axis=path.normalized() if path.length()>.08 else R.direction(s.facing)
		s.facing=R.yaw(axis)
		var past_hero=(lamp-boss.floor_pos).dot(axis)
		# A shot from behind the boss cannot earn a free stagger.
		past=path.length()
		marked=past_hero>.38 and past>BITE
		lined=marked and hit_segment(lane_start,finish_on_rim(lane_start,axis),lamp,LIGHT_RADIUS)
		# Cache the actual lamp crossing so idle sway cannot invalidate a
		# golden lane. A red lane can never pick up a counter by accident.
		intercept=lane_start+axis*maxf(.04,(lamp-lane_start).dot(axis))
		color=E.GOLD if lined else E.ROSE
		if lined:boss.game.cue("align")
		else:boss.game.cue("tell",1.061)
		if lined:
			boss.tip="Gold path   ·   Dodge to break the lantern"
			if boss.coaching:boss.game.pop(boss.lamp_point()+Y*.33,"Bait!",E.GOLD)
	if timer<LOCK_TIME:
		var progress=timer/LOCK_TIME
		if boss.coaching:
			var head=finish_on_rim(lane_start,axis)
			if lined:head=intercept
			fx.lane(lane_start,head,BITE*.89,color,progress)
			for j in 5:
				var v=lane_start.lerp(head,fposmod(.2*j+timer*.61,1.))+Y*.104
				var lat=axis.cross(Y)*.235
				fx.tri(v+axis*.241,v-axis*.195+lat,v-axis*.195-lat,color)
			fx.arc(s.target(),.753,.083,color,0.,TAU*progress,24,fx.cam.global_basis.z)
		elif lined:fx.glow(boss.lamp_point(),1.02,Color(E.GOLD,.44))
		fx.glow(s.target(),.76+.41*progress,Color(color,.48))
		if boss.coaching and lined:
			fx.arc(lamp+Y*.101,LIGHT_RADIUS,.117,E.GOLD)
			fx.arc(boss.lamp_point(),.714,.087,E.GOLD,0.,TAU,27,fx.cam.global_basis.z)
		return
	if not active:
		active=true
		boss.game.cue("slash",1.31)
	var previous=s.point
	travel+=dt*CHARGE_SPEED
	s.point=lane_start+axis*travel
	var range_to_lamp=(intercept-s.point).dot(axis)
	var rise=smoothstep(0.,1.,1.-maxf(0.,range_to_lamp-.5)/2.7) if lined else 0.
	s.aim_y=lerpf(LAUNCH_HEIGHT,boss.lamp_point().y,rise)
	var tip=s.target()
	if boss.coaching and lined and range_to_lamp>.1:
		fx.line(tip,boss.lamp_point(),.044,Color(E.GOLD,.767))
		fx.arc(boss.lamp_point(),.724,.083,E.GOLD,0.,TAU,22,fx.cam.global_basis.z)
		fx.band(s.point+Y*.089,lamp+Y*.089,.13,Color(E.GOLD,.917))
	if fx.enabled and not TrialPrefs.reduced_motion:
		var side=axis.cross(Y)
		for trail in [-1.,1.]:
			var wake=[]
			for j in 10:
				var fraction=j/9.
				var width=fraction*(1.-.884*fraction)
				var angle=fraction*6.43-clock*9.3
				var pt=tip-axis*minf(2.89,travel)*fraction+(side*cos(angle)+Y*sin(angle))*width*1.529*trail
				pt.y=lerpf(pt.y,LAUNCH_HEIGHT,fraction*fraction*.677)
				wake.append(pt)
			fx.aura(wake,.173,Color(color,.34),.867)
			fx.filament(wake,.058,Color(color,.87))
			fx.glyph(wake.back(),.083,E.MINT)
	fx.line(tip-axis*minf(1.94,travel),tip,.257,Color(color,.66))
	fx.line(tip-axis*minf(1.53,travel),tip,.089,E.WHITE)
	fx.glow(tip,.897,Color(color,.36))
	if not passed_player and hit_segment(previous,s.point,boss.floor_pos,BITE):
		passed_player=true
		if hero.position.y<1.129:
			var bypass=hero.invulnerable()
			hero.hit(DAMAGE,previous,true)
			if not bypass:
				s.despawn(true)
				return
	if lined and travel>=past and range_to_lamp<=.47 and hit_segment(previous,s.point,intercept,.52):
		fx.line(tip,boss.lamp_point(),.29,E.WHITE)
		boss.break_lantern()
		return
	if s.point.length()>=RANGE_LIMIT or travel>2.*RANGE_LIMIT or clock-wait>s.SPIRIT_LIFETIME:
		s.despawn(true)
