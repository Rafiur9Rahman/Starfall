extends "res://room_3d/expeditions/keep/keepers/form.gd"
const JADE="207971"
const TEAL="185059"
const VEL="322345"
const SHADE="10142d"
const INK="0d1022"
const LIME="2bf397"
const MINT="67d3a7"
const ROSE="a42e5b"
const GILT="ffc969"
var fire=lit("25f59a",.9)
var soul=lit("b9ffda",1.08)

func sculpt():
	# Long hollow coat, double row of swallowtails.
	loft(root,[[.53,.335,.248,-.185],[1.26,.21,.17,-.015],[1.78,.32,.205],[1.94,.13,.15]],SHADE)
	loft(root,[[.58,.35,.245,-.16],[1.27,.227,.18],[1.41,.251,.197]],VEL)
	for s in SIDES:
		var skirt=part(root,"tail"+str(s),Vector3(0,1.38,0))
		strip(skirt,[[.13*s,-.01,-.115,.088],[.39*s,-.60,-.28,.18],[.67*s,-1.01,-.275,.115],[.94*s,-1.07,-.195,0]],ROSE,.065,.04)
		strip(skirt,[[.15*s,0,0,.13],[.28*s,-.45,-.05,.218],[.48*s,-.79,.055,.19],[.56*s,-1.24,.067,.001]],TEAL,.06,.08)
		strip(skirt,[[.16*s,.015,.086,.11],[.259*s,-.43,.12,.138],[.448*s,-.74,.163,.123],[.735*s,-.967,.204,0]],JADE,.052,.036)
		pipes(skirt,[Vector3(.054*s,0,.135),Vector3(.122*s,-.41,.16),Vector3(.335*s,-.79,.23),Vector3(.733*s,-.966,.207)],.012,GOLD)
		lozenge(skirt,Vector3(.382*s,-.675,.222),.04,.073,MINT)
		strip(skirt,[[.11*s,-.01,.143,.098],[.13*s,-.55,.242,.12],[.21*s,-1.06,.171,0]],"28234a",.038)
	loft(root,[[1.23,.217,.193],[1.54,.276,.217],[1.809,.41,.228],[1.94,.205,.165]],TEAL)
	loft(root,[[1.261,.249,.203],[1.345,.263,.216]],"5c3544")
	loft(root,[[1.29,.265,.215],[1.321,.265,.216]],GOLD)
	lozenge(root,Vector3(0,1.298,.209),.099,.094,GOLD)
	lozenge(root,Vector3(0,1.298,.246),.056,.060,JADE)
	face(root,Vector3(0,1.30,.224),[-.137,-.015,.137,-.015,.105,-.595,0,-.756,-.108,-.595],INK,.05,.045)
	pipes(root,[Vector3(-.098,.709,.247),Vector3(0,.567,.25),Vector3(.098,.709,.247)],.012,GOLD)
	star(root,Vector3(0,.814,.278),.094,GOLD)
	for s in SIDES:
		var tail=part(root,"stream"+str(s),Vector3(.19*s,1.87,-.22))
		strip(tail,[[0.,0,0,.084],[.28*s,.406,-.10,.112],[.59*s,.68,-.15,.075],[.73*s,.87,-.151,.001]],"30535d",.068,.044)
		strip(tail,[[.51*s,.57,-.176,.044],[.768*s,.48,-.275,.053],[.847*s,.24,-.327,.06],[.802*s,.02,-.4,.043],[.821*s,-.143,-.355,0]],ROSE,.039,.008)
		lozenge(tail,Vector3(.583*s,.67,-.078),.058,.117,GOLD)
		lozenge(tail,Vector3(.583*s,.67,-.043),.032,.072,fire)
		face(root,Vector3(0,1.625,.218),[.012,.003,.4,.47,.273,-.052,.1,-.29],JADE,.112,.066,s)
		pipes(root,[Vector3(.038*s,1.345,.237),Vector3(.09*s,1.572,.268),Vector3(.396*s,2.083,.24)],.019,GOLD)
		# A curved epaulette made of three leaves.
		orb(root,Vector3(.354*s,1.792,-.01),Vector3(.229,.176,.237),"153742")
		for j in 3:
			var h=1.886-.088*j
			strip(root,[[.222*s,h,.164,.064],[.455*s,h+.015,.18,.095],[s*(.714-.055*j),h-.113,.087,0]],[MINT,"228777",TEAL][j],.175,.046)
		lozenge(root,Vector3(.412*s,1.84,.246),.061,.093,GOLD)
	orb(root,Vector3(0,1.964,0),Vector3(.4,.149,.345),ROSE)
	orb(root,Vector3(0,1.899,.053),Vector3(.421,.11,.32),"761c48").rotation.z=-.21
	for j in 3:
		var r=.139-j*.023
		face(root,Vector3(0,1.78-j*.107,.353-j*.035),[-r,.034,r,.034,r*.68,-.107,0,-.164,-r*.68,-.107],IV,.045,.031)
	lozenge(root,Vector3(0,1.837,.403),.098,.106,GOLD)
	lozenge(root,Vector3(0,1.837,.435),.053,.077,fire)
	hood()
	arms()
	lanterns_on_back()

# Four folded lights, each on its own gilt bracket. The lights open out from
# behind the coat. Their sockets are also the actual spirit launch origins.
func lanterns_on_back():
	for i in 4:
		var s=-1. if i%2==0 else 1.
		var socket=part(root,"beacon"+str(i),Vector3(.18*s,1.64,-.29))
		loft(socket,[[-.246,.008,.008],[-.136,.127,.127],[-.104,.124,.124]],GOLD,6)
		loft(socket,[[.14,.163,.163],[.184,.163,.163],[.245,.063,.063]],TEAL,6)
		loft(socket,[[.137,.172,.172],[.159,.176,.176]],GOLD,6)
		lozenge(socket,Vector3(0,.264,0),.041,.094,GILT)
		for j in 4:
			var edge=Vector3(sin(j*PI*.5+.785),0.,cos(j*PI*.5+.785))
			pipes(socket,[edge*.104-Vector3.UP*.122,edge*.143,edge*.148+Vector3.UP*.146],.013,VEL)
		var heart=part(socket,"wick"+str(i))
		lozenge(heart,Vector3.ZERO,.112,.187,fire)
		star(heart,Vector3(0,0,.077),.064,soul)

func fan(spread,t,dead):
	var light=joint.flame
	joint.lamp.visible=dead<.26
	light.visible=dead<.14
	light.scale*=1.-dead*.9
	for i in 4:
		var s=-1. if i%2==0 else 1.
		var near=i<2
		var open=smoothstep(.0 if near else .19,.794 if near else 1.,spread)
		var tag="beacon"+str(i)
		at(tag,Vector3(s*(.535 if near else 1.067),(.993 if near else .549)+.056*sin(t*4.+i),-.089)*open,Vector3(.061,t*.49,.12*s*open))
		var shutter=joint[tag]
		shutter.visible=open>.02
		shutter.scale=Vector3.ONE*maxf(.008,open)
		joint["wick"+str(i)].scale=Vector3.ONE*(.944+.056*cos(t*11.+i))

func hood():
	var h=part(root,"hood",Vector3(0,2.31,.03))
	loft(h,[[-.333,.318,.296],[-.19,.422,.372],[.124,.447,.408],[.338,.297,.286,-.049],[.47,.112,.112,-.121],[.49,.023,.02,-.132]],"152e44",12)
	orb(h,Vector3(0,-.029,.178),Vector3(.388,.362,.226),GOLD,14)
	orb(h,Vector3(0,-.032,.217),Vector3(.36,.337,.202),INK,14)
	ring(h,Vector3(0,.096,-.142),.54,.025,GOLD,TAU,0.,36)
	ring(h,Vector3(0,.096,-.142),.484,.016,"319486",PI,0.,24)
	for j in 7:
		if j==3:continue
		var theta=PI*float(j)/6.
		var uv=Vector3(cos(theta),sin(theta),0)
		lozenge(h,Vector3(0,.096,-.141)+uv*.547,.035,.084 if j%2 else .061,fire if j%2 else GOLD).rotation.z=theta-PI*.5
	for s in SIDES:
		# Half-porcelain veil and tear-drop eyes.
		face(h,Vector3(0,.003,.43),[.0,.209,.151,.24,.294,.173,.344,.047,.301,-.085,.191,-.213,0,-.304],"e8d7ae",.171,.04,s)
		face(h,Vector3(0,0,.479),[.059,.084,.155,.139,.252,.132,.248,.017,.154,-.127,.087,-.059],SHADE,.024,.018,s)
		orb(h,Vector3(.156*s,.021,.511),Vector3(.034,.075,.024),fire).rotation.z=-.183*s
		lozenge(h,Vector3(.162*s,-.127,.492),.015,.053,"b57850")
		strip(h,[[.31*s,.154,.162,.067],[.39*s,-.038,.14,.076],[.342*s,-.317,.155,.07],[.404*s,-.412,.16,0]],JADE,.235,.026)
		lozenge(h,Vector3(.347*s,-.112,.38),.027,.122,GOLD)
		lozenge(h,Vector3(.347*s,-.254,.38),.024,.047,fire)
	face(h,Vector3(0,.09,.486),[-.04,.061,0,.109,.04,.061,0,-.236],"c69c58",.049,.023)
	# A broken crown and a small, detached lamp-wick.
	face(h,Vector3(0,.335,.313),[0,-.169,-.229,-.126,-.37,-.023,-.161,-.038,0,.242,.161,-.038,.37,-.023,.229,-.126],GOLD,.125)
	lozenge(h,Vector3(0,.38,.343),.155,.244,TEAL)
	lozenge(h,Vector3(0,.38,.374),.092,.158,fire)
	star(h,Vector3(0,.379,.412),.081,soul)
	lozenge(h,Vector3(0,.755,.155),.046,.084,fire)


func arms():
	for s in SIDES:
		var a=part(root,"arm"+str(s),Vector3(.397*s,1.75,0))
		var e=Vector3(.191*s,-.324,.02)
		var q=Vector3(.515,.032,.39) if s>0. else Vector3(-.622,-.569,.636)
		taper(a,Vector3.ZERO,e,.11,.093,"272443")
		taper(a,e,q,.105,.16,"221d39")
		if s<0:
			var mid=e.lerp(q,.48)
			for kappa in [-1.,1.]:
				var shift=Vector3(.105*kappa,.127,0)
				pipes(a,[e,mid+shift,q],.023,fire)
			taper(a,e.lerp(q,.21),e.lerp(q,.31),.132,.151,GILT)
			taper(a,e.lerp(q,.635),e.lerp(q,.73),.153,.157,JADE)
			lozenge(a,mid+Vector3(0,.037,.164),.064,.117,soul)
		var l=(q-e).normalized()
		taper(a,q-l*.093,q-l*.058,.172,.177,JADE)
		taper(a,q-l*.058,q,.177,.19,GOLD)
		taper(a,q,q+l*.077,.138,.092,IV,8)
		var palm=q+l*.105
		orb(a,palm,Vector3(.113,.104,.088),"302437")
		for i in 3:
			var p=palm+Vector3((i-1)*.067,0.,.041)
			var bend=p+Vector3(.014*s,-.071,.063)
			taper(a,p,bend,.039,.035,IV,7)
			taper(a,bend,bend+Vector3(.04*s,-.06-.017*(1-i*i),-.032),.036,.011,IV,7)
		if s>0.:
			var f=palm+Vector3(.122,.012,0)
			pipes(a,[palm+Vector3(-.144,.095,-.01),palm,f,f+Vector3(.069,-.041,0)],.029,GOLD)
			var lantern=part(a,"lamp",f+Vector3(.068,-.041,0))
			lantern_body(lantern)
		else:
			var spark=part(a,"mote",palm+Vector3(-.123,.22,.127))
			lozenge(spark,Vector3.ZERO,.055,.106,fire)
			star(spark,Vector3(.078,.093,0),.031,soul)

func lantern_body(l):
	ring(l,Vector3(0,-.089,0),.083,.023,GOLD)
	loft(l,[[-.369,.291,.291],[-.332,.297,.297],[-.231,.135,.135],[-.169,.084,.084]],"2e2842",8)
	loft(l,[[-.386,.302,.302],[-.348,.301,.301]],GOLD,8)
	loft(l,[[-.232,.126,.126],[-.195,.118,.118]],GOLD,8)
	for i in 6:
		var a=i*PI/3.+PI/6.
		var p=Vector3(sin(a),0,cos(a))
		pipes(l,[p*.248-Vector3.UP*.376,p*.29-Vector3.UP*.528,p*.216-Vector3.UP*.856],.025,"352b48")
		orb(l,p*.289-Vector3.UP*.536,Vector3.ONE*.038,GOLD)
		pipes(l,[p*.262-Vector3.UP*.339,p*.116-Vector3.UP*.231],.013,GOLD)
	loft(l,[[-1.,.061,.061],[-.90,.203,.203],[-.844,.25,.25]],"343351",8)
	loft(l,[[-.878,.249,.249],[-.832,.256,.256]],GOLD,8)
	lozenge(l,Vector3(0,-1.03,0),.064,.139,GOLD)
	var f=part(l,"flame",Vector3(0,-.671,0))
	loft(f,[[-.163,.046,.048],[-.091,.147,.142],[.012,.139,.132],[.106,.079,.073,0,.043],[.253,.002,.001,0,-.023]],fire,8)
	lozenge(f,Vector3(0,-.04,.15),.058,.114,soul)
	lamp(l,Vector3(0,-.606,0),LIME,1.46,1.2)

func pose(t:float,phase:float):
	var high=wave(phase,.0,.32,.47,.92)
	var pull=wave(phase,.36,.58,.63,1.)
	var b=sin(t*2.47)
	at("chest",Vector3(0,.052*b+.165*high-.127*pull,0),Vector3(.04+.16*pull,-.16*high,.027*b))
	turn("hood",Vector3(.04-.19*high+.24*pull,-.061+.129*sin(t*1.57),-.126+.035*b))
	for s in SIDES:
		turn("tail"+str(s),Vector3(.13+.078*sin(t*2.5+s)+.18*high,.01,.045*s*sin(t*2.78)+.16*high*s))
		turn("stream"+str(s),Vector3(-.03,.064*sin(t*2.5+s),s*(.03*b+.17*pull)))
	turn("arm-1.0",Vector3(-.136-.044*b-.73*pull,.14,-.047-.37*high))
	var a=.111+.054*sin(t*2.46)+.914*high-.169*pull
	turn("arm1.0",Vector3(.03,-.07-.101*pull,a))
	turn("lamp",Vector3(.09*sin(t*2.7)+.35*pull,.3*t,-a+.126*sin(t*2.46-.71)+.377*pull))
	at("mote",Vector3(0,.036*sin(t*3.2),0),Vector3(0,t*.7,0))
	joint.flame.scale=Vector3.ONE*(.915+.071*sin(t*11.)+.32*high)
