extends RefCounted
## The shared clock, stable titles and actual body at the latch decide
## access. Render visibility, a buddy's open door and party slots do not.
const Book := preload("res://room_3d/cottage_book.gd")
const Plan := Book.Plan
const Money := Book.Money
const Goods := Book.Goods
const Shops := preload("res://room_3d/shop_catalog.gd")
const Cards := preload("res://room_3d/cottage_cards.gd")
const ROLE := ["Private","Visitor","Helper","Owner"]
const DRESS := "Cottage   ·   Arrange & manage"
const ENDED := "Lease ended   ·   Your furnishings and keepsake are packed safely"
const BED_REACH := 2.25
var book := Book.new()
var view := preload("res://room_3d/cottage_view.gd").new()
var game
var desk
var revisions := {}

func build(room) -> void:
	game = room
	desk = room.desk

func restore(data: Dictionary) -> void:
	book.restore(data)
	book.expire(game.world_time.elapsed_seconds())
	revisions.clear()
	view.refresh(book.view("host",true))

func revision(id: String) -> int:
	return revisions.get(id,0)

func _publish(id: String) -> void:
	revisions[id] = revision(id)+1
	_refresh()

func _refresh() -> void:
	view.refresh(book.view("host",true))
	if desk.networked():
		game.party.send_homes()

func advance() -> void:
	if not desk.authority() or game.world_time.elapsed_seconds()<book.next_checkout:
		return
	# Several households can check out together. Never rotate a good
	# backup for an intermediate world with some families still inside.
	var ended := book.expire(game.world_time.elapsed_seconds())
	for id in ended:
		_protect(id,ENDED)
		revisions[id] = revision(id)+1
	if not ended.is_empty():
		_refresh()
		desk.persist(0)

func _protect(id: String, notice: String, actor := -1) -> void:
	for n in desk.players():
		var user: Dictionary = desk.customer(n)
		var body = user.body
		if book.access(user.key,id):
			continue
		var inside: bool = body.shop_id==id
		var opening: bool = body.outside and body.portal.opening and body.portal.id==id
		if not inside and not opening:
			continue
		if desk.networked():
			game.party.trades.end_visit(n)
			var m = game.party.play.members[n]
			m.direction = Vector2.ZERO
			m.interact = false
		body.occupied = null
		body.sitting = false
		body.sit_amount = 0.
		body.rest_left = 0.
		game.lodge.pose(body)
		game.guild.place(body,user.story,false,Vector3.INF,false,id)
		if n!=actor:
			desk.finish(n,notice)

func resume(body, story, key: String, saved: Vector3, pub: bool, id: String) -> void:
	var admitted := id not in Plan.IDS or book.access(key,id)>Book.PRIVATE
	# A packed or rearranged home may no longer contain a safe old point.
	if id in Plan.IDS and admitted and saved.is_finite():
		var local: Vector3 = saved-Shops.ORIGINS[id]
		var at := Vector2(local.x,local.z)
		var layout: Dictionary = book.records[book.tenants[id]].layout
		# Other key holders may have closed a passage behind a saved
		# visitor. Use the same reachability test as a live placement.
		if Plan.obstruction(layout,[at]):
			saved = Vector3.INF
	game.guild.place(body,story,admitted,saved,pub,id)

func people(id: String) -> Array:
	var result := []
	for n in desk.players():
		var body = game.party.play.members[n].body if desk.networked() else game
		if body.shop_id!=id:
			continue
		# Remote snapshots include the seat and sleep pose, not the host’s
		# standing point or approach. Never treat the seated model itself
		# as a person standing inside a chair. Only the host commits an edit.
		if not desk.authority() and (body.occupied or body.rest_left>0):
			continue
		var pos: Vector3 = game.lodge.checkpoint(body)-Shops.ORIGINS[id]
		result.append(Vector2(pos.x,pos.z))
		if body.occupied and body.sit_amount<1.0:
			# A helper may drop a piece while a friend is still taking
			# a step. Keep the path clear between its corners as well.
			for i in range(1,body.approach.size()):
				var start: Vector3 = body.approach[i-1]-Shops.ORIGINS[id]
				var end: Vector3 = body.approach[i]-Shops.ORIGINS[id]
				var steps := maxi(1,ceili(start.distance_to(end)/(Plan.STEP*.5)))
				for j in steps:
					var at := start.lerp(end,float(j)/steps)
					result.append(Vector2(at.x,at.z))
	return result

func seats(id: String) -> Array:
	var result := []
	for n in desk.players():
		var body = game.party.play.members[n].body if desk.networked() else game
		if body.shop_id==id and body.occupied:
			result.append(body.occupied.get_meta(&"cottage_seat",""))
	return result

func at_bed(body) -> bool:
	return body.actor.position.distance_to(Shops.ORIGINS[body.shop_id]+Plan.BED)<BED_REACH

func prompt(body) -> String:
	var id: String = body.shop_id
	if body.rest_left>0:
		return "Wake up   ·   Resting for %d s"%ceili(body.rest_left)
	var role: int = view.lots.get(id,{}).get("role",Book.PRIVATE)
	if at_bed(body) and role==Book.OWNER:
		return "Rest in your bed"
	if body.nearest_chair():
		return ""
	return DRESS if role>=Book.HELP else "Cottage book   ·   Visiting"

func door(id: String) -> String:
	if not view.lots.has(id):
		return Shops.NAMES[id]+"   ·   Rent or buy"
	if view.lots[id].role:
		return "Enter "+Shops.NAMES[id]+"   ·   "+("X" if game.hints.using_pad else "F")+"   Plaque"
	return Shops.NAMES[id]+"   ·   Private"

func guide() -> Array:
	var id: String = game.shop_id
	var key := "X" if game.hints.using_pad else "F"
	var text := key+"   Cottage book    ·    A / E by the bed to rest"
	if view.lots.get(id,{}).get("role",0)<Book.OWNER:
		text = key+"   Cottage book    ·    A / E by a chair to sit"
	if game.occupied:
		text = "A / E   Stand up    ·    Then "+key+" for the cottage book"
	return [Shops.NAMES[id],text,Shops.ORIGINS[id]+Plan.EXIT]

func use(n: int, body, story, entry: String) -> bool:
	if entry:
		if not body.outside or not entry in Plan.IDS:
			return false
		if book.access(desk.customer(n).key,entry):
			return false # Continue through the usual latch and walking code.
		desk.start(n)
		return true
	if body.shop_id not in Plan.IDS:
		return false
	var user: Dictionary = desk.customer(n)
	var role := book.access(user.key,body.shop_id)
	if body.rest_left>0:
		game.lodge.wake(body)
		_note(n,"Back on your feet")
	elif role==Book.OWNER and at_bed(body):
		body.rest_origin = body.actor.position
		body.rest_left = game.Lodging.SLEEP_SECONDS
		body.actor.velocity = Vector3.ZERO
		body.actor.position = Shops.ORIGINS[body.shop_id]+Plan.PILLOW
		body.actor.rotation.y = 0.
		body.actor.reset_physics_interpolation()
		game.lodge.pose(body)
		_note(n,"Resting   ·   Wake whenever you like")
	elif body.nearest_chair():
		return false
	else:
		desk.start(n)
	return true

func _note(n: int, line: String) -> void:
	if desk.networked():
		game.party.cue(n,"notice",line)
	else:
		game.hud.notify(line)

func _reject(n: int) -> void:
	desk.finish(n,"No change   ·   Check your key, balance or Item Box")

func act(user: Dictionary, action: String, arg: String, cell: Vector3i) -> void:
	# All actions originate in a single-use host slip. Check authority again
	# in the book and validate the floor against the current visitors.
	var id: String = user.id
	var n: int = user.n
	var key: String = user.key
	var role := book.access(key,id)
	if not user.body.outside and not role:
		_reject(n)
		return
	if action in Cards.PAGES:
		Cards.new().show(self,user,action,arg)
		return
	var changed := false
	var message := ""
	var next := "root"
	match action:
		"pay":
			changed = book.claim(key,id,user.story,game.world_time.day,arg=="buy")
			message = "Your own front door   ·   A / E to open, then walk through" if user.body.outside else "The cottage is yours   ·   No more rent"
		"pack":
			if role==Book.OWNER and book.records[key].until:
				book.pack(id)
				changed = true
				_protect(id,ENDED,n)
				message = ENDED
		"take","hang":
			changed = book.display(key,user.story,arg)
			message = "Returned to your Item Box" if not arg else "Set on your mantel"
		"order":
			changed = book.purchase(key,id,user.story,arg)
			next = "pieces"
			message = Plan.PIECES[arg].name+" delivered to storage"
		"place","store","undo":
			var item := "undo" if action=="undo" else arg
			var point := [cell.x,cell.y,cell.z] if action=="place" else []
			var issue := book.arrange(key,id,item,point,people(id),seats(id))
			if issue:
				Cards.new().show(self,user,"pieces","",issue)
				return
			message = "Last change undone" if action=="undo" else Plan.PIECES[arg].name+(" stored" if action=="store" else " placed")
			changed = true
			next = "pieces"
		"help","visit","revoke","lock":
			var level := Book.HELP if action=="help" else Book.VISIT if action=="visit" else Book.PRIVATE
			var friend := "" if action=="lock" else arg
			if friend and (not desk.networked() or not game.party.progress.present(friend)):
				desk.finish(n,"Your friend left before you handed over the key")
				return
			changed = book.invite(key,id,friend,level)
			if changed:
				_protect(id,"Your visit has ended   ·   Back on the quay")
				message = "Keys updated   ·   "+ROLE[level]
				next = "friends"
	if not changed:
		_reject(n)
		return
	_publish(id)
	desk.persist(n)
	if user.body.outside or action=="pack":
		desk.finish(n,message)
	else:
		Cards.new().show(self,user,next,"",message)
