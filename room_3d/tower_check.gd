extends "res://room_3d/town_check.gd"
## The scheduled mail coach still only runs on Northern Road. Measure
## its built mesh here to test clearance elsewhere without adding a route.
const Plan := preload("res://room_3d/watch_plan.gd")
const Watch := preload("res://room_3d/road_watch.gd")
const Mount := preload("res://room_3d/riding.gd")
const Roadside := preload("res://room_3d/suncrest_roadside.gd")
const Wild := Watch.Wild
const K := Plan.K
const SECTION := 14.
const SAMPLE := .54
const PASSING := 1.68
const RIM := 2.88
const SAMPLES := 24
const POPULATE := 240
const ARRIVE := 26
const MARGIN := .06
const THREE := ["Eastgate","Pier Orchard","West Light"]
const MIN_GAP := 92.
const MAX_FOOTING_SLOPE := .76
const BLOCK := Vector3(3,8,.48)
const TARGET := 13.
const CAMP := Watch.Sites.CAMP
var watch:Watch
var coach := BoxShape3D.new()
var horse := CapsuleShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	room.save_path = temp_path
	add_child(room)
	await frames(8)
	room.set_view_distance(0,false)
	room._travel(true,false)
	await frames(5)
	watch = room.town.watch
	_measure()
	_watch_view()
	_old_positions()
	var pier := []
	for post:Plan.Post in watch.posts.values():
		if post.route==Plan.PIER:
			pier.append(post.title)
		_survey(post)
	_network()
	verify(pier==THREE,"exactly three staffed posts on the way east")
	print("HABITAT OVERLAPS ",watch._range.keys())
	verify(watch._range.is_empty(),"wildlife has no path to these posts")
	for post:Plan.Post in watch.posts.values():
		await _visit(post)
	_repeat_post()
	await _interrupt_watch()
	await _signal_check()
	print("ROAD WATCH failures: ",errors)
	get_tree().quit(int(errors>0))

# Actual waypoints on the ride from the inn, one on each approach.
const PIER_LOOK := {
	"Eastgate":Vector2(124.17,-5.29),
	"Pier Orchard":Vector2(446.1,38.54),
	"West Light":Vector2(784.07,-13.74)
}
const VIEW_TURN := 36.
const FACE := Vector3.UP*1.34
const RED_PEAK_BEND := Vector2(-842.07,-1294.51)
const HEAD_MARGIN := .025

func _watch_view() -> void:
	var orbit = room.orbit
	var at:Vector3 = room.actor.position
	var saved := Vector3(orbit.yaw,orbit.pitch,orbit.desired_distance)
	var assist:bool = orbit.assist_outdoors
	var quiet:bool = Settings.reduced_motion
	var tilt := deg_to_rad(room.STREET_PITCH)
	var zoom:float = orbit.lodge_camera.DISTANCE
	for post:Plan.Post in watch.posts.values():
		var both := true
		var back := Vector3(post.along.x,0,post.along.y)
		for side:float in [-1.,1.]:
			var p := Town.Layout.base(post.mark+post.along*VIEW_TURN*side)
			both = both and watch.approach_pitch(p,back*side,tilt,zoom)<tilt
			both = both and watch.approach_pitch(p,-back*side,tilt,zoom)==tilt
			for reach:float in [orbit.MIN_DISTANCE,orbit.MAX_DISTANCE]:
				both = both and watch.approach_pitch(p,back*side,tilt,reach)==tilt
			# Synthetic heights exercise both limits of the uphill lift.
			var below := p-Vector3.UP*12.
			var above := p+Vector3.UP*12.
			both = both and watch.approach_pitch(below,back*side,tilt,zoom)<watch.approach_pitch(above,back*side,tilt,zoom)
			var last := 0.
			for degrees in range(int(orbit.MIN_PITCH),int(orbit.MAX_PITCH)+1):
				var angle:float = watch.approach_pitch(below,back*side,deg_to_rad(degrees),zoom)
				both = both and angle-last>deg_to_rad(.125) and angle>=deg_to_rad(orbit.MIN_PITCH)
				last = angle
		verify(both,"both approaches preserve tilt control, looking away and zoom extremes · "+post.title)
		if post.route!=Plan.PIER:
			continue
		var here:Vector2 = PIER_LOOK[post.title]
		var facing := here-post.mark
		room.actor.position = Town.Layout.base(here)
		orbit.yaw = atan2(facing.x,facing.y)
		orbit.pitch = tilt
		orbit.desired_distance = zoom
		for riding:float in [0.,1.]:
			room.ride.blend = riding
			Settings.reduced_motion = false
			orbit.assist_outdoors = false
			orbit._frame(1.)
			var manual:Vector3 = orbit.lens.rotation
			Settings.reduced_motion = true
			orbit.assist_outdoors = true
			orbit._frame(1.)
			verify(orbit.lens.rotation.is_equal_approx(manual),"no extra lift in reduced motion · "+post.title)
			Settings.reduced_motion = false
			orbit._frame(1.)
			var see:bool = orbit.lens.is_position_in_frustum(post.guard+FACE)
			see = see and orbit.lens.is_position_in_frustum(post.rise*Plan.LOOKOUT+FACE)
			verify(see and orbit.lens.rotation.x>manual.x and orbit.pitch==tilt and
				orbit.desired_distance==zoom and orbit.distance==zoom,
				"both watch levels in the usual view · "+post.title+(" mounted" if riding else " on foot"))
	# Ride north before the bend. The old framing could pass a
	# centre-point check while still cutting off the helmet.
	room.actor.position = Town.Layout.base(RED_PEAK_BEND)
	room.ride.blend = 1.
	orbit.assist_outdoors = true
	Settings.reduced_motion = false
	orbit.pitch = tilt
	orbit.desired_distance = zoom
	orbit.yaw = 0.
	orbit._frame(1.)
	var peak := watch.posts[Plan.PREFIX+"Red Peak"]
	var lookout := peak.rise*Plan.LOOKOUT+FACE
	var y:float = orbit.lens.unproject_position(lookout).y/get_viewport().get_visible_rect().size.y
	print("UPHILL head margin ",y)
	verify(y>HEAD_MARGIN and orbit.lens.is_position_in_frustum(lookout),"room above the archer on Copper Ascent")
	room.ride.blend = 0.
	room.actor.position = at
	Settings.reduced_motion = quiet
	orbit.assist_outdoors = assist
	orbit.yaw = saved.x
	orbit.pitch = saved.y
	orbit.desired_distance = saved.z
	orbit._frame(1.)

# Across the mounted turn at Pier Orchard the view passes through
# one tree and both halves of the lantern. Both fruit trees must be
# present when facing them from their respective picking points.
const TURN_EYE := Vector3(481.27,4.57,24.252)
const TURN_FEET := Vector3(485.095,1.25,33.719)
const PICK_STOP := 5
func _fruit_view(post:Plan.Post) -> void:
	const Stops := preload("res://room_3d/wayside.gd")
	var road:Roadside = room.town.valley.roadside
	var near := []
	for piece:Node3D in road.signs:
		if piece is MultiMeshInstance3D and road.signs[piece].get_center().distance_to(TURN_EYE)<10.:
			near.append(piece)
	road.frame(TURN_EYE,TURN_FEET,Mount.CAMERA_LIFT)
	verify(near.size()==4 and near.filter(func(p):return p.visible).size()==1,
			"see the rider through tree, lamp and fruit sign")
	road.frame(TURN_FEET+Vector3.LEFT*10.,TURN_FEET,Mount.CAMERA_LIFT)
	verify(near.all(func(p):return p.is_visible_in_tree()),"return all four after the turn")
	var checked := 0
	for tree in room.town.gardens.roadside_harvest:
		var base:Vector3 = tree.position
		if Vector2(base.x,base.z).distance_to(Stops.seat(PICK_STOP))>Stops.TREE_GAP+.1:
			continue
		var feet:Vector3 = tree.stand
		for piece:Node3D in near:
			if not road.signs[piece].has_point(base+Vector3.UP*.03):
				continue
			var back := base.direction_to(feet)
			road.frame(feet+back*7.+Vector3.UP*4.,feet,0.)
			verify(piece.visible and room._free(feet),"pick with a visible tree")
			checked += 1
	verify(checked==2,"both planting spots")
	var duty = watch.active[post.key]
	# Look through the deck from the opposite verge, then turn
	# back. Keep both guards on duty even with one out of view.
	var inside := post.rise*(Vector3.UP*(Plan.PLATFORM+1.))
	var verge := Town.Layout.base(Stops.waypoint(PICK_STOP))
	road.frame(inside,verge,0.)
	verify(not duty.bow.visible and duty.keeper.is_visible_in_tree(),"gallery and archer cut away together")
	road.frame(verge+Vector3.UP*3.,verge,0.)
	verify(duty.bow.is_visible_in_tree() and watch.active[post.key]==duty,"same archer visible on return")
	road.frame(room.orbit.lens.global_position,room.actor.global_position,room.ride.blend*Mount.CAMERA_LIFT)

# Read from both sides. The post previously cut out the middle
# letters of all four boards when approached from behind.
func _crossroads() -> void:
	var sides := {}
	var backs := {}
	for sign:Node3D in room.town.valley.roadside.signs:
		if sign.name!="Three Ways":
			continue
		for tag:Label3D in sign.find_children("*","Label3D",true,false):
			var heading := tag.text
			var normal := tag.global_basis.z
			var depth := (tag.global_position-sign.global_position).dot(normal)
			verify(depth>.21,"lettering clears board and mast · "+heading)
			if sides.has(heading):
				backs[heading] = true
				verify(normal.dot(sides[heading])<-.999,"opposite face · "+heading)
			else:
				sides[heading] = normal
	verify(sides.size()==4 and backs.size()==4 and sides.has_all(["Suncrest","Starfall","Cinderstep","Crownmere"]),"sign at the four-way junction")

# Four travellers can have separate, valid street coordinates inside
# one future foundation. On reload the host resolves slots separately,
# even if no local viewer has loaded this part of the map yet.
const Branch := preload("res://room_3d/branch_sites.gd")
const OLD_FOOTPRINT := [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]
const OLD_OFFSET := .69

func _old_positions() -> void:
	for post:Plan.Post in watch.posts.values():
		_restore_group(post.title,post.feet,post.approach(),post.turn)
	for id:String in Branch.IDS:
		var normal := Branch.facing(id)
		var inset:float = Branch.SITES[id].depth*.5
		_restore_group(id,Branch.door(id)-normal*inset,Branch.step(id),normal)

func _restore_group(title:String,plot:Vector2,mat:Vector2,outward:Vector2) -> void:
	var places := PackedVector3Array()
	var landing := Town.Layout.base(mat)
	var clear := true
	var apart := true
	for slot in room.Party.Menu.CAPACITY:
		var old := Town.Layout.base(plot+OLD_FOOTPRINT[slot]*OLD_OFFSET)
		if room._free(old) or not room.restore_street(old,slot):
			clear = false
			continue
		var point:Vector3 = room.actor.position
		var offset := Vector2(point.x,point.z)-mat
		if not room._free(point) or offset.dot(outward)<-EPS or not room._clear_step(point,landing):
			clear = false
		for other:Vector3 in places:
			if point.distance_to(other)<2.*room.FOOT_RADIUS:
				apart = false
		places.append(point)
	if not clear or not apart:
		print("LANDINGS ",title," expected near ",landing," / ",outward," actual ",places)
	verify(clear,"walk from every restored slot to the entrance at "+title)
	verify(apart and places.size()==room.Party.Menu.CAPACITY,"four separate street landings at "+title)

func _network() -> void:
	var names := {}
	var lanes := {}
	var posts := watch.posts.values()
	var separated := INF
	for i in posts.size():
		var post:Plan.Post = posts[i]
		names[post.sentry] = post.key
		lanes[post.route] = lanes.get(post.route,0)+1
		for j in i:
			separated = minf(separated,post.feet.distance_to(posts[j].feet))
	verify(names.size()==posts.size(),"one named sentry at each post")
	verify(separated>MIN_GAP,"separate posts and shared approaches · %.1f m apart or more"%separated)
	for i in range(Plan.NORTH,K.HIGHWAYS.size()):
		var road:String = K.MILE_NAMES[i] if i>=0 else "Northern Road"
		verify(lanes.get(i,0) in [1,2,3],"%s · %d staffed posts"%[road,lanes.get(i,0)])
	for day in Watch.Hours.REPAIR_HOURS.size():
		var times:Array = Watch.Hours.REPAIR_HOURS[day]
		var opened:float = day*Watch.Hours.D+times[2]*Watch.Hours.H
		var warning := true
		for post:Plan.Post in posts:
			var message:String = watch.advice(post,opened-1.)
			if post.route==times[0]:
				warning = warning and Watch.Hours.stamp(opened) in message and "ride through" in message
			else:
				warning = warning and message==post.message
			warning = warning and watch.advice(post,opened)==post.message
		verify(warning,"human directions follow the freight clock · "+str(K.MILE_NAMES[times[0]]))

func _measure() -> void:
	var cart = room.living.stand.cart
	var bounds := AABB()
	for mesh:MeshInstance3D in cart.find_children("*","MeshInstance3D",true,false):
		var frame:Transform3D = cart.global_transform.affine_inverse()*mesh.global_transform
		bounds = bounds.merge(frame*mesh.get_aabb())
	coach.size = bounds.size+Vector3.ONE*MARGIN
	horse.radius = Mount.RADIUS
	horse.height = Mount.HEIGHT
	print("ACTUAL COACH ",bounds," mounted capsule ",horse.radius," x ",horse.height)
	verify(coach.size.x>1.42 and coach.size.y>2.45 and coach.size.z>4.,"measure the coach, horse, wheels and canopy")
	_query.collision_mask = Town.STREET
	_query.exclude = [room.actor.get_rid()]

func _clear(at:Vector2,direction:Vector2,body:Shape3D,height:float) -> bool:
	var p := Town.Layout.base(at)
	p.y += height*.5
	_query.transform = Transform3D(Basis(Vector3.UP,atan2(direction.x,direction.y)),p)
	_query.shape = body
	var hits:Array = room.get_world_3d().direct_space_state.intersect_shape(_query,1)
	if hits:
		print("CONTACT ",at," with ",hits[0].collider.get_path()," at ",hits[0].collider.global_position)
		return false
	return true

func _survey(post:Plan.Post) -> void:
	print("POST ",post.route," | ",post.title," | ",post.distance," | ",post.feet," | ",post.guard," | ",post.sentry)
	var low := post.rise.origin.y
	var high := low
	var sound := true
	for x:float in [-Plan.FOOT.x*.5,0.,Plan.FOOT.x*.5]:
		for z:float in [-Plan.FOOT.z*.5,0.,Plan.FOOT.z*.5,Plan.GUARD.z]:
			var foot := post.point(Vector3(x,0,z))
			sound = sound and Town.Layout.can_stand(Vector2(foot.x,foot.z),room.FOOT_RADIUS)
			low = minf(low,foot.y)
			high = maxf(high,foot.y)
	verify(sound and high-low<MAX_FOOTING_SLOPE,"firm ground across foundation and shelter · "+post.title)
	var clear := true
	var coach_fits := true
	for i in range(-SAMPLES,SAMPLES+1):
		var mark := post.mark+post.along*(i*SAMPLE)
		for side:float in [-1.,1.]:
			if clear:
				clear = _clear(mark+post.turn*side*RIM,post.along*side,horse,horse.height)
			if coach_fits:
				coach_fits = _clear(mark+post.turn*side*PASSING,post.along*side,coach,coach.size.y)
	verify(clear and coach_fits,"both passing lanes before streaming at "+post.title)
	var on_foot := true
	for i in SAMPLES+1:
		var p := post.mark.lerp(post.approach(),i/float(SAMPLES))
		if not Town.Layout.can_stand(p,room.FOOT_RADIUS) or not _clear(p,post.turn,room.body_shape,room.BODY_HEIGHT):
			on_foot = false
			break
	verify(on_foot and room.town.nearest_at(Town.Layout.base(post.approach()))==post.key,"sentry reachable on foot at "+post.title)
	verify(room.town.nearest_at(Town.Layout.base(post.mark))!=post.key,"no checkpoint on the lane")

func _visit(post:Plan.Post) -> void:
	verify(room.restore_street(post.rise.origin) and room.actor.position.distance_to(Town.Layout.base(post.approach()))<EPS,
		"old checkpoint returns by this shelter · "+post.title)
	var start := post.mark+post.along*SECTION
	room.actor.position = Town.Layout.base(start)
	room.actor.reset_physics_interpolation()
	await frames(ARRIVE)
	for tick in POPULATE:
		if room.town.stream.settled():
			break
		await frames(1)
	await frames(ARRIVE)
	var duty = watch.active.get(post.key)
	verify(duty and duty.keeper.is_visible_in_tree() and duty.bow.is_visible_in_tree() and duty.bow.archer,
		"two on duty at short distance · "+post.title)
	verify(duty and duty.keeper.global_position.distance_to(post.guard)<EPS and duty.bow.global_position.distance_to(post.rise*Plan.LOOKOUT)<EPS,
		"ground and gallery aligned · "+post.title)
	if post.title=="Three Ways":
		_crossroads()
	if post.title=="Pier Orchard":
		_fruit_view(post)
	var previous:float = duty.bow.rotation.y if duty else 0.
	await frames(16)
	verify(duty and absf(duty.bow.rotation.y-previous)>.0001,"bounded lookout · "+post.title)
	room.actor.position = Town.Layout.base(post.approach())
	room.actor.reset_physics_interpolation()
	await frames(4)
	var pin:String = room.atlas.routes.label
	var coins:int = room.story.coins
	room._talk(post.key)
	verify(room.hud.panel.visible and room.hud.nameplate.text==post.sentry,"greet "+post.sentry)
	var lens:Camera3D = room.orbit.lens
	var faces := [room.actor.position+Vector3.UP*room.town.sight.PAIR_FACE,post.guard+Vector3.UP*room.town.sight.PAIR_FACE]
	verify(room.town.sight._pair_clear(room.get_world_3d().direct_space_state,faces,lens.global_position,true) and
		lens.is_position_in_frustum(faces[0]) and lens.is_position_in_frustum(faces[1]),"see both faces outside the shelter · "+post.title)
	await frames(6)
	var speech:Rect2 = room.hud.hearth.bubble.get_global_rect()
	var clear_faces:bool = room.hud.hearth.bubble.is_visible_in_tree()
	for person:Node3D in [room.actor,duty.keeper if duty else null]:
		var face:Rect2 = room.hud.hearth._face(lens,person)
		clear_faces = clear_faces and face.has_area() and not speech.intersects(face) and not room.hud.panel.get_global_rect().intersects(face)
	verify(clear_faces,"directions leave the watch and visitor in view · "+post.title)
	room._respond("",true)
	verify(room.story.coins==coins and room.atlas.routes.label==pin,"directions are optional")
	verify(watch.active.size()<=2,"retire distant duty cells")
	verify(watch.tower.patterns.size()<=Watch.Craft.RECENT_STYLES,"bounded tower patterns · "+post.title)

# Build and retire the masonry separately from its sentries. The second
# post uses the same harbour design with different lettering and halos.
func _repeat_post() -> void:
	var craft := watch.tower
	var panes:Array = room.town.weather._halos
	var count := panes.size()
	var used := {}
	for title in ["West Light","Beacon Shore"]:
		var post := watch.posts[Plan.PREFIX+title]
		var valid := true
		for part:Callable in [craft.base,craft.gallery,craft.shelter]:
			var root := Node3D.new()
			room.town.add_child(root)
			part.call(root,post)
			var piece := root.get_child(0) as MeshInstance3D
			var key := part.get_method()
			if not piece or not piece.mesh or piece.mesh.get_surface_count()==0:
				valid = false
			elif not used.has(key):
				used[key] = piece.mesh
			else:
				valid = valid and piece.mesh==used[key]
			if part==craft.shelter:
				var signs := root.find_children("*","Label3D",true,false)
				valid = valid and signs.size()==1 and signs[0].text==title.to_upper()
				valid = valid and panes.size()==count+2
			elif part==craft.gallery:
				valid = valid and panes.size()==count+1
			root.free()
			valid = valid and panes.size()==count
		verify(valid,"reuse the harbour shape with local lettering and retire its lights · "+title)

# Leave halfway through a cold first visit. A return must build all
# pieces, even if the stream replans between the layers of a tower.
func _interrupt_watch() -> void:
	const Stream := preload("res://room_3d/scenery_stream.gd")
	const LEAVE := 420.
	const STEP := 1./60.
	var post := watch.posts[Plan.PREFIX+"Pier Orchard"]
	var at := post.rise.origin
	var group := Node3D.new()
	room.town.add_child(group)
	var craft := Watch.Craft.new()
	craft.use(room.town)
	for name in ["base","gallery","shelter"]:
		var label:String = name.capitalize()
		var stream := Stream.new()
		stream.profile_jobs = true
		var finish := Callable(craft,name)
		var lay := Callable(craft,"lay_"+name)
		stream.detail(post.feet,label,finish.bind(post),lay.bind(post))
		# Preload the cell. Two load slots are insufficient to build
		# every layer and then combine them in the first tick.
		for i in 2:
			stream.tick(group,at,STEP)
			if stream.built_detail:
				break
		var cell := stream._cell(post.feet)
		var job:Stream.Detail = stream.catalog[cell].details[0]
		var partial := job.part
		verify(partial and not partial.get_child(0).is_visible_in_tree() and
				not stream.settled() and stream.loaded_details==0,"hide work in progress · "+label)
		stream.tick(group,at+Vector3.RIGHT*LEAVE,STEP)
		await frames(2)
		verify(not is_instance_valid(partial) and not job.part and job.step==0 and
				stream.active.is_empty() and stream.loaded_details==0,"release an unfinished "+label)
		var mesh:Mesh
		for lap in 2:
			var before := stream.profiled_jobs
			for tick in ARRIVE:
				stream.tick(group,at+Vector3.RIGHT*Stream.RESCAN_METRES*(tick%2),STEP)
				if stream.settled():
					break
			var root:Node3D = stream.active[cell].get_child(0)
			var piece := root.get_child(0) as MeshInstance3D
			verify(stream.settled() and job.loaded and not job.part and stream.loaded_details==1 and
					piece and piece.mesh and piece.is_visible_in_tree() and not root.has_node(Watch.Craft.PATTERN),
					"one finished "+label+" after replan")
			if lap==0:
				mesh = piece.mesh
			var operations := stream.profiled_jobs-before
			verify(mesh==piece.mesh and (operations>=3 if lap==0 else operations==1),
					"assemble once, reuse in one step · "+label)
			stream.tick(group,at+Vector3.RIGHT*LEAVE,STEP)
			await frames(2)
			verify(stream.loaded_details==0 and group.get_child_count()==0 and not job.loaded,
					"retire complete "+label)
	group.free()

# Place one isolated test observer at an occupied camp, without moving
# the camps, revising routes, adding a monster or unlocking a request.
func _signal_check() -> void:
	var wild = room.training.field.wildlife
	var group = wild.groups[CAMP]
	var unit:Wild = group.members[0]
	var post := Plan.Post.new()
	var target:Vector2 = unit.point
	var players := {0:target+Vector2.DOWN*2.}
	post.init(Plan.PIER,"Fixture","Kit",Plan.Style.CAPITAL,"")
	post.place([target+Vector2(-TARGET,-TARGET),target+Vector2(TARGET,-TARGET)],1,TARGET,1.,0.)
	# Look down local +Z. The fixture has no physical body or actor.
	post.rise.basis = Basis.IDENTITY
	post.guard = post.rise*Plan.GUARD
	var now:float = wild.now
	var coins:int = room.story.coins
	var health := unit.hp
	var toll:int = group.toll
	var drop := unit.drop
	verify(health>0 and not group.awake,"isolated inhabited camp")
	watch._range[CAMP] = [post]
	watch.check(wild,group,now,players)
	verify(watch.alerts.is_empty(),"never mark resting creatures")
	unit.notice(0,target+Vector2.DOWN*2.)
	watch.check(wild,group,now,players)
	verify(watch.alerts.is_empty(),"a warning alone cannot draw a shot")
	unit.change(Wild.Mode.PURSUE)
	var obstacle:StaticBody3D = room.town._block(room.town,BLOCK)
	obstacle.position = post.rise.origin.lerp(wild.centre(unit.id),.5)
	await frames(2)
	watch.check(wild,group,now,players)
	verify(watch.alerts.is_empty(),"no line through a wall")
	obstacle.queue_free()
	await frames(2)
	watch.check(wild,group,now,players)
	verify(watch.alerts.has(post.key) and unit.hp==health,"alert on visible pursuit without immediate damage")
	now += Watch.DRAW
	watch.check(wild,group,now,{})
	verify(watch.alerts.is_empty() and unit.mode==Wild.Mode.PURSUE,"a departed target cancels the shot before group motion")
	watch.check(wild,group,now,players)
	watch.stand_down(group.site)
	verify(watch.alerts.is_empty(),"last observer leaving clears any aim")
	watch.check(wild,group,now,players)
	unit.return_home(now)
	now += Watch.DRAW
	watch.check(wild,group,now,players)
	verify(watch.alerts.is_empty() and unit.shelter<now,"cancel if a chase stops before release")
	unit.notice(0,target+Vector2.DOWN*2.)
	unit.change(Wild.Mode.WINDUP)
	watch.check(wild,group,now,players)
	now += Watch.DRAW+EPS
	watch.check(wild,group,now,players)
	verify(unit.mode==Wild.Mode.RETURN and unit.target==Wild.NO_SLOT and unit.shelter>now,"a warning shot breaks the chase")
	verify(unit.hp==health and unit.drop==drop and group.toll==toll and room.story.coins==coins,"no damage, drop, hunt or dungeon counter")
	watch.check(wild,group,now,players)
	verify(watch.alerts.is_empty(),"a single response")
	watch._range.erase(CAMP)
