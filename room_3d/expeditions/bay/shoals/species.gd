extends RefCounted
## A fish is one shared faceted surface, animated by a per-fish shader. The
## school owns the transform, speed and route. No update touches a neighbour.
const NAMES = ["Sunstripe","Blue mackerel","Coral parrotfish","River trout","Gold carp","Lily perch"]
const Hull = preload("res://room_3d/expeditions/bay/shoals/loft.gd")
const SWIM = preload("res://room_3d/expeditions/bay/shoals/swim.gdshader")
# Tail swing, bend wavelength and pectoral reach. Mackerel beat quickly
# with a stiff trunk. Carp cruise slowly and steer with their broad fins.
const GAITS = [Vector3(.153,4.88,.054), Vector3(.139,4.05,.026),
	Vector3(.136,4.29,.069), Vector3(.172,5.37,.032),
	Vector3(.182,4.72,.063), Vector3(.152,5.13,.043)]
const RATE = [7.1,10.8,6.18,8.94,5.36,7.7]
const FRESHWATER := 3
static var geometry: Dictionary = {}
var body: MeshInstance3D
var skin: ShaderMaterial
var kind_id := 0
var phase := 0.
var previous := -1.

func build(parent: Node3D, _k, kind: int) -> void:
	assert(kind>=0 and kind<NAMES.size())
	kind_id=kind
	body=MeshInstance3D.new()
	body.name=NAMES[kind]
	if not geometry.has(kind) or geometry[kind].get_ref()==null:
		body.mesh=Hull.new().make(kind)
		geometry[kind]=weakref(body.mesh)
	else:
		body.mesh=geometry[kind].get_ref()
	skin=ShaderMaterial.new()
	skin.shader=SWIM
	skin.set_shader_parameter("gait",GAITS[kind])
	body.material_override=skin
	body.custom_aabb=AABB(Vector3(-.43,-.48,-.56), Vector3(.86,.96,1.12))
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(body)
	swim(0.,0.)

func swim(clock: float, effort: float) -> void:
	var pace := clampf(effort,0.,1.)
	var step := clock-previous
	if previous<0. or step<0. or step>.25:
		phase=fposmod(clock*RATE[kind_id],TAU*2.)
	else:
		phase=fposmod(phase+step*RATE[kind_id]*(1.+.86*pace),TAU*2.)
	previous=clock
	skin.set_shader_parameter("stroke",Vector3(phase,clock,pace))
