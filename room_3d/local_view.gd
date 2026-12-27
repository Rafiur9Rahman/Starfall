extends RefCounted
## The opening and the room share one device's graphics and sound choices.
## Preserve the bow preference even though the front end has no combat rig.
const FILE := "user://starfall_view.cfg"
const DEFAULT_SOUND := 2
const DEFAULT_DISTANCE := 1
const LEVELS := [0.,.48,.75,1.]
const DISTANCES := ["Low","Medium","High"]
var config := ConfigFile.new()
var distance := DEFAULT_DISTANCE
var assist := true
var guide := true
var music := DEFAULT_SOUND
var effects := DEFAULT_SOUND
var ambience := DEFAULT_SOUND

static func sound(value) -> int:
	return value if value is int and value>=0 and value<LEVELS.size() else DEFAULT_SOUND

static func gain(bus_name:StringName,value:int) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus>=0:
		AudioServer.set_bus_mute(bus,value==0)
		if value>0:
			AudioServer.set_bus_volume_linear(bus,LEVELS[value]**2)

func read() -> void:
	if not FileAccess.file_exists(FILE) or config.load(FILE)!=OK:
		return
	var option = config.get_value("graphics","distance",DEFAULT_DISTANCE)
	if option is int and option>=0 and option<DISTANCES.size():
		distance = option
	var camera = config.get_value("camera","assist_outdoors",true)
	assist = camera if camera is bool else true
	var entrance = config.get_value("camera","guide_entries",true)
	guide = entrance if entrance is bool else true
	ambience = sound(config.get_value("audio","ambience",DEFAULT_SOUND))
	effects = sound(config.get_value("audio","effects",DEFAULT_SOUND))
	music = sound(config.get_value("audio","music",DEFAULT_SOUND))

func apply_audio() -> void:
	gain(&"Ambience",ambience)
	gain(&"Music",music)
	gain(&"SFX",effects)

func write() -> Error:
	config.set_value("camera","guide_entries",guide)
	config.set_value("camera","assist_outdoors",assist)
	config.set_value("graphics","distance",distance)
	config.set_value("audio","ambience",ambience)
	config.set_value("audio","effects",effects)
	config.set_value("audio","music",music)
	return config.save(FILE)
