extends RefCounted
## Build one continuous strip of real relief outside the level rails.
## The inner edge is shared with the flat town. The western river, sea
## and bridge approach cut valleys through it.
const Layout := preload("res://room_3d/town_layout.gd")
const Road := Layout.Suncrest
const STEP := 3
const DEPTH := 60
const SECTOR := 60
const CREST := 42.0
const SEED := 466
const ROCK := [Color("514859"),Color("696173"),Color("887a7b"),Color("aaa197")]
const FIR := [Color("123b43"),Color("145253"),Color("1a6960"),Color("35815a")]
const TURF := [Color("276451"),Color("4f9249"),Color("94b851")]
const SIDES := 7
const STONE_RATE := .035
const FIR_RATE := .11
const SCRUB_RATE := .29
const RIDGE_HEIGHT := 12.0
const SHOULDER := 48
const FAR_BANK := Layout.NORTH-DEPTH
const RIVER_CENTRE := 3.5
const CHANNEL_DEPTH := -2.5
var _rng := RandomNumberGenerator.new()
var _surface: SurfaceTool
var _sectors := {}
var _noise := FastNoiseLite.new()

func build(town) -> void:
	_rng.seed = SEED
	_noise.seed = SEED
	_noise.frequency = .019
	_noise.fractal_octaves = 2
	var start := Vector2(Layout.WEST,Layout.NORTH)-Vector2.ONE*DEPTH
	var span := Vector2(Layout.EAST,Layout.SOUTH)+Vector2.ONE*DEPTH-start
	var grid := Image.create(int(span.x/STEP)+1,int(span.y/STEP)+1,false,Image.FORMAT_RF)
	for x in range(int(Layout.WEST)-DEPTH,int(Layout.EAST)+DEPTH,STEP):
		for z in range(int(Layout.NORTH)-DEPTH,int(Layout.SOUTH)+DEPTH,STEP):
			if x>=Layout.WEST and x<Layout.EAST and z>=Layout.NORTH and z<Layout.SOUTH:
				continue
			if Road.LAND.has_point(Vector2(x,z)):
				continue
			var origin := Vector2(x,z)-start
			var sector := (origin/SECTOR).floor()
			if not _sectors.has(sector):
				_surface = SurfaceTool.new()
				_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
				_sectors[sector] = _surface
			_surface = _sectors[sector]
			var a := _point(x,z)
			var b := _point(x+STEP,z)
			var c := _point(x+STEP,z+STEP)
			var d := _point(x,z+STEP)
			var uv := Vector2i(origin/STEP)
			grid.set_pixelv(uv,Color(a.y,0,0))
			grid.set_pixelv(uv+Vector2i.RIGHT,Color(b.y,0,0))
			grid.set_pixelv(uv+Vector2i.ONE,Color(c.y,0,0))
			grid.set_pixelv(uv+Vector2i.DOWN,Color(d.y,0,0))
			_ground(a,b,c)
			_ground(c,d,a)
			var site := (a+c)*.5
			if site.y<.12 or site.y>RIDGE_HEIGHT or absf(a.y-c.y)>STEP:
				continue
			var roll := _rng.randf()
			if roll<STONE_RATE:
				_outcrop(site,_rng.randf_range(.8,1.65))
			elif roll<STONE_RATE+FIR_RATE:
				_pine(site,_rng.randf_range(.57,1.23))
			elif roll<STONE_RATE+FIR_RATE+SCRUB_RATE:
				_scrub(site,_rng.randf_range(.64,1.48))
	_valley_edges()
	# The existing grass tiles can cross the rail without floating.
	var grass: ShaderMaterial = town.meadow.grass
	grass.set_shader_parameter("relief",ImageTexture.create_from_image(grid))
	grass.set_shader_parameter("relief_origin",start)
	grass.set_shader_parameter("relief_step",STEP)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://room_3d/foothills.gdshader")
	for key in ["meadow_noise","bounds"]:
		paint.set_shader_parameter(key,grass.get_shader_parameter(key))
	town.meadow.slopes = paint
	var root: Node3D = town.kit.group(town,"Rolling foothills")
	for surface: SurfaceTool in _sectors.values():
		var hills: MeshInstance3D = town.kit._piece(root,Vector3.ZERO,surface.commit(),paint)
		hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Extend the backdrop along the two fences in small sectors. These share
# the foothill material, never enlarge the grass grid or enter pathfinding.
func _valley_edges() -> void:
	for x in range(int(Road.LAND.position.x)-SHOULDER,int(Road.LAND.end.x)+SHOULDER,STEP):
		for z in range(int(Road.LIMIT)-SHOULDER,int(FAR_BANK),STEP):
			if Road.LAND.has_point(Vector2(x,z)):
				continue
			var sector := Vector2(x,z).floor()/SECTOR
			var key := Vector2i(sector.floor())
			if not _sectors.has(key):
				_surface = SurfaceTool.new()
				_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
				_sectors[key] = _surface
			_surface = _sectors[key]
			var a := _point(x,z)
			var b := _point(x+STEP,z)
			var c := _point(x+STEP,z+STEP)
			var d := _point(x,z+STEP)
			_ground(a,b,c)
			_ground(c,d,a)
			var site := (a+c)*.5
			if absf(a.y-c.y)<STEP and _rng.randf()<FIR_RATE:
				_pine(site,_rng.randf_range(.68,1.86))

func _point(x: float, z: float) -> Vector3:
	var depth := maxf(maxf(Layout.WEST-x,x-Layout.EAST),maxf(Layout.NORTH-z,z-Layout.SOUTH))
	var roll := _noise.get_noise_2d(x,z)
	var rise := smoothstep(0,CREST+roll*7,depth)
	var swell := .5+.5*cos(depth*.23+roll*3.2)
	var height := rise*RIDGE_HEIGHT*(.56+.74*roll)+smoothstep(0,16,depth)*swell*3.75
	var land := 1.0
	if x<=Layout.WEST:
		land = smoothstep(9,19,absf(z-RIVER_CENTRE-5*sin(depth*.1)))
	if z<=Layout.NORTH:
		var span := absf(x-Layout.NORTH_END.x)
		# Match the field's edge beyond the water. Within the channel
		# the old outer sea mesh is still the only water surface.
		var side := smoothstep(Road.HALF_VALLEY,Road.HALF_VALLEY+12,span)
		land = maxf(smoothstep(Road.SPAN-STEP,Road.SPAN,depth),side)
		height = lerpf(Road.height(z),height,side)
	if z<FAR_BANK:
		var shoulder := maxf(absf(x-Road.MOUTH.x)-Road.HALF_VALLEY,Road.LIMIT-z)
		var ridge := Road.height(z)+smoothstep(0,SHOULDER,shoulder)*(16.+roll*14.)+smoothstep(0,12,shoulder)*swell*4.
		height = lerpf(height,ridge,smoothstep(0,18,FAR_BANK-z))
	if x>=Layout.EAST or z>=Layout.SOUTH:
		land = 1.0-smoothstep(14,29,z)*smoothstep(104,124,x)
	return Vector3(x,lerpf(CHANNEL_DEPTH,height,land),z)

func _ground(a: Vector3, b: Vector3, c: Vector3) -> void:
	var center := (a+b+c)/3.0
	var n := _noise.get_noise_2d(center.x*1.68,center.z*1.68)
	var tint: Color = TURF[0].lerp(TURF[1],smoothstep(-.7,.15,n))
	tint = tint.lerp(TURF[2],smoothstep(.03,.83,n))
	var slope := absf((c-a).cross(b-a).normalized().y)
	if center.y<-.12 or slope<.63:
		tint = ROCK[1].lerp(ROCK[3],slope*.68)
	_surface.set_uv(Vector2.RIGHT if tint.g>tint.r else Vector2.ZERO)
	_face(a,b,c,tint)
	_surface.set_uv(Vector2.ZERO)

func _face(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	_surface.set_color(tint)
	_surface.set_normal((c-a).cross(b-a).normalized())
	_surface.add_vertex(a)
	_surface.add_vertex(b)
	_surface.add_vertex(c)

# Uneven rings form a tilted crown over a vertical seam of stone.
func _outcrop(at: Vector3, scale: float) -> void:
	var axis := Vector3.RIGHT.rotated(Vector3.UP,_rng.randf()*TAU)
	for i in 4:
		var size := scale*(1.0-.19*i)
		var foot := at+axis*scale*(1 if i%2 else -1)*i*.82
		foot.y = minf(at.y,_point(foot.x,foot.z).y)
		var height := size*_rng.randf_range(1.36,3.12)
		var peak := foot+Vector3.UP*height+axis*.34*size
		var cap: Color = TURF[1] if i%2==0 else ROCK[3]
		var ring := PackedVector3Array()
		for j in SIDES:
			var dir := Vector3.RIGHT.rotated(Vector3.UP,-TAU*j/SIDES)
			ring.append(dir*size*_rng.randf_range(1.22,1.83))
		for j in SIDES:
			var a := ring[j]
			var b := ring[(j+1)%SIDES]
			var u := peak+a*.72+Vector3.UP*(.30*a.x-.53*size)
			var v := peak+b*.72+Vector3.UP*(.30*b.x-.53*size)
			var low := foot+a-Vector3.UP*size*2.7
			var next := foot+b-Vector3.UP*size*2.7
			_face(low,v,u,ROCK[1+j%2])
			_face(low,next,v,ROCK[j%2])
			_face(peak,u,v,cap)

	_scrub(at-axis*scale*1.3,scale)
	_scrub(at+axis*scale*1.8,scale)

func _scrub(site: Vector3, size: float) -> void:
	var at := _point(site.x,site.z)
	for j in 3:
		var center := at+Vector3.RIGHT.rotated(Vector3.UP,j*2.1)*size*.63
		var tip := center+Vector3.UP*size*_rng.randf_range(.38,1.05)
		for i in 5:
			var angle := TAU/5.0
			var a := Vector3.RIGHT.rotated(Vector3.UP,-i*angle)
			var b := Vector3.RIGHT.rotated(Vector3.UP,-(i+1)*angle)
			var foot := center-Vector3.UP*.41*size
			_face(tip,foot+a*size,foot+b*size,TURF[(i+j)%2])

func _pine(at: Vector3, size: float) -> void:
	for tier in 3:
		var base := at+Vector3.UP*(tier*1.6-.65)*size
		var tip := base+Vector3.UP*(4.4-.39*tier)*size
		for i in SIDES:
			var angle := TAU/SIDES
			var width := (1.79-tier*.38)*size
			var a := Vector3.RIGHT.rotated(Vector3.UP,-i*angle)
			var b := Vector3.RIGHT.rotated(Vector3.UP,-(i+1)*angle)
			var left := base+width*a
			var right := base+width*b
			var spur := base+width*((a+b)*.62-Vector3.UP*.34)
			_face(tip,left,spur,FIR[tier])
			_face(tip,spur,right,FIR[tier+1])
