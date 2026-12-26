extends "controller_guild.gd"
## An input-only route from the title screen. Reads feet and bearings to
## steer the sticks. No teleport, clock changes, damage or loot fixtures.
const Map := preload("res://room_3d/deep_survey.gd")
const Creature := preload("res://room_3d/wild_roamer.gd")
const KEY := 0
const MAX_DRAWS := 18
const TICKS_PER_DRAW := 180
const AIM_GAP := .082
const FIRST_PATH := Vector2(-23.,-204.)
const FIRST_STEP := Vector2(-25.28,-204.)
const BETWEEN_CASTS := 76
const SEAL_GAP := 1.95
const RETREAT_GAP := 1.6
const TURN_SCALE := 5.
const RT := JOY_AXIS_TRIGGER_RIGHT
var d
var map:Map
var start_frame:int
var shots := 0
var travelled := 0.

func _profile() -> String:
	return "/Starfall Underways playtest" if OS.get_user_data_dir().ends_with("Starfall Underways playtest") else "/Oracle Inc"

func _stamp(label:String) -> void:
	print("PAD7 ",Engine.get_process_frames()-start_frame," ",label," ",_feet())

func _face(target:Vector2) -> void:
	var view = scene.orbit
	for _pass in TURN_LIMIT/BUTTON_TICKS:
		var direction := _feet()-target
		var turn := angle_difference(view.yaw,atan2(direction.x,direction.y))
		if absf(turn)<AIM_GAP:
			break
		var strength := clampf(absf(turn)*TURN_SCALE/view.STICK_RADIANS_PER_SECOND.x,0.,1.)
		var x := lerpf(view.STICK_DEADZONE,1.,pow(strength,1./view.STICK_CURVE))
		await _axis(JOY_AXIS_RIGHT_X,-signf(turn)*x)
	await _axis(JOY_AXIS_RIGHT_X,0.)
	await _tick(6)

func _walk(goal:Vector2,gap:=.32,turn:=false) -> bool:
	if turn:
		await _face(goal)
	var last := _feet()
	for _step in WALK_TO_POINT:
		var v := goal-last
		if v.length()<gap:
			break
		_steer(v.normalized().rotated(scene.orbit.yaw))
		await _tick(1)
		var p := _feet()
		travelled += p.distance_to(last)
		last = p
	_steer(Vector2.ZERO)
	await _tick(9)
	if _feet().distance_to(goal)>gap+.34:
		return _test(false,"walk from "+str(_feet())+" to "+str(goal))
	return true

func _ready_spell(target:Vector2) -> bool:
	var f = scene.training.mine()
	if f.gear!=scene.training.Fighter.STAFF:
		await _button(DOWN)
		await _tick(EQUIP_TICKS)
	for i in TICKS_PER_DRAW:
		if f.state==scene.training.Fighter.State.REST and f.cooldown<=0. and f.poise>0.:
			break
		await _tick(1)
	await _axis(RT,TRIGGER_PRESS)
	await _face(target)
	for i in TICKS_PER_DRAW:
		if f.state==scene.training.Fighter.State.HELD:
			return true
		await _tick(1)
	return _test(false,"no cast after draw at "+str(_feet())+" for "+str(target)+" gear "+str(f.gear)+" mode "+str(f.state))

func _cast(u:Creature,to:Vector2) -> bool:
	var f = scene.training.mine()
	var aim := to-u.point
	await _tick(5)
	if f.subject==scene.training.Fighter.FREE_AIM:
		await _face(aim+u.point)
	var target:int = f.subject
	var previous:int = u.hp
	await _axis(RT,0.)
	shots += 1
	await _tick(49)
	_stamp("Cast %d at %s (%d to %d HP), pad target %d"%[shots,u.id,previous,u.hp,target])
	return previous>u.hp

func _field() -> bool:
	var group = scene.training.field.wildlife.groups[0]
	if not await _walk(FIRST_PATH):
		return false
	_stamp("On the verge")
	for _shot in MAX_DRAWS:
		if d.counts[KEY]>=Map.TOLL:
			break
		var target:Creature
		for u:Creature in group.members:
			if u.hp and (not target or _feet().distance_to(u.point)<_feet().distance_to(target.point)):
				target = u
		if not target or not await _ready_spell(target.point):
			return false
		if not await _walk(FIRST_STEP,.5):
			return false
		await _cast(target,target.point)
		if not await _walk(FIRST_PATH):
			return false
		await _tick(12)
	return _test(d.book.at_front(KEY) and d.counts[KEY]==Map.TOLL,"three field defeats open Orchard Mine on foot")

func _enter() -> bool:
	var mouth := Map.mouth(KEY)
	if not await _walk(mouth+Vector2.DOWN*1.03):
		return false
	await _face(mouth+Vector2.UP*1.6)
	await _tick(43)
	_stamp("Enter Orchard Mine")
	if not _test(d.prompt(scene,scene.story).begins_with("Enter"),"reached the arch"):
		return false
	await _button(ACT)
	await _tick(EQUIP_TICKS)
	if not _test(d.local()==KEY and d.active.has(KEY),"arrived at the south lift"):
		return false
	map = d.active[KEY].map
	await _button(MAP)
	_test(scene.atlas.visible and scene.atlas.descent.visible,"chart with west and east seals")
	await _tick(95)
	await _button(BACK)
	return true

func _approach(p:Vector2,gap:=.45,turn:=true) -> bool:
	return await _walk(map.centre+p,gap,turn)

func _wing(post:int) -> bool:
	var wing := post<Map.GUARD
	var edge := Vector2(0,Map.DOOR_Z)
	var sign_x := -1. if post==0 else 1.
	var heading := Vector2(sign_x,0.) if wing else Vector2.UP
	if wing:
		edge.y = map.links[post].get_center().y*Map.TILE
		var threshold := maxf(Map.WING_X,absf(map.nests[post].x)-float(map.rooms[post].size.x))
		edge.x = sign_x*threshold
		if not await _approach(Vector2(0.,edge.y)):
			return false
	var safe := edge-heading*RETREAT_GAP
	var cast := edge+heading*1.24
	if not await _approach(safe):
		return false
	_stamp("Gallery "+str(post))
	var u:Creature = d.active[KEY].enemies[post]
	for _shot in 7:
		if not u.hp:
			break
		if not await _ready_spell(map.centre+u.point) or not await _approach(cast,.28,false):
			return false
		await _cast(u,map.centre+u.point)
		if u.hp and not await _approach(safe,.34,false):
			return false
	if not _test(not u.hp,"defeated post "+str(post)+" through the real gear controls"):
		return false
	if wing:
		if not await _approach(map.nests[post]) or not await _approach(map.bells[post]-heading*SEAL_GAP):
			return false
		_stamp("Pull "+Map.WINGS[post])
		await _button(ACT)
		await _tick(56)
		if not _test(bool(d.book.lit(KEY)&(1<<post)),Map.WINGS[post]+" bell rings"):
			return false
		if not await _approach(cast) or not await _approach(Vector2(0.,edge.y)):
			return false
	return true

func _descend() -> void:
	if not await _approach(Map.ALTAR) or not await _approach(Map.CACHE+Vector2.DOWN*1.88):
		return
	await _face(map.centre+Map.CACHE)
	_stamp("Treasure")
	await _tick(33)
	await _button(ACT)
	await _tick(59)
	if not _test(scene.story.bag.get(map.reward,0)==1 and not scene.story.finds.held,"physical chest adds exactly one "+map.reward):
		return
	if not await _approach(Map.DOWN+Vector2.DOWN*1.74):
		return
	await _face(map.centre+Map.DOWN)
	_stamp("Downstairs")
	if not _test(d.prompt(scene,scene.story).begins_with("Descend"),"descent prompt on foot"):
		return
	await _button(ACT)
	await _tick(75)
	if not _test(d.local()==Map.COUNT,"down to the new F2 at "+str(_feet())+" "+scene.hud.toast.text):
		return
	_stamp("At second landing")
	await _button(JOY_BUTTON_START)
	await _button(DOWN)
	await _button(DOWN)
	if not _test(_focus()=="Main menu","save by leaving through the pause menu"):
		return
	await _button(ACT)
	await _tick(FINISH_TICKS)
	_test(current_scene!=null and not current_scene._solo_running and "Continue Saved Game" in _focus(),"saved on F2")
	print("PAD7 sticks alone after glade arrival ",snappedf(travelled,.1)," m, ",shots," casts")

func _surface() -> void:
	if not _test(d.local()==Map.COUNT and scene.story.finds.cleared==1,"Continue at second landing"):
		return
	map = d.active[Map.COUNT].map
	if not await _approach(Map.BACK_LIFT+Vector2.UP*1.45):
		return
	await _button(ACT)
	await _tick(62)
	if not _test(d.local()==KEY,"back to cleared landing"):
		return
	map = d.active[KEY].map
	if not await _approach(Map.HOME+Vector2.UP*1.54):
		return
	await _face(map.centre+Map.HOME)
	_stamp("Return hoist")
	await _button(ACT)
	await _tick(99)
	_test(d.local()<0 and d.active.is_empty() and _feet().distance_to(Map.mouth(KEY))<Map.REACH and scene.story.bag.get(map.reward,0)==1,"back in Bellhorn with the right find")
	_stamp("Surface")

func _play(resume:bool) -> void:
	start_frame = Engine.get_process_frames()
	await _solo(resume)
	if failures:
		return
	d = scene.depths
	if resume:
		await _surface()
		return
	_stamp("At the inn")
	if not await _inn() or not await _trail("Bellhorn Glade") or not await _field() or not await _enter():
		return
	var early := map.hint_seal(0)
	if not await _wing(early) or not await _wing(1-early) or not await _wing(Map.GUARD):
		return
	await _descend()
