extends RefCounted
## Local soundtrack. Shared world time and weather select the arrangement.
## Only the two overlapping songs need to be resident during a transition.
const Layout := preload("res://room_3d/town_layout.gd")
const Inn := preload("res://room_3d/lodge_set.gd")
const DIRECTORY := "res://room_3d/audio/music/"
const MORNING := 6.0
const EVENING := 18.0
const NIGHT := 22.0
const RAIN_IN := .27
const RAIN_OUT := .10
const STARLING_RADIUS := 4.0
const OUTLYING_PLAZAS := ["Artisan Row","Festival Green","Starfall Harbour"]
const PLAZA_RADIUS := 27.0
const BORDER_SECONDS := 1.25
const FADE_SECONDS := 3.0
const DUCK_SECONDS := .4
const TALK_GAIN := .44
const UPSTAIRS_GAIN := .20
const OUTSIDE_INN_GAIN := .86
const CLOUD_LOSS := .08
const SHOWER_LOSS := .06
# Leave room for the softer passages of the lute and harp. This blend
# follows the Music setting, so switching it off restores the original mix.
const BED_LOSS := {"rain":.51,"market":.24,"tavern":.43,"hearth":.28,"river":.22}
const DECK_COUNT := 2
# Day, evening and night. The second row in each area is for rain.
const SCHEDULE := {
	"town":[["market","harvest","moon"],["bard","lament","lament"]],
	"tavern":[["inn","dance","bard"],["harvest","inn","inn"]],
	"wild":[["exploration","bard","lament"],["lament","moon","moon"]]
}
# One contrasting piece between repeats on long visits.
const SECOND := {"market":"harvest","harvest":"bard","moon":"lament",
	"inn":"bard","dance":"inn","bard":"harvest","exploration":"harvest","lament":"moon"}
# The uploaded masters differ by over 12 dB. Match their louder phrases
# underneath the world effects and skip only the silence before the attack.
const LEVEL_DB := {"market":-17.0,"inn":-5.0,"bard":-7.0,"exploration":-5.0,
	"harvest":-11.5,"moon":-10.0,"lament":-8.0,"dance":-9.0}
const START := {"inn":.65,"exploration":1.04,"bard":2.14,"lament":1.4,"harvest":.42}

var enabled := AudioServer.get_driver_name()!="Dummy"
var area := ""
var current := ""
var _room
var _decks: Array[AudioStreamPlayer] = []
var _front := 0
var _outgoing_level := 0.0
var _candidate := ""
var _held := 0.0
var _theme := ""
var _wanted := ""
var _loading := ""
var _fade := 1.0
var _wet := false
var _gain := 1.0
var _target := 1.0
var _failed := {}

func build(room) -> void:
	_room = room
	for i in DECK_COUNT:
		var player := AudioStreamPlayer.new()
		player.name = "Music"+str(i)
		player.bus = &"Music"
		room.town.add_child(player)
		_decks.append(player)

func _area(here: Vector2, outdoors: bool) -> String:
	if _room.depths.local()>=0:
		return "wild"
	if not outdoors:
		return "town" if _room.in_guild or _room.shop_id else "tavern"
	var town = _room.town
	var door := Vector2(town.STARLING.x,town.STARLING.z-town.WALL.z*.5)
	if here.distance_to(door)<=STARLING_RADIUS:
		return "tavern"
	if Layout.CENTRE.grow(Layout.ROAD_WIDTH).has_point(here):
		return "town"
	if town.layout.district(here) in ["Market Bridge","Willow Bridge",Layout.Suncrest.VILLAGE_TITLE]:
		return "town"
	for plaza in OUTLYING_PLAZAS:
		if here.distance_to(Layout.DESTINATIONS[plaza])<=PLAZA_RADIUS:
			return "town"
	return "wild"

func _selection(hour: float) -> String:
	var part := 0
	if hour<MORNING or hour>=NIGHT:
		part = 2
	elif hour>=EVENING:
		part = 1
	return SCHEDULE[area][int(_wet)][part]

func listen(here: Vector2, outdoors: bool, playing: bool, hour: float, rain: float, cloud: float) -> void:
	if not enabled:
		return
	if not playing or _room.music_level==0:
		_candidate = ""
		_wanted = ""
		_theme = ""
		area = ""
		_target = 0.0
		return
	area = _area(here,outdoors)
	_wet = rain>RAIN_OUT if _wet else rain>=RAIN_IN
	var next := _selection(hour)
	if next!=_candidate:
		_candidate = next
		_held = 0.0
	_target = (1.0-cloud*CLOUD_LOSS)*(1.0-rain*SHOWER_LOSS)
	if area=="tavern":
		if outdoors:
			_target *= OUTSIDE_INN_GAIN
		else:
			var floor_gain := smoothstep(0,Inn.RISE,_room.actor.position.y)
			_target *= lerpf(1.0,UPSTAIRS_GAIN,floor_gain)
	if _room.hud.panel.visible:
		_target *= TALK_GAIN

func bed_gain(key: String) -> float:
	if current.is_empty() or not BED_LOSS.has(key):
		return 1.0
	var normal: float = _room.AUDIO_GAIN[_room.Party.Menu.DEFAULT_AMBIENCE]
	var amount := minf(1.0,_room.AUDIO_GAIN[_room.music_level]/normal)
	return 1.0-BED_LOSS[key]*amount

func _release(player: AudioStreamPlayer) -> void:
	player.stop()
	player.stream = null
	player.volume_linear = 0

func _start(cue: String, stream: AudioStreamMP3) -> void:
	_outgoing_level = db_to_linear(LEVEL_DB[current]) if not current.is_empty() else 0.0
	_front = 1-_front
	var player := _decks[_front]
	current = cue
	_fade = 0.0
	player.stream = stream
	player.volume_linear = 0
	player.play(START.get(cue,0.0))

# Always drain a pending load, even if the player went back inside before
# it completed. Stale tracks must never start after an area change.
func _poll() -> void:
	var path := DIRECTORY+_loading+".res"
	var status := ResourceLoader.load_threaded_get_status(path)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var cue := _loading
	_loading = ""
	if status!=ResourceLoader.THREAD_LOAD_LOADED:
		_failed[cue] = true
		push_warning("Music unavailable: "+path)
		return
	var stream: AudioStreamMP3 = ResourceLoader.load_threaded_get(path)
	if cue==_wanted and _candidate==_theme:
		_start(cue,stream)

func advance(delta: float) -> void:
	if not enabled:
		return
	if not _loading.is_empty():
		_poll()
	if _candidate.is_empty():
		if not current.is_empty():
			for player in _decks:
				_release(player)
			current = ""
			_fade = 1.0
		return
	_held += delta
	if _candidate!=_theme and (current.is_empty() or _held>=BORDER_SECONDS):
		_theme = _candidate
		_wanted = _theme
	var active := _decks[_front]
	var old := _decks[1-_front]
	if current==_wanted and not current.is_empty() and not active.playing:
		_wanted = SECOND[_theme] if current==_theme else _theme
	if _loading.is_empty() and _fade>=1.0 and _wanted!=current and not _failed.has(_wanted) and _candidate==_theme:
		var error := ResourceLoader.load_threaded_request(DIRECTORY+_wanted+".res","AudioStreamMP3")
		if error==OK:
			_loading = _wanted
		else:
			_failed[_wanted] = true
			push_warning("Could not request music "+_wanted)
	_gain = move_toward(_gain,_target,delta/DUCK_SECONDS)
	if current.is_empty():
		return
	_fade = minf(1.0,_fade+delta/FADE_SECONDS)
	var blend := smoothstep(0,1,_fade)
	active.volume_linear = db_to_linear(LEVEL_DB[current])*blend*_gain
	if old.stream:
		if _fade>=1.0 or not old.playing:
			_release(old)
		else:
			old.volume_linear = _outgoing_level*(1.0-blend)*_gain
