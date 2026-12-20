extends RefCounted
## Convex kite with the handle at the origin. Local +Z is the striking face.
const Kit:=preload("res://room_3d/kit.gd")
const SHAPE:=[
	Vector2(0.,.346),Vector2(.136,.292),Vector2(.266,.26),
	Vector2(.309,.195),Vector2(.297,-.036),Vector2(.248,-.166),
	Vector2(.139,-.305),Vector2(0.,-.409),Vector2(-.139,-.305),
	Vector2(-.248,-.166),Vector2(-.297,-.036),Vector2(-.309,.195),
	Vector2(-.266,.26),Vector2(-.136,.292)]
const FACE_Z:=.192
var root:Node3D
var kit:Kit
var metal:StandardMaterial3D
var pale:StandardMaterial3D
var trim:StandardMaterial3D
var hand_error:=0.
var raised:=0.
var recoil:=0.
var side:=0.
var lift:=0.
var active:=false

func _init(k:Kit,parent:Node3D,tide:=false) -> void:
	kit=k
	root=k.group(parent,"Breakwater" if tide else "Cinderbell guard")
	metal=k.mat(Color("9ec8e2") if tide else Color("e49639"),.39,.14)
	pale=k.mat(Color("e4fbff") if tide else Color("ffdf88"),.28,.22)
	trim=k.mat(Color("334361") if tide else Color("82402c"),.24)
	var paint:=k.mat(Color("0d8597") if tide else Color("be3838"),.15,.07)
	var deep:=k.mat(Color("17426a") if tide else Color("742343"),.12,.04)
	var enamel:=k.mat(Color("1c5276") if tide else Color("342354"),.2,.08)
	var leather:=k.mat(Color("773f32"))
	var timber:=k.mat(Color("492339") if not tide else Color("23354e"))
	_band(1.,.083,1.,.123,trim)
	_band(1.,.123,.976,.135,pale)
	_band(.976,.135,.89,.141,metal)
	_band(.89,.141,.862,.138,trim)
	_band(.862,.138,.774,.141,paint)
	_band(.774,.141,.754,.143,pale)
	_band(.754,.143,.485,.158,deep)
	_band(.485,.158,.35,.162,paint)
	_band(.35,.162,0.,.164,enamel)
	_band(1.,.083,.958,.074,metal,true)
	_band(.958,.074,.875,.078,trim,true)
	_band(.875,.078,.804,.08,metal,true)
	_band(.804,.08,0.,.098,timber,true)
	for index in [0,2,4,6,8,10,12]:
		var p:Vector2=SHAPE[index]*.931
		k.ball(root,Vector3(p.x,p.y,.137),Vector3.ONE*.015,pale,8)
		k.ball(root,Vector3(p.x*.974,p.y*.974,.074),Vector3.ONE*.014,metal,8)
	for sg in [-1.,1.]:
		_bar(Vector3(sg*.18,.209,.143),Vector3(sg*.226,.082,.149),.008,metal)
		_bar(Vector3(sg*.18,-.11,.146),Vector3(0.,-.265,.153),.01,metal)
		k.star(root,Vector3(sg*.202,-.018,.149),.033,pale)
		_bar(Vector3(sg*.191,.124,.069),Vector3(sg*.15,-.124,.069),.019,leather)
		for y in [.115,-.102]:
			k.ball(root,Vector3(sg*(.165+y*.176),y,.052),Vector3.ONE*.015,pale,8)
		_bar(Vector3(0.,sg*.101,.086),Vector3(0.,sg*.101,0.),.023,metal)
	_bar(Vector3.UP*.11,Vector3.DOWN*.11,.028,leather)
	_disc(.133,.161,.015,metal)
	_disc(.116,.17,.014,enamel)
	_disc(.091,.18,.006,trim)
	var sun:=k.star(root,Vector3.BACK*.183,.182,metal,8)
	sun.rotation.z=PI/8.
	k.star(root,Vector3.BACK*.19,.218,pale).scale=Vector3(.76,1.,1.)
	var stone:=k.mat(Color("4bf5e3") if tide else Color("ff6641"),.19,.32)
	k.ball(root,Vector3.BACK*.204,Vector3(.061,.084,.042),stone,6)
	k.star(root,Vector3(0.,.012,.247),.037,pale)
	# Twin straps and a boss on the back keep the rear silhouette readable.
	for y in [-.21,.19]:
		var loc:=Vector3(0.,y,.077)
		k.star(root,loc,.049,metal).rotation.y=PI
	k.batch(root)
	root.visible=false

func _disc(r:float,z:float,d:float,mat:Material) -> void:
	kit.cyl(root,Vector3.BACK*z,r,r,d,mat,14).rotation.x=PI*.5

func _bar(a:Vector3,b:Vector3,r:float,mat:Material) -> void:
	kit.rod(root,a,b,r,mat,8)

func _band(a:float,z:float,b:float,w:float,mat:Material,back:=false) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SHAPE.size():
		var v:Vector2=SHAPE[i]
		var u:Vector2=SHAPE[(i+1)%SHAPE.size()]
		var ring:=[Vector3(v.x*a,v.y*a,z),Vector3(u.x*a,u.y*a,z),Vector3(u.x*b,u.y*b,w)]
		if b>0.:ring.append(Vector3(v.x*b,v.y*b,w))
		var n:=Vector3(v.x,v.y,0.) if a==b else (Vector3.FORWARD if back else Vector3.BACK)
		kit._facet(st,ring,n)
	kit._piece(root,Vector3.ZERO,st.commit(),mat)

func reset() -> void:
	raised=0.
	recoil=0.
	side=0.
	lift=0.

func face() -> Vector3:
	return root.to_global(Vector3.BACK*FACE_Z)

func set_pose(palm:Vector3,normal_angle:float,body_yaw:float,roll:float) -> void:
	root.position=palm
	var t:=raised
	var tilt:=lerpf(-.073,.056+recoil*.032-.091*lift,t)
	var yaw:=lerpf(normal_angle,-body_yaw+side*.14,t)
	root.rotation=Vector3(tilt,yaw,lerpf(roll,-side*.158,t))

func hand(carry:float,open:float,angle:float) -> Vector3:
	var low:=Vector3(.394,.083,.187)+Vector3(.004,.094,.032)*carry
	low+=Vector3(.074,.041,-.28)*open
	var brace:=Vector3(.176+side*.031,.331-.027*recoil+.063*lift,.417-.073*recoil)
	return low.lerp(brace,angle)
