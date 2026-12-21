extends "res://room_3d/town_check.gd"
## Check each passing lane in both directions, not just the atlas graph.
const Region := Town.Layout.Region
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
	print("Checked ",_passes," road stretches")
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
	for city in Region.PLACES:
		await _view(city,Region.PLACES[city]+Vector2(0,25),-16.)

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
	room.orbit.pitch = deg_to_rad(10. if Region.PLACES.has(label) else 21.)
	room.orbit.desired_distance = 11.
	room.orbit._frame(1.)
	room.update_prompts()
	await frames(6)
	await shot(label)
