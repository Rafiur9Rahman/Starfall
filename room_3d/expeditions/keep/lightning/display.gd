extends Node3D
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## All world effects share one additive ribbon batch, one translucent wake
## and two reusable lights. Flight and collision use the same crescent.
const Lumen=preload("res://room_3d/expeditions/shared/lightning/lumen.gd")
const LENS=preload("res://room_3d/expeditions/keep/lightning/slice.gdshader")
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const LEAP=0
const SLASH=1
const SKY=2
const Y=Vector3.UP
const BLUE=Color("106aff")
const ICE=Color("55e5ff")
const INDIGO=Color("5536ff")
const VIOLET=Color("9945ff")
const THIN=.243
const WIDE=3.7*THIN
const BOLT_HEIGHT=22.
const SPARKS=[15,10,30]
const FORKS=[4,0,8]
const RINGS=[1,0,2]
var body=MeshInstance3D.new()
var mesh=ImmediateMesh.new()
var material=ShaderMaterial.new()
var light=Lumen.new()
var lamp=OmniLight3D.new()
var sword_lamp=OmniLight3D.new()
var g
var fx
var live=false
var strips=false
var tips=[]
var marks=[]
var bolt_count=0
var ring_count=0
var seed_step=0
var last_burst={}

func build(game):
	g=game
	fx=g.fx
	live=DisplayServer.get_name()!="headless"
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(body)
	body.mesh=mesh
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shader=LENS
	material.render_priority=1
	add_child(light)
	for l in [lamp,sword_lamp]:
		add_child(l)
		l.light_color=Color("59baff")
		l.shadow_enabled=false
		l.light_specular=.28
		l.light_energy=0.
		l.omni_attenuation=1.14
		l.hide()
	lamp.omni_range=5.92
	sword_lamp.omni_range=3.24

func reset():
	tips.clear()
	marks.clear()
	last_burst={}
	ring_count=0
	bolt_count=0
	seed_step=0
	light.clear()
	mesh.clear_surfaces()
	lamp.hide()
	sword_lamp.hide()

func begin_move():
	tips.clear()

func prepare(dt):
	for i in range(marks.size()-1,-1,-1):
		var event=marks[i]
		event.age+=dt
		if event.age>event.duration:marks.remove_at(i)
	if not live:return
	light.begin(g.cam)
	strips=false
	mesh.clear_surfaces()
	sword_lamp.hide()
	lamp.hide()

func finish():
	if not live:return
	for mark in marks:
		strike(mark)
	if strips:mesh.surface_end()
	light.end()

func _point(p,u,opacity):
	mesh.surface_set_color(Color(1.,1.,1.,opacity))
	mesh.surface_set_uv(Vector2(u,0.))
	mesh.surface_add_vertex(p)

func wake(a,b,c,d,t1=1.,t2=1.):
	if not strips:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
		strips=true
	_point(a,0.,t1)
	_point(b,0.,t2)
	_point(c,1.,t2)
	_point(c,1.,t2)
	_point(d,1.,t1)
	_point(a,0.,t1)

func illuminate(node,p,amount):
	if amount<.013:return
	node.position=p
	node.light_energy=amount*(.29 if TrialPrefs.reduced_motion else 1.)
	node.show()

func trace(i,t,root,tip,power,feed_age):
	if not live:return
	tips.append([tip,root,t])
	if tips.size()>10:tips.pop_front()
	if i==SKY and feed_age>=0. and t<1.11:
		charge_sword(root,tip,t,feed_age)
	var a=0.
	if i==LEAP:a=smoothstep(.085,.191,t)*(1.-smoothstep(.415,.527,t))
	if i==SLASH:a=smoothstep(.173,.263,t)*(1.-smoothstep(.319,.435,t))
	if i==SKY:a=smoothstep(.93,1.043,t)*(1.-smoothstep(1.105,1.249,t))
	if a<.015:return
	var prev=tips.front()
	for j in range(1,tips.size()):
		var at=tips[j]
		var u=(j+1.)/tips.size()
		var col=Color(BLUE,a*u*u)
		if i==LEAP:
			light.ray(at[0],prev[0],.133*u,col,.871,.97)
			light.ray(at[1].lerp(at[0],.56),prev[1].lerp(prev[0],.56),.046*u,Color(ICE,.65*col.a),.78,.5)
		else:
			var wid=.73 if i==SKY else .43
			wake(prev[0],at[0],at[0].lerp(at[1],wid),prev[0].lerp(prev[1],wid),a*pow(u-.1,2.),a*u*u)
			light.ray(at[0],prev[0],.099,Color(ICE,.54*col.a),.9,.61)
		prev=at
	light.halo(tip,.348*power,Color("227aff",a*.614))

static func bend(x:float,w:float):
	return w*(.42*x*x+.145*pow(absf(x),4.))

static func arc_point(center,f,s,w,x):
	return center+s*w*x-f*bend(x,w)+Y*(.224*x+.052*(1.-x*x))

func crescent(p,d,across,width,opacity,t):
	if not live:return
	var prev
	var heel
	var edge=[]
	var tracks=[[],[]]
	var count=36
	for j in count+1:
		var x=2.*j/count-1.
		var depth=1.054*(1.-x*x)
		var face=arc_point(p,d,across,width,x)
		var rest=face-d*depth-Y*(.33*depth)
		if j>0:
			wake(prev,face,rest,heel,opacity,opacity)
		edge.append(face)
		for line_id in 2:
			var z=.23+.43*line_id+.112*sin(j*1.57+t*5.+line_id*2.4)+.048*sin(j*8.46-t*19.)
			tracks[line_id].append(face.lerp(rest,z)+Y*(.065+.048*cos(j*2.8757+line_id)))
		prev=face
		heel=rest
	light.line(edge,.293,Color(BLUE,.64*opacity),.88,.034)
	light.line(edge,.119,Color(ICE,opacity),.88,1.)
	for j in 2:
		light.line(tracks[j],.099-.018*j,Color(ICE,opacity*(.94-.18*j)),.84,.72)
	for j in 10:
		var x=(j+.5)/5.-1.+.064*sin(j*3.17+t*13.)
		var k=fposmod(j*.731+t*4.38,1.)
		var end=arc_point(p,d,across,width,x)-d*(.53+k*1.493)
		end.y+=.19*cos(t*8.+3.7*j)-.14
		var tail=end-d*(.239+.13*sin(j*13.))+across*.067*x
		light.ray(end,tail,.08+.044*k,Color(ICE,opacity*sin(k*PI)),.025,.88)
	illuminate(sword_lamp,p+Y*.35,1.261*opacity)

func charge_sword(root,tip,t,dt):
	# The feed tracks the live sword tip throughout the raised pose.
	var k=1.-smoothstep(.112,.274,dt)
	var progress=smoothstep(.0,.62,dt)
	if k>.01:
		var path=[]
		for j in 24:
			var u=j/23.
			var swing=(sin(j*1.598)+.33*sin(j*3.317)+.19*sin(j*2.4+dt*12.))
			path.append(tip+Y*(17.*pow(u,1.442))+light.across*.437*swing*smoothstep(.0,.423,u))
		light.line(path,.24*k,Color(BLUE,k),.92,.86)
		light.line(path,.84,Color(BLUE,.22*k),1.,.0)
		light.star(tip,.682*k,Color(ICE,k),.322)
	light.halo(tip,.61+.32*progress,Color(BLUE,.351))
	for j in 3:
		var path=[]
		for l in 9:
			var x=l/8.
			var a=j*TAU/3.+18.*t+3.515*x
			var rad=(.182+.083*cos(l*4.+j+t*26.))*sin(x*PI)
			path.append(root.lerp(tip,x)+(light.across*cos(a)+Y*sin(a)+light.facing*.297)*rad)
		light.line(path,.073,Color(ICE,.567+.268*progress),.512,.848)
	for i in 11:
		var u=fposmod(i*.43+t*2.632,1.)
		var a=TAU*i/11.
		var travel=R.direction(a)*(.84+cos(3.*i)*.27)+Y*(.83*sin(a*2.04))
		var p=tip+(1.-u)*travel
		light.ray(p,p+travel*.169,.082,Color(ICE,sin(u*PI)),.067,.631)
	illuminate(sword_lamp,root.lerp(tip,.53),.81+.82*k+.863*progress)

# Seed a shape at contact and retain it while the plasma fades. Random
# per-frame branches obscure the contact point and read as camera jitter.
func impact(kind,p,dir):
	var big=kind==SKY
	var width=WIDE if big else THIN
	var side=g.cam.global_basis.x
	var branch=[]
	var paths=[]
	var core=[]
	seed_step+=1
	var seed_value=.38+seed_step*1.4
	if kind!=SLASH:
		for i in 33:
			var u=float(i)/32.
			var a=.45*sin(i*.81+seed_value)+.47*sin(i*1.53)+.41*cos(i*2.345+seed_value)+.094*sin(i*2.931)
			var z=.212*sin(i*.823)-.141*cos(i*1.21)
			var deflect=smoothstep(.0,.15,u)*(.948 if big else .561)
			core.append(p+Y*BOLT_HEIGHT*pow(u,1.472)+(side*a+dir*z)*deflect)
		for n in FORKS[kind]:
			var j=(2+2*n) if big else (5+n*2)
			var b=core[j]
			var s=(1. if n%2==0 else -1.)
			var out=(side*s-g.cam.global_basis.y*(.51+.21*sin(n*2.731)))*(.36 if big else .213)
			var poly=[b]
			for k in range(1,7):
				poly.append(b+out*(k*(.938+.16*sin(n*2.1)))+g.cam.global_basis.y*sin(k*2.19+n)*(.169 if big else .103)+dir*cos(k*1.41)*.059)
			branch.append(poly)
		if big:
			for phase in [0.,PI]:
				var wire=[]
				for j in 99:
					var u=j/98.
					var i=minf(31.99999,u*32.)
					var center=core[int(i)].lerp(core[int(i)+1],fposmod(i,1.))
					var rot=phase+center.y*2.614+.1*sin(j)
					var radius=smoothstep(0.,.153,u)*(.721+.099*cos(j*.733))
					wire.append(center+(side*cos(rot)+g.cam.global_basis.z*sin(rot))*radius)
				paths.append(wire)
	last_burst={kind=kind,age=0.,p=p,width=width,duration=[.508,.28,.826][kind],branch=branch,paths=paths,core=core,seed=seed_value}
	if marks.size()>=12:marks.pop_front()
	marks.append(last_burst)
	if kind!=SLASH:bolt_count+=1
	ring_count+=RINGS[kind]

func strike(event):
	var i=event.kind
	var t=event.age
	var p=event.p
	var ground=R.flat(p)+Y*.077
	var big=i==SKY
	var slash=i==SLASH
	var burst_size=[.776,.641,1.81][i]*(.67 if TrialPrefs.reduced_motion else 1.)
	var seed_val=event.seed
	var u=clampf(t/event.duration,.0,1.)
	var hit=1.-smoothstep(.032,.253 if big else .155,t)
	var fade=(1.-u)*(1.-u)
	var spread=1.-pow(1.-u,3.)
	var k=1.-smoothstep(.108 if big else .073,.484 if big else .258,t)
	if not slash and k>.001:
		var swell=(1.+.116*sin(t*66.))*sqrt(k)
		var width=event.width*swell*(.68 if TrialPrefs.reduced_motion else 1.)
		var trunk=event.core
		light.line(trunk,3.29*width,Color(BLUE,.181*k),1.,0.)
		light.line(trunk,1.53*width,Color(BLUE,.496*k),1.,.12)
		light.line(trunk,width,Color(BLUE,k),.963,1.)
		for j in (0 if TrialPrefs.reduced_motion else event.branch.size()):
			var branch=event.branch[j]
			var col=VIOLET if big and j%3==0 else BLUE
			light.line(branch,width*(.408 if big else .809),Color(col,k*.966),.162,.682)
		if big and not TrialPrefs.reduced_motion:
			for j in 2:
				var col=VIOLET if j==0 else ICE
				light.line(event.paths[j],width*.429,Color(col,k),.84,.875)
		if p.y>ground.y:
			light.ray(p,ground,width*.765,Color(ICE,k*.844),.072,.65)
	# Keep the hit spark on the line of sight to the contact even when
	# a muzzle, shield or wing momentarily hides the blade.
	var to_eye=g.cam.global_position-p
	var shift=minf(to_eye.length()*.153,1.86 if not big else .418)
	var impact=p+to_eye.normalized()*shift
	var gleam=1.-smoothstep(.085,.382,u)
	if hit>.001:
		light.halo(impact,2.55*burst_size,Color(BLUE,.521*hit))
		light.halo(impact,burst_size*1.16,Color(ICE,hit),.764,.793)
		light.halo(impact,burst_size*(4.1 if big else 2.16),Color(ICE,.488*hit),.061,.616)
		light.star(impact,burst_size*1.141,Color(ICE,hit),.275)
		for j in (14 if big else 8):
			var a=j*2.413+.241
			var spoke=light.across*cos(a)+light.vert*sin(a)
			var radius=burst_size*(.563+.688*sin(j*3.953)*sin(j*3.953))*(1.+u)
			light.ray(impact,impact+radius*spoke,radius*.342,Color(BLUE,hit),.014,.93)
		if not TrialPrefs.reduced_motion:
			illuminate(lamp,p+Y*.624,hit*(4.52 if big else 1.71))
	# Each rim expands once on the actual floor, with no opaque shock disc.
	for j in RINGS[i]:
		var life=clampf((u-.133*j)/(1.-j*.133),.0,1.)
		if life<=0.:continue
		var r=(.342 if not big else .171)+[1.667,0.,3.274][i]*(1.-.299*j)*(1.-pow(1.-life,3.26))
		var strength=1.-smoothstep(.123,.931,life)
		var w=(.045 if not big else .076)*(.44+.56*strength)
		var c=VIOLET if j==1 else BLUE
		fx.arc(ground,r,w*3.,Color(c,.375*strength),0.,TAU,48)
		fx.arc(ground+Y*.009,r,w,Color("ecffff",strength),0.,TAU,48)
		if j==0:fx.glow(ground,r*1.16,Color(BLUE,.386*gleam),true)
	# Deterministic ballistic sparks. At the peak the shapes are thin
	# white centres with cold coloured tails, rather than particle dots.
	for j in SPARKS[i]:
		if TrialPrefs.reduced_motion and j%3!=0:continue
		var a=j*2.39996+seed_val
		var life=clampf(u*(1.08+.381*cos(j*5.91)),.0,1.)
		if life>=1.:continue
		# Scatter through a shallow cone facing the player. A purely
		# spherical burst disappears into the larger keepers' torsos.
		var spoke=light.across*cos(a)+light.vert*sin(a)+light.facing*(.23+.414*sin(j*2.215))
		var amount=1.632+.436*cos(3.881*j)+.342*sin(j*5.76)
		var range_m=burst_size*amount*(1.204 if big else 1.431)
		var advance=.145+.855*(1.-pow(1.-life,4.42))
		var head=impact+spoke*(range_m*advance)+Y*(.69*life-1.24*life*life)*burst_size
		head.y=maxf(.115,head.y)
		var tail=head-(spoke+Y*(.14-.683*life)).normalized()*(.476-.284*life)*burst_size
		tail.y=maxf(.091,tail.y)
		var col=VIOLET if big and j%6==3 else ICE
		var opacity=1.-smoothstep(.144,.97,life)
		light.ray(head,tail,.159*burst_size,Color(col,opacity),.015,.94)
		light.halo(head,.181*burst_size,Color(BLUE,opacity*.488),.972,.374)
	if (big or slash) and u<.736 and not TrialPrefs.reduced_motion:
		for j in (8 if big else 4):
			var a=TAU*j/(8. if big else 4.)+.367
			var f=R.direction(a)
			var s=f.cross(Y)
			var chain=[]
			for q in 8:
				var pos=ground if big else impact
				var reach=(3.04 if big else 1.04)*(.25+.69*spread)
				pos+=f*reach*(q/7.)+s*sin(q*2.51+j+t*17.)*reach*.071
				pos.y+=absf(sin(q*2.831+j+t*23.))*(.307 if big else .283)
				chain.append(pos)
			light.line(chain,.181 if big else .099,Color(ICE,fade),.209,.774)
