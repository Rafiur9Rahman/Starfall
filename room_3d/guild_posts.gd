extends RefCounted
## Streamed Guild offices. Keep the counters and relay on the shoulder
## so the walking lane, the mail coach and the oven queue stay clear.
const Tin := preload("res://room_3d/blue_tin.gd")
const Orders := preload("res://room_3d/regional_orders.gd")
const Road := preload("res://room_3d/suncrest_route.gd")
const Kit := preload("res://room_3d/kit.gd")
const STAND := Road.COURT+Vector2(-3.22,-4.74)
const FACE := 0.
const DESK := Vector2(2.6,1.14)
const PIN := "Suncrest Guild"
const STEP := STAND+Vector2(0.,1.54)
const POST := Road.PINS[Tin.MEETING]+Vector2.RIGHT*(Road.TRACK_RADIUS+.28)
const TIMBER := Color("552e35")
const OAK := Color("ac5b34")
const WINE := Color("ab3c47")
const GOLD := Color("ffbf50")
const IVORY := Color("fff1c9")
const NAVY := Color("292040")
const VIOLET := Color("584391")
const CORN := Color("f78831")
const INK := Color("573931")
const BLUE := Color("1860aa")
const SKY := Color("62c8ea")
var town
var k:Kit
var desk := Road.ground(STAND)
var post := Road.ground(POST)
var _tin:Node3D
var offices := {}
var _goods:Array[Node3D] = []
var _badge:Label3D
var _state:Tin

func build(scene) -> void:
	town = scene
	k = town.kit
	var counter:StaticBody3D = town._block(town,Vector3(DESK.x,3.32,DESK.y))
	counter.position = desk
	counter.rotation.y = FACE
	town._block(town,Vector3(.42,2.95,.42),true).position = post
	town.stream.detail(STAND,"Suncrest guild counter",_stall)
	town.stream.detail(POST,"Bluebell relay",_relay)
	for city in Orders.BANNERS:
		var foot := Orders.stand(city)
		var world:Vector3 = town.Layout.base(foot)
		offices[Orders.code(city)] = world
		town._block(town,Vector3(DESK.x,3.32,DESK.y)).position = world
		if city not in town.Shops.Branch.TOWNS:
			town.stream.detail(foot,Orders.pin(city),_stall.bind(city))

func near(point:Vector3,reach_sq:float) -> String:
	for id in offices:
		if point.distance_squared_to(offices[id])<=reach_sq:
			return id
	return ""

func refresh(tin:Tin) -> void:
	_state = tin
	if not is_instance_valid(_tin):
		return
	_tin.visible = tin.stage>=Tin.Stage.RETURNED
	for i in _goods.size():
		_goods[i].visible = i<tin.loaves
	match tin.stage:
		Tin.Stage.OPEN: _badge.text = "OPEN"
		Tin.Stage.RESERVED: _badge.text = "RESERVED"
		Tin.Stage.RETURNED: _badge.text = "RETURNED"
		Tin.Stage.BAKED: _badge.text = "FRESH" if tin.loaves else "SOLD OUT"
		_: _badge.text = "EN ROUTE"

func _plaque(root:Node3D,where:Vector3,size:Vector2,text:String,pixel:float) -> Label3D:
	k.box(root,where,Vector3(size.x,size.y,.084),GOLD,.04)
	k.box(root,where+Vector3.BACK*.036,Vector3(size.x-.056,size.y-.056,.05),NAVY,.018)
	var label:Label3D = town._text(root,text,where+Vector3.BACK*.086,pixel,false)
	var width:float = label.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x
	label.pixel_size = minf(pixel,(size.x-.16)/width)
	label.modulate = IVORY
	return label

func _crest(root:Node3D,at:Vector3) -> void:
	var seal := k.group(root,"Guild seal",at)
	k.cyl(seal,Vector3.ZERO,.32,.32,.081,GOLD,8).rotation.x = PI*.5
	k.cyl(seal,Vector3.BACK*.044,.269,.269,.05,VIOLET,8).rotation.x = PI*.5
	k.star(seal,Vector3.BACK*.078,.215,GOLD)

func _relay(root:Node3D) -> void:
	root.position = post
	root.rotation.y = -PI*.5
	k.cyl(root,Vector3.UP*1.46,.138,.12,3.,TIMBER,8)
	k.cyl(root,Vector3.UP*.15,.26,.22,.38,NAVY,8)
	for y in [.35,1.09,1.54,2.65,2.86]:
		k.cyl(root,Vector3.UP*y,.157,.157,.075,GOLD,8)
	k.cyl(root,Vector3.UP*3.05,.27,.02,.36,VIOLET,8)
	k.ball(root,Vector3.UP*3.23,Vector3.ONE*.073,GOLD)
	_crest(root,Vector3(0,2.47,.157))
	_plaque(root,Vector3(0,1.94,.178),Vector2(1.77,.42),"GUILD RELAY",.0056)
	k.box(root,Vector3(0,1.32,.18),Vector3(.57,.41,.345),BLUE,.051)
	k.box(root,Vector3(0,1.53,.188),Vector3(.624,.069,.4),GOLD,.03)
	k.box(root,Vector3(0,1.37,.36),Vector3(.357,.048,.018),NAVY)
	k.star(root,Vector3(0,1.246,.359),.071,IVORY)
	for side in [-1,1]:
		k.rod(root,Vector3(0,1.51,.12),Vector3(side*.62,1.79,.12),.043,OAK)
		k.rod(root,Vector3(0,2.75,0),Vector3(0,2.75,side*.71),.041,GOLD)
		k.box(root,Vector3(0,2.38,side*.533),Vector3(.046,.69,.293),VIOLET)
		k.box(root,Vector3(0,2.12,side*.533),Vector3(.058,.045,.298),GOLD)
	k.batch_town(root)

func _stall(root:Node3D,city:="") -> void:
	var fabric:Color = Orders.BANNERS.get(city,VIOLET)
	root.position = desk if not city else offices[Orders.code(city)]
	root.rotation.y = FACE if not city else Orders.FACE
	k.box(root,Vector3(0,.48,.025),Vector3(2.48,.96,.97),TIMBER,.05)
	k.box(root,Vector3(0,1.71,-.435),Vector3(2.39,1.85,.145),TIMBER,.064)
	for i in 9:
		k.box(root,Vector3(.258*(i-4),.52,.52),Vector3(.242,.79,.039),OAK,.014)
	_crest(root,Vector3(0,.5,.565))
	k.box(root,Vector3(0,.976,.07),Vector3(2.69,.166,1.14),OAK,.046)
	k.box(root,Vector3(0,1.066,.137),Vector3(2.4,.025,.886),fabric)
	for side in [-1,1]:
		var x:float = side*1.205
		k.box(root,Vector3(x,1.46,-.251),Vector3(.146,2.93,.146),OAK)
		for y in [.17,1.15,2.58]:
			k.box(root,Vector3(x,y,-.251),Vector3(.2,.113,.2),GOLD,.02)
		k.rod(root,Vector3(x,2.25,-.24),Vector3(x,2.87,.73),.068,TIMBER)
		k.rod(root,Vector3(x,2.84,.7),Vector3(x,2.45,.7),.021,TIMBER)
		k.ball(root,Vector3(x,2.32,.7),Vector3(.123,.189,.123),k.lantern(Color("ffab41"),1.3))
		for y in [2.15,2.49]:
			k.cyl(root,Vector3(x,y,.7),.096,.096,.055,GOLD,8)
	for i in 9:
		var x := (i-4)*.33
		var colour := NAVY if i%2==0 else fabric
		k.box(root,Vector3(x,3.02,.11),Vector3(.331,.126,1.86),colour).rotation.x = .207
		k.box(root,Vector3(x,2.758,1.009),Vector3(.327,.248,.058),colour,.028)
		k.box(root,Vector3(x,2.666,1.014),Vector3(.32,.037,.064),GOLD)
	k.box(root,Vector3(0,3.22,-.79),Vector3(3.07,.118,.14),GOLD,.034)
	_plaque(root,Vector3(0,2.35,-.276),Vector2(2.12,.425),"GUILD OFFICE",.0066)
	for i in 2:
		var p := Vector3(-.774+.51*i,1.78-.04*(i%2),-.33)
		k.box(root,p,Vector3(.436,.567,.024),IVORY,.01).rotation.z = .077 if i%2 else -.062
		k.ball(root,p+Vector3(0,.188,.028),Vector3(.058,.054,.023),WINE)
		for j in 3:
			k.box(root,p+Vector3(0,.044-j*.073,.021),Vector3(.28-j*.04,.024,.012),INK)
	if city:
		_plaque(root,Vector3(.52,1.82,-.283),Vector2(1.01,.31),city,.0033)
		# A working desk. Closed ledgers, quill, wax stamp and rolled mail.
		for i in 3:
			var book := k.group(root,"Ledger",Vector3(-.72,1.14+.123*i,.19))
			book.rotation.y = [.16,-.093,.28][i]
			k.box(book,Vector3.ZERO,Vector3(.49,.112,.4),[TIMBER,fabric,WINE][i],.017)
			k.box(book,Vector3(0,0,.02),Vector3(.47,.073,.38),IVORY)
			k.box(book,Vector3(.08,0,.213),Vector3(.043,.116,.015),GOLD)
		k.cyl(root,Vector3(.77,1.19,.31),.11,.076,.2,NAVY,8)
		k.cyl(root,Vector3(.77,1.29,.31),.099,.099,.044,GOLD,8)
		k.rod(root,Vector3(.77,1.29,.31),Vector3(.981,1.74,.33),.018,GOLD)
		k.ball(root,Vector3(.933,1.632,.329),Vector3(.055,.19,.026),IVORY).rotation.z = -.47
		k.box(root,Vector3(0,1.1,.24),Vector3(.61,.025,.4),IVORY).rotation.y = -.21
		k.ball(root,Vector3(.13,1.126,.36),Vector3(.081,.019,.081),WINE,8)
		k.batch_town(root)
		return
	_badge = _plaque(root,Vector3(.523,1.814,-.283),Vector2(.966,.29),"RESERVED",.00335)
	k.batch_town(root)
	_tin = k.group(root,"Bess’s blue tin",Vector3(-.563,1.093,.215))
	_tin.rotation.y = .17
	vessel(k,_tin)
	_goods.clear()
	for i in Tin.BATCH:
		var loaf := k.group(root,"Fruit loaf",Vector3(.35+(i%2)*.406,1.18,.021+floori(i*.5)*.322))
		k.ball(loaf,Vector3.ZERO,Vector3(.207,.132,.152),CORN)
		for x in [-.08,.02,.12]:
			k.ball(loaf,Vector3(x,.111-2*x*x,0),Vector3(.02,.024,.085),IVORY,7).rotation.y = -.31
		k.batch_town(loaf)
		_goods.append(loaf)
	if _state:
		refresh(_state)

static func vessel(kit:Kit,parent:Node3D) -> void:
	kit.box(parent,Vector3.UP*.139,Vector3(.821,.27,.491),BLUE,.065)
	kit.box(parent,Vector3.UP*.28,Vector3(.866,.056,.54),GOLD,.03)
	kit.box(parent,Vector3.UP*.309,Vector3(.78,.027,.453),SKY,.015)
	kit.star(parent,Vector3(0,.148,.255),.099,GOLD)
	for side in [-1,1]:
		kit.box(parent,Vector3(.469*side,.253,0),Vector3(.134,.052,.18),GOLD,.022)
		for i in 3:
			kit.ball(parent,Vector3((.17+.058*i)*side,.142+i*.02,.244),Vector3(.017,.018,.012),IVORY,6)
	kit.batch_town(parent)
