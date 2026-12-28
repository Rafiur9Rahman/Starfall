extends RefCounted
## Town clock inputs are shared. Only the light, sky and local rain live here.
const Lighting := preload("res://room_3d/lighting.gd")
const Kit := preload("res://room_3d/kit.gd")
const CLEAR_MIST := .0038
const RAIN_MIST := .011
const HOURS_PER_DAY := 24.0
const NOON := HOURS_PER_DAY/2.0
const SUNRISE := 6.0
const GOLDEN_HOURS := 2.1
const TWILIGHT_START := 3.6
const TWILIGHT_END := 5.2
const FULL_DAY := 9.2
const LAMPS_ON := 5.25
const LAMPS_OFF := 7.25
const SHADOW_RANGE := 42.0
const SHADOW_BIAS := .59
const MAX_SHADOW := .74
const LOW_SUN := 18.0 # Keep the market street readable at grazing angles.
const HIGH_SUN := 62.0
const TWILIGHT_FILL := .40
const SETTING_SUN := .39
const NIGHT_FILL := .34
const NIGHT_KEY := .21
const DAY_FILL := .56
const DAY_KEY := .77
const CLOUD_DRIFT := 3.0
const RAIN_DROPS := 3600
const RAIN_RADIUS := 24.0 # Covers the full camera orbit.
const RAIN_HEIGHT := 26.0

var _kit: Kit
var _sky: Environment
var _dome := ShaderMaterial.new()
var _key := DirectionalLight3D.new()
var _river: ShaderMaterial
var _paving: ShaderMaterial
var _windows: Array[ShaderMaterial]
var _spill: Array[OmniLight3D]
var _lamps: Array[OmniLight3D] = []
var _power: Array[float] = []
var _halos: Array[Sprite3D] = []
var _brightness := 1.0
var _shower := MultiMeshInstance3D.new()
var _rain_material := ShaderMaterial.new()
var _rain := -1.0
var _still := false

func build(town, room, ground) -> void:
	_kit = town.kit
	_sky = town.sky
	_river = ground.river
	_paving = ground.paving
	_windows = room.architecture.windows
	_spill = room.light.window_lights
	_dome.shader = preload("res://room_3d/dusk.gdshader")
	_sky.sky = Sky.new()
	_sky.sky.sky_material = _dome
	_sky.background_mode = Environment.BG_SKY
	_sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_sky.fog_enabled = true
	_sky.fog_density = CLEAR_MIST
	_key.shadow_enabled = true
	_key.directional_shadow_max_distance = SHADOW_RANGE
	_key.shadow_normal_bias = SHADOW_BIAS
	town.add_child(_key)
	_build_rain(town)

# Public rooms build their panes on approach, sometimes in the middle
# of a storm. Only keep them on the weather list while somebody is in.
func indoor_windows(room:Node3D,panes:Array[ShaderMaterial]) -> void:
	_show_windows(room,panes)
	room.visibility_changed.connect(_show_windows.bind(room,panes))

func _show_windows(room:Node3D,panes:Array[ShaderMaterial]) -> void:
	for pane in panes:
		_windows.erase(pane)
		if room.is_visible_in_tree():
			pane.set_shader_parameter("lamp_power",_brightness)
			pane.set_shader_parameter("rain",_rain)
			pane.set_shader_parameter("still",Settings.reduced_motion)
			if not _windows.is_empty():
				for key in ["horizon","sky_top","stars"]:
					pane.set_shader_parameter(key,_windows[0].get_shader_parameter(key))
			_windows.append(pane)

# A streamed porch can arrive after sundown or long after sunrise.
# Match the current clock immediately, then retire with the street.
func track_light(lamp: OmniLight3D, streamed := false) -> void:
	_lamps.append(lamp)
	_power.append(lamp.light_energy)
	if streamed:
		lamp.light_energy *= _brightness
		lamp.visible = _brightness>0.
		lamp.tree_exiting.connect(_release_light.bind(lamp),CONNECT_ONE_SHOT)

func _release_light(lamp:OmniLight3D) -> void:
	var index := _lamps.find(lamp)
	if index>=0:
		_lamps.remove_at(index)
		_power.remove_at(index)

func track_halo(halo: Sprite3D) -> void:
	_halos.append(halo)
	halo.visible = _brightness > 0.0
	halo.modulate.a = Lighting.HALO_ALPHA*_brightness
	halo.tree_exiting.connect(_halos.erase.bind(halo),CONNECT_ONE_SHOT)

func _lanterns(brightness: float) -> void:
	if is_equal_approx(brightness,_brightness):
		return
	var switching := (_brightness > 0.0) != (brightness > 0.0)
	_brightness = brightness
	_kit.dim_lanterns(brightness)
	for i in _lamps.size():
		_lamps[i].light_energy = _power[i]*brightness
		if switching:
			_lamps[i].visible = brightness > 0.0
	for halo in _halos:
		halo.modulate.a = Lighting.HALO_ALPHA*brightness
		if switching:
			halo.visible = brightness > 0.0
	_river.set_shader_parameter("lamp_power",brightness)
	for pane in _windows:
		pane.set_shader_parameter("lamp_power",brightness)

func _precipitation(rain: float) -> void:
	if _rain == rain and _still == Settings.reduced_motion:
		return
	_rain = rain
	_still = Settings.reduced_motion
	_river.set_shader_parameter("rain",rain)
	_river.set_shader_parameter("flow",0.0 if _still else 1.0)
	_paving.set_shader_parameter("rain",rain)
	_paving.set_shader_parameter("still",_still)
	_shower.visible = rain > 0.0 and not _still
	_shower.multimesh.visible_instance_count = roundi(rain*RAIN_DROPS)
	for pane in _windows:
		pane.set_shader_parameter("rain",rain)
		pane.set_shader_parameter("still",_still)

func apply(hour: float, cloud: float, rain: float) -> void:
	# Fold the day around noon. Dawn and dusk share the original violet
	# horizon, but sunrise has a rose tint and sunset leans towards amber.
	var morning := NOON-absf(hour-NOON)
	var twilight := smoothstep(TWILIGHT_START,TWILIGHT_END,morning)
	var day := smoothstep(TWILIGHT_END,FULL_DAY,morning)
	var gold := 1.0-smoothstep(.25,GOLDEN_HOURS,absf(morning-SUNRISE))
	var overcast := smoothstep(.2,1.0,cloud)
	var warmth := gold*(1.0-overcast)
	var angle := (hour-NOON)*TAU/HOURS_PER_DAY
	var sun := Vector3(-sin(angle),cos(angle),.48).normalized()
	var sunset := Color("ff9e67") if hour >= NOON else Color("ffaaa3")
	var zenith := Color("080f2f").lerp(Color("18134c"),twilight).lerp(Color("3685d5"),day)
	var middle := Color("202958").lerp(Color("524189"),twilight).lerp(Color("79c7ef"),day)
	var horizon := Color("524470").lerp(Color("f07888"),twilight).lerp(Color("ffe3c4"),day)
	horizon = horizon.lerp(sunset,gold).lerp(Color("bde6ef"),smoothstep(SUNRISE+1.0,FULL_DAY,morning))
	middle = middle.lerp(Color("b46096"),warmth*.6)
	zenith = zenith.lerp(Color("182443").lerp(Color("617890"),day),overcast)
	middle = middle.lerp(Color("344568").lerp(Color("9aadbe"),day),overcast)
	horizon = horizon.lerp(Color("485574").lerp(Color("c1d4dc"),day),overcast)
	var stars := (1.0-smoothstep(4.5,SUNRISE,morning))*(1.0-overcast)
	var wind := Vector2.from_angle(angle)*CLOUD_DRIFT if not Settings.reduced_motion else Vector2.ZERO
	_dome.set_shader_parameter("zenith",zenith)
	_dome.set_shader_parameter("middle",middle)
	_dome.set_shader_parameter("horizon",horizon)
	_dome.set_shader_parameter("sun_dir",sun)
	_dome.set_shader_parameter("stars",stars)
	_dome.set_shader_parameter("cover",cloud)
	_dome.set_shader_parameter("wind",wind)
	_dome.set_shader_parameter("daylight",day)
	_dome.set_shader_parameter("golden",warmth)

	var fill := Color("859ee7").lerp(Color("b2beff"),twilight).lerp(Color("ddebff"),day)
	_sky.ambient_light_color = fill.lerp(Color("bbcde0"),overcast*.45)
	_sky.ambient_light_energy = lerpf(lerpf(NIGHT_FILL,TWILIGHT_FILL,twilight),DAY_FILL,day)
	_sky.fog_light_color = middle.lerp(horizon,.25+.32*day)
	_sky.fog_sky_affect = .16+.24*overcast
	_dome.set_shader_parameter("horizon_colour",_sky.fog_light_color)
	# Short views already use depth fog to hide the edge of streamed cells.
	if _sky.fog_mode == Environment.FOG_MODE_EXPONENTIAL:
		_sky.fog_density = lerpf(CLEAR_MIST,RAIN_MIST,rain)
	_key.rotation = Vector3(-deg_to_rad(lerpf(LOW_SUN,HIGH_SUN,absf(cos(angle)))),-angle,0)
	var direct := Color("93b4ff").lerp(Color("ffcfac"),twilight).lerp(Color("fff6d9"),day)
	_key.light_color = direct.lerp(sunset,warmth*.65).lerp(Color("cbdef6"),overcast*.8)
	_key.light_energy = lerpf(lerpf(NIGHT_KEY,SETTING_SUN,twilight),DAY_KEY,day)*(1.0-.55*overcast)
	_key.shadow_opacity = MAX_SHADOW*(1.0-.8*overcast)
	var lamps := 1.0-smoothstep(LAMPS_ON,LAMPS_OFF,morning-rain*.65)
	_lanterns(lamps)
	_river.set_shader_parameter("reflected_sky",middle.lerp(horizon,.46))
	_river.set_shader_parameter("sun_dir",sun)
	_river.set_shader_parameter("sunlight",1.0-overcast)
	_river.set_shader_parameter("daylight",day)
	_precipitation(rain)
	for pane in _windows:
		pane.set_shader_parameter("sky_top",middle)
		pane.set_shader_parameter("horizon",horizon)
		pane.set_shader_parameter("stars",stars)
	for light in _spill:
		light.light_color = Lighting.MOON.lerp(horizon,maxf(day,warmth))

# One draw around the active camera. The shader wraps the drops in world
# space as the camera moves, with no emitter per street or network traffic.
func rain_level(y: float) -> void:
	if _shower.visible:
		_rain_material.set_shader_parameter("floor_y",y)

func _build_rain(town) -> void:
	var rain_material := _rain_material
	rain_material.shader = preload("res://room_3d/rain.gdshader")
	rain_material.set_shader_parameter("radius",RAIN_RADIUS)
	rain_material.set_shader_parameter("height",RAIN_HEIGHT)
	var drops := MultiMesh.new()
	drops.mesh = QuadMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.instance_count = RAIN_DROPS
	for i in RAIN_DROPS:
		drops.set_instance_transform(i,Transform3D.IDENTITY)
	var bounds:Rect2 = town.Layout.Region.EXTENT.grow(RAIN_RADIUS)
	const PEAK := preload("res://room_3d/foothills.gd").MAX_ALTITUDE
	drops.custom_aabb = AABB(Vector3(bounds.position.x,0,bounds.position.y),
			Vector3(bounds.size.x,RAIN_HEIGHT+PEAK,bounds.size.y))
	_shower.multimesh = drops
	_shower.material_override = rain_material
	_shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shower.hide()
	town.add_child(_shower)
