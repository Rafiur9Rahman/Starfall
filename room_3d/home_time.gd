extends RefCounted
## The host lends a walker to one trip at a time. Ordinary work, a shower,
## supper and an invitation to the garden all use the same physical person.
const Walk := preload("res://room_3d/social_walk.gd")
const Neighbours := preload("res://room_3d/neighbour_day.gd")
const Plan := preload("res://room_3d/shop_catalog.gd")
const Painter := preload("res://room_3d/harbour_artist.gd")
const HOME := -2.0
const STUDIO := -3.0
const WALKING := 0.0
const DRIZZLE := 2.6
const CLEAR := 1.11
const SHIFT_MINUTES := 9
const STATIC_FOOT := Vector3(.79,1.85,.79)
const STUDIO_DESK := Vector3(-1.72,0,-5.92)
# The door and the hours spent indoors. Lyra sleeps after her night watch.
# Kit's room is upstairs at the studio. Juno closes the terrace after tea.
const ROOMS := {
	"lio":[Vector3(-16,0,-5.06),23.04,7.52],
	"pella":[Vector3(24,0,-21.83),20.62,6.76],
	"rue":[Vector3(5,0,-22.83),21.28,6.88],
	"hal":[Vector3(-33,0,6.52),20.14,4.03],
	"wren":[Vector3(-8,0,-5.06),21.91,7.56],
	"edie":[Vector3(-7,0,6.52),20.94,6.63],
	"juno":[Vector3(64,0,105.82),23.68,5.63],
	"kit":[Plan.DOORS.studio+Vector3.BACK*.89,21.81,7.71],
	"bram":[Vector3(-100,0,-17.81),20.45,4.88],
	"zella":[Vector3(-5,0,63.18),23.73,9.08],
	"otis":[Vector3(-102,0,63.18),20.32,5.84],
	"lyra":[Vector3(22-4.18,0,-41),5.54,13.25]
}
var game
var town
var artist := Painter.new()
var inside := {}
var trips := {}
var origins := {}
var rainfall := 0.0
var shifts := {}
var day := -1

func build(room) -> void:
	game = room
	town = room.town
	var root: Node3D = room.shops.roots.studio
	root.add_child(artist)
	artist.position = STUDIO_DESK
	artist.build(room.kit,"kit",town.locals.keys().find("kit"))
	artist.hide()
	# There is a step behind Oriel's counter even when Kit is away.
	var step: Node3D = room.kit.group(root,"Painter’s step",STUDIO_DESK)
	room.kit.box(step,Vector3.UP*.12,Vector3(1.46,.24,1.12),room.shops.Inn.OAK)
	room.shops.inn._block(step,STATIC_FOOT)
	artist.position.y = .24

func in_studio() -> bool:
	return inside.get("kit")==STUDIO

func present(dt: float) -> void:
	if not in_studio():
		return
	var chatting: bool = town.chatting=="kit"
	var face: Vector3 = game.actor.position-artist.global_position
	artist.performing = not chatting
	artist.rotation.y = lerp_angle(artist.rotation.y,atan2(face.x,face.z) if chatting else 0.0,1.0-exp(-Walk.TURN*dt))
	artist.pose(dt,0,chatting)

func _plan() -> void:
	# No reroll on a reload and no midnight change to a night already in progress.
	day = game.world_time.day
	for who: String in ROOMS:
		var offset := _variation(who,day)
		shifts[who] = Vector2(ROOMS[who][1]+offset,ROOMS[who][2]+offset)

func _variation(who: String, which: int) -> float:
	var tick := hash([game.world_time.weather_seed,which,who])
	return (posmod(tick,SHIFT_MINUTES*2+1)-SHIFT_MINUTES)/60.0

func _resting(who: String) -> bool:
	var h: float = town.schedule.hour
	var hours: Vector2 = shifts[who]
	if hours.x>hours.y:
		return h>=hours.x or h<hours.y
	return h>=hours.x and h<hours.y

func state(who: String, value: float) -> void:
	if inside.get(who,WALKING)==value:
		return
	var w = town.locals[who]
	if value==WALKING:
		inside.erase(who)
	else:
		inside[who] = value
	w.npc.velocity = Vector3.ZERO
	w.npc.collision_layer = town.STREET if value==WALKING else 0
	w.npc.visible = value==WALKING
	w.npc.reset_physics_interpolation()
	if "performing" in w.model:
		w.model.performing = false
	if who=="kit":
		artist.visible = value==STUDIO

func _free_to_leave(who: String) -> bool:
	var w = town.locals[who]
	if town.bakery._street_busy(w.npc.position,CLEAR):
		return false
	for other in town.walkers:
		if other!=w and other.npc.collision_layer and other.npc.position.distance_to(w.npc.position)<CLEAR:
			return false
	return true

# Pass an appointment the original circuit point, even if it interrupted
# the walk home. A conversation or a blocked door can hold the departure.
func hand_over(who: String) -> Vector3:
	if not owns(who):
		return town.locals[who].npc.position
	if town.engaged(who) or (inside.has(who) and not _free_to_leave(who)):
		return Vector3.INF
	var resume: Vector3 = origins[who]
	state(who,WALKING)
	trips.erase(who)
	origins.erase(who)
	return resume

# Hand the original circuit point back without walking through the rain
# to a performance first. The normal update takes over on this same tick.
func shelter_after_supper(who: String, origin: Vector3) -> bool:
	if who!="zella" or not town.raining:
		return false
	origins[who] = origin
	return true

func owns(who: String) -> bool:
	return origins.has(who)

func _due(who: String) -> float:
	if _resting(who):
		return HOME
	# Juno serves at the counter and Wren already takes tea in Honey Loaf.
	if who=="zella" and town.raining:
		return HOME
	if rainfall<DRIZZLE or who=="juno":
		return WALKING
	if who=="kit":
		return STUDIO
	if who=="wren" and town.bakery.tea_time():
		return WALKING
	# Lio still has lamps to light. Hal fishes through a shower.
	if who in ["hal","lio"] and Neighbours.working(Neighbours.PLANS[who],town.schedule.hour):
		return WALKING
	return HOME

func settle() -> void:
	# A reopen starts from the shared hour. An ordinary door crossing
	# must not settle the whole street just because the last player left it.
	# The room menu may already have planned day one with its own
	# seed. Rebuild from the restored world even on that same day.
	_plan()
	rainfall = DRIZZLE if town.raining else 0.0
	update(0,false)

func update(dt: float, outdoors: bool) -> void:
	if game.world_time.day!=day:
		_plan()
	rainfall = minf(DRIZZLE,rainfall+dt) if town.raining else 0.0
	for who: String in ROOMS:
		if town.life and town.life.owns(who):
			continue
		if who in town.garden.journeys or who in town.supper.trips:
			continue
		if who=="juno" and town.juno_inside:
			continue
		if who=="wren" and (town.bakery.seated or town.bakery.visiting or town.locals.wren.path!=town.bakery.regular_route):
			continue
		var due := _due(who)
		if due!=WALKING or owns(who):
			_move(who,dt,due,outdoors)

func _move(who: String, dt: float, due: float, outdoors: bool) -> void:
	var w = town.locals[who]
	var npc: CharacterBody3D = w.npc
	if town.engaged(who):
		# Ordinary conversations still use the walker's regular face/pose.
		if trips.has(who):
			var viewer = town._nearest_visitor(npc.position) if town.party_active and outdoors else town.player
			trips[who].advance(dt,true,viewer.position)
		return
	if not owns(who):
		origins[who] = npc.position
		if "on_duty" in w:
			w.on_duty = false
			w.actor.performing = false
	if inside.has(who):
		if due!=WALKING:
			state(who,due)
			return
		if not _free_to_leave(who):
			return
		state(who,WALKING)
	var dest: Vector3 = origins[who] if due==WALKING else ROOMS[who][0]
	if not outdoors and (dt==0 or not (game._solo_running or town.party_active)):
		# Reconstruct the shift before anybody can see the street.
		npc.position = dest
		npc.reset_physics_interpolation()
	elif npc.position.distance_to(dest)>Walk.ARRIVE:
		if not trips.has(who):
			game.atlas.routes.build(town)
			trips[who] = Walk.new(w,game.atlas.routes,dest)
		var trip: Walk = trips[who]
		if trip.target!=dest:
			trip.start(dest)
		if not trip.from_clock(town,dt):
			trip.advance(dt,false,dest)
		if not trip.arrived():
			return
	npc.velocity = Vector3.ZERO
	trips.erase(who)
	if due==WALKING:
		origins.erase(who)
	else:
		state(who,due)
