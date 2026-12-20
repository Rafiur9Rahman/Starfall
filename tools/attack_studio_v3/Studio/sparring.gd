extends RefCounted
## Review setup only. Both performers use the same animation clock. Rewinding
## derives hand positions, guard deflection and the impact point from that clock.
const Puppet:=preload("res://performer.gd")
const Score:=preload("res://score.gd")
const Court:=preload("res://court.gd")
const Kit:=preload("res://room_3d/kit.gd")
const SOLO:=0
const EQUIPPED:=1
const ATTACK:=2
const DEFEND:=3
const GAP:=2.316
const BUTTONS:=["Sword only","Sword + shield","Attack shield","Block cuts"]
var hero:Puppet
var partner:Puppet
var attacker:Puppet
var blocker:Puppet
var court:Court
var mode:=0
var held:=0.
var enabled:=false
var paired:=false
var guard_now:=0.
var hit_points:=PackedVector3Array()
var shadows:Array[Node3D]=[]
var actor_sides:=[1.,-1.,0.]

func _init(player:Puppet,k:Kit,parent:Node3D,track:Score,arena:Court) -> void:
	hero=player
	court=arena
	partner=Puppet.new(k,parent,track,Score.SWORD,1)
	partner.m.position=Vector3.BACK*GAP
	partner.m.rotation.y=PI
	partner.m.visible=false
	partner.guard.active=true
	for i in 3:
		var shade:=court._shadow(partner.m,.57 if i<2 else 1.06,.61 if i<2 else .8,.44 if i<2 else .26)
		shadows.append(shade)
	for impact in Score.CONTACTS[0]:
		hero.pose(impact)
		hit_points.append(hero.tip)
	hero.pose(0.)

func prepare(k:int,f:float) -> void:
	enabled=k==Score.SWORD and mode!=SOLO
	paired=enabled and mode>=ATTACK
	partner.m.visible=paired
	hero.guard.active=enabled
	hero.deflected=false
	partner.deflected=false
	hero.guard.reset()
	partner.guard.reset()
	attacker=partner if paired and mode==DEFEND else hero
	blocker=hero if attacker==partner else partner
	if k!=Score.SWORD:return
	guard_now=0.
	if not paired:
		if enabled:hero.guard.raised=held
		hero.pose(f)
		return
	partner.strikes=hero.strikes
	attacker.deflected=true
	if mode==ATTACK:attacker.guard.raised=held
	attacker.pose(f)
	var count:=attacker.strikes
	var last:float=Score.CONTACTS[0][count-1]
	var guard:=blocker.guard
	guard.raised=Puppet.pulse(f,17.,32.,last+15.,last+38.)
	guard_now=guard.raised
	if count==3:guard.lift=Puppet.pulse(f,95.,113.,117.,130.)
	for i in count:
		var age:float=f-Score.CONTACTS[0][i]
		if age<0. or age>25.:continue
		var weight:=1. if i==2 else .73
		var kick:=weight*sin(minf(age/6.,1.)*PI*.5)*exp(-maxf(age-4.,0.)*.137)*(1.-smoothstep(16.,25.,age))
		guard.recoil=kick
		guard.side=actor_sides[i]*kick
	blocker.pose(0.)
	for j in 2:
		var at:=partner.feet[j]
		shadows[j].position=Vector3(at.x,.006,at.z+.035)
		shadows[j].scale=Vector3.ONE*clampf(1.-(at.y-.11)*5.,.5,1.)
	shadows[2].position=Vector3(partner.m._hips.position.x,.004,partner.m._hips.position.z)

func frame_view(view:int) -> void:
	if not paired:return
	court.target.visible=false
	var idx:=clampi(view,0,5)
	var theta:float=[1.91,-1.225,2.751,1.39,1.571,.571][idx]+court.turn
	var pitch:=clampf([.263,.31,.524,.187,.15,.301][idx]+court.tilt,.04,1.1)
	var mid:=Vector3(0.,1.035,GAP*.5)
	court.camera.size=[3.09,3.12,3.45,2.86,3.17,3.33][idx]*court.zoom_factor
	court.camera.position=mid+Vector3(-sin(theta)*cos(pitch),sin(pitch),cos(theta)*cos(pitch))*13.
	court.camera.look_at(mid,Vector3.UP)

func contact(i:int) -> Vector3:
	return attacker.m.to_global(hit_points[i])

func examine(steps:int,setup:int,manual:=false) -> Dictionary:
	# Sweep the rim, shield surface and shoulder-height grip, including partial
	# combinations. Sample at twice game rate and in either attack direction.
	var minval:={}
	var frames:={}
	mode=setup
	hero.strikes=steps
	held=0.
	for tick in (61 if manual else int(Score.CUT_LENGTH[steps-1]*2.)+1):
		var f:=tick*.5
		if manual:held=f/30.
		prepare(0,17. if manual else f)
		for fighter:Puppet in ([attacker,blocker] if paired else [hero]):
			var guard:=fighter.guard
			var actor:=fighter.m
			var box:=guard.root.global_transform
			var hood:=actor._head.to_global(Vector3.UP*.33)
			var palm:=actor._elbows[1].to_global(Vector3.DOWN*Puppet.Model.WRIST)
			var near:=Vector3.ZERO
			var low_head:=9.
			var low_leg:=9.
			var low_floor:=9.
			var low_edge:=9.
			var start:=fighter.weapon.to_global(Vector3.DOWN*.184)
			var end:=actor.to_global(fighter.tip)
			for v:Vector2 in guard.SHAPE:
				for w in [.5,1.]:
					for h in [.075,.143]:
						var pt:=box*Vector3(v.x*w,v.y*w,h)
						low_floor=minf(low_floor,pt.y)
						low_head=minf(low_head,pt.distance_to(hood))
						low_edge=minf(low_edge,pt.distance_to(Geometry3D.get_closest_point_to_segment(pt,start,end)))
						for j in 2:
							near=Geometry3D.get_closest_point_to_segment(pt,actor._thighs[j].global_position,actor._shins[j].global_position)
							low_leg=minf(low_leg,near.distance_to(pt))
			var values:={"hand":-palm.distance_to(box.origin),"error":-maxf(fighter.reach_error,guard.hand_error),"feet":-fighter.step_error,
				"floor":low_floor,"hood":low_head,"leg":low_leg,"edge":low_edge}
			if fighter==blocker and paired:
				var tip:=guard.root.to_local(attacker.m.to_global(attacker.tip))
				if absf(tip.x)<.295 and absf(tip.y)<.32:values["block"]=tip.z
				var clash:=Geometry3D.get_closest_points_between_segments(start,end,attacker.weapon.global_position,attacker.m.to_global(attacker.tip))
				values["blades"]=clash[0].distance_to(clash[1])
			for key in values:
				if not minval.has(key) or minval[key]>values[key]:
					minval[key]=values[key]
					frames[key]=f
	var report:="Fit "+str(mode)+"/"+str(steps)+(" raise" if manual else "")
	for key in minval:
		report+=str(" ",key," ",snappedf(minval[key],.00001),"@",frames[key])
	print(report)
	held=0.
	return minval

func probe() -> void:
	for idx in [1,2,3]:examine(3,idx)
	examine(3,1,true)
	for mode_id in [1,2,3]:
		mode=mode_id
		for j in [0,31,38,39,40,41,42,43,46,52,66,75,76,77,78,79,80,83,87,99,109,114,116,117,118,119,120,122,124,130,140,159]:
			prepare(0,j)
			var target:=blocker.guard.root
			var p:=attacker.m.to_global(attacker.tip)
			var gap:=target.to_local(p)
			print("Shield ",mode," f ",j," relative ",gap.snapped(Vector3.ONE*.001)," face ",blocker.guard.face().snapped(Vector3.ONE*.001)," wrist ",snappedf(attacker.guard.hand_error,.001)," ",snappedf(blocker.guard.hand_error,.001))
