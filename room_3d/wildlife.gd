extends RefCounted
## Perches come from the actual tree survey. Two small instanced meshes
## share those locations without adding actors or network traffic.
const Weather := preload("res://room_3d/town_weather.gd")
const WING_COLOURS := [Color("ff9638"),Color("69e7ff"),Color("ffc751"),Color("d89bff")]
const SEED := 715
const FIRE_GROUP := 5
const AURA_SIZE := .61
const FLIGHT_MARGIN := 4.0
const DUSK := 5.0
const DAY := 6.65
const HEAVY_RAIN := .72
var birds := preload("res://room_3d/birdsong.gd").new()
var butterflies: MultiMeshInstance3D
var fireflies: MultiMeshInstance3D
var _day := 0.0
var _dawn := 0.0
var _still := false
var _rng := RandomNumberGenerator.new()

func build(town, perches: PackedVector3Array) -> void:
	_rng.seed = SEED
	# The road adds perches at their real elevation. Keep the lowland
	# insect batches local to town, with their original small bounds.
	birds.build(town,perches+town.valley.perches)
	var aura := QuadMesh.new()
	aura.size = Vector2.ONE*AURA_SIZE
	butterflies = _swarm(town,"Butterflies",perches,1,_wings(),preload("res://room_3d/butterfly.gdshader"))
	fireflies = _swarm(town,"Fireflies",perches,FIRE_GROUP,aura,preload("res://room_3d/firefly.gdshader"))

func _swarm(town, label: String, perches: PackedVector3Array, count: int, mesh: Mesh, shader: Shader) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = perches.size()*count
	var index := 0
	for p in perches:
		for i in count:
			var angle := _rng.randf()*TAU
			var reach := _rng.randf_range(1.3,2.25)
			var origin := Vector3(p.x+cos(angle)*reach,_rng.randf_range(.7,1.55),p.z+sin(angle)*reach)
			var tint: Color = WING_COLOURS[_rng.randi_range(0,WING_COLOURS.size()-1)]
			tint.a = _rng.randf()
			batch.set_instance_transform(index,Transform3D(Basis.IDENTITY,origin))
			batch.set_instance_custom_data(index,tint)
			index += 1
	var node := MultiMeshInstance3D.new()
	var paint := ShaderMaterial.new()
	paint.shader = shader
	node.material_override = paint
	node.multimesh = batch
	node.extra_cull_margin = FLIGHT_MARGIN
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.name = label
	town.add_child(node)
	return node

func _wings() -> Mesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Two lobes per wing, a dark outer rim, and a thin dark body.
	for side in [-1.0,1.0]:
		var base := Vector3(side*.012,0,0)
		var rim := [Vector3(0,0,-.069),Vector3(.147,0,-.144),Vector3(.196,0,-.063),
			Vector3(.113,0,.006),Vector3(.155,0,.077),Vector3(.084,0,.119),Vector3(0,0,.05)]
		for i in range(1,rim.size()):
			var a: Vector3 = rim[i-1]*Vector3(side,1,1)
			var b: Vector3 = rim[i]*Vector3(side,1,1)
			s.set_normal(Vector3.UP)
			s.set_uv(Vector2.ZERO)
			s.add_vertex(base)
			s.set_uv(Vector2.RIGHT)
			s.add_vertex(a)
			s.add_vertex(b)
	return s.commit()

func weather(hour: float, rain: float, still: bool) -> void:
	var daylight := smoothstep(DUSK,DAY,Weather.NOON-absf(hour-Weather.NOON))
	var clear := 1.0-smoothstep(.1,HEAVY_RAIN,rain)
	_day = daylight*clear
	_dawn = 1.0-smoothstep(0.0,3.5,absf(hour-Weather.SUNRISE))
	_still = still
	_activity(butterflies,_day)
	_activity(fireflies,(1.0-daylight)*clear)

func _activity(group: MultiMeshInstance3D, strength: float) -> void:
	group.visible = strength>0.0 and not _still
	group.material_override.set_shader_parameter("activity",strength)

func advance(delta: float, here: Vector2, outdoors: bool, clock: float) -> void:
	birds.advance(delta,here,outdoors,_day,_dawn)
	if outdoors and not _still:
		for group in [butterflies,fireflies]:
			if group.visible:
				group.material_override.set_shader_parameter("flight_time",clock)
