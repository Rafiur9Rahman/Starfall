extends Node3D
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## Grozabrand. Dimensions follow the supplied silhouette. The origin is the
## centre of the palm, the local Y axis points to the two physical tips.
const S=.00147
const H=211.
const TIP=Vector3(0.,(1118.-H)*S,0.)
const STEEL=preload("res://room_3d/expeditions/shared/lightning/steel.gdshader")
const CORE=[0x84e2ff,0x97f7ff,0x3ca8ff,0xa3faff]
const PLATE=[0x4b799f,0x355370,0x587997,0xbcd5ec]
const EDGE=[0xb7e9ff,0x758aa4,0x8cabc2,0xf5fbff]
const RIM=[0xdbfbff,0x769ab2,0x4a6b92,0xc5ddef]
const LINING=[0x283b55,0x516d93,0x2b4465,0x7899c6]
const GOLD=[0x8d481c,0xd48436,0xffc561,0xffebb0]
const RED=[0xffba9c,0xd4364f,0xf87769,0x870e36]
const LEATHER=[0x0b1b32,0x173666,0x294575,0x132947]
static var shape:ArrayMesh
const Lumen=preload('res://room_3d/expeditions/shared/lightning/lumen.gd')
var current=Lumen.new()
var steel=ShaderMaterial.new()
var tool:SurfaceTool

func build(parent):
	name="Grozabrand"
	parent.add_child(self)
	steel.shader=STEEL
	if shape==null:
		tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_hilt()
		_guard()
		_twins()
		tool.index()
		shape=tool.commit()
		tool=null
	var blade=MeshInstance3D.new()
	blade.mesh=shape
	blade.material_override=steel
	blade.name="Silver • cut steel"
	add_child(blade)
	add_child(current)
	current.name="Cold current"
	return self

func light(power:float,shine:float):
	steel.set_shader_parameter("charge",power)
	steel.set_shader_parameter("gleam",shine)

static func v(x,y,z=0.):
	return Vector3(x,y-H,z)*S

func _tri(a,b,c,ink,reflectivity,hot,side):
	var n=(b-a).cross(c-a)
	if n.length_squared()<1.0e-21:return
	n=n.normalized()
	if n.dot(side)<0.:n=-n
	var col=Color.hex(ink*256+255)
	for p in [a,b,c]:
		tool.set_normal(n)
		tool.set_color(col)
		tool.set_uv(Vector2(reflectivity,hot))
		tool.add_vertex(p)

func _quad(a,b,c,d,ink,reflectivity,hot,side):
	_tri(a,b,c,ink,reflectivity,hot,side)
	_tri(c,d,a,ink,reflectivity,hot,side)

# A list of left and right edges. Optional fields give the height at the
# outside edge and the local taper. A ridge and two bevels on either face
# let the front and reverse catch light independently as the hand rolls.
func _rib(rows,colors,depth,ratio=.46,hot=1.,lift=0.,mirror=true):
	for sign_x in ([1.,-1.] if mirror else [1.]):
		for z in [1.,-1.]:
			var prev=[]
			for row in rows:
				var y=row[0]
				var a=row[1]
				var b=row[2]
				var yb=row[3] if row.size()>3 else y
				var r=depth*(row[4] if row.size()>4 else 1.)
				var first=v(sign_x*a,y,lift*z)
				var last=v(sign_x*b,yb,lift*z)
				var h=Vector3.BACK*z*S*r
				var points=[first,first.lerp(last,.19)+h*.77,first.lerp(last,ratio)+h,last.lerp(first,.245)+h*.777,last]
				if prev:
					for j in 4:
						var gloss=1. if j==3 else (.825 if j==0 else .31)
						_quad(prev[j],prev[j+1],points[j+1],points[j],colors[j],gloss,hot,Vector3.BACK*z)
				prev=points

func _hilt():
	# Navy leather wraps spiral around a tapered, octagonal grip.
	for j in 12:
		var a=j*TAU/12.
		var b=(j+1)*TAU/12.
		var p=Vector3(cos(a),0,sin(a))*S
		var q=Vector3(cos(b),0,sin(b))*S
		_quad(v(0,125)+p*13,v(0,125)+q*13,v(0,301)+q*13,v(0,301)+p*13,0x0a162f,.08,0.,p+q)
		for i in 9:
			var yy=133+i*17.5
			var ap=yy+sin(a)*5.3+cos(a)*3.
			var aq=yy+sin(b)*5.3+cos(b)*3.
			var r=15.+1.5*absf(i-4.)/4.
			_quad(v(0,ap)+p*r,v(0,aq)+q*r,v(0,aq+13.5)+q*r,v(0,ap+13.5)+p*r,LEATHER[1+i%2],.08,0.,p+q)
			_quad(v(0,ap+13.5)+p*r,v(0,aq+13.5)+q*r,v(0,aq+17.5)+q*12.6,v(0,ap+17.5)+p*12.6,0x4c6291,.17,0.,p+q)
	# Cut-through pommel and a red kite in its socket.
	_rib([[40,0,0,40,0.],[63,0,10,61],[77,10,19,75],[86,19,23,84],[95,24,25,95,.03]],EDGE,8.,.48,0.)
	_rib([[58,0,0,58,.01],[68,0,5],[77,0,11],[84,0,11],[92,0,6],[109,0,10],[116,0,16],[106,29,30,104,.02]],RIM,7.,.56,0.)
	_rib([[110,-1,1,110,.1],[115,-21,21],[140,-14,14],[145,-13,13,145,.36]],PLATE,13.,.5,0.,0.,false)
	_rib([[109,0,0,109,0],[123,-11,11],[138,0,0,138,0]],LINING,2.,.5,0.,13.,false)
	_rib([[114,0,0,114,0],[123,-7.9,7.9],[134,0,0,134,0]],RED,5.,.5,0.,15.,false)
	_rib([[276,0,0,276,0],[281,-16,16],[294,-21,21],[302,-22,22]],LINING,15.,.51,.13,0.,false)
	_rib([[283,15,15,283,.1],[294,16,26],[309,18,22,309,.2]],GOLD,8.,.48,.12)

func _guard():
	# Open hooks above and below the inset stone. The small windows in the
	# steel remain open all the way through the weapon.
	_rib([[297,-15,15],[313,-22,22],[327,-35,35],[341,-29,29],[359,-18,18],[381,0,0,381,0]],PLATE,15.5,.5,.86,0.,false)
	_rib([[313,17,24,317],[322,26,48,318],[328,28,59,322],[334,29,55,334],[345,25,44,339,.7],[362,12,23,358],[389,0,0,389,.2]],EDGE,8.,.46,.78)
	_rib([[324,35,45,318],[325,49,63,312],[320,61,70,307,.1]],RIM,5.4,.41,.83)
	_rib([[319,60,70,306,.1],[332,58,68,330],[341,51,66,338],[352,48,61,352],[364,46,54,364],[375,43,44,375,0]],EDGE,7.,.56,.84)
	_rib([[309,0,0,309,0],[328,-12,12],[350,0,0,350,.1]],LINING,5.,.5,1.,16.,false)
	_rib([[315,0,0,315,0],[328,-8,8],[344,0,0,344,0]],CORE,3.,.5,1.,21.,false)
	# The upper fork links the guard to two prongs on each side of the fuller.
	_rib([[356,-16,16],[380,-14,14],[399,-21,21],[412,-30,30],[427,-17,17,427,.68],[454,0,0,454,0]],RIM,13.,.47)
	_rib([[365,85,86,363,0],[386,69,78,387],[400,58,72,399],[412,42,65,414],[419,25,53,433],[432,28,40,461],[463,17,31,478,.8],[517,16,16,517,0]],EDGE,8.9,.56)
	_rib([[388,14,15,386,.2],[403,10,27],[421,18,37,421],[433,21,39,438],[463,29,34,462,.05]],PLATE,8.6,.42)
	_rib([[420,0,0,420,.1],[430,0,14,434],[438,0,21,451],[449,0,29,465,.1]],LINING,7.9,.53)

func _twins():
	# The two silver edges are separate. The air gap also reads from behind.
	_rib([[437,57,73,436,.45],[443,43,89,429],[455,29,84,453],[465,39,54,456,.25]],PLATE,8.8,.42)
	_rib([[407,119,122,384,0],[431,92,124,408],[437,71,116,430],[450,82,109,450],[475,78,106,475],[494,70,108,494],[507,60,112,514],[534,40,90,531],[554,25,72,554],[576,19,60],[603,16,55],[637,14,56],[667,15,45],[736,16,40],[819,15,42],[869,15,46],[885,15,51,886],[903,15,66,870],[968,15,66,951],[1028,15,58,1001],[1081,15,43,1052],[1118,15,15,1118,.005]],PLATE,10.5,.59)
	# Sharpened outer rail and the lifted barb near each point.
	_rib([[431,112,116,430,.1],[452,96,109,449],[477,95,106,475],[503,99,112,514],[534,73,90,531],[556,59,72,554],[593,45,56],[637,44,56],[666,36,45],[736,31,40],[819,32,42],[870,34,46],[894,37,51,886],[904,43,66,870],[970,46,66,951],[1034,37,58,1001],[1084,27,43,1052],[1118,15,15,1118,0.]],EDGE,3.,.59,1.,5.)
	_rib([[491,70,71,491,.2],[524,44,53,523],[559,23,33,562],[601,16,24],[637,14,20],[728,16,20],[864,15,20],[1010,15,19],[1118,15,15,1118,.0]],RIM,1.8,.56,1.,4.)
	# Narrow hard-edged notches catch the blue reflected light.
	for e in [[49,616],[50,905],[58,952],[105,435]]:
		var x=e[0]
		var y=e[1]
		_rib([[y,x+5,x+5,y,0.],[y+5,x-5,x+3,y+3],[y+10,x-14,x-14,y+10,.1]],LINING,.8,.54,.9,10.9)
# The arc follows the weapon in local space. A little extra width at normal
# gameplay distances keeps the centre thread above the pixel threshold.
const ROOT=[[329,0],[344,-10],[361,-22],[373,-15],[403,4],[416,18],[442,-3],[451,0],[478,-23],[511,-15],[543,-39],[597,-9],[670,1],[709,8],[730,3],[757,5],[787,-6],[812,0],[847,-48],[895,-42],[913,-12],[949,2],[1014,19],[1079,-2],[1131,5]]
func illuminate(cam,t:float,charge:float):
	var age=t if not TrialPrefs.reduced_motion else 0.
	var pulse=.5+.5*sin(age*5.)
	light(charge,pulse)
	if not current.ready_to_show:return
	current.begin(cam,true)
	var dist=global_position.distance_to(cam.global_position)
	var scale_l=clampf(.017+.0022*(dist-2.85),.015,.051)
	var high=smoothstep(.23,.99,charge)
	var tint=Color("288aff",.87+high*.13)
	var path=[]
	# Ease round the bevel when the camera passes edge-on.
	var front=28.*tanh(current.facing.z*4.75)
	for i in ROOT.size():
		var row=ROOT[i]
		var noise=sin(age*6.+i*1.34)+cos(age*4.5-i*.587)
		var x=row[1]*(.76+.24*sin(age*2.91))+(5.+charge*17.)*noise
		var pos=v(x,row[0],front)
		path.append(pos)
		if i in [1,5,8,12,14,17,21]:
			current.halo(pos,scale_l*(6.54+high*2.3),Color("026cff",.19+.21*high))
	current.line(path,scale_l*(1.28+high*.66),tint,.85,.64)
	current.line(path,scale_l*6.9,Color("095bff",.084+.059*charge),.75,.0)
	for i in 6:
		var p=path[[1,7,8,12,17,20][i]]
		var s=1.-2.*(i%2)
		var width=1.+.51*sin(age*3.36+i)
		var chain=[p]
		for j in 6:
			var b=sin(i*73.+j*3.7+cos(age*4.3))
			chain.append(p+Vector3((j*.023+.022*b)*s*width,j*.009+.037*cos(2.*i+j*1.19)+.012*sin(age*6.+j),.0))
		current.line(chain,scale_l*1.008,Color("1d8bff",.745+.214*high),.105,.42)
	for i in 16:
		var p=fposmod(.783*i+age*(.571+.076*(i%3)),1.)
		var a=age*2.15+i*3.36
		var size=sin(p*PI)
		var pos=v((34.+92.*p)*cos(a),335.+fposmod(i*143.+age*27.,757.),50.*sin(a)+front)
		if size>.57:
			current.star(pos,scale_l*(.98+.48*high)*size,Color("329bff",size*.841),a)
	if charge>.02:
		for side in [-1.,1.]:
			var rail=[]
			for row in [[392,110],[456,98],[503,103],[548,63],[608,50],[692,40],[868,39],[886,61],[949,64],[1021,54],[1118,15]]:
				rail.append(v(side*row[1],row[0],front))
			current.line(rail,scale_l*1.32,Color("0b6aff",charge*.881),.73,.414)
			current.line(rail,scale_l*4.7,Color("004bff",charge*.18),.73,.0)
	current.end()
