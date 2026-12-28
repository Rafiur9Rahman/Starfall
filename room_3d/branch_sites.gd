extends RefCounted
## Exterior survey of regional public rooms. Positive local Z faces out of
## the door. A town keeps its old market pin and express counter. The latch
## is beside it, well clear of the queue and the route through the square.
const K := preload("res://room_3d/kingdom.gd")
const KITCHENS := ["light_kitchen"]
const HALLS := ["chart_hall"]
const TOWNS := ["Tideglass"]
# Append only. The network uses both a chair index and a door index.
const IDS := ["light_kitchen","chart_hall"]
const NORTH_FACING := ["chart_hall"]
const SITES := {
	# position of door relative to town centre, left/right spans from
	# the door as seen from the street, eaves height and building depth.
	"light_kitchen":{at=Vector2(-18.5,-8.91),left=2.65,right=5.18,height=5.62,depth=7.25},
	"chart_hall":{at=Vector2(13.65,8.45),left=3.08,right=3.86,height=6.52,depth=7.94}
}
const SERVICE_REACH := 2.25
const JAMB_REACH := 1.34
const MAT := 1.72
const HANDLE := 2.19
const BLOCK := 32.
const FIRST := Vector3(-560,0,0)
const CLERKS := {"chart_hall":"Elian"}
const CHART := "road_chart"
const KETTLE := "kitchen_pass"
const REGISTRAR := Vector3(-2.9,0,-4.64)
const BOARD := Vector3(5.05,0,-6.96)
const COUNTER := Vector3(0,0,-5.9)
const SERVER := Vector3(0,0,-4.72)
const CHART_TABLE := Vector3(4.7,0,1.15)

static func town(id:String) -> String:
	return TOWNS[KITCHENS.find(id) if id in KITCHENS else HALLS.find(id)]

static func centre(id:String) -> Vector2:
	return K.PLACES[town(id)]

static func door(id:String) -> Vector2:
	return centre(id)+SITES[id].at

static func origin(id:String) -> Vector3:
	return FIRST+Vector3.LEFT*BLOCK*IDS.find(id)

static func facing(id:String) -> Vector2:
	return Vector2.UP if id in NORTH_FACING else Vector2.DOWN

static func step(id:String) -> Vector2:
	return door(id)+facing(id)*MAT

static func entrance(p:Vector3) -> String:
	var point := Vector2(p.x,p.z)
	# Check the two local handles only, including the northern mill.
	for i in TOWNS.size():
		if point.distance_squared_to(centre(KITCHENS[i]))>K.CITY_REACH*K.CITY_REACH:
			continue
		for id:String in [KITCHENS[i],HALLS[i]]:
			var d := point-door(id)
			var z := d.dot(facing(id))
			if absf(d.x)<JAMB_REACH and z>=0 and z<=HANDLE:
				return id
		break
	return ""

# Keep both sides of a table usable. Each row has an aisle at its north
# end. The serving lane ends beside the guest, never at their stand point.
const SEAT_X := 1.74
const TABLE_WIDTH := 1.93
const TOP := .94
const SETTING := 1.02
const HAND := .68
const AISLE := 1.53
const BAR := Vector3(4.8,1.03,1.16)
const REAR := Vector3(6.67,0,-6.35)
const FIRE := Vector3(-6.55,0,-6.36)
const FIRE_SIZE := Vector3(3.4,3.87,1.88)
const SHELF := Vector3(3.74,3.1,1.)
const DESK_SIZE := Vector3(4.2,1.05,1.14)
const NOTICE_SIZE := Vector3(4.37,3.33,.68)

static func tables(id:String) -> Array:
	if id in HALLS:
		return [[chart(id),3.85,[-1.02,1.02]],[Vector3(-5.1,0,1.33),2.78,[-.815,.815]]]
	return [
		[Vector3(-4.69,0,-1.52),1.51,[0.]],
		[Vector3(4.69,0,-1.52),1.51,[0.]],
		[Vector3(-4.69,0,2.74),1.51,[0.]],
		[Vector3(4.69,0,2.74),1.51,[0.]]
	]

static func serve_path(site:String,chair:Node3D) -> PackedVector3Array:
	var p := chair.position
	var end := p+Vector3(sin(chair.rotation.y)*HAND,0,-AISLE)
	var home := server(site)
	return PackedVector3Array([home,Vector3(home.x,0,end.z),end])

static func server(_site:String) -> Vector3:
	return SERVER

static func bar(_site:String) -> Vector3:
	return COUNTER

static func desk(_site:String) -> Vector3:
	return REGISTRAR

static func board(_site:String) -> Vector3:
	return BOARD

static func chart(_site:String) -> Vector3:
	return CHART_TABLE

static func fire(_site:String) -> Vector3:
	return FIRE

static func cook(_site:String) -> int:
	return 1
