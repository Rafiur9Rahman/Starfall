extends RefCounted
## Reefjaw is an armoured ambush swimmer. The gilt coral is a living
## breakwater growing out of its dorsal plates. All hinges are local.
const Carver=preload("res://room_3d/expeditions/bay/reefjaw/sculpt.gd")
const UP=Vector3.UP
const FRONT=Vector3.BACK
const SIDE=Vector3.RIGHT
const FLANKS=[-1.,1.]
const INK=Color("102539")
const DEEP=Color("10425a")
const SEA=Color("086876")
const TEAL=Color("10999a")
const REEF=Color("41c7ad")
const MINT=Color("8cf3d4")
const IVORY=Color("ffedbc")
const BONE=Color("dca06e")
const PEARL=Color("fffadb")
const ROOT=Color("8d303d")
const RED=Color("d3483e")
const FLAME=Color("f66b44")
const PEACH=Color("ff9860")
const GOLD=Color("ffca63")
const WINE=Color("501937")
const GUM=Color("852440")
const ROSE=Color("e4585b")
const FLOAT=.91
const HINGE=Vector3(0,.055,.35)
var k
var sculpt
var body:Node3D
var skull:Node3D
var jaw:Node3D
var ridge:Node3D
var eyes=[]
var fins=[]
var flukes=[]
var spine=[]
var gills=[]
var whiskers=[]
var light

func build(parent:Node3D,kit):
	k=kit
	sculpt=Carver.new(k)
	light=k.mat(MINT,.05,.57)
	body=k.group(parent,"Reefjaw",UP*FLOAT)
	skull=k.group(body,"Brow",HINGE)
	jaw=k.group(skull,"Lower jaw",Vector3(0,-.025,.21))
	ridge=k.group(body,"Coral garden",Vector3(0,.64,-.24))
	_trunk()
	_crown()
	_head()
	_fangs()
	_tail()
	for s in FLANKS:
		_eye(s)
		_wing(s)
		_fluke(s)
		_gills(s)
		_barbel(s)
	sculpt=null

func _trunk():
	sculpt.begin(body)
	sculpt.hull([[-1.35,.54,.44,-.39],[-1.15,.71,.58,-.49],[-.81,.91,.738,-.67],
		[-.36,1.077,.81,-.736],[.11,1.184,.826,-.766],[.511,1.126,.762,-.749],
		[.825,.91,.481,-.54],[1.04,.712,.21,-.328]], [DEEP,DEEP,SEA,SEA,TEAL,REEF,IVORY,BONE])
	# Serrated side armour. Gaps along the ribs stay deep blue.
	for s in FLANKS:
		for i in 3:
			var x=(.934-.098*i)*s
			var z=.37-.385*i
			var o=Vector3(x,.32-.042*i,z)
			sculpt.sweep([[o+Vector3(-s*.49,.37,.126),.109,.063],
				[o+Vector3(-s*.16,.333,.0),.244,.137],
				[o+Vector3(s*.159,.145,-.209),.231,.121],
				[o+Vector3(s*.209,.127,-.37),.162,.093],
				[o+Vector3(s*.276,.162,-.569),.008,.009]],Vector3(s,.86,0),[RED,FLAME,RED,ROOT])
		for j in 3:
			var p=Vector3(s*(.772-.128*j),.18,-.652-.226*j)
			sculpt.sweep([[p+Vector3(-s*.15,.206,.00),.033,.025],[p+Vector3(s*.102,-.016,.035),.072,.032],
				[p+Vector3(s*.068,-.234,.082),.006,.006]],SIDE,[TEAL,MINT])
	sculpt.finish()

func _crown():
	sculpt.begin(ridge)
	# Reef-shaped crest. The rear point rakes back, the two siblings fork out.
	sculpt.sweep([[Vector3(0,.035,.322),.46,.22],[Vector3(0,.244,.12),.52,.261],
		[Vector3(0,.594,-.199),.407,.181],[Vector3(0,.88,-.452),.21,.116],
		[Vector3(0,1.133,-.573),.082,.07],[Vector3(0,1.224,-.607),.008,.008]],SIDE,[ROOT,RED,FLAME,PEACH,GOLD])
	for s in FLANKS:
		# The peach line follows the leading edge of the sail.
		sculpt.sweep([[Vector3(s*.188,.223,.357),.071,.058],[Vector3(s*.145,.549,.039),.056,.048],
			[Vector3(s*.09,.866,-.369),.045,.041],[Vector3(s*.036,1.181,-.587),.001,.001]],SIDE,[FLAME,PEACH,GOLD])
		var o=Vector3(s*.316,.061,-.105)
		var h=o+Vector3(s*.385,.503,-.086)
		sculpt.sweep([[o,.193,.157],[o+Vector3(s*.263,.256,-.064),.141,.118],
			[h,.112,.092],[h+Vector3(s*.021,.205,-.104),.085,.072],
			[h+Vector3(s*.012,.267,-.117),.033,.029]],FRONT,[ROOT,RED,FLAME,PEACH])
		var end=h+Vector3(s*.317,.111,-.081)
		sculpt.sweep([[h-Vector3(s*.093,.118,.021),.103,.082],[h+Vector3(s*.193,-.022,-.045),.08,.064],
			[end,.067,.053],[end+UP*.064,.023,.022]],FRONT,[RED,FLAME,GOLD])
	sculpt.finish()

func _head():
	sculpt.begin(skull)
	# Short, broad snout above the large blade teeth, swept horns at the back.
	sculpt.hull([[-.274,.849,.683,-.139],[.225,1.073,.81,-.128],[.571,1.029,.764,-.061],
		[.919,.904,.581,.001],[1.235,.782,.441,.003],[1.512,.649,.398,.018],
		[1.655,.492,.319,.058],[1.716,.351,.25,.087]],
		[SEA,TEAL,TEAL,TEAL,REEF,MINT,IVORY,IVORY],.655)
	sculpt.hull([[.12,.806,.075,-.134],[.559,.969,.055,-.095],[1.047,.809,.07,-.044],
		[1.457,.675,.092,-.038],[1.664,.457,.101,.003],[1.717,.305,.085,.036]],[WINE,GUM,ROOT,GUM,WINE],.72)
	# The facial shield frames a sun-coloured scale.
	sculpt.hull([[-.162,.469,.799,.591],[.154,.654,.944,.632],[.443,.508,.927,.645],
		[.709,.369,.828,.514],[.914,.271,.711,.48],[1.143,.059,.5,.443]],
		[FLAME,RED,ROOT,ROOT],.83)
	for s in FLANKS:
		sculpt.sweep([[Vector3(s*.069,.697,.907),.049,.042],[Vector3(s*.389,.88,.65),.144,.096],
			[Vector3(s*.714,.962,.426),.196,.158],[Vector3(s*.943,.927,.223),.135,.103],
			[Vector3(s*1.245,1.061,-.141),.012,.015]],FRONT,[FLAME,FLAME,RED,PEACH])
		# Padded eyebrows with hooked trailing tips, an unmistakable frown.
		sculpt.sweep([[Vector3(s*.401,.502,1.151),.036,.059],
			[Vector3(s*.595,.659,1.052),.138,.143],[Vector3(s*.813,.785,.847),.169,.161],
			[Vector3(s*1.028,.857,.523),.126,.137],[Vector3(s*1.201,.987,.341),.004,.009]],UP,[ROOT,RED,FLAME,PEACH])
		sculpt.sweep([[Vector3(s*.431,.562,1.136),.006,.006],[Vector3(s*.66,.758,1.056),.037,.036],
			[Vector3(s*.886,.894,.808),.047,.044],[Vector3(s*1.078,.953,.532),.01,.009]],UP,[PEACH,GOLD,PEACH])
		sculpt.sweep([[Vector3(s*.55,.089,1.475),.036,.029],[Vector3(s*.809,.162,1.154),.055,.061],
			[Vector3(s*1.044,.267,.698),.114,.107],[Vector3(s*1.141,.416,.558),.043,.036],
			[Vector3(s*1.189,.476,.535),.006,.003]],UP,[SEA,DEEP,INK,DEEP])
		# Two cut nostrils above the lip.
		sculpt.sweep([[Vector3(s*.261,.261,1.691),.009,.005],[Vector3(s*.394,.292,1.638),.043,.027],
			[Vector3(s*.522,.332,1.583),.011,.008]],FRONT,[INK,DEEP])
	sculpt.sweep([[Vector3(0,.59,1.08),.0,.0],[Vector3(0,.838,.76),.153,.04],
		[Vector3(0,.963,.465),.012,.015]],UP,[GOLD,PEACH])
	sculpt.finish()
	k.star(skull,Vector3(0,.792,.852),.095,k.mat(IVORY,.05,.49)).rotation.x=-.69
	# Inside the open maw, the throat joins both hinges.
	k.ball(skull,Vector3(0,-.107,.278),Vector3(.917,.343,.293),WINE)
	sculpt.begin(jaw)
	sculpt.hull([[-.151,.834,-.072,-.551],[.189,.972,-.089,-.683],[.553,.91,-.074,-.662],
		[.919,.778,-.047,-.548],[1.189,.689,-.028,-.486],[1.379,.536,.003,-.394],
		[1.441,.408,-.011,-.322],[1.463,.297,-.064,-.276]],
		[WINE,GUM,GUM,IVORY,IVORY,IVORY,BONE],.66)
	sculpt.hull([[.131,.535,-.123,-.279],[.613,.578,.016,-.249],[.917,.471,.031,-.195],
		[1.122,.333,-.034,-.194],[1.204,.224,-.074,-.222]],[ROSE,ROSE,GUM,ROOT])
	for s in FLANKS:
		sculpt.sweep([[Vector3(s*.984,-.269,.197),.114,.07],[Vector3(s*.937,-.353,.663),.084,.068],
			[Vector3(s*.797,-.367,.92),.073,.051],[Vector3(s*.739,-.351,1.058),.013,.008]],SIDE,[BONE,IVORY,IVORY])
	sculpt.finish()

func _fangs():
	# The fangs overlap the *outside* of the bottom lip when closed.
	sculpt.begin(skull)
	for s in FLANKS:
		for t in [[.104,1.715,.171,.079],[.297,1.701,.132,.087],[.499,1.63,.218,.095],
			[.686,1.465,.427,.141],[.829,1.235,.207,.101],[.951,1.015,.275,.115],
			[1.028,.801,.19,.085],[1.06,.606,.143,.079]]:
			var a=Vector3(s*t[0],.089-(1.72-t[1])*.093,t[1])
			sculpt.spike(a,a+Vector3(.008*s,-t[2]*.411,.018),a+Vector3(-s*.046,-t[2]-.065,-.036),t[3],IVORY,PEARL)
	sculpt.finish()
	sculpt.begin(jaw)
	for s in FLANKS:
		for t in [[.198,1.471,.136,.072],[.417,1.428,.153,.078],[.59,1.345,.349,.101],
			[.759,1.061,.171,.094],[.888,.851,.169,.086],[.964,.592,.197,.091]]:
			var a=Vector3(s*t[0],-.108,t[1])
			sculpt.spike(a,a+Vector3(.011*s,t[2]*.486,.021),a+Vector3(-s*.028,t[2]+.013,-.022),t[3],IVORY,PEARL)
	sculpt.finish()

func _eye(s):
	var eye=k.group(skull,"Sun eye",Vector3(s*.799,.464,.909))
	eye.rotation.y=s*.545
	var iris=k.group(eye,"Iris")
	eyes.append(iris)
	k.ball(eye,Vector3.ZERO,Vector3(.3,.291,.15),INK,12)
	k.ball(iris,FRONT*.045,Vector3(.254,.226,.141),k.mat(Color("f7802c"),0.,.24),14)
	k.ball(iris,FRONT*.105,Vector3(.209,.198,.115),k.mat(Color("ffdc5e"),0.,.42),12)
	k.ball(iris,Vector3(-.039*s,-.003,.21),Vector3(.091,.17,.052),INK,12)
	k.ball(iris,Vector3(-.032*s-.04,.078,.25),Vector3.ONE*.039,k.mat(PEARL,0.,.72),8)
	k.ball(iris,Vector3(.027*s,-.092,.248),Vector3.ONE*.017,IVORY,6)

func _wing(s):
	var n=k.group(body,"Reef paddle",Vector3(.937*s,-.19,.108))
	fins.append(n)
	sculpt.begin(n)
	# Broad pectoral fin with fins sheathed in red armour along its leading edge.
	sculpt.sweep([[Vector3(-.211*s,.071,-.151),.306,.212],[Vector3(.164*s,.0,-.012),.474,.229],
		[Vector3(.525*s,-.152,-.055),.45,.171],[Vector3(.883*s,-.296,-.333),.292,.119],
		[Vector3(1.161*s,-.327,-.549),.123,.069],[Vector3(1.319*s,-.354,-.695),.006,.006]],UP,[DEEP,SEA,TEAL,DEEP,REEF])
	sculpt.sweep([[Vector3(-.052*s,.026,.181),.201,.181],[Vector3(.384*s,.005,.252),.178,.138],
		[Vector3(.625*s,-.11,.173),.121,.114],[Vector3(.913*s,-.283,-.041),.095,.082],
		[Vector3(1.187*s,-.392,-.272),.003,.003]],UP,[ROOT,RED,FLAME,GOLD])
	for i in 3:
		var p=Vector3((.596+.173*i)*s,-.051-.087*i,-.148-.144*i)
		sculpt.sweep([[p+Vector3(-.126*s,-.074,-.31),.015,.009],[p,.039,.04],
			[p+Vector3(.104*s,.0,.111),.003,.004]],UP,[MINT,REEF])
	sculpt.finish()

func _fluke(s):
	var n=k.group(body,"Pelvic fin",Vector3(.621*s,-.214,-.785))
	flukes.append(n)
	sculpt.begin(n)
	sculpt.sweep([[Vector3(-.153*s,.042,.087),.236,.131],[Vector3(.194*s,-.077,-.021),.329,.155],
		[Vector3(.457*s,-.259,-.291),.237,.118],[Vector3(.624*s,-.273,-.493),.113,.081],
		[Vector3(.737*s,-.244,-.683),.004,.004]],UP,[DEEP,TEAL,SEA,MINT])
	sculpt.finish()

func _gills(s):
	var n=k.group(body,"Luminous gills",Vector3(s*1.066,-.011,.314))
	gills.append(n)
	for j in 3:
		var p=Vector3(s*(.045+j*.015),-.072+j*.028,.307-.216*j)
		var cover=k.ball(n,p,Vector3(.083,.25-j*.016,.077),INK)
		cover.rotation.x=-.411
		var rib=k.ball(n,p+Vector3(.025*s,.024,0),Vector3(.078,.19-j*.016,.047),light)
		rib.rotation.x=-.411
		var dot=Vector3(s*(.049-j*.064),-.083-j*.041,-.366-.168*j)
		k.ball(n,dot,Vector3(.063,.047,.047),light,8)

func _barbel(s):
	var n=k.group(jaw,"Jaw spur",Vector3(.874*s,-.214,.393))
	whiskers.append(n)
	sculpt.begin(n)
	sculpt.sweep([[Vector3(-.056*s,.038,0),.128,.093],[Vector3(.157*s,.012,.036),.111,.081],
		[Vector3(.416*s,-.069,-.153),.088,.059],[Vector3(.522*s,-.124,-.357),.05,.034],
		[Vector3(.578*s,-.115,-.656),.007,.006]],UP,[DEEP,TEAL,REEF,MINT])
	sculpt.finish()

func _tail():
	var first=k.group(body,"Caudal joint",Vector3(0,.0,-1.034))
	var second=k.group(first,"Caudal skin",Vector3(0,.016,-.538))
	var end=k.group(second,"Scythe tail",Vector3(0,.038,-.479))
	spine=[first,second,end]
	sculpt.begin(first)
	sculpt.hull([[-.77,.277,.286,-.223],[-.521,.518,.421,-.364],[-.268,.62,.521,-.484],
		[.066,.683,.591,-.49],[.214,.594,.48,-.391]], [DEEP,SEA,TEAL,REEF,IVORY,BONE])
	sculpt.sweep([[Vector3(0,.318,-.198),.316,.316],[Vector3(0,.529,-.243),.291,.229],
		[Vector3(0,.686,-.411),.172,.151],[Vector3(0,.846,-.608),.008,.008]],SIDE,[ROOT,RED,FLAME])
	sculpt.finish()
	sculpt.begin(second)
	sculpt.hull([[-.689,.163,.14,-.134],[-.465,.257,.259,-.286],[-.199,.363,.363,-.324],
		[.066,.439,.4,-.354],[.221,.322,.307,-.31]], [DEEP,SEA,TEAL,REEF,IVORY,BONE])
	sculpt.sweep([[Vector3(0,.205,-.215),.212,.143],[Vector3(0,.383,-.243),.155,.118],
		[Vector3(0,.538,-.49),.007,.008]],SIDE,[RED,PEACH])
	sculpt.finish()
	sculpt.begin(end)
	sculpt.hull([[-.678,.028,.217,.16],[-.324,.212,.313,-.194],[-.145,.231,.242,-.216],
		[.156,.249,.23,-.253]], [DEEP,TEAL,REEF,IVORY,BONE])
	for s in FLANKS:
		var h=1. if s>0. else -.684
		sculpt.sweep([[Vector3(0,.0,-.256),.286,.154],[Vector3(0,.331*h,-.411),.316,.142],
			[Vector3(0,.595*h,-.484),.218,.103],[Vector3(0,.88*h,-.757),.143,.076],
			[Vector3(0,1.203*h,-1.137),.005,.005]],SIDE,[SEA,TEAL,RED,PEACH])
		sculpt.sweep([[Vector3(0,.056*h,-.155),.119,.102],[Vector3(0,.52*h,-.251),.127,.081],
			[Vector3(0,.858*h,-.516),.081,.058],[Vector3(0,1.011*h,-.709),.004,.003]],SIDE,[DEEP,FLAME,GOLD])
	sculpt.finish()

## Smooth muscle response keyed to each tell and contact, no simulation history.
func animate(clock:float,speed:float,open:float,compress:float,lunge:float,nod:float,stun:float,swivel:float):
	var pulse=clock*3.94
	var power=clampf(speed/6.2,0.,1.)
	var swim=pulse+.17*sin(2.*clock)
	var thrust= .34+.49*power+.28*compress
	body.position=UP*(FLOAT+.063*sin(pulse*.73)-compress*.134-lunge*.063+open*.103-stun*.234)
	body.rotation=Vector3(.028*cos(pulse*.73)+compress*.076+nod,.076*cos(swim)*thrust,.049*sin(swim)*thrust+.07*swivel+.245*stun)
	skull.rotation=Vector3(-.042-open*.237-.025*cos(swim),swivel*.278-.041*cos(swim)*thrust,-swivel*.085)
	jaw.rotation.x=.128+.048*cos(pulse+.19)+open*.485+.082*stun-lunge*.113
	ridge.rotation.x=-.054+compress*.211-.306*lunge+.053*sin(swim+.21)
	for j in spine.size():
		spine[j].rotation=Vector3(.063*sin(swim*.63-j*.69),thrust*(.275+.076*j)*sin(swim-.78*j)-.152*swivel,.014*cos(swim-.81*j))
	var close=fposmod(clock,4.35)
	var blink=smoothstep(3.91,4.0,close)-smoothstep(4.01,4.117,close)
	for j in FLANKS.size():
		var s=FLANKS[j]
		var beat=sin(swim+s*.41)
		var flex=.175*beat*(.65+power)
		fins[j].rotation=Vector3(.086*beat,s*(.092*sin(swim-.7)+.446*lunge),s*(flex+.259*compress+.211*open-.212*stun))
		flukes[j].rotation=Vector3(.046*beat,s*(.162*cos(swim)+.061*lunge),s*(.116*cos(swim)+.121*compress))
		gills[j].position.x=s*(1.05+.034*cos(pulse*.81)+.065*open)
		whiskers[j].rotation=Vector3(.149*beat,.086*cos(swim)*s,s*(-open*.209+flex))
		eyes[j].scale.y=maxf(.073,1.-.937*blink-.533*stun-.161*compress)
