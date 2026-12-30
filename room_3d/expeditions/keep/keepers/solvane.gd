extends "res://room_3d/expeditions/keep/keepers/form.gd"
# SOLVANE | the evening sun. All details are model geometry in the comparison rig.
const BLUE="243379"
const NIGHTBLUE="121936"
const ROYAL="3851ab"
const SATIN="456bc7"
const MID="181944"
const RUST="a25635"
const AMBER="ee9041"
const CREAM="f8e2be"
const WHITE="ece7dc"
const SKY="a0c9e9"
const BRASS="e8a143"
const HAIR="aebedb"
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var gleam=lit("ffe39a",.43)
var starfire=lit("ffba42",1.39)
var glass=lit("8adeff",.66)
var mint=lit("faffff",.55)
const Watch=preload("res://room_3d/expeditions/keep/timepiece.gd")
var dials=[]
var dark=lit("141632",.03)

func sculpt():
	root.position=U*1.644
	# Underskirt and a second, scalloped open mantle.
	loft(root,[[-1.247,.267,.16,-.112],[-.972,.481,.301,-.082],[-.218,.273,.212], [.285,.394,.237]],MID,12)
	loft(root,[[-1.185,.342,.233,-.118],[-1.136,.419,.262,-.094],[-1.096,.414,.263,-.088]],BRASS,12)
	loft(root,[[-1.122,.431,.273,-.088],[-.946,.436,.292,-.069],[-.143,.31,.244],[.243,.415,.257],[.33,.194,.181]],BLUE,12)
	for s in SIDES:
		var skirt=part(root,"mantle"+str(s),Vector3(.207*s,-.078,.015))
		var path=[[.027*s,.126,.069,.118],[.24*s,-.492,.099,.203],[.504*s,-.829,.072,.189],[.692*s,-1.025,-.164,.0]]
		strip(skirt,path,ROYAL,.368,.091)
		strip(skirt,[[0.,.12,.111,.072],[s*.048,-.409,.211,.091],[s*.116,-.821,.257,.124],[s*.282,-1.257,.11,.002]],SATIN,.145,.052)
		strip(skirt,[[s*-.071,.037,.146,.025],[s*-.046,-.493,.239,.022],[s*.006,-.855,.246,.023],[s*.282,-1.267,.119,.009]],GOLD,.039,.021)
		strip(skirt,[[s*.186,-.274,.15,.017],[s*.315,-.582,.191,.017],[s*.416,-.851,.144,.019],[s*.652,-1.012,-.134,.002]],BRASS,.033,.015)
		star(skirt,Vector3(s*.126,-.784,.319),.078,gleam)
		lozenge(skirt,Vector3(s*.299,-.628,.195),.033,.081,SKY)
		var train=part(root,"sash"+str(s),Vector3(.279*s,.331,-.141))
		strip(train,[[.106*s,-.071,-.16,.115],[.481*s,-.743,-.26,.117],[.767*s,-1.111,-.393,.098],[1.07*s,-1.224,-.556,.014]],RUST,.064,.028)
		strip(train,[[.114*s,-.093,-.142,.08],[.481*s,-.684,-.229,.095],[.753*s,-1.093,-.375,.066],[1.07*s,-1.224,-.537,0.]],AMBER,.031,.023)
		lozenge(train,Vector3(.956*s,-1.186,-.423),.043,.056,gleam)
		sleeve(s)
	# The embroidered front panel holds an eight point sun.
	face(root,Z*.312,[0.,-.04,.169,-.118,.202,-.85,.0,-1.344,-.199,-.85,-.18,-.118],BRASS,.107,.013)
	face(root,Z*.338,[0.,-.091,.146,-.181,.177,-.836,.0,-1.259,-.174,-.836,-.148,-.181],NIGHTBLUE,.032,.013)
	for n in 3:
		lozenge(root,Vector3(0,-.691-n*.206,.367),.032,.081,gleam)
	sun(root,Vector3(0,-.421,.361),.156)
	loft(root,[[-.172,.348,.275],[-.035,.336,.279]],RUST)
	for y in [-.166,-.057]:loft(root,[[y,.357,.292],[y+.027,.349,.287]],GOLD)
	# Tall collar and white shoulder fans
	loft(root,[[.12,.402,.247],[.343,.564,.399,-.078],[.518,.491,.311,-.139]],NIGHTBLUE,12)
	for s in SIDES:
		for n in 3:
			var pad=k.group(root,"Mantle pin",Vector3(.382*s,.347-.118*n,.028))
			pad.rotation.z=s*(.238-.25*n)
			face(pad,Z*.142,[-.29,-.03,-.179,.129,.302,.248,.202,-.022,-.005,-.184],GOLD,.394,.048,s)
			face(pad,Z*.169,[-.244,-.018,-.149,.12,.238,.211,.183,-.008,.007,-.142],WHITE if n==0 else (HAIR if n==1 else BLUE),.139,.064,s)
			lozenge(pad,Vector3(.077*s,.042,.257),.031,.068,AMBER)
	mask()
	orrery()

func sun(parent,loc,r):
	var node=k.group(parent,"Sun",loc)
	star(node,Vector3.ZERO,r,GOLD)
	star(node,Z*.009,r*.798,gleam).rotation.z=PI*.25
	drum(node,Z*.021,r*.414,.021,BLUE,Z,8)
	lozenge(node,Z*.034,.183*r,.325*r,starfire)
func sleeve(s):
	var u=part(root,"arm"+str(s),Vector3(.365*s,.195,-.046))
	var elbow=Vector3(.295*s,-.392,.094)
	taper(u,Vector3.ZERO,elbow,.181,.213,BLUE,9)
	orb(u,elbow,Vector3(.216,.235,.223),ROYAL,9)
	var forearm=part(u,"wrist"+str(s),elbow)
	var v=Vector3(.234*s,.168,.308)
	taper(forearm,Vector3.ZERO,v*.86,.161,.276,ROYAL,10)
	taper(forearm,v*.43,v*.593,.226,.249,SATIN,10)
	taper(forearm,v*.584,v*.681,.255,.263,BRASS,10)
	taper(forearm,v*.861,v*.977,.286,.274,CREAM,10)
	taper(forearm,v*.975,v*1.057,.269,.283,GOLD,10)
	taper(forearm,v*1.055,v*1.071,.24,.238,MID,10)
	taper(forearm,v*.887,v*1.32,.105,.098,NIGHTBLUE,8)
	taper(forearm,v*1.186,v*1.252,.114,.111,BRASS,8)
	var hand=part(forearm,"hand"+str(s),v*1.401)
	orb(hand,Vector3.ZERO,Vector3(.127,.072,.114),MID,10)
	for j in 4:
		var p=Vector3(s*(.054+.041*sin(.948*j)),.005,.042*j-.061)
		var bend=p+Vector3(s*(.074+.027*cos(j-1.)),.034,.01*j)
		var end=bend+Vector3(s*.029,.061,.028)
		taper(hand,p,bend,.031,.025,HAIR,7)
		taper(hand,bend,end,.028,.012,WHITE,7)
	taper(hand,Vector3(.02*s,0,.085),Vector3(.054*s,.104,.146),.038,.019,CREAM,7)
	lozenge(hand,Vector3(0,-.034,.117),.045,.051,starfire)

func mask():
	var q=part(root,"hood",U*.624+Z*.059)
	# A shadow face echoes the player's mage, with the beard split into individual curls.
	loft(q,[[-.339,.241,.207,.038],[-.226,.377,.299],[.098,.402,.329],[.329,.293,.235,-.041],[.51,.126,.144,-.13],[.633,.017,.021,-.227]],BLUE,12)
	orb(q,Vector3(.0,-.038,.192),Vector3(.347,.338,.231),NIGHTBLUE,14)
	for s in SIDES:
		var eye=Vector3(.138*s,-.021,.407)
		orb(q,eye,Vector3(.043,.081,.022),starfire,10).rotation.z=s*-.097
		orb(q,eye+Vector3(0,.008,.019),Vector3(.022,.048,.015),gleam,8)
		strip(q,[[.041*s,.076,.42,.012],[.132*s,.133,.427,.055],[.251*s,.132,.382,.04],[.38*s,.187,.263,0]],WHITE,.074,.032)
		strip(q,[[.011*s,.113,.387,.031],[.176*s,.183,.353,.04],[.351*s,.204,.196,.069],[.509*s,.308,-.028,.0]],BRASS,.099,.042)
		strip(q,[[.104*s,.132,.401,.014],[.201*s,.177,.364,.015],[.346*s,.213,.254,.021],[.49*s,.297,-.001,.0]],gleam,.027,.014)
		strip(q,[[.308*s,.173,.198,.043],[.317*s,-.114,.273,.098],[.401*s,-.292,.303,.072],[.548*s,-.391,.304,0.]],HAIR,.212,.049)
		strip(q,[[.366*s,.026,.213,.043],[.394*s,-.124,.251,.061],[.453*s,-.184,.23,.039],[.562*s,-.193,.202,0.]],WHITE,.133,.058)
		lozenge(q,Vector3(.347*s,.075,.255),.058,.149,GOLD)
		lozenge(q,Vector3(.347*s,.069,.278),.033,.089,glass)
	var beard=part(q,"beard",Vector3(.0,-.138,.356))
	loft(beard,[[-.829,.018,.018,.114],[-.484,.176,.137,.063],[-.292,.254,.158,.032],[-.111,.316,.139],[.01,.216,.071]],HAIR,12)
	for s in SIDES:
		strip(beard,[[.16*s,-.032,.057,.113],[.21*s,-.269,.09,.082],[.246*s,-.437,.111,.048],[.271*s,-.568,.124,0.]],HAIR,.137,.044)
		strip(beard,[[.092*s,-.027,.136,.087],[.144*s,-.292,.172,.087],[.107*s,-.548,.176,.046],[.031*s,-.757,.204,0.]],WHITE,.172,.042)
		# Curl ends point up to catch gold rim light.
		strip(beard,[[.0,.024,.136,.039],[.078*s,.009,.172,.067],[.211*s,-.057,.153,.063],[.315*s,-.077,.097,.032],[.396*s,.009,.087,.0]],CREAM,.133,.056)
	strip(beard,[[0.,-.091,.201,.039],[.004,-.376,.208,.086],[-.027,-.632,.216,.062],[.031,-.893,.184,0.]],CREAM,.13,.044)
	taper(beard,Vector3(-.009,-.601,.164),Vector3(-.011,-.669,.168),.093,.079,BRASS,10)
	lozenge(beard,Vector3(-.014,-.644,.26),.034,.077,starfire)
	# Slender dawn crest, not a clock face.
	lozenge(q,Vector3(0,.23,.376),.131,.219,GOLD,.042)
	lozenge(q,Vector3(0,.243,.423),.089,.168,ROYAL,.018)
	lozenge(q,Vector3(0,.222,.45),.051,.107,starfire)
	for s in SIDES:
		pipes(q,[Vector3(.0,.236,.324),Vector3(.11*s,.361,.22),Vector3(.128*s,.493,.061),Vector3(.0,.614,-.164)],.018,BRASS,6)
func orrery():
	var frame=part(root,"orbits",Vector3(0,.673,-.764))
	# A real backplate. Two faces let the hands read from either side.
	for s in SIDES:
		var dial=k.group(frame,"Astrolabe",Z*.037*s)
		dial.rotation.y=PI if s<0 else 0.
		dial.scale=Vector3.ONE*1.273
		Watch.face(k,dial)
		dials.append(dial)
	ring(frame,Vector3.ZERO,1.348,.041,BRASS,TAU,0,52)
	ring(frame,Vector3.ZERO,1.435,.016,gleam,TAU,0,52)
	for j in 12:
		var spoke=k.group(frame,"Winding pin")
		spoke.rotation.z=j*TAU/12.
		lozenge(spoke,U*1.397,.074,.176,GOLD)
		lozenge(spoke,U*1.411+Z*.056,.049,.109,glass)
		if j%3==0:star(spoke,U*1.564,.121,starfire)
	k.cyl(frame,U*1.595,.133,.101,.152,Color(BRASS),10)
	ring(frame,U*1.812,.183,.035,GOLD,TAU,0,21)

func pose(t:float,phase:float):
	var lift=wave(phase,.04,.28,.41,.72)
	var release=wave(phase,.33,.45,.66,.92)
	var hover=sin(t*2.186)
	at("chest",Vector3(0,.059*hover+.154*lift-.07*release,.054*release),Vector3(-.028-.104*lift+.097*release,.07*sin(1.61*t),.023*sin(t*1.97)))
	turn("hood",Vector3(-.09+.055*hover+.151*release,-.106*sin(t*1.52),.036*cos(t*1.83)))
	turn("beard",Vector3(-.043+.059*sin(t*2.186-.531)-.134*release,0.,.068*sin(t*2.321)))
	for s in SIDES:
		turn("mantle"+str(s),Vector3(.057+.118*cos(2.21*t+s),-.116*s,.049*s*sin(2.74*t)+.113*s*lift))
		turn("sash"+str(s),Vector3(.225+.089*cos(t*3.123+s),s*.078,s*(.078*hover+.102*lift)))
		turn("arm"+str(s),Vector3(-.19-.262*lift,.164*s*release,s*(.024+.084*sin(t*2.161+s)+.38*lift-.144*release)))
		turn("wrist"+str(s),Vector3((-.575 if s<0 else -.153)+.141*sin(t*1.778)-.194*lift,.019*s,.044*s))
		turn("hand"+str(s),Vector3(.018,.056,s*(.012+.134*hover)))
	turn("orbits",Vector3(.066*cos(t*1.128),.089*sin(t*1.226),0))
	for dial in dials:Watch.move_hands(dial,t,.58)

func open_case(amount):
	for j in 2:
		var s=SIDES[j]
		var dial=dials[j]
		# Fold both halves past his shoulders so the dial and caster can be read together.
		dial.rotation.y=lerpf(PI,.47,amount) if s<0. else -.47*amount
		dial.position=Vector3(-s*1.28*amount,.07*amount,.037*s-.646*amount)
		dial.scale=Vector3.ONE*lerpf(1.273,.83,amount)
