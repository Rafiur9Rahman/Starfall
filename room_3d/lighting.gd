extends Node3D
const FIRE := Color("ff8e43")
const CANDLE := Color("ffc168")
const ARCANE := Color("ba87ff")
const MOON := Color("87adff")
const FLICKER := .095
const AMBIENT := .48
const KEY_ENERGY := .78
const SHADOW_HEIGHT := .032
const HALO_ALPHA := .19
const LIGHT_FADE_START := 36.0
const LIGHT_FADE_LENGTH := 14.0
var soft_circle := GradientTexture2D.new()
var lamps: Array[OmniLight3D] = []
var power: Array[float] = []
var elapsed := 0.0
var window_lights: Array[OmniLight3D] = []

static func limit_outdoor_light(lamp: OmniLight3D) -> void:
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = LIGHT_FADE_START
	lamp.distance_fade_length = LIGHT_FADE_LENGTH

func build(room) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("101027")
	sky.sky_horizon_color = Color("372449")
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("0e091e")
	sky.sun_angle_max = 0.0
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("beb6ed")
	env.ambient_light_energy = AMBIENT
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	add_child(key)
	key.rotation_degrees = Vector3(-58,-148,0)
	key.light_energy = KEY_ENERGY
	key.light_color = Color("ddd9ff")
	key.shadow_enabled = true
	key.shadow_opacity = .84
	key.directional_shadow_max_distance = 26
	key.shadow_normal_bias = .65
	_lamp(room.HEARTH+Vector3(0,.84,.78),FIRE,2.95,4.6)
	_lamp(room.DESK+Vector3(-1.29,1.68,.13),CANDLE,1.58,3.65)
	_lamp(room.DESK+Vector3(0,1.62,0),ARCANE,1.04,2.12)
	_lamp(Vector3(-4.45,2.67,.83),CANDLE,1.48,5.2)
	_lamp(Vector3(3.36,2.75,3.08),CANDLE,1.26,5.9)
	_lamp(Vector3(-3.23,2.74,-4.84),FIRE,1.9,3.7)
	window_lights.append(_lamp(Vector3(0,3.18,-4.57),MOON,2.3,5.1))
	window_lights.append(_lamp(Vector3(6.12,2.4,-.25),MOON,1.57,4.25))
	soft_circle.fill = GradientTexture2D.FILL_RADIAL
	soft_circle.fill_from = Vector2(.5,.5)
	soft_circle.fill_to = Vector2(1,.5)
	soft_circle.gradient = Gradient.new()
	soft_circle.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.52),Color(1,1,1,0)])
	soft_circle.gradient.offsets = PackedFloat32Array([0,.46,1])
	# Soft grounding under feet and furniture complements the moving key shadow.
	_shade(room.actor,Vector3.ZERO,Vector2(.92,.72),.78)
	_shade(self,room.DESK,Vector2(4.75,2.65),.76)
	_shade(self,room.TABLE,Vector2(1.54,1.51),.71)
	for seat:Node3D in room.chairs:
		_shade(seat,Vector3.ZERO,Vector2(3.8 if seat==room.chairs.back() else 1.92,1.8),.76)
	for pot in room.get_children():
		if pot is Node3D and pot.has_meta(&"planter"):
			_shade(pot,Vector3.ZERO,Vector2(1.22,1.15),.75)
	for wall:Node3D in room.walls:
		for x in [-room.Building.POST,room.Building.POST]:
			_halo(wall,Vector3(x,2.7,.55),1.76,CANDLE)
	_halo(room.walls[0],room.walls[0].to_local(room.HEARTH)+Vector3(0,.7,.55),3.13,FIRE)
	_halo(self,room.DESK+Vector3(0,1.42,.04),1.24,ARCANE)
	_halo(self,room.DESK+Vector3(-1.29,1.53,.09),1.33,CANDLE)

func _shade(parent: Node3D, pos: Vector3, size: Vector2, opacity: float) -> void:
	var disk := PlaneMesh.new()
	disk.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = soft_circle
	mat.albedo_color = Color(.036,.01,.065,opacity)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = -1
	disk.material = mat
	var shadow := MeshInstance3D.new()
	shadow.mesh = disk
	shadow.position = pos + Vector3.UP * SHADOW_HEIGHT
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shadow)

func _halo(parent:Node3D, at:Vector3, width:float, color:Color) -> Sprite3D:
	var halo := Sprite3D.new()
	halo.texture = soft_circle
	halo.pixel_size = width/soft_circle.get_width()
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.modulate = Color(color,HALO_ALPHA)
	halo.position = at
	parent.add_child(halo)
	return halo

func _lamp(at: Vector3, shade: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = shade
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.28
	lamp.light_specular = .42
	add_child(lamp)
	lamps.append(lamp)
	power.append(energy)
	return lamp

func _process(delta: float) -> void:
	if not visible or Settings.reduced_motion:
		return
	elapsed += delta
	for i in 3:
		lamps[i].light_energy = power[i]*(1.0+FLICKER*sin(elapsed*3.7+i)*cos(elapsed*7.1+i))
