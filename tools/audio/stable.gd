extends "res://tools/audio/bake.gd"
## Prepare the single CC0 horse snort as described in room_3d/audio/SOURCES.md.
func _initialize() -> void:
	_import_clips([],["snort"],[])
