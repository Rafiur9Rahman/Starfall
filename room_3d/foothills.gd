extends RefCounted
## A local window on the baked survey. Its 48 m tiles are snapped by whole
## grid cells, so the height under a foot never moves during recentering.
const K := preload("res://room_3d/kingdom.gd")
const TILE := 48.
const RINGS := 5 # maximum view 220 m plus the distance to the camera
const MAX_ALTITUDE := 320.
const SEA_BIAS := .025
const SWELL := 55.
# The nearest two courts are more than 540 m apart. One inlay is enough
# for the longest view, even with the camera and the snapped tile offset.
const INLAYS := {
	"Mossbell":[Color("277568"),5.], "Cinderstep":[Color("a54132"),8.],
	"Cairnwatch":[Color("4673a5"),6.], "Crownmere":[Color("724788"),9.],
	"Tideglass":[Color("25608a"),4.], "Driftlight":[Color("b46130"),7.]
}
var _plaza := ""
var hills: MultiMeshInstance3D
var _centre := Vector2.INF

func build(town,water:ShaderMaterial) -> void:
	var land := ImageTexture.create_from_image(K.relief())
	var flags := ImageTexture.create_from_image(K.stones())
	var grass: ShaderMaterial = town.meadow.grass
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://room_3d/foothills.gdshader")
	for key in ["meadow_noise","bounds"]:
		paint.set_shader_parameter(key,grass.get_shader_parameter(key))
	for mat in [paint,grass]:
		mat.set_shader_parameter("relief",land)
		mat.set_shader_parameter("paving",flags)
		mat.set_shader_parameter("relief_origin",K.EXTENT.position)
		mat.set_shader_parameter("relief_step",K.STEP)
	var belt := K.Road.LAND
	paint.set_shader_parameter("belt",Vector4(belt.position.x,belt.position.y,belt.end.x,belt.end.y))
	paint.set_shader_parameter("inlet",K.NORTH_CHANNEL.position.y)
	paint.set_shader_parameter("mask_span",K.MASK_SPAN)
	town.meadow.slopes = paint
	town.meadow.turf.custom_aabb = _box(town.meadow.TILE*(town.meadow.RINGS+1))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _surface()
	batch.instance_count = (2*RINGS+1)*(2*RINGS+1)
	var i := 0
	for row in range(-RINGS,RINGS+1):
		for col in range(-RINGS,RINGS+1):
			batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(col,0,row)*TILE))
			i += 1
	hills = MultiMeshInstance3D.new()
	hills.name = "Highlands"
	hills.multimesh = batch
	hills.material_override = paint
	hills.custom_aabb = _box(TILE*(RINGS+1))
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.add_child(hills)
	# Underlap the authored river mesh. Both pieces share wave, rain and
	# daylight uniforms, and the upper mesh retains its bank foam.
	var sea := SurfaceTool.new()
	sea.begin(Mesh.PRIMITIVE_TRIANGLES)
	sea.set_normal(Vector3.UP)
	sea.set_uv(Vector2.ONE*SWELL)
	var span := K.EXTENT.grow(TILE*(RINGS+1))
	for p in [span.position,Vector2(span.end.x,span.position.y),span.end,span.position,span.end,Vector2(span.position.x,span.end.y)]:
		sea.add_vertex(Vector3(p.x,K.WATERLINE-SEA_BIAS,p.y))
	var coast:MeshInstance3D = town.kit._piece(town,Vector3.ZERO,sea.commit(),water)
	coast.name = "Lantern Sea"
	coast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	advance(Vector2.ZERO)

static func _box(radius:float) -> AABB:
	return AABB(Vector3(-radius,-4.,-radius),Vector3(radius*2.,MAX_ALTITUDE,radius*2.))

func advance(at:Vector2) -> void:
	var cell := at.snapped(Vector2.ONE*TILE)
	if cell!=_centre:
		_centre = cell
		hills.position = Vector3(cell.x,0,cell.y)
		hills.reset_physics_interpolation()
		var closest := ""
		var best := INF
		for title in K.PLACES:
			var distance := cell.distance_squared_to(K.PLACES[title])
			if distance<best:
				closest = title
				best = distance
		if closest!=_plaza:
			_plaza = closest
			var paint:ShaderMaterial = hills.material_override
			paint.set_shader_parameter("square_at",K.PLACES[closest])
			paint.set_shader_parameter("enamel",INLAYS[closest][0])
			paint.set_shader_parameter("tips",INLAYS[closest][1])

static func _surface() -> ArrayMesh:
	var ground := SurfaceTool.new()
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := roundi(TILE/K.STEP)
	var stride := count+1
	ground.set_normal(Vector3.UP)
	for row in stride:
		for col in stride:
			ground.add_vertex(Vector3(col*K.STEP-TILE*.5,0,row*K.STEP-TILE*.5))
			if col*row==0:
				continue
			var a := (row-1)*stride+col-1
			for i in [a,a+1,a+stride+1,a,a+stride+1,a+stride]:
				ground.add_index(i)
	return ground.commit()
