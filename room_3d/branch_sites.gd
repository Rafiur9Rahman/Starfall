extends RefCounted
## Exterior survey of regional public rooms. Positive local Z faces out of
## the door. A town keeps its old market pin and express counter. The latch
## is beside it, well clear of the queue and the route through the square.
const K := preload("res://room_3d/kingdom.gd")
const KITCHENS := ["light_kitchen","mill_bakery","cap_terrace","shift_kitchen","beacon_inn","arch_kitchen","star_pier"]
const HALLS := ["chart_hall","grain_lodge","bell_nursery","copper_guild","watch_lodge","reading_hall","sail_hall"]
const TOWNS := ["Tideglass","Suncrest","Mossbell","Cinderstep","Cairnwatch","Crownmere","Driftlight"]
# Append only. The network uses both a chair index and a door index.
const IDS := ["light_kitchen","chart_hall","mill_bakery","grain_lodge","cap_terrace","bell_nursery","shift_kitchen","copper_guild","beacon_inn","watch_lodge","arch_kitchen","reading_hall","star_pier","sail_hall"]
const NORTH_FACING := ["chart_hall","bell_nursery","beacon_inn","watch_lodge","reading_hall","star_pier","sail_hall"]
# At some markets the oven faces the landmark across the square
# from the takeaway table. Spell out the landmark at the old pin.
const ACROSS := {"Mossbell":"BELL TREE","Cinderstep":"FORGE","Driftlight":"OPPOSITE"}
const WEST_LIGHT := Vector2(-12,10)
const EAST_LIGHT := Vector2(9.22,7.25)
const SITES := {
	# position of door relative to town centre, left/right spans from
	# the door as seen from the street, eaves height and building depth.
	"light_kitchen":{at=Vector2(-18.5,-8.91),left=2.65,right=5.18,height=5.62,depth=7.25},
	"chart_hall":{at=Vector2(13.65,8.45),left=3.08,right=3.86,height=6.52,depth=7.94},
	# In the gap between the oven and the east cottage. The lane in
	# front of the west lodge still leads to the guest house at (32,-977).
	# The north-west corner clears Ena’s saved diagonal commute.
	# The cottage opposite stops an assisted camera just behind the
	# bread counter. Keep the west wall and Ena's path fixed. The
	# eastern doorway looks down the clear lane between the houses.
	"mill_bakery":{at=Vector2(15.46,-2.87),left=5.65,right=1.22,height=5.25,depth=3.2},
	"grain_lodge":{at=Vector2(-17.15,-1.33),left=3.21,right=2.93,height=6.74,depth=6.11},
	"cap_terrace":{at=Vector2(18.22,-7.44),left=2.69,right=2.79,height=5.31,depth=8.52},
	"bell_nursery":{at=Vector2(14.48,10.5),left=3.75,right=4.97,height=6,depth=5.51},
	"shift_kitchen":{at=Vector2(18.56,-6.58),left=3,right=2.54,height=4.88,depth=8.9},
	"copper_guild":{at=Vector2(14.88,16.08),left=5.32,right=3.51,height=6.7,depth=8.84},
	"beacon_inn":{at=Vector2(-18.29,-14.04),left=4.23,right=2.73,height=5.26,depth=5.11},
	"watch_lodge":{at=Vector2(15.45,9.63),left=3.06,right=5.73,height=6.14,depth=6.53},
	"arch_kitchen":{at=Vector2(-18.56,-9.26),left=2.46,right=4.77,height=6.16,depth=6.86},
	"reading_hall":{at=Vector2(14.78,10.31),left=4.18,right=5.265,height=7.8,depth=5.87},
	"star_pier":{at=Vector2(-17.22,8.98),left=3.18,right=3.72,height=5.14,depth=6.93},
	"sail_hall":{at=Vector2(13.16,8.81),left=4.65,right=3.69,height=5.55,depth=7.32}
}
# Signed projection at the windows, back and front ends of the window
# rail. Positions are room-local metres. Keep a convex floor so each
# wall has a single cutaway plane. The door and rear wall stay put.
const FLOOR := Vector2(18,15)
const ORIEL := Vector3(3.5,-4.75,4.75)
const BOW := Vector3(2.75,-4.5,5.75)
const LEFT_WING := Vector3(-1,1,1)
const BAYS := {
	"chart_hall":[ORIEL],
	"mill_bakery":[BOW*LEFT_WING],
	"grain_lodge":[ORIEL*LEFT_WING],
	"cap_terrace":[ORIEL*LEFT_WING,BOW],
	"bell_nursery":[BOW*LEFT_WING],
	"copper_guild":[ORIEL*LEFT_WING],
	"watch_lodge":[BOW],
	"arch_kitchen":[ORIEL],
	"reading_hall":[BOW*LEFT_WING,BOW],
	"star_pier":[BOW*LEFT_WING],
	"sail_hall":[ORIEL]
}

# Permanent skirting and display cabinets. A standing player's hood
# reaches the sill, and the little mill sails stick out past the sill.
# Each row gives centre along the panel, width and depth from the wall.
# A negative side is the left window, zero the back wall.
const SKIRT := .39
const KICK := .28
const BASE := .741
const MILL := Vector3(0,2.69,.924)
const TRAYS := Vector3(0,2.776,.739)
const POTS := Vector3(0,2.68,.602)
const TIMEPIECE := Vector3(0,3.031,.66)
const CASE := Vector3(0,4.051,.707)
const STORES := Vector3(-6.28,3.946,.914)
const LIBRARY := Vector3(5.871,5.848,.707)
const DISPLAYS := {
	"mill_bakery":{-1:[MILL]},
	"grain_lodge":{-1:[MILL],0:[STORES]},
	"cap_terrace":{1:[POTS]},
	"bell_nursery":{-1:[POTS],1:[POTS]},
	"copper_guild":{0:[Vector3(0,6.035,.559)]},
	"beacon_inn":{1:[TIMEPIECE]},
	"watch_lodge":{1:[TIMEPIECE]},
	"arch_kitchen":{-1:[TRAYS],1:[TRAYS]},
	"reading_hall":{-1:[CASE],1:[CASE],0:[CASE,LIBRARY]},
	"sail_hall":{1:[Vector3(0,3.28,.636)]}
}

static func displays(id:String,side:int) -> Array:
	return DISPLAYS.get(id,{}).get(side,[])

static func display_count(id:String) -> int:
	var count := 0
	for fittings:Array in DISPLAYS.get(id,{}).values():
		count += fittings.size()
	return count

static func projection(id:String,side:float) -> Vector3:
	for wing:Vector3 in BAYS.get(id,[]):
		if wing.x*side>0.:
			return wing
	return Vector3.ZERO

# Clockwise as seen from above. The local Z of every panel points
# into the room, for the camera, static body and resume test alike.
static func rails(id:String,side:float) -> PackedVector3Array:
	var x := side*FLOOR.x*.5
	var wing := projection(id,side)
	var points := PackedVector3Array([Vector3(x,0,-FLOOR.y*.5)])
	if wing.x:
		points.append(Vector3(x+wing.x,0,wing.y))
		points.append(Vector3(x+wing.x,0,wing.z))
	points.append(Vector3(x,0,FLOOR.y*.5))
	if side<0.:
		points.reverse()
	return points

static func panel(a:Vector3,b:Vector3) -> Transform3D:
	var run := a.direction_to(b)
	return Transform3D(Basis(run,Vector3.UP,run.cross(Vector3.UP)),(a+b)*.5)

static func on_floor(id:String,p:Vector3) -> bool:
	if absf(p.z)>=FLOOR.y*.5:
		return false
	if absf(p.x)<FLOOR.x*.5:
		return true
	var edge := rails(id,signf(p.x))
	for i in edge.size()-1:
		var frame := panel(edge[i],edge[i+1])
		if frame.basis.z.dot(p-frame.origin)<=0.:
			return false
	return true

const SERVICE_REACH := 2.25
const JAMB_REACH := 1.34
const MAT := 1.72
const HANDLE := 2.19
const BLOCK := 32.
const FIRST := Vector3(-560,0,0)
const CLERKS := {"chart_hall":"Elian","grain_lodge":"Perrin",
	"bell_nursery":"Asha",
	"copper_guild":"Gita",
	"watch_lodge":"Etta",
	"reading_hall":"Ludo",
	"sail_hall":"Tarn"
}
const CHART := "road_chart"
const KETTLE := "kitchen_pass"
const REGISTRAR := Vector3(-2.9,0,-4.64)
const BOARD := Vector3(5.05,0,-6.96)
const COUNTER := Vector3(0,0,-5.9)
const CHART_TABLE := Vector3(7.963,0,.978)

static func town(id:String) -> String:
	return TOWNS[KITCHENS.find(id) if id in KITCHENS else HALLS.find(id)]

static func centre(id:String) -> Vector2:
	return K.Road.COURT if town(id)=="Suncrest" else K.PLACES[town(id)]

static func door(id:String) -> Vector2:
	return centre(id)+SITES[id].at

static func origin(id:String) -> Vector3:
	return FIRST+Vector3.LEFT*BLOCK*IDS.find(id)

static func facing(id:String) -> Vector2:
	return Vector2.UP if id in NORTH_FACING else Vector2.DOWN

# Look along the apron toward town. Give the projecting porches a
# shallower angle. At the bakery, look across the queue from the
# gap between the cottages so the flags stay clear of the camera.
const STREET_YAW := {
	"light_kitchen":-62., "chart_hall":90.,
	"mill_bakery":45., "grain_lodge":-90.,
	"cap_terrace":90., "bell_nursery":115.,
	"shift_kitchen":90., "copper_guild":90.,
	"beacon_inn":-112., "watch_lodge":115.,
	"arch_kitchen":-55., "reading_hall":125.,
	"star_pier":-120., "sail_hall":120.
}

static func step(id:String) -> Vector2:
	return door(id)+facing(id)*MAT

static func recovery(id:String) -> Transform2D:
	var normal := facing(id)
	return Transform2D(normal.orthogonal(),normal,step(id))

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

# Keep both sides of a table usable. Serve from the nearer end of
# the table. The serving lane ends beside the guest, clear of their arm.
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
	# Two chairs per side on a long table. Serve each end from its
	# own aisle. The family can share a bench-length table without a
	# waiter having to step through the first guest to reach the next.
	if id=="mill_bakery":
		return [
			[Vector3(-7.53,0,.78),4.86,[-1.67,1.67]],
			[Vector3(4.34,0,-1.13),1.56,[0.]],
			[Vector3(5.59,0,3.24),1.56,[0.]]
		]
	if id=="grain_lodge":
		return [[chart(id),3.85,[-1.02,1.02]],[Vector3(-8.34,0,1.217),4.68,[-1.54,1.54]]]
	if id=="cap_terrace":
		return [
			[Vector3(-8.46,0,-1.21),1.67,[0.]],
			[Vector3(-6.285,0,2.84),1.94,[0.]],
			[Vector3(7.773,0,.82),4.67,[-1.32,1.32]]
		]
	if id=="bell_nursery":
		return [
			[chart(id),3.85,[-1.02,1.02]],
			[Vector3(-5.343,0,-.94),1.88,[0.]],
			[Vector3(-8.114,0,3.195),1.78,[0.]]
		]
	if id=="shift_kitchen":
		return [
			[Vector3(-4.93,0,0.28),5.29,[-1.67,1.67]],
			[Vector3(4.93,0,0.28),5.29,[-1.67,1.67]]
		]
	if id=="copper_guild":
		return [
			[chart(id),3.85,[-1.22,1.22]],
			[Vector3(-8.446,0,.855),4.51,[-1.46,1.46]]
		]
	if id=="beacon_inn":
		return [
			[Vector3(-4.4,0,-1.48),1.764,[0.]],
			[Vector3(-5.1,0,2.769),1.88,[0.]],
			[Vector3(4.421,0,-.375),4.91,[-1.67,1.67]]
		]
	if id=="watch_lodge":
		return [
			[chart(id),3.85,[-1.13,1.13]],
			[Vector3(6.512,0,2.657),3.84,[-1.12,1.12]]
		]
	if id=="arch_kitchen":
		return [
			[Vector3(-5.05,0,-1.585),1.86,[0.]],
			[Vector3(-4.38,0,3.273),1.74,[0.]],
			[Vector3(6.473,0,-1.585),1.86,[0.]],
			[Vector3(8.37,0,3.273),1.74,[0.]]
		]
	if id=="reading_hall":
		return [
			[chart(id),3.85,[-1.12,1.12]],
			[Vector3(-7.69,0,1.51),5.2,[-1.44,1.44]]
		]
	if id=="star_pier":
		return [
			[Vector3(-7.694,0,1.627),4.84,[-1.574,1.574]],
			[Vector3(4.221,0,-1.234),1.48,[0.]],
			[Vector3(6.26,0,3.156),1.68,[0.]]
		]
	if id=="sail_hall":
		return [
			[chart(id),3.85,[-1.14,1.14]],
			[Vector3(7.966,0,1.518),3.62,[-1.131,1.131]]
		]
	if id in HALLS:
		return [[chart(id),3.85,[-1.02,1.02]],[Vector3(-5.1,0,1.33),2.78,[-.815,.815]]]
	return [
		[Vector3(-4.69,0,-1.52),1.51,[0.]],
		[Vector3(4.69,0,-1.52),1.51,[0.]],
		[Vector3(-4.69,0,2.74),1.51,[0.]],
		[Vector3(4.69,0,2.74),1.51,[0.]]
	]

# Table0 carries the local chart in each Guild. Weighing and metalwork
# use cross benches. The sighting glass looks towards the island chart.
# Interior angles in degrees. Positive Z faces the entrance. Footprints
# and work positions are part of the plan, never inferred from the art.
const ANGLES := {
	"mill_bakery":{Bar=-9.},
	"grain_lodge":{Registrar=59.,Board=-28.,Table1=90.},
	"cap_terrace":{Fire=36.,Pantry=-33.,Table0=14.,Table1=-17.},
	"bell_nursery":{Fire=32.,Board=-42.,Table1=14.,Table2=-19.},
	"copper_guild":{Registrar=-19.,Board=36.,Table1=-90.},
	"beacon_inn":{Bar=8.,Table2=90.},
	"watch_lodge":{Board=44.,Registrar=-51.,Table1=35.},
	"arch_kitchen":{Table0=-90.,Table2=90.},
	"reading_hall":{Board=-59.,Registrar=11.,Table0=-90.},
	"star_pier":{Bar=-37.,Fire=17.,Table1=-12.,Table2=90.},
	"sail_hall":{Registrar=-20.,Board=37.,Table0=28.,Table1=-22.}
}
const SERVER_DISTANCE := 1.18
const CROSSING := -4.13
const SIDE_SERVICE := ["mill_bakery","beacon_inn","star_pier"]
const CLERK_DISTANCE := 1.14

static func angle(id:String,piece:String) -> float:
	if not ANGLES.has(id):
		return 0.
	return deg_to_rad(ANGLES[id].get(piece,0.))

static func beside(id:String,piece:String,local:Vector3) -> Vector3:
	return local.rotated(Vector3.UP,angle(id,piece))

# Compute once per seat from the same frame as the chairs and plates.
# Use the short end closest to the place, stepping in towards the table.
static func serve_path(site:String,table:Transform3D,side:float,z:float) -> PackedVector3Array:
	var end := table*Vector3(side*(SEAT_X-HAND),0,z+(AISLE if z>0. else -AISLE))
	var home := server(site)
	var path := PackedVector3Array([home])
	# At a side hatch the server has to clear the oven before coming
	# down the aisle. Both the outward and return trip use this turn.
	if site in SIDE_SERVICE:
		home = Vector3(0,0,CROSSING)
		path.append(home)
	# Turn from the centre aisle parallel to the short end. At a
	# cross table, serve a pair from the middle and use both outside
	# lanes for the long table beside the alpine hearth.
	var across := table.basis.x
	if not is_zero_approx(across.x):
		path.append(end+across*((home.x-end.x)/across.x))
	elif is_zero_approx(z):
		path.append(Vector3(home.x,0,end.z))
	else:
		path.append(Vector3(end.x,0,home.z))
	path.append(end)
	return path

static func server(site:String) -> Vector3:
	return bar(site)+beside(site,"Bar",Vector3.BACK*SERVER_DISTANCE)

static func bar(site:String) -> Vector3:
	match site:
		"mill_bakery": return Vector3(4.872,0,-5.786)
		"shift_kitchen": return Vector3(.69,0,-5.9)
		"beacon_inn": return Vector3(-4.849,0,-5.76)
		"arch_kitchen": return Vector3(.295,0,-5.9)
		"star_pier": return Vector3(6.553,0,-4.68)
	return COUNTER

static func desk(site:String) -> Vector3:
	match site:
		"grain_lodge": return Vector3(-3.91,0,2.779)
		"bell_nursery": return Vector3(-1.78,0,-4.54)
		"copper_guild": return Vector3(5.552,0,-5.077)
		"watch_lodge": return Vector3(4.351,0,-3.258)
		"reading_hall": return Vector3(-2.357,0,-5.217)
		"sail_hall": return Vector3(2.14,0,-4.811)
	return REGISTRAR

static func board(site:String) -> Vector3:
	match site:
		"grain_lodge": return Vector3(5.674,0,-5.67)
		"bell_nursery": return Vector3(6.139,0,-5.205)
		"copper_guild": return Vector3(-8.65,0,-4.825)
		"watch_lodge": return Vector3(-6.375,0,-5.21)
		"reading_hall": return Vector3(3.884,0,-1.789)
		"sail_hall": return Vector3(-5.986,0,-5.531)
	return BOARD

static func chart(site:String) -> Vector3:
	match site:
		"grain_lodge": return Vector3(4.682,0,.426)
		"bell_nursery": return Vector3(4.39,0,1.46)
		"copper_guild": return Vector3(5.36,0,2.33)
		"watch_lodge": return Vector3(-4.497,0,0.697)
		"reading_hall": return Vector3(7.85,0,2.28)
		"sail_hall": return Vector3(-5.146,0,2.15)
	return CHART_TABLE

const CENTRAL_HEARTH := ["mill_bakery","grain_lodge","beacon_inn","copper_guild"]

static func fire(site:String) -> Vector3:
	if site in CENTRAL_HEARTH:
		return Vector3(0,0,FIRE.z)
	match site:
		"cap_terrace","bell_nursery":
			return Vector3(-6.51,0,-5.34)
		"star_pier":
			return Vector3(-6.33,0,-5.81)
		"watch_lodge":
			return Vector3(-2.49,FIRE.y,FIRE.z)
		"sail_hall":
			return Vector3(-FIRE.x,FIRE.y,FIRE.z)
	return FIRE

static func pantry(site:String) -> Vector3:
	match site:
		"mill_bakery": return Vector3(-6.22,0,REAR.z)
		"cap_terrace": return Vector3(6.44,0,-5.62)
		"star_pier": return Vector3(0,0,REAR.z)
	return REAR

static func cook(site:String) -> int:
	match site:
		"mill_bakery": return 5
		"cap_terrace": return 4
		"shift_kitchen": return 0
		"beacon_inn": return 3
		"arch_kitchen": return 2
		"star_pier": return 5
	return 1

static func registrar(site:String) -> int:
	match site:
		"grain_lodge": return 4
		"bell_nursery": return 1
		"copper_guild": return 3
		"watch_lodge": return 5
		"reading_hall": return 2
		"sail_hall": return 0
	return 0
