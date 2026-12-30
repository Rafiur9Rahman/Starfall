extends "res://room_3d/combat_check.gd"
## Test the actual room, keyboard and controller edges, not a second simulation.
const Book := preload("res://room_3d/armoury/catalogue.gd")
const M := Book.Move
const ALL := [UP,RIGHT,DOWN]
const SPECIAL := [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_Y]
const LB := JOY_BUTTON_LEFT_SHOULDER
const SAFE := Vector2(23.,-128.)
const AURA := [M.TEMPER,M.FIRST_LIGHT,M.DAWN,M.CATCH]
const HITS := [M.UNDERTOW,M.HIGH_WATER,M.RIVET,M.KILN,M.DAWN,M.TRELLIS,
	M.BLOOM,M.GARDEN,M.CROSSWIND,M.SKIP,M.HORIZON,M.PINS,M.RETURN,M.SPLIT,M.HONEY,M.CONJUNCTION]

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-") or Slots.numbers():
		room.free()
		get_tree().quit(2)
		return
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(5)
	room.setup_menu(false)
	await frames(4)
	for input in [JOY_BUTTON_A,DOWN,DOWN,JOY_BUTTON_A,JOY_BUTTON_A,JOY_BUTTON_A]:
		await pad(input)
	await combo(RIGHT)
	verify(room.training.mine()==null and not room.outside,"No kit outside combat areas")
	room.party._training_visit()
	await frames(22)
	field = room.training.field
	f = room.training.mine()
	verify(f and f.arts and field,"Live room with training kit")
	if f and f.arts:
		field.landed.connect(_record)
		await _place(SAFE)
		await _gear_cases()
		await _edges()
	await finish_audio_check()
	print("ARMOURY failures: ",errors)
	get_tree().quit(int(errors>0))

func combo(button:JoyButton) -> void:
	await pad_button(LB,true)
	await pad(button)
	await pad_button(LB,false)

func _gear_cases() -> void:
	var zoom:float = room.orbit.desired_distance
	var area = room.training
	for family in 3:
		await pad(ALL[family])
		await frames(48)
		verify(f.gear==family and f.variant==0,"Base family "+str(family))
		for choice in range(1,4):
			await combo(RIGHT)
			await frames(46)
			var pick := Book.weapon(family,choice)
			var label:String = Book.WEAPONS[pick]
			verify(f.variant==choice and f.gear==family and f.arts.weapon==pick and f.rig.variant==choice,label+" controller fitting")
			if f.variant!=choice:
				break
			for button in 3:
				var id := pick*3+button
				var move:String = Book.TITLES[id]
				await _place(SAFE)
				field.yard.hp[0] = Yard.HP
				field.yard.hp[1] = Yard.HP
				var before := field.hits
				var serial:int = f.arts.sequence
				if id==M.HOME:
					await _place(SAFE+Vector2.LEFT*2.)
				if id==M.STITCH:
					f.poise = 45.
					f.rest = 3.
				await combo(SPECIAL[button])
				verify(f.arts.action==id and f.arts.sequence==serial+1,move+" on LB chord")
				verify(not area.blocked() and not room.bag.is_open() and f.gear==family and f.variant==choice,move+" consumes all chord buttons")
				if id in AURA:
					verify(area.arms.incoming(f,27,f.actor.position+Vector3.FORWARD,true,true)==0,move+" absorbs a projectile")
				var buffer:PackedFloat32Array = area.sync.pack(field)
				verify(buffer.size()<=900/4 and f.arts.cooldown[id]>0.,move+" snapshot & recovery")
				if capture:
					await frames(maxi(1,roundi(Book.CONTACT[id]*60.)))
					await shot("move-%02d"%id)
				await frames(92 if id==M.DAWN else 54)
				verify(not f.arts.busy and f.state==State.REST,move+" returns to rest")
				if id in HITS:
					verify(field.hits>before,move+" connected")
				if id==M.HOME:
					verify(f.arts.mark==-1 and absf(room.actor.position.x-SAFE.x)<.25,"Returns to the star and consumes it")
				if id==M.STITCH:
					verify(f.poise>45.,"Healing applied without a second player")
				if id==M.JELLY:
					verify(area.arms.incoming(f,14,f.actor.position,false)==0,"One cell absorbs a small hit")
				if id==M.EBB:
					verify(area.arms.incoming(f,14,f.actor.position,true,true)==0 and area.arms.incoming(f,14,f.actor.position,false)==14,"Ebb stops waves but leaves bites dangerous")
				var last:int = f.arts.sequence
				await press([KEY_8,KEY_9,KEY_0][button])
				verify(f.arts.sequence==last,move+" cannot be cast twice during cooldown")
			if family==Fighter.SWORD and choice==1:
				await _sawtide()
			if capture:
				await pad_button(LB,true)
				await frames(16)
				await shot("legend-%02d"%pick)
				await pad_button(LB,false)
		await press(KEY_BRACKETRIGHT)
		await frames(48)
		verify(f.variant==0 and f.rig.variant==0,"Original fitting restored")
	verify(is_equal_approx(room.orbit.desired_distance,zoom),"Chords leave the player's zoom alone")

func _sawtide() -> void:
	await _place(Yard.POSTS[0]+Vector2.DOWN*Yard.LINE)
	field.yard.hp[0] = Yard.HP
	var before := history.size()
	var tip:Node3D = f.rig.weapon.get_node("Tip")
	verify(tip.position.x<0. and tip.global_position.y>f.rig.grip.global_position.y,"Sawtide curves upward in the forward guard")
	verify(f.model.to_global(f.rig.tip).distance_to(tip.global_position)<.001,"Sawtide trail starts at the new point")
	for i in 3:
		await tap()
	for i in 3:
		var mark:float = Score.CONTACTS[0][i]
		await _until(func():return f.frame>=mark-4.)
		var start := f.rig.tip
		verify(await _until(func():return f.frame>=mark),"Sawtide contact %d"%[i+1])
		var edge := f.model.global_basis.inverse()*f.rig.weapon.global_basis.x
		verify(f.model.to_global(f.rig.tip).distance_to(tip.global_position)<.001 and f.rig.grip.position.is_equal_approx(Fighter.Rig.HILT),"Sawtide tip and grip on cut %d"%[i+1])
		await _until(func():return f.frame>=mark+5.)
		var forward := edge.dot((f.rig.tip-start).normalized())
		verify(forward>.79,"Sawtide cutting edge leads slash %d, dot %.3f"%[i+1,forward])
	await frames(60)
	var cuts := []
	for hit in history.slice(before):
		cuts.append(hit.cut)
	verify(cuts==[0,1,2] and field.yard.hp[0]==26,"Sawtide lands each cut once and keeps normal damage")
	await _place(SAFE)

func _edges() -> void:
	await pad(UP)
	await press(KEY_BRACKETLEFT)
	verify(f.variant==3,"Previous wraps to Daybreak")
	await press(KEY_8)
	verify(f.arts.action==M.FIRST_LIGHT,"Keyboard special")
	await pad(JOY_BUTTON_Y)
	await frames(5)
	verify(room.bag.is_open() and not f.arts.busy,"Unmodified Y opens Item Box and cancels the active move")
	var old:int = f.arts.sequence
	room.training.command(f.slot,Cmd.ART_THREE,Vector2.ZERO,true)
	verify(f.arts.sequence==old,"No casting through menus")
	await pad(JOY_BUTTON_B)
	await frames(4)
	await pad_button(LB,true)
	room.training._device_changed(0,false)
	await pad_button(LB,false)
	verify(not room.training.chord.expanded,"Disconnect clears held modifier")
	var kit = f.arts
	await _place(Vector2(23.,-115.))
	verify(not room.training.mine() and kit.mark==-1 and not kit.busy,"Leaving clears transients and returns the loan")
