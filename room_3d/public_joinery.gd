extends "res://room_3d/public_craft.gd"
## The carpenters at the inn, the bakery and the forge all work to the
## same seat and arm heights. The player and waiter use those measures.
## The seven patterns below share no transforms or occupancy state.
const Sites := preload("res://room_3d/branch_sites.gd")
const Furniture := preload("res://room_3d/furniture.gd")
const RAIL := Furniture.ARM_HEIGHT
const SEAT := Furniture.SEAT_HEIGHT
const SIZE := Furniture.READING_SIZE
const BACK := (Furniture.BACK_FACE-SIZE.z*.5)*.5
const WIDTH := Furniture.SEAT_WIDTH
const STILE := (WIDTH+SIZE.x)*.25
const LEG := SIZE.x*.5-.083
const FOOT := SIZE.z*.5-.091
const PAD := .147
const LINEN := Color("fff2cb")
const ASH := Color("a75d2a")
const EBONY := Color("352332")
const STEEL := Color("565774")
const OXIDE := Color("de6c2d")
const PINE_GREEN := Color("2d765d")
const TIMBER := Color("713f2e")
const WOOL := Color("a42e45")
const PLUM := Color("79326f")
const INDIGO := Color("254974")
const RUSH := Color("d99b41")
const SEATS := {
	"Tideglass":[NAVY,TEAL,GOLD], "Suncrest":[ASH,RUSH,WOOL],
	"Mossbell":[TIMBER,PINE_GREEN,RUSH], "Cinderstep":[EBONY,OXIDE,STEEL],
	"Cairnwatch":[TIMBER,WOOL,LINEN], "Crownmere":[PLUM,PLUM,GOLD],
	"Driftlight":[INDIGO,Color("078583"),LINEN]
}
# Only meshes and a glass template. Never a live occupant or an order.
var sash:Mesh
var pane:Mesh
var glass:ShaderMaterial
var offset:Vector3
var housing:Mesh
var masonry:Mesh
var surrounds:Dictionary[String,Mesh] = {}
var coals:Mesh
var taper:Mesh
var mouldings := {}
var chairs := {}

# Use the same plank scale across an entire bay, including the two
# triangles between the window and the corners. Make the brass lip
# follow the plan so it still reads when those walls cut away.
func planks(root:Node3D,id:String) -> ShaderMaterial:
	var outline := Sites.rails(id,1.)
	outline.append_array(Sites.rails(id,-1.))
	var bounds := Rect2(Vector2.ZERO,Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(Vector2(p.x,p.z))
	var boards := ShaderMaterial.new()
	boards.shader = preload("res://room_3d/floor.gdshader")
	boards.set_shader_parameter("room",bounds.size)
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge := k.group(root,"Brass nosing")
	for i in outline.size():
		var a := outline[i-1]
		var b := outline[i]
		for p:Vector3 in [Vector3.ZERO,a,b]:
			face.set_uv((Vector2(p.x,p.z)-bounds.position)/bounds.size)
			face.set_normal(Vector3.UP)
			face.add_vertex(p)
		var frame := Sites.panel(a,b)
		var span := a.distance_to(b)
		var rail := k.group(edge,"Rim")
		rail.transform = frame
		k.box(rail,Vector3(0,-.109,.056),Vector3(span,.214,.13),TIMBER,.011)
		k.box(rail,Vector3(0,-.098,-.011),Vector3(span,.024,.028),k.BRASS)
	k.batch_town(edge)
	k._piece(root,Vector3.ZERO,face.commit(),boards).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return boards

# The underside uses the same outline as the floor. Its local +Z
# points down so the ordinary wall cutaway also works from overhead.
# A pair of rooms can share a lining where the timber and bays match.
const CROSSBEAMS := [-5.13,-2.39,0.,2.39,5.13]
const STAIN := Color("995538")
const GROOVE := Color("633339")
var linings:Dictionary[Array,ArrayMesh] = {}

func ceiling(root:Node3D,id:String,height:float) -> MeshInstance3D:
	var city := Sites.town(id)
	var key := [city,Sites.BAYS.get(id,[])]
	if not linings.has(key):
		var pattern := k.group(root,"Lining pattern")
		var timber:Array = SEATS[city]
		var edge := Sites.rails(id,1.)
		edge.append_array(Sites.rails(id,-1.))
		var boards := SurfaceTool.new()
		boards.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in edge.size():
			for p:Vector3 in [Vector3.ZERO,edge[i],edge[i-1]]:
				boards.set_normal(Vector3.BACK)
				boards.add_vertex(Vector3(p.x,p.z,0))
		boards.index()
		k._piece(pattern,Vector3.ZERO,boards.commit(),STAIN.lerp(timber[1],.17))
		for i in range(-11,12):
			k.box(pattern,Vector3(i*.784,0,.011),Vector3(.028,Sites.FLOOR.y,.022),GROOVE)
		for x:float in [-6.67,-2.28,2.28,6.67]:
			k.box(pattern,Vector3(x,0,.049),Vector3(.258,Sites.FLOOR.y,.098),PINE)
			k.box(pattern,Vector3(x,0,.106),Vector3(.074,Sites.FLOOR.y,.017),timber[0])
		for z:float in CROSSBEAMS:
			var left := _end(id,-1.,z)
			var right := _end(id,1.,z)
			var at := Vector3((left+right)*.5,z,.103)
			k.box(pattern,at,Vector3(right-left,.253,.206),PINE)
			k.box(pattern,at+Vector3.BACK*.117,Vector3(right-left,.166,.032),timber[0])
			for x:float in [-6.67,-2.28,2.28,6.67]:
				k.box(pattern,Vector3(x,z,.211),Vector3(.349,.349,.093),timber[1])
				k.box(pattern,Vector3(x,z,.266),Vector3(.157,.157,.017),timber[2]).rotation.z = PI*.25
		linings[key] = k.town_mesh(pattern)
		pattern.free()
	var top := k._piece(root,Vector3.UP*height,linings[key],null)
	top.name = "Rafters"
	top.rotation.x = PI*.5
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return top

func _end(id:String,side:float,z:float) -> float:
	var line := Sites.rails(id,side)
	for i in line.size()-1:
		var a := line[i]
		var b := line[i+1]
		var u := inverse_lerp(a.z,b.z,z)
		if u>=0. and u<=1.:
			return lerpf(a.x,b.x,u)
	return side*Sites.FLOOR.x*.5

func seat(root:Node3D,city:String) -> void:
	if not chairs.has(city):
		var join := k.group(root,"Chair pattern") as Node3D
		var colours:Array = SEATS[city]
		_base(join,city,colours[0],colours[1],colours[2])
		match city:
			"Tideglass": _wheel_back(join)
			"Suncrest": _spindles(join)
			"Mossbell": _leaves(join)
			"Cinderstep": _rivets(join)
			"Cairnwatch": _wool(join)
			"Crownmere": _arches(join)
			"Driftlight": _canvas(join)
		chairs[city] = k.town_mesh(join)
		join.free()
	k._piece(root,Vector3.ZERO,chairs[city],null)

func backrest(city:String) -> AABB:
	var bounds:AABB = chairs[city].get_aabb()
	var far := bounds.end
	far.z = Furniture.BACK_FACE
	bounds.end = far
	return bounds

func _base(root:Node3D,city:String,wood:Color,tint:Color,piping:Color) -> void:
	var depth := Furniture.SEAT_FRONT-Furniture.BACK_FACE
	var centre := Furniture.BACK_FACE+depth*.5
	k.box(root,Vector3(0,SEAT-PAD-.044,0),Vector3(SIZE.x-.058,.115,depth),wood,.021)
	k.box(root,Vector3(0,SEAT-PAD*.5,centre),Vector3(WIDTH,PAD,depth),tint,.053)
	k.box(root,Vector3(0,SEAT-PAD*.54,centre),Vector3(WIDTH+.004,.017,depth+.004),piping)
	for s:float in [-1.,1.]:
		for leg:float in [-1.,1.]:
			var foot := Vector3(s*LEG,0,leg*FOOT)
			var x := -.69 if city=="Driftlight" else 1.
			k.rod(root,foot,Vector3(s*LEG,.328,leg*FOOT*x),.049,wood,7)
			k.cyl(root,foot+Vector3.UP*.056,.055,.055,.053,piping,7)
		var post := Vector3(s*STILE,0,0)
		k.cyl(root,post+Vector3(0,.51,FOOT-.043),.034,.041,.49,wood,7)
		k.box(root,post+Vector3(0,RAIL-.037,0),Vector3(.074,.074,.876),wood,.021)
		k.ball(root,post+Vector3(0,RAIL-.038,.424),Vector3.ONE*.041,piping,7)
		var top := 1.209 if city in ["Cinderstep","Driftlight"] else 1.417
		k.cyl(root,post+Vector3(0,.5*(.31+top),BACK),.049,.04,top-.31,wood,7)
		k.ball(root,post+Vector3(0,top,BACK),Vector3.ONE*.058,piping,7)

func _bar(root:Node3D,y:float,h:float,tint:Color) -> void:
	k.box(root,Vector3(0,y,BACK),Vector3(STILE*2.,h,.076),tint,.018)

func _wheel_back(root:Node3D) -> void:
	_bar(root,.658,.152,NAVY)
	_bar(root,1.317,.118,TEAL)
	var hub := Vector3(0,.996,BACK)
	for i in 8:
		var a := Vector3.UP.rotated(Vector3.BACK,PI*.25*i)
		var b := a.rotated(Vector3.BACK,PI*.25)
		k.rod(root,hub+a*.32,hub+b*.32,.037,TEAL,6)
		k.rod(root,hub,hub+a*.37,.024,GOLD,6)
	k.cyl(root,hub,.103,.103,.09,GOLD,10).rotation.x = PI*.5

func _spindles(root:Node3D) -> void:
	_bar(root,.692,.194,ASH)
	for i in range(-3,4):
		var top := 1.412-.133*absf(i/3.)
		k.cyl(root,Vector3(i*.122,(top+.687)*.5,BACK),.023,.028,top-.687,RUSH,6)
	for s:float in [-1.,1.]:
		k.rod(root,Vector3(STILE*s,1.243,BACK),Vector3(0,1.43,BACK),.063,ASH)
	k.cyl(root,Vector3(0,1.298,BACK),.133,.133,.083,GOLD,12).rotation.x = PI*.5

func _leaves(root:Node3D) -> void:
	_bar(root,.623,.15,TIMBER)
	k.rod(root,Vector3(0,.62,BACK),Vector3(0,1.449,BACK),.043,RUSH)
	for s:float in [-1.,1.]:
		for y in [.824,1.093]:
			var bud := Vector3(.239*s,y+.089,BACK)
			k.ball(root,bud,Vector3(.268,.127,.039),PINE_GREEN if y<1. else Color("89ae3d"),9).rotation.z = s*.517
			k.rod(root,bud+Vector3(-s*.218,-.113,0),bud+Vector3(s*.22,.119,0),.017,GOLD,5)
	k.ball(root,Vector3(0,1.405,BACK),Vector3(.087,.115,.052),CORAL,8)

func _rivets(root:Node3D) -> void:
	_bar(root,.645,.197,STEEL)
	_bar(root,1.173,.158,OXIDE)
	for s:float in [-1.,1.]:
		k.rod(root,Vector3(STILE*s,.682,BACK),Vector3(-STILE*s,1.184,BACK),.047,STEEL,5)
		for h in [.644,1.174]:
			k.cyl(root,Vector3(s*.375,h,BACK),.042,.042,.105,GOLD,6).rotation.x = PI*.5
	k.box(root,Vector3(0,.916,BACK),Vector3(.208,.208,.104),OXIDE).rotation.z = PI*.25

func _wool(root:Node3D) -> void:
	k.box(root,Vector3(0,.913,BACK),Vector3(STILE*2.,.815,.061),WOOL,.021)
	for h in [.59,1.282]:
		_bar(root,h,.098,TIMBER)
		_bar(root,h+.085,.046,LINEN)
	for i in [-1,0,1]:
		k.box(root,Vector3(i*.296,.951,BACK),Vector3(.197,.197,.089),LINEN).rotation.z = PI*.25
		k.box(root,Vector3(i*.296,.951,BACK),Vector3(.105,.105,.097),PINE_GREEN).rotation.z = PI*.25

func _arches(root:Node3D) -> void:
	_bar(root,.712,.397,PLUM)
	for i in [-1.,0.,1.]:
		var foot := Vector3(i*.157,.901,BACK)
		for s:float in [-1.,1.]:
			var shoulder := foot+Vector3(s*.15,.273,0)
			k.rod(root,foot+Vector3.RIGHT*s*.15,shoulder,.027,GOLD,6)
			k.rod(root,shoulder,foot+Vector3.UP*.49,.036,GOLD,6)
	_bar(root,1.409,.104,PLUM)
	k.star(root,Vector3(0,1.429,BACK+.046),.118,GOLD)

func _canvas(root:Node3D) -> void:
	for i in 7:
		k.box(root,Vector3((i-3)*.14,.947,BACK),Vector3(.14,.458,.046),[INDIGO,LINEN,CORAL,LINEN,TEAL,LINEN,INDIGO][i])
	for h in [.712,1.171]:
		_bar(root,h,.073,INDIGO)

# Trim stays on the same cutaway wall as its view. Side lamps hang
# 1.63 m from the centre and the sill begins at 1.24 m. Keep the
# glass, lamp and sightline between them clear.
var casings := {}
const SILL := preload("res://room_3d/architecture.gd").SILL
const PANEL := .21
const TOP := 4.24
const SILL_TRIM := 1.07

func casing(wall:Node3D,city:String) -> Mesh:
	if casings.has(city):
		return casings[city]
	var part := k.group(wall,"Window surround") as Node3D
	for side:float in [-1.,1.]:
		var edge := side*SILL_TRIM
		var low := Vector3(edge,SILL,PANEL)
		var high := Vector3(edge,TOP,PANEL)
		match city:
			"Tideglass":
				# A fishing net wrapped around a pair of spare oars.
				k.rod(part,low,high,.056,ASH,6)
				k.box(part,low+Vector3.UP*.397,Vector3(.29,.765,.108),TEAL,.051)
				for i in 6:
					var pos := low+Vector3(0,.93+i*.35,0)
					k.rod(part,pos,pos+Vector3(.295*side,.316,0),.027,LINEN,5)
					k.rod(part,pos+Vector3(.295*side,0,0),pos+Vector3.UP*.316,.023,RUSH,5)
				k.cyl(part,high,.096,.096,.212,GOLD,7)
			"Suncrest":
				k.box(part,low+Vector3.UP*1.49,Vector3(.194,3.09,.134),ASH)
				for y in [.08,.88,1.68,2.48]:
					var p := low+Vector3(.022*side,y,.081)
					for step in 3:
						k.ball(part,p+Vector3(.117*side,.25+step*.177,0),Vector3(.093,.213,.046),RUSH,7).rotation.z = -.64*side
					k.ball(part,p+Vector3.UP*.529,Vector3(.073,.185,.058),GOLD,7)
				k.rod(part,high+Vector3.DOWN*.644,Vector3(side*.51,TOP,PANEL),.084,TIMBER)
			"Mossbell":
				for step in 8:
					var dir := 1. if step%2==0 else -1.
					var p := low+Vector3(dir*.066,.014+step*.368,0)
					k.rod(part,p,p+Vector3(-dir*.132,.368,0),.054,TIMBER,7)
					k.ball(part,p+Vector3(.135*side,.124,.035),Vector3(.211,.105,.106),PINE_GREEN if dir<0 else Color("79ac43"),8).rotation.z = dir*.72
					if step%3==1:
						k.ball(part,p+Vector3(.143*side,.16,.133),Vector3.ONE*.079,CORAL,7)
			"Cinderstep":
				k.cyl(part,low+Vector3.UP*1.45,.132,.132,3.17,BRONZE,9)
				for y in [1.14,1.36,2.71,4.06]:
					var p := Vector3(edge,y,PANEL)
					k.cyl(part,p,.178,.178,.153,EBONY,8)
					k.cyl(part,p,.183,.183,.046,OXIDE,8)
				k.rod(part,high,Vector3(side*.542,TOP,PANEL),.132,BRONZE)
			"Cairnwatch":
				k.box(part,low+Vector3.UP*1.518,Vector3(.473,3.117,.136),WOOL,.044)
				for y in [1.27,1.369,3.946,4.045]:
					k.box(part,Vector3(edge,y,PANEL+.068),Vector3(.471,.058,.022),LINEN)
				for mark in 3:
					var p := low+Vector3(0,.622+mark*.774,.073)
					k.box(part,p,Vector3(.261,.261,.029),LINEN).rotation.z = PI*.25
					k.box(part,p+Vector3.BACK*.015,Vector3(.164,.164,.038),INDIGO).rotation.z = PI*.25
			"Crownmere":
				k.cyl(part,Vector3(edge,2.159,PANEL),.176,.127,2.153,LINEN,10)
				for y in [1.198,3.202]:
					k.box(part,Vector3(edge,y,PANEL),Vector3(.478,.24,.48),LINEN,.03)
					k.cyl(part,Vector3(edge,y+.126,PANEL),.225,.256,.054,GOLD)
				for step in 5:
					var angle := float(step+.5)*.1*PI
					var point := Vector3(edge*cos(angle),3.252+1.075*sin(angle),PANEL)
					k.box(part,point,Vector3(.244,.321,.302),LINEN,.017).rotation.z = angle*side
			"Driftlight":
				var tie := Vector3(edge,2.073,PANEL)
				for step in 5:
					var tint := LINEN if step%2 else TEAL
					var x := Vector3.RIGHT*side*(step-1.4)
					k.rod(part,tie+x*.036,high+x*.122,.084,tint)
					k.rod(part,tie+x*.036,low+x*.093,.075,tint)
				k.cyl(part,tie,.168,.169,.125,CORAL)
				k.star(part,tie+Vector3.BACK*.169,.141,GOLD)
	casings[city] = k.town_mesh(part)
	part.free()
	return casings[city]
