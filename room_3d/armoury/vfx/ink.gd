extends MultiMeshInstance3D
## Batches every ally's strokes. Updating a cast writes transforms into one
## reusable draw call. No particle nodes or materials are made on hit.
const PAINT=preload("res://room_3d/armoury/vfx/stroke.gdshader")
const CAP=1536
const CULL_MARGIN=22.
const UP=Vector3.UP
const PARCHMENT=Color("fff6ca")
const SNOW=Color("efffff")
const GOLD=Color("ffd571")
const TURN=2.39996323
enum Shape {SOLID, SILK, THREAD, STAR, HALO, DART, FEATHER, GEM, CELL, ROSE, DROP, GLASS, RIM, SURF, BEAM}
var right:=Vector3.RIGHT
var top:=Vector3.UP
var look:=Vector3.BACK
var count:=0
var reduced:=false
var bounds:=AABB()
var has_bounds:=false
var overflow:=false

func _init():
	var template:=QuadMesh.new()
	var pool:=MultiMesh.new()
	pool.mesh=template
	pool.transform_format=MultiMesh.TRANSFORM_3D
	pool.use_colors=true
	pool.use_custom_data=true
	pool.instance_count=CAP
	pool.visible_instance_count=0
	multimesh=pool
	var painted:=ShaderMaterial.new()
	painted.shader=PAINT
	painted.render_priority=2
	material_override=painted
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Incoming points are world positions, even if an actor owns the brush.
	top_level=true
	name="Weapon trails"

func begin(camera:Camera3D):
	if camera:
		var axes:=camera.global_basis
		right=axes.x.normalized()
		top=axes.y.normalized()
		look=axes.z.normalized()
	has_bounds=false
	count=0
	overflow=false

func enclose(a:Vector3,b:Vector3):
	if not has_bounds:
		bounds=AABB(a,Vector3.ZERO)
		has_bounds=true
	bounds=bounds.expand(a).expand(b)

func end():
	if count>0:
		multimesh.custom_aabb=bounds.grow(CULL_MARGIN)
	if multimesh.visible_instance_count!=count:
		multimesh.visible_instance_count=count

func _put(p:Vector3,u:Vector3,v:Vector3,w:Vector3,c:Color,shape:int,opacity:float):
	if opacity<=.009:return
	if count>=CAP:
		overflow=true
		return
	c.a*=clampf(opacity,0.,1.)
	multimesh.set_instance_transform(count,Transform3D(Basis(u,v,w),p))
	multimesh.set_instance_color(count,c)
	multimesh.set_instance_custom_data(count,Color(shape/32.,0.,0.,0.))
	count+=1

func quad(p:Vector3,q:Vector3,r:Vector3,s:Vector3,tint:Color,opacity:=1.,shape:=Shape.SOLID):
	_put(p,q-p,s-p,p+r-q-s,tint,shape,opacity)

func sheet(p:Vector3,u:Vector3,v:Vector3,c:Color,shape:int,opacity:=1.):
	_put(p-u-v,u*2.,v*2.,Vector3.ZERO,c,shape,opacity)

func view(p:Vector3,r:float,c:Color,shape:int,opacity:=1.,spin:=0.,aspect:=1.):
	if r<=.0001:return
	var x:=r*cos(spin)
	var y:=r*sin(spin)
	sheet(p,right*x+top*y,(top*x-right*y)*aspect,c,shape,opacity)

func axis(delta:Vector3)->Vector3:
	var side:=delta.cross(look)
	if side.length_squared()<.000001:return right
	return side.normalized()

func brush(a:Vector3,b:Vector3,width:float,c:Color,opacity:=1.,shape:=Shape.THREAD):
	if width<=.0001 or opacity<=.009 or a.distance_squared_to(b)<.000001:return
	var u:=axis(b-a)*width
	_put(a-u,u*2.,b-a,Vector3.ZERO,c,shape,opacity)

func dart(p:Vector3,delta:Vector3,width:float,c:Color,opacity:=1.,shape:=Shape.DART):
	sheet(p,axis(delta)*width,delta,c,shape,opacity)

func gleam(p:Vector3,r:float,c:Color,opacity:=1.,spin:=.0):
	if r<=.004 or opacity<=.006:return
	if not reduced:view(p,r*1.36,c,Shape.HALO,.62*opacity)
	view(p+look*.009,r,c,Shape.STAR,opacity,spin,1.26)

func pearl(p:Vector3,r:float,c:Color,opacity:=1.):
	if r<=.004:return
	view(p,r*2.4,c,Shape.HALO,.52*opacity)
	view(p,r,c,Shape.GEM,opacity)

func circle(p:Vector3,u:Vector3,v:Vector3,c:Color,opacity:=1.):
	sheet(p,u*1.2987,v*1.2987,c,Shape.RIM,opacity)

func ripple(p:Vector3,radius:float,c:Color,opacity:=1.):
	if radius<=.001 or opacity<.01:return
	circle(p,Vector3.RIGHT*radius,Vector3.BACK*radius,c,opacity)

func arc(p:Vector3,u:Vector3,v:Vector3,start:float,turn:float,width:float,c:Color,opacity:=1.,n:=14):
	if opacity<=.01:return
	var last:=p+cos(start)*u+sin(start)*v
	for i in n:
		var angle:=start+turn*(i+1)/n
		var tip:=p+cos(angle)*u+sin(angle)*v
		brush(last,tip,width,c,opacity)
		last=tip

func trail(a:Vector3,b:Vector3,scatter:Vector3,t:float,c:Color,width:float,opacity:=1.,n:=8):
	# One swept quadratic stroke with a tapered tail and a neat head.
	var back:=maxf(.0,t-.43)
	var last:=a.lerp(b,back)+scatter*(4.*back*(1.-back))
	for i in n:
		var f:=float(i+1)/n
		var s:=lerpf(back,t,f)
		var q:=a.lerp(b,s)+scatter*(4.*s*(1.-s))
		brush(last,q,width*(.23+.77*f),c,opacity*f)
		last=q

func bolt(a:Vector3,b:Vector3,age:float,seed_id:float,c:Color,width:float,opacity:=1.,n:=11,forks:=0):
	if opacity<=.01:return
	var span:=a.distance_to(b)
	var jitter:=minf(span*.083,.39)
	var u:=axis(b-a)
	var v:=(b-a).normalized().cross(u)
	var last:=a
	var phase:=seed_id+age*(3. if reduced else 11.4)
	for i in n:
		var x:=float(i+1)/n
		var d:=sin(x*PI)*jitter
		var offset:=u*(.71*sin(i*12.91+phase)+.66*cos(i*3.67+phase*1.78))
		offset+=v*(.84*cos(i*7.76+phase*1.31))
		var p:=a.lerp(b,x)+d*offset
		brush(last,p,width,c,opacity)
		if forks>0 and i>=n/2-1 and i<n-1:
			var k:=n-i-1
			# Branch from a real joint on the main bolt, even as it flickers.
			if k<=forks*2 and k%2==0:
				var hand:=1. if k%4 else -1.
				var reach:=minf(.51+.13*k,.17*span)
				var tip:=p+(u*hand+(b-a).normalized()*.91+v*.14)*reach
				bolt(p,tip,age,k*.74,PARCHMENT.lerp(c,.79),width*.5,opacity*.94,6)
		last=p

func burst(p:Vector3,d:float,tint:Color,scale:float,opacity:=1.,amount:=11,seed_id:=.0):
	if d<.0 or d>.51 or opacity<=.01:return
	var age:=minf(1.,d/.5)
	var heat:=1.-smoothstep(.0,.28,d)
	gleam(p,scale*(.53+.51*heat),tint,opacity*heat,seed_id+.55*age)
	if reduced:amount=mini(amount,5)
	for i in amount:
		var a:=i*TURN+seed_id
		var v:=Vector3(cos(a),.26+1.1*absf(sin(i*73.41+seed_id)),sin(a))
		var pulse:=clampf(age*(1.2+.31*cos(i*6.97+seed_id)),0.,1.)
		var strength:=(1.-pulse*pulse)*opacity
		var power:=.66+.4*sin(7.84*i)+.33*absf(cos(i*3.42))
		var shift:=v*(pulse*(2.-pulse)*power)-UP*1.21*pulse*pulse
		var velocity:=v*(1.-pulse)-UP*pulse
		dart(p+shift*scale,velocity*(.214*scale*strength),.043*scale*strength,tint if i%3 else PARCHMENT,strength)
