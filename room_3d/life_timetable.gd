extends RefCounted
## A binary heap wakes the next event. A sparse XZ index lets four observers
## find nearby residents even when the host is indoors. Between bucket changes
## a capsule can move at most BUCKET_DRIFT m. Include that in the query halo.
const Diary := preload("res://room_3d/life_diary.gd")
const Plan := Diary.Plan
const Paths := Diary.Paths
const Day := Plan.Day
const Walk := preload("res://room_3d/social_walk.gd")
const BUCKET := 64.
const BUCKET_DRIFT := 25.
const POLL := Walk.SAMPLE_SECONDS*Day.SPEED
const HALO := Walk.WAKE+BUCKET_DRIFT
const MAX_FRAME := Day.SPEED*.25
var lines:Paths
var day:Day
var people := {}
var awake := {}
var ledger := {}
var _heap := []
var _cells := {}
var _positions := {}
# Only a small number of travellers leave an observer mid-sidestep.
# Project their return to the lane on a wake, event or checkpoint.
var _aside := {}
var _tokens := {}
var _serial := 0
var _scan := -1.
var now := -1.
var events := 0
var pops := 0
var probes := 0
var scans := 0
var on_event:Callable
var on_mail_departure:Callable
var on_part:Callable
var danger:Callable

func unsafe_at(time:float) -> bool:
	return danger.is_valid() and danger.call(time)

func needs_cover() -> bool:
	if not people.has(Plan.BELL):
		return false
	var keeper:Diary = people[Plan.BELL]
	return keeper.stage in [Diary.HURT,Diary.LOST,Diary.MEMORIAL]

func _init(network:Paths, world:Day) -> void:
	lines = network
	day = world

func open(records:Dictionary, time:float) -> bool:
	var pending := {}
	for id:String in Plan.JOBS:
		var d := Diary.new(id,lines,time)
		if records.has(id) and not d.restore(records[id]):
			return false
		if d.last_visit>0:
			ledger[id] = d.last_visit
		pending[id] = d
	for id in pending:
		add(id,pending[id],time)
	advance(time)
	return true

func add(id:String, d:Diary, time:float) -> void:
	assert(not people.has(id))
	people[id] = d
	_schedule(id,d,time)

func snapshot() -> Dictionary:
	for id in _aside.keys():
		_recentre(id,now)
	var data := {}
	for id in people:
		data[id] = people[id].snapshot()
	return data

func notice(d:Diary,time:float) -> void:
	# A completed handover, shared even if the observers never met.
	ledger[d.who] = time
	if Plan.PAIRS.has(d.who) and people.has(Plan.PAIRS[d.who]):
		var partner:Diary = people[Plan.PAIRS[d.who]]
		if partner.stage==Diary.VISIT and partner.due>time and partner.choice!="late":
			partner.met_at = time
			d.met_at = time
			partner.helping = true
			d.helping = true
	if on_event.is_valid():
		on_event.call(d,time)

static func cell(p:Vector3) -> Vector2i:
	return Vector2i(floori(p.x/BUCKET),floori(p.z/BUCKET))

func _recentre(id:String,until:float) -> void:
	if not _aside.has(id):
		return
	var d:Diary = people[id]
	var before:float = _aside[id]
	var at := minf(d.due,until)
	if at<=before:
		return
	# Rejoining the stones takes time. Keep an unfinished stop intact.
	if d.stage in [Diary.STEP,Diary.ALIGHT]:
		d.offset *= (d.due-at)/(d.due-before)
	elif d.clock:
		var seconds := (d.clock.metres(at)-d.clock.metres(before))/d.speed()
		d.offset = d.offset.move_toward(Vector3.ZERO,seconds*Plan.RECENTRE_PACE)
	if d.offset.is_zero_approx() or at==d.due:
		_aside.erase(id)
	else:
		_aside[id] = at

func _erase(id:String) -> void:
	_aside.erase(id)
	_tokens.erase(id)
	if not _positions.has(id):
		return
	var c:Vector2i = _positions[id]
	_cells[c].erase(id)
	if _cells[c].is_empty():
		_cells.erase(c)
	_positions.erase(id)

func _schedule(id:String,d:Diary,time:float) -> void:
	var at := d.due
	if d.active():
		var c := cell(d.at(time))
		_positions[id] = c
		if not _cells.has(c):
			_cells[c] = {}
		_cells[c][id] = true
		if d.clock:
			if not d.offset.is_zero_approx():
				_aside[id] = time
			at = minf(at,time+BUCKET_DRIFT*Day.SPEED/d.speed())
	_serial += 1
	_tokens[id] = _serial
	var i := _heap.size()
	_heap.append(null)
	while i>0:
		var parent := (i-1)>>1
		if _heap[parent][0]<=at:
			break
		_heap[i] = _heap[parent]
		i = parent
	_heap[i] = [at,_serial,id]

func _pop() -> Array:
	pops += 1
	var first:Array = _heap[0]
	var tail:Array = _heap.pop_back()
	if not _heap.is_empty():
		var i := 0
		while i*2+1<_heap.size():
			var child := i*2+1
			if child+1<_heap.size() and _heap[child+1][0]<_heap[child][0]:
				child += 1
			if _heap[child][0]>=tail[0]:
				break
			_heap[i] = _heap[child]
			i = child
		_heap[i] = tail
	return first

func _finish(d:Diary,time:float,detail:=Callable()) -> void:
	while d.due<=time:
		var before := d.due
		if on_part.is_valid() and d.leaving_meeting():
			on_part.call(d.who,d.round_id)
		d.transition(self)
		if d.who==Plan.POST and d.stage==Diary.DEPART and on_mail_departure.is_valid():
			on_mail_departure.call(before)
		# A departure between two physics frames owns only the unused
		# fraction of this frame. Never make up two steps on the next one.
		if detail.is_valid() and d.clock and time>before and time-before<=MAX_FRAME:
			detail.call(d,before,time)
		events += 1
		assert(d.due>before,"Timetable did not advance: "+d.who+" "+d.stage)

func _nearby(time:float, viewers:PackedVector3Array) -> void:
	var checked := {}
	scans += 1
	for p in viewers:
		var lo := cell(p-Vector3.ONE*HALO)
		var hi := cell(p+Vector3.ONE*HALO)
		for x in range(lo.x,hi.x+1):
			for z in range(lo.y,hi.y+1):
				var bucket:Vector2i = Vector2i(x,z)
				if not _cells.has(bucket):
					continue
				for id in _cells[bucket].keys():
					if checked.has(id):
						continue
					checked[id] = true
					var d:Diary = people[id]
					probes += 1
					if d.Clock.near_any(d.at(time),viewers,false,Walk.WAKE,Walk.SLEEP):
						_recentre(id,time)
						_erase(id)
						awake[id] = d

# A large step reconstructs the current view. Under normal play detail()
# gives moving bodies a chance to yield BEFORE settling an arrival.
func advance(time:float, viewers:=PackedVector3Array(), detail:=Callable()) -> void:
	var step := time-now
	if step<0:
		return
	# Replay a long gap in event order across the entire cast. Finishing
	# one person's whole day first could erase an appointment with a friend.
	if step>MAX_FRAME:
		for id in awake:
			_schedule(id,awake[id],now)
		awake.clear()
	var scan := time>=_scan or viewers.is_empty()
	if detail.is_valid() and step>0 and step<=MAX_FRAME:
		for d:Diary in awake.values():
			detail.call(d,now,time)
		# A rider has the driver's actual progress, including a yield. When
		# observed, they may not separate into two clocks at a passing place.
		if awake.has(Plan.DRIVER) and people.has(Plan.POST):
			var rider:Diary = people[Plan.POST]
			var driver:Diary = awake[Plan.DRIVER]
			if rider.riding() and driver.stage==Diary.RETURN:
				rider.clock = driver.clock
				rider.due = driver.due
				rider.offset = driver.offset
	for id in awake.keys():
		var d:Diary = awake[id]
		_finish(d,time,detail)
		if d.indoors() or (scan and not d.Clock.near_any(d.at(time),viewers,true,Walk.WAKE,Walk.SLEEP)):
			awake.erase(id)
			_schedule(id,d,time)
	while not _heap.is_empty() and _heap[0][0]<=time:
		var event := _pop()
		var id:String = event[2]
		if event[1]!=_tokens.get(id):
			continue
		_recentre(id,time)
		_erase(id)
		var d:Diary = people[id]
		var at := minf(time,d.due)
		if event[0]>=d.due:
			_finish(d,at)
		_schedule(id,d,at)
	now = time
	if scan and not viewers.is_empty():
		_scan = time+POLL
		_nearby(time,viewers)
	elif viewers.is_empty():
		_scan = time
