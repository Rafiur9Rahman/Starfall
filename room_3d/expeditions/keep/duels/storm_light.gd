extends MultiMeshInstance3D
## One pool for all the storm strokes. The ground decal, ribbon of current
## and three-dimensional spray travel as a single instance. The shader reads
## combat time, including pauses and frame stepping, and never alters a hit.
const WIDTH=5.4
const HEIGHT=11.6
const MAX_LIGHTS=22
const SPARKS=57
const BOLT=preload("res://room_3d/expeditions/shared/duels/storm_light.gdshader")
var slots=0
var last=0
var first_frame=true
const GROUND=preload("res://room_3d/expeditions/keep/duels/storm_field.gdshader")
var floor_mesh=MeshInstance3D.new()
var wash=ShaderMaterial.new()
var field_active=false

static func sheet(st:SurfaceTool,kind:float,index:float,span:Vector3,up:Vector3,center:Vector3):
	for vertex in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
		st.set_uv(vertex)
		st.set_uv2(Vector2(kind,index))
		st.add_vertex(center+span*(vertex.x-.5)+up*(vertex.y-.5))

static func ribbon(st:SurfaceTool,layer:float,index:int,segments:int):
	for n in segments:
		for corner in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			var point=Vector2(corner.x,(n+corner.y)/float(segments))
			st.set_uv(point)
			st.set_uv2(Vector2(layer,index))
			st.add_vertex(Vector3(point.x-.5,point.y,0.))

func _init():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A ground pool, electric braid and fragments with independent trajectories.
	sheet(st,1.,0.,Vector3.RIGHT*WIDTH,Vector3.BACK*WIDTH,Vector3.UP*.091)
	sheet(st,0.,0.,Vector3.RIGHT*WIDTH,Vector3.UP*HEIGHT,Vector3.UP*HEIGHT*.5)
	# Five forks overhead and seven ground arcs, with small side forks.
	for j in 5:
		ribbon(st,3.,j,10)
		ribbon(st,4.,j,4)
	for j in 7:
		ribbon(st,5.,j,5)
		ribbon(st,6.,j,3)
	for i in SPARKS:
		sheet(st,2.,i,Vector3.RIGHT,Vector3.UP,Vector3.ZERO)
	var group=MultiMesh.new()
	group.mesh=st.commit()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_custom_data=true
	group.instance_count=MAX_LIGHTS
	group.visible_instance_count=0
	group.custom_aabb=AABB(Vector3(-17,-1,-17),Vector3(34,15,34))
	multimesh=group
	var material=ShaderMaterial.new()
	material.shader=BOLT
	material.render_priority=2
	material_override=material
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(26,26)
	floor_mesh.position.y=.049
	floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wash.shader=GROUND
	wash.render_priority=-1
	floor_mesh.material_override=wash
	add_child(floor_mesh)

func begin():
	slots=0
	field_active=false

func charge(pool,radius,alpha,tick,wave,reduced):
	wash.set_shader_parameter("shelter",Vector4(pool.x,pool.z,radius,alpha))
	wash.set_shader_parameter("beat",Vector3(tick,.23 if reduced else 1.,wave))
	field_active=true

func send(p:Vector3,t:float,seed_id:float,scale_fx:float,reduced:bool,cam:Camera3D):
	if slots>=MAX_LIGHTS:return
	var axis=cam.global_basis.x
	axis.y=0.
	axis=axis.normalized()
	multimesh.set_instance_transform(slots,Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),p))
	multimesh.set_instance_custom_data(slots,Color(clampf(t+.15,0.,.98),fposmod(seed_id*1.14759+.471291,1.),scale_fx,1. if reduced else 0.))
	slots+=1

func flush(cam):
	# Warm the driver in the first gallery frame with a zero intensity stroke.
	floor_mesh.visible=field_active or first_frame
	if first_frame:
		send(Vector3.ZERO,0.,0.,0.,true,cam)
		first_frame=false
	if slots!=last:
		multimesh.visible_instance_count=slots
		last=slots
