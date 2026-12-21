extends RefCounted
## Articulated, metre-scale models. Bake the paint on each moving piece once.
## The herd shares these meshes. Every animal has its own joints and timing.
const Kit := preload("res://room_3d/kit.gd")
const Sites := preload("res://room_3d/wild_sites.gd")
const INK := Color("251d38")
const WOOL := Color("fff0c7")
const PALE := Color("fbd794")
const MINT := Color("96ffe2")
const SEA := Color("236271")
const TEAL := Color("3fa593")
const SKY := Color("65d9b8")
const TWIG := Color("bd6831")
const HONEY := Color("ffbf48")
const CHEEK := Color("f88f69")
const LEAF := Color("80b956")
const MOSS := Color("477847")
const SKIN := Color("a8d465")
const SCARLET := Color("bc382b")
const ORANGE := Color("fa7c32")
const TRIM := Color("dc9756")
const LEATHER := Color("67353a")
const BOOT := Color("402538")
const IRON := Color("798195")
const BLADE := Color("c9d6e0")
const HIPS := [.74,.53]
var k:Kit

func prototype(parent:Node3D,kit:Kit,site:int) -> Node3D:
	k = kit
	var root := k.group(parent,Sites.SPECIES[site])
	var hips := k.group(root,"Hip",Vector3.UP*HIPS[site])
	var torso := k.group(hips,"Torso")
	var head := k.group(torso,"Head")
	var tail := k.group(torso,"Tail")
	if site==Sites.GLADE:
		_bellhorn(torso,head,tail)
	else:
		_goblin(torso,head,tail)
	return root

func _trim(parent:Node3D,p:Vector3,r:float,h:float,colour:Color) -> MeshInstance3D:
	return k.cyl(parent,p,r,r,h,colour,10)

func _tip(parent:Node3D,base:Vector3,end:Vector3,r:float,colour:Color) -> void:
	var thorn := k.cyl(parent,(base+end)*.5,r,.003,base.distance_to(end),colour,7)
	thorn.basis = Basis(Quaternion(Vector3.UP,base.direction_to(end)))

static func bloom(kit:Kit,parent:Node3D,p:Vector3,r:float) -> void:
	var paint := kit.lantern(MINT,.93)
	for i in 5:
		var outward := Vector2.UP.rotated(TAU*i/5.)
		var petal := p+Vector3(outward.x,.15,outward.y)*r*.49
		kit.ball(parent,petal,Vector3(.38,.23,.56)*r,paint,7).rotation.y = atan2(outward.x,outward.y)
	kit.ball(parent,p+Vector3.UP*r*.25,Vector3.ONE*r*.36,kit.lantern(HONEY,1.6),8)

func _bellhorn(body:Node3D,head:Node3D,tail:Node3D) -> void:
	# A montane ram with a layered fleece, leafy ears, a brass throat bell
	# and branched antlers. Gold lines make the face clear at camera distance.
	k.ball(body,Vector3.ZERO,Vector3(.406,.412,.598),SEA,12)
	k.ball(body,Vector3(0,.082,-.04),Vector3(.42,.395,.575),TEAL,12)
	for i in 9:
		var angle := i*TAU/9.
		var p := Vector3(.277*cos(angle),.16+.047*sin(angle*3.),.375*sin(angle))
		k.ball(body,p,Vector3(.193,.205,.221),SKY if i%2 else TEAL,8)
		k.ball(body,p+Vector3(0,.11,-.04),Vector3(.154,.154,.177),MINT,8)
	k.ball(body,Vector3(0,.174,.358),Vector3(.397,.364,.354),WOOL,10)
	for s:float in [-1.,1.]:
		k.ball(body,Vector3(.29*s,.032,.348),Vector3(.146,.223,.18),PALE,9)
		for i in 3:
			var mark := k.star(body,Vector3(.421*s,.024,-.19+i*.156),.06 if i==1 else .035,WOOL)
			mark.rotation.y = s*PI*.5
	k.ball(body,Vector3(0,.024,.542),Vector3(.264,.136,.175),SEA,10)
	k.cyl(body,Vector3(0,-.054,.629),.102,.05,.114,HONEY,10)
	_trim(body,Vector3(0,-.106,.629),.105,.025,TWIG)
	k.ball(body,Vector3(0,-.135,.63),Vector3.ONE*.042,HONEY,7)
	k.batch_town(body)
	tail.position = Vector3(0,.15,-.48)
	k.ball(tail,Vector3(0,.06,-.12),Vector3(.15,.14,.25),WOOL,9).rotation.x = .54
	k.ball(tail,Vector3(0,.19,-.27),Vector3(.089,.1,.105),SKY,8)
	k.batch_town(tail)
	head.position = Vector3(0,.40,.415)
	k.ball(head,Vector3(0,.041,.118),Vector3(.367,.34,.32),WOOL,12)
	k.ball(head,Vector3(0,.01,.233),Vector3(.312,.248,.23),SEA,11)
	k.ball(head,Vector3(0,-.094,.394),Vector3(.188,.14,.153),PALE,10)
	k.ball(head,Vector3(0,-.047,.526),Vector3(.074,.053,.037),INK,9)
	for s:float in [-1.,1.]:
		var ear := Vector3(.39*s,.129,.029)
		k.ball(head,ear,Vector3(.243,.107,.099),SEA,9).rotation.z=s*.34
		k.ball(head,ear+Vector3(.022*s,0,.051),Vector3(.175,.075,.064),SKY,8).rotation.z=s*.34
		var eye := Vector3(.173*s,.043,.414)
		k.ball(head,eye,Vector3(.073,.10,.047),INK,9)
		k.ball(head,eye+Vector3(.016*s,.025,.044),Vector3.ONE*.024,WOOL,7)
		k.ball(head,eye+Vector3(.052*s,-.095,-.024),Vector3(.046,.022,.029),CHEEK,8)
		k.ball(head,Vector3(.182*s,.242,.228),Vector3(.154,.138,.125),WOOL,8)
		_antler(head,s)
	k.ball(head,Vector3(0,.242,.274),Vector3(.135,.141,.14),WOOL,8)
	k.star(head,Vector3(0,.186,.406),.099,k.lantern(HONEY,.75))
	k.batch_town(head)
	for i in 4:
		var s := -1. if i%2==0 else 1.
		var end := -1. if i<2 else 1.
		var limb := k.group(body,"Limb"+str(i),Vector3(.212*s,0,.319*end))
		k.ball(limb,Vector3(0,-.15,0),Vector3(.14,.252,.142),SEA,9)
		k.ball(limb,Vector3(0,-.078,0),Vector3(.174,.202,.174),TEAL,8)
		k.batch_town(limb)
		var shin := k.group(limb,"Tip",Vector3(0,-.31,0))
		k.cyl(shin,Vector3.DOWN*.174,.062,.093,.328,WOOL,8)
		_trim(shin,Vector3.DOWN*.245,.086,.054,HONEY)
		k.cyl(shin,Vector3.DOWN*.339,.099,.077,.174,INK,8)
		k.ball(shin,Vector3(0,-.377,.035),Vector3(.094,.051,.113),BOOT,8)
		k.batch_town(shin)

func _antler(head:Node3D,s:float) -> void:
	var base := Vector3(.218*s,.207,.035)
	var elbow := base+Vector3(.14*s,.242,-.084)
	var end := elbow+Vector3(.059*s,.225,.064)
	var tine := elbow+Vector3(.165*s,.13,-.048)
	k.rod(head,base,elbow,.055,TWIG)
	k.rod(head,elbow,end,.039,HONEY)
	k.rod(head,elbow,tine,.034,HONEY)
	k.ball(head,elbow,Vector3.ONE*.058,HONEY,8)
	k.ball(head,tine,Vector3(.036,.089,.052),TEAL,8).rotation.z=-s*.74
	k.ball(head,end-Vector3(.095*s,.088,0),Vector3(.104,.043,.047),SKY,8).rotation.z=-s*.49
	bloom(k,head,end,.117)

func _goblin(body:Node3D,head:Node3D,tail:Node3D) -> void:
	k.ball(body,Vector3(0,.08,0),Vector3(.268,.243,.201),INK,10)
	k.cyl(body,Vector3(0,.237,0),.218,.309,.4,LEATHER,9)
	k.ball(body,Vector3(0,.39,-.032),Vector3(.318,.203,.249),LEATHER,10)
	k.rod(body,Vector3(-.19,.49,.173),Vector3(.17,.108,.16),.052,TRIM)
	_trim(body,Vector3.UP*.102,.258,.119,BOOT).scale.z = .88
	k.box(body,Vector3(0,.114,.221),Vector3(.15,.096,.034),HONEY,.015)
	k.box(body,Vector3(0,.114,.241),Vector3(.086,.046,.016),INK)
	k.ball(body,Vector3(.19,.058,-.129),Vector3(.161,.153,.103),TRIM,9)
	k.ball(body,Vector3(0,.429,.008),Vector3(.358,.148,.292),SCARLET,10)
	k.ball(body,Vector3(0,.464,.02),Vector3(.354,.084,.292),ORANGE,10)
	k.star(body,Vector3(.082,.381,.301),.113,HONEY,8)
	k.ball(body,Vector3(.082,.381,.323),Vector3.ONE*.05,SCARLET,8)
	k.batch_town(body)
	tail.position = Vector3(0,.448,-.21)
	k.box(tail,Vector3(.035,-.092,-.128),Vector3(.18,.049,.357),SCARLET).rotation.x=-.57
	k.box(tail,Vector3(.066,-.174,-.251),Vector3(.181,.061,.041),ORANGE).rotation.x=-.57
	k.batch_town(tail)
	head.position = Vector3(0,.56,.103)
	k.ball(head,Vector3(0,.204,.052),Vector3(.368,.324,.316),LEAF,12)
	k.ball(head,Vector3(0,.112,.182),Vector3(.317,.212,.229),SKIN,11)
	k.ball(head,Vector3(0,.057,.285),Vector3(.244,.098,.153),LEAF,10)
	k.ball(head,Vector3(0,.09,.414),Vector3(.181,.029,.03),INK,9)
	k.ball(head,Vector3(0,.179,.393),Vector3(.092,.08,.111),MOSS,8)
	for s:float in [-1.,1.]:
		var p := Vector3(.27*s,.192,.002)
		_tip(head,p,p+Vector3(.419*s,.22,-.098),.166,LEAF)
		_tip(head,p+Vector3(.062*s,.027,.049),p+Vector3(.32*s,.171,-.018),.086,MOSS)
		var eye := Vector3(.151*s,.222,.355)
		k.ball(head,eye,Vector3(.115,.078,.046),INK,10).rotation.z=s*.34
		k.ball(head,eye+Vector3(0,-.012,.02),Vector3(.087,.049,.038),k.lantern(HONEY,.66),9).rotation.z=s*.34
		k.ball(head,eye+Vector3(-.014*s,-.007,.056),Vector3(.018,.04,.011),INK,7)
		k.rod(head,eye+Vector3(-.102*s,.019,.047),eye+Vector3(.125*s,.113,-.021),.039,MOSS,7)
		_tip(head,Vector3(.158*s,.05,.42),Vector3(.18*s,.165,.451),.039,WOOL)
	k.ball(head,Vector3(0,.409,.022),Vector3(.391,.16,.35),SCARLET,11)
	k.ball(head,Vector3(0,.38,.048),Vector3(.397,.091,.351),ORANGE,11)
	k.ball(head,Vector3(0,.455,-.11),Vector3(.35,.184,.324),LEATHER,10)
	k.ball(head,Vector3(-.389,.155,.05),Vector3(.044,.071,.045),HONEY,8)
	k.star(head,Vector3(0,.398,.395),.078,HONEY,8)
	k.batch_town(head)
	for i in 4:
		var s := -1. if i%2==0 else 1.
		var p := Vector3(s*.146,0,0) if i<2 else Vector3(s*.292,.362,0)
		var limb := k.group(body,"Limb"+str(i),p)
		if i<2:
			k.ball(limb,Vector3.DOWN*.117,Vector3(.117,.193,.143),INK,9)
		else:
			k.ball(limb,Vector3.DOWN*.131,Vector3(.105,.175,.12),LEAF,8)
			k.cyl(limb,Vector3.DOWN*.021,.16,.082,.19,IRON if i==2 else LEATHER,8)
			_trim(limb,Vector3.DOWN*.108,.161,.034,TRIM)
		k.batch_town(limb)
		var tip := k.group(limb,"Tip",Vector3.DOWN*.247)
		if i<2:
			k.cyl(tip,Vector3.DOWN*.122,.083,.115,.238,BOOT,9)
			_trim(tip,Vector3.DOWN*.059,.127,.052,TRIM)
			k.ball(tip,Vector3(0,-.213,.061),Vector3(.116,.072,.18),LEATHER,10)
		else:
			k.cyl(tip,Vector3.DOWN*.106,.079,.106,.213,LEATHER,8)
			_trim(tip,Vector3.DOWN*.179,.096,.05,IRON)
			k.ball(tip,Vector3.DOWN*.246,Vector3(.115,.132,.115),LEAF,8)
			if i==2:
				_club(tip)
		k.batch_town(tip)

func _club(hand:Node3D) -> void:
	var grip := Vector3.DOWN*.241
	var along := Vector3(.0,.29,.957)
	k.rod(hand,grip-along*.175,grip+along*.663,.046,TRIM)
	k.rod(hand,grip+along*.356,grip+along*.74,.12,LEATHER,8)
	for h in [.414,.682]:
		k.rod(hand,grip+along*(h-.04),grip+along*(h+.04),.139,IRON,8)
	for i in 5:
		var radial := Vector3.RIGHT.rotated(along,i*TAU/5.)
		_tip(hand,grip+along*.54+radial*.11,grip+along*.54+radial*.22,.05,BLADE)
