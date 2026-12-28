extends "res://room_3d/town_check.gd"
## All attack, aim, kit and UI changes use Godot input events. The fixture
## places a character for geometric edge cases and shortens camera walks.
const Field := preload("res://room_3d/combat_field.gd")
const Fighter := Field.Fighter
const Cmd := Fighter.InputCode
const Score := Fighter.Score
const State := Fighter.State
const Yard := Field.Yard
const Road := Field.Road
const RT := JOY_AXIS_TRIGGER_RIGHT
const LT := JOY_AXIS_TRIGGER_LEFT
const UP := JOY_BUTTON_DPAD_UP
const RIGHT := JOY_BUTTON_DPAD_RIGHT
const DOWN := JOY_BUTTON_DPAD_DOWN
const STOW := JOY_BUTTON_LEFT_STICK
const RESET := JOY_BUTTON_X
const LIMIT := 230
const HOOD_FRACTION := .07 # Projected half-width at the white line, 16:9.
const Slots := preload("res://room_3d/solo_slots.gd")
const OLD_SLOT := 2
const OLD_VERSION := 21
var capture := false
var field:Field
var f:Fighter
var history := []
var frames_run := 0

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	capture = "--capture" in OS.get_cmdline_user_args()
	if "--resume" in OS.get_cmdline_user_args():
		await _resume()
		await _finish()
		return
	if not Slots.numbers().is_empty():
		get_tree().quit(2)
		return
	room.save_path = temp_path
	add_child(room)
	await frames(5)
	room.setup_menu(false)
	await frames(3)
	await pad(JOY_BUTTON_A)
	await pad(DOWN)
	await pad(DOWN)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	verify(room._solo_running and not room.outside and room.story.evening.origin==Story.Evening.ADVENTURER,"fresh save after confirming solo Adventurer")
	await pad(JOY_BUTTON_Y)
	verify(room.bag._cards.has(room.bag.STARTER) and not room.story.bag.has(room.bag.STARTER),"starter sword has its own card and no tradable stack")
	await pad(RIGHT) # Journal
	await pad(RIGHT) # Personal sword
	verify(room.bag.selected==room.bag.STARTER and room.bag._action.disabled,"sword stays stowed indoors")
	await pad(JOY_BUTTON_B)
	await pad(UP)
	await trigger(RT,true)
	await trigger(RT,false)
	verify(room.training.mine()==null,"no weapons at the Sleeping Stag")
	await pad(JOY_BUTTON_START)
	for i in 5:
		await pad(DOWN)
	var focus := get_viewport().gui_get_focus_owner()
	verify(focus is Button and "training" in focus.text,"controller reaches training shortcut")
	if capture:await _photo("00-pause")
	if focus is Button and "training" in focus.text:
		await pad(JOY_BUTTON_A)
	else:
		room.party._training_visit()
	await frames(20)
	field = room.training.field
	f = room.training.mine()
	verify(room.outside and f!=null and room.training.panel.visible,"live traveller and controller guide in the yard")
	var guide = room.training.panel
	room.hud.notify("Training yard")
	await frames(2)
	verify(room.hud.toast.is_visible_in_tree() and room.hud.toast.get_global_rect().position.y>guide.CARD.y+guide.INSET,
			"a yard notice leaves the combat controls readable")
	room.hud.toast.hide()
	var saved := JSON.parse_string(FileAccess.get_file_as_string(room.save_path)) as Dictionary
	verify(room.story.room_key==Story.KeyState.CARRIED and saved.room_key==Story.KeyState.CARRIED and saved.outside,"a fresh paid stay survives the practice shortcut and save")
	if f and field:
		await pad(JOY_BUTTON_Y)
		await pad(RIGHT)
		await pad(RIGHT)
		verify(room.bag.selected==room.bag.STARTER and not room.bag._action.disabled,"starter can be drawn at the yard")
		await pad(JOY_BUTTON_A)
		await pad(JOY_BUTTON_A)
		verify(not room.bag.is_open() and f.gear==Fighter.SWORD and not f.held and f.state==State.REST,"the Item Box draws the working sword without a strike")
		await pad(STOW)
		verify(f.gear==Fighter.NONE,"click left stick to stow the starter")
		field.landed.connect(_record)
		print("AT ",room.actor.position," pad ",room.hints.using_pad)
		if capture:
			await _photos()
		elif "--assist" in OS.get_cmdline_user_args():
			await _moving_assist()
		elif "--mix" in OS.get_cmdline_user_args():
			await _mix()
		elif "--key" in OS.get_cmdline_user_args():
			await _key_return()
		elif "--pad" in OS.get_cmdline_user_args():
			await _replacement_pad()
		elif "--drill" in OS.get_cmdline_user_args():
			await _drills()
		else:
			if not "--spar" in OS.get_cmdline_user_args():
				await _sword()
				await _ranged()
				await _moving_assist()
			await _spar()
			if not "--spar" in OS.get_cmdline_user_args():
				await _controls()
				await _drills()
				await _boundaries()
				await _key_return()
				await _old_slot()
	await _finish()

func _finish() -> void:
	await finish_audio_check()
	print("COMBAT failures: ",errors)
	get_tree().quit(int(errors>0))

func pad(b:JoyButton) -> void:
	await pad_button(b,true)
	await pad_button(b,false)

func trigger(axis:JoyAxis,pressed:bool) -> void:
	await right_stick(axis,.88 if pressed else 0.)

func tap() -> void:
	await trigger(RT,true)
	await trigger(RT,false)

func _record(_source:int,_victim:int,_kind:int,_cut:int,_damage:int,_point:Vector3,_normal:Vector3,_blocked:bool) -> void:
	history.append(field.last.duplicate())
	print("CONTACT ",field.last)

func _place(at:Vector2,yaw:=PI,pitch:=25.,distance:=13.) -> void:
	room.actor.position = Road.ground(at)
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = yaw
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = wrapf(yaw-PI,-PI,PI)
	room.orbit.pitch = deg_to_rad(pitch)
	room.orbit.pan_time = room.orbit.PAN_TIME
	room.orbit.desired_distance = distance
	room.orbit._frame(1.)
	await frames(4)

func _until(test:Callable,limit:=LIMIT) -> bool:
	for i in limit:
		if test.call():
			return true
		await frames(1)
	return false

func _blade_view() -> void:
	var orbit = room.orbit
	var lens:Camera3D = orbit.lens
	verify(not orbit.assist_outdoors and is_equal_approx(lens.position.x,room.actor.position.x),"new solo player starts with manual framing even with a sword")
	room.set_camera_assist(true,false)
	orbit._frame(1.)
	var hood := lens.unproject_position(room.actor.global_position+Vector3.UP*orbit.HEAD)
	var tip := lens.unproject_position(f.model.to_global(f.rig.tip))
	var gap := (tip.x-hood.x)/get_viewport().get_visible_rect().size.x
	verify(gap>HOOD_FRACTION and lens.is_position_in_frustum(field.yard.targets[0]),
			"straight approach shows the ready sword beyond the hood (%.1f%% of view)"%(gap*100.))
	verify(is_zero_approx(lens.rotation.y) and is_zero_approx(orbit.yaw) and
			is_equal_approx(orbit.desired_distance,orbit.lodge_camera.DISTANCE),
			"blade framing keeps stick forward and zoom unchanged")
	room.set_camera_assist(false,false)
	orbit._frame(1.)
	var manual := lens.transform
	verify(is_equal_approx(lens.position.x,room.actor.position.x),"Manual leaves the sword view centred")
	room.set_camera_assist(true,false)
	var reduced := Settings.reduced_motion
	Settings.reduced_motion = true
	orbit._frame(1.)
	verify(manual.is_equal_approx(lens.transform),"reduced motion skips the blade shift and lift")
	Settings.reduced_motion = reduced
	orbit._frame(1.)

func _sword() -> void:
	var position:Vector3 = room.actor.position
	var zoom:float = room.orbit.desired_distance
	await pad(UP)
	verify(room.actor.position.is_equal_approx(position),"D-pad equip never steps forward")
	verify(f.gear==Fighter.SWORD and f.shield,"D-pad Up draws sword and optional left shield")
	await frames(24)
	verify(is_equal_approx(room.orbit.desired_distance,zoom) and room.orbit.distance>=room.orbit.CLOSE_KIT-.1,"quick visit frames the whole kit without replacing the bedroom zoom")
	await _place(Yard.POSTS[0]+Vector2.DOWN*Yard.LINE,PI,25.,room.orbit.lodge_camera.DISTANCE)
	_blade_view()
	await tap()
	await tap()
	await tap()
	verify(f.state==State.STRIKE and f.steps==3,"three analog trigger edges queue the full combo")
	for i in 3:
		var mark:float = Score.CONTACTS[0][i]
		if i==2:
			await _until(func(): return f.frame>=108.)
			verify(f.rig.tip.y>2.18 and f.rig.tip.z<0.,"third windup clears the hood")
			verify(room.orbit.lens.is_position_in_frustum(f.model.to_global(f.rig.tip)),"overhead tip stays in frame at the close starting zoom")
		await _until(func(): return f.frame>=mark-4.)
		var start := f.rig.tip
		verify(await _until(func():return f.frame>=mark),"contact pose %d"%mark)
		var edge := f.model.global_basis.inverse()*f.rig.weapon.global_basis.x
		verify(f.rig.anchor.distance_to(f.rig.tip)>1.18 and f.rig.grip.position.is_equal_approx(Fighter.Rig.HILT),"blade and hand stay together")
		var distal := f.rig.tip
		await _until(func():return f.frame>=mark+5.)
		var delta := f.rig.tip-start
		var forward := edge.dot(delta.normalized())
		verify(forward>.79,"sharp edge leads cut %d, dot %.3f"%[i+1,forward])
		if i<2:
			verify(delta.x*(1. if i==0 else -1.)>1.16 and delta.y<-.39,"opposite downward diagonal %d"%i)
		else:
			verify(absf(delta.x)<.36 and delta.y< -1.6,"overhead descends %.3f metres"%-delta.y)
		print("MEASURE contact %d   tip %s   travel %s"%[i+1,distal,delta])
		verify(f.effects.trail.visible and f.effects.strand.visible,"blade trail under motion")
	await frames(60)
	verify(history.size()==3 and field.yard.hp[0]==26,"the three cuts each hit the target once")

	verify(f.sound.contacts==3 and f.sound.strike.bus==&"SFX","one wood sound per contact on the live SFX bus")
	verify(f.state==State.REST,"combo recovers to point forward")
	await pad(UP)
	verify(not f.shield and not f.rig.guard.root.visible,"second Up removes only the shield")
	await pad(RESET)
	await right_stick(RT,.38)
	verify(f.state==State.REST,"below threshold")
	await right_stick(RT,.65)
	await right_stick(RT,.32)
	await right_stick(RT,.92)
	await frames(44)
	verify(f.steps==1 and f.frame>Score.JOIN[0],"holding and analogue chatter never queue extra cuts")
	await trigger(RT,false)
	await tap()
	verify(f.steps==1 and f.frame>Score.JOIN[0],"late tap cannot revive a closing recovery")
	await _until(func():return f.state==State.REST)
	verify(history.size()==4 and f.frame==Fighter.REST[0],"single-cut tail recovered")
	await tap()
	await _until(func():return f.frame>=50.)
	await right_stick(RT,.8)
	await trigger(RT,false)
	verify(f.steps==2,"return cut accepted at the first branch deadline")
	await _until(func():return f.frame>=100.)
	verify(f.steps==2 and f.state==State.STRIKE and f.rig.tip.y<2.,"double takes its recovery path")
	await _until(func():return f.state==State.REST)
	verify(history.size()==6 and f.frame==Fighter.REST[0],"exactly two hits with the double")
	await _place(Yard.ENTRY)
	var start:Vector3 = room.actor.position
	await right_stick(JOY_AXIS_LEFT_Y,-.74)
	await tap()
	await frames(23)
	var hand := f.rig.grip.global_position
	var tip := f.model.to_global(f.rig.tip)
	verify(hand.distance_to(f.rig.weapon.global_position)<.001 and tip.distance_to(hand)>1.18,"swing follows moving wrist")
	verify(f.model._movement>.5 and start.distance_to(room.actor.position)>.41,"left-stick movement and live walk cycle during a swing")
	await right_stick(JOY_AXIS_LEFT_Y,0.)
	await frames(61)
	verify(history.size()==6,"a moving miss has no target sound or damage")

func _ranged() -> void:
	await pad(RESET)
	await _place(Yard.ENTRY)
	var baseline := history.size()
	for i in 3:
		await pad([RIGHT,RIGHT,DOWN][i])
		var bow := i<2
		if bow:
			await _until(func():return f.frame>=28.)
			verify(f.gear==Fighter.BOW and f.rig.pack.visible==(i==0) and f.item_box==(i==1),"back sling and clear-back choices")
			if i==1:
				verify(f.rig.summon.partial and f.rig.summon.amount>.7 and f.rig.grip.global_position.distance_to(f.rig.weapon.global_position)<.002,"bow forms in the left hand")
			await _until(func():return f.state==State.REST)
			verify(f.frame==52. and f.rig.weapon.visible,"low carry after equip")
		await trigger(LT,true)
		await trigger(RT,true)
		await frames(110)
		verify(f.state==State.HELD and f.frame==Fighter.FREEZE[f.gear] and f.shot.is_empty(),"hold at full draw without auto-release")
		if bow:
			verify(f.rig.draw>.73 and f.rig.bow.tension_error<.0001 and f.rig.bow.arrow.visible,"B4 draw with a tied, taut string")
		else:
			var crystal := f.rig.tip
			var centre := f.model.to_global(Fighter.Rig.CIRCLE_CENTER)
			verify(f.effects.circle.visible and f.effects.circle.global_position.distance_to(centre)<.001,"vertical circle ahead of the free hand")
			verify(f.rig.casting_palm.z<Fighter.Rig.CIRCLE_CENTER.z and f.rig.palm_gesture.visible,"open casting palm behind the disc")
			await frames(30)
			verify(crystal.distance_to(f.rig.tip)<.0001 and f.sound.gain>.95,"staff crystal steady and sustained original hum")
		await trigger(RT,false)
		verify(await _until(func():return not f.shot.is_empty(),30),"released projectile exists before contact")
		if not f.shot.is_empty():
			var start:Vector3 = f.shot.start
			if bow:
				verify(start.distance_to(f.rig.bow.arrow.to_global(Vector3.LEFT*Fighter.Rig.ARROW_END))<.001,"arrow starts on the releasing string")
			else:
				verify(start.distance_to(f.effects.circle.global_position)<.001 and start.distance_to(f.model.to_global(f.rig.tip))>1.,"bolt leaves the centre of the circle")
			await frames(4)
			verify(not f.shot.is_empty() and start.distance_to(f.shot.head)>.45,"free flight in world space")
		await trigger(LT,false)
		await frames(96)
		verify(f.state==State.REST and f.shot.is_empty(),"returns to ready")
		verify(history.size()==baseline+i+1 and history[-1].kind==f.gear and history[-1].subject==Field.POST and history[-1].frame>Score.CONTACTS[f.gear][0],"impact time comes from distance")
		if bow:
			await pad(STOW)
			await frames(46)
			verify(f.state==State.STORED and f.rig.weapon.visible==(i==0),"B5 back stow or magical dismissal with clear back")
			await tap()
			await frames(47)
			verify(f.state==State.REST and f.gear==Fighter.BOW,"re-equip without a free shot")
	var before := history.size()
	await trigger(RT,true)
	await frames(35)
	await pad(STOW)
	await frames(36)
	await trigger(RT,false)
	verify(history.size()==before and f.state==State.REST and f.shot.is_empty(),"cancel charged spell without a release")
	await right_stick(JOY_AXIS_RIGHT_X,.85)
	await frames(68)
	await right_stick(JOY_AXIS_RIGHT_X,0.)
	await trigger(RT,true)
	await frames(56)
	verify(f.subject==Fighter.FREE_AIM and absf(room.orbit.yaw)>1.6 and absf(angle_difference(f.actor.rotation.y,room.orbit.yaw+PI))<.03,"turning away releases the target and directs the next cast")
	await trigger(RT,false)
	await _until(func():return f.state==State.REST)
	verify(history.size()==before and f.shot.is_empty(),"off-target bolt exits yard harmlessly")

func _moving_assist() -> void:
	var previous:bool = room.orbit.assist_outdoors
	room.set_camera_assist(false,false)
	var distance := 15.
	for choice:JoyButton in [DOWN,RIGHT]:
		await _place(Yard.ENTRY+Vector2.LEFT*2.,PI,29.,distance)
		await pad(choice)
		await pad(RESET)
		await frames(50)
		var start:Vector3 = room.actor.position
		var angle:Vector3 = room.orbit.lens.rotation
		var contacts := history.size()
		await trigger(RT,true)
		await _until(func():return f.state==State.HELD)
		await right_stick(JOY_AXIS_LEFT_X,.92)
		await frames(24)
		verify(room.actor.position.x>start.x+.32 and f.subject==Field.POST and f.target.is_equal_approx(field.yard.targets[0]),"strafe keeps the practice target for kit %d"%f.gear)
		verify(room.training.panel._phase().begins_with("Red target"),"the guide names the assisted target")
		verify(is_equal_approx(room.orbit.distance,distance) and room.orbit.lens.rotation.is_equal_approx(angle),"holding a shot preserves actual manual lens distance and tilt")
		await trigger(RT,false)
		await _until(func():return f.fired)
		await right_stick(JOY_AXIS_LEFT_X,0.)
		await _until(func():return f.state==State.REST and f.shot.is_empty())
		verify(history.size()==contacts+1 and history[-1].subject==Field.POST and not history[-1].blocked,"moving release lands once for kit %d"%f.gear)
		verify(is_equal_approx(room.orbit.distance,distance),"release never pumps the zoom")
	# Swing across the moving left stick and into the guarded front.
	await _place(Yard.RING+Vector2(.55,1.64),PI,29.,distance)
	await pad(UP)
	await pad(RESET)
	await frames(18)
	var before := history.size()
	await right_stick(JOY_AXIS_LEFT_X,-.75)
	await frames(3)
	await tap()
	await frames(13)
	verify(f.subject==Field.TIDE and f.state==State.STRIKE and room.actor.velocity.x<-.1,"sideways sword tracks the partner while the feet keep moving")
	await right_stick(JOY_AXIS_LEFT_X,0.)
	await _until(func():return f.state==State.REST)
	verify(history.size()==before+1 and history[-1].subject==Field.TIDE and history[-1].blocked,"a moving cut still respects the raised shield")
	verify(is_equal_approx(room.orbit.distance,distance),"swing never changes manual zoom")
	# The same sideways cut during the open recovery must actually land.
	await _place(Yard.RING+Vector2(.65,1.69),PI+.25,29.,distance)
	verify(await _until(func():return field.mode==Field.Mode.OPEN,2*LIMIT),"sparring partner leaves an opening")
	before = history.size()
	var hp_before := field.rival.poise
	await right_stick(JOY_AXIS_LEFT_X,-.8)
	await frames(4)
	await tap()
	await _until(func():return history.size()>before,50)
	verify(room.actor.velocity.x<-.1 and history.size()==before+1 and history[-1].subject==Field.TIDE and not history[-1].blocked and field.rival.poise==hp_before-Field.STRAW[0],"a moving sword hits a vulnerable partner exactly once")
	await right_stick(JOY_AXIS_LEFT_X,0.)
	await _until(func():return f.state==State.REST)
	# Both ranged releases can follow a partner away from the post lanes.
	for choice:JoyButton in [DOWN,RIGHT]:
		await _place(Yard.RING+Vector2(.95,5.6),PI+.1,29.,distance)
		await pad(choice)
		await pad(RESET)
		await frames(50)
		before = history.size()
		await trigger(RT,true)
		await _until(func():return f.state==State.HELD)
		await right_stick(JOY_AXIS_LEFT_X,-.8)
		await frames(16)
		verify(f.subject==Field.TIDE and room.actor.velocity.x<-.1,"ranged assist follows Tidekeeper while strafing")
		await trigger(RT,false)
		await _until(func():return f.fired)
		await right_stick(JOY_AXIS_LEFT_X,0.)
		await _until(func():return f.state==State.REST and f.shot.is_empty())
		verify(history.size()==before+1 and history[-1].subject==Field.TIDE and not history[-1].blocked,"ranged shot reaches the partner for kit %d"%f.gear)
	await pad(UP)
	await _place(Yard.ENTRY)
	await frames(6)
	verify(f.subject==Fighter.FREE_AIM,"sword ignores distant targets")
	await pad(DOWN)
	await frames(16)
	var hp:int = field.yard.hp[0]
	field.yard.hp[0] = 0
	field.yard.age[0] = 0.
	await frames(2)
	verify(f.subject!=Field.POST,"resetting face cannot attract a projectile")
	field.yard.hp[0] = hp
	await _place(Yard.ENTRY,PI-.31)
	await frames(4)
	verify(f.subject==Field.POST-1,"deliberately looking at the far lane changes lock")
	await _place(Yard.ENTRY,0.)
	await frames(3)
	verify(f.subject==Fighter.FREE_AIM,"no assist behind the player")
	room.set_camera_assist(previous,false)

func _intercepted(attacker:Fighter,cut:int) -> bool:
	if attacker.bounced!=cut or not attacker.rig:
		return false
	var rig := attacker.rig
	var penetration := attacker.bounce_plane.distance_to(attacker.model.to_global(rig.tip))
	var socket := rig.grip.global_position.distance_to(rig.weapon.global_position)
	return penetration>=-.001 and socket<.001

func _spar() -> void:
	history.clear()
	await pad(UP)
	if not f.shield:await pad(UP)
	await _place(Yard.RING+Vector2.DOWN*1.92)
	await pad(RESET)
	await frames(16)
	var rival := field.rival
	verify(f.shield and rival.guarded(),"Tidekeeper braced in front of the armed player")
	await tap()
	await tap()
	await tap()
	await _until(func():return f.bounced==0)
	verify(_intercepted(f,0),"first cut stops at the shield face with the grip seated")
	await _until(func():return f.frame>=45.)
	verify(f.bounced==0 and rival.rig.guard.recoil>.3,"first blade rebounds with shield kick")
	verify(f.effects.hit_type==0 and f.effects.hit_age<10. and f.sound.strike.stream==Fighter.Sound.GUARD[0],"sparks and first metal clang on real contact")
	await _until(func():return f.bounced==1)
	verify(_intercepted(f,1),"return edge stays on the near side of the shield")
	await _until(func():return f.frame>=115.)
	verify(rival.rig.guard.lift>.9,"defender lifts against the overhead")
	await _until(func():return f.bounced==2)
	verify(_intercepted(f,2),"chop stops at the raised face, hilt still in hand")
	await _until(func():return f.frame>=124.)
	verify(history.size()==3 and history.all(func(e):return e.blocked and e.subject==Field.TIDE),"all three strikes blocked once against a raised front shield")
	verify(rival.poise==Field.TIDE_HP and f.bounced==2 and f.rig.tip.y>1.1,"overhead blade arrested and lifted away")
	await _until(func():return field.mode==Field.Mode.WARN)
	verify(not rival.aiming and "!" in field.yard.nameplate.text,"opponent telegraphs before attacking")
	await trigger(LT,true)
	await _until(func():return f.guarded(),46)
	verify(f.guarded() and not rival.guarded(),"real hold raises a left-arm shield")
	await _until(func():return history.size()>=4)
	verify(_intercepted(rival,0),"player shield stops the opponent's tip at the face")
	verify(history.size()==4 and history[-1].source==Field.TIDE and history[-1].blocked and f.poise==Fighter.STAMINA,"incoming cut rebounds, no poise lost")
	await frames(5)
	verify(f.rig.guard.recoil>.3 and rival.rig.deflected,"player shield recoil and opponent deflection")
	await trigger(LT,false)
	await frames(9)
	verify(not f.guarded() and f.raised<=.001,"release drops guard completely")
	await _until(func():return field.mode==Field.Mode.OPEN)
	await tap()
	await tap()
	await tap()
	await frames(115)
	verify(rival.poise==Field.TIDE_HP-94. and history.size()==7,"open recovery takes one combo of practice damage")
	await _until(func():return field.mode==Field.Mode.WARN)
	await _until(func():return history.size()>=9)
	verify(f.poise==Fighter.STAMINA-40. and not history[-1].blocked,"lowered guard loses temporary poise on both diagonals")
	await _until(func():return field.mode==Field.Mode.OPEN)
	await _until(func():return field.mode==Field.Mode.GUARD)
	await _until(func():return field.mode==Field.Mode.WARN)
	await trigger(LT,true)
	await _until(func():return rival.frame>=113.)
	verify(f.lift>.9,"held guard responds to the third windup")
	await frames(12)
	verify(history.size()==12 and history[-1].blocked and history[-1].cut==2 and rival.bounced==2,"player intercepts the downward chop")
	await trigger(LT,false)
	await _until(func():return field.mode==Field.Mode.OPEN)
	await pad(RESET)
	await trigger(LT,true)
	room.orbit.yaw = PI*.5
	await frames(26)
	var before := history.size()
	verify(f.guarded() and absf(f.actor.basis.z.dot(Vector3.FORWARD))<.01,"raised shield facing away from the incoming arc")
	await _until(func():return history.size()>before,315)
	verify(history.size()>before and not history[-1].blocked and f.poise<Fighter.STAMINA,"side hit bypasses a raised shield")
	await trigger(LT,false)
	await pad(RESET)
	await frames(20)
	await _place(Yard.RING+Vector2.UP*1.91,0.)
	verify(rival.guarded(),"guard still up after changing sides")
	await tap()
	await frames(36)
	verify(history[-1].subject==Field.TIDE and not history[-1].blocked and rival.poise<Field.TIDE_HP,"player can hit the opponent from behind")
	await pad(RESET)
	await frames(10)
	verify(rival.poise==Field.TIDE_HP and f.poise==Fighter.STAMINA and field.yard.hp==[120,120],"X resets partner, player and targets without payment")
	await _place(Yard.ENTRY)

# With --disable-render-loop the actual game still ticks at 60 Hz between
# selected photographs. Force the scene and 2D canvas to finish together.
func _photo(label:String) -> void:
	await frames(1)
	RenderingServer.force_draw(false)
	var img := get_viewport().get_texture().get_image()
	verify(img.save_png("user://"+label+".png")==OK,"saved "+label+" "+str(img.get_size()))

func _side(label:String,offset:Vector3,focus:Vector3) -> void:
	# Extra viewpoints for checking the grip, cutting edge and both wrists.
	# These are camera moves only. Play continues, including collisions.
	room.hud.hide()
	room.hints.hide()
	var camera:Camera3D = room.orbit.lens
	room.orbit.set_process(false)
	# Clear floating captions only in the extra close-ups.
	var labels := [field.yard.nameplate]+field.yard.tags
	for tag:Label3D in labels:
		if is_instance_valid(tag):
			tag.layers = 0
	camera.position = room.actor.position+offset
	camera.look_at(room.actor.position+focus)
	await _photo(label)
	for tag:Label3D in labels:
		if is_instance_valid(tag):
			tag.layers = 1
	room.orbit.set_process(true)
	room.orbit._frame(1.)
	room.hud.show()
	room.hints.show()

func _photos() -> void:
	await frames(23)
	room.hud._process(room.hud.NOTICE_TIME)
	await _photo("01-yard")
	await pad(UP)
	await _place(Yard.POSTS[0]+Vector2.DOWN*Yard.LINE,PI,19.,9.)
	room.orbit.yaw = -1.11
	room.orbit._frame(1.)
	await tap()
	await tap()
	await tap()
	for mark:int in [40,76,105,117]:
		if await _until(func():return f.frame>=mark):
			await _photo("02-sword-%d"%mark)
			if mark==105:
				await _side("02-raised",Vector3(4.66,1.6,-1.65),Vector3(0,1.42,-.8))
	await _place(Yard.ENTRY)
	await pad(RIGHT)
	await frames(50)
	await trigger(LT,true)
	await trigger(RT,true)
	await frames(96)
	await _photo("03-bow")
	await _side("03-draw",Vector3(3.29,1.33,-1.87),Vector3(0,1.11,-.24))
	await trigger(RT,false)
	await trigger(LT,false)
	await frames(68)
	await pad(STOW)
	await frames(43)
	await _side("03-slung",Vector3(2.31,1.43,2.69),Vector3(0,1.,0))
	await pad(RIGHT)
	await _until(func():return f.frame>=25.)
	await _side("03-item-box",Vector3(-3.18,1.35,-1.52),Vector3(-.21,1.,0))
	await frames(42)
	await pad(DOWN)
	await trigger(RT,true)
	await frames(52)
	await _photo("04-staff")
	await _side("04-circle",Vector3(3.64,1.76,-2.94),Vector3(.12,1.2,-.63))
	await trigger(RT,false)
	await frames(24)
	await _photo("05-bolt")
	await _side("05-launch",Vector3(4.1,1.38,-2.67),Vector3(0,1.28,-1.53))
	await frames(75)
	await pad(UP)
	await _place(Yard.RING+Vector2.DOWN*1.92,PI,17.,10.)
	room.orbit.yaw = -1.21
	room.orbit._frame(1.)
	await pad(RESET)
	await frames(15)
	await tap()
	await tap()
	await tap()
	if await _until(func():return f.bounced==0):
		await frames(2)
		await _photo("06-parry")
		await _side("06-shields",Vector3(-4.47,1.35,-1.13),Vector3(0,1.,-1.))
	if await _until(func():return f.bounced==2):
		await frames(3)
		await _side("07-overhead",Vector3(4.27,1.54,.24),Vector3(0,1.15,-.96))
	if await _until(func():return field.mode==Field.Mode.WARN):
		await _photo("08-warning")
		room.orbit.yaw = 0.
		room.orbit._frame(1.)
		await trigger(LT,true)
	if await _until(func():return field.rival.bounced==0):
		await frames(4)
		await _side("09-block",Vector3(3.33,1.58,-2.54),Vector3(0,1.,-1.))
	await trigger(LT,false)

func _controls() -> void:
	var selected := f.gear
	var first := history.size()
	var zoom:float = room.orbit.desired_distance
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	verify(room.orbit.desired_distance>zoom,"LB zooms out with a sword")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	verify(is_equal_approx(room.orbit.desired_distance,zoom),"RB restores chosen zoom")
	await pad(JOY_BUTTON_BACK)
	await pad(DOWN)
	await pad(RIGHT)
	await trigger(RT,true)
	await pad(JOY_BUTTON_B)
	verify(not room.atlas.visible and f.gear==selected and f.state==State.REST,"View, D-pad and B navigate only the map")
	await frames(18)
	await right_stick(RT,.99)
	verify(f.state==State.REST,"holding an axis over map close cannot swing")
	await trigger(RT,false)
	await pad(JOY_BUTTON_Y)
	verify(room.bag.is_open() and "loan" in room.bag.status.text,"Item Box shows temporary equipment")
	await pad(RIGHT)
	await trigger(LT,true)
	await pad(JOY_BUTTON_B)
	await frames(12)
	verify(not room.bag.is_open() and f.gear==selected and not f.guarded(),"no attack or raise through inventory")
	await trigger(LT,false)
	await pad(DOWN)
	await trigger(RT,true)
	await frames(50)
	verify(f.state==State.HELD,"staff charged before pause")
	await pad(JOY_BUTTON_START)
	verify(not f.sound.sustain.playing and not f.sound.motion.playing,"pause stops held hum and movement cues")
	await trigger(RT,false)
	await pad(JOY_BUTTON_START)
	await frames(42)
	verify(f.shot.is_empty() and f.state==State.REST and history.size()==first,"pause disarms a pending release")
	await trigger(RT,true)
	await frames(52)
	Input.joy_connection_changed.emit(0,false)
	await frames(8)
	verify(f.state==State.REST and not f.held and not f.aiming,"disconnect clears a charged trigger")
	Input.joy_connection_changed.emit(0,true)
	await right_stick(RT,.94)
	await frames(20)
	verify(f.state==State.REST,"reconnected trigger must return to neutral")
	await trigger(RT,false)
	await trigger(RT,true)
	Input.joy_connection_changed.emit(0,false)
	Input.joy_connection_changed.emit(1,true)
	await frames(18)
	await _other_pad(1,.95)
	verify(f.state==State.REST,"another device cannot inherit an active press")
	await _other_pad(1,0.)
	await _other_pad(1,.92)
	verify(f.state==State.DRAW,"new pad ID works after returning to neutral")
	await _other_pad(1,0.)
	await pad(STOW)
	await frames(22)
	Input.joy_connection_changed.emit(1,false)
	Input.joy_connection_changed.emit(0,true)
	await trigger(RT,true)
	await frames(40)
	var sparks = f.effects
	var voices = f.sound
	await pad(UP)
	await right_stick(RT,.95)
	await frames(40)
	verify(f.gear==Fighter.SWORD and f.state==State.REST and history.size()==first,"switch while held cannot fire either weapon")
	verify(f.effects==sparks and f.sound==voices and not f.effects.circle.visible and not f.sound.sustain.playing and not f.sound.strike.playing,"switch reuses the effect pool without old lights or voices")
	await trigger(RT,false)
	await press(KEY_2)
	await frames(45)
	verify(f.item_box and f.gear==Fighter.BOW,"keyboard selects remembered Item Box carry")
	var config := ConfigFile.new()
	verify(config.load(room.VIEW_SETTINGS)==OK and config.get_value("training","bow_from_box",false),"per-device carry preference saved")
	await mouse_attack(MOUSE_BUTTON_RIGHT,true)
	await mouse_attack(MOUSE_BUTTON_LEFT,true)
	await frames(101)
	verify(f.state==State.HELD and f.aiming,"mouse aim and draw")
	await mouse_attack(MOUSE_BUTTON_LEFT,false)
	await mouse_attack(MOUSE_BUTTON_RIGHT,false)
	await frames(78)
	verify(history.size()==first+1 and history[-1].kind==Fighter.BOW,"mouse release fires exactly one arrow")
	await press(KEY_3)
	await frames(16)
	await mouse_attack(MOUSE_BUTTON_LEFT,true)
	await frames(22)
	await press(KEY_C)
	await mouse_attack(MOUSE_BUTTON_LEFT,false)
	await frames(50)
	verify(f.state==State.REST and history.size()==first+1,"keyboard cancel releases no spell")
	await press(KEY_1)
	await frames(10)
	await trigger(LT,true)
	await frames(13)
	room._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(11)
	verify(not f.guarded() and not f.aiming,"focus loss drops guard")
	await trigger(LT,false)
	await press(KEY_F)
	verify(field.yard.hp==[120,120],"keyboard reset")

func mouse_attack(button:MouseButton,down:bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)
	await frames(2)

func _boundaries() -> void:
	var p := Vector2(24,-117.6)
	await _place(p)
	var before := history.size()
	await pad(DOWN)
	await trigger(RT,true)
	await frames(22)
	await right_stick(JOY_AXIS_LEFT_Y,1.)
	await frames(22)
	await right_stick(JOY_AXIS_LEFT_Y,0.)
	await trigger(RT,false)
	await frames(25)
	verify(not Yard.contains(room.actor.position) and not room.training.mine() and not room.training_gear,"leaving on foot returns the loaner")
	verify(not room.model.training_pose and room.model._hips.rotation.is_zero_approx(),"normal joint axes restored after practice")
	await pad(UP)
	await tap()
	verify(not room.training.mine() and history.size()==before,"no combat in the pasture outside")
	await right_stick(JOY_AXIS_LEFT_Y,-1.)
	await frames(44)
	await right_stick(JOY_AXIS_LEFT_Y,0.)
	await frames(12)
	verify(room.training.mine()!=null and room.training.mine().gear==Fighter.NONE,"walk back into the yard unarmed")
	await _place(Road.COURT)
	await pad(UP)
	await tap()
	verify(not room.training.mine() and not room.training_gear and room.town.speakers.bess!=null,"residents at Suncrest are safe")
	await _place(Vector2(36,-89))
	await pad(DOWN)
	await tap()
	verify(not room.training.mine() and not room.training_gear,"North Bridge and the capital stay safe")

func _key_return() -> void:
	# Simulate a spent night, distinct from the unused room on first arrival.
	room._travel(false,false)
	room.story.checkout_due = true
	await frames(48)
	room.training.visit()
	await frames(8)
	verify(room.outside and room.story.room_key==Story.KeyState.RETURNED,"express checkout still returns a spent room key")
	room._travel(false,false)
	var own:int = room.story.room_id
	var door:Vector3 = room.lodge.house.doors[own]
	var into_hall := Vector3.BACK if own<2 else Vector3.FORWARD
	room.lodge.place(room,room.story,door+into_hall*.84)
	await frames(8)
	await pad(JOY_BUTTON_A)
	await frames(24)
	verify(room.open_room==-1 and "Locked" in room.hud.toast.text,"the spent room is locked after express checkout")
	room.lodge.answer(room.story,"desk",room.lodge.BOOK+str(own))
	var paid:int = room.story.coins
	room.training.visit()
	await frames(8)
	verify(room.outside and room.story.room_key==Story.KeyState.CARRIED and room.story.coins==paid,"an outing keeps an unused paid room")
	room._travel(false,false)
	room.lodge.place(room,room.story,door+into_hall*.84)
	await frames(8)
	await pad(JOY_BUTTON_A)
	await frames(24)
	verify(room.open_room==own and room.room_swing_left<=0.,"A reopens an unused paid room after a direct visit")
	room.lodge.answer(room.story,"desk","return")
	await frames(48)
	room.training.visit()
	await frames(8)
	verify(room.outside and room.story.room_key==Story.KeyState.RETURNED and room.open_room==-1,"a checked-out traveller cannot get a free room by visiting")
	room._travel(false,false)
	room.lodge.place(room,room.story,door+into_hall*.84)
	await frames(8)
	await pad(JOY_BUTTON_A)
	verify(room.open_room==-1 and "Locked" in room.hud.toast.text,"the same door remains locked after checkout")

func _full() -> Dictionary:
	var bag := {}
	for id in Story.Goods.ITEMS.keys().slice(0,Story.Goods.BASE_SPACE):
		bag[id] = Story.Goods.STACK_LIMIT
	return bag

func _belongings() -> void:
	var s:Story = room.story
	verify(s.bag==_full() and s.equipped=="pin" and s.chest=={pear=3},"twelve full stacks, pin and luggage intact")
	verify(s.coins==0 and s.horse=="Bramble" and s.room_key==Story.KeyState.CARRIED,"free loans preserve wallet, horse and key")
	verify(s.evening.origin==Story.Evening.CITIZEN and s.evening.beacon and s.flour.carrying() and s.flour.slice=="edge","origin, lamp and unpaid flour walk intact")

func _old_slot() -> void:
	room._save()
	var other := FileAccess.get_file_as_bytes(room.save_path)
	var s := Story.new()
	s.evening.choose(s,Story.Evening.CITIZEN)
	s.evening.beacon = true
	s.flour.choose("edge")
	s.flour.choose(Story.Flour.TAKE)
	s.coins = 0
	s.bag = _full()
	s.equipped = "pin"
	s.chest = {pear=3}
	s.horse = "Bramble"
	s.room_key = Story.KeyState.CARRIED
	s.outside = true
	s.street_point = [Yard.RING.x,Yard.RING.y,PI]
	s.traveller = room.Looks.preset(2)
	s.saved_time = room.world_time.snapshot()
	verify(s.save(Slots.path(OLD_SLOT))==OK,"write a complete legacy street checkpoint")
	var old := JSON.parse_string(FileAccess.get_file_as_string(Slots.path(OLD_SLOT))) as Dictionary
	old.version = OLD_VERSION
	const ADDED := ["checkout_due","homes","wares","checkout_day","appetite_clock"]
	for field in ADDED:
		old.erase(field)
	var legacy := FileAccess.open(Slots.path(OLD_SLOT),FileAccess.WRITE)
	legacy.store_string(JSON.stringify(old))
	legacy.close()
	verify(old.version==OLD_VERSION and old.street_point.size()==3 and old.world.day==1,"unchanged Phase 2 checkpoint schema")
	room.begin_solo(OLD_SLOT)
	await frames(8)
	verify(not room.story.save_locked and room.save_path==Slots.path(OLD_SLOT),"Phase 2 version 21 slot loaded")
	verify(not room.training.has_starter(),"legacy kit stays on loan")
	var recovery:float = room.actor.position.distance_to(Road.ground(Yard.RING))
	verify(recovery>.85 and recovery<1.4 and room._free(room.actor.position),"old checkpoint under the new sparring post stays in the same meadow")
	_belongings()
	await _place(Road.COURT)
	room.training.visit()
	await frames(8)
	verify(room.actor.position.distance_to(Road.ground(Road.COURT))<.1 and not room.training.pending_visit,"shortcut cannot bypass the flour walk")
	await _place(Yard.ENTRY)
	await pad(UP)
	await tap()
	await frames(40)
	f = room.training.mine()
	verify(f.gear==Fighter.SWORD and f.state==State.STRIKE,"full Item Box and no money still allow practice")
	await frames(53)
	await pad(JOY_BUTTON_DPAD_LEFT)
	await frames(14)
	verify(room.ride.index>=0 and room.ride.mount_name()=="Bramble" and f.gear==Fighter.SWORD,"D-pad Left remains the owned horse whistle")
	if room.ride.index>=0:
		await pad(JOY_BUTTON_A)
		await frames(20)
		verify(room.ride.mounted and not room.training.mine() and not room.training_gear,"mounting removes temporary gear")
		await tap()
		verify(not room.training.mine(),"no mounted attacks")
		await pad(JOY_BUTTON_A)
		await frames(48)
		await pad(JOY_BUTTON_DPAD_LEFT)
		await frames(12)
		verify(not room.ride.mounted and room.ride.index<0,"A dismounts and the whistle recalls the horse")
	await _place(Yard.ENTRY)
	await pad(RIGHT)
	await trigger(RT,true)
	await frames(155)
	f = room.training.mine()
	verify(f and f.item_box and f.state==State.HELD,"saved while holding a conjured bow")
	verify(not room._accessories._pieces[1].visible and room.worn=="pin","Item Box draw clears a worn back piece without unequipping it")
	room._save()
	var data := JSON.parse_string(FileAccess.get_file_as_string(room.save_path)) as Dictionary
	verify(data.version==Story.VERSION and data.size()==old.size()+ADDED.size() and data.has_all(ADDED) and not data.checkout_due and data.has_all(old.keys()) and not data.has("training"),"no loaner state in a solo save")
	verify(other==FileAccess.get_file_as_bytes(Slots.path(1)),"old-slot training never overwrites the first journey")
	_belongings()

func _resume() -> void:
	var other := FileAccess.get_file_as_bytes(Slots.path(1))
	verify(Slots.numbers().size()==2,"both solo slots on disk in the second process")
	room.save_path = temp_path
	add_child(room)
	await frames(4)
	var config := ConfigFile.new()
	verify(config.load(room.VIEW_SETTINGS)==OK,"saved device settings exist after process exit")
	room.training.load_preferences(config)
	room.setup_menu(false)
	room.party.menu._show_saves(0,OLD_SLOT)
	await frames(5)
	await pad(JOY_BUTTON_A)
	await frames(15)
	verify(room._solo_running and room.save_path==Slots.path(OLD_SLOT) and room.actor.position.distance_to(Road.ground(Yard.ENTRY))<.1,"pad continues into the meadow from slot two")
	f = room.training.mine()
	verify(f and f.gear==Fighter.NONE and f.shot.is_empty(),"no held trigger, loan or projectile persists")
	verify(room._accessories._pieces[1].visible and room.worn=="pin","worn back piece returns after practice")
	_belongings()
	await pad(RIGHT)
	await frames(48)
	verify(f and f.gear==Fighter.BOW and f.item_box and f.state==State.REST,"device carry preference survives restart")
	room._save()
	verify(other==FileAccess.get_file_as_bytes(Slots.path(1)),"slot one still unchanged")

func _ready_shot() -> void:
	await trigger(RT,true)
	verify(await _until(func():return f.state==State.HELD),"trigger held for a complete draw")
	await trigger(RT,false)

func _drills() -> void:
	await _place(Yard.ENTRY)
	if f.gear!=Fighter.SWORD or not f.shield:
		await pad(UP)
		if not f.shield:await pad(UP)
	await trigger(LT,true)
	await frames(15)
	await trigger(RT,true)
	await trigger(LT,false)
	await frames(20)
	verify(f.state==State.REST and not f.guarded(),"attack held during guard cannot slip through on lowering")
	await trigger(RT,false)
	await tap()
	await frames(6)
	await pad(DOWN)
	await trigger(RT,true)
	await frames(48)
	await trigger(RT,false)
	verify(f.gear==Fighter.STAFF and f.state==State.REST,"weapon changes respect recovery and require a fresh squeeze")
	var first := history.size()
	await _place(Yard.RACK+Vector2.UP*3.75,0.,39.)
	await _ready_shot()
	verify(await _until(func():return not f.shot.is_empty(),25),"shot approaches solid rack")
	var last := Vector3.ZERO
	for tick in 32:
		if f.shot.is_empty():break
		last = f.shot.head
		await frames(1)
	print("MEASURE last bolt before rack ",last)
	verify(f.shot.is_empty() and absf(last.z-Yard.RACK.y)<.55 and last.y>Road.height(last.z)+.15 and history.size()==first,"real scenery stops flight before the yard boundary")
	await _until(func():return f.state==State.REST)
	await _place(Yard.ENTRY,PI*.5,68.)
	await _ready_shot()
	await _until(func():return not f.shot.is_empty(),25)
	last = Vector3.ZERO
	for tick in 25:
		if f.shot.is_empty():break
		last = f.shot.head
		await frames(1)
	verify(f.shot.is_empty() and Yard.contains(last) and absf(last.y-Road.height(last.z))<.17 and history.size()==first,"pitched miss stops on the hill")
	await _until(func():return f.state==State.REST)

	await _place(Yard.RING+Vector2.DOWN*3.3)
	await pad(RESET)
	await frames(13)
	await _ready_shot()
	await _until(func():return f.state==State.REST)
	verify(history.size()==first+1 and history[-1].blocked and history[-1].kind==Fighter.STAFF and field.rival.poise==Field.TIDE_HP,"a front shield intercepts the bolt before the body")
	await pad(RESET)
	await pad(RIGHT)
	await _ready_shot()
	await _until(func():return f.state==State.REST)
	verify(history.size()==first+2 and history[-1].blocked and history[-1].kind==Fighter.BOW and field.rival.poise==Field.TIDE_HP,"a raised shield also stops an arrow")
	await _place(Yard.RING+Vector2.UP*3.3,0.)
	await _ready_shot()
	await _until(func():return f.state==State.REST)
	verify(history.size()==first+3 and not history[-1].blocked and field.rival.poise==Field.TIDE_HP-Field.RANGED[Fighter.BOW],"the same arrow damages the unprotected back")
	await _place(Yard.RING+Vector2.DOWN*6.)
	await pad(RESET)
	await pad(DOWN)
	for i in 3:
		await _ready_shot()
		await _until(func():return f.state==State.REST)
	verify(field.mode==Field.Mode.DOWN and field.rival.poise==0. and field.rival.rig.tired>.9,"real damage rests the sparring partner")
	await _until(func():return field.mode==Field.Mode.WAIT,315)
	await frames(15)
	verify(field.rival.poise==Field.TIDE_HP and field.rival.rig.tired==0.,"automatic recovery without a reset")
	await _place(Yard.RING+Vector2.DOWN*1.92)
	await pad(RESET)
	await _until(func():return field.mode==Field.Mode.WARN)
	f.hurt(f.poise-1.)
	verify(await _until(func():return f.poise<=0.,265),"last point of temporary poise lost to a real cut")
	await trigger(RT,true)
	await frames(47)
	await trigger(RT,false)
	verify(f.state==State.REST and f.poise<=0.,"no attacks until recovery")
	await _place(Yard.ENTRY)
	await frames(154)
	verify(f.poise>0. and not f.aiming and not f.held,"poise recovers without money or an item")
	await pad(RESET)
	var active_model = room.look.duplicate()
	for i in room.Looks.PRESETS.size():
		room.apply_look(room.Looks.preset(i))
		await frames(4)
		verify(f.rig and f.rig.m==room.model and f.rig.weapon.visible and f.rig.anchor.distance_to(Fighter.Rig.STAFF_ANCHOR)<.0001 and f.rig.grip.global_position.distance_to(f.rig.weapon.to_global(Vector3.DOWN*Fighter.Rig.STAFF_SEAT))<.002,"live grip after changing appearance to "+room.Looks.PRESETS[i])
	room.apply_look(active_model)
	await frames(3)
	var clock:Dictionary = room.world_time.snapshot()
	room.world_time.seconds = 21.*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	await frames(4)
	verify(room.town.raining and not room.model.umbrella.open,"held weapons leave the umbrella folded")
	await pad(STOW)
	await frames(4)
	verify(room.model.umbrella.open and not room.model.training_pose,"rain gear returns when the hands are free")
	room.world_time.restore(clock)
	room.refresh_weather()
	await frames(4)
	verify(not room.model.umbrella.open,"dry weather still closes the umbrella")
	await _replacement_pad()

func _replacement_pad() -> void:
	await _place(Yard.ENTRY)
	Input.joy_connection_changed.emit(0,false)
	Input.joy_connection_changed.emit(1,true)
	var up := InputEventJoypadButton.new()
	up.device = 1
	up.button_index = UP
	up.pressed = true
	Input.parse_input_event(up)
	await frames(2)
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)
	verify(f.gear==Fighter.SWORD,"replacement pad can select a loaner")
	var run := InputEventJoypadButton.new()
	run.device = 1
	run.button_index = JOY_BUTTON_B
	run.pressed = true
	Input.parse_input_event(run)
	await _other_pad(1,-1.,JOY_AXIS_LEFT_Y)
	await frames(16)
	var distance:float = Yard.ENTRY.y-room.actor.position.z
	verify(distance>.5 and room.actor.velocity.length()>room.Model.WALK,"replacement pad walks and sprints while armed, %.2f m"%distance)
	run.pressed = false
	Input.parse_input_event(run)
	await _other_pad(1,0.,JOY_AXIS_LEFT_Y)
	await frames(16)
	var yaw:float = room.orbit.yaw
	await _other_pad(1,.94,JOY_AXIS_RIGHT_X)
	await frames(13)
	await _other_pad(1,0.,JOY_AXIS_RIGHT_X)
	verify(absf(angle_difference(yaw,room.orbit.yaw))>.1 and room.orbit.stick_pad==1,"right stick on the replacement pad controls the camera")
	await pad(JOY_BUTTON_BACK)
	var cursor:Vector2 = room.atlas.cursor
	var still:Vector3 = room.actor.position
	await _other_pad(1,.94,JOY_AXIS_LEFT_X)
	await frames(8)
	await _other_pad(1,0.,JOY_AXIS_LEFT_X)
	verify(room.atlas.visible and room.atlas.cursor.x>cursor.x+.5 and room.actor.position.distance_to(still)<.001,"replacement stick pans the map without moving the player")
	await pad(JOY_BUTTON_BACK)
	Input.joy_connection_changed.emit(1,false)
	Input.joy_connection_changed.emit(0,true)
	await _place(Yard.ENTRY)

func _other_pad(id:int,strength:float,axis:JoyAxis=RT) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = id
	event.axis = axis
	event.axis_value = strength
	Input.parse_input_event(event)
	await frames(3)

# Run at real time with --headless --max-fps 60 ... -- --mix. The dummy
# driver still mixes all three spatial voices through the game's SFX bus.
func _mix() -> void:
	room.set_effects(3,false)
	var bus := AudioServer.get_bus_index(&"SFX")
	var slot := AudioServer.get_bus_effect_count(bus)
	var meter := AudioEffectRecord.new()
	meter.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(bus,meter)
	await frames(20)
	await _place(Yard.POSTS[0]+Vector2.DOWN*Yard.LINE)
	await pad(UP)
	meter.set_recording_active(true)
	await tap()
	await tap()
	await tap()
	await _until(func():return f.state==State.REST)
	await _sound_peak(meter,"Cinderbell and wood")
	await _place(Yard.RING+Vector2.DOWN*1.92)
	await pad(RESET)
	await frames(14)
	meter.set_recording_active(true)
	await tap()
	await _until(func():return f.state==State.REST)
	verify(f.sound.strike.stream==Fighter.Sound.GUARD[0],"blocked sword chose metal")
	await _sound_peak(meter,"guard and rebound")
	await _place(Yard.ENTRY)
	meter.set_recording_active(true)
	await pad(RIGHT)
	await _ready_shot()
	await _until(func():return f.state==State.REST)
	await _sound_peak(meter,"Willowbank draw and arrow")
	await pad(DOWN)
	meter.set_recording_active(true)
	await trigger(RT,true)
	await frames(90)
	verify(f.sound.sustain.playing and f.sound.sustain.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"live charging loop")
	await trigger(RT,false)
	await _until(func():return f.state==State.REST)
	await frames(16)
	verify(not f.sound.sustain.playing and f.shot.is_empty(),"held hum ends with release")
	await _sound_peak(meter,"Nightfall hum and bolt")
	room.set_effects(0,false)
	verify(AudioServer.is_bus_mute(bus) and f.sound.motion.bus==&"SFX" and f.sound.sustain.bus==&"SFX" and f.sound.strike.bus==&"SFX","player mute covers all three voices")
	AudioServer.remove_bus_effect(bus,slot)

func _sound_peak(meter:AudioEffectRecord,label:String) -> void:
	meter.set_recording_active(false)
	var clip := meter.get_recording()
	var peak := 0
	if clip:
		var bytes := clip.data
		for i in range(0,bytes.size(),2):
			peak = maxi(peak,absi(bytes.decode_s16(i)))
		clip.save_to_wav("user://"+label+".wav")
	verify(peak>0 and peak<32767,label+" SFX peak "+str(peak))
	await frames(8)
