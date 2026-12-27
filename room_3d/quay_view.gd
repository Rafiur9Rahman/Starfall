extends RefCounted
## Draw a single walk from the host's latest visit and the shared clock.
## Off the quay there is no body work, path search or movement RPC.
const Store := preload("res://room_3d/quay_store.gd")
const Walk := Store.Walk
const Resident := preload("res://room_3d/resident.gd")
const Shop := preload("res://room_3d/quay_shop.gd")
const Actor := preload("res://room_3d/life_actor.gd")
const NEAR := 62.
const SHED_SILL := Walk.SHED_SILL
const TURN := 11.
const SIDE_PACE := Walk.FAIR_PACE
const PASS_PACE := 2.85 # A brisk sidestep while walking, in metres per second.
const GREETING := 4.*Store.Clock.SPEED
const DAWN := "A bag for the boat?"
const THANKS := "That’ll keep till the far pier."
const LATER := "Back to the shed, then."
var game
var data := {}
var shop := Shop.new()
var willa: Resident
var meal: Node3D
var _last_line := ""
var _crate_day := 0
var swing := 0.
var _side := 0.
var working := false
var ready := false
var posing := false
var _interior := false
var fade := Actor.Fade.new()

func build(host, root: Node3D) -> void:
	game = host
	shop.build(host,root)
	willa = Resident.new()
	willa.name = Store.Ledger.CUSTOMER
	willa.hide()
	host.add_child(willa)
	willa.uniform = Shop.TEAL
	willa.build(host.kit,"willa",Resident.ROUTE_ROLES.find(Resident.Role.MECHANIC))
	host.lodge.house._shade(willa,Vector2(1.12,1.12))
	meal = shop.parcel(willa)
	willa.carry_bag(meal,false)
	refresh(host.retail.counter("host"),false)

func refresh(state: Dictionary, sound := true) -> void:
	if sound and game.shop_id==Walk.ID and data:
		if data.sign!=state.sign or (state.order.get("stage")==Walk.WAIT and data.order.get("stage")!=Walk.WAIT):
			game.fx.play("bell",1.24,.65)
		elif state.sign and data.stock!=state.stock:
			game.fx.play("coins",1.08,.65)
	data = state
	shop.goods(state)
	_crate()
	working = state.ready!=0
	ready = working and game.world_time.elapsed_seconds()>=state.ready
	shop.drying(working,ready)
	if not state.order or state.order.stage==Walk.DUE:
		_last_line = ""
		_hide()

func _crate() -> void:
	_crate_day = game.world_time.day
	var sold: int = data.fruit if _crate_day==data.shipment else 0
	game.town.promenade.stores.supply(Store.CRATE-sold)

func _hide() -> void:
	if not posing:
		return
	swing = 0.
	_side = 0.
	posing = false
	fade.restore()
	willa.hide()
	game.town.promenade.stores.shed_door.set_door_open(0.)

func present(delta: float) -> void:
	if not data:
		return
	if _crate_day!=game.world_time.day:
		_crate()
	var inside: bool = game.shop_id==Walk.ID
	if inside and working and not ready:
		var world: float = game.world_time.elapsed_seconds()
		if world<data.ready:
			shop.steam(world/Store.Clock.SPEED)
		else:
			ready = true
			shop.drying(true,true)
			game.fx.play("bell",1.58,.53)
	if not data.order or data.order.stage==Walk.DUE:
		return
	if not inside and (not game.outside or game.actor.position.distance_squared_to(Walk.DOOR)>NEAR*NEAR):
		_hide()
		return
	_show(data.order,inside,game.world_time.elapsed_seconds(),delta)

# The street and shop use different origins. Project people within
# reach of this door into the same aisle, including the other side
# of the sill. A distant party member cannot affect the local step.
func _people() -> PackedVector3Array:
	var people := PackedVector3Array()
	if game.party and game.party.active:
		for member in game.party.play.members.values():
			_include(people,member.body)
	else:
		_include(people,game)
	return people

func _include(people: PackedVector3Array, body) -> void:
	if body.shop_id==Walk.ID:
		people.append(body.actor.position-Walk.ORIGIN)
	elif body.outside and body.actor.position.distance_squared_to(Walk.DOOR)<Walk.SWING*Walk.SWING:
		people.append(Walk.EXIT+(body.actor.position-Walk.DOOR))

func _show(order: Dictionary, inside: bool, now: float, delta: float) -> void:
	var metres := Walk.metres(order,now)
	var back: bool = order.stage==Walk.BACK
	var stopped := metres>=Walk.distance and not back
	swing = Walk.swing(metres)
	posing = true
	var shed: float = 1.-smoothstep(.48,SHED_SILL,absf(metres-SHED_SILL))
	game.town.promenade.stores.shed_door.set_door_open(shed)
	var depth := Walk.depth(metres,inside)
	if depth>=SHED_SILL or now<order.depart or (back and now>=Walk.returned(order)):
		willa.hide()
		return
	var appear := not willa.visible or inside!=_interior
	_interior = inside
	var point := Walk.seen(metres,inside)
	var amount := smoothstep(Walk.FADE_START,SHED_SILL,depth)
	if not inside:
		var radius: float = Actor.DRAW[game.town.stream.distance]
		var dist: float = game.actor.position.distance_to(point)
		if dist>=radius:
			willa.hide()
			return
		amount = maxf(amount,smoothstep(radius-Actor.FADE,radius,dist))
		amount = maxf(amount,Actor.Fade.foreground(game.town,point,dist))
	var offset := 0.
	if metres>Walk.outside_metres-Walk.SWING:
		offset = Walk.room_to_pass(metres,_people())
	var old := _side
	var pace := SIDE_PACE if stopped else PASS_PACE
	_side = offset if appear else move_toward(_side,offset,delta*pace)
	point.x += _side
	var stepped := not appear and not is_equal_approx(old,_side)
	var yaw := Walk.facing(metres,back)
	if stepped:
		var direction := point-willa.position
		yaw = atan2(direction.x,direction.z)
	elif stopped:
		yaw = -PI*.4 if point.x>Walk.ORIGIN.x else PI*.4
	willa.position = point
	willa.rotation.y = yaw if appear else lerp_angle(willa.rotation.y,yaw,minf(1.,delta*TURN))
	if appear:
		willa.reset_physics_interpolation()
		willa.show()
	var wet: bool = not inside and game.town.raining and metres>SHED_SILL+1. and swing<.05
	willa.umbrella.set_open(willa,game.kit,wet,1)
	if meal.visible!=order.paid:
		willa.carry_bag(meal,order.paid)
	fade.apply(willa,amount)
	var line := ""
	if stopped and now-Walk.arrival(order)<GREETING:
		line = DAWN
	elif back and now-order.back<GREETING and order.back>=Walk.arrival(order):
		line = THANKS if order.paid else LATER
	if line!=_last_line:
		_last_line = line
		if line and inside:
			game.hud.hearth.welcome(willa,Store.Ledger.CUSTOMER,line,GREETING/Store.Clock.SPEED)
	var speed := Walk.RAIN_PACE if order.wet else Walk.FAIR_PACE
	willa.pose(delta,0. if stopped and not stepped else speed,not line.is_empty())
