extends Node3D
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const Land=preload("res://room_3d/expeditions/bay/coast.gd")
const SKY=preload("res://room_3d/expeditions/bay/sky.gdshader")
const WATER=preload("res://room_3d/expeditions/bay/current.gdshader")
const OPEN_DEPTH=18.0
const BLUE_WATER=["086a8e","154b84","1a637f","137f96","44846c"]
const ABYSS=["08294e","0d1c45","0d3045","124f69","2b514b"]
var depth=OPEN_DEPTH
const UP=Vector3.UP
const PALETTES=[
# zenith, mid, haze, tint, outer sea, sand bars, deep water, shallows, sunlight
	["246cc1","63c2f3","a7e4f6","1daabd","167ca2","ffe69b","15678e","3aafac","ffebc9"],
	["4147a3","8683cf","ffa791","3c7fc0","575cb2","ae92b4","294179","336299","ffe2dc"],
	["397cbb","ffa970","ffe5ad","4099b1","506f98","efaf79","2b6482","418f96","ffcea1"],
	["2573ad","75dcea","fff1c9","36c1cc","137498","fff8ae","207b90","4cbdb5","ffedc9"],
	["6097d4","9ed5d1","ffeab4","43afa1","528d76","ffe890","246575","51ac88","ffebb7"]
]
var k
var coast=Land.new()
var hero_shadow
var surf
var dome=ShaderMaterial.new()
var env=Environment.new()
var sun=DirectionalLight3D.new()
var fill=DirectionalLight3D.new()
var battle:=false
var number:=0
var drift=[]
var marks
var boss_shadow

func _surface(label:String,sh:Shader,height:float,sub:int)->ShaderMaterial:
	var plane=PlaneMesh.new()
	plane.size=Vector2(226.,226.)
	plane.subdivide_depth=sub
	plane.subdivide_width=sub
	var mat=ShaderMaterial.new()
	mat.shader=sh
	var slot=k._piece(self,UP*height,plane,mat)
	slot.name=label
	slot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mat

func _shade(parent,radius:float):
	var disc=PlaneMesh.new()
	disc.size=Vector2.ONE*radius*2.
	var shadow=StandardMaterial3D.new()
	shadow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var ramp=GradientTexture2D.new()
	var colors=Gradient.new()
	colors.offsets=[0.,.56,1.]
	colors.colors=[Color("13133dc5"),Color("10285072"),Color("224b5800")]
	ramp.gradient=colors
	ramp.width=128
	ramp.height=128
	ramp.fill=GradientTexture2D.FILL_RADIAL
	ramp.fill_from=Vector2.ONE*.5
	ramp.fill_to=Vector2(1.,.5)
	shadow.albedo_texture=ramp
	shadow.render_priority=-1
	var node=k._piece(parent,UP*.017,disc,shadow)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func build(tool):
	k=tool
	var world=WorldEnvironment.new()
	dome.shader=SKY
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=dome
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d0e3ff")
	env.ambient_light_energy=.437
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=3.85
	env.tonemap_exposure=.986
	env.fog_enabled=true
	env.fog_density=.002
	env.fog_sky_affect=0.
	env.fog_aerial_perspective=.0
	env.fog_sun_scatter=0.
	env.fog_light_energy=.61
	world.environment=env
	add_child(world)
	sun.rotation_degrees=Vector3(-51,-36,0)
	sun.light_energy=.729
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=44.
	sun.shadow_opacity=.62
	sun.shadow_bias=.025
	add_child(sun)
	fill.rotation_degrees=Vector3(-25,146.,0)
	fill.light_color=Color("8eeaff")
	fill.light_energy=.333
	add_child(fill)
	surf=_surface("Moving surface",WATER,-.047,196)
	surf.render_priority=-3
	surf.set_shader_parameter("rim_radius",R.RADIUS)
	hero_shadow=_shade(self,.78)
	boss_shadow=_shade(self,2.63)
	coast.build(self,k)
	coast.sea.scale=Vector3.ONE
	marks=k.group(self,"Mooring line")
	for j in 16:
		var mark=k.group(marks,"Cork",R.direction(TAU*(j+.5)/16.)*(R.RADIUS+.47))
		k.ball(mark,Vector3.ZERO,Vector3(.178,.208,.178),Color("d36d42"),8)
		k.cyl(mark,UP*.036,.18,.175,.077,Color("fff4ce"),9)
		k.cyl(mark,UP*.204,.069,.066,.108,Color("7e4c34"),8)
		drift.append(mark)
	set_site(0)

func set_site(id:int):
	number=id
	coast.select_site(false)
	coast.sea.rotation.y=[-.121,-1.2,1.99,.05,0.][id]
	sun.light_energy=[.71,.62,.72,.78,.74][id]
	fill.light_color=Color(["83eafb","a7a6ff","ffac72","85ecff","89d8ea"][id])
	surf.set_shader_parameter("abyss",Color(ABYSS[id]))
	surf.set_shader_parameter("deep_blue",Color(BLUE_WATER[id]))
	surf.set_shader_parameter("deep",1.)
	var palette=PALETTES[id]
	dome.set_shader_parameter("dusk",1. if id==1 else .0)
	dome.set_shader_parameter("gold",1. if id==2 else .0)
	for j in 3:dome.set_shader_parameter(["zenith","cloudline","haze"][j],Color(palette[j]))
	surf.set_shader_parameter("surface",Color(palette[3]))
	surf.set_shader_parameter("horizon",Color(palette[4]))
	surf.set_shader_parameter("rim_light",Color("a9fee3"))
	sun.light_color=Color(palette[8])
	env.fog_light_color=Color(palette[2])
	env.fog_density=(.0051 if id==1 else .00176)
	boss_shadow.visible=id<R.BATTLES
	marks.hide()

func paint(t:float,pos:Vector3,drop:float,person:Vector3,wet:bool,lure:Vector3,activity:float,close:bool):
	coast.update(t,false)
	marks.visible=battle
	if battle:
		for i in drift.size():drift[i].position.y=.063*sin(t*2.21+i*1.8)
	surf.set_shader_parameter("edge",1. if battle else 0.)
	surf.set_shader_parameter("seconds",t)
	surf.set_shader_parameter("lens",.0 if close else .64)
	hero_shadow.position=R.flat(person)+UP*.02
	hero_shadow.scale=Vector3(1.82,1.,2.36)*clampf(1.-person.y*.18,.54,1.)
	hero_shadow.visible=wet
	var level=(1.-smoothstep(.1,1.4,absf(drop))) if number<3 else 0.
	boss_shadow.visible=level>0.
	boss_shadow.scale=Vector3(1.17,.8,.96)*maxf(.05,level)
	boss_shadow.position=R.flat(pos)+UP*.018
	surf.set_shader_parameter("swimmer",Vector3(pos.x,pos.z,level))
	surf.set_shader_parameter("depth_below",maxf(0.,-person.y))
	surf.set_shader_parameter("hunter",Vector3(person.x,person.z,(1.-smoothstep(.22,.72,absf(person.y))) if wet else 0.))
	surf.set_shader_parameter("float_at",Vector3(lure.x,lure.z,activity))
