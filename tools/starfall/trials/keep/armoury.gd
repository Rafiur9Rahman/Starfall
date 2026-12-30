extends "res://tools/starfall/trials/keep/gameplay.gd"
## Controller integration, using the same event path and 60 Hz clock as gameplay.gd.
## Run from the arena project with --headless --scene res://tools/starfall/trials/keep/armoury.tscn.
const Catalogue = preload("res://room_3d/armoury/catalogue.gd")
const Technique = Catalogue.Move
const CLASSES = [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT]
const BUTTONS = [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_Y]
var exercised := 0

func suite():
	advance(3)
	check("Complete roster", lineup.size()==6 and Catalogue.WEAPONS.size()==9 and Catalogue.TITLES.size()==27)
	for keeper_id in lineup.size():
		var baseline = fails
		for design in Catalogue.WEAPONS.size():
			_opening(keeper_id)
			if not _equip_design(design):
				continue
			for slot in BUTTONS.size():
				_exercise(design*BUTTONS.size()+slot)
		print("Keeper ",R.NAMES[keeper_id],"  ",exercised," cases so far, ",fails-baseline," failures")
	check("Every special on every keeper",exercised==162)
	_blades()
	_input_edges()
	_locks()
	_adds()
	_transitions()
	print("REPORT armoury ",exercised," controller casts, ",checks," checks, ",fails," failures, ",frames," ticks")
	hero.fighter.dispose()
	audio.themes.stop()
	await get_tree().process_frame
	get_tree().quit(int(fails!=0))

func _chord(code):
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	tap(code)
	button(JOY_BUTTON_LEFT_SHOULDER,false)

func _opening(keeper_id):
	# Hold an opening long enough to compare all three moves in one encounter.
	# Leave the keeper's natural movement, hit checks and target registry active.
	select_keeper(keeper_id)
	begin()
	boss.launch()
	mode=Mode.BATTLE
	boss.opening()
	boss.length=60.
	advance()

func _equip_design(design:int) -> bool:
	var f=hero.fighter
	var gear_index:=floori(float(design)/BUTTONS.size())
	tap(CLASSES[gear_index])
	for attempt in Catalogue.CHOICES:
		if f.arts.weapon==design:break
		_chord(JOY_BUTTON_DPAD_RIGHT)
	for tick in 65:
		if f.state==f.State.REST:break
		advance()
	if f.arts.weapon==design and f.state==f.State.REST and not hero.unarmed:
		return true
	check("Equip %s on %s, got gear %d variant %d state %d"%[Catalogue.WEAPONS[design],R.NAMES[chosen],f.gear,f.variant,f.state],false)
	return false

func _reset_distance():
	boss.pos=Vector3.ZERO
	hero.position=Vector3.BACK*3.
	hero.rotation.y=PI
	hero.fighter.last_position=hero.position
	advance()

func _exercise(id:int):
	var art=hero.fighter.arts
	_reset_distance()
	var label="%s / %s"%[R.NAMES[chosen],Catalogue.TITLES[id]]
	# Leave room for Porter to strafe inside the fan. Recall to clear ground.
	if id in [Technique.HOME,Technique.DAWN]:
		boss.pos.z=-2.8
	if id==Technique.HOME:
		hero.position.x+=2.7
	if id==Technique.BEE:
		hero.stamina=42.
		hero.rest=2.
	hero.hp=72.
	var hp_before=boss.hp
	var old_pos=hero.position
	var old_cells=art.cells
	var old_anchor=art.a
	var serial=art.sequence
	var motion=hero.count.duplicate()
	_chord(BUTTONS[id%BUTTONS.size()])
	if art.action!=id or art.sequence!=serial+1:
		check("%s cast returned %s, %s"%[label,art.action,art.note],false)
		return
	exercised+=1
	var defended=true
	if id in [Technique.TEMPER,Technique.FIRST_LIGHT,Technique.CATCH,Technique.DAWN,Technique.WING_STEP]:
		defended=_counter(id)
	if id==Technique.DAWN:
		defended=defended and art.light==1
	advance(ceili(Catalogue.LENGTH[id]*60.)+2)
	var ok=not art.busy and art.cooldown[id]>0. and art.sequence==serial+1
	ok=ok and mode==Mode.BATTLE and hero.count==motion and hero.tonic==3 and not hero.storm.active()
	ok=ok and hero.position.is_finite() and hero.position.length()<=hero.LIMIT+.01
	var damage=hp_before-boss.hp
	match id:
		Technique.TEMPER,Technique.CATCH:
			ok=ok and art.cells>old_cells
		Technique.FIRST_LIGHT:
			ok=ok and art.cached and art.cells==1
		Technique.WING_STEP:
			ok=ok and hero.position.distance_to(old_pos)>2.
		Technique.UNDERTOW:
			ok=ok and damage>0 and art.cells>0 and hero.position.distance_to(old_pos)>.1
		Technique.TRELLIS,Technique.PINS,Technique.HONEY:
			ok=ok and damage>0 and art.mark==id and art.cells>0
		Technique.RIVET,Technique.BLOOM:
			ok=ok and damage>0 and art.bonus(arms.normal_id())>0
		Technique.SPLIT,Technique.GARDEN:
			ok=ok and damage>0 and art.mark<0
		Technique.STITCH:
			ok=ok and hero.hp>72. and art.cells==0
		Technique.EBB:
			ok=ok and art.mark==id and _counter(id) and art.cells>old_cells
		Technique.BEE:
			ok=ok and hero.stamina>=62. and art.cells>old_cells
		Technique.JELLY:
			ok=ok and art.mark==id and _counter(id) and art.cells<old_cells
		Technique.CHART:
			ok=ok and art.mark==id and R.flat(art.a).distance_to(old_pos)<.1
		Technique.HOME:
			ok=ok and art.mark<0 and R.flat(old_anchor).distance_to(hero.position)<.15
		_:
			ok=ok and damage>0
	if not (ok and defended):
		label+=" damage=%s cells=%s mark=%s hp=%s defended=%s cooldown=%s"%[damage,art.cells,art.mark,hero.hp,defended,art.cooldown[id]]
	check(label,ok and defended)

func _counter(id):
	var prior=hero.hp
	var blocked=hero.deflected
	var projectile=id in [Technique.FIRST_LIGHT,Technique.DAWN,Technique.EBB]
	hero.hit(16.,boss.attack_target(),false,0.,projectile,id==Technique.CATCH)
	return hero.hp==prior and hero.deflected==blocked+1

func _blades():
	_opening(1)
	var f=hero.fighter
	tap(JOY_BUTTON_DPAD_LEFT)
	if not f.has_grozabrand():
		_chord(JOY_BUTTON_DPAD_LEFT)
	check("Select original Grozabrand",f.has_grozabrand())
	_chord(JOY_BUTTON_DPAD_RIGHT)
	check("Select Sawtide from Grozabrand",f.arts.weapon==0 and not f.has_grozabrand())
	_chord(JOY_BUTTON_DPAD_LEFT)
	check("Return to Grozabrand from Sawtide",f.has_grozabrand() and f.variant==0)
	if not f.has_grozabrand():_chord(JOY_BUTTON_DPAD_LEFT)
	_reset_distance()
	_chord(JOY_BUTTON_X)
	check("Original lightning art still owns LB+X",hero.storm.action==1 and not f.arts.busy)
	advance(92)
	check("Original wave still hits",boss.hp<boss.max_hp)
	_chord(JOY_BUTTON_DPAD_LEFT)
	check("Original Cinderbell still selectable",not f.has_grozabrand() and not f.variant)

func _input_edges():
	_opening(1)
	if not _equip_design(8):return
	var art=hero.fighter.arts
	var initial=art.sequence
	_chord(JOY_BUTTON_X)
	check("No recall or spent cooldown without a star",art.sequence==initial and not art.cooldown[Technique.HOME] and hero.count==[0,0,0,0])
	# Release LB first, leaving A held beyond the end of the spell.
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	button(JOY_BUTTON_A,true)
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	advance(46)
	button(JOY_BUTTON_A,false)
	check("Held face button commits just one spell",art.sequence==initial+1 and art.mark==Technique.CHART and hero.count==[0,0,0,0])
	tap(JOY_BUTTON_DPAD_LEFT)
	check("Changing weapons retires the old field",art.mark<0 and not art.life and not art.cells)
	tap(JOY_BUTTON_DPAD_RIGHT)
	_chord(JOY_BUTTON_A)
	check("Remembered staff retains its cooldown",art.weapon==8 and art.sequence==initial+1 and not art.busy and art.cooldown[Technique.CHART]>0.)
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	button(JOY_BUTTON_Y,true)
	tap(JOY_BUTTON_START)
	button(JOY_BUTTON_Y,false)
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	tap(JOY_BUTTON_B)
	advance(51)
	check("Pause and release leave no stuck input",mode==Mode.BATTLE and not arms.chord.expanded and hero.tonic==3 and not hero.fighter.guarded())
	tap(JOY_BUTTON_A)
	check("Ordinary jump restored after chord",hero.count[hero.Move.JUMP]==1 and not art.busy)

func _locks():
	for design in Catalogue.WEAPONS.size():
		_opening(4)
		if not _equip_design(design):continue
		var pattern=1 if design%2==0 else 4
		boss.start_cast(pattern)
		advance(45)
		var intact=3 if pattern==1 else 2
		var id=design*BUTTONS.size()
		var note=Catalogue.WEAPONS[design]+" and Wickveil lock"
		_chord(JOY_BUTTON_A)
		check(note+" prevents special",boss.ward and boss.links==intact and not hero.fighter.arts.busy and not hero.fighter.arts.cooldown[id] and arms.enemies(hero.fighter).is_empty())
		# LB also raises a sword guard. Only issue the next strike when it has lowered.
		for tick in 12:
			if hero.fighter.raised<=.1 and not hero.fighter.aiming:break
			advance()
		for cut in intact:
			tap(JOY_BUTTON_RIGHT_SHOULDER)
			advance(67 if design<3 else 81)
			check(note+" ordinary hit "+str(cut+1),boss.links==intact-cut-1 and boss.ward==(cut<intact-1))
		check(note+" unlocks",not boss.cage and not boss.ward and boss.cleared.size()==1 and boss.hp==boss.max_hp)

func _adds():
	# A single-target cast must respect manual target selection. Recycling a
	# summon node while a shot is airborne must not transfer the damage.
	for keeper_id in [0,4]:
		_opening(keeper_id)
		if not _equip_design(3):continue
		var f=hero.fighter
		var unit=boss.call_ally(Vector3(4.,0.,1.))
		if unit==null:
			check("Summon missing",false)
			continue
		tap(JOY_BUTTON_DPAD_DOWN)
		var token=arms.normal_id(unit)
		var note=R.NAMES[chosen]+" summon"
		check(note+" pinned",pinned and aim_unit==unit and arms.selected(f)==token)
		_chord(JOY_BUTTON_X)
		check(note+" acquired",f.arts.tether==token)
		var at=unit.point
		unit.despawn()
		var next=boss.call_ally(at)
		if next==null:
			check(note+" respawn missing",false)
			continue
		var before=next.hp
		advance(40)
		check(note+" recycled safely",unit==next and token!=arms.normal_id(next) and next.hp==before and boss.hp==boss.max_hp and not pinned)
		boss.immune=true
		advance(3)
		check(note+" only valid target",arms.enemies(f)==[arms.normal_id(next)] and aim_unit==next)
		_chord(JOY_BUTTON_A)
		advance(44)
		check(note+" hit instead of immune keeper",next.hp<before and boss.hp==boss.max_hp)

func _transitions():
	_opening(5)
	if not _equip_design(3):return
	var art=hero.fighter.arts
	_chord(JOY_BUTTON_A)
	advance(46)
	var previous=art.sequence
	_chord(JOY_BUTTON_A)
	check("Recast denied during cooldown",not art.busy and art.sequence==previous and art.cooldown[Technique.TRELLIS]>0.)
	tap(JOY_BUTTON_START)
	var held=art.life
	advance(25)
	check("Pause freezes live mark",mode==Mode.PAUSED and art.life==held and held>0.)
	tap(JOY_BUTTON_B)
	check("Resume ticks mark",mode==Mode.BATTLE and art.life<held)
	_reset_distance()
	boss.hp=1.
	_chord(JOY_BUTTON_X)
	advance(72)
	check("Special can finish a keeper",mode==Mode.WIN and boss.hp==0.)
	tap(JOY_BUTTON_B)
	check("Win to gallery clears active effects",mode==Mode.GALLERY and _cleared())
	tap(JOY_BUTTON_A)
	advance(93)
	check("Rematch starts clean",mode==Mode.BATTLE and _cleared() and boss.hp==boss.max_hp and hero.hp==hero.HEALTH)
	if not _equip_design(8):return
	_chord(JOY_BUTTON_Y)
	check("Beam primed",art.action==Technique.CONJUNCTION)
	hero.hit(300.,boss.attack_target(),false,0.)
	advance(42)
	check("Defeat stops pending attack",mode==Mode.LOSS and boss.hp==boss.max_hp)
	tap(JOY_BUTTON_B)
	check("Loss to gallery clears pending attack",mode==Mode.GALLERY and _cleared())
	tap(JOY_BUTTON_X)
	advance(75)
	check("No lingering target or cast on practice floor",mode==Mode.FLOOR and _cleared() and arms.enemies(hero.fighter).is_empty() and not has_target())

func _cleared():
	var art=hero.fighter.arts
	return not art.busy and art.mark<0 and not art.cells and not art.tether and Array(art.cooldown).max()==0. and arms.slow.is_empty() and arms.pull.is_empty()
