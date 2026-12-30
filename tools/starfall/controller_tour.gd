extends "controller_trials.gd"
## Drive the menu in a real title / town run. Never run on a player's profile.
const LEFT := JOY_BUTTON_DPAD_LEFT
const EXIT_WAIT := 450
const READY_TICKS := 31

func _steps(sequence:Array) -> void:
	for key in sequence:
		await _button(key)

func _wait_for_vault() -> bool:
	await _tick(READY_TICKS)
	return _test(scene.depths.local()>=0 and scene.deep_view.ready() and not scene.party.menu.is_open(),"vault assembled at the destination")

func _duel(expected:int,safe:bool,retry:=false) -> void:
	var visit = scene.party.vault_visit
	if not _test(visit!=null,"duel opens from the world"): return
	for i in PREPARE_FRAMES:
		if visit.arena and not visit._sheet.visible:
			break
		await _tick(1)
	var a = visit.arena
	if not _test(a!=null and a.vault_entry and a.chosen==expected,"the correct Keeper appears"): return
	var site:int = scene.depths.local()%scene.depths.Map.COUNT
	_test(a.R.SITES[expected]==scene.depths.Map.TITLES[site] and a.R.PLACES[expected]==scene.depths.Map.BRANCH[site],"Keeper belongs to this dungeon and town")
	var p:Vector3 = scene.actor.position
	var time:float = scene.world_time.seconds
	var traveller = scene.training.field.fighters[0]
	_test(a.practice==safe,"damage setting carried into duel")
	if traveller.gear<0:
		_test(a.hero.fighter.has_grozabrand(),"Grozabrand loan when unarmed")
	else:
		_test(a.hero.fighter.gear==traveller.gear and a.hero.fighter.variant==traveller.variant,"loadout carried into duel")
	await _tick(118)
	if not _test(a.mode==a.Mode.BATTLE,"duel runs without a second confirmation"): return
	await _capture("duel-"+str(expected))
	_test(scene.world_time.seconds==time and scene.actor.position==p,"the dungeon does not tick during a duel")
	if retry:
		a.finish(false)
		await _tick(48)
		await _press(ACCEPT)
		_test(a.mode==a.Mode.READY and a.chosen==expected,"retry same Keeper")
		await _tick(120)
		a.finish(true)
		await _tick(60)
		await _capture("duel-won")
		await _press(CANCEL)
	else:
		await _press(PAUSE)
		await _press(UP)
		await _press(ACCEPT)
	_test(scene.party.vault_visit==null and not root.disable_3d,"return from the Keeper duel")
	_test(scene.actor.position.distance_to(p)<.02 and (scene.world_time.seconds-time)/scene.world_time.SPEED<.2,"unchanged position and suspended dungeon clock")
	await _tick(SHOW)
	_test(scene.deep_view.invitation!=null and scene.depths.challenge(scene.depths.local())==expected,"centre star available for rematches")
	await _capture("after-"+str(expected))

func _stories(menu) -> Dictionary:
	var slots := {}
	for number in menu.Slots.numbers():
		var path:String = menu.Slots.path(number)
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(path+suffix):
				slots[path+suffix] = FileAccess.get_sha256(path+suffix)
	if FileAccess.file_exists(menu.Slots.HOSTED):
		slots[menu.Slots.HOSTED] = FileAccess.get_sha256(menu.Slots.HOSTED)
	return slots

func _play(resume:bool) -> void:
	var launch := "--dungeon-tour" in OS.get_cmdline_user_args()
	if not launch:
		await _steps([ACCEPT,NEXT,ACCEPT,DOWN,DOWN,ACCEPT])
	var menu = scene.menu
	if not _test(menu!=null and menu._page==menu.Page.TOUR,"open dungeon travel"): return
	var page = menu.tour_page
	var t = menu.Tour
	var m = t.Map
	var before := _stories(menu)
	if "--existing" in OS.get_cmdline_user_args():
		_test(not before.is_empty(),"existing save present before travel")
	else:
		_test(before.is_empty(),"no test slots before trip")
	await _tick(SHOW)
	await _capture("travel")
	await _button(NEXT)
	if not _test(page.editing.site==5,"right changes dungeon"):return
	await _button(LEFT)
	await _button(DOWN)
	_test(page.rows[1].has_focus(),"down changes row")
	await _steps([NEXT,DOWN])
	if resume:
		await _steps([NEXT,NEXT])
	await _steps([DOWN,NEXT,DOWN])
	if resume:
		await _button(LEFT)
	await _button(DOWN)
	if not _test(page.commit.has_focus(),"teleport button has focus"): return
	await _button(ACCEPT)
	if not await _await_room():return
	if resume:
		await _duel(0,false,true)
		if failures:return
	if not await _wait_for_vault():return
	menu = scene.party.menu
	page = menu.tour_page
	if not _test(scene.party.touring and not scene.party.active and scene.save_path.is_empty(),"no player save or host session"):return
	_test(scene.depths.local()==m.id(4,2),"Winterglass F2")
	_test(t.selected(scene.training.field.fighters.get(0))==1,"Forgefall equipped")
	_test(scene.party.protected!=resume,"honours damage mode")
	if not resume:
		_test(scene.depths.book.lit(scene.depths.local())==m.SEALS and scene.depths.book.at_front(scene.depths.local()),"vault fight ready")
	await _capture("arrived")
	await _button(PAUSE)
	if not _test(menu._page==menu.Page.TOUR and menu.is_open(),"Start reopens travel"): return
	var ledger:Dictionary = scene.depths.book.snapshot()
	var place:Vector3 = scene.actor.position
	await _steps([DOWN,DOWN,DOWN,NEXT,DOWN,DOWN,DOWN])
	if not _test(page.equip.has_focus(),"equip without restart"):return
	await _capture("gear")
	await _button(ACCEPT)
	_test(t.selected(scene.training.field.fighters.get(0))==2 and scene.actor.position==place and scene.depths.book.snapshot()==ledger,"Daybreak and same dungeon progress")
	await _button(PAUSE)
	await _steps([NEXT,CANCEL])
	_test(not menu.is_open() and scene.depths.local()==m.id(4,2),"back discards changes")
	await _button(PAUSE)
	if not resume:
		# Start at the real landing with both bells still unlit.
		await _steps([DOWN,DOWN,LEFT,DOWN,DOWN,DOWN,ACCEPT])
		if not await _wait_for_vault():return
		var key:int = scene.depths.local()
		_test(scene.depths.book.lit(key)==0 and scene.actor.position.distance_to(m.spawn(key,0))<.1,"landing and both galleries intact")
		await _capture("landing")
		await _button(PAUSE)
	else:
		# An ordinary interact at the star must work too.
		await _button(CANCEL)
		await _button(ACCEPT)
		await _duel(0,false)
		if failures:return
		await _button(PAUSE)
	if "--all-floors" in OS.get_cmdline_user_args():
		await _all_floors()
		if failures:return
	if "--matrix" in OS.get_cmdline_user_args():
		await _matrix()
		if failures:return
	await _steps([DOWN,DOWN,DOWN,DOWN,DOWN,DOWN,NEXT])
	if not _test(page.quit.has_focus(),"end test is reachable"):return
	await _button(ACCEPT)
	for tick in EXIT_WAIT:
		if _returned():break
		await process_frame
	if not _test(_returned(),"return to New Game"):return
	_test(before==_stories(current_scene.menu),"unchanged solo and co-op save files after the tour")

func _key_event(id:Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = id
		event.keycode = id
		event.pressed = down
		Input.parse_input_event(event)
		await _tick(3)

func _matrix() -> void:
	var menu = scene.party.menu
	var t = menu.Tour
	var m = t.Map
	var party = scene.party
	var depths = scene.depths
	if not _test(menu.is_open() and menu._page==menu.Page.TOUR,"tour open for route sweep"):return
	await _key_event(KEY_RIGHT)
	_test(menu.tour_page.editing.site==5,"keyboard cycles destinations")
	await _key_event(KEY_ESCAPE)
	if not _test(not menu.is_open(),"Escape cancels the edit"):return
	await _key_event(KEY_ESCAPE)
	if not _test(menu.is_open() and menu._page==menu.Page.TOUR,"Escape reopens travel"):return
	for index in t.PER_KIND*t.KINDS.size():
		var equip_plan:Dictionary = party.tour_plan.duplicate()
		equip_plan.kit = index
		menu.tour_requested.emit(equip_plan,false)
		await _tick(10)
		var f = scene.training.field.fighters.get(0)
		_test(t.selected(f)==index and f.rig!=null,"equipped "+t.weapon_name(index))
		await _key_event(KEY_ESCAPE)
	for site in m.COUNT:
		var duelist:int = t.Keepers.for_site(site)
		var plan:Dictionary = {site=site,floor=site%t.FLOORS.size(),start=t.Start.VAULT,kit=(site*5)%(t.PER_KIND*t.KINDS.size()),safe=1}
		var key:int = m.id(site,t.FLOORS[plan.floor])
		menu.tour_requested.emit(plan,true)
		if not await _wait_for_vault():return
		var stage = depths.active.get(key)
		if not _test(stage!=null and depths.local()==key and depths.book.lit(key)==m.SEALS,"open vault of "+m.TITLES[site]):return
		var f = scene.training.field.fighters[0]
		_test(depths.challenge(key)<0 and depths.book.at_front(key),"no star bypass before victory")
		depths.strike(stage,stage.enemies[m.GUARD],0,Vector2.DOWN,999)
		_test(f.poise==1. and depths.local()==key,"no defeat holds at one")
		f.poise=100.
		depths.hit(f,m.foe(key,m.GUARD),999)
		await _tick(SHOW)
		_test(not depths.book.at_front(key) and depths.book.accessible(key+m.COUNT),"normal vault kill opens the descent")
		_test(depths.challenge(key)==duelist,"challenge placement "+m.TITLES[site])
		_test(not scene.story.finds.held.is_empty(),"the original vault chest still pays")
		if duelist>=0:
			var point:Vector3 = m.world(key,m.ALTAR+Vector2.DOWN*2.)
			depths._place(scene,0,point)
			await _tick(8)
			var prompt:String = depths.prompt(scene,scene.story)
			_test(t.Keepers.NAMES[duelist] in prompt and "Optional" in prompt,"correct challenge prompt")
			var before:Dictionary = scene.story.finds.snapshot()
			await _key_event(KEY_E)
			await _duel(duelist,true)
			if failures:return
			_test(before==scene.story.finds.snapshot(),"a Keeper trial cannot grant or consume vault loot")
		await _button(PAUSE)
		plan.start = t.Start.ENTRANCE
		plan.safe = 0
		menu.tour_requested.emit(plan,true)
		if not await _wait_for_vault():return
		_test(depths.local()==key and depths.book.lit(key)==0 and scene.story.finds.held.is_empty(),"restart the same floor with fresh gates and rewards")
		if not _test(not scene.party.protected,"normal damage restored"):return
		await _button(PAUSE)
		if failures:return
	var trip = party.tour_plan.duplicate()
	trip.start = t.Start.VAULT
	trip.safe = 0
	menu.tour_requested.emit(trip,true)
	if not await _wait_for_vault():return
	var last:int = depths.local()
	var floor_view = depths.active[last]
	depths.strike(floor_view,floor_view.enemies[m.GUARD],0,Vector2.DOWN,999)
	_test(scene.actor.position.distance_to(m.spawn(last,0))<.1,"normal damage can send you back to the lift")
	await _button(PAUSE)

# Visit each selectable floor in the packed world. Keep this a separate
# pass so the everyday export checks still fit on slower machines.
func _all_floors() -> void:
	var menu = scene.party.menu
	var t = menu.Tour
	var m = t.Map
	var d = scene.depths
	var begin:Dictionary = scene.party.tour_plan.duplicate()
	for site in m.COUNT:
		for floor_index in t.FLOORS.size():
			var key:int = m.id(site,t.FLOORS[floor_index])
			var kit:int = (site*t.FLOORS.size()+floor_index)%(t.KINDS.size()*t.PER_KIND)
			var plan := {site=site,floor=floor_index,start=t.Start.STAR,kit=kit,safe=1}
			menu.tour_requested.emit(plan,true)
			if not await _wait_for_vault():return
			var at_star:bool = d.local()==key and d.book.lit(key)==m.SEALS and d.book.accessible(key+m.COUNT)
			var right_fight:bool = d.challenge(key)==t.Keepers.for_site(site)
			var can_play:bool = scene.actor.position.distance_to(m.world(key,m.ALTAR))<m.REACH and t.selected(scene.training.mine())==kit
			if not _test(at_star and right_fight and can_play and scene.story.finds.held.is_empty(),"cleared floor %s F%d with %s"%[m.TITLES[site],t.FLOORS[floor_index],t.weapon_name(kit)]):return
			await _button(PAUSE)
	menu.tour_requested.emit(begin,true)
	if not await _wait_for_vault():return
	await _button(PAUSE)
