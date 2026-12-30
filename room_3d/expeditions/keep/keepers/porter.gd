extends "res://room_3d/expeditions/keep/keepers/form.gd"
# A hermit crab that charged off with a bait shop during the spring tide.
const UP=Vector3.UP
const CORNICE="ffae56"
const OX="6a2141"
const SHELL="cc4245"
const BERRY="a32945"
const PINK="f05e4c"
const CORAL="fb8158"
const MILK="ffe5ac"
const TAN="de9665"
const DARK="21192c"
const ROPE="c08155"
const OAK="703743"
const OAR="a25946"
const GABLE="99333c"
const SHINGLE="c8403d"
const RUST="ec613a"
const BEAM="48283b"
const WALL="edbc73"
const SAIL="157779"
const JADE="22b8a4"
const SPRAY="b5f5d9"
var lampmat=lit("ffb12d",.6)
var light=lit("ffe387",.64)
var sparkle=lit("e9ffef",.84)

func sculpt():
	root.position=Vector3(0,1.06,0)
	loft(root,[[-.683,.553,.579,.044],[-.544,.902,.778,.086],[-.351,1.205,.959,.045],[-.184,1.299,1.021,.016],[.079,1.174,1.076,-.015],[.301,1.016,.929,-.084],[.406,.691,.698,-.102]],BERRY,12)
	loft(root,[[-.638,.682,.683,.08],[-.579,.844,.764,.074],[-.31,1.214,.951,.047]],TAN,12)
	loft(root,[[-.357,1.209,.973,.07],[-.287,1.277,.999,.046],[-.165,1.327,1.071,.047]],PINK,12)
	loft(root,[[-.171,1.34,1.088,.036],[-.126,1.343,1.096,.034]],CORAL,12)
	loft(root,[[-.115,1.344,1.092,.037],[.063,1.161,1.037,.025],[.171,1.068,1.013,.013]],SHELL,12)
	orb(root,Vector3(.026,.269,-.559),Vector3(1.197,.814,.94),OX,11)
	for s in SIDES:
		legs(s)
		claw(s)
		eyes(s)
		# Small joints just below the lip.
		strip(root,[[s*.066,-.179,1.126,.064],[s*.168,-.335,1.081,.091],[s*.193,-.419,1.042,.067],[s*.048,-.556,.994,.012]],GABLE,.099,.053)
		for j in 3:
			var p=Vector3(s*(.43+j*.165),-.18-.069*(j%2),1.093-j*.114)
			orb(root,p,Vector3(.061,.045,.063),CORAL,7)
		var f=part(root,"feel"+str(s),Vector3(s*.186,-.062,1.057))
		pipes(f,[Vector3.ZERO,Vector3(.406*s,-.002,.189),Vector3(.738*s,.133,.267),Vector3(1.009*s,.126,.142)],.016,MILK)
	store()

func eyes(s):
	var n=part(root,"eye"+str(s),Vector3(s*.49,-.066,.963))
	var tip=Vector3(.169*s,.495,.162)
	taper(n,Vector3.ZERO,tip,.084,.063,OX,9)
	taper(n,tip*.035,tip*.421,.114,.09,PINK,9)
	orb(n,tip,Vector3(.237,.249,.238),OX,11)
	orb(n,tip+Vector3(0,.002,.073),Vector3(.202,.213,.221),lampmat,13)
	orb(n,tip+Vector3(-.037*s,-.03,.218),Vector3(.121,.142,.099),DARK)
	orb(n,tip+Vector3(-s*.042-.034,.021,.307),Vector3(.039,.044,.031),sparkle,8)
	strip(n,[[s*(-.073),.541,.371,.059],[s*.141,.661,.382,.081],[s*.296,.639,.345,.068],[s*.451,.715,.169,.0]],BERRY,.133,.028)
	strip(n,[[s*.019,.659,.326,.025],[s*.266,.723,.285,.052],[s*.405,.748,.216,.0]],CORAL,.051)

func legs(s):
	for j in 3:
		var n=part(base,"foot"+str(s)+str(j),Vector3((.86+.04*j)*s,.715,-.623+j*.551))
		var y=.535-.118*j
		var x=1.376-.188*j
		var p=Vector3((x-.386)*s,y,-.311+j*.206)
		var q=Vector3(s*x,-.175,.014+.167*j)
		var toe=Vector3((x-.026)*s,-.714,.262+j*.061)
		taper(n,Vector3.ZERO,p,.184,.169,OX,8)
		orb(n,p,Vector3(.209,.202,.216),SHELL,8)
		taper(n,p,q,.194,.099,BERRY,8)
		taper(n,p.lerp(q,.021),p.lerp(q,.712),.214,.13,PINK,8)
		taper(n,p.lerp(q,.718),p.lerp(q,.829),.133,.121,CORAL,8)
		taper(n,p.lerp(q,.917),q,.116,.146,OX,8)
		taper(n,q,q.lerp(toe,.707),.133,.076,BERRY,8)
		taper(n,q.lerp(toe,.603),toe,.091,.005,MILK,8)

func claw(s):
	var n=part(root,"arm"+str(s),Vector3(s*1.001,-.202,.382))
	var end=Vector3(s*.698,.041,.619)
	taper(n,Vector3.ZERO,end,.196,.18,BERRY,9)
	orb(n,end,Vector3(.209,.198,.207),OX,9)
	taper(n,end*.591,end*.889,.211,.229,CORAL,9)
	var palm=part(n,"claw"+str(s),end)
	var big=s<0.
	var w=1.193 if big else .923
	var grip=part(palm,"shell"+str(s))
	grip.scale=Vector3.ONE*w
	orb(grip,Vector3(.148*s,.237,.083),Vector3(.513,.444,.398),BERRY,10)
	orb(grip,Vector3(.151*s,.293,.12),Vector3(.488,.441,.381),SHELL,10)
	strip(grip,[[.436*s,.242,.207,.204],[.53*s,.635,.241,.214],[.506*s,.979,.223,.131],[.191*s,1.192,.173,.016]],PINK,.349,.073)
	strip(grip,[[.546*s,.832,.31,.12],[.454*s,1.043,.266,.101],[.191*s,1.202,.172,.0]],MILK,.222,.043)
	strip(grip,[[.042*s,-.008,.393,.069],[.386*s,.112,.443,.094],[.591*s,.434,.334,.043],[.596*s,.684,.293,.0]],CORAL,.075,.021)
	var thumb=part(grip,"finger"+str(s),Vector3(-.139*s,.494,.105))
	strip(thumb,[[.009*s,-.106,.172,.19],[-.091*s,.137,.191,.163],[-.085*s,.343,.129,.139],[.084*s,.544,.121,.0]],PINK,.295,.081)
	strip(thumb,[[-.09*s,.24,.195,.124],[-.032*s,.413,.147,.107],[.11*s,.574,.133,.0]],MILK,.222,.028)
	taper(grip,Vector3(.455*s,.614,.072),Vector3(.182*s,.798,.026),.134,.001,TAN,5)
	for j in 3:
		taper(grip,Vector3(.489*s,.061+j*.205,.041),Vector3((.689+j*.062)*s,.186+j*.226,.03),.142,.003,SHELL,6)
	if big:
		var badge=k.group(grip,"Starfish",Vector3(.061*s,.33,.501))
		star(badge,Vector3.ZERO,.253,MILK,5).rotation.z=.24
		star(badge,IZ*.016,.197,"ff9763",5).rotation.z=.24
		orb(badge,Vector3(.0,0,.037),Vector3.ONE*.044,WALL,7)
	else:
		for i in 3:orb(grip,Vector3(.05+s*(.106*i),.226+.092*i,.485),Vector3.ONE*(.052-.011*i),MILK,7)

func store():
	var n=part(root,"shop",Vector3(0,.156,-.323))
	n.rotation.z=-.093
	# Broken decking, boat rope and a small striped awning.
	box(n,Vector3(0,.087,0),Vector3(2.25,.217,1.856),BEAM,.048)
	box(n,Vector3(0,.177,0),Vector3(2.357,.083,1.965),OAR,.027)
	for s in SIDES:
		for j in 3:
			var p=Vector3((1.14+.062*j)*s,.144,-.499+j*.536)
			box(n,p,Vector3(.237,.086,.393),OAK if j%2 else OAR,.015).rotation.z=s*(.088*j-.116)
	box(n,Vector3(0,.711,0),Vector3(1.691,1.144,1.464),WALL,.042)
	for j in 6:
		box(n,Vector3(0,.281+j*.183,.738),Vector3(1.682,.018,.046),TAN,.006)
	for s in SIDES:
		for back in SIDES:
			box(n,Vector3(.813*s,.779,.714*back),Vector3(.132,1.21,.134),OAK,.021)
			box(n,Vector3(.813*s,.301,.714*back),Vector3(.165,.217,.166),OAR,.019)
		var win=k.group(n,"Port",Vector3(.866*s,.783,.0))
		win.rotation.y=s*PI*.5
		box(win,Vector3.ZERO,Vector3(.672,.709,.11),OAK,.024)
		box(win,IZ*.058,Vector3(.566,.603,.072),lampmat,.021)
		box(win,IZ*.11,Vector3(.05,.608,.051),BEAM,.012)
		box(win,IZ*.11,Vector3(.578,.044,.048),BEAM,.012)
		pipes(n,[Vector3(.832*s,1.201,-.028),Vector3(1.174*s,.162,.151),Vector3(1.121*s,-.372,.059)],.039,ROPE)
		box(n,Vector3(.962*s,1.283,0),Vector3(.33,.119,1.81),OAK,.026)
	face(n,Vector3(0,1.249,.714),[-.94,-.011,.0,.744,.951,-.011],WALL,1.438)
	for s in SIDES:
		var attic=k.group(n,"Gable")
		attic.rotation.z=-s*.609
		box(attic,Vector3(.68*s,1.515,0).rotated(IZ,s*.609),Vector3(1.593,.147,1.83),BEAM,.034)
		for j in 4:
			var p=Vector3((1.041-.296*j)*s,1.345+.213*j,0.)
			for q in 5:
				var m=box(n,p+IZ*((q-2)*.383),Vector3(.467,.123,.398),[GABLE,SHINGLE,RUST,SHINGLE][(j+q)%4],.027)
				m.rotation.z=-s*.515
			box(n,p+IZ*.954,Vector3(.464,.107,.062),[GABLE,SHINGLE][j%2],.023).rotation.z=-s*.575
		stick(n,Vector3(0,2.057,1.004),Vector3(1.194*s,1.211,1.004),.056,CORNICE,8)
	stick(n,Vector3(0,2.112,-1.021),Vector3(0,2.112,1.012),.123,GABLE,8)
	var eye=Vector3(0,1.547,.787)
	drum(n,eye,.243,.084,OAK,IZ,16)
	drum(n,eye+IZ*.05,.177,.048,light,IZ,16)
	ring(n,eye+IZ*.084,.193,.019,GOLD)
	star(n,eye+IZ*.11,.124,OAK,5)
	var chimney=Vector3(-.618,1.904,-.358)
	box(n,chimney,Vector3(.282,.854,.321),BEAM,.031)
	for j in 3:
		box(n,chimney+UP*(.092+j*.108),Vector3(.284,.091,.327),OAR,.014)
	box(n,chimney+UP*.442,Vector3(.371,.174,.391),WALL,.033)
	box(n,chimney+UP*.533,Vector3(.223,.012,.23),DARK)
	counter(n)


func counter(n):
	box(n,Vector3(0,.777,.778),Vector3(1.243,.716,.081),BEAM,.024)
	box(n,Vector3(0,.777,.833),Vector3(1.114,.61,.041),DARK,.02)
	box(n,Vector3(0,.451,.948),Vector3(1.398,.086,.46),OAR,.017)
	for s in SIDES:
		var gate=part(n,"hatch"+str(s),Vector3(.563*s,.778,.873))
		for j in 4:
			box(gate,Vector3((-s)*(.078+.134*j),0.,0),Vector3(.133,.615,.064),[JADE,SAIL][j%2],.019)
		box(gate,Vector3(-.275*s,-.16,.038),Vector3(.53,.067,.059),BEAM,.02)
		var emblem=k.group(gate,"Fish",Vector3(-.28*s,.061,.049))
		orb(emblem,Vector3.ZERO,Vector3(.119,.078,.032),MILK,8)
		face(emblem,IZ*.024,[.09,.0,.207,.09,.207,-.083],MILK,.02,.003,-s)
		orb(emblem,Vector3(.062*s,.009,.033),Vector3.ONE*.017,DARK)
	for j in range(-3,4):
		var c=JADE if j%2==0 else MILK
		var p=Vector3(.243*j,1.184,.986)
		box(n,p,Vector3(.244,.051,.64),c,.017).rotation.x=.365
		box(n,p+Vector3(0,-.167,.294),Vector3(.242,.119,.044),c,.016)
		drum(n,p+Vector3(0,-.207,.292),.12,.043,c,IZ,10)
	# One brass weathervane holding a pink fish.
	var post=Vector3(.55,2.176,.062)
	stick(n,post-UP*.621,post+UP*.441,.023,OAK)
	orb(n,post+UP*.419,Vector3.ONE*.065,GOLD)
	var mark=part(n,"fish",post+UP*.192)
	orb(mark,Vector3(-.022,0,0),Vector3(.264,.126,.073),PINK)
	face(mark,Vector3(0,0,.027),[.126,0,.362,.154,.317,.019,.351,-.133],SHELL,.062,.014)
	face(mark,Vector3(0,0,.0),[-.12,.061,-.017,.206,.076,.064],GABLE,.071,.011)
	orb(mark,Vector3(-.143,.019,.064),Vector3.ONE*.036,DARK)
	lozenge(mark,Vector3(.009,0,.077),.036,.074,MILK)
	orb(mark,Vector3(-.149,.022,.097),Vector3.ONE*.012,light)

func jaw_points(s):
	# The two ivory tips in claw(). Their global transforms include the
	# moving thumb, carapace, lunge, articulated arm and body lean.
	return [joint["shell"+str(s)].to_global(Vector3(.191*s,1.202,.172)),
			joint["finger"+str(s)].to_global(Vector3(.11*s,.574,.133))]

func strike_pose(b):
	var s=b.active_claw
	if s==0.:return
	var active=joint["arm"+str(s)]
	var claw_arm=joint["claw"+str(s)]
	var finger=joint["finger"+str(s)]
	var raise=b.clamp_open
	var snap=b.lunge
	var ready=b.data.pressure
	var braced=ready*(1.-snap)
	root.rotation.x+=.108*snap
	root.rotation.y-=s*.138*ready
	root.position.y-=.123*ready
	joint.shop.rotation.z+=s*.088*snap
	joint["arm"+str(-s)].rotation.x+=.312*ready
	active.rotation.x-=.614*braced
	active.rotation.y+=.337*braced*s
	active.rotation.z+=.331*s*braced
	finger.rotation.z=lerpf(finger.rotation.z,s*(-.402+1.71*raise),ready)
	if snap<=.0001:return
	var direction=b.data.axis
	var transverse=Vector3.UP.cross(direction)
	var size=base.scale.x*(1.193 if s<0. else .923)
	var wrist=b.data.contact+Vector3.UP*(1.402+.158*raise)
	wrist-=direction*1.099*size+transverse*s*.149*size
	var current=claw_arm.global_position-active.global_position
	var delta=wrist-active.global_position
	var target=current.lerp(delta,snap)
	if current.length()<.02 or target.length()<.02:return
	var bent=(Quaternion(current.normalized(),target.normalized())*active.global_basis.get_rotation_quaternion()).normalized()
	var rest=claw_arm.global_basis.get_rotation_quaternion()
	# Point the claw forward, like a pair of shears. Its grip keeps its
	# own absolute size as the two arm segments reach out.
	var guide=Quaternion(Vector3.UP,b.heading)*Quaternion(Vector3.RIGHT,1.576-.217*raise)
	active.global_basis=Basis(bent).scaled(Vector3.ONE*base.scale.x*clampf(target.length()/current.length(),.51,1.87))
	claw_arm.global_basis=Basis(rest.slerp(guide,snap)).scaled(Vector3.ONE*base.scale.x)

func pose(t:float,f:float):
	var open=wave(f,.047,.314,.753,.903)
	var thrust=wave(f,.259,.376,.684,.821)
	var punch=thrust*(.5+.5*cos((f-.388)*TAU/.133))
	var rest=sin(2.44*t)
	at("chest",Vector3(.047*rest,.048*rest+.199*open-.161*punch,.098*open-.11*punch),Vector3(-.085*open+.034*punch,.059*cos(t*1.52),.024*rest))
	turn("shop",Vector3(-.061*punch,.027*open,.036*rest+.069*open-.118*punch))
	turn("fish",Vector3(.03,.431*sin(t*3.15),.04*cos(t*2.4)))
	for s in SIDES:
		turn("hatch"+str(s),Vector3(0,s*2.367*open,0))
		turn("eye"+str(s),Vector3(.079*rest+.156*punch,-.056*s,-.056*rest-.211*s*open))
		turn("feel"+str(s),Vector3(.14*sin(t*3.+s)+.12*open,0,.184*rest))
		turn("arm"+str(s),Vector3(.058*rest-.256*open+.128*punch,.056*rest,.044*s+.062*s*sin(3.22*t+s)+.136*s*open))
		turn("claw"+str(s),Vector3(.148*rest+.058*punch,.057*s,.152*s-.158*s*open))
		turn("finger"+str(s),Vector3(.044*rest,-.071*s,s*(.224+.172*sin(t*3.+s)-.334*punch)))
		for j in 3:
			turn("foot"+str(s)+str(j),Vector3(0,.021*sin(t*2.214+j+s),0))
