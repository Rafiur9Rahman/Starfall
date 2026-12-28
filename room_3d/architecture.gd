extends RefCounted
## Each wall is built in local coordinates, facing +Z. Turning the wall also
## turns its window frames, mouldings and lamp brackets.
const WIDTH := 13.8
const DEPTH := 11.8
const HEIGHT := 4.65
const WAINSCOT := 1.06
const POST := 2.92
const SILL := 1.24
const WINDOW_W := 1.62
const WINDOW_H := 2.83
const ARCH_STEPS := 16
const OAK := Color("69332b")
const EDGE := Color("b36a3b")
const PANEL := Color("46232b")
const WALLPAPER := Color("30254a")
const VELVET := Color("761457")
const FOLDS := Color("a72b65")
const NIGHT := Color("19132b")
# Both sides of the threshold use the same clear width and swing in the
# wall's local space. +Z faces the approaching player on either side.
const DOOR_HALF_WIDTH := .93
const JAMB_INSET := .09
const LEAF_Z := .155
const LEAF_THICKNESS := .13
# Put the pivot close to the face of the panel. At full swing the panel's
# mouldings sit against the jamb and leave room for the hood and sleeves.
const HINGE := Vector3(.92,0,LEAF_Z+.052)
const OPEN_ANGLE := -PI*.5
const PASSAGE_DEPTH := 2.25
const INSIDE_LINTEL := 2.90
const DOOR_LIGHT := 1.65
var k
var door_hinge: Node3D
var door_spill: OmniLight3D
var windows: Array[ShaderMaterial] = []

func floorboards(kit, parent: Node3D) -> void:
	k = kit
	k.box(parent,Vector3(0,-.24,0),Vector3(WIDTH+.55,.44,DEPTH+.55),NIGHT,.11)
	k.box(parent,Vector3(0,-.165,0),Vector3(WIDTH+.56,.035,DEPTH+.56),k.BRASS,.012)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = preload("res://room_3d/floor.gdshader")
	floor_mat.set_shader_parameter("room",Vector2(WIDTH,DEPTH))
	_plane(parent, Vector3.ZERO, Vector2(WIDTH,DEPTH),floor_mat)
	for side in [-1,1]:
		for inset in [.17,.24]:
			k.box(parent,Vector3(side*(WIDTH*.5-inset),.002,0),Vector3(.019,.005,DEPTH-2*inset),EDGE)
			k.box(parent,Vector3(0,.002,side*(DEPTH*.5-inset)),Vector3(WIDTH-2*inset,.005,.019),EDGE)
	_carpet(parent,Vector3(0,.013,2.78),Vector2(2.03,6.04),Color("432475"))
	_carpet(parent,Vector3(0,.022,-1.52),Vector2(5.24,5.04),Color("452572"))
	_carpet(parent,Vector3(-4.47,.015,1.14),Vector2(3.57,3.77),Color("761c44"),true)
	_carpet(parent,Vector3(4.56,.012,-3.84),Vector2(3.18,1.76),Color("8d263e"))

func _plane(parent: Node3D, pos: Vector3, size: Vector2, material: Material) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var face := MeshInstance3D.new()
	face.mesh = plane
	face.material_override = material
	face.position = pos
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(face)

func _carpet(parent: Node3D, pos: Vector3, size: Vector2, color: Color, oval := false) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://room_3d/carpet.gdshader")
	mat.set_shader_parameter("dimensions",size)
	mat.set_shader_parameter("velvet",color)
	mat.set_shader_parameter("oval",oval)
	_plane(parent,pos,size,mat)
	if not oval:
		for sign_z in [-1,1]:
			for n in int(size.x*12):
				var x := n/12.0 - size.x*.5 + .04
				k.box(parent,pos+Vector3(x,0,sign_z*(size.y*.5+.04)),Vector3(.031,.008,.109),k.BRASS)

func wall(parent: Node3D, side: int) -> void:
	var width := WIDTH if side % 2 == 0 else DEPTH
	var opening := INSIDE_LINTEL if side == 2 else 0.0
	wall_course(k,parent,Vector3(0,HEIGHT/2,-.14),Vector3(width+.27,HEIGHT,.28),WALLPAPER,opening,.024)
	wall_course(k,parent,Vector3(0,WAINSCOT/2,.016),Vector3(width,WAINSCOT,.081),PANEL,opening)
	const PANEL_WIDTH := .73
	var bays := roundi(width/PANEL_WIDTH)
	var step := width/bays
	for i in bays:
		var x := -width*.5 + step*(i+.5)
		if opening > 0 and absf(x) < DOOR_HALF_WIDTH:
			continue
		k.box(parent,Vector3(x,.57,.071),Vector3(step-.064,.78,.073),OAK,.034)
		k.box(parent,Vector3(x,.57,.109),Vector3(step-.155,.65,.014),PANEL)
		k.box(parent,Vector3(x,2.55,.007),Vector3(.024,2.9,.01),Color("442c49"))
		for h in [1.58,2.52,3.46]:
			k.star(parent,Vector3(x,h,.018),.066,Color("855049"))
	for cornice in [[.1,.21,.19,OAK],[.20,.032,.195,EDGE],[1.019,.071,.143,k.BRASS],
			[1.12,.13,.18,OAK],[4.12,.12,.18,OAK],[4.21,.04,.19,k.BRASS],
			[4.37,.29,.27,PANEL],[4.57,.165,.33,OAK]]:
		wall_course(k,parent,Vector3(0,cornice[0],.04),Vector3(width+.21,cornice[1],cornice[2]),cornice[3],opening,.018)
	for sign_x in [-1,1]:
		_pillar(parent,sign_x*(width*.5-.115))
		_pillar(parent,sign_x*POST)
	match side:
		0:
			for j in [-1,0,1]:
				_window(parent,j*1.81,j,j==0)
			for x in [-2.65,-.9,.9,2.65]:
				_drape(parent,x)
			for drop in [Vector2(-2.35,3.21), Vector2(-1.26,3.57),
					Vector2(-.63,3.07),Vector2(1.38,3.32),Vector2(2.25,3.68)]:
				var hook := Vector3(drop.x,4.28,.44)
				var pendant := Vector3(drop.x,drop.y,.44)
				k.rod(parent,hook,pendant,.009,k.BRASS)
				k.star(parent,pendant,.135,k.mat(k.GOLD,.25,.48),8)
				k.ball(parent,pendant+Vector3.UP*.19,Vector3.ONE*.036,k.GOLD)
		1,3:
			for j in [-1,1]:
				_window(parent,j*.95,j+side*9,false)
				_drape(parent,j*1.86)
				_banner(parent,j*2.48)
		2:
			_door(parent)
			for x in [-4.7,-2.04,2.04,4.7]:
				_banner(parent,x)
	for sign_x in [-1,1]:
		_lantern(parent,sign_x*POST,2.7)
	k.batch(parent)

func _pillar(parent: Node3D, x: float) -> void:
	k.box(parent,Vector3(x,HEIGHT*.5,.11),Vector3(.22,HEIGHT,.28),OAK,.03)
	k.box(parent,Vector3(x,2.58,.248),Vector3(.085,2.91,.025),PANEL,.01)
	for h in [.17,1.06,4.08,4.47]:
		k.box(parent,Vector3(x,h,.125),Vector3(.335,.15,.37),EDGE,.018)
		k.box(parent,Vector3(x,h+.067,.125),Vector3(.34,.028,.38),k.BRASS)

func _window(parent: Node3D,x: float, district: int, moon: bool) -> MeshInstance3D:
	var root: Node3D = k.group(parent,"Sapphire glass",Vector3(x,SILL,.052))
	var pane := ShaderMaterial.new()
	pane.shader = preload("res://room_3d/glass.gdshader")
	pane.set_shader_parameter("aspect", WINDOW_W/WINDOW_H)
	pane.set_shader_parameter("district",float(district))
	pane.set_shader_parameter("moon",moon)
	pane.set_shader_parameter("still",Settings.reduced_motion)
	windows.append(pane)
	var radius := WINDOW_W*.5
	var spring := WINDOW_H-radius
	var outline := [Vector2(-radius,0),Vector2(radius,0)]
	for i in ARCH_STEPS+1:
		var point := Vector2(0,spring)+Vector2.from_angle(PI*i/ARCH_STEPS)*radius
		outline.append(point)
		if i>0:
			var prev: Vector2 = outline[-2]
			k.rod(root,Vector3(prev.x,prev.y,.071),Vector3(point.x,point.y,.071),.078,OAK)
			k.rod(root,Vector3(prev.x,prev.y,.143),Vector3(point.x,point.y,.143),.013,k.GOLD)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,outline.size()-1):
		for p:Vector2 in [outline[0],outline[i+1],outline[i]]:
			st.set_uv(Vector2(.5+p.x/WINDOW_W,1.0-p.y/WINDOW_H))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(p.x,p.y,0))
	var glass := MeshInstance3D.new()
	glass.mesh = st.commit()
	glass.material_override = pane
	root.add_child(glass)
	for j in [-1,1]:
		k.box(root,Vector3(j*radius,spring*.5,.07),Vector3(.127,spring+.1,.133),OAK,.013)
		k.box(root,Vector3(j*radius*.48,spring*.5,.038),Vector3(.039,spring,.045),k.DARK)
		k.rod(root,Vector3(0,spring,.035),Vector3(j*.57,spring+.57,.035),.021,k.DARK)
	k.box(root,Vector3(0,WINDOW_H/2,.05),Vector3(.06,WINDOW_H,.066),PANEL)
	for h in [spring*.5,spring]:
		k.box(root,Vector3(0,h,.05),Vector3(WINDOW_W,.062,.08),PANEL)
	k.box(root,Vector3(0,-.026,.117),Vector3(WINDOW_W+.21,.14,.35),EDGE,.025)
	k.star(root,Vector3(0,spring,.122),.141,k.GOLD,8)
	return glass

func _drape(parent: Node3D, x: float) -> void:
	var root: Node3D = k.group(parent,"Gathered silk",Vector3(x,0,.246))
	for i in range(-2,3):
		var low := Vector3(i*.074,1.04+.04*abs(i),.067*cos(i*3.0))
		var tie := Vector3(i*.031,1.92,.05)
		var high := Vector3(i*.144,4.235,.053*cos(i*3.0))
		var color := VELVET if i%2==0 else FOLDS
		k.rod(root,low,tie,.089,color)
		k.rod(root,tie,high,.092,color)
		k.cyl(root,low,.09,.09,.045,k.BRASS)
	k.cyl(root,Vector3(0,1.92,.05),.171,.171,.092,k.GOLD)
	k.ball(root,Vector3(.083,1.79,.21),Vector3.ONE*.06,k.GOLD)
	k.cyl(root,Vector3(.083,1.687,.21),.059,.017,.167,k.BRASS)

func _banner(parent: Node3D, x: float) -> void:
	var root: Node3D = k.group(parent,"House banner",Vector3(x,2.73,.08))
	k.box(root,Vector3.ZERO,Vector3(.75,1.95,.035),k.PURPLE)
	k.rod(root,Vector3(-.48,.974,0),Vector3(.48,.974,0),.04,k.BRASS)
	for sign_x in [-1,1]:
		k.box(root,Vector3(.329*sign_x,0,.021),Vector3(.024,1.95,.016),k.GOLD)
		k.ball(root,Vector3(.49*sign_x,.974,0),Vector3.ONE*.061,k.GOLD)
	for y in [-.65,.65]:
		k.star(root,Vector3(0,y,.03),.092,k.GOLD)
	k.star(root,Vector3(0,0,.03),.297,k.GOLD,8)
	k.ball(root,Vector3(0,0,.05),Vector3(.067,.067,.025),k.WINE)

# Leave the same opening in the wall, plinth and individual mouldings. This
# avoids stray boards running across the passage after the leaf swings in.
static func wall_course(kit, parent: Node3D, centre: Vector3, size: Vector3, paint, opening: float, bevel := 0.0,
		half_width := DOOR_HALF_WIDTH) -> void:
	if opening <= 0 or centre.y-size.y*.5 >= opening:
		kit.box(parent,centre,size,paint,bevel)
		return
	var wing := size.x*.5-half_width
	for side in [-1,1]:
		var edge: Vector3 = centre+Vector3.RIGHT*side*(half_width+wing*.5)
		kit.box(parent,edge,Vector3(wing,size.y,size.z),paint,bevel)
	var above := centre.y+size.y*.5-opening
	if above > 0:
		kit.box(parent,Vector3(0,opening+above*.5,centre.z),Vector3(2*half_width,above,size.z),paint,bevel)

# The two spaces have different floor plans. A shallow, lit entry recess
# gives the moving door real depth up to the crossing between them.
static func passage(kit, wall: Node3D, height: float, entering_shop: bool,
		half_width := DOOR_HALF_WIDTH) -> OmniLight3D:
	var floor_tint := Color("492d68") if entering_shop else Color("56507f")
	var light_tint := Color("ffbc70") if entering_shop else Color("9dcfff")
	var rear_tint := Color("332044") if entering_shop else Color("2b315f")
	var width := half_width*2
	var depth := PASSAGE_DEPTH
	var back := Vector3(0,height*.5,-depth)
	kit.box(wall,back,Vector3(width,height,.12),kit.mat(rear_tint,0,.45))
	kit.box(wall,Vector3(0,-.025,-depth*.5),Vector3(width,.07,depth),floor_tint)
	kit.box(wall,Vector3(0,height+.03,-depth*.5),Vector3(width,.06,depth),NIGHT)
	kit.box(wall,Vector3(0,.016,.073),Vector3(width,.038,.28),kit.BRASS,.009)
	for side in [-1,1]:
		var x: float = (half_width+.04)*side
		kit.box(wall,Vector3(x,height*.5,-depth*.5),Vector3(.09,height,depth),NIGHT)
		kit.box(wall,Vector3(x*.79,.016,-depth*.5),Vector3(.035,.014,depth),kit.GOLD)
		kit.box(wall,Vector3(x*.91,height*.5,.096),Vector3(.04,height,.1),kit.BRASS)
		kit.box(wall,back+Vector3(.68*side,0,.066),Vector3(.06,height,.07),kit.BRASS)
	# A pair of lamps and a runner suggest the warm shop or cool street.
	var glass = kit.mat(light_tint,0,1.45)
	for side in [-1,1]:
		var lamp := back+Vector3(.51*side,.27,.19)
		kit.cyl(wall,lamp,.085,.085,.31,glass,6)
		kit.cyl(wall,lamp+Vector3.UP*.2,.035,.15,.11,kit.BRASS,6)
		kit.cyl(wall,lamp-Vector3.UP*.18,.125,.06,.08,kit.BRASS,6)
	kit.star(wall,back+Vector3(0,.25,.095),.24,glass,8)
	var spill := OmniLight3D.new()
	spill.position = Vector3(0,1.15,-.24)
	spill.light_color = light_tint
	spill.omni_range = 3.7
	spill.light_energy = 0
	wall.add_child(spill)
	return spill

func set_door_open(amount: float) -> void:
	door_hinge.rotation.y = amount*OPEN_ANGLE
	door_spill.light_energy = amount*DOOR_LIGHT

func _door(parent: Node3D, street := false) -> void:
	door_spill = passage(k,parent,INSIDE_LINTEL,street)
	door_hinge = k.group(parent,"Door hinge",HINGE)
	door_hinge.set_meta(&"animated",true)
	var leaf: Node3D = k.group(door_hinge,"Oak leaf",-HINGE)
	const PLANK_WIDTH := .204
	for i in range(-4,5):
		k.box(leaf,Vector3(i*PLANK_WIDTH,1.46,LEAF_Z),Vector3(PLANK_WIDTH-.002,2.85,LEAF_THICKNESS),OAK,.012)
	for side in [-1,1]:
		k.box(parent,Vector3(side*(DOOR_HALF_WIDTH+.09),1.537,.203),Vector3(.18,3.07,.254),PANEL,.03)
		for y in [.34,2.59]:
			k.box(leaf,Vector3(.70*side,y,.223),Vector3(.39,.092,.051),k.BRASS,.02)
	k.box(parent,Vector3(0,3.0,.209),Vector3(2.32,.218,.29),OAK,.031)
	k.box(parent,Vector3(0,3.064,.209),Vector3(2.34,.055,.3),k.BRASS)
	k.box(leaf,Vector3(0,1.925,.231),Vector3(.85,.85,.043),PANEL,.04).rotation.z = PI/4
	k.star(leaf,Vector3(0,1.925,.26),.472,k.GOLD,8)
	k.box(leaf,Vector3(-.677,1.036,.235),Vector3(.14,.25,.084),k.BRASS,.016)
	k.ball(leaf,Vector3(-.677,1.036,.324),Vector3.ONE*.092,k.GOLD)
	k.batch(door_hinge)

func _lantern(parent: Node3D, x: float, h: float) -> void:
	var root: Node3D = k.group(parent,"Brass lantern",Vector3(x,h,.531))
	k.rod(root,Vector3(0,.443,-.34),Vector3(0,.443,.021),.046,PANEL)
	k.rod(root,Vector3(0,.44,0),Vector3(0,.21,0),.023,k.BRASS)
	k.cyl(root,Vector3.ZERO,.155,.16,.39,k.mat(Color("ffb447"),0,1.7),6)
	for i in 6:
		var a := TAU*i/6
		k.cyl(root,Vector3(.157*sin(a),0,.157*cos(a)),.015,.015,.41,k.BRASS)
	k.cyl(root,Vector3(0,.259,0),.212,.04,.142,EDGE,6)
	k.cyl(root,Vector3(0,-.228,0),.102,.21,.092,EDGE,6)
	for y in [-.203,.203]:
		k.cyl(root,Vector3(0,y,0),.203,.203,.038,k.GOLD,6)
