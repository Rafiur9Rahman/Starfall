extends "res://room_3d/expeditions/keep/keepers/form.gd"
# Vellum: a living atlas, hatched from a book abandoned in the root stacks.
const INK="191735"
const PLUM="422a59"
const PINE="15505a"
const FIR="157365"
const LEAF="47aa74"
const SAP="92ce69"
const GREEN="308473"
const DUSK="65417a"
const PAPER="f5dfac"
const PAGE="fff0c5"
const EDGE="d3985a"
const WALNUT="743952"
const WAX="cb3550"
const WINE="882143"
var glow=lit("caff87",.45)
var pearl=lit("fff4be",.39)
var berry=lit("ff8863",.34)
var dark="15152b"

func sculpt():
	root.position=Vector3(0,1.88,0)
	# The spine is a jewel beetle abdomen. Its cover opens on two distinct hinges.
	loft(root,[[-.82,.052,.065,-.231],[-.61,.181,.16,-.135],[-.26,.225,.23,-.06],[.18,.257,.25],[.31,.136,.138]],INK)
	for j in 3:
		var y=-.262-j*.153
		var rho=.228-j*.022
		loft(root,[[y-.16,rho*.809,rho*.83,-.061-j*.061],[y-.023,rho,rho,-.028-j*.061]],[PINE,GREEN,LEAF][j])
		orb(root,Vector3(.0,y-.079,rho-j*.061-.046),Vector3(.043,.05,.028),glow)
	orb(root,Vector3(0,-.823,-.239),Vector3(.055,.087,.056),glow)
	for s in SIDES:
		upper(s)
		lower(s)
		# Hooked golden feet holding a pair of seed quills.
		for j in 3:
			var a=Vector3(s*.127,-.167-j*.116,.075-j*.04)
			var b=a+Vector3(s*(.272-j*.045),-.05-j*.014,.116)
			var c=b+Vector3(-s*.037,-.149,.144)
			taper(root,a,b,.046,.035,INK)
			taper(root,b,c,.038,.024,INK)
			taper(root,c,c+Vector3(-s*.062,-.037,.051),.031,.0,GOLD)
	# Ruff of pine shoots and parchment.
	orb(root,Vector3(0,.027,.078),Vector3(.433,.217,.339),SAP)
	for j in 11:
		var angle=TAU*j/11.
		var f=k.group(root,"Ruff",Vector3(.257*sin(angle),-.019,.074+.195*cos(angle)))
		f.rotation.y=angle
		strip(f,[[0,.152,.02,.052],[0,.025,.191,.142],[-.019,-.14,.154,.094],[.024,-.258,.119,0]],[SAP,"bee17d","e8df92"][j%3],.108,.058)
	star(root,Vector3(0,-.08,.476),.127,GOLD)
	star(root,Vector3(0,-.076,.491),.077,pearl)
	head()

func head():
	var h=part(root,"head",Vector3(0,.292,.232))
	orb(h,Vector3(0,.0,-.046),Vector3(.44,.377,.37),PINE,14)
	orb(h,Vector3(0,-.051,.051),Vector3(.389,.297,.322),INK,14)
	for s in SIDES:
		var loc=Vector3(s*.207,-.029,.269)
		orb(h,loc,Vector3(.158,.207,.105),GREEN).rotation.z=-s*.22
		orb(h,loc+IZ*.047,Vector3(.137,.176,.086),dark)
		orb(h,loc+Vector3(-s*.014,-.008,.088),Vector3(.084,.127,.052),glow).rotation.z=-s*.27
		orb(h,loc+Vector3(-s*.021,.014,.123),Vector3(.045,.102,.026),INK)
		orb(h,loc+Vector3(-.042,.071,.149),Vector3.ONE*.029,pearl,8)
		taper(h,Vector3(.076*s,-.188,.317),Vector3(.025*s,-.277,.329),.054,.007,PAPER)
		strip(h,[[s*.112,.145,.268,.098],[s*.236,.165,.294,.061],[s*.396,.283,.137,0]],LEAF,.111,.044)
		for j in 2:
			strip(h,[[s*.313,.032-j*.086,.082,.062],[s*.41,.07-j*.11,.032,.091],[s*.557,.147-j*.141,-.025,0]],GREEN if j else LEAF,.122,.034)
		var q=part(h,"quill"+str(s),Vector3(.14*s,.235,-.012))
		var verts=[Vector3(0,0,0),Vector3(.094*s,.228,.074),Vector3(.281*s,.461,.154),Vector3(.512*s,.624,.109)]
		pipes(q,verts,.018,GOLD)
		for j in 6:
			var at=Vector3(.095*s,.228,.067).lerp(verts[-1],float(j)/6.)
			var len=.133+.091*sin((j+1)*.556)
			taper(q,at,at+Vector3(s*(.02+j*.021),len,.0),.041,.005,[FIR,LEAF,SAP][j/2],6)
		lozenge(q,verts[-1],.049,.086,glow)
	lozenge(h,Vector3(0,.155,.287),.069,.108,GOLD)
	lozenge(h,Vector3(0,.156,.318),.04,.066,pearl)
	strip(h,[[0,.219,.129,.132],[-.043,.345,.147,.104],[.032,.517,-.017,.0]],FIR,.135,.036)

func upper(s):
	var w=part(root,"leaf"+str(s),Vector3(.166*s,.04,-.068))
	# Stiff green book cover, a stitched border and offset leaves of paper.
	var border=[.006,.024,.37,.588,1.063,1.179,1.76,1.483,2.375,1.531,2.197,1.11,2.241,.958,1.961,.454,1.977,.276,1.586,-.16,.857,-.37,.257,-.283]
	face(w,Vector3.ZERO,border,INK,.109,0,s)
	pipes(w,[Vector3(.12*s,.061,.022),Vector3(.431*s,.557,.022),Vector3(1.079*s,1.131,.022),Vector3(1.772*s,1.434,.022),Vector3(2.303*s,1.482,.022)],.032,GOLD)
	var leaf=[.082,-.074,.457,.508,1.063,1.047,1.789,1.372,2.185,1.404,2.013,.967,1.947,.576,1.768,.219,1.544,-.107,.869,-.283,.185,-.219]
	face(w,Vector3(0,0,.031),leaf,FIR,.058,0,s)
	var closed=k.group(w,"Bound cover",-IZ*.114)
	closed.rotation.y=PI
	face(closed,Vector3.ZERO,leaf,"216651",.032,0.,-s)
	for j in 2:
		var pts=[]
		for n in range(0,leaf.size(),2):
			var x=lerpf(leaf[n],1.128,float(j)*.145)
			var y=lerpf(leaf[n+1],.496,float(j)*.145)
			pts.append(Vector3(-s*x,y,.029))
		pts.append(pts[0])
		pipes(closed,pts,.016 if j==0 else .011,GOLD,5)
	var seal=k.group(closed,"Spire",Vector3(-s*1.234,.49,.05))
	ring(seal,Vector3.ZERO,.343,.024,EDGE)
	ring(seal,Vector3.ZERO,.302,.009,"ffe299")
	star(seal,IZ*.051,.279,GOLD,5)
	lozenge(seal,IZ*.077,.086,.12,WINE)
	for j in 2:star(closed,Vector3(-s*(.661+1.119*j),.167+.772*j,.072),.103,GOLD)
	for j in 3:
		var x=1.978-j*.149
		var y=1.304-.148*j
		var t=.05+j*.027
		var col=[EDGE,"d5b87a",PAPER][j]
		var page=[.08,-.068,.393,.459,.924,.935-.068*j,1.374,1.133-.13*j,x,y,x-.127,y-.395,x-.142,y-.733,1.431-.137*j,.183-.062*j,1.087,-.085-.061*j,.497,-.182,.122,-.18]
		face(w,Vector3(0,0,t),page,col,.03,0,s)
		pipes(w,[Vector3(s*(.233+j*.026),.052,t+.012),Vector3(s*.52,.421,t+.013),Vector3(s*.935,.921-.066*j,t+.012),Vector3(s*1.378,1.125-.127*j,t+.012),Vector3(s*x,y,t+.012)],.011,EDGE)
	# Ink on a turning page. A rust-red seal pins up each corner.
	for j in 5:
		var u=Vector3((.684+j*.079)*s,.462-j*.079,.124)
		var v=Vector3((1.382-.025*j)*s,.824-j*.098,.124)
		for m in 2:
			var aa=.029*sin(m*13.+j)+.52
			stick(w,u.lerp(v,.0 if not m else aa+.064),u.lerp(v,aa if not m else 1.),.009,"986146",6)
	face(w,Vector3(0,0,.132),[.086,.038,.735,.251,.542,-.082,.202,-.162],LEAF,.04,.018,s)
	var badge=k.group(w,"Red wax",Vector3(1.477*s,.282,.141))
	drum(badge,Vector3.ZERO,.274,.043,WINE,IZ,12)
	drum(badge,IZ*.04,.245,.057,WAX,IZ,12)
	ring(badge,IZ*.081,.185,.017,"ec7454",TAU,0.,16)
	star(badge,IZ*.102,.142,GOLD,5)
	lozenge(badge,IZ*.134,.045,.067,pearl)
	strip(w,[[s*1.444,.237,.138,.107],[s*1.427,-.065,.149,.103],[s*1.353,-.419,.148,0]],WAX,.035)
	strip(w,[[s*1.52,.234,.141,.083],[s*1.603,.004,.12,.078],[s*1.746,-.252,.113,0]],WINE,.04)
	for j in 4:
		lozenge(w,Vector3((1.804+.124*j)*s,.301+j*.274,.068),.047,.075,glow if not j%2 else GOLD)

func lower(s):
	var w=part(root,"tail"+str(s),Vector3(.165*s,-.082,-.165))
	face(w,Vector3.ZERO,[.015,.021,1.126,.182,1.574,-.115,1.814,-.525,1.783,-1.031,1.424,-.898,1.159,-1.149,.831,-.944,.468,-1.138,.133,-.532],INK,.066,.088,s)
	face(w,Vector3(0,0,.075),[.081,-.068,.946,.053,1.503,-.198,1.716,-.512,1.714,-.927,1.404,-.786,1.162,-1.033,.801,-.829,.472,-1.029,.176,-.496],FIR,.069,.067,s)
	strip(w,[[.204*s,-.102,.133,.046],[.857*s,-.324,.146,.218],[1.361*s,-.498,.122,.13],[1.684*s,-.857,.119,0]],SAP,.045)
	strip(w,[[.348*s,-.232,.161,.044],[.986*s,-.445,.191,.126],[1.339*s,-.541,.134,0]],PAPER,.035)
	strip(w,[[.209*s,-.183,.144,.058],[.578*s,-.448,.187,.088],[.786*s,-.783,.158,.071],[.996*s,-1.315,.046,.084],[.857*s,-1.636,-.06,.011]],WAX,.057,.02)
	pipes(w,[Vector3(.287*s,-.27,.229),Vector3(.557*s,-.451,.224),Vector3(.798*s,-.789,.203),Vector3(.991*s,-1.307,.088),Vector3(.859*s,-1.598,-.03)],.012,GOLD)
	lozenge(w,Vector3(.94*s,-1.288,.115),.077,.134,GOLD)
	for j in 3:
		lozenge(w,Vector3((1.081+.243*j)*s,-.769+j*.056,.185),.042,.071,glow)

func pose(t:float,f:float):
	var draw=wave(f,.04,.346,.403,.556)
	var fan=wave(f,.377,.52,.57,.89)
	var flap=sin(5.36*t)
	at("chest",Vector3(.054*sin(t*2.41),.083*sin(3.785*t)+.327*draw-.096*fan,.103*fan),Vector3(.074+.224*fan-.166*draw,.09*sin(1.7*t),.063*sin(t*2.)))
	turn("head",Vector3(-.02-.124*draw+.079*fan,-.148*cos(t*1.6),.123*sin(2.3*t)))
	for s in SIDES:
		turn("leaf"+str(s),Vector3(.048,s*(.186+.241*flap-.125*draw+.803*fan),s*(.006+.054*flap+.213*draw-.092*fan)))
		turn("tail"+str(s),Vector3(.058+.105*cos(t*3.6),s*(.364+.154*sin(t*5.36-.9)+.11*draw+.37*fan),s*(.051+.065*flap+.083*draw)))
		turn("quill"+str(s),Vector3(-.038+.181*fan,.012,s*(.077*flap-.21*draw)))
