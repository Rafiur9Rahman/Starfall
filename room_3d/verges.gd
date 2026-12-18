extends RefCounted
## Low public beds are a single shared mesh per design. The paving and
## collision continue to work at low view distance, even with no plants.
const Kit := preload("res://room_3d/kit.gd")
const Site := preload("res://room_3d/neighbourhood.gd")
const BED := Vector3(2.48,.71,1.04)
const SETBACK := 2.62
const ROAD_GAP := .33
const SEED := 7149
const FOLIAGE := [Color("1f674c"),Color("44934d"),Color("75ae4a"),Color("287f59")]
const BLOOM := [Color("ec517d"),Color("ffbb41"),Color("fff1c0"),Color("a376e6")]
const GRANITE := Color("475174")
const TIMBER := Color("67403c")
const BRASS := Color("f6ba54")
const STEP_SPACING := .81
const MEDALLIONS := [
	Vector2(0,-2.98),Vector2(8,-2.98),Vector2(24,-2.98),Vector2(32,-2.98),
	Vector2(6.5,4.52),Vector2(89,-13.75),Vector2(105,-8.69),Vector2(82,2.7),
	Vector2(94,3.51),Vector2(61,86.67)
]
var rng := RandomNumberGenerator.new()
var k: Kit

func build(town) -> void:
	k = town.kit
	rng.seed = SEED
	var planted: Array[Rect2] = []
	var beds := [[],[],[]]
	var stones := []
	var survey: Site = town.layout.neighbourhood
	for lot in survey.cottages:
		if Site.farm(lot.centre):
			var walk: PackedVector2Array = lot.trail
			var count := maxi(2,roundi(lot.length/STEP_SPACING))
			for i in count:
				var index := ((i+.5)/count)*(walk.size()-1)
				var pt := walk[floori(index)].lerp(walk[ceili(index)],fposmod(index,1.0))
				var turned := Basis(Vector3.UP,lot.yaw+rng.randf_range(-.16,.16))
				stones.append(Transform3D(turned,Vector3(pt.x,.009,pt.y)))
		if lot.garden or lot.length<3.4:
			continue
		for side in [-1,1]:
			var normal: Vector2 = lot.normal
			var distance := minf(3.3,lot.length*.45)
			var lateral: Vector2 = normal.orthogonal()*side
			var bow: float = (lot.trail[Site.CURVE_SAMPLES/2]-lot.trail[0]).dot(lateral)
			var p: Vector2 = lot.trail[0]+normal*distance+lateral*(SETBACK+maxf(0,bow))
			var size := Vector2(BED.x,BED.z) if normal.x==0 else Vector2(BED.z,BED.x)
			var border := Rect2(p-size*.5,size)
			if not _clear(town,border,planted):
				continue
			var pose := Transform3D(Basis(Vector3.UP,lot.yaw),Vector3(p.x,0,p.y))
			var variant := 1 if p.distance_to(Vector2(89,-6))<18 else (2 if (side+int(p.x))%3==0 else 0)
			beds[variant].append(pose)
			planted.append(border)
			town.reserve_plot(border)
			town.meadow.clearings.append(border)
			var bed: StaticBody3D = town._block(town,BED)
			bed.transform = pose
	for style in beds.size():
		var patch := k.group(town,"Front garden")
		_border(patch,style==1,style==2)
		town.stream.prepare(k,patch,beds[style])
	var step := k.group(town,"Orchard stone")
	k.cyl(step,Vector3.ZERO,.55,.49,.053,Color("e2b38b"),7).scale=Vector3(1.35,1,.65)
	town.stream.prepare(k,step,stones)
	_inlays(town)

func _clear(town, border: Rect2, planted: Array[Rect2]) -> bool:
	var area := border.grow(ROAD_GAP)
	for plot: Rect2 in town.layout.buildings + planted:
		if area.intersects(plot):
			return false
	for plot: Rect2 in town.reserved_plots:
		# reserve_plot includes a two metre canopy margin around the
		# owner's own path. Test the actual plot against our bed.
		var solid := plot.grow(-1.98)
		if border.intersects(solid):
			return false
	for route in town.layout.roads:
		for i in range(1,route.size()):
			var nearest := Geometry2D.get_closest_point_to_segment(area.get_center(),route[i-1],route[i])
			if nearest.distance_to(nearest.clamp(area.position,area.end))<town.layout.ROAD_WIDTH*.5:
				return false
	for centre: Vector2 in town.layout.PLAZAS:
		if centre.distance_to(centre.clamp(area.position,area.end))<town.layout.PLAZAS[centre]:
			return false
	return true

func _border(root: Node3D, box: bool, tall: bool) -> void:
	if box:
		k.box(root,Vector3.UP*.21,Vector3(BED.x,.42,BED.z),TIMBER)
		k.box(root,Vector3.UP*.42,Vector3(BED.x+.06,.09,BED.z+.06),BRASS)
	for x in [-1.14,0,1.14]:
		k.box(root,Vector3(x,.31,.47),Vector3(.14,.62,.14),TIMBER)
		k.box(root,Vector3(x,.65,.47),Vector3(.18,.072,.18),BRASS)
	if not box:
		for h in [.19,.45]:
			k.box(root,Vector3(0,h,.47),Vector3(2.44,.092,.069),Color("92584a"))
	for i in 8:
		var x := ((i+.5)/8-.5)*2.13
		var p := Vector3(x,.51 if box else rng.randf_range(.24,.46),sin(i*2.4)*.22)
		if tall:
			p.y += maxf(0,.37-.38*absf(x))
		k.ball(root,p,Vector3(.35,.30,.34),FOLIAGE[i%4],7)
		for j in 4:
			var tip := p+Vector3(cos(j*1.57)*.19,rng.randf_range(.12,.33),sin(j*1.57)*.19)
			k.ball(root,tip,Vector3(.19,.19,.18),FOLIAGE[(i+j)%4],5)
			if j%2==1:
				k.ball(root,tip+Vector3.UP*.17,Vector3(.117,.132,.106),BLOOM[(i+j)%2+2] if tall else BLOOM[(i+j)%4],6)
				k.ball(root,tip+Vector3.UP*.28,Vector3.ONE*.052,BRASS,5)

func _inlays(town) -> void:
	var rose := k.group(town,"Lantern Way inlay")
	k.cyl(rose,Vector3.UP*.006,.737,.737,.014,BRASS,24)
	k.cyl(rose,Vector3.UP*.013,.68,.68,.014,GRANITE,24)
	k.star(rose,Vector3.UP*.025,.563,BRASS,8).rotation.x=-PI*.5
	var poses := []
	for p in MEDALLIONS:
		poses.append(Transform3D(Basis.IDENTITY,Vector3(p.x,0,p.y)))
	town.stream.prepare(k,rose,poses)
