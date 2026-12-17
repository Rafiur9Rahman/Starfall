extends SceneTree
## Import the prepared CC0 recordings as native resources so F5 and the
## command launcher both work without an editor import or a network call.
const OUT := "res://room_3d/audio/"
const LOOPS := ["market","tavern"]
const CUES := ["alto","tenor","bass","bright","belfry","anvil","drum"]
const RATE := 24000

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("Run prepare_town.py first, then pass -- <prepared WAV directory>")
		quit(1)
		return
	var clips := {}
	for label in LOOPS+CUES:
		var path := args[0].path_join(label+".wav")
		var clip := AudioStreamWAV.load_from_file(path)
		if not clip or clip.mix_rate!=RATE or clip.stereo!=(label in LOOPS) or clip.get_length()<=0:
			push_error("Invalid prepared clip "+path)
			quit(1)
			return
		if label in LOOPS:
			clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
			clip.loop_end = roundi(clip.get_length()*clip.mix_rate)
		clips[label] = clip
	for label in clips:
		var result := ResourceSaver.save(clips[label],OUT+label+".res")
		print(label," ",error_string(result))
		if result!=OK:
			quit(1)
			return
	quit()
