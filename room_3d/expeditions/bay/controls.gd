extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")

# All controller mappings live here. Button presses are latched until consumed
# by a physics tick, even when a short tap starts and ends between frames.
const BINDS = {
	"left":[KEY_A,-1], "right":[KEY_D,-1], "up":[KEY_W,-1], "down":[KEY_S,-1],
	"jump":[KEY_SPACE,JOY_BUTTON_A], "step":[KEY_SHIFT,JOY_BUTTON_B],
	"roll":[KEY_CTRL,JOY_BUTTON_X], "tonic":[KEY_F,JOY_BUTTON_Y],
	"boost":[KEY_E,JOY_BUTTON_RIGHT_SHOULDER], "glide":[KEY_Q,JOY_BUTTON_LEFT_SHOULDER],
	"attack":[KEY_J,-1], "guard":[KEY_K,-1],
	"sword":[KEY_1,JOY_BUTTON_DPAD_LEFT],"bow":[KEY_2,JOY_BUTTON_DPAD_UP],
	"staff":[KEY_3,JOY_BUTTON_DPAD_RIGHT],"cycle":[KEY_TAB,JOY_BUTTON_DPAD_DOWN],
	"pause":[KEY_ESCAPE,JOY_BUTTON_START],"home":[KEY_R,JOY_BUTTON_RIGHT_STICK],
	"zoom":[KEY_V,JOY_BUTTON_LEFT_STICK],"help":[KEY_H,JOY_BUTTON_BACK], "accept":[KEY_ENTER,-1],
	"prev":[KEY_LEFT,-1],"next":[KEY_RIGHT,-1],"above":[KEY_UP,-1],"below":[KEY_DOWN,-1],
	"horse":[KEY_4,-1], "big":[KEY_F11,-1], "drills":[KEY_T,-1],
}
var isolated=false
var edges := {}
var sticks := Vector2.ZERO
var spin := Vector2.ZERO
var orbit := Vector2.ZERO
var wheel := 0.0
var pad := -1
var using_pad := false
var hot := false
var held_block := {}
var nav_t := 0.0
var last_nav := Vector2i.ZERO

var registered: Array[StringName] = []

func uninstall():
	for name in registered:
		# Quit confirmation can still be held at teardown. Godot otherwise
		# retains that press when the next visit registers the same action.
		Input.action_release(name)
		InputMap.erase_action(name)
	registered.clear()

func install():
	for key in BINDS:
		var name = "star_bay_"+key
		if InputMap.has_action(name):
			continue
		InputMap.add_action(name,.32)
		registered.append(name)
		var k = InputEventKey.new()
		k.physical_keycode=BINDS[key][0]
		InputMap.action_add_event(name,k)
		if BINDS[key][1] != -1:
			var button=InputEventJoypadButton.new()
			button.button_index=BINDS[key][1]
			button.device=-1
			InputMap.action_add_event(name,button)
	for a in ["attack","guard"]:
		if "star_bay_"+a not in registered: continue
		var e=InputEventJoypadMotion.new()
		e.axis=JOY_AXIS_TRIGGER_RIGHT if a=="attack" else JOY_AXIS_TRIGGER_LEFT
		e.axis_value=1.0
		e.device=-1
		InputMap.action_add_event("star_bay_"+a,e)
		var m=InputEventMouseButton.new()
		m.button_index=MOUSE_BUTTON_LEFT if a=="attack" else MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("star_bay_"+a,m)
	var pads = Input.get_connected_joypads()
	if not pads.is_empty():
		pad=pads[0]
		using_pad=true

func event(e:InputEvent):
	if e is InputEventMouseMotion:
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			orbit+=e.relative*.004
			if e.relative.length_squared()>6: using_pad=false
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: wheel-=1
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: wheel+=1
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		if e is InputEventJoypadButton or absf(e.axis_value)>.28:
			pad=e.device
			using_pad=true
	elif e is InputEventKey or e is InputEventMouseButton:
		using_pad=false
	else: return
	if e is InputEventKey and e.echo: return
	for key in BINDS:
		if e.is_action_pressed("star_bay_"+key) and not held_block.has(key):
			if e is InputEventJoypadMotion and hot: continue
			edges[key]=true
		if e.is_action_released("star_bay_"+key): held_block.erase(key)

func take(key:String) -> bool:
	return edges.erase(key)

func pressed(key:String) -> bool:
	return not held_block.has(key) and Input.is_action_pressed("star_bay_"+key)

func clear():
	edges.clear()
	wheel=0.
	orbit=Vector2.ZERO

func flush():
	clear()
	for key in BINDS:
		if Input.is_action_pressed("star_bay_"+key): held_block[key]=true
	nav_t=.24
	last_nav = Vector2i.ZERO
	stop_vibration()

func axis(v:Vector2,zone:float) -> Vector2:
	if v.length()<=zone: return Vector2.ZERO
	return v.normalized()*minf(1.,(v.length()-zone)/(1.-zone))

func read(dt):
	nav_t=maxf(0.,nav_t-dt)
	sticks=Input.get_vector("star_bay_left","star_bay_right","star_bay_up","star_bay_down",0.05)
	spin=Vector2.ZERO
	if not isolated and pad>=0 and Input.get_connected_joypads().has(pad):
		var other=axis(Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y)),.19)
		if other.length_squared()>sticks.length_squared(): sticks=other
		spin=axis(Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y)),.21)
		hot=Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)>.32
	else: hot=false
	spin+=Input.get_vector("star_bay_prev","star_bay_next","star_bay_above","star_bay_below")
	spin=spin.limit_length()

func navigation() -> Vector2i:
	var nav = Vector2i.ZERO
	if take("sword") or take("prev") or take("left"): nav.x=-1
	if take("staff") or take("next") or take("right"): nav.x=1
	if take("bow") or take("above") or take("up"): nav.y=-1
	if take("cycle") or take("below") or take("down"): nav.y=1
	if nav!=Vector2i.ZERO:
		last_nav=nav
		nav_t=.34
		return nav
	if sticks.length()<.48:
		last_nav=Vector2i.ZERO
		nav_t=0.
		return Vector2i.ZERO
	if abs(sticks.x)>abs(sticks.y): nav.x=signi(roundi(sticks.x))
	else: nav.y=signi(roundi(sticks.y))
	if nav!=last_nav or nav_t<=0:
		nav_t=.34 if nav!=last_nav else .19
		last_nav=nav
		return nav
	return Vector2i.ZERO

func vibration(strength:float,seconds:float):
	if not isolated and pad>=0 and using_pad and TrialPrefs.rumble:
		Input.start_joy_vibration(pad,strength*.65,strength,seconds)

func stop_vibration():
	if not isolated and pad>=0: Input.stop_joy_vibration(pad)
