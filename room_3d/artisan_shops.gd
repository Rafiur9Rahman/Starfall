extends RefCounted
## Artisan Row. All coordinates are relative to the same landmarks used
## by the host for interaction range checks in ShopCatalog.
const Plan := preload("res://room_3d/shop_catalog.gd")
const Inn := preload("res://room_3d/lodge_set.gd")
const Resident := preload("res://room_3d/resident.gd")
const Kit := preload("res://room_3d/kit.gd")
const ROLES := {"florist":Resident.Role.FLORIST,"smith":Resident.Role.MECHANIC,
	"tailor":Resident.Role.SEAMSTRESS,"studio":Resident.Role.COURIER}
const WALL := {"florist":Color("95cfac"),"smith":Color("52516a"),"tailor":Color("e09ba1"),"studio":Color("3a7593")}
const TRIM := {"florist":Color("ba4565"),"smith":Color("962f24"),"tailor":Color("654184"),"studio":Color("225873")}
const INK := Color("28253f")
const GOLD := Color("ffc25a")
const PAPER := Color("ffebbc")
const LEAF := Color("388759")
const IRON := Color("43445b")
const STEEL := Color("b6dbef")
const PALETTE := [Color("ef4267"),Color("ff8b42"),GOLD,Color("79cd83"),Color("27bcb4"),Color("68aff1"),Color("9c71de"),Color("ea96bd")]
const SIGNS := {"bouquet":"POSIES","anvil":"ANVIL","loom":"LOOM","easel":"PRINTS",
	"seed_book":"SEED BOOK","armour":"BLADES","pattern":"PATTERNS","signboard":"SIGN PAINTING"}
const NOTES := {
	"seed_book":"Pella’s notes   ·   Pick lavender when the bottom flowers open. Leave the top ones to the bees. Try the apple basket just east of the lodge or the orchard at Windmill Farm.",
	"armour":"Dain has rounded every edge. A note on the rack reads ‘The guild asked for six practice swords. I made seven. I remember my first lesson.’",
	"pattern":"Edie’s pencilled a little pocket into the lining of this courier bag. Just big enough for a honey biscuit, if you snap it in half."}
const DISPLAY_X := 4.78
const DISPLAY_Z := 1.63
const DISPLAY_ANGLE := .196
const ISLAND := Vector3(3.32,2.48,1.27)
const CART := Vector3(3.33,2.29,1.43)
const EASEL := Vector3(2.39,2.77,1.39)
const DISPLAYS := {"florist":["Orchard barrow","Market flowers"],
	"smith":["Copper kitchen","Training rack"],"tailor":["Coat rail","Mannequins"],
	"studio":["Sunset easel","Night easel"]}
const HEARTH := Rect2(-8.5,-6.84,7.38,12.1)
const SPARK_COUNT := 18
const EMBER_SIZE := Vector3(.026,.062,.024)
const SPARK_SPEED := .64
const TURN_RATE := 7.0
const SHUTTLE_RATE := 1.6
var game
var k: Kit
var inn: Inn
var staff := {}
var sparks: Array[Node3D] = []
var shuttle: Node3D
var clock := 0.0

func prompt(id: String, key: String) -> String:
	if key==Plan.MASTERS[id]:
		return "Talk to "+key.capitalize()+("   ·   I / Y Shop" if key in Plan.VENDORS else "")
	if key in Plan.RECIPES:
		return Plan.RECIPES[key].label
	return Plan.TITLES.get(key,"")

func show_page(who: String) -> void:
	var page: Dictionary = game.story.page(who)
	if who in NOTES:
		page.line = NOTES[who]
	game.hud.show_page("board",page)
	game.hud.nameplate.text = Plan.TITLES.get(who,who.capitalize())
	game.hud.role.text = Plan.NAMES[game.shop_id]
	game.hud.shop.visible = who in Plan.VENDORS

func update_view(delta: float) -> void:
	var id: String = game.shop_id
	var who: String = game.town.chatting
	var actor: Resident = staff[id]
	var toward: Vector3 = game.actor.position-actor.global_position
	actor.rotation.y = lerp_angle(actor.rotation.y,atan2(toward.x,toward.z),1.0-exp(-TURN_RATE*delta))
	actor.pose(delta,0,who==Plan.MASTERS[id])
	if not Settings.reduced_motion:
		clock += delta
		if id=="smith":
			for i in SPARK_COUNT:
				var t := fposmod(clock*SPARK_SPEED+float(i)/SPARK_COUNT,1)
				sparks[i].position = Vector3(sin(i*4.2+t)*.84,.79+t*2,.9+.12*cos(i))
				sparks[i].scale = EMBER_SIZE*maxf(.01,sin(t*PI))
		elif id=="tailor":
			shuttle.position.x = sin(clock*SHUTTLE_RATE)*.78
	if who not in Plan.POINTS[id] or who=="street":
		return
	var lens = game.orbit.lens
	var point: Vector3 = Plan.ORIGINS[id]+Plan.POINTS[id][who]
	var offset := Vector3(2.35,2.73,3.7) if who==Plan.MASTERS[id] else Vector3(2.45,3.37,4.46)
	if game.actor.position.x>point.x:
		offset.x = -offset.x
	lens.position = point+offset
	lens.look_at(point+Vector3.UP*1.23)
	for wall in inn.walls:
		wall.visible = wall.to_local(lens.position).z>game.orbit.CUT_DISTANCE
	game.orbit._clear_view()

func build(manager, root: Node3D, id: String) -> void:
	game = manager.game
	k = manager.k
	inn = manager.inn
	inn._floor(root,Plan.SIZE)
	if id=="smith":
		_smith_floor(root)
		_smith_tools(root)
	elif id=="studio":
		inn._rug(root,Vector3.FORWARD*1.1,Vector2(5.18,4.15),TRIM[id])
	else:
		inn._rug(root,Vector3.BACK*1.18,Vector2(3.25,10.64),TRIM[id])
	var rear := inn._wall(root,-Plan.EXIT,0,Plan.SIZE.x,WALL[id])
	var front := inn._wall(root,Plan.EXIT,PI,Plan.SIZE.x,TRIM[id],true)
	var arch := Inn.Architecture.new()
	arch.k = k
	arch._door(front)
	game.town.entries.room_door(id,inn,front,arch)
	game.guild._mark(front,"ARTISAN ROW",Vector3(0,3.53,.24),3.17)
	game.guild._mark(rear,Plan.NAMES[id].to_upper(),Vector3(0,3.78,.24),3.45)
	for side in [-1,1]:
		var wall := inn._wall(root,Vector3.RIGHT*side*Plan.SIZE.x*.5,-side*PI*.5,Plan.SIZE.y,WALL[id])
		for x in [-4.37,4.37]:
			inn._window(wall,x)
		inn._window(front,side*5.32)
		inn.architecture._lantern(wall,2.28,3.11)
		inn.architecture._lantern(rear,side*3.22,3.04)
		var glow := Color("ffa352") if id=="smith" else Inn.MORNING
		inn._lamp(root,Vector3(side*4.5,3.7,1.46),1.87,7.5)
		inn._lamp(root,Vector3(side*4,3.42,-4.06),2.1,7.1,glow)
		_wall_art(wall,id,side)
		k.batch_town(wall)
		_display(root,id,side)
		if id=="florist":
			_planter(root,side)
		var pot := k.group(root,"Corner",Vector3(side*7.96,0,6.48))
		if id=="smith":
			k.box(pot,Vector3.UP*.42,Vector3(.69,.84,.66),Inn.OAK,.046)
			for y in [.12,.72]:
				k.box(pot,Vector3.UP*y,Vector3(.72,.09,.69),IRON)
			for i in [-1,0,1]:
				k.rod(pot,Vector3(i*.16,.84,0),Vector3(i*.29,1.61+.29*sin(i),0),.046,STEEL)
		else:
			inn.fixtures.plant(k,pot)
		inn._block(pot,Vector3(.86,1.5,.86))
		k.batch_town(pot)
	_counter(root,id)
	var bench := inn._table(root,Plan.BENCH,Vector3(3.35,.92,1.55))
	var display := inn._table(root,Plan.SAMPLE,Vector3(3.35,.92,1.55))
	game.guild._mark(bench,SIGNS[Plan.STATIONS[id]],Vector3(0,-.37,.77),1.84)
	game.guild._mark(display,SIGNS[Plan.SAMPLES[id]],Vector3(0,-.37,.77),2.34)
	match id:
		"florist":
			_florist(rear,bench,display)
		"smith":
			_forge(root,rear,bench,display)
		"tailor":
			_tailor(rear,bench,display)
		"studio":
			_studio(rear,bench,display)
	for node in [bench,display,front,rear]:
		k.batch_town(node)

func _counter(root: Node3D, id: String) -> void:
	var top := inn._table(root,Plan.DESK,Vector3(4.46,1.02,1.32))
	k.box(top,Vector3(0,-.61,0),Vector3(4.18,.81,1.19),TRIM[id],.03)
	game.guild._mark(top,Plan.MASTERS[id].to_upper(),Vector3(0,-.49,.61),1.47)
	for side in [-1,1]:
		k.star(top,Vector3(side*1.46,-.51,.62),.41,GOLD,6)
		var p := Vector3(side*1.62,0,0)
		match id:
			"florist": _vase(top,p,side+2)
			"smith":
				k.cyl(top,p+Vector3.UP*.086,.336,.42,.18,IRON)
				k.cyl(top,p+Vector3.UP*.188,.438,.438,.056,GOLD)
				k.cyl(top,p+Vector3.UP*.216,.38,.38,.032,INK)
				for index in 4:
					k.ball(top,p+Vector3(.147*index-.221,.251,0),Vector3(.071,.061,.09),STEEL,6)
			"tailor": _spools(top,p)
			"studio": _paints(top,p)
	k.batch_town(top)
	var actor := Resident.new()
	staff[id] = actor
	root.add_child(actor)
	actor.position = Plan.DESK+Vector3(0,.24,-1.24)
	actor.build(k,Plan.MASTERS[id],Resident.ROUTE_ROLES.find(ROLES[id]))
	var step := k.group(root,"Step",actor.position-Vector3.UP*.24)
	k.box(step,Vector3.UP*.12,Vector3(1.52,.24,1.17),Inn.OAK)
	inn._block(step,Vector3(1.52,1.93,1.17))

# Shopfront islands face the entrance, leaving a wide, uninterrupted
# central aisle. The plinth and its solid footprint use the same size.
func _display(root: Node3D, id: String, side: int) -> void:
	var at := Vector3(side*DISPLAY_X,0,DISPLAY_Z)
	var booth := k.group(root,DISPLAYS[id][0 if side<0 else 1],at)
	booth.rotation.y = -side*DISPLAY_ANGLE
	var size := ISLAND
	if id=="studio":
		size = EASEL
		booth.position.z += side*.93
	elif id=="florist":
		size = CART
	inn._block(booth,size)
	inn._shade(booth,Vector2(size.x+.38,size.z+.39))
	match id:
		"florist": _barrow(booth,side)
		"smith":
			_shelf(booth)
			if side<0:
				_kitchenware(booth)
			else:
				_armoury(booth)
		"tailor":
			inn._rug(booth,Vector3.ZERO,Vector2(4.34,2.62),TRIM[id])
			_shelf(booth)
			if side<0:
				_coats(booth)
			else:
				for i in [-1,1]:
					var figure := k.group(booth,"Dress form",Vector3(i*.79,.36,0))
					figure.rotation.y = i*.29
					_dress(figure,Vector3.ZERO,PALETTE[3+i])
		"studio": _plein_air(booth,side)
	k.batch_town(booth)

func _shelf(node: Node3D) -> void:
	k.box(node,Vector3.UP*.18,Vector3(ISLAND.x,.34,ISLAND.z),Inn.OAK,.055)
	for y in [.08,.34]:
		k.box(node,Vector3.UP*y,Vector3(ISLAND.x+.025,.05,ISLAND.z+.025),GOLD)
	for x in [-1,1]:
		k.star(node,Vector3(x*1.41,.21,ISLAND.z*.5+.006),.12,GOLD)

func _barrow(node: Node3D, side: int) -> void:
	for end in [-1,1]:
		var axle := Vector3(end*1.15,.43,.59)
		for layer in 3:
			var radius: float = [.43,.34,.11][layer]
			k.cyl(node,axle+Vector3.BACK*layer*.056,radius,radius,.105,[Inn.OAK,TRIM.florist,GOLD][layer],12).rotation.x = PI*.5
		for spoke in 4:
			k.box(node,axle+Vector3.BACK*.117,Vector3(.68,.038,.035),PAPER).rotation.z = spoke*PI*.25
		k.box(node,Vector3(end*1.46,.94,-.56),Vector3(.12,1.88,.12),Inn.OAK)
	k.box(node,Vector3(0,.54,0),Vector3(3.23,.44,1.29),LEAF,.043)
	k.box(node,Vector3(0,.75,0),Vector3(3.33,.068,1.33),GOLD)
	k.box(node,Vector3(0,1.21,-.38),Vector3(3.21,.91,.53),Inn.OAK,.03)
	for height in [.98,1.38,1.66]:
		k.box(node,Vector3(0,height,-.1),Vector3(3.25,.053,.049),PAPER)
	for i in 5:
		var p := Vector3((i-2)*.615,.79,.25)
		var bunch := k.group(node,"Cut stems",p)
		bunch.scale = Vector3.ONE*.68
		_vase(bunch,Vector3.ZERO,i*2+(1 if side<0 else 0))
	for i in 10:
		var top := Vector3((i-4.5)*.308,2.04+.18*sin(4.2*i),-.34)
		var petals: Color = PALETTE[([0,7,6] if side>0 else [1,2,0])[i%3]]
		k.rod(node,top-Vector3.UP*.6,top,.031,LEAF)
		k.ball(node,top-Vector3.UP*.24,Vector3(.15,.28,.082),LEAF,6).rotation.z = cos(i)
		_bloom(node,top,petals,.235)
	game.guild._mark(node,"IN BLOOM" if side<0 else "CUT TODAY",Vector3(0,.51,.69),1.76)

func _kitchenware(node: Node3D) -> void:
	const COPPER := Color("d57b47")
	for side in [-1,1]:
		k.rod(node,Vector3(side*1.48,.37,-.32),Vector3(side*1.48,2.46,-.32),.073,IRON)
		k.ball(node,Vector3(side*1.48,2.46,-.32),Vector3.ONE*.106,GOLD,8)
	k.rod(node,Vector3(-1.49,2.41,-.32),Vector3(1.49,2.41,-.32),.059,GOLD)
	for i in 4:
		var pan := Vector3((i-1.5)*.728,1.59+(i%2)*.165,-.23)
		var tint := COPPER if i%2 else IRON
		k.rod(node,pan,Vector3(pan.x,2.42,-.25),.057,Inn.OAK)
		k.ball(node,Vector3(pan.x,2.32,-.25),Vector3.ONE*.048,GOLD)
		for layer in 3:
			var r := .346-.037*layer
			k.cyl(node,pan+Vector3.BACK*.039*layer,r,r,.074,[tint,GOLD,INK][layer],16).rotation.x = PI*.5
	for i in 3:
		var base := Vector3((i-1)*1.065,.364,.24)
		var tin := IRON if i==1 else COPPER
		k.cyl(node,base+Vector3.UP*.21,.31,.402,.42,tin,16)
		k.cyl(node,base+Vector3.UP*.43,.415,.415,.055,GOLD,16)
		k.cyl(node,base+Vector3.UP*.501,.4,.206,.104,tin,16)
		k.ball(node,base+Vector3.UP*.588,Vector3(.095,.056,.095),INK,8)
		for end in [-1,1]:
			k.box(node,base+Vector3(end*.41,.35,0),Vector3(.21,.063,.141),IRON,.025)

func _armoury(node: Node3D) -> void:
	for end in [-1,1]:
		k.box(node,Vector3(end*1.35,1.12,-.29),Vector3(.14,1.56,.23),Inn.OAK,.036)
	for y in [.59,1.64]:
		k.box(node,Vector3(0,y,-.31),Vector3(2.89,.22,.21),Inn.OAK,.043)
	for i in [-2,-1,1,2]:
		_sword(node,Vector3(i*.588,1.53,-.156),-i*.056)
	_arms(node,Vector3(0,1.47,.12))

func _coats(node: Node3D) -> void:
	for end in [-1,1]:
		k.rod(node,Vector3(end*1.41,.35,0),Vector3(end*1.41,2.34,0),.06,Inn.OAK)
		k.ball(node,Vector3(end*1.41,2.43,0),Vector3.ONE*.124,GOLD)
	k.rod(node,Vector3(-1.53,2.34,0),Vector3(1.53,2.34,0),.05,GOLD)
	for i in 6:
		var hanger := k.group(node,"Wool coat",Vector3((i-2.5)*.446,2.34,0))
		hanger.rotation.y = 1.14
		var dye: Color = PALETTE[[6,5,4,3,1,0][i]]
		k.rod(hanger,Vector3.UP*.03,Vector3.DOWN*.24,.021,GOLD)
		for arm in [-1,1]:
			k.rod(hanger,Vector3.DOWN*.17,Vector3(arm*.46,-.44,0),.04,Inn.OAK)
			k.rod(hanger,Vector3(arm*.34,-.41,0),Vector3(arm*.5,-1.12,0),.134,dye)
			k.box(hanger,Vector3(arm*.51,-1.1,0),Vector3(.29,.089,.29),GOLD,.035)
		k.box(hanger,Vector3.DOWN*.924,Vector3(.741,1.174,.345),dye,.067)
		k.box(hanger,Vector3.DOWN*1.428,Vector3(.752,.083,.352),PAPER,.028)
		k.box(hanger,Vector3(0,-.969,.18),Vector3(.044,1.11,.031),GOLD)
		k.ball(hanger,Vector3.DOWN*.378,Vector3(.264,.168,.226),dye.lightened(.19),8)

func _plein_air(node: Node3D, side: int) -> void:
	var hinge := Vector3(0,2.91,-.16)
	for foot in [-1,1]:
		k.rod(node,Vector3(foot*.94,0,.38),hinge,.068,Inn.OAK)
	k.rod(node,Vector3(0,0,-.68),hinge,.072,Inn.OAK)
	k.box(node,Vector3(0,.94,.25),Vector3(2.39,.105,.42),Inn.OAK,.034)
	var painting := k.group(node,"On the easel",Vector3(0,1.87,.14))
	painting.rotation.x = -.161
	_landscape(painting,Vector3.ZERO,side,1.04)
	var tray := Vector3(0,.44,.34)
	k.box(node,tray,Vector3(1.79,.11,.56),Inn.OAK,.025)
	var palette := k.group(node,"Mixing palette",tray+Vector3.UP*.061)
	palette.scale = Vector3.ONE*.56
	_paints(palette,Vector3.ZERO)

func _planter(root: Node3D, side: int) -> void:
	var box := k.group(root,"Window garden",Vector3(side*8.22,0,.73))
	var size := Vector3(1.12,.71,6.29)
	inn._block(box,size)
	k.box(box,Vector3.UP*.36,size,Inn.OAK,.06)
	k.box(box,Vector3.UP*.7,Vector3(1.2,.08,6.35),GOLD)
	for i in 29:
		var tip := Vector3(.26*sin(i*2),1.33+.23*sin(i*5),.211*(i-14))
		k.ball(box,tip-Vector3.UP*.33,Vector3(.26,.45,.24),LEAF if i%2 else Color("7cbd44"),7).rotation.z = .54*cos(i)
		var flower := k.group(box,"Daisy",tip)
		flower.rotation.y = -side*PI*.42
		_bloom(flower,Vector3.ZERO,PALETTE[[0,1,2,7][i%4]],.23)
	k.batch_town(box)

func _smith_floor(root: Node3D) -> void:
	var centre := HEARTH.get_center()
	var floor_panel := k.group(root,"Forge hearth tiles",Vector3(centre.x,0,centre.y))
	for i in 6:
		for j in 10:
			var p := Vector3((i-2.5)*1.23,0,(j-4.5)*1.21)
			k.box(floor_panel,p,Vector3(1.21,.027,1.19),IRON.lightened(.021*((i+3*j)%4)))
	for side in [-1,1]:
		k.box(floor_panel,Vector3(3.7*side,.014,0),Vector3(.046,.012,12.11),GOLD)
	k.batch_town(floor_panel)

func _smith_tools(root: Node3D) -> void:
	var stand := k.group(root,"Quenching tub",Vector3(-7.88,0,-.51))
	inn._block(stand,Vector3(1.28,.95,1.28))
	k.cyl(stand,Vector3.UP*.42,.54,.64,.83,Inn.OAK,12)
	for y in [.21,.74]:
		k.cyl(stand,Vector3.UP*y,.565+y*.12,.567+y*.12,.084,IRON,12)
	k.cyl(stand,Vector3.UP*.852,.554,.554,.042,Color("4c8fa7"),12)
	k.rod(stand,Vector3(-.35,.87,0),Vector3(.49,1.44,.11),.055,IRON)
	k.batch_town(stand)
	var rack := k.group(root,"Hammer pegs",Vector3(-8.22,0,2.07))
	rack.rotation.y = PI*.5
	inn._block(rack,Vector3(2.55,2.02,.96))
	for x in [-1,1]:
		k.box(rack,Vector3(1.13*x,.99,0),Vector3(.11,1.97,.3),Inn.OAK)
	k.box(rack,Vector3(0,1.69,0),Vector3(2.55,.33,.26),Inn.OAK,.055)
	k.box(rack,Vector3(0,.26,0),Vector3(2.55,.51,.96),IRON,.055)
	for x in [-1,0,1]:
		var p := Vector3(.77*x,1.71,.26)
		k.rod(rack,p,p+Vector3.DOWN*.98,.056,Inn.OAK)
		k.box(rack,p,Vector3(.52,.276,.311),STEEL,.034)
		k.box(rack,p+Vector3.BACK*.161,Vector3(.084,.285,.017),GOLD)
	k.batch_town(rack)

func _wall_art(wall: Node3D, id: String, side: int) -> void:
	var at := Vector3(0,2.5,.21)
	match id:
		"florist":
			inn._window(wall,0)
			_garland(wall,3.96,2.1)
		"smith":
			_arms(wall,at)
		"tailor":
			_drape(wall,side)
		"studio":
			_landscape(wall,at,side,1.45)

func _bloom(node: Node3D, p: Vector3, hue: Color, radius: float) -> void:
	for i in 6:
		var angle := TAU*i/6
		var centre := p+Vector3(sin(angle),cos(angle),0)*radius*.58
		k.ball(node,centre,Vector3(.39,.54,.25)*radius,hue,6).rotation.z = -angle
	k.ball(node,p+Vector3.BACK*radius*.14,Vector3.ONE*radius*.42,GOLD,7)

func _vase(node: Node3D, p: Vector3, seed_index: int) -> void:
	k.cyl(node,p+Vector3.UP*.25,.21,.32,.5,Color("318f87"))
	k.cyl(node,p+Vector3.UP*.48,.34,.34,.07,GOLD)
	for i in 7:
		var a := TAU*i/7
		var tip := p+Vector3(sin(a)*.39,.97+sin(a*3)*.17,cos(a)*.29)
		k.rod(node,p+Vector3.UP*.42,tip,.022,LEAF)
		k.ball(node,tip-Vector3.UP*.19,Vector3(.12,.27,.1),LEAF,6).rotation.z = sin(a)
		_bloom(node,tip,PALETTE[(seed_index+i*2)%8],.18)

func _garland(wall: Node3D, height: float, span: float) -> void:
	var count := roundi(span*4.5)
	for i in range(-count,count+1):
		var x := span*i/count
		var p := Vector3(x,height+.3*cos(PI*x*2/span),.49)
		k.ball(wall,p,Vector3(.31,.17,.23),LEAF if i%2 else Color("66b259"),6).rotation.z = sin(i)
		if i%3==0:
			_bloom(wall,p+Vector3(0,-.08,.19),PALETTE[posmod(i,8)],.21)

func _florist(rear: Node3D, bench: Node3D, display: Node3D) -> void:
	for x in [-6.61,-3.99,0,3.99,6.61]:
		inn._window(rear,x)
	_garland(rear,4.12,8.35)
	for side in [-1,1]:
		var basket := k.group(rear,"Trailing roses",Vector3(side*2.19,2.21,.62))
		for end in [-1,1]:
			k.rod(basket,Vector3(end*.31,.4,0),Vector3(0,2,0),.018,GOLD)
		_vase(basket,Vector3.ZERO,side+1)
		for j in 7:
			k.ball(basket,Vector3(sin(j)*.17,-j*.12,.11),Vector3(.12,.18,.08),LEAF,6).rotation.z = sin(j)
		_vase(bench,Vector3(side*1.08,0,-.16),side+1)
		_vase(display,Vector3(side*1.12,0,-.18),side+5)
	for i in 5:
		var tip := Vector3((i-2)*.2,.14,-.34)
		k.rod(bench,Vector3(0,.08,.49),tip,.025,LEAF)
		_bloom(bench,tip,PALETTE[i],.17)
	inn.furniture._book(k,display,k.mat(GOLD,.38,.08))

func _ingots(parent: Node3D, p: Vector3) -> void:
	for layer in 3:
		for i in 3-layer:
			var pos := p+Vector3((i-1+layer*.5)*.29,.091+layer*.184,0)
			k.box(parent,pos,Vector3(.28,.18,.61),IRON if layer==2 else STEEL,.039)

func _sword(parent: Node3D, p: Vector3, angle: float) -> void:
	var blade := k.group(parent,"Practice blade",p)
	blade.rotation.z = angle
	k.box(blade,Vector3.UP*.24,Vector3(.22,1.55,.09),STEEL,.036)
	k.box(blade,Vector3(0,.24,.05),Vector3(.036,1.32,.018),IRON)
	k.box(blade,Vector3.DOWN*.48,Vector3(.83,.13,.15),GOLD,.035)
	k.cyl(blade,Vector3.DOWN*.79,.069,.069,.58,Inn.OAK)
	k.ball(blade,Vector3.DOWN*1.07,Vector3.ONE*.13,GOLD,8)

func _arms(parent: Node3D, p: Vector3) -> void:
	for side in [-1,1]:
		_sword(parent,p+Vector3(side*.49,0,0),side*.68)
	for layer in 3:
		var radius := .75-layer*.105
		k.cyl(parent,p+Vector3.BACK*(.13+.056*layer),radius,radius,.08,[IRON,GOLD,TRIM.smith][layer],10).rotation.x = PI*.5
	k.star(parent,p+Vector3.BACK*.32,.67,GOLD,8)

func _forge(root: Node3D, rear: Node3D, bench: Node3D, display: Node3D) -> void:
	var furnace := k.group(rear,"Coal furnace",Vector3(Plan.BENCH.x,0,.19))
	k.box(furnace,Vector3(0,2,0),Vector3(3.58,4,.54),IRON)
	for side in [-1,1]:
		for j in 6:
			k.box(furnace,Vector3(side*1.55,j*.56+.28,.4),Vector3(.58,.55,.68),IRON.lightened(.08*(j%2)),.046)
		k.rod(furnace,Vector3(side*1.26,2.78,.73),Vector3(0,3.67,.73),.17,GOLD)
	for level in 2:
		k.box(furnace,Vector3(0,.44+level*2.36,.47),Vector3(3.71,.22,.73),Inn.OAK,.04)
	k.box(furnace,Vector3(0,1.53,.33),Vector3(2.55,1.93,.16),INK)
	for i in 11:
		var h := .67+.86*absf(sin(i*2.0))
		var at := Vector3((i-5)*.205,.72,.5)
		k.cyl(furnace,at+Vector3.UP*h*.5,.32,.028,h,k.mat(Color("ed3017"),0,.64),6)
		k.ball(furnace,at+Vector3.BACK*.18,Vector3(.29,h*.53,.16),k.mat(Color("ff9617"),0,.65),6)
	for i in SPARK_COUNT:
		var ember := k.ball(furnace,Vector3(0,1,.67),EMBER_SIZE,k.mat(GOLD,0,2),6)
		ember.set_meta(&"animated",true)
		sparks.append(ember)
	inn._lamp(root,Plan.BENCH+Vector3(0,1.95,-1.3),4.25,6.78,Color("ff7827"))
	_arms(rear,Vector3(0,2.46,.21))
	_arms(rear,Vector3(Plan.SAMPLE.x,2.49,.21))
	k.cyl(bench,Vector3.UP*.24,.58,.54,.48,Inn.OAK)
	k.cyl(bench,Vector3.UP*.39,.56,.56,.08,IRON)
	k.box(bench,Vector3.UP*.57,Vector3(.94,.2,.58),IRON,.04)
	k.box(bench,Vector3.UP*.78,Vector3(.56,.33,.41),IRON,.045)
	k.box(bench,Vector3.UP*1.01,Vector3(1.3,.24,.58),IRON,.04)
	k.box(bench,Vector3.UP*1.14,Vector3(1.3,.05,.58),STEEL)
	k.cyl(bench,Vector3(-.91,1,0),.2,.025,.58,IRON).rotation.z = PI*.5
	k.rod(bench,Vector3(.59,.1,.46),Vector3(1.19,.19,-.24),.055,Inn.OAK)
	k.box(bench,Vector3(1.19,.2,-.24),Vector3(.55,.36,.32),IRON,.04).rotation.y = -.69
	# One set of steel blanks beside the anvil.
	_ingots(bench,Vector3(-1.12,0,0))
	for i in 5:
		_sword(display,Vector3((i-2)*.54,1.17,0),(2-i)*.19)
	k.box(display,Vector3.UP*.29,Vector3(3,.58,.64),Inn.OAK,.04)
	k.box(display,Vector3.UP*.56,Vector3(3,.06,.67),GOLD)

func _spools(parent: Node3D, p: Vector3) -> void:
	for i in 3:
		var foot := p+Vector3((i-1)*.35,0,sin(i*4)*.19)
		var h := .38+.12*i
		k.cyl(parent,foot+Vector3.UP*h*.5,.148,.148,h,PALETTE[i*3])
		for y in [.04,h]:
			k.cyl(parent,foot+Vector3.UP*y,.17,.17,.065,GOLD)

func _drape(wall: Node3D, side: int) -> void:
	k.rod(wall,Vector3(-1.84,4,.34),Vector3(1.84,4,.34),.075,GOLD)
	for i in 11:
		var p := Vector3((i-5)*.31,4,.32)
		var drop := 1.27+1.43*(1-absf(i-5)*.2)
		var hue: Color = TRIM.tailor if side<0 else PALETTE[0]
		k.cyl(wall,p+Vector3.DOWN*drop*.5,.187,.172,drop,hue.lightened(.08*(i%2)),8)
		k.cyl(wall,p+Vector3.DOWN*drop,.192,.192,.08,GOLD,8)
	k.star(wall,Vector3(0,2.91,.54),.91,GOLD,8)

func _bolts(wall: Node3D, x: float) -> void:
	var shelf := k.group(wall,"Dyed bolts",Vector3(x,1.34,.27))
	for j in 3:
		k.box(shelf,Vector3.UP*j,Vector3(3.62,.11,.49),Inn.OAK,.023)
		for i in 8:
			var foot := Vector3((i-3.5)*.43,j+.06,0)
			k.cyl(shelf,foot+Vector3.UP*.46,.206,.206,.92,PALETTE[(i+j*3)%8])
			k.cyl(shelf,foot+Vector3.UP*.31,.21,.21,.075,PAPER)

func _tailor(rear: Node3D, bench: Node3D, display: Node3D) -> void:
	inn._window(rear,0)
	for side in [-1,1]:
		_bolts(rear,side*5.44)
		k.box(bench,Vector3(side*1.16,1.12,-.12),Vector3(.19,2.24,.23),Inn.OAK,.03)
		k.ball(bench,Vector3(side*1.16,2.31,-.12),Vector3.ONE*.15,GOLD)
		_dress(display,Vector3(side*.76,0,0),PALETTE[3+side*3])
	for h in [.24,2.11]:
		k.cyl(bench,Vector3(0,h,-.12),.13,.13,2.85,Inn.OAK).rotation.z = PI*.5
	for i in 40:
		var x := (i-19.5)*.05
		var thread: Color = PALETTE[floori(i/5.0)]
		k.box(bench,Vector3(x,1.18,-.1),Vector3(.025,1.83,.04),PAPER)
		k.box(bench,Vector3(x,.64,-.045),Vector3(.051,.8,.09),thread)
	for y in [.34,.44,.91]:
		k.box(bench,Vector3(0,y,.014),Vector3(2,.044,.041),GOLD)
	shuttle = k.ball(bench,Vector3(0,1.06,.08),Vector3(.36,.072,.09),GOLD,8)
	shuttle.set_meta(&"animated",true)
	_spools(bench,Vector3(.81,0,.41))

func _dress(parent: Node3D, p: Vector3, colour: Color) -> void:
	k.cyl(parent,p+Vector3.UP*.07,.34,.26,.14,Inn.OAK)
	k.cyl(parent,p+Vector3.UP*1.09,.051,.051,2.15,GOLD)
	k.ball(parent,p+Vector3.UP*2.13,Vector3.ONE*.13,GOLD)
	k.cyl(parent,p+Vector3.UP*.94,.66,.23,1.05,colour,16)
	k.cyl(parent,p+Vector3.UP*.45,.67,.63,.11,GOLD,16)
	k.cyl(parent,p+Vector3.UP*1.71,.21,.43,.52,colour)
	k.cyl(parent,p+Vector3.UP*1.49,.27,.27,.12,GOLD)
	for side in [-1,1]:
		k.ball(parent,p+Vector3(side*.41,1.84,0),Vector3(.19,.23,.24),colour.lightened(.18),8)
	k.star(parent,p+Vector3(0,1.78,.36),.31,GOLD)

func _paints(parent: Node3D, p: Vector3) -> void:
	k.cyl(parent,p+Vector3.UP*.04,.44,.44,.08,Inn.EDGE,16)
	for i in 8:
		var a := TAU*i/8
		k.ball(parent,p+Vector3(sin(a)*.31,.092,cos(a)*.31),Vector3(.097,.042,.088),PALETTE[i],7)
	k.rod(parent,p+Vector3(-.45,.1,-.14),p+Vector3(.39,.14,.18),.027,Inn.OAK)

func _landscape(parent: Node3D, p: Vector3, side: int, factor: float) -> void:
	var art := k.group(parent,"Evening on the water",p)
	art.scale = Vector3.ONE*factor
	k.box(art,Vector3.ZERO,Vector3(2.26,1.67,.12),GOLD,.04)
	k.box(art,Vector3.BACK*.06,Vector3(2.14,1.56,.08),INK)
	k.box(art,Vector3.BACK*.1,Vector3(2.04,1.46,.04),Color("ee8876") if side<0 else Color("3770a2"))
	k.cyl(art,Vector3(side*.49,.32,.14),.26,.26,.023,GOLD if side<0 else PAPER,20).rotation.x = PI*.5
	for i in 3:
		var mt := Vector3((i-1)*.55,-.13+.1*sin(i),.17+i*.02)
		k.box(art,mt,Vector3(.61,.61,.023),[Color("53568b"),Color("334075"),INK][i]).rotation.z = PI*.25
	k.box(art,Vector3(0,-.45,.24),Vector3(2.04,.56,.025),Color("239295"))
	for i in 6:
		k.box(art,Vector3(side*.49+sin(i)*.11,-.24-.074*i,.26),Vector3(.31+.16*cos(i),.025,.02),GOLD if side<0 else PAPER)
	for i in 4:
		k.star(art,Vector3(-side*(.15+i*.21),.41+.12*sin(i*3.8),.16),.092,PAPER)

func _still_life(bench: Node3D) -> void:
	var paper := k.group(bench,"Pressed flowers",Vector3(0,1.37,.08))
	k.box(paper,Vector3.ZERO,Vector3(1.76,1.61,.08),TRIM.studio)
	k.box(paper,Vector3.BACK*.05,Vector3(1.66,1.51,.045),PAPER)
	for i in range(-1,2):
		var tip := Vector3(i*.48,.48-absf(i)*.29,.11)
		k.rod(paper,Vector3(0,-.6,.1),tip,.024,LEAF)
		k.ball(paper,Vector3(i*.27,-.24,.12),Vector3(.084,.22,.022),LEAF,8).rotation.z = -i*.83
		_bloom(paper,tip,PALETTE[posmod(i*2,8)],.235)

func _studio(rear: Node3D, bench: Node3D, display: Node3D) -> void:
	inn._window(rear,0)
	for side in [-1,1]:
		_landscape(rear,Vector3(side*5.65,2.51,.21),side,1.86)
		k.rod(bench,Vector3(.88*side,0,.12),Vector3(0,2.44,-.25),.07,Inn.OAK)
		k.cyl(display,Vector3(side*1.28,.24,-.08),.17,.19,.48,TRIM.studio)
		for i in 5:
			var tip := Vector3(side*1.28+.11*(i-2),1+.13*sin(i),-.08)
			k.rod(display,Vector3(side*1.28,.18,-.08),tip,.024,Inn.OAK)
			k.ball(display,tip,Vector3(.067,.145,.067),PALETTE[i],7)
	_still_life(bench)
	k.box(bench,Vector3(0,.5,.14),Vector3(2.43,.09,.28),Inn.OAK)
	_paints(bench,Vector3(1.17,0,.31))
	for i in 2:
		game.guild._mark(display,Plan.SIGNS.values()[i],Vector3(0,.46+.65*i,0),2.01)
	for x in [-.84,.84]:
		k.box(display,Vector3(x,.67,-.1),Vector3(.08,1.34,.1),Inn.OAK)
	_paints(display,Vector3(0,0,.41))
