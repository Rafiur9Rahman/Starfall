extends RefCounted
## Only public consequences cross this channel. A sale spends one signed
## lot at one counter. No relationship or player identity appears here.
const Plan := preload("res://room_3d/life_plan.gd")
const Paths := preload("res://room_3d/life_paths.gd")
const Diary := preload("res://room_3d/life_diary.gd")
const Goods := preload("res://room_3d/goods.gd")
const K := Paths.K
const Bakehouse := preload("res://room_3d/suncrest_village.gd")
const POSTING_INTERVAL := .5*Plan.H
const Layout := Paths.Layout
const Iron := Color("333149")
const COPPER := Color("e59748")
const GOLD := Color("ffce67")
const MINT := Color("4bccc1")
const CREAM := Color("ffefd4")
const WINE := Color("ae3744")
const SOLD_OUT := {"una":"fruit loaves","fenn":"iron skillets","corin":"courier bags"}
const SHELVES := ["una","fenn","corin"]
const CHIME_FOOT := Paths.CHIME+Vector2(.18,1.88)
const POLE := Color("683744")
const WATER := Color("147282")
const Branch := preload("res://room_3d/branch_sites.gd")
const FLAGS := 23
const BUNTING_TOP := 4.08
const SHELF := Vector2(-11,-10.72)
const DISPLAY_WIDTH := 3.12
const BUY := "lot/"
const PUBLIC_FIELDS := 3
const REMEMBER := 2
const MAIL := 0
const AWNING := 1
var town
var _goods := {}
var _labels := {}
var _envelope:Node3D
var _boards := {}
var _posting := -1
var _sail:Node3D
var _bell:Node3D
var _chime:Node3D
var _news := PackedInt32Array()

func build(scene) -> void:
	town = scene
	for id in SHELVES:
		var place:Vector2 = K.PLACES[Plan.JOBS[id].from]+SHELF
		town.stream.detail(place,"Counter stock",_shelf.bind(place,id))
	town.stream.detail(Bakehouse.BOARD,"Edie’s recipe",_recipe)
	town.stream.detail(K.DRIFT,"Festival awning",_pier)
	town.stream.detail(K.MOSS,"Hollow bell",_bell_tree)
	town._block(town,Vector3(.19,2.48,.19),true).position = Layout.base(CHIME_FOOT)
	town.stream.detail(CHIME_FOOT,"Glade chime",_hanger)

# A hand-written card on the existing bread board. The recipe and
# matching loaf are public, the choice of whom to share it with is private.
func _recipe(root:Node3D) -> void:
	_envelope = root
	var k = town.kit
	root.position = Paths.Road.ground(Bakehouse.BOARD)
	root.rotation.y = Bakehouse.OVEN_ANGLE
	k.box(root,Vector3(0.,.79,.58),Vector3(1.74,.4,.066),WINE,.035)
	k.box(root,Vector3(0.,.79,.615),Vector3(1.64,.32,.016),CREAM,.019)
	town._text(root,"Edie’s loaf",Vector3(0.,.793,.627),.0046,false).modulate = WINE
	# The folded paper rests against the flour sack, facing the courtyard.
	var letter:Node3D = k.group(root,"Recipe",Vector3(.56,1.193,.406))
	letter.rotation.x = -.27
	k.box(letter,Vector3.ZERO,Vector3(.505,.32,.04),CREAM,.009)
	for side in [-1,1]:
		k.rod(letter,Vector3(side*.239,.146,.03),Vector3(0.,-.038,.03),.012,COPPER)
	k.ball(letter,Vector3(0.,-.044,.029),Vector3(.062,.062,.028),WINE)
	k.batch_town(root)
	root.visible = letters()

# Clip a notice to each end of a carrier closure, using existing posts
# outside the walking lanes. Only the currently streamed boards exist.
func post(root:Node3D,city:String,other:String) -> void:
	for works in Plan.REPAIR_HOURS:
		var road:int = works[0]
		var ends:Array = K.ENDPOINTS[road]
		if city not in ends or other not in ends:
			continue
		var k = town.kit
		var board:Node3D = k.group(root,"Road works",Vector3.UP*1.43)
		for side in [-1.,1.]:
			var face:Node3D = k.group(board,"Notice",Vector3.BACK*side*.16)
			face.rotation.y = 0. if side>0. else PI
			k.box(face,Vector3.ZERO,Vector3(3.82,1.04,.086),GOLD,.052)
			k.box(face,Vector3.BACK*.043,Vector3(3.7,.946,.04),WINE,.018)
			var opens := Plan.stamp(works[2]*Plan.H)
			town._text(face,"Freight from "+opens,Vector3(0.,.198,.076),.0067,false)
			town._text(face,"Walkers welcome",Vector3(0.,-.205,.076),.0057,false).modulate = GOLD
		k.batch_town(board)
		_boards[board] = road
		board.tree_exiting.connect(_retire_post.bind(board),CONNECT_ONE_SHOT)
		board.visible = Plan.works(town.get_parent().world_time.elapsed_seconds())[0]==road
		return

func _retire_post(board:Node3D) -> void:
	_boards.erase(board)

func clock(now:float) -> void:
	# All work parties start and end on the hour or half hour. This
	# includes the midnight rollover even for a guest with no timetable.
	var current := floori(now/POSTING_INTERVAL)
	if _posting==current:
		return
	_posting = current
	var closed:int = Plan.works(now)[0]
	for board in _boards:
		board.visible = _boards[board]==closed
	_update_daily()

func _update_daily() -> void:
	if is_instance_valid(_sail):
		_sail.visible = celebration()
	if is_instance_valid(_envelope):
		_envelope.visible = letters()

func _hanger(root:Node3D) -> void:
	_chime = root
	root.position = Layout.base(CHIME_FOOT)
	var k = town.kit
	var p := Vector3.UP*2.41
	k.cyl(root,p*.5,.125,.076,p.y,POLE,8)
	for height in [.19,1.1,1.92,2.33]:
		k.cyl(root,Vector3.UP*height,.124,.127,.081,COPPER,8)
	k.ball(root,p,Vector3.ONE*.126,GOLD)
	k.rod(root,p+Vector3.BACK*.25,p+Vector3.FORWARD*.86,.072,POLE,8)
	k.rod(root,p+Vector3.DOWN*.54,p+Vector3.FORWARD*.52,.046,POLE,6)
	var bell := p+Vector3.FORWARD*.66
	k.rod(root,bell,bell+Vector3.DOWN*.36,.026,Iron,6)
	k.cyl(root,bell+Vector3.DOWN*.49,.235,.12,.42,GOLD,12)
	k.cyl(root,bell+Vector3.DOWN*.71,.316,.216,.102,COPPER,12)
	k.ball(root,bell+Vector3.DOWN*.82,Vector3.ONE*.08,Iron)
	k.rod(root,bell+Vector3.DOWN*.85,bell+Vector3.DOWN*1.17,.018,CREAM,6)
	k.cyl(root,bell+Vector3.DOWN*1.28,.038,.112,.23,WINE,6)
	for i in 3:
		k.box(root,Vector3(0,1.7-i*.15,.2+.04*i),Vector3(.027,.25,.32),[MINT,CREAM,WINE][i],.007).rotation.x = i*.22
	k.batch_town(root)

func _bell_tree(root:Node3D) -> void:
	_bell = root
	root.position = Layout.base(K.MOSS+Vector2(-11.,-10.))
	var k = town.kit
	var p := Vector3(0,3.53,0.)
	k.rod(root,p,p+Vector3.UP*1.54,.053,COPPER)
	k.rod(root,p+Vector3.LEFT*.91+Vector3.UP*1.39,p+Vector3.RIGHT*.91+Vector3.UP*1.39,.056,COPPER)
	k.cyl(root,p+Vector3.UP*.98,.453,.21,.81,GOLD)
	k.ball(root,p+Vector3.UP*.53,Vector3.ONE*.131,WINE)
	k.box(root,p+Vector3.UP*.23,Vector3(2.7,.5,.14),WINE,.03)
	town._text(root,"For Fenn",p+Vector3(0,.23,.084),.0062,false)
	k.batch_town(root)
	_bell.visible = remembered()

func remembered() -> bool:
	return not _news.is_empty() and _news[REMEMBER]>0

func _shelf(root:Node3D,place:Vector2,id:String) -> void:
	var k = town.kit
	root.position = Layout.base(place)+Vector3.UP*1.13
	k.box(root,Vector3.ZERO,Vector3(DISPLAY_WIDTH,.045,.99),CREAM,.015)
	k.box(root,Vector3(0.,-.172,.526),Vector3(DISPLAY_WIDTH,.35,.065),WINE,.022)
	k.box(root,Vector3(0.,-.309,.567),Vector3(DISPLAY_WIDTH,.037,.019),GOLD)
	_labels[id] = town._text(root,"",Vector3(0.,-.172,.568),.0048,false)
	var pile := []
	var count:int = Plan.STOCK[id][2]
	for i in count:
		var item:Node3D = k.group(root,"For sale",Vector3((i-(count-1)*.5)*.7,0.,-.16))
		match id:
			"fenn":
				k.cyl(item,Vector3.UP*.1,.234,.268,.13,Iron)
				k.cyl(item,Vector3.UP*.15,.264,.264,.028,COPPER)
				k.rod(item,Vector3(0,.09,.16),Vector3(.14,.16,.5),.052,Iron)
			"una":
				k.ball(item,Vector3.UP*.15,Vector3(.304,.154,.22),Color("cd6332"))
				for dx in [-.14,0.,.14]:
					k.ball(item,Vector3(dx,.268,0.),Vector3(.04,.026,.116),GOLD,8)
			"corin":
				k.box(item,Vector3.UP*.223,Vector3(.54,.44,.29),WINE,.05)
				k.box(item,Vector3.UP*.374,Vector3(.55,.15,.32),COPPER,.02)
				k.box(item,Vector3(0.,.301,.164),Vector3(.095,.127,.03),GOLD)
		k.batch_town(item)
		pile.append(item)
	_goods[id] = pile
	_show_stock(id)

func _pier(root:Node3D) -> void:
	_sail = root
	root.position = Layout.base(K.DRIFT+Branch.WEST_LIGHT)
	var k = town.kit
	# The two existing lamps carry the ridge line. A scalloped two-colour
	# canvas hangs over the bench only after the fitting succeeds.
	var span := Branch.EAST_LIGHT-Branch.WEST_LIGHT
	var end_post := Vector3(span.x,0.,span.y)
	for pole:Vector3 in [Vector3.ZERO,end_post]:
		k.cyl(root,pole+Vector3.UP*3.8,.042,.038,.63,COPPER,8)
		k.ball(root,pole+Vector3.UP*BUNTING_TOP,Vector3.ONE*.09,GOLD)
	var left := Vector3.UP*3.52
	var right := left+Vector3.RIGHT*5.8
	k.rod(root,left,right,.044,POLE,8)
	k.rod(root,left+Vector3.UP*.55,right,.023,Iron,6)
	for i in 12:
		var rib := left+Vector3.RIGHT*(.24+i*.48)
		var tint:Color = [WATER,MINT,WATER,CREAM,WINE,COPPER][i%6]
		for s:float in [-1.,1.]:
			var end := rib+Vector3(0.,-.49,s*.98)
			k.box(root,(rib+end)*.5,Vector3(.485,.041,1.12),tint,.01).rotation.x = s*.464
			k.ball(root,end,Vector3(.245,.16,.04),tint,8)
			k.ball(root,end+Vector3.DOWN*.14,Vector3(.04,.05,.04),GOLD,6)
	var last := Vector3.UP*BUNTING_TOP
	for i in range(1,FLAGS+1):
		var t := float(i)/FLAGS
		var p := end_post*t+Vector3.UP*(BUNTING_TOP-.75*sin(PI*t))
		var colour:Color = [MINT,GOLD,WINE,CREAM][i%4]
		k.rod(root,last,p,.021,Iron)
		if i%4==0:
			k.ball(root,p-Vector3.UP*.33,Vector3(.223,.34,.223),k.lantern(GOLD,1.28))
			k.cyl(root,p-Vector3.UP*.67,.079,.112,.099,COPPER)
		else:
			k.cyl(root,(p+last)*.5-Vector3.UP*.236,.03,.41,.51,colour,4).scale.z = .12
		last = p
	k.batch_town(root)
	root.visible = celebration()

static func _day(at:float) -> int:
	return floori(at/Plan.D)+1 if at>0. else 0

func refresh(table) -> void:
	var news := PackedInt32Array([_day(table.people.rue.last_visit),_day(table.people.lark.met_at),_day(table.people.fenn.care.death)])
	for id in SHELVES:
		news.append(table.people[Plan.STOCK[id][0]].stock)
	receive(news)

func pack() -> PackedInt32Array:
	return _news

func receive(news:PackedInt32Array) -> void:
	if news.size()!=PUBLIC_FIELDS+SHELVES.size():
		return
	for i in PUBLIC_FIELDS:
		if news[i]<0:
			return
	for i in SHELVES.size():
		if news[PUBLIC_FIELDS+i]<0 or news[PUBLIC_FIELDS+i]>Plan.STOCK[SHELVES[i]][2]:
			return
	_news = news.duplicate()
	for id in SHELVES:
		_show_stock(id)
	if is_instance_valid(_bell):
		_bell.visible = remembered()
	_update_daily()

# Branch boards read the public shipment, including on guests. This
# never quotes a price, reserves a unit or reveals a personal reason.
# The market keeper remains the only person who can sell from the lot.
func market_note(city:String) -> String:
	for id:String in SHELVES:
		if Plan.JOBS[id].from!=city:
			continue
		if _news.is_empty():
			return "Market   ·   Awaiting news"
		var count := on_shelf(id)
		if count<=0:
			return "Market   ·   Due from "+Plan.STOCK[id][0].capitalize()
		var item:Dictionary = Goods.ITEMS[Plan.STOCK[id][1]]
		return "Market   ·   %s × %d"%[item.name,count]
	return ""

func on_shelf(id:String) -> int:
	return 0 if _news.is_empty() or id not in SHELVES else _news[PUBLIC_FIELDS+SHELVES.find(id)]

func _show_stock(id:String) -> void:
	if not _goods.has(id):
		return
	var count := on_shelf(id)
	if is_instance_valid(_labels[id]):
		var item:Dictionary = Goods.ITEMS[Plan.STOCK[id][1]]
		var line:String = "Due from "+Plan.STOCK[id][0].capitalize()
		if count>0:
			line = "%s  ·  %s"%[item.name,Plan.Money.amount(item.buy)]
		if _labels[id].text!=line:
			_labels[id].text = line
	var art:Array = _goods[id]
	for i in art.size():
		if is_instance_valid(art[i]):
			art[i].visible = i<count

func letters() -> bool:
	return not _news.is_empty() and _news[MAIL]==town.get_parent().world_time.day

func celebration() -> bool:
	return not _news.is_empty() and _news[AWNING]==town.get_parent().world_time.day

static func stall(d:Diary) -> String:
	return Plan.BELL if d.who==Plan.NURSERY and d.choice=="cover" else d.who

static func at_counter(d:Diary,now:float) -> bool:
	var hour := fposmod(now,Plan.D)/Plan.H
	return stall(d) in SHELVES and d.stage in [Diary.WORK,Diary.FINISH] and hour>=Plan.OPEN_COUNTER and hour<Plan.CLOSE_COUNTER

static func offer(d:Diary,story,table) -> Array:
	if not at_counter(d,table.now):
		return []
	var source:Diary = table.people[Plan.STOCK[stall(d)][0]]
	if source.stock<=0:
		return []
	var id:String = Plan.STOCK[stall(d)][1]
	var item:Dictionary = Goods.ITEMS[id]
	var price:int = item.buy
	return [BUY+d.who+"/%d/%d"%[source.wages,source.stock],
			"%s   ·   %s   (%d left)"%[item.name,Plan.Money.amount(price),source.stock],
			story.coins>=price and Goods.can_add(story,id)]

func buy(d:Diary,action:String,story,table) -> String:
	var quote := offer(d,story,table)
	if quote.is_empty() or quote[0]!=action:
		return "That lot has changed. Check the counter."
	if not quote[2]:
		return "Check your purse and Item Box."
	var seller:Diary = table.people[Plan.STOCK[stall(d)][0]]
	var id:String = Plan.STOCK[stall(d)][1]
	var item:Dictionary = Goods.ITEMS[id]
	if d.money>Plan.Money.MAXIMUM-item.buy:
		return "The till is full."
	story.coins -= item.buy
	story.bag[id] = story.bag.get(id,0)+1
	d.money += item.buy
	seller.stock -= 1
	refresh(table)
	return "Bought %s   ·   −%s"%[item.name,Plan.Money.amount(item.buy)]
