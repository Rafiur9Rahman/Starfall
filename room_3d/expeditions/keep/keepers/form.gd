extends RefCounted
# Standalone bestiary maquettes. All distances are in Starfall's metres.
const Kit = preload("res://room_3d/kit.gd")
const IZ = Vector3.BACK
const IV = "f9e7be"
const GOLD = "f1b757"
const COPPER = "ad6140"
const NIGHT = "19172c"
const SIDES = [-1.0,1.0]
var k := Kit.new()
var joint := {}
var base:Node3D
var root:Node3D

func build(parent:Node3D, name:String):
	base=k.group(parent,name)
	root=part(base,"chest")
	sculpt()
	for node in joint.values():
		node.set_meta("bind",node.transform)
	return base

func part(parent:Node3D, tag:String, pos:=Vector3.ZERO) -> Node3D:
	var n:=k.group(parent,tag,pos)
	assert(not joint.has(tag))
	joint[tag]=n
	return n

func at(tag:String, offset:Vector3, angles:=Vector3.ZERO) -> void:
	var n:Node3D=joint[tag]
	n.transform=n.get_meta("bind")
	n.position+=offset
	n.rotation+=angles

func turn(tag:String, angles:Vector3):
	at(tag,Vector3.ZERO,angles)

func wave(x:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,x)-smoothstep(c,d,x)

func sculpt():
	pass

func pose(t:float,phase:float):
	pass

func shade(c):
	if c is Material: return c
	if c is Color:return k.mat(c)
	if c==GOLD or c==COPPER: return k.mat(Color(c),.33,.055)
	return k.mat(Color(c))

func lit(hex:String,power:=.7):
	return k.mat(Color(hex),.08,power)

func orb(n,p,s,c,r:=10):
	return k.ball(n,p,s,shade(c),r)

func box(n,p,s,c,b:=.015):
	return k.box(n,p,s,shade(c),b)

func star(n,p,r,c,l:=4):
	return k.star(n,p,r,shade(c),l)

func taper(n,a:Vector3,b:Vector3,r:float,tip:float,c,s:=10):
	var m:=k.cyl(n,(a+b)*.5,r,tip,a.distance_to(b),shade(c),s)
	m.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return m

func stick(n,a,b,r,c,s:=8):
	return taper(n,a,b,r,r,c,s)

func pipes(n,points:Array,r,c,s:=7):
	for j in points.size()-1:
		stick(n,points[j],points[j+1],r,c,s)
		if j!=0:orb(n,points[j],Vector3.ONE*r,c,s)

func drum(n,p:Vector3,r:float,d:float,c,axis:=Vector3.BACK,count:=20):
	return taper(n,p-axis*d*.5,p+axis*d*.5,r,r,c,count)

func ring(n,p:Vector3,r:float,tube:float,c,slice:=TAU,rot:=0.,detail:=28):
	var st:=_surface()
	var sides:=8
	var circ:=ceilf(detail*slice/TAU)
	for i in int(circ):
		var a:=rot+slice*i/circ
		var b:=rot+slice*(i+1)/circ
		var u:=Vector3(cos(a),sin(a),0)
		var v:=Vector3(cos(b),sin(b),0)
		var spokes:=[]
		for j in sides:
			var turn_angle:=TAU*j/sides
			var rr:=r+tube*cos(turn_angle)
			var z:=Vector3.BACK*tube*sin(turn_angle)
			spokes.append([u*rr+z,v*rr+z])
		for j in sides:
			var prev=spokes[j-1]
			var cur=spokes[j]
			k._facet(st,[prev[0],cur[0],cur[1],prev[1]],(prev[0]+cur[0])*.5-u*r)
	return k._piece(n,p,st.commit(),shade(c))

func _surface()->SurfaceTool:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

# Elliptical rings specified as [y, half-width, half-depth, z, x].
func loft(n,rows:Array,c,sides:=10,angle:=0.) -> Node3D:
	var st:=_surface()
	var prev:=[]
	var prev_o:=Vector3.ZERO
	for j in rows.size():
		var q=rows[j]
		var o:=Vector3(q[4] if q.size()>4 else 0.,q[0],q[3] if q.size()>3 else 0.)
		var cur:=[]
		for i in sides:
			var t:=TAU*i/sides+angle
			cur.append(o+Vector3(q[1]*sin(t),0,q[2]*cos(t)))
		if j==0:k._facet(st,cur.duplicate(),Vector3.DOWN)
		else:
			for i in sides:
				var out:Vector3=(prev[i]+cur[i]+prev[i-1]+cur[i-1])*.25-(prev_o+o)*.5
				k._facet(st,[prev[i-1],cur[i-1],cur[i],prev[i]],out)
		if j==rows.size()-1:k._facet(st,cur.duplicate(),Vector3.UP)
		prev=cur
		prev_o=o
	return k._piece(n,Vector3.ZERO,st.commit(),shade(c))

# Convex armour with a raised central ridge, or a concave flat enamel inlay.
func face(n,p:Vector3,a:Array,c,depth:=.04,crown:=.0,sign_x:=1.) -> MeshInstance3D:
	var st:=_surface()
	var outline:=PackedVector2Array()
	var front:=[]
	var back:=[]
	var ctr:=Vector3.ZERO
	for i in range(0,a.size(),2):
		var pt:=Vector3(a[i]*sign_x,a[i+1],0.)
		outline.append(Vector2(pt.x,pt.y))
		ctr+=pt
		front.append(pt)
		back.append(pt-IZ*depth)
	ctr/=float(front.size())
	var tris:=Geometry2D.triangulate_polygon(outline)
	assert(not tris.is_empty(),str("invalid plate ",a))
	for i in range(0,tris.size(),3):
		var ia=tris[i]
		var ib=tris[i+1]
		var ic=tris[i+2]
		k._facet(st,[back[ia],back[ib],back[ic]],-IZ)
		if crown==0.:k._facet(st,[front[ia],front[ib],front[ic]],IZ)
	var winding:=1. if Geometry2D.is_polygon_clockwise(outline) else -1.
	for i in front.size():
		if crown!=0.:
			k._facet(st,[front[i-1],front[i],ctr+IZ*crown],IZ)
		var edge:Vector3=front[i]-front[i-1]
		k._facet(st,[front[i-1],front[i],back[i],back[i-1]],IZ.cross(edge)*winding)
	return k._piece(n,p,st.commit(),shade(c))

# Tapered path, cut like a curved blade, ribbon, feather or tooth.
# Path rows are [x, y, z, half_width]. The fourth field defines
# the silhouette in the reference plane, the fifth rolls the edge.
func strip(n,path:Array,c,d:=.05,relief:=.02) -> MeshInstance3D:
	var st:=_surface()
	var pairs:=[]
	var points:=[]
	for q in path:points.append(Vector3(q[0],q[1],q[2]))
	for i in points.size():
		var v:Vector3=points[min(i+1,points.size()-1)]-points[max(0,i-1)]
		var w:=Vector3(v.y,-v.x,0).normalized()
		if path[i].size()>4:w=w.rotated(v.normalized(),path[i][4])
		var l:=w*maxf(path[i][3],.0005)
		var p:Vector3=points[i]
		var row:=[p-l,p+IZ*relief,p+l,p+l-IZ*d,p-l-IZ*d]
		pairs.append(row)
		if i==0:k._facet(st,[row[0],row[2],row[3],row[4]],-v)
		if i>0:
			var prev:Array=pairs[i-1]
			for j in 5:
				var aim:Vector3=[IZ,IZ,w,-IZ,-w][j-1]
				k._facet(st,[prev[j-1],prev[j],row[j],row[j-1]],aim)
		if i==points.size()-1:k._facet(st,[row[0],row[2],row[3],row[4]],v)
	return k._piece(n,Vector3.ZERO,st.commit(),shade(c))

func lozenge(n,p:Vector3,rx:float,ry:float,c,facets:=.025):
	return face(n,p,[0,ry,rx,0,0,-ry,-rx,0],c,.022,facets)

func lamp(n,p:Vector3,c:String,energy:float,span:float):
	var l:=OmniLight3D.new()
	l.light_color=Color(c)
	l.light_energy=energy
	l.omni_range=span
	l.position=p
	n.add_child(l)
	return l
