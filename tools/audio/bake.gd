extends SceneTree
## Import prepared recordings without requiring an editor scan on launch.
## Source credits, checksums and cut points live alongside prepare_world.py.
const OUT := "res://room_3d/audio/"
const RATE := 24000
const VARIANTS := 6
const STEP_PITCH := 1.025
const STEP_VARIATION_DB := 1.4
const FLOORS := ["stone","wood","grass","rug"]
const BIRDS := ["blackbird_0","blackbird_1","blackbird_2","blackbird_3",
	"robin_0","robin_1","robin_2","robin_3"]
var folder := ""

func _initialize() -> void:
	_import_clips(["wind","leaves","river","rain"],BIRDS,FLOORS)

func _load_wav(label: String, stereo: bool) -> AudioStreamWAV:
	var path := folder.path_join(label+".wav")
	var clip := AudioStreamWAV.load_from_file(path)
	if not clip or clip.stereo!=stereo or clip.mix_rate!=RATE or clip.get_length()<=0:
		push_error("Invalid prepared recording "+path)
		return null
	if stereo:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = roundi(clip.get_length()*clip.mix_rate)
	return clip

func _import_clips(loops: Array, cues: Array, floors: Array) -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("Run prepare_world.py first, then pass -- <prepared WAV directory>")
		quit(1)
		return
	folder = args[0]
	# Validate all source files before replacing any playable resources.
	var clips := {}
	for label in loops+cues:
		clips[label] = _load_wav(label,label in loops)
		if not clips[label]:
			quit(1)
			return
	for material in floors:
		var steps := AudioStreamRandomizer.new()
		steps.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		steps.random_pitch = STEP_PITCH
		steps.random_volume_offset_db = STEP_VARIATION_DB
		for index in VARIANTS:
			var contact := _load_wav(material+"_"+str(index),false)
			if not contact:
				quit(1)
				return
			steps.add_stream(index,contact)
		clips[material] = steps
	for label in clips:
		var result := ResourceSaver.save(clips[label],OUT+label+".res")
		print(label," ",error_string(result))
		if result!=OK:
			quit(1)
			return
	quit()
