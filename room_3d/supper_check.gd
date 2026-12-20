extends "res://room_3d/town_check.gd"
const After := preload("res://room_3d/after_hours.gd")
const PartyMarket := preload("res://room_3d/party_market.gd")
const Travel := preload("res://room_3d/third_chair.gd")
const FREE := 6
const FIRST_NIGHT := 21.2
const LIMIT := 8600
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(18)
	_test_choices()
	var town: Town = room.town
	var supper = town.supper
	var cues := []
	town.sound.enabled = true
	room.fx.played.connect(func(cue): cues.append(cue))
	room._travel(true,false)
	set_shift(17)
	var drummer = town.locals.zella
	room.actor.position = drummer.npc.position+Vector3.BACK*1.23
	room.actor.reset_physics_interpolation()
	await frames(3)
	await pad(JOY_BUTTON_A)
	verify(town.chatting=="zella" and room.hud.choices.size()==2,"join rehearsal on the green")
	if capture:
		await frames(30)
		await shot("rehearsal")
	await pad(JOY_BUTTON_A)
	verify(cues.count("duck")==1,"do the impression on the green")
	town.sound.enabled = false
	verify(room.story.after.rehearsal=="duck","kept our joke")
	if not capture:
		# Keep the door in view to force both full street walks.
		room.actor.position = Travel.DOOR+Vector3.FORWARD*5.1
		set_shift(21.01)
		for t in LIMIT:
			if supper.table>=0:
				print("ARRIVED ",t)
				break
			await frames(1)
		if supper.table<0:
			for who in supper.trips:
				var trip = supper.trips[who]
				print("TRACE ",who," ",trip.walker.npc.position," -> ",trip.points[trip.cursor]," ",trip.target," ",trip.stalled," ",supper.indoors)
		verify(supper.table>=0,"real walks to the closed tea room")
	room.guild.place(room,room.story,true,Vector3.INF,false,"tea")
	set_shift(FIRST_NIGHT,true)
	await frames(30)
	verify(supper.indoors.size()==2 and supper.table==1 and town.juno_inside,"Juno holds a table")
	verify(not drummer.npc.visible and not drummer.npc.collision_layer and not town.locals.lyra.npc.visible,"no ghost performances")
	var chair: Node3D = room.shops.chairs.tea[FREE]
	room.actor.position = chair.global_position+chair.global_basis.x*1.15
	room.actor.reset_physics_interpolation()
	await frames(12)
	var placed := []
	for i in room.dining.staff.tea.chairs.size():
		var settings: Dictionary = room.dining.staff.tea.set_piece.settings[room.dining.staff.tea.chairs[i]]
		if settings.values().any(func(dish): return dish.visible):
			placed.append(i)
	verify(placed.size()==2 and placed.all(func(i): return i in supper.seats),"only Lyra and Zella have place settings")
	verify("Ask to join" in room.hints.text.text,"share the table by invitation")
	await pad(JOY_BUTTON_A)
	verify(town.chatting==supper.INVITE and not room.occupied,"ask before sitting")
	await pad(JOY_BUTTON_B)
	verify(not room.occupied and not room.hud.panel.visible,"give them space")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	await frames(100)
	verify(room.occupied==chair and supper.invited(room),"sit in the third chair")
	town.sound.enabled = true
	verify("Join" in room.hints.text.text and "Order" in room.hints.text.text,"conversation and meal both reachable")
	await pad(JOY_BUTTON_Y)
	verify(town.chatting==room.dining.ORDER,"tea orders at the shared table")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_X)
	await frames(9)
	verify(cues.count("duck")==2,"the same sound at supper")
	verify("duck" in room.hud.speech.text and town.chatting==After.TABLE,"hear rehearsal callback with X")
	await _composition("guest")
	await _other_seats()
	verify(room.occupied==chair and room.sitting and room.sit_amount==1,"stay seated for conversation")
	await pad(JOY_BUTTON_A)
	await frames(12)
	verify(room.story.after.supper=="boot" and not supper.boot.visible and room.occupied==chair,"pass the boot under table")
	var saved := Story.new()
	saved.restore(temp_path)
	verify(saved.shop_id=="tea" and saved.after.supper=="boot" and saved.after.rehearsal=="duck","event survives a save")
	await pad(JOY_BUTTON_X)
	await frames(4)
	set_shift(23.75)
	await frames(24)
	verify(supper.table==1 and room.hud.panel.visible,"guests finish a conversation past closing")
	await pad(JOY_BUTTON_B)
	await frames(15)
	verify(supper.table<0 and room.occupied==chair,"closing never takes a player's chair")
	for tick in 840:
		if not town.juno_inside:
			break
		await frames(1)
	verify(not town.juno_inside,"finish the current round before returning outside")
	await pad(JOY_BUTTON_A)
	await frames(57)
	verify(not room.occupied,"stand after late tea")
	# Advance across midnight instead of rewinding an active journey.
	room.world_time.day += 1
	set_shift(14)
	await frames(12)
	verify(supper.indoors.is_empty() and drummer.npc.collision_layer==town.STREET and not supper.trips.has("zella"),"on the green after a night away")
	room.guild.place(room,room.story,false,Vector3.INF,false,"tea")
	room.actor.position = drummer.npc.position+Vector3.BACK*1.23
	await frames(3)
	await press(KEY_E)
	await press(KEY_1)
	verify(room.story.bag.get("biscuit")==1 and room.story.after.biscuit,"boot biscuit at the next meeting")
	await press(KEY_E)
	await press(KEY_2)
	verify(room.story.after.stroll=="later","polite refusal remains open")
	await press(KEY_E)
	await press(KEY_1)
	verify(room.story.after.stroll=="walking","walk later")
	for i in 3050:
		if room.story.after.stroll=="complete":
			break
		room.actor.position = drummer.npc.position+Vector3.RIGHT*2.78
		await frames(1)
	verify(room.story.after.stroll=="complete","complete a shared walk")
	saved.restore(temp_path)
	verify(saved.after.stroll=="complete" and saved.after.metres==After.WALK,"walk remembered")
	await finish_audio_check()
	print("SUPPER failures: ",errors)
	get_tree().quit(int(errors>0))

func pad(button: JoyButton) -> void:
	await pad_button(button,true)
	await pad_button(button,false)

func _test_choices() -> void:
	var a := PartyMarket.new()
	var b := PartyMarket.new()
	var first := a.snapshot()
	first.version = 12
	first.erase("after")
	Story.upgrade(first)
	verify(a._valid(first) and first.after.supper=="","no invented memories")
	verify(not a.act(After.TABLE,"boot"),"no story away from the table")
	a.after.table_open = true
	b.after.table_open = true
	verify(not "duck" in a.page(After.TABLE).line,"no joke without rehearsal")
	a.act(After.TABLE,"route")
	verify(a.page(After.TABLE).options.size()==2 and not a.act(After.TABLE,"boot"),"two routes")
	a.act(After.TABLE,"sky")
	b.copy_town(a)
	verify(a.after.sequel=="sky" and not b.after.supper,"no gossip")
	b.act(After.TABLE,"quiet")
	verify(b.after.supper=="quiet" and not b.act("zella","boot_biscuit"),"privacy respected")
	var bad := b.snapshot()
	bad.after.biscuit = true
	verify(not b._valid(bad),"reject unearned biscuit")

func _composition(tag: String) -> void:
	const SCALES := [1.,1.5,.8]
	var hud = room.hud
	var lens: Camera3D = room.orbit.lens
	var group = room.town.supper
	for factor: float in SCALES:
		get_window().content_scale_factor = factor
		await frames(6)
		var paper: Rect2 = hud.hearth.bubble.get_global_rect()
		var replies: Rect2 = hud.panel.get_global_rect()
		var coin: Rect2 = hud.wallet.get_global_rect()
		var view := get_viewport().get_visible_rect()
		verify(view.encloses(paper) and view.encloses(replies) and not paper.intersects(replies)
				and not coin.intersects(paper),"%s %.1f full table conversation %s %s"%[tag,factor,paper,replies])
		for who in group.PERSONS:
			var head: Vector3 = group.models[who].global_position+Vector3.UP*hud.hearth.EYES
			var point := lens.unproject_position(head)
			var size := point.distance_to(lens.unproject_position(head+lens.global_basis.x*.43))
			var face := Rect2(point-Vector2.ONE*size,Vector2.ONE*size*2)
			verify(view.encloses(face) and not paper.intersects(face) and not replies.intersects(face),
					"%s visible at %.1f at %s"%[who,factor,face])
		var icon: Vector2 = hud.hearth.bubble.global_position+hud.hearth.bubble._tip
		var speaker: Vector3 = group.models[room.story.after.speaker()].global_position+Vector3.UP*hud.hearth.EYES
		var projected := lens.unproject_position(speaker)
		verify(absf(icon.x-projected.x)<1.1 and icon.y<projected.y and view.has_point(icon),
				"%s speech marker %.1f %s %s"%[tag,factor,icon,projected])
		for seat in group.GROUP:
			var index: int = group.GROUP*group.table+seat
			if index not in group.seats:
				var eye: Vector3 = group.chairs[index].global_position+Vector3.UP*hud.hearth.EYES
				var player := lens.unproject_position(eye)
				var head_radius := player.distance_to(lens.unproject_position(eye+lens.global_basis.x*.42))
				var hero := Rect2(player-Vector2.ONE*head_radius,Vector2.ONE*head_radius*2)
				verify(view.encloses(hero) and not paper.intersects(hero) and not replies.intersects(hero),
						"%s seat %d %.1f %s"%[tag,index,factor,hero])
		if capture and tag in ["guest","mirror","lyra"] and factor>=1.:
			await shot(tag+("_large" if factor>1. else ""))
	get_window().content_scale_factor = 1.
	await frames(4)

# The other table opens if friends already occupy the first one. Include
# alternate pairs of empty chairs and the hand-over to Lyra's next line.
func _other_seats() -> void:
	var group = room.town.supper
	var original: PackedInt32Array = group.seats.duplicate()
	var chair: Node3D = room.occupied
	var hero: Transform3D = room.actor.global_transform
	for option in [[1,0,2,"mirror"],[1,3,0,"left"],[0,3,1,"opposite"],[5,7,4,"other"],[5,6,7,"corner"]]:
		group._arrange(PackedInt32Array([option[0],option[1]]))
		room.occupied = group.chairs[option[2]]
		room.actor.global_transform = room.occupied.global_transform
		room.actor.reset_physics_interpolation()
		await _composition(option[3])
	group._arrange(original)
	room.occupied = chair
	room.actor.global_transform = hero
	room.actor.reset_physics_interpolation()
	room.story.after.supper = "route"
	room._talk(After.TABLE)
	await _composition("lyra")
	room.story.after.supper = ""
	room._talk(After.TABLE)
	await frames(6)
