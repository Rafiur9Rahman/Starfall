extends RefCounted
## Only public consequences cross this channel. A sale spends one signed
## lot at one counter. No relationship or player identity appears here.
const Plan := preload("res://room_3d/life_plan.gd")
const Paths := preload("res://room_3d/life_paths.gd")
const Diary := preload("res://room_3d/life_diary.gd")
const Goods := preload("res://room_3d/goods.gd")
const K := Paths.K
const Layout := Paths.Layout
const Iron := Color("333149")
const COPPER := Color("e59748")
const GOLD := Color("ffce67")
const MINT := Color("4bccc1")
const CREAM := Color("ffefd4")
const WINE := Color("ae3744")
const SHELVES := ["una","fenn","corin"]
const SHELF := Vector2(-11,-10.72)
const DISPLAY_WIDTH := 3.12
const BUY := "lot/"
const PUBLIC_FIELDS := 3
const REMEMBER := 2
const MAIL := 0
const AWNING := 1
var town
var _goods := {}
var _sail:Node3D
var _bell:Node3D
var _news := PackedInt32Array()

func build(scene) -> void:
	town = scene
	for id in SHELVES:
		var place:Vector2 = K.PLACES[Plan.JOBS[id].from]+SHELF
		town.stream.detail(place,"Counter stock",_shelf.bind(place,id))
	town.stream.detail(K.DRIFT,"Festival awning",_pier)
	town.stream.detail(K.MOSS,"Hollow bell",_bell_tree)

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
	root.position = Layout.base(K.DRIFT+Vector2(0.,10.))
	var k = town.kit
	var last := Vector3(-12.,4.,0.)
	for i in range(1,24):
		var p := Vector3(-12.+i,4.-.75*sin(PI*i/23.),0.)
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
	if is_instance_valid(_sail):
		_sail.visible = celebration()

func _show_stock(id:String) -> void:
	if not _goods.has(id):
		return
	var count := 0 if _news.is_empty() else _news[PUBLIC_FIELDS+SHELVES.find(id)]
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
