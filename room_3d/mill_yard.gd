extends RefCounted
## The mill exterior is a workplace. Off-shift the awning stays up, with
## its trading hours on the beam. No access through a private mill door.
const Money := preload("res://room_3d/money.gd")
const Resident := preload("res://room_3d/resident.gd")
const Goods := preload("res://room_3d/goods.gd")
const Meals := preload("res://room_3d/meal_plan.gd")
const POS := Vector3(-111.91,0,-35.11)
const SIZE := Vector3(4.48,1.02,1.93)
const WORK := {"sorrel":Vector3(-1.04,.22,-.33),"fen":Vector3(1.04,.22,-.33)}
const SHIFT := Vector2(6.0,21.5)
const REACH := 2.15
const ROUTE := "mill_mix"
const FEE := 4*Money.SILVER
const CAKE := "seedcake"
const PRICE := Money.SILVER
const NUTRITION := 36
const LINEN := Color("ffeab7")
const OAK := Color("8b4842")
const PINE := Color("61373a")
const PAINT := Color("247673")
const ROSE := Color("b3553c")
const BRASS := Color("fcaf45")
const WORK_VIEW := 30.0
var staff := {}
var town
var clock := 0.0
var pan: Node3D
var tray: Node3D
var occupied := true

static func page(story, who: String) -> Dictionary:
	if who=="sorrel":
		var ready: bool = Goods.available(story,"pear")>0 and Goods.available(story,"orange")>0 and story.coins<=Goods.MAX_COIN-FEE
		return story._page("I grind the grain. Fen dries orange peel for the dough. Bring us a pear and an orange from the orchard behind you.",[
			[ROUTE,"Give both fruits   +%s"%Money.amount(FEE),ready]])
	var hungry: bool = story.satiety<Meals.CAP
	return story._page("My sister weighs everything. Even the crumbs. Want a slice of seed cake? The crunchy end is the best.",[
		[CAKE,"Eat here   −%s"%Money.amount(PRICE),hungry and story.coins>=PRICE]])

static func serve(story, action: String) -> String:
	if action==ROUTE:
		for id in ["orange","pear"]:
			if story.bag[id]==1:
				story.bag.erase(id)
			else:
				story.bag[id] -= 1
		story.coins += FEE
		return "Sorrel sets the fruit on her scales."
	if action==CAKE:
		story.coins -= PRICE
		Meals.restore(story,NUTRITION)
		return "Seed cake, still warm from the tin"
	return ""

func build(street) -> void:
	town = street
	town.reserve_plot(Rect2(Vector2(POS.x,POS.z)-Vector2(3,1.9),Vector2(6,3.8)))
	town._block(town,SIZE).position = POS
	var k = town.kit
	var shed: Node3D = k.group(town,"Windmill weigh house",POS)
	k.box(shed,Vector3.UP*.11,Vector3(4.52,.22,1.98),PINE,.056)
	for i in range(-3,4):
		k.box(shed,Vector3(.6*i,.47,.784),Vector3(.57,.91,.29),PAINT if i%2 else Color("28585e"),.02)
	k.box(shed,Vector3(0,.944,.692),Vector3(4.62,.164,.68),OAK,.039)
	k.box(shed,Vector3(0,.83,.932),Vector3(4.51,.052,.043),BRASS)
	k.box(shed,Vector3(0,.118,.932),Vector3(4.51,.075,.058),OAK)
	for side in [-1,1]:
		k.box(shed,Vector3(2.11*side,1.85,-.52),Vector3(.157,3.7,.157),PINE)
		k.rod(shed,Vector3(2.11*side,2.43,-.54),Vector3(1.61*side,3.11,-.54),.09,OAK)
		for tier in 4:
			var a := Vector3(2.11*side,1.03+tier*.69,-.52)
			k.cyl(shed,a,.123,.125,.19,BRASS)
	for i in range(-5,6):
		var tint := LINEN if i%2 else ROSE
		var x := i*.47
		k.box(shed,Vector3(x,3.39,.038),Vector3(.475,.105,2.91),tint).rotation.x = .197
		k.ball(shed,Vector3(x,3.066,1.44),Vector3(.24,.227,.057),tint,10)
	k.box(shed,Vector3(0,3.81,.345),Vector3(3.69,.54,.13),PINE,.07)
	k.box(shed,Vector3(0,.48,.965),Vector3(2.46,.46,.067),PINE,.042)
	town._text(shed,"MILL  •  FRUIT & FLOUR",Vector3(0,3.81,.427),.0048,false)
	town._text(shed,"6 am   –   9:30 pm",Vector3(0,.48,1.02),.0047,false)
	for i in 3:
		var base := Vector3(1.59,.993,.54+i*.18)
		k.cyl(shed,base+Vector3.UP*.109,.218,.23,.23,LINEN)
		k.cyl(shed,base+Vector3.UP*.23,.237,.211,.067,ROSE)
		k.star(shed,base+Vector3(0,.125,.222),.086,BRASS,6)
	# A pegged cup on the post keeps the sheaf away from Sorrel’s face.
	k.box(shed,Vector3(-1.995,.932,.137),Vector3(.386,.098,.929),OAK,.032)
	k.rod(shed,Vector3(-2.11,.56,-.52),Vector3(-1.995,.894,.13),.055,PINE)
	k.cyl(shed,Vector3(-1.977,1.19,-.04),.12,.14,.44,BRASS)
	for i in 7:
		var tip := Vector3(-1.977+(i-3)*.087,1.57+.1*sin(i),-.11+.099*cos(i))
		k.rod(shed,Vector3(-1.977,1.31,-.04),tip,.017,BRASS)
		k.ball(shed,tip,Vector3(.052,.151,.052),LINEN,6).rotation.z = (3-i)*.13
	k.batch(shed)
	var active: Node3D = k.group(town,"First batch",POS)
	pan = k.group(active,"Scales",Vector3(-.224,1.21,.61))
	k.cyl(active,Vector3(-.224,1.139,.61),.201,.065,.232,BRASS)
	k.cyl(pan,Vector3.ZERO,.244,.412,.134,BRASS,12)
	k.ball(pan,Vector3(-.135,.142,0),Vector3.ONE*.161,Color("ffa130"))
	k.ball(pan,Vector3(.125,.16,0),Vector3(.135,.172,.144),Color("cee455"))
	tray = k.group(active,"Cooling tin",Vector3(.72,1.04,.63))
	k.box(tray,Vector3.ZERO,Vector3(.87,.064,.49),LINEN,.03)
	for i in 3:
		k.cyl(tray,Vector3((i-1)*.252,.132,0),.12,.11,.22,BRASS,10)
		k.ball(tray,Vector3((i-1)*.252,.232,0),Vector3(.115,.033,.119),OAK)
	k.batch(tray)
	k.batch(pan)
	for id in WORK:
		var actor: Resident = town._person(id,POS+WORK[id],Resident.ROUTE_ROLES.find(Resident.Role.FLORIST if id=="sorrel" else Resident.Role.COURIER))
		staff[id] = actor
		town.signs[id] = town._text(actor,id.capitalize(),Vector3(0,1.93,.46),.0054,true)
		town.workers[id] = actor

func update() -> void:
	var hour: float = town.schedule.hour
	var serving: bool = (hour>=SHIFT.x and hour<SHIFT.y) or town.engaged("sorrel") or town.engaged("fen")
	if occupied==serving:
		return
	occupied = serving
	for actor in staff.values():
		actor.visible = occupied
	tray.get_parent().visible = occupied

func present(dt: float) -> void:
	if not occupied or town.player.position.distance_squared_to(POS)>WORK_VIEW*WORK_VIEW:
		return
	if not Settings.reduced_motion:
		clock += dt
	pan.rotation.z = sin(clock*2.1)*.077
	tray.position.x = .72+sin(clock*1.6)*.083
	for id in staff:
		var actor: Resident = staff[id]
		var focus: Vector3 = town.player.position-actor.position
		var yaw := atan2(focus.x,focus.z) if focus.length()<3.2 else .33 if id=="sorrel" else -.36
		actor.rotation.y = lerp_angle(actor.rotation.y,yaw,1.0-exp(-6.0*dt))
		actor.pose(dt,0,town.chatting==id)
		if town.chatting!=id:
			actor.counter_work(clock if id=="sorrel" else clock+PI)

func nearest(point: Vector3) -> String:
	if not occupied or point.z<POS.z or point.distance_squared_to(POS)>16:
		return ""
	var id := "sorrel" if point.x<POS.x else "fen"
	var mark: Vector3 = POS+WORK[id]
	mark.y = 0
	return id if point.distance_to(mark)<REACH else ""
