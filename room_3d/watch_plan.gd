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
	return entries

static func _add(entries:Array[Post],route:int,segment:int,metres:float,hand:float,label:String,
		keeper:String,style:int,line:String,verge:=CLEAR) -> void:
	var post := Post.new()
	post.init(route,label,keeper,style,line)
	post.place(K.HIGHWAYS[route],segment,metres,hand,verge)
	entries.append(post)
