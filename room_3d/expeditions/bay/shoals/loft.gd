extends RefCounted
## Fish silhouettes are cut in longitudinal stations rather than scaled
## ellipsoids. Fins share the skin's lateral wave even as their tips paddle.
enum Fish {SUN,BLUE,CORAL,TROUT,GOLD,LILY}
enum Part {BODY,FAN,SPINE,GILL,BEAK}
const BOTH := [-1.,1.]
const GOLD := Color("ffcb3c")
const BLANC := Color("fffce5")
const INK := Color("151932")
const UP := Vector3.UP
const Z := Vector3.BACK
const X := Vector3.RIGHT
const RIBS := 10
const STATIONS := [.49,.456,.425,.38,.325,.27,.23,.2,.15,.115,.06,.022,-.02,-.064,-.108,-.147,-.183,-.22,-.258,-.289,-.316]
# z, half-width, dorsal height, ventral depth, smooth shift.
const KEELS := [
	[[.49,.024,.022,.016,-.029],[.456,.049,.067,.061,-.017],[.427,.072,.104,.086,-.009],[.34,.097,.154,.127,.005],[.226,.117,.189,.168,.009],[.08,.127,.199,.19,.015],[-.03,.115,.181,.178,.017],[-.145,.093,.13,.125,.004],[-.242,.05,.067,.06,.001],[-.30,.026,.046,.043,.004],[-.32,.016,.032,.032,.003]],
	[[.49,.014,.012,.011,-.009],[.437,.046,.045,.043,-.004],[.35,.076,.08,.065,0],[.206,.092,.107,.092,.007],[.026,.093,.115,.1,.008],[-.13,.068,.081,.068,.006],[-.235,.04,.048,.041,.006],[-.286,.021,.025,.024,.009],[-.32,.012,.017,.017,.01]],
	[[.49,.036,.028,.027,-.028],[.456,.083,.095,.073,-.013],[.391,.109,.134,.093,-.005],[.295,.132,.17,.125,.011],[.187,.147,.179,.16,.013],[.02,.136,.168,.153,.01],[-.12,.101,.127,.107,.007],[-.23,.057,.076,.069,-.002],[-.29,.034,.062,.052,-.005],[-.32,.028,.05,.04,-.005]],
	[[.49,.018,.016,.018,.007],[.456,.044,.043,.042,.003],[.419,.059,.058,.064,-.006],[.332,.074,.085,.068,.002],[.18,.096,.115,.1,.002],[.02,.092,.11,.102,.003],[-.095,.072,.089,.08,.004],[-.226,.044,.054,.046,.001],[-.281,.034,.039,.037,-.005],[-.32,.021,.034,.029,-.002]],
	[[.49,.034,.025,.018,-.061],[.456,.074,.094,.065,-.033],[.412,.099,.121,.091,-.019],[.363,.113,.129,.106,-.014],[.226,.143,.172,.144,-.003],[.103,.146,.18,.158,.008],[-.03,.13,.154,.123,.013],[-.14,.086,.097,.09,.019],[-.229,.051,.064,.055,.016],[-.293,.039,.052,.049,.015],[-.32,.028,.042,.039,.015]],
	[[.49,.029,.015,.025,.026],[.456,.054,.039,.063,.012],[.416,.074,.064,.094,.004],[.295,.087,.105,.112,.002],[.145,.111,.154,.149,.003],[.031,.098,.161,.136,.005],[-.109,.069,.113,.088,.007],[-.22,.039,.068,.056,.008],[-.285,.034,.044,.042,.008],[-.32,.013,.035,.032,.009]]
]
# Spine, back, sides, belly, mouth, gill, trailing fin, leading ray, edging.
const TINTS := [
	["e74820","fc621e","fe9225","ffe297","ba421d","e75d21","ff6116","ffde54","442034"],
	["103b7e","1e73aa","4eb8db","e3f5eb","34607b","21598d","2680ac","f6e476","143052"],
	["3944ae","1775bd","23ceb7","bcffbd","fff1b8","075397","ed568d","ffba61","453080"],
	["455550","69927a","a5cbb7","ffe5ba","583441","335354","c67051","ffc282","553a41"],
	["e65c22","f29121","ffc337","ffe693","bc3d1d","dd5620","e34b27","ffcd4f","9b2c27"],
	["255337","579441","a0c744","ffda72","772636","235049","f66928","ffc046","594031"]
]
const FIN_EYE := ["ffdd63","f9de67","f8d037","ffe3a6","fff7c4","f67c23"]
const EYE_AT := [Vector3(.0,.05,.35),Vector3(.0,.021,.368),Vector3(.0,.055,.337),Vector3(.0,.03,.346),Vector3(.0,.013,.368),Vector3(.0,.051,.341)]
const EYE_R := [.048,.039,.046,.036,.038,.044]
var id:int
var palette:Array[Color]=[]
var mesh:=SurfaceTool.new()
var part:=Part.BODY
var weight:=0.

func make(kind:int) -> ArrayMesh:
	id=kind
	for code in TINTS[id]:palette.append(Color(code))
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in BOTH:
		_hull(side)
		_cheek(side)
		_marks(side)
		_pair(side)
	_fins()
	_mouth()
	return mesh.commit()

func _vertex(point:Vector3) -> void:
	var t=weight
	if part==Part.FAN:
		t=smoothstep(.0,.21,.181-point.z)
	elif part==Part.SPINE:
		t=smoothstep(.073,.28,absf(point.y))
	elif part==Part.GILL:t=smoothstep(.0,.13,.294-point.z)
	mesh.set_uv(Vector2(part,t))
	mesh.add_vertex(point)

func _tri(a:Vector3,b:Vector3,c:Vector3,normal:Vector3,paint:Color) -> void:
	var axis:Vector3=(b-a).cross(c-a)
	if axis.length_squared()<1.e-17:return
	var flip:=axis.dot(normal)>0.
	mesh.set_normal(axis.normalized()*(1. if flip else -1.))
	mesh.set_color(paint)
	_vertex(a)
	_vertex(c if flip else b)
	_vertex(b if flip else c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,normal:Vector3,paint:Color) -> void:
	_tri(a,b,c,normal,paint)
	_tri(a,c,d,normal,paint)

func _section(z:float)->Vector4:
	var row:Array=KEELS[id]
	for j in range(1,row.size()):
		var a:Array=row[j-1]
		var b:Array=row[j]
		if z>=b[0] or j==row.size()-1:
			var ratio=clampf((z-a[0])/(b[0]-a[0]),0.,1.)
			return Vector4(a[1],a[2],a[3],a[4]).lerp(Vector4(b[1],b[2],b[3],b[4]),ratio)
	return Vector4.ZERO

func _point(z:float,side:float,a:float,raise:float=0.)->Vector3:
	var s:=_section(z)
	var y:=cos(a)
	return Vector3(side*(s.x+raise)*sin(a),s.w+y*((s.y if y>=0 else s.z)+raise),z)

func _tint(i:int,j:int)->Color:
	var col:=palette[0 if j<2 else (1 if j<4 else (2 if j<7 else 3))]
	match id:
		Fish.SUN:
			if i in [5,9,10,15] and (j<9 or i!=15):
				col=BLANC
			elif i in [4,6,8,11,14,16] and j<8:col=INK
			elif j==6:col=Color("ff9222")
		Fish.BLUE:
			if j==4:col=Color("67f5ee")
			if j==5 and i>2:col=Color("fff085")
			if i in [5,7,9,11,13,15,17] and j<(3 if i%4==1 else 4):col=Color("0d2956")
			elif i>=4 and j<3:col=Color("28a9cf") if j else Color("206aaa")
		Fish.CORAL:
			if i<5:
				col=Color("197bb4") if j<4 else Color("34b9bc")
				if j in [0,4,6]:col=Color("5afbcc")
				if j==8:col=Color("f390aa")
			elif i==5:col=Color("404196") if j<7 else Color("ffb898")
			elif i==6:col=Color("65ffd8")
			elif i in [11,12] and j<8:col=Color("fc6392") if j<5 else Color("ffbd92")
			elif i==10 or i==13:col=Color("8a3c98") if j<6 else Color("4edfcc")
			elif j==3:col=Color("51dbda")
			elif j in [1,2] and i>15:col=Color("772895")
		Fish.TROUT:
			if j==4:col=Color("f08085")
			if j==5:col=Color("ffbea4")
			if j==6 and i%2: col=Color("c3e1c8")
			if i in [4,5] and j>3 and j<7:col=Color("e69069")
		Fish.GOLD:
			if i in [2,3] and j<3:col=Color("ffde70")
			if i>=5 and j<6 and i%2==0:
				col=col.lightened(.29 if j%2 else .11)
			elif j>5 and j<8:col=Color("ffd464")
		Fish.LILY:
			if i in [5,8,11,14,17] and j<7-(i%2):col=Color("183e36")
			elif i in [6,9,12,15,18] and j<4:col=Color("366637")
			elif j==5:col=Color("dfeb5b")
			if j==7:col=Color("f8b62f")
	return col

func _hull(side:float) -> void:
	var previous:=PackedVector3Array()
	for i in STATIONS.size():
		var ring:=PackedVector3Array()
		for j in RIBS+1:
			var z:float=STATIONS[i]
			if i>=4 and i<=17:
				match id:
					Fish.SUN:z-=.034*sin(float(j)*PI/RIBS)
					Fish.BLUE:z+=.02*absf(sin(j*1.34))
					Fish.CORAL:z-=.052*sin(float(j)*PI/RIBS)
					Fish.LILY:z+=.042*sin(float(j)*PI/RIBS)
					Fish.GOLD:z+=.013*(j%2)
			ring.append(_point(z,side,float(j)*PI/RIBS))
		for j in RIBS:
			var a=(float(j)+.5)*PI/RIBS
			if i==0 or i==STATIONS.size()-1:
				_tri(_point(STATIONS[i],0.,PI*.5),ring[j],ring[j+1],Z if i==0 else -Z,palette[4] if i==0 else palette[1])
			if i>0:
				var out=Vector3(side*sin(a),cos(a),.0)
				_quad(previous[j],ring[j],ring[j+1],previous[j+1],out,_tint(i-1,j))
		previous=ring

# Faceted lens and convex markings. A sloping axis gives both eyes readable
# pupils at three quarters as well as from the side.
func _lens(center:Vector3,normal:Vector3,radius:float,rings:Array,sides:int=10,stretch:=1.)->void:
	var axis:=normal.normalized()
	var u:=axis.cross(UP).normalized()
	var v:=u.cross(axis)
	var previous:=PackedVector3Array()
	for row in rings:
		var points:=PackedVector3Array()
		for j in sides:
			var a:=TAU*j/sides
			points.append(center+(u*cos(a)*stretch+v*sin(a))*radius*row[0]+axis*radius*row[1])
		if not previous.is_empty():
			for j in sides:
				var n=(j+1)%sides
				_quad(points[j],points[n],previous[n],previous[j],axis,row[2])
		previous=points

func _cheek(s:float)->void:
	var place:Vector3=EYE_AT[id]
	var radius:float=EYE_R[id]
	var q:=_section(place.z)
	var a=acos(clampf((place.y-q.w)/q.y,-1.,1.))
	var center:=_point(place.z,s,a,.002)
	var axis:=Vector3(s,.275,.465).normalized()
	var ivory:=Color("fff3cf")
	var iris:=Color(FIN_EYE[id])
	_lens(center,axis,radius,[[1.13,-.56,INK],[1.,.2,INK],[.84,.37,ivory],[.64,.51,iris],[.4,.614,INK],[0.,.667,Color("080e25")]],12)
	var glint=center+axis*radius*.605+(UP*.25+Z*.16)*radius
	_lens(glint,axis,.189*radius,[[1.,-.17,BLANC],[0.,.289,Color.WHITE]],7)
	if id in [Fish.SUN,Fish.CORAL,Fish.GOLD]:
		_lens(center+axis*radius*.732-(UP*.18+Z*.16)*radius,axis,.092*radius,[[1.,-.17,BLANC],[0.,.15,Color.WHITE]],5)
	part=Part.GILL
	for j in range(2,8):
		var p=float(j)*PI/RIBS
		var n=float(j+1)*PI/RIBS
		var z0=.285-.075*sin(p)
		var z1=.285-.075*sin(n)
		var hi=palette[2].lightened(.29)
		var v=Vector3(s,cos(p),.0)
		_quad(_point(z0-.006,s,p,-.004),_point(z1-.006,s,n,-.004),_point(z1,s,n,.007),_point(z0,s,p,.007),-Z,palette[5].darkened(.23))
		_quad(_point(z0+.026,s,p,.008),_point(z1+.026,s,n,.008),_point(z1+.036,s,n,-.001),_point(z0+.036,s,p,-.001),Z,hi.darkened(.20))
		_quad(_point(z0,s,p,.007),_point(z1,s,n,.007),_point(z1+.014,s,n,.007),_point(z0+.014,s,p,.007),v,palette[5])
		_quad(_point(z0+.014,s,p,.008),_point(z1+.014,s,n,.008),_point(z1+.026,s,n,.008),_point(z0+.026,s,p,.008),v,hi)
	part=Part.BODY

func _spot(s:float,z:float,at:float,r:float,color:Color,edge:Color)->void:
	var point=_point(z,s,at,.003)
	var normal=Vector3(s*sin(at),cos(at)*.82,clampf(z*2.1,-.38,.36))
	_lens(point,normal,r,[[1.04,-.51,edge],[1.,-.085,edge],[.78,.064,edge],[0.,.14,color]],6,1.15)

func _marks(s:float)->void:
	match id:
		Fish.TROUT:
			for i in 13:
				var z=.261-.039*i
				var a=.218+.79*fposmod(.619*i,1.)
				_spot(s,z,a,.013 if i%3 else .009,Color("37203b"),Color("cee1a3"))
				if i%2==0:_spot(s,z+.009,.19+fposmod(a+.498,.84),.009,INK,Color("c7ebd8"))
			for i in 6:_spot(s,.195-.074*i,1.44+.193*sin(4.2*i),.011,Color("ac314a"),BLANC)
		Fish.GOLD:
			for i in 7:
				for j in 3:
					var z=.194-.059*i-.018*(j%2)
					var a=.50+.412*j
					var d=Vector3(s,.54*cos(a),.0)
					var ray=_point(z,s,a,.005)
					var hi=_point(z+.012,s,a-.16,.005)
					var low=_point(z+.012,s,a+.16,.005)
					var end=_point(z-.016,s,a,.005)
					_tri(hi,ray,end,d,Color("d16628"))
					_tri(low,ray,end,d,Color("f68919"))
					_tri(hi,ray,_point(z+.025,s,a,.005),d,Color("ffda5c"))
		Fish.SUN:
			for i in 3:_spot(s,.29+.04*i,1.83,.011,BLANC,palette[1])
		Fish.BLUE:
			for i in 5:_spot(s,.179-i*.073,1.86,.010,Color("21488d"),Color("4fa4b9"))
		Fish.CORAL:
			for i in 5:
				_spot(s,.203-.076*i,1.1+.26*(i%2),.019,Color("ffd06a"),Color("974091"))
				_spot(s,.166-.055*i,.57,.013,Color("77ffe7"),Color("48d5ed"))
			for j in 3:
				_spot(s,.306+.027*j,1.7+.143*j,.011,Color("21f9c0"),Color("4bfbe5"))
		Fish.LILY:
			_spot(s,.245,1.04,.021,Color("125146"),Color("fbd33d"))
			for i in 4:_spot(s,.151-.088*i,1.81,.014,GOLD,BLANC)

# Rows of fin rays. Their roots are embedded in the keel. Alternating
# membrane colours, bright leading rays and tips survive distant views.
func _fan(roots:PackedVector3Array,tips:PackedVector3Array,axis:Vector3,base:Color,rays:Color,hem:Color,curve:Vector3)->void:
	# A triangular cross-section keeps the dorsal sweep and tail visible
	# while looking down into the water. Tips meet on the trailing edge.
	if axis==X:
		for s in BOTH:
			_side(roots,tips,X*s,base,rays,hem,curve*s)
	else:
		_side(roots,tips,axis,base,rays,hem,curve)

func _side(roots:PackedVector3Array,tips:PackedVector3Array,axis:Vector3,base:Color,rays:Color,hem:Color,curve:Vector3)->void:
	var previous:=PackedVector3Array()
	for j in tips.size():
		var line:=PackedVector3Array()
		for u in [0.,.24,.76,.92,1.]:
			var camber=sin(u*PI)
			if absf(axis.x)==1. and (j==0 or j==tips.size()-1):camber=0.
			line.append(roots[j].lerp(tips[j],u)+curve*camber)
		if j>0:
			for i in range(4):
				var dye=base
				if i==0:dye=base.darkened(.24)
				elif i==3:dye=hem
				elif j==1 or j==tips.size()-1:dye=rays
				elif j%2==0:dye=dye.lerp(rays,.49)
				if i==2:dye=dye.lightened(.18)
				_quad(previous[i],line[i],line[i+1],previous[i+1],axis,dye)
		previous=line

func _pair(s:float)->void:
	part=Part.FAN
	var start=_point(.198,s,1.65,-.02)
	var end=_point(.11,s,2.14,-.022)
	var length:float=[.226,.279,.24,.205,.279,.203][id]
	var breadth:float=[.179,.116,.192,.138,.207,.165][id]
	var roots:=PackedVector3Array()
	var tips:=PackedVector3Array()
	var p:Color=palette[6]
	if id==Fish.TROUT:p=Color("df864c")
	for j in 7:
		var f=j/6.
		roots.append(start.lerp(end,f))
		var out:Vector3
		var arch=sin(PI*f)
		match id:
			Fish.BLUE:out=Vector3(s*breadth*(.81+.11*arch-.41*f),-.074*f+.027,-length*(1.-.6*f))
			Fish.GOLD:out=Vector3(s*breadth*(.56+.32*arch-.27*f),-.116*f+.041,-length*(.92+.2*arch-.37*f))
			Fish.CORAL:out=Vector3(s*breadth*(.66+.34*arch-.24*f),-.167*f+.055,-length*(.81+.33*arch-.19*f))
			Fish.TROUT:out=Vector3(s*breadth*(.62+.22*arch-.28*f),-.087*f+.012,-length*(.976+.07*arch-.36*f))
			Fish.LILY:out=Vector3(s*breadth*(.59+.28*arch-.19*f),-.089*f+.033,-length*(1.-.29*f))
			_:out=Vector3(s*breadth*(.59+.32*arch-.19*f),-.13*f+.034,-length*(.81+.28*arch-.26*f))
		tips.append(start+out)
	_fan(roots,tips,Vector3(s,.78,.31),p,palette[7],palette[8],Vector3(s*.009,.027,.0))
	part=Part.SPINE
	var base=_point(.075,s,2.43,-.016)
	roots.clear()
	tips.clear()
	for j in 4:
		var f=j/3.
		roots.append(base-Z*f*.081)
		var pad:float=[.84,.47,.67,.62,.82,.77][id]
		tips.append(base+Vector3(s*(.077-.055*f),-(.077+.05*sin(PI*f))*pad,-.111-.066*f))
	_fan(roots,tips,Vector3(s,-.41,.0),p.lerp(palette[8],.16),palette[6],palette[8],Vector3(s*.015,.0,.0))
	part=Part.BODY

func _crest(data:Array,which:float,paint:Color,hem:Color)->void:
	var roots:=PackedVector3Array()
	var tips:=PackedVector3Array()
	for row in data:
		var q=_section(row[0])
		var y=q.w+(q.y if which>0. else -q.z)*.92
		roots.append(Vector3(.0,y,row[0]))
		tips.append(Vector3(.0,row[2]*which,row[1]))
	_fan(roots,tips,X,paint,palette[7],hem,Vector3(.012,.0,.0))

func _fins()->void:
	part=Part.SPINE
	var profile:Array
	var fin:Color=palette[6]
	var edge:Color=palette[8]
	match id:
		Fish.SUN:
			_crest([[.27,.28,.17],[.22,.21,.226],[.19,.164,.245],[.145,.127,.247],[.07,.041,.25],[.005,-.064,.25],[-.044,-.179,.244],[-.083,-.265,.237],[-.116,-.326,.22],[-.149,-.258,.185],[-.187,-.213,.12],[-.22,-.216,.084]],1.,fin,INK)
			_crest([[.036,.001,.191],[-.012,-.108,.201],[-.064,-.211,.191],[-.119,-.214,.157],[-.185,-.189,.083]],-1.,fin,INK)
			profile=[[.17,-.444],[.165,-.475],[.128,-.495],[.065,-.5],[.0,-.494],[-.062,-.5],[-.113,-.489],[-.148,-.465],[-.145,-.435]]
		Fish.BLUE:
			_crest([[.22,.228,.115],[.178,.111,.192],[.134,.092,.193],[.099,.077,.163],[.057,.012,.134],[.01,-.016,.115]],1.,fin,edge)
			_crest([[-.042,-.04,.093],[-.074,-.136,.145],[-.11,-.137,.119],[-.126,-.145,.078]],1.,fin,edge)
			_crest([[-.048,-.062,.083],[-.079,-.141,.116],[-.115,-.151,.071]],-1.,fin,edge)
			for n in 4:
				var f=-.144-.034*n
				for sign_y in BOTH:
					var q=_section(f)
					var y=q.w*sign_y+(q.y if sign_y>0. else q.z)
					_crest([[f+.012,f+.012,y], [f,f-.034,y+.026], [f-.018,f-.023,y-.009]],sign_y,GOLD,palette[6])
			profile=[[.172,-.498],[.153,-.496],[.115,-.47],[.086,-.438],[.049,-.404],[.012,-.381],[-.015,-.395],[-.063,-.44],[-.106,-.482],[-.14,-.5],[-.15,-.49]]
		Fish.CORAL:
			_crest([[.256,.259,.18],[.221,.167,.22],[.177,.144,.222],[.133,.105,.215],[.082,.054,.206],[.04,.022,.194],[-.018,-.041,.194],[-.066,-.078,.187],[-.105,-.157,.177],[-.152,-.228,.167],[-.185,-.238,.14],[-.22,-.197,.086]],1.,fin,edge)
			_crest([[.01,.024,.146],[-.043,-.089,.173],[-.079,-.161,.168],[-.115,-.199,.155],[-.166,-.208,.123],[-.2,-.195,.063]],-1.,fin,palette[1])
			profile=[[.191,-.499],[.168,-.481],[.108,-.461],[.056,-.445],[0.,-.441],[-.059,-.45],[-.124,-.461],[-.168,-.479],[-.191,-.5]]
		Fish.TROUT:
			_crest([[.113,.098,.112],[.08,.019,.192],[.051,-.026,.196],[.013,-.054,.184],[-.02,-.092,.17],[-.059,-.121,.154],[-.08,-.107,.118],[-.097,-.098,.097]],1.,fin,edge)
			_crest([[-.148,-.154,.079],[-.177,-.211,.11],[-.198,-.219,.09],[-.218,-.205,.055]],1.,fin,edge)
			_crest([[-.066,-.066,.086],[-.096,-.151,.129],[-.13,-.197,.112],[-.164,-.186,.065]],-1.,fin,edge)
			profile=[[.124,-.472],[.119,-.5],[.092,-.479],[.042,-.454],[-.003,-.445],[-.036,-.451],[-.08,-.472],[-.117,-.499],[-.123,-.468]]
		Fish.GOLD:
			_crest([[.151,.16,.184],[.107,.076,.253],[.054,.026,.233],[.002,-.004,.215],[-.037,-.049,.19],[-.094,-.108,.176],[-.135,-.174,.159],[-.173,-.228,.148],[-.21,-.248,.101],[-.24,-.213,.074]],1.,fin,edge)
			_crest([[-.063,-.058,.119],[-.099,-.173,.165],[-.119,-.184,.148],[-.157,-.204,.084],[-.199,-.201,.065]],-1.,fin,edge)
			profile=[[.185,-.479],[.174,-.494],[.126,-.466],[.078,-.434],[.036,-.405],[.013,-.4],[-.016,-.41],[-.052,-.439],[-.085,-.476],[-.116,-.5],[-.137,-.485]]
		Fish.LILY:
			_crest([[.255,.241,.115],[.21,.17,.229],[.193,.156,.203],[.156,.108,.271],[.136,.095,.231],[.115,.057,.288],[.09,.039,.217],[.067,.0,.27],[.043,-.016,.21],[.018,-.052,.233],[-.01,-.064,.18],[-.044,-.077,.193],[-.073,-.075,.135]],1.,Color("b7cd48"),Color("264a33"))
			_crest([[-.104,-.096,.107],[-.132,-.183,.165],[-.15,-.2,.155],[-.186,-.226,.132],[-.211,-.214,.072]],1.,fin,edge)
			_crest([[-.05,-.094,.116],[-.096,-.183,.147],[-.141,-.207,.112],[-.191,-.186,.066]],-1.,fin,edge)
			profile=[[.119,-.453],[.125,-.5],[.085,-.476],[.042,-.45],[.008,-.429],[-.021,-.439],[-.071,-.471],[-.112,-.491],[-.116,-.461]]
	part=Part.BODY
	var roots:=PackedVector3Array()
	var tips:=PackedVector3Array()
	var base=_section(-.28)
	for row in profile:
		roots.append(Vector3(0.,base.w+row[0]*.19,-.279))
		tips.append(Vector3(0.,row[0],row[1]))
	_fan(roots,tips,X,fin,palette[7],edge,Vector3(.015,.0,.0))

func _mouth()->void:
	var beak=id==Fish.CORAL
	var y:float=KEELS[id][0][4]
	var lip:float=[.021,.014,.026,.017,.022,.019][id]
	for s in BOTH:
		var corners:Array
		match id:
			Fish.SUN:corners=[_point(.49,s,1.67,.004),_point(.456,s,1.92,.004),_point(.425,s,1.79,.004)]
			Fish.BLUE:corners=[_point(.49,s,1.62,.004),_point(.456,s,1.82,.004),_point(.425,s,1.84,.004),_point(.38,s,1.82,.004)]
			Fish.CORAL:corners=[_point(.49,s,1.83,.004),_point(.456,s,2.,.004),_point(.425,s,1.90,.004)]
			Fish.TROUT:corners=[_point(.49,s,1.49,.004),_point(.456,s,1.77,.004),_point(.425,s,1.82,.004),_point(.38,s,1.91,.004),_point(.325,s,1.75,.004)]
			Fish.GOLD:corners=[_point(.49,s,1.65,.004),_point(.456,s,2.09,.004),_point(.425,s,1.94,.004)]
			Fish.LILY:corners=[_point(.49,s,1.47,.004),_point(.456,s,1.78,.004),_point(.425,s,1.89,.004),_point(.38,s,1.99,.004),_point(.325,s,1.93,.004)]
		for i in corners.size()-1:
			var a:Vector3=corners[i]
			var b:Vector3=corners[i+1]
			_quad(a,b,b-UP*(.007 if i<corners.size()-2 else .001),a-UP*.008,Vector3(s,.0,.41),INK)
		if id==Fish.GOLD:
			part=Part.BEAK
			weight=.91
			var a=Vector3(s*.059,-.064,.464)
			var strand=[a,Vector3(s*.08,-.103,.443),Vector3(s*.084,-.123,.41),Vector3(s*.08,-.136,.369),Vector3(s*.078,-.129,.329)]
			for q in 4:
				var r=.0088-.00145*q
				var d:Vector3=(UP+Z*.84).normalized()*r
				_quad(strand[q]-d,strand[q]+d,strand[q+1]+d*.8,strand[q+1]-d*.8,X*s,palette[1] if q%2==0 else palette[6])
			part=Part.BODY
			weight=0.
	var center=Vector3(0.,y,.4998)
	if beak:
		_lens(center+UP*.015,Z,lip,[[1.23,-.88,INK],[1.,-.66,Color("ffaf69")],[.75,-.12,Color("ffc57a")],[.0,.12,Color("ffe09c")]],9,1.79)
	else:
		_lens(center,Z,lip,[[1.,-.78,INK],[.81,-.22,palette[4]],[.42,-.11,INK],[.0,-.19,INK]],9,1.64)
	part=Part.BEAK
	weight=1.
	_lens(center+UP*(-.019 if beak else -.009),Z,lip*.62,[[1.,-1.,palette[4]],[.75,-.26,palette[4]],[.0,-.12,palette[7] if not beak else BLANC]],7,1.76)
