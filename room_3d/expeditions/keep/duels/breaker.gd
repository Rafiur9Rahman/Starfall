extends MultiMeshInstance3D
## Two halves of Porter's breaker and the curl that forms on the far wall.
## A fixed grid and spray sheets are built once. Traversal, direction and the
## width of the crossing are supplied by tide.gd at the current combat time.
const SHADER=preload("res://room_3d/expeditions/keep/duels/breaker.gdshader")
const Sheet=preload("res://room_3d/expeditions/keep/duels/storm_light.gd")
const LIMIT=6
var count=0
var last_count=0
var first=true

func grid(st:SurfaceTool,x_count:int,y_count:int,layer:float,offset:int)->int:
	for y in y_count+1:
		for x in x_count+1:
			var uv=Vector2(float(x)/x_count,float(y)/y_count)
			st.set_uv(uv)
			st.set_uv2(Vector2(layer,0.))
			st.add_vertex(Vector3(uv.x,uv.y,0))
	for y in y_count:
		for x in x_count:
			var index=offset+y*(x_count+1)+x
			for j in [0,1,x_count+1,1,x_count+2,x_count+1]:st.add_index(index+j)
	return offset+(x_count+1)*(y_count+1)

func _init():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offset=grid(st,144,8,0.,0)
	offset=grid(st,144,20,1.,offset)
	for i in 158:
		Sheet.sheet(st,2.,i,Vector3.RIGHT,Vector3.UP,Vector3.ZERO)
		for j in 6:st.add_index(offset+j)
		offset+=6
	multimesh=MultiMesh.new()
	multimesh.mesh=st.commit()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.instance_count=LIMIT
	multimesh.visible_instance_count=0
	multimesh.custom_aabb=AABB(Vector3(-15,-1,-16),Vector3(30,8,32))
	var m=ShaderMaterial.new()
	m.shader=SHADER
	m.render_priority=0
	material_override=m
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func begin():
	count=0

func send(start,side,center_z,forward,age,spray,backwash=false):
	if count>=LIMIT:return
	var basis=Basis(Vector3.RIGHT*side,Vector3.UP,Vector3.BACK*forward)
	var span=absf((12.34 if backwash else 12.85)*side-start)
	multimesh.set_instance_transform(count,Transform3D(basis,Vector3(start,0,center_z)))
	multimesh.set_instance_custom_data(count,Color((age+1.36)/4.4,span/24.,spray,1. if backwash else 0.))
	count+=1

func flush():
	if first:
		send(2.,1.,0.,1.,0.,0.)
		first=false
	if count!=last_count:
		multimesh.visible_instance_count=count
		last_count=count
