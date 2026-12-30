extends "res://room_3d/expeditions/keep/keepers/form.gd"
# Aster, a hatchling of the evening sky. Cut from Starfall's solids, with
# clock-hand wings, amber enamel tips and a broken sun at the tip of the tail.
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var CORE="181a45"
var PLUM="312f70"
var COBALT="364ea4"
var BLUE="4975cf"
var SKY="82c4f5"
var DUSK="173671"
var BRONZE="c67236"
var LIGHT="ffe28b"
var CREAM="ffe9c7"
const MILK="fff6de"
const INK="151530"
const BLUSH="f38166"
var glint=lit("ffcf5c",.697)
var starwhite=lit("fff6b5",1.137)
var lightblue=lit("6bfcff",.738)
var fire=lit("ffac4a",.983)
var wings=[]
var limbs=[]
var tail=[]
var eyelids=[]
var muzzle
var drake
const NAMES=["Aster","Rime","Volta"]
var element=0

func build_drake(stage,kind):
	element=kind
	# Same skeleton, individually cut horns, chest, wings and tail decorations.
	if kind==1:
		CORE="1b4c69"
		PLUM="287e99"
		COBALT="5dd2e1"
		BLUE="80e6f1"
		SKY="e2ffff"
		DUSK="4595c0"
		CREAM="e7fff7"
		BRONZE="4694c9"
		glint=lit("9efffc",.894)
		lightblue=lit("6ad7ff",.877)
		fire=lit("81efff",.846)
	elif kind==2:
		CORE="190e3a"
		PLUM="381451"
		COBALT="722487"
		BLUE="9c57be"
		SKY="ec99ff"
		DUSK="461983"
		CREAM="fce9dd"
		BRONZE="a166be"
		glint=lit("fff683",.86)
		lightblue=lit("ffc533",1.1)
		fire=lit("e3acff",.917)
	drake=build(stage,NAMES[kind])
func sculpt():
	root.position=Y*1.311
	# The short, low body is broader at the shoulders. The belly goes all the
	# way around the lower edge so the pale scales read during flight.
	var back=k.group(root,"Night sky")
	back.rotation.x=PI*.5
	loft(back,[[-1.113,.231,.201,.054],[-.819,.507,.462,.028],[-.363,.633,.565,.045],[.011,.642,.646,.02],[.483,.692,.712,-.048],[.86,.519,.578,-.129],[1.047,.253,.338,-.228]],COBALT,12)
	for j in 5:
		var q=orb(root,Vector3(0,-.417+.076*absf(j-2.),-.629+.37*j),Vector3(.443+.026*j,.202+.041*j,.413),CREAM if j%2 else "efc789",10)
		q.rotation.x=.034-.128*j
	for j in 5:
		var z=-.983+j*.35
		var h=.418+.206*sin(j*.667)
		strip(root,[[.0,h-.124,z,.147],[.0,h+.185,z-.089,.129],[.0,h+.416,z-.327,.0]],BLUE,.165,.031)
	var neck=part(root,"Neck",Vector3(0,.239,.626))
	loft(neck,[[-.545,.436,.416,-.121],[-.206,.603,.502],[.197,.546,.511,.084],[.544,.398,.422,.277],[.948,.373,.424,.42],[1.099,.295,.386,.469]],PLUM,12)
	for j in 4:
		var l=k.group(neck,"Apron",Vector3(.0,-.26+.247*j,.491+.127*j))
		var m=1.-.042*j
		face(l,Vector3.ZERO,[-.422,-.01,-.449,.287,.0,.334,.449,.287,.422,-.01,.0,-.23],CREAM if j%2 else IV,.196,.137).scale=Vector3(m,1.,1.)
	var gorget=k.group(neck,"Livery",Vector3(0,.317,.619))
	face(gorget,Vector3(0,0,.113),[-.626,.084,-.544,.236,.0,.047,.544,.236,.626,.084,0,-.366],GOLD,.122,.077)
	lozenge(gorget,Z*.265,.189,.263,CORE)
	lozenge(gorget,Z*.291,.128,.191,lightblue)
	star(gorget,Z*.358,.088,starwhite)
	for side in SIDES:
		wing(side)
		foot(side,true)
		foot(side,false)
	skull(neck)
	var parent=root
	for n in 9:
		var p=Vector3(0,-.077,-.904) if n==0 else -Z*.344
		var q=part(parent,"Train"+str(n),p)
		tail.append(q)
		var r=.313-.0271*n
		orb(q,Vector3.ZERO,Vector3(r,.943*r,r),COBALT if n%2 else DUSK,10)
		taper(q,Vector3.ZERO,-Z*.365,r,r-.027,COBALT if n%2 else BLUE,10)
		if n<7:
			strip(q,[[.0,r*.51,-.057,.11],[.0,r+.079,-.132,.066],[.0,r+.195,-.308,.0]],GOLD if n%2 else SKY,.106,.043)
		if n in [2,6,8]:drum(q,-Z*.196,r+.008,.072,GOLD)
		parent=q
	var end=part(parent,"Finial",Vector3(.0,.0,-.512))
	ring(end,Vector3.ZERO,.338,.049,GOLD,4.897,-.877)
	star(end,Vector3.ZERO,.217,glint)
	lozenge(end,Z*.059,.078,.116,starwhite)
func skull(neck):
	var head=part(neck,"Mask",Vector3(0,1.03,.55))
	# A friendly rounded bridge with high brows that pull down in flight.
	loft(head,[[-.445,.392,.394,.107],[-.313,.621,.587,.062],[-.064,.704,.69,.048],[.226,.694,.588],[.47,.541,.479,-.086],[.611,.294,.233,-.117],[.639,.063,.067,-.11]],BLUE,12)
	var chin=part(head,"Jaw",Vector3(.0,-.292,.283))
	orb(chin,Vector3(.0,-.076,.356),Vector3(.436,.165,.484),IV,12)
	orb(chin,Vector3(.0,.011,.382),Vector3(.377,.117,.397),"963553",12)
	orb(chin,Vector3(.0,.066,.474),Vector3(.317,.069,.249),BLUSH,10)
	loft(head,[[-.286,.345,.285,.757],[-.239,.496,.481,.669],[-.127,.503,.426,.672],[.019,.396,.369,.69],[.117,.242,.282,.58]],CREAM,12)
	for s in SIDES:
		var ear=part(head,"Ear"+str(s),Vector3(.544*s,.169,-.184))
		strip(ear,[[0.,.0,.0,.173],[.169*s,.108,-.12,.187],[.449*s,.288,-.369,.116],[.524*s,.386,-.461,.0]],DUSK,.11,.076)
		strip(ear,[[0.,.0,.061,.084],[.219*s,.149,-.089,.11],[.454*s,.282,-.342,.0]],SKY,.041,.043)
		# A curled hollow golden horn, like the end of an ornamental hour hand.
		var horn=part(head,"Antler"+str(s),Vector3(.373*s,.417,-.187))
		var path=[Vector3.ZERO,Vector3(s*.178,.136,-.273),Vector3(s*.341,.361,-.541),Vector3(s*.305,.627,-.742),Vector3(s*.203,.821,-.825)]
		if element==1:
			path=[Vector3.ZERO,Vector3(.217*s,.364,-.098),Vector3(.264*s,.572,-.153),Vector3(.349*s,.89,-.234),Vector3(.45*s,1.243,-.419)]
			for j in 3:
				var tip=Vector3((.673+.206*j)*s,.349+.177*j,-.246-j*.126)
				taper(horn,path[j],tip,.146-.019*j,.006,SKY,5)
			lozenge(head,Vector3(s*.154,.644,-.062),.117,.321,glint)
		elif element==2:
			path=[Vector3.ZERO,Vector3(.313*s,.072,-.27),Vector3(.761*s,.392,-.315),Vector3(.59*s,.599,-.276),Vector3(.918*s,.983,-.451)]
			pipes(horn,path,.036,glint)
			strip(head,[[.54*s,.09,-.148,.182],[.85*s,.016,-.272,.128],[1.16*s,.141,-.561,.0]],glint,.086,.067)
		for j in 4:taper(horn,path[j],path[j+1],[.218,.181,.123,.07][j],[.181,.123,.071,.003][j],[BRONZE,GOLD,LIGHT,glint][j],7)
		taper(horn,path[1]+Y*.011,path[1]+h3(s*.042,.068,-.073),.187,.173,CORE,8)
		taper(horn,path[1]+Y*.016,path[1]+h3(s*.011,.034,-.024),.193,.188,glint,8)
		strip(head,[[.594*s,-.21,.0,.134],[.835*s,-.216,-.166,.139],[1.119*s,-.124,-.42,.0]],SKY,.16,.09)
		strip(head,[[.449*s,-.303,.0,.128],[.673*s,-.41,-.174,.114],[.917*s,-.516,-.354,.0]],CREAM,.099,.097)
		strip(head,[[.561*s,-.079,.122,.089],[.872*s,.0,.054,.135],[1.09*s,.144,-.176,.0]],COBALT,.15,.079)
		var socket=k.group(head,"Eye socket",Vector3(.446*s,.054,.483))
		socket.rotation.y=.709*s
		var eye=k.group(socket,"Blink")
		eyelids.append(eye)
		orb(eye,Vector3.ZERO,Vector3(.197,.24,.109),INK,12)
		orb(eye,Vector3(-.019*s,-.028,.074),Vector3(.136,.184,.071),"248fae",12)
		orb(eye,Vector3(-.019*s,-.038,.087),Vector3(.121,.164,.074),lightblue,12)
		orb(eye,Vector3(-.038*s,-.013,.128),Vector3(.064,.136,.041),CORE,10)
		orb(eye,Vector3(.007*s,.046,.176),Vector3(.044,.056,.029),starwhite,9)
		orb(eye,Vector3(.064*s,-.098,.121),Vector3.ONE*.021,MILK,7)
		var brow=part(socket,"Brow"+str(s),Vector3(0,.18,.078))
		strip(brow,[[-.198*s,.031,.007,.023],[-.014*s,.01,.0,.081],[.167*s,.049,-.003,.076],[.354*s,.16,-.059,.0]],GOLD,.079,.045)
		for j in 2:
			lozenge(socket,Vector3((.139+.108*j)*s,-.17+.05*j,.049-j*.073),.045-j*.007,.066-j*.019,glint,.011)
		var nostril=orb(head,Vector3(.21*s,-.041,1.012),Vector3(.061,.042,.019),CORE,8)
		nostril.rotation=Vector3(-.329,s*.239,s*.19)
		taper(head,Vector3(s*.323,-.213,.921),Vector3(s*.314,-.389,.934),.051,.004,MILK,7)
		taper(chin,Vector3(s*.254,-.057,.683),Vector3(s*.234,.057,.656),.042,.001,MILK,7)
	# Crown and crescent lamp on the forehead.
	strip(head,[[0.,.31,.119,.126],[0.,.588,-.014,.222],[.0,.729,-.213,.146],[.0,.897,-.418,.0]],DUSK,.155,.121)
	var mark=k.group(head,"Star",Vector3(0,.314,.545))
	mark.rotation.x=-.497
	lozenge(mark,Vector3.ZERO,.192,.269,GOLD)
	lozenge(mark,Z*.051,.142,.213,CORE)
	star(mark,Z*.089,.139,glint)
	lozenge(mark,Z*.114,.053,.092,starwhite)
	muzzle=k.group(head,"Breath",Vector3(0,-.371,1.113))
func h3(x,y,z):return Vector3(x,y,z)


func wing(side):
	var arm=part(root,"Wing"+str(side),Vector3(.516*side,.341,.033))
	var hand=k.group(arm,"Wrist",Vector3(side*.894,1.174,-.452))
	wings.append([arm,hand])
	var s=side
	var carp=hand.position
	taper(arm,Vector3.ZERO,Vector3(.57*s,.616,-.306),.19,.127,PLUM)
	taper(arm,Vector3(.57*s,.616,-.306),carp,.142,.109,BLUE)
	var sail=face(arm,Z*-.382,[.0,.118,.092,-.467,.588,-.377,.813,.986,.552,.694],DUSK,.117,.0,s)
	sail.rotation.x=-.035
	pipes(arm,[Vector3(.022*s,.076,.054),Vector3(.514*s,.625,-.199),carp+Z*.086],.043,GOLD)
	var vane=[-.135,.02,.13,.182,.629,.545,1.407,.817,2.53,1.054,2.131,.632,1.927,.171,1.86,-.241,1.874,-.646,1.485,-.372,1.223,-.459,1.073,-.789,1.004,-1.161,.673,-.883,.418,-.818,.23,-1.053,-.064,-1.649,-.487,-1.879,-.346,-1.046,-.256,-.447]
	face(hand,Vector3.ZERO,vane,CORE,.104,.0,s)
	# Jewel-like wing sections and golden outer fingers.
	var panels=[
		[[.062,.006,.683,.421,1.524,.756,2.357,.973,1.922,.528,1.806,.207,1.767,.032,.84,.034],COBALT],
		[[.072,-.057,1.782,-.05,1.815,-.487,1.464,-.249,1.148,-.364,1.027,-.772,.421,-.373],DUSK],
		[[.004,-.086,.954,-.946,.608,-.737,.342,-.71,.117,-1.044,-.03,-.65],COBALT],
		[[-.107,-.153,.046,-1.216,-.152,-1.565,-.407,-1.744,-.273,-.877],DUSK]]
	for pan in panels:
		face(hand,Z*.028,pan[0],pan[1],.028,.026,s)
	var fans=[Vector3(2.607*s,1.124,.0),Vector3(1.969*s,-.098,.0),Vector3(1.039*s,-1.186,.0),Vector3(-.113*s,-1.704,-.007)]
	for j in fans.size():
		var e=fans[j]
		var m=e*.397+Y*(.158-.024*j)
		taper(hand,Z*.08,m+Z*.08,.091 if j<1 else .067,.066 if j<1 else .039,BLUE,7)
		taper(hand,m+Z*.08,e+Z*.08,.067 if j<1 else .036,.004,GOLD if j<1 else SKY,7)
		if j!=1:
			var tip=e.normalized()
			taper(hand,e-tip*.335+Z*.091,e+tip*.074+Z*.091,.091,.003,GOLD,6)
			taper(hand,e-tip*.227+Z*.091,e+Z*.091,.056,.001,glint,6)
	if element==1:
		for j in 4:
			var edge=fans[j]
			var c=(edge.normalized()*.256+edge)+Z*.13
			taper(hand,c-edge.normalized()*.63,c,.114,.0,glint,5)
			lozenge(hand,edge*.733+Z*.128,.105,.208,SKY)
		hand.scale.y=1.084
	if element==2:
		var bolt=[Vector3(.0,.0,.197),Vector3(s*.93,.42,.155),Vector3(.754*s,.114,.156),Vector3(s*1.894,.67,.146)]
		pipes(hand,bolt,.049,glint)
		for j in 2:
			var origin=fans[j+1]
			var spike=origin-Vector3(.014,.639,.0)
			taper(hand,origin,spike,.137,.0,glint,5)
		hand.scale.x=1.116
	orb(hand,Vector3.ZERO,Vector3.ONE*.205,GOLD,9)
	lozenge(hand,Z*.166,.161,.235,CORE)
	lozenge(hand,Z*.208,.098,.148,lightblue)
	strip(hand,[[.0,.053,.084,.109],[-.018*s,.258,.011,.116],[.164*s,.582,-.102,.0]],GOLD,.096,.037)
	# A small constellation on each wing, not a texture.
	var points=[Vector3(.342*s,-.163,.082),Vector3(.874*s,-.167,.082),Vector3(1.251*s,.204,.081),Vector3(1.678*s,.281,.076)]
	pipes(hand,points,.011,SKY,5)
	for j in 4:star(hand,points[j]+Z*.016,[.066,.104,.051,.097][j],starwhite)
	star(hand,Vector3(.177*s,-.676,.072),.077,glint)
	lozenge(hand,Vector3(1.378*s,.386,.086),.026,.056,glint)
func foot(s,front):
	var l=k.group(base,"Foot",Vector3(s*(.534 if front else .481),.31,.858 if front else -.858))
	var leg=k.group(base,"Leg")
	var squash=.937 if front else 1.114
	limbs.append([s,front,l,leg,Vector3(l.position.x,1.39,l.position.z),l.position])
	var dir=1. if front else -1.
	orb(leg,Y*.741,Vector3(.284*squash,.496,.33*squash),BLUE if front else COBALT,10)
	taper(leg,Y*.776,Y*.249,.212,.206,CORE)
	drum(leg,Y*.327,.236,.077,GOLD,Y,9)
	drum(leg,Y*.491,.221,.034,SKY,Y,9)
	lozenge(leg,Y*.681+Z*.287,.127,.206,DUSK)
	lozenge(leg,Y*.681+Z*.331,.061,.138,GOLD)
	orb(l,-Y*.082+Z*.041,Vector3(.266,.218,.364),DUSK,10)
	for j in 3:
		var start=Vector3((j-1)*.142,-.132,.251)
		orb(l,start,Vector3(.116,.125,.131),COBALT,8)
		taper(l,start+Z*.041,start+Vector3((j-1)*.061,-.103,.283-.042*absf(j-1)),.091,.003,IV,6)
func step(t,power,soar,charge,lean):
	var phase=t*5.693
	var up=sin(phase)
	var breath=sin(2.21*t)
	var shrink=charge*.145+power*.082
	at("chest",Vector3(0,.043*breath-shrink+.111*soar*up,.16*power-.122*charge),Vector3(.134*power-.114*charge+.084*soar*up,lean*.104,.032*sin(t*3.5)))
	at("Neck",Vector3(0,.033*breath-.04*power,.042*power),Vector3(.205*power-.239*charge+.036*breath,.234*lean+.057*sin(t*2.613),0))
	turn("Mask",Vector3(.226*power-.109*charge-.028*breath+.036*sin(3.7*t),.144*lean-.09*cos(t*2.927),-.075+.082*sin(1.632*t)+.067*charge))
	turn("Jaw",Vector3(.086+.61*power+.214*charge+.034*sin(t*6.93),0,0))
	for j in 2:
		var s=SIDES[j]
		var wave=.214+.58*soar
		var leading=.182*charge-.219*power+sin(phase)*wave
		var trailing=-.118-.156*power+.19*charge+sin(phase-.813)*wave*.53
		wings[j][0].rotation=Vector3(.081-.272*soar+.12*sin(phase+.271),s*(.116+.324*charge+.086*cos(phase)),leading*s)
		wings[j][1].rotation=Vector3(.134+.119*sin(phase-.5),s*(.419+.219*charge+.186*cos(phase-.441)),s*trailing)
		eyelids[j].scale.y=lerpf(.063,1.,smoothstep(.036,.129,absf(sin(1.412*t+.387))))
		turn("Ear"+str(s),Vector3(.148*breath-.448*power,.066+.16*up,.165*s*charge))
		turn("Brow"+str(s),Vector3(.0,.0,s*(.249*power+.146*charge+.063*breath)))
	for n in tail.size():
		var v=sin(3.141*t-n*.493)
		tail[n].rotation=Vector3((-.221 if n==0 else .102)+.082*cos(2.942*t-.627*n),-.191+.113*v,.029*v)
	turn("Finial",Vector3(.0,.045,.709*t))
	for item in limbs:
		var foot=item[2]
		var limb=item[3]
		var upper=root.transform*Vector3(item[4].x,.057,item[4].z*.765)
		var paw=item[5]+Y*(.526+.116*cos(phase+item[0]))*soar-Z*soar*(.178 if item[1] else .56)
		foot.position=paw
		foot.rotation.x=.73*soar
		limb.position=paw
		limb.quaternion=Quaternion(Y,(upper-paw).normalized())
		limb.scale=Vector3(1.,(upper-paw).length()/1.031,1.)
