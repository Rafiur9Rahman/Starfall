extends "res://room_3d/local_craft.gd"
## Bell Landing winds around the roots, across from the seed nursery.
## The planks are flush. Their inner rail is part of the tree's existing
## circular plinth. A cart can pass along either axis of the square.
const JADE := Color("155045")
const DEW := Color("72bc56")
const CANOPY := Color("358d5b")
const CAP := Color("ca4432")
const HAZEL := Color("945235")
const POT := Color("c85a38")
const TUB := Vector3(1.88,.84,1.07)
const ROOT := Vector3(0,0,.863)
const KERB := 3.6
const DECK := 4.96
const CURVE := 2.38
const PLANKS := 27
var chimes:Array[Node3D] = []

func _style() -> void:
	plaster = Color("f0c38c") if kitchen else Color("ad6744")
	walls = Color("467d62") if kitchen else Color("705345")
	stone = JADE
	rug = JADE if kitchen else Color("2b5739")
	braid = Color("f3ac4a") if kitchen else Color("a1bb68")
	apron = DEW
	fire_sign = "THYME & CAPS"

func roof(front,root:Node3D) -> void:
	if kitchen:
		# Tiers of overlapping red shingles form one giant mushroom cap.
		var cap := k.group(root,"Red cap",center)
		cap.scale.z = (site.depth+1.37)/(span+1.37)
		for i in 6:
			var y := i*.387
			var r := 4.13-.283*i-.053*i*i
			var next := 4.03-.283*(i+1)-.053*(i+1)*(i+1)
			k.cyl(cap,Vector3.UP*(y+.183),r,next,.405,[CAP,RED,Color("d64e27")][i%3],16)
			k.cyl(cap,Vector3.UP*(y+.032),r+.018,r,.078,HONEY if i==0 else HAZEL,16)
		for i in 12:
			var a := TAU*i/12.
			var p := Vector3(0,.802+(i%2)*.769,3.31-(i%2)*1.182).rotated(Vector3.UP,a)
			k.ball(cap,p,Vector3(.234,.106,.267),PAPER,8)
		var vent := Vector3(0,2.25,0)
		k.cyl(cap,vent,.713,.617,1.473,HAZEL,8)
		k.cyl(cap,vent+Vector3.UP*.647,.796,.822,.28,HONEY,8)
		k.cyl(cap,vent+Vector3.UP*.836,.594,.61,.188,PINE,8)
	else:
		var spine := k.group(root,"Cedar beams",center)
		spine.rotation.y = PI*.5
		front._gable(spine,Vector2(site.depth,span),2.52,JADE)
		for end:float in [-1.,1.]:
			var bay := k.group(root,"Nursery gable",Vector3(x+end*2.149,site.height,-1.357))
			front._gable(bay,Vector2(4.21,3.217),2.21,CANOPY)
			bay.position.z += 2.083
			front._window(bay,Vector3.UP*.766,.92,1.14)
		var cote := k.group(root,"Town bells",center+Vector3.UP*2.176)
		for dx:float in [-.88,.88]:
			for dz:float in [-.822,.822]:
				poles(cote,Vector3(dx,-.87,dz),3.297,PINE,.214)
		k.box(cote,Vector3.UP*.227,Vector3(2.35,.217,2.247),HAZEL)
		k.cyl(cote,Vector3.UP*2.867,1.991,.594,1.24,JADE,8)
		k.cyl(cote,Vector3.UP*3.777,.812,.041,1.32,CANOPY,8)
		k.ball(cote,Vector3.UP*4.384,Vector3.ONE*.199,GOLD,9)
		_bell(cote,Vector3.UP*2.296,1.291)

func facade(front,root:Node3D) -> void:
	if kitchen:
		food_sign(root,4.144,rug)
		_cap(root,Vector3(2.201,3.801,.333),1.28)
		for side:float in [-1.,1.]:
			var at := Vector3(side*2.,2.042,.095)
			front._window(root,at,1.037,1.603)
			arch(root,at+Vector3.UP*.754,.622,GRAIN,.162,.367)
			k.box(root,at+Vector3(0,-.836,.164),Vector3(1.47,.181,.428),HAZEL)
			for j in 3:
				_cap(root,at+Vector3((j-1)*.326,-.76,.236),.624 if j==1 else .436)
	else:
		guild_sign(root,4.534,rug,.747)
		for d:float in [-1.,1.]:
			var edge:float = (site.right if d>0 else site.left)*d
			var p := Vector3((edge+1.448*d)*.5,1.977,.106)
			front._window(root,p,absf(edge)-2.015,2.1)
			poles(root,Vector3(edge*.931,0,.087),site.height,HAZEL,.349)
			arch(root,p+Vector3.UP*.051,1.064,PINE,.243,.272)
			_bell(root,p+Vector3(0,.96,.284),.974)
			for i in [-1,1]:
				k.rod(root,Vector3(edge*.952,4.731,.115),Vector3(edge*.93+i*.877,5.865,.115),.1,HAZEL,6)

func survey(base:Vector3,basis:Basis) -> void:
	if kitchen:
		var mark:Vector2 = Sites.K.MOSS+Sites.K.LANDMARK
		for i in 6:
			var way := Vector2.DOWN.rotated((i-2.5)*CURVE/6.)
			Sites.K.pave(mark+way*DECK,way,Vector2(1.433,1.52))
	else:
		for end:float in [-1.,1.]:
			solid(base,basis,ROOT+Vector3.RIGHT*end*2.682,TUB)

func court(root:Node3D) -> void:
	if kitchen:
		var to_tree:Vector2 = Sites.K.LANDMARK-site.at
		var tree := k.group(root,"Timber landing",Vector3(to_tree.x,0,to_tree.y))
		for i in PLANKS:
			var a := (i-(PLANKS-1)*.5)*CURVE/PLANKS
			var plank := k.group(tree,"Curve")
			plank.rotation.y = a
			for j in 3:
				var r := DECK+(j-1)*.822
				k.box(plank,Vector3(0,.013,r),Vector3(r*.088,.067,.824),[HAZEL,GRAIN,TWINE][(i+j)%3])
			if i%4==1:
				var p := Vector3(0,0,KERB-.063)
				poles(plank,p,1.14,PINE,.149)
				_cap(plank,p+Vector3.UP*1.147,.729)
			for y in [.46,.954]:
				k.box(plank,Vector3(0,y,KERB-.06),Vector3(.333,.107,.112),HAZEL)
		var near := Vector3(-site.left,4.793,.122)
		pennants(root,near,tree.position+Vector3(2.884,5.932,2.803),.46,[GOLD,CAP,DEW],4)
	else:
		for side:float in [-1.,1.]:
			var tub := k.group(root,"Young stock",ROOT+Vector3.RIGHT*side*2.682)
			k.box(tub,Vector3.UP*.411,TUB,HAZEL,.073)
			k.box(tub,Vector3.UP*.839,Vector3(1.79,.11,.984),DARK)
			for h in [.19,.679]:
				k.box(tub,Vector3.UP*h,Vector3(1.93,.088,1.117),GOLD)
			for i in 3:
				_tree(tub,Vector3((i-1)*.611,.881,.088*sin(i)),1.061 if i!=1 else 1.536)
			board(tub,Vector3(0,.46,.553),"NURSERY" if side<0 else "BELL WOOD",1.57,.414,rug)

func _bell(parent:Node3D,p:Vector3,m:float,active:=false) -> void:
	var b := k.group(parent,"Bell",p)
	b.scale = Vector3.ONE*m
	if active:
		b.set_meta(&"animated",true)
		chimes.append(b)
	k.rod(b,Vector3.ZERO,Vector3.DOWN*.299,.026,HAZEL,6)
	k.ball(b,Vector3.DOWN*.537,Vector3(.359,.358,.359),GOLD,9)
	k.cyl(b,Vector3.DOWN*.673,.434,.317,.46,GOLD,9)
	k.cyl(b,Vector3.DOWN*.916,.499,.454,.127,HONEY,9)
	k.ball(b,Vector3.DOWN*.991,Vector3.ONE*.129,BRONZE,8)
	if active:
		k.batch_town(b)

func _tree(parent:Node3D,p:Vector3,m:float) -> void:
	k.rod(parent,p,p+Vector3.UP*m*.92,.046*m,HAZEL,6)
	for i in 5:
		var v := Vector3(.167 if i<4 else 0.,.517+i*.121,0).rotated(Vector3.UP,i*2.47)
		k.ball(parent,p+v*m,Vector3(.233,.282,.211)*m,[JADE,GREEN,CANOPY,DEW][mini(3,i)],8)

func _cap(parent:Node3D,p:Vector3,m:float) -> void:
	k.cyl(parent,p+Vector3.UP*.172*m,.13*m,.089*m,.36*m,BLEACHED,8)
	k.ball(parent,p+Vector3.UP*.414*m,Vector3(.326,.21,.326)*m,CAP,9)
	for a in [0.,2.09,4.19]:
		k.ball(parent,p+Vector3(.18,.587,0).rotated(Vector3.UP,a)*m,Vector3(.065,.034,.065)*m,PAPER,7)

func counter(root:Node3D,edge:float,height:float) -> void:
	# Forked saplings support the menu. Nursery bells hang clear of
	# the name and swing with the ones over the seed ledger.
	for s:float in [-1.,1.]:
		var base := Vector3(edge*s,Sites.BAR.y,.059)
		var joint := Vector3(edge*s-.104*s,height-.548,-.018)
		var fork := joint+Vector3(.375*s,.757,-.009)
		var bough := joint+Vector3(-.736*s,.964,-.205)
		k.rod(root,base,joint,.132,HAZEL,7)
		k.rod(root,joint,bough,.108,HAZEL,7)
		k.rod(root,joint,fork,.079,HAZEL,7)
		k.cyl(root,base+Vector3.UP*.132,.143,.218,.267,POT,8)
		for i in 6:
			var p := fork.lerp(bough,i*.248)+Vector3(0,.206+.146*sin(i),.175)
			k.ball(root,p,Vector3(.353,.204,.276),[DEW,JADE,CANOPY][i%3],8)
		if kitchen:
			_cap(root,bough+Vector3(0,.298,.226),.793)
		else:
			_bell(root,fork+Vector3(.155*s,.143,.077),.541,true)

func rear(parent:Node3D) -> void:
	var rail := Vector3(0,3.233,.326)
	k.rod(parent,rail+Vector3.LEFT*2.213,rail+Vector3.RIGHT*2.213,.072,HAZEL,6)
	if kitchen:
		for i in [-2,-1,1,2]:
			var base:Vector3 = rail+Vector3.RIGHT*i*.937
			k.rod(parent,base,base+Vector3.DOWN*.717,.017,TWINE,5)
			for j in 3:
				_cap(parent,base+Vector3.DOWN*(.263*j+.256),.52)
	else:
		for i in 5:
			_bell(parent,rail+Vector3.RIGHT*(i-2)*.85,.714+.135*(i%3),true)

func return_wall(parent:Node3D,width:float,rear:bool) -> void:
	var hook := Vector3(0,4.03,.213)
	for d:float in [-1.,1.]:
		var root := Vector3(d*(width*.5-.453),1.13,.188)
		var fork := root+Vector3(-d*.22,2.216,0)
		k.rod(parent,root,fork,.121,HAZEL,7)
		k.rod(parent,fork,hook,.095,HAZEL,7)
		for i in 5:
			var at := fork.lerp(hook,i*.162)
			k.ball(parent,at+Vector3.UP*sin(i*2.)*.116,Vector3(.331,.223,.187),JADE if i%2 else CANOPY,7)
	if rear:
		_bell(parent,hook,1.598)
	else:
		k.box(parent,Vector3(0,1.898,.144),Vector3(1.516,.174,.5),HAZEL)
		if kitchen:
			_cap(parent,Vector3(0,1.984,.226),1.751)
		else:
			_tree(parent,Vector3(0,1.984,.266),1.359)

func wall(parent:Node3D,side:float) -> void:
	if side<0 and kitchen:
		var rail := Vector3(0,3.787,.267)
		k.rod(parent,rail+Vector3.LEFT*1.217,rail+Vector3.RIGHT*1.217,.072,HAZEL,6)
		for i in range(-1,2):
			_bell(parent,rail+Vector3.RIGHT*i*.778,1.1 if i==0 else .612,true)
		board(parent,Vector3(0,2.094,.216),"BELL LANDING",2.453,.523,rug)
		return
	for j in 2:
		var at := Vector3(0,1.19+j*1.476,.245)
		k.box(parent,at,Vector3(2.417,.123,.492),HAZEL)
		for i in range(-1,2):
			var p := at+Vector3(.767*i,.261,.048)
			k.cyl(parent,p,.215,.313,.411,POT,8)
			k.cyl(parent,p+Vector3.UP*.17,.33,.333,.11,GOLD,8)
			if kitchen and i:
				_cap(parent,p+Vector3.UP*.147,.867+.311*j)
			else:
				_tree(parent,p+Vector3.UP*.176,.734+.158*float(i))

func chart(top:Node3D) -> void:
	# Follow a line of gold bells through the trees on the relief map.
	k.box(top,Vector3.UP*.041,Vector3(1.641,.078,3.537),DEW,.024)
	var last := Vector3(0,.082,1.546)
	for i in 6:
		var at := Vector3(sin(i*2.86)*.372,.082,1.533-i*.592)
		if i:
			k.rod(top,last,at,.083,BUTTER,7)
		k.cyl(top,at+Vector3.UP*.048,.089,.072,.098,GOLD,8)
		for s:float in [-1.,1.]:
			_tree(top,Vector3(s*.574,.079,at.z+.087*s),.434+sin(i*2.)*.176)
		last = at
	board(top,Vector3(0,-.31,1.968),"BELLWOOD",1.756,.416)

func crew(top:Node3D) -> void:
	k.box(top,Vector3.UP*.108,Vector3(1.579,.234,1.429),POT,.05)
	for i in 6:
		_tree(top,Vector3((i%3-1)*.439,.23,(floorf(i/3.)-.5)*.71),.59+.206*(i%3))

func field_book(top:Node3D) -> void:
	book(top,Vector3.BACK*.147,JADE,1.,.114)
	for i in 3:
		var seed := Vector3(-.509+.457*i,.029,-.566)
		k.box(top,seed,Vector3(.395,.042,.301),PAPER,.02)
		k.rod(top,seed+Vector3.UP*.034,seed+Vector3(.082,.149,0),.035,GRAIN,6)
		k.ball(top,seed+Vector3(.107,.181,.02),Vector3(.111,.076,.07),JADE,7)

func stores(root:Node3D) -> void:
	for side:float in [-1.,1.]:
		var p := Vector3(side*1.662,0,0)
		k.rod(root,p,p+Vector3(-.385*side,2.931,0),.161,HAZEL,7)
		k.rod(root,p+Vector3.UP*1.272,p+Vector3(-side*.693,1.875,0),.083,HAZEL)
	for index in 3:
		var level := .259+index*.863
		shelf(root,level,HAZEL,3.702-.156*index)
		for i in range(-1,2):
			var base := Vector3(i*.915,level,0)
			k.cyl(root,base+Vector3.UP*.144,.255,.364,.299,POT,9)
			k.cyl(root,base+Vector3.UP*.31,.371,.371,.079,DEW,9)
			if index==1:
				for j in range(-1,2):
					k.ball(root,base+Vector3(.172*j,.464,0),Vector3(.096,.24,.079),[JADE,CANOPY,GREEN][j+1],7).rotation.z = -j*.684
			else:
				_cap(root,base+Vector3.UP*.352,.61)
	shelf(root,RACK_TOP,JADE,3.29)

func rack(root:Node3D,p:Vector3) -> void:
	for i in range(-2,3):
		_cap(root,p+Vector3.RIGHT*i*.622,1.217 if i%2 else .763)

func flooring(inn,root:Node3D,mat:ShaderMaterial) -> void:
	mat.set_shader_parameter("oak",Color("9b6546"))
	mat.set_shader_parameter("course",.447)
	mat.set_shader_parameter("length_m",3.31)
	if kitchen:
		inn._rug(root,Vector3.BACK*.689,Vector2(4.1,5.764),rug)
		for z in [-3.209,4.622]:
			inn._rug(root,Vector3.BACK*z,Vector2(2.971,1.748),braid)
	else:
		inn._rug(root,Vector3.BACK*1.745,Vector2(2.75,10.071),rug)

func advance(seconds:float) -> void:
	for i in chimes.size():
		chimes[i].rotation.z = sin(seconds*1.68+i)*.157*sin(seconds*.54+i*2.)
