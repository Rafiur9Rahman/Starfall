extends RefCounted
## The clock proposes one small step. A real motion sweep accepts or delays
## it. Keep the sidestep separately, so yielding never advances a fare.
const Diary := preload("res://room_3d/life_diary.gd")
const Walk := preload("res://room_3d/social_walk.gd")
const Layout := Diary.Paths.Layout
const Plan := Diary.Plan
const MAX_SLIP := 2.1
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

func _pass(npc:CharacterBody3D, direction:Vector3, d:Diary) -> void:
	var width := Walk.PASS if d.who!=Plan.DRIVER else MAX_SLIP
	for n in [-1.,1.]:
		var off:Vector3 = n*direction.cross(Vector3.UP)*width
		if reverse:
			off = -off
		var move := off-d.offset
		if move.length()<BLOCKED or npc.test_move(npc.global_transform,move):
			continue
		if npc.test_move(npc.global_transform.translated(move),direction*PASS_LEAD):
			continue
		sidestep = off
		hold = PASS_LEAD/d.speed()+width/SLIP_SPEED
		reverse = not reverse
		return
	hold = RECHECK

func move(npc:CharacterBody3D,d:Diary,before:float,now:float,chat:bool) -> void:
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
		npc.position = ground(base+d.offset)
		return
	hold -= dt
	if hold<=0.:
		sidestep = Vector3.ZERO
	var forward := Walk._level(base-d.at(before))
	if forward.is_zero_approx():
		return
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
			_pass(npc,forward.normalized(),d)
	npc.position = ground(npc.position)
	d.offset = Walk._level(npc.position-base).limit_length(MAX_SLIP)
	npc.velocity = Walk._level(npc.position-last)/dt
