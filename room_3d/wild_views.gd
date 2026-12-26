extends RefCounted
const Terrain := preload("res://room_3d/kingdom.gd")
## One camera owns the art. A host can be in the lodge while a friend
## hears the bell, faces a charge and harvests a drop in another cell.
const Pose := preload("res://room_3d/wild_pose.gd")
const Unit := Pose.Unit
const Sites := Pose.Sites
const Models := Pose.Models
const Road := Pose.Road
const Mode := Pose.Mode
const REEDS := Color("86ffe0")
const WARNING := Color("ff7951")
const HONEY := Color("ffdc85")
const AUDIO := [preload("res://room_3d/audio/bell.res"),preload("res://room_3d/audio/drum.res")]
const STRIKE := [preload("res://room_3d/audio/snort.res"),preload("res://room_3d/audio/combat/single_cut.res")]
const SOUND_RANGE := 18.
const CAPTION := 9.
const TYPE_SIZE := .0047
const MIN_TYPE_PX := 14.
const MAX_TYPE_PX := 20.
const LINE_GAP := 7.
const WORD_PADDING := Vector2(13,5)
const TITLE_HEIGHT := [2.18,1.98]
const DROP_DRAW := 19.
class View:
	var pose := Pose.new()
	var label:Label3D
	var arc:Node3D
	var loot:Node3D
	var parcel:Node3D
	var cue:AudioStreamPlayer3D
	var mode := -1
	var text_width := 0.

var showing := false
var town
var templates:Array[Node3D] = []
var models := {}
var patches := {}

func build(owner) -> void:
	town = owner.room.town
	var factory := Models.new()
	for species in Sites.SPECIES.size():
		var mesh := factory.prototype(town,town.kit,species)
		mesh.hide()
		templates.append(mesh)
	for site in Sites.COUNT:
		town.stream.detail(Sites.BOUNDS[site].get_center(),Sites.SPECIES[Sites.KIND[site]]+" trails",_build_patch.bind(site))

func _build_patch(root:Node3D,site:int) -> void:
	root.hide()
	root.tree_exiting.connect(_retire.bind(root,site),CONNECT_ONE_SHOT)
	patches[site] = root
	for i in Sites.SIZE:
		var view := View.new()
		var copy:Node3D = templates[Sites.KIND[site]].duplicate(0)
		root.add_child(copy)
		view.pose.build(copy,i)
		view.label = town._text(root,"",Vector3.ZERO,TYPE_SIZE,true)
		view.label.outline_size = 10
		view.label.hide()
		view.cue = AudioStreamPlayer3D.new()
		view.cue.bus = &"SFX"
		view.cue.max_distance = SOUND_RANGE
		view.cue.unit_size = 6.
		view.cue.volume_db = -9.
		view.cue.pitch_scale = .82+i*.055
		copy.add_child(view.cue)
		view.arc = _warning(root,site)
		view.loot = _loot(root,site)
		models[site*Sites.SIZE+i] = view

func _retire(root:Node3D,site:int) -> void:
	if patches.get(site)==root:
		patches.erase(site)
		for i in Sites.SIZE:
			models.erase(site*Sites.SIZE+i)

func _warning(root:Node3D,site:int) -> Node3D:
	var k:Models.Kit = town.kit
	var aim := k.group(root,"Committed direction")
	var paint := k.lantern(WARNING,1.32)
	var spread := acos(.51)
	var last := Vector3.ZERO
	for i in 15:
		var to:Vector3 = Vector3.BACK.rotated(Vector3.UP,spread*(float(i)/7.-1.))*Unit.REACH[Sites.KIND[site]]
		k.rod(aim,last,to,.046,paint,5)
		last = to
	k.rod(aim,last,Vector3.ZERO,.046,paint,5)
	for side:float in [-1.,1.]:
		k.rod(aim,Vector3(0,0,1.41),Vector3(.25*side,0,1.08),.044,paint,5)
	k.batch_town(aim)
	aim.hide()
	return aim

func _loot(root:Node3D,site:int) -> Node3D:
	var k:Models.Kit = town.kit
	var node := k.group(root,"Find")
	var gleam := k.lantern(HONEY,1.6)
	if Sites.KIND[site]==Sites.GLADE:
		Models.bloom(k,node,Vector3.ZERO,.21)
		k.rod(node,Vector3.ZERO,Vector3(0,-.19,0),.021,Models.LEAF,7)
	else:
		k.cyl(node,Vector3.ZERO,.195,.195,.08,Models.TRIM,10).rotation.x = PI*.5
		k.cyl(node,Vector3.ZERO,.161,.161,.091,Models.SCARLET,10).rotation.x = PI*.5
		for s in [-1,1]:
			k.star(node,Vector3.BACK*.055*s,.127,gleam,8)
	k.star(node,Vector3.UP*.27,.077,gleam)
	k.batch_town(node)
	node.hide()
	return node

func _parcel(root:Node3D) -> Node3D:
	var k:Models.Kit = town.kit
	var node := k.group(root,"Guild parcel")
	const COVER := Color("216f71")
	const CORD := Color("ffd68e")
	const SEAL := Color("bd334a")
	k.box(node,Vector3.ZERO,Vector3(.58,.32,.37),COVER,.045)
	k.box(node,Vector3.UP*.13,Vector3(.6,.12,.39),Color("42a295"),.032)
	for side in [-1,1]:
		k.box(node,Vector3(side*.19,.016,0),Vector3(.036,.365,.402),CORD,.01)
		k.cyl(node,Vector3(0,.045,.208*side),.08,.08,.04,SEAL,9).rotation.x = PI*.5
		k.star(node,Vector3(0,.045,.234*side),.06,CORD)
	k.star(node,Vector3.UP*.37,.11,k.lantern(HONEY,1.6))
	k.batch_town(node)
	return node

func _label(view:View,unit:Unit,feet:Vector3,gap:float,selected:bool) -> void:
	var alert := unit.mode in [Mode.WINDUP,Mode.SWING,Mode.WARN]
	var tag := view.label
	tag.visible = (selected or alert or gap<CAPTION) and unit.hp>0
	if not tag.visible:
		return
	var words:String = Sites.SPECIES[unit.kind]
	var tint:Color = HONEY if selected else Color("fff1d7")
	match unit.mode:
		Mode.WARN:
			words = "Back away!"
			tint = WARNING
		Mode.WINDUP,Mode.SWING:
			words = "Charge!" if unit.kind==Sites.GLADE else "Club swing!"
			tint = WARNING
		Mode.RECOVER:
			words = "Open"
			tint = REEDS
		Mode.FEED:
			if not selected:
				words = "Grazing" if unit.kind==Sites.GLADE else "Foraging"
		Mode.BED:
			if not selected:
				words = "Resting"
	if selected or unit.hp<Sites.MAX_HP[unit.kind]:
		words += "   ·   %d"%unit.hp
	if tag.text!=words:
		tag.text = words
		view.text_width = tag.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,tag.font_size).x
	tag.modulate = tint
	tag.position = feet+Vector3.UP*TITLE_HEIGHT[unit.kind]

# Keep the words attached to their owner in world space. Reserve a short
# line in screen space so two nearby warnings cannot cover one another.
func _space(view:View,lens:Camera3D,used:Array[Rect2]) -> void:
	var tag := view.label
	if not tag.visible:
		return
	var anchor := tag.global_position
	if lens.is_position_behind(anchor):
		tag.hide()
		return
	var centre := lens.unproject_position(anchor)
	var up := lens.global_basis.y
	var per_metre := centre.distance_to(lens.unproject_position(anchor+up))
	if per_metre<=0.:
		return
	var height := clampf(TYPE_SIZE*per_metre*tag.font_size,MIN_TYPE_PX,MAX_TYPE_PX)
	tag.pixel_size = height/(tag.font_size*per_metre)
	var size := Vector2(view.text_width*height/tag.font_size,height)+WORD_PADDING
	var line := Rect2(centre-size*.5,size)
	var window := lens.get_viewport().get_visible_rect()
	if not window.encloses(line):
		tag.hide()
		return
	for i in used.size():
		for other in used:
			if other.intersects(line):
				line.position.y = other.position.y-size.y-LINE_GAP
	var offset := centre.y-line.get_center().y
	if offset>0.:
		tag.global_position = anchor+up*offset/per_metre
	used.append(line)

func _show(view:View,unit:Unit,here:Vector2,selected:bool,dt:float,now:float) -> void:
	var gap := unit.point.distance_to(here)
	if unit.haul and gap<DROP_DRAW:
		if not view.parcel:
			view.parcel = _parcel(view.loot.get_parent())
		view.parcel.show()
		view.parcel.position = Terrain.ground(unit.point)+Vector3.UP*.34
		if not Settings.reduced_motion:
			view.parcel.rotation.y = fmod(now,TAU)
	elif view.parcel:
		view.parcel.hide()
	var loot := view.loot
	loot.visible = unit.drop.is_finite() and here.distance_squared_to(unit.drop)<DROP_DRAW*DROP_DRAW
	if loot.visible:
		loot.position = Terrain.ground(unit.drop)+Vector3.UP*(.58 if Settings.reduced_motion else .58+.047*sin(now*3.1))
		if not Settings.reduced_motion:
			loot.rotation.y = fmod(now,TAU)
	var show := gap<Sites.DRAW and (unit.hp>0 or unit.clock<Unit.VANISH)
	if not show:
		view.pose.root.hide()
		view.arc.hide()
		view.label.hide()
		view.mode = -1
		return
	if view.mode!=unit.mode and gap<SOUND_RANGE and unit.mode in [Mode.WARN,Mode.WINDUP]:
		view.cue.stream = AUDIO[unit.kind] if unit.mode==Mode.WARN else STRIKE[unit.kind]
		view.cue.play()
	view.mode = unit.mode
	var amount := 1.-smoothstep(Sites.FADE,Sites.DRAW,gap)
	view.pose.pose(unit,dt,Settings.reduced_motion,amount)
	var foot := Terrain.ground(unit.point)
	view.arc.visible = unit.mode==Mode.WINDUP
	if view.arc.visible:
		var yaw := atan2(unit.heading.x,unit.heading.y)
		var ground := Terrain.grade(unit.point) if Terrain.outer(unit.point) else Road.slope(foot.z)
		view.arc.transform = Transform3D(ground*Basis(Vector3.UP,yaw),foot+Vector3.UP*.257)
	_label(view,unit,foot,gap,selected)

func update(world,dt:float) -> void:
	var room = world.room
	var f = world.game.mine()
	var here := Vector2(room.actor.position.x,room.actor.position.z)
	showing = false
	for site:int in patches:
		var root:Node3D = patches[site]
		var group = world.groups[site]
		var show:bool = room.outside and group.awake and here.distance_to(Sites.BOUNDS[site].get_center())<Sites.WARM
		if root.visible!=show:
			root.visible = show
		if not show:
			continue
		showing = true
		var used:Array[Rect2] = []
		for unit:Unit in group.members:
			_show(models[unit.index],unit,here,f!=null and f.subject==unit.id,dt,world.now)
			_space(models[unit.index],room.orbit.lens,used)
