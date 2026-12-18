extends SceneTree
## Original pocket-sized sound effects. Rebuild with --headless --script
## res://tools/audio/foley.gd. No synthesis on the gameplay thread.
const OUT := "res://room_3d/audio/"
const RATE := 24000
const PEAK := .74
const SEED := 347081
const NOTES := ["duck","beat","clop","turf"]
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	for sound in NOTES:
		rng.seed = SEED+NOTES.find(sound)
		var frames := PackedFloat32Array()
		frames.resize(int(RATE*(.67 if sound in ["duck","beat"] else .146)))
		var peak := 0.0
		for i in frames.size():
			var t := float(i)/RATE
			var s := sample(sound,t)
			frames[i] = s
			peak = maxf(peak,absf(s))
		if peak<=0.0:
			quit(1)
			return
		var bytes := PackedByteArray()
		bytes.resize(frames.size()*2)
		for i in frames.size():
			bytes.encode_s16(i*2,roundi(frames[i]*PEAK*32767/peak))
		var clip := AudioStreamWAV.new()
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate = RATE
		clip.data = bytes
		var err := ResourceSaver.save(clip,OUT+sound+".res")
		print(sound," ",error_string(err))
		if err:
			quit(1)
			return
		if "--listen" in OS.get_cmdline_user_args():
			clip.save_to_wav("user://"+sound+".wav")
	quit()

func sample(sound: String, t: float) -> float:
	match sound:
		"turf","clop":
			return _hoof(t,sound=="turf")
		"duck":
			return _duck(t,.235,1.0)+.7*_duck(t-.316,.17,.85)
		"beat":
			return _tap(t,330)+.8*_tap(t-.16,293.6)+.49*_tap(t-.452,165)
	return 0.0

func _hoof(t: float, soft: bool) -> float:
	# Paired rim and centre impacts, damp the high shell on turf.
	var force := 1.0 if not soft else .26
	var centre := maxf(0,t-.013)
	var shell := sin(TAU*t*718)+.43*sin(TAU*t*1132)
	var ground := sin(TAU*t*178)*exp(-t*53)+sin(TAU*centre*108)*exp(-centre*34)
	var scatter := rng.randf_range(-1,1)*(.49*exp(-t*112)+.46*exp(-centre*85))
	return smoothstep(0,.0013,t)*(ground+.72*scatter+force*shell*exp(-t*65))*(1-smoothstep(.10,.146,t))

func _duck(t: float, length: float, pitch: float) -> float:
	# Slow lip closure at the tail, with a rough buzz through the middle.
	if t<0 or t>=length:
		return 0.0
	var u := t/length
	var angle := TAU*pitch*(t*(293.0-72.0*u)+.021*sin(TAU*36*t)-.97*exp(-t*59))
	var breath := rng.randf_range(-1,1)*.086
	var env := smoothstep(0,.012,t)*(1.0-smoothstep(.37,1,u))
	var vowel := .3*sin(angle)+.37*sin(2*angle)+sin(3*angle)+.49*sin(4*angle)
	return env*(breath+vowel+.19*sin(angle*6)*sin(PI*u))*(1+.08*sin(184*t))

func _tap(t: float, hz: float) -> float:
	if t<0.0 or t>.20:
		return 0.0
	var a := TAU*hz*t
	var knock := .78*sin(a)*exp(-35*t)+.47*sin(a*2.76)*exp(-55*t)
	return smoothstep(0,.001,t)*(knock+exp(-134*t)*rng.randf_range(-1.18,1.18))
