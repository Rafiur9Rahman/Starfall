extends RefCounted
## Each cast holds a small positional snapshot. A released effect may
## outlive the actor that triggered it. No owner or target objects are held.
const Y=Vector3.UP
const EYE=.85
var id:int
var reflected:=false
var age:=0.
var life:=0.
var a:Vector3
var b:Vector3
var x:Vector3
var z:Vector3
var base:Vector3
var floor_b:Vector3
var d:float
var normal:Vector3
var request:Vector3
var alpha:=1.

func _init(which:int,source:Vector3,target:Vector3,up:Vector3,seconds:float):
	id=which
	set_points(source,target,up)
	life=seconds

func set_points(source:Vector3,target:Vector3,up:=Y):
	a=source
	b=target
	request=up
	normal=up.normalized() if up.length_squared()>.001 else Y
	var delta:=target-source
	delta.y=.0
	d=delta.length()
	z=delta/d if d>.001 else Vector3.FORWARD
	x=z.cross(Y)
	base=a-Y*EYE
	floor_b=b-Y*EYE

func p(delay:float,duration:float)->float:
	return clampf((age-delay)/duration,.0,1.)

func fade(start:float,duration:float)->float:
	return 1.-smoothstep(start,start+duration,age)

func ease(delay:float,duration:float)->float:
	var u:=1.-p(delay,duration)
	return 1.-u*u

func aim_axis()->Vector3:
	var v:=Vector3(normal.x,0.,normal.z)
	return v.normalized() if v.length_squared()>.03 else x

func spread()->Vector3:
	var v:=Vector3(request.x,0.,request.z)
	return v*.5 if v.length_squared()>.01 else x*3.
