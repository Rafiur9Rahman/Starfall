extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## Item Box weave for fitted swords and staves.
## play() follows select(). tick() follows the final hand and haft pose.
## The native bow forms on its authored track and is left untouched.
const WEAVE := preload("res://room_3d/expeditions/shared/item_formation.gdshader")
const STEEL := preload("res://room_3d/expeditions/shared/lightning/steel.gdshader")
const THREAD := preload("res://room_3d/expeditions/shared/lightning/lumen.gd")
const SECONDS := .46
const CLEARANCE := .184
const STAFF := Color("b567ff")
const THUNDER := Color("168aff")
const CINDER := Color("ff7730")
const TURNS := 1.18
const STEPS := 18

var _gear := -1
var _forged := false
var _age := .0
var _weapon: Node3D
var _parts: Array[MeshInstance3D] = []
var _original: Array[Material] = []
var _woven: Array[ShaderMaterial] = []
var _steel: ShaderMaterial
var _silver: ShaderMaterial
var _current: Node3D
var _had_current := false
var _thread: THREAD
var _colour: Color
var _grip := Vector3.ZERO
var _length := Vector2.ZERO
var _staff := false

func is_active() -> bool:
	return _gear >= 0

func reset() -> void:
	# Someone else may already have unequipped this rig or taken ownership
	# of a part's override. Restore only what this instance still owns.
	for i in _parts.size():
		var mesh := _parts[i]
		if is_instance_valid(mesh) and mesh.material_override == _woven[i]:
			mesh.material_override = _original[i]
	_parts.clear()
	_original.clear()
	_woven.clear()
	if is_instance_valid(_thread):
		_thread.hide()
		_thread.queue_free()
	if is_instance_valid(_current):
		_current.visible = _had_current
	_thread = null
	_current = null
	_steel = null
	_silver = null
	_weapon = null
	_gear = -1
	_age = .0

func play(fighter) -> void:
	reset()
	if fighter.gear != fighter.SWORD and fighter.gear != fighter.STAFF:
		return
	_gear = fighter.gear
	_staff = _gear == fighter.STAFF
	_forged = fighter.has_grozabrand()
	_colour = STAFF if _staff else THUNDER if _forged else CINDER

func _fit(root: Node3D, local: Transform3D) -> void:
	for item in root.get_children():
		if not item is Node3D: continue
		var piece: Transform3D = local * item.transform
		_fit(item, piece)
		if not item is MeshInstance3D: continue
		var mat = item.material_override
		var forged: bool = _forged and mat is ShaderMaterial and mat.shader == STEEL
		if not forged and not mat is StandardMaterial3D: continue
		var weave := ShaderMaterial.new()
		weave.shader = WEAVE
		weave.set_shader_parameter("spark", _colour)
		weave.set_shader_parameter("to_grip", piece)
		weave.set_shader_parameter("forged", forged)
		if forged:
			_steel = mat
			_silver = weave
		else:
			weave.set_shader_parameter("pigment", mat.albedo_color)
			weave.set_shader_parameter("vertex_paint", mat.vertex_color_use_as_albedo)
			weave.set_shader_parameter("unlit_inlay", mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED)
			weave.set_shader_parameter("warmth", mat.emission_energy_multiplier if mat.emission_enabled else 0.)
			weave.set_shader_parameter("metal", mat.metallic)
			weave.set_shader_parameter("gloss", mat.roughness)
		var bounds: AABB = piece * item.get_aabb()
		_length.x = maxf(_length.x, bounds.end.y)
		_length.y = maxf(_length.y, -bounds.position.y)
		_parts.append(item)
		_original.append(mat)
		_woven.append(weave)
		item.material_override = weave

func _bind(rig, fx) -> void:
	_weapon = rig.weapon
	_colour = _weapon.get_meta(&"armoury_ink", _colour)
	# The mounted model moves the lower fitting and scales the staff.
	# Measure this particular weapon once, in its own hand socket.
	_grip = Vector3.UP * _weapon.to_local(rig.grip.global_position).y
	_length = Vector2.ZERO
	_fit(_weapon, Transform3D(Basis.IDENTITY, -_grip))
	if _forged:
		_current = _weapon.current
		_had_current = _current.visible
		_current.hide()
	if fx and fx.enabled:
		_thread = THREAD.new()
		_weapon.add_child(_thread)
		_thread.position = _grip

func tick(fighter, fx, dt: float) -> void:
	if _gear < 0: return
	if not is_instance_valid(fighter) or fighter.gear != _gear or _forged != fighter.has_grozabrand():
		reset()
		return
	var rig = fighter.rig
	if not rig or rig.kind != _gear or not is_instance_valid(rig.weapon) or rig.weapon.is_queued_for_deletion():
		reset()
		return
	if _weapon == null and _parts.is_empty():
		_bind(rig, fx)
	elif not is_instance_valid(_weapon) or _weapon != rig.weapon:
		reset()
		return

	_age += maxf(0., dt)
	# Starting an attack never waits for the cosmetic. Finish before the
	# first cutting frame or the spell's bright charge at the crystal.
	if fighter.state == fighter.State.STRIKE or fighter.state == fighter.State.DRAW:
		var end_frame: float = 33. if _staff else fighter.ACTIVE[0].x-1.
		_age = maxf(_age, SECONDS * smoothstep(fighter.REST[_gear], end_frame, fighter.frame))
	if _age >= SECONDS or (fighter.arts and fighter.arts.busy):
		reset()
		return
	var t := _age / SECONDS
	var rise := smoothstep(.03, .88, t)
	var fall := smoothstep(.03, .69 if _staff else .45, t)
	var front := (_length + Vector2.ONE*CLEARANCE)*Vector2(rise,fall)
	for mat in _woven:
		mat.set_shader_parameter("front", front)
	if _silver:
		var charge = _steel.get_shader_parameter("charge")
		var gleam = _steel.get_shader_parameter("gleam")
		_silver.set_shader_parameter("steel_light", Vector2(charge if charge != null else 0., gleam if gleam != null else 0.))
	if not _thread: return
	var wet: bool = "motion" in fighter.actor and fighter.actor.motion.depth >= .64
	_thread.visible = _weapon.is_visible_in_tree() and not wet
	if not _thread.visible: return
	_thread.begin(fx.cam, true)
	_emit(t, front)
	_thread.end()

# One additive batch follows the weapon through turns and banks. The two
# threads meet at the leading edge. The heel gets a smaller answering curl.
func _emit(t: float, front: Vector2) -> void:
	var calm := TrialPrefs.reduced_motion
	var power := .45 if calm else 1.
	var flash := smoothstep(.0,.11,t)*(1.-smoothstep(.11,.41,t))
	_thread.halo(Vector3.ZERO,.52,Color(_colour,flash*.87*power))
	_thread.star(Vector3.ZERO,.157*flash*power,_colour,.5)
	for end in 2:
		var sign_y := 1. if end == 0 else -1.
		var head := minf(_length[end], front[end])
		var fade := 1.-smoothstep(_length[end],_length[end]+CLEARANCE,front[end])
		if fade <= .001 or head <= .001: continue
		var pos := Vector3.UP*head*sign_y
		var size := 1. if end == 0 else .65
		var width := .13 if _staff else .157
		var flare := smoothstep(.4,.94,head) if _staff and end == 0 else 0.
		var radius := (width+flare*.115)*size
		var energy := fade * power
		_thread.halo(pos,size*.44,Color(_colour,energy*.812))
		_thread.star(pos,.107*energy*size,_colour,PI*.25)
		for index in 2:
			var path := []
			for j in STEPS+1:
				var u := float(j)/STEPS
				var a := TAU*(u*TURNS - t*.82) + PI*index
				var r := radius*(.18+.82*sin(PI*pow(u,.76)))
				var side := Vector3(cos(a),0.,sin(a))
				path.append(pos*(1.-u*.87)+side*r)
			_thread.line(path,.042*size,Color(_colour,.79*energy),.14,.77)
			_thread.line(path,.105*size,Color(_colour,.18*energy),.15,0.)
	if calm: return
	# Tiny motes stream inward from the rim of the original Item Box.
	for i in 14:
		var k := float(i)/14.
		var phase := clampf((t-.47*k)/.53,0.,1.)
		var weight := sin(phase*PI)
		if weight < .02: continue
		var a := i*2.4 + phase*1.21
		var side := Vector3(cos(a),0.,sin(a))
		var top := minf(front.x,_length.x)*(.27+.73*k)
		var here := side*(.055+.25*(1.-phase)) + Vector3.UP*(top+.08*weight)
		var tint := _colour if i%3 != 1 else Color("ffda73")
		if i%3 == 0:
			_thread.star(here,weight*.041,tint,a)
		else:
			_thread.ray(here,here+side*.074,.023*weight,tint,.07)
	var glint := smoothstep(.63,.78,t)*(1.-smoothstep(.78,1.,t))
	var tip := Vector3.UP*_length.x
	_thread.halo(tip,.55,Color(_colour,.76*glint))
	_thread.star(tip,glint*.19,Color("fff5d2"),.28)
