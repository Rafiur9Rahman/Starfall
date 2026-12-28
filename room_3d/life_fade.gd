extends RefCounted
## GeometryInstance3D.transparency is ignored by Compatibility. Give each
## visible traveller their own temporary set of translucent materials through
## the outer six metres or when blocking the lens. Never change the
## shared Kit paints or ArrayMeshes.
const OVERRIDE := -1
const INNER := .83
const OUTER := 1.43
const EYE_CLEARANCE := .62
const NEAR_LENS := 2.2
const HEAD := Vector3(0,1.17,0)
const HEAD_RADII := Vector3(.46,.61,.46)
var _pieces := []
var _paints := {}
var _fraction := 0.

# Closest distance to the camera line in ellipsoid units. A soft
# edge follows the stick in either direction without steering the lens.
static func cover(eye:Vector3,head:Vector3,centre:Vector3,radii:Vector3) -> float:
	if head.distance_squared_to(eye)<=EYE_CLEARANCE*EYE_CLEARANCE:
		return 0.
	var a := (eye-centre)/radii
	var b := (head.move_toward(eye,EYE_CLEARANCE)-centre)/radii
	var nearest := Geometry3D.get_closest_point_to_segment(Vector3.ZERO,a,b)
	return 1.-smoothstep(INNER,OUTER,nearest.length())

static func aim(town) -> Vector3:
	var ride = town.life.room.ride
	var height:float = town.sight.EYE+ride.blend*ride.CAMERA_LIFT
	return town.player.global_position+Vector3.UP*height

# Somebody at your shoulder stays visible. Only a passer directly in
# front of the lens can obscure the player from the other side of a cart.
static func foreground(town,point:Vector3,dist:float) -> float:
	if dist<=town.TALK_RADIUS or dist>town.life.room.orbit.MAX_DISTANCE+town.LABEL_MIN_DEPTH:
		return 0.
	var far:float = smoothstep(town.TALK_RADIUS,town.TALK_RADIUS+EYE_CLEARANCE,dist)
	return far*obstruction(town,point)

# In a narrow lane a fixed shopkeeper can also be between the player
# and a camera pushed forward by the wall, even at talking distance.
static func obstruction(town,point:Vector3) -> float:
	var lens:Camera3D = town.get_viewport().get_camera_3d()
	if not lens:
		return 0.
	var centre := point+HEAD
	var gap := centre.distance_to(lens.global_position)
	if gap>=town.LABEL_MIN_DEPTH:
		return 0.
	var near:float = 1.-smoothstep(NEAR_LENS,town.LABEL_MIN_DEPTH,gap)
	return near*cover(lens.global_position,aim(town),centre,HEAD_RADII)

static func translucent(original:StandardMaterial3D) -> StandardMaterial3D:
	var local := original.duplicate() as StandardMaterial3D
	if original.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
		local.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return local

func _paint(original:StandardMaterial3D) -> StandardMaterial3D:
	if not _paints.has(original):
		_paints[original] = translucent(original)
	return _paints[original]

func _prepare(root:Node3D) -> void:
	for piece:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if piece.material_override is StandardMaterial3D:
			_pieces.append([piece,OVERRIDE,piece.material_override])
			piece.material_override = _paint(piece.material_override)
		elif not piece.material_override and piece.mesh:
			for i in piece.mesh.get_surface_count():
				var paint := piece.get_active_material(i) as StandardMaterial3D
				if paint:
					_pieces.append([piece,i,piece.get_surface_override_material(i)])
					piece.set_surface_override_material(i,_paint(paint))

func restore() -> void:
	for entry in _pieces:
		var piece:MeshInstance3D = entry[0]
		if not is_instance_valid(piece):
			continue
		if entry[1]==OVERRIDE:
			piece.material_override = entry[2]
		else:
			piece.set_surface_override_material(entry[1],entry[2])
	_pieces.clear()
	_paints.clear()
	_fraction = 0.

func apply(root:Node3D,amount:float) -> void:
	if is_equal_approx(_fraction,amount):
		return
	if is_zero_approx(amount):
		restore()
		return
	if _pieces.is_empty():
		_prepare(root)
	_fraction = amount
	for original:StandardMaterial3D in _paints:
		var faded:StandardMaterial3D = _paints[original]
		faded.albedo_color.a = original.albedo_color.a*(1.-amount)
