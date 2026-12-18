extends RefCounted
## Both banks are strips cut at the same vertices as their solid railings.
## Only Willow Bridge rises above the quays. Its deck and movement share a grade.
const Willow := preload("res://room_3d/willow_bridge.gd")
const Layout := preload("res://room_3d/town_layout.gd")
const Kit := preload("res://room_3d/kit.gd")
const PATCH_SIZE := 12.0
const TEXELS_PER_METRE := 5
const EDGE_BAND := 0.8
const ROAD_FILE := "res://room_3d/road_mask.res"
const MASK_VERSION := 4
const COURT_CORNERS := 5.
const VERGE_RADIUS := 1.32 # metres. Fill sharp scraps between paved paths.
const HALF_COVER := 127
const CONTRAST := 1.55
const MASK_SIZE := Vector2i(Layout.EAST-Layout.WEST,Layout.SOUTH-Layout.NORTH)*TEXELS_PER_METRE
const PARAPET := 0.34
const POST_GAP := 3.0
const BRICK := Color("654359")
const CAP := Color("d39673")
const WATER_MARGIN := 120.0
const CHANNEL_STEP := 1.0
const CHANNEL_ROWS := 36
const QUAY_OVERLAP := .45
const MOUTH_START := 100.0
const MOUTH_END := 111.0
const BRIDGE_STONES := 18
const BRIDGE_BEACONS := 3
const PIER_RADIUS := .51
const GLOW_RADIUS := 1.55
const GLOW_TEXELS_PER_METRE := 4
var roads: Image
var river := ShaderMaterial.new()
var paving := ShaderMaterial.new()

func build(town) -> void:
	var plan: Layout = town.layout
	paving.shader = preload("res://room_3d/cobbles.gdshader")
	paving.set_shader_parameter("square",Vector2(town.SQUARE.x,town.SQUARE.z))
	paving.set_shader_parameter("centre",Vector4(Layout.CENTRE.position.x,Layout.CENTRE.position.y,
			Layout.CENTRE.end.x,Layout.CENTRE.end.y))
	paving.set_shader_parameter("bounds",Vector4(Layout.WEST,Layout.NORTH,Layout.EAST-Layout.WEST,Layout.SOUTH-Layout.NORTH))
	paving.set_shader_parameter("roads",_road_mask(plan))
	_bank(town,plan.north_bank,Layout.NORTH,paving)
	_bank(town,plan.south_bank,Layout.SOUTH,paving)
	for x: float in Layout.BRIDGE_X:
		if x==Layout.WILLOW_X:
			Willow.new().build(town)
		else:
			_bridge(town,x)
	river.shader = preload("res://room_3d/river.gdshader")
	river.set_shader_parameter("flow",0.0 if Settings.reduced_motion else 1.0)
	_channel(town,plan)
	_limits(town)

# The two UVs measure metres to the nearest quay on either side.
# Fine triangles stay inside the channel. Four outer strips cover open sea
# without subdividing the entire 540 by 450 metre horizon.
func _channel(town,plan: Layout) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := ceili((Layout.EAST-Layout.WEST)/CHANNEL_STEP)
	var stride := CHANNEL_ROWS+3
	for i in range(-1,columns+2):
		var source := lerpf(Layout.WEST,Layout.EAST,clampf(float(i)/columns,0,1))
		var x := source
		if i<0 or i>columns:
			x += signf(source)*WATER_MARGIN
		var north: float = town.meadow._bank(plan.north_bank,source)
		var south: float = town.meadow._bank(plan.south_bank,source)
		var open := smoothstep(MOUTH_START,MOUTH_END,x)*WATER_MARGIN
		for j in range(-1,CHANNEL_ROWS+2):
			var z := lerpf(north-QUAY_OVERLAP,south+QUAY_OVERLAP,float(j)/CHANNEL_ROWS)
			if j<0:
				z = Layout.NORTH-WATER_MARGIN
			elif j>CHANNEL_ROWS:
				z = Layout.SOUTH+WATER_MARGIN
			var extension := absf(source-x)
			surface.set_uv(Vector2(z-north+extension,south-z+open+extension))
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(x,0,z))
			if i<0 or j<0:
				continue
			var a := i*stride+j
			for index in [a,a+stride,a+1,a+1,a+stride,a+stride+1]:
				surface.add_index(index)
	var sheet: MeshInstance3D = town.kit._piece(town,Vector3.UP*town.WATER_LEVEL,surface.commit(),river)
	sheet.name = "River"
	sheet.extra_cull_margin = .1
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# A low-resolution light map lets the water reflect the actual quays and
# pontoons without a second camera or a loop over every lamp per pixel.
func light_river(points: PackedVector2Array,moorings: Array[Transform2D]) -> void:
	var area := Rect2(Layout.WEST,Layout.NORTH,Layout.EAST-Layout.WEST,Layout.SOUTH-Layout.NORTH)
	var size := Vector2i(area.size)*GLOW_TEXELS_PER_METRE
	var image := Image.create(size.x,size.y,false,Image.FORMAT_RG8)
	var radius := GLOW_RADIUS*GLOW_TEXELS_PER_METRE
	for point in points:
		var pos := (point-area.position)*GLOW_TEXELS_PER_METRE
		for y in range(maxi(0,floori(pos.y-radius)),mini(size.y,ceili(pos.y+radius))):
			for x in range(maxi(0,floori(pos.x-radius)),mini(size.x,ceili(pos.x+radius))):
				var d := pos.distance_to(Vector2(x+.5,y+.5))
				var glow := 1.0-smoothstep(0.0,radius,d)
				if glow>image.get_pixel(x,y).r:
					image.set_pixel(x,y,Color(glow,0,0))
	# The green channel holds contact shadows for stationary hulls.
	for boat in moorings:
		var centre := (boat.origin-area.position)*GLOW_TEXELS_PER_METRE
		var axis := Vector2(boat.x.length(),boat.y.length())*GLOW_TEXELS_PER_METRE
		var yaw := boat.x.angle()
		var r := ceili(axis.x*1.55)
		for y in range(maxi(0,int(centre.y)-r),mini(size.y,int(centre.y)+r)):
			for x in range(maxi(0,int(centre.x)-r),mini(size.x,int(centre.x)+r)):
				var local := (Vector2(x+.5,y+.5)-centre).rotated(-yaw)/axis
				var ink := image.get_pixel(x,y)
				ink.g = maxf(ink.g,1.-smoothstep(.70,1.42,local.length()))
				image.set_pixel(x,y,ink)
	river.set_shader_parameter("lamps",ImageTexture.create_from_image(image))
	river.set_shader_parameter("bounds",Vector4(area.position.x,area.position.y,area.size.x,area.size.y))

func _road_key(plan: Layout) -> int:
	return hash([MASK_VERSION,Layout.WEST,Layout.NORTH,MASK_SIZE,TEXELS_PER_METRE,
			Layout.ROAD_WIDTH,EDGE_BAND,Layout.CENTRE,COURT_CORNERS,VERGE_RADIUS,CONTRAST,plan.roads,Layout.PLAZAS,plan.neighbourhood.paths,
			plan.neighbourhood.aprons,plan.neighbourhood.PROMENADES,plan.neighbourhood.WALK_RADIUS,plan.neighbourhood.SHOP_RADIUS])

func _matches(mask: Image, plan: Layout) -> bool:
	return mask != null and mask.get_size() == MASK_SIZE and mask.get_format() == Image.FORMAT_R8 and mask.get_meta(&"survey",null) == _road_key(plan)

func _road_mask(plan: Layout) -> ImageTexture:
	# The survey drives both collision and the minimap. An edited road must
	# also move on screen, even before an artist regenerates the baked copy.
	var mask: Image
	if ResourceLoader.exists(ROAD_FILE):
		mask = load(ROAD_FILE) as Image
	if not _matches(mask,plan):
		mask = _raster_roads(plan)
	roads = mask
	return ImageTexture.create_from_image(mask)

func _raster_roads(plan: Layout) -> Image:
	# Keep the larger of two weights for a continuous kerb at junctions.
	var mask := Image.create(MASK_SIZE.x,MASK_SIZE.y,false,Image.FORMAT_R8)
	for path in plan.roads:
		for i in range(1,path.size()):
			_paint(mask,path[i-1],path[i],Layout.ROAD_WIDTH*0.5)
	for point: Vector2 in Layout.PLAZAS:
		_paint(mask,point,point,Layout.PLAZAS[point])
	for walk in plan.neighbourhood.paths:
		for i in range(1,walk.size()):
			_paint(mask,walk[i-1],walk[i],plan.neighbourhood.WALK_RADIUS)
	for walk in plan.neighbourhood.aprons:
		_paint(mask,walk[0],walk[1],plan.neighbourhood.SHOP_RADIUS)
	for walk in plan.neighbourhood.PROMENADES:
		_paint(mask,walk[0],walk[1],walk[2])
	# Include the whole court when rounding the corners at its exits.
	var court: Rect2 = Layout.CENTRE.grow(-COURT_CORNERS)
	var far := court.end
	var near := court.position
	for x in [near.x,far.x]:
		_paint(mask,Vector2(x,near.y),Vector2(x,far.y),COURT_CORNERS)
	for y in [near.y,far.y]:
		_paint(mask,Vector2(near.x,y),Vector2(far.x,y),COURT_CORNERS)
	var top_left := Vector2i((near-Vector2(Layout.WEST,Layout.NORTH))*TEXELS_PER_METRE)
	mask.fill_rect(Rect2i(top_left,Vector2i(court.size*TEXELS_PER_METRE)),Color.WHITE)
	_round_junctions(mask)
	mask.set_meta(&"survey",_road_key(plan))
	return mask

# One offline pass, no per-frame neighbourhood samples. The summed area
# table gives each point its local fraction of paving. A narrow wedge of
# grass at a junction becomes stone, yet no path can ever get narrower.
func _round_junctions(mask: Image) -> void:
	var pixels := mask.get_data()
	var width := mask.get_width()
	var height := mask.get_height()
	var stride := width+1
	var radius := ceili(VERGE_RADIUS*TEXELS_PER_METRE)
	var area := PackedInt64Array()
	area.resize(stride*(height+1))
	for y in height:
		var total := 0
		var row := y*stride+1
		for x in width:
			total += pixels[y*width+x]
			area[row+stride+x] = area[row+x]+total
	for y in height:
		var top := maxi(y-radius,0)
		var bottom := mini(y+radius+1,height)
		var span := bottom-top
		top *= stride
		bottom *= stride
		var row := y*width
		for x in width:
			if pixels[row+x]==255:
				continue
			var left := maxi(x-radius,0)
			var right := mini(x+radius+1,width)
			var sum := area[bottom+right]-area[bottom+left]-area[top+right]+area[top+left]
			var coverage := float(sum)/(span*(right-left))
			var blend := roundi(HALF_COVER+(coverage-HALF_COVER)*CONTRAST)
			if blend>pixels[row+x]:
				pixels[row+x] = mini(blend,255)
	mask.set_data(width,height,false,Image.FORMAT_R8,pixels)

func _paint(mask: Image, start: Vector2, end: Vector2, radius: float) -> void:
	var origin := Vector2(Layout.WEST,Layout.NORTH)
	var a := (start-origin)*TEXELS_PER_METRE
	var b := (end-origin)*TEXELS_PER_METRE
	var outer := (radius+EDGE_BAND)*TEXELS_PER_METRE
	var low := Vector2i((a.min(b)-Vector2.ONE*outer).floor()).max(Vector2i.ZERO)
	var high := Vector2i((a.max(b)+Vector2.ONE*outer).ceil()).min(mask.get_size())
	var direction := a.direction_to(b)
	var length := a.distance_to(b)
	for y in range(low.y,high.y):
		for x in range(low.x,high.x):
			var offset := Vector2(x+0.5,y+0.5)-a
			var d := (offset-direction*clampf(offset.dot(direction),0.0,length)).length()
			var strength := minf(1.0,(outer-d)/(EDGE_BAND*TEXELS_PER_METRE*2.0))
			if strength>0 and strength>mask.get_pixel(x,y).r:
				mask.set_pixel(x,y,Color(strength,0,0))

func _bank(town, points: PackedVector2Array, edge: float, material: Material) -> void:
	# Cut the mesh into small patches so the compatibility renderer can
	# choose nearby lanterns independently along the length of each street.
	var land: Node3D = town.kit.group(town,"North bank" if edge<0 else "South bank")
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		if a.y>=Layout.SOUTH:
			break
		var nx := ceili((b.x-a.x)/PATCH_SIZE)
		var nz := ceili(maxf(absf(edge-a.y),absf(edge-b.y))/PATCH_SIZE)
		for x in nx:
			var p := a.lerp(b,float(x)/nx)
			var q := a.lerp(b,float(x+1)/nx)
			var p0 := Vector3(p.x,0,p.y)
			var q0 := Vector3(q.x,0,q.y)
			for z in nz:
				var ratio := float(z+1)/nz
				var p1 := Vector3(p.x,0,lerpf(p.y,edge,ratio))
				var q1 := Vector3(q.x,0,lerpf(q.y,edge,ratio))
				var patch := SurfaceTool.new()
				patch.begin(Mesh.PRIMITIVE_TRIANGLES)
				var corners := [p0,q0,p1] if q0==q1 else [p0,q0,q1,p1]
				town.kit._facet(patch,corners,Vector3.UP)
				var tile: MeshInstance3D = town.kit._piece(land,Vector3.ZERO,patch.commit(),material)
				tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				p0 = p1
				q0 = q1
		if not (a.y==b.y and Layout.BRIDGE_X.has((a.x+b.x)*0.5)):
			_rail(town,a,b,false)

func _rail(town, a: Vector2, b: Vector2, bridge: bool) -> void:
	var k: Kit = town.kit
	var middle := a.lerp(b,.5)
	var rail := k.group(town,"Parapet",Vector3(middle.x,0,middle.y))
	rail.rotation.y = -(b-a).angle()
	var length := a.distance_to(b)
	var half := length*.5
	# Small overlap closes the joints even on the curved stretch by the harbour.
	town._block(rail,Vector3(length+.09,2,PARAPET))
	k.box(rail,Vector3(0,-.37,0),Vector3(length+.06,1.06,.48),BRICK)
	k.box(rail,Vector3(0,.17,0),Vector3(length,.11,.51),CAP)
	k.box(rail,Vector3(0,.91,0),Vector3(length,.105,.13),k.BRASS)
	var bays := ceili(length/POST_GAP)
	var gap := length/bays
	for j in bays+1:
		var x := gap*j-half
		k.box(rail,Vector3(x,.52,0),Vector3(.34,1.04,.34),BRICK)
		k.box(rail,Vector3(x,1.06,0),Vector3(.43,.12,.43),CAP,.025)
		if j < bays:
			for f in [.25,.5,.75]:
				k.box(rail,Vector3(x+gap*f,.54,0),Vector3(.063,.7,.063),k.DARK)
			if bridge:
				var stone := k.box(rail,Vector3(x+gap*.5,.55,0),Vector3(.4,.4,.12),k.GOLD)
				stone.rotation.z = PI*.25
	k.batch_town(rail)

func _bridge(town, x: float) -> void:
	var k: Kit = town.kit
	var span := Layout.SOUTH_QUAY-Layout.QUAY
	var half := Layout.BRIDGE_WIDTH*.5
	var centre := Vector3(x,0,Layout.QUAY+span*.5)
	var deck := k.group(town,"Market Bridge",centre)
	k.box(deck,Vector3(0,-.31,0),Vector3(Layout.BRIDGE_WIDTH,.54,span),BRICK)
	for j in BRIDGE_STONES:
		var z := -span*.5+span*(j+.5)/BRIDGE_STONES
		var tone := Color("ba8069") if j%2 else Color("c68e72")
		k.box(deck,Vector3(0,-.025,z),Vector3(2*half,.05,span/BRIDGE_STONES-.014),tone,.012)
	for side in [-1,1]:
		var edge: float = x+side*half
		_rail(town,Vector2(edge,Layout.QUAY),Vector2(edge,Layout.SOUTH_QUAY),true)
		k.box(deck,Vector3(side*(half-.66),.004,0),Vector3(.09,.008,span),k.GOLD)
		for j in BRIDGE_BEACONS:
			var post := Vector3(edge,0,Layout.QUAY+span*j/(BRIDGE_BEACONS-1))
			town._lamp(post,PIER_RADIUS*2)
			k.cyl(deck,post-centre+Vector3.UP*.16,PIER_RADIUS,.43,1.85,BRICK,8)
			k.cyl(deck,post-centre+Vector3.UP*1.09,.46,.46,.11,k.GOLD,8)
	k.batch_town(deck)

func _limits(town) -> void:
	# Boundary walls sit on the last walkable metre. The ocean closes the
	# south-east corner, so the two land masses have separate end caps.
	var top := Vector2(Layout.WEST,Layout.NORTH)
	var bottom := Vector2(Layout.WEST,Layout.SOUTH)
	var right := Vector2(Layout.EAST,Layout.NORTH)
	var a: PackedVector2Array = town.layout.north_bank
	var b: PackedVector2Array = town.layout.south_bank
	# Leave the closed bridge mouth free of through-running railings.
	var mouth := Vector2(Layout.NORTH_END.x,Layout.NORTH)
	var half := Vector2.RIGHT*Layout.NORTH_BANK_GAP
	for segment in [[top,mouth-half],[mouth+half,right],[top,a[0]],[right,a[-1]],[bottom,b[0]],[bottom,b[-2]]]:
		_rail(town,segment[0],segment[1],false)
