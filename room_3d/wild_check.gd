extends "res://room_3d/check.gd"
## Real field, terrain, controller, save file and HUD. Only the initial
## positions and clock jumps are fixtures. Contacts use normal physics.
const Field := preload("res://room_3d/combat_field.gd")
const Fighter := Field.Fighter
const Cmd := Fighter.InputCode
const Sites := Field.Sites
const Wildlife := Field.Wildlife
const Pack := Wildlife.Pack
const Mode := Pack.Mode
const Road := Field.Road
const Story := preload("res://room_3d/market_story.gd")
const Slots := preload("res://room_3d/solo_slots.gd")
const G := Sites.GLADE
const C := Sites.CAMP
const RT := JOY_AXIS_TRIGGER_RIGHT
const LT := JOY_AXIS_TRIGGER_LEFT
const UP := JOY_BUTTON_DPAD_UP
const RIGHT := JOY_BUTTON_DPAD_RIGHT
const DOWN := JOY_BUTTON_DPAD_DOWN
const TRIGGER := .91
const SETTLE := 20
const LOOSE := 145
const WEAPON_READY := 52
const LOOKOUT := Vector2(45,-256)
const QUIET := Vector2(-26,-204)
const CAMP_EDGE := Vector2(106,-271)
const TARGET := Vector2(106,-277)
const TEST_SEED := 5145
var wild:Wildlife
var field:Field
var contacts:Array = []

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	var resume := "--resume" in OS.get_cmdline_user_args()
	add_child(room)
	await frames(9)
	room.setup_menu(false)
	await frames(4)
	field = room.training.field
	wild = field.wildlife
	field.landed.connect(_landed)
	if resume:
		await _resume()
	elif Slots.numbers().is_empty():
		await _fresh()
	else:
		verify(false,"expected fresh disposable slot")
	await finish_audio_check()
	print("WILD failures: ",errors)
	get_tree().quit(int(errors>0))

func _landed(source:int,victim:int,kind:int,cut:int,damage:int,_p:Vector3,_n:Vector3,guard:bool) -> void:
	contacts.append({source=source,victim=victim,kind=kind,cut=cut,damage=damage,guard=guard})
	print("FIELD ",contacts[-1])

func _pad(button:JoyButton) -> void:
	await pad_button(button,true)
	await pad_button(button,false)

func _look(to:Vector2) -> void:
	var a:Vector3 = room.actor.position
	var yaw := atan2(to.x-a.x,to.y-a.z)
	room.actor.rotation.y = yaw
	room.orbit.yaw = wrapf(yaw-PI,-PI,PI)
	room.orbit.pitch = deg_to_rad(room.training.AIM_PITCH)
	room.orbit.desired_distance = 9.
	room.orbit.pan_time = room.orbit.PAN_TIME
	room.orbit._frame(1.)

func _place(p:Vector2,to:=Vector2.ZERO,wait:=SETTLE) -> void:
	room.actor.position = Wildlife.Terrain.ground(p)
	room.actor.velocity = Vector3.ZERO
	_look(to if to!=Vector2.ZERO else p+Vector2.UP)
	room.actor.reset_physics_interpolation()
	await frames(wait)

func _fresh() -> void:
	# Retain coverage for the original Citizen loadout and key. F6's
	# unregistered room must be given its own disposable target file.
	room.save_path = Slots.path(1)
	room.party._solo()
	room.party._close_journal("citizen")
	await frames(18)
	var ticks := wild.ticks
	verify(room._solo_running and ticks==0,"lodge does not simulate either habitat")
	room.lodge.use(room,room.story,"key")
	room.lodge.answer(room.story,"desk","return")
	room.world_time.weather_seed = TEST_SEED
	room._travel(true,false)
	wild.restore([])
	await frames(25)
	verify(ticks==wild.ticks and wild.proxies.all(func(p):return not p.collision_layer),"capital has no active creatures or colliders")
	await _routes()
	await _outposts()
	await _peace()
	await _crossing_shots()
	await _ranged()
	await _shield()
	await _recover()
	await _combo()
	await _persist()

func _routes() -> void:
	var atlas = room.atlas
	var clear := true
	for name in atlas.titles:
		var path:PackedVector2Array = atlas.routes.route(Road.MOUTH,atlas.places[name])
		for p in path:
			if Sites.RANGE.any(func(box:Rect2):return box.has_point(p)):
				clear = false
	verify(clear and Sites.TITLES.all(func(title):return title in atlas.places),"no waypoint from North Bridge sends a traveller into danger")
	for site in Sites.COUNT:
		var free := true
		for slot in 4:
			var p := Wildlife.Terrain.ground(Sites.landing(site,slot))
			free = free and room._free(p) and not Sites.within(site,p)
		verify(free,"four clear retreat positions at "+Sites.TITLES[site])
	for at:Vector2 in [Road.GATE,Vector2(29,-204),Road.CART,Vector2(51,-271),Road.BANK,Road.MERGE,Road.COURT]:
		await _place(at)
		verify(room.training.mine()==null and not room.training.panel.visible,"no encounter on protected road "+str(at))
	await _pad(UP)
	verify(not room.training.mine() and contacts.is_empty(),"public road cannot equip or hurt bystanders")
	var fork:Vector2 = Sites.PATHS[C][1]
	await _place(fork)
	verify(room.hud.location.text==Sites.TITLES[C] and "Danger" in room.hud.goal.text and
			not room.training.mine(),"dirt trail warns before combat begins")
	verify(room.atlas.routes.set_pin(fork,Road.COURT,Road.PIN),"choose a destination from a trail")
	room.update_prompts()
	verify(room.hud.goal.text==Road.PIN and room.hud.guiding and "Danger" in room.hud.location.text,
			"danger warning preserves a traveller’s selected pin")
	room.atlas.routes.clear()

func _outposts() -> void:
	# Cross the whole region on one save. Each populated clearing responds
	# to a visitor. The roadside stays safe and so do the other seven sites.
	for site in range(Sites.VALLEY_COUNT,Sites.COUNT):
		var at:Vector2 = Sites.ENTRY[site]
		await _place(at,Sites.BOUNDS[site].get_center(),32)
		verify(room.hud.location.text==Sites.TITLES[site] and "Danger" in room.hud.goal.text and
				not room.hud.guiding,"local encounter replaces the market compass")
		var group = wild.groups[site]
		var active := wild.groups.filter(func(g):return g.awake).size()
		verify(group.awake and active==1 and group.living()==Sites.SIZE and room.training.mine()!=null,
				"only "+Sites.TITLES[site]+" wakes at its verge")
		var ground:float = Wildlife.Terrain.height(at)
		for unit in group.members:
			var body = wild.proxies[unit.index]
			verify(body.collision_layer and absf(body.position.y-ground)<.014 and unit.id==Sites.FIRST-unit.index,
					"grounded creature "+str(unit.id))
		var rescue:Vector2 = Sites.landing(site,1)
		verify(room.restore_street(Wildlife.Terrain.ground(Sites.RANGE[site].get_center()),1)
				and room.actor.position.distance_to(Wildlife.Terrain.ground(rescue))<.14,"return safely beside "+Sites.TITLES[site])
		await _place(Sites.PATHS[site][0],at,25)
		verify(room.training.mine()==null and not room.training.panel.visible and not group.awake,
				"the road past "+Sites.TITLES[site]+" is safe")
	verify(Pack.valid(wild.snapshot()),"all regional packs persist")

func _peace() -> void:
	await _place(Sites.ENTRY[G],Sites.HEART)
	var group := wild.groups[G]
	verify(group.awake and not wild.groups[C].awake and group.living()==Sites.SIZE,"wildlife wakes without a job")
	verify(room.hud.location.text==Sites.TITLES[G] and room.training.panel.visible,"glade identity replaces yard HUD")
	var f:Fighter = room.training.mine()
	await _pad(DOWN)
	await frames(WEAPON_READY)
	await right_stick(RT,TRIGGER)
	await frames(LOOSE)
	verify(f and f.gear==Fighter.STAFF and f.subject==Fighter.FREE_AIM,"no assisted shot from safe verge")
	await right_stick(RT,0.)
	await frames(LOOSE)
	verify(not group.disturbed(wild.now) and contacts.is_empty(),"safe observation never harms the herd")
	await _place(QUIET,Sites.HEART)
	var unit := group.members[0]
	for j in 80:
		if unit.drop.is_finite():
			break
		await frames(30)
	verify(unit.drop.is_finite() and group.members.all(func(m):return m.target<0),"grazing sheds a flower in sight without attacking walkers")
	if unit.drop.is_finite():
		var p := unit.drop
		await _place(p+Vector2.RIGHT)
		var coins:int = room.story.coins
		room.story.bag.moonbell = Wildlife.Goods.STACK_LIMIT
		await _pad(JOY_BUTTON_X)
		verify(unit.drop==p and room.story.bag.moonbell==Wildlife.Goods.STACK_LIMIT,"full stack leaves flower on the ground")
		room.story.bag.erase("moonbell")
		await _pad(JOY_BUTTON_X)
		await _pad(JOY_BUTTON_X)
		verify(not unit.drop.is_finite() and room.story.bag.get("moonbell",0)==1 and room.story.coins==coins,"controller takes a flower exactly once")
		verify(not group.disturbed(wild.now) and unit.flower_day==room.world_time.day,"peaceful pickup leaves herd calm")
	await _place(Sites.HEART,Sites.HEART+Vector2(-1,-1),36)
	verify(group.members.any(func(m):return m.target>=0),"walking into the nest raises a warning")
	await _place(Sites.ENTRY[G])
	await frames(120)
	verify(group.members.all(func(m):return m.target<0) and contacts.is_empty(),"backing out avoids all damage")
	await _place(LOOKOUT)
	verify(not room.training.mine() and not room.training_gear,"leaving a territory puts the kit away")

func _encounter(p:Vector2,to:Vector2) -> void:
	await _place(LOOKOUT)
	contacts.clear()
	var saved := wild.snapshot()
	# Start each combat case with an independent undisturbed camp.
	wild.restore([])
	wild.groups[G].restore(saved[G],wild.now)
	await _place(Sites.ENTRY[C],to)
	await _place(p,to,3)

func _post(unit:Pack.Roamer,p:Vector2) -> void:
	# Time the arrival just as this individual stops at a patrol post.
	unit.point = p
	unit.origin = p
	unit.heading = Vector2.DOWN
	unit.change(Mode.LOOK)
	unit.clock = 0.
	unit.target = Pack.Roamer.NO_SLOT

func _crossing_shots() -> void:
	# A long, quiet patrol leg across the camera, outside the nest.
	# Arrows and bolts must use the initial intercept, never home in flight.
	var previous := wild.snapshot()
	for gear in [Fighter.STAFF,Fighter.BOW]:
		await _place(LOOKOUT)
		wild.restore([])
		await _place(QUIET,Vector2(-28,-216))
		var f:Fighter = room.training.mine()
		await _pad(DOWN if gear==Fighter.STAFF else RIGHT)
		await frames(WEAPON_READY)
		await right_stick(RT,TRIGGER)
		await frames(LOOSE)
		var unit := wild.groups[G].members[1]
		var destination:Vector2 = unit.route[2]
		unit.leg = 2
		unit.origin = Vector2(-27,-216)
		unit.point = unit.origin
		unit.departed = wild.now
		unit.heading = unit.origin.direction_to(destination)
		unit.change(Mode.WALK)
		await frames(8)
		verify(f.subject==unit.id and unit.pace>.8,"controller acquires crossing patrol "+str(gear))
		await right_stick(RT,0.)
		await frames(108)
		verify(unit.hp==Sites.MAX_HP[G]-Field.RANGED[gear],"pad release leads a moving animal "+str(gear))
		verify(wild.groups[G].disturbed(wild.now) and wild.groups[G].members.any(func(m):return m.target>=0),"attacking the herd wakes defenders")
	await _place(LOOKOUT)
	wild.restore(previous)

func _ranged() -> void:
	for gear in [Fighter.STAFF,Fighter.BOW]:
		await _encounter(Sites.ENTRY[C],TARGET)
		var unit := wild.groups[C].members[1]
		var f:Fighter = room.training.mine()
		await _pad(DOWN if gear==Fighter.STAFF else RIGHT)
		await frames(WEAPON_READY)
		await right_stick(RT,TRIGGER)
		await frames(LOOSE)
		verify(f.gear==gear and f.state==Fighter.State.HELD,"draw field kit on the verge "+str(gear))
		_post(unit,TARGET)
		await _place(CAMP_EDGE,TARGET,9)
		verify(f.subject==unit.id and f.pad_assist,"pad sees the goblin "+str(gear))
		await right_stick(RT,0.)
		await frames(61)
		verify(unit.hp==Sites.MAX_HP[C]-Field.RANGED[gear] and f.shot.is_empty(),"one swept projectile from release "+str(gear))
		verify(wild.groups[C].disturbed(wild.now) and not wild.groups[G].disturbed(wild.now),"only the attacked group reacts")
		var health:int = unit.hp
		room.training.command(f.slot,Cmd.RESET,Vector2.ZERO,true)
		verify(unit.hp==health and f.gear==gear,"reset command cannot heal or reload the camp")

func _shield() -> void:
	await _encounter(Sites.ENTRY[C],TARGET)
	await _pad(UP)
	await frames(WEAPON_READY)
	var f:Fighter = room.training.mine()
	if not f.shield:
		await _pad(UP)
	await right_stick(LT,TRIGGER)
	await frames(20)
	var unit := wild.groups[C].members[0]
	_post(unit,CAMP_EDGE+Vector2.UP*1.37)
	await _place(CAMP_EDGE,TARGET,26)
	verify(f.guarded() and unit.mode==Mode.WARN,"facing a nearby defender gives time to guard")
	await frames(68)
	verify(unit.mode==Mode.WINDUP and wild.views.models.has(unit.index) and wild.views.models[unit.index].arc.visible,"club telegraph is visible before contact")
	await frames(42)
	verify(contacts.any(func(e):return e.source==unit.id and e.guard and e.damage==0),"front shield blocks a live swing")
	await right_stick(LT,0.)

func _recover() -> void:
	await _encounter(TARGET,TARGET+Vector2.UP)
	var f:Fighter = room.training.mine()
	var before:Dictionary = room.story.bag.duplicate()
	var coins:int = room.story.coins
	for i in 200:
		await frames(6)
		if not Sites.within(C,room.actor.position):
			break
	verify(contacts.filter(func(e):return Sites.wild(e.source) and e.victim==f.slot and e.damage>0).size()>=4,"unarmed trespasser can lose poise")
	verify(f.poise==0. and room.actor.position.distance_to(Wildlife.Terrain.ground(Sites.landing(C,f.slot)))<.12,"spent traveller recovers on the safe verge")
	verify(room.story.bag==before and room.story.coins==coins,"retreat never confiscates items or money")
	var old_count := contacts.size()
	await frames(270)
	verify(f.poise>0. and contacts.size()==old_count,"recover poise without another hit outside")
	await _place(LOOKOUT)
	verify(not room.training.mine() and not room.training.panel.visible,"the cart remains accessible after a retreat")

func _combo() -> void:
	await _encounter(Sites.ENTRY[C],TARGET)
	await _pad(UP)
	await frames(WEAPON_READY)
	var f:Fighter = room.training.mine()
	var unit := wild.groups[C].members[0]
	_post(unit,CAMP_EDGE+Vector2.UP*1.32)
	await _place(CAMP_EDGE,TARGET,8)
	verify(f.subject==unit.id and unit.hp==Sites.MAX_HP[C],"blade locks onto nearby defender")
	for i in 3:
		await right_stick(RT,TRIGGER)
		await right_stick(RT,0.)
	await frames(138)
	var blows := contacts.filter(func(e):return e.victim==unit.id)
	verify(blows.size()==3 and blows.map(func(e):return e.cut)==[0,1,2],"three cuts connect once each")
	verify(unit.hp==0 and wild.groups[C].living()==2 and unit.drop.is_finite() and not wild.proxies[unit.index].collision_layer,"defeat removes the blocker and leaves an Ember badge")
	if unit.hp==0:
		await _pad(JOY_BUTTON_X)
		await _pad(JOY_BUTTON_X)
		verify(room.story.bag.get("ember_badge",0)==1 and not unit.drop.is_finite(),"only one badge on two pickup requests")
		var clone := Story.new()
		clone.bag = room.story.bag.duplicate()
		var coins:int = clone.coins
		verify(clone.inventory_action("sell","ember_badge",Story.MARA)!="" and clone.coins==coins+Wildlife.Goods.ITEMS.ember_badge.sell,"market buys the badge")

func _persist() -> void:
	room._save()
	var path:String = room.save_path
	var data:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	verify(path==Slots.path(1) and Pack.valid(data.get("habitats")) and data.habitats[C].toll==1,"solo file saves a single set of groups")
	var probe := Story.new()
	probe.restore(path)
	verify(not probe.save_locked and probe.saved_habitats[C].members[0].hp==0,"deadlines survive validation")
	verify(not room.story.snapshot().has("habitats"),"character-only saves omit shared groups")
	var file := "user://wild-damaged.json"
	var broken:Dictionary = data.duplicate(true)
	broken.habitats[C].members[1].hp = -25
	var dest := FileAccess.open(file,FileAccess.WRITE)
	dest.store_string(JSON.stringify(broken))
	dest = null
	probe = Story.new()
	probe.restore(file)
	verify(probe.save_locked and probe.save(file)==ERR_FILE_NO_PERMISSION,"damaged habitat never overwrites progress")
	var backup := FileAccess.open(file+".bak",FileAccess.WRITE)
	backup.store_string(JSON.stringify(data))
	backup = null
	probe = Story.new()
	probe.restore(file)
	verify(probe.recovered and not probe.save_locked and probe.saved_habitats[C].toll==1,"valid backup loaded when the primary is damaged")

func _resume() -> void:
	room.party._solo(1)
	await frames(36)
	verify(room._solo_running and room.outside and room.actor.position.distance_to(Road.ground(Sites.ENTRY[C]))<.15,"second process restores at camp verge")
	var camp := wild.groups[C]
	verify(camp.awake and camp.living()==2 and camp.toll==1 and camp.disturbed(wild.now),"defeat and danger persist after restart")
	verify(room.story.bag.get("moonbell",0)==1 and room.story.bag.get("ember_badge",0)==1,"second process restores both finds")
	verify(room.training.mine() and room.training.mine().gear==Fighter.NONE and contacts.is_empty(),"returning empty-handed is safe")
	await _place(Road.COURT)
	var ticks := wild.ticks
	room.world_time.day += 1
	await frames(55)
	verify(not camp.awake and ticks==wild.ticks and wild.proxies.all(func(p):return p.collision_layer==0),"distant pack and its physics sleep at Suncrest")
	await _place(Sites.ENTRY[C])
	verify(camp.living()==Sites.SIZE and not camp.disturbed(wild.now) and not camp.members[0].drop.is_finite(),"repopulation skips elapsed time without duplicating rewards")
	var group := wild.groups[G]
	var unit := group.members[0]
	verify(not group.awake and unit.flower_day==1 and not unit.drop.is_finite(),"time away from the glade produces no flowers")
	await _place(QUIET)
	verify(group.awake and (not unit.drop.is_finite() or (unit.flower_day==room.world_time.day and unit.mode==Mode.FEED and unit.clock>=unit.SHED)),"only today's grazing can shed a new flower")
	for j in 80:
		if unit.drop.is_finite():
			break
		await frames(30)
	verify(unit.drop.is_finite() and unit.flower_day==room.world_time.day,"one new flower from the next day's herd")
	room._save()
