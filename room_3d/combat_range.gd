extends Node
## The same yard is accessible on foot or by an explicit pause-menu visit.
## The same controls work in the two marked habitats. Streets and lanes are safe.
const Field := preload("res://room_3d/combat_field.gd")
const Fighter := Field.Fighter
const Score := Field.Score
const Yard := Field.Yard
const Sites := Field.Sites
const Cmd := Fighter.InputCode
const Guide := preload("res://room_3d/combat_guide.gd")
const Arms := preload("res://room_3d/armoury/road.gd")
const Chord := preload("res://room_3d/armoury/chord.gd")
var arms := Arms.new()
var chord := Chord.new()
const Sync := preload("res://room_3d/combat_sync.gd")
const PRESS := .44
const RELEASE := .22
const MOUSE := -2
const TRIGGER := [JOY_AXIS_TRIGGER_RIGHT,JOY_AXIS_TRIGGER_LEFT]
# The exploration map also binds the D-pad to walking. Keep those actions
# intact outside the yard. Inside, use identical dead zones and all their
# keyboard and stick bindings without turning a kit change into a footstep.
const MOVES := [&"move_left",&"move_right",&"move_up",&"move_down"]
const WALK := [&"yard_left",&"yard_right",&"yard_up",&"yard_down"]
const LOCAL := 0
const AIM_PITCH := 25.
const MAX_UP := 28.
const MAX_DOWN := -38.
const VISIT_DELAY := 1.0
# Skip remote interpolation across a quick visit from elsewhere in town.
const MAX_JUMP := 6.
var room
var field:Field
var score:Score
var panel:Guide
var sync := Sync.new()
var prefer_box := false
var triggers := [false,false]
var locked := [false,false]
var devices := [-1,-1]
var was_blocked := false
var was_here := false
var pending_visit := false
var visiting := {}
var hidden := false
var _send_in := 0.
var _was_active := false

func build(scene) -> void:
	room = scene
	process_physics_priority = scene.process_physics_priority+1
	# Bake the six shared tracks during scene setup, before the first visit.
	_prepare_score()
	field = Field.new()
	field.setup(room,score)
	field.wildlife.build(self)
	field.landed.connect(_landed)
	add_child(arms)
	arms.build(self)
	# The opponent's first fitting is the largest one. Finish it behind
	# the title screen, then keep the yard asleep until someone is nearby.
	field.rival.pose(0.,true)
	panel = Guide.new()
	room.hud.add_child(panel)
	panel.build(self)
	Input.joy_connection_changed.connect(_device_changed)
	for i in MOVES.size():
		if InputMap.has_action(WALK[i]):
			continue
		InputMap.add_action(WALK[i],InputMap.action_get_deadzone(MOVES[i]))
		for binding in InputMap.action_get_events(MOVES[i]):
			if not binding is InputEventJoypadButton:
				InputMap.action_add_event(WALK[i],binding)

func load_preferences(config:ConfigFile) -> void:
	var carry = config.get_value("training","bow_from_box",false)
	prefer_box = carry if carry is bool else false

func walk() -> Vector2:
	return Input.get_vector(WALK[0],WALK[1],WALK[2],WALK[3])

func _prepare_score() -> void:
	score = Score.new()
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	score.add_child(player)
	add_child(score)

func _online() -> bool:
	return room.party!=null and room.party.active

func _guest() -> bool:
	return _online() and not room.party.hosting

func local_slot() -> int:
	return room.party.slot if _online() else LOCAL

func mine() -> Fighter:
	return field.fighters.get(local_slot()) if field else null

func eligible(body) -> bool:
	return body.outside and (Yard.contains(body.actor.position) or Sites.zone(body.actor.position)!=Sites.NONE or Field.Map.at(body.actor.position)>=0) and not body.ride.mounted and body.ride.grace<=0. and not body.occupied and not body.passage.crossing and not body.portal.opening

func blocked() -> bool:
	return (not room._solo_running and not _online()) or room.bag.is_open() or room.atlas.visible or room.hud.panel.visible or (room.party and room.party.menu.is_open())

func sight() -> Vector2:
	var pitch := clampf(AIM_PITCH-rad_to_deg(room.orbit.pitch),MAX_DOWN,MAX_UP)
	return Vector2(wrapf(room.orbit.yaw+PI,-PI,PI),deg_to_rad(pitch))

func has_starter() -> bool:
	return not _online() and not room.story.arrival.is_empty()

func starter_sword() -> void:
	# Use the same grip, input lock and clearance checks as 1 / Up.
	if not has_starter() or blocked() or not eligible(room):
		return
	_lock_held()
	_submit(Cmd.STOW if blade_equipped() else Cmd.BLADE)

func blade_equipped() -> bool:
	var f := mine()
	return f!=null and f.gear==Fighter.SWORD

func _device_changed(device:int,connected:bool) -> void:
	if not connected:
		chord.drop(device)
	if not connected and (device in devices or device==room.orbit.stick_pad):
		interrupt()
		# The replacement pad may have a different Godot device number.
		# Its first neutral sample unlocks that trigger without a shot.
		for i in triggers.size():
			if devices[i]==device:
				triggers[i] = false
				devices[i] = -1
		room.orbit.stick_velocity = Vector2.ZERO
		room.orbit.zoom_button = JOY_BUTTON_INVALID

func interrupt() -> void:
	chord.reset()
	for i in triggers.size():
		locked[i] = triggers[i] or locked[i]
	if mine():
		_submit(Cmd.CLEAR)

func _equipment(event:InputEvent) -> bool:
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return false
	var f := mine()
	var enabled := f!=null and f.gear!=Fighter.NONE and not blocked() and eligible(room)
	var code := chord.read(event,enabled,enabled and (f.variant>0 or _guest()))
	if code==Chord.PASS:
		return false
	room.hints.using_pad = event is InputEventJoypadButton
	if code==Chord.TAP:
		if panel.legend.opened<panel.legend.LINGER:
			room.orbit.zoom(room.orbit.WHEEL_FACTOR)
	elif code>=0:
		_lock_held()
		_submit(Cmd.NEXT_ARM+code)
	return true

func _input(event:InputEvent) -> void:
	if _equipment(event):
		get_viewport().set_input_as_handled()
		return
	# Observe releases even when GUI focus consumes the rest of the event.
	# A high analogue value repeated after a menu closes is not a new tap.
	var index := -1
	var strength := 0.
	var source := event.device
	if event is InputEventJoypadMotion:
		index = TRIGGER.find(event.axis)
		strength = event.axis_value
	elif event is InputEventMouseButton:
		source = MOUSE
		index = [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT].find(event.button_index)
		strength = float(event.pressed)
	if index<0 or not is_finite(strength) or (triggers[index] and devices[index]!=source):
		return
	if strength>RELEASE and strength<PRESS:
		return
	var pressed := strength>=PRESS
	if not pressed:
		locked[index] = false
	if pressed==triggers[index]:
		return
	triggers[index] = pressed
	devices[index] = source
	var f := mine()
	var cursor := event is InputEventMouseButton and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name()!="headless"
	# A guest may press immediately after D-pad selection, before a state
	# packet has arrived. Both requests travel on the same reliable channel.
	if blocked() or not eligible(room) or (not _guest() and (not f or f.gear==Fighter.NONE)) or cursor:
		locked[index] = pressed
		return
	if locked[index]:
		return
	room.hints.using_pad = event is InputEventJoypadMotion
	_submit((Cmd.PRESS if pressed else Cmd.RELEASE) if index==0 else (Cmd.AIM if pressed else Cmd.LOWER))
	get_viewport().set_input_as_handled()

func handle(event:InputEvent) -> bool:
	if event.is_echo() or blocked() or not eligible(room):
		return false
	var key:Key = event.keycode if event is InputEventKey and event.pressed else KEY_NONE
	var button:JoyButton = event.button_index if event is InputEventJoypadButton and event.pressed else JOY_BUTTON_INVALID
	var code := -1
	var f := mine()
	if key==KEY_1 or button==JOY_BUTTON_DPAD_UP:
		code = Cmd.BLADE
	elif key==KEY_2 or button==JOY_BUTTON_DPAD_RIGHT:
		if f and f.gear==Fighter.BOW:
			prefer_box = not prefer_box
			room._save_preferences()
		code = Cmd.BOW_BOX if prefer_box else Cmd.BOW_BACK
	elif key==KEY_3 or button==JOY_BUTTON_DPAD_DOWN:
		code = Cmd.WAND
	elif key==KEY_C or button==JOY_BUTTON_LEFT_STICK:
		code = Cmd.STOW
	elif key==KEY_F or button==JOY_BUTTON_X:
		code = Cmd.RESET if Yard.contains(room.actor.position) else Cmd.PICKUP
	if code<0:
		return false
	if code!=Cmd.PICKUP:
		_lock_held()
	room.hints.using_pad = event is InputEventJoypadButton
	_submit(code)
	return true

func _lock_held() -> void:
	for i in triggers.size():
		locked[i] = triggers[i]

func visit() -> void:
	pending_visit = true
	_submit(Cmd.VISIT)

func _submit(code:int) -> void:
	if _guest():
		room.party.training_request(code)
	else:
		command(local_slot(),code,sight(),room.hints.using_pad)

func _body(slot:int):
	if _online():
		var member = room.party.play.members.get(slot)
		return member.body if member else null
	return room if slot==LOCAL else null

func _enter(slot:int,body) -> Fighter:
	if not field.fighters.has(slot):
		field.fighters[slot] = Fighter.new(slot,body.actor,body.model,body.kit,score,room.orbit.lens)
	var f:Fighter = field.fighters[slot]
	f.model = body.model
	arms.bind(f)
	return f

func depart(slot:int) -> void:
	visiting.erase(slot)
	if not field or not field.fighters.has(slot):
		return
	var f:Fighter = field.fighters[slot]
	field.fighters.erase(slot)
	if f.arts:
		f.arts.clean()
	f.dispose()
	if field.fighters.is_empty() and not _guest():
		field.reset()
	if is_instance_valid(f.actor):
		var body = f.actor.get_parent()
		body.training_gear = false
		body.training_lock = false

func _visit(slot:int,body) -> void:
	if Field.Map.at(body.actor.position)>=0:
		room.depths._note(slot,"Take the lift to the surface before visiting the yard.")
		return
	var session = room.party if _online() else null
	var story = session.play.members[slot].story if session else room.story
	var refused:bool = body.ride.mounted or body.ride.grace>0. or body.occupied!=null or body.rest_left>0. or body.passage.crossing or body.portal.opening or body.passage.opening
	var delivery:bool = story.flour.carrying() and body.outside and body.actor.position.z<Yard.LIMIT.position.y
	if session:
		refused = refused or session.play.members[slot].speaker!="" or session.trades.busy(slot)
	if refused or delivery or visiting.get(slot,0.)>0.:
		var note := "Finish the flour walk first." if delivery else "Stand on foot, clear of doors and conversations, to visit."
		if session:
			session.cue(slot,"training",note)
		else:
			arrive(note)
		return
	visiting[slot] = VISIT_DELAY
	# A shortcut out of the lodge uses the same checkout as the key drop.
	var key_notice := ""
	if room.lodge.needs_checkout(body,story,true):
		key_notice = room.lodge.check_out(story)
	if body.in_guild or body.in_tavern or body.shop_id:
		room.guild.place(body,story,false,Vector3.INF,body.in_tavern,body.shop_id)
	elif not body.outside:
		if session:
			session.play._change_zone(body,true)
		else:
			room._travel(true,false)
	body.open_room = -1
	body.nearby = null
	body.actor.position = Yard.spawn_at(slot)
	body.actor.velocity = Vector3.ZERO
	body.actor.rotation.y = PI
	body.actor.reset_physics_interpolation()
	story.outside = true
	var f := _enter(slot,body)
	f.select(Fighter.NONE)
	f.aim = Vector2(PI,0.)
	if session:
		session.progress.request_save()
		if key_notice:
			session.send_market(slot,key_notice)
		session.cue(slot,"training","")
	else:
		arrive("")
		if key_notice:
			room.hud.notify(key_notice)
		room._save()

func arrive(note:String) -> void:
	pending_visit = note.is_empty()
	if note:
		room.hud.notify(note)

func command(slot:int,code:int,axis:Vector2,pad:=false) -> void:
	if _guest() or code<0 or code>Cmd.ART_THREE or not axis.is_finite():
		return
	var body = _body(slot)
	if not body:
		return
	if code==Cmd.VISIT:
		_visit(slot,body)
		return
	if not eligible(body):
		return
	var f := _enter(slot,body)
	if code==Cmd.CLEAR:
		f.clear()
		f.blocked_ui = true
		return
	if slot==local_slot() and blocked():
		return
	if _online() and (room.party.play.members[slot].speaker!="" or room.party.trades.busy(slot)):
		return
	f.blocked_ui = false
	f.pad_assist = pad
	set_aim(slot,axis)
	if code>=Cmd.NEXT_ARM:
		if f.gear==Fighter.NONE or f.poise<=0. or f.arts.busy:
			return
		if code in [Cmd.NEXT_ARM,Cmd.PREV_ARM]:
			f.arts.cycle(1 if code==Cmd.NEXT_ARM else -1)
		elif f.variant:
			field.facing(f)
			var right := Vector3(cos(f.aim.x),0.,-sin(f.aim.x))
			f.arts.cast(code-Cmd.ART_ONE,signf(right.dot(f.actor.velocity)))
		return
	if code==Cmd.PICKUP:
		if f.poise>0.:
			field.wildlife.collect(slot,body,Sites.zone(body.actor.position))
		return
	if code==Cmd.RESET:
		if Yard.contains(body.actor.position) and field.reset_delay<=0.:
			field.reset()
			for trainee in field.fighters.values():
				if trainee.arts:
					trainee.arts.reset()
			f.poise = Fighter.STAMINA
			f.clear()
			if _online():
				room.party.cue(slot,"training","Training yard reset")
			else:
				room.hud.notify("Training yard reset")
		return
	f.request(code)

func set_aim(slot:int,axis:Vector2) -> void:
	if not field or not field.fighters.has(slot) or not axis.is_finite():
		return
	var f:Fighter = field.fighters[slot]
	f.aim = Vector2(wrapf(axis.x,-PI,PI),clampf(axis.y,deg_to_rad(MAX_DOWN),deg_to_rad(MAX_UP)))

func _refresh_member(slot:int,body,dt:float) -> void:
	if not eligible(body):
		if field and field.fighters.has(slot):
			depart(slot)
		return
	var f := _enter(slot,body)
	if slot==local_slot():
		f.aim = sight()
		f.blocked_ui = blocked()
	elif _online():
		var member = room.party.play.members[slot]
		if member.training_paused or member.training_ttl<=0. or member.speaker or room.party.trades.busy(slot):
			f.clear()
			f.blocked_ui = true
		else:
			f.blocked_ui = false
	body.training_gear = f.gear!=Fighter.NONE
	body.training_lock = f.focused() or f.state==Fighter.State.STRIKE or f.arts.busy
	var facing := field.facing(f)
	if f.arts.busy:
		facing = atan2(f.arts.aim.x,f.arts.aim.z)
	if f.arts.busy or f.focused() or (body.training_lock and f.subject!=Fighter.FREE_AIM):
		body.actor.rotation.y = rotate_toward(body.actor.rotation.y,facing,body.TURN_RATE*dt)
	if body.training_gear and body.model.umbrella.open:
		body.rain_gear()

func _physics_process(dt:float) -> void:
	var here := eligible(room)
	var pause := blocked()
	if (pause and not was_blocked) or (not here and was_here):
		interrupt()
	was_blocked = pause
	was_here = here
	if (_online() and room.party._leaving) or (not _online() and not room._solo_running):
		panel.hide()
		return
	if pending_visit and here and room.actor.position.distance_to(Yard.spawn_at(local_slot()))<1.:
		pending_visit = false
		room.orbit.lodge_camera.take_control()
		room.orbit.yaw = 0.
		room.orbit.pitch = deg_to_rad(AIM_PITCH)
		room.orbit.pan_time = room.orbit.PAN_TIME
		room.orbit._frame(1.)
	if not _guest():
		for slot in visiting.keys():
			visiting[slot] = maxf(0.,visiting[slot]-dt)
		if _online():
			for slot:int in room.party.play.members:
				_refresh_member(slot,_body(slot),dt)
		else:
			_refresh_member(LOCAL,room,dt)
	var seen:bool = room.outside and Yard.nearby(room.actor.position)
	field.yard.fighter_root.visible = seen
	if not _online() and pause:
		panel.hide()
		return
	field.wildlife.tick(dt)
	room.depths.tick(dt)
	if _guest():
		sync.present(field,dt,seen)
	else:
		if seen or not field.fighters.is_empty():
			field.tick(dt,seen)
		field.wildlife.flush()
		room.depths.flush()
		if _online():
			_send_in -= dt
			if _send_in<=0.:
				_send_in = 1./room.party.UPDATE_HZ
				var active := not field.fighters.is_empty()
				if active or _was_active:
					room.party.send_training(sync.pack(field))
				_was_active = active
	if seen or not field.fighters.is_empty():
		panel.opponent(field)
		field.yard.update(dt,room.orbit.lens)
	arms.render(dt)
	panel.visible = here and not pause
	if panel.visible:
		if not room.hints.keycap.visible or room.depths.local()>=0 or room.depths.prompt(room,room.story):
			room.hints.bar.hide()
		panel.show_action(mine(),room.hints.using_pad,dt)

func receive(data:PackedFloat32Array) -> void:
	if not _guest():
		return
	sync.receive(self,field,data)

func _landed(source:int,subject:int,kind:int,cut:int,damage:int,at:Vector3,normal:Vector3,guard:bool) -> void:
	if _online() and room.party.hosting:
		room.party.send_impact(source,subject,kind,cut,damage,at,normal,guard)
	show_hit(source,subject,kind,cut,damage,at,normal,guard)

func show_hit(source:int,subject:int,kind:int,cut:int,damage:int,at:Vector3,normal:Vector3,guard:bool) -> void:
	if not field:
		return
	var f:Fighter = field.rival if source==Field.TIDE else field.fighters.get(subject if Sites.wild(source) or Field.Map.is_foe(source) else source)
	if f:
		f.impact(at,normal,kind,cut,guard)
	if source==local_slot() or subject==local_slot():
		panel.contact(guard,damage,at,subject==local_slot())
