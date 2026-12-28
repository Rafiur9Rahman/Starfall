extends SceneTree
## Exercise the previous release's actual save writer and the new pack's
## loader. Use test_desktop.py or test_source_upgrade.py in a disposable profile.
const SOLO := "user://migration-solo.json"
const HOSTED := "user://migration-hosted.json"
const CLOCK := {day=11,seconds=65101.75,seed=457}
const GUESTS := 4
const BASE_COIN := 17
const PREVIOUS := ["0.11.1","0.12.0","0.13.0","0.14.0","0.15.0","0.15.1","0.16.0","0.16.1","0.17.0","0.18.0","0.19.0","0.19.1","0.20.0","0.21.0","0.22.0","0.23.0","0.23.1"]

func _since(version: String) -> bool:
	var release: String = ProjectSettings.get_setting("application/config/version")
	return PREVIOUS.has(version) and PREVIOUS.find(release)>=PREVIOUS.find(version)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var target := OS.get_environment("STARFALL_MIGRATION_PROFILE")
	if target.is_empty() or OS.get_user_data_dir().replace("\\","/").simplify_path().to_lower()!=target.replace("\\","/").simplify_path().to_lower():
		push_error("The saved games check needs an isolated profile")
		quit(1)
		return
	var pack = load("res://room_3d/market_story.gd")
	var coop = load("res://room_3d/party_save.gd")
	var solo = pack.new()
	var group = coop.new()
	group.path = HOSTED
	if group.load_game()!=OK:
		push_error("Hosted save failed to load. "+group.warning)
		quit(1)
		return
	var making := "--seed" in OS.get_cmdline_user_args()
	if making:
		if ProjectSettings.get_setting("application/config/version") not in PREVIOUS or FileAccess.file_exists(SOLO) or FileAccess.file_exists(HOSTED):
			push_error("Use a fresh profile and the previous pack to create the fixture")
			quit(1)
			return
		_prepare(solo,0)
		if _since("0.23.1"):
			solo.arrival = {assisted=false,welcomed=true}
		var homes: bool = _since("0.21.0")
		if homes:
			solo.saved_homes = _cottage(solo,"host")
		var shop
		var sky
		if _since("0.22.0"):
			sky = load("res://room_3d/world_time.gd").new()
			sky.restore(CLOCK)
			solo.saved_wares = _counter(solo,"host",sky).snapshot()
		var wayfarers:bool = _since("0.14.0")
		if wayfarers:
			solo.outside = true
			solo.street_point = [42,-432,.52]
		group.world = CLOCK.duplicate()
		group.shared = solo.snapshot()
		var highroads:bool = _since("0.16.1")
		if _since("0.17.0"):
			# Ask the old game's own residents to run the day's timetable.
			var scene = load("res://room_3d/room.tscn").instantiate()
			root.add_child(scene)
			scene.world_time.restore(CLOCK)
			scene.living.start({})
			solo.saved_living = scene.living.snapshot()
			group.living = solo.saved_living.duplicate(true)
			scene.queue_free()
		if _since("0.16.0"):
			var old = load("res://room_3d/wild_pack.gd")
			var count:int = old.Sites.COUNT if highroads else 2
			for place in count:
				var herd = old.new(place,CLOCK.seed,500.)
				herd.members[0].drop = Vector2(44,-201) if place==0 else Vector2(37,-282)
				if highroads:
					herd.members[0].drop = (Vector2(-26,-201) if place%2==0 else Vector2(106,-282))+old.Sites.OFFSET[place]
				herd.hit(herd.members[2],0,herd.members[2].point,150,510.)
				if place==0 and _since("0.19.0"):
					for j in 2:
						herd.hit(herd.members[j],0,herd.members[j].point,150,511.+j)
				solo.saved_habitats.append(herd.snapshot(520.))
			group.habitats = solo.saved_habitats.duplicate(true)
		if _since("0.20.0"):
			# Ask the old writer to save a real clear and a partly solved
			# second gallery. Rebuilding from defeat counts would lose both.
			var shaft = load("res://room_3d/deep_log.gd").new()
			shaft.open(0,solo.saved_habitats[0].toll,520.)
			for foe in shaft.Map.FOES:
				shaft.hit(0,foe,shaft.health(0)[foe])
				if foe!=shaft.Map.GUARD:
					shaft.ring(0,foe)
			var second:int = shaft.Map.COUNT
			shaft.hit(second,0,shaft.health(second)[0])
			shaft.ring(second,0)
			solo.saved_depths = shaft.snapshot()
			group.depths = shaft.snapshot()
		for i in GUESTS:
			var visitor = pack.new()
			_prepare(visitor,i)
			var id := "host" if i==0 else str(i).sha256_text()
			var loc := [i,0,1]
			if wayfarers and i<3:
				visitor.outside = true
				loc = [[43,18,-451],[46,5,-201],[37,5,-282]][i]
			if highroads and i<3:
				loc = [[42,6,-432],[-780,0,72],[606,1.25,474]][i]
			if homes and i==1:
				group.homes = _cottage(visitor,id)
			if sky and i==1:
				shop = _counter(visitor,id,sky)
			if sky and i==2:
				if not shop.act(id,visitor,"buy","nuts",sky):
					push_error("Could not seed the second guest's purchase")
				group.wares = shop.snapshot()
			group.players[id] = {story=visitor.snapshot(),position=loc,yaw=.4,cooldowns={"apple":275}}
	else:
		var result: String = solo.restore(SOLO)
		if not result.is_empty() or solo.save_locked or solo.recovered or not group.warning.is_empty() or group.players.size()!=GUESTS:
			push_error("Missing or damaged migration fixture. "+result+group.warning)
			quit(1)
			return
	if solo.save(SOLO)!=OK or group.save_game()!=OK:
		push_error("Could not checkpoint the saved games. "+group.warning)
		quit(1)
		return
	print("MIGRATION ", "seed" if making else "read"," OK ",ProjectSettings.get_setting("application/config/version"))
	quit()

# Preserve a live shift with fruit drying, goods for sale and, on the
# shared save, both sides of a sale and a key lent to the host.
func _counter(story, key: String, sky):
	var shop = load("res://room_3d/quay_store.gd").new()
	story.bag["nuts"] = 2
	if not shop.act(key,story,"claim","",sky) or not shop.act(key,story,"slice","",sky) or (
			not shop.act(key,story,"stock","nuts",sky) or not shop.act(key,story,"stock","nuts",sky) or
			(key!="host" and not shop.act(key,story,"grant","host",sky)) or
			not shop.act(key,story,"manual","",sky)):
		push_error("Could not seed Quay Stores")
	return shop

# Make both a solo home and a guest's home with a key lent to the host.
# Use the earlier writer to pay, move a chair and put an item into custody.
func _cottage(story, key: String) -> Dictionary:
	var book = load("res://room_3d/cottage_book.gd").new()
	var id := "primrose"
	story.coins += book.RENT
	story.bag["print"] = 1
	if not book.claim(key,id,story,CLOCK.day,false) or not book.display(key,story,"print") or (
			book.arrange(key,id,"rush",[-9,5,2],[],[])!="" or
			(key!="host" and not book.invite(key,id,"host",book.HELP))):
		push_error("Could not seed a furnished cottage")
	return book.records

func _prepare(story, index: int) -> void:
	# Keep a 6A consignment in flight with exactly one carrier. Other
	# members know the sender but cannot complete or collect the job.
	if _since("0.18.0"):
		var order = story.order
		order.member = true
		order.tin.post(CLOCK.day)
		order.tin.sign_up(order.member,"Riley")
		order.tin.collect()
		if index!=0:
			order.tin.role = order.Tin.Role.NONE
	if _since("0.19.0"):
		story.order.book.admitted = CLOCK.day
		story.order.book.counter.held = {"horn":1}
		story.order.book.counter.issued = CLOCK.day
		story.order.book.counter.office = "Suncrest"
	if _since("0.20.0") and index<2:
		story.finds.earn(load("res://room_3d/deep_survey.gd").new(CLOCK.seed,0))
	story.coins = BASE_COIN+index if index!=GUESTS-1 else 0
	if _since("0.14.0"):
		story.flour.choose("edge" if index%2==0 else "middle")
		story.flour.choose(story.Flour.TAKE)
		if index%2==1:
			story.flour.stage = story.Flour.Stage.PAID
	if _since("0.13.0"):
		story.horse = ["Honey","Ink","Lark","Bramble"][index]
		story.box_slots = 20
	story.room_id = index
	story.room_key = story.KeyState.CARRIED
	story.chest = {"lavender":4+index,"journal":1}
	story.bag = {"apple":2+index,"pin":1}
	story.equipped = "pin"
	story.evening.origin = "adventurer" if index%2==0 else "citizen"
	story.evening.beacon = true
	story.evening.watch = story.evening.Stage.PAID
	if _since("0.23.1"):
		story.appetite_clock = .375
		story.checkout_day = CLOCK.day-1
	story.saved_time = CLOCK.duplicate()
