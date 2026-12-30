extends RefCounted
## These are scoped to a single visit. They never write the adventure profile.
static var reduced_motion := false
static var sound_on := true
static var music_on := true
static var rumble := true
static var guided := true

static func begin() -> void:
	reduced_motion = Settings.reduced_motion
	sound_on = not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX"))
	music_on = not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music"))
	rumble = true
	guided = true
