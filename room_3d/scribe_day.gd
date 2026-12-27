extends RefCounted
## A pavement with a fork at the bakery. Finish a segment before taking
## a new turn if the weather changes. Guests follow the host's walker.
const Pedestrian := preload("res://room_3d/pedestrian.gd")
enum Stop { DESK, CORNER, FOUNTAIN, CROSSING, BAKER, PUB }
const BREAKFAST := Vector2(6.5,8.5)
const LUNCH := Vector2(12,14)
const SUPPER := Vector2(18,20)
const RAIN_SUPPER := Vector2(17.5,20.25)
const PAVEMENT := [
	Vector3(25.6,0,-4.12), Vector3(25.6,0,-1.18), Vector3(20.4,0,-.82),
	Vector3(11.24,0,-.82), Vector3(11.24,0,-3.89), Vector3(6.5,0,6.32)]
const EXCHANGE_PERIOD := 21.0
const LINE_SECONDS := 4.25
const EARSHOT := 9.0
const CHAT_DISTANCE := 3.0
const TURN_RATE := 7.0
const BAKERY_HOURS := Vector2(5,19)
const FRAME_SIZE := 5
const WALKING := -1
var walker: Pedestrian
var town
var stop := Stop.DESK
var next := Stop.DESK
var time := 0.0
var rain := false
var hour := 17.0
var indoors := false
var caption: Label3D

func build(host, radius: float) -> void:
	town = host
	walker = Pedestrian.new([town.TOMA,PAVEMENT[Stop.CORNER]],town.STREET,town.STREET_PLAYER,radius)
	town.add_child(walker.npc)
	walker.npc.name = "Toma"
	walker.model.build(town.kit,"toma")
	town.light._shade(walker.npc,Vector3.ZERO,Vector2(.98,.72),.74)
	town.speakers.toma = walker.model
	caption = town._text(town,"",PAVEMENT[Stop.BAKER]+Vector3.UP*2.65,.005,true)
	caption.hide()

func destination() -> int:
	if not rain and hour>=BREAKFAST.x and hour<BREAKFAST.y:
		return Stop.BAKER
	if hour>=LUNCH.x and hour<LUNCH.y:
		return Stop.PUB if rain else Stop.FOUNTAIN
	var dinner := RAIN_SUPPER if rain else SUPPER
	return Stop.PUB if hour>=dinner.x and hour<dinner.y else Stop.DESK

func at(place: int) -> bool:
	return stop==place and next==place

func directions() -> String:
	match destination():
		Stop.BAKER: return "Toma is visiting Mara at Honey Loaf."
		Stop.PUB: return "Look for Toma at The Starling, across the market."
		Stop.FOUNTAIN: return "Toma takes his lunch by the fountain."
	return "Toma is on his way back from a break."

func greeting() -> String:
	if indoors:
		return "Dry at last! " if rain else "Pull up a chair. "
	if at(Stop.BAKER):
		return "Mara caught me skipping breakfast. "
	if at(Stop.FOUNTAIN):
		return "I traded my desk for the fountain today. "
	if hour<6 or hour>=21:
		return "Late shift. I like the square this quiet. "
	return ""

func baking() -> bool:
	return hour>=BAKERY_HOURS.x and hour<BAKERY_HOURS.y

func mara_greeting() -> String:
	if at(Stop.BAKER):
		return "I’m trying to get Toma to eat before he starts work. "
	if not baking():
		return "Oven’s out. I saved a few rolls. "
	if rain:
		return "Come in under the awning. "
	if hour>=LUNCH.x and hour<LUNCH.y:
		return "Mind the tray! Lunch rush. "
	return ""

func speaking() -> bool:
	return fmod(time,EXCHANGE_PERIOD)<LINE_SECONDS*2

func replying() -> bool:
	return fmod(time,EXCHANGE_PERIOD)>=LINE_SECONDS

func chatting_with_pella() -> bool:
	if not at(Stop.FOUNTAIN) or town.engaged("pella") or town.engaged("toma"):
		return false
	var pella: Pedestrian = town.locals.pella
	return pella.npc.position.distance_to(walker.npc.position)<CHAT_DISTANCE and pella.npc.position.distance_to(pella.path[town.Neighbours.FLOWER_STOP])<Pedestrian.RADIUS

func bar_exchange() -> String:
	if rain:
		return "Pip   •   Hang it by the fire. The book too." if replying() else "Toma   •   Any chance of a towel for the register?"
	return "Pip   •   You can count the crumbs later." if replying() else "Toma   •   I’m off duty. Officially."

func _next_turn(goal: int) -> int:
	if stop>Stop.CROSSING:
		return Stop.CROSSING
	if stop==Stop.CROSSING and goal>stop:
		return goal
	return stop+signi(goal-stop)

func _inside(value: bool) -> void:
	indoors = value
	walker.npc.visible = not value
	walker.npc.collision_layer = 0 if value else town.STREET
	town.get_parent().tavern.set_guest(value)

func update(delta: float, player: CharacterBody3D, held: bool) -> void:
	time = town.get_parent().world_time.seconds / town.get_parent().WorldTime.SPEED
	if held:
		walker.npc.velocity = Vector3.ZERO
		walker.model.pose(delta,0,true)
		return
	var goal := destination()
	if not player:
		# No one can see the street. Reconstruct the current stop on load
		# or while all players are inside, including the tavern.
		if at(goal) and indoors==(goal==Stop.PUB):
			return
		next = goal
		stop = goal
		walker.npc.position = PAVEMENT[goal]
		walker.npc.velocity = Vector3.ZERO
		walker.npc.reset_physics_interpolation()
		_inside(goal==Stop.PUB)
		return
	if stop==next and goal!=stop:
		if indoors:
			_inside(false)
		next = _next_turn(goal)
		walker.path = [walker.npc.position,PAVEMENT[next]]
		walker.index = 1
		walker.pause = 0
		walker._offset = Vector3.ZERO
	if next!=stop:
		walker.step(delta,player)
		if walker.index==0:
			stop = next
			if stop==Stop.PUB and goal==stop:
				_inside(true)
		return
	if indoors:
		return
	var to := player.position-walker.npc.position
	var facing := 0.0
	if at(Stop.BAKER):
		facing = PI*.5
	if at(Stop.FOUNTAIN):
		facing = .45
	if to.length()<2.65:
		facing = atan2(to.x,to.z)
	var turn := 1.0-exp(-TURN_RATE*delta)
	var lunch := chatting_with_pella()
	if lunch:
		var pella: Pedestrian = town.locals.pella
		var offset := pella.npc.position-walker.npc.position
		facing = atan2(offset.x,offset.z)
		pella.model.rotation.y = lerp_angle(pella.model.rotation.y,facing+PI,turn)
	walker.model.rotation.y = lerp_angle(walker.model.rotation.y,facing,turn)
	walker.model.pose(delta,0,speaking() and ((at(Stop.BAKER) and not replying()) or (lunch and replying())))

func present() -> void:
	# Toma takes his own route outside the local walker list. Apply the
	# same per-view conversation clearance when he passes the bakery.
	# Keep his host motion and collision layer intact.
	walker.npc.visible = not indoors and (town.chatting.is_empty() or town.chatting=="toma" or
			walker.npc.position.distance_to(town.player.position)>town.TALK_CLEARANCE)
	var label: Label3D = town.signs.toma
	walker.model.show_bread(at(Stop.FOUNTAIN))
	label.position.x = walker.npc.position.x
	label.position.z = walker.npc.position.z
	if indoors:
		label.hide()
	var pella: Vector3 = town.locals.pella.npc.position
	var lunch := chatting_with_pella()
	caption.visible = ((at(Stop.BAKER) and not town.bakery.position) or lunch) and speaking() and town.chatting.is_empty() and town.player.position.distance_to(walker.npc.position)<EARSHOT
	if caption.visible:
		label.hide()
		caption.position = walker.npc.position.lerp(pella if lunch else town.MARA,.5)
		caption.position.y = 2.87 if rain else 2.22
		if lunch:
			town.signs.pella.hide()
			if town.bee_bags.visible:
				caption.text = "Toma   •   It’s a preliminary bee." if replying() else "Pella   •   That’s a hoverfly."
			else:
				caption.text = "Toma   •   It was a very small duck." if replying() else "Pella   •   Did you draw that duck to scale?"
			return
		town.signs.mara.hide()
		if town.bee_bags.visible:
			caption.text = "Mara   •   Twelve. One for each bag." if replying() else "Toma   •   How many bees this morning?"
		else:
			caption.text = "Mara   •   Hang on. Have you eaten?" if replying() else "Toma   •   I brought the morning register."

func pack() -> PackedFloat32Array:
	return PackedFloat32Array([walker.npc.position.x,walker.npc.position.z,walker.model.rotation.y,
			walker.npc.velocity.length(),stop if next==stop else WALKING])

func follow(data: PackedFloat32Array, base: int, weight: float, delta: float) -> void:
	time = town.get_parent().world_time.seconds / town.get_parent().WorldTime.SPEED
	stop = int(data[base+4])
	next = stop
	var point := Vector3(data[base],0,data[base+1])
	var cut := indoors!=(stop==Stop.PUB) or walker.npc.position.distance_to(point)>Pedestrian.CLEAR_DISTANCE
	if cut:
		_inside(stop==Stop.PUB)
	walker.npc.position = walker.npc.position.lerp(point,1.0 if cut else weight)
	walker.model.rotation.y = lerp_angle(walker.model.rotation.y,data[base+2],weight)
	walker.model.pose(delta,data[base+3],town.chatting=="toma" or (at(Stop.BAKER) and speaking() and not replying()))
	if cut or delta==0:
		walker.npc.reset_physics_interpolation()
