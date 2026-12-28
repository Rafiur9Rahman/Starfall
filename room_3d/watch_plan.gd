extends RefCounted
## A roadside post owns no quest state. A segment and chainage on the same
## surveyed line used for the atlas locate both staff and scenery.
const Wayside := preload("res://room_3d/wayside.gd")
const K := Wayside.K
const Layout := preload("res://room_3d/town_layout.gd")
const PIER := 5
const NORTH := -1
const PREFIX := "post/"
const CLEAR := 10.88
const FOOT := Vector3(4.63,6.24,4.63)
const PLATFORM := 6.24
const GUARD := Vector3(.34,0,4.02)
const LOOKOUT := Vector3(0,PLATFORM,2.17)
const LIGHT := Vector3(-1.68,2.43,3.51)
const ROOF := 9.48
const SHADE := Vector3(5.68,.28,2.32)
const PORCH := Vector3(0,3.45,3.36)
const POST := Vector3(.28,3.72,.28)
const WAY := 1.32
const WATCH_RANGE := 22.
const MAX_REGION := 62.
const SPAN := 4.83
enum Style { CAPITAL, ORCHARD, HARBOUR, GROVE, FOUNDRY, PASS, CIVIC, ISLES, GRAIN }

class Post:
	var key:String
	var route:int
	var title:String
	var sentry:String
	var message:String
	var style:int
	var mark:Vector2
	var rise:Transform3D
	var guard:Vector3
	var feet:Vector2
	var turn:Vector2
	var along:Vector2
	var side:float
	var offset:float
	var distance:float

	func init(road:int,label:String,keeper:String,look:int,line:String) -> void:
		key = PREFIX+label
		route = road
		title = label
		sentry = keeper
		style = look
		message = line

	func place(lane:Array,segment:int,metres:float,hand:float,verge:float) -> void:
		assert(segment>0 and segment<lane.size())
		var a:Vector2 = lane[segment-1]
		var b:Vector2 = lane[segment]
		assert(metres<=a.distance_to(b))
		distance = metres
		for i in range(1,segment):
			distance += lane[i-1].distance_to(lane[i])
		along = a.direction_to(b)
		mark = a+along*metres
		side = hand
		offset = verge
		turn = -along.orthogonal()*side
		feet = mark-turn*offset
		rise = Transform3D(Basis(Vector3.UP,atan2(turn.x,turn.y)),Layout.base(feet))
		var at := rise*GUARD
		guard = Layout.base(Vector2(at.x,at.z))

	func approach() -> Vector2:
		return Vector2(guard.x,guard.z)+turn*WAY

	func point(local:Vector3) -> Vector3:
		var p := rise*local
		return Layout.base(Vector2(p.x,p.z))

static func survey() -> Array[Post]:
	var entries:Array[Post] = []
	# The survey measures this road from Tideglass towards Starfall.
	var orchard:Vector4 = Wayside.SPECS[PIER]
	_add(entries,PIER,9,82.,-1.,"Eastgate","Torren",Style.CAPITAL,
		"Through the gate for Starfall. East for Tideglass. If Honey needs a break, look for the two fruit trees by the Pier Orchard bench.")
	_add(entries,PIER,int(orchard.x),orchard.y,-orchard.z,"Pier Orchard","Fia",Style.ORCHARD,
		"Take a seat across the way. The fruit beside it is free. Leave the dirt spur to Ashwood Camp alone if you want a quiet ride.")
	_add(entries,PIER,1,55.,-1.,"West Light","Jori",Style.HARBOUR,
		"The striped light marks Tideglass. Della’s yellow awning is on your left as you ride in. Elian keeps the blue Guild doors opposite.")

	# Bellwood Way.
	_add(entries,0,4,39.,-1.,"Bellwood","Maisie",Style.GROVE,
		"Bellwood Rest is across the road. Take an apple if the tree has one. West for Mossbell, east for the capital.")
	_add(entries,0,7,54.,-1.,"Nursery Walk","Tilda",Style.GROVE,
		"Hear that bell? Follow the stone west to Mossbell. The nursery and the mushroom terrace face each other by the tree.")
	# Forest Pass.
	_add(entries,1,3,42.,-1.,"Hazel Rise","Cato",Style.GROVE,
		"Mossbell is down the slope. For the forge, go north. Keep to the stone when you see the sign for Coal Stockade.")
	_add(entries,1,10,33.,1.,"Foxglove Bend","Mel",Style.GROVE,
		"There’s a bench by the fruit trees. The dirt trail goes to Coal Stockade. For Cinderstep keep climbing on the stone.")
	_add(entries,1,12,57.,-1.,"Charcoal Hill","Russo",Style.FOUNDRY,
		"The copper rooftops are north. Bronn sets aside pasties on the night shift, even after the long tables close.")
	# Copper Ascent.
	_add(entries,2,4,30.,-1.,"Red Peak","Olin",Style.FOUNDRY,
		"The ascent eases here. Keep east for Cairnwatch. There’s a bench at Copper Lookout. Take bread with you.")
	_add(entries,2,10,45.,1.,"Quartz Ridge","Vera",Style.PASS,
		"West for Copper Lookout, east for the high beacon. Leave the marked earth to the Bellhorns.")
	_add(entries,2,12,93.,-1.,"Three Flags","Hester",Style.PASS,
		"East to Cairnwatch. Go round the red roof to the sheltered door for stew. Etta keeps the roster under three flags.")
	# The High Pass.
	_add(entries,3,3,33.,1.,"Beacon Road","Niall",Style.PASS,
		"East for Snowcap Rest, west for the hearth. The watch lodge keeps a model of the pass on the chart table.")
	_add(entries,3,6,60.,-1.,"Snowcap","Olwen",Style.PASS,
		"Take a rest by the stone before the descent to Crownmere. The dirt path by Red Flint Hold is no shortcut.")
	_add(entries,3,9,27.,-1.,"Arch Pass","Tavi",Style.CIVIC,
		"Downhill for Crownmere and the colonnade. The pie counter is on the west side of the square.")
	# The Old Road.
	_add(entries,4,4,12.,-1.,"Old Orchard","Luz",Style.CIVIC,
		"North for Crownmere. This road bends south to Tideglass. There’s a bench halfway at Reedwater.")
	_add(entries,4,7,84.,-1.,"Reedwater","Cedric",Style.HARBOUR,
		"Reedwater’s fruit is free. Keep to the stone for the lighthouse. The earthen path to Sunreed Hollow belongs to the herd.")
	_add(entries,4,11,27.,1.,"Beacon Shore","Anya",Style.HARBOUR,
		"South to Lighthouse Square. Tess brings Corin’s bags over this pass. The Guild board shows how many are left.")
	# Foundry Trail.
	_add(entries,6,5,12.,-1.,"Copperbend","Percy",Style.FOUNDRY,
		"Look for the fruit sign at Copperbend. West for the forge, east for Three Ways and the turn to Suncrest.")
	_add(entries,6,9,48.,-1.,"West Sheaf","Lena",Style.GRAIN,
		"Take the east road to Three Ways. Turn north there for the mill. Bess’s counter is by the oven.")
	# Kingsway.
	_add(entries,7,3,36.,-1.,"Kingsway","Ellis",Style.GRAIN,
		"West to Three Ways and the northern mill. East to Kingsway Grove. The fruit beside its bench is for anyone.")
	_add(entries,7,9,12.,-1.,"Market Gate","Sima",Style.CIVIC,
		"Follow the arches east into Crownmere. The reading hall has a little model of the old court.")
	# Lantern Causeway.
	_add(entries,8,5,103.,-1.,"West Anchorage","Dara",Style.ISLES,
		"East past the lamps for Star Pier. Rilla serves rice under the striped shade. West across the sea for Starfall.")
	# Island Steps.
	_add(entries,9,1,70.,1.,"East Anchorage","Celia",Style.ISLES,
		"Star Pier is west of us. Follow the steps east, then north for Tideglass. Take a loaf for the crossing.")
	_add(entries,9,5,106.,1.,"Harbour Steps","Fara",Style.HARBOUR,
		"South for Driftlight. North for Tideglass, then west from the square if you’re bound for Pier Walk.")
	# Northern Road.
	_add(entries,NORTH,16,19.,1.,"Trough Hill","Romy",Style.GRAIN,
		"The river bank and the cart track meet at the trough. Stay on the stone for Starfall. Head uphill for Suncrest.")
	_add(entries,NORTH,30,15.,1.,"Bluebell Hill","Elva",Style.GROVE,
		"There’s shelter at Bluebell Hollow. The lights uphill lead to Beacon Rise, then to the mill.")
	_add(entries,NORTH,43,12.,1.,"Three Ways","Basil",Style.GRAIN,
		"North to Suncrest, west for Cinderstep, east for Crownmere. Follow the lanterns south for Starfall.")
	return entries

static func _add(entries:Array[Post],route:int,segment:int,metres:float,hand:float,label:String,
		keeper:String,style:int,line:String,verge:=CLEAR) -> void:
	var post := Post.new()
	post.init(route,label,keeper,style,line)
	if route==NORTH:
		var lane := K.Road.APPROACH+K.Road.CART_LANE.slice(1)+K.Road.CLIMB.slice(1)
		post.place(lane,segment,metres,hand,verge)
	else:
		post.place(K.HIGHWAYS[route],segment,metres,hand,verge)
	entries.append(post)
