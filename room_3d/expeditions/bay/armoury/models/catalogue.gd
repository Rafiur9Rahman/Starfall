extends RefCounted
## These PackedScenes share immutable geometry. Pose, charge indicators,
## arrows and dissolve materials belong to the individual wielder.
const FITTINGS := [
	[preload("res://room_3d/armoury/models/sawtide.scn"),
	preload("res://room_3d/armoury/models/forgefall.scn"),
	preload("res://room_3d/armoury/models/daybreak.scn")],
	[preload("res://room_3d/armoury/models/rosebriar.scn"),
	preload("res://room_3d/armoury/models/windkite.scn"),
	preload("res://room_3d/armoury/models/forklight.scn")],
	[preload("res://room_3d/expeditions/bay/armoury/models/pearlsong.scn"),
	preload("res://room_3d/expeditions/bay/armoury/models/apiary.scn"),
	preload("res://room_3d/expeditions/bay/armoury/models/northstar.scn")],
]
const INK := [
	[Color("35e9dd"),Color("ff7829"),Color("ff8eca")],
	[Color("ff578d"),Color("ffab36"),Color("5cdcff")],
	[Color("70faff"),Color("ffbf32"),Color("87adff")],
]
# The centre of the working face of each blade for edge contact tests.
# Sawtide uses the convex edge at the widest section, opposite its teeth.
const EDGES := [Vector3(.0864,.8445,0.),Vector3(.135,.946,0.),Vector3(.064,.948,0.)]

static func make(parent:Node3D,kind:int,index:int) -> Node3D:
	var weapon:Node3D=FITTINGS[kind][index-1].instantiate()
	weapon.set_meta(&"armoury_ink",INK[kind][index-1])
	parent.add_child(weapon)
	return weapon
