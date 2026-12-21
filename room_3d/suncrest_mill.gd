extends RefCounted
## Suncrest's white sails, distinct from the capital's Windmill Farm.
## A cheap skyline occupies the same angle on the camera until the real
## village is in view. No second viewport or change to the far plane.
const Road := preload("res://room_3d/suncrest_route.gd")
const Kit := preload("res://room_3d/kit.gd")
const BASE := Vector3(Road.MILL.x,Road.RISE,Road.MILL.y)
const FOOT := 4.1
const HEIGHT := 13.0
const HUB := Vector3(0,12.7,4.45)
const BLADE := 10.35
const TIP := 2.04
const TURN := .24
const HORIZON := preload("res://room_3d/skyline.gdshader")
const VIEW := .68
const APPROACH := 27.
const CREST_BLEND := 23.
# The front cottages stand about 34 m in front of the mill. Keep the
# silhouette until their full models are visible through the fog.
const FIRST_ROOF := 33.5
const FOG_HANDOVER := .78
const NEAR_HILL := 17.
const FAR_HILL := 80.
const BLEND_START := 154.
const BLEND_END := 332.
const FIR := Color("274e48")
const TREES := [-42.,-34.,-22.,-17.,-7.,13.,21.,29.,39.,46.]
const CREAM := Color("ffeaba")
const RED := Color("973539")
const RUST := Color("c6562e")
const TIMBER := Color("582c34")
const LINEN := Color("fffdf0")
const SLATE := Color("51425b")
var k: Kit
var skyline: Node3D
var ridge: Node3D
var slope_paint := ShaderMaterial.new()
var silhouette: Node3D
var mill: Node3D
var sails: Node3D
var angle := PI*.24

func build(town) -> void:
	k = town.kit
	var body: StaticBody3D = town._block(town,Vector3(FOOT*2,HEIGHT,FOOT*2),true)
	body.position = BASE
	town._footprint(body,Vector3(FOOT*2,HEIGHT,FOOT*2))
	town.stream.detail(Road.MILL,"Suncrest windmill",_mill)
	skyline = k.group(town,"Distant Suncrest")
	skyline.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	skyline.hide()
	_tower(skyline,false)
	silhouette = _rotor(skyline,false)
	var tower_paint := ShaderMaterial.new()
	tower_paint.shader = HORIZON
	for surface in skyline.find_children("*","MeshInstance3D",true,false):
		surface.material_override = tower_paint
	_ridge()
	for mesh: MeshInstance3D in skyline.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# A succession of overlapping slopes below the skyline. The final rows
# fade into the live ground fog. Their skirts extend below the real land
# even when drawing the ridge at a tenth of its size on Low.
func _ridge() -> void:
	const WIDTH := 156
	const STRIDE := 6
	const ROWS := [Vector2(-12,0),Vector2(4,-.5),Vector2(18,.5),Vector2(34,.1),
		Vector2(38,-.45),Vector2(44,-2.5),Vector2(48,-8),Vector2(55,-20),Vector2(62,-32),Vector2(66,-55),Vector2(70,-88)]
	const TINTS := [Color("497754"),Color("a6bb56"),Color("eed05b"),Color("b8bb48"),
		Color("cca63b"),Color("bbaf46"),Color("739e4b"),Color("669a52"),Color("7eab72"),Color("7ab599"),Color("8eb5a9")]
	var soil := SurfaceTool.new()
	soil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := WIDTH*2/STRIDE+1
	for i in ROWS.size():
		for j in span:
			var x := float(j*STRIDE-WIDTH)
			var sample: Vector2 = ROWS[i]
			var roll := 2.*sin(x*.091+i*.53)+cos(x*.223+i*.27)
			var y := sample.y+roll*smoothstep(4.,40.,absf(x))+absf(x)*.019
			var tint: Color = TINTS[i].darkened(.21+.08*sin(x*.3+i))
			tint.a = 1.-smoothstep(28.,WIDTH,absf(x))
			soil.set_color(tint)
			soil.set_normal(Vector3.UP)
			soil.add_vertex(Vector3(x,y,sample.x))
			if i>0 and j>0:
				var corner: int = i*span+j
				for offset in [-span-1,-span,0,-span-1,0,-1]:
					soil.add_index(corner+offset)
	slope_paint.shader = HORIZON
	ridge = k.group(skyline,"Crest")
	k._piece(ridge,Vector3.ZERO,soil.commit(),slope_paint)
	# One small batch on the far skyline. Vary roof heights and tree
	# crowns to keep the cottages legible between the two entrance trees.
	var village := k.group(ridge,"Hillside")
	for x: float in TREES:
		var p := Vector3(x,5.25+sin(x*.31),2.+cos(x)*1.5)
		k.cyl(village,p,3.6,.12,12.+sin(x)*3.,FIR,6)
		k.cyl(village,p+Vector3.UP*3.,2.5,.08,7.35,FIR.lightened(.12),6)
	_cottages(village)
	var rooftops := k._piece(ridge,Vector3.ZERO,k.town_mesh(village),slope_paint)
	rooftops.sorting_offset = 1.
	village.free()

func _cottages(village: Node3D) -> void:
	const Village := preload("res://room_3d/suncrest_village.gd")
	const WALL := Village.Cottage.WALL
	for i in Village.HOMES.size():
		# Use the actual plots and roof pitches so the first cottages
		# emerging from the mist line up with their distant gables.
		var plot: Vector3 = Village.HOMES[i]
		var house := k.group(village,"Cottage",Road.ground(Vector2(plot.x,plot.y))-BASE)
		house.rotation.y = plot.z*PI*.5
		var style: Array = Village.HOME_PAINT[i%Village.HOME_PAINT.size()]
		var height: float = style[3]
		var gable := PrismMesh.new()
		gable.size = Vector3(WALL.x,height,WALL.z)
		var eaves := Vector3.UP*WALL.y
		k.box(house,eaves*.5,WALL,style[0])
		k._piece(house,eaves+Vector3.UP*height*.5,gable,style[0])
		k.box(house,eaves,Vector3(WALL.x+.2,.34,WALL.z+.2),TIMBER)
		k.box(house,eaves*.5,Vector3(WALL.x+.2,.22,WALL.z+.2),TIMBER)
		for side in [-1.,1.]:
			var slope := Vector3(side*WALL.x*.5,-height,0)
			var top := eaves+Vector3.UP*(height+.22)
			var thatch := k.box(house,top+slope*.5,Vector3(slope.length()+.62,.5,6.54),Village.SUN)
			thatch.rotation.z = -side*atan2(height,WALL.x*.5)
			k.box(house,Vector3(side*2.23,3.47,0),Vector3(1.22,1.5,WALL.z+.15),TIMBER)
			k.box(house,Vector3(0,3.47,side*1.27),Vector3(WALL.x+.15,1.5,1.03),TIMBER)
			for z in [-2.77,2.77]:
				k.box(house,Vector3(side*3.65,2.6,z),Vector3(.35,WALL.y,.35),TIMBER)
		k.box(house,eaves+Vector3(-2.3,1.86,-1.1),Vector3(.84,3.76,.92),RED)

func _blend_ridge(gap: float, far_plane: float) -> void:
	var end := FIRST_ROOF+far_plane*FOG_HANDOVER
	var fade := smoothstep(end,end+CREST_BLEND,gap)
	ridge.visible = fade>0.
	if ridge.visible:
		slope_paint.set_shader_parameter("opacity",fade)
		# More hillside is needed below the rooftops from the far bank.
		var skirt := lerpf(NEAR_HILL,FAR_HILL,smoothstep(BLEND_START,BLEND_END,gap))
		slope_paint.set_shader_parameter("skirt",skirt)

func present(camera: Camera3D, here: Vector2, delta: float) -> void:
	if here.y>Road.MOUTH.y+APPROACH or (absf(here.x-Road.MOUTH.x)>Road.HALF_VALLEY+6. or here.y<Road.LIMIT-6.):
		skyline.hide()
		return
	if not Settings.reduced_motion:
		angle = fposmod(angle-TURN*delta,TAU)
	var eye := camera.position
	var gap := eye.distance_to(BASE)
	# The eye trails the player by nearly twelve metres on entry. Use
	# the same fog threshold as the cottages to show the real facade
	# before the player reaches the stalls, even on Low.
	var handover := camera.far*FOG_HANDOVER
	var nearby := is_instance_valid(mill) and not mill.is_queued_for_deletion()
	var far := gap>handover or not nearby
	if nearby:
		mill.visible = not far
		sails.rotation.z = angle
	skyline.visible = far
	if far:
		# Scaling about the eye preserves the projected outline when the
		# two models trade places, even at the shortest draw distance.
		_blend_ridge(gap,camera.far)
		# Let fog on the silhouette reach the real depth at the handover.
		var fade := smoothstep(handover,handover+CREST_BLEND,gap)
		var horizon := lerpf(handover,camera.far*VIEW,fade)
		var ratio := minf(1.,horizon/maxf(.01,gap))
		skyline.transform = Transform3D(Basis.from_scale(Vector3.ONE*ratio),eye.lerp(BASE,ratio))
		silhouette.rotation.z = angle

func _mill(root: Node3D) -> void:
	mill = root
	root.position = BASE
	_tower(root,true)
	sails = _rotor(root,true)

func _tower(parent: Node3D, detailed: bool) -> void:
	var root := k.group(parent,"Tower assembly")
	k.cyl(root,Vector3.UP*HEIGHT*.5,FOOT,2.57,HEIGHT,CREAM,16)
	k.cyl(root,Vector3.UP*(HEIGHT+1.66),3.56,.48,3.62,RED,12)
	k.cyl(root,Vector3.UP*HEIGHT,3.7,3.42,.42,RUST,12)
	k.cyl(root,Vector3.UP*16.96,.48,.05,1.52,k.GOLD,8)
	k.cyl(root,Vector3.UP*6.38,4.32,4.41,.48,TIMBER,16)
	# Keep the base, door and dark window openings in the distant mesh.
	# The gallery, braces, glass and lights belong to the streamed model.
	k.cyl(root,Vector3.UP*.61,4.19,4.,1.22,SLATE,16)
	k.box(root,Vector3(0,1.29,4.04),Vector3(2.33,2.58,.19),TIMBER)
	k.box(root,Vector3(0,1.17,4.17),Vector3(2.,2.34,.14),RED)
	const BAYS := 16
	for i in range(0,BAYS,1 if detailed else 2):
		var face := k.group(root,"Mill bay")
		face.rotation.y = i*TAU/BAYS
		if detailed:
			k.box(face,Vector3(0,7,4.21),Vector3(.14,1.35,.14),TIMBER)
			k.box(face,Vector3(0,7.54,4.21),Vector3(1.79,.13,.14),k.WOOD)
			k.rod(face,Vector3(0,4.73,3.48),Vector3(0,6.22,4.21),.11,TIMBER,6)
			k.box(face,Vector3(.09,14.64,1.99),Vector3(.16,4.85,.17),RUST).rotation.x = -.72
		if i%2==0:
			for h in [3.56,9.37]:
				var window := k.group(face,"Mill light",Vector3(0,h,4.1-h*.118))
				window.rotation.x = -.12
				k.box(window,Vector3.ZERO,Vector3(1.02,1.82,.19),TIMBER)
				if detailed:
					k.box(window,Vector3.BACK*.10,Vector3(.76,1.52,.06),k.lantern(Color("ffc263"),.8,true))
					k.box(window,Vector3.BACK*.15,Vector3(.09,1.54,.09),TIMBER)
					k.box(window,Vector3.BACK*.15,Vector3(.79,.096,.09),TIMBER)
	if detailed:
		k.cyl(root,Vector3.UP*1.23,4.1,4.03,.13,k.BRASS,16)
		for y in [.44,1.96]:
			k.box(root,Vector3(0,y,4.28),Vector3(2.11,.17,.1),k.WOOD)
		k.star(root,Vector3(0,1.3,4.28),.44,k.GOLD,8)
		k.cyl(root,Vector3(0,HUB.y,2.53),.46,.46,3.41,TIMBER).rotation.x=PI*.5
	# The construction pivots have served their purpose once batched.
	k._piece(parent,Vector3.ZERO,k.town_mesh(root),null)
	root.free()

func _rotor(root: Node3D, detailed: bool) -> Node3D:
	var pivot := k.group(root,"Linen sails",HUB)
	var arms := k.group(pivot,"Sail assembly")
	const START := 3.0
	const SPAN := BLADE-START
	for i in 4:
		var wing := k.group(arms,"Sail")
		wing.rotation.z = PI*.5*i
		k.box(wing,Vector3(0,BLADE*.5,0),Vector3(.27,BLADE,.25),TIMBER)
		k.box(wing,Vector3(TIP*.5,BLADE-SPAN*.5,0),Vector3(TIP,SPAN,.103),LINEN)
		k.box(wing,Vector3(TIP,BLADE-SPAN*.5,0),Vector3(.15,SPAN,.14),k.WOOD)
		for j in (6 if detailed else 2):
			var height := START+SPAN*float(j)/(5 if detailed else 1)
			k.box(wing,Vector3(TIP*.5,height,0),Vector3(TIP+.12,.13,.17),k.WOOD)
		k.box(wing,Vector3(TIP*.5,BLADE-.5,0),Vector3(TIP-.18,.31,.13),RUST)
	k.cyl(arms,Vector3.BACK*.15,.75,.72,.63,TIMBER).rotation.x=PI*.5
	k.star(arms,Vector3.BACK*.49,.6,k.GOLD,8)
	k._piece(pivot,Vector3.ZERO,k.town_mesh(arms),null)
	arms.free()
	pivot.rotation.z = angle
	return pivot
