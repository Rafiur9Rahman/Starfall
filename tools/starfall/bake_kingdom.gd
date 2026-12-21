extends Node
## Bake once with Godot --headless --scene res://tools/starfall/bake_kingdom.tscn.
## Heights and roads are shared read-only by all clients. No procedural work
## on a walking frame, and the headless host needs no graphics device.
const K := preload("res://room_3d/kingdom.gd")
const Sites := K.Sites
const CLEARING := 33.
const REJOIN := 104.
const RELIEF_SIZE := Vector2i(K.EXTENT.size/K.STEP)+Vector2i.ONE
const MASK_SIZE := Vector2i(K.EXTENT.size)+Vector2i.ONE
const HILLSIDE := 33.
const BREAKWATER := 2.5
const CHANNEL := -3.
const BOUNDARY := 64.
const INLAND_EDGE := 96.
const TRAIL_GRADE := .56
const VILLAGE_FLAT := 45.
const VILLAGE_JOIN := 142.
const SEA_LIFT := 1.65
const SEED := 20261221
var _hills := FastNoiseLite.new()
var _height := Image.create(RELIEF_SIZE.x,RELIEF_SIZE.y,false,Image.FORMAT_RF)
var _paving := Image.create(MASK_SIZE.x,MASK_SIZE.y,false,Image.FORMAT_RG8)
var _cut := Image.create(RELIEF_SIZE.x,RELIEF_SIZE.y,false,Image.FORMAT_RF)

func _ready() -> void:
	_hills.seed = SEED
	_hills.frequency = .0078
	_hills.fractal_octaves = 3
	for route: Array in K.HIGHWAYS:
		for i in range(1,route.size()):
			_stamp(route[i-1],route[i],K.ROAD_RADIUS)
	for p: Vector2 in K.PLACES.values():
		_stamp(p,p,K.COURT)
		for lane in K.lanes(p):
			_stamp(lane[0],lane[1],K.COURT_LANE)
	for site in range(Sites.VALLEY_COUNT,Sites.COUNT):
		var route:Array = Sites.PATHS[site]
		for i in range(1,route.size()):
			_stamp(route[i-1],route[i],Sites.TRACK_WIDTH*.5,true)
	for j in RELIEF_SIZE.y:
		var z := K.EXTENT.position.y+j*K.STEP
		var valley := K.Road.height(z)
		for i in RELIEF_SIZE.x:
			var p := Vector2(K.EXTENT.position.x+i*K.STEP,z)
			var rim := HILLSIDE-_cut.get_pixel(i,j).r
			_height.set_pixel(i,j,Color(_terrain(p,rim,valley),0,0))
	# Use the surveyed road grade in each clearing. A flat interior keeps
	# all patrols, arrows, telegraphs and retreat positions at foot level.
	for site in range(Sites.VALLEY_COUNT,Sites.COUNT):
		_flatten(Sites.BOUNDS[site].get_center())
	_ease_ridges()
	_height.set_meta(&"limits",_barriers())
	var key := K.survey_key()
	var chart := _paper()
	const Groves := preload("res://room_3d/rural_groves.gd")
	var stands := Groves.new().plant(_height,_paving)
	_height.set_meta(&"stands",stands)
	_height.set_meta(&"groves",Groves.STYLE)
	for kind in stands.size():
		print("Stand ",kind," count ",stands[kind].size())
	for field in [_height,_paving,chart]:
		field.set_meta(&"survey",key)
		var file:String = K.CHART if field==chart else (K.RELIEF if field==_height else K.STONES)
		var result := ResourceSaver.save(field,file,ResourceSaver.FLAG_COMPRESS)
		if result!=OK:
			push_error(error_string(result))
			get_tree().quit(1)
			return
	print("Baked %s height samples and %s stone mask. Survey %s"%[RELIEF_SIZE,MASK_SIZE,key])
	get_tree().quit()

func _ease_ridges() -> void:
	# Keep the distant escarpment but remove enclosed pockets between
	# steep noise peaks in the walkable interior. Two distance-transform
	# sweeps limit the rise from a lower neighbour in either direction.
	var low := ceili(INLAND_EDGE/K.STEP)
	var high := RELIEF_SIZE.x-low-1
	var south := int((K.Road.MOUTH.y-K.EXTENT.position.y)/K.STEP)
	var rise := K.STEP*TRAIL_GRADE
	for direction:int in [1,-1]:
		for j in range(low,south):
			var y := j if direction>0 else low+south-1-j
			for i in range(low,high):
				var x := i if direction>0 else low+high-1-i
				var start := _height.get_pixel(x,y).r
				var x_limit := _height.get_pixel(x-direction,y).r+rise
				var y_limit := _height.get_pixel(x,y-direction).r+rise
				if start>x_limit or start>y_limit:
					_height.set_pixel(x,y,Color(minf(x_limit,y_limit),0,0))

func _barriers() -> PackedByteArray:
	# One obstacle bit carried in a byte per metre for the navigator.
	# Bake the rock faces and shallows here, before adding local props.
	var edge := Image.create(MASK_SIZE.x,MASK_SIZE.y,false,Image.FORMAT_R8)
	for y in RELIEF_SIZE.y-1:
		for x in RELIEF_SIZE.x-1:
			var nw := _height.get_pixel(x,y).r
			var ne := _height.get_pixel(x+1,y).r
			var sw := _height.get_pixel(x,y+1).r
			var se := _height.get_pixel(x+1,y+1).r
			var a := Vector2(ne-nw,se-ne)
			var b := Vector2(sw-nw,se-sw)
			var cliff := maxf(a.length_squared(),b.length_squared())>pow(K.CLIFF_GRADE*K.STEP,2.)
			var low := minf(minf(nw,ne),minf(sw,se))
			if not cliff and low>K.SHORE_FLOOR+.14:
				continue
			var start := Vector2i(x,y)*int(K.STEP)
			if cliff or maxf(maxf(nw,ne),maxf(sw,se))<K.SHORE_FLOOR:
				edge.fill_rect(Rect2i(start,Vector2i.ONE*int(K.STEP)),Color.WHITE)
			else:
				for dy in int(K.STEP):
					for dx in int(K.STEP):
						var q := start+Vector2i(dx,dy)
						if K.sample(_height,K.EXTENT.position+Vector2(q))<K.SHORE_FLOOR+.14:
							edge.set_pixelv(q,Color.WHITE)
	# Keep the very last, unsampled row and column out of a field route.
	for d:Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
		var bar := MASK_SIZE-(MASK_SIZE-Vector2i.ONE*int(K.STEP))*d
		edge.fill_rect(Rect2i(Vector2i.ZERO,bar),Color.WHITE)
		edge.fill_rect(Rect2i(MASK_SIZE-bar,bar),Color.WHITE)
	return edge.get_data()

func _flatten(p:Vector2) -> void:
	var h := K.sample(_height,p)
	var lo := Vector2i(((p-Vector2.ONE*REJOIN-K.EXTENT.position)/K.STEP).floor())
	var span := ceili(REJOIN*2./K.STEP)+1
	for y in range(lo.y,lo.y+span):
		for x in range(lo.x,lo.x+span):
			var q := K.EXTENT.position+Vector2(x,y)*K.STEP
			var t := smoothstep(CLEARING,REJOIN,p.distance_to(q))
			_height.set_pixel(x,y,Color(lerpf(h,_height.get_pixel(x,y).r,t),0,0))

func _stamp(a:Vector2,b:Vector2,width:float,dirt:=false) -> void:
	var bounds := Rect2(a,b-a).abs().grow(HILLSIDE+width)
	var lo := bounds.position-K.EXTENT.position
	var hi := bounds.end-K.EXTENT.position
	for y in range(int(lo.y),ceili(hi.y)+1):
		for x in range(int(lo.x),ceili(hi.x)+1):
			var p := K.EXTENT.position+Vector2(x,y)
			var d := p.distance_to(a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b))-width
			if d<K.MASK_OFFSET:
				var weight := (K.MASK_OFFSET-d)/K.MASK_SPAN
				var mask := _paving.get_pixel(x,y)
				if dirt:
					mask.g = maxf(mask.g,weight)
				else:
					mask.r = maxf(mask.r,weight)
				_paving.set_pixel(x,y,mask)
			if x%int(K.STEP)==0 and y%int(K.STEP)==0 and d<HILLSIDE:
				var cell := Vector2i(Vector2(x,y)/K.STEP)
				if _cut.get_pixelv(cell).r<HILLSIDE-d:
					_cut.set_pixelv(cell,Color(HILLSIDE-d,0,0))

func _terrain(p: Vector2, rim: float, valley: float) -> float:
	var x := p.x
	var z := p.y
	var continental := smoothstep(24.,-1000.,z)
	var mountain := smoothstep(-737.,-1540.,z)
	var fire := smoothstep(-380.,-886.,x)*continental
	var base := 1.25+13.*continental+49.*mountain+17.*fire
	var edge := minf(minf(x-K.EXTENT.position.x,K.EXTENT.end.x-x),z-K.EXTENT.position.y)
	var noise := _hills.get_noise_2dv(p)
	var ridges := pow(maxf(0.,noise+.39),2.)
	var verge := smoothstep(2.,HILLSIDE,rim)
	var y := base+(6.+mountain*44.+fire*17.)*ridges*verge
	y += (1.+noise*.52)*(54.+66.*mountain)*smoothstep(202.,BOUNDARY,edge)
	for site: Vector2 in K.PLACES.values():
		var dist := site.distance_to(p)
		if dist>=VILLAGE_JOIN:
			continue
		var flat := 1.25+13.*smoothstep(24.,-1000.,site.y)+49.*smoothstep(-737.,-1540.,site.y)
		flat += 17.*smoothstep(-380.,-886.,site.x)*smoothstep(24.,-1000.,site.y)
		y = lerpf(flat,y,smoothstep(VILLAGE_FLAT,VILLAGE_JOIN,dist))
	var coast := lerpf(240.,85.,smoothstep(35.,270.,x))+26.*sin(x*.017)+noise*13.
	var shore := maxf(coast-z,(1.-((p-K.DRIFT)/K.ISLAND_RADII).length())*100.+noise*6.)
	# The pier roads have firm shoulders, including diagonal vertices.
	y = lerpf(CHANNEL,y,smoothstep(-10.,17.,shore))
	if z>35.:
		var deck := lerpf(SEA_LIFT,1.25,smoothstep(0.,60.,shore))
		y = lerpf(maxf(deck,y),y,smoothstep(BREAKWATER,BREAKWATER+6.,rim))
	# Join the authored river and the northern ferry channel without cliffs.
	if x<=-150.:
		var bed := absf(z-3.5)-10.5
		y = lerpf(CHANNEL,y,maxf(smoothstep(0.,11.,bed),smoothstep(-185.,-340.,x)))
	if z>=-108. and z<=192.:
		var seam := absf(x)-150.
		var lip := 0.
		if x>0. and z>18.:
			lip = CHANNEL if z<185. else 0.
			if z<171.:
				y = lerpf(CHANNEL,y,smoothstep(0.,93.,seam))
		if x<0. and z>-7. and z<14.:
			lip = CHANNEL
		y = lerpf(lip,y,smoothstep(0.,36.,seam))
	if z>=192. and x>=-150. and x<=150.:
		var wharf := smoothstep(-8.,28.,x)*smoothstep(192.,199.,z)
		var pier := lerpf(SEA_LIFT,CHANNEL,smoothstep(BREAKWATER,BREAKWATER+6.,rim))
		y = lerpf(y,pier,wharf)
		y = lerpf(0.,y,smoothstep(.1,lerpf(40.,11.,wharf),z-192.))
	if z<=-90. and z>=-108. and absf(x)<150.:
		y = CHANNEL
	if z<=-108.:
		var edge_x := maxf(absf(x-K.Road.MOUTH.x)-K.Road.HALF_VALLEY,0.)
		var edge_z := maxf(K.Road.LIMIT-z,0.)
		var seam := Vector2(edge_x,edge_z).length()
		y = lerpf(valley,y,smoothstep(0.,76.,seam))
		if absf(x)<=150.:
			y *= smoothstep(-108.,-131.,z)
	# Sink outer margins so even the horizon has a physical end.
	return lerpf(CHANNEL,y,smoothstep(3.,BOUNDARY,edge))

# Oblique hill shading, depth wash, high-water mark and 12 m contours.
# The paper and HUD reuse the relief rather than redrawing an invented coast.
func _paper() -> Image:
	var colour := Image.create(RELIEF_SIZE.x,RELIEF_SIZE.y,false,Image.FORMAT_RGB8)
	for y in RELIEF_SIZE.y:
		for x in RELIEF_SIZE.x:
			var p := K.EXTENT.position+Vector2(x,y)*K.STEP
			var height := _height.get_pixel(x,y).r
			var fleck := _hills.get_noise_2dv(p*6.)*.036
			var wash := _hills.get_noise_2dv(p)*.16+fleck
			var colour_at := Color("609c9b").lerp(Color("90c7b0"),smoothstep(-3.,0.,height))
			if height>K.SHORE_FLOOR:
				var meadow := Color("bbcb91").lerp(Color("809f79"),smoothstep(-140.,-765.,p.x))
				meadow = meadow.lerp(Color("e6c078"),smoothstep(300.,1000.,p.x)*.72)
				meadow = meadow.lerp(Color("cc9068"),smoothstep(-455.,-975.,p.x)*smoothstep(-657.,-1040.,p.y))
				meadow = meadow.lerp(Color("959b7e"),smoothstep(17.,48.,height)*.56)
				meadow = meadow.lerp(Color("e6eddd"),smoothstep(49.,73.,height))
				var grade := _height.get_pixel(maxi(0,x-1),maxi(0,y-1)).r-height
				var shade := clampf(grade*.044,-.25,.22)
				var contour := .13 if fposmod(height,12.)<.58 and absf(grade)>.28 else 0.
				colour_at = Color("f7dc95").lerp(meadow,smoothstep(-.1,.79,height))*(1.-shade-contour)
			colour.set_pixel(x,y,colour_at*(1.+wash))
	return colour
