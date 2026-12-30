extends Node3D

const R=preload("res://room_3d/expeditions/keep/roster.gd")
const X=preload("res://room_3d/expeditions/keep/effects.gd")
const Companion=preload("res://room_3d/expeditions/keep/companion.gd")
const PACK_LIMIT=10
const SPIRITS=4
const STAGGER=2.6
const COUNTER_DAMAGE=1.5
const JAIL_LINKS=3
const RING_LINKS=2
const Aster=preload("res://room_3d/expeditions/keep/keepers/aster.gd")
const Acts=[preload("res://room_3d/expeditions/keep/duels/storm.gd"),preload("res://room_3d/expeditions/keep/duels/leaves.gd"),preload("res://room_3d/expeditions/keep/duels/choir.gd"),preload("res://room_3d/expeditions/keep/duels/tide.gd"),preload("res://room_3d/expeditions/keep/duels/lanterns.gd"),preload("res://room_3d/expeditions/keep/duels/time.gd")]
const MOVES=[
	[["Winterglass",8.7,"Find shelter, watch for fangs"],["Glass hunt",7.16,"Kill the wolves, evade the bolts"],["Twin claws",5.28,"Roll past the leap, then guard"]],
	[["Loose leaves",7.91,"Dodge as the marks turn red"],["Wing rush",5.82,"Sidestep out of the long lane"],["Sealed in wax",5.69,"Leave each seal before it lands"]],
	[["Bass drop",13.65,"Jump the expanding beat"],["High notes",8.46,"Jump through the hollow hoops"],["Cinder volley",7.36,"Keep circling the cinders"]],
	[["Double snap",5.36,"Block or dodge both claws"],["Riptide",7.86,"Run through each opening"],["Pufferfish",8.56,"Escape each trio before the fuses burn"]],
	[["Soul hook",3.64,"Dodge across the chain"],["Lantern prison",6.58,"Break three gold links"],["Chain tide",5.42,"Jump the two chains"],["Procession",8.34,"Bait the spirits into his lantern"],["Seven locks",5.77,"Hit the gold lock twice"]],
	[["First embers",4.32,"Ten charges · Watch the fuses"],["Aster",8.4,"Leave the dragon’s marked breath"],["Stolen seconds",5.9,"Find a gap before the watches move"],["Recall",5.66,"Dodge after the blue echo brings you back"],["Rekindle",5.28,"Gold restores the ten original traps"],["Final hour",8.64,"Jump the two clock hands"],["Second chance",3.98,"Land a hit to stop the heal"]]
]
const Y=Vector3.UP
var game
# Only an explicitly selected attack drill has coaching. No-defeat practice
# otherwise reads exactly like a hunt, even with control hints enabled.
var coaching:bool:
	get:return game!=null and game.drill>=0 and game.help
var hero
var fx
var id=0
var model
var dragon
var drakes=[]
var dial
var motion=preload("res://room_3d/expeditions/keep/keeper_motion.gd").new()
var leap=0.
var flex=0.
var howl=0.
var swipe=0.
var lunge=0.
var summons=[]
var pending_fangs=0.
var stun_left=0.
var fracture=Vector3.ZERO
var counters=0
var links=0
var link_fx=0.
var spirit_pairs=0
var hook_result=""
var back_lights=0.
var cast_side=0.
var clamp_open=0.
var active_claw=0.
var claw_phase=0.
var storm_turn=0
var wolf_strikes=0
var chimes=0
var serial=0
var echo
var pos=Vector3.ZERO
var start=Vector3.ZERO
var heading=0.
var floor_pos=Vector3.ZERO
var gap=Vector3.ZERO
var hp=0.
var max_hp=1.
var hit_radius=1.
var aim_y=1.3
var alive=true
var age=0.
var prev=-1.
var dt=0.
var length=0.
var index=0
var caption=""
var tip=""
var data={}
var phase=-1.
var cycle=0
var interlude=false
var active=false
var immune=false
var wings=1.
var ward=false
var lock_pos=Vector3.ZERO
var cage=false
var cage_at=Vector3.ZERO
var cage_extent=1.95
var flash=0.
var level=0
var cast_slots=[]
var record=[]
var actions=[]
var damage_log=[]
var cleared=[]
var dir=Vector3.BACK
var has_dragon=false

func build(g,number:int):
	game=g
	id=number
	hero=g.hero
	fx=g.fx
	model=R.MODELS[id].new()
	model.build(self,R.NAMES[id])
	model.base.scale=Vector3.ONE*R.SCALE[id]
	hit_radius=R.BODY[id]
	aim_y=R.HEIGHT[id]
	max_hp=R.LIFE[id]
	if id==5:
		for kind in 3:
			var hatchling=Aster.new()
			hatchling.build_drake(self,kind)
			hatchling.base.hide()
			drakes.append(hatchling)
		dragon=drakes[0]
		dial=g.k.group(self,"Final hour",Y*.063)
		preload("res://room_3d/expeditions/keep/timepiece.gd").face(g.k,dial,true)
		dial.rotation.x=-PI/2.
		dial.hide()
		echo=preload("res://room_3d/oracle_model.gd").new()
		add_child(echo)
		echo.build(g.k,0,preload("res://room_3d/character_look.gd").preset(5))
		var ghost=StandardMaterial3D.new()
		ghost.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		ghost.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		ghost.albedo_color=Color("65cdff9d")
		for n in echo.find_children("*","MeshInstance3D",true,false):
			n.material_override=ghost
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		echo.hide()
		# The outer row is offset to leave diagonal corridors between fuses.
		for j in 10:
			var outer=j>=5
			cast_slots.append(R.direction(TAU*(float(j%5)+(.5 if outer else 0.))/5.)*(9.08 if outer else 4.76))
	if id in [0,4]:
		for j in (PACK_LIMIT if id==0 else SPIRITS):
			var unit=Companion.new()
			add_child(unit)
			unit.build(self,j,id==0)
			summons.append(unit)
	reset()

func dismiss():
	for ally in summons:ally.despawn()
	game.clear_aim()

func call_ally(where):
	for ally in summons:
		if ally.visible:continue
		serial+=1
		ally.summon(where,serial)
		return ally
	return null

func count_allies()->int:
	var n=0
	for ally in summons:
		if ally.visible:n+=1
	return n

func reset():
	dismiss()
	motion.reset()
	leap=0.
	flex=0.
	howl=0.
	swipe=0.
	lunge=0.
	pending_fangs=0.
	stun_left=0.
	counters=0
	links=0
	link_fx=0.
	spirit_pairs=0
	hook_result=""
	back_lights=0.
	cast_side=0.
	clamp_open=0.
	active_claw=0.
	storm_turn=0
	wolf_strikes=0
	chimes=0
	active=false
	hp=max_hp
	alive=true
	immune=false
	ward=false
	cage=false
	flash=0.
	cycle=0
	index=0
	level=0
	heading=0.
	wings=1.
	pos=Vector3(0.,0.,-3.54)
	interlude=false
	phase=-1.
	age=0.
	prev=-1.
	tip=""
	caption=""
	data.clear()
	record.clear()
	actions.clear()
	damage_log.clear()
	cleared.clear()
	model.base.transform=Transform3D(Basis.from_scale(Vector3.ONE*R.SCALE[id]),pos)
	model.base.visible=true
	aux_hide()

func aux_hide():
	has_dragon=false
	for hatchling in drakes:hatchling.base.hide()
	if dial:dial.hide()
	if echo:echo.hide()


static func drill_choices(who):
	var moves=MOVES[who].duplicate()
	if who==5:
		moves[1]=["Dragon solo",8.4,"Aster, Rime and Volta take turns"]
		moves.append(["Twin dragons",8.4,"Follow the open path between both spells"])
	if who==4:
		moves.append(["Grave sweep",3.71,"Jump the arm to shatter the lantern"])
		moves.append(["Borrowed light",5.96,"Strike the gold spirit before he swaps"])
	if who==0:moves.append(["Storm with wolves",8.7,"Defend the refuge as the pack grows"])
	return moves

func drill_index():
	if id==5 and game.drill==7:return 1
	if id==0 and game.drill==3:return 0
	return maxi(0,game.drill)

func launch():
	reset()
	active=true
	start_cast(drill_index())

func start_cast(which:int):
	aux_hide()
	age=0.
	prev=-.01
	data={}
	index=which
	links=0
	stun_left=0.
	link_fx=0.
	hook_result=""
	back_lights=0.
	clamp_open=0.
	active_claw=0.
	cast_side=0.
	var desc=MOVES[id][which] if which<MOVES[id].size() else drill_choices(id)[which]
	length=desc[1]
	caption=desc[0]
	tip=desc[2]
	if id==5 and index==1:
		var duo=game.drill==7 or (game.drill<0 and hp<max_hp*.5)
		var lead=cycle%3
		data.types=[lead,(lead+1)%3] if duo else [lead]
		dragon=drakes[lead]
		caption=Aster.NAMES[lead]
		if duo:caption+=" & "+Aster.NAMES[(lead+1)%3]
	if id==0 and game.drill==3 and which==0:
		for j in mini(10,2+cycle*2):call_ally(R.direction(j*2.4)*6.)
	actions.append(caption)
	phase=0.
	start=R.flat(pos)
	immune=false
	cage=false
	ward=false
	interlude=false
	dir=(R.flat(hero.position)-start).normalized()
	if dir.length_squared()<.01:dir=Vector3.BACK
	game.cue("tell",.9+float(id)*.048)

func next_cast():
	if game.drill>=0:
		dismiss()
		cycle+=1
		hp=max_hp
		game.hero.hp=game.hero.HEALTH
		game.hero.stamina=100.
		game.hero.tonic=3
		start_cast(drill_index())
		return
	var which=index+1
	if which>=MOVES[id].size():
		which=0 if id!=5 else 1
		cycle+=1
	start_cast(which)

func lamp_point():
	return model.joint.flame.global_position

func break_lantern():
	if id!=4 or stun_left>0. or cage or not alive:return
	var where=lamp_point()
	fracture=where
	dismiss()
	counters+=1
	game.cue("break",.765)
	game.cue("fracture")
	game.pad.vibration(.52,.169)
	game.message("Lantern shattered   ·   Counter!" if coaching else "Lantern shattered",1.18)
	game.pop(where+Y*.6,"Stunned",X.GOLD)
	fx.eruption(where,1.692,3)
	fx.puff(where,X.MINT,2.1)
	fx.puff(where,X.GOLD,1.37)
	opening()
	length=STAGGER
	stun_left=STAGGER
	back_lights=0.
	caption="Lantern shattered"
	tip="Strike now   ·   +50% damage"

func opening():
	interlude=true
	age=0.
	prev=-.01
	phase=-1.
	immune=false
	cage=false
	ward=false
	wings=1.
	data.clear()
	aux_hide()
	length=1.67 if hp>max_hp*.37 else 1.24
	links=0
	clamp_open=0.
	active_claw=0.
	back_lights=0.
	caption="Opening"
	tip="Close in and strike" if game.drill<0 else "Attack repeats in a moment"
	start=R.flat(pos)
	pos=start

func passed(t:float)->bool:
	return prev<t and age>=t

func unit(begin:float,finish:float)->float:
	return clampf((age-begin)/(finish-begin),0.,1.)

func aim(point:Vector3,weight=7.):
	var v=point-pos
	if R.flat(v).length_squared()>.0001:
		heading=lerp_angle(heading,R.yaw(v),1.-exp(-dt*weight))

func slide(dest:Vector3,begin:float,end:float,h:float,source=null):
	var f=unit(begin,end)
	var from=start if source==null else source
	pos=R.flat(from).lerp(R.flat(dest).limit_length(R.RADIUS-hit_radius),smoothstep(0.,1.,f))+Y*(4.*f*(1.-f)*h)

func chase(speed:float,stop:float):
	var d=R.flat(floor_pos-pos)
	if d.length()>stop:
		pos+=d.normalized()*minf(d.length()-stop,speed*dt)
	aim(floor_pos)

func tick(delta:float):
	if not alive: return
	dt=delta*game.arms.rate()
	flash=maxf(0.,flash-delta)
	floor_pos=R.flat(hero.position)
	gap=floor_pos-R.flat(pos)
	age+=dt
	level=1 if hp<max_hp*.46 else 0
	# Time spells only read history. No change here can erase health or inputs.
	if id==5:
		record.push_back(floor_pos)
		if record.size()>300: record.pop_front()
	leap=0.
	flex=0.
	howl=0.
	swipe=0.
	claw_phase=0.
	cast_side=0.
	active_claw=0.
	clamp_open=0.
	lunge=0.
	phase=clampf(age/length,0.,1.)
	link_fx=maxf(0.,link_fx-dt)
	if stun_left>0.:
		phase=-1.
		stun_left=maxf(0.,length-age)
		Acts[4].shattered(self)
	elif interlude:
		phase=-1.
		if id==3:
			Acts[3].scuttle(self,2.93,3.14)
		elif id in [0,2]:
			chase(3.06,hit_radius+1.16)
		else:
			chase(1.72,3.14)
		if id==5: Acts[5].fragments(self)

	else:
		Acts[id].play(self)
	pending_fangs=maxf(0.,pending_fangs-dt)
	for ally in summons:ally.tick(dt)
	prev=age
	pose(game.time)
	if id==0 and index==2 and not interlude:Acts[0].rake(self)
	if id==3 and index==0 and not interlude:Acts[3].contact(self)
	if age>=length:
		if interlude: next_cast()
		else: opening()

func pose(t:float):
	model.base.position=pos
	model.base.rotation=Vector3(0.,heading,0.)
	motion.animate(self,t,dt if active else 1./60.)
	if flash>0.:
		model.base.rotation.x=-.081*sin(PI*flash/.148)
		model.root.rotation.z+=.035*sin(PI*flash/.148)
	if id==1:
		for s in [-1.,1.]:
			var leaf=model.joint["leaf"+str(s)]
			leaf.scale=Vector3(wings,1.+(wings-1.)*.72,wings)

func attack_target()->Vector3:
	return lock_pos if ward else pos+Y*aim_y

func hit(amount:float,contact:Vector3,weapon:int,cut:int,electric=false):
	if not alive: return false
	if ward:
		links=maxi(0,links-1)
		link_fx=.23
		if links>0:
			game.fx.puff(lock_pos,X.GOLD,.64)
			game.cue("lock",1.35-.167*links)
			game.pad.vibration(.23,.074)
			game.pop(lock_pos+Y*.42,"1 link left" if links==1 else "%d links left"%links,X.GOLD)
			return true
		ward=false
		hero.freeze=0.
		cage=false
		game.cue("break")
		game.fx.puff(lock_pos,X.GOLD,1.34)
		cleared.append(caption)
		game.message("Lock broken",1.04)
		game.pop(lock_pos,"Released",X.GOLD)
		return true
	if immune: return false
	if stun_left>0.:amount=roundf(amount*COUNTER_DAMAGE)
	hp=maxf(1. if game.drill>=0 else 0.,hp-amount)
	flash=.148
	damage_log.append(amount)
	if not electric:hero.fighter.impact(contact,-hero.basis.z,weapon,cut,false)
	game.pop(contact+Y*.33,str(int(amount)),X.FLARE)
	game.pad.vibration(.21 if cut!=2 else .33,.075)
	if id==5 and index==6 and not interlude and not data.has("heal"):
		data.heal=false
		cleared.append("Heal interrupted")
		game.cue("break")
		game.message("Heal interrupted",1.1)
		game.fx.puff(pos+Y*1.95,X.GOLD,2.02)
	if hp<=0:
		alive=false
		dismiss()
		aux_hide()
		game.cue("win")
		fx.puff(pos+Y*1.64,R.ACCENTS[id],2.68)
	return true

func blast(p:Vector3,r:float,damage:float,c:Color,block=false,height=4.):
	if id==2:fx.eruption(p,r,0)
	if id==5:fx.eruption(p,r,2 if c==X.FLAME else 4)
	if id==1:fx.eruption(p,r*.6,2)
	fx.puff(p+Y*.35,c,r*.457)
	game.cue("boom",1.+.08*sin(game.time*4.094))
	if floor_pos.distance_to(R.flat(p))<r+.19 and hero.position.y<height:
		hero.hit(damage,p,block)

func wave(from:Vector3,t:float,speed:float,damage:float,color:Color,high=.53):
	if t<0 or t>2.9:return
	var radius=speed*t
	fx.arc(from+Y*.11,radius,.328,Color(color,.62),0,TAU,64)
	fx.arc(from+Y*.21,radius,.133,color,0,TAU,68)
	fx.arc(from+Y*.26,radius-.14,.058,X.WHITE,0,TAU,64)
	if absf(R.flat(hero.position).distance_to(from)-radius)<.326 and hero.position.y<high:
		hero.hit(damage,from,false,.78,true,true)

func path_damage(a:Vector3,b:Vector3,radius:float,hit_damage:float,can_block:bool=true,h=2.):
	if hero.position.y>=h:return
	var near=Geometry3D.get_closest_point_to_segment(floor_pos,R.flat(a),R.flat(b))
	if floor_pos.distance_to(near)<=radius+.19: hero.hit(hit_damage,a,can_block,1.,true)
