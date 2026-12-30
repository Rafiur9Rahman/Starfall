extends Node3D

signal return_requested
signal display_requested
var traveller: Dictionary
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## Keeper Arena. No references to the adventure's save systems or network.
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const Armory=preload("res://room_3d/expeditions/shared/armoury/duel.gd")
var arms=Armory.new()
const FX=preload("res://room_3d/expeditions/keep/effects.gd")
const Duel=preload("res://room_3d/expeditions/keep/encounter.gd")
const Player=preload("res://room_3d/expeditions/keep/hero.gd")
const STAGE=preload("res://room_3d/expeditions/keep/stage.gd")
const HUD=preload("res://room_3d/expeditions/keep/interface.gd")
const KIT=preload("res://room_3d/kit.gd")
const ControlMap=preload("res://room_3d/expeditions/keep/controls.gd")
const Sound=preload("res://room_3d/expeditions/keep/arena_audio.gd")

enum Mode {GALLERY, READY, BATTLE, FLOOR, PAUSED, GUIDE, WIN, LOSS, DRILLS, LEAVE}
const DISTANCES=[12.65,17.8,9.6]
const FAR_PLANE=140.
var mode=Mode.GALLERY
var resume_mode=Mode.GALLERY
var guide_return=Mode.GALLERY
var drill=-1
var list_return=Mode.GALLERY
var k=KIT.new()
var hero=Player.new()
var cam=Camera3D.new()
var stage=STAGE.new()
var fx=FX.new()
var audio=Sound.new()
var pad=ControlMap.new()
var ui=HUD.new()
var boss
var lineup=[]
var chosen=0
var practice=false
var vault_entry := false
var dojo=false
var countdown=0.
var time=0.
var elapsed=0.
var mode_age=0.
var flash=0.
var toast=""
var toast_time=0.
var popups=[]
var camera_yaw=0.
var pitch=.695
var desired_zoom=DISTANCES[0]
var zoom_index=0
var view_dist=15.65
var camera_pivot=Vector3.ZERO
var camera_yaw_goal=0.
var menu=0
var prior_row=0
var wins={}
var help=true
var compact=true
var hide_ui=false
var paused_audio=false
var qa=false
var probe=false
var round_total=0
var closing=false
var look_rate=Vector2.ZERO
var transition=0.
var hit_timer=0.
var aim_unit=null
var pinned=false
var aim_stamp=0
var aim_clock=0.


func _ready():
	qa=OS.get_cmdline_user_args().has("--qa") or DisplayServer.get_name()=="headless"
	pad.install()
	add_child(audio)
	add_child(cam)
	cam.far=FAR_PLANE
	cam.near=.063
	cam.current=true
	cam.position=Vector3(0,4.6,9.1)
	cam.look_at(Vector3(0,1.7,-2.87))
	add_child(stage)
	stage.build(k)
	add_child(fx)
	fx.build(k,cam)
	add_child(hero)
	hero.build(self)
	for id in 6:
		var b=Duel.new()
		add_child(b)
		b.build(self,id)
		b.hide()
		lineup.append(b)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.build(self)
	add_child(arms)
	arms.build(self,false)
	Input.joy_connection_changed.connect(_on_pad)
	gallery()
	print("STARFALL ARENA READY  •  Keeper trials   •   controllers ",Input.get_connected_joypads().size())

func _on_pad(device:int,paired:bool):
	arms.chord.drop(device)
	pad.left_bumper.erase(device)
	if paired:
		pad.pad=device
		pad.using_pad=true
	elif device==pad.pad:
		pad.pad=-1
		pad.using_pad=false
		if mode in [Mode.READY,Mode.BATTLE,Mode.FLOOR]:
			pause_play()
			message("Controller disconnected",3.1)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not qa and mode in [Mode.BATTLE,Mode.FLOOR,Mode.READY]:
		pause_play()

func _input(event):
	if not is_node_ready() or closing:return
	if arms.input(event):
		get_viewport().set_input_as_handled()
		return
	pad.event(event,mode in [Mode.BATTLE,Mode.FLOOR,Mode.READY])
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and mode not in [Mode.FLOOR,Mode.BATTLE,Mode.READY]:
		var btn=ui.click_at(event.position)
		if btn!="":
			dispatch(btn)
			pad.flush()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_Q: pad.edges.step=true
		if event.keycode==KEY_E: pad.edges.roll=true

func cue(key:String,p:float=1.):
	if not qa or probe: audio.play(key,p)

func message(label:String,delay:float):
	toast=label
	toast_time=delay

func pop(where:Vector3,label:String,color:Color):
	if popups.size()>=12: popups.pop_front()
	popups.append({p=where,age=0.,text=label,color=color})

func _change_mode(mode_next):
	arms.clear_keys()
	if mode_next==Mode.PAUSED:audio.pause_blade(true)
	elif mode_next in [Mode.FLOOR,Mode.READY,Mode.BATTLE]:audio.pause_blade(false)
	elif mode_next in [Mode.GALLERY,Mode.LOSS]:audio.clear_blade()
	mode=mode_next
	mode_age=0.
	pad.flush()
	if not qa:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode in [Mode.READY,Mode.BATTLE,Mode.FLOOR] else Input.MOUSE_MODE_VISIBLE

func gallery():
	arms.reset()
	drill=-1
	_change_mode(Mode.GALLERY)
	flash=0.
	popups.clear()
	toast_time=0.
	hero.hide()
	hero.storm.reset()
	hero.cancel_input()
	hero.fighter.clear()
	hero.fighter.effects.hide()
	stage.hero_shadow.hide()
	fx.reset()
	audio.theme(false)
	select_keeper(chosen)

func select_keeper(new_id):
	chosen=posmod(new_id,6)
	for unit in lineup:unit.hide()
	boss=lineup[chosen]
	boss.show()
	boss.reset()
	stage.set_theme(chosen)
	menu=0
	transition=.19
	_showcase()
	cam.reset_physics_interpolation()
	boss.reset_physics_interpolation()

func _showcase():
	var focus=Vector3(0,1.97,-2.37)
	var base=[-2.752,-3.73,-3.49,-3.96,-2.92,-3.19][chosen]
	var distance=[10.65,13.22,13.65,15.617,10.85,12.04][chosen]
	cam.fov=39.
	cam.position=focus+Vector3(base,1.888,distance)
	cam.look_at(focus+Vector3(base+.12,[-.49,-.13,.106,-.033,-.14,-.136][chosen],0.))
	boss.pos=Vector3(0,0,-2.37)
	boss.heading=-.38+.18*sin(time*.66)
	boss.phase=-1.
	boss.pose(time)

# A vault duel borrows the traveller’s current equipment. The scene never
# receives a reference to the world fighter, its inventory or its saves.
func enter_vault(spec:Dictionary):
	vault_entry=true
	select_keeper(spec.keeper)
	var f=hero.fighter
	if spec.gear>=0:
		f.arts.variants[spec.gear]=spec.variant
		f.blade=f.Blade.CINDERBELL
		f.select(spec.gear,true)
		f.shield=spec.shield
	begin(false,spec.practice)

func begin(free:bool=false,safe:bool=false,repeat_attack:int=-1):
	arms.reset()
	audio.clear_blade()
	drill=repeat_attack
	practice=safe or repeat_attack>=0
	dojo=free
	flash=0.
	popups.clear()
	toast_time=0.
	fx.reset()
	elapsed=0.
	round_total+=1
	menu=0
	countdown=1.37
	hero.position=Vector3(0,0,3.921 if not free else 0.)
	hero.rotation=Vector3(0,PI,0)
	hero.show()
	stage.hero_shadow.show()
	hero.reset()
	hero.unarmed=free
	hero.pose(.001)
	hero.fighter.present(.016,true)
	boss.visible=not free
	boss.reset()
	boss.pose(time)
	camera_pivot=Vector3.ZERO
	camera_yaw=0.
	camera_yaw_goal=0.
	look_rate=Vector2.ZERO
	pitch=.461 if not free else .484
	zoom_index=0 if not free else 2
	desired_zoom=DISTANCES[zoom_index]
	view_dist=desired_zoom
	_camera(1.,true)
	reset_physics_interpolation()
	_change_mode(Mode.FLOOR if free else Mode.READY)
	audio.theme(not free)
	cue("start")
	if free: message("Free practice",1.24)

func clear_aim():
	aim_unit=null
	aim_stamp=0
	aim_clock=0.
	pinned=false

func valid_ally(unit):
	return unit!=null and unit.keeper==boss and unit.visible and unit.hp>0.

func has_target():
	return not dojo and boss!=null and boss.visible and boss.alive and (not boss.immune or valid_ally(aim_unit))

func target()->Vector3:
	if has_target():
		if not boss.ward and valid_ally(aim_unit):return aim_unit.target()
		return boss.attack_target()
	return hero.position+Vector3.UP*.984+hero.basis.z*13.

func target_title():
	if not has_target():return ""
	if boss.ward:return "Gold lock"
	return aim_unit.nick if valid_ally(aim_unit) else R.NAMES[chosen]

func choose_target(dt):
	if hero.storm.locked() and not dojo and not boss.ward:return
	if dojo or not boss.alive or boss.ward:
		clear_aim()
		return
	var many=boss.count_allies()>0
	if (aim_unit and (not valid_ally(aim_unit) or aim_stamp!=aim_unit.day)) or (not aim_unit and boss.immune):clear_aim()
	if not many:
		clear_aim()
		return
	# Down switches among the keeper and living adds. Pinned targets persist
	# until they die or the user cycles back to automatic targeting.
	if pad.take("cycle"):
		var choices=[]
		if not boss.immune:choices.append(null)
		for other in boss.summons:
			if valid_ally(other):choices.append(other)
		var pick=choices.find(aim_unit)+1
		if pick>=choices.size() and pinned:
			clear_aim()
			message("Auto aim",.68)
		else:
			aim_unit=choices[pick%choices.size()]
			aim_stamp=aim_unit.day if aim_unit else 0
			pinned=true
			return
	if pinned:return
	aim_clock=maxf(0.,aim_clock-dt)
	if (aim_clock>0. or not hero.fighter.shot.is_empty()) and has_target():return
	var origin=R.flat(hero.position)
	var best=1000. if boss.immune else origin.distance_to(R.flat(boss.pos))-boss.hit_radius
	var candidate=null
	for other in boss.summons:
		if not valid_ally(other):continue
		var score=origin.distance_to(other.point)-other.radius
		if other==aim_unit:score-=.47
		if score<best:
			best=score
			candidate=other
	aim_unit=candidate
	aim_stamp=candidate.day if candidate else 0
	aim_clock=.167

func correct_position():
	if dojo or boss==null or not boss.alive:return
	var q=R.flat(hero.position)
	if boss.cage:q=boss.cage_at+(q-boss.cage_at).limit_length(boss.cage_extent)
	if boss.pos.y<1.318 and not (boss.id==1 and boss.index==1 and not boss.interlude):
		var v=q-R.flat(boss.pos)
		var body=boss.hit_radius+(.522 if chosen==2 else .347)
		if v.length_squared()<body*body:
			var push=v.normalized() if v.length()>.002 else Vector3.BACK
			q=R.flat(boss.pos)+push*body
			if q.length()>Player.LIMIT:
				# Slide to the nearest intersection of the arena rim and body,
				# instead of flipping a pinned player through the entire boss.
				var center=R.flat(boss.pos)
				var dist=center.length()
				if dist>.001:
					var axis=center/dist
					var side=axis.cross(Vector3.UP)
					var projection=(Player.LIMIT**2+dist**2-body**2)/(2.*dist)
					var tangent=sqrt(maxf(0.,Player.LIMIT**2-projection**2))
					q=axis*projection+side*tangent*(-1. if v.dot(side)<0 else 1.)
	hero.position=q.limit_length(Player.LIMIT)+Vector3.UP*hero.position.y

func melee_point():
	if not has_target():return null
	var aim=target()
	var to_aim=R.flat(aim-hero.position)
	var r=.53 if boss.ward else (aim_unit.radius if valid_ally(aim_unit) else boss.hit_radius)
	var forward=hero.basis.z
	if to_aim.length()>r+1.776 or to_aim.normalized().dot(forward)<.11:return null
	if not boss.ward and not aim_unit and boss.pos.y>hero.position.y+1.85:return null
	var pos=R.flat(aim)-to_aim.normalized()*r*.84
	pos.y=clampf(hero.position.y+.97,aim.y-.865,aim.y+.743)
	return pos

func flight_valid(shot)->bool:
	if dojo or not boss.alive or not boss.visible or shot.ward!=boss.ward:return false
	if shot.unit!=null:return valid_ally(shot.unit) and shot.unit.day==shot.stamp
	return not boss.immune and shot.get("locked",false)

func ray_hit(from:Vector3,to:Vector3,arrow:bool)->bool:
	# Once released an arrow keeps its original target, including when the
	# player deliberately cycles to their next target while it is in flight.
	var shot=hero.fighter.shot
	if not flight_valid(shot):return false
	var unit=shot.unit
	var center=unit.target() if unit!=null else boss.attack_target()
	var p=Geometry3D.get_closest_point_to_segment(center,from,to)
	var r=.73 if boss.ward else (unit.radius+.175 if unit else boss.hit_radius+.18)
	if p.distance_to(center)>r:return false
	var weapon=1 if arrow else 2
	var id=arms.normal_id(unit)
	var damage=Player.DAMAGE[weapon]+hero.fighter.arts.bonus(id)
	var link=boss.ward
	var hit=unit.hit(damage,p,weapon,0) if unit else boss.hit(damage,p,weapon,0)
	if hit:
		if not link:hero.fighter.arts.strike(id)
		if aim_unit==unit:hit_timer=.116
		if aim_unit and not valid_ally(aim_unit):clear_aim()
	return hit

func hurt_boss(damage,contact,gear,cut):
	if not has_target():return false
	var id=arms.normal_id(aim_unit)
	var link=boss.ward
	damage+=hero.fighter.arts.bonus(id)
	var hit=aim_unit.hit(damage,contact,gear,cut) if not boss.ward and valid_ally(aim_unit) else boss.hit(damage,contact,gear,cut)
	if hit:
		if not link:hero.fighter.arts.strike(id)
		hit_timer=.116
		if aim_unit and not valid_ally(aim_unit):clear_aim()
	return hit

func _camera(dt:float,snap=false):
	# Only the right stick, mouse and deliberate recenter can change yaw.
	# Accelerate into a turn. Removing automatic reversals also stops left-stick
	# movement from turning a straight run into an involuntary spiral.
	var rate=1.59 if TrialPrefs.reduced_motion else 2.09
	var demand=pad.spin*(.68+.32*pad.spin.length())*Vector2(rate,1.18)
	look_rate=demand if snap else look_rate.lerp(demand,1.-exp(-24.*dt))
	camera_yaw_goal-=look_rate.x*dt+pad.orbit.x
	pitch=clampf(pitch+look_rate.y*dt+pad.orbit.y,.208,1.136)
	if pad.take("home"):
		camera_yaw_goal=R.yaw(R.flat(hero.position-boss.pos)) if not dojo else R.yaw(-hero.basis.z)
		pitch=.46 if not dojo else .51
		look_rate=Vector2.ZERO
	if pad.take("zoom"):
		zoom_index=(zoom_index+1)%3
		desired_zoom=DISTANCES[zoom_index]
		message(["Standard view","Wide view","Close view"][zoom_index],.719)
	if pad.wheel!=0.: desired_zoom=clampf(desired_zoom+pad.wheel*1.133,7.,22.)
	camera_yaw=lerp_angle(camera_yaw,camera_yaw_goal,1.-exp(-13.*dt))
	var focus=R.flat(hero.position)+Vector3.UP*1.22
	var distance=desired_zoom
	var fov=47.5
	if not dojo and TrialPrefs.guided and not TrialPrefs.reduced_motion:
		var delta=R.flat(boss.pos-hero.position)
		var view=R.direction(camera_yaw)
		# Frame the ground between combatants. Leaps never lift the camera.
		# Travel less when a boss dashes past the player.
		var extent=absf(delta.dot(view))
		var weight=.429-.092*smoothstep(8.,14.,extent)
		focus+=delta.limit_length(19.)*weight+Vector3.UP*.074
		var lower=extent*.93+4.6
		var across=absf(delta.dot(view.cross(Vector3.UP)))*.69+3.4
		distance=maxf(desired_zoom,minf(25.,maxf(lower,across)))
		# Account for wings, organ pipes and rooflines once per opponent.
		# Don't pump the camera when the cage opens or a wolf falls.
		focus.y+=[.123,.675,1.025,.465,.213,.532][chosen]
		distance+=[.48,2.47,3.94,1.773,1.04,1.82][chosen]
	else:
		# Manual and Steady have an invariant boom length, including during
		# leaps, cage casts, and recalls. Steady trades speed for less drift.
		focus-=R.direction(camera_yaw)*(2.356 if TrialPrefs.reduced_motion else 1.217)
	camera_pivot=focus if snap else camera_pivot.lerp(focus,1.-exp(-7.32*dt))
	view_dist=distance if snap else lerpf(view_dist,distance,1.-exp(-2.67*dt))
	cam.fov=fov
	var axis=R.direction(camera_yaw)
	cam.position=camera_pivot+(axis*cos(pitch)+Vector3.UP*sin(pitch))*view_dist
	cam.look_at(camera_pivot)
	if not snap:cam.position+=cam.basis*hero.storm.shake()

func pause_play():
	resume_mode=mode
	_change_mode(Mode.PAUSED)
	menu=0
	hero.cancel_input()
	hero.fighter.sound.silence()
	cue("menu",.841)

func pause_rows():
	return ["Resume","Restart trial" if not dojo else "Reset floor","Camera     "+("Steady" if TrialPrefs.reduced_motion else ("Framed" if TrialPrefs.guided else "Manual")),"Move hints     "+("On" if help else "Off"),"Rumble     "+("On" if TrialPrefs.rumble else "Off"),"Music     "+("On" if TrialPrefs.music_on else "Off"),"Sounds     "+("On" if TrialPrefs.sound_on else "Off"),"HUD     "+("Compact" if compact else "Full"),"Controls","Practise an attack","Choose keeper" if not vault_entry else "Return to vault"]+([] if vault_entry else ["Return to Starfall"])

func finish(won):
	_change_mode(Mode.WIN if won else Mode.LOSS)
	hero.cancel_input()
	hero.fighter.sound.silence()
	if won and not practice:wins[chosen]=minf(wins.get(chosen,INF),elapsed)
	if not won:cue("defeat")
	menu=0
	flash=0.
	toast_time=0.
	popups.clear()

func close_arena():
	if closing:return
	closing=true
	pad.stop_vibration()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if hero.fighter:hero.fighter.dispose()
	audio.stop_all()
	return_requested.emit()

func dispatch(cmd:String):
	if cmd.begins_with("keeper"):
		select_keeper(int(cmd.trim_prefix("keeper")))
		cue("menu",.94+chosen*.043)
	elif cmd.begins_with("row"):
		menu=int(cmd.trim_prefix("row"))
		dispatch("choose")
	elif cmd=="choose":
		match mode:
			Mode.GALLERY:begin()
			Mode.PAUSED:
				cue("menu")
				match menu:
					0:_change_mode(resume_mode)
					1:begin(dojo,practice,drill)
					2:
						if TrialPrefs.reduced_motion:
							TrialPrefs.reduced_motion=false
							TrialPrefs.guided=true
						elif TrialPrefs.guided:TrialPrefs.guided=false
						else:TrialPrefs.reduced_motion=true
					3:help=not help
					4:
						TrialPrefs.rumble=not TrialPrefs.rumble
						pad.vibration(.24,.08)
					5:
						TrialPrefs.music_on=not TrialPrefs.music_on
						audio.refresh()
					6:
						TrialPrefs.sound_on=not TrialPrefs.sound_on
						audio.refresh()
					7:compact=not compact
					8:dispatch("guide")
					9:dispatch("drills")
					10:
						if vault_entry:close_arena()
						else:gallery()
					11:dispatch("leave")
			Mode.DRILLS:begin(false,true,menu)
			Mode.LEAVE:
				if menu==1:close_arena()
				else: dispatch("back")
			Mode.GUIDE:_change_mode(guide_return)
			Mode.WIN,Mode.LOSS:
				if menu==0: begin(dojo,practice)
				elif vault_entry:
					if menu==1:dispatch("drills")
					else:close_arena()
				elif menu==1:
					select_keeper(chosen+1)
					begin(false,practice)
				else: gallery()
	elif cmd in ["drills","leave"]:
		list_return=mode
		prior_row=menu
		menu=0
		_change_mode(Mode.DRILLS if cmd=="drills" else Mode.LEAVE)
		cue("menu")
	elif cmd=="safe": begin(false,true)
	elif cmd=="floor": begin(true,true)
	elif cmd=="guide":
		guide_return=mode
		_change_mode(Mode.GUIDE)
		cue("menu")
	elif cmd=="back":
		match mode:
			Mode.PAUSED:_change_mode(resume_mode)
			Mode.GUIDE:_change_mode(guide_return)
			Mode.WIN,Mode.LOSS:
				if vault_entry:close_arena()
				else:gallery()
			Mode.GALLERY:dispatch("leave")
			Mode.DRILLS,Mode.LEAVE:
				menu=prior_row
				_change_mode(list_return)

func _menus():
	if mode in [Mode.WIN,Mode.LOSS] and mode_age<.414:return
	var nav=pad.navigation()
	if mode==Mode.GALLERY:
		var change=nav.x if nav.x!=0 else nav.y
		if pad.take("guard"):change=-1
		if pad.take("attack") and pad.using_pad:change=1
		if change!=0: dispatch("keeper"+str(posmod(chosen+change,6)))
		if pad.take("roll"): dispatch("floor")
		elif pad.take("tonic"):dispatch("safe")
		elif pad.take("help"):dispatch("guide")
		elif pad.take("jump") or pad.take("accept"):dispatch("choose")
		elif pad.take("drills"):dispatch("drills")
		elif pad.take("pause"):dispatch("drills" if pad.using_pad else "leave")
		elif pad.take("step") and pad.using_pad:dispatch("leave")
	elif mode in [Mode.DRILLS,Mode.LEAVE]:
		var rows=Duel.drill_choices(chosen).size() if mode==Mode.DRILLS else 2
		if nav!=Vector2i.ZERO:
			menu=posmod(menu+(nav.y if nav.y else nav.x),rows)
			cue("menu",1.04)
		if pad.take("step") or pad.take("pause"):dispatch("back")
		elif pad.take("jump") or pad.take("accept"):dispatch("choose")
	elif mode in [Mode.WIN,Mode.LOSS,Mode.PAUSED,Mode.GUIDE]:
		if mode!=Mode.GUIDE and nav!=Vector2i.ZERO:
			menu=posmod(menu+(nav.y if nav.y else nav.x),pause_rows().size() if mode==Mode.PAUSED else 3)
			cue("menu",1.093)
		if pad.take("pause") or pad.take("step") or (mode==Mode.GUIDE and pad.take("help")):dispatch("back")
		elif pad.take("jump") or pad.take("accept"):dispatch("choose")
		elif pad.take("help"):dispatch("guide")

func _physics_process(dt):
	if closing:return
	pad.read(dt)
	if pad.take("big") and not qa: display_requested.emit()
	if mode in [Mode.READY,Mode.BATTLE,Mode.FLOOR] and pad.take("help"):
		pause_play()
		dispatch("guide")
	mode_age+=dt
	transition=maxf(0.,transition-dt)
	flash=maxf(0.,flash-dt)
	toast_time=maxf(0.,toast_time-dt)
	hit_timer=maxf(0.,hit_timer-dt)
	if mode in [Mode.GALLERY,Mode.PAUSED,Mode.GUIDE,Mode.WIN,Mode.LOSS,Mode.DRILLS,Mode.LEAVE]:
		_menus()
		if mode==Mode.GALLERY:
			time+=dt
			_showcase()
			stage.animate(time,cam,hero.position,boss.pos,true)
		elif mode in [Mode.WIN,Mode.LOSS]:
			var settle=smoothstep(0.,.811,mode_age)
			if mode==Mode.LOSS:
				hero.model.rotation.z=settle*1.334
				hero.model.position.y=.254*settle
			else:
				boss.model.base.position.y=lerpf(boss.pos.y,-.22,settle)
				boss.model.base.rotation.x=.27*settle
	elif pad.take("pause"):
		pause_play()
	else:
		time+=dt
		if mode==Mode.READY:
			countdown-=dt
			if countdown<=0:
				mode=Mode.BATTLE
				mode_age=0.
				boss.launch()
		if mode in [Mode.BATTLE,Mode.FLOOR]:elapsed+=dt
		var d=Vector3(pad.sticks.x,0,pad.sticks.y).rotated(Vector3.UP,camera_yaw)
		fx.begin()
		choose_target(dt)
		arms.tick(dt)
		hero.tick(dt,d)
		hero.storm.resolve(dt)
		if mode==Mode.BATTLE:
			boss.tick(dt)
			correct_position()
		fx.tick(dt,time,hero)
		fx.end()
		_camera(dt)
		stage.animate(time,cam,hero.position,boss.pos,not dojo)
		for j in range(popups.size()-1,-1,-1):
			popups[j].age+=dt
			if popups[j].age>.729:popups.remove_at(j)
		if mode==Mode.BATTLE and (hero.hp<=0 or (boss.hp<=0 and hero.storm.victory_time<=0.)):
			finish(boss.hp<=0)
	arms.display(dt)
	ui.queue_redraw()
	pad.clear()
