extends Node3D
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## V3 particles, filaments and materials. The live actor carries the cast.
## A released projectile, a spark and the past sword trail stay in the world.
const Kit:=preload("res://room_3d/kit.gd")
const Flare:=preload("res://room_3d/combat_flare.gdshader")
const Dial:=preload("res://room_3d/combat_astrolabe.gdshader")
const Score:=preload("res://room_3d/expeditions/shared/combat_score.gd")
const Puppet:=preload("res://room_3d/expeditions/bay/combat_performer.gd")
const COLORS:=[Color("ff9b42"),Color("43edc5"),Color("ae78ff")]
const PALE:=[Color("fff2ac"),Color("c6fff1"),Color("ffe1ff")]
const WHITE:=Color("fff8e4")
const TYPES:=[0,1,2]
const IMPACT_LIFE:=24.
const TRACE_SAMPLES:=28
const TRACE_AGE:=8.6
const MAX_HISTORY:=12
const ARROW_FADE:=63.
var kit:Kit
var camera:Camera3D
var eye:Basis
var blade_outer:=PackedVector3Array()
var blade_inner:=PackedVector3Array()
var samples:=PackedFloat32Array()
var mark:MeshInstance3D
var hit_at:=Vector3.ZERO
var hit_frame:=Basis.IDENTITY
var hit_type:=-1
var hit_cut:=0
var hit_age:=0.
var block:=false
var flash:MeshInstance3D
var lance:MeshInstance3D
var trail:MeshInstance3D
var strand:MeshInstance3D
var ring:MeshInstance3D
var sigil:Node3D
var circle:MeshInstance3D
var etching:ShaderMaterial
var attunement:MeshInstance3D
var palm_light:MeshInstance3D
var glimmer:MeshInstance3D
var corona:MeshInstance3D
var radiance:MeshInstance3D
var loop_edge:MeshInstance3D
var arc:MeshInstance3D
var grains:Array[MeshInstance3D]=[]
var shards:Array[MeshInstance3D]=[]
var charge:Array[MeshInstance3D]=[]
var arrow:Node3D
var flying:Node3D
var light:OmniLight3D
var enabled:=true
var charge_time:=0.
var tints:Array[StandardMaterial3D]=[]
var bright:Array[StandardMaterial3D]=[]

func setup(kits:Kit,lens:Camera3D) -> void:
	kit=kits
	camera=lens
	for k in 3:
		tints.append(_glow(COLORS[k]))
		bright.append(_glow(PALE[k]))
	mark=_ribbon()
	trail=_ribbon()
	strand=_ribbon()
	ring=_ribbon()
	light=OmniLight3D.new()
	light.omni_range=1.61
	light.shadow_enabled=false
	preload("res://room_3d/lighting.gd").limit_outdoor_light(light)
	add_child(light)
	flash=_sprite(false)
	lance=_sprite(true)
	attunement=_sprite(false)
	palm_light=_sprite(false)
	glimmer=_sprite(true)
	corona=_sprite(false)
	radiance=_sprite(false)
	loop_edge=_ribbon()
	arc=_ribbon()
	etching=ShaderMaterial.new()
	etching.shader=Dial
	var surface:=QuadMesh.new()
	surface.size=Vector2.ONE*2.64
	circle=kit._piece(self,Puppet.CIRCLE_CENTER,surface,etching)
	circle.name="Nightfall magic circle"
	circle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 22:
		var piece:=kit.cyl(self,Vector3.ZERO,.0,.016,.109,tints[0],5)
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grains.append(piece)
	for i in 12:
		var star:=kit.star(self,Vector3.ZERO,.048,bright[0])
		star.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shards.append(star)
	for i in 13:
		var mote:=kit.star(self,Vector3.ZERO,.038,bright[2])
		mote.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		charge.append(mote)
	flying=kit.group(self,"Moon seed")
	for i in 2:
		var pearl:=kit.cyl(flying,Vector3.UP*(.058 if i==0 else -.058),.078 if i==0 else 0.,0. if i==0 else .078,.117,bright[2],6)
		pearl.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sigil=kit.group(self,"Gather")
	for i in 2:
		var jewel:=kit.star(sigil,Vector3.ZERO,.156 if i==0 else .122,bright[2] if i==0 else tints[2])
		jewel.rotation.z=i*PI*.25
		jewel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _glow(color:Color) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=color
	return mat

func _sprite(star:bool) -> MeshInstance3D:
	var mat:=ShaderMaterial.new()
	mat.shader=Flare
	mat.set_shader_parameter("glint",star)
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	var panel:=kit._piece(self,Vector3.ZERO,quad,mat)
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return panel

func _beam(node:MeshInstance3D,where:Vector3,radius:float,hue:Color,power:float,spin:=0.) -> void:
	node.visible=enabled and power>.001 and radius>.0005
	if not node.visible:return
	node.position=where
	node.basis=eye*Basis(Vector3.BACK,spin)*Basis.from_scale(Vector3.ONE*radius)
	node.material_override.set_shader_parameter("shade",hue)
	node.material_override.set_shader_parameter("gain",power)

func _ribbon() -> MeshInstance3D:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var node:=kit._piece(self,Vector3.ZERO,ImmediateMesh.new(),mat)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

# Exercise the actual material permutations once on the tiny loading viewport.
# The real rigs, lights and particles remain local to the training yard.
func prime(k:Kit) -> void:
	kit = k
	_sprite(true)
	var line := _ribbon()
	var strip := line.mesh as ImmediateMesh
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	_pair(strip,Vector3.LEFT,Vector3.RIGHT,Color.WHITE,Color.WHITE)
	_pair(strip,Vector3(-1,1,0),Vector3(1,1,0),Color.WHITE,Color.WHITE)
	strip.surface_end()
	for shader in [Dial,preload("res://room_3d/expeditions/bay/combat_item_box.gd").Weave]:
		var paint := ShaderMaterial.new()
		paint.shader = shader
		k.box(self,Vector3.ZERO,Vector3.ONE,paint)
		k._piece(self,Vector3.ZERO,QuadMesh.new(),paint)
	k.star(self,Vector3.ZERO,.16,_glow(Color.WHITE))

func _pair(strip:ImmediateMesh,a:Vector3,b:Vector3,left:Color,right:Color) -> void:
	strip.surface_set_color(left)
	strip.surface_add_vertex(a)
	strip.surface_set_color(right)
	strip.surface_add_vertex(b)

# Record real world positions. A retreat, strafe or camera turn cannot
# drag the older end of the stroke along with the current hand.
func _trace(a:Puppet,f:float) -> void:
	if samples.size() and f<=samples[-1]:
		samples.clear()
		blade_outer.clear()
		blade_inner.clear()
	if samples.size()>=MAX_HISTORY:
		samples.remove_at(0)
		blade_outer.remove_at(0)
		blade_inner.remove_at(0)
	samples.append(f)
	blade_outer.append(to_global(a.tip))
	blade_inner.append(to_global(a.anchor.lerp(a.tip,.265)))

func _tip(points:PackedVector3Array,frame:float) -> Vector3:
	for i in range(1,samples.size()):
		if samples[i]>=frame:
			var weight:=clampf(inverse_lerp(samples[i-1],samples[i],frame),0.,1.)
			return to_local(points[i-1].lerp(points[i],weight))
	return to_local(points[-1])

func _sweep(f:float,steps:int,lightning:bool) -> void:
	var power:=Puppet.pulse(f,30,37,47,53)
	if steps>1:power+=Puppet.pulse(f,67,74,83,89)
	var heavy:=steps==3 and f>101.
	if heavy:power=Puppet.pulse(f,110,115,124,131)
	if not enabled or power<.001:return
	trail.visible=true
	strand.visible=true
	var ribbon:=trail.mesh as ImmediateMesh
	var edge:=strand.mesh as ImmediateMesh
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	edge.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var outer:=blade_outer
	var inner:=blade_inner
	for i in TRACE_SAMPLES:
		var t:=float(i)/(TRACE_SAMPLES-1)
		var tick:=f-(7.2 if heavy else TRACE_AGE)*(1.-t)
		var top:=_tip(outer,tick)
		var bottom:=top.lerp(_tip(inner,tick),(.78 if heavy else .66)*t)
		var opacity:=power*t*(.45+.55*t)
		_pair(ribbon,top,bottom,Color("36aaff" if lightning else "ffae5a",.73*opacity),Color("3755e3" if lightning else "ec5751",.013*opacity))
		_pair(edge,top,top.lerp(bottom,.085),Color("e5fcff" if lightning else "fff8b2",opacity),Color("e5fcff" if lightning else "fff8b2",.16*opacity))
	ribbon.surface_end()
	edge.surface_end()
	_beam(flash,_tip(outer,f),.63,COLORS[0],power*.76)

func _scar(slot:int,age:float) -> void:
	# A narrow afterglow runs along the shield face, following its spring.
	# Each stroke is cut by the edge rather than the end of the blade.
	var life:float=[27.,28.,31.][slot]
	if not enabled or age<0. or age>life:return
	var amount:float=(1.-smoothstep(5.,life,age))*(.47+.53*exp(-age*.19))
	var reach:=.35+.65*smoothstep(0.,5.,age)
	var node:=mark
	node.visible=true
	var mesh:=node.mesh as ImmediateMesh
	var normal:=global_basis.inverse()*hit_frame
	var axes:=[Vector3(.733,-.681,0.),Vector3(-.733,-.681,0.),Vector3(.015,-1.,0.)]
	var dir:Vector3=normal*axes[slot]
	var perp:=dir.cross(normal.z)
	var centre:=to_local(hit_at)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 27:
		var v:=float(i)/26.
		var span:=sin(PI*v)
		var at:=centre+dir*((-.36+.76*v)*reach)
		var w:=perp*(.003+.031*span*amount)
		_pair(mesh,at-w,at+w,Color(PALE[0],span*amount),Color(COLORS[0],span*amount*.73))
	mesh.surface_end()

func _halo(pos:Vector3,frame:Basis,radius:float,power:float,k:int,waves:int) -> void:
	if power<.01 or not enabled:return
	ring.visible=true
	var mesh:=ring.mesh as ImmediateMesh
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 73:
		var th:=i*TAU/72.
		var unit:=frame*Vector3(cos(th),sin(th),0.)
		var pulse:=absf(cos(th*waves))
		var width:float=.019+.015*pulse*pulse*pulse
		_pair(mesh,pos+unit*radius,pos+unit*(radius-width),Color(PALE[k],power*(.55+.45*pulse)),Color(COLORS[k],.19*power))
	mesh.surface_end()

func _light(pos:Vector3,k:int,amount:float) -> void:
	if enabled and amount>.005:
		light.visible=true
		light.position=pos
		light.light_color=COLORS[k]
		light.light_energy=.83*amount

func _burst(pos:Vector3,age:float,k:int,slot:int) -> void:
	if age<0. or age>=IMPACT_LIFE or not enabled:return
	var local:=eye
	var point:=pos+local.z*.057
	var mag:float=[.89,.77,1.26][k]
	if k==0 and slot==2:mag=1.17
	var t:=age/IMPACT_LIFE
	var decay:=pow(1.-t,2.)
	if k==0 and slot!=2:decay*=1.-.63*smoothstep(2.5,9.,age)
	var bloom:=mag*(.94+.33*sin(t*PI))
	_beam(flash,point,1.28*bloom,COLORS[k],1.35*decay)
	_beam(lance,point,bloom*.78,PALE[k],1.25*decay,.14+.023*age)
	_light(point+Vector3.UP*.09,k,1.55*decay)
	_halo(point,local,.075+(.64*mag)*(1.-decay),decay,k,6)
	for i in grains.size():
		var node:=grains[i]
		var a:=TAU*fposmod(.61803*i+.159*slot+.292*k,1.)
		var h:=.7+.21*sin(i*3.13+5.)+.17*cos(i*1.24)
		var dir:Vector3=local*Vector3(cos(a),sin(a),.46*sin(i*2.8))
		var dist:float=mag*(.05+h*(t*2.16-t*t))
		node.visible=true
		node.material_override=bright[k] if i%2 else tints[k]
		node.position=point+dir*dist-Vector3.UP*.417*t*t
		node.basis=Basis(Quaternion(Vector3.DOWN,dir.normalized()))*Basis.from_scale(Vector3(.91,1.56*h,.91)*maxf(.001,decay))
	for i in shards.size():
		var star:=shards[i]
		var th:=i*2.4+slot
		var dir:=local*Vector3(cos(th),sin(th),.38)
		star.position=point+dir*mag*(.069+t*(.514+.212*sin(i*7.3)))-Vector3.UP*.363*t*t
		star.visible=true
		star.material_override=bright[k] if i%3 else tints[k]
		star.basis=local*Basis(Vector3.BACK,.7*t+i)*Basis.from_scale(Vector3.ONE*maxf(.001,(1.-t)*(.86+.52*sin(13.*t+i))))

func _streak(k:int,end:Vector3,tail:Vector3) -> void:
	if not enabled:return
	trail.visible=true
	strand.visible=true
	var strip:=trail.mesh as ImmediateMesh
	var edge:=strand.mesh as ImmediateMesh
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	edge.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for j in TRACE_SAMPLES:
		var t:=float(j)/(TRACE_SAMPLES-1)
		var pos:=tail.lerp(end,t)
		var up:=eye.y*(.029 if k==1 else .115)*t*t
		var power:float=t*t
		_pair(strip,pos-up,pos+up,Color(COLORS[k],power*.45),Color(COLORS[k],power*.55))
		_pair(edge,pos-up*.22,pos+up*.19,Color(PALE[k],power),Color(PALE[k],.68*power))
	strip.surface_end()
	edge.surface_end()

func _call_bow(a:Puppet,f:float) -> void:
	if not a.item_box or not enabled or a.summon.amount<.001:return
	var power:=a.summon.amount
	var local:=eye
	var grip:=a.anchor
	var time:=minf(f,271.-f)
	var form:=a.summon.progress
	var spread:=minf(form*1.22,1.)
	var branch:=global_basis.inverse()*a.weapon.global_basis
	var shine:=Puppet.pulse(time,13.,21.,23.,34.)
	_light(grip+Vector3.UP*.08,1,power*.63)
	_beam(flash,grip,.77,COLORS[1],.66*power+.35*shine)
	_beam(lance,grip,.48,PALE[1],.89*shine,time*.083)
	# Two strands of light start at the hand, following the bow's limbs
	# in opposite directions. The string closes from both tips.
	for side in 2:
		var s:=1. if side else -1.
		var end:=_limb_point(grip,branch,s,spread)
		var part:float=power*(1.-smoothstep(34.,41.,time))*smoothstep(20.,24.,time)
		_beam(attunement if side else palm_light,end,.442,COLORS[1],part*1.02)
		_beam(glimmer if side else corona,end,.243,PALE[1],part,time*.124)
		var strip:=loop_edge if side else arc
		var surface:=strip.mesh as ImmediateMesh
		strip.visible=true
		surface.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 29:
			var u:=i/28.
			var phase:=i*.226+time*.192+side*PI
			var spiral:=branch.x*cos(phase)+branch.z*sin(phase)
			var reach:=clampf(spread*(.18+.82*u),.003,1.)
			var stream:=_limb_point(grip,branch,s,reach)
			stream+=spiral*(.075+.085*(1.-spread)+.021*sin(phase*2.))
			var edge:=sin(PI*u)*power
			_pair(surface,stream-spiral*.006*edge,stream+spiral*.023*edge,Color(PALE[1],.98*edge),Color(COLORS[1],.22*edge))
		surface.surface_end()
	for i in charge.size():
		var q:=charge[i]
		var s:=1. if i%2==1 else -1.
		var v:=fposmod(i*.618+time*.013,1.)
		var theta:=time*.153+2.4*i
		var towards:=_limb_point(grip,branch,s,spread*v)
		var radius:=.09+.21*(1.-sin(form*2.4))+.069*sin(v*4.)
		q.position=towards+branch*Vector3(cos(theta)*radius,s*(.117+.071*sin(theta)),sin(theta)*radius)
		q.visible=true
		q.material_override=bright[0] if i%3==0 else bright[1]
		q.basis=local*Basis(Vector3.BACK,.57*theta)*Basis.from_scale(Vector3.ONE*maxf(.001,power*(.78+.42*cos(5.*v))))
	if time>=34.:
		_beam(lance,grip+branch*Vector3(.163,0,0),.37,PALE[1],Puppet.pulse(time,36.,40.,41.,46.),time*.065)

func _limb_point(grip:Vector3,frame:Basis,side:float,p:float) -> Vector3:
	var dx:float=-.089*smoothstep(.15,.49,p)+.252*smoothstep(.55,.94,p)
	return grip+frame*Vector3(dx,side*.648*p,0.)

func _shot(a:Puppet,f:float) -> void:
	_call_bow(a,f)
	var form:=Puppet.pulse(f,101,105,111,114)
	if form>0.:
		_beam(lance,a.nock_at-global_basis.inverse()*a.weapon.global_basis.x*a.arrows*Puppet.ARROW_END,.27,COLORS[1],form,.2)
	if f>=130. and f<153.:
		var glint:=Puppet.pulse(f,133,138,141,150)
		_beam(lance,a.nock_at-global_basis.inverse()*a.weapon.global_basis.x*Puppet.ARROW_END,.37,PALE[1],glint,.3)

# These curved filaments stand forward of the main disc. At a grazing
# angle the viewer can still read the gathering energy and its direction.
func _rim(node:MeshInstance3D,centre:Vector3,r:float,power:float,t:float,offset:float,plane:Basis) -> void:
	node.visible=true
	var stream:=node.mesh as ImmediateMesh
	stream.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for j in 49:
		var v:=float(j)/48.
		var th:=v*PI*1.21+t*1.66+offset
		var width:=pow(sin(v*PI),1.24)
		var depth:=r*(.065+.112*sin(th*2.-t)+.076*sin(v*PI))
		var radial:=plane*Vector3(cos(th),sin(th),0.)
		var at:=centre+r*(1.08-.06*v)*radial+plane.z*depth
		_pair(stream,at,at-radial*r*.027*width-plane.z*.012*width,Color(PALE[2],power*width*.78),Color(COLORS[2],power*width*.24))
	stream.surface_end()

func _circle(a:Puppet,f:float) -> void:
	if not enabled or f<=18. or f>=108.:return
	var local:=eye
	var centre:=a.spell_launch
	var plane:=a.spell_frame
	var amt:=Puppet.pulse(f,20,42,Score.CAST,93)
	var open:=smoothstep(26.,52.,f)
	var ink:=smoothstep(27.,53.,f)
	var focus:=smoothstep(59.,73.,f)
	var explode:=smoothstep(73.,86.,f)
	var fade:=1.-smoothstep(78.,101.,f)
	var t:float=(f-31.)*.021+charge_time*1.26
	var theta:=t+.51*open+.25*focus+explode*.44
	var pulse:=.89+.11*cos(t*4.)
	var r:float=(.3+.368*open-.054*focus+.15*explode)
	var charge_up:=Puppet.pulse(f,19,36,66,87)
	_beam(attunement,a.tip,.592,COLORS[2],charge_up*(.46+.12*cos(t*7.)))
	_beam(glimmer,a.tip,.291,PALE[2],charge_up*.58,t*.52)
	_beam(palm_light,a.casting_palm+Vector3.BACK*.06,.522,COLORS[2],amt*.66)
	if ink>.001 and fade>.001:
		circle.visible=true
		circle.position=centre
		circle.basis=plane.scaled(Vector3.ONE*r)
		etching.set_shader_parameter("turn",theta)
		etching.set_shader_parameter("ink",ink)
		etching.set_shader_parameter("focus",focus)
		etching.set_shader_parameter("strength",fade*smoothstep(0.,.35,ink))
		etching.set_shader_parameter("release",smoothstep(73.,78.,f))
		etching.set_shader_parameter("flare",Puppet.pulse(f,69,74,75,82))
		_beam(corona,centre,r*3.58,Color("8846ff"),fade*ink*(.55+.2*focus))
		var at_water:=to_global(centre)
		var water_power:=1.-smoothstep(1.6,3.85,at_water.y)
		at_water.y=.061
		_beam(radiance,to_local(at_water),1.,Color("a25dff"),fade*ink*water_power*(.39+.24*focus))
		radiance.basis=global_basis.inverse()*Basis(Vector3.RIGHT,-PI*.5)*Basis.from_scale(Vector3(2.03,1.43,1.))
		_rim(loop_edge,centre,r,ink*fade,theta,0.,plane)
		_rim(arc,centre,r,ink*fade,theta,PI,plane)
	if f<Score.CAST:
		_light(centre-plane.z*.315,2,.96*amt)
		var form:=smoothstep(20.,36.,f)
		var p:=a.casting_palm.lerp(centre,form)
		var energy:=amt*(.7+.3*open)*pulse
		_beam(flash,p,.71+.28*focus,COLORS[2],energy*(1.23+.28*focus))
		_beam(lance,p,.302+.286*focus,PALE[2],energy*(.86+.29*focus),theta*2.3)
		if form>.001:
			sigil.visible=true
			sigil.basis=local*Basis(Vector3.BACK,theta*2.)*Basis.from_scale(Vector3.ONE*form*(.33+.38*open+.28*focus))
			sigil.position=p
	for j in charge.size():
		var q:=charge[j]
		q.material_override=bright[2]
		var seed:=j*.61803399
		var th:=seed*TAU+t*.97
		var spiral:=smoothstep(22.+fposmod(j*13.3,16.),47.+fposmod(j*10.6,11.),f)
		var inrush:=smoothstep(58.+float(j%5)*1.93,73.,f)
		var after:=smoothstep(74.,102.+float(j%4),f)
		var birth:=a.casting_palm.lerp(a.tip,.98 if j%4==1 else .0)
		var radial:=plane*Vector3(cos(th),sin(th),.157*sin(3.*th+t))
		var radius:=r*(.801+.34*sin(j*7.6+t*2.))*(1.-inrush)
		var pos:=birth.lerp(centre+radial*radius,spiral)
		pos+=Vector3(cos(th),sin(th),.0)*.149*sin(PI*spiral)
		if f>=Score.CAST:
			pos=centre+radial*r*(.63+.36*sin(j*6.1)+.59*after)+plane.z*(.06+.44*after)
		var life:=Puppet.pulse(f,19.+j*.96,41.,79.+j*.96,94.+j*.96)
		life*=1.-.76*inrush if f<74. else 1.-after
		q.visible=life>.001
		q.position=pos
		q.basis=local*Basis(Vector3.BACK,th)*Basis.from_scale(Vector3.ONE*(.68+.31*cos(j+3.*th))*maxf(.001,life))

func impact(at:Vector3,normal:Basis,k:int,cut:int,blocked:bool) -> void:
	hit_type=k
	hit_cut=cut
	hit_age=0.
	hit_frame=normal
	hit_at=at
	block=blocked

func _flight(a:Puppet,head:Vector3,velocity:Vector3,age:float) -> void:
	var p:=to_local(head)
	var dir:=global_basis.inverse()*velocity.normalized()
	var length:=1.39 if a.kind==Score.BOW else 1.13
	_streak(a.kind,p,p-dir*minf(length,velocity.length()*age/Score.FPS))
	if a.kind==Score.BOW:
		_arrow(p,dir,1.)
	else:
		flying.visible=true
		flying.position=p
		flying.basis=Basis(Quaternion(Vector3.UP,dir))*Basis(Vector3.UP,age*.39)*Basis.from_scale(Vector3(.83,1.3,.83))
		if enabled:
			_light(p,2,1.174)
			sigil.visible=true
			sigil.basis=eye*Basis(Vector3.BACK,.134*age)
			sigil.position=p
			_beam(flash,p,1.31,COLORS[2],1.21)
			_beam(lance,p,.69,PALE[2],.96,.2*age)

func _arrow(p:Vector3,dir:Vector3,alpha:float) -> void:
	if not arrow or alpha<=.001:return
	arrow.visible=true
	var up:=Vector3.UP if absf(dir.y)<.995 else Vector3.BACK
	var attitude:=Puppet.basis_xy(-dir,up.slide(dir))
	arrow.transform=Transform3D(attitude*Basis.from_scale(Vector3.ONE*alpha),p-dir*Puppet.ARROW_END*alpha)

func reset_loaner() -> void:
	# draw() clears the geometry. Never carry a slash or impact into
	# the next animation, even when changing during a charge.
	hide()
	hit_type = -1
	charge_time = 0.
	samples.clear()
	blade_outer.clear()
	blade_inner.clear()

func draw(a:Puppet,f:float,dt:float,shot:Dictionary,charging:bool) -> void:
	eye=global_basis.inverse()*camera.global_basis
	if not arrow and a.bow:
		arrow=a.bow.arrow.duplicate()
		add_child(arrow)
	if arrow:arrow.visible=false
	flying.visible=false
	sigil.visible=false
	light.visible=false
	flash.visible=false
	lance.visible=false
	for layer in [attunement,glimmer,corona,palm_light,circle,radiance]:layer.visible=false
	for piece in [trail,strand,ring,loop_edge,arc,mark]:
		piece.visible=false
		piece.mesh.clear_surfaces()
	for spark in grains:spark.visible=false
	for shard in shards:shard.visible=false
	for item in charge:item.visible=false
	if charging and not TrialPrefs.reduced_motion:charge_time+=dt
	if f<=18.:charge_time=0.
	match a.kind:
		Score.SWORD:
			_trace(a,f)
			_sweep(f,a.strikes,a.electrified)
		Score.BOW:_shot(a,f)
		Score.STAFF:_circle(a,f)
	if shot:
		_flight(a,shot.head,shot.velocity,shot.age)
	if hit_type>=0:
		if hit_type==Score.SWORD:_scar(hit_cut,hit_age)
		if hit_type==Score.BOW and not block:
			_arrow(to_local(hit_at),global_basis.inverse()*hit_frame.z,1.-smoothstep(47.,ARROW_FADE,hit_age))
		_burst(to_local(hit_at),hit_age,hit_type,hit_cut)
		hit_age+=dt*Score.FPS
		if hit_age>=ARROW_FADE:hit_type=-1
