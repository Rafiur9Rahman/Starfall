extends "res://room_3d/local_craft.gd"
## The short way to Food is the old stall, now the evening hatch.
## The long tables face each other across the night shift's coat hooks.
## A smithy on the side lane leads round to the southern lodge door.
const SLAG := Color("454056")
const IRON := Color("393045")
const COPPER := Color("d86734")
const PATINA := Color("448886")
const STEEL := Color("7d86a0")
const BLUE := Color("294577")
const SPARK := Color("ffa229")
const QUARRY := Color("716375")
const ANVIL := Vector3(4.178,0,-4.943)
const PAD := Vector3(1.278,1.45,2.17)
const SHED := Vector3(1.91,3.132,4.689)
var cog:Node3D
var hammer:Node3D

func _style() -> void:
	plaster = Color("cd8963") if kitchen else Color("907684")
	walls = Color("ac5b35") if kitchen else SLAG
	stone = QUARRY
	rug = Color("423849") if kitchen else BLUE
	braid = SPARK if kitchen else COPPER
	apron = PATINA
	fire_sign = "SHIFT POT"

func roof(front,root:Node3D) -> void:
	# The double sawtooth reads as a workshop from the workers' row.
	if kitchen:
		var row:float = site.depth/3.
		for i in 3:
			var saw := k.group(root,"Roof lights",Vector3(x,site.height,-row*(i+.5)))
			k.box(saw,Vector3(0,.623,0),Vector3(span,1.252,row),SLAG)
			k.box(saw,Vector3(0,1.107,row*.471),Vector3(span*.874,.855,.198),k.lantern(GLASS,1.36,true))
			for j in 6:
				k.box(saw,Vector3((j-2.5)*.937,1.082,row*.512),Vector3(.09,.972,.17),IRON)
			var skin := k.group(saw,"Sheet",Vector3.UP*1.112)
			skin.rotation.x = -.372
			k.box(skin,Vector3.ZERO,Vector3(span+.66,.237,row+.932),BLUE)
			for j in 5:
				k.box(skin,Vector3((j-2)*1.158,.127,0),Vector3(.079,.133,row+.979),COPPER)
			k.box(skin,Vector3(0,0,row*.5+.434),Vector3(span+.818,.366,.16),IRON)
		# A banked kitchen stove has a shorter stack than the public furnace.
		var flue := Vector3(-1.916,site.height+2.28,-6.917)
		k.cyl(root,flue,.687,.541,5.221,IRON,9)
		for h in [-.669,.88,2.381]:
			k.cyl(root,flue+Vector3.UP*h,.744,.748,.293,COPPER,10)
		k.cyl(root,flue+Vector3.UP*2.627,.426,.421,.121,k.lantern(SPARK,1.277),8)
	else:
		var ridge := k.group(root,"Guild roof",center)
		front._gable(ridge,Vector2(span,site.depth),2.624,BLUE)
		for d:float in [-1.,1.]:
			var tower := Vector3(x+d*(span*.5-.624),site.height,-.719)
			_turret(root,tower)
		var cap := center+Vector3.UP*2.711
		k.box(root,cap,Vector3(.486,.542,site.depth+1.58),COPPER)
		_wheel(root,Vector3(x,site.height+.826,.399),1.12)

func _turret(root:Node3D,p:Vector3) -> void:
	var cupola := k.group(root,"Vent",p)
	cupola.rotation.y = PI*.125
	k.cyl(cupola,Vector3.UP*1.128,.794,.716,3.014,QUARRY,8)
	k.cyl(cupola,Vector3.UP*2.259,.947,.947,1.103,k.lantern(SPARK,1.117,true),8)
	for i in 8:
		var path := Vector3.BACK.rotated(Vector3.UP,i*PI*.25)
		k.box(cupola,path*.936+Vector3.UP*2.245,Vector3(.156,1.23,.148),IRON)
	for h in [.062,1.747,2.816]:
		k.cyl(cupola,Vector3.UP*h,1.078,1.045,.212,IRON,8)
	k.cyl(cupola,Vector3.UP*3.31,1.251,.177,1.,COPPER,8)
	k.cyl(cupola,Vector3.UP*3.831,.474,.23,.398,PATINA,8)

func facade(front,root:Node3D) -> void:
	if kitchen:
		food_sign(root,4.116,rug)
		_pan(root,Vector3(2.033,3.907,.265),.867)
		for d:float in [-1.,1.]:
			front._window(root,Vector3(d*2.064,1.949,.147),1.121,1.636)
			for j in 4:
				k.box(root,Vector3(d*2.074,1.475+j*.371,.341),Vector3(1.263,.115,.276),COPPER).rotation.x = .399
		# A shift bell in the gap beside the name plate.
		var p:Vector3 = Vector3(-site.left+.174,3.397,.958)
		k.rod(root,p,p+Vector3.FORWARD,.089,IRON)
		k.cyl(root,p+Vector3.DOWN*.542,.412,.247,.629,GOLD,8)
		k.cyl(root,p+Vector3.DOWN*.859,.459,.391,.147,BRONZE,9)
		k.ball(root,p+Vector3.DOWN*.949,Vector3.ONE*.132,STEEL,8)
	else:
		guild_sign(root,4.83,BLUE,.813)
		for d:float in [-1.,1.]:
			var edge:float = d*(site.left if d<0 else site.right)
			var width := absf(edge)-1.935
			var face := Vector3((edge+d*1.452)*.5,1.914,.103)
			front._window(root,face,width,1.991)
			arch(root,face+Vector3.UP*.265,width*.41,COPPER,.177,.354)
			for j in 10:
				var foot := Vector3(edge*.949,.317+.687*j,.123)
				k.box(root,foot,Vector3(.819,.674,.641),QUARRY if j%3 else SLAG,.034)
				k.ball(root,foot+Vector3.BACK*.341,Vector3(.079,.079,.051),COPPER,7)
			k.box(root,Vector3(edge*.949,6.69,.144),Vector3(1.173,.415,.953),IRON)

func survey(base:Vector3,basis:Basis) -> void:
	if not kitchen:
		solid(base,basis,ANVIL,PAD)
		town.sight.box(town,base+ANVIL+Vector3.UP*SHED.y,Vector3(SHED.x,.718,SHED.z))
		Sites.K.pave(Sites.door(id)+Vector2(5.189,-4.15),Vector2.DOWN,Vector2(2.11,4.389))

func court(root:Node3D) -> void:
	if kitchen:
		return
	# From the forge see the matching shield, then follow the tools to
	# the open south door. Keep the street clear outside the canopy.
	var back := k.group(root,"Street sign",Vector3(x,0,-site.depth-.114))
	back.rotation.y = PI
	board(back,Vector3(0,4.833,.116),"CINDERSTEP GUILD",6.864,.866,rug)
	board(back,Vector3(0,3.951,.136),"‹    THROUGH THE YARD",5.267,.65)
	shield(back,Vector3(0,2.192,.184),.99)
	for d:float in [-1.,1.]:
		pennon(back,Vector3(d*2.849,2.142,.19),COPPER,2.374)
	var work := k.group(root,"Workshop",ANVIL)
	work.rotation.y = PI*.5
	k.box(work,Vector3(0,SHED.y,0),Vector3(SHED.z,.213,SHED.x),BLUE).rotation.x = .221
	for s:float in [-1.,1.]:
		k.rod(work,Vector3(s*2.093,2.,-.587),Vector3(s*2.093,2.91,.836),.11,IRON)
		lantern(work,Vector3(s*2.093,2.469,.809),.987)
		_pan(work,Vector3(s*1.661,1.473,-.511),1.146)
	board(work,Vector3(0,3.056,.976),"‹    GUILD",2.974,.657,rug)
	_anvil(work,Vector3.ZERO,.996)
	_bars(work,Vector3(-.639,.831,.264),.633)

func _anvil(parent:Node3D,p:Vector3,scale:float) -> void:
	var work := k.group(parent,"Anvil",p)
	work.scale = Vector3.ONE*scale
	k.box(work,Vector3.UP*.418,Vector3(2.119,.836,1.233),GRAIN,.046)
	for y in [.123,.681]:
		k.box(work,Vector3.UP*y,Vector3(2.147,.095,1.261),IRON)
		for i in [-1,1]:
			k.ball(work,Vector3(.731*i,y,.623),Vector3.ONE*.065,BRONZE,7)
	var metal := Vector3(.189,.846,0)
	k.box(work,metal+Vector3.UP*.079,Vector3(1.014,.17,.743),SLAG,.043)
	k.box(work,metal+Vector3.UP*.314,Vector3(.531,.442,.519),IRON,.037)
	k.box(work,metal+Vector3.UP*.574,Vector3(1.067,.215,.662),STEEL,.048)
	k.cyl(work,metal+Vector3(.672,.537,0),.175,.029,.57,STEEL,7).rotation.z = -PI*.5

func _bars(parent:Node3D,p:Vector3,scale:float) -> void:
	for j in 3:
		for i in 3-j:
			var off := Vector3((i-1+j*.5)*.397,j*.216+.107,0)
			k.box(parent,p+off*scale,Vector3(.372,.209,.679)*scale,COPPER if i!=1 else GOLD,.037*scale)

func _pan(root:Node3D,p:Vector3,r:float) -> void:
	k.cyl(root,p,.346*r,.372*r,.133*r,IRON,11).rotation.x = PI*.5
	k.cyl(root,p+Vector3.BACK*.029*r,.318*r,.313*r,.113*r,STEEL,11).rotation.x = PI*.5
	k.rod(root,p+Vector3.UP*.334*r,p+Vector3.UP*.92*r,.057*r,IRON,7)
	k.ball(root,p+Vector3.UP*.901*r,Vector3.ONE*.087*r,COPPER,7)

func _wheel(parent:Node3D,p:Vector3,r:float,animated:=false) -> void:
	var ax := k.group(parent,"Drive",p)
	if animated:
		ax.set_meta(&"animated",true)
		cog = ax
	wheel(ax,Vector3.ZERO,r)
	for i in 12:
		var a := i*PI/6.
		k.box(ax,Vector3.UP.rotated(Vector3.BACK,a)*r*.928,Vector3(.229,.248,.185)*r,COPPER,.036*r).rotation.z = a
	if animated:
		k.batch_town(ax)

func counter(root:Node3D,edge:float,height:float) -> void:
	# Two valves and a return line over the pass. The registrar
	# takes names behind the smaller riveted tool frame.
	var lintel := Vector3(0,height+.344,-.195)
	for s:float in [-1.,1.]:
		var base := Vector3(s*edge,1.033,0.)
		var shoulder := Vector3(base.x,height+.308,0.)
		k.rod(root,base,shoulder,.107,COPPER if kitchen else STEEL,8)
		for y in [1.169,1.544,2.411,height+.31]:
			k.cyl(root,Vector3(base.x,y,0),.147,.15,.121,IRON,8)
		if kitchen:
			var mount := shoulder+Vector3.BACK*.209
			k.rod(root,shoulder,mount,.052,IRON,6)
			_wheel(root,mount,.208)
		else:
			k.rod(root,shoulder-Vector3.UP*.857,lintel+Vector3.RIGHT*s*1.211,.098,COPPER,6)
	k.box(root,lintel,Vector3(2.*edge+.46,.293,.241),IRON,.031)
	for i in 11:
		k.ball(root,lintel+Vector3((i-5)*edge*.164,.046,.148),Vector3.ONE*.041,GOLD,6)

func rear(parent:Node3D) -> void:
	if kitchen:
		k.box(parent,Vector3(0,3.19,.22),Vector3(4.731,.189,.382),IRON)
		for i in [-2,-1,1,2]:
			_pan(parent,Vector3(.972*i,2.29,.401),.981)
	else:
		for side:float in [-1.,1.]:
			var upright := Vector3(side*2.62,0,.364)
			k.rod(parent,upright,upright+Vector3.UP*3.76,.159,COPPER,8)
			for i in 4:
				k.cyl(parent,upright+Vector3.UP*(.28+i*1.075),.199,.199,.148,STEEL,9)
			k.rod(parent,upright+Vector3.UP*3.76,Vector3(0,3.76,.364),.151,COPPER,8)

func roster(parent:Node3D) -> void:
	_wheel(parent,Vector3(0,3.031,.343),.756,true)
	for side:float in [-1.,1.]:
		k.rod(parent,Vector3(side*.647,3.481,.274),Vector3(side*1.374,3.65,.311),.074,STEEL,8)

func return_wall(parent:Node3D,width:float,rear:bool) -> void:
	var radius := width*.244
	if rear:
		_wheel(parent,Vector3(0,2.433,.235),radius)
		return
	for i in range(-1,2):
		_pan(parent,Vector3(i*radius,2.55,.318),1.097)
	k.box(parent,Vector3(0,3.543,.24),Vector3(radius*3.057,.137,.17),COPPER)
	board(parent,Vector3(0,1.827,.241),"SKILLETS",2.48,.506,SLAG)

func wall(parent:Node3D,side:float) -> void:
	if kitchen and side<0.:
		_wheel(parent,Vector3(0,2.736,.316),1.189,true)
		board(parent,Vector3(0,1.263,.284),"END OF SHIFT",2.39,.493,rug)
		return
	k.box(parent,Vector3(0,2.299,.177),Vector3(2.379,2.437,.142),GRAIN,.068)
	for i in range(-1,2):
		var p := Vector3(i*.75,2.847,.373)
		k.rod(parent,p,p+Vector3.DOWN*1.28,.068,TWINE,7)
		k.box(parent,p,Vector3(.739,.398,.368),COPPER if i==0 else STEEL,.046)
		k.box(parent,p+Vector3.DOWN*.81,Vector3(.256,.119,.197),IRON)
	for j in [-1,1]:
		k.box(parent,Vector3(0,2.3+j*1.09,.284),Vector3(2.486,.176,.161),COPPER)

func chart(top:Node3D) -> void:
	# Workers pin the difficult switchbacks with little copper bolts.
	k.box(top,Vector3.UP*.031,Vector3(1.749,.054,3.512),SLAG,.036)
	var last:Vector3
	for i in 8:
		var p := Vector3(sin(i*1.414)*.495,.083+.031*i,1.472-.412*i)
		k.box(top,Vector3(0,p.y*.5,p.z),Vector3(1.477,p.y,.41),STEEL if i%2 else QUARRY)
		if i:
			k.rod(top,last,p,.058,GOLD,7)
		k.cyl(top,p,.085,.089,.194,COPPER,6)
		last = p
	board(top,Vector3(0,-.314,1.966),"ASCENT",1.561,.417)

func crew(top:Node3D) -> void:
	_anvil(top,Vector3(0,0,-.566),.71)
	_bars(top,Vector3(.354,0,1.),.815)
	hammer = k.group(top,"Trip hammer",Vector3(-.762,1.237,-.561))
	hammer.set_meta(&"animated",true)
	k.rod(top,Vector3(-.762,.42,-.69),Vector3(-.762,1.41,-.69),.088,IRON)
	k.rod(hammer,Vector3.ZERO,Vector3.RIGHT*.908,.055,GRAIN)
	k.box(hammer,Vector3.RIGHT*.891,Vector3(.316,.319,.379),IRON,.046)
	k.batch_town(hammer)
	book(top,Vector3(-.208,.003,1.546),PINE,.704,.026)

func stores(root:Node3D) -> void:
	k.box(root,Vector3(0,1.444,-.401),Vector3(3.634,2.865,.096),SLAG)
	for s:float in [-1.,1.]:
		var foot := Vector3(s*1.687,0,0)
		k.box(root,foot+Vector3.UP*1.48,Vector3(.212,2.94,.906),STEEL)
		for h in [.242,.996,1.774,2.636]:
			k.cyl(root,foot+Vector3(0,h,.462),.069,.069,.067,COPPER,6).rotation.x = PI*.5
	for level in [.202,.974,1.699,RACK_TOP]:
		shelf(root,level,IRON)
		k.box(root,Vector3(0,level-.071,.477),Vector3(3.648,.05,.032),COPPER)
	for i in range(-1,2):
		_pan(root,Vector3(.834*i,2.064,.027),.904)
		for h in [.202,.974]:
			var p := Vector3(.864*i,h,0)
			k.cyl(root,p+Vector3.UP*.222,.279,.369,.444,COPPER if i==0 else PATINA,9)
			k.cyl(root,p+Vector3.UP*.47,.38,.185,.114,STEEL,9)
			k.ball(root,p+Vector3.UP*.56,Vector3(.087,.066,.087),GOLD,7)

func rack(root:Node3D,p:Vector3) -> void:
	for i in range(-2,3):
		var here := p+Vector3.RIGHT*i*.621
		k.cyl(root,here+Vector3.UP*.212,.241,.241,.424,STEEL,8)
		for y in [.138,.341]:
			k.cyl(root,here+Vector3.UP*y,.252,.249,.051,IRON,8)
		k.cyl(root,here+Vector3.UP*.468,.263,.159,.132,COPPER,8)

func flooring(inn,root:Node3D,mat:ShaderMaterial) -> void:
	mat.set_shader_parameter("oak",QUARRY if kitchen else SLAG)
	mat.set_shader_parameter("course",.616)
	mat.set_shader_parameter("length_m",1.244)
	inn._rug(root,Vector3.BACK*4.868,Vector2(3.873,3.437),rug)
	if kitchen:
		for d:float in [-1.,1.]:
			inn._rug(root,Vector3(4.931*d,0,.293),Vector2(5.644,7.18),COPPER)

func advance(seconds:float) -> void:
	if cog:
		cog.rotation.z = -seconds*.56
	if hammer:
		hammer.rotation.z = .779*absf(sin(seconds*2.31))
