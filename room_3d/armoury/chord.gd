extends RefCounted
## A shoulder press belongs to one physical pad. A bare tap is returned to
## the game. Face buttons are swallowed until release, including across UI.
enum { PASS=-3, CONSUME=-2, TAP=-1, NEXT, PREVIOUS, ONE, TWO, THREE }
const PAD := [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_Y]
const KEYS := [KEY_BRACKETRIGHT,KEY_BRACKETLEFT,KEY_8,KEY_9,KEY_0]
const TAP_MS := 310
var held := {}
var swallowed := {}
var reading := false
var expanded:bool:
	get: return reading or not held.is_empty()

func reset() -> void:
	held.clear()
	swallowed.clear()
	reading = false

func drop(device:int) -> void:
	held.erase(device)
	for button in swallowed.keys():
		if button.x==device:
			swallowed.erase(button)

func read(event:InputEvent,enabled:bool,custom:bool,capture_lb:=true) -> int:
	if event is InputEventKey:
		var key:Key = event.keycode if event.keycode else event.physical_keycode
		if key==KEY_BACKSLASH:
			reading = event.pressed and enabled
			return CONSUME if enabled else PASS
		if enabled and key in KEYS and not event.alt_pressed and not event.ctrl_pressed:
			return KEYS.find(key) if event.pressed and not event.echo else CONSUME
		return PASS
	if not event is InputEventJoypadButton:
		return PASS
	var id := event.device
	var button:JoyButton = event.button_index
	var index := Vector2i(id,button)
	if not event.pressed and swallowed.erase(index):
		return CONSUME
	if button==JOY_BUTTON_LEFT_SHOULDER:
		if not event.pressed:
			var since:int = held.get(id,-1)
			if not held.erase(id) or not capture_lb:
				return PASS
			return TAP if enabled and since>=0 and Time.get_ticks_msec()-since<=TAP_MS else CONSUME
		if enabled:
			if not held.has(id):
				held[id] = Time.get_ticks_msec()
			return CONSUME if capture_lb else PASS
		return PASS
	if enabled and event.pressed and held.has(id):
		var action := PAD.find(button)
		held[id] = -1
		if action>=0 and (action<ONE or custom):
			if swallowed.has(index):
				return CONSUME
			swallowed[index] = true
			return action
	return PASS
