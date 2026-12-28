extends RefCounted
## Venue levels use the traveller's position. Only clock crossings trigger
## the distant belfry, so a late join never replays the day's strikes.
const Layout := preload("res://room_3d/town_layout.gd")
const Inn := preload("res://room_3d/lodge_set.gd")
const Branch := preload("res://room_3d/branch_sites.gd")
const GUESTS := Vector4(6,7,19.5,20)
const YARD_GAIN := .34
const WINDOW_CHAT := .47
const MARKET_HOURS := Vector4(5.5,9,16.5,20)
const LUNCH := Vector4(10,12,13.5,16)
const SUPPER := Vector4(15.5,19,22,24.5)
const WORK_HOURS := Vector4(7,8.5,16,18)
const MARKET_RANGE := Vector2(4,16)
const DOOR_RANGE := Vector2(2,10)
const TABLE_RANGE := Vector2(3,13)
const FORGE_RANGE := Vector2(4,22)
const HAMMER_GAP := Vector2(5.5,11.0)
const MARKET_RAIN_LOSS := .78
const DOOR_GAIN := .64
const CHIMES := {6:1,12:3,18:2,21:1}
const MAX_CLOCK_STEP := .05
const STRIKE_INTERVAL := 1.62
const BELL_DB := -13.0
const Ferry := preload("res://room_3d/river_ferry.gd")
const SHIP_BELL := preload("res://room_3d/audio/bell.res")
const RIVER_DB := -16.0
const WARD_GAIN := .47
const SHIP_PITCH := .67
const SHIP_RANGE := Vector2(8.,32.)
var ship: AudioStreamPlayer
var _previous_pass := -Ferry.HOUR
const INDOOR_LOSS := -13.0
const DRUM := preload("res://room_3d/audio/drum.res")
const DRUM_DB := -14.0
const DRUM_RANGE := Vector2(3,18)
const PERFORMANCE := Vector4(8,10,20,22)
const HAMMER_DB := -15.0
const HAMMER := preload("res://room_3d/audio/anvil.res")
const BELL := preload("res://room_3d/audio/belfry.res")
const LUNCH_GAIN := .56
const TABLE_GAIN := .33
const OFFBEAT_LOSS := 5.0
const HAMMER_PITCH := Vector2(.93,1.07)
const DRUM_PITCH := Vector2(1.0,1.07)
const ACCENT_PITCH := .93
var drum: AudioStreamPlayer3D
var hour := 0.0
var bell: AudioStreamPlayer
var hammer: AudioStreamPlayer
var _room
var _previous := -1.0
var _last_ring := Vector2i(-1,-1)
var _remaining := 0
var _next_strike := 0.0
var _next_hammer := 0.0
var _rng := RandomNumberGenerator.new()

func build(room) -> void:
	_room = room
	bell = AudioStreamPlayer.new()
	hammer = AudioStreamPlayer.new()
	drum = AudioStreamPlayer3D.new()
	ship = AudioStreamPlayer.new()
	ship.name = "RiverBell"
	ship.stream = SHIP_BELL
	ship.pitch_scale = SHIP_PITCH
	ship.max_polyphony = 2
	for player in [bell,hammer,ship]:
		player.bus = &"Ambience"
		room.town.add_child(player)
	drum.bus = &"Ambience"
	drum.stream = DRUM
	drum.name = "FestivalDrum"
	drum.unit_size = DRUM_RANGE.y
	drum.max_db = DRUM_DB
	room.town.add_child(drum)
	bell.name = "DistantBelfry"
	bell.stream = BELL
	bell.max_polyphony = CHIMES.values().max()
	hammer.name = "ArtisanHammer"
	hammer.stream = HAMMER

func drum_hit(accent: bool, npc: Node3D) -> void:
	if not _room.town.sound.enabled or not _room.outside or not npc.is_visible_in_tree():
		return
	var gain := _open(PERFORMANCE)*_near(npc.position.distance_to(_room.actor.position),DRUM_RANGE)
	if gain<=0:
		return
	drum.position = npc.position
	drum.pitch_scale = ACCENT_PITCH if accent else _rng.randf_range(DRUM_PITCH.x,DRUM_PITCH.y)
	drum.volume_linear = gain*db_to_linear(DRUM_DB if accent else DRUM_DB-OFFBEAT_LOSS)
	drum.play()

func _open(hours: Vector4) -> float:
	# Supper continues past midnight. Use the falling edge of yesterday.
	var h := hour+24.0 if hour<hours.x and hours.w>24.0 else hour
	return smoothstep(hours.x,hours.y,h)*(1.0-smoothstep(hours.z,hours.w,h))

func _near(distance: float, limits: Vector2) -> float:
	return 1.0-smoothstep(limits.x,limits.y,distance)

func _chime(outdoors: bool, now: float) -> void:
	var slot := floori(hour)
	var stamp := Vector2i(_room.world_time.day,slot)
	if absf(hour-_previous)>MAX_CLOCK_STEP:
		_remaining = 0
	elif _previous<slot and CHIMES.has(slot) and stamp!=_last_ring:
		_last_ring = stamp
		_remaining = CHIMES[slot]
		_next_strike = now
	_previous = hour
	bell.volume_db = BELL_DB if outdoors else BELL_DB+INDOOR_LOSS
	if _remaining>0 and now>=_next_strike:
		bell.play()
		_remaining -= 1
		_next_strike = now+STRIKE_INTERVAL

# The boat gives two rings off the west bridge at a quarter past.
# A large clock change or a new connection never replays a missed call.
func _river_call(here: Vector2,outdoors: bool) -> int:
	var at := Ferry.signal_time(_room.world_time.seconds)
	var crossed := 0
	if at>=_previous_pass and at-_previous_pass<=MAX_CLOCK_STEP*Ferry.HOUR:
		for strike in [0.,Ferry.BELL_GAP]:
			if _previous_pass<strike and at>=strike:
				crossed += 1
	_previous_pass = at
	if crossed==0:
		return 0
	var gain := WARD_GAIN if _room.shop_id=="hospital" else 0.
	if outdoors:
		gain = _near(here.distance_to(Ferry.LAST_PASS),SHIP_RANGE)
	if gain<=0:
		return 0
	ship.volume_linear = db_to_linear(RIVER_DB)*gain
	for i in crossed:
		ship.play()
	return crossed

func listen(targets: Dictionary, here: Vector2, outdoors: bool, playing: bool, rain: float, now: float) -> void:
	targets.market = 0.0
	targets.tavern = 0.0
	if not outdoors or not playing:
		drum.stop()
	if not playing:
		_previous = -1.0
		_remaining = 0
		bell.stop()
		ship.stop()
		_previous_pass = -Ferry.HOUR
		hammer.stop()
		return
	_chime(outdoors,now)
	_river_call(here,outdoors)
	var meal := maxf(LUNCH_GAIN*_open(LUNCH),_open(SUPPER))
	if outdoors:
		var town = _room.town
		var line := Geometry2D.get_closest_point_to_segment(here,
				Vector2(town.MARA.x,0),Vector2(town.SQUARE.x,town.SQUARE.z))
		targets.market = _open(MARKET_HOURS)*_near(here.distance_to(line),MARKET_RANGE)*(1.0-MARKET_RAIN_LOSS*rain)
		var door := Vector2(town.STARLING.x,town.STARLING.z-town.WALL.z*.5)
		targets.tavern = meal*DOOR_GAIN*_near(here.distance_to(door),DOOR_RANGE)
		var craft := _open(WORK_HOURS)*_near(here.distance_to(Layout.DESTINATIONS["Artisan Row"]),FORGE_RANGE)
		if not Layout.Region.central(here):
			# One mix for the listener's street. No per-building player
			# or remote diners' conversations in a different town.
			var city := _nearby_kitchen(here)
			if city>=0:
				var site:String = Branch.KITCHENS[city]
				targets.market = YARD_GAIN*_open(MARKET_HOURS)*(1.-MARKET_RAIN_LOSS*rain)*_near(here.distance_to(Branch.centre(site)),FORGE_RANGE)
				targets.tavern = WINDOW_CHAT*_tables(meal)*_near(here.distance_to(Branch.door(site)),DOOR_RANGE)
				if site=="shift_kitchen":
					var forge := Branch.K.CINDER+Branch.K.LANDMARK
					craft = _open(WORK_HOURS)*_near(here.distance_to(forge),FORGE_RANGE)
		if craft>0 and now>=_next_hammer:
			hammer.pitch_scale = _rng.randf_range(HAMMER_PITCH.x,HAMMER_PITCH.y)
			hammer.play()
			_next_hammer = now+_rng.randf_range(HAMMER_GAP.x,HAMMER_GAP.y)
		hammer.volume_linear = db_to_linear(HAMMER_DB)*craft
	else:
		hammer.stop()
		if _room.shop_id in Branch.KITCHENS:
			targets.tavern = _tables(meal)
		elif _room.shop_id in Branch.HALLS:
			# The hall has its own fire. The adjoining dining room
			# goes quiet once the visitor is through the door.
			targets.tavern = 0.
		elif _room.shop_id in ["tea","loaf"]:
			targets.tavern = TABLE_GAIN*maxf(meal,_open(MARKET_HOURS))
		elif _room.in_tavern:
			targets.tavern = maxf(.36,meal)
		elif not _room.in_guild:
			var pos: Vector3 = _room.actor.position
			var floor_gain := 1.0-smoothstep(0,Inn.RISE,pos.y)
			targets.tavern = meal*floor_gain*_near(pos.distance_to(Inn.DINING),TABLE_RANGE)

func _tables(meal:float) -> float:
	return TABLE_GAIN*_open(GUESTS)*lerpf(DOOR_GAIN,1.,meal)

func _nearby_kitchen(here:Vector2) -> int:
	var range_squared := Branch.K.CITY_REACH*Branch.K.CITY_REACH
	for i in Branch.KITCHENS.size():
		if here.distance_squared_to(Branch.centre(Branch.KITCHENS[i]))<=range_squared:
			return i
	return -1
