extends "controller_tour.gd"
## Use a disposable, real solo save. Position the player in the relevant
## rooms and apply deterministic damage, then use gamepad actions for both
## bells, the map, the duel, the chest and the descent. Run again with --resume.
const TOWN_ID := 4
const KEEPER := 0
const COOLDOWN_TICKS := 35
const ALTAR_OFFSET := 2.
const CLEARANCE := 1.6
const LETHAL := 999

func _play(resume:bool) -> void:
	await _solo(resume)
	if failures:return
	var d = scene.depths
	var m = d.Map
	var key:int = m.id(TOWN_ID,1)
	if not _test(not scene.party.touring and not scene.save_path.is_empty(),"normal solo has its own slot"):return
	if not resume:
		scene.lodge.answer(scene.story,"desk","return")
		scene._travel(true,false)
		var wild = scene.training.field.wildlife
		var p:Vector2 = m.Sites.HEART + m.Sites.OFFSET[TOWN_ID]+Vector2.DOWN*4.
		scene.actor.position = d.Terrain.ground(p)
		scene.actor.reset_physics_interpolation()
		await _tick(30)
		var f = scene.training.mine()
		if not _test(f!=null,"reach Cairnwatch habitat"):return
		for u in wild.groups[TOWN_ID].members:wild.hit(f,u.id,u.hp)
		if not _test(d.book.at_front(key),"third defeat opened Winterglass"):return
		d._move(0,scene,key)
		await _tick(45)
		var stage = d.active[key]
		for i in m.GUARD:
			d._place(scene,0,m.world(key,stage.map.nests[i]))
			await _tick(3)
			d.hit(f,m.foe(key,i),LETHAL)
			d._place(scene,0,m.world(key,stage.map.bells[i]+Vector2.RIGHT*CLEARANCE))
			await _tick(COOLDOWN_TICKS)
			await _button(ACCEPT)
			if not _test(d.book.lit(key)&(1<<i)!=0,"ring bell "+str(i)):return
		d._place(scene,0,m.world(key,m.ALTAR+Vector2.DOWN*ALTAR_OFFSET))
		await _tick(6)
		d.hit(f,m.foe(key,m.GUARD),LETHAL)
		await _tick(COOLDOWN_TICKS)
		if not _test(d.challenge(key)==KEEPER and not scene.story.finds.held.is_empty(),"ordinary vault clears and the star opens"):return
	else:
		if not _test(d.local()==key and d.challenge(key)==KEEPER,"Continue restored same cleared vault"):return
		_test(scene.story.finds.cleared==1 and not scene.story.finds.held.is_empty(),"reserved chest reward after restart")
		d._place(scene,0,m.world(key,m.ALTAR+Vector2.DOWN*ALTAR_OFFSET))
		await _tick(30)
	if not resume:
		await _button(DOWN)
		await _tick(64)
		_test(scene.training.mine().gear==scene.training.Fighter.STAFF,"equip regular staff")
	var before_gear = scene.training.mine().gear
	var finds = scene.story.finds.snapshot()
	var world = d.book.snapshot()
	var gold = scene.story.coins
	await _button(JOY_BUTTON_BACK)
	_test(scene.atlas.visible and scene.atlas.descent.visible,"map opens from cleared floor")
	await _tick(16)
	await _capture("normal-star-chart")
	await _button(CANCEL)
	await _button(ACCEPT)
	await _duel(KEEPER,false)
	if failures:return
	_test(scene.training.mine().gear==before_gear,"original gear restored")
	_test(finds==scene.story.finds.snapshot() and gold==scene.story.coins and d.book.snapshot()==world,"duel leaves finds, world and wallet intact")
	_test(not scene.party.touring and d.local()==key,"did not switch game mode")
	if resume:
		d._place(scene,0,m.world(key,m.CACHE+Vector2.DOWN*1.9))
		await _tick(COOLDOWN_TICKS)
		await _button(ACCEPT)
		await _tick(16)
		_test(scene.story.finds.held.is_empty(),"chest after rematch")
		d._place(scene,0,m.world(key,m.DOWN+Vector2.DOWN*1.7))
		await _tick(COOLDOWN_TICKS)
		await _button(ACCEPT)
		await _tick(28)
		_test(d.local()==key+m.COUNT,"continue down on a real save")
	scene._save()
	_test(FileAccess.file_exists(scene.save_path),"physical save written")
