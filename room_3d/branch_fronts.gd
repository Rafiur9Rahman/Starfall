extends "res://room_3d/public_craft.gd"
## These are real public thresholds. Only the facade and the visible leaf
## stream out. Each block, gate and its map footprint stay in the survey.
const Sites := preload("res://room_3d/branch_sites.gd")
const Arch := preload("res://room_3d/architecture.gd")
const PLASTER := Color("ffe9bf")
const PEBBLE := Color("746077")
const BLUE := Color("26649a")
const CANVAS := Color("ffb119")
const SLATE := Color("304269")
const HATCH := Vector3(4.52,3.72,3.45)
const HATCH_INSET := 2.51
const TRIM := .18
const LOCAL := {
	"Suncrest":preload("res://room_3d/mill_craft.gd"),
	"Mossbell":preload("res://room_3d/moss_craft.gd"),
	"Cinderstep":preload("res://room_3d/forge_craft.gd"),
	"Cairnwatch":preload("res://room_3d/cairn_craft.gd"),
	"Crownmere":preload("res://room_3d/arch_craft.gd"),
	"Driftlight":preload("res://room_3d/sail_craft.gd")
}
var artists := {}
var _counter:Mesh
const SILL := .86
const DOOR := Arch.DOOR_HALF_WIDTH
const PITCH := 2.45
const RIDGE := .39
const EAVES := .48
const ROOF_PROBE := Vector3(EAVES*2.,2.72,EAVES*2.)
const PORCH := Vector3(0,2.27,1.8)
const PORCH_POWER := 2.16
const PORCH_RANGE := 5.1
const PORCH_TINT := Color("ffb154")
const PORCH_HALO := 1.94
const OVERHANG := Vector3(0.,3.52,.74)

func build(place) -> void:
	use(place)
	for id:String in Sites.IDS:
		var city := Sites.town(id)
		if LOCAL.has(city):
			artists[id] = LOCAL[city].new()
			artists[id].start(town,id)
		var at := Sites.door(id)
		var base:Vector3 = town.Layout.base(at)
		var site:Dictionary = Sites.SITES[id]
		if Sites.town(id) in Sites.K.PLACES:
			_apron(id,at,site)
		var size := Vector3(site.left+site.right,site.height,site.depth)
		var x:float = (site.right-site.left)*.5
		var shell := k.group(town,id+" entrance",base)
		shell.rotation.y = PI if id in Sites.NORTH_FACING else 0.
		shell.position += shell.basis*Vector3(x,0,-site.depth*.5)
		town.entries.shop_wall(town,shell,size,id,null,base,town.entries.JAMB,-x)
		for block in shell.get_children():
			if block is StaticBody3D:
				block.set_meta(&"resume_at",Sites.recovery(id))
		town._footprint(shell,size)
		# The collision shell ends at the eaves. Give the assisted
		# camera the tiled roof, projecting signs and canopy as well.
		# These shapes never narrow the running or mounted lane.
		var gable := Vector3(size.x,0,size.z)+ROOF_PROBE
		town.sight.box(town,shell.position+Vector3.UP*(size.y+gable.y*.35),gable)
		var lip := 2.3 if id=="light_kitchen" else 1.41
		town.sight.box(town,base+shell.basis*(OVERHANG+Vector3.RIGHT*x),Vector3(size.x,1.36,lip))
		town.stream.detail(at,id+" doors",_facade.bind(id,base))
		town.stream.detail(at,id+" roof",_roof.bind(id,base))
		town.stream.detail(at,id+" trim",_trim.bind(id,base))
		if id in Sites.HALLS and Sites.town(id)!="Suncrest":
			var counter:Vector3 = town.guild_posts.offices[town.Posts.Orders.code(Sites.town(id))]
			var office := town._block(town,HATCH) as Node3D
			office.position = counter+Vector3.BACK*HATCH_INSET
			office.set_meta(&"resume_at",Sites.recovery(id))
			town._footprint(office,HATCH)
			town.stream.detail(at,id+" office",_office.bind(id,counter))
			town.stream.detail(at,id+" express",_express.bind(counter))
		if artists.has(id):
			var shop = artists[id]
			shop.survey(base,shell.basis)
			town.stream.detail(at,id+" court",_court.bind(id,base))

func _court(root:Node3D,id:String,base:Vector3) -> void:
	_orient(root,id,base)
	artists[id].court(root)
	k.batch_town(root)

# Extend the existing signed distance on a few dozen texels at each
# door. Ground, grass and footfalls read the same stones. Keep the dirt
# channel and every point beyond the market approaches untouched.
const TREAD := 3.5

func _apron(id:String,at:Vector2,site:Dictionary) -> void:
	var front := Sites.facing(id)
	var along := Vector2(site.right-site.left,TREAD)*front.y*.5
	var half := Vector2((site.right+site.left)*.5,TREAD*.5+1.)
	Sites.K.pave(at+along,front,half)

# The local street camera can land behind the public door on exit.
# Keep its heading, aim and zoom. Only the streamed art gets a cutaway.
const PORCH_LIP := {"light_kitchen":2.36,"arch_kitchen":1.98,"reading_hall":2.77,
	"star_pier":2.74,"sail_hall":2.47,"watch_lodge":1.87}
const GABLE := {"grain_lodge":2.62,"bell_nursery":2.99}

func _orient(root:Node3D,id:String,base:Vector3,lip:=0.) -> void:
	root.position = base
	root.rotation.y = PI if id in Sites.NORTH_FACING else 0.
	var b:Dictionary = Sites.SITES[id]
	var low := Vector3(-b.left-.23,0.,-b.depth-.33)
	var high := Vector3(b.right+.23,b.height+2.9,.58)
	var wall := root.global_transform*AABB(low,high-low)
	var edge := AABB(Vector3(low.x,2.56,0.),Vector3(high.x-low.x,high.y-2.56,lip))
	if lip>0. and id=="grain_lodge":
		# Only the sling and the tray hang above the lamp brackets.
		edge = AABB(Vector3(-1.13,5.78,0.),Vector3(1.96,2.67,lip))
	elif lip>0. and id=="bell_nursery":
		edge.position.y = b.height-.72
	var ledge := root.global_transform*edge if lip>0. else AABB()
	town.valley.roadside.register_cover(root,wall,ledge)

func _facade(root:Node3D,id:String,base:Vector3) -> void:
	_orient(root,id,base)
	var arch := Arch.new()
	arch.k = k
	arch._door(root,true)
	town.entries.display(id,arch,true)
	var site:Dictionary = Sites.SITES[id]
	var height:float = site.height
	var width:float = site.left+site.right
	var depth:float = site.depth
	var x:float = (site.right-site.left)*.5
	var paint:Color = artists[id].plaster if artists.has(id) else PLASTER if id in Sites.KITCHENS else TEAL
	var footing:Color = artists[id].stone if artists.has(id) else PEBBLE
	var top := height-Arch.INSIDE_LINTEL
	k.box(root,Vector3(0,height-top*.5,-depth*.5),Vector3(2.*DOOR,top,depth),paint)
	k.box(root,Vector3(0,Arch.INSIDE_LINTEL*.5,-(depth+Arch.PASSAGE_DEPTH)*.5),Vector3(2.*DOOR,Arch.INSIDE_LINTEL,depth-Arch.PASSAGE_DEPTH),paint)
	for side:float in [-1.,1.]:
		var span:float = site.left if side<0 else site.right
		var cx := side*(DOOR+span)*.5
		var edge := side*span
		k.box(root,Vector3(cx,height*.5,-depth*.5),Vector3(span-DOOR,height,depth),paint)
		k.box(root,Vector3(cx,.23,-depth*.5),Vector3(span-DOOR+.02,1.22,depth+.12),footing)
		for z in [0.,-depth*.5,-depth]:
			k.box(root,Vector3(edge,height*.5,z),Vector3(.27,height,.29),PINE,.025)
		var wall := k.group(root,"Side",Vector3(edge,0,-depth*.5))
		wall.rotation.y = side*PI*.5
		var pane_width := minf(1.73,depth*.37)
		for j in [-1.,1.]:
			_window(wall,Vector3(j*depth*.258,2.24,.062),pane_width,2.03)
			k.box(wall,Vector3(j*depth*.261,4.46,.057),Vector3(.19,minf(3.22,depth*.615),.16),PINE).rotation.z = j*.78
	for y in [SILL,3.52,height-.09]:
		for side:float in [-1.,1.]:
			k.box(root,Vector3(x+side*width*.5,y,-depth*.5),Vector3(.298,.197,depth+.24),PINE)
		k.box(root,Vector3(x,y,-depth),Vector3(width+.34,.197,.263),PINE)
		if y>SILL:
			k.box(root,Vector3(x,y,.055),Vector3(width+.34,.22,.234),PINE)
			k.box(root,Vector3(x,y-.091,.173),Vector3(width+.25,.051,.048),GOLD)
	for side:float in [-1.,1.]:
		if side>0. and id=="mill_bakery":
			continue # No space for a bracket at the end of the cottage row.
		var at := Vector3(side*1.36,2.28,.41)
		lantern(root,at)
		town._halo(root,at+Vector3.BACK*.14,PORCH_HALO,FLAME)
		k.rod(root,Vector3(side*1.36,2.86,.04),Vector3(side*1.36,2.69,.41),.053,PINE)
	# The same street cell owns glass and light. A cutaway can hide
	# the wall behind the player without switching off the street lamp.
	var lamp:OmniLight3D = town._pool(root.transform*PORCH,PORCH_TINT,PORCH_POWER,PORCH_RANGE,root.get_parent())
	lamp.name = id+" lamp"
	k.batch_town(root)

func _window(root:Node3D,p:Vector3,w:float,h:float) -> void:
	k.box(root,p,Vector3(w,h,.136),PINE,.048)
	k.box(root,p+Vector3.BACK*.078,Vector3(w-.191,h-.179,.08),k.lantern(GLASS,1.22,true))
	for i in [-1.,0.,1.]:
		k.box(root,p+Vector3(i*w*.276,0,.123),Vector3(.063,h,.054),PINE)
	k.box(root,p+Vector3(0,h*.06,.121),Vector3(w,.077,.063),PINE)
	for s:float in [-1.,1.]:
		k.box(root,p+Vector3(0,h*.5*s,.056),Vector3(w+.2,.121,.253),BRONZE,.017)

func _roof(root:Node3D,id:String,base:Vector3) -> void:
	_orient(root,id,base,GABLE.get(id,0.))
	var site:Dictionary = Sites.SITES[id]
	if artists.has(id):
		artists[id].roof(self,root)
		k.batch_town(root)
		return
	var kitchen := id in Sites.KITCHENS
	var ridge := k.group(root,"Eaves",Vector3((site.right-site.left)*.5,site.height,-site.depth*.5))
	var body := Vector2(site.right+site.left,site.depth)
	if kitchen:
		ridge.rotation.y = PI*.5
		body = Vector2(body.y,body.x)
	_gable(ridge,body,PITCH if kitchen else PITCH+1.,BLUE if kitchen else TEAL)
	if kitchen:
		var flue := Vector3(site.right-1.02,site.height+1.74,-site.depth*.75)
		k.box(root,flue,Vector3(1.04,3.87,1.23),PEBBLE,.06)
		k.box(root,flue+Vector3.UP*1.8,Vector3(1.33,.31,1.51),PINE,.04)
		for x in [-.29,.29]:
			k.cyl(root,flue+Vector3(x,2.24,0),.21,.237,.74,CORAL,8)
		# Wind vane and gilded fish point to the kitchen from Pier Walk.
		var vane := k.group(root,"Weather fish",Vector3(-1.34,site.height+PITCH,-site.depth*.5))
		vane.rotation.y = -PI*.36
		k.cyl(vane,Vector3.UP*.73,.057,.057,1.92,PINE,6)
		k.rod(vane,Vector3(-1.16,.86,0),Vector3(1.16,.86,0),.063,GOLD)
		fish(vane,Vector3.UP*1.55,1.97,CORAL)
	else:
		var mast := Vector3(0,site.height+PITCH+1.,-site.depth*.23)
		k.cyl(root,mast+Vector3.UP*1.32,.097,.075,3.49,PINE,8)
		for i in 6:
			var p := mast+Vector3(.158+i*.304,2.35-.053*i,.19*sin(i*1.31))
			k.box(root,p,Vector3(.39,.957-.114*i,.069),CORAL).rotation.y = -.48*cos(i*1.31)
		k.ball(root,mast+Vector3.UP*3.19,Vector3.ONE*.159,GOLD,8)
		shield(root,mast+Vector3(0,-2.16,site.depth*.23+.28),1.12)
	k.batch_town(root)

func _gable(root:Node3D,size:Vector2,rise:float,paint:Color) -> void:
	var half := size.x*.5
	var run := half+EAVES
	var slope := atan(rise/half)
	var span := run/cos(slope)
	var depth := size.y+EAVES*2.
	for i in 12:
		var step := rise/12.
		k.box(root,Vector3.UP*step*(i+.5),Vector3(size.x*(1.-float(i)/12.),step+.01,size.y),PINE)
	for side:float in [-1.,1.]:
		var roof := k.group(root,"Roof tile",Vector3(run*.5*side,rise-run*.5*tan(slope),0))
		roof.rotation.z = -side*slope
		k.box(roof,Vector3.ZERO,Vector3(span,.248,depth),paint)
		for i in 7:
			var at := Vector3(side*(i-3.)*span/7.,.117,0)
			k.box(roof,at,Vector3(span/7.+.028,.086,depth+.021),paint.lightened((i%3)*.037)).rotation.z = -.082*side
		for s:float in [-1.,1.]:
			k.box(roof,Vector3.BACK*s*depth*.5,Vector3(span,.422,.236),PINE,.027)
			k.box(roof,Vector3(0,.066,s*(depth*.5+.124)),Vector3(span,.057,.034),GOLD)
	k.box(root,Vector3.UP*(rise+.125),Vector3(RIDGE,.314,depth+.49),PINE,.053)

func _trim(root:Node3D,id:String,base:Vector3) -> void:
	_orient(root,id,base,PORCH_LIP.get(id,0.))
	var site:Dictionary = Sites.SITES[id]
	var width:float = site.left+site.right
	var x:float = (site.right-site.left)*.5
	if artists.has(id):
		artists[id].facade(self,root)
		k.batch_town(root)
		return
	if id in Sites.KITCHENS:
		var awning := k.group(root,"Sun cloth",Vector3(x,3.62,.06))
		for i in 15:
			var edge := width/15.
			var mid := (i-7)*edge
			var cloth := CANVAS if i%3!=1 else BUTTER
			k.box(awning,Vector3(mid,-.219,1.07),Vector3(edge+.004,.087,2.339),cloth).rotation.x = .238
			k.box(awning,Vector3(mid,-.645,2.189),Vector3(edge,.338,.092),cloth,.032)
			k.ball(awning,Vector3(mid,-.812,2.19),Vector3(edge*.49,.143,.047),cloth,8)
		for s:float in [-1.,1.]:
			k.rod(awning,Vector3(width*s*.481,-1.173,0),Vector3(width*s*.481,-.529,2.15),.084,PINE,7)
		k.box(awning,Vector3(0,-.563,2.09),Vector3(width+.188,.159,.164),PINE,.038)
		board(root,Vector3(x,4.17,.218),town.Shops.NAMES[id].to_upper(),width-2.22,.863)
		bowl(root,Vector3(-site.left+.57,4.17,.276),.721)
		fish(root,Vector3(site.right-.568,4.15,.314),1.08,CORAL)
		board(root,Vector3(0,3.148,.282),"DINE IN",1.54,.348)
		_window(root,Vector3(3.4,2.07,.09),2.56,1.71)
	else:
		board(root,Vector3(x,4.18,.24),town.Shops.NAMES[id].to_upper(),width-.485,.847)
		board(root,Vector3(x,3.48,.269),"ADVENTURERS’ GUILD",width-1.8,.535,TEAL)
		for side:float in [-1.,1.]:
			var fx := side*2.376
			_window(root,Vector3(fx,2.,.05),1.21,2.01)
			var flag := Vector3(fx,5.61,.21)
			k.box(root,flag,Vector3(.97,1.81,.084),NAVY)
			k.rod(root,flag+Vector3(-.81,.91,.02),flag+Vector3(.81,.91,.02),.065,GOLD)
			k.star(root,flag+Vector3.BACK*.067,.386,GOLD)
		wheel(root,Vector3(0,5.61,.241),.807)
	# A high projecting shingle is visible down the road in both directions.
	var pub := id in Sites.KITCHENS
	var side := -1. if pub else 1.
	var arm := Vector3(-site.left if pub else site.right,5.21,-1.82)
	k.rod(root,arm,arm+Vector3.RIGHT*side*2.52,.103,PINE,7)
	k.rod(root,arm+Vector3.DOWN*.98,arm+Vector3.RIGHT*side*1.23,.087,BRONZE,7)
	for sign:float in [-1.,1.]:
		var plate := k.group(root,"Hanging sign",arm+Vector3(side*1.731,-1.13,0))
		plate.rotation.y = sign*PI*.5
		if pub:
			bowl(plate,Vector3.BACK*.165,.849)
		else:
			shield(plate,Vector3.BACK*.165,.736)
	k.cyl(root,arm+Vector3(side*1.731,-.36,0),.041,.041,.853,GOLD,6)
	k.batch_town(root)

func poles_at(root:Node3D,base:Vector3) -> void:
	k.box(root,base+Vector3.UP*1.711,Vector3(.217,3.5,.219),PINE,.013)
	for y in [.451,1.249,3.217]:
		k.box(root,base+Vector3.UP*y,Vector3(.27,.127,.276),GOLD,.016)

func _office(root:Node3D,id:String,base:Vector3) -> void:
	root.position = base
	# The stand keeps the direction of the existing orders counter,
	# even at branches with the public door around the other side.
	root.rotation.y = town.Posts.Orders.FACE
	var w := HATCH.x
	var centre := Vector3.FORWARD*HATCH_INSET+Vector3.UP*HATCH.y*.5
	var tint:Color = artists[id].plaster if artists.has(id) else PLASTER
	var wall:Color = artists[id].rug if artists.has(id) else TEAL
	k.box(root,centre,HATCH,tint,.036)
	# The back of the outdoor office also faces a public street. A
	# pigeonhole and a crest mark the wing to people coming from homes.
	var far := HATCH_INSET+HATCH.z*.5
	var end := k.group(root,"Back street",Vector3(0,0,-far))
	end.rotation.y = PI
	for side:float in [-1.,1.]:
		var return_wall := k.group(root,"Office wing",Vector3(side*w*.5,0,-HATCH_INSET))
		return_wall.rotation.y = side*PI*.5
		_window(return_wall,Vector3(0,2.106,.071),1.972,1.667)
		poles_at(root,Vector3(side*(w*.5-.043),0,-far+.027))
		poles_at(root,Vector3(side*(w*.5-.043),0,-HATCH_INSET+HATCH.z*.5-.027))
		k.box(return_wall,Vector3(0,.637,.062),Vector3(HATCH.z,1.25,.116),wall)
		_window(end,Vector3(1.471*side,2.133,.068),1.04,1.59)
	k.box(end,Vector3(0,.61,.042),Vector3(w,1.21,.146),wall)
	shield(end,Vector3(0,2.371,.089),.77)
	for i in 5:
		var p := Vector3((i-2)*.98,3.908,-2.14)
		k.box(root,p,Vector3(.998,.18,5.31),(artists[id].rug if artists.has(id) else TEAL).lightened((i%2)*.072)).rotation.x = .221
	k.box(root,Vector3(0,3.326,.422),Vector3(w+.619,.315,.22),PINE)
	k.batch_town(root)

# Keep the roof and locally painted wing in their own loading step.
# The six express desks use the same ledger, lamps and crest. Share
# just that mesh. Lettering still retires with the street.
func _express(root:Node3D,base:Vector3) -> void:
	root.position = base
	root.rotation.y = town.Posts.Orders.FACE
	if not _counter:
		var furniture := k.group(root,"Express fittings")
		_carve(furniture)
		_counter = k.town_mesh(furniture)
		furniture.free()
	k._piece(root,Vector3.ZERO,_counter,null)
	board(root,Vector3(0,2.816,-.33),"GUILD  ·  EXPRESS",3.24,.558)
	k.batch_town(root)

func _carve(root:Node3D) -> void:
	for side:float in [-1.,1.]:
		lantern(root,Vector3(1.688*side,2.45,-.474))
	k.box(root,Vector3.UP*.52,Vector3(2.51,1.02,1.125),PINE,.06)
	k.box(root,Vector3.UP*1.07,Vector3(2.65,.158,1.238),BRONZE,.042)
	k.box(root,Vector3(0,1.946,-.644),Vector3(2.61,1.68,.151),NAVY,.064)
	for i in 4:
		var p := Vector3((i-1.5)*.559,1.929-.117*(i%2),-.538)
		k.box(root,p,Vector3(.488,.71,.034),BUTTER).rotation.z = sin(i*3.72)*.149
		for row in 3:
			k.box(root,p+Vector3(0,row*.109-.078,.033),Vector3(.282,.033,.018),BRONZE)
		k.star(root,p+Vector3(0,-.218,.047),.079,CORAL)
	shield(root,Vector3(0,.604,.62),.389)
