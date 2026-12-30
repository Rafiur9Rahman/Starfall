extends "res://room_3d/armoury/models/recipes/forge.gd"
## Matching dimensions and nock coordinates for the Starfall shortbow rig.
const TITLES:=["Rosebriar","Windkite","Forklight"]
const MOSS:=Color("164942")
const JADE:=Color("29975f")
const DEW:=Color("9ce992")
const THORN:=Color("6a3737")
const ROSE:=Color("ef3b6a")
const WINE:=Color("881d55")
const BLUSH:=Color("ff9b92")
const SAFFRON:=Color("ffad28")
const FIRE:=Color("f25b2c")
const RUBY:=Color("bc2538")
const PINE:=Color("7f4032")
const OAK:=Color("aa5230")
const STRAW:=Color("ffce77")
const ORCHID:=Color("b57aff")
const NIGHT:=Color("383067")
const INDIGO:=Color("6242a6")
const AURA:=Color("50e6ff")
const SPARK:=Color("e3ffff")

func make(index:int)->Node3D:
	match index:
		0:rosebriar()
		1:windkite()
		2:forklight()
	return finish(TITLES[index])

func blossom(at:Vector3,sz:float,face:float):
	coin(at,sz*.86,sz*.42,MOSS,8)
	for layer_id in 3:
		var count:int=[6,5,4][layer_id]
		var outer:float=[1.,.71,.39][layer_id]*sz
		var inner:=outer*.30
		for n in count:
			var a:=TAU*n/count+layer_id*1.24
			var arc:=PI/count
			var left:=Vector3(cos(a-arc),sin(a-arc),0)
			var right:=Vector3(cos(a+arc),sin(a+arc),0)
			var unit:=Vector3(cos(a),sin(a),0)
			var center:=at+Z*(face*sz*(.21+.18*layer_id))
			var p:=center+inner*left
			var q:=center+inner*right
			var u:=center+outer*left*.88
			var v:=center+outer*right*.76+Z*(face*sz*.13)
			var r:=center+outer*unit+Z*(face*sz*.25)
			var m:=center+outer*unit*.73+Z*(face*sz*.13)
			var base_colour:=ROSE.lightened(.14*layer_id)
			tri(p,q,m,WINE,Z*face)
			tri(p,m,u,base_colour.darkened(.21),Z*face)
			tri(q,v,m,base_colour,Z*face)
			tri(u,m,r,base_colour,Z*face)
			tri(m,v,r,base_colour.lightened(.24),Z*face)
	bead(at+Z*(face*sz*.84),Vector3.ONE*sz*.15,SUN,7,4)

func rosebriar():
	grip(MOSS,GOLD)
	var limb:=[[0,105,31],[-8,165,39],[-57,241,40],[-82,366,38],[-53,444,36],[9,522,30],[109,560,24],[163,606,22],[156,657,15],[118,693,0]]
	for s in BOTH:
		var keep:=[verts[0].size(),verts[1].size()]
		var m:=Vector2(1,s)
		foil(limb,[GOLD,THORN,MOSS,SUN],26.,0.,m)
		var thorns:=[[-109,265,0],[-87,336,27],[-150,438,20],[-120,475,12],[-76,466,10],[-65,434,6],[-87,421,0]]
		foil(thorns,[DEW,JADE,MOSS,DEW],16.,0.,m)
		foil([[69,552,11],[69,591,33],[28,625,16],[-18,615,0]],[SUN,JADE,MOSS,DEW],18.,0.,m)
		foil([[147,585,6],[177,604,18],[212,652,0]],[SUN,GOLD,BURN,SUN],12.,0.,m)
		for side in BOTH:
			var z:float=side*28.
			wire([[0,129],[-33,193],[-68,249],[-87,363],[-56,443],[9,518],[109,560],[163,606]],z,6.,GOLD,m)
			wire([[-86,275],[-41,351],[28,397],[33,445],[-6,463],[-45,442],[-48,412]],z,7.,JADE,m)
			bead(Vector3(-48,412*s,z),Vector3.ONE*10,GOLD)
			leaf(Vector3(-6,169*s,z),Vector3(-136,240*s,z),33.,JADE,27.*s,SUN)
			leaf(Vector3(-10,195*s,z),Vector3(-24,326*s,z),36.,DEW,25.*s,MOSS)
			leaf(Vector3(-57,342*s,z),Vector3(51,293*s,z),23.,JADE,-12.*s,DEW)
			leaf(Vector3(-66,420*s,z),Vector3(-107,560*s,z),31.,JADE,-18.*s,DEW)
			leaf(Vector3(16,501*s,z),Vector3(22,564*s,z),24.,DEW,12.*s,MOSS)
			blossom(Vector3(-22,186*s,41.*side),66.,side)
			blossom(Vector3(-36,471*s,35.*side),34.,side)
			coin(Vector3(140,587*s,18*side),17.,13.,GOLD,8)
			bead(Vector3(140,587*s,26*side),Vector3.ONE*10.,ROSE)
		_seal(keep,s)

func windkite():
	# A lacquered wing stretched between two pale ash spars, with a
	# wind-reading tail tied outside the lower limb and the arrow pass.
	grip(RUBY,STRAW)
	for s in BOTH:
		var keep:=[verts[0].size(),verts[1].size()]
		var m:=Vector2(1,s)
		foil([[0,99,29],[10,165,39],[-66,306,33],[-92,397,32],[-60,463,28],[60,530,26],[163,606,23],[206,695,0]],[GOLD,OAK,PINE,IVORY],28.,0.,m)
		foil([[0,149,19],[-100,239,72],[-142,358,52],[-145,430,32],[-213,530,0]],[SUN,FIRE,RUBY,STRAW],31.,0.,m)
		# Spar crests.
		for j in 3:
			var start:=Vector3((-74.-j*17),s*(221.+j*65),0.)
			var end:=Vector3([-237.,-265.,-235.][j],s*[278.,383.,481.][j],0.)
			leaf(start,end,38.,[RUBY,FIRE,IVORY][j],20.*s,GOLD)
		foil([[-67,450,13],[-57,499,51],[-11,568,34],[77,638,0]],[GOLD,RUBY,FIRE,SUN],25.,0.,m)
		foil([[125,571,12],[162,606,28],[168,657,18],[145,696,0]],[BURN,GOLD,STRAW,IVORY],20.,0.,m)
		for z in BOTH:
			var h:float=32*z
			wire([[0,129],[-53,246],[-90,383],[-68,443],[-16,495],[88,552],[165,605]],h,6.,GOLD,m)
			# Braced triangular sail panels. Leave a slot by the string.
			var a:=Vector3(8,189*s,h)
			var b:=Vector3(-9,416*s,h)
			var c:=Vector3(102,543*s,h)
			var d:=Vector3(-82,359*s,h)
			var e:=Vector3(-56,456*s,h)
			tri(a,d,b,IVORY,Z*z)
			tri(d,e,b,STRAW,Z*z)
			tri(b,c,e,IVORY,Z*z)
			line([Vector3(0.,155*s,h),a,b,c],6.,RUBY,6)
			line([d,b,e],5.,GOLD,5)
			glint(Vector3(-27,356*s,h+2*z),14,31,RUBY,.13*s)
			for j in 3:
				var at:=Vector3(-45.-j*24,s*(185.+j*41),h+7.*z)
				bead(at,Vector3.ONE*(13.-j),SUN,7,4)
			coin(Vector3(0,155*s,h),39.,16.,PINE,4,PI*.5)
			coin(Vector3(0,155*s,44*z),32.,10.,GOLD,4,PI*.5)
			jewel(Vector3(0,155*s,48*z),Vector3(21,24,19),FIRE,4)
			coin(Vector3(132,582*s,h),21.,9.,GOLD,7)
			glint(Vector3(132,582*s,h+6*z),9.,11.,IVORY)
		if s<0:
			# Twin streamers run outside the string, never inside the shot lane.
			foil([[78,-547,9],[49,-600,21],[7,-630,18],[-15,-694,0]],[RUBY,FIRE],7.,38.)
			foil([[72,-538,9],[34,-597,20],[-33,-607,13],[-75,-654,0]],[STRAW,SAFFRON],7.,24.)
			coin(Vector3(74,-545,36),21.,26.,GOLD)
		_seal(keep,s)

func forklight():
	grip(NIGHT,ORCHID,SILVER)
	for s in BOTH:
		var keep:=[verts[0].size(),verts[1].size()]
		var m:=Vector2(1,s)
		# Stormfin's two prongs are a charged spark gap. The curved
		# inner spar bears the load even when the arcs are hidden.
		foil([[0,99,30],[0,185,43],[-56,275,38],[-60,346,27],[0,436,21],[130,547,24],[163,606,21],[161,668,0]],[SPARK,NIGHT,INDIGO,AURA],30.,0.,m)
		foil([[-11,144,17],[-86,194,47],[-132,258,49],[-129,302,33],[-147,376,0]],[SILVER,INDIGO,NIGHT,ORCHID],33.,0.,m)
		foil([[-64,353,0],[-117,483,47],[-61,532,55],[49,558,40],[117,623,0]],[ORCHID,NIGHT,INDIGO,SILVER],32.,0.,m)
		foil([[31,491,9],[23,548,30],[60,623,0]],[AURA,INDIGO,NIGHT,SPARK],21.,0.,m)
		foil([[126,548,2],[170,579,39],[192,665,19],[182,701,0]],[SPARK,ORCHID,INDIGO,AURA],25.,0.,m)
		for z in BOTH:
			var h:float=z*36
			wire([[-27,178],[-80,231],[-79,353],[7,487],[108,546],[163,606]],h,5.,AURA,m)
			wire([[-74,400],[-107,483],[-50,514],[33,541]],h,5.,ORCHID,m)
			wire([[-32,208],[12,285],[15,349],[-25,404]],h,6.,SILVER,m)
			coin(Vector3(-16,180*s,h),53,18,NIGHT,6)
			coin(Vector3(-16,180*s,h+12*z),44,9,SILVER,6)
			jewel(Vector3(-16,180*s,h+17*z),Vector3(28,42,25),ORCHID,4)
			glint(Vector3(-22,180*s,h+43*z),7.,15.,SPARK)
			jewel(Vector3(-41,314*s,h),Vector3(31,60,18),AURA,4)
			if z<0:continue
			h=0.
			layer=LUMEN
			wire([[-121,279],[-202,350],[-171,344],[-207,416],[-132,384],[-168,468],[-107,481]],h,7.,AURA,m)
			wire([[-202,350],[-232,364],[-256,408]],h,3.5,SPARK,m)
			glint(Vector3(-206,416*s,h),15,17,SPARK)
			layer=LIT
		_seal(keep,s)

func _seal(keep:Array,s:float):
	# Preserve the two independent hinges used by the real bow rig.
	var batch=load("res://room_3d/armoury/models/recipes/forge.gd").new()
	for i in 2:
		batch.verts[i]=verts[i].slice(keep[i])
		batch.normals[i]=normals[i].slice(keep[i])
		batch.colors[i]=colors[i].slice(keep[i])
		verts[i].resize(keep[i])
		normals[i].resize(keep[i])
		colors[i].resize(keep[i])
		if s<0.:
			for j in batch.verts[i].size():
				batch.verts[i][j]*=Vector3(1,-1,-1)
				batch.normals[i][j]*=Vector3(1,-1,-1)
	var part:Node3D=batch.finish("Upper" if s>0 else "Lower")
	base.add_child(part)
	if s<0:part.rotation.x=PI
