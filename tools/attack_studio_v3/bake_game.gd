extends SceneTree
## Run from the root project after make_sound.py and bake_game.py.
const SOURCE := "res://tools/attack_studio_v3/Captures/game/"
const DEST := "res://room_3d/audio/combat/"
const RATE := 48000
const BYTES_PER_FRAME := 4

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	var count := 0
	for file in DirAccess.get_files_at(SOURCE):
		if file.get_extension() != "pcm":
			continue
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = RATE
		stream.stereo = true
		stream.data = FileAccess.get_file_as_bytes(SOURCE+file)
		if file == "hold.pcm":
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = stream.data.size()/BYTES_PER_FRAME
		var path := DEST+file.get_basename()+".res"
		if ResourceSaver.save(stream,path) != OK or load(path).data != stream.data:
			push_error("Cannot verify "+path)
			quit(1)
			return
		count += 1
	print("Verified %d stereo PCM resources" % count)
	quit(0 if count == 15 else 1)
