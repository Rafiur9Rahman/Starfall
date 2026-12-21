extends RefCounted
## The clock proposes one small step. A real motion sweep accepts or delays
## it. Keep the sidestep separately, so yielding never advances a fare.
const Diary := preload("res://room_3d/life_diary.gd")
const Walk := preload("res://room_3d/social_walk.gd")
const Layout := Diary.Paths.Layout
const Plan := Diary.Plan
const MAX_SLIP := 2.32
const MARGIN := .21
const ANTICIPATE := 1.75
const FAST_APPROACH := 3.6
const YIELD_UNTIL := .45
const PASS_LEAD := 2.
const RETURN_SPEED := 1.24
const SLIP_SPEED := 1.58
const RECHECK := .28
const BLOCKED := .008
var sidestep := Vector3.ZERO
var hold := 0.
var reverse := false

static func ground(point:Vector3) -> Vector3:
	point.y = Layout.street_y(point)
	return point

func _radius(body:CharacterBody3D) -> float:
	var shape := body.get_child(0) as CollisionShape3D
	if shape and shape.shape is CapsuleShape3D:
		return shape.shape.radius
	return 0.

func _pass(npc:CharacterBody3D, direction:Vector3, d:Diary, other:Object=null, lead:=0.) -> void:
	var width := MAX_SLIP if d.driving() else Walk.PASS
	var side := direction.cross(Vector3.UP)
	var first := 1. if reverse else -1.
	if other is CharacterBody3D:
		# A horse and rider need much more room than a visitor on foot.
		width = clampf(_radius(npc)+_radius(other)+MARGIN,width,MAX_SLIP)
		var approach:float = side.dot(other.position-npc.position+d.offset)
		if absf(approach)>BLOCKED:
			first = -signf(approach)
	for n in [first,-first]:
		var off:Vector3 = n*side*width
		var move := off-d.offset
		if move.length()<BLOCKED or npc.test_move(npc.global_transform,move):
			continue
		if npc.test_move(npc.global_transform.translated(move),direction*PASS_LEAD):
			continue
		sidestep = off
		hold = maxf(lead+YIELD_UNTIL,PASS_LEAD/d.speed()+width/SLIP_SPEED)
		reverse = not reverse
		return
	hold = RECHECK

func _anticipate(npc:CharacterBody3D,d:Diary,direction:Vector3,viewer:CharacterBody3D) -> void:
	if viewer.velocity.length_squared()<FAST_APPROACH*FAST_APPROACH:
		return
	var ahead := Walk._level(viewer.position-npc.position)
	var closing := direction*d.speed()-Walk._level(viewer.velocity)
	if closing.is_zero_approx():
		return
	var lead := ahead.dot(closing)/closing.length_squared()
	if lead<=0. or lead>ANTICIPATE:
		return
	var width := _radius(npc)+_radius(viewer)+MARGIN
	if (ahead-closing*lead).length_squared()<width*width:
		_pass(npc,direction,d,viewer,lead)

func move(npc:CharacterBody3D,d:Diary,before:float,now:float,chat:bool,town) -> void:
	var dt := (now-before)/Plan.Day.SPEED
	var last := npc.position
	npc.velocity = Vector3.ZERO
	if chat:
		d.delay(now,before)
		return
	if not d.clock:
		return
	var base := d.at(now)
	if d.stage in [Diary.STEP,Diary.ALIGHT] or d.riding():
		# A yielding walk can finish to one side of the mounting step.
		# Pay off that difference while climbing, before coupling the clocks.
		if not d.riding():
			var left := maxf(0.,d.due-before)
			d.offset *= clampf((d.due-now)/left,0.,1.) if left>0. else 0.
		npc.position = ground(base+d.offset)
		return
	hold -= dt
	if hold<=0.:
		sidestep = Vector3.ZERO
	var forward := Walk._level(base-d.at(before))
	if forward.is_zero_approx():
		return
	if hold<=0. and d.offset.length()<BLOCKED:
		if town.party_active:
			for visitor in town.visitors:
				_anticipate(npc,d,forward.normalized(),visitor)
				if hold>0:
					break
		elif town.visible:
			_anticipate(npc,d,forward.normalized(),town.player)
	var offset := d.offset.move_toward(sidestep,dt*(SLIP_SPEED if hold>0 else RETURN_SPEED))
	var proposed := Walk._level(base+offset-last)
	var collision := npc.move_and_collide(proposed)
	if collision:
		var slip := Walk._level(collision.get_remainder()).slide(collision.get_normal())
		if slip.length()>BLOCKED:
			npc.move_and_collide(slip)
		# Consume no road distance for a blocked tick. The timer keeps its
		# unfinished pause even when the last observer leaves mid-detour.
		d.delay(now,before)
		base = d.at(now)
		if hold<=0. or (Walk._level(npc.position-last).length()<BLOCKED and hold>RECHECK):
			_pass(npc,forward.normalized(),d,collision.get_collider())
	npc.position = ground(npc.position)
	d.offset = Walk._level(npc.position-base).limit_length(MAX_SLIP)
	npc.velocity = Walk._level(npc.position-last)/dt
