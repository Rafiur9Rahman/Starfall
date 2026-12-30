extends "party_check.gd"
## Split across the inn, training and Suncrest, then regroup with four kits.
## Cross the path of a charged shot and reconnect after leaving mid-guard.
## Overlap four techniques, then shelter and heal another player.
const Field := preload("res://room_3d/combat_field.gd")
const Fighter := Field.Fighter
const Yard := Field.Yard
const Road := Field.Road
const RT := JOY_AXIS_TRIGGER_RIGHT
const LT := JOY_AXIS_TRIGGER_LEFT
const SESSION := 180.
# Allow all four processes and a reconnect to load before the shower
# ends. The old 20:45 preset clears after about 106 real seconds.
# Seed 50 rains for two consecutive periods, then clears at 14:00.
const YARD_SEED := 50
const RAIN_START := 10.75
const DRY_CHECK := 14.75
const RETURN := Vector2(16.8,-129.08)
const TARGET := Vector2(23,-127)
const READY_YARD := "yard-ready"
const SNAPSHOT_LIMIT := 900
const MIX_SETTLE_FRAMES := 12
var field:Field
var resumed := false
var trace_kit := false
var _last_input := {}
var _parries:Array[int] = []
var _saw_rebound := false
var _saw_return := false

func _ready() -> void:
	set_physics_process(false)
	var args := OS.get_cmdline_user_args()
	if args.size() not in [3,4] or not args[2].contains("starfall-party-"):
		get_tree().quit(2)
		return
	role = args[0]
	signals_dir = args[2]
	resumed = args.size()==4
	var profile := signals_dir.get_base_dir().path_join(role)
	if role not in FIRST_PARTY or not ProjectSettings.globalize_path(SAVE).replace("\\","/").begins_with(profile+"/") or (
			FileAccess.file_exists(SAVE) or FileAccess.file_exists(Looks.FILE)!=resumed):
		verify(false,"must use isolated test profiles")
		return
	if not resumed:
		verify(Looks.save(character(role))==OK,"test appearance")
	_open_room()
	party.port = args[1].to_int()
	room.set_view_distance(0,false)
	await get_tree().physics_frame
	if role=="host":
		party.host(HOST)
		verify(party.hosting,"host created")
		room.world_time.weather_seed = YARD_SEED
		room.world_time.seconds = RAIN_START*room.WorldTime.HOUR_SECONDS
		room.refresh_weather()
	else:
		party.join(HOST)
		await until(func():return party.active and members.has(0) and members[0].received,"admission",GROUP_WAIT)
	if not resumed:
		await pad(JOY_BUTTON_B)
		await until(func():return room.story.evening.origin==Evening.LATER,"journal")
	if role=="host":
		print("READY host")
		await _server()
	elif resumed:
		await _reconnect()
	elif role=="guest":
		await _caster()
	elif role=="late":
		await _archer()
	else:
		await _observer()
	verify(not FileAccess.file_exists(SAVE),"co-op cannot touch solo files")
	# Let the mixer release positional streams before closing the process.
	trace_kit = false
	room.town.sound.enabled = false
	room.queue_free()
	for tick in MIX_SETTLE_FRAMES:
		await get_tree().process_frame
	if not failed:
		print("PASS ",role)
	get_tree().quit(int(failed))

func _flag(key:String) -> void:
	var file := FileAccess.open(signals_dir.path_join(key),FileAccess.WRITE)
	file.close()

func _pull(axis:JoyAxis,amount:float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = amount
	Input.parse_input_event(event)
	for i in 3:
		await get_tree().process_frame

func _visit() -> void:
	await pad(JOY_BUTTON_START)
	for i in 4:
		await pad(JOY_BUTTON_DPAD_DOWN)
	var focus := get_viewport().gui_get_focus_owner()
	verify(focus is Button and "training" in focus.text,"visit on hosted pause menu")
	await pad(JOY_BUTTON_A)
	await until(func():return room.training.mine()!=null and room.outside and not room.training.pending_visit,"visitor reaches the yard")
	field = room.training.field
	verify(room.actor.position.distance_to(Yard.spawn_at(party.slot))<NEAR,"personal landing")
	_sky_trace("arrival")
	verify(room.world_time.weather_seed==YARD_SEED and room.town.raining,"shared weather at the yard")
	verify(room.story.room_key==StartStory.KeyState.RETURNED,"personal checkout on visiting the training yard")

func _sky_trace(phase:String) -> void:
	var clock = room.world_time
	print("YARD ",role," ",phase," day ",clock.day," hour ",snappedf(clock.hour(),.001),
			" seed ",clock.weather_seed," forecast ",clock.description(clock.weather())," rain ",room.town.raining)

func _after_rain() -> void:
	var clock = room.world_time
	await until(func(): return clock.hour()>=DRY_CHECK and not room.town.raining,"host forecast after the shower")
	_sky_trace("clear")
	verify(clock.day==1 and clock.weather_seed==YARD_SEED and clock.description(clock.weather())=="Clear",
			"same day, seed and afternoon sky")

func _bag() -> Dictionary:
	var goods := {}
	for id in StartStory.Goods.ITEMS.keys().slice(0,StartStory.Goods.BASE_SPACE):
		goods[id] = StartStory.Goods.STACK_LIMIT
	return goods

func _server() -> void:
	await until(func():return marker(READY_YARD) and members.size()==4,"four clients ready",SESSION)
	verify_roster()
	field = room.training.field
	verify(field!=null and field.fighters.size()==2 and not room.outside,"only two visitors at the range")
	verify(field.fighters[1].state==Fighter.State.HELD and field.fighters[1].variant==1,"host sees held Pearlsong cast")
	verify(field.fighters[1].pad_assist and field.fighters[1].subject==Field.POST,"host selects the caster's target from pad input")
	verify(field.fighters[2].item_box and field.fighters[2].gear==Fighter.BOW,"separate visitor carry")
	verify(not room.town.visible and not field.yard.fighter_root.visible,"host's scenery stays put away")
	var visiting = members[1].story
	visiting.coins = 0
	visiting.horse = "Lark"
	visiting.bag = _bag()
	visiting.equipped = ""
	party.send_market(1,"")
	place(1,Road.ground(Yard.ENTRY))
	place(2,Road.ground(TARGET))
	party.play._change_zone(members[3].body,true)
	members[3].story.outside = true
	members[3].story.room_key = StartStory.KeyState.RETURNED
	place(3,Road.ground(Road.COURT))
	party.send_market(3,"")
	_flag("fire")
	await until(func():return marker("through") and marker("observer"),"player in line of fire and distant observer",GROUP_WAIT)
	verify(field.hits==1 and field.yard.hp[0]==70,"single authoritative spell impact")
	verify(field.fighters[2].poise==Fighter.STAMINA and not field.fighters.has(3),"no friendly damage, reject untrusted commands from Suncrest")
	_flag("arrow")
	await until(func():return marker("shot") and field.yard.hp[0]==35,"bow collision")
	verify(field.hits==2 and field.last.source==2 and field.last.kind==Fighter.BOW,"bow source bound to visitor")
	await until(func():return marker("ebb-cast") and field.fighters[1].arts.mark==Move.EBB,"guest shelter before the duel")
	# Finish switching weapons outside the partner's reach. The short
	# opening guard starts when the visitor reaches the sparring line.
	_flag("blade")
	await until(_blade_ready,"sword ready before the first guard")
	field.landed.connect(_contact)
	place(1,Road.ground(RETURN))
	_flag("duel")
	await until(func():return marker("guarded") and field.hits>=4,"two-way guard",GROUP_WAIT)
	field.landed.disconnect(_contact)
	verify(_parries==[1,Field.TIDE] and field.hits==4 and field.rival.poise==Field.TIDE_HP and
			field.fighters[1].poise==Fighter.STAMINA,"both front shields worked online")
	verify(not field.fighters.has(0) and not room.town.stream.active.size(),"host indoor with no remote cells")
	verify(field.fighters[1].arts.cooldown[Move.EBB]>0.,"guest disconnects with a live cooldown")
	_flag("drop")
	await until(func():return not members.has(1),"depart while holding")
	verify(not field.fighters.has(1) and field.fighters.has(2),"no orphan guard after disconnect")
	print("FREE slot")
	await until(func():return marker("checkpoint") and members.has(1),"reconnected visitor",SESSION)
	verify(members[1].story.horse=="Lark" and members[1].story.bag==_bag() and members[1].story.coins==0,"guest record survived practice")
	verify(field.fighters[1].gear==Fighter.NONE and not field.fighters[1].held,"no inherited inputs on rejoin")
	verify(_clean_rejoin(field.fighters[1]),"host clears old techniques on rejoin")
	verify(room.story.coins==START and members[2].story.coins==START and members[3].story.coins==START,"no shared reward or fee")
	_sky_trace("regroup")
	_flag("regroup")
	await _together()
	await until(func():return marker("guest-synced") and marker("fourth-synced") and marker("late-synced"),"all four clients see the same poses",GROUP_WAIT)
	for slot in 4:
		verify(members[slot].story.room_key==StartStory.KeyState.RETURNED,"keys after four visits")
	var bytes:int = room.training.sync.pack(field).size()*4
	verify(bytes<=SNAPSHOT_LIMIT,"all gear and the partner fit in one snapshot")
	# Inject older UI/aim data from the movement channel after a later
	# reliable trigger, then let movement expire for a short packet gap.
	var archer = members[2]
	var bow:Fighter = field.fighters[2]
	var direction := bow.aim
	var serial:int = archer.training_serial
	party.play.controls(2,Vector2.ZERO,false,direction+Vector2.RIGHT,true,serial-1)
	party.play.loaner(2,Fighter.InputCode.RELEASE,direction,serial)
	archer.ttl = 0.
	room.training._refresh_member(2,archer.body,0.)
	verify(bow.aim==direction and not archer.training_paused and bow.held and bow.state==Fighter.State.HELD,"reordered pause, duplicate command and brief gap preserve a newer draw")
	_flag("cancel-one")
	await until(func():return marker("closed") and field.fighters[3].state==Fighter.State.REST,"guest menu cancels only the guest cast",GROUP_WAIT)
	verify(field.fighters[3].shot.is_empty() and field.fighters[2].state==Fighter.State.HELD,"independent held inputs")
	verify(field.fighters[1].guarded() and field.yard.hp[0]==35 and members[1].story.bag==_bag(),"guard and inventory intact")
	archer.training_ttl = 0.
	room.training._refresh_member(2,archer.body,0.)
	verify(not bow.held and bow.state==Fighter.State.REST and bow.shot.is_empty(),"sustained input loss cancels without firing")
	print("PASS packet gap, stale menu, duplicate command and held trigger timeout")
	print("PASS four simultaneous kits and separate menu cancellation, ",bytes," bytes per full training frame")
	await _armoury()
	# Only the host changes time. All three guests must receive that
	# update and apply it to their local weather before we close.
	room.world_time.seconds = DRY_CHECK*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	await _after_rain()
	await until(func(): return marker("guest-dry") and marker("fourth-dry") and marker("late-dry"),
			"all four leave the yard in clear weather",GROUP_WAIT)
	party.leave()
	await until(func():return not party.active,"host shutdown")

func _blade_ready() -> bool:
	var f:Fighter = field.fighters.get(1)
	return f!=null and f.gear==Fighter.SWORD and f.state==Fighter.State.REST and f.cooldown<=0.

func _contact(source:int,subject:int,kind:int,cut:int,damage:int,_at:Vector3,_normal:Vector3,blocked:bool) -> void:
	var defence := (source==1 and subject==Field.TIDE) or (source==Field.TIDE and subject==1)
	print("YARD contact ",source," to ",subject," cut ",cut," blocked ",blocked," damage ",damage)
	verify(defence and kind==Fighter.SWORD and cut==0 and blocked and damage==0,"single blocked cut each way")
	_parries.append(source)

# Pad helpers yield several process frames. Observe the short-lived poses
# on the visitor's physics ticks, including ticks while sending a release.
func _physics_process(_dt:float) -> void:
	if not field or not field.fighters.has(1):
		return
	var f:Fighter = field.fighters[1]
	if f.gear!=Fighter.SWORD:
		return
	if not _saw_rebound and f.bounced==0:
		_saw_rebound = true
		print("YARD guest saw rebound at ",f.frame)
	if not _saw_return and field.rival.bounced==0 and f.hit_age<Fighter.RECOIL_TIME and f.rig and f.rig.guard.active:
		_saw_return = true
		verify(_saw_rebound and f.guarded(),"visitor braced for return")
		print("YARD guest saw return at ",field.rival.frame)

func _caster() -> void:
	await _visit()
	await pad(JOY_BUTTON_DPAD_DOWN)
	await until(func():return room.training.mine()!=null and room.training.mine().gear==Fighter.STAFF,"staff equipped")
	await _combo(JOY_BUTTON_DPAD_RIGHT)
	await until(func():return room.training.mine().variant==1,"Pearlsong before reconnect")
	await _pull(RT,.91)
	await until(func():return room.training.mine()!=null and room.training.mine().state==Fighter.State.HELD,"hold an actual cast")
	print("READY guest")
	await until(func():return marker("fire") and room.actor.position.distance_to(Road.ground(Yard.ENTRY))<NEAR and room.story.coins==0,"range line",SESSION)
	verify(room.story.horse=="Lark" and room.story.bag==_bag(),"owner has full bag")
	verify(room.training.mine().subject==Field.POST,"caster receives the host's aim marker")
	await _pull(RT,0.)
	await until(func():return field.yard.hp[0]==70,"bolt registered")
	await until(func():return field.yard.hp[0]==35,"other player's arrow",GROUP_WAIT)
	# Cast after the late arrivals so loading time cannot exhaust the cooldown.
	await _combo(JOY_BUTTON_Y)
	await until(func():return room.training.mine().arts.mark==Move.EBB and not room.training.mine().arts.busy,"guest casts before disconnect")
	_flag("ebb-cast")
	await until(func():return marker("blade"),"ready to switch")
	await pad(JOY_BUTTON_DPAD_UP)
	await until(func():return marker("duel") and room.actor.position.distance_to(Road.ground(RETURN))<NEAR,"sparring line")
	await until(func():return field.rival.guarded() and _blade_ready(),"player and opponent with shields")
	set_physics_process(true)
	await _pull(RT,.84)
	await _pull(RT,0.)
	await until(func():return _saw_rebound,"rebound")
	await _pull(LT,.93)
	await until(func():return _saw_return and room.training.mine()!=null,"return cut parried")
	set_physics_process(false)
	verify(room.training.mine().poise==Fighter.STAMINA and room.training.mine().guarded(),"no poise lost")
	_flag("guarded")
	await until(func():return marker("drop"),"leave armed")
	party.leave()
	await until(func():return not party.active,"disconnect")

func _archer() -> void:
	await _visit()
	await until(func():return field.fighters.has(1) and field.fighters[1].state==Fighter.State.HELD and field.fighters[1].effects!=null,"late join during held staff")
	verify(field.fighters[1].variant==1 and field.fighters[1].rig.weapon.name==Book.title(Fighter.STAFF,1),"late arrival sees Pearlsong")
	verify(field.fighters[1].effects.circle.visible,"held circle reconstructed by late arrival")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await until(func():return room.training.mine()!=null and room.training.mine().gear==Fighter.BOW,"back bow")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await until(func():return room.training.mine()!=null and room.training.mine().item_box and room.training.mine().state==Fighter.State.REST,"bow formed from Item Box")
	print("READY late")
	await until(func():return marker("fire") and room.actor.position.distance_to(Road.ground(TARGET))<NEAR,"stand in line of fire",SESSION)
	await until(func():return field.fighters.has(1) and not field.fighters[1].shot.is_empty(),"peer sees travelling bolt")
	await until(func():return field.yard.hp[0]==70,"peer sees damage to target")
	verify(room.training.mine().poise==Fighter.STAMINA and room.story.coins==START and room.story.bag.is_empty(),"no PvP or private inventory leak")
	_flag("through")
	await until(func():return marker("arrow"),"time to draw",GROUP_WAIT)
	await _pull(RT,.94)
	await until(func():return room.training.mine()!=null and room.training.mine().state==Fighter.State.HELD,"held bow")
	verify(room.training.mine().subject==Field.POST,"the archer sees their own assisted target")
	await _pull(RT,0.)
	await until(func():return field.yard.hp[0]==35,"arrow")
	_flag("shot")
	await _together()

func _observer() -> void:
	print("READY fourth")
	await until(func():return room.outside and room.actor.position.distance_to(Road.ground(Road.COURT))<NEAR,"distant observer",GROUP_WAIT)
	_sky_trace("Suncrest")
	verify(room.training.mine()==null and room.town.raining,"safe in Suncrest")
	party.training_request(Fighter.InputCode.BLADE)
	party.training_request(Fighter.InputCode.PRESS)
	party.training_request(Fighter.InputCode.RESET)
	party.training_request(-1)
	await until(func():return room.training.field!=null and room.training.field.yard.hp[0]==70,"sees shared target state")
	verify(room.training.mine()==null and not room.training.field.yard.fighter_root.visible,"distant requests did nothing")
	_flag("observer")
	await _together()

func _reconnect() -> void:
	await until(func():return room.training.mine()!=null and room.outside,"saved practice location")
	verify(room.actor.position.distance_to(Road.ground(RETURN))<NEAR,"yard position restored")
	verify(room.story.coins==0 and room.story.horse=="Lark" and room.story.bag==_bag(),"reconnected private account")
	verify(room.training.mine().gear==Fighter.NONE and not room.training.mine().aiming,"no ghost equipment")
	verify(_clean_rejoin(room.training.mine()),"returning guest has no stale special or cooldown")
	verify(room.training.field.yard.hp[0]==35,"shared target persists across a reconnect")
	print("READY guest")
	await _together()

# Keep state changes in the test transcript so a failed peer or a late
# input can be distinguished from an admission or transport timeout.
func _process(delta:float) -> void:
	super(delta)
	if not trace_kit or not field or not party.active:
		return
	for id in field.fighters:
		if not members.has(id) or (role!="host" and id!=party.slot):
			continue
		var gear:Fighter = field.fighters[id]
		var member = members[id]
		var current := [gear.gear,gear.state,gear.shield,gear.held,gear.aiming,gear.blocked_ui,member.training_paused,
				gear.variant,gear.arts.action,gear.arts.mark]
		if _last_input.get(id)!=current:
			_last_input[id] = current
			print("KIT ",id," gear/state/shield/held/aim/UI/paused/variant/move/mark ",current," steer ttl ",member.ttl)

func _four_kits() -> bool:
	if not field or field.fighters.size()!=4:
		return false
	var members_here := field.fighters
	return (members_here[0].gear==Fighter.SWORD and not members_here[0].shield
		and members_here[1].guarded() and members_here[2].gear==Fighter.BOW
		and members_here[2].item_box and members_here[2].state==Fighter.State.HELD
		and members_here[3].gear==Fighter.STAFF and members_here[3].state==Fighter.State.HELD)

func _spell_ready() -> bool:
	# A guest can lose its local copy of all four poses between polls.
	if not _four_kits():
		return false
	var caster:Fighter = field.fighters[3]
	return caster.effects!=null and caster.effects.circle.visible

func _together() -> void:
	await until(func():return marker("regroup"),"regroup after reconnect",SESSION)
	field = room.training.field
	trace_kit = true
	match role:
		"host":
			await _visit()
			await pad(JOY_BUTTON_DPAD_UP)
			await pad(JOY_BUTTON_DPAD_UP)
		"guest":
			room.orbit.yaw = 0.
			await pad(JOY_BUTTON_DPAD_UP)
			await _pull(LT,.84)
		"late":
			await _pull(RT,.93)
		"fourth":
			await _visit()
			await pad(JOY_BUTTON_DPAD_DOWN)
			await _pull(RT,.8)
	await until(_four_kits,"four simultaneous kits",GROUP_WAIT)
	if failed:
		return
	if role=="guest":
		# Simulate an expired training snapshot on just the returning guest.
		# The next real server update must restore the poses and target.
		var sync = room.training.sync
		sync.elapsed = sync.STALE+1./60.
		sync.present(field,0.,true)
		verify(field.fighters.is_empty() and members.size()==4 and not _spell_ready(),"expired pose is no longer shown")
	await until(_spell_ready,"ready spell visible on every peer")
	if failed:
		return
	if role=="guest":
		verify(field.yard.hp[0]==35,"restored target after stale poses")
		print("YARD one expired guest view, four restored kits, target and spell")
	if role=="host":
		return
	_flag(role+"-synced")
	if role=="fourth":
		await until(func():return marker("cancel-one"),"open one Item Box",GROUP_WAIT)
		await pad(JOY_BUTTON_Y)
		verify(room.bag.is_open(),"remote menu opened")
		await _pull(RT,0.)
		await pad(JOY_BUTTON_B)
		await until(func():return not room.bag.is_open() and room.training.mine()!=null and room.training.mine().state==Fighter.State.REST,"cancelled instead of shooting")
		_flag("closed")
	await _armoury()
	await _after_rain()
	_flag(role+"-dry")
	await until(func():return not party.active,"host ended practice",SESSION)

# Each role continues with its existing family. Put the three friends between
# the host and the post. The first Kiln burst covers the healer, and the
# second covers the archer. Keep the reconnecting player's saved latitude.
const Book := preload("res://room_3d/armoury/catalogue.gd")
const Move := Book.Move
const VARIANTS := [2,3,1,1] # Forgefall, Daybreak, Rosebriar and Pearlsong.
const ART := [Move.KILN,Move.DAWN,Move.TRELLIS,Move.EBB]
const BUTTONS := [JOY_BUTTON_Y,JOY_BUTTON_Y,JOY_BUTTON_A,JOY_BUTTON_Y]
const LINE := [Yard.ENTRY,Vector2(TARGET.x,RETURN.y),TARGET,Vector2(TARGET.x,TARGET.y+1.3)]
const ARCHER := 2
const HEALER := 3
const WOUND := 12

func _shoulder(down:bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_LEFT_SHOULDER
	event.pressed = down
	Input.parse_input_event(event)
	await get_tree().process_frame

func _combo(button:JoyButton) -> void:
	await _shoulder(true)
	await pad(button)
	await _shoulder(false)

func _clean_rejoin(f:Fighter) -> bool:
	return f.variant==0 and f.arts and not f.arts.busy and f.arts.mark<0 and f.arts.cells==0 \
			and f.arts.variants==[0,0,0] and f.arts.cooldown[Move.EBB]==0.

func _all_ready(label:String) -> bool:
	for peer in FIRST_PARTY:
		if not marker(peer+"-"+label):
			return false
	return true

# This barrier only synchronises the input edges. All gear, hits and effects
# must still come through the real host and its ordered combat snapshots.
func _barrier(label:String) -> void:
	_flag(role+"-"+label)
	await until(func():return _all_ready(label),"four peers "+label)

func _armed() -> bool:
	for slot in 4:
		var f:Fighter = field.fighters.get(slot)
		if not f or not f.rig or f.variant!=VARIANTS[slot] or f.rig.variant!=f.variant or f.state!=Fighter.State.REST:
			return false
		if not f.rig.weapon or f.rig.weapon.name!=Book.title(f.gear,f.variant) or f.arts.busy:
			return false
	return true

func _casting() -> bool:
	for slot in 4:
		var f:Fighter = field.fighters[slot]
		if f.arts.action!=ART[slot] or f.arts.cooldown[ART[slot]]<=0.:
			return false
	return true

func _cast_fx(slot:int,id:int) -> void:
	var art = field.fighters[slot].arts
	var seen := 0
	for effect in room.training.arms.fx._queue:
		if effect.id==id:
			seen += 1
			verify(effect.a.is_equal_approx(art.start) and effect.b.is_equal_approx(art.end)
					and effect.request.is_equal_approx(art.lateral),"replicated "+Book.TITLES[id]+" endpoints")
	verify(seen==1,"one visual event for "+Book.TITLES[id])

func _after_casts() -> bool:
	for f:Fighter in field.fighters.values():
		if f.arts.busy:
			return false
	for slot in [ARCHER,HEALER]:
		var art = field.fighters[slot].arts
		var visual = room.training.arms.fx._marks.get(slot)
		if art.mark!=ART[slot] or art.life<=0. or not visual or visual.id!=art.mark:
			return false
		if not visual.a.is_equal_approx(art.a) or not visual.b.is_equal_approx(art.b) or art.a.distance_to(art.b)<.8:
			return false
	return true

func _armoury() -> void:
	if role=="host":
		for slot in 4:
			place(slot,Road.ground(LINE[slot]))
		_flag("armoury-open")
	else:
		await until(func():return marker("armoury-open"),"armoury after packet test",GROUP_WAIT)
	if role=="guest":
		await _pull(LT,0.)
	elif role=="late":
		await _pull(RT,0.)
	room.orbit.yaw = 0.
	await until(func():return room.actor.position.distance_to(Road.ground(LINE[party.slot]))<NEAR,"specials line")
	var before := field.hits
	for step in VARIANTS[party.slot]:
		await _combo(JOY_BUTTON_DPAD_RIGHT)
		await until(func():return room.training.mine().variant==step+1,"controller cycle "+str(step+1))
	await until(_armed,"four distinct model fittings")
	await _shoulder(true)
	await _barrier("LB-held")
	await pad(BUTTONS[party.slot])
	await _shoulder(false)
	await until(_casting,"simultaneous four-player special moves")
	verify(not room.training.blocked() and not room.bag.is_open(),"LB consumes menu shortcuts")
	for slot in 4:
		_cast_fx(slot,ART[slot])
	var bytes:int = room.training.sync.pack(field).size()*4
	verify(bytes<=SNAPSHOT_LIMIT,"all specials fit in one snapshot")
	await until(_after_casts,"Trellis and Ebb tide on every peer")
	for f:Fighter in field.fighters.values():
		verify(f.poise==Fighter.STAMINA and f.shot.is_empty(),"no friendly fire or unrequested shot")
	await _barrier("marks")
	var patient:Fighter = field.fighters[ARCHER]
	var healer:Fighter = field.fighters[HEALER]
	if role=="host":
		verify(field.hits>before,"the attacks crossed friends and hit a hostile target")
		var source := Road.ground(Yard.POSTS[0])
		var arms = room.training.arms
		verify(arms.incoming(patient,WOUND,source,true,true)==0,"Ebb tide shelters another player")
		var physical:int = arms.incoming(patient,WOUND,source)
		verify(physical==WOUND,"Ebb tide still admits a physical hit")
		patient.hurt(physical)
		patient.rest = SESSION # Exclude passive recovery as a false positive.
	await until(func():return patient.poise==Fighter.STAMINA-WOUND,"shared wound")
	await _barrier("hurt")
	if role=="fourth":
		await _combo(JOY_BUTTON_X)
	await until(func():return healer.arts.action==Move.STITCH,"ally stitch")
	_cast_fx(HEALER,Move.STITCH)
	verify(healer.arts.cooldown[Move.STITCH]>0. and healer.arts.cooldown[Move.EBB]>0.
			and healer.arts.cooldown[Move.CATCH]==0.,"independent replicated cooldowns")
	await until(func():return patient.poise==Fighter.STAMINA and not healer.arts.busy,"friend healed without regeneration")
	verify(room.story.room_key==StartStory.KeyState.RETURNED and not room.story.checkout_due,"no key or rent changes")
	verify(room.story.coins==(0 if resumed else START) and room.story.bag==(_bag() if resumed else {}),"no changes to personal inventory")
	await _barrier("healed")
	print("YARD ",role," four specials, marks, ally protection and healing, ",bytes," bytes")
