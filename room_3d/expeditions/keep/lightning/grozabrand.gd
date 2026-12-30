extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## One physics clock for the pose, hit, recoveries and visible effects.
## The three skills use sword sockets. They never turn into an orphaned
## projectile owned by a staff or bow when the loadout changes.
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const Poses=preload("res://room_3d/expeditions/keep/lightning/action_pose.gd")
const Display=preload("res://room_3d/expeditions/keep/lightning/display.gd")
const Y=Vector3.UP
const LEAP=0
const SLASH=1
const SKY=2
const ACTIONS=["plunge","crescent","tempest"]
const NAMES=["Jump & strike","Thunder Slash","Lightning Strike"]
const COOLDOWN=[4.,6.,18.]
const DAMAGE=[52.,64.,148.]
const END=[.765,.698,1.56]
const FIRE=[.416,.266,1.083]
const ARC_BEGIN=.091
const LAND=.502
const SKY_FEED=.399
const WAVE_SPEED=24.
const WIDTH=2.28
const REACH=8.54
const PULSE=.235
const CD_FLOOR=1.58

var h
var g
var show=Display.new()
var action=-1
var age=0.
var cooling=[0.,0.,0.]
var last=-1
var waiting=-1
var buffer=0.
var fired=false
var fed=false
var entry={}
var target_ref={}
var direction=Vector3.FORWARD
var travel=0.
var air=0.
var wave={}
var hit_after=1.
var victory_time=0.
var results=[]
var starts=[0,0,0]
var burst_count=[0,0,0]
var impact_points=[]
var launch=Vector3.ZERO
var snap_tip=Vector3.ZERO

func build(owner):
	h=owner
	g=h.game
	g.add_child(show)
	show.build(g)

func reset():
	action=-1
	last=-1
	air=0.
	age=0.
	victory_time=0.
	cooling=[0.,0.,0.]
	wave.clear()
	target_ref.clear()
	entry.clear()
	clear_buffer()
	hit_after=1.
	fired=false
	fed=false
	show.reset()
	starts=[0,0,0]
	burst_count=[0,0,0]
	impact_points.clear()
	results.clear()

func clear_buffer():
	waiting=-1
	buffer=0.

func active():
	return action>=0
func locked():
	return active() and not fired and not target_ref.is_empty() and g.flight_valid(target_ref)
func charge():
	if not active():return 0.
	match action:
		LEAP:return .823*smoothstep(.0,.146,age)*(1.-smoothstep(.434,.706,age))
		SLASH:return .762*smoothstep(.0,.178,age)*(1.-smoothstep(.26,.61,age))
		SKY:return (.32*smoothstep(0.,SKY_FEED,age)+.68*smoothstep(SKY_FEED-.03,SKY_FEED+.041,age))*(1.-smoothstep(FIRE[2],1.491,age))
	return 0.

func dim():
	if TrialPrefs.reduced_motion or action!=SKY:return 0.
	return .218*smoothstep(.027,.369,age)*(1.-smoothstep(FIRE[SKY]-.029,FIRE[SKY]+.126,age))

func flash():
	if TrialPrefs.reduced_motion:return 0.
	return .332*(1.-smoothstep(.0,.108,hit_after))

func shake():
	if TrialPrefs.reduced_motion or hit_after>=PULSE:return Vector3.ZERO
	var k=hit_after/PULSE
	var power=.176*pow(1.-k,1.96)
	return Vector3(cos(k*22.),-.85*cos(k*28.+.5),0.)*power

func capture():
	if not g.has_target() or g.boss.ward:return {}
	return {unit=g.aim_unit,stamp=g.aim_stamp,ward=false,locked=true}

func point(ref):
	return ref.unit.target() if ref.unit else g.boss.attack_target()
func radius(ref):
	return ref.unit.radius if ref.unit else g.boss.hit_radius

func ready_label(i):
	return "Ready" if cooling[i]<.001 else ("%.1f s" % cooling[i])

func request(i):
	if g.mode==g.Mode.READY:
		if g.countdown<=.221:
			waiting=i
			buffer=.25
		else:g.message("Wait for the start",.53)
		return
	if not h.fighter.has_grozabrand():
		g.message("Equip Grozabrand   ·   "+("LB + Left" if g.pad.using_pad else "7"),.84)
		return
	if not g.dojo and g.boss.ward:
		g.message("Hit the lock with "+("RT" if g.pad.using_pad else "J"),.65)
		return
	if cooling[i]>.001:
		g.message(NAMES[i]+"   ·   "+ready_label(i),.69)
		return
	if active() and END[action]-age>.213:return
	waiting=i
	buffer=.232

func _begin(i,d):
	entry=Poses.capture(h,i)
	action=i
	last=i
	starts[i]+=1
	fired=false
	fed=false
	age=0.
	air=0.
	travel=0.
	launch=R.flat(h.position)
	clear_buffer()
	h.window=0.
	h.queued=""
	h.unarmed=false
	h.face_time=0.
	h.fighter.clear()
	h.fighter.cooldown=0.
	h.release_again=false
	h.link_queue=false
	target_ref=capture()
	var gap=R.flat(point(target_ref)-h.position) if not target_ref.is_empty() else d
	direction=gap.normalized() if gap.length()>.14 else h.basis.z
	cooling[i]=CD_FLOOR if g.dojo else COOLDOWN[i]
	show.begin_move()
	if i==LEAP:g.cue("surge")
	elif i==SLASH:g.cue("shear")
	else:g.cue("rising")
	g.pad.vibration(.12,.061)

func update(dt,d):
	hit_after+=dt
	victory_time=maxf(0.,victory_time-dt)
	for i in 3:
		cooling[i]=maxf(0.,cooling[i]-dt)
	if active():
		age+=dt
		if age+1.e-5>=END[action]:
			action=-1
			target_ref={}
			h.position.y=0.
			h.fighter.cooldown=0.
	if not g.dojo and not g.boss.alive and g.mode==g.Mode.BATTLE:
		clear_buffer()
		if active():drive(dt)
		else:h.velocity=Vector3.ZERO
		return true
	buffer=maxf(0.,buffer-dt)
	if g.pad.take("change_blade") and not active() and h.move==h.Move.GROUND:
		clear_buffer()
		h.swap_blade()
	for i in 3:
		if g.pad.take(ACTIONS[i]):
			request(i)
			break
	if not h.fighter.has_grozabrand() or (not g.dojo and (g.boss.ward or h.freeze>0.)):
		clear_buffer()
		# A prison can interrupt a charge but can never receive a free hit.
		if active() and not fired:
			action=-1
			h.position.y=0.
			target_ref={}
			show.begin_move()
			cooling[last]=minf(cooling[last],.69)
			g.audio.clear_blade(true)
			g.message("Sealed",.45)
	if buffer>0. and not active() and h.move==h.Move.GROUND and g.mode in [g.Mode.FLOOR,g.Mode.BATTLE]:
		_begin(waiting,d)
	if not active():return false
	if fired and age>=FIRE[action]+.165:
		# Dodge out after contact. The launched wave keeps its own trajectory.
		if (g.pad.edges.has("roll") or g.pad.edges.has("step")) and h.evade_delay<=0. and h.stamina>= (h.ROLL_COST if g.pad.edges.has("roll") else h.STEP_COST):
			action=-1
			h.position.y=0.
			target_ref={}
			return false
	drive(dt)
	return true

func drive(dt):
	var step=Vector3.ZERO
	if locked():
		var chase=R.flat(point(target_ref)-h.position)
		if chase.length()>.04:direction=chase.normalized()
	var face=R.yaw(direction)
	var limit=dt*(16.1+6.23*smoothstep(.0,.084,age))
	h.rotation.y=rotate_toward(h.rotation.y,face,minf(absf(angle_difference(h.rotation.y,face))*(1.-exp(-32.*dt)),limit))
	if action==LEAP:
		var t=clampf((age-ARC_BEGIN)/(LAND-ARC_BEGIN),0.,1.)
		air=1.33*4.*t*(1.-t)
		var u=smoothstep(ARC_BEGIN,FIRE[LEAP],age)
		var prev=smoothstep(ARC_BEGIN,FIRE[LEAP],age-dt)
		var remaining=REACH-travel
		if locked():
			var gap=R.flat(point(target_ref)-h.position)
			remaining=minf(remaining,maxf(0.,gap.length()-radius(target_ref)-1.17))
		elif not target_ref.is_empty():remaining=0.
		var shift=clampf((u-prev)/maxf(.0001,1.-prev),0.,1.)*remaining
		step=direction*shift
		travel+=shift
		if age>=LAND and age-dt<LAND:
			g.cue("land",1.17)
			g.fx.puff(R.flat(h.position),Color("75e0ff"),.71)
	elif action==SLASH:
		step=direction*.535*(smoothstep(.123,.31,age)-smoothstep(.123,.31,age-dt))
	else:
		step=direction*.374*(smoothstep(.966,1.147,age)-smoothstep(.966,1.147,age-dt))
	h.velocity=Vector3.ZERO
	h.position=R.flat(h.position+step+h.impulse*dt).limit_length(h.LIMIT)+Vector3.UP*air
	h.impulse*=exp(-12.*dt)
	g.correct_position()

func pose():
	Poses.perform(h,action,age,entry)

func deal(ref,contact,i,power=1.):
	if ref.is_empty() or not g.flight_valid(ref):return false
	var damage=roundf(DAMAGE[i]*power)
	var foe=ref.unit if ref.unit else g.boss
	var before=foe.hp
	if not foe.hit(damage,contact,0,i,true):return false
	if g.aim_unit==ref.unit:g.hit_timer=.139
	if not g.valid_ally(g.aim_unit) and g.aim_unit:g.clear_aim()
	if results.size()>=48:results.pop_front()
	results.append([i,before-foe.hp,ref.stamp,contact,g.elapsed])
	if not g.boss.alive:victory_time=.514 if i==SKY else .366
	return true

func _available():
	var refs=[]
	if g.dojo or not g.boss.alive or g.boss.ward:return refs
	if not g.boss.immune:refs.append({unit=null,stamp=0,ward=false,locked=true})
	for a in g.boss.summons:
		if g.valid_ally(a):refs.append({unit=a,stamp=a.day,ward=false,locked=true})
	return refs

func burst(i,p,hit):
	burst_count[i]+=1
	if impact_points.size()>=24:impact_points.pop_front()
	impact_points.append(p)
	show.impact(i,p,direction)
	g.cue(["needle","fizz","skyfall"][i])
	g.pad.vibration(([.391,.254,.937][i] if hit else .18),.188 if i==SKY else .09)
	if i==SKY:hit_after=0.

func _plunge(tip):
	var p=tip
	var hit=false
	if locked():
		var where=point(target_ref)
		# The height test rejects a keeper leaping out of reach.
		if R.flat(tip-where).length()<radius(target_ref)+.52 and absf(where.y-tip.y)<radius(target_ref)+1.24:
			hit=deal(target_ref,p,LEAP)
	if not hit:
		p.y=clampf(p.y,.096,1.25)
	burst(LEAP,p,hit)

func _sky():
	var mark=R.flat(h.position+direction*7.33).limit_length(h.LIMIT)+Y*.42
	var hit=false
	var primary=target_ref
	if locked():
		# The light lands on the near surface so that large bodies don't
		# hide the contact burst. The ground ring sits under the same mark.
		mark=point(primary)-direction*radius(primary)*.58
		if R.flat(mark).length()>h.LIMIT:mark=R.flat(mark).limit_length(h.LIMIT)+Y*mark.y
		hit=deal(primary,mark,SKY)
		if hit:
			for other in _available():
				if primary.unit==other.unit:continue
				var pt=point(other)
				if R.flat(pt-mark).length()<=2.72+radius(other):
					deal(other,pt,SKY,.483)
	burst(SKY,mark,hit)

func _slash(tip):
	var f=direction
	var aim=point(target_ref) if locked() else h.position+f*10.+Y*tip.y
	# Aim at standing height. A target jumping backwards should not
	# make the wave climb into empty air long after the target lands.
	if locked() and target_ref.unit==null:aim.y=minf(aim.y,g.boss.aim_y)
	var origin=R.flat(h.position)+Y*tip.y
	var lift=clampf((aim.y-tip.y)/maxf(.05,R.flat(aim-origin).length()),-.51,.58)
	# Travel is independent of the caster after release.
	wave={from=origin,dir=f,across=f.cross(Y),slope=lift,age=0.,depth=.16,leader=1.21,tag={},expiring=-1.}
	g.cue("arcwind")
	g.pad.vibration(.172,.053)

func _sweep(dt):
	var w=wave
	w.age+=dt
	var prev=w.depth
	w.depth=w.leader+w.age*WAVE_SPEED
	var width=WIDTH*(.56+.44*smoothstep(0.,.103,w.age))
	var p=w.from+w.dir*w.depth
	p.y=clampf(p.y+w.depth*w.slope,.396,5.4)
	if w.expiring<0.:
		var impact=false
		for ref in _available():
			var tag=ref.unit.get_instance_id() if ref.unit else 0
			if w.tag.has(tag):continue
			var q=point(ref)
			var side=w.across.dot(q-w.from)
			var r=radius(ref)+.157
			if absf(side)>width+r:continue
			var nearest=clampf(side/width,-1.,1.)
			var curve=Display.bend(nearest,width)
			var along=w.dir.dot(q-w.from)
			var past=clampf(along+curve,prev,w.depth)
			var spot=w.from+w.dir*(past-curve)+w.across*width*nearest
			spot.y=clampf(w.from.y+past*w.slope,.396,5.4)+nearest*.224
			if q.distance_to(spot)>r:continue
			if deal(ref,spot,SLASH):
				w.tag[tag]=true
				if not impact:burst(SLASH,spot,true)
				else:show.impact(SLASH,spot,w.dir)
				impact=true
		if impact or R.flat(p).length()>=h.LIMIT+1.74 or w.age>1.12:w.expiring=w.age
	var fade=1. if w.expiring<0. else 1.-smoothstep(w.expiring,w.expiring+.116,w.age)
	if fade<=.001:wave={}
	else:show.crescent(p,w.dir,w.across,width,fade,w.age)

func resolve(dt):
	show.prepare(dt)
	if active():
		var rig=h.fighter.rig
		var tip=rig.weapon.to_global(rig.edge_tip)
		var root=rig.weapon.to_global(Y*.242)
		if action==SKY and not fed and age>=SKY_FEED:
			fed=true
			g.cue("feed")
			g.pad.vibration(.342,.085)
		show.trace(action,age,root,tip,charge(),age-SKY_FEED)
		if not fired and age>=FIRE[action]:
			snap_tip=tip
			match action:
				LEAP:_plunge(tip)
				SLASH:_slash(tip)
				SKY:_sky()
			fired=true
	if not wave.is_empty():_sweep(dt)
	show.finish()
