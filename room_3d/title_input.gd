extends RefCounted
## Dismissing the film is one complete gesture. Capture the initiating
## device until release even after the menu has acquired keyboard focus.
const KEYS := [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]
const PAD := [JOY_BUTTON_A,JOY_BUTTON_START]
const KEYBOARD := -2
const POINTER := -3
const TOUCH := -4
const NONE := Vector2i(-1,-1)
var held := {}
var focused := true
var _unplugged := {}

static func hint(pad:int) -> String:
	var name := Input.get_joy_name(pad).to_lower()
	for family in ["playstation","dualshock","dualsense","ps4","ps5"]:
		if family in name:
			return "×"
	return "A"

static func token(event:InputEvent) -> Vector2i:
	if event is InputEventKey:
		var key:Key = event.keycode if event.keycode else event.physical_keycode
		if key in KEYS:
			return Vector2i(KEYBOARD,key)
	if event is InputEventJoypadButton and event.button_index in PAD:
		return Vector2i(event.device,event.button_index)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		return Vector2i(POINTER,MOUSE_BUTTON_LEFT)
	if event is InputEventScreenTouch:
		return Vector2i(TOUCH,event.index)
	return NONE

func sample() -> void:
	for key in KEYS:
		if Input.is_key_pressed(key):
			held[Vector2i(KEYBOARD,key)] = true
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		held[Vector2i(POINTER,MOUSE_BUTTON_LEFT)] = true
	for pad in Input.get_connected_joypads():
		_sample_pad(pad)

func _sample_pad(device:int) -> void:
	for code in PAD:
		if Input.is_joy_button_pressed(device,code):
			held[Vector2i(device,code)] = true

func changed(device:int,connected:bool) -> void:
	if connected:
		_sample_pad(device)
		# SDL can replace the device ID and report the held state again.
		for code in _unplugged:
			held[Vector2i(device,code)] = true
		_unplugged.clear()
	else:
		for code in PAD:
			if held.erase(Vector2i(device,code)):
				_unplugged[code] = true

# SDL may not deliver the release of a key held across focus loss, or
# the release of a button on a pad that was unplugged. Reconcile after
# the new device has reported its initial button states.
func reconcile() -> void:
	for key:Vector2i in held.keys():
		match key.x:
			KEYBOARD:
				if not Input.is_key_pressed(key.y):
					held.erase(key)
			POINTER:
				if not Input.is_mouse_button_pressed(key.y):
					held.erase(key)
			TOUCH:
				held.erase(key)
			_:
				if not Input.is_joy_button_pressed(key.x,key.y):
					held.erase(key)

func blocked(event:InputEvent,key:Vector2i,on_title:bool) -> bool:
	if key==NONE:
		return false
	if not event.is_pressed():
		return held.erase(key) or on_title
	if held.has(key) or not focused or event.is_echo():
		return true
	if on_title:
		held[key] = true
	return false
