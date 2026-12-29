extends "res://room_3d/local_craft.gd"
## The red bakehouse, sheaf sign and weighing loft share a lane with the
## open oven. Neither the indoor baker nor the trader replaces Bess.
const OPEN := Color("702936")
const FLOUR := Color("fff2d7")
const BRICK := Color("b55233")
const THATCH := Color("e59c37")
const FIELDS := Color("9ebb4d")
const LINEN := Color("ffdc82")
const BUN_SIZE := Vector3(.227,.124,.139)
const WINDOW_LEDGE := Vector3(1.52,.153,.539)
const PROOF_SHELF := Vector3(2.478,.121,.619)
var rotor:Node3D
var balance:Node3D

func _style() -> void:
	plaster = FLOUR if kitchen else LINEN
	stone = BRICK if kitchen else GRAIN
	walls = Color("dc944f") if kitchen else Color("977248")
	rug = OPEN if kitchen else Color("25664e")
	braid = LINEN
	apron = Color("ded4b3")
	fire_sign = "HOT FROM THE MILL"

func roof(front,root:Node3D) -> void:
	var ridge := k.group(root,"Thatch",center)
	if kitchen:
		# A shallow roof, bread-oven vents and a cross-gable facing
		# south across the bread table. Keep the village mill tallest.
		ridge.rotation.y = PI*.5
		front._gable(ridge,Vector2(site.depth,span),2.03,RED)
		var dormer := k.group(root,"Flour loft",Vector3(-1.31,site.height,-.872))
		front._gable(dormer,Vector2(3.46,2.37),1.55,HONEY)
		front._window(root,Vector3(-1.31,site.height+.51,.446),1.1,.84)
		for i in 2:
			var p := Vector3(-4.605+i*.82,site.height+1.38,-site.depth*.758)
			k.cyl(root,p,.632,.449,3.24,BRICK,10)
			for y in [.504,1.43]:
				k.cyl(root,p+Vector3.UP*y,.523,.539,.225,BUTTER,10)
			k.cyl(root,p+Vector3.UP*1.698,.484,.418,.253,PINE,10)
	else:
		front._gable(ridge,Vector2(span,site.depth),3.52,THATCH)
		# The tray on the hoist is above the lane and outside the door.
		var beam := Vector3(x,site.height+1.36,.331)
		k.box(root,beam,Vector3(.307,.304,3.18),PINE,.034)
		k.rod(root,beam+Vector3.DOWN*1.16,beam+Vector3.BACK*1.15,.096,BRONZE)
		k.cyl(root,beam+Vector3(0,-.19,1.453),.289,.289,.198,GOLD,10).rotation.z = PI*.5
		k.rod(root,beam+Vector3(0,-.19,1.62),beam+Vector3(0,-1.34,1.62),.036,TWINE,6)
		for s:float in [-1.,1.]:
			k.rod(root,beam+Vector3(0,-1.34,1.62),beam+Vector3(s*.75,-2.06,1.62),.037,TWINE,6)
		k.box(root,beam+Vector3(0,-2.07,1.62),Vector3(1.58,.09,.88),GRAIN)
		for i in [-1,0,1]:
			_bag(root,beam+Vector3(i*.48,-2.02,1.62),.642,HONEY if i==0 else FLOUR)

func facade(front,root:Node3D) -> void:
	if kitchen:
		food_sign(root,4.156,OPEN)
		_wheat(root,Vector3(site.right-.603,4.19,.206),.875)
		# The two shelves are together over the bread queue. The right
		# jamb meets the house at the end of the row.
		for offset:float in [-4.39,-2.49]:
			var p := Vector3(offset,2.15,.12)
			front._window(root,p,1.46,1.72)
			var sill := p+Vector3(0,-.932,.139)
			k.box(root,sill,WINDOW_LEDGE,GRAIN)
			for i in 3:
				_on_shelf(root,sill+Vector3((i-1)*.438,WINDOW_LEDGE.y*.5,.083),.92)
			k.box(root,p+Vector3(0,1.175,.446),Vector3(1.67,.172,1.33),BRICK,.034).rotation.x = .316
		# A high run of coloured bake-day pennants finishes over the
		# existing outdoor oven. Keep the old bread queue underneath.
		pennants(root,Vector3(-site.left,4.84,.05),Vector3(-10.954,4.298,.59),.38,[HONEY,RED,FLOUR],5)
	else:
		board(root,Vector3(x,4.149,.241),name.to_upper(),span-.25,.769)
		board(root,Vector3(x,3.507,.289),GUILD,span-.72,.502,rug)
		for s:float in [-1.,1.]:
			var p := Vector3(2.18*s,1.91,.089)
			front._window(root,p,1.25,1.68)
			shield(root,p+Vector3(0,3.61,.133),.625)
			_wheat(root,p+Vector3(0,1.48,.069),.659)
		# A high grain walk marks the way from the original tin stand.
		var a := Vector3(site.right,6.167,.078)
		var b:Vector3 = town.guild_posts.desk+Vector3.UP*4.476-root.position
		pennants(root,a,b,.52,[TEAL,HONEY],14)
		k.cyl(root,b-Vector3.UP*.882,.068,.054,1.868,GOLD,7)
		board(root,b-Vector3.UP*.564,"‹   GRAIN LODGE",3.71,.606,rug)
		shield(root,b+Vector3.UP*.47,.549)

# Place the rounded base just into the wood, leaving a flat contact
# patch. The rolls on the wall and in the oven use their own mounts.
func _on_shelf(root:Node3D,surface:Vector3,r:float) -> void:
	_bun(root,surface+Vector3.UP*(BUN_SIZE.y-.011)*r,r)

func _bun(root:Node3D,p:Vector3,r:float) -> void:
	k.ball(root,p,BUN_SIZE*r,THATCH,11)
	for i in [-1,0,1]:
		k.ball(root,p+Vector3(.088*i,.111-.014*abs(i),0)*r,Vector3(.023,.012,.076)*r,FLOUR,7).rotation.y = .405

func _bag(root:Node3D,p:Vector3,r:float,dye:Color) -> void:
	k.ball(root,p+Vector3.UP*.369*r,Vector3(.369,.471,.341)*r,dye,9)
	k.cyl(root,p+Vector3.UP*.884*r,.128*r,.221*r,.258*r,dye,7)
	k.cyl(root,p+Vector3.UP*.79*r,.144*r,.141*r,.113*r,RED,7)
	k.star(root,p+Vector3(0,.341,.342)*r,.162*r,BRONZE)

func _wheat(root:Node3D,p:Vector3,r:float) -> void:
	for i in [-1,0,1]:
		var stem := k.group(root,"Sheaf",p+Vector3(i*.127,0,.022*abs(i))*r)
		stem.rotation.z = i*-.421
		stem.scale = Vector3.ONE*r
		k.rod(stem,Vector3.DOWN*.551,Vector3.UP*.68,.036,BRONZE,5)
		for row in 3:
			for s:float in [-1.,1.]:
				k.ball(stem,Vector3(.084*s,.132+.195*row,.012),Vector3(.073,.139,.048),HONEY if i==0 else GOLD,6).rotation.z = -.518*s
	k.box(root,p+Vector3(0,-.145,.091)*r,Vector3(.498,.148,.139)*r,RED,.039)

func _mill(root:Node3D,p:Vector3,r:float,moving:=false) -> void:
	var tower := k.group(root,"Mill",p)
	tower.scale = Vector3.ONE*r
	k.cyl(tower,Vector3.UP*.614,.39,.279,1.229,FLOUR,9)
	k.cyl(tower,Vector3.UP*1.404,.462,.073,.557,RED,9)
	for h in [.13,.45,1.17]:
		k.cyl(tower,Vector3.UP*h,.401-.06*h,.413-.06*h,.071,GRAIN,10)
	k.rod(tower,Vector3.UP*1.196,Vector3(0,1.196,.547),.098,BRONZE,7)
	var ax := k.group(tower,"Sails",Vector3(0,1.196,.522))
	ax.rotation.z = .6
	if moving:
		ax.set_meta(&"animated",true)
		rotor = ax
	for i in 4:
		var sail := k.group(ax,"Canvas")
		sail.rotation.z = i*PI*.5
		k.box(sail,Vector3.UP*.503,Vector3(.056,1.057,.082),PINE)
		k.box(sail,Vector3(.146,.729,0),Vector3(.246,.642,.066),BUTTER)
		k.box(sail,Vector3(.146,.915,.043),Vector3(.239,.111,.031),RED)
	k.cyl(ax,Vector3.BACK*.054,.161,.163,.149,GOLD,8).rotation.x = PI*.5
	if moving:
		k.batch_town(ax)

func counter(root:Node3D,edge:float,height:float) -> void:
	var lintel := Vector3(0,height+.25,-.134)
	var length := edge*2.+.51
	k.box(root,lintel,Vector3(length,.209,.317),GRAIN)
	for s:float in [-1.,1.]:
		var foot := Vector3(edge*s,Sites.BAR.y,-.011)
		var head := Vector3(foot.x,lintel.y,foot.z)
		k.box(root,(foot+head)*.5,Vector3(.189,head.y-foot.y,.183),GRAIN)
		k.box(root,foot+Vector3.UP*.128,Vector3(.239,.251,.244),OPEN if kitchen else GREEN)
		k.rod(root,head-Vector3.UP*.811,head-Vector3.RIGHT*(s*.653),.078,GRAIN,5)
	if kitchen:
		# Miniature of the red tiles over the public oven.
		for i in 9:
			var mid := lintel+Vector3((i-4)*length/9.,.222,.131)
			var colour := OPEN if i%2 else BRICK
			k.box(root,mid,Vector3(length/9.+.008,.102,.876),colour,.031).rotation.x = .275
			k.box(root,mid+Vector3(0,-.141,.412),Vector3(length/9.,.104,.132),colour,.036)
	else:
		var peak := lintel+Vector3.UP*.889
		for s:float in [-1.,1.]:
			k.rod(root,lintel+Vector3.RIGHT*(length*.51*s),peak,.102,GRAIN,6)
		_wheat(root,peak-Vector3.UP*.418+Vector3.BACK*.237,.961)

func rear(parent:Node3D) -> void:
	if not kitchen:
		# Incoming wheat, sorted and tagged before weighing. Set the
		# stacks directly over the cabinet in the permanent floor plan.
		var row := Vector3(Sites.STORES.x,Sites.BASE+.079,Sites.STORES.z*.5)
		for i in 5:
			var dye:Color = [LINEN,FLOUR,HONEY][i%3]
			_bag(parent,row+Vector3.RIGHT*((i-2)*.72),.87 if i%2 else .973,dye)
		board(parent,row+Vector3(0,2.739,-.152),"MARKET WEIGHTS",3.42,.497,OPEN)
		for i in 3:
			var at := row+Vector3((i-1)*1.019,1.928,-.052)
			k.box(parent,at,Vector3(.887,.683,.104),FLOUR)
			k.rod(parent,at+Vector3.LEFT*.352,at+Vector3.RIGHT*.352,.037,GRAIN)
			var measure := i+1
			for j in measure:
				k.cyl(parent,at+Vector3((j-i*.5)*.211,.087,.112),.114,.091,.169,BRONZE,7)
	# Proofing racks on both sides of the oven. The centre bay is
	# occupied by the oven itself, with the name on its lintel.
	for s:float in [-1.,1.]:
		var p := Vector3(3.264*s,2.182,.391)
		if kitchen:
			k.box(parent,p,PROOF_SHELF,GRAIN)
			for i in 3:
				var at := p+Vector3((i-1)*.659,0,0)
				if s<0:
					_bag(parent,at+Vector3.UP*.118,.722,HONEY if i==1 else FLOUR)
				else:
					_on_shelf(parent,at+Vector3.UP*PROOF_SHELF.y*.5,.998)
		else:
			pennon(parent,p+Vector3.UP*.099,rug,2.228)
			_wheat(parent,p+Vector3(0,.115,.092),1.105)

func return_wall(parent:Node3D,width:float,rear:bool) -> void:
	if rear:
		# The weights correspond to the three bins on the grain bench.
		for j in 3:
			var p := Vector3(0,1.84+j*.683,.134)
			k.box(parent,p,Vector3(width*.67,.122,.415),GRAIN)
			for i in range(-1,2):
				_bag(parent,p+Vector3(i*.648,.062,.09),.648,[PAPER,RED,GREEN][j])
	else:
		_wheat(parent,Vector3(0,2.35,.219),1.573)
		board(parent,Vector3(0,3.819,.235),"FIRST BATCH" if kitchen else "MILL WEIGHTS",2.383,.524,rug)

func wall(parent:Node3D,side:float) -> void:
	if side<0.:
		board(parent,Vector3(0,3.723,.317),"FIRST GRIND",2.87,.521,rug)
		k.box(parent,Vector3(0,1.214,.247),Vector3(2.31,.118,.617),GRAIN)
		_mill(parent,Vector3(0,1.273,.333),1.,true)
		for s:float in [-1.,1.]:
			_bag(parent,Vector3(s*.749,1.275,.34),.654,LINEN)
	else:
		for i in 3:
			var dx := (i-1)*.852
			var p := Vector3(dx,2.622+.199*(i%2),.248)
			if kitchen:
				k.cyl(parent,p,.391,.39,.169,PINE,11).rotation.x = PI*.5
				k.rod(parent,p,p+Vector3.UP*1.45,.077,TWINE,6)
				k.cyl(parent,p+Vector3.BACK*.073,.337,.339,.117,BRONZE,11).rotation.x = PI*.5
				_bun(parent,p+Vector3.BACK*.176,1.348)
			else:
				_wheat(parent,p,1.26)
		board(parent,Vector3(0,1.52,.264),"OATS  ·  WHEAT  ·  RYE",2.971,.584,rug)

func chart(top:Node3D) -> void:
	k.box(top,Vector3.UP*.029,Vector3(1.72,.058,3.459),FIELDS)
	for i in 5:
		for side:float in [-1.,1.]:
			var p := Vector3(side*.513,.099,i*.595-1.185)
			k.box(top,p,Vector3(.562,.074,.49),HONEY if i%2 else GREEN,.049)
			for j in [-1,0,1]:
				k.box(top,p+Vector3(j*.139,.041,0),Vector3(.041,.039,.413),LINEN)
	k.box(top,Vector3.UP*.079,Vector3(.247,.038,3.454),PAPER)
	for i in 6:
		k.cyl(top,Vector3(0,.123,i*.39-.81),.073,.053,.079,RED,6)
	_mill(top,Vector3(0,.102,-1.428),.481)
	for i in [-1,0,1]:
		var p := Vector3(i*.372,.204,1.359)
		k.box(top,p,Vector3(.304,.242,.387),FLOUR)
		k.box(top,p+Vector3.UP*.149,Vector3(.261,.261,.42),RED).rotation.z = PI*.25
	board(top,Vector3(0,-.31,1.968),"GRAIN ROAD",1.74,.416)

func crew(top:Node3D) -> void:
	# Grain merchants compare samples on the beam, one sack at a time.
	balance = k.group(top,"Weighing grain",Vector3(0,1.021,-.17))
	balance.set_meta(&"animated",true)
	k.rod(top,Vector3(0,0,-.265),Vector3(0,1.14,-.265),.063,BRONZE)
	k.cyl(top,Vector3(0,.056,-.265),.369,.317,.104,GRAIN,11)
	k.rod(balance,Vector3.LEFT*.76,Vector3.RIGHT*.76,.052,BRONZE)
	k.star(balance,Vector3.BACK*.092,.187,GOLD)
	for s:float in [-1.,1.]:
		var end := Vector3.RIGHT*s*.619
		for a in [-1.,1.]:
			k.rod(balance,end,end+Vector3(a*.21,-.541,0),.017,TWINE,5)
		k.cyl(balance,end+Vector3.DOWN*.564,.069,.229,.159,GOLD)
		if s<0:
			k.cyl(balance,end+Vector3.DOWN*.372,.109,.09,.214,DARK,8)
		else:
			k.ball(balance,end+Vector3.DOWN*.47,Vector3(.179,.076,.179),HONEY,8)
	k.batch_town(balance)
	book(top,Vector3(0,0,1.054),RED,1.,-.257)
	for i in 3:
		_bag(top,Vector3((i-1)*.524,0,-1.406),.622,[FLOUR,LINEN,GREEN][i])

# A baker's cooling trolley. Keep both sides open and show the
# slashed loaves on the front tray, with kneaded rolls underneath.
func stores(root:Node3D) -> void:
	for side:float in [-1.,1.]:
		for depth:float in [-1.,1.]:
			var post := Vector3(side*1.702,0,depth*.371)
			k.box(root,post+Vector3.UP*1.584,Vector3(.112,2.701,.118),GRAIN)
			k.cyl(root,post+Vector3.UP*.192,.18,.18,.118,DARK,8).rotation.z = PI*.5
	for i in 4:
		var h := .431+.633*i
		shelf(root,h,THATCH)
		for j in range(-2,3):
			var p := Vector3(.615*j,h,.172)
			if i in [1,3]:
				_on_shelf(root,p,1.308)
			else:
				k.ball(root,p+Vector3.UP*.18,Vector3(.239,.187,.219),HONEY,10)
				k.rod(root,p+Vector3(-.093,.319,.113),p+Vector3(.127,.304,.123),.024,FLOUR,6)
	shelf(root,RACK_TOP,GRAIN)

func rack(root:Node3D,p:Vector3) -> void:
	for i in 4:
		_bag(root,p+Vector3((i-1.5)*.79,0,0),.758,FLOUR if i%2 else HONEY)

func hearth(parent:Node3D,baking:Node3D) -> void:
	# Stone dome and an open iron mouth above the shared coals.
	k.cyl(parent,Vector3(0,2.302,-.038),1.41,1.366,.27,BRICK,13).scale.z = .641
	k.ball(parent,Vector3(0,2.365,-.071),Vector3(1.396,1.154,.876),BLEACHED,13)
	k.cyl(parent,Vector3(0,2.636,.692),.561,.561,.076,DARK,14).rotation.x = PI*.5
	k.box(parent,Vector3(0,2.461,.696),Vector3(1.12,.433,.097),DARK)
	arch(parent,Vector3(0,2.642,.74),.632,BRICK,.179,.166)
	for i in [-1,0,1]:
		_bun(baking,Vector3(i*.334,2.535,.824),.819)
	_wheat(parent,Vector3(0,3.489,.487),.923)

func flooring(inn,root:Node3D,mat:ShaderMaterial) -> void:
	mat.set_shader_parameter("oak",Color("ad6339"))
	mat.set_shader_parameter("course",.241)
	mat.set_shader_parameter("length_m",1.83)
	if kitchen:
		# Patchwork mats leave the gap between the two tables open.
		inn._rug(root,Vector3.BACK*4.88,Vector2(3.67,3.95),rug)
		inn._rug(root,Vector3.FORWARD*1.342,Vector2(3.08,3.811),rug)
	else:
		super.flooring(inn,root,mat)

func advance(seconds:float) -> void:
	if rotor:
		rotor.rotation.z = seconds*.38+.6
	if balance:
		balance.rotation.z = sin(seconds*1.44)*.078
