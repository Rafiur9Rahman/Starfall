extends RefCounted
## Starfall • procedural workshop tools. Dimensions below are in millimetres.
## Coordinates are converted once, keeping the hand at (0,0,0). +Y points
## towards sword tip, upper nock or focus. +Z is the presentation face.
const MM := 0.001
const GOLD := Color("f6b24d")
const SUN := Color("ffe39c")
const BURN := Color("9d4d2f")
const SHADE := Color("312340")
const INK := Color("1c1731")
const IVORY := Color("fff6db")
const PEARL := Color("e2f6ff")
const STEEL := Color("6283ae")
const SILVER := Color("b6d8fc")
const WHITE := Color("fffdfa")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1., 1.]
const LIT := 0
const LUMEN := 1

var verts := [PackedVector3Array(),PackedVector3Array()]
var normals := [PackedVector3Array(),PackedVector3Array()]
var colors := [PackedColorArray(),PackedColorArray()]
var base := Node3D.new()
var layer := LIT

func mark(label:String,p:Vector3):
	var socket := Marker3D.new()
	socket.name=label
	socket.position=p*MM
	base.add_child(socket)

func finish(label:String) -> Node3D:
	var count:=0
	base.name=label
	for i in 2:
		if verts[i].size()==0:continue
		var m := ArrayMesh.new()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=verts[i]
		arrays[Mesh.ARRAY_NORMAL]=normals[i]
		arrays[Mesh.ARRAY_COLOR]=colors[i]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.metallic=.085
		mat.roughness=.52
		mat.metallic_specular=.32
		if i==LUMEN:
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		# Keep the unlit inlays separate so the Item Box can replace and
		# restore either material independently, including on a bent limb.
		var piece:=MeshInstance3D.new()
		piece.name="Fittings" if i==LIT else "Inlay"
		piece.mesh=m
		piece.material_override=mat
		base.add_child(piece)
		count+=verts[i].size()/3
	for child in base.get_children():
		count+=int(child.get_meta("triangles",0))
	base.set_meta("triangles",count)
	return base

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color,outward:=Vector3.ZERO):
	var n:Vector3=(b-a).cross(c-a)
	if n.length_squared()<.0000001:return
	n=n.normalized()
	var inv:=n.dot(outward)<0.
	# Godot treats clockwise triangles as front facing.
	verts[layer].append(a*MM)
	verts[layer].append((b if inv else c)*MM)
	verts[layer].append((c if inv else b)*MM)
	var facing:=(-n if inv else n)
	for j in 3:
		normals[layer].append(facing)
		colors[layer].append(col)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,outward:=Vector3.ZERO):
	tri(a,b,c,col,outward)
	tri(a,c,d,col,outward)

func lathe(a:Vector3,b:Vector3,r0:float,r1:float,c:Color,steps:=10,ang:=.0,cap:=true):
	var dir:=(b-a).normalized()
	if dir.length_squared()<.99:return
	var axis:=dir.cross(Z if absf(dir.z)<.9 else Y).normalized()
	var aux:=dir.cross(axis)
	for i in steps:
		var p:=ang+i*TAU/steps
		var q:=p+TAU/steps
		var v:=cos(p)*axis+sin(p)*aux
		var w:=cos(q)*axis+sin(q)*aux
		quad(a+r0*v,a+r0*w,b+r1*w,b+r1*v,c,v+w)
		if cap:
			tri(a,a+r0*v,a+r0*w,c,-dir)
			tri(b,b+r1*v,b+r1*w,c,dir)

func band(y:float,r:float,h:float,c:Color,x:=0.,z:=0.,top:=-1.,sides:=10):
	lathe(Vector3(x,y-h*.5,z),Vector3(x,y+h*.5,z),r,r if top<0. else top,c,sides)

func rod(a:Vector3,b:Vector3,r:float,c:Color,n:=7):
	lathe(a,b,r,r,c,n)

func coin(p:Vector3,r:float,depth:float,c:Color,n:=12,ang:=.0):
	lathe(p-Z*depth*.5,p+Z*depth*.5,r,r,c,n,ang)

func bead(p:Vector3,r:Vector3,col:Color,n:=8,segments:=5,orientation:=Basis.IDENTITY):
	var prev := []
	for i in range(segments+1):
		var phi := i*PI/segments
		var row := []
		for j in n:
			var a:=j*TAU/n
			row.append(p+orientation*(Vector3(sin(phi)*cos(a),cos(phi),sin(phi)*sin(a))*r))
		if i:
			for j in n:
				var k:=(j+1)%n
				quad(prev[j],prev[k],row[k],row[j],col,(row[j]+row[k]+prev[j]+prev[k])*.25-p)
		prev=row

func line(points:Array,r:float,c:Color,n:=6):
	# A single swept skin joins the bends without ball-shaped knots.
	var prev:=[]
	for i in points.size():
		var p:Vector3=points[i]
		var t:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var v:=t.cross(Z if absf(t.z)<.9 else Y).normalized()
		var w:=t.cross(v)
		var ring:=[]
		for j in n:
			var a:=j*TAU/n
			ring.append(p+(v*cos(a)+w*sin(a))*r)
		if i:
			for j in n:
				var k:=(j+1)%n
				quad(prev[j],prev[k],ring[k],ring[j],c,ring[j]+ring[k]-p*2.)
		if i==0 or i==points.size()-1:
			for j in n:tri(p,ring[j],ring[(j+1)%n],c,-t if i==0 else t)
		prev=ring

func wire(xys:Array,z:float,r:float,c:Color,mirror:=Vector2.ONE):
	var p := []
	for a in xys:p.append(Vector3(a[0]*mirror.x,a[1]*mirror.y,z))
	line(p,r,c)

func ring(p:Vector3,rx:float,ry:float,w:float,d:float,c:Color,
		n:=32,angle:=.0,rot:=Basis.IDENTITY,start:=.0,end:=TAU):
	# Ring with cut bevels (the width parameter measures the full band).
	var prev:=[]
	for i in n+1:
		var a:=lerpf(start,end,float(i)/n)+angle
		var rad:=Vector3(cos(a),sin(a),0.)
		var mid:=Vector3(rx*rad.x,ry*rad.y,0.)
		var row:=[]
		for off in [rad*w*.5,rad*w*.25+Z*d*.5,-rad*w*.32+Z*d*.5,-rad*w*.5,-rad*w*.25-Z*d*.5,rad*w*.32-Z*d*.5]:
			row.append(p+rot*(mid+off))
		if i:
			for j in 6:
				var k:=(j+1)%6
				var tone:=c
				if j==0 or j==3:tone=c.lightened(.16)
				if j==2 or j==5:tone=c.darkened(.18)
				quad(prev[j],prev[k],row[k],row[j],tone,rot*[rad+Z,Z,Z-rad,-rad-Z,-Z,rad-Z][j])
		if end-start<TAU-.001 and (i==0 or i==n):
			for j in 6:tri(p+rot*mid,row[j],row[(j+1)%6],c,rot*Z.cross(rad)*(-1 if i==0 else 1))
		prev=row

func jewel(p:Vector3,r:Vector3,col:Color,n:=6,angle:=PI*.5,rot:=Basis.IDENTITY):
	for i in n:
		var a:=angle+i*TAU/n
		var b:=a+TAU/n
		var v:=Vector3(r.x*cos(a),r.y*sin(a),0.)
		var w:=Vector3(r.x*cos(b),r.y*sin(b),0.)
		for s in BOTH:
			var hi:=Z*r.z*float(s)
			var tint:Color=col.lightened(.31) if v.y+w.y>r.y*.43 else col
			if (v.x+w.x)*s>.1:tint=tint.darkened(.13)
			if v.y+w.y < -.46*r.y:tint=tint.darkened(.18)
			var a1:=p+rot*(v*.49+hi*.75)
			var b1:=p+rot*(w*.49+hi*.75)
			quad(p+rot*v,p+rot*w,b1,a1,tint,rot*hi)
			tri(a1,b1,p+rot*hi,tint.lightened(.13),rot*hi)

func glint(p:Vector3,rx:float,ry:float,c:=IVORY,angle:=0.,points:=4):
	var save:=layer
	layer=LUMEN
	for i in points*2:
		var a:=angle+i*PI/points
		var b:=a+PI/points
		var a1:=Vector3(rx*cos(a),ry*sin(a),0.)*(.29 if i%2 else 1.)
		var b1:=Vector3(rx*cos(b),ry*sin(b),0.)*(1. if i%2 else .29)
		tri(p+Z*1.4,p+a1,p+b1,c,Z)
		tri(p-Z*1.4,p+a1,p+b1,c,-Z)
	layer=save

func foil(rows:Array,palette:Array,d:float,z:=0.,mirror:=Vector2.ONE,flow:=true,anchor:=Vector2.ZERO,angle:=0.):
	# Centre X/Y, half width along the path normal, optional depth scale.
	# Two backs, ridges, a polished edge and a recessed fuller meet in 3D.
	var cp:=[]
	for r in rows:cp.append((Vector2(r[0],r[1])*mirror).rotated(angle)+anchor)
	var xx:=[-1.,-.73,-.12,0.,.12,.73,1.]
	var zz:=[.0,.65,.97,.84,.97,.65,.0]
	if palette.size()==4:
		xx=[-1.,-.63,.0,.63,1.]
		zz=[.0,.75,1.,.75,.0]
	if palette.size()==2:
		xx=[-1.,.0,1.]
		zz=[.0,1.,.0]
	var prev:=[]
	for i in cp.size():
		var p:Vector2=cp[i]
		var w:float=rows[i][2]
		var dir:=Vector2.RIGHT.rotated(angle)
		if flow:
			var tangent:Vector2=(cp[mini(i+1,cp.size()-1)]-cp[maxi(i-1,0)]).normalized()
			dir=Vector2(tangent.y,-tangent.x)*signf(mirror.y)
		var depth:float=d*(rows[i][3] if rows[i].size()>3 else minf(1.,w/(d*.85)))
		var row:=[]
		for s in BOTH:
			var face:=[]
			for j in xx.size():
				var q:Vector2=p+dir*w*xx[j]
				face.append(Vector3(q.x,q.y,z+s*depth*zz[j]))
			row.append(face)
			var idx:=1 if s>0 else 0
			for j in xx.size()-1:
				if i:
					quad(prev[idx][j],prev[idx][j+1],face[j+1],face[j],palette[j],Z*s)
				if i==0 or i==cp.size()-1:
					var outward:Vector2=p-cp[1 if i==0 else i-1]
					tri(Vector3(p.x,p.y,z),face[j],face[j+1],palette[j],Vector3(outward.x,outward.y,0))
		prev=row

func grip(c:Color,seam:Color,g:=GOLD,len_mm:=222.,rad:=32.):
	band(0.,rad,len_mm,c)
	for s in BOTH:
		band(s*len_mm*.5,rad*1.34,20.,g)
		band(s*(len_mm*.5-18),rad*1.11,6.,g.lightened(.41))
	var p:=[]
	for i in 61:
		var t:=float(i)/60.
		var a:=t*5.*TAU
		p.append(Vector3(rad*cos(a),(len_mm-42.)*(t-.5),rad*sin(a)))
	line(p,3.8,seam,4)

func leaf(p:Vector3,tip:Vector3,w:float,c:Color,curve:float,vein:=SUN):
	var d:=tip-p
	var a:=atan2(-d.x,d.y)
	var l:=d.length()
	var profile:=[[0,0,1],[curve*.77,l*.29,w*.81],[curve,l*.56,w],[curve*.72,l*.77,w*.62],[0,l,0]]
	var depth:=maxf(5.,w*.40)
	foil(profile,[c,c.darkened(.24)],depth,p.z,Vector2.ONE,true,Vector2(p.x,p.y),a)
	for s in BOTH:
		var path:=[]
		for j in 4:
			var ctr:=Vector2(profile[j][0],profile[j][1]).rotated(a)+Vector2(p.x,p.y)
			path.append(Vector3(ctr.x,ctr.y,p.z+(depth if j else .0)*s))
		line(path,minf(w*.088,4.),vein,5)

func helix(y1:float,y2:float,radius:float,turns:float,thick:float,c:Color,angle:=.0):
	var p:=[]
	var n:=ceili(absf(turns)*13)
	for i in n+1:
		var t:=float(i)/n
		var a:=angle+t*turns*TAU
		p.append(Vector3(radius*cos(a),lerpf(y1,y2,t),radius*sin(a)))
	line(p,thick,c,5)

func socket(p:Vector3,r:float,c:Color,outline:=GOLD,n:=8):
	coin(p,r,r*.66,outline,n)
	for s in BOTH:
		var base_pos:Vector3=p+Z*(r*.33*s)
		coin(base_pos,r*.81,5.,SHADE,n)
		jewel(base_pos+Z*float(s)*3.,Vector3(r*.72,r*.72,r*.45),c,n)
		glint(base_pos+Vector3(-r*.17,r*.3,r*.4*s),r*.12,r*.19)

func jewel_drop(p:Vector3,r:float,h:float,c:Color):
	band(p.y+h*.43,r*.65,h*.16,GOLD,p.x,p.z)
	jewel(p,Vector3(r,h*.5,r*.83),c)
	glint(p+Vector3(-r*.24,h*.08,r*.8),r*.16,r*.28)
