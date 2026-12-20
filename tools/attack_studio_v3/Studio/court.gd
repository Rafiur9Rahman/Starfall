extends Node3D
## A small dusk practice court. Every prop, inlay and shadow is in 3D.
const Kit:=preload("res://room_3d/kit.gd")
const Score:=preload("res://score.gd")
const Puppet:=preload("res://performer.gd")
const EDGE:=Color("94734a")
const SLATE:=Color("38364e")
const TILE:=Color("25243f")
const DARK:=Color("241e39")
const COPPER:=Color("b36639")
const LIGHT:=Color("ffbd69")
const CREAM:=Color("ffedbb")
const RIM:=Color("d48f48")
const BROWN:=Color("633241")
const RUSSET:=Color("a6543d")
const SLAB:=Color("5a566d")
const TARGET_Z:=[1.48,3.16,3.52]
const DEPTH:=.151
const CENTRE:=Vector3(0,0,1.24)
var k:=Kit.new()
var target:Node3D
var pad:Node3D
var pivot:Node3D
var shock:Node3D
var camera:=Camera3D.new()
var director:=0
var shadows:Array[Node3D]=[]
var lamps:Array[Node3D]=[]
var balustrade:Node3D
var haze:Array[Node3D]=[]
var sparks:Node3D
var backdrop:MeshInstance3D
var brass:StandardMaterial3D
var contact_material:ShaderMaterial
var target_world:Vector3
var key:DirectionalLight3D
var zoom_factor:=1.
var turn:=0.
var tilt:=0.
var face_towards:=1.
var bow_ready:=false
var centre_view:=false
var sword_front:=false
var box_mode:=false
var locked:=false
var lock_frame:=0.

func _ready() -> void:
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=3.15
	camera.near=8.61
	camera.far=80.
	camera.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("17172c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d7dbff")
	env.ambient_light_energy=.46
	camera.environment=env
	key=_light(Vector3(-44,-43,2),Color("ffdfc4"),.96)
	key.shadow_enabled=true
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance=22.
	key.shadow_bias=.065
	key.shadow_normal_bias=1.15
	key.shadow_opacity=.62
	_light(Vector3(-17,57,0),Color("c4cbff"),.42)
	_light(Vector3(-18,148,0),Color("ffe1ee"),.88)
	brass=k.mat(RIM,.31,.065)
	_backdrop()
	_stone()
	_posts()
	_target()
	for i in 3:
		shadows.append(_shadow(self,.57 if i<2 else 1.06,.61 if i<2 else .8,.44 if i<2 else .26))
	_dust()

func _light(rot:Vector3,hue:Color,strength:float) -> DirectionalLight3D:
	var source:=DirectionalLight3D.new()
	add_child(source)
	source.rotation_degrees=rot
	source.light_color=hue
	source.light_energy=strength
	return source

func _backdrop() -> void:
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
float hash(vec2 p) {return fract(52.982*fract(dot(p,vec2(0.0671,0.00583))));}
void fragment(){
	vec2 uv=SCREEN_UV;
	float d=length((uv-vec2(.5,.49))*vec2(1.1,1.6));
	vec3 zenith=vec3(.064,.055,.138);
	vec3 horizon=vec3(.29,.26,.45);
	vec3 c=mix(zenith,horizon,1.-smoothstep(.0,.96,d));
	float slope=.276+.039*sin(uv.x*13.)+.032*sin(uv.x*24.)+.015*sin(uv.x*64.);
	c+=vec3(.053,.055,.095)*smoothstep(.05,.35,uv.y);
	c=mix(c,vec3(.16,.16,.31),smoothstep(slope-.001,slope+.001,uv.y));
	float ridge=.34+.04*sin(uv.x*21.+2.4)+.021*sin(uv.x*44.);
	c=mix(c,vec3(.1,.096,.22),smoothstep(ridge-.001,ridge+.001,uv.y));
	c+=vec3(.09,.045,.05)*smoothstep(.2,.77,uv.y);
	vec2 tile=uv*vec2(52.,29.);
	vec2 cell=floor(tile);
	float seed=hash(cell);
	float dot_star=length(fract(tile)-.2-.6*vec2(hash(cell*7.),hash(cell+21.)));
	c+=vec3(.75,.62,.34)*smoothstep(.89,1.,seed)*(1.-smoothstep(.0,.038,dot_star));
	ALBEDO=c;
}"""
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	var quad:=QuadMesh.new()
	quad.size=Vector2(46,30)
	backdrop=k._piece(camera,Vector3(0,0,-46),quad,mat)
	backdrop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _shadow(p:Node3D,w:float,d:float,strength:float) -> MeshInstance3D:
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform float strength;
void fragment(){
	float s=length(UV*2.-1.);
	ALBEDO=vec3(.028,.012,.072);
	ALPHA=(1.-smoothstep(.0,1.,s))*strength;
}"""
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("strength",strength)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(w,d)
	var node:=k._piece(p,Vector3.UP*.004,plane,mat)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func _ring(p:Node3D,r:float,width:float,height:float,tint:Variant,count:=144) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var a:=Vector3.BACK.rotated(Vector3.UP,TAU*i/count)
		var b:=Vector3.BACK.rotated(Vector3.UP,TAU*(i+1)/count)
		k._facet(st,[a*r,a*(r+width),b*(r+width),b*r],Vector3.UP)
	var mesh:=k._piece(p,Vector3.UP*height,st.commit(),tint)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _stone() -> void:
	var platform:=k.group(self,"Inlaid slate",CENTRE)
	k.cyl(platform,Vector3(0,-.55,0),5.68,5.6,.32,DARK,96)
	k.cyl(platform,Vector3(0,-.158,0),5.69,5.69,.044,EDGE,96)
	var floor_mat:=k.mat(TILE)
	floor_mat.metallic_specular=.012
	k.cyl(platform,Vector3(0,-.07,0),5.69,5.65,.14,floor_mat,96)
	# A darker apron continues the floor to the edge of the stage camera.
	var rim:=ShaderMaterial.new()
	rim.shader=Shader.new()
	rim.shader.code="""shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment(){ if (VERTEX.z < -12.) discard; ALBEDO=vec3(.094,.077,.18); }"""
	var apron:=k.cyl(platform,Vector3(0,-.128,0),10.,10.,.04,rim,96)
	apron.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gilt:=k.mat(Color("796458"),.23,.035)
	var inlay:=k.mat(Color("3d374f"),.13)
	for distance in [2.76,2.82,3.93,4.38,4.44,5.16]:
		_ring(platform,distance,.011 if distance<4. else .021,.0015,gilt)
	_ring(platform,2.9,.24,.001,inlay)
	_ring(platform,2.97,.096,.0016,TILE)
	_ring(platform,4.42,.18,.001,inlay)
	_ring(platform,2.17,.012,.001,SLAB)
	_ring(platform,.58,.008,.001,inlay)
	for j in 48:
		var step:=k.group(platform,"Dial")
		step.rotation.y=TAU*j/48.
		k.box(step,Vector3(0,.001,3.02),Vector3(.011,.003,.16 if j%3==0 else .068),gilt)
		if j%3==0:
			k.box(step,Vector3(0,-.003,3.55),Vector3(.007,.009,.73),inlay)
			var star:=k.star(step,Vector3(0,.002,3.55),.121 if j%6==0 else .055,gilt)
			star.rotation.x=-PI*.5
			star.scale.z=.13
		if j%6==0:
			k.box(step,Vector3(0.,-.003,1.66),Vector3(.007,.009,1.89),inlay)
			var gem:=k.box(step,Vector3(0,.001,2.164),Vector3(.086,.002,.086),gilt)
			gem.rotation.y=PI*.25
			k.box(step,Vector3(0,.002,2.16),Vector3(.048,.002,.048),TILE).rotation.y=PI*.25
		if j%4==0:
			k.box(step,Vector3(0.,.001,4.11),Vector3(.047,.002,.231),inlay).rotation.y=PI*.25
	var centre:=k.star(platform,Vector3.UP*.002,.431,inlay,8)
	centre.rotation.x=-PI*.5
	centre.scale.z=.13
	k.batch(platform)

func _posts() -> void:
	var rail:=k.group(self,"Distant balustrade",CENTRE)
	balustrade=rail
	var stone:=k.mat(Color("24233c"))
	var copper:=k.mat(Color("5a4143"),.18)
	var flame:=k.mat(Color("ffb860"),.0,1.32)
	var post_count:=24
	for j in post_count:
		var angle:=TAU*(j+.5)/post_count
		var post:=k.group(rail,"Column")
		post.rotation.y=angle
		var loc:=Vector3(0,0,5.295)
		var tall:=j%3==0
		k.cyl(post,loc+Vector3.UP*.063,.24,.226,.125,DARK,8)
		k.cyl(post,loc+Vector3.UP*.124,.205,.21,.072,copper,8)
		k.cyl(post,loc+Vector3.UP*.294,.188,.133,.296,stone,8)
		k.cyl(post,loc+Vector3.UP*.465,.153,.198,.072,DARK,8)
		k.cyl(post,loc+Vector3.UP*.512,.203,.185,.038,copper,8)
		if tall:
			k.cyl(post,loc+Vector3.UP*.597,.125,.117,.18,DARK,8)
			k.cyl(post,loc+Vector3.UP*.676,.143,.161,.044,copper,8)
			k.cyl(post,loc+Vector3.UP*.858,.085,.109,.31,flame,6)
			for corner in 6:
				var across:=Vector3.BACK.rotated(Vector3.UP,TAU*corner/6.)
				k.rod(post,loc+Vector3.UP*.681+across*.116,loc+Vector3.UP*1.014+across*.141,.012,copper,6)
			k.cyl(post,loc+Vector3.UP*1.03,.197,.131,.052,copper,6)
			k.cyl(post,loc+Vector3.UP*1.125,.153,.016,.162,DARK,6)
			k.ball(post,loc+Vector3.UP*1.21,Vector3.ONE*.032,copper,8)
			var glow:=_halo(rail,loc.rotated(Vector3.UP,angle)+Vector3.UP*.855,1.08,Color("ffa34b"))
			lamps.append(glow)
		var a:Vector3=loc.rotated(Vector3.UP,angle)
		var b:Vector3=loc.rotated(Vector3.UP,angle+TAU/post_count)
		k.rod(rail,a+Vector3.UP*.365,b+Vector3.UP*.365,.044,stone,8)
		k.rod(rail,a+Vector3.UP*.409,b+Vector3.UP*.409,.012,copper,6)
		for section in 4:
			var pos:=a.lerp(b,(section+1.)/5.)
			k.rod(rail,pos,pos+Vector3.UP*.332,.033,DARK,6)
	rail.scale.y=.8
	k.batch(rail)

func _halo(parent:Node3D,pos:Vector3,width:float,tone:Color) -> MeshInstance3D:
	var plane:=QuadMesh.new()
	plane.size=Vector2.ONE*width
	var sh:=Shader.new()
	sh.code="""shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled;
uniform vec3 tint : source_color;
void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}
void fragment(){float d=length(UV*2.-1.);ALBEDO=tint;ALPHA=.48*pow(max(0.,1.-d),3.);}"""
	var mat:=ShaderMaterial.new()
	mat.shader=sh
	mat.set_shader_parameter("tint",tone)
	var halo:=k._piece(parent,pos,plane,mat)
	halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return halo

func _target() -> void:
	target=k.group(self,"Practice post")
	_shadow(target,.92,.91,.51)
	k.cyl(target,Vector3.UP*.052,.356,.31,.105,DARK,12)
	k.cyl(target,Vector3.UP*.108,.311,.28,.044,brass,12)
	k.cyl(target,Vector3.UP*.142,.278,.21,.066,BROWN,12)
	k.cyl(target,Vector3.UP*.184,.214,.194,.026,COPPER,12)
	pivot=k.group(target,"Spring",Vector3.UP*.16)
	k.cyl(pivot,Vector3.UP*.362,.115,.079,.74,RUSSET,10)
	for h in [.058,.116,.416,.467,.527]:
		k.cyl(pivot,Vector3.UP*h,.128,.128,.034,brass if h in [.058,.467] else BROWN,10)
	pad=k.group(pivot,"Practice shield",Vector3.UP*.793)
	shock=k.group(pad,"Aster")
	var lacquer:=k.mat(Color("9c3544"),.12)
	var leather:=k.mat(Color("713341"))
	var ivory:=k.mat(Color("ffe5ae"))
	var blue:=k.mat(Color("443052"))
	for r in [[.0,.424,.218,BROWN],[-.018,.43,.121,leather],[-.104,.433,.044,brass],[-.123,.397,.036,blue],[-.142,.315,.013,ivory],[-.151,.283,.013,lacquer],[-.161,.212,.013,ivory],[-.17,.157,.013,lacquer],[-.177,.101,.014,blue]]:
		k.cyl(shock,Vector3(0.,0.,r[0]),r[1],r[1],r[2],r[3],24).rotation.x=PI*.5
	for i in 12:
		var a:=TAU*i/12.
		k.ball(shock,Vector3(cos(a)*.36,sin(a)*.36,-.149),Vector3(.021,.021,.012),brass,8)
		k.box(shock,Vector3(cos(a)*.421,sin(a)*.421,-.035),Vector3(.018,.061,.14),brass,.005).rotation.z=a
	k.star(shock,Vector3(0,0,-.189),.093,k.mat(CREAM,.09,.24)).rotation.y=PI
	k.cyl(shock,Vector3(0.,0.,.103),.38,.383,.034,RUSSET,16).rotation.x=PI*.5
	for s in [-1.,1.]:
		k.box(shock,Vector3(s*.14,0,.123),Vector3(.062,.657,.043),BROWN,.01)
	k.batch(shock)

func _dust() -> void:
	sparks=k.group(self,"Drift")
	var random:=RandomNumberGenerator.new()
	random.seed=17
	for i in 92:
		var pos:=CENTRE+Vector3(random.randf_range(-4.,4.),random.randf_range(.1,3.),random.randf_range(-4.,4.))
		if absf(pos.x)<1. and absf(pos.z-1.2)<2.3:continue
		var mote:=k.ball(sparks,pos,Vector3.ONE*random.randf_range(.003,.009),k.mat(Color("fdd890"),.0,.68),6)
		mote.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		haze.append(mote)

func place_target(weapon:int,frame:float,steps:=3) -> void:
	var spring:=0.
	var yaw:=0.
	for slot in Score.CONTACTS[weapon].size():
		if weapon==Score.SWORD and slot>=steps:break
		var age:float=frame-Score.CONTACTS[weapon][slot]
		if age>=0.:
			var energy:float=[.297,.138,.39][weapon]
			if slot==2:energy=.446
			var sign_x:=0. if slot==2 else (-1. if slot==1 else 1.)
			var amount:=energy*exp(-age*.091)*sin(age*.322)
			spring+=amount
			yaw+=sign_x*amount*(1.15 if weapon==0 else .4)
	var facing:float=(1.265 if sword_front else .82) if weapon==0 else (1.06 if weapon==2 else (.98 if bow_ready else .59))
	if centre_view:facing=.155
	facing*=face_towards
	target.position=Vector3.BACK*TARGET_Z[weapon]+Vector3.BACK.rotated(Vector3.UP,facing)*.19
	pivot.rotation.x=spring
	pad.rotation.y=facing+yaw
	pad.rotation.z=.46*yaw
	shock.position.z=.13*spring
	target_world=shock.to_global(Vector3.FORWARD*.184)

func frame_view(typ:int,f:float,mode:int) -> void:
	var z:float=TARGET_Z[typ]
	var theta:float=[2.356,1.52,-.923][typ]
	var pitch:float=[.522,.164,.171][typ]
	var span:float=[3.06,2.99,3.13][typ]
	var mid:=Vector3(.0,.939 if typ==0 else .891,z*(.362 if typ==0 else .47))
	sword_front=typ==0 and mode==1
	centre_view=typ==0 and mode in [0,2,5]
	if typ==0 and mode==0:
		theta=PI
		pitch=.659
		span=3.17
		mid.y=1.033
		mid.z=.43
	if typ==2:
		mid.y=1.016
		span=3.17
	if mode==0 and typ==1 and (f<62 or f>=215):
		theta=-1.095-1.678*(1.-smoothstep(1.,53.,minf(f,271.-f)))
		mid.z=.163
		span=2.59
		pitch=.245
		if box_mode:
			theta=-.119-.977*smoothstep(32.,55.,minf(f,271.-f))
			mid.x=.21
			mid.z=.018
			span=2.42
			pitch=.14
	if mode==1:
		theta=[2.12,1.748,2.164][typ]
		pitch=.165 if typ!=2 else .235
		span=[3.04,3.24,3.23][typ]
	elif mode==2:
		theta=[2.74,2.78,2.363][typ]
		pitch=.386 if typ!=2 else .441
		span=[3.25,3.78,3.74][typ]
		mid.x=.0
		mid.y=.865 if typ!=2 else .984
		mid.z=(.38 if typ!=2 else .452)*z
	elif mode==3:
		theta=[.87,-1.145,-.937][typ]
		pitch=.089 if typ!=2 else .128
		span=[2.96,2.62,2.42][typ]
		mid.z=.32 if typ!=2 else .473
		mid.y=.92 if typ!=2 else .988
	elif mode==4:
		theta=1.376 if typ==2 else 1.52
		pitch=.18
		span=[3.02,3.41,3.32][typ]
	if typ==0 and mode==1:
		theta=.409
		span=3.39
		pitch=.445
		mid.y=1.075
	if typ==0 and mode==5:
		theta=2.048
		span=3.27
		pitch=.373
		mid.y=1.061
		mid.z=.563
	if typ==1 and bow_ready:
		theta=-.967
		pitch=.198
		span=3.15
	balustrade.rotation.y=.218 if typ==2 else 0.
	face_towards=-1. if (typ==2 or (typ==1 and bow_ready)) and theta<0. else 1.
	theta+=turn
	pitch=clampf(pitch+tilt,.035,1.25)
	camera.size=span*zoom_factor
	camera.position=mid+Vector3(-sin(theta)*cos(pitch),sin(pitch),cos(theta)*cos(pitch))*13.
	camera.look_at(mid,Vector3.UP)

func update(a:Puppet,f:float,mode:int) -> void:
	box_mode=a.item_box
	frame_view(a.kind,lock_frame if locked else f,mode)
	place_target(a.kind,f,a.strikes)
	target.visible=not (mode==5 and a.kind==1) and not (a.kind==1 and a.item_box and mode==0 and ((lock_frame if locked else f)<62. or (lock_frame if locked else f)>=215.))
	for i in 2:
		var at:Vector3=a.feet[i]
		shadows[i].position=Vector3(at.x,.006,at.z+.035)
		shadows[i].scale=Vector3.ONE*clampf(1.-(at.y-.11)*5.,.5,1.)
	shadows[2].position=Vector3(a.m._hips.position.x,.004,a.m._hips.position.z)
	for j in haze.size():
		haze[j].scale=Vector3.ONE*.006*(.23+.4*(sin(f*.044+j*1.24)+1.))
	sparks.position=Vector3(.046*sin(f*.031),f*.00078,0.)
