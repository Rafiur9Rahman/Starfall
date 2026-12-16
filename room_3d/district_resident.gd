extends "res://room_3d/resident.gd"
## The six district residents use the same joints, walking stride and
## facial rig as the market. Each pair supplies its own costume and gesture.
const OILSKIN := Color("eda728")
const OLIVE := Color("566137")
const GESTURE_BLEND := .46
const LOOKS_BY_NAME := {
	"juno": [Role.FLORIST,Color("ffb882"),Color("25182b"),Color("126755"),Vector3(1,.97,1)],
	"kit": [Role.COURIER,Color("b76942"),Color("ffce8c"),Color("324fba"),Vector3(.97,1.05,1)],
	"bram": [Role.FISHERMAN,Color("db8451"),Color("873f22"),Color("ffe8bd"),Vector3(1.17,1.03,1)],
	"zella": [Role.FLORIST,Color("9c4734"),Color("3e2032"),Color("b82249"),Vector3.ONE],
	"otis": [Role.SEAMSTRESS,Color("f0a579"),Color("e2d2cd"),Color("b4c751"),Vector3(1.1,.93,1)],
	"lyra": [Role.COURIER,Color("c6754a"),Color("a67ace"),Color("8246ab"),Vector3(.97,1.02,1)]
}
var identity: String
var skin: Color
var hair: Color
var coat: Color
var performing := false
var _amount := 0.0
var _elapsed := 0.0

func build(k, who: String, variant := 0) -> void:
	identity = who
	var style: Array = LOOKS_BY_NAME[who]
	_role = style[0]
	skin = style[1]
	hair = style[2]
	coat = style[3]
	_clock = variant*CROWD_OFFSET
	_hips = k.group(self,"Hips")
	_torso = k.group(_hips,"Jacket")
	_torso.scale = style[4]
	_head = k.group(_torso,"Head",Vector3.UP*WALKER_HEAD_Y)
	_face(k,skin,hair,false,false)
	_head.set_meta(&"animated",true)
	# The courier's plain long sleeves let the coat colour carry through
	# to the hands, independently of which expression we borrowed.
	_role = Role.COURIER
	for side in [-1.0,1.0]:
		_arm(k,side,skin,coat,false,false)
		_arms.back().set_meta(&"animated",true)
		_leg(k,side,false,OLIVE if who=="bram" else INK,OILSKIN if who=="otis" else LEATHER)
	_role = style[0]
	_dress(k)
	k.batch_town(_head)
	k.batch_town(_torso)
	pose(0.0,0.0,false)

func _dress(_kit) -> void:
	pass

func _perform(_amount_active: float, _time: float) -> void:
	pass

func _apply_pose(delta: float, speed: float, talking: bool) -> void:
	super._apply_pose(delta,speed,talking)
	_amount = move_toward(_amount,float(performing),delta/GESTURE_BLEND)
	if is_zero_approx(_amount):
		_elapsed = 0.0
	elif not Settings.reduced_motion:
		_elapsed += delta
	_perform(smoothstep(0.0,1.0,_amount),_elapsed)
