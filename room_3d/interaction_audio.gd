extends RefCounted
## Listen to the completed animation and the local wallet. The same code
## observes solo play, the host and the poses interpolated by a guest.
signal played(cue: String)
const GREETINGS := {"mara":"alto","toma":"tenor","desk":"bass","registrar":"bright"}
const GREETING_DB := -11.0
const GREETING_COOLDOWN_MS := 12000
var _next_greeting := {}
const Whistle := preload("res://room_3d/horse_whistle.gd")
const WHISTLES := ["call","recall"]
const CLIPS := {
	"snort":preload("res://room_3d/audio/snort.res"),
	"duck":preload("res://room_3d/audio/duck.res"),
	"beat":preload("res://room_3d/audio/beat.res"),
	"clop":preload("res://room_3d/audio/clop.res"),
	"turf":preload("res://room_3d/audio/turf.res"),
	"forge":preload("res://room_3d/audio/anvil.res"),
	"alto":preload("res://room_3d/audio/alto.res"),
	"tenor":preload("res://room_3d/audio/tenor.res"),
	"bass":preload("res://room_3d/audio/bass.res"),
	"bright":preload("res://room_3d/audio/bright.res"),
	"hinge":preload("res://room_3d/audio/hinge.res"),
	"shut":preload("res://room_3d/audio/shut.res"),
	"seat":preload("res://room_3d/audio/seat.res"),
	"locked":preload("res://room_3d/audio/locked.res"),
	"lid":preload("res://room_3d/audio/lid.res"),
	"coins":preload("res://room_3d/audio/coins.res"),
	"keys":preload("res://room_3d/audio/keys.res"),
	"bell":preload("res://room_3d/audio/bell.res"),
	"paper":preload("res://room_3d/audio/paper.res"),
	"pour":preload("res://room_3d/audio/pour.res"),
	"strike":preload("res://room_3d/audio/strike.res")
}
const GAINS_DB := {"snort":-10.,"call":-15.,"recall":-15.,"duck":-18.0,"beat":-12.0,"turf":-15.0,"clop":-14.0,"forge":-13.0,"hinge":-13.0,"shut":-10.0,"seat":-15.0,"locked":-14.0,
	"lid":-13.0,"coins":-16.0,"keys":-16.0,"bell":-20.0,"paper":-14.0,"pour":-12.0,"strike":-16.0}
const ACTIONS := {"duck":"duck","beat":"beat","anvil":"forge","bouquet":"paper","easel":"paper","loom":"paper",
	"key":"keys","stay":"keys","change_room":"keys","return":"keys","bell":"bell",
	"locked":"locked","light_beacon":"strike","candle":"strike","plant":"pour","book":"paper","shelf":"paper","service":"pour","press":"paper"}
const LIMIT := 6
const WEIGHT_ON_SEAT := .58
const NEAR := 1.8
const RANGE := 11.0
const PITCH_VARIATION := .035
var _room
var _voices: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()
var _story
var _coins := 0
var _public_swing := 0.0
var _door := 0.0
var _angles := PackedFloat32Array()
var _loaded := {}
var _lid := false

func build(room) -> void:
	_room = room

func play(cue: String, pitch := 1.0, gain := 1.0) -> void:
	if not _room.town.sound.enabled or gain<=0 or (not CLIPS.has(cue) and cue not in WHISTLES):
		return
	var voice: AudioStreamPlayer
	for node in _voices:
		if not node.playing:
			voice = node
			break
	if not voice:
		if _voices.size()<LIMIT:
			voice = AudioStreamPlayer.new()
			voice.name = "Interaction"+str(_voices.size())
			voice.bus = &"SFX"
			_room.add_child(voice)
			_voices.append(voice)
		else:
			voice = _voices.pop_front()
			_voices.append(voice)
	voice.stream = Whistle.sound(cue=="recall") if cue in WHISTLES else CLIPS[cue]
	# Keep the actors' natural intonation. Randomise only the Foley.
	voice.pitch_scale = pitch if not GAINS_DB.has(cue) else pitch*_rng.randf_range(1.0-PITCH_VARIATION,1.0+PITCH_VARIATION)
	voice.volume_db = GAINS_DB.get(cue,GREETING_DB)+linear_to_db(gain)
	voice.play()
	played.emit(cue)

func _near(at: Vector3) -> float:
	return 1.0-smoothstep(NEAR,RANGE,at.distance_to(_room.actor.position))

func action(which: String) -> void:
	if which=="bell":
		if not _room.outside and not _room.in_guild and not _room.in_tavern and not _room.lodge.upstairs(_room.actor.position):
			play("bell",1.0,_near(_room.Lodging.BELL))
	elif ACTIONS.has(which):
		play(ACTIONS[which])

func encore(choice: String) -> void:
	if choice.is_empty() or Time.get_ticks_msec()<_next_greeting.get("encore",0):
		return
	play(choice,.92,.82)
	_next_greeting.encore = Time.get_ticks_msec()+GREETING_COOLDOWN_MS

func greet(who: String) -> void:
	var now := Time.get_ticks_msec()
	if GREETINGS.has(who) and now>=_next_greeting.get(who,0):
		play(GREETINGS[who])
		_next_greeting[who] = now+GREETING_COOLDOWN_MS

func page(which: String) -> void:
	greet(which)
	if which=="chest":
		if not _lid:
			play("lid")
			_lid = true
	else:
		action(which)

func close_chest() -> void:
	if _lid:
		play("shut",1.27,.64)
		_lid = false

func _swing(previous: float, amount: float, at: Vector3, pitch: float) -> void:
	if previous==0.0 and amount>0.0:
		play("hinge",pitch,_near(at))
	elif previous>0.0 and amount==0.0:
		play("shut",pitch,_near(at))

func _furniture(body, loaded: Dictionary) -> void:
	var id: int = body.get_instance_id()
	var resting: bool = body.rest_left>0
	var weight: bool = resting or body.sit_amount>=WEIGHT_ON_SEAT
	loaded[id] = weight
	if weight==_loaded.get(id,weight) or not _room.lodge.same_space(body,_room):
		return
	var gain := 1.0 if body==_room else .65*_near(body.actor.position)
	play("seat",.82 if resting else (1.0 if weight else 1.14),gain if weight else gain*.62)

func advance() -> void:
	if not _room.town.sound.enabled:
		return
	var online: bool = _room.party and _room.party.active
	if not online and not _room._solo_running:
		return
	var first: bool = _story!=_room.story
	var amount: float = _room.passage.amount
	var angles: PackedFloat32Array = _room.lodge.angles
	if not first:
		if _room.story.coins!=_coins:
			play("coins",1.04 if _room.story.coins>_coins else .92)
		_swing(_public_swing,_room.portal.swing,_room.actor.position,.93)
		if not _room.in_guild and not _room.shop_id and not _room.in_tavern:
			var wall: Vector3 = _room.Passage.OUTSIDE if _room.outside else _room.Passage.INSIDE
			if _room.outside or is_zero_approx(_room.actor.position.y):
				_swing(_door,amount,wall,.94)
			elif _room.lodge.upstairs(_room.actor.position):
				var bedroom: int = _room.lodge.bedroom(_room.actor.position)
				for i in angles.size():
					if bedroom<0 or bedroom==i:
						_swing(_angles[i],angles[i],_room.lodge.house.doors[i],1.12)
	_story = _room.story
	_coins = _story.coins
	_door = amount
	_public_swing = _room.portal.swing
	if _angles!=angles:
		_angles = angles.duplicate()
	var loaded := {}
	if online:
		for member in _room.party.play.members.values():
			_furniture(member.body,loaded)
	else:
		_furniture(_room,loaded)
	_loaded = loaded
