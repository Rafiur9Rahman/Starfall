extends RefCounted
## One local singer at a time. Each call stays in the tree it started in
## even when the player moves away or rotates the camera.
const VOICE_DB := -3.0
const SEARCH_RADIUS := 24.0
const HEARING_RANGE := 54.0 # includes the orbit camera's offset
const FIRST_CALL := 1.25
const DAWN_GAP := Vector2(2.5,5.0)
const DAY_GAP := Vector2(5.0,11.0)
# Mono calls keep the apparent source at the chosen perch.
const CALLS := [
	preload("res://room_3d/audio/blackbird_0.res"),
	preload("res://room_3d/audio/blackbird_1.res"),
	preload("res://room_3d/audio/blackbird_2.res"),
	preload("res://room_3d/audio/blackbird_3.res"),
	preload("res://room_3d/audio/robin_0.res"),
	preload("res://room_3d/audio/robin_1.res"),
	preload("res://room_3d/audio/robin_2.res"),
	preload("res://room_3d/audio/robin_3.res")
]
# Match TownAudio in accelerated, listener-free checks. The real-time
# recording tests opt in even when using Godot's dummy audio driver.
var enabled := AudioServer.get_driver_name()!="Dummy"
var voice := AudioStreamPlayer3D.new()
var _rng := RandomNumberGenerator.new()
var _perches: PackedVector3Array
var _last := -1
var _wait := FIRST_CALL

func build(town, perches: PackedVector3Array) -> void:
	_perches = perches
	voice.name = "Songbird"
	voice.bus = &"Ambience"
	voice.unit_size = 17.0
	voice.max_distance = HEARING_RANGE
	voice.max_db = VOICE_DB
	voice.panning_strength = .78
	town.add_child(voice)

func advance(delta: float, here: Vector2, outdoors: bool, daylight: float, dawn: float) -> void:
	if not enabled or not outdoors or daylight<=0:
		if voice.playing:
			voice.stop()
		_wait = FIRST_CALL
		return
	_wait -= delta
	if _wait>0 or voice.playing:
		return
	_wait = FIRST_CALL
	var choices := PackedVector3Array()
	for p in _perches:
		if Vector2(p.x,p.z).distance_squared_to(here)<SEARCH_RADIUS*SEARCH_RADIUS and p!=voice.position:
			choices.append(p)
	if choices.is_empty():
		if Vector2(voice.position.x,voice.position.z).distance_to(here)>=SEARCH_RADIUS or _last<0:
			return
	else:
		voice.position = choices[_rng.randi_range(0,choices.size()-1)]
	_last = _rng.randi_range(0,CALLS.size()-1) if _last<0 else (_last+_rng.randi_range(1,CALLS.size()-1))%CALLS.size()
	voice.stream = CALLS[_last]
	voice.volume_db = VOICE_DB+linear_to_db(daylight)-_rng.randf_range(0,2.5)
	voice.play()
	var gap := DAY_GAP.lerp(DAWN_GAP,dawn)
	_wait = _rng.randf_range(gap.x,gap.y)
