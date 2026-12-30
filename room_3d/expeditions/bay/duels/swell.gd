extends MultiMeshInstance3D
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## Rolling jump hazards. Each instance uses the radius and age of the actual
## collision test, so a pause, reset or slow frame keeps foam and damage in sync.
const MATERIAL=preload("res://room_3d/expeditions/bay/duels/swell.gdshader")
const Sheet=preload("res://room_3d/expeditions/bay/duels/storm_light.gd")
const LIMIT=4
const TURNS=208
const LAYERS=12
const SPRAY=222
var count=0
var previous=0
var warm=true

func _init():
	var strip=SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in LAYERS+1:
		for i in TURNS+1:
			var uv=Vector2(float(i)/TURNS,float(k)/LAYERS)
			strip.set_uv(uv)
			strip.set_uv2(Vector2.ZERO)
			strip.add_vertex(Vector3(uv.x,0.,uv.y))
	for j in LAYERS:
		for i in TURNS:
			var start=j*(TURNS+1)+i
			for offset in [0,1,TURNS+1,1,TURNS+2,TURNS+1]:strip.add_index(start+offset)
	var spot=(LAYERS+1)*(TURNS+1)
	for i in SPRAY:
		Sheet.sheet(strip,1.,i,Vector3.RIGHT,Vector3.UP,Vector3.ZERO)
		for j in 6:strip.add_index(spot+j)
		spot+=6
	var m=MultiMesh.new()
	m.mesh=strip.commit()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.instance_count=LIMIT
	m.visible_instance_count=0
	m.custom_aabb=AABB(Vector3(-42.,-.6,-42.),Vector3(84.,5.,84.))
	multimesh=m
	var paint=ShaderMaterial.new()
	paint.shader=MATERIAL
	paint.set_shader_parameter("bay_radius",preload("res://room_3d/expeditions/bay/roster.gd").RADIUS)
	paint.render_priority=0
	material_override=paint
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func begin():
	count=0

func emit(point:Vector3,r:float,t:float,creature:int):
	if count==LIMIT or r>point.length()+19.8:return
	multimesh.set_instance_transform(count,Transform3D(Basis.IDENTITY,point))
	multimesh.set_instance_custom_data(count,Color(r/32.,maxf(t,0.)/4.,float(creature)/2.,.45 if TrialPrefs.reduced_motion else 1.))
	count+=1

func flush():
	if warm:
		emit(Vector3.ZERO,0.,0.,0)
		warm=false
	if count!=previous:
		multimesh.visible_instance_count=count
		previous=count
