extends RefCounted
## A single travelling company at a known address. Sample its path from the
## world's date, never from viewport time. A late join or an unloaded room
## only needs the trip record. Each party takes one side of the corridor.
const Book := preload("res://room_3d/deep_log.gd")
const Map := Book.Map
const SIZE := 4
const NONE := -1
const RADIUS := .325
const REACH := 2.3
const STEP_ASIDE := 1.25
const POST_X := Map.WING_X-2.
const POST_Y := Map.DOOR_Z+2.8
const NEAR_LIFT := 29.4
const ROW_SPACING := 1.62
const CROSSING := 1.38
const DISSOLVE := .84
const HOME_AGAIN := Book.SETTLE+Book.WALK_OUT
const NAMES := [["Senna","Oren","Pia","Davin"],["Isha","Bo","Remi","Sol"],["Nessa","Calder","Yara","Finch"]]
const ROLES := [["Captain","Porter","Echo scout","Healer"],["Captain","Cook","Naturalist","Shieldbearer"],
	["Captain","Miner","Appraiser","Diver"]]
const CHAT := [
	["We’ll watch the turning. Give that bell a pull when the gallery’s quiet.",
	 "Four spoons, four bowls. If I bring back brass the whole Guild eats.",
	 "Listen for two different notes. One bell alone won’t raise the gate.",
	 "If you fall, the lift will catch you. We don’t leave people down here."],
	["You’ve heard of us? Lovely. Don’t ask my sister how we got lost.",
	 "Glowcaps are worth twenty-nine copper. I counted twice.",
	 "The little ones grow back on the trail. These ones stay down.",
	 "See the red arc? Face the blow and hold your shield up."],
	["We’ll clear the way if you’re elsewhere. This turn’s yours.",
	 "There’s a lift behind the keeper. Takes you straight to the trail.",
	 "Moth silk buys a good supper. Take yours to the Monster desk.",
	 "I tie a cord to the lift. Some of these landings look alike."]]
const WATCH := [
	"Get clear before the red ring closes. The vault’s all yours.",
	"Keep your shield toward the crown when that red circle shrinks.",
	"The chest pays everyone in the vault. Stay close to your friends."]
const BACK := ["We’ve got a table to get back to.", "No shame in turning back. We’ll try again.",
	"All yours. We’re bound for the Guild.", "That bell is ringing now. Listen."]
var crew := NONE
var post := NONE
var start := -1.
var age := 0.
var outcome := Book.FRESH
var positions := PackedVector2Array()
var headings := PackedVector2Array()
var speeds := PackedFloat32Array()
var solidity := PackedFloat32Array()
var _offsets := PackedVector2Array()
var _paths := []
var bodies:Array[StaticBody3D] = []

func _init() -> void:
	positions.resize(SIZE)
	headings.resize(SIZE)
	speeds.resize(SIZE)
	solidity.resize(SIZE)
	_offsets.resize(SIZE)

func _trace(m:Map,i:int) -> PackedVector2Array:
	var side := -1. if post==Map.LEFT else 1.
	var rank := (0 if i<2 else 1)*ROW_SPACING
	var across := (i%2)*CROSSING
	var from := Vector2(side*(.27+across),NEAR_LIFT)
	var lane := side*(2.12+across)
	var corner := Vector2(lane,23.)
	if post==Map.GUARD:
		return PackedVector2Array([from,corner,Vector2(lane,POST_Y+rank)])
	var z := float(m.links[post].get_center().y*Map.TILE)+across
	if m.links[post].size.y%2==0:
		z -= CROSSING*.5
	var bend := Vector2(lane,z)
	return PackedVector2Array([from,corner,bend+Vector2.DOWN,bend+Vector2(side,-1.)*.28,
		bend+Vector2(side,0.),Vector2(side*(POST_X-rank),z)])

# Interpolate by travelled metres. The two ranks file through the lift
# in order, then turn to face their gallery while on watch.
func _walk(path:PackedVector2Array,fraction:float,i:int,returning:bool) -> Vector2:
	var total := 0.
	for n in range(1,path.size()):
		total += path[n-1].distance_to(path[n])
	var metres := total*fraction
	var heading := Vector2.ZERO
	var result := path[-1]
	for n in range(1,path.size()):
		var edge := path[n]-path[n-1]
		var length := edge.length()
		if metres<=length or n==path.size()-1:
			heading = edge/length
			result = path[n-1]+heading*metres
			break
		metres -= length
	headings[i] = -heading if returning else heading
	speeds[i] = 0. if fraction>=1. or fraction<=0. else total/(Book.WALK_IN-ROW_SPACING)
	return result

func sample(m:Map,book:Book,now:float) -> void:
	var j:Dictionary = book.outfit
	if not j or Map.id(j.site,j.floor)!=m.key or now<j.start or now>=j.start+HOME_AGAIN:
		crew = NONE
		return
	age = now-j.start
	outcome = j.result
	if start!=j.start or crew!=j.crew or post!=j.post:
		start = j.start
		crew = j.crew
		post = j.post
		_paths.clear()
		_offsets.fill(Vector2.ZERO)
		for i in SIZE:
			_paths.append(_trace(m,i))
	var returning := age>=Book.SETTLE
	var left := HOME_AGAIN-age if returning else age
	for i in SIZE:
		var seconds:float = left-(ROW_SPACING if i>=2 else 0.)
		solidity[i] = smoothstep(0.,DISSOLVE,seconds)
		positions[i] = _walk(_paths[i],clampf(seconds/(Book.WALK_IN-ROW_SPACING),0.,1.),i,returning)

func _start(room,root:Node3D) -> void:
	for i in SIZE:
		var b:StaticBody3D = room.town._block(root,Vector3(RADIUS*2.,1.4,RADIUS*2.),true)
		b.set_meta(&"mobile",true)
		b.collision_layer = 0
		bodies.append(b)
		room.training.field.yard.movement_only.append(b.get_rid())

func retire(room) -> void:
	for b in bodies:
		room.training.field.yard.movement_only.erase(b.get_rid())
		b.queue_free()
	bodies.clear()

func tick(room,level,dt:float) -> void:
	sample(level.map,room.depths.book,room.depths.clock())
	if crew==NONE:
		if bodies:
			retire(room)
		return
	if not bodies:
		_start(room,level.root)
	var feet := PackedVector2Array()
	for fighter in room.training.field.fighters.values():
		if Map.at(fighter.actor.position)==level.map.key:
			feet.append(level.map.from_here(fighter.actor.position))
	for i in SIZE:
		var offset := Vector2.ZERO
		var p := positions[i]
		for person in feet:
			var gap := p.distance_to(person)
			if gap<STEP_ASIDE:
				var side := headings[i].orthogonal()
				if side.dot(person-p)>0.:
					side = -side
				offset += side*(STEP_ASIDE-gap)
		var v := _offsets[i].move_toward(offset.limit_length(.96),dt*3.8)
		_offsets[i] = v
		positions[i] += v
		var solid := solidity[i]>.9
		for person in feet:
			if positions[i].distance_to(person)<RADIUS+room.FOOT_RADIUS-.04:
				solid = false
		bodies[i].position = Vector3(positions[i].x,0.,positions[i].y)
		bodies[i].collision_layer = room.town.STREET if solid else 0

func near(p:Vector2) -> int:
	if crew<0:
		return NONE
	var dist := REACH
	var match_id := NONE
	for i in SIZE:
		var gap := p.distance_to(positions[i])
		if solidity[i]>.9 and gap<dist:
			match_id = i
			dist = gap
	return match_id

func name_of(i:int) -> String:
	return NAMES[crew][i]

func greeting(i:int) -> String:
	var line:String = CHAT[crew][i]
	if i==0 and post==Map.GUARD:
		line = WATCH[crew]
	if outcome!=Book.FRESH:
		line = BACK[outcome-1]
	return name_of(i)+"   ·   "+line
