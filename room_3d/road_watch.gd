extends RefCounted
## Permanent, host-checkable sentries. The watch has no toll, inventory or
## contract. Scenery and idle poses are local and can be retired at any time.
const Hours := preload("res://room_3d/life_plan.gd")
const Plan := preload("res://room_3d/watch_plan.gd")
const Craft := preload("res://room_3d/watch_tower.gd")
const Local := preload("res://room_3d/watch_duty.gd")
const Wild := preload("res://room_3d/wild_roamer.gd")
const Sites := Wild.Sites
const Mode := Wild.Mode
const TURN_BACK := 3.4
const DRAW := .51
const RELOAD := 5.5
const SENTRY_BODY := Vector3(.89,1.21,.89)
const RAY_EYE := Vector3(0,1.37,.69)
const NEAR := 18.
const FRONT_WALK := Vector2(3.24,4.17)
const EAST_VISTA := Rect2(138,-21.2,12.,1.58)
# At the usual tilt a rider can see the guard at the door but the
# platform is above the sky line. Keep the approach independent of
# view distance. Changing scenery cells must never change the angle.
const OUTLOOK := 8.75
const CLIMB := 1.875
const RISE := 1.8
const RANGE_METRES := Vector4(5.,27.,45.,96.)
const AIM := Vector2(.42,.9)
const ROAD_BAND := Vector2(10.,28.)
const ORBIT_METRES := Vector4(3.,5.4,14.,18.)
const ORBIT_DEGREES := Vector4(9.,27.5,30.,51.)
const KEEP_CLEAR := 5.97
const PATH_CLEAR := 3.22
const ALERT := "Keep clear of the marked earth. Take the stone road back to the lights."
var tower := Craft.new()
var posts:Dictionary[String,Plan.Post] = {}
var active := {}
var alerts := {}
var town
var _cells := {}
var _approaches := {}
var _range := {}
var _ready_at := {}

func build(place) -> void:
	town = place
	tower.use(town)
	# See the existing Tideglass sign and the lookout along this fence.
	town.reserve_plot(EAST_VISTA)
	for post in Plan.survey():
		_place(post)

func _place(post:Plan.Post) -> void:
	posts[post.key] = post
	var district := _district(post.mark)
	for x in range(-1,2):
		for z in range(-1,2):
			var view := district+Vector2i(x,z)
			if not _approaches.has(view):
				_approaches[view] = []
			_approaches[view].append(post)
	var recovery := Transform2D(post.turn.orthogonal(),post.turn,post.approach())
	var foundation:StaticBody3D = town._block(town,Plan.FOOT)
	foundation.transform = post.rise
	foundation.set_meta(&"resume_at",recovery)
	town.reserve_plot(Rect2(post.feet-Vector2.ONE*Plan.SPAN,Vector2.ONE*Plan.SPAN*2.))
	# The shade and rails have real clearance. A rider can circle a post,
	# and the camera meets the roof before it can get under the eaves.
	var shade:StaticBody3D = town._block(town,Plan.SHADE)
	shade.transform = post.rise.translated_local(Plan.PORCH)
	for side:float in [-1.,1.]:
		var beam:StaticBody3D = town._block(town,Plan.POST)
		beam.set_meta(&"resume_at",recovery)
		beam.transform = post.rise.translated_local(Vector3(side*2.39,0,3.96))
	var sentry:StaticBody3D = town._block(town,SENTRY_BODY,true)
	sentry.position = post.guard
	sentry.set_meta(&"resume_at",recovery)
	Plan.K.pave(post.feet+post.turn*Plan.GUARD.z,post.turn,FRONT_WALK)
	var cell := _cell(post.guard)
	for x in range(-1,2):
		for z in range(-1,2):
			var key := cell+Vector2i(x,z)
			assert(not _cells.has(key))
			_cells[key] = post
	for site in Sites.COUNT:
		# Most posts have no overlap. Then there is no nearby search or
		# ray test at all, even if an entire habitat wakes up.
		if Sites.RANGE[site].grow(Plan.WATCH_RANGE).has_point(post.feet):
			if not _range.has(site):
				_range[site] = []
			_range[site].append(post)
	town.stream.detail(post.feet,post.title+" keep",tower.base.bind(post),tower.lay_base.bind(post))
	town.stream.detail(post.feet,post.title+" gallery",tower.gallery.bind(post),tower.lay_gallery.bind(post))
	town.stream.detail(post.feet,post.title+" guardroom",tower.shelter.bind(post),tower.lay_shelter.bind(post))
	town.stream.detail(post.feet,post.title+" watch",_staff.bind(post))

func valley_paths(ground,mask:Image) -> void:
	for post:Plan.Post in posts.values():
		if post.route==Plan.NORTH:
			ground._paint(mask,post.mark,Vector2(post.guard.x,post.guard.z),FRONT_WALK.x,Plan.K.Road.LAND.position)

func _district(point:Vector2) -> Vector2i:
	return Vector2i((point/RANGE_METRES.w).floor())

func _band(edges:Vector4,value:float) -> float:
	return smoothstep(edges.x,edges.y,value)*(1.-smoothstep(edges.z,edges.w,value))

func approach_pitch(target:Vector3,back:Vector3,pitch:float,distance:float) -> float:
	var point := Vector2(target.x,target.z)
	var area := _district(point)
	if not _approaches.has(area):
		return pitch
	var lift := 0.
	for post:Plan.Post in _approaches[area]:
		var offset := post.mark-point
		var gap := offset.length()
		if gap>=RANGE_METRES.w or gap<=RANGE_METRES.x:
			continue
		var along := -offset.dot(Vector2(back.x,back.z))/gap
		if along<=AIM.x:
			continue
		var on_road := 1.-smoothstep(ROAD_BAND.x,ROAD_BAND.y,absf(offset.dot(post.turn)))
		var view := on_road*smoothstep(AIM.x,AIM.y,along)
		# Red Peak stands above the approaching rider. Give the helmet
		# a little more sky on an ascent. Use the surveyed height even
		# when the tower has streamed out.
		var rise := smoothstep(0.,RISE,post.rise.origin.y-target.y)
		var degrees := OUTLOOK+CLIMB*rise
		lift = maxf(lift,degrees*view*_band(RANGE_METRES,gap))
	if lift>0.:
		lift *= _band(ORBIT_METRES,distance)*_band(ORBIT_DEGREES,rad_to_deg(pitch))
	return pitch-deg_to_rad(lift)

func _cell(p:Vector3) -> Vector2i:
	return Vector2i(floori(p.x/NEAR),floori(p.z/NEAR))

func near(p:Vector3) -> String:
	var post:Plan.Post = _cells.get(_cell(p))
	if post and post.guard.distance_squared_to(p)<town.TALK_RADIUS*town.TALK_RADIUS:
		return post.key
	return ""

func reserve_tree(p:Vector3) -> bool:
	var post:Plan.Post = _cells.get(_cell(p))
	if not post:
		return false
	var q := Vector2(p.x,p.z)
	if q.distance_squared_to(post.feet)<KEEP_CLEAR*KEEP_CLEAR:
		return true
	var guard := Vector2(post.guard.x,post.guard.z)
	for side:float in [-1.,1.]:
		var lane := post.mark+post.along*NEAR*side
		if Geometry2D.get_closest_point_to_segment(q,guard,lane).distance_squared_to(q)<PATH_CLEAR*PATH_CLEAR:
			return true
	return false

func _staff(root:Node3D,post:Plan.Post) -> void:
	var duty := Local.new()
	root.transform = post.rise
	root.add_child(duty)
	duty.start(town,post)
	tower.upper_view(duty.bow,post)
	town.animate_near(duty,post.feet)
	active[post.key] = duty
	duty.tree_exiting.connect(_retire.bind(post.key,duty),CONNECT_ONE_SHOT)

func _retire(key:String,duty:Node3D) -> void:
	if active.get(key)==duty:
		active.erase(key)

# The work parties regulate freight only. A guard never holds up a
# player. Use the same timetable as the public notice at either end.
func advice(post:Plan.Post,seconds:float) -> String:
	var works := Hours.works(seconds)
	if post.route>=0 and post.route==works[0]:
		return "Freight resumes at %s on %s. You can walk or ride through now."%[Hours.stamp(works[1]),Plan.K.MILE_NAMES[post.route]]
	return post.message

func talk(room,who:String) -> void:
	var post := posts[who]
	var duty = active.get(who)
	var line := ALERT if duty and duty.alarmed() else advice(post,room.world_time.elapsed_seconds())
	line += "  Food on the map  ·  "+("R3" if room.hints.using_pad else "F")
	room.hud.show_page("board",{line=line,options=[],cancel="Safe travels"})
	room.hud.nameplate.text = post.sentry
	room.hud.role.text = post.title+"   ·   Road watch"

# Host only. A warning arrow can interrupt a committed pursuer, never
# deal damage, rally a pack, drop goods or advance a hunt. A lost target,
# a neutral creature or a blocked sightline cancels the shot.
func stand_down(site:int) -> void:
	if _range.has(site):
		for post:Plan.Post in _range[site]:
			alerts.erase(post.key)

func check(wild,group,now:float,targets:Dictionary) -> void:
	if not _range.has(group.site) or wild.game._guest():
		return
	for post:Plan.Post in _range[group.site]:
		if now<_ready_at.get(post.key,0.):
			continue
		var unit:Wild = _nearest(group,post,targets)
		if unit==null or not _clear(wild,post,unit):
			alerts.erase(post.key)
			continue
		var target:Vector3 = wild.centre(unit.id)
		var notice:Dictionary = alerts.get(post.key,{})
		if notice.get("id",0)!=unit.id:
			alerts[post.key] = {id=unit.id,release=now+DRAW}
			_signal(wild,post,target,false)
		elif now>=notice.release:
			if unit.kind==Sites.CAMP:
				unit.return_home(now)
				unit.shelter = now+TURN_BACK
				_signal(wild,post,target,true)
			_ready_at[post.key] = now+RELOAD
			alerts.erase(post.key)

func _nearest(group,post:Plan.Post,targets:Dictionary) -> Wild:
	var best:Wild
	var limit := Plan.WATCH_RANGE*Plan.WATCH_RANGE
	for unit:Wild in group.members:
		if unit.hp<=0 or unit.target==Wild.NO_SLOT or unit.obscured>0. or not targets.has(unit.target):
			continue
		if unit.mode not in [Mode.PURSUE,Mode.WINDUP,Mode.SWING]:
			continue
		var gap := post.feet.distance_squared_to(unit.point)
		if gap<limit:
			best = unit
			limit = gap
	return best

func _clear(wild,post:Plan.Post,unit:Wild) -> bool:
	var a := post.rise*(Plan.LOOKOUT+RAY_EYE)
	var b:Vector3 = wild.centre(unit.id)
	if a.distance_to(b)>Plan.WATCH_RANGE or (b-a).dot(post.rise.basis.z)<=0.:
		return false
	var query := PhysicsRayQueryParameters3D.create(a,b,town.STREET|town.STREET_PLAYER,[wild.proxies[unit.index].get_rid()])
	query.hit_from_inside = true
	return town.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _signal(wild,post:Plan.Post,at:Vector3,release:bool) -> void:
	show_signal(post.key,at,release)
	if wild.game._online():
		wild.room.party.send_watch(post.key,post.guard,at,release)

func show_signal(key:String,at:Vector3,release:bool) -> void:
	if active.has(key):
		active[key].signal_danger(at,release)
