extends "res://room_3d/expeditions/keep/arena.gd"
var fails=0
var checks=0
var frames=0
var report=""
var pad_id=0
var clicks=0
func _ready():
	super._ready()
	qa=true
	TrialPrefs.rumble=false
	set_physics_process(false)
	pad_id=0 if pad.pad<0 else pad.pad
	call_deferred("suite")

func check(label,success):
	checks+=1
	if not success:
		fails+=1
		print("FAIL ",label," mode ",mode," pos ",hero.position," b ",boss.pos, " t ",boss.age)
	else: print("OK ",label)

func advance(n=1):
	for j in n:
		super._physics_process(1./60.)
		frames+=1

func button(code,down):
	var e=InputEventJoypadButton.new()
	e.device=pad_id
	e.button_index=code
	e.pressed=down
	e.pressure=1. if down else 0.
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	advance()

func tap(code):
	button(code,true)
	button(code,false)

func trigger(which,down):
	var e=InputEventJoypadMotion.new()
	e.device=pad_id
	e.axis=which
	e.axis_value=1. if down else 0.
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	advance()

func key(code,down):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	advance()

func suite():
	pass
