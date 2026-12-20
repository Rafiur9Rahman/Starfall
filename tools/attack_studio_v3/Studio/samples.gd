extends RefCounted
## Fitting samples only. The handle origin is exactly (0,0,0).
## Each piece has its own geometry. +Y follows the length, +Z faces the viewer.
const Kit := preload("res://room_3d/kit.gd")
const BELL := 0
const LEAF := 1
const MOON := 2
const SWORD := 0
# Cinderbell's guard and handle remain S1. The 1.065 m edge has a shallow
# curve in the last third and a shorter clipped point for a slicing profile.
const BLADE_TIP:=Vector3(-.073,1.182,0.)
const DOWN_EDGE:=Vector3(.063,.925,0.)
const UP_EDGE:=Vector3(-.084,.963,0.)
const BOW := 1
const STAFF := 2
const SETS := ["Cinderbell","Willowbank","Nightfall"]
const CLASSES := ["Sword","Shortbow","Staff"]
const BRASS := Color("e9a044")
const PALE := Color("ffe19b")
const BROWN := Color("7f392c")
const WOOD := Color("a85b32")
const RED := Color("b42e34")
const BERRY := Color("631b3f")
const DARK := Color("352239")
const GREEN := Color("117562")
const SAGE := Color("72cc89")
const JADE := Color("39ecbe")
const LIME := Color("c9eb62")
const BARK := Color("aa6836")
const BIRCH := Color("efb564")
const PURPLE := Color("512b92")
const NIGHT := Color("292357")
const AZURE := Color("552ccb")
const LILAC := Color("cc83ff")
const ICE := Color("bdecff")
const ACCENT := [Color("ff9523"),JADE,LILAC]
const WRAP := [Color("af283b"),GREEN,NIGHT]
const SEAM := [Color("ef6540"),SAGE,Color("9753d5")]
const SHAFT := [WOOD,BIRCH,PURPLE]
var k: Kit
var gold: StandardMaterial3D
var sheen: StandardMaterial3D
var pale: StandardMaterial3D
var shade: StandardMaterial3D
var body: Node3D
var centred:=false

func _init(kit: Kit) -> void:
	k = kit
	gold = k.mat(BRASS,.31,.095)
	sheen = k.mat(PALE,.23,.14)
	pale = k.mat(Color("effdff"),.22,.18)
	shade = k.mat(Color("74a4be"),.22,.09)

func make(parent: Node3D, family: int, kind: int, fitted := false) -> Node3D:
	body = k.group(parent,SETS[family]+CLASSES[kind])
	match kind:
		SWORD: sword(family)
		BOW: bow(family,fitted)
		STAFF: staff(family)
	return body

func _facet(st: SurfaceTool, points: Array, normal: Vector3) -> void:
	if (points[1]-points[0]).cross(points[2]-points[0]).length_squared()>1.0e-15:
		k._facet(st,points,normal)

# A bevelled, tapered profile. Each row is (centre x, height, half width).
# The two faces have a raised spine, so the edge catches light as the prop turns.
func ribbon(rows: Array, color, depth: float, shift := 0., root: Node3D=null) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev: Array[Vector3] = []
	for idx in rows.size():
		var r: Vector3 = rows[idx]
		var w := maxf(.0006,r.z)
		var c := Vector3(r.x,r.y,shift)
		var d := minf(depth,w*1.5)
		var cross_section: Array[Vector3] = [c+Vector3.LEFT*w,c+Vector3.BACK*d,c+Vector3.RIGHT*w,c+Vector3.FORWARD*d]
		if idx==0 or idx==rows.size()-1:
			_facet(st,cross_section,Vector3.UP*(1 if idx else -1))
		if idx>0:
			for j in 4:
				var b := (j+1)%4
				var normal := (cross_section[j]+cross_section[b])*.5-c
				_facet(st,[prev[j],cross_section[j],cross_section[b],prev[b]],normal)
		prev = cross_section
	return k._piece(body if root==null else root,Vector3.ZERO,st.commit(),color)

func wire(points: Array, radius: float, color, depth := 0.) -> void:
	for i in range(1,points.size()):
		var a: Vector2 = points[i-1]
		var b: Vector2 = points[i]
		k.rod(body,Vector3(a.x,a.y,depth),Vector3(b.x,b.y,depth),radius,color,8)
		if i<points.size()-1:
			k.ball(body,Vector3(b.x,b.y,depth),Vector3.ONE*radius*1.07,color,8)

func collar(y:float, radius:float, length:float, mat=null, x:=0.) -> void:
	k.cyl(body,Vector3(x,y,0),radius,radius,length,gold if mat==null else mat,10)

func jewel(x:float,y:float,rx:float,ry:float,hue:Color,z:=0.,base:Node3D=null) -> void:
	var node: Node3D = k.group(body if base==null else base,"Prism",Vector3(x,y,z))
	var m := k.mat(hue,.1,.29)
	var v := k.cyl(node,Vector3.UP*ry*.5,rx,.0007,ry,m,6)
	v.rotation.y = .33
	k.cyl(node,Vector3.DOWN*ry*.5,.001,rx,ry,k.mat(hue.darkened(.18),.13,.14),6).rotation.y = .33
	k.rod(node,Vector3(-rx*.18,ry*.75,rx*.25),Vector3(-rx*.65,ry*.05,rx*.72),rx*.06,k.mat(hue.lightened(.66),0.,.47),5)

func badge(y:float, radius:float,f:int,depth:=.04,x:=0.) -> void:
	for side in [-1.,1.]:
		var badge_base := Vector3(x,y,side*depth)
		k.cyl(body,badge_base,radius,radius,.029,gold,8).rotation.x = PI*.5
		k.cyl(body,badge_base+Vector3.BACK*side*.014,radius*.79,radius*.79,.014,WRAP[f],8).rotation.x = PI*.5
		if f==MOON:
			k.star(body,badge_base+Vector3.BACK*side*.026,radius*.78,k.mat(Color("ffe3a0"),.08,.65))
		else:
			jewel(x,y,radius*.44,radius*.70,ACCENT[f],side*(depth+.023))

func grip(f:int,l:float,r:float) -> void:
	collar(0.,r,l,WRAP[f])
	var count := roundi(l/.033)
	for i in count:
		var y := ((i+.5)/count-.5)*l
		k.cyl(body,Vector3.UP*y,r+.001,r+.001,.009,SEAM[f],10).rotation.z = -.23
	for s in [-1.,1.]:
		collar(s*l*.5,r*1.28,.026)
		collar(s*(l*.5-.023),r*1.1,.007,sheen)

func leaf(x:float,y:float,length:float,angle:float,color,z:=0.,width:=.21) -> void:
	var twig := k.group(body,"Leaf",Vector3(x,y,z))
	twig.rotation.z = angle
	ribbon([Vector3(0,0,.001),Vector3(.025,.26,width*.87),Vector3(0,.48,width),Vector3(-.045,.76,width*.62),Vector3(-.12,1,.001)],color,.079,0,twig)
	k.rod(twig,Vector3.ZERO,Vector3(-.021,.75,.057),.013,sheen,5)
	twig.scale = Vector3.ONE*length

# Six longitudinal strips share vertices along the polished bevels.
func edge(rows: Array, f:int) -> void:
	var flank := [shade,k.mat(Color("79dec3"),.15,.14),k.mat(Color("473072"),.2,.09)][f] as StandardMaterial3D
	var track := [k.mat(Color("49617b"),.15),k.mat(Color("269788"),.17),k.mat(AZURE,.13,.3)][f] as StandardMaterial3D
	var lip := [pale,k.mat(Color("c7f8de"),.15,.14),k.mat(ICE,.17,.19)][f] as StandardMaterial3D
	var xvals := [-1.,-.722,-.114,0.,.114,.722,1.]
	var zvals := [0.,.023,.034,.032,.034,.023,0.]
	for side in [-1.,1.]:
		for j in 6:
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var prev := []
			for i in rows.size():
				var row:Vector3 = rows[i]
				var pair := []
				for h in [j,j+1]:
					var width:float=row.z
					var tip := 1. if i!=rows.size()-1 else .015
					pair.append(Vector3(row.x+xvals[h]*width,row.y,zvals[h]*side*tip))
				if i>0:
					_facet(st,[prev[0],pair[0],prev[1]],Vector3.BACK*side)
					_facet(st,[prev[1],pair[0],pair[1]],Vector3.BACK*side)
				prev=pair
			var mat:StandardMaterial3D=[lip,flank,track,track,flank,lip][j]
			k._piece(body,Vector3.ZERO,st.commit(),mat)

func sword(f:int) -> void:
	grip(f,.228,.034)
	collar(-.147,.05,.036)
	jewel(0.,-.172,.043,.055,ACCENT[f])
	if f==BELL:
		# Asymmetric clipped point and a fuller on both faces.
		if centred:
			edge([Vector3(0,.117,.07),Vector3(0,.235,.096),Vector3(0,.779,.087),Vector3(0,.98,.0007)],f)
		else:
			edge([Vector3(0,.117,.07),Vector3(0,.248,.098),Vector3(.012,.664,.094),Vector3(-.004,.897,.087),Vector3(-.021,1.031,.078),Vector3(-.053,1.124,.037),Vector3(BLADE_TIP.x,BLADE_TIP.y,.0007)],f)
		k.box(body,Vector3(0,.134,0),Vector3(.405,.058,.076),gold,.018)
		for s in [-1.,1.]:
			k.box(body,Vector3(s*.172,.151,0),Vector3(.087,.084,.085),gold,.011).rotation.z = s*.46
			k.box(body,Vector3(s*.177,.166,0),Vector3(.057,.061,.089),RED,.008).rotation.z = s*.46
		k.box(body,Vector3(0,.184,0),Vector3(.155,.07,.083),BROWN,.008)
		badge(.151,.082,f,.056)
	elif f==LEAF:
		edge([Vector3(0,.12,.046),Vector3(-.02,.305,.055),Vector3(-.024,.507,.066),Vector3(.006,.699,.086),Vector3(.054,.827,.068),Vector3(.115,.942,.034),Vector3(.174,1.023,.0008)],f)
		wire([Vector2(.0,-.12),Vector2(.115,-.076),Vector2(.169,.044),Vector2(.153,.128),Vector2(.082,.179),Vector2(-.121,.112)],.018,gold)
		leaf(.04,.142,.228,-.68,SAGE,.03)
		leaf(.035,.141,.224,-1.42,GREEN,.04)
		leaf(-.02,.15,.152,1.84,GREEN,.037)
		badge(.159,.063,f)
	else:
		edge([Vector3(0,.12,.07),Vector3(0,.298,.105),Vector3(0,.807,.068),Vector3(0,1.048,.0008)],f)
		for s in [-1.,1.]:
			ribbon([Vector3(0,.103,.032),Vector3(s*.084,.143,.097),Vector3(s*.176,.199,.056),Vector3(s*.252,.286,.001)],gold,.025)
			ribbon([Vector3(s*.042,.155,.03),Vector3(s*.104,.213,.044),Vector3(s*.148,.286,.001)],sheen,.029)
			k.star(body,Vector3(0,.34,s*.034),.055,k.mat(LILAC,.02,.66))
			k.star(body,Vector3(0,.46,s*.034),.023,pale)
		badge(.159,.077,f,.046)
static func tip(f:int) -> Vector2:
	return Vector2(.169,.61) if f==BELL else Vector2(.163,.606)

func bow(f:int, fitted:bool) -> void:
	grip(f,.222,.034)
	var tips := []
	for s in [-1.,1.]:
		var limb := k.group(body,"Upper" if s>0 else "Lower")
		if s<0:
			limb.rotation.x=PI
		var tint: Color = [BROWN,BARK,NIGHT][f]
		var end := tip(f)
		if f==BELL:
			ribbon([Vector3(0,.105,.032),Vector3(-.039,.18,.042),Vector3(-.047,.272,.043),Vector3(-.024,.384,.039),Vector3(.025,.476,.032),Vector3(.13,.604,.026)],tint,.026,0,limb)
			k.box(limb,Vector3(-.047,.259,0),Vector3(.103,.076,.075),gold,.013).rotation.z=-.075
			k.box(limb,Vector3(-.047,.226,0),Vector3(.098,.013,.082),sheen,.005)
			ribbon([Vector3(.09,.548,.038),Vector3(.133,.59,.046),Vector3(.162,.629,.032),Vector3(.223,.672,.009)],RED,.036,0,limb)
		else:
			ribbon([Vector3(.0,.088,.032),Vector3(-.014,.178,.046),Vector3(-.07,.256,.048),Vector3(-.074,.336,.046),Vector3(-.036,.435,.041),Vector3(.068,.521,.031),Vector3(.148,.588,.031),Vector3(.169,.627,.021),Vector3(.143,.67,.003)],tint,.032,0,limb)
			k.cyl(limb,Vector3(.14,.58,0),.04,.04,.032,gold,8).rotation.z=-.78
			if f==LEAF:
				k.box(limb,Vector3(-.009,.149,0),Vector3(.108,.108,.064),gold,.013).rotation.z=.68
				jewel(-.009,.149,.038,.048,JADE,.032*s,limb)
				jewel(-.009,.149,.038,.048,JADE,-.032*s,limb)
				ribbon([Vector3(-.02,.19,.008),Vector3(-.086,.253,.069),Vector3(-.108,.327,.075),Vector3(-.097,.405,.052),Vector3(-.026,.497,.001)],GREEN,.047,0.,limb)
				for h in [-.048,.048]:
					var points: Array[Vector3]=[Vector3(-.02,.19,h*.17),Vector3(-.086,.253,h*.96),Vector3(-.108,.327,h),Vector3(-.097,.405,h*.96),Vector3(-.026,.497,h*.06)]
					for line in range(1,points.size()):
						k.rod(limb,points[line-1],points[line],.007,sheen,7)
					for sign_x in [-1.,1.]:
						k.rod(limb,points[2],Vector3(-.1+sign_x*.046,.377,h*.35),.0056,gold,6)
			else:
				ribbon([Vector3(-.022,.18,.002),Vector3(-.086,.237,.071),Vector3(-.101,.314,.074),Vector3(-.108,.397,.046),Vector3(-.095,.508,.003)],gold,.041,0,limb)
				ribbon([Vector3(-.083,.236,.017),Vector3(-.038,.322,.046),Vector3(.004,.418,.001)],sheen,.027,.038*s,limb)
				k.rod(limb,Vector3(-.035,.214,s*.038),Vector3(-.109,.331,s*.054),.01,sheen,5)
				ribbon([Vector3(.122,.567,.024),Vector3(.174,.624,.028),Vector3(.145,.688,.022),Vector3(.088,.707,.006)],k.mat(Color("9964d8"),.1,.08),.021,0,limb)
		tips.append(Vector3(end.x,s*end.y,0))
		k.ball(limb,Vector3(end.x,end.y,0),Vector3.ONE*.019,sheen,8)
	if f==MOON:
		k.box(body,Vector3(0,.17,0),Vector3(.126,.126,.066),gold,.011).rotation.z=PI*.25
		for s in [-1.,1.]:
			jewel(0.,.17,.057,.059,LILAC,s*.038)
	if fitted:
		return
	k.rod(body,tips[0],tips[1],.0045,k.mat(Color("fff1c0") if f!=MOON else LILAC,.12,.12),6)
	for s in [-1.,1.]:
		k.rod(body,Vector3(tips[0].x,s*.014,0),Vector3(tips[0].x,s*.056,0),.0065,WRAP[f],7)

func staff(f:int) -> void:
	if f==LEAF:
		bough()
		return
	k.cyl(body,Vector3.UP*.033,.03,.043,1.244,SHAFT[f],9)
	collar(-.584,.047,.046)
	grip(f,.284,.044)
	if f==BELL:
		for i in 5:
			collar(-.45+i*.026,.039,.024,RED if i%2 else BERRY)
		jewel(0.,-.639,.049,.071,BRASS)
		collar(.55,.052,.059)
		collar(.601,.067,.026,sheen)
		k.cyl(body,Vector3(0,.645,0),.05,.117,.081,BERRY,8)
		collar(.689,.154,.036)
		collar(.713,.141,.016,sheen)
		var lamp := k.mat(Color("ff9029"),0.,.63)
		k.cyl(body,Vector3(0,.82,0),.112,.129,.224,lamp,6)
		for i in 6:
			var xz := Vector3(sin(i*PI/3.),0,cos(i*PI/3.))
			k.rod(body,Vector3.UP*.705+xz*.12,Vector3.UP*.943+xz*.143,.0135,BROWN,6)
			k.rod(body,Vector3.UP*.705+xz*.13,Vector3.UP*.943+xz*.153,.0063,gold,5)
			var pane := k.group(body,"Flame",Vector3.UP*.812+xz.rotated(Vector3.UP,PI/6)*.115)
			pane.rotation.y = i*PI/3+PI/6
			k.star(pane,Vector3.ZERO,.048,k.mat(Color("fff8a5"),0.,1.7)).scale=Vector3(.68,1.52,1)
		collar(.938,.184,.039)
		k.cyl(body,Vector3.UP*1.012,.17,.036,.115,RED,6)
		collar(1.077,.045,.03,sheen)
		jewel(0.,1.122,.039,.055,BRASS)
	else:
		jewel(0.,-.675,.05,.111,PURPLE)
		k.cyl(body,Vector3.UP*.55,.049,.081,.079,gold,8)
		k.cyl(body,Vector3.UP*.62,.073,.043,.068,NIGHT,8)
		collar(.596,.083,.029,sheen)
		var stem := k.group(body,"Crescent",Vector3.UP*.849)
		# Open golden crescent, with polished inner bevels.
		for side in [-1.,1.]:
			ribbon([Vector3(0.,-.23,.027),Vector3(side*.072,-.191,.102),Vector3(side*.154,-.127,.061),Vector3(side*.192,-.042,.049),Vector3(side*.196,.047,.032),Vector3(side*.161,.13,.018),Vector3(side*.109,.197,.001)],gold,.044,0,stem)
			ribbon([Vector3(side*.004,-.213,.006),Vector3(side*.095,-.187,.033),Vector3(side*.156,-.129,.019),Vector3(side*.190,-.05,.002)],sheen,.009,.04,stem)
		k.rod(stem,Vector3(-.126,.18,0),Vector3(.002,.222,0),.005,gold,6)
		k.rod(stem,Vector3(0,.223,0),Vector3(0,.137,0),.006,sheen,6)
		jewel(0.,.018,.086,.129,LILAC,0.,stem)
		k.star(stem,Vector3(0,.224,0),.063,sheen)
		k.star(stem,Vector3(-.043,.043,.066),.023,pale)
		badge(.666,.063,f,.04)

func bough() -> void:
	var shaft := [Vector3(-.035,-.66,.002),Vector3(.001,-.573,.046),Vector3(-.013,-.38,.042),Vector3(.009,-.18,.036),Vector3(0,.16,.04),Vector3(-.015,.35,.042),Vector3(.02,.485,.047),Vector3(0,.636,.073)]
	ribbon(shaft,BIRCH,.044)
	wire([Vector2(-.018,.539),Vector2(-.092,.686),Vector2(-.181,.766),Vector2(-.18,.884),Vector2(-.123,.988),Vector2(-.044,1.088),Vector2(.04,1.113)],.028,BARK)
	wire([Vector2(.0,.515),Vector2(.106,.643),Vector2(.175,.709),Vector2(.21,.859),Vector2(.185,.934),Vector2(.146,1.023)],.028,BIRCH)
	wire([Vector2(-.12,.741),Vector2(-.236,.814),Vector2(-.268,.921)],.016,BARK)
	wire([Vector2(.185,.796),Vector2(.31,.921)],.013,BIRCH)
	leaf(.15,1.02,.085,.225,LIME)
	k.rod(body,Vector3(0,1.10,0),Vector3(0,1.02,0),.006,gold,6)
	jewel(0.,.864,.097,.169,JADE)
	k.star(body,Vector3(-.028,.855,.09),.033,pale)
	var prev := Vector3.ZERO
	for i in 53:
		var t := i/52.
		var angle := t*TAU*3.8
		var p := Vector3(.054*cos(angle),-.539+1.13*t,.047*sin(angle))
		if i>0:
			var vine:=.012 if i<45 else .019
			k.rod(body,prev,p,vine,GREEN,7)
			k.ball(body,p,Vector3.ONE*vine,GREEN,8)
		prev=p
	for i in 2:
		var s := -1. if i==0 else 1.
		collar(.141*s,.046,.018,gold)
	collar(0.,.039,.263,BARK)
	leaf(.00,1.103,.146,.32,LIME)
	leaf(.029,1.111,.143,-1.36,SAGE)
	leaf(-.145,.937,.159,.65,SAGE)
	leaf(-.259,.9,.151,.74,LIME)
	leaf(.29,.902,.156,-1.13,SAGE)
	leaf(.014,.582,.148,-2.44,GREEN,.026)
	leaf(-.024,-.348,.123,.76,SAGE,.031)
