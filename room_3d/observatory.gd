extends "res://room_3d/civic_room.gd"
## The public portico is permanent. The dome behind it still streams.
const Chart := preload("res://room_3d/bent_oar.gd")
const ID := "museum"
const POINT := Plan.POINTS.museum
const PROMPT := {"safi":"Talk to Safi","wheel":"Turn the star wheel","oar":"Inspect the first ferry",
	"north_lens":"Look through the north lens","glass":"Study the harbour glass"}
const NAMES := {"safi":"Safi","oar":"Low Tide","north_lens":"North glass","glass":"Harbour glass"}
const PORCH := Vector3(5.85,4.71,3.61)
const LAPIS := Color("182044")
const SKY := Color("33567c")
const GILT := Color("e7a452")
const ICE := Color("66c9cf")
const VELVET := Color("492965")
const DEEP := Color("312552")
const WEATHERED := Color("b96445")
const STARLIGHT := Color("a7d6ff")
const ARM_LENGTH := 1.24
const RADIAL := 56
const DIAL := Vector3(0,1.91,-.28)
const SMOOTH := 1.78
var rock: Node3D
var ferry: Node3D
var hands: Node3D
var elapsed := 0.0

static func portico(town) -> void:
	var kit: Kit = town.kit
	var base: Vector3 = Plan.DOORS.museum
	var port := kit.group(town,"Museum steps",base)
	var body := kit.group(town,"Museum portico",base-Vector3.BACK*PORCH.z*.5)
	var door := Inn.Architecture.new()
	door.k = kit
	door._door(port)
	town._fade_light(door.door_spill)
	town.entries.shop_wall(town,body,PORCH,ID,door,base)
	town._footprint(body,PORCH)
	var cut := Inn.Architecture.INSIDE_LINTEL
	Inn.Architecture.wall_course(kit,port,Vector3(0,PORCH.y*.5,-PORCH.z*.5),PORCH,LAPIS,cut)
	for side in [-1,1]:
		var post := Vector3(side*2.49,0,-.11)
		kit.cyl(port,post+Vector3.UP*2.18,.31,.26,4.36,SKY)
		for y in [.24,.55,3.59,4.17]:
			kit.cyl(port,post+Vector3.UP*y,.36,.36,.13,Kit.GOLD)
		kit.star(port,Vector3(1.81*side,2.21,.19),.31,kit.mat(Chart.CHAMPAGNE,.1,.8),7)
		var strip := Vector3(1.82*side,1.77,.062)
		kit.box(port,strip,Vector3(.88,2.92,.093),VELVET)
		for end in [-1,1]:
			kit.box(port,strip+Vector3.UP*1.39*end,Vector3(.89,.046,.104),Kit.GOLD)
	kit.box(port,Vector3(0,4.57,-1.44),Vector3(6.38,.42,3.61),SKY,.091)
	kit.box(port,Vector3(0,4.44,-1.44),Vector3(6.41,.083,3.64),Kit.GOLD)
	kit.box(port,Vector3(0,3.79,.143),Vector3(5.81,.82,.23),GILT,.045)
	kit.box(port,Vector3(0,3.79,.26),Vector3(5.69,.71,.12),LAPIS)
	town._text(port,"OBSERVATORY MUSEUM",Vector3(0,3.79,.343),.0058,false)
	kit.box(port,Vector3(0,.027,1.07),Vector3(3.16,.04,1.81),Kit.GOLD)
	kit.box(port,Vector3(0,.049,1.07),Vector3(3.06,.033,1.68),VELVET)
	for x in [-1,0,1]:
		kit.star(port,Vector3(1.19*x,.069,1.08),.19,Kit.CREAM,6).rotation.x = -PI*.5
	town._pool(base+Vector3(0,3.26,1.21),STARLIGHT,2.0,5)
	town.sight.box(town,base+Vector3(0,3.88,-1.62),Vector3(6.38,1.67,4.04))
	kit.batch_town(port)

func build(shop,parent: Node3D) -> void:
	shell(shop,parent,ID,"UPPER GARDENS",LAPIS,SKY)
	_gallery()
	for n in sides.size():
		var side := sides[n]
		for x in [-5.67,0.0,5.67]:
			inn._window(side,x)
		k.batch(side)
		var sign_x := 2*n-1
		inn._window(back,sign_x*4.12)
		inn.architecture._lantern(back,sign_x*2.36,3.17)
		inn._lamp(root,Vector3(sign_x*5.18,3.8,-4.22),2.34,7.68,STARLIGHT)
		inn._lamp(root,Vector3(sign_x*5.39,3.34,2.74),1.88,7.6,Color("ffd7b8"))
		shop._chair(root,ID,Vector3(sign_x*7.86,0,4.79),sign_x)
	inn._lamp(root,Vector3(0,3.99,-3.91),2.67,7.91,Color("ffdfa2"))
	inn._lamp(root,Vector3(0,3.22,3.4),1.54,7.4,STARLIGHT)
	inn._rug(root,Vector3(0,0,3.08),Vector2(3.71,7.62),VELVET)
	_entry_desk(shop)
	_turntable(shop)
	_first_ferry(shop)
	_lens(shop)
	_fragment(shop)
	k.batch_town(back)

func _gallery() -> void:
	var room_width := Plan.SIZE.x
	var gallery := k.group(root,"Upper gallery")
	var depth := Plan.STAIR_HIGH+Plan.SIZE.y*.5
	k.box(gallery,Vector3(0,Plan.DECK*.5,Plan.STAIR_HIGH-depth*.5),Vector3(room_width,Plan.DECK,depth),DEEP)
	for strip in 12:
		var centre := Vector3(0,Plan.DECK,Plan.STAIR_HIGH-(strip+.5)*depth/12)
		k.box(gallery,centre,Vector3(room_width,.014,depth/12-.013),SKY if strip%2 else SKY.lightened(.07))
	var rise := Plan.DECK/Plan.STAIR_COUNT
	var tread := (Plan.STAIR_LOW-Plan.STAIR_HIGH)/Plan.STAIR_COUNT
	for step in Plan.STAIR_COUNT:
		var p := Vector3(0,rise*(step+1),Plan.STAIR_LOW-tread*(step+.5))
		k.box(gallery,p-Vector3.UP*rise*.5,Vector3(room_width,rise,tread),LAPIS)
		k.box(gallery,p,Vector3(room_width,.025,tread),SKY)
		k.box(gallery,p+Vector3.BACK*tread*.46,Vector3(room_width,.034,.035),GILT)
		k.box(gallery,p+Vector3.UP*.011,Vector3(3.59,.028,tread+.005),VELVET)
		for edge in [-1,1]:
			k.box(gallery,p+Vector3(1.68*edge,.028,0),Vector3(.049,.011,tread),Kit.GOLD)
	for side in [-1,1]:
		for i in range(2,9):
			var x: float = side*(i+.23)
			k.star(gallery,Vector3(x,Plan.DECK+.015,-3.37),.15,Kit.GOLD,4).rotation.x = -PI*.5
	k.batch_town(gallery)

func _entry_desk(shop) -> void:
	var desk := inn._table(root,POINT.safi,Vector3(4.27,.98,1.25))
	k.box(desk,Vector3.DOWN*.57,Vector3(4.07,.82,1.17),LAPIS,.04)
	for side in [-1,1]:
		k.star(desk,Vector3(side*1.58,-.5,.605),.24,Kit.GOLD,6)
		for i in 3:
			k.box(desk,Vector3(side*1.43,.065+i*.127,.063),Vector3(.84,.12,.61),[VELVET,SKY,WEATHERED][i],.021).rotation.y = .19*side*i
	inn.furniture._book(k,desk,k.mat(GILT,.45))
	shop.game.guild._mark(desk,"SAFI",Vector3(0,-.48,.61),1.38)
	k.batch(desk)
	staff(shop,ID,"safi",Resident.Role.LAMPLIGHTER,POINT.safi+Vector3(0,.2,-1.11))

func _ring(parent: Node3D, r: float, weight: float, tint, z := .0) -> void:
	for n in RADIAL:
		var a := TAU*n/RADIAL
		var b := TAU*(n+1)/RADIAL
		k.rod(parent,Vector3(r*cos(a),r*sin(a),z),Vector3(r*cos(b),r*sin(b),z),weight,tint,6)

func _turntable(shop) -> void:
	var stand := k.group(root,"Navigation instrument",POINT.wheel)
	inn._block(stand,Vector3(2.79,3.41,1.42))
	for layer in [[.12,1.21,.24,Inn.WALNUT],[.29,1.14,.1,GILT],[.48,.92,.32,Kit.INDIGO]]:
		k.cyl(stand,Vector3.UP*layer[0],layer[1],layer[1],layer[2],layer[3],32)
	var face := k.group(stand,"Dial",DIAL)
	k.cyl(face,Vector3.ZERO,1.47,1.47,.24,LAPIS,56).rotation.x=PI*.5
	_ring(face,1.46,.083,Kit.BRASS,.11)
	_ring(face,1.38,.03,Kit.GOLD,.14)
	for r in Chart.RADIUS:
		_ring(face,r*.00612,.012,ICE,.146)
	for i in 48:
		var spoke := Vector3.UP.rotated(Vector3.BACK,i*TAU/48)
		k.rod(face,spoke*1.345+Vector3.BACK*.144,spoke*(1.232 if i%4==0 else 1.291)+Vector3.BACK*.144,.014,Kit.GOLD,6)
	var pattern := k.group(face,"Bent Oar",Vector3(0,.17,.159))
	Chart.paint(k,pattern,1.21)
	shop.game.guild._mark(stand,"STAR WHEEL",Vector3(0,.35,1.237),2.35)
	k.batch(stand)
	hands = k.group(stand,"Calendar",DIAL+Vector3.BACK*.155)
	for i in 4:
		var v := Vector3.UP.rotated(Vector3.BACK,PI*.5*i)*1.45
		k.star(hands,v,.154,k.mat(Chart.FIREFLY,.1,.62),6)
	k.batch(hands)

func _first_ferry(shop) -> void:
	var top := inn._table(root,POINT.oar,Vector3(3.66,.83,1.79))
	k.box(top,Vector3.UP*.05,Vector3(3.54,.097,1.69),ICE,.036)
	shop.game.guild._mark(top,"LOW TIDE",Vector3(0,-.21,.928),1.96)
	k.batch(top)
	ferry = k.group(top,"The first ferry",Vector3.UP*.19)
	for rib in range(-6,7):
		var width := 1.25-.023*float(rib*rib)
		k.box(ferry,Vector3(rib*.23,.034+.005*float(rib*rib),0),Vector3(.235,.33,width),WEATHERED,.039)
		for side in [-1,1]:
			k.box(ferry,Vector3(rib*.23,.204+.005*float(rib*rib),width*.44*side),Vector3(.235,.116,.12),Kit.GOLD,.02)
	k.cyl(ferry,Vector3(-.33,1.03,0),.05,.037,1.86,Inn.OAK)
	k.box(ferry,Vector3(.18,1.25,0),Vector3(1.04,.99,.085),Kit.CREAM,.038)
	k.star(ferry,Vector3(.18,1.25,.067),.314,VELVET,6)
	k.box(ferry,Vector3(-.06,1.93,0),Vector3(.53,.21,.076),Kit.WINE)
	for i in [-1,1]:
		k.rod(ferry,Vector3(i*.32,.55,.39),Vector3(i*.99,-.08,.79),.04,Inn.WALNUT)
		k.ball(ferry,Vector3(i*.99,-.046,.79),Vector3(.214,.071,.07),Kit.GOLD,8).rotation.z = -.69*i
	k.batch_town(ferry)

func _lens(shop) -> void:
	var stand := k.group(root,"North glass",POINT.north_lens)
	inn._block(stand,Vector3(2.89,2.81,1.79))
	k.cyl(stand,Vector3.UP*.13,1.23,1.23,.26,Kit.INDIGO,32)
	var pivot := Vector3(0,1.77,0)
	for i in 3:
		var leg := Vector3.BACK.rotated(Vector3.UP,i*TAU/3)*.85
		k.rod(stand,leg+Vector3.UP*.21,pivot,.082,Inn.WALNUT)
		k.ball(stand,leg+Vector3.UP*.23,Vector3.ONE*.153,GILT,8)
	var stem := Vector3(.79,.41,-.33).normalized()*ARM_LENGTH
	k.rod(stand,pivot-stem,pivot+stem,.27,LAPIS,20)
	k.rod(stand,pivot-stem*1.22,pivot-stem,.13,Kit.GOLD,16)
	k.rod(stand,pivot+stem*.53,pivot+stem,.416,Kit.BRASS,24)
	k.rod(stand,pivot+stem,pivot+stem*1.04,.372,k.mat(ICE,.24,.58),24)
	for end in [-.92,-.32,.12,.51]:
		k.rod(stand,pivot+stem*end,pivot+stem*(end+.075),.318,Kit.GOLD,16)
	shop.game.guild._mark(stand,"NORTH GLASS",Vector3(0,.35,1.25),2.35)
	k.batch(stand)

func _fragment(shop) -> void:
	var plinth := k.group(root,"Fallen stone",POINT.glass)
	inn._block(plinth,Vector3(2.85,2.6,2.54))
	k.cyl(plinth,Vector3.UP*.53,1.47,1.15,1.06,LAPIS,12)
	k.cyl(plinth,Vector3.UP*1.06,1.21,1.21,.084,Kit.GOLD,12)
	k.cyl(plinth,Vector3.UP*1.128,1.17,1.17,.058,SKY,12)
	shop.game.guild._mark(plinth,"HARBOUR GLASS",Vector3(0,.65,1.35),2.87)
	k.batch(plinth)
	rock = k.group(plinth,"Harbour glass",Vector3.UP*1.98)
	var glass := k.mat(ICE,.3,.29)
	for i in range(-1,2):
		var crystal := k.group(rock,"Shard",Vector3(i*.34,-abs(i)*.26,.05*i))
		crystal.rotation.z = -.44*i
		k.cyl(crystal,Vector3.UP*.224,.41,.0,1.09,glass,5)
		k.cyl(crystal,Vector3.DOWN*.54,.0,.41,.45,SKY,5)
	k.batch(rock)

func guide(s) -> Array:
	if s.ward.charted and not s.ward.memory:
		return [Plan.NAMES.museum,"Visit Nico at Lantern Hospital",root.position+Plan.EXIT]
	return [Plan.NAMES.museum,"Explore the gallery" if s.ward.charted else "Try the star wheel upstairs",root.position+POINT.wheel]

func show_page(who: String,game) -> void:
	if who=="wheel":
		game.hud.choices.clear()
		game.hud.replies.hide()
		game.hud.sky_dial.begin(game.story.ward.charted)
		return
	game.hud.show_page("board",game.story.page(who))
	game.hud.nameplate.text = NAMES[who]
	game.hud.role.text = Plan.NAMES.museum

func update_view(shop,delta: float) -> void:
	var game = shop.game
	var who: String = game.town.chatting
	turn(game,delta,who=="safi")
	if not Settings.reduced_motion:
		elapsed += delta
		hands.rotation.z = .043*elapsed
		rock.rotation.y = .35*elapsed
		rock.position.y = 2.02+.068*sin(elapsed*SMOOTH)
		ferry.rotation.x = .047*sin(elapsed*SMOOTH)
		ferry.rotation.z = .036*sin(elapsed*1.19)
	match who:
		"safi":
			var side := -1 if game.actor.position.x>clerk.global_position.x else 1
			focus(game,POINT.safi,Vector3(2.48*side,2.4,3.32),Vector3.UP*1.17)
		"glass": focus(game,POINT.glass,Vector3(3.24,3.54,3.71),Vector3.UP*1.41)
		"oar": focus(game,POINT.oar,Vector3(2.21,2.91,3.64),Vector3.UP*1.24)
		"north_lens": focus(game,POINT.north_lens,Vector3(-2.24,2.95,3.78),Vector3.UP*1.17)
