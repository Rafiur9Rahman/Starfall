extends "res://room_3d/armoury/stage.gd"
## Same move book as the game. Resolve targets against each arena's real
## attack registry, including vanish/return, summons, cages and saddle heights.
const Chord := preload("res://room_3d/armoury/chord.gd")
const Legend := preload("res://room_3d/armoury/legend.gd")
const PRIMARY := 1
const UNIT := 1000
const NO_COMMAND := -1
const BOSS_SLOW := .72
const PACK_SLOW := .51
const PULL_DISTANCE := 2.33
const PULL_SECONDS := .2
const TICK_STEP := .02
const AIR_LIMIT := .55
const LIGHT_BOLT := 24
const BUTTONS := ["jump","roll","tonic"]
const WHISTLE_GAP := 1.4
var g
var h
var sea := false
var chord := Chord.new()
var legend := Legend.new()
var pending := NO_COMMAND
var slow := {}
var pull := {}
var focused := false

func build(game,water:bool) -> void:
	g = game
	h = g.hero
	sea = water
	setup_fx()
	bind(h.fighter)
	g.ui.add_child(legend)

func clear_keys() -> void:
	chord.reset()
	pending = NO_COMMAND
	legend.hide()

func reset() -> void:
	clear_keys()
	fx.clear()
	slow.clear()
	pull.clear()
	h.fighter.arts.reset()

func pier() -> bool:
	return sea and g.mode==g.Mode.PIER

func active() -> bool:
	return g.mode==g.Mode.BATTLE or (not sea and g.mode==g.Mode.FLOOR)

func input(event:InputEvent) -> bool:
	if not (event is InputEventJoypadButton or event is InputEventKey):
		return false
	var f = h.fighter
	var dock := pier()
	var live:bool = active() or dock or g.mode==g.Mode.READY
	var result := chord.read(event,live,f.variant>0 or sea,sea)
	if result==Chord.PASS:
		if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_LEFT_SHOULDER:
			g.pad.using_pad = true
		return false
	if event is InputEventJoypadButton:
		g.pad.pad = event.device
		g.pad.using_pad = true
		# InputMap continues to poll held A even after a consumed event.
		var key := Chord.PAD.find(event.button_index)
		if key>=Chord.ONE:
			var control:String = BUTTONS[key-Chord.ONE]
			if event.pressed:
				g.pad.held_block[control] = true
			else:
				g.pad.held_block.erase(control)
	else:
		g.pad.using_pad = false
	if result==Chord.TAP and sea and not dock and legend.opened<Legend.LINGER:
		g.pad.edges.glide = true
	if result>=0 and pending==NO_COMMAND:
		pending = result
	return true

func display(dt:float) -> void:
	var dock := pier()
	if not (active() or dock or g.mode==g.Mode.READY) or (not sea and h.unarmed) or (dock and (g.wh.aboard or g.wh.hop>0.)):
		legend.hide()
	else:
		if not sea and h.fighter.has_grozabrand():
			legend.hide()
			return
		var offset := 155. if not h.fighter.variant else 24.
		legend.display(h.fighter,g.pad.using_pad,chord.expanded,dt,93. if dock else offset,dock)

func _process_request() -> void:
	var cmd := pending
	pending = NO_COMMAND
	if cmd<0 or h.hp<=0.:
		return
	var f = h.fighter
	if not sea and (h.storm.active() or h.move in [h.Move.ROLL,h.Move.STEP] or h.freeze>0.):
		return
	if pier() and (g.wh.hop>0. or g.wh.aboard or g.wh.whistling):
		return
	if cmd in [Chord.NEXT,Chord.PREVIOUS]:
		if f.arts.cycle(1 if cmd==Chord.NEXT else -1):
			g.pad.vibration(.08,.045)
		else:
			f.arts.message("Finish the current move")
		return
	if not active() or f.variant<=0 or h.hp<=0.:
		return
	if sea and h.motion.state==h.Swim.State.DIVE:
		f.arts.message("Surface to cast")
		return
	if not sea and g.boss.ward and not g.dojo:
		f.arts.message("The seal binds your weapon")
		return
	if f.arts.cast(cmd-Chord.ONE,signf(g.pad.sticks.x)):
		g.pad.vibration(.18,.085)
		if sea:
			h.draw_after = false
			h.visor = .54
		else:
			h.release_again = false
			h.unarmed = false
			h.link_queue = false
			h.face_time = .54

func tick(dt:float) -> void:
	_process_request()
	if not active():
		return
	if not sea and not g.dojo and (g.boss.ward or h.freeze>0.) and h.fighter.arts.busy:
		h.fighter.arts.cancel()
	if sea and h.motion.state==h.Swim.State.DIVE and h.fighter.arts.busy:
		h.fighter.arts.cancel()
	h.fighter.arts.tick(dt)
	for id:int in slow.keys():
		slow[id] -= dt
		if slow[id]<=0.:
			slow.erase(id)
	for id:int in pull.keys():
		var unit = _companion(id)
		if not unit:
			pull.erase(id)
			continue
		var piece:Vector3 = pull[id].limit_length(PULL_DISTANCE*dt/PULL_SECONDS)
		unit.point = (unit.point+piece).limit_length(g.R.RADIUS-unit.radius)
		pull[id] -= piece
		if pull[id].is_zero_approx():
			pull.erase(id)
	render(dt)

func rate() -> float:
	return BOSS_SLOW if slow.has(PRIMARY) else 1.

func pace(unit) -> float:
	return PACK_SLOW if not slow.is_empty() and slow.has(_number(unit)) else 1.

func equipped(f) -> void:
	g.cue("equip",1.+.075*f.variant)
	if sea:
		h.formation.reset()
		h.formation.play(f)
		h.draw_after = false
	else:
		h.unarmed = false
		h.last_strike = -1
		h.release_again = false
		h.link_queue = false
		h.storm.clear_buffer()
	if not f.variant:
		g.message("Standard weapon",.64)

func region(_f) -> int:
	return 0

func forward(f) -> Vector3:
	var start := origin(f)
	if g.has_target() and start.distance_to(g.target())>.1:
		return start.direction_to(g.target())
	return h.motion.heading_dir if sea else h.basis.z

func origin(_f) -> Vector3:
	return (h.model.global_position if sea else h.position)+Vector3.UP*Arts.HEIGHT

func surface(_f,at:Vector3) -> Vector3:
	var flat := Vector3(at.x,0.,at.z)
	return flat.limit_length(_limit())+Vector3.UP*Arts.HEIGHT

func airborne(_f) -> bool:
	return h.motion.air>AIR_LIMIT if sea else h.position.y>AIR_LIMIT

func anchor_ok(f) -> bool:
	return not airborne(f) and (not sea or h.motion.state==h.Swim.State.SWIM)

func _limit() -> float:
	if sea:
		return g.R.TRAIN_RADIUS if g.training else g.R.RADIUS
	return h.LIMIT

func _number(unit) -> int:
	return UNIT+unit.index+unit.day*UNIT

func _companion(id:int):
	if sea or id<UNIT or not g.boss:
		return null
	var index := id%UNIT
	if index>=g.boss.summons.size():
		return null
	var ally = g.boss.summons[index]
	if not g.valid_ally(ally) or _number(ally)!=id:
		return null
	return ally

func enemies(_f) -> Array:
	var list := []
	if not active() or not g.boss or not g.boss.alive or not g.boss.visible:
		return list
	if sea:
		if g.has_target():
			list.append(PRIMARY)
		return list
	if g.dojo or g.boss.ward:
		return list
	if not g.boss.immune:
		list.append(PRIMARY)
	for unit in g.boss.summons:
		if g.valid_ally(unit):
			list.append(_number(unit))
	return list

func selected(_f) -> int:
	if not g.has_target():
		return 0
	return _number(g.aim_unit) if not sea and g.valid_ally(g.aim_unit) else PRIMARY

func centre(_f,id:int) -> Vector3:
	var unit = _companion(id)
	return unit.target() if unit else g.boss.attack_target()

func size_of(_f,id:int) -> float:
	var unit = _companion(id)
	return unit.radius if unit else g.boss.hit_radius

func trace(_f,from:Vector3,to:Vector3) -> bool:
	return from.is_finite() and to.is_finite()

func near_friend(_f,_other) -> bool:
	return false

func friend(_f,_reach:float):
	return null

func heal(_f,_target:Vector3,power:int) -> void:
	if h.hp<=0.:
		return
	var amount := mini(power,ceili(h.HEALTH-h.hp))
	h.hp = minf(h.HEALTH,h.hp+amount)
	if amount:
		g.pop(h.position+Vector3.UP*1.6,"+%d"%amount,Color("80ffdc"))
		g.cue("heal")

func incoming(amount:float,source:Vector3,ranged:bool,wave:bool) -> float:
	if not h.fighter.variant:
		return amount
	var hurt:int = h.fighter.arts.mitigate(ceili(amount),source,ranged,wave)
	if hurt<=0:
		g.cue("equip",1.26)
		g.pad.vibration(.16,.064)
		h.deflected += 1
		if not h.fighter.arts.note_time:
			h.fighter.arts.message("Deflected")
	return float(hurt) if hurt!=ceili(amount) else amount

func hurt(f,id:int,amount:int,_move:int) -> bool:
	if id not in enemies(f):
		return false
	var point := centre(f,id)
	var unit = _companion(id)
	if unit:
		return unit.hit(amount,point,f.gear,0)
	var boss = g.boss
	if sea:
		var was:float = boss.hp
		if boss.take_blow(amount,point,f.gear,0,true):
			h.damage_done += maxf(0.,was-boss.hp)
			h.landed_hits += 1
			return true
		return false
	if boss.hit(amount,point,f.gear,0):
		g.hit_timer = .116
		return true
	return false

func normal_id(unit=null) -> int:
	return PRIMARY if not unit else _number(unit)

func rebound(f,id:int) -> void:
	if id in enemies(f):
		if fx and visible_here(f):
			fx.reflect(origin(f),centre(f,id))
		hurt(f,id,LIGHT_BOLT,M.FIRST_LIGHT)

func snare(f,id:int,seconds:float) -> void:
	if id in enemies(f):
		slow[id] = maxf(slow.get(id,0.),seconds)

func tug(_f,id:int,d:Vector3) -> bool:
	if not _companion(id):
		return false
	pull[id] = d.limit_length(PULL_DISTANCE)
	return true

func slide(_f,d:Vector3) -> bool:
	var point:Vector3 = h.position+d
	var at := Vector3(point.x,0.,point.z).limit_length(_limit())
	if sea:
		at = h.motion._brush_past(at,TICK_STEP)
	h.position = at+Vector3.UP*point.y
	if not sea:
		g.correct_position()
	return point.distance_to(h.position)<.08

func find(f,_reach:float) -> Vector3:
	return origin(f)+forward(f)*2.1

func fetch(f,_at:Vector3,_reach:float) -> bool:
	# No Item Box in an isolated challenge. The bee brings back stamina
	# and one cell rather than granting an item outside the main game.
	f.arts._gain()
	if sea:
		h.motion.stamina = minf(100.,h.motion.stamina+20.)
	else:
		h.stamina = minf(100.,h.stamina+20.)
	f.arts.message("Nectar   +20 stamina")
	return true
