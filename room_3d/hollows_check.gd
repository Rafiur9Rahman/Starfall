extends "res://room_3d/wild_check.gd"
## Integration fixture. Move into a habitat and apply resolved hits to the
## existing herd. Inside, use real commands, controller events and collisions.
const Depths := preload("res://room_3d/deep_world.gd")
const Map := Depths.Map
const Floor := Depths.Floor
const Book := Depths.Book
const KEY := 0
const WALK_FRAMES := 42
const GUIDE_SEED := 7143
var d:Depths
var floor_view:Floor
var capture := false

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	add_child(room)
	await frames(12)
	room.setup_menu(false)
	await frames(4)
	field = room.training.field
	wild = field.wildlife
	field.landed.connect(_landed)
	d = room.depths
	capture = "--capture" in OS.get_cmdline_user_args()
	if "--echo" in OS.get_cmdline_user_args():
		await _setup_depth()
		for i in Map.FOES:
			d.book.hit(KEY,i,999)
			d.book.ring(KEY,i)
		await _patterns()
	elif "--resume" in OS.get_cmdline_user_args():
		await _load_depth()
	elif Slots.numbers().is_empty():
		await _run_floor()
	else:
		verify(false,"disposable solo slot")
	await finish_audio_check()
	print("HOLLOWS failures: ",errors)
	get_tree().quit(int(errors>0))

func _snap(name:String) -> void:
	if capture:
		for tick in 25:
			if not room.hud.fade.visible:
				break
			await frames(1)
		await frames(7)
		await shot(name)

func _step(point:Vector2,at:Vector2,settle:=4) -> void:
	room.actor.position = Map.world(floor_view.map.key,point)
	room.actor.velocity = Vector3.ZERO
	_look(at+floor_view.map.centre)
	room.actor.reset_physics_interpolation()
	await frames(settle)

func _use() -> void:
	d._repeat.clear()
	await _pad(JOY_BUTTON_A)
	await frames(5)

func _setup_depth() -> void:
	room.party._start_journey(room.look.duplicate())
	await frames(18)
	verify(room.save_path==Slots.path(1) and room.story.room_key==Story.KeyState.CARRIED,"confirmed solo Adventurer has a real slot and key")
	room.lodge.answer(room.story,"desk","return")
	room.world_time.weather_seed = GUIDE_SEED
	room._travel(true,false)
	wild.restore([])
	d.restore({})
	await frames(20)
	verify(d.active.is_empty() and not d.book.due,"no shaft simulation for a fresh world")
	await _place(QUIET,Sites.HEART)
	var f:Fighter = room.training.mine()
	for u in wild.groups[G].members:
		wild.hit(f,u.id,u.hp)
		if wild.groups[G].toll<Map.TOLL:
			verify(not d.book.accessible(KEY),"wait for the local toll")
	await frames(12)
	verify(d.book.at_front(KEY) and not d.book.accessible(1) and not d.active,"third defeat opens one dormant entrance")
	var mouth := Map.mouth(0)
	await _place(mouth+Vector2.DOWN*1.55,mouth)
	verify(d.prompt(room,room.story).contains(Map.TITLES[0]),"entrance information at safe verge")
	await _snap("verge")
	await _use()
	verify(d.local()==KEY and d.active.has(KEY),"A takes the lift from Bellhorn Glade")
	if d.local()!=KEY:
		return
	floor_view = d.active[KEY]

func _run_floor() -> void:
	await _setup_depth()
	if not floor_view:
		return
	var m := floor_view.map
	var f:Fighter = room.training.mine()
	verify(room.actor.position.distance_to(Map.spawn(KEY,0))<.1 and field._contacts(f).is_empty(),"arrival safe and no targets through walls")
	verify(not floor_view.gate.collision_layer==0 and d.active.size()==1,"sole floor with closed portcullis")
	await _snap("entry")
	await _pad(JOY_BUTTON_BACK)
	verify(room.atlas.visible and room.atlas.descent.visible and not room.atlas.sheet.modulate.a,"View opens the gallery survey")
	await _snap("chart")
	await _pad(JOY_BUTTON_B)
	verify(not room.atlas.visible and not room.atlas.descent.visible,"B closes the survey")
	await _step(Vector2(0,Map.DOOR_Z+2.),Map.ALTAR)
	await right_stick(JOY_AXIS_LEFT_Y,-1.)
	await frames(WALK_FRAMES)
	await right_stick(JOY_AXIS_LEFT_Y,0.)
	verify(m.from_here(room.actor.position).y>Map.DOOR_Z+.4 and room.actor.position.y==Map.Y,"physical gate stops the left stick at the locked vault")
	await _snap("gate")
	verify(not room._free(Map.world(KEY,m.bells[0])) and not room._free(Map.world(KEY,Map.HOME)),"solid bell frame and return lift")
	await _step(m.bells[0]+Vector2.RIGHT*1.48,m.nests[0])
	await _use()
	verify(not d.book.lit(KEY) and not d.book.hit(KEY,2,999),"bell and vault protected until clear")
	await _step(Map.ENTRY,Map.ALTAR)
	await _pad(DOWN)
	await frames(WEAPON_READY)
	await _missile(0)
	verify(d.book.health(KEY)[0]==Map.maximum(0,1,0)-Field.RANGED[Fighter.STAFF],"staff deals exact field damage in west gallery")
	await _step(Map.ENTRY,Map.ALTAR)
	await _missile(0)
	await _step(m.bells[0]-Vector2.LEFT*1.3,m.bells[0])
	await _use()
	verify(d.book.lit(KEY)==1 and floor_view.gate.collision_layer>0,"west bell lit only")
	await _snap("first")
	await _step(Map.ENTRY,Map.ALTAR)
	await _pad(RIGHT)
	await frames(WEAPON_READY)
	await _missile(1)
	verify(d.book.health(KEY)[1]==Map.maximum(0,1,1)-Field.RANGED[Fighter.BOW],"arrow meets the east sentry")
	await _step(Map.ENTRY,Map.ALTAR)
	await _pad(UP)
	await frames(WEAPON_READY)
	if not f.shield:
		await _pad(UP)
	var east := floor_view.enemies[1]
	await right_stick(LT,TRIGGER)
	await _step(east.point+Vector2.DOWN*1.42,east.point)
	await frames(137)
	verify(contacts.any(func(e):return e.source==east.id and e.guard and not e.damage),"shield stops a timed swing")
	await _snap("block")
	await right_stick(LT,0.)
	await frames(27)
	for cut in 3:
		await right_stick(RT,TRIGGER)
		await frames(9)
		await right_stick(RT,0.)
		await frames(35)
		if not east.hp:
			break
	verify(not east.hp and contacts.any(func(e):return e.victim==east.id and e.kind==Fighter.SWORD),"swept blade finishes the guard")
	await _step(m.bells[1]-Vector2.RIGHT*1.2,m.bells[1])
	await _use()
	verify(d.book.lit(KEY)==Map.SEALS and not floor_view.gate.collision_layer,"second chime removes physics and visual seal")
	await _step(Vector2(0,-7),Map.ALTAR)
	await _snap("vault")
	await right_stick(JOY_AXIS_LEFT_Y,-1.)
	await frames(70)
	await right_stick(JOY_AXIS_LEFT_Y,0.)
	verify(m.zone(m.from_here(room.actor.position))==Map.GUARD,"same controller route through the open gate")
	await _step(Vector2(0,-18),Map.ALTAR)
	await frames(200)
	verify(floor_view.echo_at>0. and floor_view.echo_point.distance_to(m.from_here(room.actor.position))<1.,"keeper marks actual target before echo")
	await _snap("keeper")
	var mark := floor_view.echo_point
	await _step(mark+Vector2.RIGHT*6.,Map.ALTAR)
	await frames(100)
	verify(not contacts.any(func(e): return e.source==Map.foe(KEY,2) and e.damage==Floor.ECHO_COST),"stepping away dodges the marked echo")
	f.poise = 1.
	f.rest = Fighter.RECOVER_TIME
	await _step(floor_view.enemies[2].point+Vector2.DOWN*1.4,Map.ALTAR)
	await frames(170)
	verify(room.actor.position.distance_to(Map.spawn(KEY,0))<.1 and d.book.lit(KEY)==3,"rescue at landing preserves open vault")
	await frames(230)
	await _pad(DOWN)
	await frames(WEAPON_READY)
	for shot_no in 3:
		await _step(Map.ENTRY,Map.ALTAR)
		await _missile(Map.GUARD)
	verify(d.book.at_front(Map.COUNT) and not d.book.at_front(KEY) and room.story.finds.cleared==1,"one clear, one personal share, one deeper floor")
	await _step(Map.CACHE+Vector2.DOWN*1.8,Map.CACHE)
	await _snap("chest")
	await press(KEY_M)
	await _snap("cleared")
	await press(KEY_ESCAPE)
	await _use()
	await _use()
	verify(room.story.bag.get(m.reward,0)==1 and not room.story.finds.held,"claim the real item exactly once")
	await _step(Map.DOWN+Vector2.DOWN*1.3,Map.DOWN)
	await _use()
	verify(d.local()==Map.COUNT and d.active.size()==1 and not d.active.has(KEY),"descent retires unused geometry")
	if d.local()!=Map.COUNT:
		return
	floor_view = d.active[Map.COUNT]
	await _snap("lower")
	await _step(Depths.UP+Vector2.UP*1.41,Depths.UP)
	await _use()
	verify(d.local()==KEY and d.active[KEY].enemies.all(func(u):return not u.hp),"return to a reconstructed, spent floor")
	floor_view = d.active[KEY]
	await _step(Map.HOME+Vector2.UP*1.55,Map.HOME)
	await _use()
	verify(d.local()<0 and d.active.is_empty() and Sites.zone(room.actor.position)==G,"independent lift to a safe surface")
	await _use()
	verify(d.local()==Map.COUNT,"entrance leads straight to the newest landing")
	if d.local()!=Map.COUNT:
		return
	floor_view = d.active[Map.COUNT]
	await _step(floor_view.map.nests[0],floor_view.map.bells[0])
	d.hit(room.training.mine(),Map.foe(Map.COUNT,0),15)
	await frames(3)
	room._save()
	var path:String = room.save_path
	var data:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	verify(Book.valid(data.get("depths"),data.get("habitats")) and data.depths.shafts[0].floor==2,"physical save contains progress")
	verify(data.finds.cleared==1 and not room.story.snapshot().has("depths"),"personal snapshot excludes the shared world")

func _missile(i:int) -> void:
	var u := floor_view.enemies[i]
	var caster:Fighter = room.training.mine()
	for n in 150:
		if caster.state==Fighter.State.REST and caster.cooldown<=0.:
			break
		await frames(1)
	await right_stick(RT,TRIGGER)
	await frames(LOOSE)
	var away := Vector2.DOWN
	await _step(u.point+away*5.,u.point,12)
	var f:Fighter = room.training.mine()
	verify(f.subject==u.id and f.state==Fighter.State.HELD,"controller aim sees "+floor_view.name_of(i))
	await _snap("aim%d"%i)
	await right_stick(RT,0.)
	await frames(62)

func _load_depth() -> void:
	room.party._solo(1)
	await frames(31)
	var m := Map.new(GUIDE_SEED,0)
	verify(room._solo_running and d.local()==Map.COUNT and room.actor.position.distance_to(Map.spawn(Map.COUNT,0))<.1,"fresh process returns to the unfinished floor landing")
	verify(d.active.size()==1 and d.book.health(Map.COUNT)[0]==Map.maximum(0,2,0)-15 and d.book.lit(KEY)==3,"spent floor and damaged sentry persisted")
	verify(room.story.finds.cleared==1 and room.story.bag.get(m.reward,0)==1 and contacts.is_empty(),"empty hands, intact loot and no immediate attack")
	if not d.active.has(Map.COUNT):
		return
	floor_view = d.active[Map.COUNT]
	await _step(Map.HOME+Vector2.UP*1.55,Map.HOME)
	await _use()
	verify(d.local()==-1 and d.active.is_empty(),"surface reachable after reload")
	room._save()
	await _patterns()

func _patterns() -> void:
	# Stage the deeper floors only after the real two-process round trip.
	const EDGE := .002
	for shape in Floor.BOUNDS.size():
		var dimensions:Vector2 = Floor.BOUNDS[shape]
		var edge := Vector2.RIGHT*dimensions.x
		verify(Floor.struck(shape,edge-Vector2.RIGHT*EDGE) and not Floor.struck(shape,edge+Vector2.RIGHT*EDGE),"outer edge agrees at two millimetres for shape "+str(shape))
		var side := Vector2.ONE*dimensions.y
		if shape==Floor.Pattern.CROSS:
			verify(Floor.struck(shape,side+Vector2.UP*EDGE) and not Floor.struck(shape,side+Vector2.ONE*EDGE),"inside corner and outside diagonal")
		if shape==Floor.Pattern.RING:
			verify(not Floor.struck(shape,Vector2.UP*(side.x-EDGE)) and Floor.struck(shape,Vector2.UP*(side.x+EDGE)),"inner edge of the refuge")
	var who:Fighter = room.training.mine()
	for style in [Floor.Pattern.CROSS,Floor.Pattern.RING]:
		var code:int = Map.id(G,style+1)
		var title:String = ["disc","cross","eye"][style]
		if not d.resume(room,Map.spawn(code,0),0):
			verify(false,"no floor for "+title)
			return
		floor_view = d.active[code]
		for i in Map.GUARD:
			d.book.hit(code,i,999)
			d.book.ring(code,i)
		floor_view.refresh(room,d.book)
		await frames(6)
		if who.gear!=Fighter.STAFF:
			await _pad(DOWN)
			await frames(WEAPON_READY)
		room.hud.notify("%s   ·   Floor %d   ·   Vault open"%[Map.TITLES[G],floor_view.map.level])
		room.orbit.pitch = deg_to_rad(48.)
		var target := Map.ALTAR+Vector2.DOWN*6.7
		floor_view.echo_in = .001
		await _step(target,Map.ALTAR,19)
		var centre := floor_view.echo_point
		verify(floor_view.echo_at>0. and floor_view.pattern==style and Floor.struck(style,target-centre),title+" locks onto the actual target")
		var shader:ShaderMaterial = room.deep_view.warning
		verify(shader.get_shader_parameter("extent")==Floor.BOUNDS[style] and shader.get_shader_parameter("cross_zone")==(style==Floor.Pattern.CROSS),title+" warning matches the host")
		await _snap(title)
		var safe := centre if style==Floor.Pattern.RING else centre+Vector2(2.8,-2.8)
		await _step(safe,Map.ALTAR,2)
		verify(floor_view.echo_point==centre and floor_view.warning(safe).begins_with("Clear"),title+" leaves a readable refuge and never chases the player")
		contacts.clear()
		floor_view.echo_at = .021
		await frames(4)
		verify(not contacts.any(func(e):return e.damage==Floor.ECHO_COST),title+" avoids damage")
		floor_view.echo_point = centre
		floor_view.echo_at = .45
		await _step(target,Map.ALTAR,3)
		var before:float = who.poise
		floor_view.echo_at = .021
		await frames(4)
		verify(who.poise<=before-Floor.ECHO_COST and contacts.filter(func(e):return e.damage==Floor.ECHO_COST).size()==1,title+" deals one real hit inside its mark")
		d.book.hit(code,Map.GUARD,999)
		floor_view.refresh(room,d.book)
		await frames(6)
		verify(not room.deep_view.echo.visible and d.book.accessible(code+Map.COUNT),title+" falls with the keeper")
