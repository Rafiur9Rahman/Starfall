extends "res://room_3d/armoury/models/recipes/forge.gd"
## All wands share a clear lower grip. A named Focus marks the orb or
## gemstone so attached effects can start at the visible centre of magic.
const TITLES:=["Pearlsong","Apiary","Northstar"]
const BRINE:=Color("88fee0")
const GREEN:=Color("1596a4")
const BLUE:=Color("165286")
const BLUSH:=Color("ff909e")
const REEF:=Color("e95675")
const PEACH:=Color("ffd5bb")
const NACRE:=Color("f5f4ff")
const IRIS:=Color("9c84db")
const AMBER:=Color("ff9b0c")
const HONEY:=Color("ffca38")
const TOFFEE:=Color("b76226")
const WAX:=Color("ffebad")
const COCOA:=Color("612f33")
const BARK:=Color("392638")
const LIME:=Color("9cd158")
const JADE:=Color("388d54")
const AZURE:=Color("4866d8")
const INDIGO:=Color("3b3185")
const GLASS:=Color("5eddff")
const AMETHYST:=Color("bf87ff")
const NAVY:=Color("1e214f")

func make(index:int,mounted:=false)->Node3D:
	match index:
		0:pearlsong()
		1:apiary()
		2:northstar()
	if mounted:
		# Match the shortened Nightfall haft. Leave the hand, ferrule,
		# pommel and Focus untouched, drawing in the lower pole only.
		for i in 2:
			for j in verts[i].size():
				var v:Vector3=verts[i][j]
				if v.y>=-.128:continue
				v.y+=.335*clampf((-v.y-.128)/.45,0.,1.)
				verts[i][j]=v
	return finish(TITLES[index])

func pearlsong():
	band(-388,43,508,BLUE,0,0,30)
	band(346,30,443,GREEN,0,0,46)
	grip(BLUE,BRINE,GOLD,281.,41.)
	helix(-602,-167,36.,1.3,7.,GREEN)
	helix(161,553,38.,1.27,8.,BRINE)
	band(-638,48,43,GOLD,0,0,53)
	band(-609,48,12,IVORY)
	jewel_drop(Vector3(0,-691,0),41.,92.,BRINE)
	# Forked coral meridians grow out of the foot and head of the staff.
	for s in BOTH:
		var m:=Vector2(s,1)
		foil([[28,-633,12],[60,-606,31],[66,-562,23],[55,-508,0]],[BRINE,GREEN,BLUE,GOLD],18.,0.,m)
		foil([[0,508,27],[63,590,46],[122,617,34],[160,694,29],[152,775,0]],[GOLD,BLUE,GREEN,BRINE],35.,0.,m)
		wire([[19,492],[68,536],[112,548],[137,598],[178,623],[196,693]],0,15,REEF,m)
		wire([[136,588],[199,570],[224,599]],0,12,BLUSH,m)
		wire([[177,621],[255,651],[262,718]],0,14,BLUSH,m)
		for a in [[224,599],[196,693],[262,718]]:
			bead(Vector3(a[0]*s,a[1],0),Vector3.ONE*16,PEACH)
		leaf(Vector3(10*s,568,39),Vector3(169*s,749,39),39.,GREEN,33.*s,GOLD)
	# Nine fluted scallops crown a pearl. The fan has a slight cup in depth.
	for i in 9:
		var t:float=(i-4.)/4.
		var a:=t*.93
		var crown:=423.-106.*t*t
		var z:=38.*t*t-22.
		var r:=36.+20.*(1.-absf(t))
		var rib:=[[0,0,6],[0,crown*.37,r*.58],[0,crown*.81,r],[0,crown*.92,r*.81],[0,crown*.986,r*.37],[0,crown,0]]
		var palette:=[GOLD,PEACH,BLUSH,IVORY] if i%2 else [BRINE,NACRE,IRIS,PEACH]
		foil(rib,palette,32.,z,Vector2.ONE,true,Vector2(0,653.),a)
		for side in BOTH:
			var path:=[]
			for q in rib.slice(1,5):
				var p:=Vector2(0.,q[1]).rotated(a)
				path.append(Vector3(p.x,653.+p.y,z+(32. if q[2]>27 else 19.)*side))
			line(path,5.,GOLD)
			var p:=Vector2(0.,crown*.868).rotated(a)
			bead(Vector3(p.x,p.y+653.,z+side*32.),Vector3.ONE*10,IVORY)
	for z:float in BOTH:
		coin(Vector3(0,814,55*z),119.,33.,BLUE,16)
		ring(Vector3(0,814,78*z),112.,112.,19.,28.,GOLD)
		bead(Vector3(0,814,79*z),Vector3(97.,97.,90.),Color("acd5ff"),16,10)
		layer=LUMEN
		glint(Vector3(-28,842,162*z),23.,32.,WHITE)
		glint(Vector3(17,863,157*z),8.,10.,WHITE)
		layer=LIT
		for i in 7:
			var a:=PI*(i-3.)/9.
			var p:=Vector3(128*sin(a),814-128*cos(a),95*z)
			bead(p,Vector3.ONE*19.,IVORY if i%2 else BLUSH)
		leaf(Vector3(0,566,72*z),Vector3(-148,688,72*z),32.,BLUE,-23.,GOLD)
		leaf(Vector3(0,566,72*z),Vector3(148,688,72*z),32.,BLUE,23.,GOLD)
	for y in [196,478,511,570]:
		band(y,51. if y>300 else 38.,15.,GOLD)
	socket(Vector3(0,598,0),61,BRINE,GOLD)
	for s in BOTH:
		jewel_drop(Vector3(275*s,825-s*45,0),26.,89.,BRINE)
	mark("Focus",Vector3(0,814,82))

func apiary():
	# Faceted amber comb, open cells and one orbiting brass honeybee.
	band(-362,35,506,COCOA,0,0,28,9)
	band(351,31,441,COCOA,0,0,43,9)
	grip(BARK,HONEY,GOLD,281.,40.)
	band(-608,51.,39,GOLD,0,0,41.,6)
	band(-572,39,15,BURN)
	jewel_drop(Vector3(0,-669,0),54.,118.,AMBER)
	for i in 4:
		var y:=-530.+34*i
		band(y,37.,17.,TOFFEE if i%2 else GOLD)
	for i in 3:
		var y:=472.-77*i
		band(y,39.,28.,BARK if i%2 else TOFFEE)
		band(y+22,41.,13.,GOLD)
	# Twigs meet the lowest two cells.
	for s in BOTH:
		var m:=Vector2(s,1)
		foil([[0,472,24],[70,556,38],[144,590,30],[168,635,27],[170,767,0]],[GOLD,COCOA,BARK,TOFFEE],31.,0.,m)
		leaf(Vector3(34*s,511,40),Vector3(207*s,587,40),53.,JADE,24*s,LIME)
		leaf(Vector3(64*s,547,-12),Vector3(235*s,669,-12),37.,LIME,-14*s,IVORY)
		leaf(Vector3(12*s,-550,8),Vector3(83*s,-449,8),22.,JADE,12*s,LIME)
	band(533,49,32,GOLD)
	band(567,49,19,HONEY)
	band(593,38,44,BURN,0,0,72)
	for a in [[-74,691],[74,691],[0,817],[-147,817],[147,817],[-74,943],[74,943]]:
		var p:=Vector3(a[0],a[1],0)
		ring(p,83.,83.,24.,73.,COCOA,6,PI*.5)
		for s in BOTH:
			ring(p+Z*(s*37.),82.,82.,16.,16.,GOLD,6,PI*.5)
			ring(p+Z*(s*35.),66.,66.,7.,12.,SUN,6,PI*.5)
		if (a[0]>0 and a[1]>817) or a[0]==-147:continue
		coin(p,75.,46.,TOFFEE,6,PI*.5)
		jewel(p,Vector3(68,68,62),HONEY if a[0]==0 else AMBER,6)
		for s in BOTH:glint(p+Vector3(-19,16,58*s),9,16,IVORY)
	for d in [[173,758,107,25],[-67,643,83,20],[111,668,48,15],[16,757,59,16]]:
		var p:=Vector3(d[0],d[1],43)
		var r:float=d[3]
		lathe(p-Y*d[2],p,r*.49,r*.87,AMBER)
		bead(p-Y*d[2],Vector3(r,r*1.27,r),AMBER,9,5)
		glint(p-Y*d[2]+Z*r,4,10,WAX,.36)
	bee(Vector3(-269,881,38),1.)
	bee(Vector3(268,742,51),.80)
	mark("Focus",Vector3(0,817,2))

func bee(at:Vector3,scale:float):
	var r:=scale
	bead(at,Vector3(52.,35.,33.)*r,HONEY,10,6)
	for t in [-1.,1.]:
		lathe(at+X*(r*(16*t-6)),at+X*(r*(16*t+6)),r*34,r*34,BARK)
		bead(at+Vector3(21*t,41,0)*r,Vector3(20.,37.,11.)*r,NACRE,8,5,Basis(Z,-t*.56))
	bead(at+X*(47*r),Vector3.ONE*25*r,BARK)
	for z:float in BOTH:bead(at+Vector3(56,5,z*24)*r,Vector3.ONE*6*r,SUN)
	lathe(at-X*42*r,at-X*75*r,11*r,0.,BARK,6)

func northstar():
	# Three tilted meridians frame a deep blue world. The outermost plane
	# is fixed to the shaft, leaving the two inner gimbals visually free.
	band(-375,32,516,NAVY,0,0,30,10)
	band(350,29,460,INDIGO,0,0,43,10)
	grip(NAVY,AZURE,GOLD,281,40.)
	for y in [-611.,-570.,-207.,188.,409.,511.,551.]:
		var r:=36. if absf(y)<400 else 44.
		band(y,r,17.,GOLD)
		band(y+15,r*.93,8.,SUN)
	helix(-537.,-239.,31.,1.3,5.,GOLD)
	helix(219.,491.,33.,1.3,5.,GOLD)
	band(-647.,26.,59.,GOLD,0,0,42.)
	jewel(Vector3(0,-686,0),Vector3(38,68,31),GLASS,4)
	# Meridian fork and a foot marking true south.
	for s in BOTH:
		foil([[0,434,14],[36,526,32],[83,586,31],[154,623,24],[211,718,0]],[GOLD,INDIGO,NAVY,SUN],23.,0.,Vector2(s,1.))
		foil([[21,484,0],[62,534,18],[131,560,11],[175,607,0]],[SILVER,AZURE,INDIGO,GLASS],12.,0.,Vector2(s,1.))
	var cp:=Vector3(0,817,0)
	ring(cp,239.,239.,39.,52.,GOLD,48)
	ring(cp,213.,213.,11.,39.,SUN,48)
	ring(cp,241.,241.,11.,58.,NAVY,48)
	ring(cp,192.,192.,13.,20.,AZURE,36,0.,Basis(Z,.38)*Basis(X,.42))
	ring(cp,172.,172.,18.,17.,SUN,36,0.,Basis(Z,.65)*Basis(X,-1.27))
	bead(cp,Vector3.ONE*112,AZURE,16,9)
	# Engraved model of coastlines in the globe's upper hemisphere.
	ring(cp,114.,114.,6.,8.,GOLD,36,0.,Basis(Z,.42)*Basis(X,-1.52))
	ring(cp,113.,113.,5.,8.,GLASS,36,0.,Basis(Z,.58)*Basis(Y,-1.17))
	for i in 24:
		var a:=TAU*i/24.
		var u:=Vector3(cos(a),sin(a),0)
		var tangent:=Vector3(-u.y,u.x,0)
		if i%6==0:
			var size:=94. if i==6 else (29. if i==18 else 58.)
			for z:float in BOTH:
				var p:=cp+Z*(z*29.)
				var left:=p+u*224.-tangent*34.
				var right:=p+u*224.+tangent*34.
				var peak:=p+u*(245.+size)
				var gem:=p+u*234.+Z*(16.*z)
				tri(left,gem,peak,SUN,Z*z)
				tri(right,gem,peak,GOLD,Z*z)
				tri(left,gem,right,GOLD,Z*z)
			socket(cp+u*235.,33.,GLASS,NAVY,4)
		else:
			for z:float in BOTH:
				var p:=cp+Z*(z*28.)
				rod(p+u*228.,p+u*254.,4.,SUN,5)
	for i in 3:
		var q:Vector3=[Vector3(137,109,57),Vector3(-135,-82,65),Vector3(-96,144,-19)][i]
		var col:Color=[GLASS,AMETHYST,IVORY][i]
		bead(cp+q,Vector3.ONE*(31.-i*4.),col,10,6)
		glint(cp+q+Vector3(-7,6,29.-i*4.),7,11)
	# Raised compass rose on either broad face.
	for z:float in BOTH:
		var p:=cp+Z*(z*117.)
		for i in 8:
			var a:=TAU*i/8.
			var u:=Vector3(cos(a),sin(a),0)
			var perp:=Z.cross(u)
			var q:=p+u*(133. if i%2==0 else 77.)
			var m:=p+Z*(14.*z)+u*30.
			var l:=p+u*16.-perp*25.
			var r:=p+u*16.+perp*25.
			tri(l,q,m,IVORY if i%2==0 else GOLD,Z*z)
			tri(r,q,m,GOLD if i%2==0 else BURN,Z*z)
		socket(p+Z*(z*16.),38.,GLASS,NAVY)
	socket(Vector3(0,541,0),49.,AMETHYST,GOLD,8)
	mark("Focus",cp)
