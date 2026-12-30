extends Node3D
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")

# One unshaded vertex batch carries the attack silhouettes, attack clocks
# and small sparks. Large swells and discharge ribbons use GPU instance pools.
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const MINT=Color("69ffd9")
const DARK=Color("15213b")
const WARNING=Color("ff8666")
const FLARE=Color("ffe9a0")
const BLUE=Color("7cdfff")
const GOLD=Color("ffca53")
const INDIGO=Color("8174ff")
const WHITE=Color("fff8e3")
const ROSE=Color("ff4e74")
const FLAME=Color("ff8d41")
const Y=Vector3.UP
var mesh=ImmediateMesh.new()
var surface=MeshInstance3D.new()
var paint=StandardMaterial3D.new()
var sparks=[]
var after=[]
var k
var rng=RandomNumberGenerator.new()
var draw_count=0
var enabled=true
var last_t=0.
var cam
const Swell=preload("res://room_3d/expeditions/bay/duels/swell.gd")
var swell
const SkyFire=preload("res://room_3d/expeditions/bay/duels/storm_light.gd")
var storm_fx
func build(tool,camera):
	k=tool
	cam=camera
	rng.seed=7716
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.render_priority=1
	paint.disable_fog=true
	surface.mesh=mesh
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	enabled=DisplayServer.get_name()!="headless"
	if enabled:
		swell=Swell.new()
		add_child(swell)
		storm_fx=SkyFire.new()
		add_child(storm_fx)
		# These batches reassign slots each physics step. A slot can refer to a
		# different impact next tick. Keep them on the immediate warning mesh's
		# clock instead of blending a blast between two different locations.
		for batch in [storm_fx,swell]:
			batch.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF

func begin():
	if swell:swell.begin()
	if storm_fx:storm_fx.begin()
	draw_count=0
	if not enabled:return
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)

func end():
	if swell:swell.flush()
	if storm_fx:storm_fx.flush()
	if not enabled:return
	if draw_count==0:
		tri(Vector3.DOWN*8,Vector3.DOWN*8+Vector3.RIGHT*.02,Vector3.DOWN*8+Vector3.FORWARD*.02,Color.TRANSPARENT)
	mesh.surface_end()

func rolling_wave(center:Vector3,radius:float,age:float,kind:int):
	if swell:swell.emit(center,radius,age,kind)

func discharge(center:Vector3,t:float,seed_value:float,strength:float):
	if storm_fx and t>=-.12 and t<=.56:
		storm_fx.send(center,t,seed_value,strength,TrialPrefs.reduced_motion,cam)

func reset():
	sparks.clear()
	after.clear()
	begin()
	end()

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color):
	if not enabled:return
	mesh.surface_set_color(col)
	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)
	mesh.surface_add_vertex(c)
	draw_count+=1

func quad(a,b,c,d,col):
	tri(a,b,c,col)
	tri(a,c,d,col)

func line(a:Vector3,b:Vector3,w:float,col:Color):
	if not enabled or w<=0: return
	var t=(b-a).cross(cam.global_basis.z).normalized()*w*.5
	quad(a+t,b+t,b-t,a-t,col)

func band(a:Vector3,b:Vector3,w:float,col:Color):
	if not enabled:return
	var t=(b-a).cross(Y).normalized()*w*.5
	quad(a+t,b+t,b-t,a-t,col)

func arc(p:Vector3,r:float,w:float,c:Color,s:float=0.,a:float=TAU,n:int=48,axis:Vector3=Vector3.UP):
	if not enabled or r<=.005 or absf(a)<.0001 or w<=0: return
	var b=Vector3.BACK if abs(axis.dot(Vector3.BACK))<.95 else Vector3.RIGHT
	var dir=axis.cross(b).normalized()
	var front=dir.cross(axis).normalized()
	var first=front*cos(s)+dir*sin(s)
	var inner=maxf(0.,r-w*.5)
	var outer=r+w*.5
	var step=Basis(axis,a/n)
	for j in n:
		var next=step*first
		quad(p+first*inner,p+next*inner,p+next*outer,p+first*outer,c)
		first=next

func disc(p:Vector3,r:float,c:Color,n=40):
	if not enabled or r<.001:return
	var first=Vector3.BACK*r
	var step=Basis(Vector3.UP,TAU/n)
	for i in n:
		var next=step*first
		tri(p,p+first,p+next,c)
		first=next

func glyph(p:Vector3,s:float,c:Color):
	var side=cam.global_basis.x*s
	var high=cam.global_basis.y*s
	quad(p+side,p+high*.14,p-side,p-high*.14,c)
	quad(p+side*.14,p+high*1.35,p-side*.14,p-high*1.35,c)

func target(p:Vector3,r:float,u:float,c:Color=WARNING):
	if not enabled:return
	var b=R.flat(p)+Y*.062
	var v=clampf(u,0.,1.)
	disc(b,r,Color(c,.119+.23*v),26)
	arc(b+Y*.004,r,.071,c,0,TAU,36)
	arc(b+Y*.006,r*maxf(.1,1.-v),.038,Color(WHITE,.8),0,TAU,28)
	if v>.78:
		arc(b+Y*.01,r-.095,.047,WHITE,0,TAU,36)
	for j in 4:
		var a=R.direction(j*PI*.5)
		band(b+a*(r+.1),b+a*(r-.22),.126,WHITE)

func lane(a:Vector3,b:Vector3,width:float,c:Color,u:float):
	if not enabled:return
	var start=R.flat(a)+Y*.063
	var finish=R.flat(b)+Y*.063
	var n=(finish-start).normalized().cross(Y)*width
	band(start,finish,2.*width,Color(c,.183+.147*clampf(u,0,1)))
	for side in [-1.,1.]:
		band(start+n*side,finish+n*side,.061,c)
	var d=start.lerp(finish,clampf(u,0,1))
	band(d-n,d+n,.073,Color(WHITE,.859))

func glow(p:Vector3,r:float,c:Color,ground=false):
	if not enabled or r<.001:return
	var u=Vector3.RIGHT if ground else cam.global_basis.x
	var v=Vector3.BACK if ground else cam.global_basis.y
	var edge=Color(c,0.)
	var prev=p+u*r
	for j in range(1,15):
		var a=j*TAU/14.
		var q=p+(u*cos(a)+v*sin(a))*r
		mesh.surface_set_color(c)
		mesh.surface_add_vertex(p)
		mesh.surface_set_color(edge)
		mesh.surface_add_vertex(prev)
		mesh.surface_add_vertex(q)
		draw_count+=1
		prev=q

func filament(path:Array,size:float,c:Color):
	if not enabled or size<.001:return
	var back=cam.global_basis.z
	var prev=path[0]
	var side=(path[1]-prev).cross(back).normalized()*size*.5
	for j in range(1,path.size()):
		var p=path[j]
		var n=(path[mini(j+1,path.size()-1)]-prev).cross(back).normalized()*size*.5
		quad(prev+side,p+n,p-n,prev-side,c)
		prev=p
		side=n

# Branches keep the same shape for a strike. Randomising every vertex each
# tick looked like shaking wire. Only the current and the afterglow decay.
func aura(path,width:float,col:Color,taper:float=.0):
	# Two softly vanishing edges wrapped around a jagged 3D centreline.
	if not enabled or path.size()<2 or width<=.001:return
	var edge=Color(col,0.)
	var back=cam.global_basis.z
	var start=path[0]
	var axis=(path[1]-start).cross(back).normalized()*width
	for j in range(1,path.size()):
		var point=path[j]
		var next=path[mini(j+1,path.size()-1)]
		var out=(next-start).cross(back).normalized()*width*(1.-taper*float(j)/(path.size()-1))
		for sign_v in [-1.,1.]:
			var l=start+axis*sign_v
			var r=point+out*sign_v
			mesh.surface_set_color(edge)
			mesh.surface_add_vertex(l)
			mesh.surface_add_vertex(r)
			mesh.surface_set_color(col)
			mesh.surface_add_vertex(point)
			mesh.surface_add_vertex(point)
			mesh.surface_add_vertex(start)
			mesh.surface_set_color(edge)
			mesh.surface_add_vertex(l)
			draw_count+=2
		start=point
		axis=out

func bolt(a:Vector3,b:Vector3,col:Color,w:float=.13,seed_value:float=0.,forks=true):
	if not enabled or w<=.002:return
	var points=[a]
	var side=(b-a).cross(cam.global_basis.z).normalized()
	var count=14 if forks else 6
	var bend=clampf(a.distance_to(b)*.075,.04,.72)
	for i in range(1,count):
		var f=float(i)/count
		var off=.59*sin(34.1*f+seed_value)+.67*sin(23.1*f+seed_value*3.13)+.357*sin(51.84*f+seed_value*.63)
		points.append(a.lerp(b,f)+bend*pow(sin(f*PI),.79)*(side*off+Y*.26*sin(seed_value+i*8.73)))
	points.append(b)
	filament(points,w*5.7,Color("483fff24"))
	filament(points,w*2.89,Color("536cfe52"))
	filament(points,w*1.26,col)
	filament(points,w*.59,Color("f7fffe"))
	if forks and not TrialPrefs.reduced_motion:
		for i in 3:
			var head=points[3+3*i]
			var end=head+side*(1. if i%2==0 else -1.)*(.94+.474*sin(seed_value+2.4*i))-Y*1.17
			bolt(head,end,col,w*.326,seed_value+i*2.57,false)

func spark(p:Vector3,r:float,c:Color):
	glow(p,r*2.18,Color(c,.361))
	glyph(p,r,c)
	glyph(p,r*.52,WHITE)

func puff(p:Vector3,c:Color,scale:float,force=1.):
	if not enabled:return
	for j in (5 if TrialPrefs.reduced_motion else 13):
		var velocity=R.direction(rng.randf_range(0,TAU))*rng.randf_range(.65,3.2)+Y*rng.randf_range(.48,3.76)
		var life=rng.randf_range(.187,.572)
		sparks.append({p=p,v=velocity*scale*force,t=0.,life=life,color=c,r=rng.randf_range(.048,.129)*scale})

func tick(dt:float,t:float,hero):
	if not enabled:return
	for i in range(sparks.size()-1,-1,-1):
		var s=sparks[i]
		s.t+=dt
		if s.t>=s.life:
			sparks.remove_at(i)
			continue
		s.p+=s.v*dt
		s.v.y-=9.8*dt
		var f=1.-s.t/s.life
		glyph(s.p,s.r*f,Color(s.color,f))
		line(s.p,s.p-s.v*.047,.043*f,Color(s.color,f))
	if hero.flask>.6:
		arc(hero.position+Y*(1.2-hero.flask)*2.,.524,.051,MINT)
