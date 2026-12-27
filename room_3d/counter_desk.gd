extends RefCounted
## One-use choice slips. Solo uses exactly the host's decision path.
## Clients see labels and an opaque ticket, never a friend key or an action
## to replay with a different address, price or item.
const Sheet := preload("res://room_3d/counter_sheet.gd")
const BACK := -1
const EXIT := -2
var game
var panel := Sheet.new()
var pending := {}
var sequence := 0

func build(room) -> void:
	game = room
	room.add_child(panel)
	panel.build(room)

func networked() -> bool:
	return game.party and game.party.active

func authority() -> bool:
	return not networked() or game.party.hosting

func players() -> Array:
	return game.party.play.members.keys() if networked() else [0]

func customer(n: int) -> Dictionary:
	if not networked():
		return {n=0,key="host",body=game,story=game.story}
	var member = game.party.play.members[n]
	return {n=n,key=game.party.progress.identity(n),body=member.body,story=member.story}

func request(token: int, index: int, cell := Vector3i.ZERO) -> void:
	if authority():
		choose(0,token,index,cell)
	else:
		game.party.counter_choice.rpc_id(game.party.SERVER,token,index,cell)

func inspect() -> void:
	if authority():
		start(0)
	else:
		game.party.inspect_counter.rpc_id(game.party.SERVER)

func _source(user: Dictionary) -> Dictionary:
	var body = user.body
	if body.occupied or body.rest_left>0 or body.passage.crossing or body.portal.opening or body.ride.mounted:
		return {}
	if networked() and (game.party.play.members[user.n].speaker or game.party.trades.busy(user.n)):
		return {}
	var id: String = game.public_entrance(body) if body.outside else body.shop_id
	if id in game.Shops.Row.IDS:
		return {id=id,provider=game.housing}
	if not body.outside and id==game.Shops.Stores.ID and game.retail.at_counter(body):
		return {id=id,provider=game.retail}
	return {}

func start(n: int) -> void:
	if pending.has(n):
		return
	var user := customer(n)
	var source := _source(user)
	if source.is_empty():
		return
	user.id = source.id
	user.body.actor.velocity = Vector3.ZERO
	source.provider.act(user,"root","",Vector3i.ZERO)

func offer(user: Dictionary, page: Dictionary, options: Array, back := "") -> void:
	var n: int = user.n
	var source := _source(user)
	if source.is_empty() or source.id!=user.id:
		finish(n)
		return
	sequence += 1
	page.ticket = sequence
	page.rows = []
	var choices := []
	for choice in options:
		var enabled: bool = choice.size()<3 or choice[2]
		page.rows.append([choice[0],enabled])
		choices.append(choice[1] if enabled else "")
	pending[n] = {token=sequence,id=user.id,choices=choices,back=back,street=user.body.outside,
		wallet=user.story.coins,day=game.world_time.day,revision=source.provider.revision(user.id)}
	send(n,page)

func choose(n: int, token: int, index: int, cell: Vector3i) -> void:
	if not pending.has(n) or pending[n].token!=token:
		return
	var slip: Dictionary = pending[n]
	pending.erase(n)
	if index==EXIT or (index==BACK and not slip.back):
		finish(n)
		return
	var user := customer(n)
	var source := _source(user)
	if source.is_empty() or source.id!=slip.id or slip.street!=user.body.outside:
		finish(n,"Come back to the counter")
		return
	if source.provider.revision(slip.id)!=slip.revision or slip.wallet!=user.story.coins or slip.day!=game.world_time.day:
		finish(n,"Things changed. Check the new terms first.")
		return
	var action: String = slip.back if index==BACK else ""
	if index>=0 and index<slip.choices.size():
		action = slip.choices[index]
	if not action:
		finish(n)
		return
	user.id = slip.id
	source.provider.act(user,action.get_slice(" ",0),action.get_slice(" ",1),cell)

func send(n: int, page: Dictionary) -> void:
	if networked() and n!=game.party.slot:
		game.party.send_counter(n,page)
	else:
		receive(page)

# A reply can arrive after the player opened the map or another menu.
# Keep that menu's focus. Release the host slip as well as the local UI.
func receive(page: Dictionary) -> void:
	if page.has("ticket") and (game.atlas.visible or game.hud.panel.visible or game.bag.is_open()
			or (game.party and game.party.menu.is_open())):
		request(page.ticket,EXIT)
		return
	panel.present(page)

func finish(n: int, message := "") -> void:
	pending.erase(n)
	send(n,{notice=message})

func persist(n: int) -> void:
	# Wallet and world record share one checkpoint even if the buyer
	# disconnects before the next steering frame.
	if networked():
		game.party.send_market(n,"")
		game.party.progress.save(game.party)
	else:
		game._refresh()
		game._save()
