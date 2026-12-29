extends RefCounted
## Landmarks for the downhill walk as well as the uphill one. Recipes
## contain art only. Party movement always sees the same fixed obstacles.
const Road := preload("res://room_3d/suncrest_route.gd")
const Kit := preload("res://room_3d/kit.gd")
const CART := Road.CART+Vector2(7.25,1.05)
const CART_YAW := -.42
const TROUGH := Road.MERGE+Vector2(6.64,-1.42)
const JUNCTIONS := [Road.FORK+Vector2(0,-12.6),Road.MERGE+Vector2(-1.,13.1)]
const MARKS := [70.,155.,250.]
const MEADOW_POST := Color("206367")
const CART_POST := Color("265579")
const SANDSTONE := Color("d8a982")
const IRON := Color("443651")
const LINEN := Color("ffe5ae")
const PLANK := Color("c36735")
const RIM := Color("854435")
const DARK := Color("512835")
const FLOCK := [Vector3(36,-152,.9),Vector3(31.5,-151,-.26),Vector3(35,-147.5,-1.8),
	Vector3(53,-166,-.52),Vector3(56,-169,2.77),Vector3(54,-171,-2.42)]
var k: Kit
const EYE := 1.15
const HOOD := 1.65
const SUBJECT_GAP := .8
const SIGN_CLEARANCE := .45
const OVERHEAD := .78
var signs: Dictionary[Node3D,AABB] = {}
var ledges: Dictionary[Node3D,AABB] = {}

# One cottage at the coach stop can fill the manual view with straw.
# Its neighbours share the same draw call. Keep their original transforms
# and only repack the visible prefix when a sightline changes. Physics
# and the streaming catalogue always retain the complete row.
class CottageRow:
	var poses: Array
	var faces: TriangleMesh
	var homes: Array[AABB] = []
	var hidden := PackedByteArray()
	var bounds: AABB

	func _init(batch: MultiMesh, points: Array, geometry: TriangleMesh) -> void:
		faces = geometry
		poses = points
		hidden.resize(poses.size())
		var shape := batch.mesh.get_aabb()
		for pose: Transform3D in poses:
			var home := pose*shape
			bounds = home if homes.is_empty() else bounds.merge(home)
			homes.append(home)

	# The space above a gable and under an awning is often clear,
	# especially after camera assist shortens the arm. Only test the shared
	# triangles if the lens could see this house in front of the player.
	func _across(volume:AABB, eye:Vector3, low:Vector3, high:Vector3) -> bool:
		return volume.intersects_segment(eye,low)!=null or volume.intersects_segment(eye,high)!=null

	func _covers(i:int, eye:Vector3, low:Vector3, high:Vector3) -> bool:
		if not _across(homes[i],eye,low,high):
			return false
		var inverse:Transform3D = poses[i].affine_inverse()
		var start := inverse*eye
		return not faces.intersect_segment(start,inverse*low).is_empty() or \
				not faces.intersect_segment(start,inverse*high).is_empty()

	func frame(batch:MultiMesh, eye:Vector3, low:Vector3, high:Vector3) -> void:
		if batch.visible_instance_count<0 and not _across(bounds,eye,low,high):
			return
		var changed := false
		for i in homes.size():
			var cover := int(_covers(i,eye,low,high))
			if hidden[i]!=cover:
				hidden[i] = cover
				changed = true
		if not changed:
			return
		var visible := 0
		for i in poses.size():
			if not hidden[i]:
				batch.set_instance_transform(visible,poses[i])
				visible += 1
		batch.visible_instance_count = -1 if visible==poses.size() else visible

var rows: Dictionary[MultiMeshInstance3D,CottageRow] = {}

func register_row(model: MultiMeshInstance3D, poses: Array, geometry: TriangleMesh) -> void:
	# Prefix changes are cuts between stationary houses. Interpolation
	# would put a copy of the next house in the gap as the camera turns.
	model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	rows[model] = CottageRow.new(model.multimesh,poses,geometry)
	model.tree_exiting.connect(_retire_row.bind(model),CONNECT_ONE_SHOT)

func _retire_row(model: MultiMeshInstance3D) -> void:
	rows.erase(model)

# The overhanging arms of a sign are wider than its solid post. Keep the
# chosen camera pose on either lane. Only cut away the local sight blocker.
func register_sign(root: Node3D, width: float, height: float, depth := .46) -> void:
	var size := Vector3(width,height,depth)
	var box := AABB(Vector3(-width*.5,0,-depth*.5),size)
	register_cover(root,(root.global_transform*box).grow(SIGN_CLEARANCE))

# Bounds in world space. Streamed art is never part of actor collision.
func register_cover(root:Node3D,bounds:AABB,overhang:=AABB()) -> void:
	signs[root] = bounds
	if overhang.has_volume():
		ledges[root] = overhang
	root.tree_exiting.connect(_retire.bind(root),CONNECT_ONE_SHOT)

func _retire(root: Node3D) -> void:
	signs.erase(root)
	ledges.erase(root)

func frame(eye: Vector3, feet: Vector3, lift: float) -> void:
	var target := feet+Vector3.UP*EYE
	var until := target.move_toward(eye,SUBJECT_GAP)
	var hood := (feet+Vector3.UP*(HOOD+lift)).move_toward(eye,SUBJECT_GAP)
	for model in rows:
		rows[model].frame(model.multimesh,eye,until,hood)
	for root in signs:
		var clear := signs[root].intersects_segment(eye,until)==null
		# Wide tree crowns may surround the picking spot. Keep the
		# fruit visible when looking toward it from the road.
		if not clear and root is MultiMeshInstance3D:
			var toward := signs[root].get_center()-feet
			toward.y = 0.
			clear = toward.dot(eye-feet)<=0. and (eye-target).normalized().y<OVERHEAD
		if clear and ledges.has(root):
			clear = ledges[root].intersects_segment(eye,until)==null
		root.visible = clear


func build(town) -> void:
	k = town.kit
	var stream = town.stream
	stream.detail(Road.GATE,"Sheep gate",_gate.bind(town))
	var pasture := k.group(town,"Lamb")
	_sheep(pasture)
	var poses := []
	for i in FLOCK.size():
		var v: Vector3 = FLOCK[i]
		var at := Vector2(v.x,v.y)
		var scale := .77 if i%3==2 else 1.06
		var yaw := v.z
		poses.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale),Road.ground(at)))
		_block(town,at,Vector3(.84,1.14,1.56)*scale,yaw)
	town.stream.prepare(k,pasture,poses)
	for i in JUNCTIONS.size():
		var at: Vector2 = JUNCTIONS[i]
		_block(town,at,Vector3(.33,3.14,.33))
		stream.detail(at,"Lane sign",_directions.bind(town,at,i==0))
	for i in MARKS.size():
		var metre: float = MARKS[i]
		var p: Vector3 = town.layout.suncrest.journey.position_at(metre)
		var point := Vector2(p.x,p.z)+Vector2.RIGHT*([5.4,6.3,-6.86][i] as float)
		_block(town,point,Vector3(.56,.94,.48))
		stream.detail(point,"Roadside stone",_mile.bind(town,point,int(metre)))
	_block(town,CART,Vector3(2.45,1.8,3.15),CART_YAW)
	_block(town,CART+Vector2(-.95,2.17),Vector3(1.42,.52,1.88),CART_YAW)
	stream.detail(CART,"Flour wagon",_cart)
	_block(town,TROUGH,Vector3(1.45,1.1,3.5))
	stream.detail(TROUGH,"Watering trough",_trough.bind(town))
	for side: int in [-1,1]:
		stream.detail(Road.BANK,"Quiet bank",_bank.bind(side))
	stream.detail(Road.BANK,"Water lilies",_lilies)

func _block(town, at: Vector2, size: Vector3, yaw := 0.) -> void:
	var body: StaticBody3D = town._block(town,size)
	body.position = Road.ground(at)
	body.rotation.y = yaw

func _letter(town, root: Node3D, pos: Vector3, words: String, scale: float, front := true) -> void:
	var label: Label3D = town._text(root,words,pos,scale,false)
	label.rotation.y = 0 if front else PI

func _mile(root: Node3D, town, at: Vector2, metre: int) -> void:
	root.position = Road.ground(at)
	k.box(root,Vector3.UP*.425,Vector3(.56,.95,.48),Color("776073"),.067)
	k.box(root,Vector3.UP*.87,Vector3(.61,.18,.54),SANDSTONE,.05)
	for face: int in [-1,1]:
		var z := .25*face
		k.star(root,Vector3(0,.61,z),.107,k.GOLD,7)
		_letter(town,root,Vector3(0,.367,z),"%d m"%metre,.0039,face==1)
	k.batch_town(root)

func _directions(root: Node3D, town, at: Vector2, northbound: bool) -> void:
	root.position = Road.ground(at)
	k.box(root,Vector3.UP*1.53,Vector3(.26,3.18,.24),DARK,.032)
	k.cyl(root,Vector3.UP*3.15,.32,.08,.35,PLANK,6)
	k.star(root,Vector3(0,3.52,0),.31,k.GOLD,8)
	var face := 1. if northbound else -1.
	for s: int in [-1,1]:
		var title := "Quiet Bank" if s<0 else "Cart Lane"
		var dye := MEADOW_POST if s<0 else CART_POST
		var mid := Vector3(s*1.08,2.355+s*.331,0)
		k.box(root,mid,Vector3(2.52,.62,.22),k.BRASS,.052)
		k.box(root,mid,Vector3(2.45,.54,.24),dye)
		var point := mid+Vector3.RIGHT*1.26*s
		k.box(root,point,Vector3(.45,.45,.2),k.GOLD).rotation.z = PI*.25
		_letter(town,root,mid+Vector3.BACK*.133*face,title,.0078,northbound)
	# Approaching the two roads from behind, both lanes join here. Use
	# one destination on the reverse instead of contradicting arrows.
	var plaque := Vector3(0,2.36,-.2*face)
	k.box(root,plaque,Vector3(3.12,.82,.14),DARK,.046)
	k.box(root,plaque-Vector3.BACK*.057*face,Vector3(3.02,.73,.06),MEADOW_POST)
	var back := "STARFALL" if northbound else "SUNCREST"
	_letter(town,root,plaque-Vector3.BACK*.099*face,back,.0091,not northbound)
	k.batch_town(root)
	register_sign(root,5.36,3.8)

func _gate(root: Node3D, town) -> void:
	root.position = Road.ground(Road.GATE)
	for side: int in [-1,1]:
		var post := Vector3(side*Road.GATE_HALF,0,0)
		k.box(root,post+Vector3.UP*1.13,Vector3(.29,2.28,.31),RIM,.026)
		k.cyl(root,post+Vector3.UP*2.36,.291,.084,.32,DARK,4).rotation.y = PI*.25
		k.ball(root,post+Vector3.UP*2.58,Vector3.ONE*.13,k.GOLD)
		var tip := post+Vector3(.6*side,0,-3.4)
		k.rod(root,post+Vector3.UP*.24,tip+Vector3.UP*1.06,.09,PLANK,6)
		for y in [.42,.92]:
			k.box(root,post+Vector3.UP*y,Vector3(.334,.112,.36),IRON)
		var plaque := post+Vector3(1.48*side,1.65,0)
		k.box(root,plaque,Vector3(2.81,.69,.18),DARK,.045)
		k.box(root,plaque,Vector3(2.71,.6,.19),MEADOW_POST)
		_letter(town,root,plaque+Vector3.BACK*.108,"Sheep Gate" if side<0 else "Suncrest",.0082)
		_letter(town,root,plaque-Vector3.BACK*.108,"North Bridge" if side<0 else "Starfall",.0071,false)
	k.batch_town(root)

func _sheep(root: Node3D) -> void:
	const WOOL := Color("ffefcb")
	const FACE := Color("523646")
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			var hoof := Vector3(.217*side,.23,.34*end)
			k.cyl(root,hoof,.066,.086,.51,FACE,7)
			k.ball(root,hoof+Vector3.UP*.286,Vector3(.23,.24,.245),WOOL,8)
	k.ball(root,Vector3.UP*.689,Vector3(.491,.413,.687),WOOL,10)
	k.ball(root,Vector3(0,.75,-.68),Vector3.ONE*.156,WOOL,8)
	for i in 8:
		var a := TAU*i/8.
		k.ball(root,Vector3(.31*cos(a),.826,.484*sin(a)),Vector3.ONE*.222,WOOL,8)
	k.ball(root,Vector3(0,.69,.71),Vector3(.249,.31,.23),FACE,10)
	k.ball(root,Vector3(0,.962,.68),Vector3(.256,.144,.206),WOOL,9)
	for s: int in [-1,1]:
		k.ball(root,Vector3(s*.236,.836,.68),Vector3(.177,.069,.084),FACE,8).rotation.z=-s*.28
		k.ball(root,Vector3(s*.126,.721,.91),Vector3.ONE*.04,k.DARK,8)
		k.ball(root,Vector3(s*.132,.731,.94),Vector3.ONE*.016,Color.WHITE,6)
	k.ball(root,Vector3(0,.598,.922),Vector3(.09,.053,.06),Color("e6927c"),8)
	k.cyl(root,Vector3(0,.469,.595),.108,.067,.153,k.GOLD,8)

func _cart(root: Node3D) -> void:
	root.position = Road.ground(CART)
	root.rotation.y = CART_YAW
	k.box(root,Vector3.UP*.88,Vector3(1.85,.21,2.67),RIM,.041)
	for z in [-.81,.81]:
		k.rod(root,Vector3(-1.19,.64,z),Vector3(1.19,.64,z),.099,IRON)
		for side: int in [-1,1]:
			var wheel := k.group(root,"Wheel",Vector3(1.069*side,.65,z))
			var last := Vector3.UP*.58
			for i in range(1,15):
				var edge := Vector3.UP.rotated(Vector3.RIGHT,i*TAU/14.)*.58
				k.rod(wheel,last,edge,.083,RIM,7)
				k.rod(wheel,last*1.1,edge*1.1,.041,IRON,6)
				if i%2:
					k.rod(wheel,Vector3.ZERO,edge,.05,PLANK,6)
				last = edge
			k.cyl(wheel,Vector3.ZERO,.146,.148,.295,k.BRASS,9).rotation.z = PI*.5
	for s: int in [-1,1]:
		for i in 3:
			var y := 1.11+i*.215
			k.box(root,Vector3(s*(.882+i*.04),y,0),Vector3(.115,.193,2.69),PLANK,.02)
			k.box(root,Vector3(0,y,1.26*s),Vector3(1.78+i*.075,.199,.105),RIM,.02)
		for z in [-1.29,0,1.29]:
			k.box(root,Vector3(s*.995,1.29,z),Vector3(.127,.91,.142),DARK).rotation.z = -.145*s
			k.ball(root,Vector3(s*1.11,1.56,z),Vector3.ONE*.049,k.GOLD,7)
		k.rod(root,Vector3(.56*s,.83,1.18),Vector3(.65*s,.081,3.12),.085,PLANK)
		for z in [-.7,.19]:
			sack(k,root,Vector3(.406*s,.979,z))
	k.box(root,Vector3(0,1.31,1.34),Vector3(.745,.79,.064),CART_POST,.035)
	k.star(root,Vector3(0,1.31,1.392),.321,k.GOLD,8)
	sack(k,root,Vector3(0,.982,.9))
	k.batch_town(root)

static func sack(kit: Kit, parent: Node3D, point: Vector3) -> void:
	var bag := kit.group(parent,"Flour",point)
	kit.ball(bag,Vector3.UP*.381,Vector3(.418,.452,.381),LINEN,9)
	kit.cyl(bag,Vector3.UP*.709,.346,.089,.261,LINEN,9)
	kit.cyl(bag,Vector3.UP*.923,.089,.196,.176,LINEN,8)
	kit.cyl(bag,Vector3.UP*.831,.125,.119,.083,CART_POST,8)
	kit.star(bag,Vector3(0,.4,.381),.141,PLANK,8)

func _trough(root: Node3D, town) -> void:
	root.position = Road.ground(TROUGH)
	var water := k.mat(Color("3ea4b5"),.16,.215)
	for side: int in [-1,1]:
		k.box(root,Vector3(.597*side,.46,0),Vector3(.213,.904,3.47),RIM,.043)
		k.box(root,Vector3(.597*side,.908,0),Vector3(.239,.08,3.47),PLANK,.018)
		k.box(root,Vector3(0,.46,side*1.64),Vector3(1.28,.872,.212),PLANK,.042)
		for z in [-1.2,0,1.2]:
			k.box(root,Vector3(.691*side,.445,z),Vector3(.098,.901,.166),IRON,.023)
			k.ball(root,Vector3(.749*side,.692,z),Vector3.ONE*.057,k.BRASS,7)
	k.box(root,Vector3.UP*.789,Vector3(1.13,.063,3.23),water)
	k.cyl(root,Vector3(0,1.12,-1.44),.179,.166,2.25,MEADOW_POST,8)
	k.cyl(root,Vector3(0,2.22,-1.44),.273,.088,.256,k.BRASS,8)
	k.rod(root,Vector3(0,1.54,-1.44),Vector3(0,1.54,-.988),.096,k.BRASS)
	k.rod(root,Vector3(0,1.55,-.988),Vector3(0,.795,-.988),.038,water)
	for r in [.11,.201,.34]:
		for i in 9:
			var start := Vector3(0,.826,-.988)
			var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/9.)
			var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/9.)
			k.rod(root,start+a*r,start+b*r,.009,Color("99ebb9"),4)
	k.box(root,Vector3(0,.545,1.78),Vector3(1.36,.523,.12),MEADOW_POST,.028)
	_letter(town,root,Vector3(0,.545,1.852),"Water",.0085)
	k.batch_town(root)

func _bank(root: Node3D, side: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1655+side
	root.position = Road.ground(Road.POOL)
	var r := Road.POOL_SIZE*.5
	for i in range(-int(r.y),int(r.y)+1):
		var p := Vector3(side*(r.x-.15),.152,i)
		_stone(root,p,rng)
		if i%4==1 or i%5==0:
			_reeds(root,p-Vector3.RIGHT*.48*side,rng)
	for i in range(-int(r.x),int(r.x)):
		var p := Vector3(i,.11,side*(r.y-.13))
		_stone(root,p,rng)
		if i%3==0:
			_reeds(root,p-Vector3.BACK*.61*side,rng)
	k.batch_town(root)

func _lilies(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1655
	root.position = Road.ground(Road.POOL)
	for i in 31:
		var p := Vector3(rng.randf_range(-4.,5.5),.133,rng.randf_range(-12.,13.))
		k.cyl(root,p,.33,.31,.039,Color("5b963e"),8)
		if i%4==0:
			for j in 6:
				var tip := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6.)*.11
				k.ball(root,p+tip+Vector3.UP*.086,Vector3(.112,.097,.079),Color("ffadbe"),7)
			k.ball(root,p+Vector3.UP*.113,Vector3.ONE*.082,k.GOLD,7)
	k.batch_town(root)

func _stone(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	var colour := Color("7c6a81").lerp(Color("cea48e"),float(rng.randi_range(0,4))*.24)
	var size := Vector3(.675,rng.randf_range(.17,.45),.685)
	k.ball(root,p,size,colour,6).rotation.y = rng.randf()*PI

func _reeds(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	for i in 6:
		var tilt := rng.randf_range(-.3,.3)
		var at := p+Vector3(tilt,0,rng.randf_range(-.16,.16))
		var tip := at+Vector3(tilt,rng.randf_range(.43,1.21),0)
		k.rod(root,at,tip,.034,Color("6d9436"),5)
		if i%3==0:
			k.rod(root,tip,tip+(tip-at)*.27,.068,Color("be542c"),6)
