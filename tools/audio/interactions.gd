extends "res://tools/audio/bake.gd"
## The hearth loops in stereo. Each interaction is an individual recording.
const OBJECTS := ["hinge","shut","locked","seat","lid","coins","keys","bell","paper","pour","strike"]

func _initialize() -> void:
	_import_clips(["hearth"],OBJECTS,[])
