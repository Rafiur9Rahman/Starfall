extends "res://room_3d/public_craft.gd"
## The same cutaway walls, furniture and lighting as the capital. Detailed
## meshes, portraits and light rigs belong only to the visiting renderer.
const Plan := preload("res://room_3d/shop_catalog.gd")
const Sites := Plan.Branch
const Inn := preload("res://room_3d/lodge_set.gd")
const Resident := preload("res://room_3d/resident.gd")
const Meals := preload("res://room_3d/meal_plan.gd")
const PAINT := Color("206a81")
const VELVET := Color("b23344")
const JADE := Color("137470")
const SHELL := Color("ffdb96")
const IRON := Color("28243a")
const LEAF := Color("55944c")
const SAND := Color("f6ac55")
const FROST := Color("77bfe2")
const HOT := Color("ff6324")
const MAP := Color("51afbd")
const PLANK := Color("94502f")
const BRICK := Color("98513d")
const PAGE := Color("ffedbe")
const PANEL_GAP := .16
const Fittings := preload("res://room_3d/public_joinery.gd")

var fittings:Fittings
var front:Node3D
var signs:Node3D
var cutaways:Array[Node3D] = []
var game
var inn:Inn
var root:Node3D
var id:String
var kitchen:bool
var clerk:Resident
var fire:Node3D
var puffs:Array[Node3D] = []
var elapsed := 0.
var artist
var menu:Label3D
var late := false
const Food := preload("res://room_3d/travel_kitchens.gd")
const MENU := Vector2(4.37,.562)
const STOCK := Vector2(3.78,.52)
var bulletin:Label3D
var until_news := 0.
const NEWS_SECONDS := .5
var wall_color := PAINT
var cloth := JADE
var trim := SAND

func prepare(scene,space:Node3D,site:String,chairs:Array) -> Array[Callable]:
	game = scene
	fittings = game.shops.branches.fittings
	fittings.use(game.town)
	use(game.town)
	root = space
	id = site
	inn = game.lodge.house
	kitchen = id in Sites.KITCHENS
	if not kitchen:
		wall_color = NAVY
		cloth = VELVET
		trim = TEAL
	artist = town.frontage.artists.get(id)
	if artist:
		wall_color = artist.walls
		cloth = artist.rug
		trim = artist.braid
	if artist and kitchen:
		game.dining.staff[id].set_piece.staff.uniform = artist.apron
	var jobs:Array[Callable] = [_floor]
	if artist and artist.has_method("workshop"):
		jobs.append_array(artist.workshop(root))
	if not fittings.sash:
		jobs.append(_joinery)
	var city := Sites.town(id)
	if not fittings.casings.has(city):
		jobs.append(fittings.casing.bind(root,city))
	var spans := [ENTRANCE,REAR]
	var panels:Array[Callable] = []
	for side:float in [-1.,1.]:
		var edge := Sites.rails(id,side)
		for i in edge.size()-1:
			var frame := Sites.panel(edge[i],edge[i+1])
			var span := Vector2(edge[i].distance_to(edge[i+1]),0)
			if not spans.has(span):
				spans.append(span)
			var central := edge[i].x==edge[i+1].x
			panels.append(_side.bind(side,frame,span,central))
	for span:Vector2 in spans:
		if not fittings.mouldings.has(span):
			jobs.append(_cut.bind(span))
	jobs.append_array([_front,_hinge,_rear])
	jobs.append_array(panels)
	for i in Sites.tables(id).size():
		jobs.append(_table.bind(i))
		# The raised route models cost more to combine than a candle.
		if not kitchen:
			jobs.append(k.batch_town.bind(root.get_node("Table"+str(i))))
	for seat:Node3D in chairs:
		jobs.append(_chair.bind(seat))
	var stove := root.get_node("Fire") as Node3D
	if not fittings.masonry:
		jobs.append(_fire_pattern)
	jobs.append(_fireplace.bind(stove))
	if id in Sites.CENTRAL_HEARTH:
		jobs.append(_mantel.bind(stove))
	if kitchen:
		jobs.append(_kitchen.bind(root.get_node("Bar")))
		jobs.append(_pantry.bind(root.get_node("Pantry")))
		jobs.append(_rack.bind(root.get_node("Pantry")))
		jobs.append_array(game.dining.staff[id].set_piece.prepare(game))
	else:
		jobs.append(_desk.bind(root.get_node("Registrar")))
		jobs.append(_notices.bind(root.get_node("Board")))
		jobs.append_array(_clerk(root.get_node("Clerk")))
	jobs.append(_supports)
	jobs.append(_lights)
	return jobs

func _lights() -> void:
	game.shops.Windows.wire(id,root,game.town.weather)
	root.visibility_changed.connect(_visible)
	_visible()
	inn._lamp(root,Vector3(0,3.96,3.72),1.59,9.22,Color("ffda9d"))
	inn._lamp(root,Vector3(0,3.66,-3.08),1.97,8.9,Color("ffe6b8"))
	for side:float in [-1.,1.]:
		var reach := Sites.projection(id,side).x
		inn._lamp(root,Vector3(side*5.6+reach*.77,3.5,.42),1.8,7.61,Color("ffc483"))

# A sign above a waist-high desk can come between the camera and the
# hood even when the ray clears the desk itself. Cut its posts and
# plaque away as a unit. Only the current room needs the tests.
func _visible() -> void:
	for part:Node3D in cutaways:
		inn.walls.erase(part)
	if root.is_visible_in_tree():
		inn.walls.append_array(cutaways)

func _floor() -> void:
	var floor_mat := fittings.planks(root,id) if Sites.BAYS.has(id) else inn._floor(root,Plan.SIZE)
	if artist:
		artist.flooring(inn,root,floor_mat)
	else:
		inn._rug(root,Vector3.BACK*.82,Vector2(3.39,11.86),cloth)

func _joinery() -> void:
	if fittings.sash:
		return
	var part := k.group(root,"Window pattern") as Node3D
	var glass := inn.architecture._window(part,0.,0,false)
	fittings.pane = glass.mesh
	fittings.offset = part.to_local(glass.global_position)
	fittings.glass = glass.material_override
	# This one template is never a live pane. Windows.wire registers only
	# the new materials and attaches the local offset for each weather view.
	inn.architecture.windows.erase(fittings.glass)
	fittings.sash = k.town_mesh(part)
	part.free()
	var lamp := k.group(root,"Lantern pattern") as Node3D
	inn.architecture._lantern(lamp,0.,0.)
	fittings.housing = k.town_mesh(lamp)
	lamp.free()

func _window(wall:Node3D,x:float,lamp:Vector3) -> void:
	var at := Vector3.RIGHT*x
	k._piece(wall,at,fittings.sash,null)
	k._piece(wall,at,fittings.casings[Sites.town(id)],null)
	k._piece(wall,at+fittings.offset,fittings.pane,fittings.glass.duplicate())
	k._piece(wall,lamp,fittings.housing,null)

# Each profile is indexed by its span and half-opening. No duplicate
# bake if two kitchens are being prepared in alternating frames.
const ENTRANCE := Vector2(Plan.SIZE.x,Inn.DOOR_HALF)
const REAR := Vector2(Plan.SIZE.x,0.)

func _cut(span:Vector2) -> void:
	if not fittings.mouldings.has(span):
		var part := k.group(root,"Timber pattern")
		inn._panelling(part,span.x,span.y)
		# A deep kickboard follows the window sills. Keep the opening
		# between its ends exactly as wide as the hinged door.
		var width := span.x*.5-span.y
		for side:float in [-1.,1.]:
			var at := Vector3(side*(span.y+width*.5),Sites.KICK*.5,Sites.SKIRT*.5)
			k.box(part,at,Vector3(width,Sites.KICK,Sites.SKIRT),PINE,.024)
			k.box(part,at+Vector3.UP*(Sites.KICK*.5-.041),Vector3(width,.061,Sites.SKIRT+.018),BRONZE,.012)
		fittings.mouldings[span] = k.town_mesh(part)
		part.free()

func _wall(at:Vector3,yaw:float,span:Vector2) -> Node3D:
	var wall := inn._wall(root,at,yaw,span.x,wall_color,span.y>0.,true,span.y,fittings.mouldings[span])
	inn.walls.erase(wall)
	cutaways.append(wall)
	return wall

func _front() -> void:
	front = _wall(Plan.EXIT,PI,ENTRANCE)
	board(front,Vector3(0,3.64,.286),"EXIT   ·   "+Sites.town(id).to_upper(),4.21,.635)
	for side:float in [-1.,1.]:
		_window(front,side*4.71,Vector3(side*1.59,2.97,0))
	k.batch_town(front)

func _hinge() -> void:
	var arch := Inn.Architecture.new()
	arch.k = k
	var passage := k.group(front,"Passage") as Node3D
	arch._door(passage)
	game.town.entries.display(id,arch,false)
	k.batch_town(passage)

func _cabinet(wall:Node3D,side:int) -> void:
	for box:Vector3 in Sites.displays(id,side):
		var at := Vector3(box.x,0,box.z*.5)
		var h := Sites.BASE
		k.box(wall,at+Vector3.UP*h*.5,Vector3(box.y-.086,h,box.z-.086),PINE)
		k.box(wall,at+Vector3.UP*(h-.062),Vector3(box.y,.124,box.z),PLANK,.026)
		var panels := roundi(box.y/.804)
		var width := (box.y-.194)/panels
		for i in panels:
			var centre := at+Vector3((i-(panels-1)*.5)*width,h*.5,box.z*.5-.036)
			k.box(wall,centre,Vector3(width-.045,h-.219,.056),wall_color,.018)
			k.ball(wall,centre+Vector3(0,.086,.044),Vector3.ONE*.041,GOLD,6)

func _side(side:float,frame:Transform3D,span:Vector2,central:bool) -> void:
	var wall := _wall(frame.origin,frame.basis.get_euler().y,span)
	if not central:
		_return_wall(wall,span.x,frame.origin.z<0)
	else:
		var window := minf(3.84,span.x*.5-1.44)
		for s:float in [-1.,1.]:
			_window(wall,s*window,Vector3(s*(window-1.526),3.07,0.))
			if is_equal_approx(span.x,Plan.SIZE.y):
				k.box(wall,Vector3(s*5.476,2.6,.09),Vector3(.186,3.25,.31),PINE)
		_cabinet(wall,int(side))
		_wall_piece(wall,side)
	k.batch_town(wall)

func _return_wall(wall:Node3D,width:float,rear:bool) -> void:
	var p := Vector3(0,2.59,.24)
	if artist:
		artist.return_wall(wall,width,rear)
	elif rear:
		_beacon(wall,Vector3(0,1.875,.232),.425)
	else:
		wheel(wall,p,.925)

# A tall arch or pair of saplings in front of the wall would cross
# the letters. Give those kitchens a name rail on the counter itself.
const NAME_RAIL := ["cap_terrace","arch_kitchen"]
const REAR_SIGN := Vector3(0,3.76,.286)
const HIGH_SIGNS := {
	"bell_nursery":Vector3(1.266,4.172,.286),
	"star_pier":Vector3(0,4.172,.286),
	"watch_lodge":Vector3(2.12,4.172,.286),
	"sail_hall":Vector3(-1.873,4.172,.286),
	"reading_hall":Vector3(1.726,4.172,.286)
}
const RAIL := Vector3(0,4.22,.168)
const RAIL_WIDTH := 5.114

func _rear() -> void:
	var rear := _wall(-Plan.EXIT,0,REAR)
	_cabinet(rear,0)
	for side:float in [-1.,1.]:
		k._piece(rear,Vector3(side*2.69,3.03,0),fittings.housing,null)
	if id not in Sites.CENTRAL_HEARTH and id not in NAME_RAIL:
		board(rear,HIGH_SIGNS.get(id,REAR_SIGN),Plan.NAMES[id].to_upper(),6.15,.708)
	if artist:
		artist.rear(rear)
	elif kitchen:
		fish(rear,Vector3(3.924,2.6,.262),1.515,SAND)
		for side:float in [-1.,1.]:
			for i in 3:
				var at := Vector3(side*(1.47+i*.373),2.+i*.043,.264)
				k.rod(rear,at+Vector3.UP*.422,at+Vector3.UP*.706,.023,GOLD)
				k.cyl(rear,at+Vector3.UP*.227,.174,.207,.448,BRONZE).rotation.x = PI*.5
				k.cyl(rear,at+Vector3(0,.227,.243),.159,.167,.022,PINE).rotation.x = PI*.5
	else:
		shield(rear,Vector3(0,2.18,.248),.79)
		wheel(rear,Vector3(-3.29,2.46,.236),.87)
	k.batch_town(rear)
	# The oven and larder are built into the back wall. A see-through
	# chimney still covers the whole frame when looking towards the exit.
	# Keep freestanding pieces and all working counters independent.
	var lining:Array[Node3D] = []
	for part in ["Fire","Pantry"]:
		var piece := root.get_node_or_null(part) as Node3D
		if piece and is_zero_approx(piece.rotation.y):
			lining.append(piece)
	if not lining.is_empty():
		rear.visibility_changed.connect(_lining.bind(rear,lining))

func _lining(rear:Node3D,lining:Array[Node3D]) -> void:
	for piece:Node3D in lining:
		piece.visible = rear.visible

func _wall_piece(wall:Node3D,side:float) -> void:
	if artist:
		artist.wall(wall,side)
		return
	if not kitchen and side>0:
		shield(wall,Vector3(0,2.81,.214),1.078)
		return
	if side<0:
		wheel(wall,Vector3(0,2.49,.306),1.06)
	else:
		# A painted harbour hanging, held taut by brass weights.
		k.box(wall,Vector3(0,2.62,.164),Vector3(2.85,2.77,.094),SHELL)
		for y in [1.26,3.98]:
			k.rod(wall,Vector3(-1.63,y,.209),Vector3(1.63,y,.209),.071,PINE)
		_beacon(wall,Vector3(-.55,1.49,.225),.46)
		for i in 3:
			fish(wall,Vector3(.64,1.93+i*.405,.245),.67,PAINT if i%2==0 else CORAL)

func _beacon(parent:Node3D,p:Vector3,scale:float) -> void:
	for i in 5:
		k.cyl(parent,p+Vector3.UP*(.369+.73*i)*scale,(.76-i*.076)*scale,(.684-i*.076)*scale,.731*scale,PAINT if i%2 else BUTTER,10)
	k.cyl(parent,p+Vector3.UP*3.65*scale,.61*scale,.61*scale,.18*scale,NAVY)
	k.cyl(parent,p+Vector3.UP*4.12*scale,.398*scale,.398*scale,.79*scale,k.mat(GLASS,0.,1.43),8)
	k.cyl(parent,p+Vector3.UP*4.84*scale,.609*scale,.056*scale,.68*scale,CORAL,10)

func _top(piece:Node3D,size:Vector3) -> Node3D:
	var top := k.group(piece,"Carved top",Vector3.UP*size.y)
	k.box(top,Vector3.DOWN*.068,Vector3(size.x,.136,size.z),PLANK,.034)
	k.box(top,Vector3.DOWN*.152,Vector3(size.x-.026,.052,size.z-.026),GOLD)
	for side:float in [-1.,1.]:
		for end:float in [-1.,1.]:
			var p := Vector3((size.x*.5-.146)*side,0,(size.z*.5-.145)*end)
			k.box(piece,p+Vector3.UP*(size.y*.5-.076),Vector3(.173,size.y-.158,.173),PINE,.026)
			k.box(piece,p+Vector3.UP*.18,Vector3(.221,.071,.221),BRONZE)
	inn._shade(piece,Vector2(size.x+.23,size.z+.24))
	return top

func _table(index:int) -> void:
	var spec:Array = Sites.tables(id)[index]
	var table := root.get_node("Table"+str(index)) as Node3D
	var top := _top(table,Vector3(Sites.TABLE_WIDTH,Sites.TOP,spec[1]))
	if kitchen:
		k.box(top,Vector3.UP*.012,Vector3(.618,.021,spec[1]+.021),trim)
		for s:float in [-1.,1.]:
			k.box(top,Vector3(s*.239,.025,0),Vector3(.031,.019,spec[1]+.031),cloth)
			k.box(table,Vector3(0,Sites.TOP-.127,s*(spec[1]*.5+.009)),Vector3(.623,.287,.035),trim)
		inn.furniture._candle(k,top,Vector3(0,.035,0),.459,k.mat(GOLD,.36))
		# Tables keep a candle. No plates or food until a real order.
		k.batch_town(table)
	elif index==0:
		if artist:
			artist.chart(top)
		else:
			_chart(top)
		_mat(table,Vector2(5.66,5.32),cloth)
	else:
		if id=="bell_nursery" and index==2:
			artist.field_book(top)
		elif artist:
			artist.crew(top)
		else:
			_crew(top)
		_mat(table,Vector2(5.64,spec[1]+1.47),trim if artist else TEAL)
	if not kitchen:
		_worktop(table,top)

# The table's physics shape ends at the writing surface. Readers can
# still disappear behind the loom, printing press or a tall model.
# Before batching, measure just the raised work. Keep the table axes so
# a diagonal island doesn't turn into a room-wide box. Include a small
# margin for the hood and for moving parts such as the printer's platen.
const RAISED := .291
const HOOD_MARGIN := .237
var benches:Dictionary[Node3D,AABB] = {}

func _worktop(table:Node3D,top:Node3D) -> void:
	var box := AABB()
	var local := table.global_transform.affine_inverse()
	for part:MeshInstance3D in top.find_children("*","MeshInstance3D",true,false):
		var size := (local*part.global_transform)*part.get_aabb()
		if size.end.y>Sites.TOP+RAISED:
			box = box.merge(size) if box.has_surface() else size
	if box.has_surface():
		benches[table] = box.grow(HOOD_MARGIN)
		table.set_meta(&"raised_work",true)

func obscure(target:Vector3,eye:Vector3,blocking:Array) -> void:
	for table:Node3D in benches:
		if not table.is_visible_in_tree() or table in blocking:
			continue
		var hit:Variant = benches[table].intersects_segment(table.to_local(target),table.to_local(eye))
		if hit!=null:
			blocking.append(table)

func _mat(table:Node3D,span:Vector2,dye:Color) -> void:
	# Square-cut mats run with the boards under the work surfaces.
	# The feet and footstep sampler both use this corner of the room.
	if absf(table.basis.z.x)>.9:
		span = Vector2(span.y,span.x)
	inn._rug(root,table.position,span,dye)

func _chair(seat:Node3D) -> void:
	fittings.seat(seat,Sites.town(id))
	inn._shade(seat,Vector2(1.47,1.36))

func _crew(top:Node3D) -> void:
	# The pilots leave a tide book open at the folding table and wagers
	# from their last game of draughts on the board.
	k.box(top,Vector3.UP*.034,Vector3(1.51,.067,1.51),BRONZE,.043)
	for x in 6:
		for z in 6:
			if (x+z)%2==0:
				continue
			var p := Vector3(x-2.5,0,z-2.5)*.236
			k.box(top,p+Vector3.UP*.07,Vector3(.232,.011,.232),SHELL)
			if (x+z*3)%4==1 or z==5:
				k.cyl(top,p+Vector3.UP*.105,.096,.085,.077,NAVY if z>2 else CORAL,9)
	for sign_z:float in [-1.,1.]:
		var p := Vector3(.568*sign_z,0,1.094*sign_z)
		lantern(top,p+Vector3.UP*.28,.69,true)
		for i in 3:
			var sheet := p+Vector3(-.821*sign_z,.047+.076*i,0)
			var book := k.group(top,"Tide book",sheet)
			book.rotation.y = i*.112*sign_z
			k.box(book,Vector3.ZERO,Vector3(.553,.078,.407),SHELL)
			for y:float in [-.03,.03]:
				k.box(book,Vector3.UP*y,Vector3(.581,.018,.441),cloth if i%2 else NAVY)

func _chart(top:Node3D) -> void:
	k.box(top,Vector3.UP*.023,Vector3(1.801,.036,3.506),PAGE)
	k.box(top,Vector3.UP*.049,Vector3(1.64,.022,3.328),MAP)
	for i in 14:
		var p := Vector3(-.622+.225*sin(i*.76),.069,-1.43+.22*i)
		k.ball(top,p,Vector3(.336,.025,.253),LEAF if i%3 else JADE,8)
		k.box(top,p+Vector3(.057,.042,0),Vector3(.061,.07,.061),BRONZE)
		k.ball(top,p+Vector3(.057,.125,0),Vector3.ONE*.051,SAND if i%2 else CORAL,8)
		if i>0:
			k.rod(top,p+Vector3(.058,.125,0),Vector3(-.564+.225*sin((i-1)*.76),.194,-1.65+.22*i),.015,BUTTER,5)
	_beacon(top,Vector3(.388,.082,-1.08),.224)
	k.star(top,Vector3(.352,.093,1.06),.337,NAVY,8).rotation.x = -PI*.5
	for side:float in [-1.,1.]:
		k.cyl(top,Vector3(0,.108,1.734*side),.097,.097,1.84,BUTTER,9).rotation.z = PI*.5
	board(top,Vector3(0,-.313,1.969),"ROUTES",1.68,.413)

# A region shares one stone surround, two fixed lanterns and a bed of
# coals. The moving fire, stove light and work on the mantel stay local.
func _fire_pattern() -> void:
	if fittings.masonry:
		return
	var piece:Node3D = k.group(root,"Stone pattern")
	k.box(piece,Vector3(0,1.89,-.34),Vector3(3.16,3.86,.916),BRICK,.06)
	k.box(piece,Vector3(0,.957,.11),Vector3(2.49,1.8,.67),IRON)
	for side:float in [-1.,1.]:
		for i in 6:
			k.box(piece,Vector3(1.344*side,.18+i*.353,.352),Vector3(.64,.343,.917),BRONZE if i%2 else BRICK,.043)
	for i in 4:
		k.rod(piece,Vector3(-.99,.163+i*.063,.515),Vector3(.99,.272+i*.063,.726),.125,PINE,8)
	k.box(piece,Vector3(0,2.16,.128),Vector3(3.55,.228,1.68),PINE,.057)
	k.box(piece,Vector3(0,.105,.252),Vector3(3.36,.184,1.43),PEBBLE_COLOR,.067)
	for side:float in [-1.,1.]:
		lantern(piece,Vector3(side*1.314,2.579,.497),.86,true)
	fittings.masonry = k.town_mesh(piece)
	for i in 7:
		var p := Vector3((i-3)*.276,.362+.172*cos(i*1.81),0.)
		k.ball(piece,p,Vector3(.235,p.y+.093,.18),k.mat(HOT,0.,1.45),7)
		k.ball(piece,p+Vector3(0,-.152,.111),Vector3(.143,p.y*.88,.151),k.mat(GLASS,0.,1.51),7)
	fittings.coals = k.town_mesh(piece)
	piece.free()

func _fireplace(piece:Node3D) -> void:
	k._piece(piece,Vector3.ZERO,fittings.masonry,null)
	fire = k._piece(piece,Vector3(0,.39,.54),fittings.coals,null)
	fire.set_meta(&"animated",true)
	inn._lamp(root,piece.transform*Vector3(0,1.18,1.051),2.42,5.82,Color("ff7324"))
	if kitchen and artist and artist.has_method("hearth"):
		artist.hearth(piece)
	elif kitchen:
		k.cyl(piece,Vector3(0,1.723,.49),.538,.681,.538,IRON)
		k.cyl(piece,Vector3(0,2.005,.49),.701,.715,.083,BRONZE)
		k.cyl(piece,Vector3(0,2.059,.49),.604,.602,.037,SAND)
		_steam(piece,Vector3(0,2.111,.502))
		board(piece,Vector3(0,3.095,.2),artist.fire_sign if artist else "TODAY’S CATCH",2.44,.535)
	elif artist and artist.has_method("roster"):
		artist.roster(piece)
	else:
		shield(piece,Vector3(0,3.17,.368),.628)
	k.batch_town(piece)

# Move the name off the back wall when a central oven stands in front
# of it. Mount it on the hood, out beyond the grain and signal flags.
const PLATE := Vector3(0,4.193,1.06)
const PLATE_WIDTH := 5.769

func _mantel(piece:Node3D) -> void:
	var hood := k.group(piece,"Chimney crown",PLATE)
	var rim := BRONZE if id=="copper_guild" else PINE
	k.box(hood,Vector3(0,-.362,-.829),Vector3(3.07,.784,.927),BRICK,.047)
	k.box(hood,Vector3(0,.279,-.45),Vector3(PLATE_WIDTH+.183,.211,1.18),rim,.037)
	for s:float in [-1.,1.]:
		k.rod(hood,Vector3(s*1.319,-.846,-.867),Vector3(s*2.497,-.053,0),.124,rim,7)
	board(hood,Vector3.ZERO,Plan.NAMES[id].to_upper(),PLATE_WIDTH,.723,wall_color.darkened(.61))
	k.batch_town(hood)

const PEBBLE_COLOR := Color("584756")

func _steam(piece:Node3D,p:Vector3) -> void:
	for i in 5:
		var puff := k.group(piece,"Warm air",p)
		puff.set_meta(&"animated",true)
		k.ball(puff,Vector3.ZERO,Vector3(.126,.136,.124),PAGE,7)
		puffs.append(puff)

func _kitchen(piece:Node3D) -> void:
	var top := _top(piece,Sites.BAR)
	k.box(piece,Vector3(0,.478,0),Vector3(4.52,.88,1.017),cloth,.044)
	for i in 7:
		k.box(piece,Vector3((i-3)*.615,.477,.519),Vector3(.074,.766,.055),PINE)
	for side:float in [-1.,1.]:
		bowl(piece,Vector3(side*1.368,.561,.552),.341)
	for i in 4:
		k.cyl(top,Vector3(-1.76,.057+i*.063,0),.221,.265,.068,BUTTER,12)
		game.shops._bread(top,Vector3(1.63+.27*(i%2),floori(i*.5)*.177,.21*(i%2)),.78)
	k.box(top,Vector3.UP*.009,Vector3(1.37,.025,1.135),trim)
	k.star(top,Vector3.UP*.041,.312,cloth).rotation.x = PI*.5
	k.batch_town(piece)
	signs = k.group(piece,"Menu",Vector3.FORWARD*.357)
	menu = board(signs,BAR_SIGN,_offering(),MENU.x,MENU.y)

# The name and its supports cut away together on the camera side.
# Split this from the counter so carving an arch or canopy cannot add
# a second kitchen's worth of work to the same approach frame.
const BAR_SIGN := Vector3(0,2.838,.07)
const NAME_SIGN := Vector3(0,2.716,.02)
const BAR_POST := 2.144
const DESK_POST := 1.965

func _supports() -> void:
	var edge := BAR_POST if kitchen else DESK_POST
	var height := BAR_SIGN.y if kitchen else NAME_SIGN.y
	if artist:
		artist.counter(signs,edge,height)
	else:
		# The lighthouse fittings use brass sleeves around the uprights.
		for side:float in [-1.,1.]:
			var foot := Vector3.RIGHT*side*edge
			k.cyl(signs,foot+Vector3.UP*1.996,.057,.072,2.21,PINE,7)
			for y in [1.231,height-.382]:
				k.cyl(signs,foot+Vector3.UP*y,.099,.099,.102,BRONZE,7)
			k.ball(signs,foot+Vector3.UP*3.148,Vector3.ONE*.094,GOLD,8)
	if id in NAME_RAIL:
		var stain := trim if id=="arch_kitchen" else PINE
		for side:float in [-1.,1.]:
			var foot := Vector3(side*edge,BAR_SIGN.y,.004)
			k.rod(signs,foot,Vector3(foot.x,RAIL.y,.004),.081,stain,7)
		board(signs,RAIL,Plan.NAMES[id].to_upper(),RAIL_WIDTH,.665,wall_color.darkened(.66))
	k.batch_town(signs)
	cutaways.append(signs)

# Stock is dressing within the existing cupboard footprint. Keep the
# real 26 Copper loaf, meal stock and credits at the original till.
func _pantry(piece:Node3D) -> void:
	if artist:
		artist.stores(piece)
	else:
		# Plate dresser and suspended fish at the chowder kitchen.
		for side:float in [-1.,1.]:
			k.box(piece,Vector3(1.736*side,1.48,0),Vector3(.147,2.96,.91),PINE)
		for h in [.123,.909,1.698,2.888]:
			k.box(piece,Vector3(0,h,0),Vector3(3.631,.126,.95),PAINT)
			k.box(piece,Vector3(0,h,.482),Vector3(3.621,.034,.024),GOLD)
		for i in range(-2,3):
			for j in 4:
				k.cyl(piece,Vector3(i*.637,1.022+j*.121,0),.162,.277,.124,PAINT if j==0 else BUTTER,9)
			game.shops._jar(piece,Vector3(.641*i,.186,0),[TEAL,CORAL,BRONZE][(i+2)%3])
			var hanging := Vector3(i*.641,2.224,0.)
			k.cyl(piece,hanging+Vector3.UP*.406,.017,.017,.391,BRONZE,5)
			var line := k.group(piece,"Catch",hanging)
			line.rotation.z = PI*.5
			fish(line,Vector3.ZERO,.73,PAINT if i%2 else SILVER_FISH)
	k.batch_town(piece)

const SILVER_FISH := Color("9ecfdf")
const CROWN_SHELF := Vector3(0,preload("res://room_3d/local_craft.gd").RACK_TOP,.01)

func _rack(piece:Node3D) -> void:
	if artist:
		artist.rack(piece,CROWN_SHELF)
	else:
		for i in 3:
			fish(piece,Vector3((i-1)*1.11,3.37,.04),1.,GOLD if i%2 else TEAL)
	k.batch_town(piece)

func _desk(piece:Node3D) -> void:
	var top := _top(piece,Sites.DESK_SIZE)
	k.box(piece,Vector3(0,.457,0),Vector3(3.98,.881,.994),cloth,.062)
	shield(piece,Vector3(0,.588,.589),.367)
	inn._ledger(top)
	lantern(top,Vector3(-1.59,.45,.08),1.12,true)
	for i in 5:
		k.box(top,Vector3(1.398,.083+.117*i,.04),Vector3(.697,.119,.551),SAND if i%2 else TEAL,.023).rotation.y = sin(i)*.241
	k.batch_town(piece)
	signs = k.group(piece,"Nameplate",Vector3.FORWARD*.338)
	board(signs,NAME_SIGN,Sites.CLERKS[id].to_upper()+"   ·   REGISTRAR",4.052,.585)

# On the foot rail the hood hides today's shipment. Mount the line
# above two short rows of papers, within the close camera's field.
const STOCK_AT := Vector3(0,2.205,.322)
const SMALL_PAPER := .807
const PAPER_BASE := .74
const ROW_SPACE := .809
const MARKET_TITLE := 3.049

func _notices(piece:Node3D) -> void:
	var market:bool = not game.living.public_life.market_note(Sites.town(id)).is_empty()
	var backing := Vector2(1.761,3.147) if market else Vector2(1.981,2.706)
	var felt := Vector2(1.632,2.804) if market else Vector2(1.892,2.249)
	k.box(piece,Vector3(0,backing.x,0),Vector3(4.296,backing.y,.377),PINE,.051)
	k.box(piece,Vector3(0,felt.x,.167),Vector3(4.072,felt.y,.121),cloth)
	for row in 2:
		var y := PAPER_BASE+row*ROW_SPACE if market else 1.347+row*.973
		for col in 5:
			var p := Vector3((col-2)*.755,y,.296)
			var note := k.group(piece,"Notice",p)
			if market:
				note.scale.y = SMALL_PAPER
			note.rotation.z = sin(float(col*3+row))*.117
			k.box(note,Vector3.ZERO,Vector3(.664,.849,.036),SHELL if (row+col)%4==0 else PAGE)
			for line in 4:
				k.box(note,Vector3(-.037,.217-line*.107,.024),Vector3(.312+.078*cos(line),.038,.017),PINE)
			k.star(note,Vector3(.168,-.222,.042),.107,[CORAL,NAVY,TEAL][(row+col)%3])
			k.ball(note,Vector3(0,.383,.05),Vector3.ONE*.049,GOLD)
	board(piece,Vector3(0,MARKET_TITLE if market else 3.36,.261),"LOCAL REQUESTS",3.94)
	if market:
		bulletin = board(piece,STOCK_AT,"MARKET   ·   AWAITING NEWS",STOCK.x,STOCK.y,TEAL)
		refresh_news()
	for side:float in [-1.,1.]:
		k.box(piece,Vector3(side*1.896,1.685,-.07),Vector3(.218,3.374,.427),BRONZE)
	k.batch_town(piece)

func _clerk(piece:Node3D) -> Array[Callable]:
	clerk = Resident.new()
	piece.add_child(clerk)
	clerk.name = Sites.CLERKS[id]
	clerk.uniform = cloth
	inn._shade(clerk,Vector2.ONE*1.26)
	return clerk.build_steps(k,clerk.name.to_lower(),Sites.registrar(id))

# No second menu or stock record. Both boards read what the original
# till and the residents' deliveries say, also when returning at night.
func _offering() -> String:
	late = Meals.packed(game.world_time)
	var fare := Food.fare(Sites.town(id),late)
	return (fare.title+"   ·   "+Meals.Money.amount(fare.price)).to_upper()

func refresh_news() -> void:
	if menu and late!=Meals.packed(game.world_time):
		_fit(menu,_offering(),MENU.x,MENU.y)
	if bulletin:
		var words:String = game.living.public_life.market_note(Sites.town(id)).to_upper()
		if words and words!=bulletin.text:
			_fit(bulletin,words,STOCK.x,STOCK.y)
		until_news = NEWS_SECONDS

func advance(delta:float) -> void:
	if menu and late!=Meals.packed(game.world_time):
		refresh_news()
	if bulletin:
		until_news -= delta
		if until_news<=0.:
			refresh_news()
	if clerk:
		var target:Vector3 = game.actor.position-clerk.global_position
		clerk.rotation.y = lerp_angle(clerk.rotation.y,atan2(target.x,target.z),1.-exp(-6.*delta))
		clerk.pose(delta,0.,game.hud.panel.visible)
	if Settings.reduced_motion:
		return
	elapsed += delta
	if artist:
		artist.advance(elapsed)
	fire.scale.y = 1.+.084*sin(elapsed*7.5)+.053*sin(elapsed*11.1)
	for i in puffs.size():
		var phase := fmod(elapsed*.69+float(i)/puffs.size(),1.)
		var puff := puffs[i]
		puff.position.y = 2.136+.88*phase
		puff.position.x = (i-2)*.15+.096*sin(elapsed*2.+i)
		puff.scale = Vector3.ONE*maxf(.01,sin(phase*PI))
