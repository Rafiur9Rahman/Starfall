extends RefCounted
## Original stereo 48 kHz movement and contact stems on the live SFX bus.
const Score := preload("res://room_3d/expeditions/shared/combat_score.gd")
const CUTS := [preload("res://room_3d/audio/combat/single_cut.res"),
	preload("res://room_3d/audio/combat/twin_cut.res"),preload("res://room_3d/audio/combat/crosscut.res")]
const BACK := preload("res://room_3d/audio/combat/willow_shot.res")
const BOX := preload("res://room_3d/audio/combat/willow_call.res")
const SPELL := preload("res://room_3d/audio/combat/starbolt.res")
const DRONE := preload("res://room_3d/audio/combat/hold.res")
const HIT := [preload("res://room_3d/audio/combat/hit_1.res"),
	preload("res://room_3d/audio/combat/hit_2.res"),preload("res://room_3d/audio/combat/hit_3.res")]
const GUARD := [preload("res://room_3d/audio/combat/block_1.res"),
	preload("res://room_3d/audio/combat/block_2.res"),preload("res://room_3d/audio/combat/block_3.res")]
const ARROW := preload("res://room_3d/audio/combat/willow_shot_hit.res")
const BURST := preload("res://room_3d/audio/combat/starbolt_hit.res")
const RANGE := 30.
const NEAR := 6.
const GAIN := -5.
var motion := AudioStreamPlayer3D.new()
var sustain := AudioStreamPlayer3D.new()
var strike := AudioStreamPlayer3D.new()
var gain := 0.
var last_serial := -1
var playing := false
var contacts := 0

func _init(actor:Node3D) -> void:
	for voice in [motion,sustain,strike]:
		voice.bus = &"SFX"
		voice.volume_db = GAIN
		voice.max_distance = RANGE
		voice.unit_size = NEAR
		actor.add_child(voice)
	strike.top_level = true
	strike.max_polyphony = 3
	sustain.stream = DRONE

func close() -> void:
	for voice in [motion,sustain,strike]:
		if is_instance_valid(voice):
			voice.stop()
			voice.queue_free()

func reset_loaner() -> void:
	silence()
	strike.stop()
	contacts = 0
	last_serial = -1

func silence() -> void:
	motion.stop()
	sustain.stop()
	playing = false
	gain = 0.

func technique(f,id:int,pitch:float) -> void:
	motion.stop()
	motion.stream = CUTS[id%3] if f.gear==Score.SWORD else (BACK if f.gear==Score.BOW else SPELL)
	motion.pitch_scale = pitch
	var impact:float = [40.,Score.ARROW_FREE,Score.CAST][f.gear]
	motion.play(maxf(0.,impact/Score.FPS-f.arts.Book.CONTACT[id]*pitch))

func follow(f,nearby:bool,dt:float) -> void:
	if nearby and f.arts and f.arts.busy:
		sustain.stop()
		playing = false
		return
	var hum:bool = nearby and f.gear==Score.STAFF and f.state==f.State.HELD
	gain = move_toward(gain,1. if hum else 0.,dt*(8. if hum else 6.))
	if gain>0 and nearby:
		sustain.volume_db = GAIN+linear_to_db(gain)
		if not sustain.playing:
			sustain.play()
	else:
		sustain.stop()
	var run:bool = nearby and f.state in [f.State.EQUIP,f.State.STOW,f.State.STRIKE,f.State.DRAW,f.State.RELEASE]
	if not run:
		motion.stop()
		playing = false
		return
	var track:AudioStreamWAV
	if f.gear==Score.SWORD:
		# All three takes share an opening until the branch closes.
		var open:bool = f.steps<3 and f.frame<=Score.JOIN[f.steps-1]
		track = CUTS[2 if open else f.steps-1]
	elif f.gear==Score.BOW:
		track = BOX if f.item_box else BACK
	else:
		track = SPELL
	if not playing or motion.stream!=track or last_serial!=f.serial:
		motion.stop()
		motion.pitch_scale = 1.
		motion.stream = track
		motion.play(f.frame/Score.FPS)
		playing = true
		last_serial = f.serial

func contact(kind:int,cut:int,blocked:bool,at:Vector3) -> void:
	strike.global_position = at
	strike.stream = GUARD[cut] if blocked else (HIT[cut] if kind==Score.SWORD else (ARROW if kind==Score.BOW else BURST))
	strike.play()
	contacts += 1
