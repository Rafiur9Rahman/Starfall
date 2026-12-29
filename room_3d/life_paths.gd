extends RefCounted
## Journeys share the player's survey. Build each short door walk once and
## keep only a route name and a distance clock in a checkpoint.
const Plan := preload("res://room_3d/life_plan.gd")
const Layout := preload("res://room_3d/town_layout.gd")
const Road := Layout.Suncrest
const K := Layout.Region
const Homes := preload("res://room_3d/home_time.gd")
const Clock := preload("res://room_3d/route_clock.gd")
const GRADE_SAMPLE := 4.
const INK := Vector2(29,-2.45)
const BRIDGE := Vector2(36,-87)
const STILE := Road.STILE
const LETTERS := Vector2(42.05,-973.24)
const MAIL_ROAD := "link/10"
const BANK := "link/bank"
const BELLS := "fenn/bells"
const FERN := "fenn/fern"
const CHIME := Vector2(-481,-48)
const COACH := "coach"
const DRAW_ASIDE := Vector2(-1.85,0.)
# Passengers use the right-hand mounting step. The left-hand step
# leaves the road free when Paz and Rue alight at the same instant.
# Leave the centre and both passing lanes clear even while parked.
# Blend the extra offset out over the deck, before the first bend.
const LAY_BY := Vector2(-2.11,0.)
const COACH_BOX := BRIDGE+LAY_BY
const DRIVER_STEP := BRIDGE+Vector2.LEFT*3.38
const TURN_BEHIND := Vector2.DOWN*4.44
# Door of the north-facing cottage by the bend in the guild road.
const DRIVER_HOME := Vector2(52.,-56.12)
const DRIVER_LUNCH := Vector2(44.,-965.2)
const WALK := "walk"
const APPROACH := "approach"
const VISIT := "visit"
const NORTH := 10
const STAR := "Starfall"
const SUN := "Suncrest"
const LINKS := K.ENDPOINTS+[[STAR,SUN]]
const TOWNS := [STAR,SUN,"Mossbell","Cinderstep","Cairnwatch","Crownmere","Tideglass","Driftlight"]
const CAPITAL_GATES := [K.WEST,K.EAST,K.PORT]
const HILL_GATES := [Road.WEST_EXIT,Road.EAST_EXIT]
const TOWN_INSET := 2.
const REVERSE := "/back"
const MAT := 25.6
const DOORSTEP := Vector2(30,MAT)
const GUEST_ROOMS := {SUN:Vector2(32,-977),STAR:Vector2(-8,-5.)}
var paths := {}
var surveys := {}
var lengths := {}
var _answers := {}
var _links := {}
var searches := 0

func build(atlas) -> void:
	var door: Vector3 = Homes.ROOMS.rue[0]
	_local(atlas,"rue/walk",Vector2(door.x,door.z),INK)
	_local(atlas,"rue/approach",INK,BRIDGE)
	for bank in [false,true]:
		var fork := Road.BANK_LANE if bank else Road.CART_LANE
		_add(BANK if bank else MAIL_ROAD,[BRIDGE]+Road.APPROACH+fork.slice(1)+Road.CLIMB.slice(1,-1))
	_add("rue/visit",[STILE,Road.COURT,LETTERS])
	var coach := []
	for p:Vector2 in [BRIDGE]+Road.APPROACH+Road.CART_LANE.slice(1)+Road.CLIMB.slice(1,-1):
		coach.append(p+(LAY_BY if p==BRIDGE or p==Road.MOUTH else DRAW_ASIDE))
	_add(COACH,coach)
	_add("step",[STILE,STILE+DRAW_ASIDE])
	_add("alight",[COACH_BOX,BRIDGE])
	_local(atlas,"rue/lodging",STILE,GUEST_ROOMS[SUN])
	_add("paz/climb",[DRIVER_STEP,COACH_BOX])
	_add("paz/walk",_bends(atlas,DRIVER_HOME,BRIDGE+TURN_BEHIND)+[DRIVER_STEP+TURN_BEHIND,DRIVER_STEP])
	_local(atlas,"paz/visit",STILE,DRIVER_LUNCH)
	_local(atlas,"paz/lodging",STILE,GUEST_ROOMS[SUN])
	_network(atlas)
	_streets(atlas)
	var trail:Array = K.Sites.PATHS[Plan.HOLLOW]
	var way:Array = K.HIGHWAYS[0].slice(K.HIGHWAYS[0].find(trail.front()))
	way.reverse()
	_add(BELLS,way)
	_add(FERN,trail+[CHIME])

func _streets(atlas) -> void:
	for id:String in Plan.JOBS:
		var spec:Dictionary = Plan.JOBS[id]
		if not spec.has("home"):
			continue
		var key := id+"/"
		var centre := hub(spec.from)
		var end := hub(spec.to)
		if spec.from in [SUN,STAR]:
			_local(atlas,key+WALK,spec.home,spec.work)
			_local(atlas,key+APPROACH,spec.work,centre)
		else:
			var x:float = spec.home
			var work:Vector2 = centre+spec.work
			_add(key+WALK,[centre+Vector2(x,-MAT),centre+Vector2(x,-K.INNER),centre-Vector2.DOWN*K.INNER,
					centre+Vector2(0,spec.work.y),work])
			_add(key+APPROACH,[work,centre+Vector2(0,spec.work.y),centre])
		if spec.to in [SUN,STAR]:
			_local(atlas,key+VISIT,end,spec.call)
			_local(atlas,key+"lodging",end,GUEST_ROOMS[spec.to])
		else:
			_add(key+VISIT,[end,end+Vector2(0,spec.call.y),end+spec.call])
			_add(key+"lodging",[end,end+Vector2.DOWN*K.INNER,end+Vector2(DOORSTEP.x,K.INNER),end+DOORSTEP])

# A traveller steps off at the same place the next leg begins. Include the
# gate walks in distance and time, including the crossing of the capital.
func _network(atlas) -> void:
	var drives := {}
	for i in CAPITAL_GATES.size():
		var gate:Vector2 = CAPITAL_GATES[i]
		drives[gate] = _bends(atlas,BRIDGE,gate+K.INWARDS[i]*TOWN_INSET)
	var hill := Road.CLIMB.slice(Road.CLIMB.find(Road.CROSSROADS),-1)
	hill.reverse()
	for gate in HILL_GATES:
		drives[gate] = hill
	for i in K.HIGHWAYS.size():
		var line:Array = K.HIGHWAYS[i].duplicate()
		var end:Vector2 = line.back()
		if drives.has(line.front()):
			line = drives[line.front()]+line
		if drives.has(end):
			var tail:Array = drives[end].duplicate()
			tail.reverse()
			line += tail
		_add(link(i),line)
	for city in TOWNS:
		_links[city] = []
	for i in LINKS.size():
		for city in LINKS[i]:
			_links[city].append(i)

static func link(i:int, back:=false) -> String:
	return "link/"+str(i)+(REVERSE if back else "")

static func hub(city:String) -> Vector2:
	if city==STAR:
		return BRIDGE
	return STILE if city==SUN else K.PLACES[city]

static func road_index(id:String) -> int:
	if id.begins_with(BANK) or id.begins_with(COACH):
		return NORTH
	return int(id.get_slice("/",1))

static func destination(id:String) -> String:
	return LINKS[road_index(id)][0 if id.ends_with(REVERSE) else 1]

# Eight nodes, eleven weighted edges. Per closure and origin we keep one
# shortest path tree. A wake, view setting or save cannot trigger a search.
func itinerary(start:String, goal:String, closed:=-1) -> Array:
	if start==goal or not _links.has(start) or not _links.has(goal):
		return []
	var key := Vector2i(TOWNS.find(start),closed)
	if not _answers.has(key):
		searches += 1
		var costs := {start:0.}
		var todo := [start]
		var routes := {start:[]}
		while not todo.is_empty():
			var city:String = todo.front()
			for other in todo:
				if costs[other]<costs[city]:
					city = other
			todo.erase(city)
			for i:int in _links[city]:
				if i==closed:
					continue
				var id := link(i,LINKS[i][1]==city)
				var next := destination(id)
				var cost:float = costs[city]+lengths[id]
				if cost>=costs.get(next,INF):
					continue
				costs[next] = cost
				routes[next] = routes[city]+[id]
				if next not in todo:
					todo.append(next)
		_answers[key] = routes
	return _answers[key].get(goal,[])

func _bends(atlas,a:Vector2,b:Vector2) -> Array:
	var steps:PackedVector2Array = atlas.local_path(a,b)
	assert(not steps.is_empty(),"Disconnected streets from %s to %s"%[a,b])
	var bends := [a]
	for i in steps.size():
		if i>0 and i+1<steps.size() and steps[i]-steps[i-1]==steps[i+1]-steps[i]:
			continue
		bends.append(steps[i])
	bends.append(b)
	return bends

func _local(atlas, id:String, a:Vector2, b:Vector2) -> void:
	_add(id,_bends(atlas,a,b))

func _add(id:String, bends:Array) -> void:
	var points := PackedVector3Array([Layout.base(bends.front())])
	for i in range(1,bends.size()):
		var a:Vector2 = bends[i-1]
		var b:Vector2 = bends[i]
		var samples := ceili(a.distance_to(b)/GRADE_SAMPLE)
		for j in samples:
			var at := Layout.base(a.lerp(b,float(j+1)/samples))
			var step := points[-1].distance_to(at)
			if step>Clock.MIN_STEP:
				points.append(at)
	_survey(id,points)
	points.reverse()
	_survey(id+REVERSE,points)

func _survey(id:String,points:PackedVector3Array) -> void:
	var road := Clock.Survey.new(id,points)
	assert(road.length>0.,id)
	surveys[id] = road
	paths[id] = road.points
	lengths[id] = road.length

func route(who:String, leg:String, reverse := false) -> String:
	return who+"/"+leg+(REVERSE if reverse else "")

func point(id:String, end := false) -> Vector3:
	return paths[id][-1 if end else 0]
