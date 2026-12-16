extends Node2D
## All coordinates follow the shop's native pixel grid. Only the small pools
## of light are additive. The painted sign stays opaque and behind actors.

const ANIMATION_HZ := 18.0
const GLOW_SIZE := 64
const AMBER := Color(1.0, 0.46, 0.12)
const COBALT := Color(0.18, 0.44, 1.0)
const LENS := Vector2(171, 82)
const LENS_PERIOD := 4.8
const GLINT_DURATION := 0.65
const FLAME_POINTS := [
	Vector2(135, 70), Vector2(141, 72), Vector2(68, 114),
	Vector2(42, 16), Vector2(34, 27),
]
const LANTERN := Vector2(304, 108)
const MAP_LAMP := Vector2(235, 40)
const WARM_RADIUS := Vector2(24, 21)
const FLICKER_RATE := 6.0
const FLICKER_AMOUNT := 0.045

## Clear glass between mullions. The notice board covers the lower right pane.
const PANES := [
	Rect2i(96, 9, 12, 35), Rect2i(112, 9, 12, 35),
	Rect2i(145, 9, 12, 35), Rect2i(161, 9, 12, 35),
	Rect2i(194, 9, 12, 35), Rect2i(211, 9, 12, 14),
]
const RAIN_SPEED := 35.0
const DROP_LENGTH := 4
const DROP_SPACING := 9
const RAIN_INK := Color(0.50, 0.77, 1.0, 0.31)
const MOTE_ORIGINS := [
	Vector2(117, 79), Vector2(148, 69), Vector2(182, 89),
	Vector2(198, 78), Vector2(73, 118), Vector2(294, 121),
	Vector2(283, 145), Vector2(252, 88), Vector2(62, 61),
]
const MOTE_RISE := 24.0
const MOTE_SWAY := 4.0
const MOTE_PERIOD := 7.0

var sign_anchor: Vector2
var _light := Node2D.new()
var _glow := GradientTexture2D.new()
var _elapsed := 0.0
var _open := false
var _standing_feet := PackedVector2Array()

func set_standing_feet(feet: PackedVector2Array) -> void:
	if feet != _standing_feet:
		_standing_feet = feet
		queue_redraw()

func _ready() -> void:
	# Reuse one falloff texture across all emitters, with no viewport pass.
	_glow.width = GLOW_SIZE
	_glow.height = GLOW_SIZE
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1, 0.5)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0, 0.32, 0.7, 1])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.52),
		Color(1, 1, 1, 0.11), Color(1, 1, 1, 0)])
	_glow.gradient = fade
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = additive
	_light.draw.connect(_draw_light)
	add_child(_light)
	EventBus.shop_open_changed.connect(_set_open)
	EventBus.reduced_motion_changed.connect(_set_still)
	_set_open(GameState.campaign != null and GameState.campaign.flags.get("shop_open", false))
	_set_still(Settings.reduced_motion)

func _set_open(value: bool) -> void:
	_open = value
	queue_redraw()
	_light.queue_redraw()

func _set_still(value: bool) -> void:
	set_process(not value)
	_light.queue_redraw()

func _process(delta: float) -> void:
	var previous := floori(_elapsed * ANIMATION_HZ)
	_elapsed += delta
	if floori(_elapsed * ANIMATION_HZ) != previous:
		_light.queue_redraw()

func _pool(center: Vector2, radius: Vector2, ink: Color, strength: float) -> void:
	_light.draw_texture_rect(_glow, Rect2(center - radius, radius * 2), false, Color(ink, strength))

func _draw_light() -> void:
	var still := Settings.reduced_motion
	var time := 0.0 if still else _elapsed
	for sill: Vector2 in [Vector2(110, 43), Vector2(159, 43), Vector2(200, 43)]:
		_pool(sill, Vector2(24, 44), COBALT, 0.19)
		_pool(sill + Vector2(-5, 26), Vector2(27, 13), COBALT, 0.13)
	if not still:
		_rain(time)
		_motes(time)
	for i in FLAME_POINTS.size():
		var tip: Vector2 = FLAME_POINTS[i]
		var phase := time * FLICKER_RATE + i * TAU / FLAME_POINTS.size()
		var flicker := sin(phase) + 0.5 * sin(phase * 2.7)
		_pool(tip, WARM_RADIUS, AMBER, 0.24 + FLICKER_AMOUNT * flicker)
		_pool(tip, Vector2(6, 8), AMBER, 0.24)
		var spark := tip + Vector2(round(sin(phase)), -2 - round(flicker))
		_light.draw_rect(Rect2(spark, Vector2(1, 3)), Color(1, 0.72, 0.24, 0.6))
	_pool(LANTERN, Vector2(40, 38), AMBER, 0.31 + FLICKER_AMOUNT * sin(time * FLICKER_RATE))
	_pool(MAP_LAMP, WARM_RADIUS, AMBER, 0.19)
	_pool(sign_anchor, Vector2(28, 16), Color("55f6c2") if _open else AMBER, 0.095)
	var phase := fposmod(time, LENS_PERIOD)
	_pool(LENS, Vector2(24, 19), Color("866aff"), 0.32 + 0.05 * cos(phase * TAU / LENS_PERIOD))
	if phase < GLINT_DURATION:
		var gleam := 1.0 if still else sin(PI * phase / GLINT_DURATION)
		var point := LENS + Vector2(-2, -3)
		var silver := Color(0.73, 0.94, 1, gleam * 0.8)
		_light.draw_rect(Rect2(point - Vector2(2, 0), Vector2(5, 1)), silver)
		_light.draw_rect(Rect2(point - Vector2(0, 2), Vector2(1, 5)), silver)

func _rain(time: float) -> void:
	for pane: Rect2i in PANES:
		for i in ceili(float(pane.size.y) / DROP_SPACING):
			var travel := time * RAIN_SPEED + i * DROP_SPACING + pane.position.x
			var cycle := floori(travel / pane.size.y)
			# Pick a fresh column on each pass without advancing game RNG.
			var x := posmod(hash(Vector3i(pane.position.x, i, cycle)), pane.size.x)
			var y := floori(travel) % pane.size.y
			var top := pane.position + Vector2i(x, y)
			var height := mini(DROP_LENGTH, pane.end.y - top.y)
			_light.draw_rect(Rect2(Vector2(top), Vector2(1, height)), RAIN_INK)

func _motes(time: float) -> void:
	for i in MOTE_ORIGINS.size():
		var phase := fposmod(time / MOTE_PERIOD + float(i) / MOTE_ORIGINS.size(), 1.0)
		var offset := Vector2(MOTE_SWAY * sin(phase * TAU + i), -MOTE_RISE * phase)
		var origin: Vector2 = MOTE_ORIGINS[i]
		_light.draw_rect(Rect2((origin + offset).round(), Vector2.ONE),
			Color(1, 0.78, 0.41, 0.49 * sin(phase * PI)))

## Hand-cut 3×5 brass lettering. Each row uses the low three bits as pixels.
const GLYPHS := {
	"C": [7, 4, 4, 4, 7], "L": [4, 4, 4, 4, 7], "O": [7, 5, 5, 5, 7],
	"S": [7, 4, 7, 1, 7], "E": [7, 4, 6, 4, 7], "D": [6, 5, 5, 5, 6],
	"P": [7, 5, 7, 4, 4], "N": [5, 7, 7, 7, 5],
}
const IRON := Color("211323")
const BRASS := Color("b47736")
const GOLD := Color("f1b960")
const LETTER_ADVANCE := 4
const SHADOW_EDGE := Color(0.05, 0.02, 0.11, 0.24)
const SHADOW_CORE := Color(0.04, 0.01, 0.09, 0.37)

func _draw() -> void:
	# Pixel steps keep the boot contact sharp even at integer camera zoom.
	for foot in _standing_feet:
		draw_rect(Rect2(foot + Vector2(-8, -2), Vector2(16, 3)), SHADOW_EDGE)
		draw_rect(Rect2(foot + Vector2(-6, -3), Vector2(12, 5)), SHADOW_EDGE)
		draw_rect(Rect2(foot + Vector2(-4, -2), Vector2(8, 3)), SHADOW_CORE)
	draw_set_transform(sign_anchor)
	# A wrought bracket, turned post and two short hanging chains.
	draw_rect(Rect2(-13, 4, 36, 3), Color(0.06, 0.03, 0.10, 0.39))
	draw_rect(Rect2(15, 2, 7, 4), IRON)
	draw_rect(Rect2(16, 2, 5, 1), BRASS)
	draw_rect(Rect2(17, -21, 3, 23), IRON)
	draw_rect(Rect2(17, -19, 1, 21), BRASS)
	draw_rect(Rect2(-14, -18, 35, 3), IRON)
	draw_rect(Rect2(-13, -18, 33, 1), BRASS)
	draw_rect(Rect2(16, -21, 5, 2), BRASS)
	draw_rect(Rect2(18, -23, 1, 5), GOLD)
	for x in [-11, 11]:
		draw_rect(Rect2(x - 1, -16, 3, 7), IRON)
		draw_rect(Rect2(x, -16, 1, 6), BRASS)
		draw_rect(Rect2(x, -15, 1, 1), GOLD)
		draw_rect(Rect2(x, -12, 1, 1), GOLD)
	# Clipped corners, lower bevel, enamel inset and rivets.
	draw_rect(Rect2(-14, -11, 29, 15), IRON)
	draw_rect(Rect2(-16, -9, 33, 11), IRON)
	draw_rect(Rect2(-14, -10, 29, 12), BRASS)
	draw_rect(Rect2(-15, -9, 31, 10), BRASS)
	draw_rect(Rect2(-13, -10, 27, 1), GOLD)
	draw_rect(Rect2(-14, -9, 29, 10), Color("0b3b39") if _open else Color("511e34"))
	draw_rect(Rect2(-13, -9, 27, 1), IRON)
	for x in [-14, 14]:
		draw_rect(Rect2(x, -5, 1, 2), GOLD)
	var word := "OPEN" if _open else "CLOSED"
	var ink := Color("adffda") if _open else Color("ffe3a2")
	var left := -floori(word.length() * LETTER_ADVANCE * 0.5) + 1
	for i in word.length():
		var rows: Array = GLYPHS[word[i]]
		for y in rows.size():
			for x in 3:
				if rows[y] & (4 >> x):
					draw_rect(Rect2(left + i * LETTER_ADVANCE + x, y - 6, 1, 1), ink)
