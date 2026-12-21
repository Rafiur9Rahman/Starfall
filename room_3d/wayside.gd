extends RefCounted
## Surveyed pull-offs on the eight long land routes. The map pin is the
## entrance on the verge. The bench and fruit flank it outside the kerb.
const K := preload("res://room_3d/kingdom.gd")
const Kit := preload("res://room_3d/kit.gd")
const LOWLAND := 0
const ALPINE := 1
const SHOULDER := 8.35
const PIN_OFFSET := 2.45
const TREE_GAP := 3.9
const LAMP_OFFSET := 2.36
const STONE := Color("57475c")
const AQUA := Color("82ecde")
const INK := Color("156559")
# Segment, metres along it, side of travel, climate.
const SPECS := [
	Vector4(4,40,1,LOWLAND),Vector4(10,32,-1,LOWLAND),
	Vector4(7,52,-1,ALPINE),Vector4(6,34,-1,ALPINE),
	Vector4(7,86,1,LOWLAND),Vector4(6,14,-1,LOWLAND),
	Vector4(5,30,-1,LOWLAND),Vector4(5,46,-1,LOWLAND)]
const STOPS := ["Bellwood Rest","Foxglove Bend","Copper Lookout","Snowcap Rest",
	"Reedwater","Pier Orchard","Copperbend","Kingsway Grove"]
const REACH := 13.

static func direction(i:int) -> Vector2:
	var j := int(SPECS[i].x)
	var a:Vector2 = K.HIGHWAYS[i][j-1]
	return a.direction_to(K.HIGHWAYS[i][j])

static func away(i:int) -> Vector2:
	return direction(i).orthogonal()*SPECS[i].z

static func seat(i:int) -> Vector2:
	var start:Vector2 = K.HIGHWAYS[i][int(SPECS[i].x)-1]
	return start+direction(i)*SPECS[i].y+away(i)*SHOULDER

static func waypoint(i:int) -> Vector2:
	return seat(i)-away(i)*PIN_OFFSET

static func nearby(at:Vector2) -> int:
	for i in STOPS.size():
		if at.distance_squared_to(waypoint(i))<REACH*REACH:
			return i
	return -1

static func build(town) -> void:
	var k:Kit = town.kit
	var lights := k.group(town,"Wayside lantern")
	var poses := []
	for i in STOPS.size():
		var forward := -away(i)
		var pos := seat(i)
		var yaw := atan2(forward.x,forward.y)
		town._bench(pos,yaw)
		var at := K.ground(pos+direction(i)*LAMP_OFFSET+away(i)*.88)
		town._block(town,Vector3(.54,3.74,.54),true).position = at
		poses.append(Transform3D(Basis(Vector3.UP,yaw),at))
	k.cyl(lights,Vector3.UP*.25,.39,.27,.98,STONE,8)
	k.cyl(lights,Vector3.UP*1.68,.14,.109,2.21,Kit.DARK,8)
	for h in [.77,2.54,3.42]:
		k.cyl(lights,Vector3.UP*h,.28,.31,.12,Kit.BRASS,7)
	k.cyl(lights,Vector3.UP*2.98,.32,.31,.78,k.lantern(AQUA,1.48),6)
	k.cyl(lights,Vector3.UP*3.66,.52,.02,.51,INK,7)
	k.box(lights,Vector3(0,1.87,.16),Vector3(1.04,.91,.14),INK,.073)
	# A bench pictogram faces the road.
	for h in [1.81,2.03]:
		k.box(lights,Vector3(0,h,.25),Vector3(.75,.106,.045),Kit.CREAM)
	for x in [-.251,.251]:
		k.box(lights,Vector3(x,1.68,.25),Vector3(.09,.216,.045),Kit.CREAM)
	town.stream.prepare(k,lights,poses)
