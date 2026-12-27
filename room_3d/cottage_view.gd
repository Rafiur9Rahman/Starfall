extends RefCounted
## Four permanent floors on the host, but only one set of interior art per
## viewport. Each chair keeps its own network index even when packed.
const Shops := preload("res://room_3d/shop_catalog.gd")
const Plan := Shops.Row
const Inn := preload("res://room_3d/lodge_set.gd")
const Kit := preload("res://room_3d/kit.gd")
const Fixtures := preload("res://room_3d/fixtures.gd")
const Materials := preload("res://room_3d/cottage_book.gd")
const JADE := Color("20746c")
const SEA := Color("183958")
const SUN := Color("eda849")
const PAPER := Color("ffe0a2")
const MIN_GLOW := .52
const PLAN_PITCH := deg_to_rad(67.)
const PLAN_BOOM := 18.
const PLAN_HEIGHT := 13.1
const PLAN_GUTTER := 1.
var game
var k: Kit
var inn: Inn
var fixed := {}
var anchors := {}
var models := {}
var trophies := {}
var room_set: Node3D
var stove := Fixtures.new()
var quilt: MeshInstance3D
var shown := ""
var lots := {}
var ghost: Node3D
var outline: MeshInstance3D
var candidate := ""
var overview: Camera3D

func build(host, root: Node3D, id: String) -> void:
	game = host
	k = host.kit
	inn = host.lodge.house
	var front := inn._wall(root,Plan.EXIT,PI,Plan.SIZE.x,Plan.TINT[Plan.IDS.find(id)],true)
	var arch := Inn.Architecture.new()
	arch.k = k
	arch._door(front)
	game.town.entries.room_door(id,inn,front,arch)
	game.guild._mark(front,"SOUTH QUAY",Vector3(0,3.55,.24),2.96)
	for side in [-1,1]:
		inn.architecture._lantern(front,side*1.87,2.66)
		inn._block(root,Vector3(Inn.WALL_DEPTH,Inn.RISE,Plan.SIZE.y),
				Vector3.RIGHT*side*(Plan.SIZE.x*.5-Inn.WALL_OFFSET),true)
	k.batch(front)
	inn._block(root,Vector3(Plan.SIZE.x,Inn.RISE,Inn.WALL_DEPTH),-Plan.EXIT+Vector3.BACK*Inn.WALL_OFFSET,true)
	fixed[id] = {}
	for data in [["bed",Plan.BED,Plan.BED_SIZE],["hearth",Plan.STOVE,Plan.STOVE_SIZE]]:
		var group := k.group(root,data[0],data[1])
		inn._block(group,data[2])
		fixed[id][data[0]] = group
	anchors[id] = {}
	for item in Plan.PIECES:
		var group := k.group(root,Plan.PIECES[item].name)
		var body := inn._block(group,Plan.PIECES[item].size)
		body.collision_layer = 0
		anchors[id][item] = {node=group,body=body}
		if item in Plan.SEATS:
			group.set_meta(&"lodge_chair",true)
			group.set_meta(&"cottage_seat",item)
			group.set_meta(&"reserved",true)
			game.chairs.append(group)
	if not room_set:
		_workshop()

func refresh(data: Dictionary) -> void:
	game.town.promenade.row.refresh(data)
	for id in anchors:
		var layout: Dictionary = data.get(id,{}).get("layout",{})
		if layout==lots.get(id,{}).get("layout",null):
			continue
		var steps := Plan.seat_exits(layout) if layout else {}
		for item in anchors[id]:
			var slot: Dictionary = anchors[id][item]
			var present := layout.has(item)
			slot.node.visible = present
			slot.body.collision_layer = game.FURNITURE_LAYER if present else 0
			if item in Plan.SEATS:
				slot.node.set_meta(&"reserved",not present)
				slot.node.set_meta(&"cottage_exits",steps.get(item,[]))
			if present:
				slot.node.position = Plan.point(layout[item])
				slot.node.rotation.y = Plan.yaw(layout[item])
				# Another member can try to sit during this same input tick.
				slot.body.force_update_transform()
	lots = data
	_show_display()

func visit(id: String) -> void:
	if id!=shown and candidate:
		preview("",[],true)
	if not id in Plan.IDS:
		shown = ""
		room_set.hide()
		models.hearth.process_mode = Node.PROCESS_MODE_DISABLED
		return
	shown = id
	room_set.position = Shops.ORIGINS[id]
	room_set.show()
	quilt.material_override = k.mat(Plan.TINT[Plan.IDS.find(id)])
	for item in models:
		var mount: Node3D = fixed[id][item] if item in fixed[id] else anchors[id][item].node
		if models[item].get_parent()!=mount:
			models[item].reparent(mount,false)
	models.hearth.process_mode = Node.PROCESS_MODE_INHERIT
	_show_display()

func _show_display() -> void:
	if not shown:
		return
	for item in trophies:
		trophies[item].visible = item==lots.get(shown,{}).get("display","")

func _workshop() -> void:
	room_set = k.group(game,"A room on the quay",Shops.ORIGINS.clover)
	room_set.hide()
	inn._floor(room_set,Plan.SIZE)
	inn.architecture._carpet(room_set,Vector3(0,.014,.23),Vector2(1.98,8.51),JADE)
	inn.architecture._carpet(room_set,Vector3(-3.24,.012,-1.26),Vector2(3.69,2.08),Color("a34b42"))
	var rear := inn._wall(room_set,-Plan.EXIT,0,Plan.SIZE.x,SEA,false,true)
	inn._window(rear,-.42)
	inn.architecture._lantern(rear,-2.13,2.81)
	inn.architecture._lantern(rear,4.62,2.81)
	_sampler(rear,Vector3(-3.86,2.66,.18))
	k.batch(rear)
	for side in [-1,1]:
		var wall := inn._wall(room_set,Vector3.RIGHT*Plan.SIZE.x*.5*side,-side*PI*.5,Plan.SIZE.y,Inn.PLASTER,false,true)
		inn._window(wall,-side*1.24)
		_sampler(wall,Vector3(side*2.39,2.64,.17),side)
		k.batch(wall)
		inn._lamp(room_set,Vector3(3.9*side,3.6,1.85),1.45,6.81,Color("ffda9f"))
	inn._lamp(room_set,Vector3(-2.99,3.18,-2.31),1.52,5.83,Color("ffbe74"))
	inn._lamp(room_set,Vector3(-.48,3.2,-3.54),1.49,5.49,Color("a1dafa"))
	var bed := k.group(room_set,"Star quilt")
	models.bed = bed
	_bed(bed)
	var fire := k.group(room_set,"Tile hearth")
	stove.hearth(k,fire)
	inn._lamp(fire,Vector3(0,1.06,1.14),2.51,5.12,Color("ff8c3e"))
	k.batch(fire)
	inn._shade(fire,Vector2(3.04,1.71))
	models.hearth = fire
	fire.process_mode = Node.PROCESS_MODE_DISABLED
	for item in Materials.KEEPSAKES:
		var display := k.group(fire,item,Vector3(0,Fixtures.MANTEL,.27))
		_display(display,item)
		k.batch(display)
		trophies[item] = display
		display.hide()
	for item in Plan.PIECES:
		var prop := k.group(room_set,item)
		_prop(prop,item)
		k.batch_town(prop)
		var size: Vector3 = Plan.PIECES[item].size
		inn._shade(prop,Vector2(size.x+.35,size.z+.27))
		models[item] = prop
	ghost = k.group(room_set,"Floor preview")
	ghost.hide()
	outline = k.box(ghost,Vector3.UP*.024,Vector3.ONE,k.CREAM)

func _sampler(wall: Node3D, where: Vector3, coast := 0) -> void:
	var art := k.group(wall,"Embroidered seascape",where)
	k.box(art,Vector3.ZERO,Vector3(1.87,1.32,.12),k.WOOD,.03)
	k.box(art,Vector3(0,0,.069),Vector3(1.76,1.21,.04),k.GOLD,.012)
	var sky: Color = [Color("655089"),Color("41859d"),Color("263465")][coast]
	k.box(art,Vector3(0,0,.1),Vector3(1.67,1.12,.036),sky)
	k.ball(art,Vector3(-.35,.24,.12),Vector3(.204,.204,.035),PAPER if coast<0 else SUN)
	for i in 3:
		k.box(art,Vector3(0,-.45+.14*i,.129),Vector3(1.67,.144,.035),[SEA,JADE,Color("54b5ae")][i])
	if coast>0:
		# The grain fields on the north road. Short satin stitches.
		for i in 16:
			var at := Vector3((i-7.5)*.104,-.38+.063*sin(i*.65),.157)
			k.box(art,at,Vector3(.104,.31,.04),SUN if i%3 else Color("ed8f5d"))
		var hub := Vector3(.22,.21,.204)
		k.box(art,Vector3(.22,-.041,.163),Vector3(.22,.59,.042),k.WOOD)
		for i in 2:
			k.box(art,hub,Vector3(.046,.65,.04),PAPER).rotation.z = .57+i*PI*.5
		k.ball(art,hub+Vector3.BACK*.035,Vector3(.052,.052,.031),k.GOLD)
		return
	if coast<0:
		k.ball(art,Vector3(-.29,.29,.149),Vector3(.168,.168,.03),sky)
		for p in [Vector2(-.68,.21),Vector2(.04,.41),Vector2(.59,.276),Vector2(-.065,.084)]:
			k.star(art,Vector3(p.x,p.y,.16),.037,PAPER)
		k.box(art,Vector3(.26,.005,.157),Vector3(.216,.611,.05),k.CREAM)
		for y in [-.059,.156]:
			k.box(art,Vector3(.26,y,.19),Vector3(.219,.102,.032),Color("d8583e"))
		k.box(art,Vector3(.26,.304,.194),Vector3(.214,.122,.033),SUN)
		k.box(art,Vector3(.26,.41,.193),Vector3(.29,.07,.04),k.DARK)
		k.box(art,Vector3(.26,-.329,.207),Vector3(.82,.148,.04),SEA)
		return
	k.rod(art,Vector3(.24,-.3,.16),Vector3(.24,.36,.16),.016,PAPER)
	for i in 8:
		var width := .033*(8-i)
		k.box(art,Vector3(.19-width*.5,-.114+i*.061,.16),Vector3(width,.063,.04),k.CREAM)
	k.box(art,Vector3(.18,-.23,.18),Vector3(.65,.11,.06),Color("ad4840"),.03)

func _bed(bed: Node3D) -> void:
	k.box(bed,Vector3.UP*.44,Vector3(1.97,.38,2.64),Inn.WALNUT,.043)
	k.box(bed,Vector3.UP*.685,Vector3(1.93,.26,2.56),Inn.LINEN,.11)
	for side in [-1,1]:
		var h := 1.55 if side<0 else .73
		var end := Vector3(0,0,side*1.29)
		k.box(bed,end+Vector3.UP*h*.5,Vector3(1.98,h,.12),k.WOOD,.041)
		k.box(bed,end+Vector3.UP*h,Vector3(2.06,.088,.15),Inn.EDGE,.024)
		k.box(bed,Vector3(side*.42,.876,-.94),Vector3(.82,.211,.54),Inn.LINEN,.098)
		for x in [-.966,.966]:
			var post: Vector3 = end+Vector3.RIGHT*x
			k.box(bed,post+Vector3.UP*(h+.16)*.5,Vector3(.151,h+.16,.15),Inn.WALNUT,.024)
			k.ball(bed,post+Vector3.UP*(h+.18),Vector3.ONE*.093,k.GOLD,7)
	quilt = k.box(bed,Vector3(0,.77,.29),Vector3(2,.26,1.93),JADE,.095)
	quilt.set_meta(&"animated",true)
	for x in range(-2,3):
		for z in 4:
			var pt := Vector3(.36*x,.904,-.35+.397*z)
			k.box(bed,pt,Vector3(.245,.023,.245),PAPER if (x+z)%2 else SUN,.009).rotation.y = PI*.25
			k.box(bed,pt+Vector3.UP*.013,Vector3(.137,.016,.137),SEA if (x+z)%2 else JADE,.005).rotation.y = PI*.25
	k.box(bed,Vector3(0,.881,-.594),Vector3(1.97,.108,.213),Inn.LINEN,.051)
	k.batch(bed)
	inn._shade(bed,Vector2(2.46,3.22))

func _prop(parent: Node3D, item: String) -> void:
	match item:
		"rush","linen":
			inn.furniture.chair(k,parent,false)
			k.box(parent,Vector3(0,.504,.06),Vector3(.82,.049,.69),SUN if item=="rush" else Inn.LINEN,.019)
		"fern":
			var plant := k.group(parent,"Glazed pot")
			plant.scale = Vector3.ONE*.73
			stove.plant(k,plant)
		"books":
			var shelves := k.group(parent,"Folded charts")
			shelves.scale = Vector3(.687,.54,.89)
			stove.bookcase(k,shelves,1)
		"light":
			k.cyl(parent,Vector3.UP*.091,.31,.21,.18,k.WOOD)
			k.cyl(parent,Vector3.UP*.76,.043,.027,1.36,k.BRASS)
			k.cyl(parent,Vector3.UP*1.579,.266,.18,.39,k.mat(Color("ffbf79"),0,1.54),8)
			for y in [1.37,1.79]:
				k.cyl(parent,Vector3.UP*y,.3,.26,.072,k.WOOD,8)
			k.ball(parent,Vector3.UP*1.86,Vector3.ONE*.067,k.GOLD)
			inn._lamp(parent,Vector3.UP*1.52,1.25,4.3,Color("ffb955"))
		"table":
			k.box(parent,Vector3.UP*.785,Vector3(1.8,.17,1.08),k.WOOD,.043)
			k.box(parent,Vector3.UP*.692,Vector3(1.748,.028,1.06),k.BRASS)
			for side in [-1,1]:
				for z in [-.39,.39]:
					var pos := Vector3(side*.74,.36,z)
					k.box(parent,pos,Vector3(.155,.72,.155),Inn.WALNUT,.021)
			k.box(parent,Vector3.UP*.88,Vector3(.51,.021,1.083),JADE)
			for x in [-.189,.189]:
				k.box(parent,Vector3(x,.898,0),Vector3(.024,.014,1.084),k.GOLD)

func _display(parent: Node3D, item: String) -> void:
	var colour: Color = Plan.Goods.ITEMS[item].colour
	k.cyl(parent,Vector3.UP*.044,.237,.223,.088,k.BRASS)
	match item:
		"print":
			k.box(parent,Vector3.UP*.41,Vector3(.62,.7,.08),k.WOOD)
			k.box(parent,Vector3(0,.41,.049),Vector3(.54,.62,.025),PAPER)
			for i in 6:
				k.ball(parent,Vector3(.123*cos(i*TAU/6),.43+.123*sin(i*TAU/6),.069),Vector3(.076,.076,.026),colour)
			k.ball(parent,Vector3(0,.43,.086),Vector3(.1,.1,.03),SUN)
		"bell_brass":
			k.cyl(parent,Vector3.UP*.287,.205,.093,.358,k.mat(colour,.52,.27))
			k.cyl(parent,Vector3.UP*.147,.227,.204,.061,k.GOLD)
			k.ball(parent,Vector3.UP*.49,Vector3.ONE*.067,k.GOLD)
		"moth_silk":
			k.cyl(parent,Vector3.UP*.289,.158,.158,.374,k.mat(colour,0,.37))
			for y in [.128,.46]:
				k.cyl(parent,Vector3.UP*y,.207,.207,.068,k.WOOD)
		_:
			k.cyl(parent,Vector3.UP*.253,.057,.037,.347,PAPER)
			k.ball(parent,Vector3.UP*.431,Vector3(.236,.118,.205),k.mat(colour,0,.78))

func look_down(held: bool) -> void:
	if held and shown and candidate:
		if not overview:
			overview = Camera3D.new()
			overview.projection = Camera3D.PROJECTION_ORTHOGONAL
			overview.rotation.x = -PLAN_PITCH
			overview.position = Vector3(0,sin(PLAN_PITCH),cos(PLAN_PITCH))*PLAN_BOOM
			room_set.add_child(overview)
			overview.get_viewport().size_changed.connect(_size_plan)
		_size_plan()
		overview.make_current()
		game.orbit.indoor_cutaway(overview)
	elif overview and overview.current:
		game.orbit.lens.make_current()
		game.orbit.indoor_cutaway(game.orbit.lens)

func _size_plan() -> void:
	var screen := overview.get_viewport().get_visible_rect().size
	if screen.x>0:
		overview.size = maxf(PLAN_HEIGHT,(Plan.SIZE.x+PLAN_GUTTER)*screen.y/screen.x)

func preview(item: String, cell: Array, clear: bool, seated := false) -> void:
	# Hide just our copy of the old placement. The host still owns the
	# collision and a seated friend always keeps their real chair.
	if candidate and candidate!=item:
		models[candidate].show()
	if not item:
		look_down(false)
		ghost.hide()
		candidate = ""
		return
	if candidate!=item:
		candidate = item
		for child in ghost.get_children():
			if child!=outline:
				child.free()
		var copy := k.group(ghost,"Trial")
		_prop(copy,item)
		k.batch_town(copy)
		for light in copy.find_children("*","Light3D",true,false):
			light.visible = false
	models[item].visible = seated
	ghost.visible = not seated
	ghost.position = Plan.point(cell)
	ghost.rotation.y = Plan.yaw(cell)
	var size: Vector3 = Plan.PIECES[item].size
	outline.scale = Vector3(size.x+.189,.027,size.z+.189)
	var tint := Color("53ffbf") if clear else Color("ff5844")
	outline.material_override = k.mat(tint,0,MIN_GLOW)
	for mesh in ghost.find_children("*","MeshInstance3D",true,false):
		if mesh!=outline:
			mesh.material_override = _tint(tint)

func _tint(colour: Color) -> StandardMaterial3D:
	var paint := k.mat(Color(colour,.53),0,.41)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return paint
