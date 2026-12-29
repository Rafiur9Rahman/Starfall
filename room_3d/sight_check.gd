extends "res://room_3d/check.gd"
## Test sustained obstruction, controller takeover, recovery and a lateral
## run across the view. Rendering in town_check also verifies actual pixels.
const Town := preload("res://room_3d/town.gd")
const HZ := [30,60,120,144]
const MARK := Vector3(11,0,.5)
const OPEN := Vector3(1,0,0)
const COTTAGE := Vector3(-5,0,-20.25)
const MAX_HOP := 3.0
var orbit
var eye

func _ready() -> void:
	room.save_path = "user://sight_test.json"
	add_child(room)
	await frames(7)
	room._travel(true,false)
	await frames(6)
	orbit = room.orbit
	eye = room.town.sight
	orbit.set_process(false)
	room.set_process(false)
	room.set_physics_process(false)
	for sample in [[MARK,0,25,"striped canvas"],[COTTAGE,180,31,"green roof"],
			[Vector3(Town.GARDEN_TREE.x,0,.6),180,29,"market maple"]]:
		_at(sample[0],sample[1],sample[2],15)
		verify(eye.blocked and eye.arm<10 and eye.arm>1.6,sample[3]+" clears with a readable view")
		verify(is_equal_approx(orbit.distance,15) and is_equal_approx(orbit.desired_distance,15),"keeps the zoom setting")
		room.set_camera_assist(false,false)
		_at(sample[0],sample[1],sample[2],15)
		var arm: float = orbit.lens.position.distance_to(sample[0]+Vector3.UP*orbit.TARGET_Y)
		verify(not eye.blocked and absf(arm-15.0)<EPS,sample[3]+" manual holds full zoom")
		orbit.turn(Vector2(.3,0))
		orbit.zoom(.75)
		orbit._frame(1.0,false,1./60.)
		verify(is_equal_approx(orbit.distance,11.25) and is_equal_approx(orbit.yaw,deg_to_rad(sample[1])-.3),
				"manual still accepts rotation and zoom")
		room.set_camera_assist(true,false)
	for hz: int in HZ:
		_test_recovery(hz)
		_walk(hz)
	_at(MARK,0,25,13)
	orbit.zoom(1.25)
	orbit.turn(Vector2(PI*.5,0))
	for i in 150:
		orbit._frame(.19,false,1.0/60.0)
	verify(is_equal_approx(orbit.yaw,-PI*.5) and is_zero_approx(eye.shoulder) and absf(orbit.distance-16.25)<EPS,
			"stick owns the orbit and a new zoom wins during recovery")
	_at(OPEN,90,24,13)
	verify(not eye.blocked and not eye.recovering, "cut clears stale obstruction")
	_streets()
	_eastgate()
	await _village_views()
	await _cottage_views()
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("SIGHT failures: ",errors)
	get_tree().quit(int(errors>0))

func _at(p: Vector3, yaw: float, tilt: float, zoom: float) -> void:
	room.actor.position = p
	room.actor.reset_physics_interpolation()
	orbit.desired_distance = zoom
	orbit.pitch = deg_to_rad(tilt)
	orbit.yaw = deg_to_rad(yaw)
	orbit._frame(1.0)

# On the ride home the camera passes the inside of the bend. At
# this height it could enter the first skirt of the seeded pine. Cast
# against its rendered triangles, including the unassisted camera.
const EAST_PINE := Vector2(151.1886,-8.5705)
const BEND := [Vector3(145.13,0,-11.27),Vector3(144.49,0,-10.65),Vector3(143.32,0,-10.14)]
const RIDER_VIEWS := [5.4,6.4]
const RIDE_YAW := 88.2
const RIDE_PITCH := 13.8

func _eastgate() -> void:
	var stream = room.town.stream
	var chunk = stream.catalog[stream._cell(EAST_PINE)]
	var faces := PackedVector3Array()
	var tree := Transform3D.IDENTITY
	for style in chunk.by_style:
		for pose:Transform3D in chunk.by_style[style]:
			if Vector2(pose.origin.x,pose.origin.z).distance_to(EAST_PINE)<.01:
				tree = pose
				faces = stream._meshes[style].get_faces()
	verify(not faces.is_empty(),"the Eastgate pine still stands on the inside bend")
	var local := tree.affine_inverse()
	var height:float = room.ride.CAMERA_LIFT+eye.EYE
	room.ride.blend = 1.
	for assisted in [false,true]:
		room.set_camera_assist(assisted,false)
		for distance:float in RIDER_VIEWS:
			var clear := true
			for p:Vector3 in BEND:
				_at(p,RIDE_YAW,RIDE_PITCH,distance)
				var start:Vector3 = local*orbit.lens.global_position
				for y:float in [-.35,0.,.38]:
					var end := local*(p+Vector3.UP*(height+y))
					for i in range(0,faces.size(),3):
						if Geometry3D.segment_intersects_triangle(start,end,faces[i],faces[i+1],faces[i+2])!=null:
							clear = false
			verify(clear,"ride back beneath the pine · zoom %.1f, assist %s"%[distance,assisted])
	room.ride.blend = 0.

# Actual lens/foot positions from looking back at Forge Kitchen, the
# Suncrest fruit stall and the bread queue. Keep the original zoom.
const FORGE_LANE := Vector2(-774.38,-1066.66)
const EAST_COTTAGE := Vector2(-764.,-1058.)
const TRIM_FRONT := 3.715
const OVEN_QUEUE := Vector2(42.18,-972.51)
const FRUIT_TURN := Vector2(37.71934,-968.9208)

func _village_views() -> void:
	var town = room.town
	_at(Town.Layout.base(FORGE_LANE),35.88,9.,13.2)
	verify(room._free(room.actor.position) and orbit.lens.position.x<EAST_COTTAGE.x-TRIM_FRONT and
		is_equal_approx(orbit.desired_distance,13.2),"stay in front of the cottage trim across from Forge Kitchen")
	_at(Town.Layout.base(FRUIT_TURN),-47.,10.,8.45)
	verify(eye.arm>MIN_FRAME and room._free(room.actor.position),"make room above the end of the diagonal stall")
	var queue := Town.Layout.base(OVEN_QUEUE)
	_at(queue,87.,11.,7.16)
	await frames(3)
	var miller = town.speakers.bess
	var view = town._miller_view
	verify(eye.arm>MIN_FRAME and orbit.lens.position.x<Town.Layout.Suncrest.OVEN.x and
		is_equal_approx(orbit.desired_distance,7.16),"oven shelf clears the lens")
	verify(town.nearest()=="bess" and view._fraction>.8 and miller.visible,"miller at the lens keeps her position and prompt")
	town.apply_weather(21.,.92,.91)
	await frames(3)
	verify(view._fraction>.8 and miller.umbrella.open,"clear a newly raised umbrella too")
	town.chatting = "bess"
	await frames(3)
	verify(is_zero_approx(view._fraction) and view._pieces.is_empty(),"restore the speaker for the conversation")
	town.chatting = ""
	_at(queue,-93.,11.,7.16)
	await frames(3)
	verify(view._paints.is_empty() and miller.visible,"turn away from the oven and leave Bess in view")

# After making room for the turning coach the manual lens can sit inside
# a straw roof. Exercise the real streamed batches, including several
# homes in one draw and a return after the first cell has retired.
const SUN_PORCH := Vector2(53.,-965.)
const SUN_RIDER := Vector2(45.35192,-959.4351)

func _cottage_views() -> void:
	room.set_view_distance(0,false)
	room.set_camera_assist(false,false)
	room.ride.blend = 1.
	var first := await _row("Suncrest",SUN_PORCH,SUN_RIDER,108.,32.,6.8)
	room.ride.blend = 0.
	var shared := false
	for title in Town.Layout.Region.PLACES:
		var at:Vector2 = Town.Layout.Region.PLACES[title]+Vector2(-10.,-30.)
		var count := await _row(title,at,at+Vector2.DOWN*6.,180.,22.,9.)
		shared = shared or count>1
	verify(first>0 and shared,"cover a single cottage and a shared draw")
	var stream = room.town.stream
	verify(not stream.active.has(stream._cell(SUN_PORCH)),"retire the coach lane")
	room.ride.blend = 1.
	await _row("return to Suncrest",SUN_PORCH,SUN_RIDER,108.,32.,6.8)
	room.ride.blend = 0.
	room.set_camera_assist(true,false)

func _row(title:String, home:Vector2, mark:Vector2, yaw:float, pitch:float, zoom:float) -> int:
	var stream = room.town.stream
	var cell:Vector2i = stream._cell(home)
	var place := Town.Layout.base(mark)
	_at(place,yaw,pitch,zoom)
	for i in 180:
		await frames(1)
		if i>1 and stream.active.has(cell):
			break
	var all_homes:Array = []
	var others:Array = []
	var batch:MultiMesh
	if stream.active.has(cell):
		for style in stream.catalog[cell].by_style:
			var row:Array = stream.catalog[cell].by_style[style]
			for pose:Transform3D in row:
				if Vector2(pose.origin.x,pose.origin.z).distance_to(home)<.01:
					all_homes = row.duplicate()
					others = row.duplicate()
					others.erase(pose)
					batch = _loaded_row(stream.active[cell],stream._meshes[style])
	if not batch:
		verify(false,title+" needs a streamed cottage")
		return 0
	var aim:Vector3 = place+Vector3.UP*(orbit.TARGET_Y+room.ride.blend*room.ride.CAMERA_LIFT)
	verify(room._free(place) and not room._free(Town.Layout.base(home)) and
			absf(orbit.lens.position.distance_to(aim)-zoom)<EPS and
			is_equal_approx(orbit.yaw,deg_to_rad(yaw)),title+" keeps the lens and solid wall")
	verify(_draws(batch,others),title+" clears only the foreground cottage")
	_at(place,yaw-180.,pitch,zoom)
	await frames(2)
	verify(_draws(batch,all_homes),title+" restores every home when facing the porch")
	_at(place,yaw,pitch,zoom)
	await frames(2)
	verify(_draws(batch,others),title+" clears again when turning away")
	if home==SUN_PORCH:
		# Same angle, but the lower lens on foot just misses the straw.
		room.ride.blend = 0.
		_at(place,yaw,pitch,zoom)
		await frames(2)
		verify(_draws(batch,all_homes),title+" keeps the thatch on foot")
		room.ride.blend = 1.
		room.set_camera_assist(true,false)
		_at(place,yaw,pitch,zoom)
		await frames(2)
		verify(eye.blocked and _draws(batch,all_homes) and is_equal_approx(orbit.desired_distance,zoom),
				title+" keeps the cottage when assistance already made room")
		room.set_camera_assist(false,false)
	elif title in ["Cairnwatch","Driftlight"]:
		# Looking across the porch the projecting sill covers just the hood.
		var corner := Town.Layout.base(home+Vector2(4.8,5.6))
		_at(corner,255.,9.,9.)
		await frames(2)
		verify(room._free(corner) and _draws(batch,others),title+" protects the hood at the porch corner")
	return all_homes.size()

func _loaded_row(root:Node, geometry:Mesh) -> MultiMesh:
	for model in root.get_children():
		if model is MultiMeshInstance3D and model.multimesh.mesh==geometry:
			return model.multimesh
	return null

func _draws(batch:MultiMesh, wanted:Array) -> bool:
	var count := batch.visible_instance_count
	if (batch.instance_count if count<0 else count)!=wanted.size():
		return false
	# The dummy renderer retains the draw count, but reads every GPU
	# transform as identity. Check the actual prefix on a display.
	if DisplayServer.get_name()=="headless":
		return true
	for i in wanted.size():
		if not batch.get_instance_transform(i).is_equal_approx(wanted[i]):
			return false
	return true

func _test_recovery(hz: int) -> void:
	var dt := 1.0/hz
	_at(COTTAGE,180,30,14)
	var prev: float = eye.arm
	var shortest := prev
	var smooth := true
	orbit.turn(Vector2(PI*.5,0))
	for i in hz*2:
		orbit._frame(1.0,false,dt)
		smooth = smooth and eye.arm>=prev-.001 and eye.arm-prev<MAX_HOP
		prev = eye.arm
	var real_zoom: float = orbit.lens.position.distance_to(COTTAGE+Vector3.UP*orbit.TARGET_Y)
	verify(shortest<7 and smooth and absf(real_zoom-14)<EPS,"%d Hz monotone return to 14 m, got %.3f"%[hz,real_zoom])

func _walk(hz: int) -> void:
	var dt := 1.0/hz
	var start := MARK+Vector3.LEFT*4
	_at(start,0,25,14)
	var shortest := INF
	var peak := 0.0
	var last: float = eye.arm
	for i in range(1,hz+1):
		room.actor.position = start+Vector3.RIGHT*i*dt*room.Model.RUN
		room.actor.reset_physics_interpolation()
		orbit._frame(1.0,false,dt)
		peak = maxf(peak,absf(eye.arm-last))
		last = eye.arm
		shortest = minf(eye.arm,shortest)
	verify(shortest<5 and shortest>1.75 and peak<MAX_HOP*60/hz,
			"%d Hz awning pass, nearest %.2f m, largest boom step %.2f m"%[hz,shortest,peak])

# Start at speed for the default view. Return from rest at full zoom.
# The gap between the tree and the cottage is a pedestrian cut-through.
# The sign at the back of the stalls needs a wider line on horseback.
# Columns are name, first x, last x, foot z, saddle z, yaw and pitch.
const PASSES := [
	["awning",6.,16.,.5,.5,0.,25.],
	["market maple",14.,25.,-1.86,-1.86,180.,30.],
	["cottage",-12.,1.,-20.25,-20.25,180.,26.],
	["cut-through",44.,67.,-10.22,INF,180.,22.],
	["east corner",39.,63.,-6.4,-6.4,180.,22.],
	["lamp",46.,60.,-3.6,-3.6,180.,23.],
	["plaza",-37.,18.,1.,1.,0.,27.],
	["back lane",-35.,34.,-15.45,-16.4,0.,22.]
]
const MIN_FRAME := 1.52
const MAX_TURN := 280. # degrees per second
const SCALE_RATE := 9.5 # bound on change in projected height per second
const SCALE_EPS := .025

func _streets() -> void:
	var solid := PhysicsShapeQueryParameters3D.new()
	solid.shape = room.body_shape.duplicate()
	solid.collision_mask = Town.STREET
	var ignore: Array[RID] = [room.actor.get_rid()]
	for walker in room.town.walkers:
		ignore.append(walker.npc.get_rid())
	solid.exclude = ignore
	var space: PhysicsDirectSpaceState3D = room.actor.get_world_3d().direct_space_state
	for entry in PASSES:
		for riding in [false,true]:
			var lane: float = entry[4 if riding else 3]
			if not is_finite(lane):
				continue
			var start := Vector3(entry[1],0,lane)
			var reach: float = entry[2]-entry[1]
			solid.shape.radius = room.ride.RADIUS if riding else room.FOOT_RADIUS
			solid.shape.height = room.ride.HEIGHT if riding else room.BODY_HEIGHT
			solid.transform.origin = start+Vector3.UP*solid.shape.height*.5
			solid.motion = Vector3.ZERO
			var clear := space.intersect_shape(solid,1).is_empty()
			solid.motion = Vector3.RIGHT*reach
			var label: String = entry[0]+(" gallop" if riding else " sprint")
			verify(clear and space.cast_motion(solid)[0]==1.,label+" is passable without cuts")
			room.ride.blend = 1. if riding else 0.
			for hz in HZ:
				_pass(label,hz,start,reach,entry[5],entry[6],riding,false)
				_pass(label,hz,start,reach,entry[5],entry[6],riding,true)
	room.ride.blend = 0.

func _pass(label: String, hz: int, start: Vector3, reach: float, yaw: float,
		tilt: float, riding: bool, returning: bool) -> void:
	var dt := 1./hz
	var top: float = room.ride.GALLOP if riding else room.Model.RUN
	var accel: float = room.ride.ACCEL if riding else room.ACCELERATION
	var speed := 0. if returning else top
	var zoom: float = orbit.MAX_DISTANCE if returning else orbit.START_DISTANCE
	var direction := Vector3.LEFT if returning else Vector3.RIGHT
	if returning:
		start.x += reach
	_at(start,yaw,tilt,zoom)
	var arm: float = eye.arm
	var forward: Vector3 = orbit.lens.basis.z
	var nearest := arm
	var ratio := 0.
	var turn := 0.
	var travelled := 0.
	while travelled<reach-top*dt:
		speed = move_toward(speed,top,accel*dt)
		travelled += speed*dt
		room.actor.position = start+direction*travelled
		orbit._frame(1.-exp(-orbit.RESPONSE*dt) if returning else 1.,false,dt)
		var now: float = eye.arm
		nearest = minf(nearest,now)
		ratio = maxf(ratio,absf(now-arm)/minf(now,arm))
		turn = maxf(turn,rad_to_deg(orbit.lens.basis.z.angle_to(forward)))
		forward = orbit.lens.basis.z
		arm = now
	var stable := turn<MAX_TURN*dt and ratio<exp(SCALE_RATE*dt)-1.+SCALE_EPS
	verify(stable and nearest>MIN_FRAME and orbit.desired_distance==zoom,
			"%d Hz %s %d m, closest %.2f, peak scale %.1f%%, turn %.2f deg"%[
				hz,label,zoom,nearest,ratio*100.,turn])
