extends RefCounted
## Starfall's two-note horse call. The workshop has no ownership or save logic.
const RATE := 22050
const LENGTH := .72
const LOW := 740.
const HIGH := 1108.73
static var calls := {}
# A breath, a short rising grace note and a longer answer. Keep a little
# headroom in the sample as well as in the effects mix. One copy per cue.
static func sound(returning: bool) -> AudioStreamWAV:
	if calls.has(returning):
		return calls[returning]
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	var data := PackedByteArray()
	var frames := roundi(RATE*LENGTH)
	data.resize(2*frames)
	var phase := 0.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1220
	for i in frames:
		var t := float(i)/RATE
		var lead := smoothstep(.14,.27,t)
		var note := lerpf(LOW,HIGH,1.-lead if returning else lead)
		var pitch := note*(.90+.10*smoothstep(0.,.08,t)+.005*sin(34.*t)-.047*smoothstep(.52,.68,t))
		var attack := smoothstep(.0,.055,t)*(1.-smoothstep(.15,.22,t))
		var answer := smoothstep(.19,.245,t)*(1.-smoothstep(.41,LENGTH,t))
		phase += TAU*pitch/RATE
		var level := .62*attack+.77*answer
		var value := sin(phase)+.052*sin(phase*2.)+rng.randf_range(-.014,.014)
		data.encode_s16(i*2,roundi(24576.*level*value))
	wave.data = data
	calls[returning] = wave
	return wave
