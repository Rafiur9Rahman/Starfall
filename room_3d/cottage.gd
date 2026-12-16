extends RefCounted
## A 7.8 × 6 m cottage facing +Z. Leave 15 cm on every side for trim.
const WALL := Vector3(7.5,4.72,5.7)
const LEDGE := 2.51
const BAY := 2.34
const TIMBER := Color("48283b")
const COPPER := Color("c3794b")
const STONE := Color("715066")
const SHADE := Color("514664")
const LEAVES := Color("357965")
const TILE_ROWS := 5
# Plaster, tiles, ridge, gable rise and chimney location.
const STYLES := [
	[Color("efaf7e"),Color("a43c49"),Color("d75d43"),2.12,Vector2(-2.36,-1.4)],
	[Color("bdc0da"),Color("3d457d"),Color("6375aa"),2.82,Vector2(2.18,.94)],
	[Color("f0c891"),Color("216065"),Color("398785"),2.49,Vector2(-1.64,1.35)]
]

func build(k, root: Node3D, variant: int) -> void:
	var style: Array = STYLES[posmod(variant,STYLES.size())]
	var glow = k.lantern(Color("ffbd64"),.74,true)
	var lit_side := 1 if variant%2==0 else -1
	k.box(root,Vector3.UP*WALL.y*.5,WALL,style[0])
	for band in [[.19,.38,.25,STONE],[.42,.09,.19,TIMBER],[LEDGE,.22,.23,TIMBER],
			[LEDGE+.06,.052,.27,COPPER],[WALL.y-.08,.19,.22,TIMBER]]:
		k.box(root,Vector3(0,band[0],0),Vector3(WALL.x+band[2],band[1],WALL.z+band[2]),band[3])
	for side in [-1,1]:
		for end in [-1,1]:
			k.box(root,Vector3(side*3.7,WALL.y*.5,end*2.8),Vector3(.26,WALL.y,.26),TIMBER)
		k.box(root,Vector3(side*1.11,WALL.y*.5,0),Vector3(.16,WALL.y,5.82),TIMBER)
		k.box(root,Vector3(side*3.43,3,0),Vector3(.13,1.34,5.8),TIMBER).rotation.z=side*.62
		k.box(root,Vector3(0,3,side*2.51),Vector3(7.6,1.34,.13),TIMBER).rotation.x=-side*.62
		_window(k,root,side*BAY,1.43,glow)
		_window(k,root,side*BAY,3.61,glow if side==lit_side else SHADE)
		_window(k,root,side*1.36,1.43,glow if side!=lit_side else SHADE,true)
		_window(k,root,side*1.36,3.61,glow if side==lit_side else SHADE,true)
		k.box(root,Vector3(side*BAY,.72,0),Vector3(1.39,.19,5.96),TIMBER)
		k.box(root,Vector3(side*BAY,.86,0),Vector3(1.31,.16,5.98),LEAVES)
		for i in [-1,0,1]:
			k.box(root,Vector3(side*BAY+i*.42,.94,0),Vector3(.15,.15,6),k.GOLD if i else style[2]).rotation.z=PI*.25
	k.box(root,Vector3(0,WALL.y*.5,0),Vector3(7.62,WALL.y,.18),TIMBER)
	_window(k,root,0,3.61,SHADE if variant%3==2 else glow)
	k.box(root,Vector3(0,1.21,0),Vector3(1.83,2.42,5.83),TIMBER)
	k.box(root,Vector3(0,1.15,0),Vector3(1.49,2.3,5.91),style[1])
	k.box(root,Vector3(0,1.64,0),Vector3(.81,.81,5.94),TIMBER).rotation.z=PI*.25
	k.box(root,Vector3(0,1.64,0),Vector3(.57,.57,5.97),glow).rotation.z=PI*.25
	k.box(root,Vector3(.52,.98,0),Vector3(.13,.14,6),k.GOLD)
	k.box(root,Vector3(0,.56,0),Vector3(1.22,.64,5.95),style[2])
	_roof(k,root,style,glow)

func _window(k, root: Node3D, x: float, y: float, glass, end_wall := false) -> void:
	# One mullion spans both opposing faces. The middle is inside the house.
	var depth := WALL.x if end_wall else WALL.z
	var turn := PI*.5 if end_wall else 0.0
	for part in [[0,1.4,1.67,.05,TIMBER],[0,1.14,1.44,.1,glass],
			[0,.085,1.48,.16,TIMBER],[.17,1.16,.081,.17,TIMBER],[-.8,1.57,.12,.29,COPPER]]:
		var centre := Vector3(x,y+part[0],0).rotated(Vector3.UP,turn)
		k.box(root,centre,Vector3(part[1],part[2],depth+part[3]),part[4]).rotation.y=turn

func _roof(k, root: Node3D, style: Array, glow) -> void:
	var rise: float = style[3]
	var peak := WALL.y+rise
	var gable := PrismMesh.new()
	gable.size = Vector3(WALL.x,rise,WALL.z)
	k._piece(root,Vector3.UP*(WALL.y+rise*.5),gable,style[0])
	k.box(root,Vector3.UP*(WALL.y+rise*.5),Vector3(.18,rise,5.81),TIMBER)
	var eye := Vector3.UP*(WALL.y+rise*.38)
	k.box(root,eye,Vector3(1.04,1.04,5.87),TIMBER).rotation.z=PI*.25
	k.box(root,eye,Vector3(.75,.75,5.93),glow).rotation.z=PI*.25
	k.box(root,eye,Vector3(.07,1.08,5.96),TIMBER)
	k.box(root,eye,Vector3(1.08,.07,5.97),TIMBER)
	for side in [-1,1]:
		var slope := Vector3(side*WALL.x*.5,-rise,0)
		var pitch: float = -side*atan2(rise,WALL.x*.5)
		var middle := Vector3.UP*peak+slope*.5
		k.box(root,middle,Vector3(slope.length()+.12,.2,6),TIMBER).rotation.z=pitch
		k.box(root,middle+Vector3.UP*.14,Vector3(slope.length()+.08,.17,5.93),style[1]).rotation.z=pitch
		for i in range(1,TILE_ROWS+1):
			var seam := Vector3.UP*(peak+.255)+slope*float(i)/TILE_ROWS
			k.box(root,seam,Vector3(.092,.07,5.95),style[2]).rotation.z=pitch
	k.box(root,Vector3.UP*(peak+.24),Vector3(.31,.28,6),style[2])
	var flue: Vector2 = style[4]
	k.box(root,Vector3(flue.x,peak-.97,flue.y),Vector3(.8,2.43,.77),STONE)
	k.box(root,Vector3(flue.x,peak+.04,flue.y),Vector3(.86,.1,.82),TIMBER)
	k.box(root,Vector3(flue.x,peak+.24,flue.y),Vector3(.99,.21,.94),COPPER)
	k.box(root,Vector3(flue.x,peak+.36,flue.y),Vector3(.61,.04,.57),TIMBER)
