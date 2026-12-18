extends RefCounted
## The outdoor and indoor sets live far apart. One host-owned shift drives
## both appearances, their interaction points and the café seat reservation.
const Plan := preload("res://room_3d/shop_catalog.gd")
const Resident := preload("res://room_3d/resident.gd")
const Walker := preload("res://room_3d/pedestrian.gd")
const FRAME := 3
const DOOR := Plan.DOORS.loaf+Vector3.BACK*(Walker.RADIUS+.46)
const DOOR_TIME := 1.53
const COUNTER := Vector3(0,.23,-1.22)
const ROUTE_START := 0
const TEA_SEAT := 5
const SHIFT_BREAKS := [Vector2(12.1,13.5),Vector2(19.12,20.25)]
const SHOP_VIEW := 32.0
const CLEAR := .96
const TURN := 6.0
const CHAT_RANGE := 1.85
var game
var town
var block: StaticBody3D
var position := 0.0
var inside := false
var seated := false
var visiting := false
var mara := Resident.new()
var wren := Resident.new()
var cup: Node3D
var seat: Node3D
var regular_route: Array
const EARLY_MINUTES := 5
var minute_hand: Node3D
var hour_hand: Node3D

func build(room) -> void:
	game = room
	town = room.town
	var shop = room.shops
	var root: Node3D = shop.roots.loaf
	_clock(shop,root)
	root.add_child(mara)
	mara.position = Plan.POINTS.loaf.mara+COUNTER
	mara.build(room.kit,"mara")
	var step: Node3D = room.kit.group(root,"Second station",Plan.POINTS.loaf.mara+Vector3.FORWARD*absf(COUNTER.z))
	room.kit.box(step,Vector3.UP*.115,Vector3(1.54,.23,1.16),shop.Inn.OAK)
	shop.inn._block(step,Vector3(1.54,1.94,1.16))
	mara.hide()
	regular_route = town.locals.wren.path
	seat = shop.chairs.loaf[TEA_SEAT]
	seat.add_child(wren)
	wren.position.z = .065
	wren.build(room.kit,"neighbour",town.Neighbours.MARKET.find("wren"))
	wren.hide()
	cup = room.kit.group(seat,"Wren’s tea",Vector3(.23,.94,.92))
	room.tavern._mug(cup,Vector3.ZERO)
	cup.hide()

func _clock(shop, root: Node3D) -> void:
	# Wren's little deception, visible from the floor.
	var k = game.kit
	var face: Node3D = k.group(root,"Five minutes fast",Plan.WORK+Vector3(0,3.63,.09))
	k.cyl(face,Vector3.ZERO,.66,.66,.17,shop.Inn.WALNUT,24).rotation.x = PI*.5
	k.cyl(face,Vector3.BACK*.091,.57,.57,.04,shop.PAGE,24).rotation.x = PI*.5
	for tick in 12:
		var a := tick*TAU/12
		k.box(face,Vector3(sin(a)*.47,cos(a)*.47,.12),Vector3(.044,.123 if tick%3==0 else .071,.02),shop.Inn.WALNUT).rotation.z = -a
	k.ball(face,Vector3.BACK*.2,Vector3.ONE*.066,shop.FOIL,10)
	k.batch(face)
	hour_hand = k.group(face,"Hours",Vector3.BACK*.143)
	minute_hand = k.group(face,"Minutes",Vector3.BACK*.18)
	k.box(hour_hand,Vector3.UP*.15,Vector3(.071,.33,.023),shop.NIGHT)
	k.box(minute_hand,Vector3.UP*.21,Vector3(.043,.45,.023),shop.ROSE)

func available(who: String) -> bool:
	match who:
		"mara": return inside
		"wren": return seated
	return true

func _seat_taken() -> bool:
	if game.occupied==seat:
		return true
	if town.party_active:
		for m in game.party.play.members.values():
			if m.body.occupied==seat:
				return true
	return false

func _street_busy(p: Vector3, distance: float) -> bool:
	if not town.party_active:
		return town.visible and town.player.position.distance_to(p)<distance
	for visitor in town.visitors:
		if visitor.position.distance_to(p)<distance:
			return true
	return false

func _baker(alpha: float, indoor: bool, dt: float) -> void:
	var actor: Resident = town.speakers.mara
	var going_in := alpha>position
	position = alpha
	inside = indoor
	var walking := position>0 and not inside
	actor.position = town.MARA.lerp(DOOR,position)
	actor.visible = not inside
	mara.visible = inside
	if walking:
		var heading: Vector3 = town.MARA.direction_to(DOOR)
		var yaw := atan2(heading.x,heading.z)+(0.0 if going_in else PI)
		actor.rotation.y = lerp_angle(actor.rotation.y,yaw,1.0-exp(-TURN*dt))
		actor.pose(dt,town.MARA.distance_to(DOOR)/DOOR_TIME,false)
	town.signs.mara.position = actor.position+Vector3.UP*town.signs.mara.position.y
	# Never squeeze a player between a returning baker and the façade.
	if position>0:
		block.collision_layer = 0
	elif not block.collision_layer and not _street_busy(town.MARA,CLEAR):
		block.collision_layer = town.STREET

func _sit(value: bool) -> void:
	if seated==value:
		return
	seated = value
	var walker: Walker = town.locals.wren
	seat.set_meta(&"reserved",value)
	seat.set_meta(&"resident","wren" if value else "")
	wren.visible = value
	cup.visible = value
	walker.npc.visible = not value
	walker.npc.collision_layer = 0 if value else town.STREET
	walker.npc.velocity = Vector3.ZERO
	walker.npc.reset_physics_interpolation()

func _visit() -> void:
	if town.engaged("wren"):
		return
	var due := false
	for span in SHIFT_BREAKS:
		if town.schedule.hour>=span.x and town.schedule.hour<span.y:
			due = true
	var walker: Walker = town.locals.wren
	if seated:
		if due or _street_busy(DOOR,CLEAR):
			return
		walker.npc.position = DOOR
		walker.path = [DOOR,regular_route[ROUTE_START]]
		walker.index = 1
		walker.pause = 0
		_sit(false)
		visiting = false
		return
	var seen := _street_busy(walker.npc.position,SHOP_VIEW) or _street_busy(DOOR,SHOP_VIEW)
	if not visiting and walker.path!=regular_route:
		if walker.index==0:
			walker.path = regular_route
			walker.index = 1
		return
	if visiting or due:
		walker.pause = minf(walker.pause,Walker.STOP_SECONDS)
		if not seen or (visiting and walker.index==0):
			if _seat_taken():
				if visiting:
					walker.path = [DOOR,regular_route[ROUTE_START]]
					walker.index = 1
					visiting = false
				return
			walker.npc.position = DOOR
			_sit(true)
		elif not visiting and walker.npc.position.distance_to(regular_route[ROUTE_START])<Walker.ARRIVAL and not _seat_taken():
			walker.path = [regular_route[ROUTE_START],DOOR]
			walker.index = 1
			walker.pause = 0
			visiting = true

func advance(delta: float) -> void:
	if not game:
		return
	if not town.engaged("mara"):
		var phase := 1.0 if town.raining else 0.0
		if _street_busy(town.MARA,SHOP_VIEW):
			phase = move_toward(position,phase,delta/DOOR_TIME)
		_baker(phase,phase>=1.0,delta)
	_visit()

func present(delta: float, who: String) -> void:
	var time: float = town.schedule.hour+EARLY_MINUTES/60.0
	hour_hand.rotation.z = -time*TAU/12
	minute_hand.rotation.z = -time*TAU
	if inside:
		var to: Vector3 = game.actor.position-mara.global_position
		mara.rotation.y = lerp_angle(mara.rotation.y,atan2(to.x,to.z),1.0-exp(-TURN*delta))
		mara.pose(delta,0,who=="mara")
	if seated:
		wren.cafe_pose(delta,who=="wren")

func pack() -> PackedFloat32Array:
	return PackedFloat32Array([position,float(inside),float(seated)])

func follow(data: PackedFloat32Array, base: int, dt: float) -> void:
	if game:
		_baker(data[base],data[base+1]>0.5,dt)
		_sit(data[base+2]>0.5)
