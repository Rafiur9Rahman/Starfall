extends RefCounted
## Reuse the real skeleton, reins, eyes, dye and saddle. No copies of the
## animated creature. Material overrides only apply during the call.
const SHADER=preload("res://room_3d/expeditions/bay/mounts/call.gdshader")
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const UP=Vector3.UP
const RADII=[2.85,3.04,3.68,1.83]
const INKS=[Color("ffbf58"),Color("61ffe8"),Color("78bdff"),Color("ffcf79")]
const SCALE=[1.97,2.25,2.55,1.14]
var root
var parts=[]
var paints=[]
var share={}
var id=0
var partial=false

func setup(slot,node):
	root=node
	id=slot
	_scan(root)

func _scan(node):
	for item in node.get_children():
		if item is MeshInstance3D:
			var base=item.material_override
			if base==null and item.mesh and item.mesh.get_surface_count():base=item.mesh.surface_get_material(0)
			var key=base.get_instance_id() if base else 0
			if not share.has(key):
				var paint=ShaderMaterial.new()
				paint.shader=SHADER
				paint.set_shader_parameter("glow",INKS[id])
				if base is StandardMaterial3D:
					paint.set_shader_parameter("use_vertex",base.vertex_color_use_as_albedo)
					paint.set_shader_parameter("base",base.albedo_color)
					paint.set_shader_parameter("shine",base.metallic)
					paint.set_shader_parameter("gloss",base.roughness)
				else:
					paint.set_shader_parameter("use_vertex",true)
					paint.set_shader_parameter("gloss",.43)
				share[key]=paint
				paints.append(paint)
			parts.append([item,item.material_override,share[key]])
		_scan(item)

func restore():
	if not partial:return
	for part in parts:part[0].material_override=part[1]
	partial=false

func reveal(fx,q:float,t:float):
	if q<=.001 or q>=.999:
		restore()
		root.visible=q>.5
		return
	root.show()
	if not partial:
		for part in parts:part[0].material_override=part[2]
		partial=true
	var p=root.global_position
	var centre=p+UP*(.91 if id==3 else .35)
	var reach=lerpf(-.046,RADII[id],q)
	for paint in paints:
		paint.set_shader_parameter("centre",centre)
		paint.set_shader_parameter("radius",reach)
	if not fx.enabled:return
	var f=sin(PI*q)
	var glow=INKS[id]
	var ring=p+UP*(.026 if id==3 else .08)
	if id!=3:ring.y=.09
	var rad=SCALE[id]*(.32+.77*smoothstep(.0,.85,q))
	fx.glow(ring,rad*1.5,Color(glow,.43*f),true)
	fx.arc(ring,rad,.052*f,Color(glow,f),0.,TAU,54)
	for j in 3:
		var angle=t*2.7+j*TAU/3.
		fx.arc(ring,rad*.88,.024*f,Color(Color.WHITE,f),angle,1.23,15)
		var path=[]
		for k in 15:
			var u=k/14.
			var d=R.direction(angle+2.8*u)
			var v=sin(PI*u)
			var point=ring+d*rad*(1.-.41*u)+UP*(.04+u*(.66+1.28*q)+.08*v)
			path.append(point)
		fx.aura(path,.098*f,Color(glow,.76*f),1.)
		fx.filament(path,.021*f,Color(Color.WHITE,.84*f))
		fx.glyph(path.back(),.12*f,glow)
	for k in 22:
		var s=fposmod(q*1.56+k*.38197,1.)
		var d=R.direction(k*2.39996+t*.73)
		var point=ring+d*(.47+.62*sin(k*17.)+.37*s)*rad+UP*(.18+s*1.72)
		fx.glyph(point,(.05+.08*sin(PI*s))*f,Color(Color.WHITE if k%3 else glow,f*sin(PI*s)))
