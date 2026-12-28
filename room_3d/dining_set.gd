extends RefCounted
## Each plate has a single baked mesh per material. The tray follows the
## server's two wrists. Place settings are pooled and only shown for diners.
const Resident := preload("res://room_3d/resident.gd")
const Meals := preload("res://room_3d/meal_plan.gd")
const INK := Color("5b3331")
const OAK := Color("975536")
const POT := Color("376b67")
const BISQUE := Color("cc6f37")
const CREAM := Color("ffecba")
const BERRY := Color("ba3043")
const GREEN := Color("95bd52")
const STRAW := Color("ffbd52")
const SNOW := Color("fff6e0")
const COUNTER_SIZE := Vector3(2.23,.93,.83)
const COUNTER := Vector3(-2.96,0,-5.19)
const INN_START := Vector3(-3,0,-4.09)
const CAFE_START := Vector3(1.72,0,-3.21)
const TOP := {"inn":.962,"loaf":.95,"tea":.99}
const PLACE := {"inn":1.04,"loaf":1.0,"tea":1.04}
const TRAY_LIFT := .063
const PLATE_TOP := .06
const BISCUITS_X := -.397
const SIP_DROP := .007
const TASTE_AT := .62
var lane := preload("res://room_3d/service_lane.gd").new()
var staff: Resident
var k
var root: Node3D
var tray: Node3D
var site := ""
var home := Vector3.ZERO
var settings := {}
var trays := {}
var furnished := false

func build(game, venue: String) -> void:
	k = game.kit
	site = venue
	var cafe := site==Meals.CAFE
	if site in Meals.Branch.KITCHENS:
		root = game.shops.roots[site]
		home = Meals.Branch.server(site)
		staff = Resident.new()
		root.add_child(staff)
		staff.name = Meals.HOSTS[site]
		staff.position = home
		staff.rotation.y = Meals.Branch.angle(site,"Bar")
		lane.attach(game,root,staff,false)
		for chair in game.shops.chairs[site]:
			settings[chair] = {}
		# The authority only needs feet, orders and aisle clearance. Build
		# the visible server and dishes on the machine visiting this room.
		return
	if site==Meals.TEA:
		root = game.shops.roots.tea
		staff = game.shops.tearoom.keeper
		home = staff.position
	else:
		root = game.shops.roots.loaf if cafe else game.lodge.house.downstairs
		home = CAFE_START if cafe else INN_START
		if not cafe:
			_kitchen(game)
		staff = Resident.new()
		root.add_child(staff)
		staff.name = Meals.HOSTS[site]
		staff.position = home
		staff.build(k,staff.name.to_lower(),Resident.ROUTE_ROLES.find(Resident.Role.FLORIST if cafe else Resident.Role.SEAMSTRESS))
	lane.attach(game,root,staff)
	if site==Meals.TEA:
		lane.on_shift(game.town.juno_inside)
	furnish(game)

func close_room() -> void:
	lane.on_shift(false)
	# The last steps home may have been off camera. Drop a cached stride
	# or tray before this room is shown again.
	staff.rotation.y = Meals.Branch.angle(site,"Bar")
	if furnished:
		pose(maxf(Resident.WALK_BLEND,Resident.SPEECH_BLEND),0.,false,"")

func prepare(game) -> Array[Callable]:
	var jobs := staff.build_steps(k,staff.name.to_lower(),Meals.Branch.cook(site))
	jobs.append(furnish.bind(game))
	return jobs

func furnish(game) -> void:
	if furnished:
		return
	furnished = true
	game.lodge.house._shade(staff,Vector2(1.12,1.08))
	tray = k.group(staff,"Service tray")
	var board: Node3D = k.group(tray,"Walnut")
	k.cyl(board,Vector3.ZERO,.36,.36,.04,INK,22)
	k.cyl(board,Vector3.UP*.025,.36,.36,.015,STRAW,22)
	k.batch(board)
	for dish in Meals.MENU[site]:
		trays[dish] = _plate(tray,dish)
		trays[dish].position.y = .034
		trays[dish].hide()
	tray.hide()
	for chair in game.chairs:
		if chair.get_meta(&"meal_table","")!=site:
			continue
		var p: Vector3 = root.to_local(chair.to_global(Vector3.BACK*float(PLACE.get(site,Meals.Branch.SETTING))))
		p.y = TOP.get(site,Meals.Branch.TOP)
		var place: Node3D = k.group(root,"Place setting",p)
		place.rotation.y = chair.rotation.y
		var dishes := {}
		for dish in Meals.MENU[site]:
			dishes[dish] = trays[dish].duplicate(0)
			place.add_child(dishes[dish])
			dishes[dish].position = Vector3.ZERO
			dishes[dish].hide()
		settings[chair] = dishes

func show_plate(chair: Node3D, id: String) -> void:
	if not furnished:
		return
	for key in settings[chair]:
		settings[chair][key].visible = key==id
	if id:
		portion(chair,id,0.)

func portion(chair: Node3D, dish: String, fraction: float) -> void:
	if not furnished:
		return
	var plate: Node3D = settings[chair][dish]
	var bites := floori(fraction*Meals.BITES+1.-TASTE_AT)
	# Only the helping dwindles. The ceramics and tray keep their shape.
	var scale := 1.-float(bites)/Meals.BITES
	var food := plate.get_node("Portion") as Node3D
	var pivot := Vector3(BISCUITS_X if dish=="biscuits" else 0.,PLATE_TOP,0.)
	food.visible = scale>0.
	food.scale = Vector3.ONE*maxf(.01,scale)
	food.position = pivot*(1.-scale)
	var liquid := plate.get_node_or_null("Liquid") as Node3D
	if liquid:
		liquid.position.y = -SIP_DROP*bites
		liquid.visible = scale>0.

func pose(delta: float, speed: float, speak: bool, dish: String) -> void:
	if site==Meals.TEA:
		# Juno's rig already carries a pot and cup and has a pouring action.
		staff.set("performing",speak and speed<.05)
		staff.pose(delta,speed,speak)
		return
	staff.carrying_tray = dish!=""
	staff.pose(delta,speed,speak)
	tray.visible = staff.carrying_tray
	if tray.visible:
		for key in trays:
			trays[key].visible = key==dish
		var hands := Vector3.ZERO
		for elbow in staff._elbows:
			hands += staff.to_local(elbow.to_global(Vector3.DOWN*staff.WRIST))*.5
		tray.position = hands+Vector3(0,TRAY_LIFT,.095)

func _kitchen(game) -> void:
	var inn = game.lodge.house
	var counter: Node3D = inn._table(root,COUNTER,COUNTER_SIZE)
	# Recess behind the bar. Clear of the stairs and guest bench.
	k.box(counter,Vector3(0,-.51,0),Vector3(1.96,.87,.64),POT,.03)
	for side in [-1,1]:
		k.box(counter,Vector3(side*.51,-.49,.345),Vector3(.88,.69,.04),OAK,.02)
		k.ball(counter,Vector3(side*.2,-.32,.405),Vector3.ONE*.046,STRAW)
		k.rod(counter,Vector3(side*1.04,0,-.33),Vector3(side*1.04,1.91,-.33),.051,INK)
	for i in 5:
		k.cyl(counter,Vector3(.7,.04+i*.051,.08),.235,.25,.048,STRAW if i%2 else CREAM,16)
	k.cyl(counter,Vector3(-.35,.04,.04),.48,.47,.08,INK,18)
	k.cyl(counter,Vector3(-.35,.235,.04),.345,.406,.35,POT,18)
	k.cyl(counter,Vector3(-.35,.42,.04),.418,.42,.036,STRAW,20)
	k.cyl(counter,Vector3(-.35,.437,.04),.385,.385,.015,BISQUE,20)
	k.rod(counter,Vector3(-.28,.39,.04),Vector3(-.76,.94,.08),.032,INK)
	k.box(counter,Vector3(0,1.92,-.25),Vector3(2.33,.11,.52),OAK,.023)
	for i in 5:
		var at := Vector3((i-2)*.427,2.14,-.2)
		k.cyl(counter,at,.154,.134,.35,[POT,STRAW,BERRY,CREAM,INK][i])
		k.cyl(counter,at+Vector3.UP*.20,.15,.15,.06,INK)
		k.box(counter,at+Vector3.BACK*.147,Vector3(.125,.091,.018),SNOW)
	k.batch(counter)

func _plate(parent: Node3D, dish: String) -> Node3D:
	var plate: Node3D = k.group(parent,dish)
	var dishes: Node3D = k.group(plate,"Crockery")
	var food: Node3D = k.group(plate,"Portion")
	k.cyl(dishes,Vector3.UP*.018,.212,.271,.03,POT,20)
	k.cyl(dishes,Vector3.UP*.042,.273,.272,.022,STRAW,20)
	k.cyl(dishes,Vector3.UP*.055,.247,.247,.011,SNOW,20)
	match dish:
		"lemon","mint","spice","biscuits":
			var liquid: Node3D = k.group(plate,"Liquid")
			var tint := GREEN if dish=="mint" else (BISQUE if dish=="spice" else STRAW)
			k.cyl(dishes,Vector3.UP*.156,.102,.153,.19,POT,16)
			k.cyl(dishes,Vector3.UP*.244,.154,.156,.02,STRAW,16)
			k.cyl(liquid,Vector3.UP*.255,.139,.142,.012,tint,16)
			k.ball(dishes,Vector3(.148,.166,0),Vector3(.09,.065,.046),POT,9)
			k.ball(liquid,Vector3(.042,.266,.046),Vector3(.072,.009,.032),GREEN)
			if dish=="biscuits":
				var p := Vector3.RIGHT*BISCUITS_X
				k.cyl(dishes,p+Vector3.UP*.029,.174,.192,.035,POT,16)
				for j in 3:
					k.cyl(food,p+Vector3.UP*(.075+j*.053),.139,.14,.05,BISQUE,10)
					k.cyl(food,p+Vector3.UP*(.099+j*.053),.12,.12,.012,STRAW,10)
				k.ball(food,p+Vector3.UP*.22,Vector3(.038,.012,.038),BERRY)
		"oatcake":
			for layer in 2:
				var centre := Vector3(.027*layer,.088+.057*layer,-.027*layer)
				k.cyl(food,centre,.18,.173,.055,BISQUE,14)
				k.cyl(food,centre+Vector3.UP*.027,.162,.151,.013,STRAW,14)
			for i in 9:
				var angle := i*TAU/9.
				k.ball(food,Vector3(.027+.115*cos(angle),.183,-.027+.115*sin(angle)),Vector3(.023,.006,.012),CREAM,6).rotation.y = -angle
			k.box(food,Vector3(.03,.191,-.026),Vector3(.078,.028,.074),SNOW,.007).rotation.y = .55
		"bread":
			k.ball(food,Vector3.UP*.137,Vector3(.186,.101,.144),BISQUE,14)
			for i in [-1,0,1]:
				k.ball(food,Vector3(.076*i,.232-.012*abs(i),0),Vector3(.02,.01,.073),CREAM,8).rotation.y = .32
		"barley","chowder","broth","beans","stew":
			var liquid: Node3D = k.group(plate,"Liquid")
			k.cyl(dishes,Vector3.UP*.151,.14,.232,.19,POT,16)
			k.cyl(dishes,Vector3.UP*.246,.218,.226,.018,CREAM,16)
			var base := BISQUE
			match dish:
				"chowder": base = Color("ffd897")
				"broth": base = Color("bb803e")
				"beans": base = Color("9d3822")
				"stew": base = Color("ba5e2a")
			k.cyl(liquid,Vector3.UP*.256,.199,.199,.01,base,16)
			for i in 8:
				var p := Vector3(.127*sin(i*1.78),.264,.09*cos(i*1.78))
				if dish=="broth" and i%2==0:
					k.cyl(liquid,p,.014,.009,.041,CREAM,6)
					k.ball(liquid,p+Vector3.UP*.025,Vector3(.036,.018,.036),BISQUE,8)
				elif dish=="stew":
					k.box(liquid,p,Vector3(.047,.039,.049),[CREAM,STRAW,GREEN][i%3],.011).rotation.y = i*1.467
				elif dish=="beans":
					k.ball(liquid,p,Vector3(.031,.018,.025),STRAW if i%3 else Color("c35c34"),7).rotation.y = i*1.14
				else:
					k.ball(liquid,p,Vector3(.037,.013,.03),GREEN if i%2 else (CREAM if dish=="chowder" else STRAW),6)
		"rice":
			k.cyl(dishes,Vector3.UP*.094,.174,.227,.094,POT,16)
			k.ball(food,Vector3.UP*.136,Vector3(.206,.105,.206),CREAM,12)
			for i in 12:
				var p := Vector3(.14*sin(i*2.61),.204,.126*cos(i*2.61))
				k.ball(food,p,Vector3(.03,.014,.019),STRAW if i%3 else BISQUE,6).rotation.y = i*.935
			for i in 2:
				var p := Vector3(-.067+i*.078,.242,-.018)
				k.cyl(food,p,.067,.067,.021,GREEN,12)
				k.cyl(food,p+Vector3.UP*.011,.055,.055,.019,Color("d9ef78"),12)
				k.ball(food,p+Vector3.UP*.023,Vector3(.007,.009,.057),SNOW,6).rotation.y = .681*i
		"leek":
			k.cyl(food,Vector3.UP*.102,.184,.21,.086,BISQUE,16)
			k.cyl(food,Vector3.UP*.15,.176,.169,.028,CREAM,16)
			for i in 11:
				var p := Vector3(.111*sin(i*2.414),.165,.112*cos(i*1.346))
				k.cyl(food,p,.032,.035,.014,GREEN,9)
				k.cyl(food,p+Vector3.UP*.012,.022,.025,.013,STRAW,9)
			for i in 13:
				var p := Vector3(.191,.154,0).rotated(Vector3.UP,i*TAU/13.)
				k.ball(food,p,Vector3(.027,.027,.043),STRAW,8).rotation.y = i*TAU/13.
		"pie","tart":
			k.cyl(food,Vector3.UP*.115,.166,.205,.105,BISQUE,16)
			k.ball(food,Vector3.UP*.154,Vector3(.194,.039,.194),BERRY if dish=="tart" else STRAW,14)
			for i in [-1,0,1]:
				for a in [0,1]:
					k.box(food,Vector3(.084*i*(1-a),.198,.084*i*a),Vector3(.032,.026,.356),CREAM,.007).rotation.y = a*PI*.5
		"toast":
			for i in 2:
				var at := Vector3(.051*i,.094+.047*i,-.024*i)
				k.box(food,at,Vector3(.27,.061,.25),BISQUE,.018).rotation.y = i*.4
				k.box(food,at+Vector3.UP*.028,Vector3(.22,.023,.206),STRAW,.012).rotation.y = i*.4
			k.box(food,Vector3(.032,.197,0),Vector3(.097,.048,.105),CREAM,.013)
		"stack":
			for i in 4:
				k.cyl(food,Vector3(.01*sin(i),.091+.051*i,0),.176,.183,.048,STRAW if i%2 else BISQUE,16)
			for i in 5:
				k.ball(food,Vector3(.081*cos(i*1.26),.291,.078*sin(i*1.26)),Vector3.ONE*.045,BERRY,8)
			k.ball(food,Vector3.UP*.318,Vector3.ONE*.063,SNOW)
	k.batch(dishes)
	k.batch(food)
	if plate.has_node("Liquid"):
		k.batch(plate.get_node("Liquid"))
	return plate
