extends Node3D
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
# A playable vault in the same materials and light as the six dungeon studies.
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const Vault=preload("res://room_3d/expeditions/keep/chamber.gd")
const TOP=Color("19162c")
const NIGHT=Color("232846")
const IVORY=Color("ffdeb0")
const BRASS=Color("efb764")
const Y=Vector3.UP
var k
var glint
var theme=0
var chambers=[]
var hero_shadow
var enemy_shadow
var light
var edge
var glimmer
var gold
var ms
var motes
var env=Environment.new()

func build(tool):
	k=tool
	var horizon=WorldEnvironment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.53
	env.ambient_light_sky_contribution=0.
	env.fog_enabled=true
	env.fog_light_energy=.77
	env.fog_density=.012
	env.tonemap_exposure=.92
	env.fog_sky_affect=.7
	horizon.environment=env
	add_child(horizon)
	light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-54,-37,0)
	light.light_color=Color("e6ddff")
	light.light_energy=.68
	light.shadow_enabled=true
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance=40.
	light.shadow_opacity=.56
	add_child(light)
	edge=DirectionalLight3D.new()
	edge.rotation_degrees=Vector3(-22,151,0)
	edge.light_energy=.184
	add_child(edge)
	glimmer=OmniLight3D.new()
	glimmer.position=Vector3(2.1,5.32,3.7)
	glimmer.omni_range=11.75
	glimmer.omni_attenuation=.87
	glimmer.light_specular=.4
	add_child(glimmer)
	glint=_lit(Color("88efff"),1.)
	gold=k.mat(BRASS,.35,.15)
	_floor()
	var builder=Vault.new()
	for j in 6: chambers.append(builder.build(k,self,j))
	_motes()
	hero_shadow=shadow(self,Vector2(.62,.42))
	enemy_shadow=shadow(self,Vector2(1.65,1.35))
	set_theme(0)

func _lit(c:Color,p:float):
	var mat=StandardMaterial3D.new()
	mat.albedo_color=c
	mat.emission_enabled=true
	mat.emission=c
	mat.emission_energy_multiplier=p
	return mat

func _floor():
	k.cyl(self,Vector3.DOWN*.83,11.6,13.86,1.6,TOP,96)
	k.cyl(self,Vector3.DOWN*.36,13.14,13.14,.67,NIGHT,96)
	k.cyl(self,Vector3.DOWN*.063,13.5,13.5,.093,Color("373851"),96)
	var pieces=SurfaceTool.new()
	pieces.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in [1.78,6.44,6.52,12.38,12.50]:
		var width=.044 if r>12 else .023
		var c=Color("a27654") if r!=12.5 else Color("e6d2a0")
		for i in 128:
			var a=R.direction(i*TAU/128.)
			var b=R.direction((i+1)*TAU/128.)
			_face(pieces,a*(r-width),a*(r+width),b*(r+width),b*(r-width),c,.012)
	for i in 16:
		var d=R.direction(i*TAU/16.)
		var t=d.cross(Y)
		var length=1.238 if i%4==0 else (.69 if i%2==0 else .38)
		_face(pieces,d*.14+t*.116,d*length,d*.14-t*.116,d*.026,BRASS,.014)
		for r in [6.48,12.42]:
			var p=d*r
			_face(pieces,p+t*.195,p+d*.395,p-t*.195,p-d*.395,Color("704553"),.015)
			_face(pieces,p+t*.148,p+d*.342,p-t*.148,p-d*.342,BRASS,.017)
			k.cyl(self,p+Y*.019,.108,.104,.019,glint,4)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.87
	pieces.set_material(mat)
	var floor_tiles=MeshInstance3D.new()
	floor_tiles.mesh=pieces.commit()
	floor_tiles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_tiles)
	k.cyl(self,Vector3.UP*.016,.281,.281,.013,gold,8)
	k.cyl(self,Vector3.UP*.023,.208,.208,.015,glint,8)

func _face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,h=0.):
	st.set_normal(Vector3.UP)
	st.set_color(col)
	for v in [a,d,c,a,c,b]: st.add_vertex(v+Vector3.UP*h)

func _motes():
	ms=MultiMesh.new()
	ms.transform_format=MultiMesh.TRANSFORM_3D
	var m=BoxMesh.new()
	m.size=Vector3.ONE
	m.material=glint
	ms.mesh=m
	ms.instance_count=160
	motes=MultiMeshInstance3D.new()
	motes.multimesh=ms
	motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)

func set_theme(idx:int):
	theme=idx
	for j in chambers.size():chambers[j].visible=j==idx
	var site=Vault.SITES[idx]
	var c=Vault.PAINT[site]
	glint.albedo_color=c
	glint.emission=c
	env.background_color=Vault.AIR[site].darkened(.6)
	env.fog_light_color=Vault.AIR[site]
	env.ambient_light_color=Color("b7b9f9").lerp(Vault.DYE[site].lightened(.5),.44)
	edge.light_color=c
	glimmer.light_energy=[1.88,2.28,2.03,2.24,2.01,2.27][idx]
	glimmer.light_color=Color(["becaff","fff1c6","ffcf92","ffe0ad","b7ffe9","ffeab9"][idx])

func shadow(parent:Node3D,size:Vector2):
	var n=k.group(parent,"Contact")
	for i in 3:
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=Color(.035,.022,.115,.135 if i<2 else .224)
		var s=k.cyl(n,Vector3.UP*(.034+i*.001),1,1,.001,mat,36)
		s.scale=Vector3(size.x,1,size.y)*(1.-.22*i)
		s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func animate(t,_cam,player,boss,visible_boss):
	Vault.clear_view(chambers[theme],_cam.global_position)
	hero_shadow.position=R.flat(player)
	hero_shadow.scale=Vector3.ONE*(1.-.168*player.y)
	enemy_shadow.visible=visible_boss
	enemy_shadow.position=R.flat(boss)
	enemy_shadow.scale=Vector3.ONE*(R.BODY[theme]*.89)*(1.-clampf(boss.y*.133,0,.731))
	if TrialPrefs.reduced_motion: t=0.
	for j in ms.instance_count:
		var a=j*2.39996+t*.028
		var r=5.+fposmod(j*7.4981,16.)
		var y=fposmod(j*5.131+t*(.729+j%3*.166),11.)
		var size=(.02+.011*(j%4))*sin(PI*y/11.)
		ms.set_instance_transform(j,Transform3D(Basis(Vector3(1,1,1).normalized(),a+t*.54).scaled(Vector3.ONE*size),R.direction(a)*r+Vector3.UP*y))
