extends RefCounted
## Nightfall's original leg and arm lengths, wrists and cape. Local +Z is forward.
const Model := preload("res://room_3d/oracle_model.gd")
const Kit := preload("res://room_3d/kit.gd")
const Samples := preload("res://room_3d/combat_samples.gd")
const ItemBox:=preload("res://room_3d/combat_item_box.gd")
const Archery := preload("res://room_3d/combat_archery.gd")
const Guard:=preload("res://room_3d/combat_shield.gd")
const Score := preload("res://room_3d/expeditions/shared/combat_score.gd")
const Catalogue:=preload("res://room_3d/armoury/models/catalogue.gd")
const Formation:=preload("res://room_3d/expeditions/keep/item_formation.gd")
const RIGHT:=0
const LEFT:=1
const PALM_OFFSET:=.037
const GRIPPING_ARM:=Model.WRIST+PALM_OFFSET
const HILT:=Vector3.DOWN*GRIPPING_ARM
const AIM_DRAW:=.738
const LOW_GRIP:=Vector3(.432,-.035,.029)
const PACK_OFFSET:=Vector3(0.,.115,-.376)
const BOW_TARGET:=Vector3(0.,.953,3.16)
const SPELL_TARGET:=Vector3(0.,.953,3.52)
const CIRCLE_CENTER:=Vector3(0.,SPELL_TARGET.y,1.23)
const STAFF_ANCHOR:=Vector3(.44,.793,.245)
const STAFF_SEAT:=.068
const BOW_HOLD:=Vector3(.34,.122,.338)
const Grozabrand:=preload("res://room_3d/expeditions/shared/lightning/forge.gd")
var edge_tip:=Samples.BLADE_TIP
var electrified:=false
const UNIT_TO_RAD:=PI/180.
var m:Model
var kind:int
var strikes:=3
var guard:Guard
var deflected:=false
var hand:int
var grip:Node3D
var pack:Node3D
var pivot:Node3D
var release_clip:MeshInstance3D
var weapon:Node3D
var _kit:Kit
var variant:=0
var charge:=0
var _lights:Array[Node3D]=[]
var _edge_face:=Samples.DOWN_EDGE
var focus_tip:=Score.CRYSTAL
var _allow_weave:=true
var _pending_reveal:=true
var _weave:Formation
var bow:Archery
var item_box:=false
var summon:ItemBox
var score:Score
var reach_error:=0.
var draw_error:=0.
var step_error:=0.
var draw:=0.
var arrows:=0.
var nock_at:Vector3
var tip:Vector3
var anchor:Vector3
var spell_launch:=CIRCLE_CENTER
var casting_palm:=Vector3.ZERO
var palm_gesture:Node3D
var tween_pos:=0.
var resting:=0.
var idle_clock:=0.
var feet:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var mittens:Array[MeshInstance3D]=[]
var knuckle:MeshInstance3D
# Local response layered over the ready stance. Never change the timing of
# a strike, a held staff, a draw or the geometry of a braced shield.
const SAG := .067
const STOOP := .29
const FLINCH := .16
const REDIRECT := Vector2(3.,8.)
const BOUNCE := .095
const REDIRECT_UP := .24
var tired := 0.
var flinch := 0.
var travel:=Vector3.ZERO
var aim_target:=BOW_TARGET

# Fit the approved sockets directly to the traveller and their current
# sleeves, skin and cape. Keep the existing model and physics body.
func _init(k:Kit, actor:Model, track:Score, typ:int, sparring:=false, use_grozabrand:=false) -> void:
	_kit=k
	_allow_weave=not sparring
	kind=typ
	score=track
	m=actor
	hand=RIGHT if kind==Score.SWORD else LEFT
	var props:=Samples.new(k)
	grip=k.group(m._elbows[hand],"Hand socket",HILT)
	_fingers(k)
	electrified=typ==Score.SWORD and use_grozabrand
	if electrified:edge_tip=Grozabrand.TIP
	weapon=Grozabrand.new().build(m._body) if electrified else props.make(m._body,typ,typ,true)
	match kind:
		Score.SWORD:
			guard=Guard.new(k,m._body,sparring)
		Score.BOW:
			_pack(k,props,typ)
			bow=Archery.new(k,weapon,typ)
			summon=ItemBox.new(weapon,bow)
		Score.STAFF:
			_spell_fingers(k)

# Swap the prop without disturbing the actor, wrist IK, shield, quiver,
# animation clock or any other player's copy of the scene.
func set_variant(index:int) -> void:
	if electrified:return # Grozabrand has a dedicated lightning rig.
	if index<0 or index>3:index=0
	if index==variant:return
	_reset_weave()
	var previous:=weapon
	variant=index
	charge=0
	_lights.clear()
	edge_tip=Samples.BLADE_TIP
	_edge_face=Samples.DOWN_EDGE
	focus_tip=Score.CRYSTAL
	previous.hide()
	previous.get_parent().remove_child(previous)
	previous.queue_free()
	if variant==0:
		weapon=Samples.new(_kit).make(m._body,kind,kind,true)
	else:
		weapon=Catalogue.make(m._body,kind,variant)
		var housing:=weapon.get_node("Upper") if kind==Score.BOW else weapon
		for level in 3:
			_lights.append(housing.get_node("Charge%d"%(level+1)))
		match kind:
			Score.SWORD:
				edge_tip=weapon.get_node("Tip").position
				_edge_face=Catalogue.EDGES[variant-1]
			Score.STAFF:
				focus_tip=weapon.get_node("Focus").position
	if kind==Score.BOW:
		# Fitted limbs use Willowbank nock coordinates. Archery owns
		# the one real string, both hinges and the moving arrow.
		bow=Archery.new(_kit,weapon,kind)
		summon=ItemBox.new(weapon,bow)

func set_charge(current:int) -> void:
	var amount:=clampi(current,0,3) if variant else 0
	if amount==charge:return
	charge=amount
	for i in _lights.size():_lights[i].visible=i<amount

# Show a single formation on equip, never on a cut, shield toggle or
# animation loop. Item Box bows have their own authored handoff.
func _reset_weave() -> void:
	if _weave:
		_weave.reset()
		_weave=null
	_pending_reveal=true

func reveal(fighter,delta:float,visible:bool) -> void:
	if not _allow_weave or kind==Score.BOW:return
	if _pending_reveal:
		_pending_reveal=false
		if visible:
			_weave=Formation.new()
			_weave.play(fighter)
	if not _weave:return
	if visible:
		_weave.tick(fighter,fighter.effects,delta)
	else:
		_weave.reset()
	if not _weave.is_active():_weave=null

func detach() -> void:
	_reset_weave()
	if not is_instance_valid(m) or m.is_queued_for_deletion():
		return
	for child in mittens:
		child.show()
	for part in [grip,knuckle,weapon,pack,palm_gesture,guard.root if guard else null]:
		if part:
			part.hide()
			# A rapid swap can recreate this model before the deletion queue runs.
			if part==weapon and variant!=0 and part.get_parent():
				part.get_parent().remove_child(part)
			part.queue_free()
	m.clear_training_pose()
	m.pose(0.,0.,0.)

const ARROW_END:=Archery.SHAFT+.098

func _fingers(k: Kit) -> void:
	# Replace only the mitten and thumb on the hand holding the weapon.
	# The palm cups the handle and a short thumb overlaps the curled fingers.
	var skin:Color=m._garment.skin
	var arm:=m._elbows[hand]
	for child in arm.get_children():
		if child is MeshInstance3D and not child.is_queued_for_deletion() and child.position.y<-.16 and child.material_override==k.mat(skin):
			mittens.append(child)
			child.visible=false
	knuckle=k.ball(arm, Vector3.DOWN*.17,Vector3(.061,.047,.062),skin)
	var palm:=k.group(grip,"Hand")
	if hand==LEFT:
		palm.rotation.y=PI
	k.ball(palm,Vector3(-.015,0.,-.018),Vector3(.065,.071,.064),skin)
	k.ball(palm,Vector3(-.038,.003,.016),Vector3(.043,.064,.051),skin)
	for i in 3:
		var finger:=k.ball(palm,Vector3(.001,.042-.041*i,.045),Vector3(.059-.004*i,.026,.029),skin)
		finger.rotation.z=-.07
	var thumb:=k.ball(palm,Vector3(.044,.024,.028),Vector3(.034,.047,.035),skin)
	thumb.rotation.z=.52

# Target the centre of a clenched hand. The extra pole keeps elbows out of the
# torso and chooses the same bend on either side of a passing foot.
func _reach(i:int, target:Vector3, pole:Vector3) -> Vector3:
	var shoulder:=m._arms[i]
	var elbow:=m._elbows[i]
	var toward:=target-shoulder.position
	var forearm:=GRIPPING_ARM if i==hand else Model.WRIST
	var d:=clampf(toward.length(),forearm-Model.ELBOW+.003,forearm+Model.ELBOW-.0008)
	var forward:=toward.normalized()
	var along:float=(Model.ELBOW*Model.ELBOW-forearm*forearm+d*d)/(2.*d)
	var perpendicular:=pole.slide(forward).normalized()
	var upper:=forward*along+perpendicular*sqrt(maxf(0.,Model.ELBOW*Model.ELBOW-along*along))
	var lower:=forward*d-upper
	shoulder.quaternion=Quaternion(Vector3.DOWN,upper.normalized())
	elbow.quaternion=Quaternion(Vector3.DOWN,shoulder.basis.inverse()*lower.normalized())
	return shoulder.position+forward*d


const CASE_TINT := [Color("7a3332"),Color("205448"),Color("382562")]
const BAND_TINT := Color("824832")
func _pack(k:Kit,props:Samples,f:int) -> void:
	pack=k.group(m._body,"Back harness")
	var band:=k.mat(BAND_TINT)
	var trim:=props.gold
	var leather:=k.mat(CASE_TINT[f])
	for sign_x in [-1.,1.]:
		k.rod(pack,Vector3(.17*sign_x,.209,.009),Vector3(.18*sign_x,.165,.169),.036,band,8)
		k.rod(pack,Vector3(.18*sign_x,.165,.169),Vector3(.132*sign_x,.04,.164),.035,band,8)
		k.box(pack,Vector3(.149*sign_x,.099,.196),Vector3(.061,.048,.021),trim,.006).rotation.z=-sign_x*.292
		k.rod(pack,Vector3(.17*sign_x,.189,-.132),Vector3(.231*sign_x,.152,-.307),.036,band,8)
		k.rod(pack,Vector3(.231*sign_x,.152,-.307),Vector3(.09*sign_x,-.104,-.301),.047,band,8)
	k.box(pack,Vector3(0,.055,-.321),Vector3(.325,.252,.071),band,.044)
	k.box(pack,Vector3(0,.116,-.376),Vector3(.12,.16,.043),leather,.016).rotation.z=-.918
	k.box(pack,Vector3(0,.116,-.405),Vector3(.051,.081,.02),trim,.008).rotation.z=-.918
	pivot=k.group(pack,"Clip")
	release_clip=k.box(pivot,Vector3.ZERO,Vector3(.043,.042,1.),band,.007)

static func span_weight(f:float,a:float,b:float) -> float:
	return smoothstep(a,b,f)

static func pulse(f:float,a:float,b:float,c:float,d:float) -> float:
	return span_weight(f,a,b)-span_weight(f,c,d)

static func basis_xy(x:Vector3,y:Vector3) -> Basis:
	var up:=y.normalized()
	var inner:=x.slide(up).normalized()
	return Basis(inner,up,inner.cross(up))

func _legs(f:float, turn:float, stance:=[]) -> void:
	var stride:=0.
	var lift:=0.
	var lead:=RIGHT
	var spread:=0.
	match kind:
		Score.SWORD:
			var back:float=Score.STEP_BACK[strikes-1]
			var land:float=Score.PLANTED[strikes-1]
			stride=pulse(f,23,38,back,land)
			lift=.092*(sin(PI*span_weight(f,23,38))+sin(PI*span_weight(f,back,land)))
		Score.BOW:
			lead=LEFT
			stride=pulse(f,74,98,182,204)
			lift=.077*(sin(PI*span_weight(f,74,98))+sin(PI*span_weight(f,182,204)))
			spread=.59*stride
		Score.STAFF:
			stride=.78*pulse(f,31,50,105,125)
			lift=.066*(sin(PI*span_weight(f,31,50))+sin(PI*span_weight(f,105,125)))
	# Blend travelling footfalls into the authored stance in actor space.
	# Keep the stance intact at rest, including the lunge.
	var moving:=m._movement if stance.is_empty() else 0.
	var walk_height:=m._hips.position.y
	var walking:=[m.to_local(m._boots[0].global_position),m.to_local(m._boots[1].global_position)]
	m._hips.position=score.pelvis
	if not stance.is_empty():
		m._hips.position=stance[0]
		stride=stance[1]
		lift=stance[2]
	if kind==Score.SWORD and guard.raised>0.:
		m._hips.position=m._hips.position.lerp(Vector3(-.025*guard.side,.537-.047*guard.recoil,.035-guard.recoil*.058),guard.raised)
	m._hips.position.y-=SAG*tired
	m._hips.position=m._hips.position.lerp(Vector3.UP*walk_height,moving)
	m._hips.rotation=Vector3(0.,turn,0.)
	for i in 2:
		var side:=2.*i-1.
		var weight:=1. if i==lead else 0.
		var heading:=side*.173+stride*(side*.12-.063)-spread
		var wide:=.155 if kind!=Score.STAFF else (.139 if i==RIGHT else .116)
		var fore:float=[.053,.012,.0][kind]
		var ankle:=Vector3(side*(wide+weight*stride*.031),Model.SOLE+lift*weight,fore*(weight*2.-1.)+.228*stride*weight)
		if stance.size()>=5:
			ankle=Vector3(stance[3][i]).lerp(ankle,stance[4])
		if moving>0.:
			var step:Vector3=walking[i]
			var gait:=Vector3(step.x,step.y,0.)+travel*step.z
			ankle=ankle.lerp(gait,moving)
			heading=lerpf(heading,side*.173,moving)
		var hip:Node3D=m._thighs[i]
		var direction:=m._hips.transform.affine_inverse()*ankle-hip.position
		var length:=clampf(direction.length(),absf(Model.THIGH-Model.SHIN)+.001,Model.THIGH+Model.SHIN-.001)
		var aim:=direction.normalized()
		var pole:=Vector3.BACK.rotated(Vector3.UP,heading-turn)
		var flat:=pole.slide(aim).normalized()
		var along:float=(Model.THIGH*Model.THIGH-Model.SHIN*Model.SHIN+length*length)/(2.*length)
		var leg:=aim*along+flat*sqrt(maxf(0.,Model.THIGH*Model.THIGH-along*along))
		var shin:=aim*length-leg
		hip.quaternion=Quaternion(Vector3.DOWN,leg.normalized())
		m._shins[i].quaternion=Quaternion(Vector3.DOWN,hip.basis.inverse()*shin.normalized())
		m._boots[i].global_basis=m.global_basis*Basis(Vector3.UP,heading)
		if kind==Score.SWORD:m._boots[i].position=Vector3.DOWN*Model.SHIN
		feet[i]=m.to_local(m._boots[i].global_position)
		step_error=maxf(step_error,feet[i].distance_to(ankle))
		m._tails[i].rotation.y=side*.39*smoothstep(.1,.95,-hip.rotation.x)

func pose(f:float) -> void:
	score.seek(kind,f,item_box,strikes)
	reach_error=0.
	draw_error=0.
	step_error=0.
	var duration:float=Score.LENGTH[kind]
	var time:=f
	if kind==Score.SWORD and strikes<3:
		var joint:float=Score.JOIN[strikes-1]
		var end:float=Score.CUT_LENGTH[strikes-1]
		time+=(duration-end)*smoothstep(joint,end,f)
	var breath:=sin(TAU*time/duration)
	m.training_pose=true
	m._body.position=Vector3.ZERO
	m._head.position=Vector3.UP*Model.NECK
	for i in 2:
		m._arms[i].position=Vector3(.233*(2.*i-1.),Model.SHOULDER_Y,0.)
		m._arms[i].basis=Basis.IDENTITY
		m._elbows[i].basis=Basis.IDENTITY
	var focus:float=[pulse(f,17,30,Score.RECOVERY[strikes-1],Score.READY[strikes-1]),pulse(f,71,100,181,205),pulse(f,17,40,101,134)][kind]
	var direction:=score.torso*UNIT_TO_RAD
	direction.x+=STOOP*tired-FLINCH*flinch
	if kind==Score.SWORD and guard.raised>0.:
		direction=direction.lerp(Vector3(-.052-.113*guard.recoil,-.398+.096*guard.side,.07*guard.side),guard.raised)
	var yaw:float=direction.y*[.365,.54,.41][kind]
	_legs(f,yaw)
	m._body.rotation=Vector3(direction.x,direction.y-yaw,direction.z)
	m._body.position=Vector3.UP*.008*breath*(1.-focus)
	m._head.rotation=Vector3(-.028+.019*breath*(1.-focus)-direction.x*.76+focus*.057,-direction.y*.81,-direction.z*.73)
	m._head.rotation.x+=.39*tired-.07*flinch
	if m._garment.trailing_back:
		var wind:float
		if kind==Score.SWORD:
			wind=.42*pulse(f,30,49,52,73)
			if strikes>=2:wind+=.37*pulse(f,68,84,88,105)
			if strikes==3:wind+=.51*pulse(f,105,128,134,156)
		elif kind==Score.STAFF:
			wind=.18*pulse(f,32,54,61,83)+.46*pulse(f,67,82,85,122)
		else:
			wind=.143*pulse(f,71,92,105,140)+.161*pulse(f,149,161,176,201)
		m._cape.rotation=Vector3(wind+.036*breath,-.31*direction.y+.045*sin(.18*f)*focus,-direction.z*.56+.042*sin(.12*f)*focus)
		m._cape.scale=Vector3(1.,1.-.142*wind,1.)
	# In the interactive stance, the archer still breathes while holding aim.
	# The soft layer fades to zero before the hand releases the string.
	if resting>0.:
		var cycle:=idle_clock*TAU/Model.BREATH_SECONDS
		var sway:=sin(cycle)*resting
		m._body.position.y+=.007*sway
		m._head.rotation.x+=.011*sway
		if m._garment.trailing_back:
			m._cape.rotation.x+=.024*sway+.013*sin(cycle*2.)*resting
	match kind:
		Score.SWORD:_sword(f,focus)
		Score.BOW:_archer(f)
		Score.STAFF:_caster(f,focus)

func _orient(up:Vector3,flat:Vector3) -> Basis:
	var line:=up.normalized()
	var outer:=flat.slide(line).normalized()
	return Basis(line.cross(outer),line,outer)

func _aim() -> Vector3:
	var angle:=score.angles*UNIT_TO_RAD
	return Vector3(sin(angle.x)*cos(angle.y),sin(angle.y),cos(angle.x)*cos(angle.y))

func _grasp(pos:Vector3,pole:Vector3,frame:Basis) -> void:
	var wrist:=_reach(hand,pos,pole)
	grip.global_basis=m._body.global_basis*frame
	# Global rotation round-trips a socket's origin through its parent.
	# Anchor the local offset after every seek to avoid cumulative drift.
	grip.position=HILT
	reach_error=wrist.distance_to(pos)
	weapon.transform=Transform3D(frame,wrist)
	anchor=m.to_local(grip.global_position)

func edge_contact() -> Vector3:
	return m.to_local(weapon.to_global(_edge_face))

func _sword(f:float,focus:float) -> void:
	var line:=_aim()
	var braced:=guard.raised
	var aim:=score.angles*UNIT_TO_RAD
	var hand_pos:=score.palm
	if deflected:
		# The shield redirects glancing cuts and arrests the vertical chop.
		# Both the wrist and pitch recoil so a blocked sword cannot keep
		# cutting down through the defender.
		var glance:=pulse(f,40.,42.,43.,47.)
		if strikes>1:glance+=pulse(f,76.,77.8,79.,83.)
		hand_pos.z-=.069*glance
		if strikes==3 and f>117.:
			var bounce:=pulse(f,117.,124.,125.,143.)
			var stop:=pulse(f,117.,119.,121.,132.)
			hand_pos.z-=.062*stop
			aim.x-=.41*pulse(f,117.,128.,132.,146.)
			aim.y+=.697*bounce+.162*stop
		line=Vector3(sin(aim.x)*cos(aim.y),sin(aim.y),cos(aim.x)*cos(aim.y))
	if tired>0.:
		aim=aim.lerp(Vector3(-.56,-.49,.2),tired)
		line=Vector3(sin(aim.x)*cos(aim.y),sin(aim.y),cos(aim.x)*cos(aim.y))
	if braced>0.:
		aim=aim.lerp(Vector3(-1.04,.29+.11*guard.recoil,-.31),braced)
		line=Vector3(sin(aim.x)*cos(aim.y),sin(aim.y),cos(aim.x)*cos(aim.y))
		hand_pos=hand_pos.lerp(Vector3(-.448,.101+.034*guard.recoil,.058),braced)
	# Roll during the lift so the curved cutting edge leads all three strikes.
	var flat:=Vector3.LEFT.rotated(Vector3.UP,aim.x)
	var face:=flat.rotated(line,aim.z)
	var frame:=m._body.global_basis.inverse()*m.global_basis*_orient(line,face)
	var extend:=pulse(f,26,39,49,62)
	var cross_body:=pulse(f,30,48,56,72)
	if strikes>=2:
		extend+=pulse(f,56,68,80,90)
		cross_body=pulse(f,30,48,71,83)
	if strikes==3:
		extend+=pulse(f,99,109,134,147)
		cross_body+=.46*pulse(f,110,118,135,148)
		m._arms[RIGHT].position.y+=.07*pulse(f,93,104,111,117)
	m._arms[RIGHT].position.z=.077*focus+.031*extend+.04*cross_body
	m._arms[RIGHT].position.x+=.054*cross_body
	if strikes==3:m._arms[RIGHT].position.x-=.073*pulse(f,95,103,111,116)
	var pole:=Vector3(-.83,-.82,-.48).lerp(Vector3(-1.,-.34,.51),pulse(f,94,102,110,117) if strikes==3 else 0.)
	_grasp(hand_pos,pole,frame)
	tip=m.to_local(weapon.to_global(edge_tip))
	var counter:=pulse(f,17,29,33,46)
	var swing:=pulse(f,33,49,56,72)
	if strikes>=2:
		swing=pulse(f,33,49,70,83)
		counter+=pulse(f,74,87,92,114)
	if strikes==3:
		counter=pulse(f,17,29,33,46)+pulse(f,74,87,106,119)
		swing+=.65*pulse(f,109,124,133,153)
	var free:=Vector3(.33,.023,.065)+Vector3(.014,.128,.161)*counter+Vector3(.116,.079,-.15)*swing
	guard.root.visible=guard.active
	if guard.active:
		m._arms[LEFT].position+=Vector3(-.085,.076,.157)*braced
		free=guard.hand(counter,swing,braced)
		var palm:=_reach(LEFT,free,Vector3(.7,-.79,-.53))
		guard.hand_error=palm.distance_to(free)
		guard.set_pose(palm,.796+.397*swing-.328*counter,score.torso.y*UNIT_TO_RAD*(1.-braced)+braced*(-.398+.096*guard.side),-.157-.12*counter+.275*swing)
	else:
		_reach(LEFT,free,Vector3(.64,-.56,-.68))

# A real shield can be much closer than its counterpart in the reference
# take. Rotate the blade and the gripping fingers together about the wrist.
# The tip slides along the struck face, springs away, then blends back to
# the authored arc as soon as it clears. No scaling or change to reach.
func rebound(plane:Plane,cut:int,age:float) -> void:
	if age<0. or age>=REDIRECT.y:
		return
	var hand_world := grip.global_position
	var end := weapon.to_global(edge_tip)
	var arm := end-hand_world
	var reach := arm.length()
	var away := BOUNCE*sin(minf(1.,age/REDIRECT.y)*PI)
	if plane.distance_to(end)>=away or reach<.001:
		return
	var n := plane.normal
	var axial := clampf((away-plane.distance_to(hand_world))/reach,-1.,1.)
	var tangent := (arm+Vector3.UP*REDIRECT_UP).slide(n)
	if cut==2 or tangent.is_zero_approx():
		tangent = Vector3.UP.slide(n)
	var arc := n*axial+tangent.normalized()*sqrt(maxf(0.,1.-axial*axial))
	var rotation := Quaternion(arm.normalized(),arc.normalized())
	var blend := 1.-smoothstep(REDIRECT.x,REDIRECT.y,age)
	var turn := Basis(Quaternion.IDENTITY.slerp(rotation,blend))
	weapon.global_basis = turn*weapon.global_basis
	grip.global_basis = turn*grip.global_basis
	grip.position = HILT
	tip = m.to_local(weapon.to_global(edge_tip))

func _spell_fingers(k:Kit) -> void:
	palm_gesture=k.group(m,"Open palm")
	var skin:Color=m._garment.skin
	for j in 3:
		var i:=float(j-1)
		var pad:=k.ball(palm_gesture,Vector3(.039*i,.061-.013*absf(i),.041),Vector3(.022,.058,.026),skin,10)
		pad.rotation.z=-i*.23
	k.ball(palm_gesture,Vector3(.067,.002,.036),Vector3(.031,.041,.031),skin,10).rotation.z=-.65

func _caster(f:float,focus:float) -> void:
	var line:=_aim()
	var flat:=Vector3.BACK.rotated(Vector3.UP,.528)
	var frame:=m._body.global_basis.inverse()*m.global_basis*_orient(line,flat)
	# Solve the staff wrist from the actor root, so breathing, the weight shift
	# and a held cast can never pull the staff up or tip the crescent forward.
	var goal:=m._body.to_local(m.to_global(STAFF_ANCHOR))
	m._arms[LEFT].position.z=.048
	var correction:=goal-m._arms[LEFT].position
	m._arms[LEFT].position+=correction.normalized()*maxf(0.,correction.length()-.312)
	_grasp(goal,Vector3(.74,-.68,-.675),frame)
	weapon.position+=frame.y*STAFF_SEAT
	tip=m.to_local(weapon.to_global(focus_tip))
	var extend:=pulse(f,24,41,103,122)
	var thrust:=pulse(f,64,73,78,88)
	m._arms[RIGHT].position.z=.079*extend+.056*thrust
	m._arms[RIGHT].position.x+=.029*extend
	var palm:=_reach(RIGHT,score.palm,Vector3(-.74,-.86,-.37))
	draw_error=palm.distance_to(score.palm)
	casting_palm=m.to_local(m._body.to_global(palm))
	var open:=pulse(f,27,46,97,116)
	palm_gesture.visible=open>.001
	palm_gesture.position=casting_palm
	palm_gesture.rotation=Vector3(-.37+.28*open,.145*focus,.69*(1.-extend)+.08*thrust)
	palm_gesture.scale=Vector3.ONE*maxf(.001,open)

# A sliding harness takes the centre of the bow as far as the left hand
# can reach. After contact the bow and the hand share one transform.
func _archer(f:float) -> void:
	var raise:=pulse(f,72,104,178,205)
	var grip_frame:=f if f<135. else 271.-f
	var take:=span_weight(grip_frame,12.,29.)
	var held:=span_weight(grip_frame,29.,46.)
	var high:=pulse(f,99,130,172,192)
	var clip_transform:=Transform3D(Basis(Vector3.BACK,-.918),PACK_OFFSET)
	var contact:=Vector3(.423,.081,-.222)
	var lift:=basis_xy(Vector3(.94,.22,-.19),Vector3(.22,.704,.79))
	var low:=basis_xy(Vector3(.47,.88,.141),Vector3(.026,-.152,.988))
	pack.rotation.x=m._cape.rotation.x if m._garment.trailing_back else .0
	pack.position.y=m._cape.position.y*(1.-cos(pack.rotation.x))
	pack.position.z=-m._cape.position.y*sin(pack.rotation.x)
	clip_transform=pack.transform*clip_transform
	var arm:=Vector3(.321,-.014,.044).lerp(contact,take)
	var pos:=clip_transform.origin.lerp(contact,take)
	pos.z-=.087*sin(PI*take)
	pos.x+=.053*sin(PI*take)
	var frame:=clip_transform.basis.slerp(lift,take)
	if grip_frame>=29.:
		pos=contact.lerp(LOW_GRIP,held)+Vector3(.065,.027,0)*sin(PI*held)
		arm=pos
		frame=lift.slerp(low,held)
	var hook:=pack.transform.affine_inverse()*contact
	var span:=hook-PACK_OFFSET
	pivot.position=PACK_OFFSET+span*.5*take*(1.-held)
	pivot.basis=Basis(Quaternion(Vector3.BACK,span.normalized()))
	release_clip.scale.z=maxf(.01,span.length()*take*(1.-held))
	release_clip.visible=take>.01 and held<.99
	pack.visible=not item_box
	var side_reach:=smoothstep(10.,23.,grip_frame)
	var catch:=smoothstep(31.,46.,grip_frame)
	if item_box:
		# Sweep out from the hip with the left arm. The new bow follows
		# this hand from its very first spark, then rolls into B1b.
		var side:=Vector3(.542,.214,.058)
		var conjure:=basis_xy(Vector3(.27,.32,-.91),Vector3(.045,.964,.313))
		arm=Vector3(.321,-.014,.044).lerp(side,side_reach)
		arm+=Vector3(.031,-.034,.048)*sin(PI*side_reach)
		arm=arm.lerp(LOW_GRIP,catch)+Vector3(.032,.021,.017)*sin(PI*catch)
		frame=conjure.slerp(low,catch)
		pos=arm
		m._head.rotation.y+=.215*side_reach*(1.-catch)
		m._head.rotation.x+=.102*side_reach*(1.-catch)
	var follow:=pulse(f,150,158,163,179)
	var aim:=Vector3(.244,.251,.449).lerp(BOW_HOLD+Vector3(.0,.051,.068),high)
	m._head.position+=Vector3(-.052,.013,-.075)*raise
	m._head.rotation.y-=.082*raise
	aim.z-=.045*follow
	aim.y+=.044*follow
	arm=arm.lerp(aim,raise)
	arm.x+=.092*sin(PI*raise)
	arm.z+=.102*sin(PI*raise)
	arm.y+=.058*sin(PI*raise)
	m._arms[LEFT].position.z=.138*raise+.099*sin(PI*raise)
	m._arms[RIGHT].position=Vector3(-.233+.087*raise-.070*high,Model.SHOULDER_Y,(.21-.079*high)*raise)
	var lift_pole:=Vector3(.59,-.72,-.58).lerp(Vector3(1.,-.32,.43),pulse(grip_frame,6,20,32,51))
	if item_box:lift_pole=Vector3(.55,-.79,-.46).lerp(Vector3(.59,-.72,-.58),catch)
	var wrist:=_reach(LEFT,arm,lift_pole)
	reach_error=wrist.distance_to(arm)
	if grip_frame>=29. or item_box:
		pos=wrist
	anchor=m.to_local(m._body.to_global(wrist))
	var up:=Vector3.UP.rotated(Vector3.BACK,-.11+.044*high)
	var target:=aim_target
	var base:=m.global_basis.inverse()*m._body.global_basis
	# Resolve the sight line about the arrow rest, slightly above the fist.
	var full:=basis_xy(anchor-target,up)
	for iteration in 3:
		var rest:=anchor+full*Vector3(0.,Archery.NOCK_HEIGHT,Archery.REST_SIDE)
		var line:Vector3=(rest-target-Vector3.UP*.067).normalized()
		full=Basis(line,up.slide(line).normalized(),line.cross(up).normalized())
	full=base.inverse()*full
	var ready:=basis_xy(Vector3(.37,.03,-1.),Vector3(-.445,.84,.247))
	if raise>0.:
		frame=low.slerp(ready,smoothstep(0.,.47,raise)) if raise<.47 else ready.slerp(full,smoothstep(.47,1.,raise))
	grip.global_basis=m._body.global_basis*(frame if item_box else lift.slerp(frame,take))
	weapon.transform=Transform3D(frame,pos)
	tip=m.to_local(weapon.to_global(Vector3.UP*.61))
	draw=AIM_DRAW*pulse(f,109,130,Score.BOW_RELEASE,Score.ARROW_FREE)
	if f>Score.ARROW_FREE:
		draw=.034*pulse(f,153,155,155,158)+.012*pulse(f,158,160,160,163)
	arrows=span_weight(f,101,110) if f<=Score.ARROW_FREE else 0.
	bow.fit(draw,arrows)
	summon.set_form(item_box,f)
	nock_at=m.to_local(weapon.to_global(bow.nock))
	var free:=Vector3(-.332,.026,.056)+Vector3(-.029,.113,.122)*sin(PI*held)
	if item_box:free=Vector3(-.332,.026,.056)+Vector3(.02,.102,.123)*side_reach*(1.-catch)
	free=free.lerp(Vector3(-.122,.148,.264),pulse(f,74,94,101,109))
	var support:=pulse(f,94,102,151,166)
	var anchor_grip:=pos+frame*bow.nock+Vector3(-.05,-.037,-.051)
	if f>150.:
		anchor_grip=pos+frame*Vector3(lerpf(bow.tip.x,Archery.DRAW,AIM_DRAW),Archery.NOCK_HEIGHT,Archery.REST_SIDE)+Vector3(-.042,-.037,-.047)
		anchor_grip=anchor_grip.lerp(Vector3(-.174,.267,.286),span_weight(f,150,159))
	var release_pose:=Vector3(-.309,.182,.239)
	free=free.lerp(release_pose,pulse(f,149,156,171,193))
	var second:=free.lerp(anchor_grip,support)
	var draw_pole:=Vector3(-.99,-.55,-.74).lerp(Vector3(-.505,-1.,-.19),pulse(f,76,94,172,193))
	var palm:=_reach(RIGHT,second,draw_pole)
	draw_error=palm.distance_to(second)*support
	tween_pos=take
