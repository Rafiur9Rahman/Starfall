extends MeshInstance3D
## Additive, joined ribbons for sword currents and electrical discharges.
## The same strip renders a hot centre, colour band and feathered edges.
const LIGHT=preload("res://room_3d/expeditions/shared/lightning/lumen.gdshader")
const CYAN=Color("168eff")
const SKY=Color("214dff")
const ICE=Color("77edff")
var buffer=ImmediateMesh.new()
var paint=ShaderMaterial.new()
var facing=Vector3.BACK
var across=Vector3.RIGHT
var vert=Vector3.UP
var active=false
var shown=false
var ready_to_show=false

func _ready():
	mesh=buffer
	paint.shader=LIGHT
	paint.render_priority=3
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ready_to_show=DisplayServer.get_name()!="headless"

func begin(cam,local=false):
	if not ready_to_show:return
	var mat=cam.global_basis if not local else global_basis.inverse()*cam.global_basis
	facing=mat.z
	across=mat.x
	vert=mat.y
	active=false
	if shown:buffer.clear_surfaces()
	shown=false

func _use(col,whiten,radial):
	if not active:
		buffer.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
		active=true
	buffer.surface_set_color(col)
	buffer.surface_set_uv2(Vector2(whiten,radial))

func end():
	if active:
		buffer.surface_end()
		shown=true
	active=false

func clear():
	buffer.clear_surfaces()
	shown=false
	active=false

func _side(p,sgn):
	buffer.surface_set_uv(Vector2(sgn,0.))
	buffer.surface_add_vertex(p)

func ray(a:Vector3,b:Vector3,width:float,col:Color,tail=1.,whiten=.59):
	if not ready_to_show or width<=0. or col.a<.004:return
	_use(col,whiten,0.)
	var side=(b-a).cross(facing).normalized()*width
	_side(a+side,1.)
	_side(a-side,-1.)
	_side(b+side*tail,1.)
	_side(b+side*tail,1.)
	_side(a-side,-1.)
	_side(b-side*tail,-1.)

func line(path,width:float,col:Color,tail=1.,whiten=.60):
	if not ready_to_show or width<.0001 or col.a<.004 or path.size()<2:return
	_use(col,whiten,0.)
	var last=path[0]
	var side=(path[1]-last).cross(facing).normalized()*width
	for i in range(1,path.size()):
		var p=path[i]
		var after=path[mini(i+1,path.size()-1)]
		var n=(after-last).cross(facing).normalized()*width*lerpf(1.,tail,float(i)/(path.size()-1))
		_side(last+side,1.)
		_side(last-side,-1.)
		_side(p+n,1.)
		_side(p+n,1.)
		_side(last-side,-1.)
		_side(p-n,-1.)
		side=n
		last=p

func _light(p,dx,dy,x,y):
	buffer.surface_set_uv(Vector2(x,y))
	buffer.surface_add_vertex(p+dx*x+dy*y)
func halo(p,r:float,col:Color,squash=1.,whiten=.0):
	if not ready_to_show or r<.0001 or col.a<.004:return
	_use(col,whiten,1.)
	var dx=across*r
	var dy=vert*r*squash
	_light(p,dx,dy,-1.,-1.)
	_light(p,dx,dy,1.,-1.)
	_light(p,dx,dy,1.,1.)
	_light(p,dx,dy,-1.,-1.)
	_light(p,dx,dy,1.,1.)
	_light(p,dx,dy,-1.,1.)

func star(p:Vector3,r:float,col:Color,tilt=.0):
	var u=across*cos(tilt)+vert*sin(tilt)
	var v=vert*cos(tilt)-across*sin(tilt)
	for d in [u,-u,v,-v]:
		ray(p,p+r*d,r*.61,col,.02,.91)
	halo(p,r*1.5,Color(col,col.a*.37))
