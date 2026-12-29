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
const SLIP_SPEED := 1.58
const RECHECK := .28
const BLOCKED := .008
const BACK := 1.
const WIDE := 1.94
const MAKE_ROOM := 1.15
const MIN_RETREAT := .52
const LANDING := 2.18 # Along the coach, clear of a horse at the normal step.
# Opposite the parked coach, clear of its step and the lane to the oven.
const STILE_BAY := Vector3(1.62,0.,1.12)
var turns:Array[Vector3] = []
var last_tick := -1.
var bay_retry := 0.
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
	if not d.driving() and lead==0.:
		_around(npc,d,direction,side*first)
		if turns.is_empty() and other is CharacterBody3D:
			_make_room(npc,d,direction,side*first)

# Two neighbours can leave a wedge too narrow to escape sideways.
# Test a short reverse and both corners before committing to either.
# Keep the whole walk inside the existing saved offset and sweep each
# step again in case someone has since moved into the gap.
func _around(npc:CharacterBody3D,d:Diary,direction:Vector3,side:Vector3) -> void:
	var retreat := -direction*BACK
	var back := retreat-d.offset
	if npc.test_move(npc.global_transform,back):
		return
	var start := npc.global_transform.translated(back)
	for width:float in [Walk.PASS,WIDE]:
		for step:Vector3 in [side*width,-side*width]:
			if npc.test_move(start,step) or npc.test_move(start.translated(step),direction*(BACK+PASS_LEAD)):
				continue
			turns.assign([retreat,retreat+step,step])
			sidestep = step
			return

# A group can close both corners. Leave the centre clear without
# assuming a path through the rest of the queue. Only a pedestrian
# on its outside has enough space to take one of these steps.
func _make_room(npc:CharacterBody3D,d:Diary,forward:Vector3,side:Vector3) -> void:
	for way:Vector3 in [side,-side,side-forward,-side-forward,-forward]:
		var aim := (d.offset+way.normalized()*MAKE_ROOM).limit_length(MAX_SLIP)
		var move := aim-d.offset
		if move.length()<MIN_RETREAT or npc.test_move(npc.global_transform,move):
			continue
		sidestep = aim
		turns.append(aim)
		return

# A just-awakened pair or an older save can start with overlapping
# capsules. The physics server may then propose a large unsticking
# move. Settle that correction at walking speed, over as many ticks
# as needed, and only credit the displacement actually taken.
func _settle(npc:CharacterBody3D,last:Vector3,dt:float,pace:float) -> Vector3:
	var actual := Walk._level(npc.position-last)
	var limit := pace*dt
	if actual.length_squared()>limit*limit:
		npc.position = last+actual.limit_length(limit)
		actual = Walk._level(npc.position-last)
	npc.position = ground(npc.position)
	npc.velocity = actual/dt
	return actual

func _aside(npc:CharacterBody3D,d:Diary,aim:Vector3,dt:float) -> bool:
	var last := npc.position
	var step := d.offset.move_toward(aim,dt*SLIP_SPEED)-d.offset
	var obstruction := npc.move_and_collide(step)
	# A legacy save can place two residents exactly on top of one
	# another. The vertical recovery normal leaves them pinned forever
	# on grounded streets. Separate those centres for one swept step,
	# keeping the player, the street and every other body solid.
	if obstruction and d.stage in [Diary.WAIT,Diary.BREAK]:
		var other := obstruction.get_collider() as CharacterBody3D
		if other and other.collision_layer==npc.collision_layer and other.position==last:
			npc.position = last
			npc.add_collision_exception_with(other)
			obstruction = npc.move_and_collide(step)
			npc.remove_collision_exception_with(other)
	d.offset = (d.offset+_settle(npc,last,dt,SLIP_SPEED)).limit_length(MAX_SLIP)
	return obstruction==null

func _turn(npc:CharacterBody3D,d:Diary,before:float,now:float,dt:float) -> void:
	var obstruction := not _aside(npc,d,turns[0],dt)
	d.delay(now,before)
	if obstruction:
		turns.clear()
		sidestep = Vector3.ZERO
		hold = RECHECK
	elif d.offset.distance_to(turns[0])<BLOCKED:
		turns.pop_front()
		if turns.is_empty():
			hold = PASS_LEAD/d.speed()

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

# The usual passing lane fits two pedestrians. A rider can fill it.
# Avoid grazing the larger capsule on every tick, including when
# walking back into the lane after passing someone else.
func _crowds(origin:Vector3,step:Vector3,radius:float,viewer:CharacterBody3D) -> bool:
	var gap := Walk._level(viewer.position-origin)
	if gap.dot(step)<=0. or (gap-step).length_squared()>MAX_SLIP*MAX_SLIP:
		return false
	var width := radius+_radius(viewer)
	if width<=Walk.PASS:
		return false
	var clearance := width+Walk.Walker.PASS_MARGIN
	return (gap-step).length_squared()<clearance*clearance

func rider_in_way(town,origin:Vector3,step:Vector3,radius:float) -> CharacterBody3D:
	if town.party_active:
		for viewer:CharacterBody3D in town.visitors:
			if _crowds(origin,step,radius,viewer):
				return viewer
	elif town.visible and _crowds(origin,step,radius,town.player):
		return town.player
	return null

# A repair or a change of roads can leave somebody waiting for hours
# on the driver's alighting step. Walk to the verge while the stop clock
# runs. The existing offset survives a save and eases back on departure.
func _wait(npc:CharacterBody3D,d:Diary,dt:float,town) -> void:
	if d.stage not in [Diary.WAIT,Diary.BREAK] or d.city!=Diary.Paths.SUN or d.who==Plan.DRIVER:
		return
	if d.offset.distance_to(STILE_BAY)<BLOCKED:
		return
	bay_retry -= dt
	if bay_retry>0.:
		return
	# A glancing contact can move a stationary visitor by a fraction
	# of a millimetre every tick. Leave a walking margin even for the
	# next step, but allow movement away from someone already close.
	if town.party_active or town.visible:
		var guests:Array = town.visitors if town.party_active else [town.player]
		var step := STILE_BAY-d.offset
		for viewer:CharacterBody3D in guests:
			var gap := Walk._level(viewer.position-npc.position)
			var room := _radius(npc)+_radius(viewer)+Walk.Walker.PASS_MARGIN+SLIP_SPEED*dt
			if gap.dot(step)>0. and gap.length_squared()<room*room:
				bay_retry = RECHECK
				return
	_aside(npc,d,STILE_BAY,dt)

# A passenger is non-solid on the step. Reserve room to stand up before
# restoring the capsule. The shoulder behind the wagon is the first
# alternative, then the other end. Keep the offset in the usual diary
# so saving on the way down cannot lose a sidestep.
func _land(npc:CharacterBody3D,d:Diary,base:Vector3,before:float,now:float) -> void:
	var end := d.at(d.due)
	var back := Vector3.FORWARD if d.city==Diary.Paths.STAR or d.choice=="rain" else Vector3.BACK
	var left := d.due-before
	var share := clampf((now-before)/left,0.,1.) if left>0. else 1.
	var limit := SLIP_SPEED*(now-before)/Plan.Day.SPEED
	for mark:Vector3 in [Vector3.ZERO,back*LANDING,-back*LANDING]:
		var spot := npc.global_transform
		spot.origin = ground(end+mark)
		if npc.test_move(spot,Vector3.ZERO,null,BLOCKED,true):
			continue
		var desired := d.offset.lerp(mark,share)
		if d.offset.distance_to(desired)>limit:
			# Someone walked up as the traveller was stepping down.
			# Finish moving aside before spending the last of the climb.
			d.delay(now,before)
			base = d.at(now)
			desired = d.offset.move_toward(mark,limit)
		d.offset = desired
		npc.position = ground(base+d.offset)
		return
	# No free landing. The same clock resumes when somebody moves.
	d.delay(now,before)

func move(npc:CharacterBody3D,d:Diary,before:float,now:float,chat:bool,town) -> void:
	# Only the physical offset belongs to a save or an elapsed interval.
	# After a clock jump, recheck the new street before taking any corner.
	if last_tick!=before:
		turns.clear()
		bay_retry = 0.
		hold = 0.
	last_tick = now
	var dt := (now-before)/Plan.Day.SPEED
	var last := npc.position
	npc.velocity = Vector3.ZERO
	if chat:
		d.delay(now,before)
		return
	if not d.clock:
		_wait(npc,d,dt,town)
		return
	var base := d.at(now)
	if d.stage==Diary.ALIGHT:
		_land(npc,d,base,before,now)
		return
	if d.stage==Diary.STEP and d.who==Plan.DRIVER and is_finite(d.team_yaw):
		# The reins are still at the far side. Wait for room to turn.
		d.delay(now,before)
		return
	if d.stage==Diary.STEP or d.riding():
		# A yielding walk can finish to one side of the mounting step.
		# Pay off that difference while climbing, before coupling the clocks.
		if not d.riding():
			var left := maxf(0.,d.due-before)
			d.offset *= clampf((d.due-now)/left,0.,1.) if left>0. else 0.
		npc.position = ground(base+d.offset)
		return
	if not turns.is_empty():
		_turn(npc,d,before,now,dt)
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
	var offset := d.offset.move_toward(sidestep,dt*(SLIP_SPEED if hold>0 else Plan.RECENTRE_PACE))
	var proposed := Walk._level(base+offset-last)
	var rider := rider_in_way(town,last,proposed,_radius(npc))
	if rider:
		# Round the edge of the occupied space without repeatedly
		# touching the rider. As for a wall, spend time but do not
		# advance along the road for a step spent moving aside.
		var normal := Walk._level(npc.position-rider.position).normalized()
		var tangent := proposed.slide(normal)
		if tangent.length()>BLOCKED and (d.offset+tangent).length()<=MAX_SLIP:
			npc.move_and_collide(tangent)
		d.delay(now,before)
		if hold<=0. or hold>RECHECK:
			_pass(npc,forward.normalized(),d,rider)
		d.offset = (d.offset+_settle(npc,last,dt,d.speed()+SLIP_SPEED)).limit_length(MAX_SLIP)
		return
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
	_settle(npc,last,dt,d.speed()+SLIP_SPEED)
	d.offset = Walk._level(npc.position-base).limit_length(MAX_SLIP)
