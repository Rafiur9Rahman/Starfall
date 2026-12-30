extends RefCounted
## One flat-shaded, vertex-coloured mesh per moving plate. Local forward is +Z.
## Closed, outward-facing triangles use Godot's clockwise front faces.
const UP=Vector3.UP
const OUT=Vector3.BACK
var st:SurfaceTool
var mat:StandardMaterial3D
var node:Node3D

func _init(k):
	mat=k.town_paint()

func begin(joint:Node3D):
	node=joint
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish():
	var skin=MeshInstance3D.new()
	skin.name="Carving"
	skin.mesh=st.commit()
	skin.material_override=mat
	node.add_child(skin)

func _face(a:Vector3,b:Vector3,c:Vector3,out:Vector3,tint:Color):
	var n:Vector3=(b-a).cross(c-a).normalized()
	if n.is_zero_approx(): return
	var flip=n.dot(out)>0.
	st.set_normal(n if flip else -n)
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(c if flip else b)
	st.add_vertex(b if flip else c)

func _cap(loop:PackedVector3Array,p:Vector3,axis:Vector3,c:Color):
	for i in loop.size():
		_face(p,loop[i-1],loop[i],axis,c)

func _join(a:PackedVector3Array,b:PackedVector3Array,centre:Vector3,palette):
	for i in a.size():
		var c:Color=palette[i%palette.size()] if palette is Array else palette
		var out:Vector3=(a[i-1]+a[i]+b[i-1]+b[i])*.25-centre
		_face(a[i-1],a[i],b[i],out,c)
		_face(a[i-1],b[i],b[i-1],out,c)

## From the back to the nose, each row is [Z, half-width, top, bottom].
## Colours on each side run from the crown to the jaw.
func hull(rows:Array,strata:Array,power:float=.79):
	var shades=[strata[0]]
	shades.append_array(strata)
	for j in range(strata.size()-1,0,-1):
		shades.append(strata[j])
	var last=PackedVector3Array()
	var prev=Vector3.ZERO
	var sides=strata.size()*2
	for j in rows.size():
		var row=rows[j]
		var p=Vector3(0,(row[2]+row[3])*.5,row[0])
		var cur=PackedVector3Array()
		for i in sides:
			var a=TAU*i/sides
			var x=signf(sin(a))*pow(absf(sin(a)),power)
			var h=signf(cos(a))*pow(absf(cos(a)),power)
			cur.push_back(p+Vector3(x*row[1],h*(row[2]-row[3])*.5,0))
		if j==0:_cap(cur,p,-OUT,strata[0])
		else:_join(last,cur,(prev+p)*.5,shades)
		if j==rows.size()-1:_cap(cur,p,OUT,strata[1])
		prev=p
		last=cur

## A tapered spine with cross-sectional width and depth at each knot.
## 'normal' is the thin axis, e.g. +X for a dorsal fin, +Y for a flipper.
func sweep(rows:Array,normal:Vector3,palette:Array,sides:int=8):
	var last=PackedVector3Array()
	var prev=Vector3.ZERO
	var wide=Vector3.ZERO
	for j in rows.size():
		var row=rows[j]
		var p:Vector3=row[0]
		var axis:Vector3=(rows[mini(j+1,rows.size()-1)][0]-rows[maxi(0,j-1)][0]).normalized()
		var tangent=axis.cross(normal).normalized()
		if tangent.is_zero_approx(): tangent=axis.cross(OUT).normalized()
		if tangent.dot(wide)<0.:tangent=-tangent
		wide=tangent
		var slim=tangent.cross(axis).normalized()
		var cur=PackedVector3Array()
		for i in sides:
			var a=TAU*i/sides
			cur.append(p+wide*cos(a)*row[1]+slim*sin(a)*row[2])
		if j==0:_cap(cur,p,-axis,palette.front())
		else:_join(last,cur,(prev+p)*.5,palette[mini(j-1,palette.size()-1)])
		if j==rows.size()-1:_cap(cur,p,axis,palette.back())
		prev=p
		last=cur

func spike(a:Vector3,b:Vector3,end:Vector3,r:float,c:Color,tip:Color,axis:Vector3=OUT):
	sweep([[a,r,r*.86],[b,r*.79,r*.68],[end,.004,.004]],axis,[c,tip],6)
