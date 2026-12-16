extends TextureRect
## Small, independent highlights on the title illustration. Coordinates below
## are in source pixels. Follow the same centre crop as KEEP_ASPECT_COVERED.
const PANES := [
	Rect2(795, 153, 104, 122), Rect2(930, 168, 95, 116),
	Rect2(794, 296, 108, 141), Rect2(931, 311, 93, 82),
]
const STARS := [Vector2(1161, 558), Vector2(1122, 580), Vector2(1187, 532),
	Vector2(1277, 721), Vector2(1054, 96), Vector2(1122, 166)]
const CANDLES := [Vector2(1628, 460), Vector2(1568, 542)]
const DROPS_PER_PANE := 8
const RAIN_SPEED := 270.0
const RAIN_LENGTH := 14.0
const RAIN_INK := Color("#a6dfff77")
const SPARKLE_PERIOD := 4.8
const SPARKLE_RADIUS := 10.0
const GLOW_RADIUS := 58
const FLICKER_HZ := 1.15
const UPDATE_HZ := 30
var _time := 0.0
var _light := GradientTexture2D.new()

func _ready() -> void:
	_light.fill = GradientTexture2D.FILL_RADIAL
	_light.fill_from = Vector2(0.5, 0.5)
	_light.fill_to = Vector2(1, 0.5)
	_light.gradient = Gradient.new()
	_light.gradient.colors = PackedColorArray([Color("#ffba47"), Color("#ff790000")])
	set_process(not Settings.reduced_motion)

func _process(delta: float) -> void:
	var previous := floori(_time * UPDATE_HZ)
	_time += delta
	if floori(_time * UPDATE_HZ) != previous:
		queue_redraw()

func _draw() -> void:
	if Settings.reduced_motion:
		return
	var ratio := size / texture.get_size()
	var zoom := maxf(ratio.x, ratio.y)
	draw_set_transform((size - texture.get_size() * zoom) * 0.5, 0, Vector2.ONE * zoom)
	for pane: Rect2 in PANES:
		for i in DROPS_PER_PANE:
			var progress := (_time * RAIN_SPEED / pane.size.y) + float(i) / DROPS_PER_PANE
			var x := posmod(hash(Vector3i(int(pane.position.x), i, floori(progress))), int(pane.size.x))
			var drop := pane.position + Vector2(x, floorf(fposmod(progress, 1) * pane.size.y))
			draw_line(drop, drop + Vector2.DOWN * minf(RAIN_LENGTH, pane.end.y - drop.y), RAIN_INK, 2)
	for i in STARS.size():
		var phase := _time / SPARKLE_PERIOD + float(i) / STARS.size()
		var pulse := pow(maxf(0, cos(TAU * phase)), 12)
		var centre: Vector2 = STARS[i]
		for axis in [Vector2.DOWN, Vector2.RIGHT]:
			var ray: Vector2 = axis * SPARKLE_RADIUS * pulse
			draw_line(centre - ray, centre + ray, Color(Color.WHITE, pulse), 2)
	for candle: Vector2 in CANDLES:
		var glow := 0.14 + 0.07 * sin(_time * TAU * FLICKER_HZ + candle.x)
		draw_texture_rect(_light, Rect2(candle, Vector2.ZERO).grow(GLOW_RADIUS), false, Color(Color.WHITE, glow))
