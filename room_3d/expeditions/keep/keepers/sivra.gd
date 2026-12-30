extends "res://room_3d/expeditions/keep/keepers/form.gd"
# Sivra, the wolf of Winterglass. Its winter coat traps flat prisms of ice,
# and the reflection in each plate is a fraction of a second late.
const BLUE="304579"
const DEEP="172049"
const NOSE="17112d"
const DUSK="564882"
const SHADOW="282656"
const SNOW="e5f2fc"
const FUR="adbfdc"
const VIO="7160a2"
const MARK="243464"
const TEAL="237ca3"
const EDGE="6bccde"
const ICE="a2f3ff"
var eye=lit("5dfffb",.62)
var glow=lit("c4ffff",.67)
var amber=lit("ffc35a",.54)
var legs=[]
var lids=[]

# Custom low-poly blade with contrasting facets. Local axis points up.
func prism(n,p:Vector3,v:Vector3,r:float,toned=false):
	var q=k.group(n,"Prism",p)
	q.quaternion=Quaternion(Vector3.UP,v.normalized())
	var h=v.length()
	var bright=[ICE,EDGE,TEAL,BLUE,VIO,EDGE] if not toned else [SNOW,FUR,EDGE,TEAL,BLUE,ICE]
	var shade2=[EDGE,TEAL,BLUE,DEEP,DUSK,TEAL]
	var pts=[]
	var top=[]
	var head=Vector3(.14*r,h,.06*r)
	for j in 6:
		var a=TAU*(j-.5)/6.
		var d=Vector3(sin(a),0,cos(a))*r
		pts.append(d*.58)
		top.append(d+Vector3(0,h*(.593+.086*sin(a)),0))
	for j in 6:
		var next=(j+1)%6
		var axis=(pts[j]+pts[next]).normalized()
		var st=_surface()
		k._facet(st,[pts[j],top[j],top[next],pts[next]],axis)
		k._piece(q,Vector3.ZERO,st.commit(),shade(shade2[j]))
		st=_surface()
		k._facet(st,[top[j],head,top[next]],axis+Vector3.UP*.2)
		k._piece(q,Vector3.ZERO,st.commit(),shade(bright[j]))
	return q

func sculpt():
	root.position=Vector3(0,1.314,0)
	var trunk=k.group(root,"Haunches")
	trunk.rotation.x=PI*.5
	loft(trunk,[[-1.209,.131,.163],[-1.041,.409,.392],[-.776,.535,.498],[-.493,.446,.412],[-.152,.37,.385,.032],[.264,.493,.537,.082],[.633,.58,.596,.088],[.967,.49,.548,.041],[1.13,.234,.312,.0]],BLUE,10)
	orb(root,Vector3(0,.228,.048),Vector3(.424,.307,1.143),DEEP,10)
	orb(root,Vector3(0,-.153,.516),Vector3(.492,.428,.589),FUR,10)
	orb(root,Vector3(0,.128,.663),Vector3(.637,.666,.533),DEEP,10)
	for s in SIDES:
		# Dark stripes run under the crystalline mantle.
		for j in 3:
			var d=k.group(root,"Winter coat",Vector3(.384*s,.084,-.696+.315*j))
			d.rotation.y=PI*.5*s
			strip(d,[[s*.206,.294,-.131,.101],[s*.139,.082,.067,.094],[s*.109,-.117,.073,.084],[s*.013,-.37,-.046,0]],MARK,.16,.067)
			lozenge(d,Vector3(.003,.109,.102),.041,.056,EDGE)
		var ruff=part(root,"ruff"+str(s),Vector3(.296*s,.31,.708))
		for j in 4:
			var p=Vector3(.08*s,-.2*j,0)
			var q=Vector3(s*(.448-.038*j),-.04-.22*j,-.47+.039*j)
			var r=q+Vector3(.067*s,-.191,-.234)
			strip(ruff,[[p.x,p.y,.085,.158],[q.x,q.y,q.z,.113],[r.x,r.y,r.z,.0]], [FUR,SNOW,FUR,BLUE][j],.122,.106)
		prism(ruff,Vector3(.119*s,.009,-.056),Vector3(.274*s,.435,-.726),.197)
		prism(ruff,Vector3(.187*s,-.107,-.115),Vector3(.312*s,.083,-.709),.139,true)
		prism(ruff,Vector3(.15*s,.063,-.092),Vector3(.339*s,.256,-.378),.109,true)
		leg(s,true)
		leg(s,false)
	for j in 5:
		prism(root,Vector3(0,.28,.446-.282*j),Vector3(.006,.735-.064*j,-.491),.219-.025*j,j%2==1)
	for s in SIDES:
		strip(root,[[.45*s,.286,1.026,.195],[.348*s,-.1,1.111,.188],[.197*s,-.278,1.067,.132],[.067*s,-.687,.822,.0]],SNOW if s==1 else FUR,.192,.11)
	strip(root,[[0,.157,1.197,.19],[0,-.306,1.109,.147],[0,-.781,.83,.0]],SNOW,.204,.071)
	var tail=part(root,"tail",Vector3(0,.03,-1.014))
	taper(tail,Vector3.ZERO,Vector3(-.062,.34,-.64),.102,.181,BLUE,8)
	var brush=part(tail,"brush",Vector3(-.057,.318,-.607))
	taper(brush,Vector3.ZERO,Vector3(-.105,.559,-.246),.191,.114,DEEP,9)
	prism(brush,Vector3(.014,.23,-.068),Vector3(.066,.71,-.177),.158,true)
	for s in SIDES:
		prism(brush,Vector3(s*.023,.058,-.081),Vector3(s*.245,.541,-.255),.105)
	# Dense winter brush and an underjaw with a visible tongue for the howl.
	orb(brush,Vector3(.0,.206,-.09),Vector3(.176,.417,.208),BLUE).rotation.x=-.42
	for side in SIDES:
		taper(brush,Vector3(.062*side,.093,-.06),Vector3(.206*side,.647,-.208),.139,.0,FUR)
		taper(brush,Vector3(.062*side,.182,-.193),Vector3(.144*side,.794,-.371),.104,.0,SNOW)
	orb(root,Vector3(0,.335,.866),Vector3(.461,.453,.504),FUR,10)
	skull()

func skull():
	var n=part(root,"skull",Vector3(0,.518,.984))
	orb(n,Vector3(0,.008,.0),Vector3(.629,.588,.587),FUR,12)
	orb(n,Vector3(0,.146,-.053),Vector3(.626,.525,.584),BLUE,12)
	orb(n,Vector3(0,.255,.078),Vector3(.536,.361,.472),DEEP)
	for s in SIDES:
		var e=part(n,"ear"+str(s),Vector3(.341*s,.308,-.178))
		face(e,Vector3(0,0,.146),[-.19,.129,.309,.604,.343,.161,.222,-.131,-.118,-.103],DEEP,.254,.079,s)
		face(e,Vector3(0,0,.222),[-.081,.122,.255,.497,.249,.162,.117,.013],VIO,.083,.047,s)
		face(e,Vector3(0,0,.264),[.015,.126,.212,.352,.186,.126,.096,.077],EDGE,.028,.023,s)
		strip(e,[[.269*s,.36,.117,.086],[.321*s,.612,.051,.068],[.376*s,.868,-.186,0]],DEEP,.114,.041)
		strip(e,[[.251*s,.37,.157,.03],[.349*s,.56,.114,.049],[.486*s,.71,.036,.0]],TEAL,.029)
		# Tufted cheeks, dark tear line, and a distinct ice-green iris.
		for j in 3:
			strip(n,[[s*.247,.016-j*.089,.358,.135],[s*(.552+.01*j),.023-.157*j,.289,.153],[s*(.865-.043*j),.159-.266*j,.026,.0]],[BLUE,FUR,SNOW][j],.249,.078)
		var q=k.group(n,"Eye",Vector3(.301*s,.041,.46))
		lids.append(q)
		q.rotation.y=.346*s
		face(q,Vector3(0,0,.068),[-.197,.047,.154,.165,.258,.189,.182,-.056,.07,-.137,-.034,-.178,-.143,-.117],NOSE,.115,.029,s)
		face(q,Vector3(0,0,.099),[-.131,.016,.145,.113,.189,.103,.134,-.035,.065,-.071,-.034,-.103,-.103,-.071],eye,.049,.013,s)
		orb(q,Vector3(.012*s,-.021,.138),Vector3(.025,.084,.022),DEEP,8)
		orb(q,Vector3(-.023,.015,.159),Vector3.ONE*.022,glow,8)
		strip(q,[[-.192*s,.078,.088,.044],[.04*s,.162,.102,.079],[.199*s,.233,.037,.063],[.336*s,.21,-.096,0]],BLUE,.099,.058)
		strip(q,[[-.157*s,-.024,.091,.024],[-.075*s,-.131,.068,.024],[.213*s,-.221,-.022,0]],MARK,.035)
		lozenge(q,Vector3(.216*s,-.116,.009),.037,.054,eye)
		prism(n,Vector3(.163*s,.271,.306),Vector3(.202*s,.332,-.082),.126)
		orb(n,Vector3(.147*s,-.189,.675),Vector3(.175,.147,.318),SNOW,9)
		for j in 3:
			orb(n,Vector3(s*(.161+j*.041),-.165-.026*j,.988-.027*j),Vector3.ONE*.014,TEAL,6)
		taper(n,Vector3(.218*s,-.269,.783),Vector3(.197*s,-.473,.793),.073,.052,SNOW,8)
		taper(n,Vector3(.197*s,-.465,.793),Vector3(.168*s,-.584,.752),.053,.0,ICE,8)
	orb(n,Vector3(0,-.117,.661),Vector3(.175,.195,.314),FUR)
	face(n,Vector3(0,-.079,.982),[-.126,.042,-.066,.071,.066,.071,.125,.042,.076,-.044,0,-.089,-.081,-.044],NOSE,.084,.027)
	lozenge(n,Vector3(0,.293,.536),.083,.176,TEAL)
	lozenge(n,Vector3(0,.293,.567),.046,.128,glow)
	var jaw=part(n,"jaw",Vector3(0,-.233,.193))
	orb(jaw,Vector3(0,-.065,.367),Vector3(.244,.112,.389),NOSE)
	orb(jaw,Vector3(0,-.121,.362),Vector3(.219,.111,.391),FUR)
	orb(jaw,Vector3(0,.015,.434),Vector3(.148,.05,.249),"a74970")
	orb(n,Vector3(0,-.232,.407),Vector3(.239,.135,.258),NOSE)
	taper(jaw,Vector3(0,-.117,.253),Vector3(0,-.358,.213),.13,.0,SNOW,8)


func leg(s,front):
	var n=k.group(base,"Leg")
	var high=Vector3(s*.431,-.04,.624 if front else -.776)
	var foot=Vector3(s*.508,.127,(.976-.242*s) if front else (-.921+.174*s))
	var a=k.group(n,"Upper")
	var b=k.group(n,"Lower")
	var paw=k.group(n,"Snowshoe",foot)
	legs.append([a,b,paw,high,foot,s,front])
	var r=.244 if front else .301
	taper(a,Vector3.ZERO,Vector3.DOWN,r*.98,.142,BLUE,10)
	orb(a,Vector3(0,-.169,0),Vector3(r*1.053,.479,r*1.16),BLUE if front else MARK,10)
	orb(a,Vector3(0,-.937,0),Vector3(.159,.237,.174),DEEP,9)
	taper(b,Vector3.ZERO,Vector3.DOWN,.176,.122,MARK,9)
	taper(b,Vector3.DOWN*.036,Vector3.DOWN*.329,.164,.183,BLUE,9)
	taper(b,Vector3.DOWN*.549,Vector3.DOWN*.649,.136,.147,EDGE,9)
	taper(b,Vector3.DOWN*.657,Vector3.DOWN,.153,.183,FUR,9)
	for j in 2:
		taper(b,Vector3(0,-.531-.17*j,.016),Vector3(0,-.266-.122*j,-.316+.05*j),.117,.007,FUR if j else TEAL,6)
	orb(paw,Vector3(0,.056,.042),Vector3(.249,.167,.29),FUR,9)
	for j in [-1.,0.,1.]:
		var p=Vector3(.124*j,-.019,.232-.074*abs(j))
		orb(paw,p,Vector3(.111,.105,.136),SNOW,8)
		taper(paw,p+IZ*.055,p+Vector3(j*.038,-.079,.23),.057,.0,TEAL,6)

func extend_leg(segment,p,q):
	var d=q-p
	segment.position=p
	segment.basis=Basis(Quaternion(Vector3.DOWN,d.normalized()))*Basis.from_scale(Vector3(1,d.length(),1))

func gait(leg,f,t):
	var up=leg[0]
	var low=leg[1]
	var paw=leg[2]
	var hip=root.transform*leg[3]
	var foot=leg[4]
	var s=leg[5]
	var front=leg[6]
	var jump=wave(f,.352,.515,.549,.701)
	var lead=wave(f,.28,.469,.573,.694)
	var tuck=wave(f,.455,.612,.677,.772)
	var slip=smoothstep(.655,.795,f)
	if front:
		foot+=Vector3(s*.149*jump,lead*.981+jump*.216,lead*.981+.271*slip)
	else:
		foot+=Vector3(s*.064*tuck,.448*jump+.39*tuck,-jump*.501+.313*tuck+.124*slip)
	place_snow(leg,foot,lead*(-.36 if front else .715))

func place_snow(leg,foot,angle):
	var up=leg[0]
	var low=leg[1]
	var paw=leg[2]
	var hip=root.transform*leg[3]
	var s=leg[5]
	var front=leg[6]
	var hock=foot+Vector3(0,.087,-.026)
	var d=hip.distance_to(hock)
	var len1=(.605 if front else .697)
	var len2=(.545 if front else .673)
	var scaleup=maxf(1.,d/(len1+len2-.018))
	len1*=scaleup
	len2*=scaleup
	var x=(len1*len1-len2*len2+d*d)/(2.*d)
	var z=sqrt(maxf(.001,len1*len1-x*x))
	var dir=(hock-hip).normalized()
	var hinge=Vector3(s*.116,0.,-1. if front else 1.).slide(dir).normalized()
	var jointp=hip+dir*x+z*hinge
	extend_leg(up,hip,jointp)
	extend_leg(low,jointp,hock)
	paw.position=foot
	paw.rotation=Vector3(angle,s*.108,.0)

func pose(t:float,f:float):
	var down=wave(f,.018,.236,.322,.435)
	var spring=wave(f,.348,.482,.521,.693)
	var land=wave(f,.566,.716,.766,.994)
	var b=sin(t*2.615)
	at("chest",Vector3(.016*b,.028*b-.302*down+.567*spring-.253*land,-.16*down+.202*spring+.128*land),Vector3(.039+.147*down-.148*spring+.103*land,.035*b,.018*b))
	turn("skull",Vector3(.041+.016*b-.051*down+.102*spring,-.132+.101*cos(t*1.633),-.07+.048*b))
	turn("jaw",Vector3(.027+.021*b+.313*spring+.123*land,0,0))
	for s in SIDES:
		turn("ear"+str(s),Vector3(-.062-.538*down-.584*spring,.017,s*(.042-.072*spring)))
		turn("ruff"+str(s),Vector3(.033*b,.068*b,.067*s*down))
	turn("tail",Vector3(.124+.137*b-.613*spring+.098*land,.561+.41*cos(1.748*t),.198*b))
	turn("brush",Vector3(.078+.17*sin(t*3.)-.346*spring,.344*cos(t*2.1),.29*b))
	for l in legs:gait(l,f,t)
