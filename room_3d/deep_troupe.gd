extends RefCounted
## Only the local camera needs the costumes. Dress one part at a time,
## retaking the same time sample as the host rather than replaying a trip.
const Company := preload("res://room_3d/deep_company.gd")
const Resident := preload("res://room_3d/resident.gd")
const Kit := preload("res://room_3d/kit.gd")
const TEAMS := [[5,3,2,0],[1,3,5,4],[2,4,1,0]]
const GRAIN := Color("884933")
const CREAM := Color("ffebbe")
const BRONZE := Color("e7a849")
const HONEY := Color("ffce37")
const LIGHT := Color("fff08c")
const DISTANCE := 18.
const NAMETAG := 4.8
const TURN := 11.
const HEIGHT := 2.16
var root:Node3D
var actors:Array[Resident] = []
var labels:Array[Label3D] = []
var dress:Array[Callable] = []
var team := -1

func clear() -> void:
	if is_instance_valid(root):
		root.queue_free()
	root = null
	dress.clear()
	actors.clear()
	labels.clear()
	team = -1

func _pack(k:Kit,bag:Node3D,crew:int,rank:int) -> void:
	var wrap := CREAM if crew==0 else HONEY if crew==1 else Color("a5e1ef")
	var panel := Color("623448")
	var away := Vector3.FORWARD
	var dim := Vector3(.45,.43,.22) if rank==1 else Vector3(.335,.32,.173)
	if crew==2 and rank==1:
		dim.x = .66
		dim.y = .34
	k.box(bag,Vector3.ZERO,dim,GRAIN if crew==2 else panel,.04)
	k.box(bag,Vector3.UP*dim.y*.31,Vector3(dim.x+.03,.089,dim.z+.047),wrap,.024)
	for side in [-1.,1.]:
		k.box(bag,Vector3.RIGHT*dim.x*.32*side,Vector3(.035,dim.y+.031,dim.z+.041),BRONZE,.008)
	var badge := away*(dim.z*.5+.027)
	if crew==0:
		k.cyl(bag,badge,.076,.047,.103,BRONZE,9)
		k.cyl(bag,badge+Vector3.DOWN*.047,.083,.077,.025,LIGHT,9)
		k.ball(bag,badge+Vector3.DOWN*.076,Vector3.ONE*.032,BRONZE)
	elif crew==1:
		k.ball(bag,badge,Vector3(.094,.047,.035),HONEY)
		k.ball(bag,badge+Vector3(.044,.054,0.),Vector3.ONE*.049,HONEY)
		k.box(bag,badge+Vector3(.093,.044,0),Vector3(.054,.023,.043),Color("f37633"),.008)
	else:
		k.star(bag,badge,.076,CREAM,5)
		if rank==1:
			for side in [-1.,1.]:
				k.cyl(bag,Vector3(side*.361,.027,0),.053,.067,.096,BRONZE,8)
	# A rolled blanket across the porter's pack. Scouts carry a signal rod.
	if rank==1 and crew!=2:
		k.rod(bag,Vector3(-.264,.242,0),Vector3(.264,.242,0),.076,wrap,9)
	elif rank==2:
		k.rod(bag,Vector3(-.2,-.199,-.067),Vector3(.24,.423,-.013),.027,BRONZE)
		k.ball(bag,Vector3(.24,.423,-.013),Vector3.ONE*.059,k.mat(wrap,0.,.7))
	elif rank==3:
		k.cyl(bag,Vector3(.18,-.084,0),.053,.043,.13,wrap,8)

func _finish(game,company:Company,i:int) -> void:
	var actor := actors[i]
	var k:Kit = game.kit
	var look := k.group(actor._torso,"Field kit")
	var scarf := CREAM if team==0 else HONEY if team==1 else Color("95e2f7")
	k.ball(look,Vector3.UP*.255,Vector3(.26,.072,.219),scarf,16)
	k.box(look,Vector3(-.087,.166,.197),Vector3(.084,.197,.042),scarf,.013).rotation.z = -.32
	k.star(look,Vector3(.128,.231,.208),.058,BRONZE if i else k.mat(LIGHT,0.,.56),5)
	var bag := k.group(look,"Pack",Vector3(0,.096,-.279))
	_pack(k,bag,team,i)
	k.batch_town(look)
	game.light._shade(actor,Vector3.ZERO,Vector2(.94,.71),.7)
	var title:String = company.name_of(i) if i else company.name_of(i)+"   ·   "+Company.Book.CREWS[team]
	var label:Label3D = game.town._text(actor,title,Vector3.UP*HEIGHT,.0044,true)
	label.modulate = scarf
	labels.append(label)
	actor.reset_physics_interpolation()

func _dress_one(game,company:Company) -> void:
	if actors.size()<Company.SIZE and not dress:
		var i := actors.size()
		var actor := Resident.new()
		actor.uniform = Company.Book.COATS[team]
		actor.name = company.name_of(i)
		actors.append(actor)
		root.add_child(actor)
		actor.hide()
		dress = actor.build_steps(game.kit,actor.name,TEAMS[team][i])
		dress.append(_finish.bind(game,company,i))
	if dress:
		dress.pop_front().call()

func frame(game,parent:Node3D,company:Company,p:Vector2,dt:float) -> void:
	if company.crew!=team:
		clear()
		team = company.crew
		if team>=0:
			root = game.kit.group(parent,"Expedition")
	if team<0:
		return
	_dress_one(game,company)
	for i in labels.size():
		var actor := actors[i]
		var v := company.positions[i]
		var first := not actor.visible
		actor.position = Vector3(v.x,0.,v.y)
		var speed := company.speeds[i]
		var dir := company.headings[i]
		var range_to := p.distance_to(v)
		var chatting := speed<=0. and range_to<=Company.REACH
		if chatting:
			dir = v.direction_to(p)
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(dir.x,dir.y),1. if first else minf(1.,TURN*dt))
		var ease := company.solidity[i]
		actor.visible = ease>.02
		if actor.visible:
			if first:
				actor.reset_physics_interpolation()
			actor.scale = Vector3.ONE*maxf(.02,ease)
			actor.pose(dt,speed,chatting)
			labels[i].visible = ease>=.9 and (range_to<DISTANCE if i==0 else range_to<NAMETAG and company.near(p)==i)
