extends MultiMeshInstance3D
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## Hot hoops share one flame material and one mesh. Notes stay hollow and
## don't emit a glow across the rim that's used to judge a jump.
const FIRE=preload("res://room_3d/expeditions/keep/duels/brazier.gdshader")
var count=0
var first=true

func _init():
	multimesh=MultiMesh.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(3.59,3.59)
	multimesh.mesh=quad
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.instance_count=12
	multimesh.visible_instance_count=0
	multimesh.custom_aabb=AABB(Vector3(-15.,-1.,-15.),Vector3(30.,8.,30.))
	var m=ShaderMaterial.new()
	m.shader=FIRE
	material_override=m
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func begin():
	count=0

func flame(p,t,seed_phase,opacity):
	if count>=multimesh.instance_count:return
	multimesh.set_instance_transform(count,Transform3D(Basis.IDENTITY,p))
	multimesh.set_instance_custom_data(count,Color(t/12.,fposmod(seed_phase*.831,1.),opacity,.52 if TrialPrefs.reduced_motion else 1.))
	count+=1

func flush():
	if first:
		flame(Vector3.ZERO,.0,.0,.0)
		first=false
	if count!=multimesh.visible_instance_count:multimesh.visible_instance_count=count
