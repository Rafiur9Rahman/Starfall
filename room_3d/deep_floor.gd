extends RefCounted
## One physical floor while somebody is here. Positions, targeting and the
## guardian's warning disc are local metres, regardless of dungeon depth.
const Map := preload("res://room_3d/deep_survey.gd")
const Unit := preload("res://room_3d/wild_roamer.gd")
const Fighter := preload("res://room_3d/combat_fighter.gd")
const Book := preload("res://room_3d/deep_log.gd")
const Mode := Unit.Mode
const Sites := Map.Sites
const ARCH_WIDTH := 2.74
const ARCH_SHAPE := Vector2(ARCH_WIDTH,.6)
const BELL_SHAPE := Vector2(1.26,ARCH_WIDTH)
const BOX_SHAPE := Vector2(1.86,1.05)
const WALL := .64
const HEIGHT := 4.
const PROXY_HEIGHT := 1.12
const KING := 1.29
const MARGIN := 1.12
const RETURN_SPEED := 2.3
const KEEP_TARGET := .9
const FRONT := .46
const FOOT_GAP := .06
const ECHO_DELAY := 3.4
const ECHO_RESET := 5.7
const TELL := 1.58
# The CPU hit test and the plane shader share these world-space dimensions.
# Telegraph effects are cosmetic. A host never needs a viewport for combat.
enum Pattern { DISC, CROSS, RING }
const DISC := Vector2(2.95,0.)
const CROSS := Vector2(6.6,1.28)
const RING := Vector2(5.25,2.1)
const BOUNDS := [DISC,CROSS,RING]
const GUIDE := ["Leave the marked circle.", "Dodge into a corner of the cross.", "Stand in the clear centre or leave the ring."]
const WARN := ["Out of the circle", "Diagonally off the cross", "Inside the eye or outside the ring"]
const ECHO_COST := 27
const EXTRA_POWER := 6
const FOLLOW := 21.
const POSE_SIZE := 7
const PREFIX := 3
const PACKET := PREFIX+Map.FOES*POSE_SIZE
const MAX_STEP := 3.
var company := preload("res://room_3d/deep_company.gd").new()
var map:Map
var root:Node3D
var gate:StaticBody3D
var prizes:Array[StaticBody3D] = []
var waiting := false
var enemies:Array[Unit] = []
var feet:Array[StaticBody3D] = []
var pattern := Pattern.DISC
var echo_point := Vector2.ZERO
var echo_at := 0.
var echo_in := ECHO_DELAY
var frames := PackedFloat32Array()
var moving := false

static func plane(v:Vector2,y:=0.) -> Vector3:
	return Vector3(v.x,y,v.y)

static func scale_for(i:int) -> float:
	return KING if i==Map.GUARD else Unit.BASE_SCALE[i]

func build(room,book:Book,code:int) -> void:
	map = Map.new(book.world_seed,code)
	pattern = (map.level-1)%BOUNDS.size()
	root = Node3D.new()
	root.name = "Gallery"+str(code)
	room.add_child(root)
	root.position = Map.world(code,Vector2.ZERO)
	# Do not mark the cutaway walls as rooftop camera shells.
	for run in map.walls():
		var normal:Vector2 = run[1]
		var dims := Vector2(run[2]+WALL,WALL) if normal.y else Vector2(WALL,run[2]+WALL)
		var body:StaticBody3D = room.town._block(root,plane(dims,HEIGHT))
		body.collision_layer = room.town.STREET
		body.position = plane(run[0]+normal*WALL*.5)
	gate = room.town._block(root,Vector3(Map.HUB.size.x*Map.TILE+WALL,HEIGHT,WALL))
	gate.position.z = Map.DOOR_Z
	_fixture(room,Map.HOME,ARCH_SHAPE)
	if map.level>1:
		_fixture(room,Map.BACK_LIFT,ARCH_SHAPE*.72)
	for bell in map.bells:
		_fixture(room,bell,BELL_SHAPE)
	_fixture(room,Map.CACHE,BOX_SHAPE,true)
	_fixture(room,Map.HOIST,ARCH_SHAPE,true)
	if map.level<Map.MAX_DEPTH:
		_fixture(room,Map.DOWN,ARCH_SHAPE,true)
	for i in Map.FOES:
		var u := Unit.new(map.species[i],i,map.decor)
		u.id = Map.foe(code,i)
		u.point = map.nests[i]
		u.heading = Vector2.DOWN if i==Map.GUARD else u.point.direction_to(Vector2(0,u.point.y))
		u.hp = book.health(code)[i]
		u.change(Mode.LOOK if u.hp>0 else Mode.DOWN)
		u.clock = 0. if u.hp>0 else Unit.VANISH
		u.enraged = i==Map.GUARD
		enemies.append(u)
		var width:float = Sites.FEET[u.kind]*scale_for(i)*2.
		var solid:StaticBody3D = room.town._block(root,Vector3(width,PROXY_HEIGHT,width),true)
		solid.set_meta(&"mobile",true)
		feet.append(solid)
		room.training.field.yard.movement_only.append(solid.get_rid())
	refresh(room,book)
	root.reset_physics_interpolation()

func _fixture(room,p:Vector2,size:Vector2,after:=false) -> void:
	var prop:StaticBody3D = room.town._block(root,plane(size,PROXY_HEIGHT))
	prop.position = plane(p)
	if after:
		prop.collision_layer = 0
		prizes.append(prop)

func raise_furniture(room) -> void:
	# A new chest must not enclose the player who finished the fight on
	# its plinth. Let them step off before enabling that one footprint.
	waiting = false
	for prop in prizes:
		if prop.collision_layer:
			continue
		var taken := false
		for fighter in room.training.field.fighters.values():
			var pos:Vector3 = fighter.actor.position
			if pos.distance_squared_to(prop.global_position)<Map.REACH*Map.REACH:
				taken = true
				break
		if taken:
			waiting = true
		else:
			prop.collision_layer = room.town.STREET

func retire(room) -> void:
	company.retire(room)
	for proxy in feet:
		room.training.field.yard.movement_only.erase(proxy.get_rid())
	root.queue_free()

func refresh(room,book:Book) -> void:
	if not book.at_front(map.key):
		raise_furniture(room)
	gate.collision_layer = 0 if book.lit(map.key)==Map.SEALS else room.town.STREET
	for i in Map.FOES:
		var unit := enemies[i]
		var health:int = book.health(map.key)[i]
		if health<unit.hp:
			unit.flash = Unit.HIT_FLASH
		unit.hp = health
		if health<=0 and unit.mode!=Mode.DOWN:
			unit.change(Mode.DOWN)
			unit.target = Unit.NO_SLOT
			if i==Map.GUARD:
				echo_at = 0.
		feet[i].position = plane(unit.point)
		feet[i].collision_layer = room.town.STREET if health>0 else 0

func centre(i:int,lead:=0.) -> Vector3:
	var unit := enemies[i]
	var p := unit.intercept(lead) if lead>0 and unit.target>=0 else unit.point
	return Map.world(map.key,p)+Vector3.UP*Sites.HEIGHT[unit.kind]*scale_for(i)

func size(i:int) -> Vector3:
	return Sites.RADII[map.species[i]]*scale_for(i)

func name_of(i:int) -> String:
	return (Map.NICK_GUARD if i==Map.GUARD else Map.NICK)[map.species[i]]

func accessible(i:int,p:Vector3) -> bool:
	if i==Map.GUARD and gate.collision_layer:
		return false
	return enemies[i].hp>0 and map.zone(map.from_here(p))==i

func _idle(u:Unit,i:int,dt:float) -> void:
	u.target = Unit.NO_SLOT
	u.strike = false
	u.clock += dt
	u.flash = maxf(0.,u.flash-dt)
	u.pace = 0.
	if u.hp<=0:
		return
	if u.point.distance_to(map.nests[i])>.1:
		u.change(Mode.RETURN)
		u._move(dt,map.nests[i],RETURN_SPEED)
	else:
		u.change(Mode.LOOK)
		u._turn(dt,Vector2.DOWN if i==Map.GUARD else Vector2(-signf(u.point.x),0))

func _nearest(u:Unit,players:Dictionary) -> int:
	var best := INF
	var chosen := Unit.NO_SLOT
	for slot:int in players:
		var d := u.point.distance_to(players[slot])-float(slot==u.target)*KEEP_TARGET
		if d<best:
			best = d
			chosen = slot
	return chosen

static func struck(shape:int,delta:Vector2) -> bool:
	var bounds:Vector2 = BOUNDS[shape]
	if shape==Pattern.CROSS:
		var p := delta.abs()
		return maxf(p.x,p.y)<bounds.x and minf(p.x,p.y)<bounds.y
	var dist := delta.length_squared()
	return dist<bounds.x*bounds.x and dist>=bounds.y*bounds.y

func warning(here:Vector2) -> String:
	if not struck(pattern,here-echo_point):
		return "Clear of the mark   ·   Watch the keeper"
	return WARN[pattern]+"   ·   Or guard facing the keeper"

func _echo(system,dt:float,u:Unit,picks:Dictionary,slot:int) -> void:
	# Mark one patch of ground, never chase the player once marked.
	if echo_at>0.:
		echo_at = maxf(0.,echo_at-dt)
		if not echo_at:
			for n:int in picks:
				if struck(pattern,picks[n]-echo_point):
					var direction := u.point.direction_to(picks[n])
					system.strike(self,u,n,direction,ECHO_COST,true)
			echo_in = ECHO_RESET
	else:
		echo_in -= dt
		if echo_in<=0.:
			echo_point = picks[slot]
			if pattern==Pattern.RING:
				# Project toward the keeper so the target can run in OR out.
				var near_edge:float = (RING.x+RING.y)*.5
				echo_point = echo_point.move_toward(u.point,near_edge)
			echo_at = TELL

func advance(system,dt:float,players:Dictionary) -> void:
	for i in Map.FOES:
		var unit := enemies[i]
		var picks := {}
		if unit.hp>0 and (i!=Map.GUARD or not gate.collision_layer):
			for slot:int in players:
				var f:Fighter = players[slot]
				if f.poise>0 and map.zone(map.from_here(f.actor.position))==i:
					picks[slot] = map.from_here(f.actor.position)
		var target := _nearest(unit,picks)
		if target==Unit.NO_SLOT:
			_idle(unit,i,dt)
			if i==Map.GUARD:
				echo_at = 0.
				echo_in = ECHO_DELAY
		else:
			unit.notice(target,picks[target])
			unit.step(dt,0.,0)
			for slot:int in picks:
				unit.separate(picks[slot],Sites.FEET[unit.kind]*scale_for(i)+system.room.FOOT_RADIUS+FOOT_GAP)
			var pen := Rect2(Vector2(map.rooms[i].position)*Map.TILE,Vector2(map.rooms[i].size)*Map.TILE).grow(-MARGIN)
			unit.point = unit.point.clamp(pen.position,pen.end)
			if i==Map.GUARD:
				_echo(system,dt,unit,picks,target)
			elif absf(unit.point.y-map.bells[i].y)<BELL_SHAPE.y*.5+Sites.FEET[unit.kind]:
				var side := signf(map.bells[i].x)
				var edge:float = absf(map.bells[i].x)-BELL_SHAPE.x*.5-Sites.FEET[unit.kind]*scale_for(i)
				unit.point.x = side*minf(edge,absf(unit.point.x))
			if unit.strike and picks.has(unit.target):
				var to:Vector2 = picks[unit.target]-unit.point
				if to.length()<=Unit.REACH[unit.kind] and unit.heading.dot(to.normalized())>=FRONT:
					system.strike(self,unit,unit.target,unit.heading,Unit.POWER[unit.kind]+(EXTRA_POWER if i==Map.GUARD else 0))
		if unit.hp>0:
			feet[i].position = plane(unit.point)

func pack() -> PackedFloat32Array:
	var data := PackedFloat32Array([echo_point.x,echo_point.y,echo_at])
	for u in enemies:
		data.append_array(PackedFloat32Array([u.point.x,u.point.y,u.heading.angle(),u.pace,u.mode,u.clock,u.flash]))
	return data

func receive(data:PackedFloat32Array) -> bool:
	if data.size()!=PACKET:
		return false
	for x in data:
		if not is_finite(x):
			return false
	if absf(data[0])>Map.SPAN or absf(data[1])>Map.SPAN or data[2]<0. or data[2]>TELL+.01:
		return false
	for i in Map.FOES:
		var k := PREFIX+i*POSE_SIZE
		if data[k+4]<0. or data[k+4]>Mode.RETURN or data[k+4]!=floor(data[k+4]) or data[k+5]<0.:
			return false
		if not Map.contains(map.rooms[i],Vector2(data[k],data[k+1])):
			return false
	frames = data
	return true

func follow(dt:float) -> void:
	if frames.is_empty():
		return
	var t := 1.-exp(-FOLLOW*dt)
	echo_point = Vector2(frames[0],frames[1])
	echo_at = frames[2] if enemies[Map.GUARD].hp else 0.
	for i in Map.FOES:
		var u := enemies[i]
		var k := PREFIX+i*POSE_SIZE
		if not u.hp:
			u.clock += dt
			continue
		var at := Vector2(frames[k],frames[k+1])
		u.point = u.point.lerp(at,t) if moving and u.point.distance_to(at)<MAX_STEP else at
		u.heading = Vector2.from_angle(lerp_angle(u.heading.angle(),frames[k+2],t) if moving else frames[k+2])
		u.pace = frames[k+3]
		# The reliable ledger owns life and death, not a late pose packet.
		if int(frames[k+4])!=Mode.DOWN:
			u.mode = int(frames[k+4]) as Unit.Mode
		u.clock = frames[k+5]
		u.flash = frames[k+6]
		feet[i].position = plane(u.point)
	moving = true
