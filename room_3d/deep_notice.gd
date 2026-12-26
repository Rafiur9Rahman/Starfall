extends RefCounted
## Guild lantern boards are street furniture, one per *nearby* open site.
## A fixed board cannot cover the camera, or point to a different branch.
const Map := preload("res://room_3d/deep_survey.gd")
const Posts := preload("res://room_3d/guild_posts.gd")
const Orders := Posts.Orders
const Kit := Posts.Kit
const RANGE := 22.
const CHECK := .16
const FRONT := Vector3(-2.37,2.03,.47)
const CANOPY := Vector3(-.56,1.78,-.199)
const DISPLAY := 2.46
const PINNED := 1.17
const TRIM := Color("cc8941")
const BACK := Color("211936")
var site := Map.NONE
var sign:Node3D
var title:Label3D
var line:Label3D
var positions:Array[Vector3] = []
var countdown := 0.
var revision := -1
var day := -1

func _make(room,where:int) -> void:
	if site==where:
		return
	if is_instance_valid(sign):
		sign.queue_free()
	site = where
	if site<0:
		return
	var k:Kit = room.kit
	var accent:Color = Map.PAINT[site]
	sign = k.group(room.town,"Underways notice",positions[site])
	sign.rotation.y = Orders.FACE if site>1 else Posts.FACE
	var board := k.group(sign,"Board",FRONT if site==0 else CANOPY)
	var width := DISPLAY if site==0 else PINNED
	if site==0:
		for n in [-1,1]:
			k.box(board,Vector3(n*.89,.647,-.08),Vector3(.052,.9,.06),TRIM)
	k.box(board,Vector3.ZERO,Vector3(width,.713,.117),TRIM,.043)
	k.box(board,Vector3(0,0,.05),Vector3(width-.057,.652,.077),BACK,.028)
	for n in [-1,1]:
		var centre := Vector3(n*(width*.5-.19),0,.102) if site==0 else Vector3(0,.312*n,.095)
		if site==0:
			k.box(board,centre,Vector3(.186,.186,.046),Posts.GOLD,.012).rotation.z = PI*.25
			k.box(board,centre+Vector3.BACK*.033,Vector3(.147,.147,.038),BACK).rotation.z = PI*.25
		var gem_size := .098 if site==0 else .067
		k.box(board,centre+Vector3.BACK*.064,Vector3(gem_size,gem_size,.036),k.lantern(accent,1.28)).rotation.z = PI*.25
	title = room.town._text(board,"",Vector3(0,.135,.113),.0058,false)
	line = room.town._text(board,"",Vector3(0,-.14,.113),.0047,false)
	title.modulate = Posts.IVORY
	line.modulate = accent.lightened(.2)
	_fit(title,Map.TITLES[site],.0058)
	k.batch_town(board)
	sign.reset_physics_interpolation()

func _fit(label:Label3D,words:String,scale:float) -> void:
	label.text = words
	var w:float = label.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x
	label.pixel_size = minf(scale,(DISPLAY-.72 if site==0 else PINNED-.087)/w)

func frame(room,dt:float,street:bool) -> void:
	var b = room.depths.book
	if not street or b.due<=0.:
		_make(room,Map.NONE)
		countdown = 0.
		return
	countdown -= dt
	var changed:bool = b.rev!=revision or day!=room.world_time.day
	if not changed and countdown>0.:
		return
	if not positions:
		var offices = room.town.guild_posts
		positions.assign([room.town.North.GUILD,offices.desk])
		for i in range(2,Map.COUNT):
			positions.append(offices.offices[Orders.code(Map.BRANCH[i])])
	var found := Map.NONE
	var p:Vector3 = room.actor.position
	for i in Map.COUNT:
		if b.shafts[i].floor and p.distance_squared_to(positions[i])<RANGE*RANGE:
			found = i
			break
	countdown = CHECK
	day = room.world_time.day
	revision = b.rev
	if not changed and site==found:
		return
	_make(room,found)
	if site<0:
		return
	var floor_no:int = b.shafts[site].floor
	var key := Map.id(site,floor_no)
	var status := "Open"
	if not b.at_front(key):
		status = "Cleared"
	elif b.supper.get(Map.BRANCH[site],0)==day:
		status = "Guild supper"
	elif b.lit(key)==Map.SEALS:
		status = "Vault open"
	elif b.lit(key)!=0:
		status = "One bell"
	_fit(line,"F%d   ·   %s"%[floor_no,status],.0047)
