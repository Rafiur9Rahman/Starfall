extends RefCounted
## Rain gear is cosmetic. It follows the free hand after the walking pose,
## but the shaft stays upright when the traveller leans or pumps an arm.
const PANELS := 10
const RADIUS := .78
const SHAFT := 1.39
const DROP := .34
const SCALLOP := .085
const TILT := Vector3(-.11,0,-.15)
const SHOULDER := Vector3(-.41,0,-.37)
const BEND := -1.44
const GOLD := Color("ffcd76")
const CLOTH := [Color("6341ac"),Color("188b84"),Color("c34d59"),Color("3867b5"),Color("b26534")]
const HEM := .94
const RINGS := [.0,.31,.64,.84,HEM,1.0]
static var _styles := {}
var shade: MeshInstance3D
var open := false

# The first shower can open a whole street of umbrellas on the same
# tick. Fit one shared canopy of each dye while the scenery loads.
func prepare(parent: Node3D, kit) -> ArrayMesh:
	for index in CLOTH.size():
		if not _styles.has(index):
			_styles[index] = _make(parent,kit,CLOTH[index])
	return _styles[0]

func set_open(model: Node3D, kit, wet: bool, style: int) -> void:
	if wet==open:
		return
	open = wet
	if open and not shade:
		var index := posmod(style,CLOTH.size())
		if not _styles.has(index):
			_styles[index] = _make(model,kit,CLOTH[index])
		shade = kit._piece(model,Vector3.ZERO,_styles[index],null)
		shade.name = "Starshade"
		shade.rotation = TILT
	if wet:
		hold(model,model._arms[0],model._elbows[0],model.WRIST)
	shade.visible = wet

func hold(model: Node3D, shoulder: Node3D, elbow: Node3D, wrist: float) -> void:
	shoulder.rotation = SHOULDER
	elbow.rotation.x = BEND
	shade.position = model.to_local(elbow.to_global(Vector3.DOWN*wrist))

func _point(panel: int, u: float, v: float) -> Vector3:
	var angle := TAU*(panel+u)/PANELS
	var sag := SCALLOP*v*v*v*absf(2*u-1.0)
	return Vector3(sin(angle)*RADIUS*v,SHAFT-DROP*v*v-sag,cos(angle)*RADIUS*v)

func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	st.set_normal(normal)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func _make(model: Node3D, k, cloth: Color) -> ArrayMesh:
	var frame: Node3D = k.group(model,"Umbrella frame")
	var tip := Vector3.UP*SHAFT
	k.rod(frame,Vector3.DOWN*.13,tip+Vector3.UP*.065,.019,Color("61352e"))
	k.rod(frame,Vector3.DOWN*.12,Vector3.UP*.092,.032,GOLD)
	k.ball(frame,tip+Vector3.UP*.046,Vector3(.053,.072,.053),GOLD)
	k.cyl(frame,tip,.109,.05,.049,GOLD)
	var previous := Vector3.DOWN*.115
	for i in range(1,7):
		var angle := PI*i/6.0
		var end := Vector3(0,-.115-.061*sin(angle),.061*(1-cos(angle)))
		k.rod(frame,previous,end,.021,GOLD)
		previous = end
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in PANELS:
		var dye := cloth.lightened(.22) if p%2 else cloth
		for i in range(1,RINGS.size()):
			var v: float = RINGS[i-1]
			var w: float = RINGS[i]
			for u in [0.0,.5]:
				var a := _point(p,u,v)
				var b := _point(p,u+.5,v)
				var c := _point(p,u+.5,w)
				var d := _point(p,u,w)
				st.set_color(GOLD if v>=HEM else dye)
				if v>0:
					_face(st,a,b,c)
				_face(st,a,c,d)
		# A stitched four-point star on every other gore.
		if p%2==0:
			st.set_color(GOLD)
			var center := _point(p,.5,.68)+Vector3.UP*.016
			for side in [-1,1]:
				var wing := _point(p,.5+side*.21,.68)+Vector3.UP*.016
				for direction in [-1,1]:
					var end := _point(p,.5,.68+direction*.155)+Vector3.UP*.016
					var corner := _point(p,.5+side*.062,.68+direction*.046)+Vector3.UP*.016
					_face(st,center,wing,corner)
					_face(st,center,corner,end)
		k.ball(frame,_point(p,0,1),Vector3.ONE*.029,GOLD,6)
		k.rod(frame,tip-Vector3.UP*.34,_point(p,0,.65)-Vector3.UP*.017,.009,GOLD,5)
	var mesh: ArrayMesh = k.town_mesh(frame)
	frame.free()
	var fabric := StandardMaterial3D.new()
	fabric.vertex_color_use_as_albedo = true
	fabric.vertex_color_is_srgb = true
	fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	fabric.emission_enabled = true
	fabric.emission = cloth
	fabric.emission_energy_multiplier = .13
	st.set_material(fabric)
	return st.commit(mesh)
