extends Node3D
## Weapon specials, in catalogue order, from Sawtide to Northstar.
## Create one node per scene. Call update(delta) only while the scene runs.
## Origins and targets are world positions at chest height. Ongoing marks share
## one key per actor/effect pair. Refresh to move them, remaining=0 to erase.
const Ink=preload("res://room_3d/armoury/vfx/ink.gd")
const Cast=preload("res://room_3d/armoury/vfx/cast.gd")
const Edge=preload("res://room_3d/armoury/vfx/sword_art.gd")
const Bow=preload("res://room_3d/armoury/vfx/bow_art.gd")
const Staff=preload("res://room_3d/armoury/vfx/staff_art.gd")
const IMPACT=[
	.18,.22,.50, .16,.21,.20, .10,.22,1.25,
	.32,.29,.52, .18,.32,.24, .32,.26,.24,
	.20,.34,.46, .32,.39,.15, .30,.30,.44
]
const LIFE=[
	.88,.94,1.19, .82,.79,1.26, .82,.84,1.88,
	.95,.91,1.14, .78,.88,1.12, .91,.86,1.03,
	.94,.97,1.09, .88,1.19,.81, .92,.97,1.12
]
const MAX_CASTS=12
const MAX_MARKS=24
const MAX_MARK_SECONDS=60.
const MAX_DISTANCE=180.
const MAX_WORLD_POS=100000.
var _queue:Array[Cast]=[]
var _marks:Dictionary[int,Cast]={}
var _ink:Ink
var _reduced:=false

func _ready()->void:
	if DisplayServer.get_name()=="headless":return
	_ink=Ink.new()
	_ink.reduced=_reduced
	add_child(_ink)

func set_reduced(value:bool)->void:
	_reduced=value
	if _ink:_ink.reduced=value

func _valid(id:int,origin:Vector3,target:Vector3)->bool:
	return id>=0 and id<LIFE.size() and origin.is_finite() and target.is_finite() and origin.length_squared()<MAX_WORLD_POS*MAX_WORLD_POS and origin.distance_squared_to(target)<MAX_DISTANCE*MAX_DISTANCE

## normal carries the dash offset for the four sidesteps, or the span of
## planted pins. Its y component carries absolute bounce height on Skip,
## charge on Garden / High Water and an eclipse flag (>1.5) on Conjunction.
func play(id:int,origin:Vector3,target:Vector3,normal:Vector3=Vector3.UP,elapsed:=.0)->void:
	if not _valid(id,origin,target) or not normal.is_finite():return
	if not is_finite(elapsed) or elapsed>=LIFE[id]:return
	if _queue.size()>=MAX_CASTS:_queue.pop_front()
	var cast:=Cast.new(id,origin,target,normal,LIFE[id])
	cast.age=maxf(.0,elapsed)
	_queue.append(cast)

func reflect(origin:Vector3,target:Vector3)->void:
	if not _valid(6,origin,target):return
	if _queue.size()>=MAX_CASTS:_queue.pop_front()
	var cast:=Cast.new(6,origin,target,Vector3.UP,.48)
	cast.reflected=true
	_queue.append(cast)

func mark(key:int,id:int,origin:Vector3,target:Vector3,remaining:float)->void:
	if not is_finite(remaining) or remaining<=.0 or not _valid(id,origin,target):
		_marks.erase(key)
		return
	var s:Cast=_marks.get(key)
	if not s or s.id!=id:
		if not s and _marks.size()>=MAX_MARKS:_marks.erase(_marks.keys()[0])
		s=Cast.new(id,origin,target,Vector3.UP,remaining)
		_marks[key]=s
	else:s.set_points(origin,target)
	s.life=s.age+minf(MAX_MARK_SECONDS,remaining)

func clear()->void:
	_queue.clear()
	_marks.clear()
	if _ink:
		_ink.begin(null)
		_ink.end()

func warm_up(point:Vector3)->void:
	# Draw one real sample beneath the loading card. No clocks, sounds,
	# resource loads or damage events are triggered on the first hit.
	if not _ink or not point.is_finite() or not _queue.is_empty() or not _marks.is_empty():return
	_ink.begin(get_viewport().get_camera_3d())
	_ink.enclose(point,point)
	_ink.view(point,.014,Color("7eefff"),Ink.Shape.HALO,.012)
	_ink.end()

func update(dt:float)->void:
	if not is_finite(dt) or dt<0.:return
	if _queue.is_empty() and _marks.is_empty():
		if _ink and _ink.count>0:clear()
		return
	if _ink:_ink.begin(get_viewport().get_camera_3d())
	for key:int in _marks.keys():
		var s:Cast=_marks[key]
		s.age+=dt
		if s.age>=s.life:
			_marks.erase(key)
			continue
		if not _ink:continue
		_ink.enclose(s.a,s.b)
		s.alpha=smoothstep(.0,.08,s.life-s.age)*smoothstep(.0,.12,s.age)
		if s.id<9:Edge.mark(_ink,s)
		elif s.id<18:Bow.mark(_ink,s)
		else:Staff.mark(_ink,s)
	var i:=0
	while i<_queue.size():
		var s:=_queue[i]
		s.age+=dt
		if s.age>=s.life:
			_queue.remove_at(i)
			continue
		i+=1
		if not _ink:continue
		_ink.enclose(s.a,s.b)
		s.alpha=smoothstep(.0,.15,s.life-s.age)
		if s.id<9:Edge.draw(_ink,s)
		elif s.id<18:Bow.draw(_ink,s)
		else:Staff.draw(_ink,s)
	if _ink:_ink.end()
