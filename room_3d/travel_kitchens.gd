extends RefCounted
## The six market counters sell independent of trade lots and couriers.
## In Suncrest the existing bread table serves the same purpose. The Stag
## still uses its dining room, waiter, seating rules and breakfast ledger.
const K := preload("res://room_3d/kingdom.gd")
const Village := preload("res://room_3d/suncrest_village.gd")
const Kit := preload("res://room_3d/kit.gd")
const Goods := preload("res://room_3d/goods.gd")
const Meals := preload("res://room_3d/meal_plan.gd")
const Money := Meals.Money
const OAK := "Starfall"
const SUN := "Suncrest"
const COUNTER := "food/"
const PACK := "loaf"
const EAT_TICKET := "plate/"
const PACK_TICKET := "pack/"
const HOT_FROM := 6.
const PACKED_FROM := 20.
const PRICE := Money.SILVER
const STAND := Vector2(-15.,-8.) # Ahead of the line of workers at the adjoining stall.
const SIZE := Vector3(2.68,3.3,1.29)
const STEP := Vector2.DOWN*1.76
const SIGN := Color("163844")
const SIGN_INSET := .14
const SIGN_PIXEL := .0055
const OAK_WOOD := Color("77422d")
const FLOUR := Color("fff0c4")
const FLAME := Color("ffad38")
const RECIPES := {
	"Suncrest":{name="Suncrest Oven",hot="Golden oatcake",late="Seeded roll",points=38,
		line="Bess presses the last oats into the dough by hand. Try an edge while it’s crisp."},
	"Mossbell":{name="Bell Landing",hot="Mushroom broth",late="Hazelnut pasty",points=40,
		line="The little brown caps come from beneath the bell trees. We stew them with thyme."},
	"Cinderstep":{name="Forge Kitchen",hot="Hearth beans",late="Pepper pasty",points=42,
		line="We bank the coals after the last shift. The beans stay hot until the lamps come on."},
	"Cairnwatch":{name="Beacon Hearth",hot="High pass stew",late="Barley parcel",points=44,
		line="The watch always puts an extra turnip in the pot for the next traveller over the pass."},
	"Crownmere":{name="Arch Kitchen",hot="Leek tart",late="Herb pie",points=40,
		line="Only a few leaves of water mint. Any more and you’d never taste the leeks."},
	"Tideglass":{name="Lighthouse Kitchen",hot="Harbour chowder",late="Smoked fish bun",points=44,
		line="We hang a lamp here for the last boat in. The chowder’s thick with potatoes and today’s catch."},
	"Driftlight":{name="Star Pier",hot="Citrus rice",late="Lime rice wrap",points=40,
		line="The pier hands taught us to squeeze a little lime over the rice just before serving."}
}
var counters := {}
# Tickets are transient. A new session starts in its own range and does
# not consume random numbers from the world's weather or journey streams.
var _serial := RandomNumberGenerator.new().randi()

func build(town) -> void:
	for city:String in RECIPES:
		var at:Vector2 = Village.BOARD if city==SUN else K.PLACES[city]+STAND
		var base:Vector3 = town.Layout.base(at)
		counters[COUNTER+city] = base
		if city!=SUN:
			town._block(town,SIZE).position = base
			town.stream.detail(at,city+" kitchen",_draw.bind(town,city,base))
		else:
			town.stream.detail(at,"Oven sign",_oven_sign.bind(town,base))

func owns(who:String) -> bool:
	return counters.has(who)

func nearest(point:Vector3, reach_sq:float) -> String:
	for who:String in counters:
		if point.distance_squared_to(counters[who])<=reach_sq:
			return who
	return ""

static func pin(city:String) -> Vector2:
	if city==SUN:
		return Village.BOARD+STEP.rotated(-Village.OVEN_ANGLE)
	return K.PLACES[city]+STAND+STEP

static func name_for(city:String) -> String:
	return "Sleeping Stag" if city==OAK else RECIPES[city].name

static func packed(clock) -> bool:
	return clock.hour()<HOT_FROM or clock.hour()>=PACKED_FROM

static func fare(city:String, after_hours:bool) -> Dictionary:
	if city==OAK:
		return Meals.FARE.barley
	var local:Dictionary = RECIPES[city]
	return {title=local.late if after_hours else local.hot,points=local.points,price=PRICE}

static func pack_option(story, action:String) -> Array:
	var bread:Dictionary = Goods.ITEMS[PACK]
	var can_fit := Goods.can_add(story,PACK)
	var caption := "Pack fruit loaf   ·   %s   +%d%%"%[Money.short(bread.buy),Meals.RESTORE[PACK]]
	return [action,caption if can_fit else "Fruit loaf   ·   Item Box full",can_fit and story.coins>=bread.buy]

func prompt(who:String) -> String:
	return name_for(who.trim_prefix(COUNTER))+"   ·   Food   ·   "+Money.amount(PRICE)

# A ticket exists only between opening this counter and replying. In a
# party each member has their own ticket, issued and consumed on the host.
# A stale packet from the previous visit cannot use a new quote.
func issue(ticket:Dictionary, who:String, clock) -> void:
	_serial += 1
	ticket.clear()
	ticket.merge({at=who,day=clock.day,late=packed(clock),eat=EAT_TICKET+str(_serial),pack=PACK_TICKET+str(_serial)})

func matches(ticket:Dictionary, who:String, action:String) -> bool:
	return ticket.get("at","")==who and (action==ticket.get("eat") or action==ticket.get("pack"))

func offer(ticket:Dictionary, who:String, story, clock) -> Dictionary:
	issue(ticket,who,clock)
	var city := who.trim_prefix(COUNTER)
	var late:bool = ticket.late
	var recipe := fare(city,late)
	var line:String = RECIPES[city].line
	if late:
		line = "Tonight’s parcel by the lamp holds a %s. Leave a Silver in the dish to eat here, or buy a loaf for later."%recipe.title.to_lower()
	if story.coins<PRICE:
		line = "Short of Coin? You can pick fruit for free. Open your map and choose Food to find the nearest trees."
	elif story.satiety==Meals.CAP:
		line = "Already full? Pack a fruit loaf for your next stretch of road."
	var title := "Eat %s   ·   %s   +%d%%"%[recipe.title,Money.short(PRICE),recipe.points]
	return {who=who,title=name_for(city),role="Packed meals" if late else "Hot food",
		line=line+"\nFullness   ·   %d%%"%Meals.percent(story),
		options=[[ticket.eat,title,story.coins>=PRICE and story.satiety<Meals.CAP],pack_option(story,ticket.pack)],cancel="No thanks"}

func serve(ticket:Dictionary, who:String, action:String, body, story, clock) -> String:
	var quote := ticket.duplicate()
	ticket.clear()
	if not action or not owns(who) or quote.get("at","")!=who or quote.day!=clock.day or quote.late!=packed(clock):
		return ""
	if not body.outside or body.occupied or body.ride.mounted or body.passage.crossing or body.portal.opening or body.town.nearest_at(body.actor.position,who)!=who:
		return ""
	if action==quote.eat:
		return Meals.portion(story,fare(who.trim_prefix(COUNTER),quote.late))
	if action==quote.pack:
		return story.purchase(PACK)
	return ""

# Local detail shares the street palette. A loaf, soup pot, striped cloth
# and lamp distinguish a kitchen from the nearby goods and Guild counters.
func _sign(k:Kit, town, root:Node3D, at:Vector3, width:float) -> void:
	k.box(root,at,Vector3(width,.58,.13),Kit.BRASS,.04)
	k.box(root,at+Vector3.BACK*.075,Vector3(width-.09,.49,.07),SIGN,.018)
	var sign:Label3D = town._text(root,"FOOD  ·  1 Silver",at+Vector3.BACK*.12,SIGN_PIXEL,false)
	var letters := sign.font.get_string_size(sign.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sign.font_size).x+2.*sign.outline_size
	sign.pixel_size = minf(SIGN_PIXEL,(width-2.*SIGN_INSET)/letters)
	sign.shaded = false
	var bulb := at+Vector3((width-.37)*.5,-.49,.06)
	k.cyl(root,bulb,.115,.115,.3,k.lantern(FLAME,2.4),8)
	for y in [-.17,.17]:
		k.cyl(root,bulb+Vector3.UP*y,.15,.13,.06,Kit.BRASS,8)

func _oven_sign(root:Node3D,town,base:Vector3) -> void:
	var k:Kit = town.kit
	root.position = base
	root.rotation.y = Village.OVEN_ANGLE
	for x in [-.96,.96]:
		k.box(root,Vector3(x,1.75,-.47),Vector3(.075,1.53,.075),OAK_WOOD)
	_sign(k,town,root,Vector3(0,2.37,-.45),2.15)
	k.batch_town(root)

# A steaming bowl stays recognisable below the canopy, even up close
# when the price board has gone out of the camera frame.
func _emblem(k:Kit, root:Node3D) -> void:
	var center := Vector3(0.,.55,.644)
	for side in [-1.,1.]:
		k.box(root,center+Vector3(.824*side,0,0),Vector3(.52,.026,.018),FLOUR)
		k.box(root,center+Vector3(.47*side,0,0),Vector3(.079,.079,.02),FLAME).rotation.z = PI*.25
	var bowl := k.cyl(root,center+Vector3.DOWN*.115,.145,.31,.19,FLOUR)
	bowl.scale.z = .105
	k.box(root,center+Vector3.DOWN*.232,Vector3(.34,.046,.052),FLAME)
	k.box(root,center,Vector3(.684,.044,.069),FLAME)
	for x in [-.13,0.,.13]:
		for turn in [-1.,1.]:
			var puff := center+Vector3(x,.143+.047*turn+(.03 if x==0. else 0.),0)
			k.box(root,puff,Vector3(.036,.111,.023),FLOUR).rotation.z = .36*turn

func _draw(root:Node3D,town,city:String,base:Vector3) -> void:
	var k:Kit = town.kit
	var fabric:Color = town.arrivals.PALETTE[city][2]
	root.position = base
	k.box(root,Vector3.UP*.5,Vector3(2.56,1.,1.18),OAK_WOOD,.05)
	k.box(root,Vector3.UP*1.01,Vector3(2.74,.12,1.32),Kit.WOOD,.025)
	k.box(root,Vector3(0,.56,.61),Vector3(2.4,.69,.04),fabric)
	_emblem(k,root)
	for x in [-1.21,1.21]:
		k.cyl(root,Vector3(x,1.97,-.41),.075,.066,2.05,OAK_WOOD,7)
	for i in 7:
		var x := (i-3.)*.43
		var stripe := FLOUR if i%2 else fabric
		k.box(root,Vector3(x,2.94,.02),Vector3(.431,.12,2.19),stripe).rotation.x = .22
		k.box(root,Vector3(x,2.61,1.08),Vector3(.431,.24,.09),stripe)
	_sign(k,town,root,Vector3(0,2.76,1.15),2.27)
	var pot := Vector3(-.49,1.32,0.)
	k.cyl(root,pot,.42,.46,.49,SIGN,12)
	k.cyl(root,pot+Vector3.UP*.25,.48,.48,.055,Kit.BRASS,12)
	k.cyl(root,pot+Vector3.UP*.28,.424,.424,.019,k.lantern(Color("fc8136"),.64),12)
	for i in 6:
		var p := pot+Vector3(.23,.3,0.).rotated(Vector3.UP,i*TAU/6.)
		k.ball(root,p,Vector3(.075,.031,.056),FLOUR if i%2 else Color("8faa40"),6)
	k.cyl(root,pot+Vector3(-.27,.48,-.1),.028,.041,.69,Kit.WOOD,6).rotation.z = .36
	for i in 2:
		var p := Vector3(.49,1.21,.44*i-.19)
		k.ball(root,p,Vector3(.36,.175,.204),Color("e88839"),10)
		for cut in [-1,0,1]:
			k.ball(root,p+Vector3(cut*.135,.135,.025),Vector3(.027,.027,.13),FLOUR,6).rotation.y = -.32
	k.batch_town(root)
