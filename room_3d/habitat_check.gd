extends Node
## Fast behavioural checks. The world integration scene tests weapons and saves.
const Pack := preload("res://room_3d/wild_pack.gd")
const Unit := Pack.Roamer
const Sites := Pack.Sites
const Mode := Pack.Mode
const DT := 1./60.
const START := 420.
const SEED := 2461
var errors := 0
var now := START
var strikes := 0
var clear := true

func verify(condition:bool,message:String) -> void:
	print("PASS " if condition else "FAIL ",message)
	if not condition:
		errors += 1

func _ready() -> void:
	for site in Sites.COUNT:
		_patrol(site)
		_timer(site)
		_sleeping_save(site)
		_pressure(site)
	_defence()
	_commit()
	_records()
	print("HABITAT failures: ",errors)
	get_tree().quit(int(errors>0))

func _can_see(_unit,_slot:int) -> bool:
	return clear

func _hit(_unit,_slot:int) -> void:
	strikes += 1

func _steps(pack:Pack,n:int,players:Dictionary) -> void:
	var feet := []
	for p:Vector2 in players.values():
		feet.append(Vector3(p.x,.47,p.y))
	for i in n:
		now += DT
		pack.step(DT,now,1,players,feet,_can_see,_hit)

func _fresh(site:int) -> Pack:
	now = START
	clear = true
	strikes = 0
	var pack := Pack.new(site,SEED,now)
	pack.wake(now)
	return pack

func _patrol(site:int) -> void:
	var pack := _fresh(site)
	var quiet := true
	var modes := [[],[],[]]
	var last := [-1.,-1.,-1.]
	var previous := [Mode.DOWN,Mode.DOWN,Mode.DOWN]
	var spent := [0.,0.,0.]
	for i in 7200:
		_steps(pack,1,{})
		for j in Sites.SIZE:
			var unit := pack.members[j]
			quiet = quiet and Sites.RANGE[site].has_point(unit.point) and unit.target==Unit.NO_SLOT
			if unit.mode!=previous[j]:
				if last[j]>START+DT:
					spent[j]=minf(spent[j],now-last[j])
				else:
					spent[j]=INF
				last[j]=now
				previous[j]=unit.mode
			if unit.mode not in modes[j]:
				modes[j].append(unit.mode)
	verify(quiet and strikes==0,"roam inside "+Sites.TITLES[site]+" without an observer or quest")
	for j in Sites.SIZE:
		verify(modes[j].size()==4 and spent[j]>.49,"walk, feed, look and rest without flicker "+str(pack.members[j].id))
		verify(pack.members[j].drop.is_finite()==(Sites.KIND[site]==Sites.GLADE),"one peaceful shed per bellhorn, no free badges")
	var runner := pack.members[0]
	var blocked:Vector2 = runner.route[runner.leg]
	var original := runner.leg
	var furthest := 0.
	var left := false
	for i in 1400:
		now += DT
		pack.step(DT,now,1,{},[Vector3(blocked.x,.47,blocked.y)],_can_see,_hit)
		if runner.leg!=original:
			left = true
			furthest = maxf(furthest,runner.point.distance_to(blocked))
	verify(left and furthest>2. and runner.point.distance_to(blocked)>.99,
			"%s walks round a blocked stop (leg %d to %d, %.2fm clear, %.2fm now)"%[
				Sites.TITLES[site],original,runner.leg,furthest,runner.point.distance_to(blocked)])

func _timer(site:int) -> void:
	var pack := _fresh(site)
	_steps(pack,645,{})
	pack.sleep_at(now)
	var saved := pack.snapshot(now)
	var restored := Pack.new(site,1,now)
	restored.restore(JSON.parse_string(JSON.stringify(saved,"",false,true)),now)
	var gap := 0.
	for i in Sites.SIZE:
		gap = maxf(gap,pack.members[i].point.distance_to(restored.members[i].point))
	verify(gap<=.09,"continuous handoff to a saved route")
	now += 30.*Pack.DAY+65.
	pack.wake(now)
	restored.wake(now)
	for j in Sites.SIZE:
		verify(pack.members[j].point.distance_to(restored.members[j].point)<.002,"a late observer finds the same traveller after a month")

func _sleeping_save(site:int) -> void:
	var live := _fresh(site)
	_steps(live,124,{})
	var traveller := live.members[0]
	traveller.return_home(now)
	live.sleep_at(now)
	# Save halfway through a long absence, and reload before going back.
	var left_at := now
	now += 73.
	var elsewhere := live.snapshot(now)
	verify(elsewhere.members[0].departed==left_at,"saving in town preserves last departure "+str(site))
	var copy := Pack.new(site,SEED,now)
	copy.restore(elsewhere,now)
	now += 33.
	live.wake(now)
	copy.wake(now)
	for i in Sites.SIZE:
		var a := live.members[i]
		var b := copy.members[i]
		verify(a.mode==b.mode and a.point.distance_to(b.point)<.003 and a.leg==b.leg,"mid-journey save preserves patrol "+str(a.id))

func _pressure(site:int) -> void:
	var pack := _fresh(site)
	var first := pack.members[0]
	pack.hit(first,0,first.point,35,now)
	verify(pack.disturbed(now) and first.mode==Mode.WARN and first.hp==Sites.MAX_HP[Sites.KIND[site]]-35,"a real impact disturbs the group")
	pack.hit(first,0,first.point,100,now)
	pack.hit(first,0,first.point,100,now)
	var first_find := first.haul and not first.drop.is_finite() if first.kind==Sites.GLADE else first.drop.is_finite() and not first.haul
	verify(pack.toll==1 and first_find and pack.living()==2,"one defeat and one find per creature")
	pack.hit(pack.members[1],0,first.point,100,now)
	verify(pack.members[1].come_back-first.come_back>=Pack.STAGGER,"replacement times are staggered")
	var copy := Pack.new(site,SEED,now)
	copy.restore(pack.snapshot(now),now)
	pack.sleep_at(now)
	now = first.come_back-1.
	copy.wake(now)
	verify(copy.living()==1 and copy.toll==2 and not copy.disturbed(now),"reopening cannot reroll population or prolong anger")
	now += 2.
	copy.step(DT,now,1,{},[],_can_see,_hit)
	verify(copy.living()==1,"no visible respawn when a timer expires in sight")
	pack.wake(now)
	verify(pack.living()==2 and pack.members[0].hp>0 and pack.toll==2,"one unobserved return, local toll preserved")

func _defence() -> void:
	var pack := _fresh(Sites.GLADE)
	_steps(pack,540,{0:Vector2(-27,-198)})
	verify(strikes==0 and pack.members[0].target==Unit.NO_SLOT,"an unprovoked observer can walk beside a grazing herd")
	_steps(pack,680,{1:Sites.HEART})
	verify(strikes>=1,"the glade is defended even without a quest or prior attack")
	_steps(pack,265,{})
	verify(pack.members.all(func(u): return u.target==Unit.NO_SLOT),"disengage when the last traveller leaves")
	var camp := _fresh(Sites.CAMP)
	var scout := camp.members[0]
	var visitor := {3:scout.point+Vector2.RIGHT*1.2}
	clear = false
	_steps(camp,185,visitor)
	verify(strikes==0 and scout.target==Unit.NO_SLOT,"no warning or hit through an obstruction")
	clear = true
	_steps(camp,20,visitor)
	verify(scout.mode==Mode.WARN and strikes==0,"notice before a first attack")
	clear = false
	_steps(camp,225,visitor)
	verify(scout.target==Unit.NO_SLOT and strikes==0,"give up on lost sight")

func _commit() -> void:
	var camp := _fresh(Sites.CAMP)
	var scout := camp.members[0]
	var ahead := scout.point+Vector2.DOWN*1.21
	var input := {2:ahead}
	for i in 180:
		_steps(camp,1,input)
		if scout.mode==Mode.WINDUP:
			break
	verify(scout.mode==Mode.WINDUP and strikes==0,"committed attack has a visible tell")
	var yaw := scout.heading
	input[2] = scout.point+Vector2.LEFT*1.3
	_steps(camp,ceili(Unit.WINDUP[1]/DT)+1,input)
	verify(scout.mode==Mode.SWING and yaw==scout.heading and strikes==0,"side step avoids the committed direction")

func _records() -> void:
	var data := [_fresh(0).snapshot(START),_fresh(1).snapshot(START)]
	verify(Pack.valid([]) and Pack.valid(JSON.parse_string(JSON.stringify(data))),"legacy and current wildlife are valid")
	for pair in [["hp",-1],["hp",1.1],["day",INF],["return_at",1],["start",[4,3]],["drop",[0]],["departed",NAN],["leg",6]]:
		var bad := data.duplicate(true)
		bad[1].members[0][pair[0]] = pair[1]
		verify(not Pack.valid(bad),"reject invalid "+str(pair[0]))
