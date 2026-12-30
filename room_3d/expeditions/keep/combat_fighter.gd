extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## One temporary set of loaners. The host owns the clock and the hit ledger.
## Nothing here belongs in a traveller's saved Item Box or wallet.
const Score := preload("res://room_3d/expeditions/shared/combat_score.gd")
const Rig := preload("res://room_3d/expeditions/keep/combat_performer.gd")
const Effects := preload("res://room_3d/expeditions/keep/combat_flourish.gd")
const Sound := preload("res://room_3d/expeditions/shared/combat_sound.gd")
const Model := preload("res://room_3d/oracle_model.gd")
const SWORD := Score.SWORD
const BOW := Score.BOW
const STAFF := Score.STAFF
const NONE := -1
enum InputCode { BLADE, BOW_BACK, BOW_BOX, WAND, PRESS, RELEASE, AIM, LOWER, STOW, RESET, CLEAR, VISIT, PICKUP, NEXT_ARM, PREV_ARM, ART_ONE, ART_TWO, ART_THREE }
enum State { REST, STRIKE, EQUIP, STOW, STORED, DRAW, HELD, RELEASE, CANCEL }
const REST := [17.,52.,14.]
const FREEZE := [-1.,144.,59.]
const FINISH := [164.,206.,139.]
const ACTIVE := [Vector2(35,46),Vector2(72,82),Vector2(114,124)]
const RAISE_RATE := 5.8
const LOWER_RATE := 8.5
const BRACED := .82
const SWITCH_TIME := .22
const CANCEL_RATE := 2.4
const FOCUS_HEIGHT := .96
const RECOIL_TIME := 25.
const STOW_BEGIN := 220.
const STOW_END := 260.
const EQUIP_BEGIN := 10.
const STAMINA := 100
const RECOVER_TIME := 3.0
const RECOVER_RATE := 18.
const PARRY_SIDE := [1.,-1.,0.]
const REST_RESPONSE := 4.8
const FLINCH_TIME := .29

var slot: int
var actor: Node3D
var model: Model
var rig: Rig
var effects: Effects
var sound: Sound
var kit
var track: Score
var camera: Camera3D
var sparring := false
var gear := NONE
# 0 is the original model. Slots 1..3 select the three studies in this family.
var variant := 0
var arts
enum Blade { CINDERBELL, GROZABRAND }
var blade:=Blade.GROZABRAND
var shield := true

var item_box := false
var state := State.REST
var frame := 0.
var previous := 0.
var steps := 1
var held := false
var aiming := false
var raised := 0.
var lift := 0.
var hit_age := RECOIL_TIME
var defended := -1
var bounced := -1
var bounce_plane := Plane()
var bounce_frame := 0.
var hit := {}
var shot := {}
var fired := false
const FREE_AIM := 0 # Practice subjects have negative IDs.
var pad_assist := false
var subject := FREE_AIM
var aim := Vector2.ZERO
var target := Vector3.ZERO
var cooldown := 0.
var poise := float(STAMINA)
var rest := 0.
var blocked_ui := false
var clock := 0.
var last_position := Vector3.ZERO
var last_inner := Vector3.ZERO
var last_outer := Vector3.ZERO
var moving := Vector3.ZERO
var serial := 0
var previous_poise := float(STAMINA)
var flinch_time := FLINCH_TIME

func has_grozabrand() -> bool:
	return gear==SWORD and blade==Blade.GROZABRAND and variant==0

func _init(number:int,root:Node3D,body:Model,k,score:Score,lens:Camera3D,npc:=false) -> void:
	slot = number
	actor = root
	model = body
	kit = k
	track = score
	camera = lens
	sparring = npc
	last_position = actor.position
	aim = Vector2(actor.rotation.y,0)

func dispose() -> void:
	if rig:
		rig.detach()
		rig = null
	if is_instance_valid(effects):
		effects.hide()
		effects.queue_free()
	effects = null
	if sound:
		sound.close()
		sound = null

func _rest() -> void:
	state = State.REST
	frame = REST[gear] if gear!=NONE else 0.
	steps = 1
	hit.clear()
	fired = false
	bounced = -1

func clear() -> void:
	if arts:
		arts.cancel()
	# Losing focus or opening a menu never counts as a trigger release.
	subject = FREE_AIM
	held = false
	aiming = false
	raised = 0.
	lift = 0.
	hit_age = RECOIL_TIME
	shot.clear()
	if sound:
		sound.silence()
	if state!=State.REST and state!=State.STORED:
		cooldown = maxf(cooldown,SWITCH_TIME)
		_rest()

func select(kind:int,box:=false) -> void:
	if gear==kind and gear==SWORD:
		shield = not shield
	if gear!=kind and arts:
		arts.clean()
	clear()
	gear = kind
	variant = arts.variants[kind] if arts and kind!=NONE else 0
	item_box = box
	_rest()
	if gear==BOW:
		state = State.EQUIP
		frame = EQUIP_BEGIN
	serial += 1

func request(code:int) -> void:
	if arts and arts.busy and code not in [InputCode.CLEAR,InputCode.RELEASE,InputCode.LOWER]:
		return
	match code:
		InputCode.CLEAR:
			clear()
		InputCode.RELEASE:
			held = false
			if state==State.HELD:
				state = State.RELEASE
		InputCode.LOWER:
			aiming = false
		InputCode.AIM:
			aiming = gear!=NONE and poise>0. and (gear!=SWORD or shield)
		InputCode.BLADE: select(SWORD)
		InputCode.BOW_BACK,InputCode.BOW_BOX: select(BOW,code==InputCode.BOW_BOX)
		InputCode.WAND: select(STAFF)
		InputCode.STOW:
			held = false
			aiming = false
			if gear==NONE:
				return
			if state in [State.DRAW,State.HELD]:
				state = State.CANCEL
			elif gear==BOW and state==State.REST:
				state = State.STOW
				frame = STOW_BEGIN
			else:
				select(NONE)
		InputCode.PRESS:
			if held or gear==NONE or cooldown>0 or poise<=0.:
				return
			held = true
			if state==State.STRIKE:
				# The first extra edge commits the return. A third press can
				# commit the overhead up to the second authored branch point.
				if steps<3 and frame<=Score.JOIN[steps-1]:
					steps += 1
				return
			if state==State.STORED:
				state = State.EQUIP
				frame = EQUIP_BEGIN
				return
			if state!=State.REST or (gear==SWORD and (aiming or raised>.1)):
				return
			begin(1)

func begin(count:int) -> void:
	_rest()
	state = State.STRIKE if gear==SWORD else State.DRAW
	steps = count
	serial += 1

func active_cut() -> int:
	if state==State.STRIKE:
		for i in steps:
			if frame>=ACTIVE[i].x and frame<=ACTIVE[i].y:
				return i
	return -1

func focused() -> bool:
	return gear!=NONE and (aiming or state in [State.DRAW,State.HELD,State.RELEASE])

func guarded() -> bool:
	return gear==SWORD and shield and aiming and raised>=BRACED and state==State.REST and poise>0.

func rebound(cut:int,plane:Plane) -> void:
	bounced = cut
	bounce_plane = plane
	bounce_frame = frame
	rig.rebound(plane,cut,0.)

func guard_kick(cut:int) -> void:
	defended = cut
	hit_age = 0.

func hurt(damage:float) -> void:
	poise = maxf(0.,poise-damage)
	rest = RECOVER_TIME
	if poise<=0.:
		clear()

func advance(delta:float) -> void:
	clock += delta
	previous = frame
	cooldown = maxf(0.,cooldown-delta)
	rest = maxf(0.,rest-delta)
	if not sparring and rest<=0.:
		poise = minf(STAMINA,poise+delta*RECOVER_RATE)
	var lift_guard := gear==SWORD and shield and state==State.REST and aiming and poise>0.
	raised = move_toward(raised,1. if lift_guard else 0.,delta*(RAISE_RATE if lift_guard else LOWER_RATE))
	var ticks := delta*Score.FPS
	hit_age = minf(RECOIL_TIME,hit_age+ticks)
	match state:
		State.STRIKE:
			frame += ticks
			if frame>=Score.READY[steps-1]:
				_rest()
		State.EQUIP:
			frame += ticks
			if frame>=REST[BOW]:
				_rest()
				if held:
					begin(1)
		State.STOW:
			frame += ticks
			if frame>=STOW_END:
				state = State.STORED
				frame = 0.
		State.DRAW,State.RELEASE:
			frame += ticks
			if state==State.DRAW and frame>=FREEZE[gear]:
				frame = FREEZE[gear]
				state = State.HELD if held else State.RELEASE
			elif frame>=FINISH[gear] and shot.is_empty():
				_rest()
			elif frame>FINISH[gear]:
				frame = FINISH[gear]
		State.CANCEL:
			frame -= ticks*CANCEL_RATE
			if frame<=REST[gear]:
				_rest()

func _stance(delta:float) -> void:
	# Use the change in host poise on both sides of the connection.
	# This is purely visual and adds no second gameplay clock.
	if poise<previous_poise:
		flinch_time = 0.
	previous_poise = poise
	flinch_time = minf(flinch_time+delta,FLINCH_TIME)
	var idle := state==State.REST and not aiming
	rig.tired = move_toward(rig.tired,1. if poise<=0. else 0.,delta*REST_RESPONSE) if idle else 0.
	rig.flinch = sin(PI*flinch_time/FLINCH_TIME) if idle and flinch_time<FLINCH_TIME and not TrialPrefs.reduced_motion else 0.
	rig.set_variant(variant)
	rig.set_charge(arts.cells if arts else 0)
	rig.strikes = steps
	if arts and arts.busy:
		rig.strikes = 3 if arts.action in [arts.M.HIGH_WATER,arts.M.KILN] else (2 if arts.action==arts.M.SLIPSTREAM else 1)
	rig.item_box = item_box
	rig.idle_clock = clock
	rig.resting = 1. if state in [State.REST,State.STORED,State.HELD] and not TrialPrefs.reduced_motion else 0.
	rig.travel = actor.basis.inverse()*moving
	if gear==SWORD:
		rig.deflected = bounced>=0 and (active_cut()==bounced or frame<Score.CONTACTS[SWORD][bounced]+([10.,10.,30.][bounced] as float))
		var guard := rig.guard
		guard.active = shield
		guard.raised = raised
		guard.lift = lift
		guard.recoil = 0.
		guard.side = 0.
		if hit_age<RECOIL_TIME and defended>=0:
			var weight := 1. if defended==2 else .73
			guard.recoil = weight*sin(minf(hit_age/6.,1.)*PI*.5)*exp(-maxf(hit_age-4.,0.)*.137)*(1.-smoothstep(16.,RECOIL_TIME,hit_age))
			guard.side = PARRY_SIDE[defended]*guard.recoil
	elif gear==BOW and target!=Vector3.ZERO:
		rig.aim_target = model.to_local(target)
	if gear==SWORD and arts and arts.busy and arts.action in [arts.M.TEMPER,arts.M.FIRST_LIGHT,arts.M.DAWN] and shield:
		rig.guard.raised = smoothstep(0.,.10,arts.time)*(1.-smoothstep(.0,.19,.19-arts.ward))
	rig.pose(arts.frame() if arts and arts.busy else frame)
	if gear==SWORD and bounced>=0 and not (arts and arts.busy):
		rig.rebound(bounce_plane,bounced,frame-bounce_frame)

func pose(delta:float,visible:bool,draw_now:=true) -> void:
	if rig and (gear==NONE or not is_instance_valid(rig.m) or rig.m!=model):
		dispose()
	elif rig and (rig.kind!=gear or rig.electrified!=has_grozabrand()):
		# Swap the hand fittings only. The same actor owns the pool of
		# sparks, ribbons and voices until leaving the yard or changing look.
		rig.detach()
		rig = null
		if effects:
			effects.reset_loaner()
			sound.reset_loaner()
	if gear==NONE:
		return
	if not rig:
		rig = Rig.new(kit,model,track,gear,sparring,has_grozabrand())
	# The host can be indoors while another player is out here. Their pose
	# must still be simulated so collision never depends on camera culling.
	if sparring or model.training_pose:
		model.pose(delta,0,0)
	var step := actor.position-last_position
	step.y = 0.
	if step.length_squared()>.000001:
		moving = step.normalized()
	last_position = actor.position
	_stance(delta)
	if visible and not effects:
		effects = Effects.new()
		model.add_child(effects)
		effects.setup(kit,camera)
		sound = Sound.new(actor)
	if draw_now:
		present(delta,visible)

func present(delta:float,visible:bool) -> void:
	if rig:
		rig.reveal(self,delta,visible)
	if effects:
		effects.visible = visible
		if visible:
			effects.draw(rig,arts.frame() if arts and arts.busy else frame,delta,shot,state==State.HELD)
		sound.follow(self,visible,delta)

func impact(at:Vector3,normal:Vector3,kind:int,cut:int,block:bool) -> void:
	if effects and effects.visible:
		var up := Vector3.UP if absf(normal.y)<.98 else Vector3.RIGHT
		var tangent := up.cross(normal).normalized()
		effects.impact(at,Basis(tangent,normal.cross(tangent),normal),kind,cut,block)
		sound.contact(kind,cut,block,at)
