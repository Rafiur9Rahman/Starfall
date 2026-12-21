extends RefCounted
## The first meadow west of North Bridge. Blocks, target centres and the
## practice boundary exist even when nobody can see this scenery cell.
const Road := preload("res://room_3d/suncrest_route.gd")
const Kit := preload("res://room_3d/kit.gd")
const Model := preload("res://room_3d/oracle_model.gd")
const LIMIT := Rect2(11,-141,19,24)
const SIGN := Vector2(32,-119)
const ENTRY := Vector2(23,-123)
const PATH := [Vector2(36.7,-120.6),Vector2(29,-121.5),ENTRY]
const MARK_SPACING := 2.4
const MARK_LENGTH := .47
const POSTS := [Vector2(23,-131),Vector2(27.5,-137)]
const RING := Vector2(16.8,-131)
const RADIUS := 4.5
const LINE := 1.75
const POST_RADIUS := .54
const TARGET_Y := 1.02
const RACK := Vector2(26.9,-118.7)
const HP := 120
const WAKE := 34.
const RECOVER_STEP := 1.25
const RED := Color("bc4035")
const DARK := Color("592839")
const TIMBER := Color("a14b31")
const ROPE := Color("fcc878")
const PALE := Color("ffedc3")
const TEAL := Color("13646d")
const MINT := Color("70ffdb")
const ACCENTS := [RED,TEAL]
const LABEL_DISTANCE := 11.
const KICK := .38
const RESET_AFTER := 3.
var k:Kit
var town
var posts:Array[Node3D] = [null,null]
var tags:Array[Label3D] = [null,null]
var hp := [HP,HP]
var age := [RESET_AFTER,RESET_AFTER]
var targets:Array[Vector3] = []
# Foot and horse blockers are larger than the hittable parts of a post
# or a guard. Projectiles use the actual moving shield and target faces.
var movement_only:Array[RID] = []
var fighter_root:Node3D
var partner:Model
var nameplate:Label3D

static func contains(p:Vector3) -> bool:
	return LIMIT.has_point(Vector2(p.x,p.z))

static func nearby(p:Vector3) -> bool:
	return Vector2(p.x,p.z).distance_squared_to(RING)<WAKE*WAKE

static func spawn_at(number:int) -> Vector3:
	return Road.ground(ENTRY+Vector2.RIGHT*([0.,-2.,2.,-4.][number] as float))

func recover_checkpoint(body,point:Vector3) -> Vector3:
	# A pre-yard save can land exactly inside a new rack, post or sign.
	# Keep it by the same landmark. Never relocate unrelated invalid saves.
	if not LIMIT.grow(1.).has_point(Vector2(point.x,point.z)) and Vector2(point.x,point.z).distance_to(SIGN)>1.:
		return Vector3.INF
	for offset in [Vector2.DOWN,Vector2.UP,Vector2.LEFT,Vector2.RIGHT]:
		var nearby_point := Road.ground(Vector2(point.x,point.z)+offset*RECOVER_STEP)
		if body._free(nearby_point):
			return nearby_point
	return Vector3.INF

func paint_entry(ground,mask:Image) -> void:
	for i in range(1,PATH.size()):
		ground._paint(mask,PATH[i-1],PATH[i],1.05,Road.LAND.position,.41)

func paint(ground,mask:Image) -> void:
	ground._paint(mask,RING,RING,RADIUS+.34,Road.LAND.position,.37)
	for p:Vector2 in POSTS:
		ground._paint(mask,p+Vector2.UP*.72,Vector2(p.x,ENTRY.y),1.85,Road.LAND.position,.48)

func build(host) -> void:
	town = host
	k = town.kit
	# Prepare the sparring partner with the other residents. Combat logic
	# and weapon effects are still dormant until a traveller approaches.
	wake()
	fighter_root.hide()
	_block(SIGN,.17,3.)
	movement_only.append(_block(RING,.4,1.5))
	for p:Vector2 in POSTS:
		movement_only.append(_block(p,.44,1.5))
		targets.append(Road.ground(p)+Vector3.UP*TARGET_Y)
	town._block(town,Vector3(2.96,1.18,.52)).position = Road.ground(RACK)
	town.stream.detail(SIGN,"Practice sign",_sign)
	town.stream.detail(LIMIT.get_center(),"Training lines",_boundary)
	town.stream.detail(RING,"Sparring ring",_ring)
	town.stream.detail(RACK,"Cinderbell rack",_rack)
	for i in POSTS.size():
		town.stream.detail(POSTS[i],"Straw target",_post.bind(i))

func _block(point:Vector2,radius:float,height:float) -> RID:
	var block:StaticBody3D = town._block(town,Vector3(radius*2.,height,radius*2.),true)
	block.collision_layer = town.STREET
	block.position = Road.ground(point)
	return block.get_rid()

func _boundary(root:Node3D) -> void:
	# Short painted marks mean free passage, including on horseback.
	# Each follows the surveyed slope. There is no perimeter collider.
	root.position = Road.ground(LIMIT.get_center())
	var corners := [LIMIT.position,Vector2(LIMIT.end.x,LIMIT.position.y),
		LIMIT.end,Vector2(LIMIT.position.x,LIMIT.end.y)]
	for i in corners.size():
		var start:Vector2 = corners[i]
		var end:Vector2 = corners[(i+1)%corners.size()]
		var along := start.direction_to(end)
		var count := ceili(start.distance_to(end)/MARK_SPACING)
		var lift := Vector3.UP*.026-root.position
		for j in count:
			var centre := start.lerp(end,(j+.5)/count)
			k.rod(root,Road.ground(centre-along*MARK_LENGTH)+lift,
				Road.ground(centre+along*MARK_LENGTH)+lift,.036,PALE,6)
		var emblem := Road.ground(start)+lift
		k.cyl(root,emblem,.35,.35,.049,TEAL,8)
		k.star(root,emblem+Vector3.UP*.031,.3,ROPE,8).rotation.x = -PI*.5
	k.batch_town(root)

func _sign(root:Node3D) -> void:
	root.position = Road.ground(SIGN)
	root.rotation.y = .47
	k.box(root,Vector3.UP*1.51,Vector3(.25,3.13,.24),DARK,.03)
	for h:float in [.44,1.69,2.79]:
		k.box(root,Vector3.UP*h,Vector3(.31,.14,.31),ROPE,.02)
	k.cyl(root,Vector3.UP*3.18,.33,.045,.42,TEAL,6)
	k.star(root,Vector3.UP*3.62,.32,k.GOLD,8)
	for s:int in [1,-1]:
		var side := k.group(root,"Face")
		side.rotation.y = 0. if s>0 else PI
		var p := Vector3(0,2.31,.16)
		k.box(side,p,Vector3(3.3,.85,.18),ROPE,.04)
		k.box(side,p+Vector3.BACK*.085,Vector3(3.22,.76,.09),TEAL,.04)
		k.box(side,p+Vector3.LEFT*1.58*s,Vector3(.59,.59,.14),ROPE).rotation.z = PI*.25
		town._text(side,"Training yard",p+Vector3.BACK*.15,.0088,false)
		town._text(side,"Free loaners",Vector3(0,1.72,.28),.0064,false)
		k.box(side,Vector3(0,1.73,.19),Vector3(2.46,.48,.13),DARK,.025)
	k.batch_town(root)
	town.valley.roadside.register_sign(root,4.,3.8)

func _flag(root:Node3D,at:Vector3,colour:Color) -> void:
	k.cyl(root,at+Vector3.UP*1.57,.077,.068,3.28,TIMBER)
	k.ball(root,at+Vector3.UP*3.27,Vector3.ONE*.138,k.GOLD)
	k.rod(root,at+Vector3(-.64,3.05,0),at+Vector3(.64,3.05,0),.052,DARK)
	k.box(root,at+Vector3.UP*2.34,Vector3(1.04,1.39,.055),colour,.02)
	for x in [-.47,.47]:
		k.box(root,at+Vector3(x,2.34,0),Vector3(.045,1.39,.061),ROPE)
	for z in [-.038,.038]:
		k.star(root,at+Vector3(0,2.39,z),.37,PALE,8).rotation.y = PI if z<0 else 0.
		k.star(root,at+Vector3(0,2.39,z*1.2),.22,k.GOLD,4).rotation.y = PI if z<0 else 0.

func _ring(root:Node3D) -> void:
	root.position = Road.ground(RING)
	const SEGMENTS := 48
	for i in SEGMENTS:
		var start := Vector2.from_angle(TAU*i/SEGMENTS)
		var end := Vector2.from_angle(TAU*(i+.95)/SEGMENTS)
		for r:float in [RADIUS,RADIUS-.18]:
			var a := Road.ground(RING+start*r)-root.position+Vector3.UP*.025
			var b := Road.ground(RING+end*r)-root.position+Vector3.UP*.025
			k.rod(root,a,b,.038 if r==RADIUS else .024,PALE if i%3 else ROPE,6)
	# Two gilded arcs mark the sparring distance in either direction.
	for side:float in [-1.,1.]:
		for i in 9:
			var a := Vector2.from_angle(side*PI*.5+(i-4.5)*.124)
			var b := Vector2.from_angle(side*PI*.5+(i-3.5)*.124)
			k.rod(root,Road.ground(RING+a*1.94)-root.position,Road.ground(RING+b*1.94)-root.position,.05,ROPE)
	for x in [-2.7,2.7]:
		var point := RING+Vector2(x,-4.5)
		_flag(root,Road.ground(point)-root.position,TEAL)
	k.batch_town(root)

func _rack(root:Node3D) -> void:
	root.position = Road.ground(RACK)
	for x in [-1.32,1.32]:
		k.box(root,Vector3(x,.75,0),Vector3(.15,1.53,.23),DARK,.024)
		k.box(root,Vector3(x,1.52,0),Vector3(.23,.18,.31),ROPE,.03)
	for y in [.33,1.02]:
		k.box(root,Vector3(0,y,0),Vector3(2.85,.21,.23),TIMBER,.028)
	for i in 4:
		var x := -.46+i*.36
		k.rod(root,Vector3(x,.14,-.16),Vector3(x,1.42,-.25),.063,PALE,6)
		k.rod(root,Vector3(x-.17,1.,-.21),Vector3(x+.17,1.,-.21),.042,DARK)
	for s in [-1.,1.]:
		var p := Vector3(s*.95,.77,-.29)
		k.cyl(root,p,.42,.42,.15,TEAL if s==1. else RED,12).rotation.x=PI*.5
		k.star(root,p+Vector3.FORWARD*.09,.26,PALE,8).rotation.y=PI
	k.batch_town(root)

func _post(root:Node3D,i:int) -> void:
	root.position = Road.ground(POSTS[i])
	var dye:Color = ACCENTS[i]
	_flag(root,Road.ground(POSTS[i]+Vector2(0,-1.62))-root.position,dye)
	for s in [-1.,1.]:
		k.rod(root,Vector3(.46*s,0,.22),Vector3(0,1.2,-.19),.081,DARK)
		k.rod(root,Vector3(0,0,-.57),Vector3(0,1.2,-.19),.064,TIMBER)
	var line := Road.ground(POSTS[i]+Vector2.DOWN*LINE)-root.position
	k.box(root,line,Vector3(1.76,.07,.11),PALE)
	k.star(root,line+Vector3.UP*.038,.21,ROPE).rotation.x = -PI*.5
	k.batch_town(root)
	var drum := k.group(root,"Practice butt",Vector3.UP*TARGET_Y)
	posts[i] = drum
	var straw := k.cyl(drum,Vector3.ZERO,.614,.6,.38,ROPE,20)
	straw.rotation.x = PI*.5
	for j in 18:
		var angle := j*TAU/18.
		var p := Vector3(cos(angle),sin(angle),0.)*.58
		k.rod(drum,p+Vector3.FORWARD*.18,p+Vector3.BACK*.18,.041,TIMBER if j%3==0 else ROPE,6)
	for side:int in [-1,1]:
		for j in 5:
			var colour:Color = [DARK,PALE,dye,PALE,dye][j]
			var radius := .551-j*.102
			k.cyl(drum,Vector3.BACK*(.19+j*.018)*side,radius,radius,.025,colour,24).rotation.x = PI*.5
		k.star(drum,Vector3.BACK*.286*side,.106,k.GOLD,6).rotation.y = PI if side<0 else 0.
	k.batch_town(drum)
	tags[i] = town._text(root,"",Vector3.UP*2.02,.0062,true)
	tags[i].visibility_range_end = 17.

func wake() -> void:
	if not fighter_root:
		fighter_root = k.group(town,"Tidekeeper",Road.ground(RING))
		partner = Model.new()
		fighter_root.add_child(partner)
		partner.build(k,1,Model.Looks.preset(1))
		nameplate = town._text(fighter_root,"",Vector3.UP*2.33,.0062,true)
		nameplate.visibility_range_end = 16.

func update(delta:float,lens:Camera3D) -> void:
	nameplate.visible = _fit(nameplate,lens)
	for i in POSTS.size():
		age[i] = minf(RESET_AFTER,age[i]+delta)
		if is_instance_valid(posts[i]):
			var recoil := 0. if Settings.reduced_motion else sin(age[i]*TAU/KICK)*(1.-smoothstep(0.,KICK,age[i]))
			posts[i].rotation.x = .26*recoil
			posts[i].rotation.z = .092*recoil
			tags[i].text = "Resetting" if hp[i]<=0 else "Target   %d" % hp[i]
			tags[i].modulate = MINT if age[i]<KICK else PALE
			tags[i].visible = hp[i]!=HP and _fit(tags[i],lens)

# Cap apparent text size when zooming right in on a shield or arrow.
# Hide a partly clipped billboard when looking past the ring to aim.
func _fit(label:Label3D,lens:Camera3D) -> bool:
	var at := label.global_position
	var distance := at.distance_to(lens.global_position)
	label.pixel_size = .0062*clampf(distance/LABEL_DISTANCE,.1,1.)
	if distance>label.visibility_range_end or not lens.is_position_in_frustum(at):
		return false
	var bounds := label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size)
	var half := (bounds*.5+Vector2.ONE*label.outline_size)*label.pixel_size
	var edge := lens.global_basis*Vector3(half.x,half.y,0.)
	return lens.is_position_in_frustum(at-edge) and lens.is_position_in_frustum(at+edge)
