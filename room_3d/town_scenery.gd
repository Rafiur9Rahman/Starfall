extends RefCounted
## Repeated exteriors and planting. Each model is built once.
## Only street-level objects need physics, the distant hills are scenery.
const Layout := preload("res://room_3d/town_layout.gd")
const Kit := preload("res://room_3d/kit.gd")
const Cottage := preload("res://room_3d/cottage.gd")
const SEED := 1793
const TREE_RADIUS := .43
const TREE_PITCH := 6.5
const ROAD_MARGIN := 1.5
const AVENUE := [Vector3(47.38,-8.69,1.0),Vector3(70.15,-12.0,.94)]
const CANOPY_CLEARANCE := 2.0
const Neighbourhood := preload("res://room_3d/neighbourhood.gd")
const HOME_SIZE := Neighbourhood.HOME_SIZE
const HOUSE_STYLES := len(Cottage.STYLES)
const ROW_LENGTH := 21.0
const LANE_MARGIN := 2.24
const HILL_STEP := 15
const FAR_EDGE := 26
const SUMMIT_SETBACK := 35.0
const PINE := 0
const MAPLE := 1
const LINDEN := 2
const Foliage := preload("res://room_3d/tree_foliage.gd")
const AUTUMN := [Color("ac3743"),Color("de5033"),Color("f58132"),Color("ffb943")]
const LIME := [Color("185344"),Color("287748"),Color("64a736"),Color("abce49")]
const GROVE_SPREAD := 2.32
const GROVE_HEIGHT := 3.38
var rng := RandomNumberGenerator.new()
var k: Kit

func build(town) -> void:
	rng.seed = SEED
	k = town.kit
	_homes(town)
	_hills(town)
	_groves(town)

# Prefer another frontage if two houses share the same stretch of lane.
# Keep the same number of random draws so the trees never move as a side
# effect of editing a roof.
static func facade(lot: Dictionary, nearby: Array, preferred: int) -> int:
	var chosen := preferred
	var widest := -1.
	for offset in HOUSE_STYLES:
		var style := (preferred+offset)%HOUSE_STYLES
		var spacing := ROW_LENGTH
		for other: Dictionary in nearby:
			if not other.has("style") or style!=other.style or lot.normal!=other.normal:
				continue
			var delta: Vector2 = lot.centre-other.centre
			if absf(delta.dot(lot.normal))<LANE_MARGIN:
				spacing = minf(spacing,delta.length())
		if spacing>widest:
			widest = spacing
			chosen = style
		if widest>=ROW_LENGTH:
			break
	return chosen

func _homes(town) -> void:
	var poses := []
	for i in HOUSE_STYLES:
		poses.append([])
	var survey: Neighbourhood = town.layout.neighbourhood
	for lot in survey.cottages:
		var pos: Vector2 = lot.centre
		var size := HOME_SIZE
		if lot.normal.x!=0:
			size = Vector3(size.z,size.y,size.x)
		var place := Vector3(pos.x,0,pos.y)
		var scale_y := rng.randf_range(.90,1.09)
		var basis := Basis(Vector3.UP,lot.yaw).scaled(Vector3(1,scale_y,1))
		# Vary the roofs along a terrace while keeping the planted seed stable.
		var style := facade(lot,survey.cottages,rng.randi_range(0,HOUSE_STYLES-1))
		lot.style = style
		poses[style].append(Transform3D(basis,place))
		var extents := Vector2(size.x,size.z)
		town.layout.buildings.append(Rect2(pos-extents*.5,extents))
		var body: StaticBody3D = town._block(town,size)
		body.position = place
		var roof := Vector3(size.x+.18,2.24*scale_y,size.z+.38)
		town.sight.box(town,place+Vector3.UP*5.75*scale_y,roof)
		# Keep both the trunk and the crown away from the view up the path.
		var walk: PackedVector2Array = lot.trail
		town.reserve_plot(Rect2(walk[0],walk[-1]-walk[0]).abs().grow(Neighbourhood.WALK_RADIUS))
	for walk in survey.aprons:
		town.reserve_plot(Rect2(walk[0],walk[-1]-walk[0]).abs().grow(Neighbourhood.SHOP_RADIUS))
	for walk in survey.PROMENADES:
		town.reserve_plot(Rect2(walk[0],walk[1]-walk[0]).abs().grow(walk[2]))
	preload("res://room_3d/verges.gd").new().build(town)
	for style in HOUSE_STYLES:
		var root := k.group(town,"Cottage")
		Cottage.new().build(k,root,style)
		town.stream.prepare(k,root,poses[style])

func _hills(town) -> void:
	var ridges := k.group(town,"Valley rim")
	var tones := [Color("514265"),Color("564767"),Color("3b3f60")]
	for j in 4:
		var north_south := j%2==0
		var low := Layout.WEST if north_south else Layout.NORTH
		var high := Layout.EAST if north_south else Layout.SOUTH
		for offset in range(int(low)-FAR_EDGE,int(high)+FAR_EDGE,HILL_STEP):
			var dist := rng.randf_range(FAR_EDGE,FAR_EDGE*1.7)
			var setback := dist+SUMMIT_SETBACK
			var x: float = offset if north_south else (Layout.WEST-setback if j==1 else Layout.EAST+setback)
			var z: float = (Layout.NORTH-setback if j==0 else Layout.SOUTH+setback) if north_south else offset
			# Keep the same random draws for all capital trees. Move only
			# the peaks that would otherwise cover the new valley.
			if j==0 and absf(x-Layout.NORTH_END.x)<Layout.Suncrest.HALF_VALLEY+dist:
				z = Layout.Suncrest.LIMIT-setback
			var h := rng.randf_range(14.,39.) if j!=3 else rng.randf_range(7.,16.)
			var shade: Color = tones[rng.randi_range(0,tones.size()-1)]
			k.cyl(ridges,Vector3(x,h*.5-2,z),dist*.84,1.3,h,shade,7)
			if h>30.:
				k.cyl(ridges,Vector3(x,h*.9-2,z),dist*.19,.25,h*.27,Color("c89fb3"),7)
	k.batch(ridges)

func _clear(plan: Layout, p: Vector2) -> bool:
	if Layout.CENTRE.grow(1).has_point(p) or Rect2(-142,-62,21,32).has_point(p):
		return false
	for b in plan.buildings:
		if b.grow(CANOPY_CLEARANCE).has_point(p):
			return false
	for centre: Vector2 in Layout.PLAZAS:
		if p.distance_to(centre) < Layout.PLAZAS[centre]+ROAD_MARGIN:
			return false
	for road in plan.roads:
		for i in range(1,road.size()):
			var nearest := Geometry2D.get_closest_point_to_segment(p,road[i-1],road[i])
			if p.distance_to(nearest)<Layout.ROAD_WIDTH*.5+ROAD_MARGIN:
				return false
	return true

func _reserved(plots: Array[Rect2], point: Vector2) -> bool:
	for plot in plots:
		if plot.has_point(point):
			return true
	return false

func _groves(town) -> void:
	var plan: Layout = town.layout
	var poses := [[],[],[]]
	# Replacement street trees flank the front yards. They share the same
	# streaming cell, collision, leaf source and camera volume as the woods.
	for site in AVENUE:
		var at := Vector3(site.x,0,site.y)
		_plant(town,poses,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*site.z),at),MAPLE,site.z)
		town.reserve_plot(Rect2(site.x-1.25,site.y-1.25,2.5,2.5))
	var water := plan.north_bank.duplicate()
	var south := plan.south_bank.duplicate()
	south.reverse()
	water.append_array(south)
	# More trees at the edge, with scattered orchard trees in the town.
	# Seeding before the pass keeps the same colliders after reloading.
	for ix in ceili((Layout.EAST-Layout.WEST)/TREE_PITCH):
		for iz in ceili((Layout.SOUTH-Layout.NORTH)/TREE_PITCH):
			var x := Layout.WEST+TREE_PITCH*(ix+rng.randf_range(.18,.82))
			var z := Layout.NORTH+TREE_PITCH*(iz+rng.randf_range(.18,.82))
			var p := Vector2(x,z)
			var forest := x<Layout.WEST+16 or x>Layout.EAST-13 or z<Layout.NORTH+18 or z>Layout.SOUTH-14
			if not forest and rng.randf()>.55:
				continue
			if Geometry2D.is_point_in_polygon(p,water) or not _clear(plan,p):
				continue
			var type := PINE if forest else (MAPLE if rng.randf()<.42 else LINDEN)
			var size := rng.randf_range(.85,1.33)
			var at := Vector3(x,0,z)
			var pose := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),at)
			# Consume the same random draws even when a planted garden replaces
			# this tree. Moving a bench should not reshuffle the rest of town.
			if _reserved(town.reserved_plots,p):
				continue
			_plant(town,poses,pose,type,size)
	for type in poses.size():
		var root := k.group(town,"Grove")
		_tree(root,type)
		town.stream.prepare(k,root,poses[type])

func _plant(town, poses: Array, pose: Transform3D, type: int, size: float) -> void:
	var at := pose.origin
	poses[type].append(pose)
	if type == PINE:
		town.meadow.perches.append(at+Vector3.UP*GROVE_HEIGHT*size)
		town.sight.crown(town,at+Vector3.UP*GROVE_HEIGHT*size,1.76*size)
	else:
		town.meadow.source(at,3.9*size,1.78*size,AUTUMN[2] if type==MAPLE else LIME[3])
	var diameter := TREE_RADIUS*size*2
	var trunk: StaticBody3D = town._block(town,Vector3(diameter,3,diameter),true)
	trunk.position = at

func _tree(root: Node3D, type: int) -> void:
	var tree := Foliage.new()
	if type==PINE:
		tree.pine()
	else:
		var maple := type==MAPLE
		tree.trunk(TREE_RADIUS,3.87,Vector3(.13,0,.08))
		tree.broadleaf(AUTUMN if maple else LIME,1.79,GROVE_SPREAD,GROVE_HEIGHT if maple else GROVE_HEIGHT*1.025,.42 if maple else 1.8)
		tree.ground(TREE_RADIUS,Color("ffad49") if maple else Color("ffe8aa"))
	tree.plant(k,root)
