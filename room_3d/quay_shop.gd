extends RefCounted
## Static shop fittings are painted and batched while loading. A shelf
## holds twelve separately visible units, a tag per bay and one door sign.
const Walk := preload("res://room_3d/quay_walk.gd")
const Ledger := preload("res://room_3d/quay_ledger.gd")
const Kit := preload("res://room_3d/kit.gd")
const Inn := preload("res://room_3d/lodge_set.gd")
const Pots := preload("res://room_3d/fixtures.gd")
const Front := preload("res://room_3d/quay_front.gd")
const TEAL := Front.TEAL
const RED := Front.RED
const AMBER := Front.HONEY
const NAVY := Front.NIGHT
const OAT := Color("e6ae64")
const PINE := Color("378560")
const ROPE := Color("e69c5f")
const OAK := Color("ab5134")
const INK := Color("391e36")
const SAND := Color("fff5cd")
const SKY := Color("72cacf")
const NAME := {"rings":"RINGS","biscuit":"HONEY","nuts":"NUTS","shell":"SHELLS"}
const DEPTH := 1.19
const DESK_TOP := 1.05
const BAY := 1.36
const RAIL := .19
const ROOM_HEIGHT := 2.44
var game
var inn: Inn
var k: Kit
var stock := {}
var tags := {}
var board: Label3D
var tray: Node3D
var rack_label: Label3D
var vapour := []

func build(host, root: Node3D) -> void:
	game = host
	k = game.kit
	inn = game.lodge.house
	_room(root)
	_register(_bench(root,Walk.DESK,"The till",2.64,1.66,TEAL))
	_dryer(_bench(root,Walk.RACK,"The rack",2.85,ROOM_HEIGHT,RED))
	_cabinet(_bench(root,Walk.SHELF,"Stock",2.85,ROOM_HEIGHT,TEAL))

func _room(root: Node3D) -> void:
	inn._floor(root,Walk.SIZE)
	inn._rug(root,Vector3(0,0,2.11),Vector2(2.27,5.21),TEAL)
	inn._rug(root,Vector3(0,0,-2.64),Vector2(7.22,1.83),RED)
	var front := inn._wall(root,Walk.EXIT,PI,Walk.SIZE.x,TEAL,true,false,Front.HALF)
	var arch := Front.StoreDoor.new()
	arch.k = k
	arch._door(front)
	game.town.entries.room_door(Walk.ID,inn,front,arch,Front.GATE)
	game.guild._mark(front,"SOUTH QUAY",Vector3(0,3.56,.24),2.96)
	var rear := inn._wall(root,-Walk.EXIT,0,Walk.SIZE.x,NAVY)
	inn._window(rear,0.)
	for side in [-1,1]:
		inn._window(front,side*3.73)
		inn.architecture._lantern(front,side*2.22,2.71)
		inn.architecture._lantern(rear,side*1.97,2.83)
		var wall := inn._wall(root,Vector3.RIGHT*side*Walk.SIZE.x*.5,-side*PI*.5,Walk.SIZE.y,Inn.PLASTER)
		inn._window(wall,-side*1.94)
		inn._window(wall,side*1.94)
		inn.architecture._lantern(wall,.0,2.76)
		_pennant(wall,Vector3(0,3.93,.21),1.75,side)
		k.batch(wall)
		var pot := k.group(root,"Bay laurel",Vector3(side*5.03,0,3.82))
		inn._block(pot,Vector3(.91,1.91,.91))
		Pots.new().plant(k,pot)
		k.batch_town(pot)
		inn._shade(pot,Vector2(1.71,1.71))
		_pantry(rear,side)
		inn._lamp(root,Vector3(3.4*side,3.58,1.41),1.58,6.54,Color("ffda89"))
	inn._lamp(root,Vector3(-2.74,3.21,-2.37),1.57,5.8,Color("ffac5c"))
	inn._lamp(root,Vector3(.56,3.06,-3.03),1.47,5.87,Color("a1dafa"))
	k.batch(rear)
	k.batch(front)

func _pennant(parent: Node3D, centre: Vector3, span: float, side: int) -> void:
	var from := centre-Vector3.RIGHT*span
	for i in 7:
		var fraction := (i+1.)/8.
		var to := centre+Vector3(span*(2.*fraction-1.),-.35*sin(fraction*PI),0)
		k.rod(parent,from,to,.019,ROPE,6)
		k.box(parent,to+Vector3.DOWN*.13,Vector3(.198,.198,.017),[TEAL,RED,OAT,NAVY][(i+side)%4]).rotation.z=PI*.25
		from = to
	k.rod(parent,from,centre+Vector3.RIGHT*span,.019,ROPE,6)

func _pantry(rear: Node3D, side: int) -> void:
	var at := Vector3(side*3.77,0,.56)
	var cabinet := k.group(rear,"Storage tins",at)
	inn._block(cabinet,Vector3(2.86,3.1,.86))
	k.box(cabinet,Vector3.UP*1.5,Vector3(2.76,3.0,.52),TEAL,.049)
	for x in [-1.37,1.37]:
		k.box(cabinet,Vector3(x,1.51,.16),Vector3(.11,3.07,.72),k.WOOD)
	for i in 3:
		var x := (i-1)*.86
		k.box(cabinet,Vector3(x,.55,.35),Vector3(.82,.84,.21),OAK,.065)
		k.box(cabinet,Vector3(x,.55,.46),Vector3(.66,.68,.06),k.WOOD,.037)
		k.ball(cabinet,Vector3(x+.23,.62,.52),Vector3.ONE*.068,k.GOLD)
	for i in 4:
		var y := 1.03+i*.66
		k.box(cabinet,Vector3(0,y,.11),Vector3(2.98,.11,.87),k.DARK)
		k.box(cabinet,Vector3(0,y+.011,.56),Vector3(2.95,.043,.035),k.BRASS)
		if i==3:
			break
		for j in 6:
			var centre := Vector3((j-2.5)*.403,y+.06,.33)
			var h := .34+.066*((j+i)%3)
			k.cyl(cabinet,centre+Vector3.UP*h*.5,.154,.154,h,[RED,NAVY,OAT,PINE,INK][(i*side+j)%5],8)
			k.cyl(cabinet,centre+Vector3.UP*h,.163,.164,.058,k.BRASS,8)
			k.box(cabinet,centre+Vector3(0,h*.5,.141),Vector3(.163,.139,.021),SAND)
	for x in [-.85,0.,.85]:
		k.box(cabinet,Vector3(x,3.49,.174),Vector3(.51,.51,.084),k.BRASS).rotation.z=PI*.25
		k.box(cabinet,Vector3(x,3.49,.218),Vector3(.44,.44,.063),RED if side<0 else TEAL).rotation.z=PI*.25
		k.star(cabinet,Vector3(x,3.49,.26),.191,SAND,6)
	k.batch_town(cabinet)

func _bench(parent: Node3D, at: Vector3, title: String, width: float, height: float, paint: Color) -> Node3D:
	var root := k.group(parent,title,at)
	inn._block(root,Vector3(width,height,DEPTH))
	inn._shade(root,Vector2(width+.5,DEPTH+.48))
	var base := DESK_TOP if at==Walk.DESK else .55
	k.box(root,Vector3.UP*base*.5,Vector3(width-.12,base,DEPTH-.12),paint,.046)
	for y in [.12,base-.13,base]:
		k.box(root,Vector3.UP*y,Vector3(width,.09,DEPTH),k.WOOD if y==base else k.BRASS,.026)
	for i in [-1,0,1]:
		var x: float = i*(width-.13)/3.
		k.box(root,Vector3(x,base*.5,DEPTH*.5-.04),Vector3(width*.28,base-.34,.066),INK,.03)
		k.box(root,Vector3(x,base*.5+.017,DEPTH*.5-.005),Vector3(.29,.065,.065),k.GOLD)
	for s in [-1,1]:
		k.box(root,Vector3(s*(width*.5-.12),base*.5,0),Vector3(.13,base,DEPTH-.049),k.DARK,.027)
	return root

func _register(root: Node3D) -> void:
	var at := Vector3(.49,DESK_TOP+.065,-.051)
	k.box(root,at+Vector3.UP*.11,Vector3(.91,.214,.61),k.WOOD,.052)
	k.box(root,at+Vector3.UP*.27,Vector3(.82,.24,.53),k.BRASS,.048)
	k.box(root,at+Vector3(0,.414,-.124),Vector3(.73,.308,.23),k.GOLD,.079)
	k.box(root,at+Vector3(0,.462,.013),Vector3(.595,.119,.066),NAVY)
	k.box(root,at+Vector3(0,.079,.307),Vector3(.72,.13,.04),OAK,.022)
	k.box(root,at+Vector3(0,.075,.349),Vector3(.33,.051,.051),k.GOLD,.012)
	for i in range(-3,4):
		for j in 2:
			k.cyl(root,at+Vector3(i*.096,.4,.07+.103*j),.036,.038,.062,SAND if j==0 else INK,8)
	var bell := Vector3(-.62,DESK_TOP+.059,.2)
	k.cyl(root,bell,.223,.206,.08,NAVY)
	k.ball(root,bell+Vector3.UP*.086,Vector3(.191,.166,.191),k.mat(k.GOLD,.47))
	k.cyl(root,bell+Vector3.UP*.268,.026,.038,.103,k.GOLD)
	k.ball(root,bell+Vector3.UP*.328,Vector3(.084,.027,.084),RED)
	for i in 3:
		k.box(root,Vector3(-.664,DESK_TOP+.093+i*.075,-.213),Vector3(.48,.066,.292),[PINE,SAND,RED][i],.017).rotation.y=.08*i
	# Keep the sign above the register, clear of a shopper on the mat.
	var plank := Vector3(0,2.10,-.421)
	for side in [-1,1]:
		k.cyl(root,Vector3(side*.66,1.485,plank.z),.03,.062,.852,k.BRASS,8)
		k.cyl(root,Vector3(side*.66,1.12,plank.z),.109,.128,.075,k.GOLD,8)
	k.box(root,plank,Vector3(1.56,.5,.112),k.GOLD,.049)
	k.box(root,plank+Vector3.BACK*.056,Vector3(1.49,.44,.063),NAVY,.028)
	board = game.town._text(root,"CLOSED",plank+Vector3.BACK*.103,.005,false)
	k.batch_town(root)

func _frame(root: Node3D, title: String, paint: Color) -> void:
	k.box(root,Vector3(0,1.48,-.45),Vector3(2.81,1.88,.18),paint)
	for s in [-1,1]:
		k.box(root,Vector3(s*1.352,1.48,.097),Vector3(.119,1.91,1.01),k.WOOD,.021)
		k.box(root,Vector3(s*1.352,1.52,.61),Vector3(.115,1.89,.051),k.BRASS,.012)
	k.box(root,Vector3(0,2.42,0),Vector3(2.94,.157,1.25),k.DARK,.028)
	k.box(root,Vector3(0,2.5,0),Vector3(2.98,.057,1.28),k.BRASS)
	var centre := Vector3(0,2.218,.683)
	k.box(root,centre,Vector3(2.21,.36,.11),k.GOLD,.03)
	k.box(root,centre+Vector3.BACK*.054,Vector3(2.15,.307,.06),NAVY,.017)
	game.town._text(root,title,centre+Vector3.BACK*.094,.00404,false)

func _cabinet(root: Node3D) -> void:
	_frame(root,"SHELF",NAVY)
	k.box(root,Vector3(0,1.46,.053),Vector3(.094,1.86,1.07),k.WOOD)
	k.box(root,Vector3(0,1.42,.071),Vector3(2.68,.091,1.04),k.WOOD)
	for i in Ledger.TAGS.size():
		var id: String = Ledger.TAGS.keys()[i]
		var centre := Vector3(BAY*(i%2-.5),1.484 if i<2 else .62,.168)
		var edge := centre+Vector3(0,-.009,.477)
		k.box(root,edge,Vector3(BAY-.102,RAIL,.088),k.BRASS,.012)
		k.box(root,edge+Vector3.BACK*.049,Vector3(BAY-.132,RAIL-.02,.027),NAVY)
		tags[id] = game.town._text(root,NAME[id],edge+Vector3.BACK*.079,.00279,false)
	k.batch_town(root)
	for i in Ledger.TAGS.size():
		var id: String = Ledger.TAGS.keys()[i]
		stock[id] = []
		for j in Ledger.CAPACITY:
			var at := Vector3(BAY*(i%2-.5)+[0.,-.377,.377][j],1.484 if i<2 else .62,.388)
			var unit := k.group(root,NAME[id],at)
			match id:
				"rings":
					_packet(unit)
				"nuts":
					k.cyl(unit,Vector3.UP*.24,.109,.161,.42,SAND,8)
					k.cyl(unit,Vector3.UP*.28,.148,.161,.122,TEAL,8)
					for x in [-1,0,1]:
						k.ball(unit,Vector3(.083*x,.46+.033*(1-absf(x)),.066*cos(x*TAU/3.)),Vector3.ONE*.071,OAT)
				"biscuit":
					for n in 5:
						var middle := Vector3.UP*(.061+.073*n)
						k.cyl(unit,middle,.166,.166,.082,AMBER,10)
						k.cyl(unit,middle,.17,.171,.028,OAK,10)
					k.box(unit,Vector3.UP*.202,Vector3(.038,.398,.358),RED)
				"shell":
					k.ball(unit,Vector3.UP*.132,Vector3(.135,.116,.134),OAT)
					for n in range(-2,3):
						k.ball(unit,Vector3(n*.051,.243,.053),Vector3(.041,.174,.062),SAND if n%2 else Color("ed9987")).rotation.z=-.212*n
			k.batch_town(unit)
			unit.hide()
			stock[id].append(unit)

func _packet(unit: Node3D) -> void:
	k.box(unit,Vector3.UP*.247,Vector3(.311,.442,.203),OAT,.021)
	k.box(unit,Vector3.UP*.478,Vector3(.323,.084,.182),SAND,.018)
	k.box(unit,Vector3.UP*.271,Vector3(.329,.266,.216),RED,.021)
	k.cyl(unit,Vector3(0,.284,.112),.114,.114,.034,k.GOLD,16).rotation.x=PI*.5
	k.cyl(unit,Vector3(0,.284,.126),.044,.044,.024,k.WOOD,12).rotation.x=PI*.5
	k.ball(unit,Vector3(.073,.385,.113),Vector3(.064,.032,.018),PINE).rotation.z=.38

func parcel(model) -> Node3D:
	var bag := k.group(model,"Packed lunch")
	_packet(bag)
	bag.scale = Vector3.ONE*.84
	k.batch_town(bag)
	return bag

func _dryer(root: Node3D) -> void:
	_frame(root,"DRYING RACK",INK)
	inn._lamp(root,Vector3(0,1.42,.67),.92,2.64,Color("ff7428"))
	for i in range(-3,4):
		k.cyl(root,Vector3(.336*i,.84,.08),.13,.098,.39,k.mat(AMBER,.1,1.52),8)
	for h in [.71,.86,1.03]:
		k.box(root,Vector3(0,h,.396),Vector3(2.62,.058,.064),k.WOOD)
	for h in [1.16,1.77]:
		k.box(root,Vector3(0,h,.074),Vector3(2.62,.071,.96),k.BRASS)
		for n in range(-6,7):
			k.box(root,Vector3(.198*n,h+.036,.084),Vector3(.058,.044,.95),k.GOLD)
		k.box(root,Vector3(0,h,.581),Vector3(1.08,.073,.096),k.WOOD)
	for i in range(-5,6):
		k.cyl(root,Vector3(.217*i,2.08,-.25),.032,.037,.542,ROPE,6)
	var edge := Vector3(0,.671,.616)
	k.box(root,edge,Vector3(1.96,.286,.091),NAVY,.02)
	rack_label = game.town._text(root,"ONE APPLE",edge+Vector3.BACK*.066,.00377,false)
	k.batch_town(root)
	tray = k.group(root,"My apple")
	for i in range(-3,4):
		var at := Vector3(i*.297,1.448,.12+.185*cos(float(i)*PI))
		k.cyl(tray,at,.155,.155,.052,RED,16).rotation.x=1.18
		k.cyl(tray,at,.144,.144,.058,SAND,16).rotation.x=1.18
		k.cyl(tray,at,.049,.049,.071,OAK,12).rotation.x=1.18
	k.batch_town(tray)
	tray.hide()
	for i in 3:
		var puff := k.ball(tray,Vector3.ZERO,Vector3(1.,.63,1.),SAND,6)
		vapour.append(puff)

func drying(active: bool, ready: bool) -> void:
	tray.visible = active
	rack_label.text = "ONE APPLE" if not active else "BAG READY" if ready else "DRYING"
	# Initialise the puffs before exposing the tray, even on the first
	# rendered frame after a network update or a resumed game.
	if active and not ready:
		steam(0.)
	else:
		for puff in vapour:
			puff.hide()

func steam(clock: float) -> void:
	for i in vapour.size():
		vapour[i].visible = not Settings.reduced_motion
		if Settings.reduced_motion:
			continue
		var t := fposmod(clock*.79+i/3.,1.)
		vapour[i].position = Vector3((i-1)*.65+.053*sin(TAU*t),1.87+.39*t,.187)
		vapour[i].scale = Vector3(.061,.074,.037)*maxf(.001,sin(PI*t))

func goods(data: Dictionary) -> void:
	var state := "OPEN" if data.sign else "CLOSED"
	board.text = state
	game.town.promenade.stores.plaque.text = state if data.occupied else "WELCOME"
	for id in stock:
		var quantity: int = data.stock.get(id,0)
		tags[id].text = NAME[id]+(" "+Ledger.Money.short(data.prices[id]) if quantity else "")
		for i in stock[id].size():
			stock[id][i].visible = i<quantity
