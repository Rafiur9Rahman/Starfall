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
const VIEW := .68
const APPROACH := 27.
const CREST_END := 179.
const CREST_BLEND := 30.
const FIR := Color("274e48")
const TREES := [-42.,-34.,-22.,-17.,-7.,13.,21.,29.,39.,46.]
const ROOFS := [Vector2(-28,6),Vector2(-12,9),Vector2(8.5,6),Vector2(17,11),Vector2(26,4)]
const CREAM := Color("ffeaba")
const RED := Color("973539")
const RUST := Color("c6562e")
const TIMBER := Color("582c34")
const LINEN := Color("fffdf0")
const SLATE := Color("51425b")
var k: Kit
var skyline: Node3D
var ridge: Node3D
var soil_paint := StandardMaterial3D.new()
var house_paint := StandardMaterial3D.new()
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
	_ridge()
	for mesh: MeshInstance3D in skyline.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# A succession of overlapping slopes below the skyline. The final rows
# fade into the live ground fog. Their skirts extend below the real land
# even when drawing the ridge at a tenth of its size on Low.
func _ridge() -> void:
	const WIDTH := 156
	const STRIDE := 6
	const ROWS := [Vector2(-8,0),Vector2(2,-1.5),Vector2(8,-3.4),Vector2(13,-6.1),
		Vector2(19,-10),Vector2(27,-16),Vector2(32,-26),Vector2(35,-48),Vector2(38,-168)]
	const TINTS := [Color("497754"),Color("a6bb56"),Color("eed05b"),Color("b8bb48"),
		Color("699951"),Color("487d5c"),Color("79b187"),Color("7ba592"),Color("86b18b")]
	var soil := SurfaceTool.new()
	soil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := WIDTH*2/STRIDE+1
	for i in ROWS.size():
		for j in span:
			var x := float(j*STRIDE-WIDTH)
			var sample: Vector2 = ROWS[i]
			var roll := 2.*sin(x*.091+i*.53)+cos(x*.223+i*.27)
			var y := sample.y+roll+absf(x)*.015
			var tint: Color = TINTS[i].darkened(.43+.04*sin(x*.3+i))
			tint.a = (1.-smoothstep(85.,WIDTH,absf(x)))*(1.-smoothstep(11.,49.,-y))
			soil.set_color(tint)
			soil.set_normal(Vector3.UP)
			soil.add_vertex(Vector3(x,y,sample.x))
			if i>0 and j>0:
				var corner: int = i*span+j
				for offset in [-span-1,-span,0,-span-1,0,-1]:
					soil.add_index(corner+offset)
	for paint in [soil_paint,house_paint]:
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soil_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	house_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	ridge = k.group(skyline,"Crest")
	k._piece(ridge,Vector3.ZERO,soil.commit(),soil_paint)
	# One small batch on the far skyline. Vary roof heights and tree
	# crowns to keep the cottages legible between the two entrance trees.
	var village := k.group(ridge,"Hillside")
	for x: float in TREES:
		var p := Vector3(x,2.+sin(x*.31),2.+cos(x)*1.5)
		k.cyl(village,p,2.42,.08,8.+sin(x)*2.2,FIR,6)
		k.cyl(village,p+Vector3.UP*2.,1.86,.08,5.4,FIR.lightened(.12),6)
	var gable := PrismMesh.new()
	gable.size = Vector3(6.08,2.44,4.98)
	for i in ROOFS.size():
		var pos: Vector2 = ROOFS[i]
		var foot := Vector3(pos.x,-2.6+.73*sin(pos.x),pos.y)
		var eaves := foot+Vector3.UP*(4.9+.71*cos(pos.x))
		k.box(village,foot.lerp(eaves,.5),Vector3(6,eaves.y-foot.y,5),Color("d9a770"))
		k._piece(village,eaves+Vector3.UP*1.22,gable,Color("e6ac6c"))
		k.box(village,eaves,Vector3(6.7,.38,5.53),TIMBER)
		for side in [-1.,1.]:
			var centre := eaves+Vector3(side*1.66,1.29,0)
			k.box(village,centre,Vector3(4.51,.53,5.68),RUST if i%2==0 else k.GOLD).rotation.z = -.64*side
			k.box(village,eaves+Vector3(1.47*side,-1.58,2.53),Vector3(1.13,1.69,.21),TIMBER)
		k.box(village,eaves+Vector3(-2.4,1.91,-1.1),Vector3(.84,2.8,.9),RED)
	var rooftops := k._piece(ridge,Vector3.ZERO,k.town_mesh(village),house_paint)
	rooftops.sorting_offset = 1.
	village.free()

func _blend_ridge(gap: float, far_plane: float) -> void:
	var end := maxf(CREST_END,far_plane*.84)
	var fade := smoothstep(end,end+CREST_BLEND,gap)
	ridge.visible = fade>0.
	soil_paint.albedo_color.a = fade
	house_paint.albedo_color.a = fade

func present(camera: Camera3D, here: Vector2, delta: float) -> void:
	if here.y>Road.MOUTH.y+APPROACH:
		skyline.hide()
		return
	if not Settings.reduced_motion:
		angle = fposmod(angle-TURN*delta,TAU)
	var eye := camera.position
	var gap := eye.distance_to(BASE)
	var horizon := camera.far*VIEW
	var nearby := is_instance_valid(mill) and not mill.is_queued_for_deletion()
	var far := gap>horizon or not nearby
	if nearby:
		mill.visible = not far
		sails.rotation.z = angle
	skyline.visible = far
	if far:
		# Scaling about the eye preserves the projected outline when the
		# two models trade places, even at the shortest draw distance.
		_blend_ridge(gap,camera.far)
		var ratio := minf(1.,horizon/maxf(.01,gap))
		skyline.transform = Transform3D(Basis.from_scale(Vector3.ONE*ratio),eye.lerp(BASE,ratio))
		silhouette.rotation.z = angle

func _mill(root: Node3D) -> void:
	mill = root
	root.position = BASE
	_tower(root,true)
	sails = _rotor(root,true)

func _tower(root: Node3D, detailed: bool) -> void:
	k.cyl(root,Vector3.UP*HEIGHT*.5,FOOT,2.57,HEIGHT,CREAM,16)
	k.cyl(root,Vector3.UP*(HEIGHT+1.66),3.56,.48,3.62,RED,12)
	k.cyl(root,Vector3.UP*HEIGHT,3.7,3.42,.42,RUST,12)
	k.cyl(root,Vector3.UP*16.96,.48,.05,1.52,k.GOLD,8)
	k.cyl(root,Vector3.UP*6.38,4.32,4.41,.48,TIMBER,16)
	if not detailed:
		# Below the silhouette, a short stone footing reaches into the
		# nearer field even on Low, where the real rise is beyond the fog.
		k.cyl(root,Vector3.DOWN*5.0,5.67,FOOT,10.,SLATE,12)
	if detailed:
		k.cyl(root,Vector3.UP*.61,4.19,4.,1.22,SLATE,16)
		k.cyl(root,Vector3.UP*1.23,4.1,4.03,.13,k.BRASS,16)
		for i in 16:
			var face := k.group(root,"Mill bay")
			face.rotation.y = i*TAU/16
			k.box(face,Vector3(0,7,4.21),Vector3(.14,1.35,.14),TIMBER)
			k.box(face,Vector3(0,7.54,4.21),Vector3(1.79,.13,.14),k.WOOD)
			k.rod(face,Vector3(0,4.73,3.48),Vector3(0,6.22,4.21),.11,TIMBER,6)
			k.box(face,Vector3(.09,14.64,1.99),Vector3(.16,4.85,.17),RUST).rotation.x = -.72
			if i%2==0:
				for h in [3.56,9.37]:
					var window := k.group(face,"Mill light",Vector3(0,h,4.1-h*.118))
					window.rotation.x = -.12
					k.box(window,Vector3.ZERO,Vector3(1.02,1.82,.19),TIMBER)
					k.box(window,Vector3.BACK*.10,Vector3(.76,1.52,.06),k.lantern(Color("ffc263"),.8,true))
					k.box(window,Vector3.BACK*.15,Vector3(.09,1.54,.09),TIMBER)
					k.box(window,Vector3.BACK*.15,Vector3(.79,.096,.09),TIMBER)
		k.box(root,Vector3(0,1.29,4.04),Vector3(2.33,2.58,.19),TIMBER)
		k.box(root,Vector3(0,1.17,4.17),Vector3(2.,2.34,.14),RED)
		for y in [.44,1.96]:
			k.box(root,Vector3(0,y,4.28),Vector3(2.11,.17,.1),k.WOOD)
		k.star(root,Vector3(0,1.3,4.28),.44,k.GOLD,8)
		k.cyl(root,Vector3(0,HUB.y,2.53),.46,.46,3.41,TIMBER).rotation.x=PI*.5
	k.batch_town(root)

func _rotor(root: Node3D, detailed: bool) -> Node3D:
	var arms := k.group(root,"Linen sails",HUB)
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
	k.batch_town(arms)
	arms.rotation.z = angle
	return arms
