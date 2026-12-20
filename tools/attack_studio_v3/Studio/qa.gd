extends RefCounted
const Score:=preload("res://score.gd")
const Puppet:=preload("res://performer.gd")
const Sweep:=preload("res://sweep.gd")
var errors:=0
var checks:=0
var game

func want(good:bool,what:String) -> void:
	checks+=1
	if not good:
		errors+=1
		if errors<=18:printerr("FAIL ",what)

func pose_tests() -> void:
	for k in 3:
		var a:Puppet=game.actors[k]
		var sweep:=Sweep.new()
		sweep.inspect(a)
		want(sweep.lowest["leg"]>=.105,"leg clearance "+str(k))
		want(sweep.lowest["head"]>=.398,"hood clearance "+str(k))
		want(sweep.lowest["floor"]>.02,"floor clearance "+str(k))
		want(sweep.lowest["feet"]>-.0002,"feet remain grounded "+str(k))
		want(sweep.lowest["reach"]>-.0002,"wrist contact "+str(k))
		if k==1:want(sweep.lowest["tension"]>-.00008,"string length")
		want(game.score.player.has_animation(Score.NAMES[k]),"named clip")
		want(absf(game.score.player.get_animation(Score.NAMES[k]).length-Score.LENGTH[k]/Score.FPS)<.0001,"length")
		want(absf(game.tracks[k].get_length()-Score.LENGTH[k]/Score.FPS)<.0001,"sound length")
		var bones: Array[Node3D]=[a.grip,a.m._head,a.weapon,a.m._hips,a.m._body,a.m._cape]
		bones.append_array(a.m._arms)
		bones.append_array(a.m._elbows)
		bones.append_array(a.m._boots)
		var first: Array[Transform3D]=[]
		var high_angle:=0.
		var where:=""
		var last: Array[Transform3D]=[]
		var repeats: Dictionary={}
		for tick in int(Score.LENGTH[k])+1:
			a.pose(tick)
			if tick%10==0:repeats[tick]=a.weapon.global_transform
			for i in bones.size():
				var bone:=bones[i].global_transform
				want(bone.is_finite(),"finite pose")
				if tick==0:
					first.append(bone)
					last.append(bone)
				else:
					var angle:=bone.basis.orthonormalized().get_rotation_quaternion().angle_to(last[i].basis.orthonormalized().get_rotation_quaternion())
					if angle>high_angle:
						high_angle=angle
						where=str(bones[i].name)+" @ "+str(tick)
					last[i]=bone
				if tick==Score.LENGTH[k]:
					want(bone.origin.distance_to(first[i].origin)<.001 and bone.basis.is_equal_approx(first[i].basis),"loop "+str(k)+" "+str(bones[i].name))
		want(rad_to_deg(high_angle)<(30. if k==1 else 51.),"no joint flipping during "+str(k))
		print("Max angular step ",k,"  ",snappedf(rad_to_deg(high_angle),.01)," deg ",where)
		for j in range(repeats.size()-1,-1,-1):
			a.pose(j*10.)
			want(a.weapon.global_transform.origin.distance_to(repeats[j*10].origin)<.0002 and a.weapon.global_transform.basis.is_equal_approx(repeats[j*10].basis),"seek determinism "+str(k))
	print("PASS curves, clip lengths and six-axis loop checks" if not errors else "Inspect failures")

func impact_tests() -> void:
	for k in 3:
		var a:Puppet=game.actors[k]
		for tick in Score.CONTACTS[k]:
			game.show_pose(k,tick-.1,0)
			want(game.fx.impact_position==Vector3.ZERO,"no early contact")
			game.show_pose(k,tick,0)
			want(game.fx.impact_position!=Vector3.ZERO,"contact on marker")
			var hit:Vector3=game.fx.impact_position
			var separation:=hit.distance_to(game.stage.target_world)
			print("Contact ",k," at ",tick,"    centre distance ",snappedf(separation,.001)," m")
			want(separation<.21,"hit inside pad")
			if k!=0:want(separation<.013,"ranged aim")
			game.show_pose(k,tick+3.,1)
			want(absf(game.stage.pivot.rotation.x)>.04,"target moves")
		if k==1:
			game.show_pose(k,152.999,0)
			var before:Vector3=a.bow.arrow.to_global(Vector3.LEFT*Puppet.ARROW_END)
			want(a.bow.arrow.visible and not game.fx.arrow.visible,"single nocked arrow")
			game.show_pose(k,153.001,0)
			var after:Vector3=game.fx.arrow.to_global(Vector3.LEFT*Puppet.ARROW_END)
			want(not a.bow.arrow.visible and game.fx.arrow.visible,"single arrow in flight")
			want(before.distance_to(after)<.001,"no jump when released")
			for t in range(166,211):
				game.show_pose(k,t,1)
				want(game.fx.arrow.to_global(Vector3.LEFT*Puppet.ARROW_END).distance_to(game.stage.target_world)<.009,"embedded arrow tracks target")
		if k==2:
			spell_tests(a)
		game.fx.enabled=false
		game.show_pose(k,Score.CONTACTS[k][0],0)
		want(not game.fx.light.visible and not game.fx.lance.visible and not game.fx.trail.visible,"clean mode")
		game.fx.enabled=true
	print("PASS timing, projectile continuity and target reactions" if not errors else "Inspect contacts")
func carry_tests() -> void:
	var a:Puppet=game.actors[Score.BOW]
	var original:bool=a.item_box
	want(game.score.player.has_animation(Score.SUMMON),"named call clip")
	want(absf(game.item_track.get_length()-4.5)<.0001,"Item Box sound length")
	want(game.item_track.data.slice(72*3200,204*3200)==game.tracks[1].data.slice(72*3200,204*3200),"both bow releases have identical timing")
	var low:Transform3D
	a.item_box=false
	game.show_pose(1,0.,0)
	want(a.weapon.visible and a.pack.visible,"B5 back clip")
	game.show_pose(1,52.,0)
	low=a.weapon.global_transform
	a.item_box=true
	var sweep:=Sweep.new()
	sweep.inspect(a)
	want(sweep.lowest["leg"]>.105 and sweep.lowest["floor"]>.02 and sweep.lowest["head"]>.398,"Item Box geometry clears character")
	want(sweep.lowest["feet"]>-.0002 and sweep.lowest["reach"]>-.0002,"Item Box hand and stance")
	want(sweep.lowest["tension"]>-.00008,"Item Box string tension")
	var shader:ShaderMaterial=a.summon.illuminated[0]
	want(shader.shader.get_shader_uniform_list().size()>=8,"summon shader compiled")
	var last:Transform3D
	var swivel:=0.
	for frame in 271:
		game.show_pose(1,frame,0)
		var w:=a.weapon.global_transform
		var approach:=mini(frame,271-frame)
		if frame>0:
			swivel=maxf(swivel,w.basis.orthonormalized().get_rotation_quaternion().angle_to(last.basis.orthonormalized().get_rotation_quaternion()))
		last=w
		want(not a.pack.visible,"no hidden harness visible")
		want(a.weapon.visible==(approach>19),"call visibility")
		want(a.weapon.global_position.distance_to(a.grip.global_position)<.0001,"forms in the left hand")
		if approach in [0,5,10]:
			want(not game.fx.loop_edge.visible and not game.fx.arc.visible,"clean when stored")
		if approach==26:
			want(a.summon.partial and a.summon.progress>0. and a.summon.progress<1. and a.summon.silk==0.,"riser before string")
			want(a.anchor.x>.49 and a.hand==Puppet.LEFT,"side call")
			want(game.fx.loop_edge.visible and game.fx.arc.visible,"twin trails")
		if approach==40:want(a.summon.partial and a.summon.silk>0. and a.summon.progress==1.,"string appears last")
		if approach>=44:want(not a.summon.partial and a.weapon.visible and a.summon.parts[0].material_override==a.summon.originals[0],"original materials restored")
		if frame==52:want(low.is_equal_approx(w),"B1b carry matches")
		if frame>=72 and frame<=204:
			var aim:=a.bow.arrow.global_transform
			var point:=a.nock_at
			a.item_box=false
			a.pose(frame)
			want(a.weapon.global_transform.is_equal_approx(w),"B4 and release shared pose")
			want(a.bow.arrow.global_transform.is_equal_approx(aim) and a.nock_at.distance_to(point)<.0001,"same aim and nock")
			a.item_box=true
	want(rad_to_deg(swivel)<30.,"no item bow flip")
	a.item_box=false
	game._key(KEY_2,true)
	game._key(KEY_Q,true)
	want(a.item_box and game.player.stream==game.item_track and game.frame==0.,"keyboard chooses Item Box")
	var event:=InputEventJoypadMotion.new()
	event.axis=JOY_AXIS_TRIGGER_LEFT
	event.axis_value=.9
	game._pad(event)
	game._pad(event)
	want(not a.item_box and game.player.stream==game.tracks[1],"left trigger toggles carry once")
	event.axis_value=0.
	game._pad(event)
	game._key(KEY_TAB,true)
	game._key(KEY_Q,true)
	game._key(KEY_E,true)
	game._advance(14.)
	game._redraw()
	want(a.item_box and a.summon.partial,"call from storage in practice")
	game._key(KEY_Q,true)
	want(a.item_box,"protect active transition")
	game._advance(38.)
	game._redraw()
	want(game.frame==52 and a.weapon.visible,"call lands in B1b")
	trigger(true)
	game._advance(100.)
	game._key(KEY_Q,true)
	want(a.item_box and game.frozen,"protect held shot")
	trigger(false)
	game._advance(22.)
	game._redraw()
	want(game.fx.arrow.visible and game.fx.impact_position!=Vector3.ZERO,"same projectile in practice")
	game._advance(44.)
	game._key(KEY_E,true)
	game._advance(43.)
	game._redraw()
	want(not a.weapon.visible and game.frame==0 and not a.pack.visible,"return to Item Box")
	game._key(KEY_0,true)
	a.item_box=original
	print("PASS back clip, Item Box, shared draw, same launch and return" if not errors else "Inspect bow")

func slash_tests() -> void:
	var a:Puppet=game.actors[0]
	for i in 3:
		var hit:float=Score.CONTACTS[0][i]
		a.pose(hit-4.)
		var from:=a.tip
		a.pose(hit+5.)
		var to:=a.tip
		var sign_x:=-1. if i==1 else 1.
		if i==2:
			want(absf(to.x-from.x)<.36 and from.y-to.y>1.6,"descending chop from overhead")
		else:
			want((to.x-from.x)*sign_x>1.16 and from.y-to.y>.39,"opposite diagonals "+str(i))
		print("Stroke ",i+1,"    delta ",(to-from).snapped(Vector3.ONE*.001))
		a.pose(hit)
		var cutting:=a.weapon.global_basis.x
		var front:=cutting.dot((to-from).normalized())
		print("Cutting edge alignment ",i+1," ",snappedf(front,.001))
		want(front>.79,"the same sharp edge faces into each strike")
		want(a.tip.distance_to(a.edge_contact(i))>.17,"contact sits on cutting edge")
		want(a.edge_contact(i).distance_to(game.fx.blade_hits[i])<.0001,"contact effect follows the blade")
		want(a.tip.distance_to(a.anchor)>1.18,"long blade")
	print("PASS slashing arc and blade contact" if not errors else "Inspect slash")

func chain_tests() -> void:
	var actor:Puppet=game.actors[0]
	var bones: Array[Node3D]=[actor.weapon,actor.grip,actor.m._hips,actor.m._body,actor.m._head,actor.m._cape]
	bones.append_array(actor.m._arms)
	bones.append_array(actor.m._elbows)
	bones.append_array(actor.m._boots)
	# The starts and ends are evaluated in player space and in the rear camera.
	# A backhand retracing the first diagonal would fail on the second Y test.
	for i in 3:
		var x:=1. if i==1 else -1.
		game.show_pose(0,[31.,67.,108.][i],3 if i==2 else 0)
		var start:=actor.tip
		var right:Vector3=game.stage.camera.global_basis.x
		var up:Vector3=game.stage.camera.global_basis.y
		game.show_pose(0,[51.,87.,125.][i],3 if i==2 else 0)
		var finish:=actor.tip
		if i==2:
			want(start.y>2.18 and start.z<0. and finish.y<.44,"raised above head to low finish")
			want((start-finish).dot(up)>1.53,"readable overhead profile")
		else:
			want(start.x*x>.98 and finish.x*x<-.98,"opposing lead side")
			want(start.y-finish.y>1.3,"sweep height")
			want((finish-start).dot(right)*x>2.1 and (start-finish).dot(up)>.75,"readable in rear view")
		want(actor.hand==Puppet.RIGHT,"sword remains in the same hand")
	for count in range(1,4):
		actor.strikes=count
		var sweep:=Sweep.new()
		sweep.inspect(actor)
		want(sweep.lowest["head"]>=.398 and sweep.lowest["leg"]>=.105 and sweep.lowest["floor"]>.02,"body clearance on branch")
		want(sweep.lowest["guard"]>.48 and sweep.lowest["other hand"]>.175,"no hits in recovery or across off hand")
		want(sweep.lowest["reach"]>-.0002 and sweep.lowest["feet"]>-.0002,"branch wrist and foot placement")
		var length:int=int(Score.CUT_LENGTH[count-1])
		var clip:Animation=game.score.player.get_animation(Score.CUT_NAMES[count-1])
		want(clip!=null and absf(clip.length-length/Score.FPS)<.0001,"duration of branch")
		var track:AudioStreamWAV=game.cut_tracks[count-1]
		want(absf(track.get_length()-length/Score.FPS)<.0001,"duration of audio")
		if count<3:
			var limit:int=int(Score.JOIN[count-1])
			want(track.data.slice(0,limit*3200)==game.tracks[0].data.slice(0,limit*3200),"sound shared through the input window")
		var start_pose:Array[Transform3D]=[]
		var previous:Array[Transform3D]=[]
		var peak:=0.
		var delta:=0.
		var max_basis:=0.
		for j in length*2+1:
			var f:=j*.5
			actor.strikes=count
			actor.pose(f)
			delta=maxf(delta,actor.grip.global_position.distance_to(actor.weapon.global_position))
			for axis in 3:max_basis=maxf(max_basis,actor.grip.global_basis[axis].distance_to(actor.weapon.global_basis[axis]))
			want(delta<.000002 and max_basis<.000002,"sword locked to hand in every branch")
			for idx in bones.size():
				var pose:=bones[idx].global_transform
				if j==0:
					start_pose.append(pose)
					previous.append(pose)
				if j==length*2:want(start_pose[idx].is_equal_approx(pose),"branch loops cleanly")
				var rotate:=pose.basis.orthonormalized().get_rotation_quaternion()
				peak=maxf(peak,rotate.angle_to(previous[idx].basis.orthonormalized().get_rotation_quaternion()))
				previous[idx]=pose
			if count<3 and f<=Score.JOIN[count-1]:
				actor.strikes=3
				actor.pose(f)
				for idx in bones.size():
					want(previous[idx].is_equal_approx(bones[idx].global_transform),"buffered input has no pose jump")
		print("Peak joint step at 120 Hz, ",count," cuts ",snappedf(rad_to_deg(peak),.01)," grip ",delta," axis ",max_basis)
		want(rad_to_deg(peak)<20.,"smooth alternative recovery")
		actor.strikes=count
		for i in 3:
			if i>=count and Score.CONTACTS[0][i]<length:
				game.show_pose(0,Score.CONTACTS[0][i],0)
				want(game.fx.impact_position==Vector3.ZERO and not game.fx.trail.visible,"no ghost swing after stopping")
				want(absf(game.stage.pivot.rotation.x)<.024,"no repeat kick")
				want(not game.fx.slash_marks[i].visible,"no unused mark")
		game.show_pose(0,length,0)
		want(not game.fx.trail.visible and not game.fx.light.visible and game.fx.impact_position==Vector3.ZERO,"clean recovery")
	game._key(KEY_0,true)
	game._key(KEY_1,true)
	for steps in [1,2,3]:
		game._key(KEY_Q,true)
		want(actor.strikes==steps and game.frame==0. and not game.reel,"select a cut count")
		want(game.player.stream==game.cut_tracks[steps-1],"selected track")
		game._advance(Score.CUT_LENGTH[steps-1]+.5)
		want(is_equal_approx(game.frame,.5),"selected loop wraps")
	pad(JOY_BUTTON_START)
	for count in range(1,4):
		for i in count:
			trigger(true)
			trigger(true)
			want(actor.strikes==i+1,"one link per trigger squeeze")
			game._advance(Score.CONTACTS[0][i]-game.frame)
			game._redraw()
			want(game.fx.impact_position.distance_to(game.fx.blade_hits[i])<.001,"input reaches the right contact")
			trigger(false)
		if count<3:
			game._advance(Score.JOIN[count-1]-game.frame+.02)
			trigger(true)
			trigger(false)
			want(actor.strikes==count and game.player.stream==game.cut_tracks[count-1],"late input stays on this exit")
		game._advance(Score.READY[count-1]-game.frame+.1)
		want(not game.firing and actor.strikes==1 and game.frame==game.REST[0],"ready for new input")
	for i in 5:
		game._key(KEY_SPACE,true)
		game._key(KEY_SPACE,false)
		game._advance(6.)
	want(actor.strikes==3,"rapid presses capped at three")
	game._advance(Score.CONTACTS[0][2]-game.frame)
	game._redraw()
	want(game.fx.impact_position==game.fx.blade_hits[2],"queued final hit")
	game._key(KEY_R,true)
	want(not game.firing and actor.strikes==1,"restart clears buffer")
	pad(JOY_BUTTON_A)
	game._advance(63.)
	game._redraw()
	want(actor.strikes==1 and game.fx.impact_position==Vector3.ZERO,"holding one press cannot auto-chain")
	pad(JOY_BUTTON_A,false)
	game._key(KEY_R,true)
	trigger(true)
	trigger(false)
	game._advance(Score.JOIN[0]-game.frame)
	trigger(true)
	trigger(false)
	game._advance(Score.JOIN[1]-game.frame)
	trigger(true)
	trigger(false)
	want(actor.strikes==3,"last allowed frame for each input")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	want(game.clip==1 and not game.firing and not game.frozen,"switch weapons clears chain")
	game._key(KEY_0,true)
	print("PASS three sword paths, both cut directions, timing and input buffer" if not errors else "Inspect chain")

func shield_tests() -> void:
	var duel=game.duel
	var hero:Puppet=game.actors[0]
	game._key(KEY_0,true)
	for count in range(1,4):
		var sound:AudioStreamWAV=game.shield_tracks[count-1]
		want(absf(sound.get_length()-Score.CUT_LENGTH[count-1]/60.)<.00001,"metal response duration")
		if count<3:
			var through:=int(Score.JOIN[count-1])*3200
			want(sound.data.slice(0,through)==game.shield_tracks[2].data.slice(0,through),"shared sound before shield branch")
		for setup in [1,2,3]:
			game._change_kit(setup)
			game._select_chain(count)
			var fit:Dictionary=duel.examine(count,setup)
			want(fit.hand>-.00001 and fit.error>-.0002,"guard grip follows the hand")
			want(fit.feet>-.0002 and fit.floor>.12,"stable feet and raised shield")
			want(fit.hood>.398 and fit.leg>.12 and fit.edge>.15,"shield clears own sword, hood and boots")
			if setup>1:
				want(fit.blades>.18 and fit.block>.14,"no blade crossing or shield pass through")
				want(game.player.stream==sound,"metal audio selected")
			for i in count:
				var at:float=Score.CONTACTS[0][i]
				game.show_pose(0,at,0)
				want(hero.guard.root.visible and duel.partner.m.visible==(setup!=1),"correct scene")
				want(game.stage.target.visible==(setup==1),"single target")
				if setup>1:
					var armed:Puppet=duel.attacker
					var defender:Puppet=duel.blocker
					want((defender==hero)==(setup==3),"correct defender")
					want(defender.guard.raised>.999,"guard in place")
					var tip:=armed.m.to_global(armed.tip)
					var relative:=defender.guard.root.to_local(tip)
					want(absf(relative.x)<.20 and absf(relative.y)<.26 and absf(relative.z-.167)<.022,"blade meets shield face")
					want(tip.distance_to(game.fx.impact_position)<.0001,"spark meets contact")
					var before:=defender.guard.face()
					game.show_pose(0,at+4.,0)
					want(defender.guard.face().distance_to(before)>.053 and defender.guard.recoil>.5,"contact gives under force")
					if i==2:
						game.show_pose(0,at+7.,0)
						want(armed.tip.y>1.1,"blocked chop rebounds")
					game.show_pose(0,at,0)
					want(tip.distance_to(armed.m.to_global(armed.tip))<.00001,"scrubbed hit remains aligned")
			game.show_pose(0,Score.CUT_LENGTH[count-1],0)
			want(not game.fx.trail.visible and game.fx.impact_position==Vector3.ZERO,"drill ends cleanly")
	var raised:Dictionary=duel.examine(3,1,true)
	want(raised.hand>-.00001 and raised.hood>.398 and raised.edge>.15,"guard blends safely")
	game._change_kit(0)
	pad(JOY_BUTTON_BACK)
	want(duel.mode==1,"View cycles shield setup")
	pad(JOY_BUTTON_START)
	var input:=InputEventJoypadMotion.new()
	input.axis=JOY_AXIS_TRIGGER_LEFT
	input.axis_value=.77
	game._pad(input)
	game._update_guard(.3)
	game._redraw()
	want(game.guard_pressed and hero.guard.raised==1.,"LT raises guard in practice")
	trigger(true)
	trigger(false)
	want(not game.firing,"guard takes priority")
	input.axis_value=0.
	game._pad(input)
	game._update_guard(.3)
	game._redraw()
	want(not game.guard_pressed and hero.guard.raised==0.,"guard lowers")
	game._key(KEY_G,true)
	trigger(true)
	trigger(false)
	game._advance(Score.CONTACTS[0][0]-game.frame)
	game._redraw()
	want(duel.mode==2 and duel.attacker==hero and game.fx.impact_position!=Vector3.ZERO,"practice strike hits partner")
	game._key(KEY_G,true)
	want(duel.mode==2,"no mid-cut equipment swap")
	game._advance(53.)
	game._key(KEY_G,true)
	game._key(KEY_SHIFT,true)
	game._key(KEY_SHIFT,false)
	game._advance(Score.CONTACTS[0][2]-game.frame)
	game._redraw()
	want(duel.mode==3 and duel.blocker==hero and hero.guard.raised==1. and game.fx.impact_position!=Vector3.ZERO,"receive overhead cut")
	game._advance(55.)
	game._key(KEY_2,true)
	game._redraw()
	want(not duel.partner.m.visible and not duel.paired and game.actors[1].m.visible,"bow clears opponent")
	game._key(KEY_0,true)
	game._redraw()
	want(not hero.guard.root.visible and not duel.partner.m.visible and game.stage.target.visible,"standard sword restored")
	print("PASS shield fit, training hits, both roles, sound banks and controls" if not errors else "Inspect shield")

func spell_tests(a:Puppet) -> void:
	var effect=game.fx
	var uniforms=effect.etching.shader.get_shader_uniform_list()
	want(uniforms.size()>=7,"circle shader uniforms")
	game.show_pose(2,0.,0)
	var start:=a.weapon.global_transform
	var crystal:=a.tip
	var peak:=0.
	for subframe in int(Score.LENGTH[2]*4.)+1:
		a.pose(subframe*.25)
		peak=maxf(peak,a.tip.distance_to(crystal))
		want(a.anchor.distance_to(Puppet.STAFF_ANCHOR)<.00001,"hand stays on the staff")
		want(a.weapon.global_transform.origin.distance_to(start.origin)<.00001 and a.weapon.global_basis.is_equal_approx(start.basis),"no staff oscillation")
	want(peak<.00001,"crystal does not bob during spell")
	print("Nightfall maximum crystal drift ",snappedf(peak*1000.,.001)," mm")
	var centre:=Puppet.CIRCLE_CENTER
	for v in 5:
		game.show_pose(2,10.,v)
		want(not effect.circle.visible,"no residual circle on ready")
		game.show_pose(2,59.,v)
		want(effect.circle.visible and not effect.flying.visible and effect.sigil.visible,"held charge")
		want(effect.circle.global_position.distance_to(centre)<.00001 and a.casting_palm.z<centre.z-.4,"circle in front of casting palm")
		want(effect.circle.global_basis.z.normalized().dot((Puppet.SPELL_TARGET-centre).normalized())>.9999,"plane normal follows spell line")
		want(effect.sigil.global_position.distance_to(centre)<.00001,"charge at centre")
		game.show_pose(2,Score.CAST-.01,v)
		want(not effect.flying.visible and effect.sigil.position.distance_to(centre)<.00001,"no early launch")
		game.show_pose(2,Score.CAST,v)
		want(effect.flying.visible and effect.circle.visible and centre.distance_to(effect.projectile)<.00001,"bolt fired through centre")
		want(effect.projectile.distance_to(a.tip)>1. and effect.projectile.distance_to(a.casting_palm)>.4,"bolt is separate from the staff and hand")
		for i in 16:
			game.show_pose(2,Score.CAST+i,v)
			var point:=centre.lerp(Puppet.SPELL_TARGET,i/16.)
			want(point.distance_to(effect.projectile)<.0001,"straight bolt from circle")
		game.show_pose(2,112.,v)
		want(not effect.circle.visible and not effect.flying.visible and not effect.loop_edge.visible and not effect.sigil.visible,"circle clears on recovery")
		game.show_pose(2,59.,v)
		game.show_pose(1,140.,v)
		want(not effect.circle.visible and not effect.corona.visible and not effect.attunement.visible and not effect.palm_light.visible,"no leaks across weapons")
	effect.enabled=false
	game.show_pose(2,59.,0)
	want(not effect.circle.visible and not effect.sigil.visible,"clean charge")
	game.show_pose(2,Score.CAST,0)
	want(effect.flying.visible and effect.projectile.distance_to(centre)<.00001,"bolt always starts at centre even with effects hidden")
	effect.enabled=true

func pad(button:int,down:=true) -> void:
	var event:=InputEventJoypadButton.new()
	event.button_index=button
	event.pressed=down
	game._pad(event)

func trigger(down:bool) -> void:
	var event:=InputEventJoypadMotion.new()
	event.axis=JOY_AXIS_TRIGGER_RIGHT
	event.axis_value=1. if down else 0.
	game._pad(event)

func input_tests() -> void:
	game._key(KEY_0,true)
	game._advance(Score.LENGTH[0]+1.)
	want(game.clip==1 and game.frame==1 and game.reel,"automatic reel")
	pad(JOY_BUTTON_A)
	want(game.stopped,"pause")
	pad(JOY_BUTTON_DPAD_RIGHT)
	want(game.frame==2.,"frame stepping")
	game._seek(144.)
	game._redraw()
	var shot:Transform3D=game.actors[1].weapon.global_transform
	game._seek(181.)
	game._redraw()
	game._seek(144.)
	game._redraw()
	want(game.actors[1].weapon.global_transform.is_equal_approx(shot),"rewind")
	pad(JOY_BUTTON_START)
	want(game.practice and game.clip==1 and game.frame==0.,"practice")
	pad(JOY_BUTTON_BACK)
	game._advance(57.)
	want(game.unclip==0 and game.frame==52.,"unclip")
	for repeat in 2:
		trigger(true)
		game._advance(96.)
		game._advance(7.)
		want(game.frozen and game.frame==144.,"hold aim")
		trigger(false)
		game._advance(11.)
		game._redraw()
		want(game.fx.arrow.visible and not game.frozen,"release")
		game._advance(53.)
		want(not game.firing and game.frame==52.,"ready again")
	pad(JOY_BUTTON_BACK)
	game._advance(50.)
	want(game.frame==0. and not game.firing,"sling")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	want(game.clip==2 and game.angle==0,"change to staff in directed view")
	want(game.sustain.stream.loop_end==144000 and absf(game.sustain.stream.get_length()-3.)<.0001,"hold tone loop")
	pad(JOY_BUTTON_A)
	game._advance(53.)
	want(game.frozen and game.frame==59.,"hold cast")
	game._redraw()
	var cast_before:Transform3D=game.actors[2].weapon.global_transform
	var glyph_spin:float=game.fx.etching.get_shader_parameter("turn")
	for t in 180:
		# Headless testing mode suspends normal process updates.
		game.idle_clock+=1./60.
		game.ease_idle=1.
		game.fx.charge_time+=1./60.
		game._advance(1.)
		game._redraw()
		want(game.frozen and game.frame==59. and game.actors[2].weapon.global_transform.is_equal_approx(cast_before),"steady extended charge")
		want(game.fx.circle.visible and not game.fx.flying.visible,"no auto-fire")
	var spin2:float=game.fx.etching.get_shader_parameter("turn")
	want(spin2>glyph_spin+1.,"circle continues rotating on hold")
	game.ease_idle=0.
	pad(JOY_BUTTON_A,false)
	game._advance(21.)
	game._redraw()
	want(game.fx.flying.visible,"bolt")
	game._advance(61.)
	want(not game.firing and game.frame==14.,"return to staff")
	game._key(KEY_1,true)
	game._key(KEY_SPACE,true)
	game._key(KEY_SPACE,false)
	game._advance(Score.CONTACTS[0][0]-game.REST[0])
	game._redraw()
	want(game.fx.impact_position!=Vector3.ZERO,"sword contact")
	game._advance(92.)
	want(not game.firing and game.frame==17.,"combo recover")
	pad(JOY_BUTTON_B)
	want(not game.practice and not game.stopped,"resume")
	pad(JOY_BUTTON_Y)
	want(game.speed_slot==1,"slow motion")
	pad(JOY_BUTTON_X)
	want(game.angle==1,"view change")
	for j in 4:pad(JOY_BUTTON_X)
	want(game.angle==0,"view wrap")
	game._key(KEY_M,true)
	want(AudioServer.is_bus_mute(game.bus_index),"mute")
	game._key(KEY_M,true)
	game._orbit(.46,.2)
	game._zoom(-1)
	game._key(KEY_HOME,true)
	want(game.stage.turn==0. and game.stage.zoom_factor==1.,"camera reset")
	game._key(KEY_0,true)
	print("PASS play, practice, shoulder buttons, tap, hold, release, re-stow, stepping, mute, orbit and reset" if not errors else "Inspect inputs")

func test(root:Node) -> int:
	game=root
	pose_tests()
	impact_tests()
	slash_tests()
	chain_tests()
	shield_tests()
	carry_tests()
	input_tests()
	if errors==0:
		print("PASS attack studio / ", checks, " assertions")
	else:printerr(errors," failed checks")
	return 0 if not errors else 1
