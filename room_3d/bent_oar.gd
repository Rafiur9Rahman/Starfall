extends RefCounted
## One pattern appears on the working brass dial, the museum exhibit and
## Nico’s wall. Coordinates are in the plane of a 440-unit diameter dial.
const STARS := [
	Vector2(-72,-179),Vector2(-139,-159),Vector2(-152,-85),Vector2(-88,-101),
	Vector2(-42,-49),Vector2(0,0),Vector2(55,32),Vector2(112,65),Vector2(174,101)]
const LINES := [[0,1],[1,2],[2,3],[0,3],[3,4],[4,5],[5,6],[6,7],[7,8]]
const RINGS := [2,2,2,1,0,-1,0,1,2]
const GUIDE := [4,3,1]
const RADIUS := [65,131,200]
const STEPS := 12
const ANGLE := TAU/STEPS
const SEED := [-2,3,-4]
const CHAMPAGNE := Color("ffeab2")
const FIREFLY := Color("88f4f3")
const GLOW := Color("fccc76")

static func paint(k, node: Node3D, radius: float, blue := false) -> void:
	var brass: Material = k.mat(FIREFLY if blue else GLOW,.14,.83)
	var light: Material = k.mat(CHAMPAGNE,.12,1.72)
	var scale := radius/200
	var offset := Vector3(0,.14*radius,0)
	for link in LINES:
		var a: Vector2 = STARS[link[0]]
		var b: Vector2 = STARS[link[1]]
		k.rod(node,Vector3(a.x,-a.y,0)*scale-offset,Vector3(b.x,-b.y,0)*scale-offset,.011*radius,brass,6)
	for i in STARS.size():
		var p: Vector2 = STARS[i]
		k.star(node,Vector3(p.x,-p.y,2)*scale-offset,radius*(.128 if i in GUIDE or i==8 else .077),light)
	k.batch(node)
