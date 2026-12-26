extends RefCounted
const Terrain := preload("res://room_3d/kingdom.gd")
## A single driver per body, sampling movement and the authoritative attack
## clock. Feet use distance, so changing pace never restarts the walk cycle.
const Unit := preload("res://room_3d/wild_roamer.gd")
const Mode := Unit.Mode
const Sites := Unit.Sites
const Models := preload("res://room_3d/wild_models.gd")
const Road := preload("res://room_3d/suncrest_route.gd")
const STRIDE := [1.33,1.06]
const TELEGRAPH_START := .71
const RUSH := [.64,.39]
const SWAY_RATE := 9.5
const BASE_PITCH := .19
const LIFT := .13
const MUTE := .33
var root:Node3D
var hips:Node3D
var torso:Node3D
var head:Node3D
var tail:Node3D
var limbs:Array[Node3D] = []
var tips:Array[Node3D] = []
var phase := 0.
var idle := 0.
var walk := 0.
var bow := 0.
var rest := 0.
var look := 0.
var last := Vector2.INF
var size := 1.
var flat_floor := false

func build(node:Node3D,i:int) -> void:
	root = node
	hips = root.get_node("Hip")
	torso = hips.get_node("Torso")
	head = torso.get_node("Head")
	tail = torso.get_node("Tail")
	for j in 4:
		var limb:Node3D = torso.get_node("Limb"+str(j))
		limbs.append(limb)
		tips.append(limb.get_node("Tip"))
	size = Unit.BASE_SCALE[i]
	idle = i*1.42

func _legs(ram:bool) -> void:
	var steps := 4 if ram else 2
	for i in steps:
		# Diagonally opposed pairs give the ram a trot. Both rear legs
		# fold forward, the front knees bend the other way.
		var direction := 1. if i==0 or i==3 else -1.
		var wave := phase+(PI if direction<0. else 0.)
		var lift := maxf(0.,cos(wave))*walk
		var sweep := sin(wave)*walk*(.50 if ram else .67)
		var bend := (1. if ram and i<2 else -1.)*(.75*lift+1.41*rest)
		limbs[i].rotation.x = sweep-bend*.47
		limbs[i].rotation.z = direction*.085
		tips[i].rotation.x = bend
		# Keep the sole down for the straight part of the stride.
		limbs[i].position.y = -.5*(1.-cos(sweep))+.03*lift

func pose(unit:Unit,dt:float,reduced:bool,amount:float) -> void:
	var site := unit.kind
	var ram := site==Sites.GLADE
	var travel := unit.point.distance_to(last) if last.is_finite() else 0.
	if travel<1.:
		phase = fposmod(phase+TAU*travel/(STRIDE[site]*size),TAU)
	last = unit.point
	idle += dt*(MUTE if reduced else 1.)
	var blend := 1.-exp(-dt*SWAY_RATE)
	walk = lerpf(walk,smoothstep(.0,Unit.WALK[site],unit.pace),blend)
	bow = lerpf(bow,float(unit.mode==Mode.FEED),blend)
	rest = lerpf(rest,float(unit.mode==Mode.BED),blend)
	look = lerpf(look,float(unit.mode==Mode.LOOK),blend)
	var breath := sin(idle*2.62)
	var wind := 0.
	var drive := 0.
	if unit.mode==Mode.WINDUP:
		var fraction:float = unit.clock/Unit.WINDUP[site]
		wind = smoothstep(0.,.56,fraction)*(1.-smoothstep(TELEGRAPH_START,1.,fraction))
		drive = smoothstep(TELEGRAPH_START,1.,fraction)
	elif unit.mode==Mode.SWING:
		drive = 1.-smoothstep(.22,1.,unit.clock/Unit.SWING[site])
	var fall := smoothstep(.05,Unit.VANISH,unit.clock) if unit.hp==0 else 0.
	var kick := sin(PI*unit.flash/Unit.HIT_FLASH)*(MUTE if reduced else 1.)
	var warn := sin(PI*minf(1.,unit.clock/Unit.WARN)) if unit.mode==Mode.WARN else 0.
	var forward := Vector3(unit.heading.x,0.,unit.heading.y)
	var reach := drive*float(RUSH[site])-.16*wind-.11*kick
	var next := unit.point+unit.heading*reach
	root.position = Vector3(next.x,0,next.y) if flat_floor else Terrain.ground(next)
	root.rotation.y = atan2(forward.x,forward.z)
	root.scale = Vector3.ONE*maxf(.004,size*amount*(1.-fall*.89))
	var bounce := .045*walk*absf(cos(phase))+.011*breath*(1.-walk)
	var dip := .16*bow+.13*rest+.092*wind+.077*drive+.32*fall
	hips.position.y = Models.HIPS[site]+bounce-dip
	hips.rotation.z = (1.26 if not reduced else .44)*fall+.065*sin(phase)*walk
	torso.rotation.x = (.05 if ram else BASE_PITCH)+.11*bow+.27*drive-.17*wind-.11*warn-.22*kick
	head.rotation.y = (.55*look+.063*(1.-walk))*sin(idle*2.2)
	head.rotation.x = (.84 if ram else .51)*bow+.28*rest+.077*breath-.23*warn+.12*kick
	tail.rotation.x = .14*sin(idle*3.22)+.23*walk*cos(phase)
	tail.rotation.y = .21*sin(idle*3.85)+.36*walk*sin(phase)
	_legs(ram)
	if ram:
		head.rotation.x += .56*wind+.78*drive
		limbs[2].rotation.x -= .44*wind
		limbs[3].rotation.x += .42*wind
	else:
		var swing := sin(phase)*walk
		# The club arcs up over the shoulder and down across the body.
		# The forward extension peaks exactly at the hit test.
		torso.rotation.y = .18*swing-.62*wind+.54*drive
		limbs[2].rotation = Vector3(-.16-.34*swing-2.14*wind-.76*drive-.44*warn, .57*drive-.23,-.44-.44*wind)
		tips[2].rotation.x = -.25-.33*wind+.45*drive
		limbs[3].rotation = Vector3(-.24+.55*swing-.77*bow-.63*warn+.62*drive,0,.42+.53*warn)
		tips[3].rotation.x = -.45-.22*walk
	if not root.visible or travel>1.:
		root.show()
		root.reset_physics_interpolation()
