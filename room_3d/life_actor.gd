extends RefCounted
## One collision body per nearby person. A distant host can serve a guest
## with just the capsule, deferring clothes and hand props to that viewer.
const Fade := preload("res://room_3d/life_fade.gd")
const Walker := preload("res://room_3d/pedestrian.gd")
const Coach := preload("res://room_3d/life_coach.gd")
const Motion := preload("res://room_3d/life_motion.gd")
const Diary := Motion.Diary
const Plan := Diary.Plan
const Paths := Diary.Paths
const Posts := preload("res://room_3d/guild_posts.gd")
const DRAW := [37.,43.,49.]
const FADE := 6.
# Hidden preparation fits inside the 55 m simulation wake radius even on High.
const PREPARE_AHEAD := 3.
const WAGON_RADIUS := .79
const TEAM_RADIUS := .46
const EMBARK := [Diary.STEP,Diary.ALIGHT]
const FACING := 8.
const NET_HZ := 15.
const UNSEEN_CORRECTION := 4.
# Measured in metres per second. Allow extra pace after a packet gap,
# keeping the same bound in every viewing mode.
const CATCH_UP := 2.
const SCALE := .0056
const PACK := Color("087578")
const PARCHMENT := Color("ffefb7")
const WAX := Color("cb2938")
const TIN_STRAP := Vector3(0.,-.152,-.208)
const TIN_SCALE := .54
var town
var who:String
var walker:Walker
var npc:CharacterBody3D
var motion := Motion.new()
var team:CollisionShape3D
var tools := preload("res://room_3d/life_tools.gd").new()
var mail:Node3D
var tin:Node3D
var loaf:Node3D
var signal_flag:Label3D
var stage := ""
var choice := ""
var heading := 0.
var blend := 0.
var speed := 0.
var target := Vector3.ZERO
var look := 0.
var prepared := false
var _steps: Array[Callable] = []
var shared := false
var seated := false
var fade := Fade.new()

func _init(scene,id:String,point:Vector3,radius:float) -> void:
	town = scene
	who = id
	shared = town.locals.has(id)
	if shared:
		walker = town.locals[id]
		town.homes.state(id,town.homes.WALKING)
	else:
		walker = Walker.new([point],town.STREET,town.STREET_PLAYER,radius)
		town.add_child(walker.npc)
		walker.npc.name = "Traveller "+id
	npc = walker.npc
	# The collision server must follow the sampled terrain as well as XZ.
	npc.axis_lock_linear_y = false
	if who==Plan.DRIVER:
		team = CollisionShape3D.new()
		team.disabled = true
		team.shape = CapsuleShape3D.new()
		team.shape.radius = TEAM_RADIUS
		team.shape.height = Walker.HEIGHT
		team.position = Coach.SHAFT+Vector3.UP*Walker.HEIGHT*.5
		npc.add_child(team)
	npc.position = point
	npc.collision_layer = town.STREET
	npc.velocity = Vector3.ZERO
	npc.visible = false
	npc.reset_physics_interpolation()
	target = point

func _dress(show_now:bool) -> void:
	if not shared:
		if _steps.is_empty():
			walker.model.uniform = Plan.COATS.get(who,Color.TRANSPARENT)
			_steps = walker.model.build_steps(town.kit,who,Plan.JOBS[who].look)
		# A fast arrival, late join or change of view distance must still
		# show a complete model on the very first visible frame.
		while not _steps.is_empty():
			var step:Callable = _steps.pop_front()
			step.call()
			if not show_now and not _steps.is_empty():
				return
		town.signs[who] = town._text(npc,who.capitalize(),Vector3.UP*town.RESIDENT_LABEL_HEIGHT,SCALE,true)
		town.light._shade(npc,Vector3.ZERO,Vector2(.98,.72),.74)
	prepared = true
	if who==Plan.DRIVER:
		town.signs[who].text = "Paz  ·  Mail coach"
	elif who==Plan.POST:
		_parcels()
	else:
		tools.build(who,walker.model,town.kit)
		if who==Plan.BELL:
			signal_flag = town._text(npc,"",Vector3.UP*2.26,.0068,true)
			signal_flag.modulate = Color("ffbf6c")

func _parcels() -> void:
	var torso:Node3D = walker.model._torso
	mail = torso.get_node_or_null("Wrapped letters")
	loaf = torso.get_node_or_null("Oven parcel")
	if mail:
		tin = mail.get_node("Blue tin")
		return
	var k = town.kit
	var pos := Vector3(0,.09,-.265)
	mail = k.group(torso,"Wrapped letters",pos)
	k.box(mail,Vector3.ZERO,Vector3(.52,.34,.19),PACK,.04)
	for i in range(-1,2):
		k.box(mail,Vector3(i*.09,.116,i*.026),Vector3(.28,.22,.024),PARCHMENT,.01).rotation.z = i*.24
	k.box(mail,Vector3(0,0,-.09),Vector3(.087,.35,.036),PARCHMENT)
	k.ball(mail,Vector3(0,.025,-.11),Vector3(.065,.065,.028),WAX)
	k.batch_town(mail)
	tin = k.group(mail,"Blue tin",TIN_STRAP)
	tin.rotation.y = PI
	tin.scale = Vector3.ONE*TIN_SCALE
	Posts.vessel(k,tin)
	tin.hide()
	loaf = k.group(torso,"Oven parcel",pos)
	k.box(loaf,Vector3.ZERO,Vector3(.48,.3,.21),Color("e9a957"),.035)
	k.box(loaf,Vector3.ZERO,Vector3(.056,.32,.23),WAX)
	k.box(loaf,Vector3.ZERO,Vector3(.494,.06,.22),WAX)
	k.batch_town(loaf)

func close() -> void:
	if shared:
		npc.axis_lock_linear_y = true
		npc.collision_layer = 0
		npc.visible = false
		npc.velocity = Vector3.ZERO
		walker.model.position = Vector3.ZERO
		if mail:
			mail.hide()
			loaf.hide()
		fade.restore()
	else:
		town.signs.erase(who)
		npc.collision_layer = 0
		npc.hide()
		npc.queue_free()

func talkable() -> bool:
	return not seated and stage not in EMBARK and stage not in [Diary.HURT,Diary.LOST]

func apply_state(next:String, reason:String, amount:float) -> void:
	stage = next
	choice = reason
	blend = amount
	seated = (stage in [Diary.WAIT,Diary.OUT,Diary.BOARD,Diary.RETURN]) if team else (
			stage==Diary.RETURN and choice=="coach")
	if team and team.disabled==seated:
		npc.get_child(0).shape.radius = WAGON_RADIUS if seated else Walker.RADIUS
		team.disabled = not seated
	var passenger := seated and who!=Plan.DRIVER
	npc.collision_layer = 0 if stage in EMBARK or passenger else town.STREET

func sync(d:Diary,time:float) -> void:
	var seated_amount := 0.
	if d.stage in EMBARK:
		seated_amount = clampf((d.due-time)/Plan.BOARDING,0.,1.)
		if d.stage==Diary.STEP:
			seated_amount = 1.-seated_amount
	elif d.riding():
		seated_amount = 1.
	elif d.stage==Diary.HURT:
		seated_amount = d.care.observed/Plan.AID_SECONDS
	apply_state(d.stage,d.choice,seated_amount)
	speed = npc.velocity.length() if d.clock or d.stage in [Diary.WAIT,Diary.BREAK] else 0.
	var face := npc.velocity
	if town.engaged(who):
		var observer = town._nearest_visitor(npc.position) if town.party_active and town.visitors else town.player
		face = observer.position-npc.position
	elif who==Plan.DRIVER and (d.stage in EMBARK or d.driving() and not d.clock):
		var south := d.city==Paths.SUN
		if d.stage==Diary.ALIGHT:
			# If the descent was cancelled the coach already faces home.
			south = d.city==Paths.STAR or d.choice=="rain"
		face = Vector3.BACK if south else Vector3.FORWARD
	elif d.stage in [Diary.WORK,Diary.FINISH] and who in [Plan.SHEPHERD,Plan.GUARD]:
		face = town.life.Watch.point()-npc.position
	elif d.stage in [Diary.WORK,Diary.FINISH] and (who in Plan.STOCK or d.choice=="cover"):
		face = Vector3.BACK
	elif d.stage==Diary.VISIT and who in [Plan.SHEPHERD,Plan.GUARD]:
		face = town.life.Watch.point()-npc.position
	elif d.stage==Diary.RING and who==Plan.BELL:
		face = town.life.public_life.Layout.base(town.life.public_life.CHIME_FOOT)-npc.position
	elif d.stage==Diary.VISIT and who==Plan.POST:
		face = Paths.Road.BESS-npc.position
	elif d.stage==Diary.VISIT and Plan.PAIRS.has(who):
		var partner:String = Plan.PAIRS[who]
		if town.life.actors.has(partner):
			face = town.life.actors[partner].npc.position-npc.position
	elif d.riding():
		face = d.clock.position(time+Plan.Day.SPEED*.2)-npc.position
	elif d.clock and face.is_zero_approx() and not d.clock.stopped(time):
		face = d.clock.position(time+Plan.Day.SPEED*.2)-npc.position
	if face.x*face.x+face.z*face.z>.00001:
		look = atan2(face.x,face.z)

# The parked team and alighting travellers use the same guest easing.
static func follow_step(gap:float,pace:float,dt:float) -> float:
	return minf(gap*(1.-exp(-NET_HZ*dt)),(pace+CATCH_UP)*dt)

func follow(dt:float) -> void:
	var gap := npc.position.distance_to(target)
	if gap>UNSEEN_CORRECTION and not npc.visible:
		npc.position = target
		npc.reset_physics_interpolation()
		return
	var pace:float = Plan.JOBS[who].pace if who!=Plan.DRIVER else Plan.STREET_PACE
	var step := follow_step(gap,Plan.COACH_PACE if seated else maxf(Plan.STREET_PACE,pace),dt)
	npc.position = Motion.ground(npc.position.move_toward(target,step))

# The driver steers the body and roof. After interpolation the seat must
# turn about that same pivot, including on a bend or a delayed frame.
func share_seat(driver) -> void:
	if not seated or not driver.seated:
		return
	npc.position = driver.npc.position
	heading = driver.heading
	if npc.visible:
		walker.model.rotation.y = heading
		walker.model.position = Coach.SEAT.rotated(Vector3.UP,heading)

func show_local(dt:float,first:=false) -> void:
	# A turn sweeps the lead horse through an arc even when the
	# wagon barely moves. Leave room at the step while a rider
	# is beside the team. Guests already receive the host's yaw.
	var aim := look if first else lerp_angle(heading,look,1.-exp(-FACING*dt))
	if seated and team and not first and not town.party_guest:
		var start := Coach.SHAFT.rotated(Vector3.UP,heading)
		var arc := Coach.SHAFT.rotated(Vector3.UP,aim)-start
		if motion.rider_in_way(town,npc.position+start,arc,TEAM_RADIUS):
			aim = heading
	heading = aim
	if who==Plan.DRIVER:
		npc.rotation.y = heading
	var radius:float = DRAW[town.stream.distance]
	var dist:float = npc.position.distance_to(town.player.position)
	var show:bool = town.visible and dist<radius and (town.chatting.is_empty() or town.chatting==who or dist>town.TALK_CLEARANCE)
	if not prepared and town.visible and (show or (dist>=radius and dist<radius+PREPARE_AHEAD)):
		_dress(show)
	npc.visible = show
	if not show:
		return
	var model := walker.model
	model.animate_pose = true
	model.distant_pose = not seated and dist>town.ANIMATION_RANGE
	model.rotation.y = 0. if team else heading
	var canopy := model.umbrella.shade
	model.umbrella.set_open(model,town.kit,town.raining and not seated and blend==0. and stage not in [Diary.LOST,Diary.HURT],Plan.JOBS[who].look+2)
	if canopy!=model.umbrella.shade:
		fade.restore()
	# The stand applies the local fade to the whole coach after aligning seats.
	if not seated:
		var edge := smoothstep(radius-FADE,radius,dist)
		var cover := 0. if town.chatting==who else Fade.foreground(town,npc.global_position,dist)
		fade.apply(npc,maxf(edge,cover))
	if mail:
		mail.visible = stage in [Diary.WORK,Diary.DEPART,Diary.OUT,Diary.WALK_IN,Diary.WAIT,Diary.CHECK_IN,Diary.CHECK_OUT]
		tin.visible = mail.visible and town.life.room.story.order.tin.stage==Posts.Tin.Stage.POST
		loaf.visible = not mail.visible and stage not in [Diary.COMMUTE,Diary.BED,Diary.FINISH] and choice!="late"
	tools.state(stage)
	if team:
		model.position = Coach.DRIVER*(1. if seated else blend)
	else:
		model.position = Coach.SEAT.rotated(Vector3.UP,heading)*blend
	var talking:bool = town.chatting==who
	if signal_flag:
		signal_flag.visible = stage in [Diary.HURT,Diary.LOST,Diary.MENDING] and dist<town.life.Safety.WITNESS
		match stage:
			Diary.HURT:
				signal_flag.text = "Help Fenn  ·  %ds"%ceili((1.-blend)*Plan.AID_SECONDS) if blend<1. else "Help Fenn now"
			Diary.MENDING: signal_flag.text = "Safe"
			Diary.LOST: signal_flag.text = "Fenn has fallen"
	if stage==Diary.LOST:
		model.position = Vector3.UP*.34
		model.rotation.x = -PI*.5
		model.pose(0.,0.,false)
	elif stage in [Diary.HURT,Diary.MENDING]:
		model.position = Vector3.DOWN*.21
		model.rest_ankle(dt,false)
	elif seated or blend>.5:
		model.cafe_pose(dt,talking)
	else:
		model.pose(dt,speed,talking)
	var label:Label3D = town.signs[who]
	label.position.y = town.RESIDENT_LABEL_HEIGHT+model.position.y+(town.UMBRELLA_LABEL_LIFT if model.umbrella.open else 0.)
