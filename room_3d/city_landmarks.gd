extends RefCounted
## Silhouettes from the world atlas. Each is a single streamed drawing
## at the north-east corner of its landing. The approaches stay walkable.
const Kit := preload("res://room_3d/kit.gd")
const Trees := preload("res://room_3d/tree_foliage.gd")
const DARK := Color("392b40")
const SLATE := Color("494560")
const SAND := Color("efc392")
const GOLD := Color("f0ae49")
const CREAM := Color("ffe4bd")
const BLUE := Color("2c4183")
const COPPER := Color("ad5e3a")
const BRONZE := Color("804334")
const FLAME := Color("ff892e")
const SHINE := Color("ffdb72")
const IRIS := Color("473775")
const TEAL := Color("22756e")
const JADE := Color("2f6940")
const BEAM := Color("ffead0")
const SNOW := Color("e6f6ff")
const GLAZE := Color("45dfcd")
const RADIUS := 3.68
const HALF_ARC := 12
var k:Kit

func draw(root:Node3D,town,city:String,at:Vector3) -> void:
	root.position = at
	root.rotation.y = -PI*.25
	k = town.kit
	_drum(root,.16,RADIUS,RADIUS-.16,.36,SLATE)
	_drum(root,.39,RADIUS-.18,RADIUS-.35,.16,SAND)
	_drum(root,.52,RADIUS-.37,RADIUS-.54,.12,BRONZE if city=="Mossbell" else CREAM)
	match city:
		"Mossbell": _bell_tree(root)
		"Cinderstep": _ironworks(root)
		"Cairnwatch": _brazier(root)
		"Crownmere": _arcades(root)
		"Tideglass": _lighthouse(root)
		"Driftlight": _planetarium(root)
	k.batch_town(root)

func _drum(root,p:float,base:float,top:float,h:float,paint,sides:=12) -> void:
	k.cyl(root,Vector3.UP*p,base,top,h,paint,sides)

func _ring(root:Node3D,centre:Vector3,radius:float,rim:float,paint,normal:=Vector3.UP,points:=16) -> void:
	var x := normal.cross(Vector3.UP if absf(normal.x)>.95 else Vector3.RIGHT).normalized()
	var y := x.cross(normal).normalized()
	var previous := centre+x*radius
	for i in range(1,points+1):
		var theta := TAU*i/points
		var at := centre+radius*(x*cos(theta)+y*sin(theta))
		k.rod(root,previous,at,rim,paint,6)
		previous = at

func _bell_tree(root:Node3D) -> void:
	var great := Trees.new()
	great.trunk(.57,4.66,Vector3(.12,0,.06))
	great.broadleaf([Color("103943"),Color("11594b"),Color("259860"),Color("81c33d")],2.04,2.67,4.2,.55)
	great.plant(k,root,Vector3.UP*.41,3.58)
	for i in 9:
		var turn := TAU*i/9.
		var facing := Vector3(sin(turn),0,cos(turn))
		var branch := facing*4.6+Vector3.UP*(8.+sin(turn*3.))
		k.rod(root,facing*.76+Vector3.UP*4.82,branch,.48,BRONZE,7)
		k.rod(root,branch,branch+facing*1.54+Vector3.UP*2.83,.31,DARK,7)
		var cord := 2.49+sin(turn*5.)*.86
		k.rod(root,branch,branch-Vector3.UP*cord,.055,Kit.GOLD,5)
		var bell := branch-Vector3.UP*(cord+.39)
		k.ball(root,bell+Vector3.UP*.21,Vector3(.41,.44,.41),GOLD,8)
		k.cyl(root,bell,.59,.37,.64,Kit.GOLD,9)
		k.cyl(root,bell-Vector3.UP*.32,.66,.66,.12,SAND,9)
		k.ball(root,bell-Vector3.UP*.54,Vector3.ONE*.17,k.lantern(SHINE,.92),7)
		k.ball(root,facing*2.6+Vector3.UP*.82,Vector3(.57,.44,.63),JADE,7)
	_ring(root,Vector3.UP*3.78,2.33,.18,GOLD)
	_ring(root,Vector3.UP*3.36,2.38,.22,DARK)

func _ironworks(root:Node3D) -> void:
	var glow := k.mat(FLAME,0.,1.33)
	for s:float in [-1.,1.]:
		var stack := k.group(root,"Chimney",Vector3(s*1.28,0,-.65))
		var height := 13.6 if s>0 else 10.
		_drum(stack,height*.5,1.33,.84,height,BRONZE,8)
		for level in [5.,height-1.44,height-.22]:
			_drum(stack,level,1.02,1.02,.38,SLATE,8)
		_drum(stack,height,.86,.91,.2,glow,8)
		for j in 3:
			k.box(stack,Vector3(.23*j-.34,height+.68+j*.86,-.12*j),Vector3(.13,.42,.14),glow).rotation.z = -.43
	k.box(root,Vector3.UP*2.64,Vector3(4.99,4.33,4.),SLATE,.18)
	k.box(root,Vector3(0,2.15,2.02),Vector3(2.54,2.73,.24),DARK)
	k.box(root,Vector3(0,1.9,2.17),Vector3(2.,1.93,.08),glow)
	for i in 5:
		k.box(root,Vector3(.42*i-.84,1.72,2.24),Vector3(.09,1.83,.09),DARK)
	for s:float in [-1.,1.]:
		k.box(root,Vector3(s*1.45,5.3,0),Vector3(3.54,.48,5.35),BLUE).rotation.z = -s*.5
		k.box(root,Vector3(s*2.87,4.51,0),Vector3(.27,.33,5.55),GOLD)
		var axle := Vector3(s*2.64,2.64,0)
		_ring(root,axle,1.78,.24,COPPER,Vector3.RIGHT)
		for i in 8:
			var spoke := Vector3.UP.rotated(Vector3.RIGHT,i*PI*.25)
			k.rod(root,axle,axle+spoke*1.79,.115,Kit.GOLD)
			k.box(root,axle+spoke*2.,Vector3(.55,.67,.52),BRONZE).rotation.x = i*PI*.25
		k.ball(root,axle,Vector3.ONE*.44,COPPER,9)

func _brazier(root:Node3D) -> void:
	_drum(root,3.75,2.95,2.04,6.48,SLATE,8)
	for i in range(1,7):
		var size := 3.1-i*.136
		_drum(root,float(i),size,size-.015,.13,Color("797689"),8)
	for i in 8:
		var post := k.group(root,"Brace")
		post.rotation.y = PI*(.125+.25*i)
		k.box(post,Vector3(0.,4.,2.22),Vector3(.39,6.6,.68),BRONZE).rotation.x = -.12
		k.box(post,Vector3(0.,7.48,2.42),Vector3(1.12,1.48,.71),Kit.WINE)
		k.box(post,Vector3(0.,8.22,2.42),Vector3(1.27,.18,.86),SNOW)
	_drum(root,6.82,2.62,3.15,.72,SAND,8)
	_drum(root,7.26,3.17,3.11,.25,DARK,8)
	_drum(root,8.,1.37,2.11,1.65,BRONZE)
	_drum(root,8.94,2.16,2.26,.31,GOLD)
	var core := k.mat(SHINE,0.,1.84)
	for i in 7:
		var spike := Vector3(sin(TAU*i/7.),0,cos(TAU*i/7.))
		var length := 1.7+cos(3.98*i)*.72
		k.cyl(root,Vector3.UP*(9.+length*.5)+spike*1.14,.92,.04,length,k.mat(FLAME,0.,1.19),7).rotation.z = spike.z*.34
	_drum(root,10.8,1.17,.03,4.48,core,8)
	for i in 11:
		k.ball(root,Vector3(sin(i*2.53),10.4+i*.43,cos(i*2.1)),Vector3.ONE*.095,core,5)

func _arcades(root:Node3D) -> void:
	for depth in [-1.,1.]:
		for s in [-1.,1.]:
			var pier := k.group(root,"Column",Vector3(s*2.2,0,depth*1.32))
			_drum(pier,3.56,.61,.51,6.1,CREAM)
			for height in [1.,1.66,5.87,6.4]:
				_drum(pier,height,.77,.77,.23,SAND,8)
			k.box(pier,Vector3.UP*6.67,Vector3(1.58,.34,1.47),GOLD)
		for j in HALF_ARC:
			var arc := (j+.5)*PI/HALF_ARC
			var p := Vector3(2.18*cos(arc),6.82+2.18*sin(arc),depth*1.32)
			k.box(root,p,Vector3(1.11,.76,1.28),CREAM if j%2 else SAND).rotation.z = arc
	k.box(root,Vector3.UP*9.52,Vector3(6.63,.64,4.51),IRIS)
	k.box(root,Vector3.UP*9.96,Vector3(6.77,.24,4.62),CREAM)
	k.box(root,Vector3.UP*10.17,Vector3(6.54,.26,4.24),k.mat(GLAZE,0.,.42))
	for j in 8:
		var x := -2.77+j*.77
		for segment in range(1+(j*3)%5):
			var p := Vector3(x+sin(j+segment)*.17,10.-segment*.51,2.24)
			k.ball(root,p,Vector3(.33,.41,.34),JADE if segment%3 else Color("7f4890"),6)
	_ring(root,Vector3.UP*1.18,1.37,.29,IRIS)
	_drum(root,1.28,1.28,1.28,.05,GLAZE)
	k.cyl(root,Vector3.UP*4.8,.23,.33,6.8,k.mat(GLAZE,0.,.44),8)
	k.star(root,Vector3(0,7.,2.12),.78,k.lantern(SHINE,.83),6)

func _lighthouse(root:Node3D) -> void:
	for j in 5:
		var radius := 3.-j*.29
		_drum(root,1.85+j*2.6,radius,radius-.29,2.61,BLUE if j in [1,3] else CREAM)
		for i in 4:
			var room := k.group(root,"Light",Vector3.UP*(1.95+j*2.6))
			room.rotation.y = i*PI*.5
			k.box(room,Vector3.BACK*(radius-.21),Vector3(.57,.94,.22),k.lantern(BEAM,.96,true))
	_drum(root,13.56,1.64,2.7,.53,DARK)
	_drum(root,13.97,2.76,2.76,.33,CREAM)
	_ring(root,Vector3.UP*15.,2.57,.081,GOLD)
	for i in 12:
		var p := Vector3(sin(i*PI/6.),0,cos(i*PI/6.))
		k.cyl(root,p*2.56+Vector3.UP*14.5,.061,.061,1.06,DARK,6)
		k.cyl(root,p*1.48+Vector3.UP*15.44,.094,.094,2.83,IRIS,6)
	_drum(root,15.48,1.45,1.45,2.78,k.mat(SHINE,0.,1.7))
	_drum(root,17.,1.95,2.02,.34,GOLD)
	_drum(root,18.22,2.08,.24,2.22,BLUE)
	_drum(root,19.94,.108,.069,2.12,COPPER)
	k.ball(root,Vector3.UP*20.81,Vector3.ONE*.29,GOLD,7)

func _planetarium(root:Node3D) -> void:
	_drum(root,2.53,2.72,2.72,4.1,TEAL)
	for y in [1.1,3.9,4.6,5.23]:
		_drum(root,y,2.91,2.91,.26,COPPER)
	for i in 12:
		var porch := k.group(root,"Stars")
		porch.rotation.y = i*PI/6.
		k.box(porch,Vector3(0,2.58,2.67),Vector3(.69,1.88,.14),k.lantern(SHINE,.92,true))
	k.ball(root,Vector3.UP*5.14,Vector3(2.83,2.52,2.83),COPPER,16)
	_drum(root,7.83,.89,.87,.74,DARK)
	var at := Vector3.UP*10.86
	k.ball(root,at,Vector3.ONE*1.45,IRIS)
	var brass := k.lantern(SHINE,.7)
	for i in 3:
		_ring(root,at,2.28+i*.51,.089,GOLD,Vector3(0,sin(i+.53),cos(i+.53)),24)
		k.ball(root,at+Vector3.LEFT.rotated(Vector3(0,sin(i+.53),cos(i+.53)),i+.7)*(2.28+i*.51),Vector3.ONE*.36,brass,9)
	k.star(root,at+Vector3.UP*3.97,.78,brass,8)
