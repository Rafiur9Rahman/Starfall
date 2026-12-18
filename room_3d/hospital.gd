extends "res://room_3d/civic_room.gd"
## The short-stay ward. Public sachets on the beds and personal favours.
const ID := "hospital"
const PLACES := Plan.POINTS.hospital
const PROMPT := {"alma":"Talk to Alma","kettle":"Look in the soup pot","nico":"Talk to Nico"}
const NAMES := {"alma":"Alma","kettle":"A pot for the road","nico":"Nico"}
const LINDEN := Color("116465")
const MILK := Color("ffffd5")
const MINT := Color("8fddbe")
const LINEN := Color("fff8d9")
const WOOL := Color("74c8bb")
const PETAL := Color("a376d7")
const STEM := Color("598c58")
const COPPER := Color("be6c41")
const BED := Vector3(3.04,.82,1.62)
const POT := Vector3(-.16,.28,0)
const BOWLS := Vector3(1.1,.09,.09)
const ARMCHAIR := PLACES.nico+Vector3.FORWARD*.48
const DRAUGHT := .51
const PATIENT_AIM := Vector3(0,1.16,-.35)
const Ferry := preload("res://room_3d/river_ferry.gd")
const REPLY_BOOST := 2.35
var response: MeshInstance3D
const Chart := preload("res://room_3d/bent_oar.gd")
const SCREEN := Vector3(5.41,2.63,.23)
const MOON := Color("97d5ee")
const LAMP := Color("ffde84")
var lanterns := {}
var patient: Resident
var linen: Node3D
var steam: Array[Node3D] = []
var elapsed := 0.0

func build(shop,parent: Node3D) -> void:
	shell(shop,parent,ID,"LANTERN MARKET",MINT,LINDEN)
	linen = k.group(root,"Lavender linen")
	linen.hide()
	inn._rug(root,Vector3.BACK*.88,Vector2(3.18,10.97),LINDEN)
	inn._rug(root,Vector3.RIGHT*4.99+Vector3.FORWARD*3.53,Vector2(5.65,5.28),Color("474779"))
	for sign_x in [-1,1]:
		var side := sides[int(sign_x>0)]
		inn._window(side,0)
		inn._window(side,5.43*sign_x)
		inn._window(side,-5.43*sign_x)
		inn.architecture._lantern(back,sign_x*3.4,3.22)
		inn._lamp(root,Vector3(sign_x*5.44,3.62,-3.91),2.36,7.7,Color("ffefd2"))
		inn._lamp(root,Vector3(sign_x*5.4,3.08,2.84),1.73,7.4,Color("ffe2b6"))
		var plant := k.group(root,"Fern",Vector3(sign_x*8,0,6.53))
		inn.fixtures.plant(k,plant)
		inn._block(plant,Vector3(.74,1.54,.74))
		k.batch(plant)
		k.batch(side)
		_bed(sign_x)
		shop._chair(root,ID,Vector3(sign_x*3.6,0,2.66),-sign_x)
		_plants(Vector3(sign_x*6.73,0,-.14))
	inn._lamp(root,Vector3(0,3.24,4.11),1.88,7.71)
	inn._lamp(root,Vector3(0,3.5,-3.82),2.13,6.9,Color("ffefda"))
	_cupboard()
	_kitchen(shop)
	_counter(shop)
	_window_seat()
	for mode in shop.game.Story.Ward.LIGHTS:
		_projector(mode)
	k.batch_town(linen)
	k.batch(back)

func _herb(parent: Node3D, pos: Vector3) -> void:
	for stalk in range(-1,2):
		var bud := pos+Vector3(stalk*.14,.38-.064*abs(stalk),.063*stalk)
		k.rod(parent,pos,bud,.015,STEM,6)
		k.ball(parent,bud,Vector3(.053,.132,.055),PETAL if stalk else Color("dbaddf"),8).rotation.z = -.39*stalk

func _plants(at: Vector3) -> void:
	var pot := k.group(root,"Lavender basket",at)
	inn._block(pot,Vector3(1.19,.93,.65))
	k.box(pot,Vector3.UP*.43,Vector3(1.16,.86,.65),Inn.OAK,.056)
	k.box(pot,Vector3.UP*.83,Vector3(1.21,.097,.68),Inn.GOLD,.022)
	for i in range(-1,2):
		_herb(pot,Vector3(.37*i,.86,.11*sin(i)))
	k.batch_town(pot)

func _bed(side: int) -> void:
	var origin := Vector3(6.6*side,0,2.66)
	var cot := k.group(root,"Cot",origin)
	inn._block(cot,BED)
	cot.rotation.y = PI if side==-1 else 0.0
	inn._shade(cot,Vector2(BED.x+.26,BED.z+.34))
	for end in [-1,1]:
		for edge in [-1,1]:
			var post := Vector3(end*1.39,0,edge*.72)
			var height := 1.27 if end==1 else .92
			k.cyl(cot,post+Vector3.UP*height*.5,.069,.068,height,Inn.WALNUT)
			k.ball(cot,post+Vector3.UP*height,Vector3.ONE*.11,Inn.GOLD,8)
		k.box(cot,Vector3(end*1.39,.51,0),Vector3(.11,.97 if end==1 else .68,1.42),Inn.OAK,.041)
	k.box(cot,Vector3.UP*.47,Vector3(2.86,.21,1.52),Inn.OAK,.04)
	k.box(cot,Vector3.UP*.644,Vector3(2.75,.255,1.49),MILK,.115)
	k.box(cot,Vector3(-.436,.693,0),Vector3(1.88,.245,1.54),WOOL,.104)
	k.box(cot,Vector3(.39,.838,0),Vector3(.29,.055,1.53),LINEN,.024)
	for x in [-1.06,-.93]:
		k.box(cot,Vector3(x,.82,0),Vector3(.047,.014,1.45),LINDEN)
	k.box(cot,Vector3(.98,.882,0),Vector3(.65,.26,1.19),LINEN,.12).rotation.z = .21
	var sachet := k.group(linen,"Sprigs",origin+Vector3(.605*side,.933,0))
	sachet.rotation.z = 1.4*side
	_herb(sachet,Vector3.ZERO)
	k.box(sachet,Vector3.UP*.1,Vector3(.151,.065,.099),Inn.GOLD,.027)
	k.batch(cot)

func _cupboard() -> void:
	var shelf := k.group(back,"Apothecary",Vector3(-5.98,0,.42))
	inn._block(shelf,Vector3(4.36,3.7,.78))
	k.box(shelf,Vector3.UP*1.82,Vector3(4.34,3.61,.42),Inn.WALNUT,.033)
	for i in 5:
		var y := .78+.67*i
		k.box(shelf,Vector3(0,y,.14),Vector3(4.36,.091,.62),Inn.OAK,.026)
		if i==4:
			break
		for j in range(-4,5):
			var p := Vector3(.469*j,y+.05,.258)
			if posmod(j+i*2,6)<3:
				var jar: Color = [LINDEN,PETAL,COPPER][posmod(j*i,3)]
				k.cyl(shelf,p+Vector3.UP*.19,.177,.173,.38,jar)
				k.cyl(shelf,p+Vector3.UP*.217,.179,.177,.155,LINEN)
				k.cyl(shelf,p+Vector3.UP*.42,.144,.144,.086,Inn.GOLD)
			else:
				for z in 2:
					k.box(shelf,p+Vector3.UP*(.092+.183*z),Vector3(.443,.18,.391),LINEN if z==0 else MINT,.06)

func _kitchen(shop) -> void:
	var hearth := inn._table(root,PLACES.kettle,Vector3(3.54,.91,1.72))
	k.cyl(hearth,POT,.48,.61,.56,COPPER,20)
	k.cyl(hearth,POT+Vector3.UP*.274,.626,.627,.066,Inn.GOLD,20)
	k.cyl(hearth,POT+Vector3.UP*.31,.559,.559,.008,Color("de7b2e"),20)
	for edge in [-1,1]:
		k.ball(hearth,POT+Vector3.RIGHT*.65*edge,Vector3(.18,.06,.075),Inn.WALNUT,8)
	for i in 15:
		var at := Vector3(sin(i*2.3)*.42,.322,cos(i*i)*.24)
		k.ball(hearth,POT+at,Vector3(.066,.027,.05),STEM if i%3 else MILK,8)
	var mist := k.mat(LINEN,.0,.14)
	for i in 5:
		k.cyl(hearth,BOWLS+Vector3.UP*.088*i,.136,.244,.168,LINEN)
		var puff := k.group(root,"Steam",PLACES.kettle+POT+Vector3(sin(i*4)*.33,1.45,.21*cos(i)))
		k.ball(puff,Vector3.ZERO,Vector3(.038,.074,.047),mist,8)
		steam.append(puff)
	shop.game.guild._mark(hearth,"HOT SOUP",Vector3(0,-.263,.902),1.83)
	k.batch(hearth)

func _counter(shop) -> void:
	var desk := inn._table(root,Plan.DESK,Vector3(5.25,.99,1.26))
	k.box(desk,Vector3.DOWN*.554,Vector3(5.04,.85,1.23),Inn.WALNUT,.035)
	k.box(desk,Vector3(0,-.521,.632),Vector3(4.86,.686,.077),LINDEN,.031)
	for sign_x in [-1,1]:
		k.star(desk,Vector3(sign_x*1.99,-.51,.683),.18,Inn.GOLD,7)
		var here := Vector3(sign_x*2,0,.043)
		k.cyl(desk,here+Vector3.UP*.166,.143,.202,.334,MINT)
		_herb(desk,here+Vector3.UP*.293)
	inn.furniture._book(k,desk,k.mat(Inn.GOLD,.4))
	inn.furniture._quill(k,k.group(desk,"Ink",Vector3(-1.48,0,-.23)),k.mat(Inn.GOLD,.4))
	inn.furniture._candle(k,desk,Vector3(1.51,0,-.28),.48,k.mat(Inn.GOLD,.4))
	shop.game.guild._mark(desk,"ALMA",Vector3(0,-.5,.704),1.09)
	shop.game.guild._mark(back,"LANTERN HOSPITAL",Vector3(0,3.48,.21),4.95)
	k.batch(desk)
	staff(shop,ID,"alma",Resident.Role.SEAMSTRESS,Plan.DESK+Vector3(0,.2,-1.12))

func _window_seat() -> void:
	inn._window(back,5.41)
	var seat := k.group(root,"Nico’s chair",ARMCHAIR)
	inn.furniture.chair(k,seat,false)
	inn._block(seat,Inn.Furniture.READING_SIZE+Vector3.BACK*.44)
	k.batch(seat)
	patient = Resident.new()
	root.add_child(patient)
	patient.position = ARMCHAIR+Vector3.BACK*.126
	patient.build(k,"nico",Resident.ROUTE_ROLES.find(Resident.Role.COURIER))
	patient.bandage(k)
	patient.rest_ankle(.02,false)
	var stool := k.group(root,"Footrest",ARMCHAIR+Vector3(-.118,0,.662))
	k.box(stool,Vector3.UP*.166,Vector3(.42,.332,.334),Inn.OAK,.032)
	k.box(stool,Vector3.UP*.363,Vector3(.446,.076,.35),WOOL,.033)
	var table := inn._table(root,ARMCHAIR+Vector3.RIGHT*1.88,Vector3(1.57,.74,1.38))
	inn.furniture._book(k,table,k.mat(Inn.GOLD,.4))
	inn.furniture._candle(k,table,Vector3(.48,0,-.28),.49,k.mat(Inn.GOLD,.4))
	k.batch(table)

# The blind and its light belong to the rear wall's cutaway group.
func _projector(mode: String) -> void:
	var screen := k.group(back,"Ferry light",SCREEN)
	lanterns[mode] = screen
	screen.set_meta(&"animated",true)
	screen.hide()
	var tint := MOON if mode=="stars" else LAMP
	var light := k.mat(tint,.15,1.38)
	k.box(screen,Vector3.ZERO,Vector3(1.78,2.96,.068),Color("172346"),.028)
	for y in [-1.44,1.44]:
		k.rod(screen,Vector3(-.97,y,.062),Vector3(.97,y,.062),.049,Inn.GOLD,12)
	for x in [-.814,.814]:
		k.box(screen,Vector3(x,0,.04),Vector3(.016,2.85,.015),Inn.GOLD)
	var plate := k.group(screen,"Chart",Vector3(0,.36,.093))
	Chart.paint(k,plate,.856,mode=="stars")
	for i in 47-Chart.STARS.size():
		var p := Vector3(.72*sin(17*i+.2),.32+.91*cos(i*3.781+.72),.068)
		k.star(screen,p,.014 if i%4 else .036,light)
	for i in 6:
		var y := -.96-.06*i
		k.box(screen,Vector3(.38*sin(i),y,.057),Vector3(.7,.019,.01),light)
	k.box(screen,Vector3(0,-.88,.069),Vector3(.73,.129,.041),Inn.GOLD,.018)
	k.box(screen,Vector3(-.16,-.76,.069),Vector3(.034,.27,.039),Inn.GOLD)
	var star: MeshInstance3D = k.star(screen,Vector3(-.16,-.605,.097),.121,light)
	if mode=="ferry":
		response = star
		star.set_meta(&"animated",true)
	inn._lamp(screen,Vector3(0,0,.54),1.24,3.45,tint)
	k.batch(screen)

func guide(story) -> Array:
	if story.ward.charted and not story.ward.memory:
		return [Plan.NAMES.hospital,"Show Nico the chart",root.position+PLACES.nico]
	if story.satiety<=story.Meals.LOW:
		return [Plan.NAMES.hospital,"There’s hot soup on the left",root.position+PLACES.kettle]
	if story.ward.helped:
		return [Plan.NAMES.hospital,"Visit Nico by the window",root.position+PLACES.nico]
	return [Plan.NAMES.hospital,"Ask Alma about the ward",root.position+PLACES.alma]

func show_page(who: String,game) -> void:
	game.hud.show_page("board",game.story.page(who))
	game.hud.nameplate.text = NAMES[who]
	game.hud.role.text = Plan.NAMES.hospital

func update_view(shop, delta: float) -> void:
	var game = shop.game
	var who: String = game.town.chatting
	linen.visible = game.story.ward.stocked
	for mode in lanterns:
		lanterns[mode].visible = game.story.ward.projection==mode
	if game.story.ward.projection=="ferry":
		response.scale = Vector3.ONE*(1.+REPLY_BOOST*Ferry.reply(game.world_time.seconds))
	turn(game,delta,who=="alma")
	patient.rest_ankle(delta,who=="nico")
	var to: Vector3 = game.actor.position-patient.global_position
	var yaw := clampf(atan2(to.x,to.z),-.19,.19) if to.length()<3.15 else 0.0
	patient.rotation.y = lerp_angle(patient.rotation.y,yaw,1.0-exp(-TURN*delta))
	if not Settings.reduced_motion:
		elapsed += delta
	for i in steam.size():
		var t := fmod(elapsed*DRAUGHT+float(i)/steam.size(),1.0)
		steam[i].position.y = 1.56+t*.92
		steam[i].scale = Vector3.ONE*maxf(.001,sin(t*PI))
	match who:
		"alma":
			var side := -1 if game.actor.position.x>root.position.x else 1
			focus(game,PLACES.alma,Vector3(2.36*side,2.5,3.51),Vector3.UP*1.17)
		"nico":
			if game.story.ward.memory:
				focus(game,PLACES.nico,Vector3(-3.29,2.24,3.53),Vector3(.73,1.31,-.11))
			else:
				focus(game,PLACES.nico,Vector3(-2.32,2.16,2.94),PATIENT_AIM)
		"kettle": focus(game,PLACES.kettle,Vector3(3.23,3.35,2.29),Vector3.UP*.91)
