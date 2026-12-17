extends RefCounted
## The Starling occupies its own indoor space. All seats have stable indices
## in the same chair list as the guild, including on a late joiner's machine.
const Inn := preload("res://room_3d/lodge_set.gd")
const Resident := preload("res://room_3d/resident.gd")
const Kit := preload("res://room_3d/kit.gd")
const ORIGIN := Vector3(-78,0,0)
const SIZE := Vector2(15,13)
const DOOR := Vector3(0,0,SIZE.y*.5)
const ENTRY := DOOR+Vector3.FORWARD*2.36
const BAR := Vector3(0,0,-4.12)
const HOST := Vector3(0,0,-5.26)
const GUEST := Vector3(2.02,0,-2.92)
const FIRE := Vector3(-5.12,0,-5.84)
const BOOK := Vector3(5.19,0,-5.33)
const POINTS := {"street":DOOR,"bar":BAR,"songs":BOOK,"fire":FIRE}
const PROMPTS := {"street":"Leave The Starling","bar":"Talk to the barkeep","songs":"Read the songbook","fire":"Warm up at the hearth","toma":"Talk to Toma"}
const REACH := 2.03
const WINE := Color("8f3044")
const BLUE := Color("273956")
const HONEY := Color("fdad47")
const GLASS := [Color("337869"),Color("a04538"),Color("e9a44f")]
const TABLE_X := 3.97
const TABLE_Z := 1.45
const SEAT_OFFSET := 1.62
var game
var k: Kit
var inn: Inn
var root: Node3D
var keeper := Resident.new()
var visitor := Resident.new()
var caption: Label3D
var seats: Array[Node3D] = []
var guest_block: StaticBody3D

func build(room) -> void:
	game = room
	k = game.kit
	inn = game.lodge.house
	root = k.group(room,"The Starling",ORIGIN)
	inn._floor(root,SIZE)
	inn._rug(root,Vector3(0,0,.92),Vector2(2.87,9.45),WINE)
	var rear := inn._wall(root,Vector3.FORWARD*SIZE.y*.5,0,SIZE.x,BLUE)
	var front := inn._wall(root,DOOR,PI,SIZE.x,Inn.PLASTER,true)
	var entrance := Inn.Architecture.new()
	entrance.k = k
	entrance._door(front)
	inn._block(front,Vector3(2*Inn.DOOR_HALF,Inn.DOOR_HEIGHT,.24),Vector3.ZERO,true)
	room.guild._mark(front,"LANTERN MARKET",Vector3(0,3.58,.24),3.23)
	room.guild._mark(rear,"THE STARLING",Vector3(0,3.78,.24),3.35)
	for side in [-1,1]:
		var wall := inn._wall(root,Vector3.RIGHT*side*SIZE.x*.5,-side*PI*.5,SIZE.y,WINE)
		for x in [-3.65,3.65]:
			inn._window(wall,x)
		inn._window(front,side*4.78)
		inn.architecture._lantern(wall,0,3.05)
		inn.architecture._lantern(rear,side*3.45,2.84)
		inn._lamp(root,Vector3(side*4,3.13,1.35),2.1,6.6)
		inn._lamp(root,Vector3(side*3.6,3.38,-3.8),1.96,6.2)
		k.batch(wall)
		_dining(side)
		var plant := k.group(root,"Fern",Vector3(side*6.73,0,5.68))
		inn.fixtures.plant(k,plant)
		inn._block(plant,Vector3(.74,1.56,.74))
		k.batch(plant)
	_bottles(rear)
	var hearth := k.group(rear,"Hearth",rear.to_local(ORIGIN+FIRE))
	var brickwork := Inn.Fixtures.new()
	brickwork.hearth(k,hearth)
	inn._block(hearth,Vector3(2.67,4.4,1.06))
	inn._lamp(root,FIRE+Vector3(0,1,.86),3.3,5.33,Color("ff8532"))
	inn._window(rear,BOOK.x)
	k.batch(front)
	k.batch(rear)
	var book := inn._table(root,BOOK,Vector3(2.16,.93,1.18))
	inn._ledger(book)
	room.guild._mark(book,"SONGBOOK",Vector3(0,.16,.58),1.72)
	_bar()
	inn._lamp(root,Vector3(0,3.3,4.1),1.6,6.5)
	root.hide()

func _bottles(wall: Node3D) -> void:
	for y in [1.28,2.04,2.8]:
		k.box(wall,Vector3(0,y,.27),Vector3(5.34,.095,.49),Inn.WALNUT,.026)
		for i in range(-7,8):
			if abs(i)<2 or i%4==0 or (y>2.7 and abs(i)<6):
				continue
			var at := Vector3(i*.34,y+.21,.29)
			var tint: Color = GLASS[posmod(i,GLASS.size())]
			k.cyl(wall,at,.094,.126,.32,tint,8)
			k.cyl(wall,at+Vector3.UP*.22,.05,.06,.16,tint,8)
			k.cyl(wall,at+Vector3.UP*.31,.061,.06,.05,HONEY,8)
		k.star(wall,Vector3(0,y+.33,.19),.21,Kit.GOLD,8)

func _mug(top: Node3D, at: Vector3) -> void:
	k.cyl(top,at+Vector3.UP*.14,.118,.102,.26,Inn.LINEN,10)
	k.cyl(top,at+Vector3.UP*.27,.098,.098,.01,Inn.WALNUT,10)
	k.ball(top,at+Vector3(.113,.14,0),Vector3(.052,.085,.036),Inn.GOLD,8)

func _dining(side: int) -> void:
	var centre := Vector3(side*TABLE_X,0,TABLE_Z)
	inn._rug(root,centre,Vector2(5.02,5.08),BLUE)
	var top := inn._table(root,centre,Vector3(1.68,.92,3.46))
	k.box(top,Vector3.UP*.01,Vector3(.52,.02,3.46),WINE)
	for end in [-1,1]:
		inn.furniture._candle(k,top,Vector3(0,0,end*.93),.49,k.mat(Inn.GOLD,.4))
		for across in [-1,1]:
			var plate := Vector3(across*.52,.025,end*.86)
			k.cyl(top,plate,.242,.224,.047,Inn.LINEN,12)
			k.ball(top,plate+Vector3.UP*.082,Vector3(.155,.094,.142),HONEY,9)
			_mug(top,plate+Vector3(0,0,end*.47))
			var seat := k.group(root,"Starling chair",centre+Vector3(across*SEAT_OFFSET,0,end*.86))
			seat.rotation.y = -across*PI*.5
			inn.furniture.chair(k,seat,false)
			inn._block(seat,Inn.Furniture.READING_SIZE)
			k.batch(seat)
			inn._shade(seat,Vector2(1.45,1.34))
			seat.set_meta(&"lodge_chair",true)
			seats.append(seat)
			game.chairs.append(seat)
	k.batch(top)

func _bar() -> void:
	var top := inn._table(root,BAR,Vector3(5.96,.99,1.23))
	k.box(top,Vector3(0,-.51,0),Vector3(5.76,.87,1.12),Inn.WALNUT,.04)
	for x in [-2.2,-1.1,0,1.1,2.2]:
		k.box(top,Vector3(x,-.5,.57),Vector3(.98,.65,.045),WINE,.024)
		k.star(top,Vector3(x,-.5,.61),.2,Inn.GOLD,8)
		_mug(top,Vector3(x,0,.17))
	k.batch(top)
	var platform := k.group(root,"Barkeep",HOST)
	k.box(platform,Vector3.UP*.12,Vector3(1.35,.24,1),Inn.OAK)
	inn._block(platform,Vector3(1.35,.24,1))
	platform.add_child(keeper)
	keeper.position.y = .24
	keeper.build(k,"barkeep",Resident.ROUTE_ROLES.find(Resident.Role.SEAMSTRESS))
	inn._block(keeper,Vector3(.7,1.65,.7))
	inn._lamp(root,BAR+Vector3(0,3,.52),2.62,6.4)
	root.add_child(visitor)
	visitor.build(k,"toma")
	visitor.show_bread(true)
	visitor.position = GUEST
	visitor.rotation.y = -2.3
	guest_block = inn._block(visitor,Vector3(.61,1.6,.61))
	caption = game.town._text(root,"",BAR+Vector3.UP*2.46,.0055,true)
	set_guest(false)

func set_guest(here: bool) -> void:
	visitor.visible = here
	guest_block.collision_layer = game.FURNITURE_LAYER if here else 0

func show_page(who: String) -> void:
	var page: Dictionary = game.story.page(who)
	match who:
		"bar":
			var welcome := "Early shift? " if game.world_time.hour()<12 else "Evening crowd’s coming in. " if game.world_time.hour()>=18 else "Lunch rush. "
			page.line = ("Hang your coat by the fire. " if game.town.raining else welcome)+page.line
		"songs":
			page.line = "Zella’s rehearsal notes   ·   Three taps, a pause, then everyone in.\nIn the margin, Rue has written ‘This IS my normal voice.’"
		"fire":
			page.line = "Five pairs of socks hang by the fire. One pair is still dripping." if game.town.raining else "The logs settle. Someone’s left a kettle warming for the next traveller."
	game.hud.show_page("board",page)
	game.hud.nameplate.text = {"bar":"Pip","fire":"Stone hearth","songs":"Songbook"}[who]
	game.hud.role.text = "The Starling"

func target(body) -> String:
	var p: Vector3 = body.actor.position-ORIGIN
	if visitor.visible and p.distance_to(GUEST)<REACH and p.distance_to(GUEST)<p.distance_to(BAR):
		return "toma"
	for key in POINTS:
		if p.distance_to(POINTS[key])<REACH:
			return key
	return "seat" if body.nearest_chair() else ""

func guide(story) -> Array:
	if visitor.visible and story.target()=="toma":
		return ["The Starling","Toma is at the bar",ORIGIN+GUEST]
	return ["The Starling","Step up to the bar",ORIGIN+BAR]

func update_view(delta: float) -> void:
	var who: String = game.town.chatting
	var visiting := visitor.visible
	var talking: bool = visiting and who.is_empty() and game.town.schedule.speaking()
	keeper.pose(delta,0,who=="bar" or (talking and game.town.schedule.replying()))
	keeper.rotation.y = lerp_angle(keeper.rotation.y,.75 if visiting and who!="bar" else 0.0,1.0-exp(-6*delta))
	if visiting:
		var to: Vector3 = game.actor.position-visitor.global_position
		visitor.rotation.y = lerp_angle(visitor.rotation.y,atan2(to.x,to.z) if to.length()<2.7 else -2.3,1.0-exp(-6*delta))
		visitor.pose(delta,0,who=="toma" or (talking and not game.town.schedule.replying()))
	caption.visible = talking
	if talking:
		caption.text = game.town.schedule.bar_exchange()
	if who not in ["bar","toma","songs","fire"]:
		return
	var point: Vector3 = ORIGIN+(GUEST if who=="toma" else HOST if who=="bar" else POINTS[who])
	var orbit = game.orbit
	orbit.lens.position = point+Vector3(2.14 if game.actor.position.x<point.x else -2.14,2.44,3.84)
	orbit.lens.look_at(point+Vector3.UP*.88)
	for wall in inn.walls:
		wall.visible = wall.to_local(orbit.lens.position).z>orbit.CUT_DISTANCE
	orbit._clear_view()
