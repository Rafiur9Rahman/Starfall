extends "res://room_3d/armoury/models/recipes/forge.gd"
## Three single-hand weapons. The point socket follows the cutting profile.
const TITLES := ["Sawtide","Forgefall","Daybreak"]
const JADE:=Color("16d0bb")
const SEA:=Color("03667c")
const DEPTH:=Color("143655")
const BRINE:=Color("aaffed")
const CORAL:=Color("ff6d68")
const LAVA:=Color("ff642d")
const OXIDE:=Color("99293e")
const IRON:=Color("44354e")
const ANVIL:=Color("211e36")
const COPPER:=Color("d16a44")
const SKY:=Color("81d6ff")
const LILAC:=Color("a493ff")
const DUSK:=Color("48448f")
const DAWN:=Color("ff76a0")

func make(index:int)->Node3D:
	match index:
		0: sawtide()
		1: forgefall()
		2: daybreak()
	return finish(TITLES[index])

# In the right-hand rig, +X faces the knuckles and leads the cutting edge.
# The point and the three teeth sweep up the opposite side of the blade.
const TOOTH_ROOTS := [Vector2(-41,535),Vector2(-68,653),Vector2(-101,771)]

func sawtide():
	grip(DEPTH,JADE)
	band(-139.,46,39,GOLD,0,0,36)
	band(-167.,41,12,SUN)
	jewel(Vector3(0,-190,0),Vector3(39,51,39),CORAL)
	var blade:=[[0,120,69],[17,287,81],[25,467,87],[11,638,105],[-29,805,122],[-96,951,94],[-177,1055,56],[-275,1140,0]]
	foil(blade,[BRINE,SEA,DEPTH,SEA,JADE,BRINE],39)
	mark("Tip",Vector3(blade.back()[0],blade.back()[1],0))
	for root:Vector2 in TOOTH_ROOTS:
		var fang:=[[0,0,35],[-71,60,48],[-106,140,18],[-111,194,0]]
		foil(fang,[IVORY,BRINE,JADE,SEA],25,0.,Vector2.ONE,true,root)
	for z in BOTH:
		wire([[12,299],[25,467],[11,638],[-29,805],[-96,951],[-162,1027]],z*37.,6.,BRINE)
		# Negative space between the foam inlays gives the spine a rolling rhythm.
		for i in 3:
			var p:=Vector3([57.,54.,14.][i],440.+i*178.,z*37.)
			glint(p,14,34,IVORY,.05+i*.17)
	# The outer sweep doubles as a knuckle bow. Leave the hand opening clear.
	var guard:=[[0,-150,14],[109,-142,17],[185,-66,21],[213,45,31],[196,126,46],[157,193,52],[44,195,47],[-97,154,36],[-184,171,24],[-217,220,0]]
	foil(guard,[SUN,GOLD,BURN,GOLD],37)
	foil([[0,176,28],[80,251,57],[158,287,40],[230,327,0]],[BRINE,JADE,SEA,DEPTH],29)
	for z in BOTH:
		wire([[36,-148],[109,-142],[185,-66],[213,45],[196,126],[157,193],[52,195]],z*36,6,SUN)
		for i in 3:
			var x:float=[-141.,-92.,-22.][i]
			var y:float=[145.,175.,198.][i]
			leaf(Vector3(-10,165,z*44),Vector3(x-64,y+80+i*23,z*44),31.+i*3.,JADE if i==1 else SEA,14.,BRINE)
		coral_fan(z,Vector3(74,173,z*47))
		socket(Vector3(-6,166,z*68),70.,CORAL,GOLD)
		bead(Vector3(188.,83.,z*41),Vector3.ONE*16.,IVORY)
		bead(Vector3(193.,37.,z*38),Vector3.ONE*10.,IVORY)

func coral_fan(side:float,at:Vector3):
	for i in 4:
		var rad:=-.39+i*.37
		var end:=at+Vector3(sin(rad)*89,cos(rad)*89,0.)
		leaf(at,end,19.,CORAL if i%2 else IVORY,7.,SUN)
	bead(at+Z*(13.*side),Vector3.ONE*21.,IVORY)

func forgefall():
	# Hot glass runs in the channel between two cast iron jaws.
	grip(OXIDE,COPPER,GOLD,238.,34.)
	band(-153,39,51,ANVIL,0,0,54,8)
	socket(Vector3(0,-176,0),51,LAVA,COPPER,6)
	var edge:=[[0,139,86],[0,270,100],[0,325,81],[0,367,103],[0,475,104],[0,811,121],[0,880,111],[0,946,138],[0,1028,136],[0,1193,0]]
	foil(edge,[SUN,IRON,OXIDE,OXIDE,ANVIL,COPPER],44)
	mark("Tip",Vector3(0,1193,0))
	for s in BOTH:
		var mirror:=Vector2(s,1.)
		# Hard hooks over the guard line and jaw-like bevels.
		foil([[49,155,35],[129,148,47],[193,153,45],[235,182,29],[273,269,0]],[GOLD,COPPER,IRON,GOLD],38,.0,mirror)
		foil([[94,199,39],[120,264,46],[137,320,25],[150,401,0]],[GOLD,ANVIL,IRON,COPPER],41,.0,mirror)
		for z in BOTH:
			line([Vector3(29*s,411,z*39.),Vector3(55*s,461,z*35.),Vector3(55*s,747,z*36.),Vector3(73*s,784,z*32.),Vector3(73*s,810,z*32.)],4.,COPPER)
			line([Vector3(74*s,845,z*32.),Vector3(65*s,885,z*34.),Vector3(86*s,940,z*33.),Vector3(86*s,978,z*33.),Vector3(31*s,1084,z*26.)],5.,GOLD)
			for i in 3:
				var y:=484.+i*62.
				# Angled vents face forward on the two cheek plates.
				lathe(Vector3(69*s,y,z*32.),Vector3(90*s,y+22,z*24.),6.,7.,LAVA,5)
			coin(Vector3(178*s,157,z*38),28,17,COPPER,6)
			coin(Vector3(178*s,157,z*49),17,11,SUN,6)
			coin(Vector3(178*s,157,z*56),8,4,ANVIL,6)
	for z in BOTH:
		var fissure:=[[0,230,24],[0,341,17],[-14,401,18],[5,474,14],[1,667,13],[-8,748,15],[0,833,8],[0,874,0]]
		layer=LUMEN
		foil(fissure,[LAVA,SUN,LAVA,OXIDE],7.,z*45,Vector2.ONE,false)
		foil([[0,870,0],[0,966,48],[0,1066,0]],[LAVA,SUN,LAVA,OXIDE],9,z*40)
		layer=LIT
		for s in BOTH:
			line([Vector3(0,869,z*42),Vector3(49*s,966,z*40),Vector3(0,1065,z*39)],5.,GOLD)
		coin(Vector3(0,195,56*z),94.,46.,IRON,6)
		coin(Vector3(0,195,83*z),82.,17.,GOLD,6)
		coin(Vector3(0,195,96*z),66.,12.,OXIDE,6)
		jewel(Vector3(0,195,102*z),Vector3(51.,61.,32.),LAVA,6)
		glint(Vector3(-4,199,z*136),21.,35.,SUN)
		for s in BOTH:
			foil([[0,277,6],[43,302,13],[75,365,0]],[COPPER,GOLD],14.,z*54,Vector2(s,1))
	band(125,55,17,SUN)

func daybreak():
	# The two cutting rails close around an empty, light-filled throat.
	grip(DUSK,LILAC,GOLD,226.,32.)
	band(-143,41,39,GOLD,0,0,33)
	jewel(Vector3(0,-186,0),Vector3(40,69,36),DAWN)
	var rail:=[[37,184,40],[65,289,32],[82,392,29],[68,522,23],[36,679,36],[32,948,30],[0,1225,0]]
	for s in BOTH:
		foil(rail,[IVORY,SKY,DUSK,SILVER],29.,0.,Vector2(s,1))
		foil([[11,107,14],[92,167,53],[194,222,42],[256,327,0]],[SUN,GOLD,BURN,SUN],31,0.,Vector2(s,1))
		for z in BOTH:
			# Sculpted primaries run back behind the iris at the hilt.
			for i in 3:
				var p:=Vector3((38+i*13)*s,144+i*20,z*43)
				var q:=Vector3([251.,272.,245.][i]*s,[195.,266.,365.][i],z*43)
				leaf(p,q,38.-i*2,(SILVER if i==1 else IVORY),27*s,GOLD)
			wire([[59,278],[77,387],[66,522],[32,680],[28,923]],z*29,4.,GOLD,Vector2(s,1))
	foil([[0,657,0],[0,803,25],[0,976,34],[0,1225,0]],[DUSK,SKY,PEARL,WHITE],29.)
	mark("Tip",Vector3(0,1225,0))
	jewel(Vector3(0,396,0),Vector3(34,97,31),DAWN,4)
	for z in BOTH:
		glint(Vector3(-7,409,z*30),9,20,WHITE)
		foil([[0,138,40],[0,215,54],[0,301,0]],[SUN,GOLD,BURN,IVORY],25,z*50)
		socket(Vector3(0,173,z*67),66,DAWN,GOLD,8)
		glint(Vector3(0,832,z*35),14.,43.,IVORY)
		bead(Vector3(0,867,z*34),Vector3.ONE*9.,DAWN)
		for i in 2:
			glint(Vector3(0,748.-i*31,z*34),7.,12.,SUN)
