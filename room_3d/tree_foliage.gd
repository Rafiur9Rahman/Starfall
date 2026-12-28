extends RefCounted
## Opaque folded leaves, branch fans and root flares. Build a palette of
## indexed pieces once per tree style, then let Kit bake the town colours.
const Kit := preload("res://room_3d/kit.gd")
const BARK := Color("673534")
const ROOT := Color("512c30")
const SHADE := Color("254836")
const FERN := [Color("286942"),Color("549039"),Color("90b63d")]
const NEEDLES := [Color("103f49"),Color("125454"),Color("196956"),Color("238568"),Color("48a674"),Color("85bf73")]
const FIR_TIERS := 5
const FIR_WIDTH := 2.34
const FIR_SKIRT := 2.01
const FIR_LEVEL_GAP := 1.29
const FORKS := 7
const UPPER_CLUMPS := 5
const ROOT_COUNT := 5
const CLUMP_SIDES := 6
const GOLDEN_ANGLE := PI*(3.0-sqrt(5.0))
var paints := {}
var meshes := {}

func _surface(tint: Color) -> SurfaceTool:
	if not paints.has(tint):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		paints[tint] = tool
	return paints[tint]

func _face(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var flip := normal.dot(out)<0
	s.set_normal(-normal if flip else normal)
	s.add_vertex(a)
	s.add_vertex(c if flip else b)
	s.add_vertex(b if flip else c)

func plant(k: Kit, parent: Node3D, at := Vector3.ZERO, scale := 1.0, yaw := 0.0) -> void:
	if meshes.is_empty():
		for tint in paints:
			var surface: SurfaceTool = paints[tint]
			surface.index()
			meshes[tint] = surface.commit()
		paints.clear()
	for tint in meshes:
		var piece := k._piece(parent,at,meshes[tint],tint)
		piece.set_meta(&"wind",true)
		piece.rotation.y = yaw
		piece.scale = Vector3.ONE*scale

static func direction(angle: float) -> Vector3:
	return Vector3(sin(angle),0,cos(angle))

# Crooked taper, with continuous bark around each separate fork.
func limb(a: Vector3, b: Vector3, base: float, tip: float, tint := BARK, sides := 6) -> void:
	var axis := Quaternion(Vector3.UP,(b-a).normalized())
	var s := _surface(tint)
	for i in sides:
		var p: Vector3 = axis*direction(i*TAU/sides)
		var q: Vector3 = axis*direction((i+1)*TAU/sides)
		_face(s,a+p*base,b+p*tip,a+q*base,p+q)
		_face(s,b+p*tip,b+q*tip,a+q*base,p+q)

func trunk(radius: float, height: float, lean: Vector3, roots := true, base := Vector3.ZERO) -> void:
	var ankle := base+Vector3.UP*radius*1.55
	var bend := base+lean*.45+Vector3.UP*height*.54
	limb(base,ankle,radius*1.18,radius*.77,ROOT,8)
	limb(ankle,bend,radius*.77,radius*.68,BARK,8)
	limb(bend,base+lean+Vector3.UP*height,radius*.68,radius*.31,BARK,8)
	if roots:
		for i in ROOT_COUNT:
			var d := direction(i*TAU/ROOT_COUNT+.23*sin(i))
			limb(base.lerp(ankle,.91)+d*radius*.4,base+d*radius*(1.9+.37*cos(i*4.3)),radius*.36,.033,ROOT,4)

# Irregular overlapping crowns. Darker lower facets give depth in the
# unshadowed town renderer without adding a light to each tree.
func tuft(center: Vector3, size: Vector3, yaw: float, tint: Color) -> void:
	var top := center+size*Vector3(.12,.98,.04)
	var bottom := center-size*Vector3(.07,.74,.09)
	var upper := _surface(tint)
	var middle := _surface(tint.darkened(.085))
	var lower := _surface(tint.darkened(.22))
	var rims := PackedVector3Array()
	var caps := PackedVector3Array()
	for i in CLUMP_SIDES:
		var angle := yaw+i*TAU/CLUMP_SIDES
		var radius := 1.0+.115*sin(i*4.1+yaw)
		rims.append(center+size*(direction(angle)*radius+Vector3.UP*(-.24+.16*sin(3.7*i+yaw))))
		caps.append(center+size*(direction(angle+.32)*(.8+.11*cos(i*2.4))+Vector3.UP*(.48+.14*sin(i*3.3))))
	for i in CLUMP_SIDES:
		var j := (i+1)%CLUMP_SIDES
		_face(upper,caps[i],top,caps[j],Vector3.UP)
		_face(middle,rims[i],caps[i],caps[j],rims[i]-center)
		_face(middle,rims[i],caps[j],rims[j],rims[j]-center)
		_face(lower,rims[i],rims[j],bottom,Vector3.DOWN)

# A folded diamond leaf reads from either side of the path.
func leaf(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var axis := (b-a).normalized()
	var lateral := axis.cross(Vector3.UP).normalized()
	var face := lateral.cross(axis)
	var midpoint := a.lerp(b,.46)
	var ridge := midpoint+face*width*.44
	var s := _surface(tint)
	var underside := _surface(tint.darkened(.14))
	for side: int in [-1,1]:
		var edge := midpoint+lateral*(width*side)
		_face(s,a,ridge,edge,face)
		_face(s,ridge,b,edge,face)
		_face(underside,a,b,edge,-face)

func spray(at: Vector3, angle: float, length: float, tint: Color, lift := .38) -> void:
	for i in [-1,0,1]:
		var d := direction(angle+i*.8)
		leaf(at,at+(d+Vector3.UP*(lift-.22*absf(i)))*length*(1-.18*absf(i)),length*.23,tint)

func ground(radius: float, flower: Color, patches := 5) -> void:
	var shade := _surface(SHADE)
	var center := Vector3.UP*.018
	for i in 9:
		var r := radius*2.12
		_face(shade,center,center+direction(i*TAU/9)*r,center+direction((i+1)*TAU/9)*r,Vector3.UP)
	for i in patches:
		var angle := i*GOLDEN_ANGLE
		var clump := direction(angle)*(radius*(1.22+1.14*absf(sin(i*3.9))))
		var length := radius*(1.47+.38*sin(i*8.1))
		spray(clump,angle,length,FERN[0],.72)
		spray(clump,angle+1.1,length*.76,FERN[1],1.37)
		if i%2==0:
			spray(clump,angle-.65,length*.64,FERN[2],1.18)
			var bud := clump+direction(angle)*length*.44+Vector3.UP*length*.94
			limb(clump,bud,.018,.012,FERN[1],3)
			tuft(bud,Vector3(.098,.084,.103),angle,flower)
		else:
			tuft(clump*.81+Vector3.UP*.126,Vector3(.46,.265,.32),-angle,FERN[0])
			spray(clump*1.45,angle+.19,.39,FERN[1],.63)

# Small meadow patches for spaces between trees along the forest path.
func undergrowth() -> void:
	const BLOOMS := [Color("ffcc5b"),Color("fff4ca"),Color("e6a4cc")]
	for i in 9:
		var angle := i*GOLDEN_ANGLE
		var center := direction(angle)*sqrt(i)*.43
		var size := .36+.13*cos(i*4.32)
		if i<4:
			tuft(center+Vector3.UP*size*.57,Vector3(1.43,.91,1.22)*size,angle,FERN[i%2])
		spray(center,angle,size,FERN[1],.83)
		spray(center,angle+.91,size*.88,FERN[2],1.16)
		if i%3==1:
			for j in 3:
				var start := center+direction(2.1*j)*.15
				var bud := start+direction(angle+j)*.14+Vector3.UP*(size+.14+.1*sin(j+angle))
				limb(start,bud,.018,.014,FERN[0],3)
				tuft(bud,Vector3(.078,.088,.073),angle,BLOOMS[i/3])

# Fruit and foliage share the same branch even when the crown changes.
static func branch_tip(i: int, base: float, spread: float, depth: float, phase: float) -> Vector3:
	var d := direction(i*TAU/FORKS+phase)
	return d*spread*(.56+.07*sin(i*2.3))+Vector3.UP*(base+depth*(.59+.10*cos(i*3.4+phase)))

func broadleaf(palette: Array, base: float, spread: float, depth: float, phase: float) -> void:
	# Keep the skirt high over pedestrian lanes. Small folded leaves catch
	# the light around the rim instead of enlarging the whole canopy.
	var foot := Vector3.UP*base
	var hub := foot+Vector3.UP*depth*.55
	var offset := direction(phase)*spread*.16
	for i in FORKS:
		var angle := i*TAU/FORKS+phase
		var d := direction(angle)
		var elbow := foot+d*spread*.32+Vector3.UP*depth*(.29+.08*cos(i*2.6))
		var end := branch_tip(i,base,spread,depth,phase)
		limb(foot-Vector3.UP*.12,elbow,spread*.067,spread*.046)
		limb(elbow,end,spread*.05,spread*.027)
		tuft(end,Vector3(spread*.51,depth*.33,spread*.46),angle,palette[i%2])
		var rim := end+d*spread*.265+Vector3.UP*depth*(.12+.06*sin(i))
		tuft(rim,Vector3(spread*.29,depth*.19,spread*.26),-angle,palette[1+i%2])
		spray(rim+d*spread*.18,angle+.15,spread*.178,palette[2+i%2],-.35)
		var side := direction(angle+PI*.5)
		var sprig := end+d*spread*.36+side*spread*.25
		tuft(sprig,Vector3(spread*.205,depth*.14,spread*.2),angle,palette[1+i%2])
		spray(sprig+d*spread*.12,angle+.66,spread*.18,palette[2],.32)
		spray(end+d*spread*.32-Vector3.UP*depth*.14,angle-.51,spread*.161,palette[1+i%2],-.62)
	for i in UPPER_CLUMPS:
		var angle := i*TAU/UPPER_CLUMPS+phase+.53
		var d := direction(angle)
		var top := hub+offset+d*spread*.37+Vector3.UP*depth*(.31+.084*sin(i*2.48))
		tuft(top,Vector3(spread*.48,depth*.29,spread*.45),angle,palette[2])
		tuft(top+d*spread*.28+Vector3.UP*depth*.095,Vector3(spread*.24,depth*.155,spread*.24),angle,palette[3])
		spray(top+d*spread*.43+Vector3.UP*depth*.11,angle,spread*.18,palette[3])
	tuft(hub+offset+Vector3.UP*depth*.51,Vector3(spread*.55,depth*.29,spread*.56),phase,palette[3])

func pine(full := true, first_tier := 0) -> void:
	trunk(.43,3.75,Vector3(.09,0,.03),full)
	if full:
		ground(.43,Color("e5b5e9"),4)
	# Stagger five tiers of boughs with an irregular, drooping outer edge.
	for tier in range(first_tier,FIR_TIERS):
		var n := 9-tier
		var width := FIR_WIDTH-.36*tier
		var level := Vector3.UP*(FIR_SKIRT+tier*FIR_LEVEL_GAP)
		var high := level+Vector3.UP*(2.76-tier*.17)
		var low := level+Vector3.UP*.05
		var dark := _surface(NEEDLES[tier].darkened(.18))
		var base := _surface(NEEDLES[tier])
		var sun := _surface(NEEDLES[tier+1])
		for i in n:
			var angle := (i+.43*tier)*TAU/n
			var d := direction(angle)
			var span := PI/n
			var l := level+direction(angle-span)*width*.71+Vector3.UP*.26
			var r := level+direction(angle+span)*width*.71+Vector3.UP*.26
			var end := level+d*width*(1.04+.1*sin(i*8.7+tier))+Vector3.DOWN*(.17+.21*cos(i*2.16+tier))
			var ridge := high.lerp(end,.59)+d*width*.17
			_face(base,high,l,ridge,d)
			_face(sun if i%3==0 else base,high,ridge,r,d)
			_face(base,l,end,ridge,d)
			_face(sun if i%2==0 else base,ridge,end,r,d)
			_face(dark,l,end,low,Vector3.DOWN)
			_face(dark,r,end,low,Vector3.DOWN)
			if full and i%2==0 and tier<3:
				limb(level-Vector3.UP*.57,level+d*width*.79,.086,.028,BARK,4)
				spray(ridge.lerp(end,.58),angle,.505,NEEDLES[tier+1],-.56)
