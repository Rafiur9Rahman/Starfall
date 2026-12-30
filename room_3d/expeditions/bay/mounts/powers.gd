extends RefCounted
## Bounded, reusable effects in the same coordinates as the saddle.
## The wave hurtboxes use the expanding pulses in water.gd.
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const UP=Vector3.UP
const SHIELD=preload("res://room_3d/expeditions/bay/mounts/crescent.gdshader")
const MIST=Color("ccfff9")
const LEMON=Color("ffe798")
const AZURE=Color("67d7ff")
var shield:MeshInstance3D
var aura:ShaderMaterial
var fx
func build(h):
	fx=h.g.fx
	if not fx.enabled:return
	shield=MeshInstance3D.new()
	shield.name="Moonveil"
	var orb=SphereMesh.new()
	orb.height=4.74
	orb.radius=2.37
	orb.radial_segments=40
	orb.rings=20
	aura=ShaderMaterial.new()
	aura.shader=SHIELD
	aura.render_priority=2
	orb.material=aura
	shield.mesh=orb
	shield.position=UP*.33
	shield.scale=Vector3(1.06,.84,1.)
	shield.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield.hide()
	h.add_child(shield)
func clear():
	if shield:shield.hide()
func veil(h):
	var f=h.s_age/h.VEIL_TIME if h.id==1 else 2.
	if f>=1.:
		shield.hide()
		return
	shield.show()
	aura.set_shader_parameter("follow",f)
	var strength=sin(f*PI)
	var lead=h.position+UP*.34
	for n in 2:
		var axis=Vector3(.37 if n==0 else -.37,1.,-.14).normalized()
		var edge=axis.cross(Vector3.BACK).normalized()
		var b=edge.cross(axis)
		var phase=n*PI+f*2.31
		var p=lead+(b*cos(phase)+edge*sin(phase))*2.36
		fx.arc(lead,2.36,.069*strength,Color(MIST,strength),phase-2.8,2.8,32,axis)
		fx.arc(lead,2.31,.049*strength,Color(Color("8b89ff"),strength),phase-2.51,2.51,30,axis)
		fx.spark(p,.165*strength,LEMON)
	for i in 9:
		var off=R.direction(TAU*i/9.+f)*2.04
		var point=lead+off+UP*(.28+.51*sin(i*5.+f*7.))
		fx.glyph(point,.089*strength,MIST)
func cannon(origin:Vector3,end:Vector3,age:float,output:float):
	var v=end-origin
	var reach=v.length()
	if reach<.03 or output<.002:return
	var forward=v/reach
	var right=(UP if absf(forward.y)<.92 else Vector3.BACK).cross(forward).normalized()
	var top=forward.cross(right)
	var trunk=[origin]
	var arms=[[origin],[origin]]
	var push=minf(1.,reach*.75)
	for i in 25:
		var q=(i+1.)/25.
		var point=origin.lerp(end,q)+UP*.18*sin(q*PI)*push
		trunk.append(point)
		var a=q*18.-age*23.
		var layer=right*sin(a)+top*cos(a)
		for j in 2:
			var side=1. if j else -1.
			arms[j].append(point+layer*side*(.076+.22*q+.11*sin(q*PI))*smoothstep(.0,.24,q)*output*push)
		if i%2==1:
			var drop=point+(right*cos(i*2.172)+top*sin(i*2.172))*sin(PI*q)*.48*output
			fx.line(drop,drop-forward*.22*output,.039*output,MIST)
	fx.aura(trunk,.498*output,Color("1f8ff9dd"))
	fx.filament(trunk,.309*output,Color("2ccff3"))
	fx.filament(trunk,.125*output,Color("f5fff6"))
	for j in 2:
		fx.filament(arms[j],output*.074,MIST if j==0 else AZURE)
	for j in 4:
		var s=fposmod(age*4.7+j*.25,1.)
		var point=origin.lerp(end,s)+UP*.18*sin(s*PI)*push
		fx.arc(point,(.289+.29*s)*output,.036,Color(MIST,.75*output),j*1.72+age*8.,3.8,16,forward)
	fx.glow(end,1.13*output,Color("2bcfff73"))
	for j in 13:
		var q=fposmod(age*5.+j*.16,1.)
		var dir=(right*sin(j*2.414)+top*cos(j*2.414))*(.53+.37*sin(j))
		var leg=end+(dir-forward*.44)*output
		var at=end.lerp(leg,q)
		fx.line(at,at-dir*.17*output,.042*output,Color(MIST,1.-q))
		if j%2==1:fx.glyph(at,.092*output*(1.-q),MIST)
	fx.spark(end,.29*output,MIST)
