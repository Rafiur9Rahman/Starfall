extends RefCounted
## Fair attractions stream individually. Seats, lights, planting clearances
## and solid objects stay available to everyone, including distant guests.
const Kit := preload("res://room_3d/kit.gd")
const PEACOCK := Color("147486")
const ROSE := Color("cc3864")
const IRIS := Color("643896")
const APRICOT := Color("fa8049")
const MINT := Color("65ddd1")
const LAPIS_SKY := Color("4466ac")
const VANILLA := Color("ffe9b0")
const LANTERN := Color("ffb854")
const BUNTING := [ROSE, Kit.GOLD, PEACOCK, APRICOT, IRIS, MINT]
const STALL := Vector3(3.95,2.65,1.74)
const PRIZES := Vector2(2.6,76.3)
const BOOTH_PEAK := 4.95
const ART_STALL_OFFSET := Vector2(7.5,9.4)
const WHEEL := Vector2(3,89.6)
const SOUTH_LAWN := Rect2(-20,98,34,14)
const AUDIENCE_OFFSET := Vector2(7.45,10.25)
const CORNER_X := 11.5
const CORNER_Z := 8.0
const MAST := 6.5
const WHEEL_RADIUS := 3.6
const CANOPY_Y := 4.3
const WHEEL_PEAK := 6.53
const FINIAL := Vector3.UP*(WHEEL_PEAK+.26)
const HORSES := 6
const PANELS := 24
const STAGE := Vector2(87,1.8)
const WEST_SEAT := 7.65 # keep the florist approach clear for a pair walking out
const GRAMOPHONE := Vector3(0,0,2.12)
const MUSIC_RADIUS := 3.1
const CABLE_SECTIONS := 12
const CABLE_DROP := 1.12
const SIGN_FACE := 7.07 # Just beyond the hanging points of the striped valance.
var k: Kit
var warm: StandardMaterial3D
var trim: StandardMaterial3D

class MerryGoRound extends Node3D:
	const TURN_SECONDS := 21.0

	func _process(delta: float) -> void:
		if is_visible_in_tree() and not Settings.reduced_motion:
			rotate_y(TAU*delta/TURN_SECONDS)

func build(town) -> void:
	k = town.kit
	warm = k.lantern(LANTERN,1.65)
	trim = k.mat(k.GOLD,.24,.23)
	var big_top: Vector2 = town.layout.LANDMARKS["Festival Green"]
	# Keep the view across the ring road clear from the audience benches.
	town.reserve_plot(SOUTH_LAWN)
	for side in [-1,1]:
		var pole: StaticBody3D = town._block(town,Vector3(.42,MAST,.42),true)
		pole.position = Vector3(big_top.x-CORNER_X,0,big_top.y+CORNER_Z*side)
	var span := Vector2(CORNER_X,CORNER_Z)
	town.reserve_plot(Rect2(big_top-span,span*2))
	town.stream.detail(big_top,"Big top trimmings",_marquee.bind(big_top))

	var size := Vector3(2*WHEEL_RADIUS,CANOPY_Y,2*WHEEL_RADIUS)
	var wheel: StaticBody3D = town._block(town,size,true)
	wheel.position = Vector3(WHEEL.x,0,WHEEL.y)
	town._footprint(wheel,size)
	town.reserve_plot(Rect2(WHEEL,Vector2.ZERO).grow(WHEEL_RADIUS))
	town._pool(wheel.position+Vector3.UP*3.52,LANTERN,3.8,6.4)
	_prepare_carousel(town)
	_booth_site(town,"Prize booth",PRIZES,-PI*.5,IRIS,_prizes)
	for side in [-1,1]:
		# Keep the default seated camera to the side of the canopy and
		# its sightline below the strings hanging from the tent.
		town._bench(big_top+AUDIENCE_OFFSET*Vector2(side,1),PI)

	var hall: Vector2 = town.layout.LANDMARKS["Artisan Row"]
	# Tie the bunting to the gallery roofs and the hall's front corners.
	for side in [-1,1]:
		var point := hall + Vector2(ART_STALL_OFFSET.x*side,ART_STALL_OFFSET.y)
		var tie := Vector3(hall.x+side*3,6.5,hall.y+4.1)
		if side<0:
			_booth_site(town,"Gallery booth",point,0,PEACOCK,_gallery,tie)
		else:
			_booth_site(town,"Pottery booth",point,0,ROSE,_pottery,tie)
	town.reserve_plot(Rect2(STAGE,Vector2.ZERO).grow(MUSIC_RADIUS))
	var gramophone: StaticBody3D = town._block(town,Vector3(1.25,.97,1.02))
	gramophone.position = Vector3(STAGE.x,0,STAGE.y)+GRAMOPHONE
	town.stream.detail(STAGE,"Buskers' mosaic",_music_circle)
	for side in [-1,1]:
		town._bench(STAGE+Vector2(-WEST_SEAT if side<0 else 5,0),-side*PI*.5)

func _booth_site(town, label: String, at: Vector2, yaw: float, tint: Color, stock: Callable,
		tie := Vector3.ZERO) -> void:
	var base: StaticBody3D = town._block(town,STALL)
	base.position = Vector3(at.x,0,at.y)
	base.rotation.y = yaw
	town._footprint(base,STALL)
	town._pool(base.position+base.basis*Vector3(0,2.14,1.05),LANTERN,1.75,3.95)
	town.stream.detail(at,label,_booth.bind(base.transform,tint,stock,tie))

func _string(root: Node3D, a: Vector3, b: Vector3) -> void:
	var axis := (b-a).cross(Vector3.UP).normalized()
	var prev := a
	for i in range(1,CABLE_SECTIONS+1):
		var t := float(i)/CABLE_SECTIONS
		var tip := a.lerp(b,t)-Vector3.UP*CABLE_DROP*sin(t*PI)
		k.rod(root,prev,tip,.025,k.DARK,5)
		if i%3==0:
			k.rod(root,tip,tip+Vector3.DOWN*.28,.04,k.DARK,5)
			k.ball(root,tip+Vector3.DOWN*.34,Vector3(.155,.2,.155),warm,8)
		else:
			var canvas := SurfaceTool.new()
			canvas.begin(Mesh.PRIMITIVE_TRIANGLES)
			var bottom := (prev+tip)*.5-Vector3.UP*.59+axis*.12
			for normal in [axis,-axis]:
				k._facet(canvas,[prev,tip,bottom],normal)
			k._piece(root,Vector3.ZERO,canvas.commit(),BUNTING[(i+i/3)%BUNTING.size()])
		prev = tip

func _marquee(green: Node3D, centre: Vector2) -> void:
	var root := k.group(green,"Big top trimmings",Vector3(centre.x,0,centre.y))
	for side in [-1,1]:
		var entry := k.group(root,"Velvet portal")
		entry.rotation.y = 0.0 if side>0 else PI
		# The portal sits flush with the tent's existing collision circle.
		for x in [-1,1]:
			var jamb := k.group(entry,"Trim",Vector3(x*1.3,0,6.29))
			jamb.rotation.y = x*.2
			k.box(jamb,Vector3.UP*1.5,Vector3(.4,3,.42),IRIS,.09)
			for y in [.35,1.21,2.7]:
				k.box(jamb,Vector3.UP*y,Vector3(.45,.15,.48),trim,.04)
		k.box(entry,Vector3(0,3.29,SIGN_FACE-.44),Vector3(3.77,.95,.88),k.INDIGO,.1)
		for j in range(-4,5):
			var x := j*.4
			k.star(entry,Vector3(x,3.28,SIGN_FACE+.03),.4 if j==0 else .16,warm)
		for y in [2.83,3.75]:
			k.box(entry,Vector3(0,y,SIGN_FACE),Vector3(3.68,.09,.12),trim)
		for sign_x in [-1,1]:
			var post := Vector3(CORNER_X*sign_x,0,CORNER_Z*side)
			var tie := Vector3(sign_x*2.64,7.45,side*1.74)
			# The carousel and prize booth have their own finials to tie to.
			if sign_x>0:
				var target := (WHEEL if side>0 else PRIZES)-centre
				_string(root,tie,Vector3(target.x,WHEEL_PEAK if side>0 else BOOTH_PEAK,target.y))
				continue
			var pole := k.group(root,"Pennant pole",post)
			k.cyl(pole,Vector3.UP*MAST*.5,.12,.078,MAST,k.WOOD,8)
			k.cyl(pole,Vector3.UP*.45,.21,.18,.9,k.INDIGO,8)
			k.ball(pole,Vector3.UP*MAST,Vector3.ONE*.22,warm,8)
			_string(root,tie,post+Vector3.UP*MAST)
	k.batch_town(root)

func _prepare_carousel(town) -> void:
	# The first step out of Quay Stores can otherwise build six ponies
	# from their individual pieces. Keep only two meshes after loading.
	var root := k.group(town,"Wheel model",Vector3(WHEEL.x,0,WHEEL.y))
	k.cyl(root,Vector3.UP*.25,WHEEL_RADIUS,WHEEL_RADIUS,.5,k.INDIGO,PANELS)
	k.cyl(root,Vector3.UP*.51,WHEEL_RADIUS,WHEEL_RADIUS,.1,trim,PANELS)
	var turntable := k.group(root,"Ponies")
	k.cyl(turntable,Vector3.UP*.65,3.49,3.49,.22,k.WOOD,PANELS)
	k.cyl(turntable,Vector3.UP*.78,3.48,3.48,.05,VANILLA,PANELS)
	k.cyl(turntable,Vector3.UP*2.44,1.13,.97,3.4,PEACOCK,12)
	for i in HORSES:
		var horse := k.group(turntable,"Painted pony")
		horse.rotation.y = TAU*i/HORSES
		k.cyl(horse,Vector3(0,2.53,2.47),.064,.064,3.46,trim,8)
		k.star(horse,Vector3(0,2.57,1.11),.53,warm,6)
		var body := k.group(horse,"Saddle",Vector3(0,1.8+.21*(i%2),2.47))
		_pony(body,BUNTING[i])
	var ponies := k.town_mesh(turntable)
	turntable.free()
	var rim := WHEEL_RADIUS+.28
	k.cyl(root,Vector3.UP*4.07,rim,rim,.49,k.WINE,PANELS)
	for y in [3.8,CANOPY_Y]:
		k.cyl(root,Vector3.UP*y,rim+.06,rim+.06,.08,trim,PANELS)
	for parity in 2:
		var canvas := SurfaceTool.new()
		canvas.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(parity,PANELS,2):
			var a := Vector3(0,CANOPY_Y,rim).rotated(Vector3.UP,TAU*i/PANELS)
			var b := a.rotated(Vector3.UP,TAU/PANELS)
			k._facet(canvas,[a,b,Vector3.UP*WHEEL_PEAK],Vector3.UP)
			k.ball(root,a-Vector3.UP*.23,Vector3.ONE*.135,warm,8)
		k._piece(root,Vector3.ZERO,canvas.commit(),PEACOCK if parity else VANILLA)
	k.star(root,FINIAL,.65,trim,5)
	k.star(root,FINIAL,.65,trim,5).rotation.y=PI*.5
	var canopy := k.town_mesh(root)
	root.free()
	town.stream.detail(WHEEL,"Golden pony carousel",_carousel.bind(town,canopy,ponies))

func _carousel(green: Node3D, town, canopy: ArrayMesh, ponies: ArrayMesh) -> void:
	var root := k.group(green,"Golden pony carousel",Vector3(WHEEL.x,0,WHEEL.y))
	k._piece(root,Vector3.ZERO,canopy,null)
	var turntable := MerryGoRound.new()
	turntable.set_meta(&"animated",true)
	root.add_child(turntable)
	k._piece(turntable,Vector3.ZERO,ponies,null)
	town.animate_near(turntable,WHEEL)
	town._halo(root,FINIAL,2.5,LANTERN)

func _pony(p: Node3D, tint: Color) -> void:
	k.ball(p,Vector3.ZERO,Vector3(.64,.33,.29),VANILLA,8)
	k.ball(p,Vector3(0,.25,0),Vector3(.35,.19,.36),tint,8)
	k.ball(p,Vector3(.48,.37,0),Vector3(.24,.6,.23),VANILLA,8).rotation.z=-.43
	k.ball(p,Vector3(.85,.76,0),Vector3(.4,.24,.22),VANILLA,8).rotation.z=-.23
	k.ball(p,Vector3(.33,.57,0),Vector3(.18,.53,.24),tint,8).rotation.z=-.48
	k.ball(p,Vector3(-.73,-.13,0),Vector3(.18,.51,.19),tint,8).rotation.z=-.57
	for z in [-.18,.18]:
		k.ball(p,Vector3(.83,.82,z),Vector3.ONE*.058,k.DARK,6)
		k.cyl(p,Vector3(.63,1,z),.08,.01,.27,VANILLA,5)
		for side in [-1,1]:
			var foot := Vector3(side*.7,-.56+side*z,z)
			k.rod(p,Vector3(side*.39,0,z),foot,.096,VANILLA,6)
			k.ball(p,foot,Vector3(.14,.12,.12),k.DARK,6)

func _booth(fair: Node3D, pose: Transform3D, tint: Color, stock: Callable, tie: Vector3) -> void:
	var root := k.group(fair,"Craft booth")
	root.transform = pose
	k.box(root,Vector3.UP*.5,Vector3(3.81,.94,1.63),tint,.04)
	k.box(root,Vector3.UP*.99,Vector3(STALL.x,.14,STALL.z),k.WOOD,.04)
	for y in [.12,.85]:
		k.box(root,Vector3.UP*y,Vector3(3.84,.065,1.66),trim)
	for x in [-1.8,1.8]:
		k.cyl(root,Vector3(x,1.79,-.43),.096,.096,2.74,k.WOOD,8)
		k.ball(root,Vector3(x,2.59,.77),Vector3(.18,.24,.18),warm,8)
		k.rod(root,Vector3(x,2.75,.77),Vector3(x,3.12,-.43),.052,k.WOOD)
	for i in range(-4,5):
		var colour := VANILLA if i%2 else tint
		k.box(root,Vector3(i*.48,3.02,0),Vector3(.48,.1,2.32),colour).rotation.x=.28
		k.box(root,Vector3(i*.48,2.61,1.09),Vector3(.48,.27,.16),colour,.075)
		if i%2==0:
			for side in [-1,1]:
				k.star(root,Vector3(i*.4,.52,side*.825),.21,trim)
	k.cyl(root,Vector3.UP*4,.055,.055,1.89,k.WOOD,6)
	k.ball(root,Vector3.UP*BOOTH_PEAK,Vector3.ONE*.145,warm,8)
	stock.call(root)
	if not tie.is_zero_approx():
		_string(fair,root.position+Vector3.UP*BOOTH_PEAK,tie)
	k.batch_town(fair)

func _prizes(root: Node3D) -> void:
	for i in 5:
		var x := float(i-2)*.62
		var head := Vector3(x,1.54,.28)
		var tint: Color = BUNTING[i] if i%2 else VANILLA
		k.ball(root,head-Vector3.UP*.27,Vector3(.19,.23,.18),tint,8)
		k.ball(root,head,Vector3.ONE*.24,tint,8)
		for side in [-1,1]:
			k.ball(root,head+Vector3(side*.12,.26,0),Vector3(.078,.22,.08),tint,8).rotation.z=-side*.24
			k.ball(root,head+Vector3(side*.085,0,.22),Vector3.ONE*.039,k.DARK,6)
		k.ball(root,head+Vector3(0,-.073,.23),Vector3.ONE*.045,ROSE,6)
	for i in 6:
		var x := -1.75 if i<3 else 1.75
		var bulb := Vector3(x+.43*(i%3-1),4.44 if i%3==1 else 3.87,-.21)
		k.rod(root,Vector3(x,3.08,-.39),bulb,.014,k.CREAM,5)
		k.ball(root,bulb,Vector3(.32,.43,.32),BUNTING[i],8)

func _gallery(root: Node3D) -> void:
	# Three little pictures, painted using overlapping silhouettes.
	for i in 3:
		var frame := k.group(root,"Framed view",Vector3((i-1)*1.23,1.72,0))
		frame.rotation.x = -.15
		k.box(frame,Vector3.ZERO,Vector3(1.18,1.37,.11),trim,.04)
		k.box(frame,Vector3.BACK*.064,Vector3(1.05,1.26,.04),[APRICOT,LAPIS_SKY,ROSE][i])
		k.ball(frame,Vector3(.17,.29,.096),Vector3(.18,.18,.016),warm,12)
		for side in [-1,1]:
			var hill := k.cyl(frame,Vector3(.2*side,-.2,.134+.02*side),.32,.01,.56,PEACOCK if side<0 else IRIS,4)
			hill.scale.z = .05
		k.box(frame,Vector3(0,-.46,.17),Vector3(1.04,.33,.03),MINT)
		k.box(frame,Vector3(.16,-.43,.194),Vector3(.33,.04,.01),VANILLA)

func _pottery(root: Node3D) -> void:
	k.box(root,Vector3(0,1.29,-.46),Vector3(3.37,.45,.54),k.WOOD)
	for row in 2:
		for i in 5:
			var base := Vector3((i-2)*.62,1.06+row*.45,.3-row*.75)
			var tint: Color = BUNTING[(i+3*row)%BUNTING.size()]
			var neck := .33+.12*((i+row)%3)
			k.ball(root,base+Vector3.UP*.26,Vector3(.258,.29,.258),tint,10)
			k.cyl(root,base+Vector3.UP*.25,.27,.27,.059,trim,10)
			k.cyl(root,base+Vector3.UP*(.25+neck*.5),.21,.124,neck,tint,10)
			k.cyl(root,base+Vector3.UP*(.25+neck),.16,.17,.065,VANILLA,10)
			k.cyl(root,base+Vector3.UP*(.29+neck),.12,.12,.016,k.DARK,10)

func _music_circle(art: Node3D) -> void:
	var stage := k.group(art,"Buskers' mosaic",Vector3(STAGE.x,0,STAGE.y))
	var bands := [[MUSIC_RADIUS,trim],[2.98,k.INDIGO],[2.52,trim],[2.45,PEACOCK]]
	for i in bands.size():
		var r: float = bands[i][0]
		k.cyl(stage,Vector3.UP*.003*i,r,r,.024,bands[i][1],48)
	k.star(stage,Vector3.UP*.032,2.19,trim,8).rotation.x=-PI*.5
	for i in 16:
		var radial := Vector3.BACK.rotated(Vector3.UP,TAU*i/16)
		k.star(stage,radial*2.77+Vector3.UP*.041,.18,VANILLA).rotation.x=-PI*.5
	var player := k.group(stage,"Brass gramophone",GRAMOPHONE)
	k.box(player,Vector3.UP*.5,Vector3(1.25,.94,1.02),k.WOOD,.07)
	for y in [.15,.93]:
		k.box(player,Vector3.UP*y,Vector3(1.28,.06,1.05),trim)
	k.cyl(player,Vector3.UP,.43,.43,.08,k.DARK,16)
	k.cyl(player,Vector3.UP*1.05,.14,.14,.025,ROSE)
	var bend := Vector3(.43,1.7,.23)
	k.rod(player,Vector3(.43,1,.23),bend,.072,trim)
	k.rod(player,Vector3(.43,1.13,.23),Vector3(.14,1.11,.27),.036,trim)
	var horn := k.group(player,"Bell",bend)
	horn.quaternion = Quaternion(Vector3.UP,Vector3(-.52,.7,-.8).normalized())
	k.cyl(horn,Vector3.UP*.27,.074,.185,.54,trim,10)
	k.cyl(horn,Vector3.UP*.82,.185,.57,.56,trim,10)
	k.cyl(horn,Vector3.UP*1.1,.59,.61,.085,trim,10)
	k.cyl(horn,Vector3.UP*1.15,.53,.53,.02,k.mat(APRICOT,0,.33),10)
	k.cyl(horn,Vector3.UP*1.17,.36,.36,.02,k.BRASS,10)
	k.cyl(horn,Vector3.UP*1.19,.19,.19,.02,k.DARK,10)
	k.star(player,Vector3(0,.56,-.52),.28,trim)
	k.batch_town(stage)
