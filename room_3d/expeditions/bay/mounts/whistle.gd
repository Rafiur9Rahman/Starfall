extends RefCounted
## The same whistle used at Orchard Stables. This test saves nothing.
## At the landing a companion waits for a second, deliberate boarding input.
## In the bay the rider transfers while the old saddle is still present.
const Weave=preload("res://room_3d/expeditions/bay/mounts/weave.gd")
const Landing=preload("res://room_3d/expeditions/bay/mounts/jetty.gd")
const Horse=preload("res://room_3d/trail_horse.gd")
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const PAD=["cycle","staff","bow","sword"]
const KEYS=["sword","bow","staff","horse"]
const MATES=["Ripplefin","Moonray","Azure Drake","Honey"]
const ARMS=["Grozabrand","Shortbow","Nightfall"]
const BASE=Vector3(-1.08,.495,.24)
const HOOVES=Vector3(-3.08,.495,-.37)
const UP=Vector3.UP
const HOP=.76
const ARRIVAL=1.08
const TRANSFER=1.68
const HORSE=3
var g
var h
var landing=Landing.new()
var horse=Horse.new()
var weaves=[]
var walker=-1
var fading=-1
var phase=.0
var fade=.0
var last_q=.0
var arriving=.0
var aboard=false
var riding=false
var hunt=false
var hop=.0
var panel_time=.0
var stand_time=.0
var side=1.
var incoming=-1
var swap_age=.0
var view=.0
var offset=.0
var dot=.0
var stance=.185
var inspect=false
var inspection=.0
var cast_age=100.
var focus=Vector3(-.48,1.,-.31)
var hint=""
var notice=.0
var pipe
var whistling=false

func build(game):
	g=game
	h=g.hero
	g.add_child(landing)
	landing.build(g)
	landing.add_child(horse)
	horse.build(g.k,1)
	pipe=g.k.group(landing,"Orchard whistle")
	var brass=Color("f6c150")
	g.k.rod(pipe,Vector3.ZERO,Vector3(.0,.0,.138),.023,brass,10)
	g.k.rod(pipe,Vector3(.0,.0,.074),Vector3(.0,.0,.119),.029,Color("6c5137"),10)
	g.k.ball(pipe,Vector3(.0,.0,.15),Vector3(.046,.053,.049),brass)
	g.k.star(pipe,Vector3(.0,.0,.199),.033,Color("2f819c"))
	g.k.batch(pipe)
	for id in 4:
		var entry=Weave.new()
		entry.setup(id,horse if id==HORSE else h.bodies[id])
		weaves.append(entry)
	reset()

func reset():
	pipe.hide()
	whistling=false
	h.formation.reset()
	for w in weaves:w.restore()
	if incoming>=0:h.bodies[incoming].hide()
	landing.hide()
	horse.hide()
	walker=-1
	fading=-1
	incoming=-1
	hint=""
	swap_age=0.
	panel_time=0.
	stand_time=0.
	arriving=0.
	fade=.0
	hop=.0
	notice=.0
	cast_age=100.
	inspection=.0
	inspect=false
	aboard=false
	hunt=false
	riding=false
	phase=.0
	offset=.0
	view=.0
	dot=.0
	stance=.185
	if h.fighter.rig and is_instance_valid(h.fighter.rig.weapon):
		h.fighter.rig.weapon.show()
		_show_glove(true)

func start():
	reset()
	g._change_mode(g.Mode.PIER)
	g.training=true
	g.practice=false
	g.preview_enemy=false
	g.stage.battle=false
	g.stage.set_site(g.sunrise if g.light_override else 0)
	for foe in g.lineup:foe.hide()
	g.fx.reset()
	g.popups.clear()
	g.flash=0.
	g.fish.configure(true)
	h.show()
	h.position=BASE
	h.reset(g.chosen,false)
	h.rotation.y=.26
	h.model.transform=Transform3D.IDENTITY
	h.model.leave_saddle()
	for body in h.bodies:body.hide()
	landing.show()
	equip(h.BOW)
	focus=Vector3(-.52,1.07,.02)
	landing.shade.position=BASE+UP*.006
	g.fx.begin()
	_update(.001)
	g.fx.end()
	g._paint(.0)
	g.reset_physics_interpolation()

func _say(label):
	hint=label
	notice=1.18

func equip(id):
	if hop>0. or aboard:
		_say("Dismount to draw a weapon")
		return
	h.formation.reset()
	var f=h.fighter
	f.select(id,true)
	f.shield=false
	f.cooldown=0.
	f.raised=0.
	h.formation.play(f)
	if not g.preparing:g.cue("equip",1.04+.07*id)

func call_mate(id):
	if id<0 or id>HORSE or hop>0. or aboard:
		_say("Dismount to change companions")
		return
	# A fast change during a previous call retires its two overrides.
	if fading>=0:
		weaves[fading].restore()
		weaves[fading].root.hide()
	fading=walker
	fade=.0
	last_q=phase
	walker=-1 if id==walker else id
	phase=.0
	arriving=.0
	cast_age=.0
	whistling=true
	notice=.0
	inspect=false
	if not g.preparing:
		g.pad.vibration(.122,.09)

func _read_combo():
	var pad=g.pad
	if not (pad.pressed("boost") or pad.edges.has("boost")):return -1
	var result=-1
	var sequence=PAD if pad.using_pad else KEYS
	for i in 4:
		if pad.take(sequence[i]) and result<0:result=i
	return result

func _board(battle):
	if hop>0.:return
	if walker<0:
		call_mate(g.chosen)
		return
	if phase<.999:
		_say("Let "+MATES[walker]+" reach you")
		return
	notice=.0
	inspect=false
	hunt=battle
	hop=.001
	riding=not aboard
	h.formation.reset()
	h.fighter.sound.silence()
	g.cue("jump" if riding else "step",1.08)

func tick_pier(dt):
	var pad=g.pad
	var cmd=g.click_command
	g.click_command=""
	if cmd=="back" or pad.take("pause") or pad.take("glide") or pad.take("step"):
		if aboard and hop<=0.:_board(false)
		else:
			g.gallery()
			g.cue("menu",.89)
			return
	var index=_read_combo()
	if cmd.begins_with("call"):index=int(cmd.right(1))
	if index>=0:call_mate(index)
	elif pad.take("jump") or pad.take("accept") or cmd=="ride":_board(false)
	elif (pad.take("roll") or cmd=="go") and walker in [0,1,2]:_board(true)
	elif pad.take("zoom") or cmd=="close":
		inspect=not inspect and not aboard and hop==0.
	elif pad.take("home"):
		offset=.0
		inspect=false
	elif not pad.pressed("boost"):
		for i in 3:
			if pad.take(KEYS[i]) or cmd=="item"+str(i):
				equip(i)
				break
		if pad.take("cycle"):equip((h.fighter.gear+1)%3)
	offset=clampf(offset-pad.spin.x*dt*2.,-.86,.86)
	_update(dt)

func _update(dt):
	notice=maxf(.0,notice-dt)
	arriving+=dt
	fade+=dt
	cast_age+=dt
	if whistling and cast_age>=.138:
		whistling=false
		if not g.preparing:g.cue("recall" if walker<0 else "call",[1.14,1.06,.91,1.][walker] if walker>=0 else 1.)
	landing.tick(g.time)
	landing.hooves.hide()
	if fading>=0:
		var q=last_q*(1.-smoothstep(.0,.46,fade))
		_stand(fading,q,dt)
		if q<.001:fading=-1
	if walker>=0:
		var old=phase
		phase=smoothstep(.125,ARRIVAL,arriving)
		_stand(walker,phase,dt)
		if old<.999 and phase>=.999:
			if not g.preparing:
				g.cue("chime",.99+.078*walker)
				g.pad.vibration(.16,.091)
	if hop>0.:
		hop+=dt
		if hop>=HOP and walker==HORSE:
			aboard=riding
			hop=.0
			if not aboard:
				h.model.leave_saddle()
				equip(h.fighter.gear)
			g.cue("land",1.15)
		elif hop>=HOP+.187:
			var fight=hunt
			g.chosen=walker
			g.begin(not fight)
			return
	_actor(dt)
	_shot(dt)

func _stand(id,q,dt):
	if id==HORSE:
		horse.position=HOOVES+Vector3(-.13,0.,-.64)*(1.-q)
		horse.rotation.y=.824
		horse.pose(dt,1.18*sin(q*PI))
		landing.hooves.visible=q>.01
		landing.hooves.position=horse.position+UP*.007
		landing.hooves.rotation.y=horse.rotation.y
		landing.hooves.scale=Vector3(.64,1.,1.39)*maxf(.03,q)
	else:
		var here=Vector3([1.87,2.18,2.17][id]+.63*(1.-q),.012+.043*sin(g.time*2.44)-.41*(1.-q),-.18-.96*(1.-q))
		_sail(id,here,[-.72,-.54,-.864][id],.116+.38*(1.-q),dt)
	weaves[id].reveal(g.fx,q,g.time)

func _sail(id,place,angle,speed,dt):
	var body=h.bodies[id]
	var creature=h.creatures[id]
	var beat=g.time*[3.3,2.44,3.71][id]
	body.global_transform=Transform3D(Basis(UP,angle),place)
	if id==0:creature.leap_pose(.0,.0)
	if id==2:
		creature.flight_pose(.0,.0,.0)
		creature.aim_pose(.0,false,dt,false)
	else:creature.float_pose=.0
	creature.animate(g.time,beat,speed,.0,.0,.0,.0)
	h.saddles[id].flow(beat,speed)

func _actor(dt):
	var f=h.fighter
	var r=h.model
	var lifting=aboard or hop>0.
	var u=clampf(hop/HOP,0.,1.)
	var t=1. if aboard else .0
	if hop>0.:t=smoothstep(.05,.962,u) if riding else 1.-smoothstep(.05,.962,u)
	var jump=sin(PI*u)
	var angle=-.17 if f.gear==1 else .28
	if f.gear==0:angle=.48 if walker==HORSE else -.35
	stance=lerp_angle(stance,angle,1.-exp(-dt*8.6))
	var yaw=stance
	var pos=BASE
	if lifting:
		var companion=weaves[walker].root
		pos=BASE.lerp(companion.global_position,t)+UP*jump*(.784 if walker==HORSE else 1.04)
		yaw=lerp_angle(yaw,companion.global_rotation.y,t)+jump*(-.9 if walker==HORSE else 1.34)
	r.global_transform=Transform3D(Basis(UP,yaw),pos)
	landing.shade.visible=t<.72
	landing.shade.scale=Vector3(.86,1.,.62)*maxf(.08,1.-t)
	pipe.hide()
	if lifting and walker==HORSE:
		_show_glove(false)
		r.ride_pose(dt,horse,t,Vector3.ZERO,1.)
		f.rig.weapon.hide()
		if f.rig.palm_gesture:f.rig.palm_gesture.hide()
		f.effects.hide()
		return
	r.pose(dt,0.,0.)
	f.advance(dt*(1.3 if f.gear==1 else 1.))
	f.pose(dt,true,false)
	_show_glove(true)
	f.rig.weapon.visible=f.gear!=1 or f.rig.summon.progress>.001
	if f.gear==0:
		# Relax the wrist at the landing to show the two cutting edges.
		var twist=Basis(UP,1.16)
		f.rig.weapon.basis=f.rig.weapon.basis*twist
		f.rig.grip.global_basis=f.rig.weapon.global_basis
	if t>.0:
		r._hips.position=r._hips.position.lerp(h.saddles[walker].rider_at,t)
		r._body.rotation.x+=.14*t
		for j in 2:
			var sign_x=-1. if j==0 else 1.
			var leg=Basis(Quaternion(Vector3.DOWN,Vector3(.299*sign_x,-.138,.088).normalized()))
			var foot=Basis(Quaternion(Vector3.DOWN,Vector3(.04*sign_x,-.211,-.085).normalized()))
			r._thighs[j].quaternion=r._thighs[j].quaternion.slerp(leg.get_rotation_quaternion(),t)
			r._shins[j].quaternion=r._shins[j].quaternion.slerp((leg.inverse()*foot).get_rotation_quaternion(),t)
			r._boots[j].quaternion=r._boots[j].quaternion.slerp(foot.inverse().get_rotation_quaternion(),t)
			r._tails[j].rotation.y=.51*sign_x*t
			r._tails[j].scale.y=1.-.51*t
		if r._garment.trailing_back:r._cape.rotation.x=.79*t
	var watch=sin(PI*clampf(cast_age/1.36,0.,1.))
	r._head.rotation.y+=(-.53 if walker==HORSE else .42)*watch
	if not lifting and cast_age<.74:_gesture(f,r)
	f.present(dt,g.fx.enabled)
	h.formation.tick(f,g.fx,dt)
	if f.has_grozabrand() and g.fx.enabled:f.rig.weapon.illuminate(g.cam,g.time,.12)

func _show_glove(shown):
	var rig=h.fighter.rig
	if is_instance_valid(rig.grip):rig.grip.visible=shown
	if is_instance_valid(rig.knuckle):rig.knuckle.visible=shown
	for mitten in rig.mittens:mitten.visible=not shown

func _gesture(f,r):
	var blend=smoothstep(.0,.17,cast_age)*(1.-smoothstep(.43,.73,cast_age))
	var hand=1-f.rig.hand
	var s=1. if hand==1 else -1.
	var shoulder=r._arms[hand]
	var elbow=r._elbows[hand]
	var home=elbow.position
	var wrist=shoulder.position+shoulder.basis*(home+elbow.basis*(Vector3.DOWN*r.WRIST))
	shoulder.position+=Vector3(-s*.054,.057,.111)*blend
	var at=Vector3(.09*s,.361,.364)
	var goal=f.rig._reach(hand,wrist.lerp(at,blend),Vector3(s,-1.,.1))
	pipe.visible=blend>.055
	pipe.global_transform=r._body.global_transform*Transform3D(Basis(UP,s*.31),goal+Vector3(-s*.031,.025,.003))
	pipe.scale=Vector3.ONE*maxf(.02,blend)
	if not g.fx.enabled:return
	for j in 2:
		var u=(cast_age-.165-j*.145)/.367
		if u<=0. or u>=1.:continue
		var p=pipe.to_global(Vector3(.0,.0,.22))+Vector3(s*.17,.42,.24)*u
		g.fx.glyph(p,.093*sin(PI*u),Color("fff0ac"))

func _shot(dt):
	view=lerp_angle(view,offset,1.-exp(-dt*8.7))
	var wide=maxf(1.,1.7*g.ui.h/maxf(g.ui.w,1.))
	var focus_point=Vector3(-.62,1.09,.02)
	var distance=5.96
	if walker==HORSE:
		focus_point=Vector3(-1.98,1.16 if not aboard else 1.44,.0)
		distance=6.18
	elif walker>=0:
		focus_point=Vector3(.88,.687,-.19)
		distance=7.98 if walker==1 else 7.32
	var t=1.-exp(-dt*4.89)
	inspection=lerpf(inspection,1. if inspect else 0.,t)
	dot=lerpf(dot,distance,t) if dot>0 else distance
	focus=focus.lerp(focus_point,t)
	var aim=focus.lerp(BASE+UP*.813,inspection)
	var slope=lerpf(.339,.142,inspection)
	g.cam.position=aim+(R.direction(view)*cos(slope)+UP*sin(slope))*lerpf(dot,4.11,inspection)*wide
	g.cam.fov=37.
	g.cam.look_at(aim)

func sea_input(dt):
	# Preserve RB on its own as the swim boost. Only a chord calls an animal.
	var pad=g.pad
	var request=_read_combo()
	if pad.take("tonic") and request<0:request=(g.chosen+1)%3
	panel_time=maxf(.0,panel_time-dt)
	stand_time=stand_time+dt if pad.pressed("boost") and pad.sticks.length()<.23 and h.motion.state==h.motion.State.SWIM else .0
	if stand_time>.17:panel_time=.24
	if request>=0:
		if incoming>=0:pass
		elif h.motion.state!=h.motion.State.SWIM or h.rising_leap:
			g.message("Whistle at the surface",.94)
		elif request==HORSE:g.message("Honey waits at Whistle Pier",1.26)
		elif request==g.chosen:g.message("Already riding "+MATES[request],.93)
		else:
			var right=R.direction(h.motion.heading+PI*.5)
			side=-1. if right.dot(h.position)>3. else 1.
			incoming=request
			swap_age=0.
			panel_time=.0
			g.cue("call",[1.14,1.06,.91][request])
			g.pad.vibration(.126,.11)
	if incoming>=0:
		# A jump or dive takes priority if the rider has not left their saddle.
		if swap_age<.86 and (pad.edges.has("jump") or pad.edges.has("step")):
			stop_swap()
			return
		for key in ["jump","step","tonic","roll"]:pad.take(key)

func stop_swap():
	if incoming<0:return
	weaves[incoming].restore()
	weaves[h.id].restore()
	h.frame.show()
	h.bodies[incoming].hide()
	h.model.global_position=h.frame.global_position
	swap_age=.0
	incoming=-1

func show_swap(dt):
	if incoming<0:return
	if h.motion.state!=h.motion.State.SWIM:
		stop_swap()
		return
	swap_age+=dt
	var u=clampf((swap_age-.869)/.714,.0,1.)
	var t=smoothstep(.0,1.,u)
	var q=smoothstep(.073,.91,swap_age)
	var old=1.-smoothstep(.996,TRANSFER,swap_age)
	var right=R.direction(h.motion.heading+PI*.5)*side
	var centre=h.frame.global_position
	var start=centre-right*3.31*t
	var beside=centre+right*(3.31*(1.-t))+.31*(1.-q)*Vector3.DOWN
	var yarn=sin(PI*u)
	h.frame.global_position=start
	h.model.global_position=centre+UP*(.86*yarn)
	h.model.rotation.z+=.104*side*yarn
	_sail(incoming,beside,h.motion.heading,h.motion.pace,dt)
	weaves[incoming].reveal(g.fx,q,g.time)
	weaves[h.id].reveal(g.fx,old,g.time)
	if swap_age>=TRANSFER:
		var next=incoming
		stop_swap()
		g.switch_swimmer(next)
