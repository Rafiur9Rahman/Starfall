extends "res://room_3d/town_check.gd"
## Check each passing lane in both directions, not just the atlas graph.
const Region := Town.Layout.Region
const Sites := Region.Sites
const DIRT := 1.3
const PACE := 2.5
const SHOULDER := 1.12
var _query := PhysicsShapeQueryParameters3D.new()
var _passes := 0

func _ready() -> void:
	room.save_path = temp_path
	add_child(room)
	await frames(8)
	room._travel(true,false)
	await frames(5)
	var plan = room.town.layout
	_query.shape = room.body_shape
	_query.collision_mask = Town.STREET
	var ignored: Array[RID] = [room.actor.get_rid()]
	for walker in room.town.walkers:
		ignored.append(walker.npc.get_rid())
	_query.exclude = ignored
	var key := Region.survey_key()
	for map in [Region.relief(),Region.stones()]:
		verify(map.get_meta(&"survey",null)==key,"baked kingdom survey matches routes")
	verify(Region.relief().get_meta(&"groves",0)==preload("res://room_3d/rural_groves.gd").STYLE,"updated woodland record")
	for path in plan.BOULEVARDS:
		_corridor(path,plan.Suncrest.TRACK_RADIUS,false)
	for path in Region.HIGHWAYS:
		_corridor(path,Region.ROAD_RADIUS,true)
	for path in [Region.Road.WEST_LANE,Region.Road.EAST_LANE]:
		_corridor(path,Region.Road.TOWN_RADIUS,false)
	_wilderness()
	_wayfinding()
	_free_pins()
	print("Checked ",_passes," road stretches")
	var riding := "--ride" in OS.get_cmdline_user_args()
	if riding or "--tour" in OS.get_cmdline_user_args():
		await _grand_tour(riding)
	if "--capture" in OS.get_cmdline_user_args():
		await _scout()
	print("HIGHROADS failures: ",errors)
	get_tree().quit(int(errors>0))

func _corridor(path:Array, radius:float, field:bool) -> void:
	var blocked := ""
	var missing := ""
	var worst := 0.
	for i in range(1,path.size()):
		var a:Vector2 = path[i-1]
		var b:Vector2 = path[i]
		var steps := ceili(a.distance_to(b)/PACE)
		var offset := a.direction_to(b).orthogonal()*(radius-SHOULDER)
		for lane:Vector2 in [-offset,Vector2.ZERO,offset]:
			var start := a+lane
			for j in range(1,steps+1):
				var end := a.lerp(b,float(j)/steps)+lane
				if field:
					var lift := Region.height(end)-Region.height(start)
					worst = maxf(worst,absf(lift)/end.distance_to(start))
					if (not Region.open_ground(end) or Region.margin(end)>.05) and missing=="":
						missing = " near %s height %.2f edge %.2f"%[end,Region.height(end),Region.margin(end)]
				if sweep(_query,start,end)<1. and blocked=="":
					var space:PhysicsDirectSpaceState3D = room.actor.get_world_3d().direct_space_state
					blocked = " at %s to %s"%[start,end]
					_query.motion = Vector3.ZERO
					for q in 7:
						var pos := start.lerp(end,q/6.)
						var probe := Vector3(pos.x,0,pos.y)
						probe.y = Town.Layout.street_y(probe)+room.BODY_HEIGHT*.5
						_query.transform.origin = probe
						var hit := space.intersect_shape(_query,1)
						if hit:
							var node = hit[0].collider
							if node:
								blocked += " %s %s"%[node.get_path(),node.global_position]
							break
				start = end
				_passes += 1
	verify(missing.is_empty(),"continuous road surface"+missing)
	verify(blocked.is_empty(),"open passing lanes from %s"%path[0]+blocked)
	verify(worst<.28,"road from %s grade %.3f"%[path[0],worst])

func _wilderness() -> void:
	# A traveller on the middle or either shoulder never enters a combat zone.
	for road in Region.HIGHWAYS + Array(room.town.layout.suncrest.paths):
		for i in range(1,road.size()):
			for rect:Rect2 in Sites.BOUNDS:
				var a:Vector2 = road[i-1]
				var b:Vector2 = road[i]
				var closest := Geometry2D.get_closest_point_to_segment(rect.get_center(),a,b)
				if rect.grow(Region.ROAD_RADIUS+room.FOOT_RADIUS).has_point(closest):
					verify(false,"encounter touches the road at "+str(closest))
	for site in Sites.COUNT:
		var path:Array = Sites.PATHS[site]
		var terrain := ""
		var block := ""
		for j in range(1,path.size()):
			var a:Vector2 = path[j-1]
			var b:Vector2 = path[j]
			var steps := ceili(a.distance_to(b)/DIRT)
			var start := a
			for i in range(1,steps+1):
				var p := a.lerp(b,float(i)/steps)
				if site>=Sites.VALLEY_COUNT:
					var mask := Region.stones().get_pixelv(Vector2i((p-Region.EXTENT.position).round()))
					if not Region.open_ground(p) or mask.g<.49 or absf(Region.height(p)-Region.height(start))>.3*DIRT:
						terrain = " broken surface "+str(p)
				if sweep(_query,start,p)<1.:
					block = " obstacle "+str(p)
				start = p
		verify(block=="" and terrain=="","walk the dirt track to "+Sites.TITLES[site]+terrain+block)
		var centre:Vector2 = Sites.BOUNDS[site].get_center()
		var covered := true
		for i in Sites.SIZE:
			for p:Vector2 in Sites.turns(site*Sites.SIZE+i):
				covered = covered and Sites.RANGE[site].has_point(p)
				if site>=Sites.VALLEY_COUNT:
					covered = covered and absf(Region.height(p)-Region.height(centre))<.02
		verify(covered,"patrol is on the ground in "+Sites.TITLES[site])

func _wayfinding() -> void:
	var guide := preload("res://room_3d/road_guide.gd").new()
	var paths = room.town.layout
	for i in Region.HIGHWAYS.size():
		var path:Array = Region.HIGHWAYS[i]
		var mid:Vector2 = path[path.size() / 2]
		guide.locate(mid,paths.district(mid))
		verify(not guide.danger and guide.title==Region.MILE_NAMES[i] and
				Region.ENDPOINTS[i][0] in guide.caption and Region.ENDPOINTS[i][1] in guide.caption,
				"both destinations named on "+Region.MILE_NAMES[i])
	const Stops := preload("res://room_3d/wayside.gd")
	for i in Stops.STOPS.size():
		var at := Stops.waypoint(i)
		guide.locate(at,paths.district(at))
		var course:PackedVector2Array = room.atlas.routes.route(Region.HIGHWAYS[i][0],at)
		verify(guide.title==Stops.STOPS[i] and not guide.danger and not course.is_empty() and
				_clear_route(course)=="","roads lead to "+Stops.STOPS[i])
	for name in Region.PLACES:
		var p:Vector2 = Region.PLACES[name]
		guide.locate(p,paths.district(p))
		verify(guide.title==name and guide.caption==Region.LANDINGS[name],"arrival at "+name)
	for site in Sites.COUNT:
		var trail:Array = Sites.PATHS[site]
		var fork:Vector2 = trail[0]
		var arrow := Vector2.from_angle(-Sites.sign_yaw(site))
		guide.locate(fork,paths.district(fork))
		verify(not guide.danger and arrow.dot(fork.direction_to(trail[1]))>.99,"safe fork and sign "+Sites.TITLES[site])
		guide.locate(trail[1],paths.district(trail[1]))
		verify(guide.danger and guide.title==Sites.TITLES[site],"advance warning on "+Sites.TITLES[site])

func _free_pins() -> void:
	var routes = room.atlas.routes
	var rng := RandomNumberGenerator.new()
	rng.seed = 241221
	var samples := 900 if "--stress" in OS.get_cmdline_user_args() else 85
	var checked := 0
	var attempts := 0
	var worst := 0
	var total := 0
	while checked<samples and attempts<samples*4:
		attempts += 1
		var p := Vector2(rng.randf_range(-1000.,1000.),rng.randf_range(-1610.,242.))
		if not Region.outer(p) or not Region.open_ground(p) or Sites.zone(Region.ground(p))!=Sites.NONE:
			continue
		p = routes.nearest(p)
		if not p.is_finite():
			continue
		var start := Time.get_ticks_usec()
		var path:PackedVector2Array = routes.route(p,Region.Road.CROSSROADS)
		var cost := Time.get_ticks_usec()-start
		total += cost
		worst = maxi(worst,cost)
		var reason := _clear_route(path)
		if reason!="":
			verify(false,"from wild pin %s "%p+reason)
		checked += 1
	verify(checked==samples,"free pins from %d wilderness locations"%samples)
	print("MEASURE wild pins mean and worst (ms) ",total*.001/checked," / ",worst*.001)
	for x:float in [Region.Road.LAND.position.x,Region.Road.LAND.end.x]:
		var out := signf(x-Region.Road.MOUTH.x)
		for z:float in [-384.,-503.,-635.,-781.,-841.]:
			var a := Vector2(x-out*3.,z)
			var b := Vector2(x+out*3.,z)
			var path:PackedVector2Array = routes.route(a,b)
			verify(path.size()<=12 and _clear_route(path).is_empty() and sweep(_query,a,b)==1.,
					"walk from the meadow into the open hills at "+str(a))
			verify(Town.Layout.can_stand(Vector2(x-out*.05,z),room.FOOT_RADIUS)
					and Town.Layout.can_stand(Vector2(x+out*.05,z),room.FOOT_RADIUS),"save across "+str(b))
	verify(routes.nearest(Vector2(249,574))==Vector2.INF,"never draw a route through open sea")

func _clear_route(path:PackedVector2Array) -> String:
	if path.size()<2:
		return "no route"
	for i in range(1,path.size()):
		var a := path[i-1]
		var b := path[i]
		if a.distance_to(b)>1.48:
			return "gap from %s to %s"%[a,b]
		if Region.outer(b) and not Region.open_ground(b):
			return "wet or too steep at "+str(b)
		if sweep(_query,a,b)<1.:
			return "blocked from %s to %s"%[a,b]
	return ""

func _tap(button:JoyButton) -> void:
	await pad_button(button,true)
	await pad_button(button,false)

func _grand_tour(riding:bool) -> void:
	# Actual left stick and sprint. Reset supplies at the towns to isolate
	# walking from the hunger system on a journey crossing a full game day.
	const TOLERANCE := .82
	const BUDGET := 155_000
	room.set_view_distance(1,false)
	room.set_camera_assist(false,false)
	var travelled := 0.
	var ticks := 0
	var feet := 0.
	var bad := ""
	# Two itineraries sharing the outer ring. No warps within a trip.
	for trip in [[0,1,2,3,4,5],[8,9,~4,~7,~6]]:
		var start:Vector2 = Region.HIGHWAYS[trip.front()].front()
		var at := start.lerp(Region.HIGHWAYS[trip.front()][1],-.024)
		room.actor.position = Town.Layout.base(at)
		room.actor.velocity = Vector3.ZERO
		room.actor.reset_physics_interpolation()
		await frames(8)
		if riding:
			room.story.horse = "Honey"
			await _tap(JOY_BUTTON_DPAD_LEFT)
			await frames(8)
			await _tap(JOY_BUTTON_A)
			await frames(3*SETTLE_TICKS)
			verify(room.ride.mounted and room.ride.mount_name()==room.story.horse,"whistle and mount at "+str(start))
			if not room.ride.mounted:
				break
			at = Vector2(room.actor.position.x,room.actor.position.z)
		await pad_button(JOY_BUTTON_B,true)
		for index:int in trip:
			var reverse := index<0
			var i := ~index if reverse else index
			var lane:Array = Region.HIGHWAYS[i].duplicate()
			if reverse:
				lane.reverse()
			if i==6:
				lane = [Region.Road.CROSSROADS]+lane
			room.story.satiety = Story.Meals.CAP
			verify(room.atlas.routes.set_pin(at,lane.back(),Region.MILE_NAMES[i]),"pin "+Region.MILE_NAMES[i])
			for goal:Vector2 in lane:
				var blocked := 0
				var best := at.distance_to(goal)
				while at.distance_to(goal)>TOLERANCE:
					steer(at.direction_to(goal).rotated(room.orbit.yaw))
					await frames(1)
					var p:Vector3 = room.actor.position
					var next := Vector2(p.x,p.z)
					feet = maxf(feet,absf(p.y-Town.Layout.street_y(p)))
					travelled += at.distance_to(next)
					at = next
					ticks += 1
					if best>at.distance_to(goal)+.04:
						blocked = 0
						best = at.distance_to(goal)
					else:
						blocked += 1
					if blocked>90 or ticks>BUDGET or room.training.mine()!=null or feet>.01 or room.ride.mounted!=riding:
						bad = "position %s, target %s, ground gap %.3f, frame %d"%[p,goal,feet,ticks]
						break
				if not bad.is_empty():
					break
			verify(bad=="","controller crosses %s after %.0f m in %d ticks "%[Region.MILE_NAMES[i],travelled,ticks]+bad)
			if not bad.is_empty():
				break
		steer(Vector2.ZERO)
		await pad_button(JOY_BUTTON_B,false)
		await frames(SETTLE_TICKS)
		if riding:
			await _tap(JOY_BUTTON_A)
			await frames(3*SETTLE_TICKS)
			verify(not room.ride.mounted and room.ride.index>=0 and room._free(room.actor.position),"dismount beside the road")
			await _tap(JOY_BUTTON_DPAD_LEFT)
			await frames(8)
			verify(room.ride.index<0 and room.story.horse=="Honey","recall keeps the horse")
		if not bad.is_empty():
			break
	print("MEASURE controller %s %.1f m, %d frames, %.4f m off ground"%["ride" if riding else "tour",travelled,ticks,feet])

func _scout() -> void:
	room.hud.show()
	room.hints.show()
	room.hud.fade.hide()
	room.set_view_distance(2,false)
	room.world_time.day = 1
	room.world_time.seconds = 9.25*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	room.set_physics_process(false)
	await _view("bridge",Vector2(36,-98),0.)
	room.atlas._open()
	await frames(4)
	await shot("city")
	room.atlas._zoom(-1)
	await frames(3)
	await shot("road")
	room.atlas._zoom(-1)
	await frames(3)
	await shot("world")
	room.atlas._step(room.atlas.titles.find("Cairnwatch"))
	room.atlas._choose()
	await frames(4)
	await shot("pinned")
	room.atlas._clear()
	room.atlas.close()
	for stop in [["willow",Vector2(-141,78),90.],["west",Vector2(-231,89),111.],["garden",Vector2(-53,151),0.],
			["port",Region.PORT,180.],["sea",Vector2(142,310),-135.],["fork",Vector2(36,-234),0.],
			["camp",Vector2(108,-263),5.],["rest",Vector2(-12,-467),0.],["blue",Vector2(77,-583),-20.],
			["rise",Vector2(26,-728),-56.],["junction",Vector2(39,-859),0.],["mill",Vector2(40,-949),-5.]]:
		await _view(stop[0],stop[1],stop[2])
	await _view("offroad",Vector2(103,-268),-13.)
	await _view("orchard",Vector2(-27,-986),180.)
	await _view("grain",Vector2(91,-990),-133.)
	await _view("grove",Vector2(-20,-203),85.)
	await _view("glade",Vector2(-468,-48),90.)
	await _view("highcamp",Vector2(563,-1451),-7.)
	await _view("mist",Vector2(-555,-1458),90.)
	await _view("amber",Vector2(418,31),35.)
	# Towns face different approaches. Look into the square from a real road.
	for stop in [["Mossbell",Region.MOSS+Vector2(54.,-2.),78.],
			["Cinderstep",Region.CINDER+Vector2(2.,36.),-9.],
			["Cairnwatch",Region.CAIRN+Vector2(-34.,1.),-81.],
			["Crownmere",Region.CROWN+Vector2(-37.,.5),-78.],
			["Tideglass",Region.TIDE+Vector2(0.,40.),-9.],
			["Driftlight",Region.DRIFT+Vector2(-38.,1.),-81.]]:
		await _view(stop[0],stop[1],stop[2])
	await _view("spire",Region.CAIRN+Vector2(-63.,0.),-90.)
	await _view("lamp",Region.TIDE+Vector2(0.,64.),0.)
	await _view("plaza",Region.CROWN+Vector2(0.,6.),7.)
	await _view("warning",Vector2(48.,-259.),-17.)
	const Stops := preload("res://room_3d/wayside.gd")
	for i in [0,2,4]:
		var outward := Stops.away(i)
		await _view("wayside"+str(i),Stops.seat(i)-outward*9.,rad_to_deg(atan2(-outward.x,-outward.y)))

func _view(label:String,at:Vector2,yaw:float) -> void:
	room.hud._process(room.hud.NOTICE_TIME)
	var town = room.town
	var stream = town.stream
	var point := Vector3(at.x,0,at.y)
	point.y = Town.Layout.street_y(point)
	room.actor.position = point
	room.actor.rotation.y = PI+deg_to_rad(yaw)
	room.actor.reset_physics_interpolation()
	for tick in stream.catalog.size()+stream.detail_count+2:
		stream.tick(town,room.actor.position,1./60)
		if stream.settled():
			break
	town.highlands.advance(at)
	room.orbit.yaw = deg_to_rad(yaw)
	room.orbit.pitch = deg_to_rad(9. if Region.PLACES.has(label) or label in ["spire","lamp","rise","offroad","junction","highcamp"] else 18.)
	if label=="plaza":
		room.orbit.pitch = deg_to_rad(39.)
	room.orbit.desired_distance = 11.
	room.orbit._frame(1.)
	room.update_prompts()
	await frames(6)
	await shot(label)
