extends RefCounted
## The outdoor and indoor sets live far apart. One host-owned shift drives
## both appearances, their interaction points and the café seat reservation.
const Plan := preload("res://room_3d/shop_catalog.gd")
const Resident := preload("res://room_3d/resident.gd")
const Walker := preload("res://room_3d/pedestrian.gd")
const FRAME := 3
const DOOR := Plan.DOORS.loaf+Vector3.BACK*(Walker.RADIUS+.46)
# Keep the centre of the landing clear for someone exiting the shop.
const STAFF_DOOR := Plan.DOORS.loaf+Vector3(.665,0,.702)
const DOOR_TIME := 1.53
const STAFF_TIME := 1.18
const AT_DOOR := 1.0
const AT_COUNTER := 2.0
const WORKDAY := Vector2(5.84,21.15)
const BEHIND_CURTAIN := Vector3(0,0,-1.91)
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
	block.set_meta(&"mobile",true)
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

func _watching() -> bool:
	if not town.party_active:
		return game.shop_id=="loaf"
	for m in game.party.play.members.values():
		if m.body.shop_id=="loaf":
			return true
	return false

func _beside_path(at: Vector3, here: Vector3) -> bool:
	if _street_busy(at,CLEAR):
		if not town.party_active:
			return town.player.position.distance_to(at)<town.player.position.distance_to(here) or here==STAFF_DOOR
		for person in town.visitors:
			if person.position.distance_to(at)<CLEAR and (person.position.distance_to(at)<person.position.distance_to(here) or here==STAFF_DOOR):
				return true
	for w in town.walkers:
		if w.npc.collision_layer and w.npc.position.distance_to(at)<CLEAR and (w.npc.position.distance_to(at)<w.npc.position.distance_to(here) or here==STAFF_DOOR):
			return true
	return false

# One number covers the walk to the bakery and the walk out of its
# staff passage. The two appearances never stand in both rooms at once.
func _next(delta: float) -> float:
	var dry: bool = not town.raining and town.schedule.hour>=WORKDAY.x and town.schedule.hour<WORKDAY.y
	var goal := 0.0 if dry else AT_COUNTER
	if position==goal:
		return goal
	var phase := position
	if dry and phase>AT_DOOR:
		phase = move_toward(phase,AT_DOOR,delta/STAFF_TIME) if _watching() else AT_DOOR
		if phase>AT_DOOR:
			return phase
	if dry or phase<AT_DOOR:
		var path_end := 0.0 if dry else AT_DOOR
		var proposal := move_toward(phase,path_end,delta/DOOR_TIME) if _street_busy(town.MARA,SHOP_VIEW) else path_end
		if _beside_path(town.MARA.lerp(STAFF_DOOR,proposal),town.MARA.lerp(STAFF_DOOR,phase)):
			return phase
		phase = proposal
		if dry or phase<AT_DOOR:
			return phase
	return move_toward(phase,AT_COUNTER,delta/STAFF_TIME) if _watching() else AT_COUNTER

func _baker(alpha: float, indoor: bool, dt: float) -> void:
	var actor: Resident = town.speakers.mara
	var going_in := alpha>position
	var moving := alpha!=position
	position = alpha
	inside = indoor
	actor.position = town.MARA.lerp(STAFF_DOOR,minf(position,AT_DOOR))
	actor.visible = position<AT_DOOR
	mara.visible = position>AT_DOOR
	if actor.visible and position>0:
		var heading: Vector3 = town.MARA.direction_to(STAFF_DOOR)
		var yaw := atan2(heading.x,heading.z)+(0.0 if going_in else PI)
		if moving:
			actor.rotation.y = lerp_angle(actor.rotation.y,yaw,1.0-exp(-TURN*dt))
		actor.pose(dt,town.MARA.distance_to(STAFF_DOOR)/DOOR_TIME if moving else 0.0,false)
	elif mara.visible:
		mara.position = Plan.POINTS.loaf.mara+COUNTER+BEHIND_CURTAIN*(AT_COUNTER-position)
		if not inside:
			mara.rotation.y = lerp_angle(mara.rotation.y,0.0 if going_in else PI,1.0-exp(-TURN*dt))
			mara.pose(dt,BEHIND_CURTAIN.length()/STAFF_TIME,false)
	town.signs.mara.position = actor.position+Vector3.UP*town.signs.mara.position.y
	block.collision_layer = town.STREET if actor.visible else 0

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

func tea_time() -> bool:
	for span in SHIFT_BREAKS:
		if town.schedule.hour>=span.x and town.schedule.hour<span.y:
			return true
	return false

func _visit() -> void:
	if town.engaged("wren") or town.homes.owns("wren"):
		return
	var due := tea_time()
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
		var phase := _next(delta)
		_baker(phase,phase==AT_COUNTER,delta)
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
