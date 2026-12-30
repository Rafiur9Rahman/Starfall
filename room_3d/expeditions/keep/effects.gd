extends Node3D
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")

# One unshaded vertex batch carries the attack silhouettes, attack clocks
# and small sparks. Rigid props are pooled and keep their authored materials.
const R=preload("res://room_3d/expeditions/keep/roster.gd")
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
var pools={}
var used={}
var last_used={}
var rng=RandomNumberGenerator.new()
var draw_count=0
var enabled=true
var last_t=0.
var cam
var hi
var sun
var scarlet
var sea
var shades=[]
const SkyFire=preload("res://room_3d/expeditions/keep/duels/storm_light.gd")
var storm_fx
const Burst=preload("res://room_3d/expeditions/keep/duels/impact.gd")
var bursts
const Breaker=preload("res://room_3d/expeditions/keep/duels/breaker.gd")
var breaker
const Brazier=preload("res://room_3d/expeditions/keep/duels/brazier.gd")
var brazier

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
	hi=k.mat(MINT,.09,.68)
	sun=k.mat(GOLD,.16,.75)
	scarlet=k.mat(ROSE,.14,.6)
	sea=k.mat(BLUE,.19,.8)
	enabled=DisplayServer.get_name()!="headless"
	if enabled:
		storm_fx=SkyFire.new()
		add_child(storm_fx)
		bursts=Burst.new()
		add_child(bursts)
		breaker=Breaker.new()
		add_child(breaker)
		brazier=Brazier.new()
		add_child(brazier)
		# These batches reassign slots each physics step. A slot can refer to a
		# different impact next tick. Keep them on the immediate warning mesh's
		# clock instead of blending a blast between two different locations.
		for batch in [storm_fx,bursts,breaker,brazier]:
			batch.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	for key in ["mark","lamp","hazard","drum","soul","book","bubble","fish","clock","lock","trap","mote","page","throne"]:
		pools[key]=[]
		used[key]=0
		last_used[key]=0
		if enabled:
			for i in int({"lamp":7,"book":6,"trap":10,"fish":10,"bubble":7,"clock":11,"mote":28,"soul":4,"hazard":6,"drum":2,"page":5}.get(key,1)):
				pools[key].append(_model(key))

func begin():
	if storm_fx:storm_fx.begin()
	if breaker:breaker.begin()
	if brazier:brazier.begin()
	draw_count=0
	for key in pools:
		last_used[key]=used[key]
		used[key]=0
	if not enabled:return
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)

func end():
	if storm_fx:storm_fx.flush(cam)
	if breaker:breaker.flush()
	if brazier:brazier.flush()
	if not enabled:return
	for key in pools:
		for i in range(used[key],last_used[key]):pools[key][i].hide()
	if draw_count==0:
		tri(Vector3.DOWN*8,Vector3.DOWN*8+Vector3.RIGHT*.02,Vector3.DOWN*8+Vector3.FORWARD*.02,Color.TRANSPARENT)
	mesh.surface_end()

func eruption(p,r,style=0):
	if enabled and bursts:bursts.pop(p,r,style)

func reset():
	if bursts:bursts.clear()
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

func chain(a:Vector3,b:Vector3,u:float,c:Color=MINT):
	if not enabled:return
	var d=(b-a).normalized()
	var n=clampi(int(a.distance_to(b)/.275),2,84)
	var cross=d.cross(cam.global_basis.z).normalized()
	for j in n:
		var p=a.lerp(b,(j+.5)/n)
		var s=cross*(.096 if j%2==0 else .04)*(.88+.19*sin(u*6.22+j))
		line(p-s,p-d*.176,.049,c)
		line(p-s,p+d*.176,.049,c)
		line(p+s,p-d*.176,.049,c)
		line(p+s,p+d*.176,.049,c)

func puff(p:Vector3,c:Color,scale:float,force=1.):
	if not enabled:return
	for j in (5 if TrialPrefs.reduced_motion else 13):
		var velocity=R.direction(rng.randf_range(0,TAU))*rng.randf_range(.65,3.2)+Y*rng.randf_range(.48,3.76)
		var life=rng.randf_range(.187,.572)
		sparks.append({p=p,v=velocity*scale*force,t=0.,life=life,color=c,r=rng.randf_range(.048,.129)*scale})

func tick(dt:float,t:float,hero):
	if not enabled:return
	if bursts:bursts.step(dt,cam)
	if hero.invulnerable() and not TrialPrefs.reduced_motion:
		after.push_back({p=hero.position+Y*.52,t=0.})
	for i in range(after.size()-1,-1,-1):
		var tr=after[i]
		tr.t+=dt
		if tr.t>=.23:after.remove_at(i)
	for i in range(1,after.size()):
		var seg=after[i]
		var fade=1.-seg.t/.23
		line(after[i-1].p,seg.p,.623*fade,Color(BLUE,.28*fade))
		for j in [-1.,1.]:
			line(after[i-1].p+Y*.21*j,seg.p+Y*.21*j,.063,Color(MINT,.8*fade))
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
	var floor=R.flat(hero.position)+Y*.067
	arc(floor,.558,.025,Color(MINT,.81),-.71+hero.rotation.y,1.42,15)
	if hero.position.y>.08:
		arc(floor,.392,.04,Color(BLUE,.697),0.,TAU,28)
	if hero.slow>0:
		for i in 2: arc(hero.position+Y*(.439+.232*i),.56,.05,BLUE,t*2.+i*PI,PI*1.44,21)
	if hero.flask>.6:
		arc(hero.position+Y*(1.2-hero.flask)*2.,.524,.051,MINT)

func prop(key:String,p:Vector3,sz:float=1.,yaw:float=0.,roll:float=0.,pitch:float=0.):
	if not enabled:return null
	if used[key]>=pools[key].size(): pools[key].append(_model(key))
	var n=pools[key][used[key]]
	used[key]+=1
	var just_visible=not n.visible
	n.visible=true
	n.position=p
	n.scale=Vector3.ONE*maxf(.001,sz)
	n.rotation=Vector3(pitch,yaw,roll)
	if just_visible:n.reset_physics_interpolation()
	return n

func _model(key:String):
	var u=k.group(self,key)
	u.hide()
	match key:
		"throne":
			var ice=k.mat(Color("4059a9"),.27,.12)
			var midnight=Color("1c2a56")
			var frost=k.mat(Color("b1edff"),.26,.57)
			# Stone steps and an open ice crown, all behind the wolf's face.
			for j in 3:
				var r=2.913-j*.26
				k.cyl(u,Y*(.095+j*.197),r,r-.051,.197,midnight,12)
				k.cyl(u,Y*(.175+j*.197),r-.016,r-.018,.036,frost if j!=1 else sea,12)
			k.cyl(u,Y*.603,2.34,2.31,.052,ice,12)
			for j in 11:
				var a=PI+(j-5)*.317
				var crystal=k.group(u,"Ice crown",R.direction(a)*2.117+Y*.375)
				crystal.rotation.y=a
				crystal.rotation.x=.284
				var h=1.737+(1.-absf(j-5)/5.)*2.479+(.79 if j%2==0 else .12)
				k.cyl(crystal,Y*h*.364,.302,.494,h*.724,ice,5)
				k.cyl(crystal,Y*h*.813,.489,.0,h*.376,sea,5)
				k.cyl(crystal,Y*h*.737,.46,.469,.058,frost,5)
				var tip=k.group(crystal,"Facet",Vector3(0,h*.46,-.238))
				k.cyl(tip,Y*.21,.164,0.,h*.73,frost,4)
				k.cyl(tip,-Y*.382,0.,.136,h*.5,sea,4)
				if j%2==1:
					var rock=k.group(crystal,"Twin",Vector3(.128,.03,.167))
					rock.rotation.x=.497
					k.cyl(rock,Y*.846,.347,0.,2.12,ice,5)
			for s in [-1.,1.]:
				var plinth=Vector3(s*2.26,.79,.772)
				k.cyl(u,plinth,.218,.281,1.137,midnight,6)
				k.cyl(u,plinth+Y*.543,.319,.244,.192,frost,6)
				k.cyl(u,plinth+Y*.875,.199,0,.79,sea,6)
			k.batch_town(u)
		"lamp","lock":
			var l=hi if key=="lamp" else sun
			k.cyl(u,Y*-.38,.28,.435,.181,DARK,6)
			k.cyl(u,Y*.38,.431,.189,.24,GOLD if key=="lock" else Color("275a66"),6)
			k.cyl(u,Y*.55,.139,0,.16,l,6)
			k.cyl(u,Y*-.536,.04,.171,.21,GOLD if key=="lock" else DARK,6)
			k.ball(u,Vector3.ZERO,Vector3(.252,.38,.252),l,8)
			for j in 6:
				k.cyl(u,R.direction(j*PI/3)*.338,.035,.035,.731,DARK,5)
		"trap","hazard":
			var l=sun if key=="trap" else scarlet
			k.ball(u,Vector3.ZERO,Vector3(.47,.49,.47),DARK,8)
			k.cyl(u,Y*.411,.223,.235,.162,GOLD,8)
			k.cyl(u,Y*.564,.08,.065,.269,l,6)
			k.cyl(u,Vector3.ZERO,.51,.504,.1,l,10)
			for j in 6:k.ball(u,R.direction(j*PI/3)*.476,Vector3.ONE*.089,l,6)
		"clock":
			preload("res://room_3d/expeditions/keep/timepiece.gd").face(k,u,false,true)
		"mark":
			k.cyl(u,Vector3.ZERO,.41,.671,.21,Color("982842"),8)
			k.cyl(u,Y*.13,.634,.652,.16,sun,8)
			k.cyl(u,Y*.369,.272,.115,.435,Color("703454"),8)
			k.ball(u,Y*.71,Vector3(.32,.42,.32),Color("ca465b"),10)
			k.cyl(u,Y*1.105,.143,.134,.083,GOLD,7)
		"book","page":
			var col=Color("a33158") if key=="book" else Color("317560")
			for s in [-1.,1.]:
				var page=k.group(u,"Leaves",Vector3(.246*s,0,0))
				page.rotation.z=.264*s
				k.box(page,Vector3.ZERO,Vector3(.516,.16,.643),col,.039)
				k.box(page,Y*.067,Vector3(.47,.105,.606),WHITE,.021)
				for j in 4:
					k.box(page,Vector3(0,.12,j*.1-.15),Vector3(.301,.011,.018),Color("ad7747"))
				k.box(page,Vector3(0,-.067,.193),Vector3(.534,.061,.037),GOLD)
			k.ball(u,Vector3(0,.1,.09),Vector3.ONE*.11,sun,8)
		"fish":
			k.ball(u,Vector3.ZERO,Vector3(.479,.51,.615),Color("f5854c"),10)
			k.ball(u,Vector3(0,-.17,.18),Vector3(.415,.322,.463),Color("ffe8a8"),8)
			for s in [-1.,1.]:
				k.ball(u,Vector3(.191*s,.135,.461),Vector3.ONE*.149,WHITE,8)
				k.ball(u,Vector3(.199*s,.132,.559),Vector3.ONE*.092,DARK,8)
				k.ball(u,Vector3(.475*s,0.,-.08),Vector3(.295,.109,.217),hi,6)
				k.ball(u,Vector3(0,.133*s,-.673),Vector3(.114,.184,.3),Color("2cdac8"),6)
			for j in 9:
				var spike=k.group(u,"Spine")
				spike.rotation.z=j*TAU/9.
				k.cyl(spike,Y*.531,.123,0,.423,sun,6)
			k.cyl(u,Vector3(0,-.034,.62),.095,.17,.113,Color("d43e52"),8).rotation.x=PI*.5
		"soul":
			k.ball(u,Y*.08,Vector3(.342,.424,.314),hi,8)
			k.cyl(u,Y*-.26,.05,.29,.477,Color("178e96"),8)
			for s in [-1.,1.]:
				k.ball(u,Vector3(.122*s,.112,.299),Vector3(.061,.126,.057),DARK,7)
				k.cyl(u,Vector3(.194*s,.417,0.),.159,0,.432,hi,6).rotation.z=-s*.48
		"bubble","mote":
			k.ball(u,Vector3.ZERO,Vector3.ONE*.24,sea if key=="bubble" else sun,8)
			k.cyl(u,Y*-.236,.03,.157,.56,hi if key=="bubble" else GOLD,6)
		"drum":
			k.cyl(u,Vector3.ZERO,.544,.543,.66,Color("562d52"),12)
			for s in [-1.,1.]:
				k.cyl(u,Y*.327*s,.569,.569,.11,sun,12)
				k.cyl(u,Y*.386*s,.496,.496,.023,WHITE,12)
	# Pool full rigid props as a single mesh. The dial's two independently
	# animated hands and already batched ice crown must retain their pivots.
	if key not in ["clock","throne"]:k.batch_town(u)
	return u
