extends SceneTree
## Input-level test host. Godot maps device 97 through the actual workshop
## bindings. A manual fixed tick also lets us probe a single landing frame.
const DT=1./60.
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const A=JOY_BUTTON_A
const B=JOY_BUTTON_B
const X=JOY_BUTTON_X
const Y=JOY_BUTTON_Y
const START=JOY_BUTTON_START
const VIEW=JOY_BUTTON_BACK
const RB=JOY_BUTTON_RIGHT_SHOULDER
const LB=JOY_BUTTON_LEFT_SHOULDER
const LT=JOY_AXIS_TRIGGER_LEFT
const RT=JOY_AXIS_TRIGGER_RIGHT
const RIGHT=JOY_BUTTON_DPAD_RIGHT
const LEFT=JOY_BUTTON_DPAD_LEFT
const UP=JOY_BUTTON_DPAD_UP
const DOWN=JOY_BUTTON_DPAD_DOWN
const PAD=97
var g
var ticks=0
var passed=0
var errors=[]
func _initialize():
	call_deferred("run")

func boot():
	Input.use_accumulated_input=false
	g=load("res://room_3d/expeditions/bay/arena.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)

func send(e):
	e.device=0 if e is InputEventKey else PAD
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func button(key,down=true):
	var e=InputEventJoypadButton.new()
	e.button_index=key
	e.pressed=down
	e.pressure=1.0 if down else 0.
	send(e)

func trigger(axis,strength):
	var e=InputEventJoypadMotion.new()
	e.axis=axis
	e.axis_value=strength
	send(e)

func type_key(key,down=true):
	var e=InputEventKey.new()
	e.keycode=key
	e.physical_keycode=key
	e.key_label=key
	e.window_id=root.get_window_id()
	e.pressed=down
	# Send physical keys through the test viewport. Maintain the held-key
	# state separately for polling, using the actual project's InputMap.
	for action in InputMap.get_actions():
		if not action.begins_with("star_bay_"):continue
		if e.is_action_pressed(action):Input.action_press(action)
		elif e.is_action_released(action):Input.action_release(action)
	root.push_input(e,true)

func walk(v):
	for i in 4:
		var x=[-v.x,v.x,-v.y,v.y][i]
		var s="star_bay_"+["left","right","up","down"][i]
		if x>0.:Input.action_press(s,x)
		else:Input.action_release(s)

func tick(n=1):
	for i in n:
		g._physics_process(DT)
		ticks+=1

func tap(key):
	button(key)
	tick()
	button(key,false)
	tick()

func key_tap(key):
	type_key(key)
	tick()
	type_key(key,false)
	tick()

func start(id,move=-1,safe=true):
	walk(Vector2.ZERO)
	g.gallery()
	g.select_page(id)
	g.begin(false,safe,move)
	for j in 100:
		if g.mode!=g.Mode.READY:break
		tick()

func check(ok,label):
	if ok:passed+=1
	else:
		errors.append(label)
		print("FAIL at ",ticks," mode ",g.Mode.keys()[g.mode],": ",label)

func done():
	print("INTEGRATION • ",passed," passed • ",errors.size()," failed • ",ticks," fixed gameplay ticks")
	if errors.size():print(errors)
	g.close_arena()
	quit(int(not errors.is_empty()))

func clean():
	walk(Vector2.ZERO)
	for a in g.pad.BINDS:Input.action_release("star_bay_"+a)
	g.pad.flush()
	g.pad.held_block.clear()

func bay(id):
	clean()
	g.gallery()
	g.select_page(id)
	g.begin(true)
	tick()

func controls():
	tick(2)
	check(g.mode==g.Mode.GALLERY and g.chosen==0,"Starts on Ripplefin")
	check(g.fish.active.size()==24,"Three shoals of eight")
	type_key(KEY_RIGHT)
	tick(10)
	type_key(KEY_RIGHT,false)
	tick()
	check(g.chosen==1,"One held key moves just one slot initially")
	tap(RIGHT)
	check(g.chosen==2,"D-pad moves right")
	tap(RIGHT)
	check(g.chosen==0,"D-pad wraps")
	tap(LEFT)
	check(g.chosen==2,"D-pad wraps back")
	tap(VIEW)
	check(g.mode==g.Mode.GUIDE,"View opens controls")
	tap(B)
	tap(RB)
	check(g.mode==g.Mode.DRILLS,"RB opens attack drills from shelf")
	tap(DOWN)
	tap(A)
	tick(98)
	check(g.drill==1 and g.boss.index==1 and g.practice and g.chosen==2,"Chosen drill with correct creature and no defeat")
	tap(START)
	check(g.mode==g.Mode.PAUSED,"Start pauses")
	var saved=[g.boss.age,g.time,g.hero.position,g.hero.hp]
	tick(85)
	check(saved==[g.boss.age,g.time,g.hero.position,g.hero.hp],"Pause freezes simulation")
	tap(B)
	check(g.mode==g.Mode.BATTLE,"B resumes")
	tap(VIEW)
	tap(B)
	check(g.mode==g.Mode.PAUSED,"Back from controls keeps pause")
	tap(DOWN)
	tap(DOWN)
	tap(A)
	check(g.mode==g.Mode.GALLERY,"Leave drill for mount shelf")
	tap(Y)
	check(g.mode==g.Mode.READY and g.practice and g.drill==-1,"Y starts practice")
	tick(94)
	check(g.boss.active and g.has_target(),"Battle can lock opening target")
	g.hero.hit(150.,Vector3.ZERO,true,"test")
	check(g.hero.hp==1,"Practice protects at 1 HP")
	tap(Y)
	check(g.hero.hp==43. and g.hero.tonic==0,"Single tonic")
	tick(75)
	tap(Y)
	check(g.hero.tonic==0 and g.hero.hp<=43.,"No second tonic")
	key_tap(KEY_ESCAPE)
	check(g.mode==g.Mode.PAUSED,"Escape opens pause")
	g.dispatch("2")
	tap(B)
	check(g.mode==g.Mode.LEAVE and g.menu==1,"Exit asks before closing")
	tap(B)
	key_tap(KEY_ENTER)
	check(g.training and g.mode==g.Mode.BATTLE,"Enter begins free swim")
	var id=g.hero.id
	tap(Y)
	check(g.wh.incoming==(id+1)%3 and g.chosen==id,"Y calls the next mount before transferring")
	tick(105)
	check(g.chosen==(id+1)%3 and g.hero.id==g.chosen,"Y rotates the mount on the water")
	var old=g.assist
	tap(LB)
	check(g.assist!=old,"LB toggles circling")
	tap(LB)
	tap(JOY_BUTTON_LEFT_STICK)
	check(g.zoom_index==1,"Camera distance")
	tap(JOY_BUTTON_LEFT_STICK)
	tap(JOY_BUTTON_LEFT_STICK)
	type_key(KEY_LEFT)
	tick(65)
	type_key(KEY_LEFT,false)
	tick(25)
	check(absf(g.camera_yaw)>1.72,"Camera orbit")
	tap(JOY_BUTTON_RIGHT_STICK)
	tick(49)
	check(absf(angle_difference(g.camera_yaw,0.))<.01,"Recenter")
	g._on_pad(97,false)
	check(g.mode==g.Mode.BATTLE,"QA ignores physical device removal")
	tap(A)
	check(g.hero.motion.jumps==1 and g.hero.motion.air>.0,"Jump")
	tap(Y)
	check(g.chosen==(id+1)%3,"Cannot magic-switch mid-jump")
	tick(75)
	tap(START)
	var before=g.route_on
	g.dispatch("4")
	check(g.route_on!=before,"Training gates can be disabled")
	g.dispatch("4")
	g.dispatch("7")
	check(g.sunrise==1 and g.stage.number==1,"Light preset")
	g.dispatch("7")
	g.dispatch("7")
	var prior_rumble:bool = g.TrialPrefs.rumble
	g.dispatch("9")
	check(g.TrialPrefs.rumble!=prior_rumble,"Trial rumble toggle")
	g.dispatch("9")
	check(g.TrialPrefs.rumble==prior_rumble,"Trial rumble restored")
	g.dispatch("3")
	check(not g.training and not g.practice,"Pause switches into regular hunt")
	clean()
	g.gallery()
	tap(X)
	tick(94)
	check(g.mode==g.Mode.BATTLE and g.boss.active and not g.practice,"X starts a regular hunt")
	trigger(RT,1.)
	tick(33)
	tap(START)
	trigger(RT,0.)
	tap(B)
	tick(56)
	check(g.hero.fighter.shot.is_empty() and g.hero.last_fire<0.,"No shot when pausing a draw")
	g.hero.hp=1.
	g.hero.hit(1.,Vector3.ZERO,true,"test")
	tick()
	check(g.mode==g.Mode.LOSS,"Defeat ends regular hunt")
	tap(A)
	tick(92)
	check(g.hero.hp==120 and g.boss.hp==g.boss.max_hp and g.hero.tonic==1,"Rematch resets both health pools")
	g.boss.take_blow(900.,g.boss.attack_target(),1,0,true)
	tick()
	check(g.mode==g.Mode.WIN,"Win")
	tap(DOWN)
	tap(A)
	check(g.mode==g.Mode.GALLERY and not g.boss.visible and g.hero.frame.visible,"No defeated enemy left in showcase")

func manoeuvres(id):
	bay(id)
	var h=g.hero
	var m=h.motion
	var label=R.MOUNTS[id]+" "
	walk(Vector2.UP)
	tick(60)
	check(absf(h.velocity.length()-R.CRUISE[id])<.04,label+"cruise")
	button(RB)
	tick(55)
	check(h.velocity.length()>R.CRUISE[id]+2.7 and m.stamina<74.,label+"boost")
	button(RB,false)
	walk(Vector2.ZERO)
	tick(125)
	check(m.stamina>99. and h.velocity.length()<.04,label+"stops and recharges")
	button(B)
	tick(32)
	check(m.intangible and m.depth>2.,label+"submerged")
	var hp=h.hp
	h.hit(11.,Vector3.ZERO,true,"rush")
	check(hp==h.hp,label+"dive clears rush")
	trigger(RT,.91)
	tick(4)
	trigger(RT,0.)
	check(h.last_fire<.0 and not h.fighter.held,label+"cannot shoot while submerged")
	button(B,false)
	tick(39)
	check(m.state==m.State.SWIM and absf(h.position.y)<.001,label+"resurfaces")
	tick(31)
	button(B)
	tick(34)
	tap(A)
	button(B,false)
	tick(27)
	check(m.air>.2,label+"can breach out of dive")
	tick(95)
	check(m.state==m.State.SWIM and m.landings==1,label+"lands again")
	tick(37)
	walk(Vector2.DOWN)
	tick(190)
	check(h.position.length()<=R.TRAIN_RADIUS+.001 and absf(angle_difference(m.heading,0.))<.15,label+"bounded U-turn")
	walk(Vector2.UP)
	tick(190)
	check(h.position.z<5.,label+"can steer back from rim")
	if id==0:
		bay(0)
		tap(X)
		tick(48)
		check(m.double and m.jumps==2 and m.max_altitude>2.6,"Ripplefin X double leap")
		tick(77)
		check(m.landings==1 and h.count==1 and not h.sun_armed and h.splash_age<.64,"Single landing burst")
		tap(X)
		check(m.jumps==2,"No rapid repeat")
		bay(0)
		tap(A)
		tick(22)
		tap(A)
		check(m.double and m.jumps==2,"Optional second A")
	if id==1:
		bay(1)
		tap(X)
		check(h.s_age<.04 and h.special_delay>6.,"Moonveil activates")
		h.hit(31,Vector3.ZERO,true,"breach")
		check(h.hp==h.HEALTH and h.deflected==1,"Moonveil is protective")
		tick(81)
		h.hit(31,Vector3.ZERO,true,"breach")
		check(h.hp==h.HEALTH-31,"Moonveil expires")
	if id==2:
		bay(2)
		button(A)
		tick(72)
		check(m.air>=5. and m.hang>.5 and m.flying,"Azure Drake flies")
		button(A,false)
		tick(82)
		check(m.flying and m.air>4.8,"Release maintains cruise altitude")
		tap(B)
		tick(67)
		check(m.landings==1 and m.air==0. and not m.flying,"Drake lands with B")
		start(2,1)
		tap(X)
		tick(26)
		check(h.special_impact and g.boss.hp<g.boss.max_hp,"Drake jet damages from muzzle")
	clean()

func weapons(id):
	var h=g.hero
	for gear in [1,2]:
		start(id,1)
		tap(RIGHT if gear==2 else UP)
		check(h.fighter.gear==gear,R.MOUNTS[id]+" equips "+str(gear))
		walk(Vector2.LEFT)
		trigger(RT,.92)
		tick(91)
		check(h.fighter.state==h.Fighter.State.HELD,"Draw and hold")
		trigger(RT,0.)
		tick(48)
		check(h.landed_hits==1 and h.damage_done>=h.DAMAGE[gear],"Moving shot tracks exposed Reefjaw")
		tick(46)
		check(h.fighter.shot.is_empty(),"Projectile retires")
		tap(DOWN)
		check(h.fighter.gear==3-gear,"D-pad down swaps")
		clean()
	start(id,0)
	tick(45)
	check(g.boss.immune and not g.has_target(),"Rush hides the automatic target")
	tick(81)
	tap(B)
	tick(43)
	check(g.boss.stunned and h.deflected>0 and h.hp==h.HEALTH,R.MOUNTS[id]+" dive staggers Reefjaw")
	tick(171)
	check(g.boss.index==0 and g.boss.active and h.hp==120 and g.boss.hp==g.boss.max_hp,"Attack drill resets")
	start(id,2)
	tick(134)
	check(g.boss.immune and g.boss.tip.contains("swirl"),"Leave the vortex first")
	tick(57)
	check(g.boss.tip.contains("Leap") and g.boss.lift>0.,"Leap cue after escape")
	clean()

func run():
	boot()
	await process_frame
	controls()
	for id in 3:
		manoeuvres(id)
		weapons(id)
	done()
