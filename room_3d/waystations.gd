extends RefCounted
## Landmarks on the three level stretches between the trough and Suncrest.
## Every seat and solid stays resident. Only load each stop's art on approach.
const Road := preload("res://room_3d/suncrest_route.gd")
const Kit := preload("res://room_3d/kit.gd")
const PINE := Vector2(-22,-476)
const HOLLOW := Vector2(93,-596)
const RISE := Vector2(36,-750)
const GRASS := Color("146658")
const BARK := Color("592735")
const WOOD := Color("ad5231")
const LINEN := Color("fff0c5")
const ROPE := Color("e69748")
const RED := Color("b12741")
const VIOLET := Color("6245aa")
const STONE := Color("786074")
const LIGHT := Color("cca08b")
const LAMP_GAP := 44
const FIRST := 285
const LAST := 1055
const VERGE := 6.05
const STOPS := [PINE,HOLLOW,RISE]
const NAMES := ["Pine Rest","Bluebell Hollow","Beacon Rise"]
const BOARDS := [Vector2(-19,-470),Vector2(88,-590),Vector2(41,-731)]
const DISTANCES := [340,427,510,593,700,800,890,972]
var k:Kit

func build(town) -> void:
	k = town.kit
	# Position markers normal to the surveyed line so bends stay clear.
	var path = town.layout.suncrest.journey
	for metre in range(FIRST,LAST,LAMP_GAP):
		if abs(metre-972)<15:
			continue
		var p := _side(path,metre,1 if (metre-FIRST)%(2*LAMP_GAP)==0 else -1)
		if _clear(p):
			town._lamp(Road.ground(p),town.LAMP_DIAMETER,false)
	for metre:int in DISTANCES:
		var p := _side(path,metre,-1)
		if not _clear(p):
			p = _side(path,metre,1)
		if not _clear(p) or metre==972:
			continue
		_block(town,p,Vector3(.56,.94,.48))
		town.stream.detail(p,"Highroad stone",town.valley.roadside._mile.bind(town,p,metre))
	for i in STOPS.size():
		var board:Vector2 = BOARDS[i]
		_block(town,board,Vector3(.28,2.75,.28))
		town.stream.detail(board,"Wayside sign",_board.bind(town,i))
	town._bench(PINE+Vector2(.9,0),PI*.5)
	town._bench(HOLLOW+Vector2(-2,-4),-PI*.5)
	town._bench(RISE+Vector2(-.5,6.4))
	for dx:float in [-1.78,1.78]:
		for dz:float in [-3.,3.]:
			_block(town,PINE+Vector2(dx,dz),Vector3(.27,3.1,.27))
	_block(town,PINE+Vector2(-1.78,0),Vector3(.27,2.7,6.1))
	_block(town,PINE+Vector2(-.69,1.88),Vector3(1.14,1.05,1.36))
	_block(town,HOLLOW,Vector3(3.37,3.,3.37),true)
	_block(town,RISE,Vector3(4.25,9.,4.25),true)
	town.sight.box(town,Road.ground(PINE)+Vector3.UP*3.09,Vector3(5.,1.22,7.3))
	town.stream.detail(PINE,"Pine shelter",_pine)
	town.stream.detail(HOLLOW,"Well garden",_hollow)
	town.stream.detail(RISE,"Signal fire",_tower)

func _side(path,metre:int,side:int) -> Vector2:
	var pos:Vector3 = path.position_at(metre)
	var dir:Vector3 = path.position_at(metre+1)-path.position_at(metre-1)
	return Vector2(pos.x,pos.z)-Vector2(dir.x,dir.z).normalized().orthogonal()*side*VERGE

func _clear(p:Vector2) -> bool:
	for centre:Vector2 in STOPS+BOARDS:
		if p.distance_squared_to(centre)<42.:
			return false
	return true

func _block(town,p:Vector2,size:Vector3,round_base:=false) -> void:
	town._block(town,size,round_base).position = Road.ground(p)

func _board(root:Node3D,town,i:int) -> void:
	root.position = Road.ground(BOARDS[i])
	town.valley.roadside.register_sign(root,3.67,2.92)
	k.box(root,Vector3.UP*1.38,Vector3(.25,2.87,.25),BARK,.022)
	k.box(root,Vector3.UP*2.05,Vector3(3.52,.8,.23),Kit.GOLD,.04)
	k.box(root,Vector3.UP*2.05,Vector3(3.42,.69,.245),[GRASS,VIOLET,RED][i])
	k.ball(root,Vector3.UP*2.85,Vector3.ONE*.185,Kit.GOLD,8)
	for face:int in [-1,1]:
		var label:Label3D = town._text(root,NAMES[i],Vector3(0,2.055,.16*face),.0108,false)
		label.rotation.y = 0. if face>0 else PI
	k.batch_town(root)

func _pine(root:Node3D) -> void:
	root.position = Road.ground(PINE)
	for i in 10:
		k.box(root,Vector3(-1.78,.13+i*.255,0),Vector3(.18,.24,6.04),WOOD if i%3 else BARK)
	for side:float in [-1.,1.]:
		for z:float in [-3.,3.]:
			var p := Vector3(1.78*side,0,z)
			k.box(root,p+Vector3.UP*1.39,Vector3(.26,2.88,.26),BARK)
			k.box(root,p+Vector3.UP*.2,Vector3(.35,.42,.35),LIGHT)
			k.rod(root,p+Vector3.UP*2.,Vector3(.73*side,3.25,z),.11,WOOD,6)
		k.box(root,Vector3(side*1.8,2.52,0),Vector3(.29,.26,7.),WOOD)
		k.box(root,Vector3(side*1.24,3.03,0),Vector3(2.82,.23,7.44),GRASS).rotation.z = -.44*side
		k.box(root,Vector3(side*2.5,2.41,0),Vector3(.19,.18,7.54),ROPE)
		for z:float in [-3.68,3.68]:
			k.box(root,Vector3(side*1.24,3.03,z),Vector3(2.85,.24,.17),LINEN).rotation.z = -.44*side
		var lamp := Vector3(1.63,1.92,side*2.32)
		k.rod(root,lamp,lamp+Vector3.UP*.69,.035,BARK)
		k.cyl(root,lamp,.154,.19,.49,k.lantern(Kit.GOLD,1.4),6)
		k.cyl(root,lamp+Vector3.UP*.28,.25,.08,.16,WOOD,6)
	k.box(root,Vector3.UP*3.65,Vector3(.34,.29,7.9),ROPE,.06)
	for j in 2:
		var p := Vector3(-.7,0,1.54+j*.68)
		k.cyl(root,p+Vector3.UP*.43,.32,.32,.88,WOOD,10)
		for y:float in [.17,.72]:
			k.cyl(root,p+Vector3.UP*y,.34,.34,.1,ROPE,10)
		k.ball(root,p+Vector3.UP*.92,Vector3(.23,.15,.24),LINEN,7)
	k.batch_town(root)

func _hollow(root:Node3D) -> void:
	root.position = Road.ground(HOLLOW)
	for i in 14:
		var rim := k.group(root,"Well")
		rim.rotation.y = i*TAU/14.
		k.box(rim,Vector3(0,.302,1.34),Vector3(.69,.69,.47),LIGHT if i%3 else STONE,.038)
		k.box(rim,Vector3(0,.73,1.34),Vector3(.72,.18,.56),LINEN,.03)
	k.cyl(root,Vector3.UP*.63,1.29,1.29,.034,Color("34aabd"),16)
	for side:float in [-1.,1.]:
		k.box(root,Vector3(0,1.82,side*1.36),Vector3(.26,2.44,.25),BARK)
		k.box(root,Vector3(1.01*side,3.33,0),Vector3(2.29,.21,3.9),VIOLET).rotation.z = -.42*side
		k.box(root,Vector3(2.01*side,2.88,0),Vector3(.14,.17,4.),LINEN)
	k.rod(root,Vector3(0,2.26,-1.86),Vector3(0,2.26,1.86),.13,WOOD)
	k.rod(root,Vector3.UP*1.25,Vector3.UP*2.36,.052,ROPE)
	k.cyl(root,Vector3.UP*1.15,.23,.31,.44,WOOD,9)
	var hues := [Color("6452c7"),Color("b66de4"),Color("669bff"),LINEN]
	for j in 56:
		var p := Vector3(2.75+sin(j*1.7)*1.14,0,0).rotated(Vector3.UP,j*2.4)
		if p.x<-.7 and absf(p.z)<1.42:
			continue
		k.ball(root,p,Vector3(.35,.23,.3),GRASS,6)
		var bud := p+Vector3.UP*(.31+.21*sin(j*.6))
		k.rod(root,p,bud,.023,GRASS,5)
		k.cyl(root,bud,.16,.077,.24,hues[j%4],6)
	k.batch_town(root)

func _tower(root:Node3D) -> void:
	root.position = Road.ground(RISE)
	k.cyl(root,Vector3.UP*.33,2.26,2.19,.77,STONE,10)
	k.cyl(root,Vector3.UP*3.95,2.,1.42,6.7,LIGHT,10)
	for j in 10:
		var wall := k.group(root,"Beacon")
		wall.rotation.y = (j+.5)*TAU/10.
		k.box(wall,Vector3(0,7.95,1.77),Vector3(.62,1.22,.44),STONE)
		if j%2:
			k.box(wall,Vector3(0,5.07,1.64),Vector3(.37,1.38,.18),BARK)
			k.box(wall,Vector3(0,1.94,1.94),Vector3(.94,2.7,.14),RED)
			k.star(wall,Vector3(0,2.24,2.025),.36,Kit.GOLD)
	for y:float in [1.,3.57,6.8,7.46]:
		k.cyl(root,Vector3.UP*y,2.16,2.14,.26,STONE,10)
	k.cyl(root,Vector3.UP*8.12,.76,1.44,1.24,BARK,10)
	k.cyl(root,Vector3.UP*8.82,1.57,1.58,.26,Kit.GOLD,10)
	for j in 7:
		var flame := Vector3(.74,9.6+.36*sin(j),0).rotated(Vector3.UP,j*2.4)
		var hue := Color("ff642e") if j%2 else Kit.GOLD
		k.cyl(root,flame,.72,.01,2.+sin(j),k.lantern(hue,1.57),6).rotation.z = -.2
	k.cyl(root,Vector3.UP*10.23,.96,.035,3.21,k.lantern(Kit.GOLD,2.),8)
	k.batch_town(root)
