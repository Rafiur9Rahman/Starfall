extends Node3D
## Floor lighting is live. The fine highlights painted onto furnishings
## stay unlit to avoid double exposure near a candle.
const AMBIENT := 0.665
const MOONLIGHT := 0.355
const FLAME := Color("ff8732")
const MAGIC := Color("ac66ff")
const GLOW_FREQUENCY := 2.6
const SPARKS := 14
const SPARK_SPEED := 0.64
const SPARK_HEIGHT := 102.0
const EMBER_ORIGIN := Vector2(1592, 443)
const FIRE_DEPTH := 515.0
const FLICKER := 0.16
const HALO := 0.13

var pools: Array[OmniLight3D] = []
var strengths: Array[float] = []
var glows: Array[Sprite3D] = []
var sparks: Array[Sprite3D] = []
var elapsed := 0.0
var room

func build(m) -> void:
	room = m
	name = "RainAndFirelight"
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("150d1f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = AMBIENT
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	add_child(moon)
	moon.name = "WindowLight"
	moon.rotation_degrees = Vector3(-61,-147,0)
	moon.light_color = Color("ebefff")
	moon.light_energy = MOONLIGHT
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 44.0
	moon.shadow_opacity = 0.85
	moon.shadow_normal_bias = 0.35
	_pool(1590, 508, 80, FLAME, 4.0, 0.9)
	_pool(1460, 774, 213, FLAME, 3.6, 0.76)
	_pool(646, 555, 183, FLAME, 3.1, 1.1)
	_pool(832, 543, 157, MAGIC, 2.7, 0.72)
	_pool(511, 348, 160, Color("529aff"), 3.7, 0.83)
	for p in [Vector3(625,357,560),Vector3(649,333,560),Vector3(674,352,560),
			Vector3(1179,208,463), Vector3(1397,287,415), Vector3(1487,282,475)]:
		_glow(p.x, p.y, p.z, FLAME, 80)
	_glow(832,383,580,MAGIC,140)
	_glow(1590,409,FIRE_DEPTH,FLAME,218)
	_glow(1460,562,819,FLAME,184)
	_glow(117,166,620,FLAME,125)
	if not Settings.reduced_motion:
		var pixel := Image.create(1,1,false,Image.FORMAT_RGB8)
		pixel.fill(Color.WHITE)
		var mote := ImageTexture.create_from_image(pixel)
		for i in SPARKS:
			var ember := Sprite3D.new()
			ember.texture = mote
			ember.pixel_size = 0.025
			ember.scale.y = 2
			ember.modulate = Color("ffcf59")
			add_child(ember)
			sparks.append(ember)
	_process(0.0)

func _pool(x: float, d: float, h: float, color: Color, radius: float, power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = room.pt(x,d,h)
	lamp.light_color = color
	lamp.omni_range = radius
	lamp.omni_attenuation = 0.8
	add_child(lamp)
	pools.append(lamp)
	strengths.append(power)

func _glow(x: float, y: float, d: float, color: Color, width: float) -> void:
	var glow := Sprite3D.new()
	glow.position = room.pt(x,d,d-y)
	glow.texture = room.shade
	glow.pixel_size = width / (room.SCALE_X * glow.texture.get_width())
	glow.modulate = color
	glow.scale.y = room.SCALE_X / room.SCALE_Y
	glow.render_priority = 1
	add_child(glow)
	glows.append(glow)

func _process(delta: float) -> void:
	if not Settings.reduced_motion:
		elapsed += delta
	var t := elapsed * GLOW_FREQUENCY
	for i in glows.size():
		var variation := sin(t+i) * cos(t*3.2-i)
		glows[i].modulate.a = HALO * (1.0 + variation * 0.55)
	for i in pools.size():
		pools[i].light_energy = strengths[i] * (1.0 + FLICKER * sin(t+i) * cos(t*2.5+i))
	for i in sparks.size():
		var age := fposmod(elapsed * SPARK_SPEED + float(i)/SPARKS, 1.0)
		var x := EMBER_ORIGIN.x + 26.0 * sin(7.0*i) + 7.0 * sin(8.0*age+i)
		var y := EMBER_ORIGIN.y - age * SPARK_HEIGHT
		sparks[i].position = room.pt(x, FIRE_DEPTH, FIRE_DEPTH-y)
		sparks[i].modulate.a = sin(PI * age)
