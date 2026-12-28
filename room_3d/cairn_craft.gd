extends "res://room_3d/local_craft.gd"
## The inn keeps the snow out of the north door with a double screen.
## The watch can recognise the three signal cloths by shape and colour.
const SNOW := Color("fbefee")
const ICE := Color("95cdea")
const NIGHT := Color("294563")
const HIGHLAND := Color("ad2c2e")
const FIR := Color("315a52")
const PLUM := Color("822946")
const ROCK := Color("675569")
const FLEECE := Color("ffdd9b")
const SIGNALS := [HIGHLAND,HONEY,Color("429fa8")]
const BREAK_SIZE := Vector3(.237,2.98,1.692)
const SCREEN := Vector3(2.034,0,.951)
const SNOW_POST := Vector3(2.89,0,1.212)
var shuttle:Node3D
var hand:Node3D

func _style() -> void:
	stone = ROCK
	plaster = FLEECE if kitchen else Color("8f5342")
	walls = Color("92584c") if kitchen else NIGHT
	rug = PLUM if kitchen else FIR
	braid = Color("589299") if kitchen else HIGHLAND
	apron = HIGHLAND
	fire_sign = "HOT STEW"

func survey(base:Vector3,basis:Basis) -> void:
	for side:float in [-1.,1.]:
		if kitchen:
			solid(base,basis,Vector3(SCREEN.x*side,0,SCREEN.z),BREAK_SIZE)
		else:
			solid(base,basis,Vector3(side*SNOW_POST.x,0,SNOW_POST.z),Vector3(.381,3.987,.381))

func _signal(root:Node3D,p:Vector3,index:int,scale:=1.) -> void:
	var flag := k.group(root,"Signal "+str(index+1),p)
	flag.scale = Vector3.ONE*scale
	k.rod(flag,Vector3.LEFT*.691,Vector3.RIGHT*.691,.048,BRONZE,6)
	for i in 7:
		var h := 1.581
		if index==0:
			h -= absf(i-3.)*.143
		elif index==1:
			h -= (.49 if i>=2 and i<=4 else 0.)
		else:
			h -= i*.152
		var at := Vector3((i-3)*.157,-h*.5,.055*sin(i))
		k.box(flag,at,Vector3(.166,h,.086),SIGNALS[index])
		k.box(flag,at-Vector3.UP*(h*.5-.127),Vector3(.171,.081,.1),SNOW)
	k.star(flag,Vector3(0,-.524,.117),.337,BUTTER,6)

func _pine(root:Node3D,p:Vector3,scale:float) -> void:
	var pine := k.group(root,"Fir",p)
	pine.scale = Vector3.ONE*scale
	k.cyl(pine,Vector3.UP*.479,.089,.115,.962,GRAIN,6)
	for i in 3:
		var base := Vector3.UP*(.551+i*.301)
		k.cyl(pine,base,.493-i*.085,.046,.696,FIR,7)
		k.cyl(pine,base+Vector3.UP*.159,.343-i*.063,.011,.461,SNOW,7)

func _roof(front,root:Node3D,p:Vector3,size:Vector2,rise:float) -> void:
	var ridge := k.group(root,"Red roof",p)
	front._gable(ridge,size,rise,HIGHLAND)
	var pitch := atan(2.*rise/size.x)
	var half := size.x*.5+.48
	for side:float in [-1.,1.]:
		var sheet := k.group(ridge,"Last snow",Vector3(half*.5*side,rise-half*.5*tan(pitch),0))
		sheet.rotation.z = -side*pitch
		var run := half/cos(pitch)
		for i in 9:
			var az := (i-4)*(size.y+.817)/9.
			var patch := .186+.173*(sin(i*1.82+size.y)+1.)
			k.box(sheet,Vector3(-side*run*(.5-patch*.5),.187,az),Vector3(run*patch,.144,(size.y+1.02)/9.),SNOW,.049)
			var tip := Vector3(half*.5*side,.209,az)
			k.box(sheet,tip,Vector3(.334,.18,(size.y+1.22)/9.),HIGHLAND,.064)
		for s in [-1.,1.]:
			k.box(sheet,Vector3(0,.286,s*(size.y*.5+.464)),Vector3(run+.139,.118,.187),SNOW,.037)
	k.box(ridge,Vector3.UP*(rise+.347),Vector3(.417,.19,size.y+1.483),SNOW,.057)

func roof(front,root:Node3D) -> void:
	_roof(front,root,center,Vector2(span,site.depth),4.151 if kitchen else 3.642)
	if kitchen:
		var at := Vector3(x,site.height+2.73,-3.086)
		# Hand-laid slate stack and a pair of iron smoke caps.
		for i in 8:
			k.box(root,at+Vector3(1.77,.603*i-1.74,0),Vector3(1.21,.593,1.16),ROCK if i%2 else PINE,.052)
		k.box(root,at+Vector3(1.77,2.794,0),Vector3(1.563,.232,1.516),SNOW,.066)
		for side:float in [-1.,1.]:
			k.cyl(root,at+Vector3(1.774+side*.347,3.21,0),.269,.243,.83,PINE,8)
			k.cyl(root,at+Vector3(1.774+side*.347,3.684,0),.33,.108,.213,BRONZE,8)
		front._window(root,Vector3(x,site.height+1.364,.088),1.444,1.821)
	else:
		# A row of three distinct cloths. Keir checks these from the
		# beacon. The same shapes appear above the indoor roster.
		for i in 3:
			var at := Vector3(x+(i-1)*2.09,site.height+3.619+(i%2)*1.104,-1.416)
			k.rod(root,at+Vector3.DOWN*2.411,at+Vector3.UP*2.236,.072,PINE,7)
			k.ball(root,at+Vector3.UP*2.137,Vector3.ONE*.168,GOLD,8)
			_signal(root,at+Vector3(0,1.891,.186),i,1.528)
		var cabin := k.group(root,"Lookout",Vector3(site.right-1.238,site.height-1.879,-site.depth*.684))
		k.cyl(cabin,Vector3.UP*2.026,1.206,1.206,5.017,GRAIN,8)
		k.cyl(cabin,Vector3.UP*4.673,1.19,1.19,1.05,k.lantern(GLASS,1.37,true),8)
		for i in 8:
			var post := Vector3.BACK.rotated(Vector3.UP,i*PI*.25)
			k.rod(cabin,post*1.19+Vector3.UP*4.,post*1.19+Vector3.UP*5.309,.103,PINE,7)
		k.cyl(cabin,Vector3.UP*5.994,1.73,.129,1.761,HIGHLAND,8)
		k.cyl(cabin,Vector3.UP*6.264,1.326,.074,1.384,SNOW,8)

func facade(front,root:Node3D) -> void:
	if kitchen:
		food_sign(root,4.287,PLUM)
		k.star(root,Vector3(site.right-.511,4.338,.326),.423,SNOW,6)
		for side:float in [-1.,1.]:
			var screen := k.group(root,"Windbreak",Vector3(SCREEN.x*side,0,SCREEN.z))
			for i in 8:
				var p := Vector3.UP*(.177+i*.349)
				k.box(screen,p,Vector3(BREAK_SIZE.x,.341,BREAK_SIZE.z),GRAIN if i%2 else HAZEL_PAINT,.033)
			for z in [-.738,.738]:
				poles(screen,Vector3.BACK*z,3.077,PINE,.251)
			lantern(screen,Vector3(0,2.197,1.061))
			k.box(screen,Vector3.UP*2.973,Vector3(.386,.123,2.029),SNOW,.051)
		# The fast serving hatch remains on the other side, facing the
		# workers' stand and their original street. Two ways round the inn.
		var rear := k.group(root,"Stove",Vector3(x,0,-site.depth-.146))
		rear.rotation.y = PI
		board(rear,Vector3(0,4.182,.104),"BEACON HEARTH",5.23,.877,rug)
		board(rear,Vector3(0,3.444,.135),"‹    INN AROUND THE CORNER",5.686,.604,NIGHT)
		front._window(rear,Vector3(-1.124,2.017,.041),2.705,1.819)
		var lane := k.group(root,"Trail flags",Vector3(site.right+.171,0,-site.depth*.433))
		lane.rotation.y = PI*.5
		board(lane,Vector3(0,3.97,.133),"‹    INN",2.744,.652,PLUM)
		_signal(lane,Vector3(0,3.391,.247),0,1.)
	else:
		# Heavy log ends either side of the sheltered entrance.
		for side:float in [-1.,1.]:
			var edge:float = site.right if side>0 else -site.left
			for j in 14:
				k.cyl(root,Vector3(edge,.211+j*.427,.08),.223,.21,.72 if j%2 else 1.184,HAZEL_PAINT,9).rotation.x = PI*.5
			front._window(root,Vector3((edge+side)*.5,2.176,.116),1.236 if side<0 else 2.44,1.931)
			poles(root,Vector3(side*SNOW_POST.x,0,SNOW_POST.z),3.907,PINE,.339)
			k.rod(root,Vector3(side*SNOW_POST.x,2.796,SNOW_POST.z),Vector3(side*1.836,3.66,SNOW_POST.z),.133,GRAIN,6)
			lantern(root,Vector3(side*SNOW_POST.x,2.367,SNOW_POST.z+.273),1.12)
		var shade := Vector3(0,3.748,.783)
		k.box(root,shade,Vector3(6.348,.204,2.003),HIGHLAND).rotation.x = .213
		k.box(root,shade+Vector3.UP*.149,Vector3(6.41,.113,2.131),SNOW,.04).rotation.x = .213
		guild_sign(root,5.157,NIGHT,.893)

const HAZEL_PAINT := Color("8d5337")

func court(root:Node3D) -> void:
	if not kitchen:
		# A small copper warning horn above the approach.
		var p := Vector3(site.right-.918,3.698,.637)
		k.rod(root,p+Vector3.FORWARD,p,.092,BRONZE)
		k.rod(root,p,p+Vector3.UP*.74,.047,BRONZE)
		k.cyl(root,p+Vector3.UP*.68,.496,.098,1.012,GOLD,11).rotation.x = -PI*.5
		k.cyl(root,p+Vector3(0,.68,.51),.373,.371,.04,GRAIN,11).rotation.x = PI*.5

func counter(root:Node3D,edge:float,height:float) -> void:
	# Squared pine lintel with a pegged joint and woven bands.
	var timber := GRAIN if kitchen else FIR
	var ridge := Vector3(0,height+.328,-.175)
	k.box(root,ridge,Vector3(edge*2.+.521,.281,.344),timber,.027)
	for s:float in [-1.,1.]:
		var foot := Vector3(edge*s,1.011,.051)
		var corner := Vector3(foot.x,ridge.y,foot.z)
		k.rod(root,foot,corner,.146,timber,8)
		k.rod(root,corner-Vector3.UP*.717,corner+Vector3(-.682*s,0,-.168),.103,timber,7)
		for y in [1.244,2.317]:
			k.cyl(root,foot+Vector3.UP*(y-foot.y),.164,.166,.237,HIGHLAND,8)
			k.cyl(root,foot+Vector3.UP*(y-foot.y),.175,.173,.074,SNOW,8)
		k.cyl(root,corner+Vector3.BACK*.079,.127,.127,.192,SNOW,8).rotation.x = PI*.5
		if kitchen:
			_signal(root,corner+Vector3.LEFT*s*.489,1 if s<0 else 2,.506)

func rear(parent:Node3D) -> void:
	if kitchen:
		for s:float in [-1.,1.]:
			var p := Vector3(s*3.846,2.887,.132)
			k.box(parent,p,Vector3(1.16,2.211,.086),PLUM)
			for i in 4:
				k.box(parent,p+Vector3(0,.434*(i-1.5),.049),Vector3(.258,.258,.037),SNOW if i%2 else FLEECE).rotation.z = PI*.25
	else:
		var roster_marks := Vector3(5.19,2.506,.181)
		k.box(parent,roster_marks,Vector3(5.06,1.956,.128),GRAIN)
		for i in 3:
			_signal(parent,roster_marks+Vector3((i-1)*1.443,.839,.133),i,1.015)

func return_wall(parent:Node3D,width:float,rear:bool) -> void:
	if rear:
		for i in 3:
			_signal(parent,Vector3((i-1)*width*.235,3.6,.202),i,.77)
	else:
		_signal(parent,Vector3(0,3.784,.201),1,1.231)
		board(parent,Vector3(0,1.725,.24),"PASS FLAGS",2.372,.526,PLUM)

func wall(parent:Node3D,side:float) -> void:
	if side>0.:
		# Clock hands use the shared world hour, including on guests.
		var p := Vector3(0,2.517,.311)
		for spec in [[1.367,0.,PINE],[1.248,.081,GOLD],[1.142,.159,SNOW]]:
			k.cyl(parent,p+Vector3.BACK*spec[1],spec[0],spec[0],.184,spec[2],12).rotation.x = PI*.5
		for i in 12:
			var ray := Vector3.UP.rotated(Vector3.BACK,i*PI/6.)
			k.box(parent,p+ray*.955+Vector3.BACK*.26,Vector3(.068,.211,.055),PLUM if i%3==0 else PINE).rotation.z = i*PI/6.
		hand = k.group(parent,"Hour",p+Vector3.BACK*.314)
		hand.set_meta(&"animated",true)
		k.box(hand,Vector3.UP*.393,Vector3(.103,.881,.067),PINE)
		k.star(hand,Vector3.UP*.75,.141,HIGHLAND)
		k.ball(hand,Vector3.ZERO,Vector3.ONE*.121,GOLD,8)
		k.batch_town(hand)
	else:
		for i in 5:
			var row := Vector3(0,1.147+i*.569,.318)
			for j in range(-1,2):
				k.box(parent,row+Vector3.RIGHT*j*.843,Vector3(.761,.523,.13),SIGNALS[(i+j+1)%3],.021)
				k.star(parent,row+Vector3(j*.849,0,.123),.172,FLEECE if (i+j)%2 else SNOW,6)
		board(parent,Vector3(0,3.969,.379),"HIGH PASS WOOL",3.069,.545,rug)

func chart(top:Node3D) -> void:
	k.box(top,Vector3.UP*.041,Vector3(1.69,.077,3.478),ICE)
	var last:Vector3
	for i in 8:
		var p := Vector3(sin(i*1.41)*.339,.128,1.528-i*.421)
		if i:
			k.rod(top,last,p,.077,HIGHLAND,8)
		k.cyl(top,p,.089,.063,.129,GOLD,9)
		last = p
		var dx := -.58 if i%2 else .58
		_pine(top,Vector3(dx,.076,p.z),.322)
		var foot := Vector3(-dx,.092,p.z)
		k.cyl(top,foot+Vector3.UP*.213,.259,.051,.412,ROCK,6)
		k.cyl(top,foot+Vector3.UP*.432,.176,.017,.304,SNOW,6)
	board(top,Vector3(0,-.294,1.966),"HIGH PASS",1.716,.412,rug)

func crew(top:Node3D) -> void:
	# Tess's broad loom. The shuttle passes beneath the hanging warp.
	var loom := k.group(top,"Loom",Vector3.FORWARD*.708)
	for s:float in [-1.,1.]:
		k.box(loom,Vector3(s*.647,.674,0),Vector3(.154,1.39,.243),PINE,.026)
		k.box(loom,Vector3(s*.647,.081,0),Vector3(.194,.178,.824),GRAIN)
	for y in [.432,1.318]:
		k.rod(loom,Vector3(-.917,y,0),Vector3(.917,y,0),.082,TWINE)
	for i in 12:
		k.rod(loom,Vector3((i-5.5)*.096,.417,0),Vector3((i-5.5)*.096,1.334,0),.016,FLEECE,5)
	for i in 4:
		k.box(loom,Vector3(0,.51+i*.119,.011),Vector3(1.126,.124,.085),PLUM if i%2 else SNOW)
	shuttle = k.group(loom,"Shuttle",Vector3(0,1.073,.09))
	shuttle.set_meta(&"animated",true)
	k.ball(shuttle,Vector3.ZERO,Vector3(.218,.059,.069),HONEY,8)
	k.batch_town(shuttle)
	book(top,Vector3(0,0,.841),HIGHLAND,1.049,.198)

# Folded blankets and split logs keep the hearth going in a whiteout.
func stores(root:Node3D) -> void:
	for side:float in [-1.,1.]:
		k.box(root,Vector3(side*1.721,1.474,0),Vector3(.156,2.937,.982),GRAIN,.043)
	for level in [.172,1.143,2.018,RACK_TOP]:
		shelf(root,level,GRAIN)
	for i in range(-3,4):
		for h in [.382,.749]:
			var log_at := Vector3(i*.443,h,0)
			k.cyl(root,log_at,.214,.203,.871,DARK,8).rotation.x = PI*.5
			k.cyl(root,log_at+Vector3.BACK*.449,.166,.17,.048,TWINE,8).rotation.x = PI*.5
	for i in range(-1,2):
		for h in [1.143,2.018]:
			for n in 3:
				var p := Vector3(i*1.013,h+.122+.217*n,0)
				k.box(root,p,Vector3(.943,.219,.822),SIGNALS[(i+n+1)%3],.084)
				k.box(root,p+Vector3.RIGHT*.253,Vector3(.068,.232,.847),FLEECE,.015)

func rack(root:Node3D,p:Vector3) -> void:
	for i in range(-2,3):
		var base := p+Vector3(.669*i,.191,.017)
		k.ball(root,base,Vector3(.239,.215,.239),SIGNALS[(i+2)%3],8)
		for j in [-1,0,1]:
			k.cyl(root,base+Vector3.RIGHT*.073*j,.208,.206,.026,FLEECE,8).rotation.z = PI*.5

func hearth(parent:Node3D) -> void:
	k.cyl(parent,Vector3(0,1.628,.492),.571,.767,.72,DARK,10)
	k.cyl(parent,Vector3(0,1.989,.492),.824,.824,.091,BRONZE,10)
	k.cyl(parent,Vector3(0,2.037,.492),.705,.699,.036,COPPER_SOUP,10)
	for i in 9:
		var p := Vector3(.531*sin(i*2.134),2.074,.622+.43*cos(i*2.134))
		k.box(parent,p,Vector3(.128,.078,.147),FLEECE if i%2 else GREEN,.014)
	var rack_root := k.group(parent,"Drying rack",Vector3(0,3.754,.343))
	for side in [-1,1]:
		_signal(rack_root,Vector3.RIGHT*side*.588,2 if side>0 else 0,.77)

const COPPER_SOUP := Color("a43b22")

func flooring(inn,root:Node3D,mat:ShaderMaterial) -> void:
	mat.set_shader_parameter("oak",Color("6f443c"))
	mat.set_shader_parameter("course",.238)
	inn._rug(root,Vector3.BACK*1.09,Vector2(3.22,10.536),rug)
	if kitchen:
		inn._rug(root,Vector3(4.96,0,-.375),Vector2(6.17,5.642),braid)

func roster(parent:Node3D) -> void:
	board(parent,Vector3(0,2.461,.647),"KEIR    ·    FIRST WATCH",3.23,.433,NIGHT)
	for i in 3:
		_signal(parent,Vector3((i-1)*.681,3.768,.582),i,.52)

func advance(seconds:float) -> void:
	if hand:
		hand.rotation.z = -town.get_parent().world_time.hour()*PI/6.
	if shuttle:
		shuttle.position.x = sin(seconds*1.763)*.375
