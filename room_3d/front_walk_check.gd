extends "res://room_3d/town_check.gd"
## Sweep both edges with the real player capsule. A painted path outside
## a locked home should still lead from a street to the working doorstep.
const NEIGHBOUR_RANGE := 11.0
const TWO_LANES := .49
const FRONT_GAP := .69
const Site := preload("res://room_3d/neighbourhood.gd")
const STOPS := [
	["junction",Vector3(36.3,0,-2.6),-90.,26.,13.0],
	["porch",Vector3(0,0,-51.),0.,23.,10.],
	["garden",Vector3(57.5,0,-4.6),0.0,25.,13.9],
	["orchard",Vector3(-95,0,-14.9),0.0,23.,10.1],
	["cobbles",Vector3(7.86,0,.96),0.,22.,10.4],
	["ridge",Vector3(-46.2,0,-37.3),0.,25.,13.5],
	["willowbank",Vector3(-101,0,69),0.,26.,12.],
	["quay",Vector3(86,0,-.7),180.0,20.,12.]
]

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(8)
	room._travel(true,false)
	await frames(5)
	var plan = room.town.layout
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room.body_shape
	query.collision_mask = Town.STREET
	var ignored: Array[RID] = [room.actor.get_rid()]
	for walker in room.town.walkers:
		ignored.append(walker.npc.get_rid())
	query.exclude = ignored
	check_streets(query)
	var mat := Vector2(plan.MUSEUM_MAT.x,plan.MUSEUM_MAT.z)
	verify(Story.Shops.entrance(plan.MUSEUM_MAT)=="museum","garden lane reaches the museum handle")
	verify(sweep(query,mat,mat+Vector2.UP*Story.Shops.LANDING.z)<1.0,"closed museum door stops the visitor beyond the road")
	var edge_pixel := Vector2i((mat-Vector2(plan.WEST,plan.NORTH))*Ground.TEXELS_PER_METRE)
	verify(room.town.sound._mask.get_pixelv(edge_pixel).r>.95,"continuous cobbles on the Observatory mat")
	var exit_corner := Vector2(plan.CENTRE.end.x,plan.ROAD_WIDTH*.5)
	var grid_corner := Vector2i((exit_corner-Vector2(plan.WEST,plan.NORTH))*Ground.TEXELS_PER_METRE)
	var verge: Image = room.town.sound._mask
	verify(verge.get_pixelv(grid_corner+Vector2i.ONE).r>.5,"rounded paving at the east exit of the square")
	verify(verge.get_pixelv(grid_corner+Vector2i.ONE*9).r<.4,"leave a living bank behind the kerb")
	var count := 0
	for lot in plan.neighbourhood.cottages:
		count += 1
		for j in count-1:
			var other: Dictionary = plan.neighbourhood.cottages[j]
			if lot.normal==other.normal and lot.centre.distance_to(other.centre)<NEIGHBOUR_RANGE:
				verify(lot.style!=other.style,"different neighbouring gables at "+str(lot.centre))
		var trail: PackedVector2Array = lot.trail
		var label := str(lot.centre)
		verify(lot.length<Site.REACH,"joins a street "+label)
		for lane in [-TWO_LANES,0.0,TWO_LANES]:
			var offset: Vector2 = lot.normal.orthogonal()*lane
			var last: Vector2 = trail[0]+lot.normal*FRONT_GAP+offset
			var problem := ""
			for i in range(1,trail.size()):
				if (trail[i]-trail[0]).dot(lot.normal)<FRONT_GAP:
					continue
				var p := trail[i]+offset
				if sweep(query,last,p)<1.0:
					problem = "blocked at "+str(last)+" towards "+str(p)
					break
				var pixel := Vector2i(((p-Vector2(plan.WEST,plan.NORTH))*Ground.TEXELS_PER_METRE).floor())
				if room.town.sound._mask.get_pixelv(pixel).r<.5:
					problem = "bare soil at "+str(p)
					break
				last = p
			verify(problem.is_empty(),"walk "+label+" "+problem)
	verify(count==64,"all cottage frontages included")
	for walk in plan.neighbourhood.aprons:
		var edge: Vector2 = walk[0].move_toward(walk[1],room.FOOT_RADIUS+.44)
		verify(sweep(query,edge,walk[1])==1.0,"shop approach "+str(edge))
		for side in [-1.27,1.27]:
			var from: Vector2 = walk[0]+Vector2(side,3.24*signf(walk[1].y-walk[0].y))
			verify(sweep(query,from,edge)==1.0,"side approach "+str(from))
	if "--capture" in OS.get_cmdline_user_args():
		for stop in STOPS:
			room.actor.position = stop[1]
			room.actor.reset_physics_interpolation()
			room.orbit.yaw = deg_to_rad(stop[2])
			room.orbit.pitch = deg_to_rad(stop[3])
			room.orbit.desired_distance = stop[4]
			room.orbit._frame(1.0)
			await frames(90)
			await shot(stop[0])
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("WALKS failures: ",errors)
	get_tree().quit(int(errors>0))
