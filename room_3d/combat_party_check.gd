extends "res://room_3d/party_check.gd"
## A real host, two fighters and a distant observer. The host stays inside
## the inn. Cross the path of a charged shot, then reconnect mid-guard.
const Field := preload("res://room_3d/combat_field.gd")
const Fighter := Field.Fighter
const Yard := Field.Yard
const Road := Field.Road
const RT := JOY_AXIS_TRIGGER_RIGHT
const LT := JOY_AXIS_TRIGGER_LEFT
const SESSION := 180.
const RETURN := Vector2(16.8,-129.08)
const TARGET := Vector2(23,-127)
const READY_YARD := "yard-ready"
var field:Field
var resumed := false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [3,4] or not args[2].contains("starfall-party-"):
		room.free()
		get_tree().quit(2)
		return
	role = args[0]
	signals_dir = args[2]
	resumed = args.size()==4
	var profile := signals_dir.get_base_dir().path_join(role)
	if role not in FIRST_PARTY or not ProjectSettings.globalize_path(SAVE).replace("\\","/").begins_with(profile+"/") or (
			FileAccess.file_exists(SAVE) or FileAccess.file_exists(Looks.FILE)!=resumed):
		room.free()
		verify(false,"must use isolated test profiles")
		return
	if not resumed:
		verify(Looks.save(character(role))==OK,"test appearance")
	add_child(room)
	room.setup_menu()
	party = room.party
	party.port = args[1].to_int()
	members = party.play.members
	room.set_view_distance(0,false)
	await get_tree().physics_frame
	if role=="host":
		party.host(HOST)
		verify(party.hosting,"host created")
		room.world_time.weather_seed = TEST_SEED
		room.world_time.seconds = RAIN_HOUR*room.WorldTime.HOUR_SECONDS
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
	verify(room.world_time.weather_seed==TEST_SEED and room.town.raining,"shared weather at the yard")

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
	verify(field.fighters[1].state==Fighter.State.HELD,"host sees held cast")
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
	place(3,Road.ground(Road.COURT))
	party.send_market(3,"")
	_flag("fire")
	await until(func():return marker("through") and marker("observer"),"player in line of fire and distant observer",GROUP_WAIT)
	verify(field.hits==1 and field.yard.hp[0]==70,"single authoritative spell impact")
	verify(field.fighters[2].poise==Fighter.STAMINA and not field.fighters.has(3),"no friendly damage, reject untrusted commands from Suncrest")
	_flag("arrow")
	await until(func():return marker("shot") and field.yard.hp[0]==35,"bow collision")
	verify(field.hits==2 and field.last.source==2 and field.last.kind==Fighter.BOW,"bow source bound to visitor")
	place(1,Road.ground(RETURN))
	_flag("duel")
	await until(func():return marker("guarded") and field.hits>=4,"two-way guard",GROUP_WAIT)
	verify(field.rival.poise==Field.TIDE_HP and field.fighters[1].poise==Fighter.STAMINA,"both front shields worked online")
	verify(not field.fighters.has(0) and not room.town.stream.active.size(),"host indoor with no remote cells")
	_flag("drop")
	await until(func():return not members.has(1),"depart while holding")
	verify(not field.fighters.has(1) and field.fighters.has(2),"no orphan guard after disconnect")
	print("FREE slot")
	await until(func():return marker("checkpoint") and members.has(1),"reconnected visitor",SESSION)
	verify(members[1].story.horse=="Lark" and members[1].story.bag==_bag() and members[1].story.coins==0,"guest record survived practice")
	verify(field.fighters[1].gear==Fighter.NONE and not field.fighters[1].held,"no inherited inputs on rejoin")
	verify(room.story.coins==START and members[2].story.coins==START and members[3].story.coins==START,"no shared reward or fee")
	party.leave()
	await until(func():return not party.active,"host shutdown")

func _caster() -> void:
	await _visit()
	await pad(JOY_BUTTON_DPAD_DOWN)
	await until(func():return room.training.mine().gear==Fighter.STAFF,"staff equipped")
	await _pull(RT,.91)
	await until(func():return room.training.mine().state==Fighter.State.HELD,"hold an actual cast")
	print("READY guest")
	await until(func():return marker("fire") and room.actor.position.distance_to(Road.ground(Yard.ENTRY))<NEAR and room.story.coins==0,"range line",SESSION)
	verify(room.story.horse=="Lark" and room.story.bag==_bag(),"owner has full bag")
	await _pull(RT,0.)
	await until(func():return field.yard.hp[0]==70,"bolt registered")
	await until(func():return field.yard.hp[0]==35,"other player's arrow",GROUP_WAIT)
	await until(func():return marker("duel") and room.actor.position.distance_to(Road.ground(RETURN))<NEAR,"sparring line")
	await pad(JOY_BUTTON_DPAD_UP)
	await until(func():return field.rival.guarded() and room.training.mine().gear==Fighter.SWORD,"player and opponent with shields")
	await _pull(RT,.84)
	await _pull(RT,0.)
	await until(func():return room.training.mine().bounced==0,"rebound")
	await _pull(LT,.93)
	await until(func():return room.training.mine().guarded(),"held guard")
	await until(func():return field.rival.bounced==0 and room.training.mine().hit_age<Fighter.RECOIL_TIME,"return cut parried")
	verify(room.training.mine().poise==Fighter.STAMINA and room.training.mine().rig.guard.active,"no poise lost")
	_flag("guarded")
	await until(func():return marker("drop"),"leave armed")
	party.leave()
	await until(func():return not party.active,"disconnect")

func _archer() -> void:
	await _visit()
	await until(func():return field.fighters.has(1) and field.fighters[1].state==Fighter.State.HELD and field.fighters[1].effects!=null,"late join during held staff")
	verify(field.fighters[1].effects.circle.visible,"held circle reconstructed by late arrival")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await until(func():return room.training.mine().gear==Fighter.BOW,"back bow")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await until(func():return room.training.mine().item_box and room.training.mine().state==Fighter.State.REST,"bow formed from Item Box")
	print("READY late")
	await until(func():return marker("fire") and room.actor.position.distance_to(Road.ground(TARGET))<NEAR,"stand in line of fire",SESSION)
	await until(func():return not field.fighters[1].shot.is_empty(),"peer sees travelling bolt")
	await until(func():return field.yard.hp[0]==70,"peer sees damage to target")
	verify(room.training.mine().poise==Fighter.STAMINA and room.story.coins==START and room.story.bag.is_empty(),"no PvP or private inventory leak")
	_flag("through")
	await until(func():return marker("arrow"),"time to draw",GROUP_WAIT)
	await _pull(RT,.94)
	await until(func():return room.training.mine().state==Fighter.State.HELD,"held bow")
	await _pull(RT,0.)
	await until(func():return field.yard.hp[0]==35,"arrow")
	_flag("shot")
	await until(func():return not party.active,"peer session ended",SESSION)

func _observer() -> void:
	print("READY fourth")
	await until(func():return room.outside and room.actor.position.distance_to(Road.ground(Road.COURT))<NEAR,"distant observer",GROUP_WAIT)
	verify(room.training.mine()==null and room.town.raining,"safe in Suncrest")
	party.training_request(Fighter.InputCode.BLADE)
	party.training_request(Fighter.InputCode.PRESS)
	party.training_request(Fighter.InputCode.RESET)
	party.training_request(-1)
	await until(func():return room.training.field!=null and room.training.field.yard.hp[0]==70,"sees shared target state")
	verify(room.training.mine()==null and not room.training.field.yard.fighter_root.visible,"distant requests did nothing")
	_flag("observer")
	await until(func():return not party.active,"end for observer",SESSION)

func _reconnect() -> void:
	await until(func():return room.training.mine()!=null and room.outside,"saved practice location")
	verify(room.actor.position.distance_to(Road.ground(RETURN))<NEAR,"yard position restored")
	verify(room.story.coins==0 and room.story.horse=="Lark" and room.story.bag==_bag(),"reconnected private account")
	verify(room.training.mine().gear==Fighter.NONE and not room.training.mine().aiming,"no ghost equipment")
	verify(room.training.field.yard.hp[0]==35,"shared target persists across a reconnect")
	print("READY guest")
	await until(func():return not party.active,"host saved",GROUP_WAIT)
