extends "res://room_3d/town_check.gd"
## This is a real conversation camera and a real Control hierarchy.
## Check the paper, name and response targets at all supported UI scales.
func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	# Survey the full shift while the outdoor speakers are on their rounds.
	room.world_time.seconds = 17*room.world_time.HOUR_SECONDS
	room.refresh_weather()
	room.town.schedule.update(0,null,false)
	room.town.homes.settle()
	await frames(12)
	if "--portraits" in OS.get_cmdline_user_args():
		await _portraits()
		room.queue_free()
		await frames(SETTLE_TICKS)
		print("PORTRAITS failures: ",errors)
		get_tree().quit(int(errors>0))
		return
	room.lodge.place(room,room.story,room.lodge.Inn.DESK+Vector3.BACK*1.42)
	room.lodge.show_page("desk")
	await _inspect("innkeeper")
	room._travel(true,false)
	room.actor.position = Town.MARA+Vector3.BACK*1.61
	await frames(12)
	room._talk("mara")
	await _inspect("mara")
	for id in ["loaf","quill","florist","guild","starling"]:
		var shop: String = id if id in room.Shops.IDS else ""
		room.guild.place(room,room.story,true,Vector3.INF,id=="starling",shop)
		await frames(25)
		if "--capture" in OS.get_cmdline_user_args():
			await shot("hello_"+id)
		if shop:
			room.actor.position = room.Shops.ORIGINS[id]+room.Shops.DESK+Vector3.BACK*1.48
			room._talk({"loaf":"nia","quill":"scribe","florist":"iris"}[id])
		elif id=="guild":
			room.actor.position = room.guild.ORIGIN+room.guild.DESK+Vector3.BACK*1.48
			room.guild.show_page("registrar")
		else:
			room.actor.position = room.tavern.ORIGIN+room.tavern.POINTS.bar+Vector3.BACK*1.5
			room._talk("bar")
		await _inspect(id)
		room.guild.place(room,room.story,false,Vector3.INF,id=="starling",shop)
		await frames(3)
	if not "--capture" in OS.get_cmdline_user_args():
		_survey()
		await _portraits()
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("HEARTH failures: ",errors)
	get_tree().quit(int(errors>0))

func _inspect(label: String) -> void:
	var hud = room.hud
	for scale_factor in [1.0,1.5,.8]:
		get_window().content_scale_factor = scale_factor
		await frames(9)
		var view := get_viewport().get_visible_rect()
		var paper: Rect2 = hud.hearth.bubble.get_global_rect()
		var replies: Rect2 = hud.panel.get_global_rect()
		var price: Rect2 = hud.wallet.get_global_rect()
		var note := "%s x%.1f %s %s"%[label,scale_factor,paper,replies]
		_two_shot(note)
		verify(hud.hearth.bubble.is_visible_in_tree() and view.encloses(paper) and view.encloses(replies),"full dialogue on screen "+note)
		verify(not paper.intersects(replies) and not paper.intersects(price) and not price.intersects(replies),"Coin clear "+note)
		verify(paper.encloses(hud.speech.get_global_rect()) and view.encloses(hud.nameplate.get_global_rect()),"text visible "+note)
		if "--capture" in OS.get_cmdline_user_args() and (scale_factor==1.0 or (scale_factor==1.5 and label in ["innkeeper","mara"])):
			await shot(label+("_large" if scale_factor>1 else ""))
	get_window().content_scale_factor = 1.0
	await pad_button(JOY_BUTTON_B,true)
	await pad_button(JOY_BUTTON_B,false)
	await frames(4)
	verify(not hud.panel.visible and not hud.hearth.bubble.visible and hud.top.visible,"B closes "+label)

# Probe each real walking stop from the approaches that can fit a player.
# Talking changes the shot without changing the player's orbit.
func _survey() -> void:
	const DIRECTIONS := 24
	const FACE := 1.14
	const RADII := [.93,1.32,1.66,2.03]
	const MIN_COVERAGE := 4500
	const INSIDE_TEA := Vector3(61,0,91.84)
	const OUTSIDE_TEA := Vector3(61,0,90.18)
	var town = room.town
	room.set_physics_process(false)
	room.orbit.set_process(false)
	var lens: Camera3D = room.orbit.lens
	var space := lens.get_world_3d().direct_space_state
	var total := 0
	var obscured := 0
	var boxed := 0
	var missed := 0
	var first := {}
	var lens_query := PhysicsPointQueryParameters3D.new()
	lens_query.collision_mask = town.sight.SHELL
	var juno: Node3D = town.locals.juno.npc
	var old := juno.position
	juno.position = OUTSIDE_TEA
	verify(town.neighbour_at(INSIDE_TEA)!="juno","closed café wall separates the two travellers")
	juno.position = old
	var zoom: float = room.orbit.desired_distance
	var yaw: float = room.orbit.yaw
	var actors: Array = town.locals.keys()+["mara","toma","sorrel","fen"]
	for who in actors:
		var mark: Vector3 = town.marker(who)
		var stops := [mark]
		if who in town.locals:
			for stop in town.locals[who].path:
				if not stops.has(stop):
					stops.append(stop)
		for at: Vector3 in stops:
			if who in town.locals:
				town.locals[who].npc.position = at
			for radius: float in RADII:
				for i in DIRECTIONS:
					var pos := at+Vector3.BACK.rotated(Vector3.UP,TAU*i/DIRECTIONS)*radius
					if not room._free(pos):
						continue
					if who in town.locals and town.neighbour_at(pos)!=who:
						continue
					if who not in town.locals and town.nearest_at(pos)!=who:
						continue
					room.actor.position = pos
					room.orbit.conversation(who)
					total += 1
					var aim: Vector3 = at.lerp(pos,room.orbit.TALK_CENTRE)+Vector3.UP*room.orbit.TALK_HEIGHT
					if (aim-lens.position).normalized().dot(-lens.basis.z)<.99999:
						missed += 1
					var occluded := false
					for subject in [pos,at]:
						var end: Vector3 = subject+Vector3.UP*FACE
						var ray := PhysicsRayQueryParameters3D.create(end,lens.global_position,town.sight.SHELL)
						if not space.intersect_ray(ray).is_empty():
							occluded = true
					if occluded:
						obscured += 1
						if not who in first:
							first[who] = [at,i,lens.position,radius]
					lens_query.position = lens.global_position
					if not space.intersect_point(lens_query,1).is_empty():
						boxed += 1
		if who in town.locals:
			town.locals[who].npc.position = mark
	verify(total>=MIN_COVERAGE,"surveyed %d conversation approaches"%total)
	verify(obscured==0,"both faces clear, %d blocked %s"%[obscured,first])
	verify(boxed==0,"no conversation inside a wall")
	verify(missed==0,"%d missed two-shots"%missed)
	verify(room.orbit.desired_distance==zoom and room.orbit.yaw==yaw,"preserve the walking camera")
	room.orbit.set_process(true)
	room.set_physics_process(true)

# Composition checks with optional captures of a lamp, the fountain, waterfront,
# orchard and museum. Place people first and use the actual talk flow.
func _portraits() -> void:
	const STREAM_FRAMES := 82
	var wait_for_approach := STREAM_FRAMES if "--portraits" in OS.get_cmdline_user_args() else SETTLE_TICKS
	const SHOTS := [
		["pella",Vector3(18,0,1.3),Vector3.BACK*1.32],
		["zella",Vector3(-10,0,73.35),Vector3.BACK*1.23],
		["bram",Vector3(-104,0,-4.6),Vector3.RIGHT*1.66],
		["juno",Vector3(62.95,0,89.65),Vector3.RIGHT*1.32],
		["lyra",Vector3(2.45,0,-51.2),Vector3.FORWARD*1.32],
		["edie",Vector3(-12.7,0,18.5),Vector3(.66,0,1.143)]
	]
	if not room.outside:
		room._travel(true,false)
	set_shift(17.)
	await frames(30)
	for setup in SHOTS:
		var who: String = setup[0]
		var person: Node3D = room.town.locals[who].npc
		person.position = setup[1]
		person.reset_physics_interpolation()
		room.actor.position = person.position+setup[2]
		room.actor.reset_physics_interpolation()
		room._talk(who)
		await frames(wait_for_approach)
		var hud = room.hud
		verify(hud.hearth.bubble.visible and hud.panel.visible,"conversation with "+who)
		for scale_factor in [1.,1.5,.8]:
			get_window().content_scale_factor = scale_factor
			await frames(6)
			_two_shot("%s x%.1f"%[who,scale_factor])
			var lens: Camera3D = room.orbit.lens
			var eyes: Vector2 = lens.unproject_position(person.global_position+Vector3.UP*hud.hearth.EYES)
			var radius: float = eyes.distance_to(lens.unproject_position(person.global_position+Vector3.UP*hud.hearth.EYES+lens.global_basis.x*.335))
			var card: Rect2 = hud.hearth.bubble.get_global_rect()
			var face := Rect2(eyes-Vector2.ONE*radius,Vector2.ONE*radius*2)
			var replies: Rect2 = hud.panel.get_global_rect()
			verify(not card.intersects(face) and not replies.intersects(face),"%s face clear at %.1f"%[who,scale_factor])
			verify(not card.intersects(replies) and get_viewport().get_visible_rect().encloses(card),"%s layout %.1f"%[who,scale_factor])
			verify(not card.intersects(hud.wallet.get_global_rect()) and get_viewport().get_visible_rect().encloses(replies),
					"%s Coin and replies %.1f"%[who,scale_factor])
			if "--portraits" in OS.get_cmdline_user_args() and scale_factor>=1.:
				await shot(("pair_" if scale_factor==1 else "compact_")+who)
		get_window().content_scale_factor = 1.0
		await pad_button(JOY_BUTTON_B,true)
		await pad_button(JOY_BUTTON_B,false)
		await frames(5)

func _two_shot(note:String) -> void:
	var hud = room.hud
	var speaker:Node3D = hud.hearth._speaker(room)
	var lens:Camera3D = room.orbit.lens
	var tab:Rect2 = hud.hearth.bubble._badge.get_global_rect()
	var paper:Rect2 = hud.hearth.bubble.get_global_rect()
	var replies:Rect2 = hud.panel.get_global_rect()
	var view := get_viewport().get_visible_rect()
	var shown:Rect2 = tab.merge(paper)
	var directions:Rect2 = hud.top.get_global_rect()
	var wallet:Rect2 = hud.wallet.get_global_rect()
	verify(view.encloses(shown) and view.encloses(directions) and hud.top.is_visible_in_tree() and (
			hud.wallet.is_visible_in_tree() and not directions.intersects(shown)
			and not replies.intersects(directions) and not wallet.intersects(shown)
			and not replies.intersects(wallet) and not shown.intersects(replies)),"both corners, name tab and replies "+note)
	verify(is_instance_valid(speaker) and speaker.is_visible_in_tree() and hud.hearth.bubble._side!=hud.hearth.bubble.FILL,
			"points to a visible actor "+note)
	for actor:Node3D in [speaker,room.actor]:
		if not actor:
			continue
		var middle:Vector3 = actor.global_position+Vector3.UP*hud.hearth.EYES
		var centre := lens.unproject_position(middle)
		var radius := centre.distance_to(lens.unproject_position(middle+lens.global_basis.x*.335))
		var face := Rect2(centre-Vector2.ONE*radius,Vector2.ONE*radius*2)
		var ok := not shown.intersects(face) and not replies.intersects(face)
		if not ok:
			print("Overlap ",note," face ",face," paper ",shown," choices ",replies)
		verify(ok,("player" if actor==room.actor else "speaker")+" clear of card and name "+note)
