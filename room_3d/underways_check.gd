extends "res://room_3d/branch_check.gd"
const Bulletin := preload("res://room_3d/deep_bulletin.gd")
const Map := Bulletin.Map
const Book := Bulletin.Book
const Sites := Map.Sites
const PREVIOUS := JOY_BUTTON_LEFT_SHOULDER
const Terrain := preload("res://room_3d/kingdom.gd")
const HOST_SEED := 18

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(12)
	room._travel(true,false)
	var d = room.depths
	room.world_time.weather_seed = HOST_SEED
	d.restore({})
	await _reports_check()
	await _finds()
	await _supper_check()
	await _waypoints()
	await _early_return()
	await finish_audio_check()
	print("UNDERWAYS failures: ",errors)
	get_tree().quit(int(errors>0))

func _reports_check() -> void:
	var b = room.depths.book
	verify(R.CITIES==Map.BRANCH,"a shaft per branch")
	for city in R.CITIES:
		var reports := Bulletin.rows(room,city)
		verify(reports.size()==10 and reports.front().section==city and reports.front().price=="0 / 3 fallen","local first at "+city)
	var lines := {}
	for i in Map.COUNT:
		lines[Bulletin.rows(room,Map.BRANCH[i]).front().body] = true
	verify(lines.size()==Map.COUNT,"a distinct clue for each entrance")
	for i in 2:
		var wing := "west" if i==0 else "east"
		var state := {bells=0,hp=[9,9,20]}
		state.hp[i] = 0
		verify(Bulletin._orders(state).contains(wing+" bell"),"unlit bell before the other fight")
		state.bells = 1<<(1-i)
		verify(Bulletin._orders(state).contains(wing+" bell"),"last unlit bell")
		state.hp[i] = 9
		verify(Bulletin._orders(state).contains(wing+" sentry"),"last living sentry")
	verify(Bulletin._orders({bells=0,hp=[0,0,20]}).contains("Both sentries"),"two bells left")
	verify(Bulletin._orders({bells=3,hp=[0,0,20]}).contains("open gate"),"directions to the keeper")
	await _walk_to_branch("Mossbell")
	await _pad(PREVIOUS)
	var desk = room.hud.papers.desk
	verify(desk.tab==4 and desk.offer().pin=="Fern Hollow","LB to local public bulletin")
	await _picture("closed")
	var hero = room.story
	var g = room.training.field.wildlife
	for site in Map.COUNT:
		g.groups[site].toll = Map.TOLL
		room.depths.fall(site,Map.TOLL,room.depths.clock())
	room.depths.flush()
	verify(desk.offer().pin==Map.TITLES[2] and desk.offer().price=="Floor 1","open desk gets live news")
	await _picture("open")
	await _pad(JOY_BUTTON_X)
	verify(not desk.active and room.atlas.routes.label==Map.TITLES[2],"X marks the entrance outdoors")
	room.atlas.routes.clear()
	# One genuine vault share, then sold at a different office.
	var m := Map.new(HOST_SEED,0)
	for i in Map.FOES:
		b.hit(0,i,999)
		b.ring(0,i)
	hero.finds.earn(m)
	verify(hero.finds.cleared==1 and not hero.order.member,"first clear without a card")
	await _walk_to_branch("Cinderstep")
	await _pad(PREVIOUS)
	var r:Dictionary = desk.offer()
	await _picture("collect")
	verify(r.key=="vault" and r.action!="","personal collection comes first")
	var before:int = hero.coins
	hero.bag.apple = 1
	verify(not hero.order.book.act(room,hero,"Cinderstep",r.action),"stale inventory refused")
	hero.bag.erase("apple")
	await _pad(PAD_A)
	verify(not hero.finds.held and hero.bag.get(m.reward,0)==1 and hero.coins==before,"collection does not require dues")
	verify(not hero.order.book.act(room,hero,"Cinderstep",r.action),"old slip cannot collect twice")
	var disk := Story.new()
	disk.restore(temp_path)
	verify(not disk.save_locked and not disk.recovered and disk.finds.cleared==1 and disk.bag.get(m.reward)==1 and not disk.order.member,"unregistered recovery survives the real save")

func _finds() -> void:
	var s = room.story
	var desk = room.hud.papers.desk
	await _walk_to_branch("Tideglass")
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.order.member,"registration after a free claim")
	for item in Map.FINDS:
		s.bag[item] = 1
		var before:int = s.coins
		await _walk_to_branch("Mossbell")
		await _pad(SHOULDER)
		await _pad(SHOULDER)
		if not await _pick(item):
			return
		if item=="glowcap":
			await _picture("prices")
		var action:String = desk.offer().action
		verify(not action.is_empty(),item+" available in Monster desk")
		await _pad(PAD_A)
		if desk.active and desk.pending:
			await _pad(PAD_A)
		verify(not s.bag.has(item) and s.coins==before+R.Goods.ITEMS[item].sell,"listed price once for "+item)
		verify(not s.order.book.act(room,s,"Mossbell",action),"cannot reuse "+item+" sale")
	verify(G.valid(s.order.book.snapshot(),true),"valid ledger with new materials")
	var disk := Story.new()
	disk.restore(temp_path)
	verify(disk.coins==s.coins and not disk.recovered,"paid sale preserved")

func _supper_check() -> void:
	var d = room.depths
	var s = room.story
	var b:Book = d.book
	var before:int = s.coins
	var day:int = room.world_time.day
	b.step(b.due,{})
	var j := b.outfit
	var city:String = Map.BRANCH[j.site]
	verify(city=="Mossbell" and j.crew==0,"captain selects an open office")
	room.world_time.seconds = (j.start+1)*room.world_time.SPEED
	await _walk_to_branch(city)
	await _pad(PREVIOUS)
	if not await _pick("outfits"):
		return
	var desk = room.hud.papers.desk
	verify(desk.offer().body.contains(Book.CAPTAINS[j.crew]),"crew name and departure in journal")
	await _picture("crew")
	await _pad(PAD_B)
	room.world_time.seconds = (j.start+Book.SALE+1)*room.world_time.SPEED
	await frames(5)
	verify(b.sales==1 and b.meal(city,day) and not b.meal("Suncrest",day),"sale benefits one office today")
	verify(before==s.coins,"proceeds stay with the crew")
	s.satiety = 41
	await _walk_to_branch(city)
	if not await _pick("supper"):
		return
	var slip:String = desk.offer().action
	var satiety:int = s.satiety
	await _picture("supper")
	await _pad(PAD_A)
	var fed:int = satiety+R.RATION*s.Meals.POINT
	verify(s.satiety==fed and s.order.book.eaten.get(city)==day,"a full bowl through shared meal rules")
	verify(not s.order.book.act(room,s,city,slip) and s.satiety==fed,"no second serving on the same day")

func _waypoints() -> void:
	room.atlas._catalogue()
	var d = room.depths
	var data:Dictionary = d.packet()
	for i in Map.COUNT:
		var p := Map.mouth(i)
		var label:String = Map.TITLES[i]
		var start := Town.Layout.base(Town.Posts.STEP if i==1 else R.stand(Map.BRANCH[i])+R.STEP if i>1 else Vector2(room.guild.STREET.x,room.guild.STREET.z))
		room.actor.position = start
		room.actor.velocity = Vector3.ZERO
		room.actor.reset_physics_interpolation()
		room.orbit.yaw = 0. if i<2 else PI
		room.orbit._frame(1.)
		await frames(14)
		var sign = room.deep_view.notice
		verify(sign.site==i and sign.title.text==label and sign.line.text.begins_with("F"),"live Guild lantern for "+label)
		if capture:
			for step in 120:
				if room.town.stream.settled():
					break
				await frames(1)
			await _picture("near"+str(i))
			room.actor.position += (Vector3.BACK if i<2 else Vector3.FORWARD)*3.45
			room.actor.reset_physics_interpolation()
			room.orbit._frame(1.)
			await frames(14)
			await _picture("board"+str(i))
			room.actor.position = start
			room.actor.reset_physics_interpolation()
		var post := Bulletin._news(room,i)
		verify(room.atlas.places.get(label)==p and Desk.pin(room,post),"Atlas and pin agree "+label)
		var point:Vector2 = room.atlas.routes.goal
		room.atlas.routes.clear()
		verify(p.distance_to(point)<=Map.REACH and not Sites.RANGE[i].has_point(point),"pin reaches entrance "+label+" "+str(point))
		room.actor.position = Terrain.ground(p)
		room.actor.reset_physics_interpolation()
		room.orbit.yaw = 0. if i%2==0 else PI*.5
		room.orbit._frame(1.)
		await frames(12)
		verify(room.deep_view.notice.site==Map.NONE,"street board streams out at "+label)
		verify(room._free(room.actor.position) and d.prompt(room,room.story).contains(label),"walkable at "+label)
		var clear := true
		for slot in 4:
			var arrival := Terrain.ground(Map.landing(i,slot))
			clear = clear and room._free(arrival) and not Sites.within(i,arrival) and Sites.zone(arrival)==i
		verify(clear and not room._free(Terrain.ground(Map.arch(i))),"four usable returns and a solid threshold "+label)
		if capture:
			await _picture("gate"+str(i))
		d._repeat.clear()
		await _pad(PAD_A)
		var address := Map.id(i,d.book.shafts[i].floor)
		verify(d.local()==address and d.active.has(address),"enter "+label)
		if d.local()!=address:
			continue
		var view = room.deep_view
		for tick in view.Step.READY+2:
			if view.ready():
				break
			await frames(1)
		verify(view.ready() and view.poses.size()==Map.FOES,"completed the lift at "+label)
		var m:Map = view.floor_view.map
		var marks:Array = view.deck.get_meta("displays",[])
		var clearance := marks.size()>=8
		for mark:Vector2 in marks:
			clearance = clearance and not m.passable(mark)
		verify(clearance,"displays beyond the rail at "+label)
		print("UNDERWAYS art ",label," meshes ",view.deck.get_child_count()," stone_us ",view.deck.get_meta("stones_us")," build_us ",view.root.get_meta("build_us")," peak_us ",view.root.get_meta("peak_us"))
		if capture:
			room.actor.position = Map.world(address,Vector2(-2.,25.))
			room.actor.reset_physics_interpolation()
			room.orbit.yaw = PI*.5
			room.orbit.pitch = deg_to_rad(11.)
			room.orbit._frame(1.)
			await frames(9)
			await _picture("work"+str(i))
			room.orbit.pitch = deg_to_rad(room.STREET_PITCH)
		room.actor.position = Map.world(address,Map.HOME+Vector2.UP*1.55)
		room.actor.reset_physics_interpolation()
		await frames(4)
		d._repeat.clear()
		await _pad(PAD_A)
		verify(d.local()<0 and d.active.is_empty() and Sites.zone(room.actor.position)==i and room._free(room.actor.position),"safe exit "+label)
	verify(data.log.shafts==d.book.shafts,"visits alone never grow a shaft")

func _early_return() -> void:
	var d = room.depths
	var view = room.deep_view
	var prior := Settings.reduced_motion
	for reduced in [true,false]:
		Settings.reduced_motion = reduced
		verify(d.resume(room,Map.spawn(0,0),0),"lift into an explored level")
		await frames(3)
		verify(view.key==0 and not view.ready() and room.hud.fade.visible,"partial build under cover")
		var first:Node3D = view.root
		verify(d.resume(room,Map.spawn(1,0),0),"change of floor during assembly")
		await frames(view.Step.READY+3)
		verify(not is_instance_valid(first) and d.active.size()==1 and view.ready() and view.key==1 and view.poses.size()==Map.FOES,"only the latest landing remains")
		if reduced:
			verify(not room.hud.fade.visible,"reduced motion skips lift animation")
		room.actor.position = Map.world(1,Map.HOME+Vector2.UP*1.55)
		room.actor.reset_physics_interpolation()
		await frames(3)
		d._repeat.clear()
		await _pad(PAD_A)
		await frames(18)
		verify(d.local()<0 and not view.ready() and d.active.is_empty() and not room.hud.fade.visible and room.town.visible,"town restored without a stale screen cover")
	Settings.reduced_motion = prior
