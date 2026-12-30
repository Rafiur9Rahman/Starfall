extends Node
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")

const CUE_DIR = "res://room_3d/expeditions/shared/cues/"

const SUNSET = preload("res://room_3d/expeditions/shared/audio/moon.res")
const CONTEST = preload("res://room_3d/expeditions/shared/audio/dance.res")
const VOLUME = {"menu":-14,"equip":-12,"tell":-13,"win":-6,"defeat":-8,"heal":-10,"start":-8,"break":-10,"lock":-15,"jump":-11,"step":-10,"slash":-9,"roll":-9,"water":-9,"paper":-9,"toss":-14,"land":-11,"drum":-9,"snap":-8,"boom":-9,"hurt":-7,"bounce":-13,"thunder":-8,"howl":-12,"soul":-14,"slow":-13,"rewind":-13,"organ":-15,"chime":-9,"tick":-13,"tock":-11,"pincer":-7,"fracture":-7,"align":-10,
	"surge":-10,"needle":-6,"shear":-11,"arcwind":-10,"fizz":-8,"rising":-13,"feed":-9,"skyfall":-4.5}
const SWORD_CUES=["surge","needle","shear","arcwind","fizz","rising","feed","skyfall"]
var themes=AudioStreamPlayer.new()
var pool=[]
var clips={}
var number=0

func _ready():
	for key in VOLUME:
		clips[key]=load(CUE_DIR+key+".wav")
	for j in 12:
		var voice=AudioStreamPlayer.new()
		voice.bus="SFX"
		add_child(voice)
		pool.append(voice)
	themes.bus=&"Music"
	add_child(themes)
	themes.finished.connect(_loop)
	theme(false)
	refresh()

func _loop():
	if DisplayServer.get_name()=="headless":return
	if TrialPrefs.music_on: themes.play()

func theme(fight:bool):
	var file=CONTEST if fight else SUNSET
	if themes.stream==file and themes.playing:return
	themes.stop()
	themes.stream=file
	themes.volume_db=-11.5 if fight else -12.8
	_loop()

func refresh():
	AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"),not TrialPrefs.sound_on)
	themes.stream_paused=not TrialPrefs.music_on
	if TrialPrefs.music_on and not themes.playing:_loop()

func play(id:String,pitch:float):
	if TrialPrefs.sound_on and clips.has(id):
		# Keep the wind-up in sync if the player opens the pause menu.
		for check in pool.size():
			if not pool[number].stream_paused:break
			number=(number+1)%pool.size()
		var voice=pool[number]
		number=(number+1)%pool.size()
		voice.stream_paused=false
		voice.set_meta("cue",id)
		voice.stream=clips[id]
		voice.pitch_scale=pitch
		voice.volume_db=VOLUME[id]
		voice.play()

func pause_blade(paused):
	for voice in pool:
		if voice.get_meta("cue","") in SWORD_CUES and (voice.playing or voice.stream_paused):
			voice.stream_paused=paused

func clear_blade(charging_only=false):
	for voice in pool:
		var cue=voice.get_meta("cue","")
		if cue in SWORD_CUES and (not charging_only or cue in ["rising","feed","surge","shear"]):
			voice.stop()
			voice.stream_paused=false
			voice.set_meta("cue","")

func stop_all():
	themes.stop()
	themes.stream=null
	for voice in pool:
		voice.stop()
		voice.stream=null
