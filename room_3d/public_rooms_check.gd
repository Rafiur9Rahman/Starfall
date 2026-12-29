extends "res://room_3d/kitchen_check.gd"
## Move the fixture between settlements only. In town both journeys, all
## thresholds, seated orders, board and after-hours counter use real input.
const Sites := Meals.Branch
const Doors := preload("res://room_3d/shop_catalog.gd")
const ARM := 1.27
const APPROACH := 1.67
const BEHIND := Vector3(1.41,0,1.41)
const STEPS := 390
const CLOSE := .135
const RETURN := Vector3(0,0,5.92)
const DESK_AISLE := -3.14
const CHART_END := 3.016
const STEP_BACK := 3.14
const SIGHT_STEPS := [Sites.MAT,STEP_BACK,3.83,4.62,5.52]
const HANDLE_Y := 1.57
const CAMERA_VIEWS := [[0,10,6],[0,19,8],[0,30,13],[17,30,13],[-17,30,13],[34,19,13],[-34,19,13]]
const BAR_FEE := Story.Money.SILVER
const MAX_TURN := 1.65
const EXTRA_STEPS := 4.
# Existing routes in 0.23.1. Saves validate the exact elapsed time.
# Moving an inactive prop must not rewrite the turns of a live commute.
const MILL_WALKS := {
	"ena/walk":[Vector2(52,-980),Vector2(50.5,-978.5),Vector2(49,-977),Vector2(46.5,-977),Vector2(44,-977),
		Vector2(44,-976),Vector2(42,-974),Vector2(42,-971),Vector2(44,-969),Vector2(44,-968),Vector2(44.4,-967.9)],
	"senn/walk":[Vector2(49,-965),Vector2(47.5,-963.5),Vector2(46,-962),Vector2(44,-962),Vector2(43.5,-961.5)],
	"rue/lodging":[Vector2(42,-959),Vector2(40,-961),Vector2(40,-965),Vector2(40,-969),Vector2(38,-971),
		Vector2(38,-972),Vector2(36,-974),Vector2(36,-976),Vector2(35,-977),Vector2(32,-977)]
}

const PANES_PER_VISIT := 6
const CUTS_PER_VISIT := 6
const SIGN_VIEW := Vector3(0,3,3)
var ordinary_walls := 0
var ordinary_windows := 0
var ordinary_lamps := 0
var tested_chairs:Array[String] = []
var lunch_update:PackedFloat32Array
var lunch_seat:Node3D

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	room.save_path = temp_path
	add_child(room)
	await frames(10)
	verify(room.story.start_adventurer(),"first arrival")
	room.lodge.check_out(room.story)
	room.set_view_distance(0,false)
	room.set_camera_assist(false,false)
	room._travel(true,false)
	await frames(6)
	_baseline()
	_side_walls()
	_proofing_racks()
	_walks()
	for key:String in MILL_WALKS:
		var turns:Array[Vector2] = []
		for mark:Vector3 in room.living.lines.paths[key]:
			turns.append(Vector2(mark.x,mark.z))
		verify(Array(turns)==MILL_WALKS[key],"preserve every turn in "+key)
	var selected := OS.get_cmdline_user_args()
	for i in Sites.TOWNS.size():
		var city:String = Sites.TOWNS[i]
		if "--only" in selected and city not in selected:
			continue
		var earlier := errors
		await _pair(city,Sites.KITCHENS[i],Sites.HALLS[i])
		if earlier!=errors or not room.outside:
			verify(false,"interrupted the visit in "+city)
			break
	if not errors:
		_direct_arrival()
		_restore_bays()
	await _leave_while_loading()
	print("PUBLIC ROOMS failures: ",errors)
	get_tree().quit(int(errors>0))

# Check the meshes before batching, including the scaled rolls. A
# gap of only a few centimetres shows up at the player's eye level.
func _proofing_racks() -> void:
	var front = room.town.frontage
	var mill = front.artists.mill_bakery
	var crust:Material = room.town.kit.mat(mill.THATCH)
	for place:String in ["window","rear","trolley"]:
		var piece := Node3D.new()
		var expected := 0
		match place:
			"window":
				mill.facade(front,piece)
				expected = 6
			"rear":
				mill.rear(piece)
				expected = 3
			"trolley":
				mill.stores(piece)
				expected = 10
		var rolls:Array[Vector3] = []
		var boards:Array[AABB] = []
		for child in piece.get_children():
			if child is MeshInstance3D:
				var bounds:AABB = child.transform*child.get_aabb()
				if child.mesh is SphereMesh and child.material_override==crust:
					var bottom := bounds.get_center()
					bottom.y = bounds.position.y
					rolls.append(bottom)
				elif bounds.size.x>1. and bounds.size.y<.2:
					boards.append(bounds)
		var supported := 0
		for bottom:Vector3 in rolls:
			for board in boards:
				if board.has_point(bottom) and board.end.y-bottom.y<EPS:
					supported += 1
					break
		piece.free()
		verify(supported==expected and rolls.size()==expected,
				"Suncrest %s · %d of %d rolls rest on their shelf"%[place,supported,expected])

# An observer in a different town should never have to load the art
# for its guests to walk against the right wall. Check every side plane
# and both sloping returns before the first kitchen is furnished.
const EDGE_CLEARANCE := .923
const WINDOW_OFFSET := 1.784
const DISPLAY_CLEARANCE := 1.521
const DISPLAY_MARGIN := .045

func _side_walls() -> void:
	var old:int = room.actor.collision_mask
	room.actor.collision_mask = room.PERIMETER_LAYER
	verify(room.shops.branches.art.is_empty(),"no regional furnishings at the capital")
	var seat_shape:Shape3D
	for id:String in Sites.IDS:
		var edges:int = 5+Sites.BAYS.get(id,[]).size()*2+Sites.display_count(id)
		var shell:Node3D = room.shops.branches.rooms[id]
		var fixed := 0
		var shared := true
		for body:StaticBody3D in shell.find_children("*","StaticBody3D",true,false):
			if body.collision_layer==room.PERIMETER_LAYER and body.get_shape_owners().size()==edges:
				fixed += 1
			if body.get_parent() not in room.shops.chairs[id]:
				continue
			var form := body.shape_owner_get_shape(body.get_shape_owners()[0],0)
			if not seat_shape:
				seat_shape = form
			shared = shared and seat_shape==form
		verify(fixed==1 and shared and seat_shape!=null,"one fixed perimeter and a common chair shape · "+id)
		_displays(id,0,Transform3D(Basis.IDENTITY,-Doors.EXIT))
		for side:float in [-1.,1.]:
			var edge := Sites.rails(id,side)
			for i in edge.size()-1:
				var frame := Sites.panel(edge[i],edge[i+1])
				var straight := edge[i].x==edge[i+1].x
				if straight:
					_displays(id,int(side),frame)
				var start := frame*(Vector3.BACK*DISPLAY_CLEARANCE)
				var end := frame*(Vector3.FORWARD*EDGE_CLEARANCE)
				var at := Sites.origin(id)
				verify(Sites.on_floor(id,start) and not Sites.on_floor(id,end)
					and room._free(at+start) and room._free(at+end)
					and not room._free(at+frame.origin) and not room._clear_step(at+start,at+end),
					"unloaded side wall · %s %s"%[id,frame.origin])
	room.actor.collision_mask = old

func _displays(id:String,side:int,frame:Transform3D) -> void:
	for cabinet:Vector3 in Sites.displays(id,side):
		var z:float = cabinet.z+room.FOOT_RADIUS
		var at := Sites.origin(id)+frame*Vector3(cabinet.x,0,z)
		var margin := frame.basis.z*DISPLAY_MARGIN
		verify(room._free(at+margin) and not room._free(at-margin),"solid display · %s %d %s"%[id,side,cabinet])

# A saved position beyond the old rectangle can be a good place to
# stand by the window. A matching point past the splayed corner is not.
func _restore_bays() -> void:
	for id:String in Sites.BAYS:
		for wing:Vector3 in Sites.BAYS[id]:
			var x := signf(wing.x)*(Sites.FLOOR.x*.5+absf(wing.x)-EDGE_CLEARANCE)
			# Stand under the window, clear of the display in the middle.
			var saved := Sites.origin(id)+Vector3(x,0,wing.y+WINDOW_OFFSET)
			room.guild.place(room,room.story,true,saved,false,id)
			verify(room._free(saved) and room.actor.position.is_equal_approx(saved),"resume in the window bay · %s %s"%[id,wing])
			if not Sites.displays(id,int(signf(wing.x))).is_empty():
				var blocked := Sites.origin(id)+Vector3(x,0,(wing.y+wing.z)*.5)
				room.guild.place(room,room.story,true,blocked,false,id)
				verify(not room._free(blocked) and room.actor.position.is_equal_approx(Sites.origin(id)+Doors.ENTRY),
					"return to the mat from the display · %s %s"%[id,wing])
			var corner := Sites.origin(id)+Vector3(x,0,-Sites.FLOOR.y*.5+.52)
			room.guild.place(room,room.story,true,corner,false,id)
			verify(room._free(corner) and room.actor.position.is_equal_approx(Sites.origin(id)+Doors.ENTRY),
				"reject a clear point outside the corner · %s %s"%[id,wing])
			room.guild.place(room,room.story,false,Vector3.INF,false,id)

# Skip the approach, as when continuing inside or connecting to
# a host. A rapid return can reuse the window even without a tick.
func _direct_arrival() -> void:
	var branch = room.shops.branches
	branch.close_views()
	branch._anchor = Vector2.INF
	for id:String in ["chart_hall","star_pier"]:
		room.guild.place(room,room.story,true,Vector3.INF,false,id)
		var path:String = branch.Windows.sheet(id)
		verify(branch._views.keys()==[id] and not branch._loading.has(id)
			and branch._views[id] is Texture2D and ResourceLoader.has_cached(path),
			"one window sheet when arriving directly · "+id)
		var first:Texture2D = branch._views.get(id)
		_check_fittings(id,true)
		room.guild.place(room,room.story,false,Vector3.INF,false,id)
		room.guild.place(room,room.story,true,Vector3.INF,false,id)
		verify(first!=null and branch._views.get(id)==first,"reuse window on immediate return · "+id)
		room.guild.place(room,room.story,false,Vector3.INF,false,id)
		_check_fittings(id,false)
	# Camera guidance is independent of the street collision option.
	room.set_entry_guidance(false,false)
	var orbit = room.orbit
	var saved := Vector3(orbit.yaw,orbit.pitch,orbit.desired_distance)
	room.guild.place(room,room.story,true,Vector3.INF,false,"bell_nursery")
	room.guild.place(room,room.story,false,Vector3.INF,false,"bell_nursery")
	verify(Vector3(orbit.yaw,orbit.pitch,orbit.desired_distance)==saved and room.exit_input.is_zero_approx(),
			"leave guidance off across both doorways")
	room.set_entry_guidance(true,false)
	branch.prepare_near(Vector2.ZERO,0.)
	verify(branch._views.is_empty(),"release restored window on leaving the district")

# A player can go back to the title as soon as two windows are
# requested. Teardown still owes the loader one get per request.
func _leave_while_loading() -> void:
	var branch = room.shops.branches
	for id:String in Sites.IDS:
		if branch._loading.size()>=2:
			break
		branch._request_view(id)
	var retry:Array = branch._loading.keys()
	verify(retry.size()>=2,"two pending windows on exit")
	await finish_audio_check()
	verify(branch._loading.is_empty() and branch._views.is_empty(),"release windows even on immediate exit")
	var next := preload("res://room_3d/branch_rooms.gd").new()
	for id:String in retry:
		next._anchor = Sites.step(id)
		next._request_view(id)
		if next._loading.has(id):
			next._collect_view(id)
		verify(next._views.get(id) is Texture2D,"fresh street view after immediate exit · "+id)
	next.close_views()

# Both the walking and mounted tests start outside. Keep the pre-existing
# capital cutaways and weather windows in the totals on either route.
func _baseline() -> void:
	ordinary_windows = room.town.weather._windows.size()
	ordinary_lamps = room.town.weather._lamps.size()
	ordinary_walls = room.walls.size()
	verify(ordinary_windows>0 and ordinary_walls>0,"capital panes and cutaways present before this trip")

func _pair(city:String,food:String,hall:String) -> void:
	var s = room.story
	s.coins = Story.START_COIN
	s.satiety = TARGET
	s.bag.clear()
	room.world_time.seconds = DAY*Clock.HOUR_SECONDS
	room.refresh_weather()
	print("VISIT ",city," ",food," and ",hall)
	for id in [food,hall]:
		var point := Sites.door(id)-Sites.facing(id)*3.
		verify(room.restore_street(Town.Layout.base(point)) and
			room.actor.position.distance_to(Town.Layout.base(Sites.step(id)))<EPS,
			"recover a saved position inside the new shell · "+id)
		_sightlines(id)
		if city=="Suncrest":
			verify(room.town.valley.stone(Sites.door(id)) and room.town.valley.stone(Sites.step(id)),
					"stone all the way to the mat · "+id)
	await _place_outdoors(Sites.centre(food))
	if city=="Tideglass":
		await _market_canopy()
	await _directions(city,food,hall)
	if not await _walk_to(food,city+" centre"):
		return
	if not await _enter(food) or not await _lunch(food,city) or not await _leave(food):
		return
	if not await _walk_to(hall,food) or not await _enter(hall):
		return
	if hall=="sail_hall" and not await _sighting_glass(hall):
		return
	if not await _register(hall,city) or not await _leave(hall):
		return
	await frames(CLOSE_TICKS)
	room.world_time.seconds = NIGHT*Clock.HOUR_SECONDS
	room.refresh_weather()
	if not await _walk_to(food,hall) or not await _enter(food):
		return
	_revisit(food)
	await _closed_tables(food)
	await _hatch(food,city)
	if not await _leave(food):
		return
	verify(room.outside and room.story.order.member and room._free(room.actor.position),"return to the same street in "+city)
	await _restore_beside_server(food)

# A diner might have saved while a server was across the room. Check
# that a cold restore at their home point falls back to the clear entry.
func _restore_beside_server(site:String) -> void:
	var server:Waiter = room.dining.staff[site]
	var blocker := server.set_piece.lane.blocker
	var saved := blocker.global_position
	var test = room._feet_at(saved)
	test.collision_mask = room.FURNITURE_LAYER|room.PERIMETER_LAYER
	verify(server.state==Waiter.Phase.HOME and blocker.collision_layer==0 and blocker.collision_mask==0
			and room.get_world_3d().direct_space_state.intersect_shape(test,1).is_empty(),
			"inactive server leaves a free landing in "+site)
	room.guild.place(room,room.story,true,saved,false,site)
	verify(room.actor.position.is_equal_approx(Sites.origin(site)+Doors.ENTRY) and not room._free(saved)
			and room._free(room.actor.position),"wake before checking a saved landing in "+site)
	room.guild.place(room,room.story,false,Vector3.INF,false,site)
	await frames(2)
	verify(blocker.collision_layer==0 and blocker.collision_mask==0,"last visitor out of "+site)

# Reproduce the wide reverse shot on the two rides into Tideglass.
# In manual mode the lens was inside Corin's blue nameplate. Preserve
# the choice of zoom, keep the groceries, and return the cover on turn.
func _market_canopy() -> void:
	var orbit = room.orbit
	var pitch:float = orbit.pitch
	var at:Vector2 = Sites.K.TIDE
	await _place_outdoors(at+Vector2(-.298,-1.152))
	var expected := Town.Layout.base(at+room.town.arrivals.MARKET_EDGE)
	var cover:Node3D
	for i in 180:
		for sign:Node3D in room.town.valley.roadside.signs:
			if sign.name=="Market awning" and sign.global_position.distance_to(expected)<.1:
				cover = sign
				break
		if cover:
			break
		await frames(1)
	verify(cover!=null,"market cloth streamed beside the kitchen")
	if cover:
		orbit.yaw = deg_to_rad(-132.)
		orbit.pitch = deg_to_rad(10.)
		orbit.desired_distance = 13.4
		orbit._frame(1.)
		await frames(4)
		verify(not cover.visible and cover.get_parent().is_visible_in_tree() and not orbit.assist_outdoors
			and is_equal_approx(orbit.distance,13.4),"see the Guild through the awning at full manual zoom")
		orbit.yaw = 0.
		orbit._frame(1.)
		await frames(4)
		verify(cover.is_visible_in_tree(),"restore the nameplate on turning back to the fish stall")
	orbit.pitch = pitch
	await _place_outdoors(at)

# Sample the assisted camera without giving it any extra room. A
# player's shoulder and zoom can change, but never the saved settings.
func _sightlines(id:String) -> void:
	var orbit = room.orbit
	var original := Vector3(orbit.yaw,orbit.pitch,orbit.desired_distance)
	var assisted:bool = orbit.assist_outdoors
	var foot:Vector3 = room.actor.position
	var front := Sites.facing(id)
	var door := Town.Layout.base(Sites.door(id))
	var handle := door+Vector3.UP*HANDLE_Y
	var clear := true
	room.set_camera_assist(true,false)
	for run:float in SIGHT_STEPS:
		room.actor.position = Town.Layout.base(Sites.door(id)+front*run)
		if not room._free(room.actor.position):
			clear = false
		for view in CAMERA_VIEWS:
			orbit.yaw = atan2(front.x,front.y)+deg_to_rad(view[0])
			orbit.pitch = deg_to_rad(view[1])
			orbit.desired_distance = view[2]
			orbit._frame(1.)
			if not orbit.lens.is_position_in_frustum(handle):
				print("MISS ",id," from ",run," at ",view)
				clear = false
	room.actor.position = foot
	orbit.yaw = original.x
	orbit.pitch = original.y
	orbit.desired_distance = original.z
	room.set_camera_assist(assisted,false)
	orbit._frame(1.)
	verify(clear,"see the handle from the mat to the far side of the lane · "+id)

func _directions(city:String,food:String,hall:String) -> void:
	var map = room.atlas
	var prior:String = map.routes.label
	await pad(VIEW)
	await pad(LOOK)
	verify(map.visible and map.titles[map.selected]==map.kitchen_title(city),"find "+city+" takeaway first")
	for id in [food,hall]:
		await pad(JOY_BUTTON_DPAD_DOWN)
		var label:String = map.titles[map.selected]
		verify(map.visible and map.places[label]==Sites.step(id) and map.cursor==Sites.step(id),"next row is the door · "+id)
	await pad(JOY_BUTTON_B)
	verify(not map.visible and prior==map.routes.label,"preview both without changing the trail")

func _walk_to(id:String,from:String) -> bool:
	var matrix = room.atlas.routes
	var path:PackedVector2Array = matrix.route(room.atlas.location(room),Sites.step(id))
	if path.is_empty():
		verify(false,"directions "+from+" to "+id)
		return false
	var distance := 0.
	for i in range(1,path.size()):
		distance += path[i].distance_to(path[i-1])
	var direct := path[0].distance_to(path[-1])
	verify(distance<=direct*MAX_TURN+EXTRA_STEPS,"short public approach from "+from+" to "+id)
	var okay:bool = await _walk(path) and room.town.nearest()==id
	print("WALK ",from," → ",id," ",snappedf(distance,.01)," m  at ",room.actor.position," · ",room.town.nearest())
	verify(okay and room._free(room.actor.position),"reach the correct door from "+from)
	# The last hot order at Forge Kitchen keeps us at the table
	# until after 20:00. That first walk to the Guild is at night.
	_check_lamp(id,Meals.packed(room.world_time))
	return okay

# Start in daylight and walk back from the Guild for a late parcel.
# The restaurant cell may already have been released and rebuilt.
func _check_lamp(id:String,night:bool) -> void:
	var weather = room.town.weather
	var matches := 0
	var lit:bool = weather._brightness>0.
	var correct:bool = lit==night and weather._lamps.size()==weather._power.size()
	for i in weather._lamps.size():
		var lamp:OmniLight3D = weather._lamps[i]
		if not is_instance_valid(lamp):
			correct = false
			continue
		if lamp.name!=id+" lamp":
			continue
		matches += 1
		correct = correct and lamp.is_visible_in_tree()==lit and lamp.distance_fade_enabled and (
			is_equal_approx(lamp.light_energy,weather._power[i]*weather._brightness))
	verify(correct and matches==1 and weather._lamps.size()<=ordinary_lamps+2,
		"one lamp with the current clock at %s · %.2f h"%[id,room.world_time.hour()])

func _enter(id:String) -> bool:
	var branch = room.shops.branches
	verify(branch.art.has(id) and not branch._jobs.has(id),"ready by the time we reach the handle · "+id)
	var zoom:float = room.orbit.desired_distance
	await through_public_door()
	var okay:bool = not room.outside and room.shop_id==id
	verify(okay and room._free(room.actor.position) and is_equal_approx(zoom,room.orbit.desired_distance),"manual entrance to "+id)
	var root:Node3D = room.shops.roots[id]
	verify(root.get_meta(&"view_sheet","")==id and root.get_meta(&"pane_count",0)>=6,"views of the local street in "+id)
	_check_fittings(id, true)
	if okay and id not in tested_chairs:
		await _armrests(id)
		tested_chairs.append(id)
	return okay

# The six panes share the frame and day/night atlas but need individual
# projections. A hidden room keeps no live binding to that street.
func _check_fittings(id:String,inside:bool) -> void:
	if inside and id in Sites.KITCHENS:
		var person:Node3D = room.dining.staff[id].set_piece.staff
		verify(not room._free(person.global_position),"server has a solid place in "+id)
	var root:Node3D = room.shops.roots[id]
	var windows:Array = room.town.weather._windows
	var frames := 0
	var panes := {}
	var correct := true
	for piece:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if piece.mesh==room.shops.branches.fittings.chairs[Sites.town(id)]:
			frames += 1
		var mat := piece.material_override as ShaderMaterial
		if mat and mat.shader==room.shops.Windows.VIEW:
			correct = correct and not panes.has(mat) and windows.has(mat)==inside
			correct = correct and (mat.get_shader_parameter("street")!=null)==inside
			panes[mat] = true
	verify(frames==room.shops.chairs[id].size() and frames>0,"one frame per chair · "+id)
	verify(correct and panes.size()==PANES_PER_VISIT and windows.size()==ordinary_windows+(PANES_PER_VISIT if inside else 0),
		"six independent street views only while indoors · "+id)
	var art = room.shops.branches.art[id]
	var stove = art.stove
	var fittings = room.shops.branches.fittings
	var surround:Mesh = fittings.surrounds.get(Sites.town(id))
	var local := false
	for part in stove.fire.get_parent().get_children():
		if part is MeshInstance3D and part.mesh==surround:
			local = true
	verify(local and stove.fire.mesh==fittings.coals and stove.fire.is_visible_in_tree()==inside,
		"one local surround and a shared fire visible only during the visit · "+id)
	if id in Sites.KITCHENS:
		var closed := Meals.packed(room.world_time)
		verify(stove.cooking.is_visible_in_tree()==(inside and not closed) and
			stove.cover.is_visible_in_tree()==(inside and closed),"match the counter on arrival and release · "+id)
	var sign:Node3D = art.signs
	var faces:int = CUTS_PER_VISIT+2*Sites.BAYS.get(id,[]).size()
	var total := ordinary_walls+(faces if inside else 0)
	verify(room.walls.has(sign)==inside and room.walls.size()==total,"cut away only the room in use · "+id)
	if inside:
		var lens:Camera3D = room.orbit.lens
		var view := lens.global_transform
		lens.global_position = sign.to_global(SIGN_VIEW)
		room.orbit.indoor_cutaway(lens)
		var legible := sign.is_visible_in_tree()
		lens.global_position = sign.to_global(SIGN_VIEW*Vector3(1,1,-1))
		room.orbit.indoor_cutaway(lens)
		verify(legible and not sign.visible and sign.get_parent().is_visible_in_tree(),
			"read the sign from the floor and clear it from behind · "+id)
		for part in ["Fire","Pantry"]:
			var display := root.get_node_or_null(part) as Node3D
			if not display or not is_zero_approx(display.rotation.y):
				continue
			lens.global_position = root.to_global(Vector3(0,4,-9.))
			room.orbit.indoor_cutaway(lens)
			var clear:bool = not display.is_visible_in_tree() and not room._free(display.global_position)
			lens.global_position = root.to_global(Vector3(0,4,9.))
			room.orbit.indoor_cutaway(lens)
			verify(clear and display.is_visible_in_tree(),"clear the exit view and keep the %s solid · %s"%[part,id])
		_rafters(root,id,lens)
		_read_sign(root,id,lens)
		_over_table(id,lens)
		if id=="mill_bakery":
			_bakery_aisle(id,lens)
		lens.global_transform = view
		room.orbit.indoor_cutaway(lens)

# Poses reached at floor level behind the display. Look down past the
# name or stock line, then come around and read it from the aisle.
const WALK_BEHIND := {
	"grain_lodge":["Registrar/Nameplate",Vector3(-3.183,0,-.401)],
	"bell_nursery":["Board",Vector3(7.133,0,-6.309)],
	"reading_hall":["Board",Vector3(9.195,0,-4.98)],
	"star_pier":["Bar/Menu",Vector3(7.813,0,-6.352)],
	"mill_bakery":["Fire/Chimney crown",Vector3(-3.1,0,-5.997)]
}

func _read_sign(root:Node3D,id:String,lens:Camera3D) -> void:
	if id not in WALK_BEHIND:
		return
	var part:Node3D = root.get_node(WALK_BEHIND[id][0])
	var tag:Label3D = part.find_children("*","Label3D",true,false)[0]
	if id=="bell_nursery":
		tag = room.shops.branches.art[id].bulletin
	var feet:Vector3 = room.actor.position
	room.actor.position = root.to_global(WALK_BEHIND[id][1])
	var free:bool = room._free(room.actor.position)
	var head:Vector3 = room.actor.position+Vector3.UP*room.orbit.HEAD
	lens.global_position = head.lerp(tag.global_position,1.85)
	room.orbit.indoor_cutaway(lens)
	var clear := not tag.is_visible_in_tree()
	room.actor.position = feet
	lens.global_position = tag.to_global(Vector3.BACK*2.5)
	room.orbit.indoor_cutaway(lens)
	verify(free and clear and tag.is_visible_in_tree(),"lettering follows the display in both directions · "+id)

# Follow the same visibility rule as the walls. At the hinge height
# even an angled turn should clear the entire beam and all its trim.
func _rafters(root:Node3D,id:String,lens:Camera3D) -> void:
	var roof := root.get_node("Rafters") as MeshInstance3D
	var line:float = roof.global_position.y-room.orbit.CUT_DISTANCE
	var pos := root.global_position
	var clean := true
	for y:float in [1.5,line-.05,line+.05,line+3.,2.]:
		lens.global_position = pos+Vector3(1.,y,5.)
		room.orbit.indoor_cutaway(lens)
		clean = clean and roof.is_visible_in_tree()==(y<line)
	verify(clean and roof.get_aabb().end.z<room.orbit.CUT_DISTANCE and
		roof.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"cut away the whole lining before the lens reaches a beam · "+id)

# Looking from the aisle at the bakery oven. The centre of the lens
# just clears the chair. Its outer spindles still reach the hood.
const MILL_AISLE := Vector3(2.374,0,-3.129)
const MILL_EYE := Vector3(1.249,1.794,1.988)

func _bakery_aisle(id:String,lens:Camera3D) -> void:
	var feet:Vector3 = room.actor.position
	var pos := Sites.origin(id)
	room.actor.position = pos+MILL_AISLE
	lens.global_position = pos+MILL_EYE
	room.orbit.indoor_cutaway(lens)
	var faded := 0
	for chair:Node3D in room.shops.chairs[id]:
		if chair in room.orbit.faded:
			faded += 1
	lens.global_position = room.actor.position+Vector3.UP*HIGH_VIEW
	room.orbit.indoor_cutaway(lens)
	var restored := true
	for chair:Node3D in room.shops.chairs[id]:
		restored = restored and chair not in room.orbit.faded
	verify(room._free(room.actor.position) and faded==1 and restored,"clear just the spindle between the baker and the lens")
	room.actor.position = feet

# An over-table view can pass through a press or loom without ever
# crossing its legs. Look through each town's craft, then directly up
# the aisle. The camera should briefly soften only the obstructing model.
const CRAFT_TABLE := "Table1"
const HIGH_VIEW := 7.
const BEYOND_WORK := 1.54

func _over_table(id:String,lens:Camera3D) -> void:
	var art = room.shops.branches.art[id]
	var work:Node3D = room.shops.roots[id].get_node(CRAFT_TABLE if id in Sites.HALLS else "Candle0")
	if id in Sites.KITCHENS:
		verify(art.candle_tables.size()==Sites.tables(id).size(),"each table keeps an independent taper · "+id)
	verify(work in art.sight_boxes,"measure the raised work · "+id)
	if work not in art.sight_boxes:
		return
	var centre:Vector3 = work.to_global(art.sight_boxes[work].get_center())
	var head:Vector3 = room.actor.position+Vector3.UP*room.orbit.HEAD
	lens.global_position = head.lerp(centre,BEYOND_WORK)
	room.orbit.indoor_cutaway(lens)
	var faded:bool = work in room.orbit.faded and not room.orbit.faded[work].is_empty()
	var original:Array = room.orbit.faded.get(work,[])
	lens.global_position = head+Vector3.UP*HIGH_VIEW
	room.orbit.indoor_cutaway(lens)
	var reset:bool = work not in room.orbit.faded
	for entry in original:
		var mesh:MeshInstance3D = entry[0]
		var current := mesh.material_override if entry[1]<0 else mesh.get_surface_override_material(entry[1])
		reset = reset and current==entry[2]
	verify(faded and reset,"see the player past the work and restore the surface · "+id)

# Clear both directions with the player capsule, walking the centre
# aisle, across the end of the bench and in to the nearer arm. A cross
# bench may need a turn at the back row. Keep the actual chair axes.
const TABLE_ENDS := [ARM,1.54,1.78,2.03]
const FRONT_AISLE := 5.94
const SIDE_AISLE := -1.92
const STACKS := -4.469

func _seat_from_door(start:Vector3,chair:Node3D,side:float) -> bool:
	var along := chair.global_basis.x*side
	var arm := chair.global_position+along*ARM
	if not room._free(arm):
		return false
	room.actor.position = arm
	if room.nearest_chair()!=chair or room.shops.target(room)!="seat":
		return false
	for stride:float in TABLE_ENDS:
		var end := chair.global_position+along*stride
		if not _both_ways(end,arm):
			continue
		for z in [end.z,FRONT_AISLE,SIDE_AISLE,DESK_AISLE,STACKS]:
			var corner := Vector3(start.x,start.y,z)
			var turn := Vector3(end.x,end.y,z)
			if not _both_ways(start,corner) or not _both_ways(corner,turn) or not _both_ways(turn,end):
				continue
			room.occupied = chair
			var exits:Array[Vector3] = room._seat_exits()
			var clear:bool = not exits.is_empty() and room._approach_chair(exits)
			room.occupied = null
			return clear
	return false

func _both_ways(a:Vector3,b:Vector3) -> bool:
	return room._clear_step(a,b) and room._clear_step(b,a)

func _armrests(id:String) -> void:
	var start:Vector3 = room.actor.position
	var previous:PackedVector3Array = room.approach
	for chair:Node3D in room.shops.chairs[id]:
		var clear := _seat_from_door(start,chair,1.) or _seat_from_door(start,chair,-1.)
		verify(clear,"free arm, selectable chair and a way back · %s %s"%[id,chair.position])
	room.approach = previous
	room.actor.position = start
	if id in Sites.KITCHENS:
		await _handoffs(room.dining.staff[id])

# A waiter does not leave the table as soon as the tray is empty.
# While the server is handing over any of the eight plates, check a
# clear way to stand for every diner, including the guest being served.
func _handoffs(server:Waiter) -> void:
	var kitchen := server.set_piece
	var lane := kitchen.lane
	var gap:float = room.FOOT_RADIUS+lane.RADIUS
	var start := kitchen.staff.position
	var original := {}
	var alternates := 0
	for guest:Node3D in server.chairs:
		room.occupied = guest
		original[guest] = room._seat_exits()
	room.occupied = null
	for chair:Node3D in server.chairs:
		var at:Vector3 = server.route(chair)[-1]
		var local := chair.transform.affine_inverse()*at
		var beside := is_equal_approx(absf(local.x),Sites.AISLE) and is_equal_approx(local.z,Sites.HAND)
		kitchen.staff.position = at
		# Body transforms reach the physics space on the following step.
		await room.get_tree().physics_frame
		await room.get_tree().physics_frame
		var feet := kitchen.staff.global_position
		verify(beside and not room._free(feet),"serve beside the arm · %s %s"%[server.site,chair.position])
		for guest:Node3D in server.chairs:
			var result := _stand_beside(guest,original[guest],feet,gap)
			verify(result>=0,"stand from %s %s during service at %s"%[server.site,guest.position,chair.position])
			alternates += maxi(0,result)
	verify(alternates>0,"changed arms for the server · %s · %d departures"%[server.site,alternates])
	kitchen.staff.position = start
	await room.get_tree().physics_frame
	await room.get_tree().physics_frame

# Exercise the real departure decision from both arms. A clear landing
# is not enough if the middle of the stand animation hits the server.
func _stand_beside(guest:Node3D,arrivals:Array[Vector3],feet:Vector3,gap:float) -> int:
	var start:Vector3 = room.actor.position
	var approach:PackedVector3Array = room.approach
	var standing:Vector3 = room.standing_point
	room.actor.position = guest.global_position
	room.occupied = guest
	var clear:Array[Vector3] = room._seat_exits()
	var changes := 0
	var ok := not arrivals.is_empty()
	for prior:Vector3 in arrivals:
		room.approach = PackedVector3Array([prior])
		room.sitting = true
		room._stand()
		var exit:Vector3 = room.standing_point
		var nearest := Geometry3D.get_closest_point_to_segment(feet,guest.global_position,exit)
		if room.sitting or exit not in clear or nearest.distance_to(feet)<gap:
			ok = false
		if prior not in clear:
			changes += 1
		elif prior!=exit:
			ok = false
	room.actor.position = start
	room.occupied = null
	room.sitting = false
	room.standing_point = standing
	room.approach = approach
	return changes if ok else -1

func _inside(end:Vector3) -> bool:
	var goal := Sites.origin(room.shop_id)+end
	for i in STEPS:
		var delta:Vector3 = goal-room.actor.position
		if delta.length()<=CLOSE:
			break
		steer(Vector2(delta.x,delta.z).normalized().rotated(room.orbit.yaw))
		await frames(1)
	steer(Vector2.ZERO)
	await frames(6)
	var here:Vector3 = room.actor.position
	if goal.distance_to(here)<CLOSE*2.:
		return true
	verify(false,"walk to %s from %s in %s"%[end,here-Sites.origin(room.shop_id),room.shop_id])
	return false

func _leave(id:String) -> bool:
	var point:Vector3 = room.actor.position-Sites.origin(id)
	if not await _inside(Vector3(0,0,point.z)) or not await _inside(RETURN):
		return false
	await _stride(id)
	var okay:bool = room.outside and room.actor.position.distance_to(Town.Layout.base(Sites.step(id)))<1.5
	verify(okay and not room.shops.roots[id].has_meta(&"view_sheet"),"step outside and release the view · "+id)
	_check_fittings(id, false)
	await frames(DOOR_TICKS)
	return okay

# Hold the stick through the reveal. A wide view across the pavement
# should never send a player back into the jamb or along a shop wall.
func _stride(id:String) -> void:
	var orbit = room.orbit
	var zoom:float = orbit.desired_distance
	var mat := Sites.K.ground(Sites.step(id))
	var normal := Sites.facing(id)
	var face := Vector3(normal.x,0.,normal.y)
	await press(KEY_E)
	await frames(DOOR_TICKS)
	verify(room.portal.opening and room.portal.swing==1. and not room.outside,"unlatch inside · "+id)
	Input.action_press(&"move_up")
	for step in 110:
		await frames(1)
		if room.outside:
			break
	verify(room.outside and room.actor.position.distance_to(mat)<.06 and
			is_equal_approx(orbit.desired_distance,zoom) and
			is_equal_approx(orbit.yaw,deg_to_rad(Sites.STREET_YAW[id])),"guided view from the mat · "+id)
	await frames(26)
	var travel:Vector3 = room.actor.position-mat
	verify(travel.dot(face)>.9 and absf(travel.x)<.055,"held stride goes straight onto the pavement · "+id)
	if id in Sites.HALLS:
		orbit.yaw += .15
		room.read_axis()
		verify(room.exit_input.is_zero_approx(),"turn takes over · "+id)
	Input.action_release(&"move_up")
	await frames(4)
	verify(room.exit_input.is_zero_approx(),"release restores camera movement · "+id)

func _lunch(id:String,city:String) -> bool:
	var server:Waiter = room.dining.staff[id]
	var seat:Node3D
	var best := INF
	var clean := true
	for chair:Node3D in server.chairs:
		var score := chair.position.distance_squared_to(Doors.ENTRY)
		if score<best:
			seat = chair
			best = score
		for plate in server.set_piece.settings[chair].values():
			clean = clean and not plate.visible
	verify(clean and seat!=null,"empty places stay empty · "+city)
	if not seat:
		return false
	if not await _inside(seat.position+Vector3.BACK*ARM):
		return false
	await pad(JOY_BUTTON_A)
	await frames(SEAT_TICKS)
	if room.occupied!=seat:
		verify(false,"sit at the chosen seat in "+city)
		return false
	await ask(server)
	var normal_scale := get_window().content_scale_factor
	for factor:float in [1.5,1.25,.8,normal_scale]:
		get_window().content_scale_factor = factor
		await frames(5)
		_seat_views(server)
	_check_price(id,false)
	var dish:String = Meals.MENU[id][0]
	var quote:Vector2i = room.dining.quote(seat)
	var coins:int = room.story.coins
	await pad(JOY_BUTTON_X)
	verify(room.hud.panel.visible and Food.fare(city,false).title in room.hud.choices[0].text and room.story.coins==coins,
		"read the local menu before paying · "+city)
	if not room.hud.panel.visible:
		return false
	await _price_views(server)
	await pad(JOY_BUTTON_A)
	await wait_for_food(server,dish)
	_bite_views(server)
	verify(room.town.weather._lamps.size()==ordinary_lamps and room.town.weather._power.size()==ordinary_lamps,
		"street lighting retires with scenery while eating · "+id)
	lunch_seat = seat
	lunch_update = room.dining.for_viewer(PackedFloat32Array(),room)
	await _finish(server,dish)
	var response:String = room.dining.request(room,room.story,dish,quote)
	verify(room.story.coins==coins-BAR_FEE and room.dining.code(seat)==0 and "Order taken" not in response,"old quote cannot buy two lunches")
	await _second_menu(server)
	if id=="shift_kitchen":
		await _last_sitting(server,dish)
	await frames(42)
	await pad(JOY_BUTTON_A)
	await frames(SEAT_TICKS)
	verify(not room.occupied and room._free(room.actor.position),"stand at will · "+id)
	if id=="light_kitchen":
		await _stand_early(server)
	return room.occupied==null

# Measure the offer and replies separately, including the badge over
# the quoted price. Reorder from the same seat with the waiter back
# at the counter. A real cancel must leave the seated ticket alone.
const QUOTE_SHOTS := [
	[-55.,16.,4.1],[-36.87,19.7,3.13],[-24.,9.5,2.5],[90.,12.,3.13],
	[160.,28.,3.13],[-180.,9.,8.5],[0.,25.,5.4]
]

func _second_menu(server:Waiter) -> void:
	for i in TICK_LIMIT:
		if _waiting_at_bar(server):
			break
		await frames(1)
	var before:int = room.story.coins
	var seat:Node3D = room.occupied
	await pad(JOY_BUTTON_X)
	verify(room.hud.panel.visible and _waiting_at_bar(server) and not room.dining.waiter_near(),
		"request a second serving from the counter · "+server.site)
	if room.hud.panel.visible:
		await _price_views(server)
		await pad(JOY_BUTTON_B)
	verify(not room.hud.panel.visible and room.story.coins==before and room.occupied==seat and
		room.dining.code(seat)==0,"stay seated without a second charge · "+server.site)

func _price_views(server:Waiter) -> void:
	var orbit = room.orbit
	var original := Vector3(orbit.yaw,orbit.pitch,orbit.desired_distance)
	var layer = room.hud
	var heart = layer.hearth
	var model:Node3D = server.set_piece.staff
	var normal := get_window().content_scale_factor
	for scale_value:float in [1.5,1.25,.8,normal]:
		get_window().content_scale_factor = scale_value
		await frames(4)
		var view := get_viewport().get_visible_rect()
		for shot:Array in QUOTE_SHOTS:
			orbit.yaw = deg_to_rad(shot[0])
			orbit.pitch = deg_to_rad(shot[1])
			orbit.desired_distance = shot[2]
			orbit._frame(1.)
			heart.invalidate()
			heart.update(room,layer,0.)
			var bubble:Rect2 = heart.bubble.get_global_rect().grow_side(SIDE_TOP,heart.Card.ABOVE_NAME)
			var choices:Rect2 = layer.panel.get_global_rect()
			var guest:Rect2 = heart._face(orbit.lens,room.actor)
			var cook:Rect2 = heart._face(orbit.lens,model)
			verify(heart.bubble.visible and view.encloses(bubble) and view.encloses(choices) and
				not bubble.intersects(choices) and not bubble.intersects(guest) and not choices.intersects(guest) and
				(not cook.has_area() or (not bubble.has_point(cook.get_center()) and not choices.has_point(cook.get_center()))),
				"clear price and replies · %s ×%.2f %s"%[server.site,scale_value,shot])
	orbit.yaw = original.x
	orbit.pitch = original.y
	orbit.desired_distance = original.z
	orbit._frame(1.)
	heart.invalidate()
	heart.update(room,layer,0.)

func _waiting_at_bar(server:Waiter) -> bool:
	var cook := server.set_piece.staff
	return server.state==Waiter.Phase.HOME and is_zero_approx(server.speed) and is_zero_approx(cook._walk) and (
		is_zero_approx(angle_difference(cook.rotation.y,Sites.angle(server.site,"Bar"))))

func _stand_early(server:Waiter) -> void:
	await pad(JOY_BUTTON_A)
	await frames(SEAT_TICKS)
	await ask(server)
	await pad(JOY_BUTTON_A)
	await frames(SEAT_TICKS)
	var returning := server.state==Waiter.Phase.RETURN
	for i in TICK_LIMIT:
		if _waiting_at_bar(server):
			break
		await frames(1)
	verify(returning and _waiting_at_bar(server) and not room.occupied,
		"server finishes the walk and turns back to the room after a greeting")

# Both sides of each server, an elevated reverse shot and two extreme
# close-ups. Exercise the same greeting in the same simulation tick.
const SEAT_VIEWS := [
	[-36.87,19.7,3.13],[0.,25.,5.4],[-90.,14.,3.13],[-24.,9.5,2.5],
	[-60.,18.,3.13],[90.,12.,3.13],[180.,25.,9.3],[18.,27.,5.4],[0.,16.,3.13],
	[-24.,16.,2.4],[156.,16.,2.4]
]

func _seat_views(server:Waiter) -> void:
	var orbit = room.orbit
	var original := Vector3(orbit.yaw,orbit.pitch,orbit.desired_distance)
	var hud = room.hud
	var hearth = hud.hearth
	var lens:Camera3D = orbit.lens
	var view := get_viewport().get_visible_rect()
	var server_line:Vector3 = server.set_piece.staff.global_position-room.actor.global_position
	var look := rad_to_deg(atan2(server_line.x,server_line.z))
	var views := SEAT_VIEWS.duplicate()
	for pitch:float in [20.,23.,26.]:
		views.append([look,pitch,orbit.MIN_DISTANCE])
	for i in views.size():
		var shot:Array = views[i]
		orbit.yaw = deg_to_rad(shot[0])
		orbit.pitch = deg_to_rad(shot[1])
		orbit.desired_distance = shot[2]
		orbit._frame(1.)
		hearth._entry(room,hud,0.,view.size)
		var rect:Rect2 = hearth.greeting.get_global_rect()
		var staff:Rect2 = hearth._face(lens,server.set_piece.staff)
		var ghost:bool = orbit.faded.has(server.set_piece.staff)
		if i>=SEAT_VIEWS.size():
			verify(ghost,"see the hood past the server’s cap · %s %s"%[server.site,shot])
		verify(hearth.greeting.visible and view.encloses(rect) and
			rect.encloses(hearth.greeting.speech.get_global_rect()) and
			hearth.greeting.speech.text.begins_with(Meals.HOSTS[server.site]) and
			not rect.intersects(room.hints.bar.get_global_rect()) and
			not rect.intersects(hud.top.get_global_rect()) and
			not rect.intersects(hud.wallet.get_global_rect()) and
			not rect.intersects(hearth._face(lens,room.actor)) and
			not rect.has_point(staff.get_center()) and (ghost or not rect.intersects(staff)),
			"both faces clear of the welcome · %s ×%.2f %s"%[server.site,get_window().content_scale_factor,shot])
	orbit.yaw = original.x
	orbit.pitch = original.y
	orbit.desired_distance = original.z
	orbit._frame(1.)

# At a profile or three-quarter view the server may be directly behind
# the plate. Check the live progress indicator without advancing the bill.
func _bite_views(server:Waiter) -> void:
	var orbit = room.orbit
	var original := Vector3(orbit.yaw,orbit.pitch,orbit.desired_distance)
	var hud = room.hud
	var lens:Camera3D = orbit.lens
	var view := get_viewport().get_visible_rect()
	var extent:Vector2 = room.dining.BAR_EXTENT
	var views := SEAT_VIEWS + [[-36.87,19.,4.238],[36.87,19.,4.238],[-64.,16.,3.68],[64.,16.,3.68]]
	for shot:Array in views:
		orbit.yaw = deg_to_rad(shot[0])
		orbit.pitch = deg_to_rad(shot[1])
		orbit.desired_distance = shot[2]
		orbit._frame(1.)
		room.dining._present(room)
		var rect := Rect2(room.dining.bar.position-extent*.5,extent)
		var clear:bool = room.dining.bar.visible and view.encloses(rect)
		for item:Control in [room.hints.bar,hud.wallet,hud.top,hud.toast,hud.minimap,hud.hearth.greeting]:
			if item.is_visible_in_tree() and item.get_global_rect().intersects(rect):
				clear = false
		var staff:Rect2 = hud.hearth._face(lens,server.set_piece.staff)
		var ghost:bool = orbit.faded.has(server.set_piece.staff)
		verify(clear and not rect.intersects(hud.hearth._face(lens,room.actor)) and
			not rect.has_point(staff.get_center()) and (ghost or not rect.intersects(staff)),
			"both faces clear while eating · %s %s"%[server.site,shot])
	orbit.yaw = original.x
	orbit.pitch = original.y
	orbit.desired_distance = original.z
	orbit._frame(1.)
	room.dining._present(room)

# Keep the chair. One in-game minute remains, so the next trip to
# the stove must straddle the change from hot dishes to night parcels.
func _last_sitting(server:Waiter,dish:String) -> void:
	var seat:Node3D = room.occupied
	var coins:int = room.story.coins
	var clock = room.world_time
	clock.seconds = Meals.PACKED_FROM*Clock.HOUR_SECONDS-Clock.SPEED
	room.refresh_weather()
	await pad(JOY_BUTTON_X)
	await pad(JOY_BUTTON_A)
	verify(not Meals.packed(clock) and room.dining.code(seat)<0 and room.story.coins==coins,
		"reorder on the last minute of the day shift without paying early")
	await wait_for_food(server,dish)
	verify(Meals.packed(clock) and room.dining.code(seat)>0,"bring the last hot order after closing")
	_check_price(server.site,true)
	await _finish(server,dish)
	var quote:Vector2i = room.dining.quote(seat)
	var result:String = room.dining.request(room,room.story,dish,quote)
	verify("Order taken" not in result and room.occupied==seat and room.story.coins==coins-BAR_FEE and
		"Night parcels" in room.dining.hint(),"keep one final bill and decline a new hot order")

# The outer port chair needs the aisle between the telescope and
# the fire. Use movement input as well as the two-way capsule sweep.
const SIGHTING_SEAT := 5

func _sighting_glass(id:String) -> bool:
	var chair:Node3D = room.shops.chairs[id][SIGHTING_SEAT]
	var arm := chair.position-chair.basis.x*ARM
	var turn := Vector3(arm.x,0,SIDE_AISLE)
	if not await _inside(Vector3.BACK*SIDE_AISLE) or not await _inside(turn) or not await _inside(arm):
		return false
	await pad(JOY_BUTTON_A)
	await frames(SEAT_TICKS)
	if room.occupied!=chair:
		verify(false,"reach the telescope by the window")
		return false
	await pad(JOY_BUTTON_A)
	await frames(SEAT_TICKS)
	var clear:bool = not room.occupied and room._free(room.actor.position)
	verify(clear,"stand up beside the telescope")
	return clear and await _inside(turn) and await _inside(Vector3.BACK*SIDE_AISLE)

# Look at the HUD before opening a menu. A registrar and a notice board
# serve the same branch, sometimes on opposite sides of the room.
func _service_compass(id:String,place:Vector3,label:String) -> void:
	var goal := Sites.origin(id)+place
	var delta:Vector3 = (goal-room.actor.position).rotated(Vector3.UP,-room.orbit.yaw)
	var metres := "%d m"%ceili(delta.length())
	var direction := atan2(delta.x,-delta.z)
	verify(room.shops.guide(room)[2]==goal and room.hud.distance.visible and
		room.hud.distance.text==metres and is_equal_approx(room.hud.direction,direction),
		"compass at "+label+" in "+id+" · expected "+metres+", read "+room.hud.distance.text)

func _register(id:String,city:String) -> bool:
	var s = room.story
	var desk = room.hud.papers.desk
	var news:String = room.living.public_life.market_note(city)
	if not news.is_empty():
		var board_label:Label3D = room.shops.branches.art[id].bulletin
		verify(board_label and board_label.is_visible_in_tree() and board_label.text==news.to_upper(),
			"the public shipment reaches the local notice board · "+city)
	var fee:int = s.coins
	var member:bool = s.order.member
	var service := Sites.desk(id)+Sites.beside(id,"Registrar",Vector3.BACK*APPROACH)
	# The grain buyers check in at the entrance and the alpine desk
	# faces the loom. Take the central aisle up to each counter.
	var turn := Vector3.BACK*maxf(DESK_AISLE,service.z)
	if not await _inside(turn) or not await _inside(service):
		return false
	_service_compass(id,Sites.desk(id),"registrar")
	await pad(JOY_BUTTON_A)
	if not desk.active or desk.city!=city:
		verify(false,"local registrar in "+city)
		return false
	if not member:
		await pad(JOY_BUTTON_A)
		await pad(JOY_BUTTON_A)
	else:
		await pad(JOY_BUTTON_B)
	if room.hud.panel.visible and room.hud.papers.letter.active:
		verify(room.hud.papers.letter.suncrest and city=="Suncrest","return to the existing linked notice")
		await pad(JOY_BUTTON_B)
	verify(s.order.member and s.coins==fee-(0 if member else s.order.FEE),"same membership · "+city)
	var board := Sites.board(id)+Sites.beside(id,"Board",Vector3.BACK*APPROACH)
	var notice_turn := Vector3(board.x,0,DESK_AISLE)
	if board.z>DESK_AISLE:
		notice_turn = Vector3.BACK*board.z
	if not await _inside(turn) or not await _inside(Vector3.BACK*DESK_AISLE):
		return false
	if not await _inside(notice_turn) or not await _inside(board):
		return false
	_service_compass(id,Sites.board(id),"notice board")
	await press(KEY_E)
	verify(desk.active and desk.city==city,"local board · "+city)
	await press(KEY_ESCAPE)
	if room.hud.panel.visible and room.hud.papers.letter.active:
		await press(KEY_ESCAPE)
	var crosswise := not is_zero_approx(Sites.angle(id,"Table0"))
	var depth := Vector3.BACK if crosswise else Vector3.FORWARD
	var chart := Sites.chart(id)+Sites.beside(id,"Table0",depth*CHART_END)
	if crosswise and (not await _inside(Vector3.BACK*maxf(board.z,DESK_AISLE)) or not await _inside(Vector3.BACK*chart.z)):
		return false
	if not await _inside(chart):
		return false
	var old:String = room.atlas.routes.label
	await pad(JOY_BUTTON_A)
	verify(room.hud.panel.visible and room.town.chatting==Sites.CHART,"local directions · "+city)
	await pad(JOY_BUTTON_B)
	verify(room.atlas.routes.label==old,"declining preserves the trail")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	var meal:String = Sites.KITCHENS[Sites.HALLS.find(id)]
	var title:String = room.atlas.TABLE_PIN+Doors.NAMES[meal]
	verify(room.atlas.routes.label==title and room.atlas.routes.goal.is_equal_approx(Sites.step(meal)),
		"asking marks the dining door · "+city)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	var target:String = room.shops.branches.ROUTES[id][0]
	if target=="Starfall":
		target = "Sleeping Stag"
	# Town pins use the existing navigation grid. The Stag's front
	# landing is at -2.6 m and its nearest crossing is at -3 m.
	var landing:Vector2 = room.atlas.places[target]
	var nearest:Vector2 = room.atlas.routes.nearest(landing)
	print("CHART ",city," → ",target," at ",room.atlas.routes.goal," map ",landing)
	verify(room.atlas.routes.label==target and room.atlas.routes.goal.is_equal_approx(nearest)
			and nearest.distance_to(landing)<room.atlas.routes.ARRIVE,
		"choose a road from the chart · "+city+" → "+target)
	if crosswise:
		return await _inside(Vector3.BACK*chart.z)
	return await _inside(Vector3(chart.x,0,DESK_AISLE))

# Replay the actual guest packet reader between ticks after a visit.
# Nobody is in this kitchen, so it is safe to play the old lunch frame
# then restore the current state before letting the simulation run.
func _revisit(id:String) -> void:
	var server:Waiter = room.dining.staff[id]
	var staff := server.set_piece.staff
	var now:PackedFloat32Array = room.dining.for_viewer(PackedFloat32Array(),room)
	verify(now.size()==server.packet_size()+1,"one regional kitchen on admission · "+id)
	var here := staff.position
	var plate:Node3D = server.set_piece.settings[lunch_seat][Meals.MENU[id][0]]
	verify(_waiting_at_bar(server),"server at rest and facing into "+id)
	verify(server.visits.is_empty() and not plate.visible,"empty kitchen before returning · "+id)
	server.begin_view()
	var wrong := lunch_update.duplicate()
	wrong[0] = room.dining.ALL.find(Meals.TEA)
	room.dining.receive_kitchen(wrong)
	room.dining.receive_kitchen(lunch_update.slice(0,lunch_update.size()-1))
	verify(not staff.visible and not plate.visible,"ignore other rooms and incomplete service data · "+id)
	room.dining.receive_kitchen(lunch_update)
	verify(staff.visible and staff.position.distance_to(here)>1. and plate.visible,"first view includes a real plate · "+id)
	server.begin_view()
	verify(not staff.visible and not plate.visible and room.dining.quote(lunch_seat).y==0,
		"discard the previous view and ticket · "+id)
	room.dining.receive_kitchen(now)
	verify(staff.visible and staff.position.is_equal_approx(here) and not plate.visible,
		"resume at the current host position before the first interpolation · "+id)

func _closed_tables(id:String) -> void:
	var server:Waiter = room.dining.staff[id]
	var at := lunch_seat.position+Vector3.BACK*ARM
	if not await _inside(at):
		return
	await pad(JOY_BUTTON_A)
	await frames(SEAT_TICKS)
	verify(room.occupied==lunch_seat and server.state==Waiter.Phase.HOME and
		"Night parcels" in room.dining.hint(),"rest at a table while the server stays by the night hatch · "+id)
	await pad(JOY_BUTTON_A)
	await frames(SEAT_TICKS)
	await _inside(Vector3(0,0,at.z))

func _check_price(id:String,late:bool) -> void:
	var art = room.shops.branches.art[id]
	var stove = art.stove
	verify(stove.cooking.is_visible_in_tree()!=late and stove.cover.is_visible_in_tree()==late and
		(stove.heat==stove.DAMPED)==late,"bank the fire with the menu · "+id)
	for puff:Node3D in stove.steam:
		verify(puff.visible and puff.is_visible_in_tree()!=late and puff.position.y<stove.SILLS,
			"steam stays below the mantel and stops after hours · "+id)
	var label:Label3D = art.menu
	var dish := Food.fare(Sites.town(id),late)
	var text:String = dish.title.to_upper()
	var coins:String = Story.Money.amount(BAR_FEE).to_upper()
	var width := label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x*label.pixel_size
	verify(label.visible and text in label.text and coins in label.text and width<room.shops.branches.Decor.MENU.x,
		"fitted price board matches "+text+" · "+id)

func _hatch(id:String,city:String) -> void:
	_check_price(id,true)
	var s = room.story
	s.satiety = TARGET
	s.bag = _full_box()
	for seat:Node3D in room.shops.chairs[id]:
		seat.set_meta(&"reserved",true)
	var step := BEHIND
	if Sites.bar(id).x>0.:
		step.x = -step.x
	var counter := Sites.bar(id)+Sites.beside(id,"Bar",step)
	if not await _inside(Vector3.BACK*DESK_AISLE) or not await _inside(counter):
		return
	_service_compass(id,Sites.bar(id),"night hatch")
	var previous:int = s.coins
	await press(KEY_E)
	var title:String = Food.fare(city,true).title
	if not room.hud.panel.visible:
		verify(false,"open the indoor night hatch at "+city)
		return
	verify(room.hud.choices[1].disabled and title in room.hud.choices[0].text,"hot meal gives way to a parcel after hours at "+city)
	var action:String = room._food_offer.eat
	await pad(JOY_BUTTON_A)
	room._respond(action)
	verify(s.coins==previous-BAR_FEE and s.bag==_full_box() and s.satiety>TARGET,
		"one settlement at night with a full box and all chairs taken · "+city)
	for seat:Node3D in room.shops.chairs[id]:
		seat.remove_meta(&"reserved")
	var server := Sites.server(id)
	verify(not room._free(Sites.origin(id)+server),"cannot walk through the server · "+city)
	# Go round the person on duty before crossing to the centre aisle.
	await _inside(Vector3(counter.x,0,DESK_AISLE))
