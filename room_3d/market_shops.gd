extends RefCounted
## Shared shop entrances, interaction prompts and camera dispatch.
var branches := preload("res://room_3d/branch_rooms.gd").new()
var museum := preload("res://room_3d/observatory.gd").new()
var ward := preload("res://room_3d/hospital.gd").new()
const Windows := preload("res://room_3d/shop_windows.gd")
var artisan := preload("res://room_3d/artisan_shops.gd").new()
var bread_label: Label3D
const Plan := preload("res://room_3d/shop_catalog.gd")
const Inn := preload("res://room_3d/lodge_set.gd")
const Resident := preload("res://room_3d/resident.gd")
const Kit := preload("res://room_3d/kit.gd")
const ROSE := Color("a03240")
const OAT := Color("f5c889")
const CRUST := Color("d07430")
const JADE := Color("166966")
const NIGHT := Color("253058")
const PAGE := Color("ffebbe")
const FOIL := Color("ffc66a")
const SPINES := [JADE,ROSE,Color("685291"),Color("4396aa"),Color("ac632a")]
const REACH := 2.2
const TABLE_X := 4.75
const TABLE_Z := 1.46
const CHAIR_GAP := 1.66
const TURN := 7.0
const OVEN_VIEW := Vector3(4.5,3.8,6.3)
const OVEN_AIM := Vector3(.2,.52,1.20)
const PROMPTS := {"mara":"Talk to Mara","wren":"Join Wren for a chat","nia":"Talk to Nia","scribe":"Talk to Orin","oven":"Ask for an apple biscuit","recipe":"Open the cookbook","press":"Order a journal","orrery":"Study the stars"}
var tearoom := preload("res://room_3d/tearoom.gd").new()
var game
var inn: Inn
var k: Kit
var roots := {}
var staff := {}
var chairs := {}
var globes: Array[Node3D] = []
var fruit_tray: Node3D
var steam: Array[Node3D] = []
var clock := 0.0
var parcel:Node3D

func build(room) -> void:
	game = room
	k = room.kit
	inn = room.lodge.house
	for id in Plan.NAMES:
		var root := k.group(game,Plan.NAMES[id],Plan.origin(id))
		roots[id] = root
		chairs[id] = []
		if id in Plan.Branch.IDS:
			branches.build(self,root,id)
		elif id in Plan.Row.IDS:
			game.housing.view.build(game,root,id)
		elif id==Plan.Stores.ID:
			game.retail.view.build(game,root)
		elif id=="museum":
			museum.build(self,root)
		elif id=="hospital":
			ward.build(self,root)
		elif id in Plan.ROW:
			artisan.build(self,root,id)
		elif id=="tea":
			tearoom.build(self,root)
		else:
			_build_room(root,id)
		root.hide()
		Windows.wire(id,root)

func _build_room(root: Node3D, id: String) -> void:
	var cafe := id=="loaf"
	var trim := ROSE if cafe else JADE
	var wall_colour := OAT if cafe else NIGHT
	var half := Plan.SIZE*.5
	inn._floor(root,Plan.SIZE)
	inn._rug(root,Vector3.BACK*1.33,Vector2(3.18,10.83),trim)
	var rear := inn._wall(root,-Plan.EXIT,0,Plan.SIZE.x,wall_colour)
	var front := inn._wall(root,Plan.EXIT,PI,Plan.SIZE.x,trim,true)
	var arch := Inn.Architecture.new()
	arch.k = k
	arch._door(front)
	game.town.entries.room_door(id,inn,front,arch)
	game.guild._mark(front,"LANTERN MARKET",Vector3(0,3.53,.24),3.17)
	for side in [-1,1]:
		var wall := inn._wall(root,Vector3.RIGHT*side*half.x,-side*PI*.5,Plan.SIZE.y,trim)
		for x in [-4.37,4.37]:
			inn._window(wall,x)
		inn._window(front,side*5.32)
		_shelf(wall,0,cafe,3.96)
		inn.architecture._lantern(wall,2.58,3.15)
		inn.architecture._lantern(wall,-2.58,3.15)
		inn.architecture._lantern(rear,side*3.85,3.07)
		inn._lamp(root,Vector3(side*4.5,3.7,1.32),1.97,7.5)
		inn._lamp(root,Vector3(side*4,3.42,-4.06),2.22,7.1,Inn.MORNING if cafe else Color("c7dbff"))
		k.batch(wall)
		_table(root,id,side)
		var plant := k.group(root,"Fern",Vector3(side*7.95,0,6.55))
		inn.fixtures.plant(k,plant)
		inn._block(plant,Vector3(.75,1.5,.75))
		k.batch(plant)
		if cafe and side<0:
			_passage(rear,Plan.POINTS.loaf.mara.x)
		else:
			_shelf(rear,side*2.2,cafe,2.15)
	game.guild._mark(rear,Plan.NAMES[id].to_upper(),Vector3(0,3.9,.22),3.27)
	if cafe:
		inn._window(rear,Plan.DISPLAY.x)
		_bakery(root,rear)
	else:
		_library(root,rear)
	k.batch(front)
	k.batch(rear)
	_counter(root,id)
	inn._lamp(root,Vector3(0,3.14,4.68),1.73,7.55)
	inn._lamp(root,Vector3(0,3.0,-3.08),1.47,5.4)

# A short staff passage behind the second counter. The outdoor set is
# separate, but both sides of the walk meet at a visible threshold.
func _passage(wall: Node3D, x: float) -> void:
	var at := Vector3(x,1.44,.104)
	k.box(wall,at,Vector3(1.83,2.88,.14),Inn.WALNUT)
	k.box(wall,at+Vector3.BACK*.102,Vector3(1.58,2.78,.08),Color("311c28"))
	k.box(wall,at+Vector3(0,1.41,.16),Vector3(2.12,.21,.32),Inn.OAK)
	for dir in [-1,1]:
		k.box(wall,at+Vector3(.746*dir,0,.146),Vector3(.149,2.84,.23),Inn.OAK)
		var hang := k.cyl(wall,at+Vector3(.702*dir,.36,.267),.21,.085,1.87,ROSE,9)
		hang.rotation.z = dir*.15
		k.cyl(wall,at+Vector3(.831*dir,-.88,.267),.098,.193,1.01,ROSE,9)
		k.cyl(wall,at+Vector3(.834*dir,-.48,.267),.154,.154,.108,FOIL,10)
	for panel in 6:
		k.ball(wall,at+Vector3(.296*panel-.74,1.29,.31),Vector3(.196,.273,.114),ROSE,8)

func _shelf(wall: Node3D, x: float, cafe: bool, width: float) -> void:
	var rack := k.group(wall,"Cooling rack" if cafe else "Stacks",Vector3(x,0,.36))
	inn._block(rack,Vector3(width,3.62,.67))
	k.box(rack,Vector3(0,1.88,-.26),Vector3(width,3.46,.1),Inn.WALNUT)
	for edge in [-1,1]:
		k.box(rack,Vector3(edge*width*.5,1.86,0),Vector3(.1,3.63,.66),Inn.OAK,.02)
	for row in 6:
		var y := .31+row*.65
		k.box(rack,Vector3.UP*y,Vector3(width+.18,.105,.75),Inn.OAK,.023)
		k.box(rack,Vector3(0,y,.379),Vector3(width+.18,.025,.012),FOIL)
		if row==5:
			break
		var count := floori((width-.17)/(.61 if cafe else .23))
		for i in count:
			var p := Vector3((i-(count-1)*.5)*(width-.15)/count,y+.055,0)
			if cafe:
				if row==1 or (row==3 and i%2==0):
					_jar(rack,p,ROSE if i%2 else CRUST)
				else:
					_bread(rack,p,1.0 if row%2 else .87)
			else:
				var h := .36+.048*posmod(i*7+row*3,4)
				var hue: Color = SPINES[posmod(3*i+row+int(x),SPINES.size())]
				k.box(rack,p+Vector3.UP*h*.5,Vector3(.204,h,.46),hue,.012)
				for band in [.072,h-.085]:
					k.box(rack,p+Vector3(0,band,.234),Vector3(.188,.026,.01),FOIL)
	k.batch_town(rack)

func _bread(parent: Node3D, p: Vector3, s: float) -> void:
	k.ball(parent,p+Vector3.UP*.15*s,Vector3(.29,.17,.206)*s,CRUST,10)
	for i in [-1,0,1]:
		k.ball(parent,p+Vector3(i*.112,.295-abs(i)*.015,0)*s,Vector3(.031,.024,.136)*s,PAGE,8).rotation.y = -.28

func _jar(parent: Node3D, p: Vector3, colour: Color) -> void:
	k.cyl(parent,p+Vector3.UP*.2,.166,.18,.38,colour,10)
	k.cyl(parent,p+Vector3.UP*.4,.208,.15,.095,PAGE,10)
	k.cyl(parent,p+Vector3.UP*.47,.16,.165,.052,FOIL,10)
	k.star(parent,p+Vector3(0,.21,.184),.083,FOIL,6)

func _table(root: Node3D, id: String, side: int) -> void:
	var centre := Vector3(TABLE_X*side,0,TABLE_Z)
	if id=="loaf":
		for row in [-1,1]:
			_cafe_table(root,centre+Vector3(row*side*.31,0,row*1.94))
		return
	inn._rug(root,centre,Vector2(5.38,5.22),NIGHT)
	var top := inn._table(root,centre,Vector3(1.81,.92,3.63))
	k.box(top,Vector3.UP*.008,Vector3(.46,.016,3.64),JADE)
	inn.furniture._candle(k,top,Vector3.ZERO,.63,k.mat(FOIL,.36))
	for end in [-1,1]:
		for across in [-1,1]:
			var folio := k.group(top,"Folio",Vector3(across*.54,.026,end*.93))
			folio.rotation.y = across*PI*.5
			inn.furniture._book(k,folio,k.mat(FOIL,.4))
			inn.furniture._quill(k,k.group(folio,"Pen",Vector3(.49,0,-.05)),k.mat(FOIL,.4))
			_chair(root,id,centre+Vector3(across*CHAIR_GAP,0,end*.93),across)
	k.batch(top)

func _chair(root: Node3D, id: String, at: Vector3, across: int) -> void:
	var seat := k.group(root,"Chair",at)
	seat.rotation.y = -across*PI*.5
	inn.furniture.chair(k,seat,false)
	inn._block(seat,Inn.Furniture.READING_SIZE)
	k.batch(seat)
	inn._shade(seat,Vector2(1.47,1.36))
	seat.set_meta(&"lodge_chair",true)
	if id=="loaf":
		seat.set_meta(&"meal_table","loaf")
	elif id=="tea":
		seat.set_meta(&"meal_table","tea")
	chairs[id].append(seat)
	game.chairs.append(seat)

func _cafe_table(root: Node3D, centre: Vector3) -> void:
	var table := k.group(root,"Tea for two",centre)
	var top := k.group(table,"Linen",Vector3.UP*.92)
	inn._block(table,Vector3(1.72,.92,1.72))
	inn._shade(table,Vector2(2.17,2.17))
	k.cyl(table,Vector3.UP*.11,.61,.43,.22,Inn.WALNUT,16)
	k.cyl(table,Vector3.UP*.52,.19,.14,.78,Inn.OAK)
	k.cyl(top,Vector3.DOWN*.13,1.0,1.04,.2,ROSE,24)
	k.cyl(top,Vector3.DOWN*.05,1.052,1.05,.055,FOIL,24)
	k.cyl(top,Vector3.DOWN*.019,1.05,1.04,.04,PAGE,24)
	k.cyl(top,Vector3.UP*.014,.38,.38,.015,ROSE,16)
	_jar(top,Vector3.UP*.02,JADE)
	for i in 5:
		var tip := Vector3(cos(i*2.51)*.23,.68+sin(i*2.14)*.11,sin(i*2.51)*.23)
		k.rod(top,Vector3.UP*.44,tip,.014,Inn.MOSS)
		k.ball(top,tip,Vector3.ONE*.108,ROSE if i%2 else FOIL,8)
	for side in [-1,1]:
		_chair(root,"loaf",centre+Vector3.RIGHT*side*CHAIR_GAP,side)
	k.batch(table)

func _counter(root: Node3D, id: String) -> void:
	var cafe := id=="loaf"
	var desk := inn._table(root,Plan.DESK,Vector3(5.92,1.02,1.25))
	k.box(desk,Vector3.DOWN*.5,Vector3(5.72,.88,1.12),Inn.WALNUT,.04)
	for column in range(-2,3):
		var at := Vector3(column*1.11,-.52,.57)
		k.box(desk,at,Vector3(1.03,.71,.055),ROSE if cafe else JADE,.024)
		k.star(desk,at+Vector3.BACK*.046,.24,FOIL,6 if cafe else 8)
	if cafe:
		for i in range(-4,5):
			if abs(i)>=3:
				_bread(desk,Vector3(i*.62,0,.12),.88)
			elif abs(i)==2:
				_jar(desk,Vector3(i*.62,0,.12),ROSE)
			elif i:
				k.cyl(desk,Vector3(i*.65,.086,.12),.24,.28,.164,CRUST)
				k.cyl(desk,Vector3(i*.65,.18,.12),.245,.232,.039,PAGE)
				k.ball(desk,Vector3(i*.65,.24,.12),Vector3.ONE*.082,ROSE,8)
		game.guild._mark(desk,"HONEY LOAF",Vector3(0,3.46,.38),2.78)
		for i in range(-6,7):
			var cloth := ROSE if i%2 else PAGE
			k.box(desk,Vector3(i*.53,3.39,-.58),Vector3(.53,.083,2.33),cloth).rotation.x = .3
			k.ball(desk,Vector3(i*.53,3.035,.52),Vector3(.266,.22,.097),cloth,10)
		for side in [-1,1]:
			k.cyl(desk,Vector3(side*2.87,1.73,-.37),.058,.058,3.46,Inn.WALNUT)
	else:
		inn._ledger(desk)
		for side in [-1,1]:
			for i in 5:
				k.box(desk,Vector3(side*2.21,.06+i*.13,.08),Vector3(.83,.126,.57),SPINES[i],.021).rotation.y = side*sin(i)*.22
	game.guild._mark(desk,"NIA" if cafe else "ORIN",Vector3(0,-.48,.61),1.05)
	k.batch(desk)
	if not cafe:
		parcel = k.group(desk,"Toma’s tin",Vector3(-1.283,.015,.05))
		parcel.rotation.y = -.18
		parcel.scale = Vector3.ONE*.86
		parcel.set_meta(&"animated",true)
		game.town.Posts.vessel(k,parcel)
	var actor := Resident.new()
	staff[id] = actor
	root.add_child(actor)
	actor.position = Plan.DESK+Vector3(0,.23,-1.22)
	var role := Resident.Role.FLORIST if cafe else Resident.Role.COURIER
	actor.build(k,"nia" if cafe else "orin",Resident.ROUTE_ROLES.find(role))
	var step := k.group(root,"Step",actor.position-Vector3.UP*.23)
	k.box(step,Vector3.UP*.115,Vector3(1.54,.23,1.16),Inn.OAK)
	inn._block(step,Vector3(1.54,1.94,1.16))

func _bakery(root: Node3D, rear: Node3D) -> void:
	bread_label = game.town._text(rear,"",Vector3(0,3.13,.22),.0047,false)
	var oven := k.group(root,"Beehive oven",Plan.WORK)
	inn._block(oven,Vector3(3.15,3.08,1.61))
	k.box(oven,Vector3.UP*.46,Vector3(3.12,.92,1.53),Inn.WALNUT,.085)
	k.box(oven,Vector3.UP*.91,Vector3(3.37,.17,1.82),OAT,.04)
	k.box(oven,Vector3(0,2.62,-.47),Vector3(1.38,3.92,.81),ROSE,.06)
	k.ball(oven,Vector3.UP*1.33,Vector3(1.58,1.63,.89),Color("b44c30"),22)
	k.cyl(oven,Vector3(0,1.54,.86),.77,.77,.09,Inn.WALNUT,24).rotation.x = PI*.5
	for i in 13:
		var angle := i*PI/12
		var at := Vector3(.941*cos(angle),1.5+.941*sin(angle),.86)
		k.box(oven,at,Vector3(.38,.224,.29),OAT if i%2 else CRUST,.025).rotation.z = angle
	for side in [-1,1]:
		k.box(oven,Vector3(side*.94,1.22,.86),Vector3(.38,.48,.29),OAT,.03)
	var glow := k.mat(Color("ff8117"),0,1.7)
	for i in range(-3,4):
		var h := .19+.15*absf(sin(i*4.2+.5))
		k.ball(oven,Vector3(i*.19,1.27,.957),Vector3(.14,h,.074),glow,9)
	k.box(oven,Vector3(0,1.02,.86),Vector3(2.41,.15,.65),Inn.WALNUT,.04)
	game.guild._mark(oven,"ORDERS",Vector3(0,.61,.823),1.25)
	k.batch(oven)
	inn._lamp(root,Plan.WORK+Vector3(0,1.51,1.49),3.4,5.52,Color("ff8025"))
	for i in 4:
		var puff := k.group(root,"Warm air",Plan.WORK+Vector3((i-1.5)*.24,1.52,1.11))
		k.ball(puff,Vector3.ZERO,Vector3(.078,.127,.069),OAT,8)
		steam.append(puff)
	var book := inn._table(root,Plan.DISPLAY,Vector3(3.27,.99,1.43))
	inn._ledger(book)
	game.guild._mark(book,"RECIPES",Vector3(0,-.27,.72),1.99)
	fruit_tray = k.group(book,"Fresh tarts",Vector3(1.14,0,.15))
	k.cyl(fruit_tray,Vector3.UP*.048,.38,.38,.071,PAGE,18)
	k.cyl(fruit_tray,Vector3.UP*.14,.29,.36,.14,CRUST,16)
	for i in 9:
		var a := i*TAU/9
		k.ball(fruit_tray,Vector3(.21*cos(a),.215,.21*sin(a)),Vector3(.083,.05,.083),ROSE,8)
	for i in range(-1,2):
		_jar(book,Vector3(-1.26,0,i*.41),CRUST)
	# A guild order changes the display in the window and here on the worktop.
	fruit_tray.visible = false
	for i in range(-3,4):
		k.star(rear,Vector3(i*.29,2.34+.08*cos(i*2.1),.19),.11,Inn.WALNUT,6)

func _library(root: Node3D, rear: Node3D) -> void:
	game.guild._medallion(rear,Vector3(0,2.71,.25),.87)
	for side in [-1,1]:
		game.guild._banner(rear,side*7.95)
		for i in 12:
			k.star(rear,Vector3(side*(4.43+fmod(i*1.81,3.1)),1.46+fmod(i*.74,2.53),.21),.05+.05*(i%3),FOIL)
	var press := inn._table(root,Plan.WORK,Vector3(2.84,.95,1.54))
	for side in [-1,1]:
		k.box(press,Vector3(side*.89,1,0),Vector3(.22,2.0,.42),Inn.OAK,.033)
		k.cyl(press,Vector3(side*.89,2.04,0),.178,.14,.2,FOIL)
		k.ball(press,Vector3(side*.89,2.24,0),Vector3.ONE*.148,FOIL)
	k.box(press,Vector3.UP*1.78,Vector3(2.34,.32,.62),Inn.WALNUT,.05)
	k.box(press,Vector3.UP*.81,Vector3(1.55,.19,.99),Inn.OAK,.025)
	k.cyl(press,Vector3.UP*1.72,.091,.091,1.83,Inn.WALNUT)
	for i in 12:
		k.cyl(press,Vector3.UP*(.98+i*.13),.122,.122,.047,FOIL)
	k.rod(press,Vector3(-.65,2.59,0),Vector3(.65,2.59,0),.066,FOIL)
	for i in 3:
		k.box(press,Vector3.UP*(.104+i*.21),Vector3(1.16,.2,.78),SPINES[i],.023)
		k.box(press,Vector3(0,.104+i*.21,.39),Vector3(1.08,.116,.023),PAGE)
	game.guild._mark(press,"BINDING",Vector3(0,-.21,.79),1.83)
	k.batch(press)
	var model := inn._table(root,Plan.DISPLAY,Vector3(3.28,.92,2.11))
	game.guild._mark(model,"ORRERY",Vector3(0,-.25,1.06),1.79)
	k.cyl(model,Vector3.UP*.14,.83,.67,.28,Inn.WALNUT,16)
	k.cyl(model,Vector3.UP*.32,.73,.72,.096,FOIL,16)
	k.cyl(model,Vector3.UP*.9,.11,.11,1.31,FOIL)
	var centre := Vector3.UP*1.54
	k.ball(model,centre,Vector3.ONE*.38,k.mat(FOIL,.35,1.31),20)
	inn._lamp(root,Plan.DISPLAY+Vector3.UP*2.59,2.55,5.22,Color("ffbb6f"))
	for i in 3:
		var orbit := k.group(model,"Ecliptic",centre)
		orbit.rotation.z = [-.51,.37,.84][i]
		var ring := k.group(orbit,"Orbit")
		var radius := .77+i*.35
		const SEGMENTS := 36
		for j in SEGMENTS:
			var start := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/SEGMENTS)
			var finish := Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+1)/SEGMENTS)
			k.rod(ring,start*radius,finish*radius,.019,FOIL,6)
		k.ball(ring,Vector3.RIGHT*radius,Vector3.ONE*(.14+i*.045),[ROSE,JADE,Color("709eff")][i])
		k.batch(ring)
		ring.rotation.y = i*TAU/3
		globes.append(ring)

func target(body) -> String:
	var id: String = body.shop_id
	if id in Plan.Branch.IDS:
		return branches.target(body)
	var p: Vector3 = body.actor.position-Plan.ORIGINS[id]
	var closest := REACH
	var focus := ""
	for key in Plan.POINTS[id]:
		if key=="kit" and not game.town.homes.in_studio():
			continue
		if id=="loaf" and not game.town.bakery.available(key):
			continue
		var distance := p.distance_to(Plan.POINTS[id][key])
		if key=="wren" and distance>game.town.bakery.CHAT_RANGE:
			continue
		if distance<closest:
			closest = distance
			focus = key
	# Beside the mat, the door and a placed seat can both be in
	# reach. Leave the centre of the aisle for the latch in every layout.
	if focus=="street" and id in Plan.Row.IDS and absf(p.x)>Plan.Row.STEP*.5:
		var chair: Node3D = body.nearest_chair()
		if chair:
			var from_seat := chair.to_local(body.actor.position)
			if from_seat.length()<closest:
				return "seat"
			# An arm can land nearer to the latch than the chair's centre.
			for step: Vector3 in chair.get_meta(&"cottage_exits",[]):
				if from_seat.distance_to(step)<Plan.Row.STEP*.5:
					return "seat"
	if focus:
		return focus
	return "seat" if body.nearest_chair() else ""

func prompt(body) -> String:
	var key := target(body)
	if key=="kit":
		return "Talk to Kit"
	if key=="street":
		return "Leave "+Plan.NAMES[body.shop_id]
	if body.shop_id in Plan.Branch.IDS:
		return branches.prompt(body,key)
	if body.shop_id in Plan.Row.IDS:
		return game.housing.prompt(body)
	if body.shop_id==Plan.Stores.ID:
		return game.retail.prompt(key)
	if body.shop_id=="museum":
		return museum.PROMPT.get(key,"")
	if body.shop_id=="hospital":
		return ward.PROMPT.get(key,"")
	if body.shop_id in Plan.ROW:
		return artisan.prompt(body.shop_id,key)
	if body.shop_id=="tea":
		return tearoom.prompt(key)
	if key in Plan.VENDORS:
		return PROMPTS[key]+"   ·   I / Y Shop"
	return PROMPTS.get(key,"")

func guide(body) -> Array:
	var id: String = body.shop_id
	var story = game.story
	if id in Plan.Branch.IDS:
		return branches.guide(body)
	if id in Plan.Row.IDS:
		return game.housing.guide()
	if id==Plan.Stores.ID:
		return game.retail.guide()
	if id=="museum":
		return museum.guide(story)
	if id=="hospital":
		return ward.guide(story)
	if id=="loaf" and story.evening.pinned==story.Evening.TRAY:
		if story.evening.ready_to_serve(story.bag):
			return [Plan.NAMES.loaf,"Return to the lodge",Plan.ORIGINS.loaf+Plan.EXIT]
		if story.evening.needs_apple(story.bag):
			return [Plan.NAMES.loaf,"Go outside for an apple",Plan.ORIGINS.loaf+Plan.EXIT]
		return [Plan.NAMES.loaf,"Give Nia an apple at the oven",Plan.ORIGINS.loaf+Plan.WORK]
	if id=="loaf" and game.town.bakery.inside and story.target()=="mara":
		return [Plan.NAMES.loaf,"Mara’s on the left",Plan.ORIGINS.loaf+Plan.POINTS.loaf.mara]
	if id in Plan.ROW:
		return [Plan.NAMES[id],"Meet "+Plan.MASTERS[id].capitalize()+" at the counter",Plan.ORIGINS[id]+Plan.DESK]
	if id=="tea":
		if game.town.supper.table>=0:
			return [Plan.NAMES.tea,"Join Lyra and Zella",Plan.ORIGINS.tea+game.town.supper.center()]
		return [Plan.NAMES.tea,"Take a seat for tea" if game.town.juno_inside else "Taste the house blend",Plan.ORIGINS.tea+Plan.POINTS.tea.service]
	return [Plan.NAMES[id],"Take a seat or talk to Nia" if id=="loaf" else "Browse books or talk to Orin",Plan.ORIGINS[id]+Plan.DESK]

func show_page(who: String) -> void:
	if game.shop_id=="museum":
		museum.show_page(who,game)
		return
	if game.shop_id=="hospital":
		ward.show_page(who,game)
		return
	if game.shop_id in Plan.ROW:
		artisan.show_page(who)
		return
	if game.shop_id=="tea":
		tearoom.show_page(who)
		return
	if who=="wren":
		game.hud.show_page("board",game.story._page("I put the clock above the oven five minutes fast. It’s the only way I ever get a hot bun. Sit with me?"))
		game.hud.nameplate.text = "Wren"
		game.hud.role.text = "Mechanic   ·   Tea break"
		return
	var page: Dictionary = game.story.page(who)
	match who:
		"recipe":
			page.line = "Mum’s honey rolls    ·    Leave the dough by the window until it doubles. Save the smallest roll for the person who gets up first."
			if fruit_tray.visible:
				page.line += "\nA new entry in Mara’s hand reads ‘Five apples from the guild. First tart goes to the grower.’"
		"orrery":
			page.line = "Lyra’s notes    ·    The blue world is ours. The little red one goes round three times while we’re still choosing a name for it."
			page.line += "\n"+("Clouds tonight. Come back when the sky clears." if game.town.raining else "Look for Lyra on night watch after five.")
		"scribe":
			if not game.story.carrying_roll and game.story.order.tin.destination()!=game.story.Order.Tin.QUILL:
				page.line = "Copies, permits or a new notebook? Leave a sprig of lavender and a shell at my press. I’ll bind you a journal."
			page.line += "\n"+("Toma’s just outside." if game.town.schedule.at(game.town.schedule.Stop.DESK) else game.town.schedule.directions())
	game.hud.show_page("board",page)
	game.hud.nameplate.text = Plan.LABELS[who]
	game.hud.role.text = Plan.NAMES[game.shop_id]
	game.hud.shop.visible = who in Plan.VENDORS

func update_view(delta: float) -> void:
	var id: String = game.shop_id
	if id in Plan.Branch.IDS:
		branches.update_view(id,delta)
		return
	if id in Plan.Row.IDS:
		game.housing.view.stove.set_hour(game.world_time.hour())
		return
	if id==Plan.Stores.ID:
		return
	if id=="museum":
		museum.update_view(self,delta)
		return
	if id=="hospital":
		ward.update_view(self,delta)
		return
	if id in Plan.ROW:
		if id=="studio":
			game.town.homes.present(delta)
		artisan.update_view(delta)
		return
	if id=="loaf":
		game.town.bakery.present(delta,game.town.chatting)
		bread_label.text = Plan.SIGNS.get(game.story.bread_sign,"")
	if id=="tea":
		tearoom.update_view(delta)
		game.town.supper.present(delta)
		return
	var actor: Resident = staff[id]
	var who: String = game.town.chatting
	var toward: Vector3 = game.actor.position-actor.global_position
	actor.rotation.y = lerp_angle(actor.rotation.y,atan2(toward.x,toward.z),1.0-exp(-TURN*delta))
	actor.pose(delta,0,who in ["scribe","nia"])
	fruit_tray.visible = game.story.order.sheet>game.story.Order.FIRST
	if not Settings.reduced_motion:
		clock += delta
		if id=="quill":
			for i in globes.size():
				globes[i].rotation.y += delta*.49/(i+1)
		else:
			for i in steam.size():
				var phase := fmod(clock*.57+float(i)/steam.size(),1.0)
				steam[i].position.y = 1.57+phase*.97
				steam[i].scale = Vector3.ONE*maxf(.01,sin(phase*PI))
	if who not in Plan.LABELS:
		return
	var lens = game.orbit.lens
	var p: Vector3 = Plan.ORIGINS[id]+Plan.POINTS[id][who]
	var offset := Vector3(2.32,2.74,3.57)
	if who=="orrery" or who=="press":
		offset = Vector3(2.57,3.56,4.93)
	var aim := Vector3.UP*(1.87 if who in ["orrery","press"] else 1.16)
	if who=="wren":
		offset = Vector3(-4.08,2.98,1.64 if game.actor.position.z<p.z else -1.64)
	elif who=="mara":
		offset = Vector3(-2.56,2.54,3.34)
	elif who=="oven":
		# Look diagonally from the shop floor. Leave the bottom third for replies.
		offset = OVEN_VIEW
		aim = OVEN_AIM
	elif game.actor.position.x>p.x:
		offset.x = -offset.x
	lens.position = p+offset
	lens.look_at(p+aim)
	for wall in inn.walls:
		wall.visible = wall.to_local(lens.position).z>game.orbit.CUT_DISTANCE
	game.orbit._clear_view()
