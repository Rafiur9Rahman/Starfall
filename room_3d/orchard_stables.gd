extends RefCounted
## The four livery bays face the old west road. Rider and horse borrow
## one player's body while travelling, so there is only one movement owner.
const Layout := preload("res://room_3d/town_layout.gd")
const Horse := preload("res://room_3d/trail_horse.gd")
const YARD := Vector3(-138,0,-18)
const BARN := Vector3(13.4,4.2,4.56)
const BAY := 3.28
const LINE := 3.76
const PIN := Vector2(YARD.x,-25.4)
const VIEW := 42.0
const POSE := 28.0
const RAIL := Color("603338")
const HONEY := Color("ce7140")
const PLANK := Color("974937")
const CLAY := Color("a43d36")
const RED := Color("d45435")
const OAT := Color("ffcc68")
const TEAL := Color("13615f")
const STONE := Color("856063")
const HOOF := Color("582438")
const GOLD := Color("ffc15a")
const STALLS := 4
var town
var borrowers := [null,null,null,null]
var posts: Array[StaticBody3D] = []
var horses: Array[Horse] = []
var game

static func tie(index: int) -> Vector3:
	return YARD+Vector3((1.5-index)*BAY,0,-LINE)

func build(room) -> void:
	game = room
	town = room.town
	var root: StaticBody3D = town._block(town,BARN)
	root.position = YARD
	town._footprint(root,BARN)
	var bounds := Rect2(Vector2(YARD.x-7.45,YARD.z-5.19),Vector2(14.9,8.4))
	town.reserve_plot(bounds)
	town.meadow.clearings.append(bounds)
	town.stream.detail(Vector2(YARD.x,YARD.z),"Orchard Stables",_exterior)
	for i in STALLS:
		var post: StaticBody3D = town._block(town,Vector3(.66,1.22,1.43))
		post.position = tie(i)
		post.set_meta(&"mobile",true)
		post.rotation.y = PI
		posts.append(post)
		horses.append(null)
	for s in [-1,1]:
		town._pool(YARD+Vector3(4.15*s,2.61,-3.89),Color("ffc077"),1.65,5.2)

func _shoe(root: Node3D, centre: Vector3, r: float, gold: Color) -> void:
	var k: Horse.Kit = town.kit
	var last: Vector3
	for i in range(-7,8):
		var a := PI*i/9.0
		var at := centre+Vector3(sin(a),-cos(a),0)*r
		if i>-7:
			k.rod(root,at,last,r*.193,gold)
		if i%2==0:
			k.ball(root,at+Vector3.BACK*r*.19,Vector3.ONE*r*.07,HOOF,6)
		last = at

func _exterior(parent: Node3D) -> void:
	var k: Horse.Kit = town.kit
	var barn: Node3D = k.group(parent,"Orchard Stables",YARD)
	barn.rotation.y = PI
	var window = k.lantern(OAT,1.4,true)
	k.box(barn,Vector3(0,1.74,0),Vector3(BARN.x,3.48,4.27),RAIL)
	k.box(barn,Vector3(0,.19,0),Vector3(13.53,.38,4.6),STONE,.058)
	# Long roof, overhanging the warm bay lights. Capped ridge and four
	# decorative half doors keep the livery distinct from the cottages.
	for s in [-1,1]:
		var wall := k.group(barn,"Gable",Vector3(6.718*s,0,0))
		wall.rotation.y = PI*.5*s
		k.box(wall,Vector3(0,1.87,0),Vector3(4.31,3.07,.071),PLANK)
		for n in range(-2,3):
			k.box(wall,Vector3(n*.982,1.884,.067),Vector3(.1,3.06,.093),HONEY)
		for y in [1.14,2.79,3.4]:
			k.box(wall,Vector3(0,y,.105),Vector3(4.57,.173,.104),RAIL)
		k.box(wall,Vector3(0,2.12,.133),Vector3(1.58,1.26,.15),RAIL)
		for col in [-1,0,1]:
			k.box(wall,Vector3(.46*col,2.12,.213),Vector3(.351,1.04,.051),window)
		var panel := k.group(barn,"Tile pitch",Vector3(0,4.87,.411))
		panel.rotation.x = .443*s
		for n in 9:
			var z: float = (n+.5)*.415*s
			k.box(panel,Vector3(0,-.025,z),Vector3(14.45,.134,.479),CLAY if n%2==0 else RED,.036)
			k.box(panel,Vector3(0,-.102,z+.166*s),Vector3(14.48,.111,.071),Color("782f36"))
		k.box(panel,Vector3(0,-.227,s*3.54),Vector3(14.52,.323,.238),RAIL,.039)
		k.box(panel,Vector3(0,-.181,s*3.67),Vector3(14.53,.055,.039),HONEY)
		for tip in [-1,1]:
			k.box(panel,Vector3(tip*7.168,-.137,s*1.83),Vector3(.21,.336,3.74),HONEY,.032)
		for i in 12:
			var w := 6.02-i*.5
			if w>0:
				k.box(barn,Vector3(s*6.712,3.311+i*.121,.411),Vector3(.094,.126,w),PLANK)
	k.rod(barn,Vector3(-7.25,4.91,.411),Vector3(7.25,4.91,.411),.127,HONEY)
	for i in STALLS:
		var frame := k.group(barn,"Half door",Vector3((i-1.5)*BAY,0,2.14))
		k.box(frame,Vector3(0,1.48,0),Vector3(2.67,2.8,.085),HOOF)
		for j in range(-3,4):
			k.box(frame,Vector3(j*.365,.581,.063),Vector3(.35,1.16,.095),HONEY if j%2==0 else PLANK)
			k.box(frame,Vector3(j*.365,2.493,.064),Vector3(.342,.67,.093),PLANK)
		for s in [-1,1]:
			k.box(frame,Vector3(1.34*s,1.43,.127),Vector3(.16,2.9,.195),RAIL)
			k.rod(frame,Vector3(-1.19,.608+.475*s,.16),Vector3(1.19,.608-.475*s,.16),.064,RAIL)
		k.box(frame,Vector3(0,1.183,.18),Vector3(2.68,.139,.225),HONEY,.021)
		k.box(frame,Vector3(0,2.43,.19),Vector3(2.049,.506,.095),TEAL,.045)
		k.box(frame,Vector3(0,2.654,.245),Vector3(1.87,.018,.02),GOLD)
		town._text(frame,Horse.NAMES[i],Vector3(0,2.415,.258),.0056,false)
		for g in 5:
			k.ball(frame,Vector3(-.897+.423*g,1.206,.018),Vector3(.295,.14+sin(g*2.4)*.05,.219),OAT,8)
		# Packed earth with a pale straw edge, flush with the road.
		k.box(frame,Vector3(0,-.017,1.523),Vector3(BAY-.009,.063,2.91),Color("ad704a"))
		for n in 29:
			var where := Vector3(1.46*cos(n*4.74),.019,1.178+1.107*sin(n*13.76))
			k.box(frame,where,Vector3(.151,.014,.023),OAT if n%3 else HONEY).rotation.y = n*.863
	for i in 5:
		var post := k.group(barn,"Bracket",Vector3((i-2)*BAY,0,2.25))
		k.box(post,Vector3(0,1.62,0),Vector3(.241,3.24,.245),RAIL,.024)
		k.rod(post,Vector3(0,2.12,0),Vector3(0,3.02,.595),.082,PLANK)
		k.box(post,Vector3(0,3,.482),Vector3(.195,.15,1.023),RAIL)
		if i==2:
			continue
		for y in [.439,1.875,2.182]:
			k.box(post,Vector3(0,y,0),Vector3(.275,.116,.266),HONEY,.022)
		k.rod(post,Vector3(0,3,.809),Vector3(0,2.884,.809),.028,RAIL)
		k.cyl(post,Vector3(0,2.848,.809),.145,.09,.139,RAIL)
		k.cyl(post,Vector3(0,2.594,.809),.105,.131,.387,window,8)
		k.cyl(post,Vector3(0,2.371,.809),.086,.142,.096,RAIL)
	k.box(barn,Vector3(0,3.183,3.91),Vector3(5.77,.812,.203),RAIL,.072)
	k.box(barn,Vector3(0,3.183,4.031),Vector3(5.58,.686,.062),TEAL,.027)
	for s in [-1,1]:
		_shoe(barn,Vector3(s*2.413,3.181,4.078),.201,GOLD)
	town._text(barn,"ORCHARD   STABLES",Vector3(0,3.157,4.084),.0078,false)
	k.batch_town(barn)

func model(i: int) -> Horse:
	if not horses[i]:
		var horse := Horse.new()
		town.add_child(horse)
		horse.position = posts[i].position
		horse.basis = Layout.bank(horse.position)*posts[i].basis
		horse.build(town.kit,i)
		town.light._shade(horse,Vector3.ZERO,Vector2(.876,1.78),.84)
		horse.contact.connect(_hoof.bind(i))
		horses[i] = horse
	return horses[i]

func _hoof(leg: int, speed: float, i: int) -> void:
	var body = borrowers[i]
	if body and body.ride.mounted:
		town.sound.hoof(body,horses[i].hoof[leg],speed,leg)

func led(body, i: int) -> void:
	if borrowers[i] and borrowers[i]!=body:
		# A snapshot may give the same horse to another peer before
		# its previous rider's row is read.
		borrowers[i].ride.release(borrowers[i])
	borrowers[i] = body
	posts[i].collision_layer = 0
	var horse := model(i)
	if horse.get_parent()!=body.actor:
		horse.reparent(body.actor,false)
	horse.transform = Transform3D.IDENTITY
	horse.show()
	horse.reset_physics_interpolation()

func tether(i: int, where: Vector3, yaw: float) -> void:
	var post := posts[i]
	post.position = where
	post.rotation.y = yaw
	post.collision_layer = town.STREET
	var horse := horses[i]
	if horse:
		if horse.get_parent()!=town:
			horse.reparent(town,false)
		horse.transform = Transform3D(Layout.bank(where)*post.basis,where)
		horse.reset_physics_interpolation()

func return_loan(body, i: int) -> void:
	if not borrowers[i]==body:
		return
	borrowers[i] = null
	tether(i,tie(i),PI)

func present(dt: float) -> void:
	var created := false
	for i in horses.size():
		if borrowers[i] and borrowers[i].ride.mounted:
			continue
		var distance: float = town.player.position.distance_to(posts[i].position)
		if distance>VIEW:
			if horses[i]:
				horses[i].hide()
			continue
		if not horses[i]:
			if created:
				continue
			model(i)
			created = true
		horses[i].show()
		if distance<POSE:
			horses[i].pose(dt,0)
