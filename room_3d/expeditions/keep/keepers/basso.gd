extends "res://room_3d/expeditions/keep/keepers/form.gd"
# Basso. The tube worm colony on his back plays the chord that he inhales.
const ASH="252437"
const STONE="414058"
const PEBBLE="544b5c"
const TAR="151528"
const COAL="281c2e"
const CHAR="492234"
const GUM="631c2b"
const RED="a43432"
const FLANK="a75132"
const BRONZE="a75036"
const LIP="c55e32"
const CORN="efa54e"
var hot=lit("ff701c",.48)
var lava=lit("ff3a14",.36)
var steam=lit("ffd356",.71)
var glare=lit("fff1a6",.84)

func sculpt():
	root.position=Vector3(0,1.056,-.11)
	orb(root,Vector3(0,-.131,-.28),Vector3(1.35,.872,1.211),ASH,12)
	orb(root,Vector3(0,.264,-.39),Vector3(1.141,.807,1.023),STONE,12)
	for side in SIDES:
		leg(side)
		arm(side)
		for j in 3:
			var a=Vector3((1.167-.175*j)*side,.101+.234*j,-.347-j*.096)
			orb(root,a,Vector3(.245,.24,.414),CHAR,7)
			orb(root,a+Vector3(.024*side,.058,.023),Vector3(.237,.211,.418),PEBBLE,7)
			orb(root,a+Vector3(.049*side,.073,.105),Vector3(.225,.206,.411),ASH,7)
			orb(root,a+Vector3(.184*side,.18,.141),Vector3(.052,.037,.112),hot,6)
	pipes_back()
	var sack=part(root,"sack",Vector3(0,-.405,.84))
	orb(sack,Vector3.ZERO,Vector3(.843,.436,.54),GUM,12)
	orb(sack,Vector3(0,-.03,.077),Vector3(.76,.417,.53),LIP,12)
	# Incandescent vocal sac with dark flexible ribs.
	for j in 4:
		var n=Vector3(0,.134-.115*j,.223-j*.012)
		var w=.647-j*.044
		orb(sack,n,Vector3(w,.134,.419-j*.012),[hot,steam,hot,RED][j],12)
		for side in SIDES:
			orb(sack,n+Vector3(side*w*.773,-.039,.071),Vector3(.192,.125,.231),FLANK,9)
	orb(sack,Vector3(0,-.347,.019),Vector3(.493,.142,.373),ASH)
	mouth()

func pipes_back():
	# An uneven bank of chimneys. Shorter side pipes lean out over the haunches.
	var lengths=[1.12,1.673,1.395,2.032,1.415,1.733,1.012]
	for i in 7:
		var x=i-3
		var h=lengths[i]
		var r=.209 if i==3 else (.177 if i%2 else .154)
		var node=part(root,"pipe"+str(i),Vector3(x*.338,.276-.045*abs(x),-.704-.11*abs(x)))
		node.rotation=Vector3(-.164-.041*abs(x),0,-.188*x)
		taper(node,Vector3.ZERO,Vector3.UP*h,r*1.03,r,BRONZE,10)
		taper(node,Vector3.UP*(h*.33),Vector3.UP*(h-.18),r*1.016,r*1.032,PEBBLE,10)
		taper(node,Vector3.UP*(h*.31),Vector3.UP*(h*.47),r*1.22,r*1.1,ASH,10)
		taper(node,Vector3.UP*(h-.302),Vector3.UP*(h-.211),r*1.05,r*1.19,BRONZE,10)
		taper(node,Vector3.UP*(h-.211),Vector3.UP*(h-.169),r*1.22,r*1.13,GOLD,10)
		taper(node,Vector3.UP*(h-.152),Vector3.UP*(h-.024),r*1.007,r*1.18,LIP,10)
		taper(node,Vector3.UP*(h-.044),Vector3.UP*h,r*1.291,r*1.31,CORN,10)
		drum(node,Vector3.UP*(h+.002),r*.991,.014,TAR,Vector3.UP,10)
		drum(node,Vector3.UP*(h+.011),r*.671,.014,lava,Vector3.UP,10)
		box(node,Vector3(0,h-.477,r*.972),Vector3(r*1.061,.343,.063),CHAR,.027)
		box(node,Vector3(0,h-.448,r*1.119),Vector3(r*.643,.224,.026),hot,.011)
		box(node,Vector3(0,h-.392,r*1.19),Vector3(r*.547,.068,.022),steam,.01)
		var tip=k.group(node,"Vent",Vector3.UP*(h+.033))
		joint["smoke"+str(i)]=tip
		lozenge(tip,Vector3(.006,.109,0),.047,.123,hot)
		lozenge(tip,Vector3(.082,.257,-.062),.024,.068,steam)
	for side in SIDES:
		var v=Vector3(1.022*side,.456,-.329)
		orb(root,v,Vector3(.395,.226,.451),RED,9)
		orb(root,v+Vector3(0,.089,.007),Vector3(.396,.191,.432),ASH,9)

func arm(s):
	var limb=part(base,"arm"+str(s))
	var a=Vector3(s*1.02,1.116,.22)
	var b=Vector3(s*1.551,.543,.468)
	var c=Vector3(s*1.231,.172,1.122)
	taper(limb,a,b,.353,.279,ASH,9)
	orb(limb,b,Vector3(.308,.321,.31),STONE,8)
	taper(limb,b,c,.329,.191,TAR,9)
	for j in 3:
		var start=b.lerp(c,j*.216)
		var end=b.lerp(c,j*.216+.221)
		taper(limb,start,end,.314-.038*j,.33-.043*j,[PEBBLE,STONE,ASH][j],8)
		taper(limb,end-.016*(c-b),end+.026*(c-b),.338-.041*j,.315-.041*j,LIP,8)
	orb(limb,c,Vector3(.221,.146,.235),FLANK,8)
	for j in [-1.,0.,1.]:
		var p=c+Vector3(s*.114*j,-.016,.088)
		var q=c+Vector3(s*(.271*j+.027),-.115,.437-.126*abs(j))
		taper(limb,p,q,.083,.047,RED,7)
		orb(limb,q,Vector3(.114,.056,.112),CORN,7)
	orb(limb,a+Vector3(s*.114,.093,.057),Vector3(.367,.282,.361),STONE,8)
	for j in 3:
		var p=a+Vector3((.213+.081*j)*s,.289-.154*j,.175)
		orb(limb,p,Vector3(.21,.147,.18),ASH,7)
		orb(limb,p+Vector3(s*.021,.038,.112),Vector3(.084,.085,.074),hot if not j else RED,7)

func leg(s):
	var limb=part(base,"leg"+str(s))
	var thigh=Vector3(s*1.237,.654,-.708)
	orb(limb,thigh,Vector3(.709,.662,.846),TAR,10)
	orb(limb,thigh+Vector3(.092*s,.144,0),Vector3(.696,.587,.792),RED,10)
	orb(limb,thigh+Vector3(.121*s,.194,.017),Vector3(.69,.567,.792),ASH,10)
	for j in 4:
		var p=thigh+Vector3(s*(.359+.096*j),.647-.113*j,.039+j*.083)
		orb(limb,p,Vector3(.203,.137,.246),STONE if j else PEBBLE,8)
		orb(limb,p+Vector3(.097*s,.091,.051),Vector3(.065,.06,.082),LIP,7)
	var foot=Vector3(1.643*s,.151,-.574)
	orb(limb,foot,Vector3(.472,.15,.437),BRONZE,8)
	for j in 3:
		var p=Vector3((1.588+j*.212)*s,.071,-.011-.179*j)
		taper(limb,foot,p,.173,.103,FLANK,7)
		orb(limb,p,Vector3(.154,.069,.152),CORN,7)


func mouth():
	var skull=part(root,"face",Vector3(0,.132,-.095))
	# Curved lip follows the full width of the snout.
	loft(skull,[[-.073,1.183,.923,.79],[.046,1.284,.958,.793],[.27,1.173,.851,.721],[.536,.724,.565,.396],[.601,.536,.418,.307]],ASH,14)
	loft(skull,[[-.071,1.188,.968,.784],[.012,1.238,1.012,.773],[.079,1.268,.99,.762]],LIP,14)
	loft(skull,[[.044,1.267,1.017,.76],[.178,1.224,.977,.738],[.282,1.127,.872,.729]],STONE,14)
	loft(skull,[[-.079,1.157,.931,.786],[-.055,1.168,.966,.781]],hot,14)
	var jaw=part(root,"jaw",Vector3(0,.104,.375))
	loft(jaw,[[-.316,.668,.61,.371],[-.228,1.095,.869,.419],[-.136,1.201,.971,.417]],BRONZE,14)
	loft(jaw,[[-.151,1.202,.991,.419],[-.09,1.206,.983,.419]],CORN,14)
	loft(jaw,[[-.097,1.19,.981,.419],[-.064,1.152,.951,.411]],GUM,14)
	orb(jaw,Vector3(0,-.101,.675),Vector3(.576,.092,.528),RED,12)
	orb(root,Vector3(0,.058,.668),Vector3(1.153,.391,.716),GUM)
	orb(root,Vector3(0,.019,.887),Vector3(.91,.221,.338),lava)
	for s in SIDES:
		var p=Vector3(s*.693,.39,1.125)
		orb(skull,p+Vector3(.042*s,.047,-.127),Vector3(.467,.471,.448),TAR,10)
		orb(skull,p+Vector3(.076*s,.097,-.148),Vector3(.458,.466,.449),STONE,10)
		orb(skull,p+Vector3(.012*s,-.021,.061),Vector3(.377,.344,.294),CHAR,12)
		orb(skull,p+Vector3(0,-.018,.102),Vector3(.326,.296,.289),hot,12)
		orb(skull,p+Vector3(0,-.029,.221),Vector3(.303,.234,.209),steam,12)
		var lid=part(skull,"lid"+str(s),p+Vector3(0,.016,.421))
		orb(lid,Vector3(0,-.033,0),Vector3(.212,.066,.054),TAR,12).rotation.z=s*.14
		orb(lid,Vector3(-s*.105,.008,.054),Vector3(.028,.022,.027),glare)
		strip(skull,[[.27*s,.398,1.518,.117],[.692*s,.592,1.491,.155],[1.012*s,.623,1.303,.12],[1.237*s,.794,.86,.009]],TAR,.268,.047)
		strip(skull,[[.273*s,.529,1.483,.057],[.641*s,.711,1.371,.084],[.922*s,.77,1.203,.07],[1.252*s,.812,.864,.0]],PEBBLE,.173,.061)
		orb(skull,Vector3(s*.22,.237,1.61),Vector3(.213,.139,.142),STONE,8)
		orb(skull,Vector3(s*.211,.285,1.729),Vector3(.068,.044,.046),TAR,9).rotation.z=s*.23
		var bulge=part(root,"cheek"+str(s),Vector3(1.039*s,.075,.943))
		orb(bulge,Vector3.ZERO,Vector3(.32,.357,.352),RED,10)
		for j in 3:
			orb(bulge,Vector3(s*(.171+.04*j),.176-.132*j,.126),Vector3(.135,.086,.185),[CORN,LIP,FLANK][j],8)
		for j in 3:
			var x=(.49+j*.22)
			var mark=Vector3(x*s,-.086, .42+.989*sqrt(1.-pow(x/1.2,2.)))
			taper(jaw,mark,mark+Vector3(-s*.047,.127 if j!=1 else .235,.038),.075 if j!=1 else .104,.008,IV,7)
		for j in 3:
			orb(skull,Vector3((.054+j*.134)*s,.503-j*.043,1.075-j*.07),Vector3(.14,.158,.139),PEBBLE,7)

func pose(t:float,f:float):
	var inhale=wave(f,.018,.306,.359,.522)
	var brr=wave(f,.318,.461,.779,.947)
	var beat=brr*(.56+.44*cos((f-.477)*TAU/.139))
	var o=sin(t*2.03)
	at("chest",Vector3(0,.045*o+.264*inhale+.09*brr-.091*beat,-.122*inhale+.068*beat),Vector3(-.064*inhale+.022*beat,.031*sin(t*1.64),.013*o))
	turn("face",Vector3(-.018*o-.125*inhale-.127*brr-.103*beat,.038*sin(t*1.47),.017*sin(t*3.02)))
	turn("jaw",Vector3(.022+.009*o+.106*brr+.178*beat,0,0))
	joint.sack.scale=Vector3(1.04+.32*inhale+.072*o,1.+.667*inhale+.18*o+.13*beat,1.074+.695*inhale+.057*o+.183*brr)
	for s in SIDES:
		joint["cheek"+str(s)].scale=Vector3.ONE*(1.02+.36*inhale+.26*beat+.041*o)
		joint["lid"+str(s)].scale.y=1.-.604*inhale+.128*beat
	for j in 7:
		var chord=wave(f,.23+.016*j,.43+.016*j,.704+.016*j,.854+.016*j)
		var step=.5+.5*sin(t*8.478+j*4.425)
		at("pipe"+str(j),Vector3(0,.003+.119*step*brr+.067*inhale,0),Vector3(.075*beat,0,.039*o-.052*chord*signf(j-3.)))
		at("smoke"+str(j),Vector3(0,.12*step+(.06+.206*step)*chord,0),Vector3(.0,0,.162*cos(j*3.92+t*2.1)))
		joint["smoke"+str(j)].scale=Vector3.ONE*(.051+.441*step+step*chord*1.19)
