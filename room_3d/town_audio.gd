extends RefCounted
## Each listener mixes their own surroundings. No audio messages are sent
## over the network. Distances follow the traveller, never the zoom lens.
const Layout := preload("res://room_3d/town_layout.gd")
const Road := Layout.Suncrest
const Quay := preload("res://room_3d/quayside.gd")
const WALK := preload("res://room_3d/oracle_model.gd").WALK
const Life := preload("res://room_3d/town_life.gd")
var life := Life.new()
var music := preload("res://room_3d/town_music.gd").new()
const BEDS := {
	"market": preload("res://room_3d/audio/market.res"),
	"tavern": preload("res://room_3d/audio/tavern.res"),
	"hearth": preload("res://room_3d/audio/hearth.res"),
	"wind": preload("res://room_3d/audio/wind.res"),
	"leaves": preload("res://room_3d/audio/leaves.res"),
	"river": preload("res://room_3d/audio/river.res"),
	"rain": preload("res://room_3d/audio/rain.res")
}
const STEPS := {
	"stone": preload("res://room_3d/audio/stone.res"),
	"wood": preload("res://room_3d/audio/wood.res"),
	"grass": preload("res://room_3d/audio/grass.res"),
	"rug": preload("res://room_3d/audio/rug.res")
}
const BED_DB := {"market":-14.0,"tavern":-14.0,"hearth":-9.0,"wind":-16.0,
	"leaves":-18.0,"river":-12.0,"rain":-11.0}
const STEP_DB := -10.0
const GUEST_DB := -6.0
const GUEST_RANGE := 16.0
const GUEST_UNIT := 14.0
const QUIET_SPEED := .13
const ROOF_GAIN := .22
const FIRE_FULL := 1.7
const FIRE_RANGE := 10.5
const TREE_RANGE := 13.0
# The recorded stream has close splashes. Fade them before they mask
# calls in the orchard, while keeping full strength on the bridges.
const WATER_RANGE := 16.0
const WEIGHT_INTERVAL := .15
const FADE_RATE := 4.0
const SILENCE := .0001
const MARKET_BLEND := .75 # half the edge feather in cobbles.gdshader
const TREE_FULL := 2.6
const WATER_FULL := 3.0
const STORM_GAIN := preload("res://room_3d/world_time.gd").SHOWERS.y
const ROAD_EDGE := .5
# A headless server or accelerated simulation has no listener. Audio
# capture checks explicitly enable the mixer and run in real time.
var enabled := AudioServer.get_driver_name()!="Dummy"
var beds := {}
var targets := {}
const SEA_WINDOW_GAIN := .22
const SEA_GAIN := .58
const SEA_RADII := [7.,11.,15.]
const SEA_BEARINGS := 8
const QUARRY_TILES := ["shift_kitchen","copper_guild"]
const BREEZE := .18
const GUST := .27
const CANOPY := .35
const WINDOW := {
	"Tideglass":{"river":SEA_WINDOW_GAIN},
	"Suncrest":{"wind":BREEZE,"leaves":BREEZE},
	"Mossbell":{"leaves":CANOPY},
	"Cinderstep":{"wind":BREEZE},
	"Cairnwatch":{"wind":GUST},
	"Crownmere":{"market":BREEZE},
	"Driftlight":{"river":SEA_WINDOW_GAIN,"wind":BREEZE}
}
var _room
var _mask: Image
var _rain := 0.0
var _cloud := 0.0
var _outdoors := false
var _wait := 0.0
var _time := 0.0

func build(room, roads: Image) -> void:
	_room = room
	_mask = roads
	life.build(room)
	music.build(room)
	for key in BEDS:
		var player := AudioStreamPlayer.new()
		player.name = "Ambient_"+key
		player.stream = BEDS[key]
		player.bus = &"Ambience"
		player.volume_linear = 0.0
		room.town.add_child(player)
		beds[key] = player
		targets[key] = 0.0

func weather(hour: float, cloud: float, rain: float) -> void:
	life.hour = hour
	_rain = clampf(rain/STORM_GAIN,0,1)
	_cloud = cloud

func advance(delta: float, here: Vector2, outdoors: bool) -> void:
	if not enabled:
		return
	_wait -= delta
	_time += delta
	if _wait<=0 or outdoors!=_outdoors:
		_outdoors = outdoors
		_wait = WEIGHT_INTERVAL
		var playing: bool = _room._solo_running or (_room.party and _room.party.active)
		life.listen(targets,here,outdoors,playing,_rain,_time)
		music.listen(here,outdoors,playing,life.hour,_rain,_cloud)
		targets.hearth = 0.0
		if playing and not outdoors and not _room.in_guild:
			var pos: Vector3 = _room.actor.position
			var hearth: Vector3 = _room.Lodging.Inn.HEARTH
			if _room.shop_id in _room.Shops.Branch.IDS:
				hearth = _room.Shops.origin(_room.shop_id)+_room.Shops.Branch.fire(_room.shop_id)
			elif _room.shop_id in _room.Shops.Row.IDS:
				hearth = _room.Shops.ORIGINS[_room.shop_id]+_room.Shops.Row.STOVE
			elif _room.shop_id==_room.Shops.Stores.ID:
				hearth = _room.Shops.Stores.ORIGIN+_room.Shops.Stores.RACK
			elif _room.shop_id=="loaf":
				hearth = _room.Shops.ORIGINS.loaf+_room.Shops.WORK
			elif _room.shop_id=="smith":
				hearth = _room.Shops.ORIGINS.smith+_room.Shops.BENCH
			elif _room.in_tavern:
				hearth = _room.tavern.ORIGIN+_room.tavern.FIRE
			var floor_gain := 1.0-smoothstep(0,_room.Lodging.Inn.RISE,pos.y)
			targets.hearth = floor_gain*(1.0-smoothstep(FIRE_FULL,FIRE_RANGE,pos.distance_to(hearth)))
		targets.rain = _rain*(1.0 if outdoors else ROOF_GAIN) if playing else 0.0
		if outdoors:
			var gust := .72+.19*sin(_time*1.17)+.09*sin(_time*2.39)
			var wind := (.56+.31*_cloud+.31*_rain)*gust
			targets.wind = wind
			targets.leaves = wind*_canopy(here)
			targets.river = _water(here)
			if playing and here.y<=Road.STILE.y:
				targets.hearth = 1.0-smoothstep(FIRE_FULL,FIRE_RANGE,here.distance_to(Road.OVEN))
		else:
			targets.wind = 0.0
			targets.leaves = 0.0
			targets.river = SEA_WINDOW_GAIN if playing and _room.shop_id=="tea" else 0.0
			if playing and _room.shop_id in _room.Shops.Branch.IDS:
				var city:String = _room.Shops.Branch.town(_room.shop_id)
				for channel:String in WINDOW[city]:
					var amount:float = WINDOW[city][channel]
					if channel=="market":
						amount *= life._open(Life.MARKET_HOURS)
					targets[channel] = amount
		if playing and _room.depths.local()>=0:
			# Rain and tavern beds stay above. The cavern carries water instead.
			targets.rain = 0.
			targets.tavern = 0.
			targets.market = 0.
			targets.river = .46
			targets.wind = .18
	music.advance(delta)
	var blend := 1.0-exp(-FADE_RATE*delta)
	for key in beds:
		var player: AudioStreamPlayer = beds[key]
		var goal: float = targets[key]*db_to_linear(BED_DB[key])*music.bed_gain(key)
		if goal<=0 and not player.playing:
			continue
		var gain := lerpf(player.volume_linear,goal,blend)
		if gain<SILENCE and goal<=0:
			player.stop()
			player.volume_linear = 0.0
		else:
			player.volume_linear = gain
			if not player.playing:
				player.play(fposmod(_time,player.stream.get_length()))

func _canopy(here: Vector2) -> float:
	var nearest := TREE_RANGE*TREE_RANGE
	var trees: PackedVector3Array = _room.town.valley.perches if here.y<Layout.NORTH else _room.town.meadow.perches
	for tree in trees:
		nearest = minf(nearest,here.distance_squared_to(Vector2(tree.x,tree.z)))
	return 1.0-smoothstep(TREE_FULL,TREE_RANGE,sqrt(nearest))

func _water(here: Vector2) -> float:
	# The brook and the sheep pond have no bearing on the harbour ferry.
	if _bridge(here):
		return 1.0
	if Layout.Region.outer(here):
		# Listen for sea beside the raised crossings, not for the brook
		# back in town. The relief is already in memory for movement.
		if here.y<Layout.Region.TIDE.y:
			return 0.
		for radius:float in SEA_RADII:
			for i in SEA_BEARINGS:
				var side := Vector2.from_angle(TAU*i/SEA_BEARINGS)*radius
				if Layout.Region.height(here+side)<Layout.Region.WATERLINE:
					return SEA_GAIN*(1.-smoothstep(WATER_FULL,WATER_RANGE,radius))
		return 0.
	if here.y<=Road.LANDING.y:
		var pond := Rect2(Road.POOL-Road.POOL_SIZE*.5,Road.POOL_SIZE)
		var bank := here.clamp(pond.position,pond.end)
		var far_shore := Vector2(clampf(here.x,Road.LAND.position.x,Road.LAND.end.x),Road.LANDING.y)
		return 1.-smoothstep(WATER_FULL,WATER_RANGE,minf(here.distance_to(bank),here.distance_to(far_shore)))
	var plan: Layout = _room.town.layout
	var shore := Vector2(Layout.NORTH_END.x,Layout.NORTH)
	var side := Vector2.RIGHT*Road.HALF_VALLEY
	var nearest := here.distance_to(Geometry2D.get_closest_point_to_segment(here,shore-side,shore+side))
	for bank: PackedVector2Array in [plan.north_bank,plan.south_bank]:
		for i in range(1,bank.size()):
			var p := Geometry2D.get_closest_point_to_segment(here,bank[i-1],bank[i])
			nearest = minf(nearest,here.distance_to(p))
	return 1.0-smoothstep(WATER_FULL,WATER_RANGE,nearest)

func _bridge(p: Vector2) -> bool:
	if Road.on_deck(p):
		return true
	if p.y>=Layout.QUAY and p.y<=Layout.SOUTH_QUAY:
		for x in Layout.BRIDGE_X:
			if absf(p.x-x)<=Layout.BRIDGE_WIDTH*.5:
				return true
	return false

func surface(at: Vector3, outdoors: bool) -> String:
	if outdoors and _room.Cavern.at(at)>=0:
		return "stone"
	if not outdoors:
		var hearth_point: Vector3 = at-_room.Shops.ORIGINS.smith
		if _room.shops.artisan.HEARTH.has_point(Vector2(hearth_point.x,hearth_point.z)):
			return "stone"
		if _room.lodge.house.on_rug(at):
			return "rug"
		if _room.shop_id in QUARRY_TILES:
			return "stone"
		return "wood"
	var p := Vector2(at.x,at.z)
	if Quay.on_deck(p):
		return "wood"
	if Layout.CENTRE.grow(MARKET_BLEND).has_point(p) or _bridge(p):
		return "stone"
	if Layout.Region.outer(p):
		return "stone" if Layout.Region.margin(p)<=0. else "grass"
	if p.y<Layout.NORTH:
		return "stone" if _room.town.valley.stone(p) else "grass"
	var uv := (p-Vector2(Layout.WEST,Layout.NORTH))/Vector2(Layout.EAST-Layout.WEST,Layout.SOUTH-Layout.NORTH)
	var pixel := Vector2i((uv*Vector2(_mask.get_size())).floor()).clamp(Vector2i.ZERO,_mask.get_size()-Vector2i.ONE)
	# The cart track around the mill is earth. Its footfall stays soft.
	if p.x < -87 and p.y < -6 and p.y > -62:
		return "grass"
	return "stone" if _mask.get_pixelv(pixel).r>=ROAD_EDGE else "grass"

func hoof(body, boot: Node3D, speed: float, leg: int) -> void:
	if not enabled or not _room.outside or not body.outside or speed<QUIET_SPEED:
		return
	var local: bool = body==_room
	var distance: float = body.actor.position.distance_to(_room.actor.position)
	if not local and distance>GUEST_RANGE:
		return
	var floor_type := surface(_room.to_local(boot.global_position),true)
	var force := lerpf(.5,1.0,smoothstep(0,2*WALK,speed))
	if not local:
		force *= db_to_linear(GUEST_DB)*(1-smoothstep(2,GUEST_RANGE,distance))
	var pitch := (.93 if leg>=2 else 1.04)+float(leg%2)*.06
	_room.fx.play("turf" if floor_type=="grass" else "clop",pitch,force)

func footfall(body, boot: Node3D, speed: float) -> void:
	if not enabled or speed<QUIET_SPEED or body.rest_left>0 or body.passage.crossing or body.sitting:
		return
	var local: bool = body==_room
	if not local and (not _room.lodge.same_space(body,_room) or
			body.actor.position.distance_to(_room.actor.position)>GUEST_RANGE):
		return
	var at: Vector3 = _room.to_local(boot.global_position)
	at.y = body.actor.position.y
	var material := surface(at,body.outside)
	var player = body.actor.get_node_or_null("Boots")
	if not player:
		if local:
			player = AudioStreamPlayer.new()
		else:
			player = AudioStreamPlayer3D.new()
			player.unit_size = GUEST_UNIT
			player.max_db = STEP_DB+GUEST_DB
			player.max_distance = GUEST_RANGE+_room.orbit.MAX_DISTANCE
		player.name = "Boots"
		player.bus = &"SFX"
		body.actor.add_child(player)
	var force := lerpf(-8.0,0.0,smoothstep(0,WALK,speed))+2.0*smoothstep(WALK,2*WALK,speed)
	player.volume_db = STEP_DB+force+(0.0 if local else GUEST_DB)
	player.stream = STEPS[material]
	player.play()
