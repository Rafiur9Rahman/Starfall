extends MultiMeshInstance3D
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## Pooled, hit-synchronous bursts. A sprite crown, hot core and ballistic
## particles share a single draw. Each mark is expressed in its actual radius.
const Sheet=preload("res://room_3d/expeditions/keep/duels/storm_light.gd")
const PAINT=preload("res://room_3d/expeditions/keep/duels/impact.gdshader")
const CAP=18
var live=[]
var warm=true
var n=0

func _init():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Sheet.sheet(st,0.,0.,Vector3.RIGHT*2.,Vector3.BACK*2.,Vector3.UP*.048)
	# Ordered back to front. The sprites keep a consistent layer order even
	# during camera orbits. Geometry, glints and the crown have real depth.
	for j in 12:Sheet.sheet(st,1.,j,Vector3.RIGHT,Vector3.UP,Vector3.ZERO)
	for i in 68:
		for coord in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(Vector2((i+coord.x)/68.,coord.y))
			st.set_uv2(Vector2(2.,0.))
			st.add_vertex(Vector3(coord.x,coord.y,0.))
	for j in 18:Sheet.sheet(st,3.,j,Vector3.RIGHT,Vector3.UP,Vector3.ZERO)
	for j in 47:Sheet.sheet(st,4.,j,Vector3.RIGHT,Vector3.UP,Vector3.ZERO)
	var group=MultiMesh.new()
	group.mesh=st.commit()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_custom_data=true
	group.instance_count=CAP
	group.visible_instance_count=0
	group.custom_aabb=AABB(Vector3(-17,-2,-17),Vector3(34,16,34))
	multimesh=group
	var material=ShaderMaterial.new()
	material.shader=PAINT
	material.render_priority=0
	material_override=material
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pop(p:Vector3,r:float,style:int):
	if live.size()>=CAP:live.pop_front()
	live.append({pos=p,extent=r,style=style,t=0.,phase=fposmod(p.x*.1756+p.z*.0791+.186,1.)})

func clear():
	live.clear()
	n=0
	multimesh.visible_instance_count=0

func step(dt:float,cam:Camera3D):
	if warm:
		pop(Vector3.ZERO,.001,0)
		warm=false
	if not n and live.is_empty():return
	var right=cam.global_basis.x
	right.y=0.
	right=right.normalized()
	var axes=Basis(right,Vector3.UP,right.cross(Vector3.UP))
	var amount=.49 if TrialPrefs.reduced_motion else 1.
	for i in range(live.size()-1,-1,-1):
		var item=live[i]
		if item.t>.941 or (item.extent<.01 and item.t>0.):
			live.remove_at(i)
	for i in live.size():
		var item=live[i]
		multimesh.set_instance_transform(i,Transform3D(axes.scaled(Vector3.ONE*item.extent),item.pos))
		multimesh.set_instance_custom_data(i,Color(item.t,.1+.2*item.style,amount,item.phase))
		item.t+=dt
	if n!=live.size():
		n=live.size()
		multimesh.visible_instance_count=n
