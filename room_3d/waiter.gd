extends RefCounted
## One server per kitchen. A route is walked in both directions, including
## when a guest changes their mind halfway through. The server can leave
## the plate and go on to other guests before the last bite.
const SetPiece := preload("res://room_3d/dining_set.gd")
const Meals := preload("res://room_3d/meal_plan.gd")
enum Phase { HOME, GREET, ASK, RETURN, PREPARE, BRING, THANK }
enum Field { X,Z,YAW,SPEED,PHASE,CHAIR,COUNT }
enum Place { DISH, FRACTION, QUOTE, COUNT }
# These integers cross in a float32 pose. Wrap before any loss of precision.
const MAX_QUOTE := (1<<24)-1
const WALK := 2.53
const TURN := 7.8
const LOOK := 2.8
const SMOOTH := 19.0
const PAUSE := 3.5
const PREP := 1.55
const HANDOVER := 1.4
const NO_SEAT := -1
const CAFE_AISLE := 1.58
const CAFE_ENDFACE := 1.64
const INN_UPPER := -3.61
const INN_LOWER := 1.39
const INN_EAST := 2.82
# Leave the only safe exit beside each chair free during handover.
const INN_REACH := .95
const TEA_AISLE := 3.52
const TEA_CROSS := -2.06
const TEA_CENTER := 1.81
const TEA_HANDOFF := 1.25
const Tearoom := preload("res://room_3d/tearoom.gd")

var set_piece := SetPiece.new()
var chairs: Array
var state := Phase.HOME
var visits := {}
var focus: Node3D
var trail := PackedVector3Array()
var step := 0
var pause := 0.0
var site := ""
var to_deliver := ""
var speed := 0.0
var next_place := Vector3.ZERO
var turn_to := 0.0
var codes := PackedInt32Array()
var fractions := PackedFloat32Array()
var quotes := PackedInt32Array()
var _serial := RandomNumberGenerator.new().randi_range(0,MAX_QUOTE)
var _ready := false
var arrivals := 0

func build(game, which: String) -> void:
	site = which
	set_piece.build(game,site)
	chairs = set_piece.settings.keys()
	codes.resize(chairs.size())
	fractions.resize(chairs.size())
	quotes.resize(chairs.size())
	next_place = set_piece.home

func route(chair: Node3D) -> PackedVector3Array:
	if site in Meals.Branch.KITCHENS:
		if not chair.has_meta(&"tray_route"):
			chair.set_meta(&"tray_route",set_piece.lane.cut_corners(chair.get_meta(&"aisle")))
		return chair.get_meta(&"tray_route")
	var pos := set_piece.root.to_local(chair.global_position)
	var path := PackedVector3Array([set_piece.home])
	if site==Meals.TEA:
		var side := signf(pos.x)
		path.append(Vector3(side*TEA_AISLE,0,set_piece.home.z))
		path.append(Vector3(side*TEA_AISLE,0,TEA_CROSS))
		if pos.z>Tearoom.TABLE_Z+1:
			path.append(Vector3(side*TEA_CENTER,0,TEA_CROSS))
			path.append(Vector3(side*TEA_CENTER,0,pos.z))
			path.append(pos-Vector3.RIGHT*side*TEA_HANDOFF)
		elif pos.z<Tearoom.TABLE_Z-1:
			path.append(pos-Vector3.RIGHT*side*TEA_HANDOFF)
		else:
			path.append(Vector3(pos.x,0,TEA_CROSS))
			path.append(pos-Vector3.BACK*TEA_HANDOFF)
	elif site==Meals.CAFE:
		# Two rows, with room to pass behind each diner and beside the aisle.
		var side := signf(pos.x)
		path.append(Vector3(side*CAFE_AISLE,0,-2.61))
		path.append(Vector3(side*CAFE_AISLE,0,pos.z-CAFE_ENDFACE))
		path.append(Vector3(pos.x+sin(chair.rotation.y)*.84,0,pos.z-CAFE_ENDFACE))
	else:
		path.append(Vector3(-1.66,0,INN_UPPER))
		if pos.z<-1:
			path.append(Vector3(pos.x+sin(chair.rotation.y)*INN_REACH,0,INN_UPPER))
		else:
			path.append(Vector3(INN_EAST,0,INN_UPPER))
			path.append(Vector3(INN_EAST,0,INN_LOWER))
			path.append(Vector3(pos.x+sin(chair.rotation.y)*INN_REACH,0,INN_LOWER))
	return path

func _send(to: Node3D, phase: Phase) -> void:
	focus = to
	state = phase
	set_piece.lane.reset()
	trail = route(to)
	step = 1
	if phase==Phase.BRING:
		to_deliver = visits[to].order

func _return() -> void:
	state = Phase.RETURN
	# Cancelling either side of a sidestep has to retrace that bend.
	# The line back to the last aisle mark can cut into the furniture.
	var turns := set_piece.lane.turns
	if not turns.is_empty():
		trail = trail.slice(0,step)
		trail.append_array(turns)
		step = trail.size()
	set_piece.lane.reset()
	to_deliver = ""
	focus = null
	# Retrace only the part of the aisle already reached.
	step = clampi(step-1,0,trail.size()-1)

func _walk(delta: float) -> bool:
	var actor := set_piece.staff
	var from := actor.position
	var left := WALK*delta
	set_piece.lane.watch(delta)
	var direction := -1 if state==Phase.RETURN else 1
	while left>0 and step>=0 and step<trail.size():
		var distance := actor.position.distance_to(trail[step])
		actor.position = set_piece.lane.toward(actor.position,trail[step],left)
		if not actor.position.is_equal_approx(trail[step]):
			break
		set_piece.lane.turns.clear()
		left -= distance
		step += direction
	var move := actor.position-from
	if move.length_squared()>.00001:
		actor.rotation.y = rotate_toward(actor.rotation.y,atan2(move.x,move.z),TURN*delta)
	speed = move.length()/delta
	return step<0 or step>=trail.size()

func _look(delta: float) -> void:
	var heading := PI if state==Phase.PREPARE else 0.0
	if site in Meals.Branch.KITCHENS:
		heading += Meals.Branch.angle(site,"Bar")
	if focus and state in [Phase.ASK,Phase.THANK]:
		var gap := set_piece.root.to_local(focus.global_position)-set_piece.staff.position
		heading = atan2(gap.x,gap.z)
	set_piece.staff.rotation.y = rotate_toward(set_piece.staff.rotation.y,heading,TURN*delta)

func on_round() -> bool:
	if state!=Phase.HOME:
		return true
	for visit in visits.values():
		if visit.order or not visit.greeted:
			return true
	return false

func _choose(greetings:bool) -> void:
	# Take the oldest kitchen ticket first. Seating order decides greetings.
	var first: Node3D
	var number := 2147483647
	for chair in visits:
		var visit: Dictionary = visits[chair]
		if visit.order and visit.ticket<number:
			first = chair
			number = visit.ticket
	if first:
		focus = first
		pause = PREP
		state = Phase.PREPARE
		return
	if not greetings:
		return
	for chair in visits:
		if not visits[chair].greeted and not visits[chair].served:
			_send(chair,Phase.GREET)
			return

func packet_size() -> int:
	return Field.COUNT+chairs.size()*Place.COUNT

func _offer(index: int) -> void:
	_serial = _serial%MAX_QUOTE+1
	quotes[index] = _serial

func join(chair: Node3D, body) -> void:
	if chair in visits and visits[chair].body==body:
		return
	if chair in visits:
		forget(chair)
	visits[chair] = {body=body,order="",greeted=false,served="",elapsed=0.,ticket=0,reserved_day=0}
	_offer(chairs.find(chair))

func queue(body, story, dish: String, clock=null) -> bool:
	var chair: Node3D = body.occupied
	if not chair or chair not in visits or visits[chair].body!=body:
		return false
	if not Meals.can_order(story,site,dish,clock) or visits[chair].order or visits[chair].served:
		return false
	arrivals += 1
	visits[chair].order = dish
	visits[chair].reserved_day = clock.day if dish=="bread" or site in Meals.Branch.KITCHENS else 0
	visits[chair].ticket = arrivals
	var index := chairs.find(chair)
	quotes[index] = 0
	_set_code(index,-Meals.IDS.find(dish))
	if focus==chair and state in [Phase.ASK,Phase.GREET]:
		_return()
	return true

func _set_code(index: int, code: int) -> void:
	if code!=codes[index]:
		codes[index] = code
		fractions[index] = 0.
		set_piece.show_plate(chairs[index],Meals.IDS[maxi(code,0)])

func forget(chair: Node3D) -> void:
	if chair==focus:
		if state==Phase.PREPARE:
			focus = null
			state = Phase.HOME
		else:
			_return()
	if chair in visits:
		visits.erase(chair)
	var index := chairs.find(chair)
	quotes[index] = 0
	_set_code(index,0)

func _eat(chair: Node3D, delta: float, service) -> void:
	var visit: Dictionary = visits[chair]
	var index := chairs.find(chair)
	visit.elapsed = minf(Meals.EAT_SECONDS,visit.elapsed+delta)
	fractions[index] = visit.elapsed/Meals.EAT_SECONDS
	if not is_equal_approx(visit.elapsed,Meals.EAT_SECONDS):
		set_piece.portion(chair,visit.served,fractions[index])
		return
	# Only the host (or solo) reaches this edge. Failed validation also
	# clears the plate and offers a new ticket without billing the diner.
	service.deliver(visit.body,site,visit.served)
	visit.served = ""
	visit.elapsed = 0.
	_set_code(index,0)
	_offer(index)

func advance(delta: float, service) -> void:
	for chair in visits.keys():
		var body = visits[chair].body
		if not is_instance_valid(body) or service.seat(body)!=chair:
			forget(chair)
		elif visits[chair].served:
			_eat(chair,delta,service)
	if site==Meals.TEA and not service.room.town.juno_inside:
		return
	# Finish placed orders after closing. New arrivals at night can
	# rest at a table while the server stays near the night hatch.
	var greetings := site not in Meals.Branch.KITCHENS or not Meals.packed(service.room.world_time)
	if not greetings and state in [Phase.GREET,Phase.ASK]:
		_return()
	speed = 0.0
	pause = maxf(0,pause-delta)
	match state:
		Phase.HOME:
			_look(delta)
			_choose(greetings)
		Phase.PREPARE:
			_look(delta)
			if not pause:
				_send(focus,Phase.BRING)
		Phase.GREET:
			if _walk(delta):
				visits[focus].greeted = true
				state = Phase.ASK
				pause = PAUSE
				service.greet(self)
		Phase.ASK,Phase.THANK:
			_look(delta)
			if not pause:
				_return()
		Phase.BRING:
			if _walk(delta):
				var visit: Dictionary = visits[focus]
				visit.served = visit.order
				_set_code(chairs.find(focus),Meals.IDS.find(visit.served))
				visit.greeted = true
				visit.order = ""
				to_deliver = ""
				state = Phase.THANK
				pause = HANDOVER
		Phase.RETURN:
			if _walk(delta):
				state = Phase.HOME
	# A partial last stride can leave a small non-zero blend at home.
	# Let the pose reach rest before switching off the animation.
	if set_piece.furnished and set_piece.root.is_visible_in_tree() and (state!=Phase.HOME or set_piece.tray.visible or set_piece.staff._walk>0.):
		set_piece.pose(delta,speed,state in [Phase.ASK,Phase.THANK],to_deliver)

func pack() -> PackedFloat32Array:
	var actor := set_piece.staff
	var data := PackedFloat32Array([actor.position.x,actor.position.z,actor.rotation.y,speed,state,chairs.find(focus)])
	for i in chairs.size():
		data.append(codes[i])
		data.append(fractions[i])
		data.append(quotes[i])
	return data

# A guest receives this kitchen only while inside. Never animate a
# journey across the room from an old snapshot, even when a visit was
# very short. The first current frame supplies the pose and any plates.
func begin_view() -> void:
	_ready = false
	focus = null
	to_deliver = ""
	state = Phase.HOME
	quotes.fill(0)
	for i in chairs.size():
		_set_code(i,0)
	set_piece.staff.hide()
	set_piece.tray.hide()

func receive(data: PackedFloat32Array, start: int, service) -> void:
	var previous := state
	var current := focus
	next_place = Vector3(data[start+Field.X],0,data[start+Field.Z])
	turn_to = data[start+Field.YAW]
	speed = data[start+Field.SPEED]
	state = int(data[start+Field.PHASE]) as Phase
	var number := int(data[start+Field.CHAIR])
	focus = chairs[number] if number>=0 and number<chairs.size() else null
	for i in chairs.size():
		var offset := start+Field.COUNT+i*Place.COUNT
		_set_code(i,int(data[offset+Place.DISH]))
		fractions[i] = data[offset+Place.FRACTION]
		quotes[i] = int(data[offset+Place.QUOTE])
		if codes[i]>0:
			set_piece.portion(chairs[i],Meals.IDS[codes[i]],fractions[i])
	to_deliver = Meals.IDS[absi(codes[number])] if state==Phase.BRING and focus else ""
	if state==Phase.ASK and (state!=previous or current!=focus):
		service.greet(self)
	if not _ready:
		set_piece.staff.position = next_place
		set_piece.staff.rotation.y = turn_to
		if site in Meals.Branch.KITCHENS:
			set_piece.staff.reset_physics_interpolation()
			set_piece.staff.show()
		_ready = true

func follow(delta: float) -> void:
	if not _ready:
		return
	var actor := set_piece.staff
	var t := 1.0-exp(-SMOOTH*delta)
	actor.position = actor.position.lerp(next_place,t)
	actor.rotation.y = lerp_angle(actor.rotation.y,turn_to,t)
	if set_piece.furnished and set_piece.root.is_visible_in_tree():
		set_piece.pose(delta,speed,state in [Phase.ASK,Phase.THANK],to_deliver)
