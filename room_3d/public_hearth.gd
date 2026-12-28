extends "res://room_3d/public_craft.gd"
## Build the local stove from the same footprint in the dining room
## and Guild. The counter clock owns opening and closing. There is no
## second inventory, interaction, timer or light here.
const Joinery := preload("res://room_3d/public_joinery.gd")
const BRICK := Color("98513d")
const IRON := Color("28243a")
const ASH := Color("584756")
const COPPER := Color("dc7439")
const EARTH := Color("753740")
const HOT := Color("ff5520")
const COALS := Vector3(0,.321,.512)
const SILLS := 2.045
const SIMMER := .68
const DAMPED := .43
const MOUNTAIN := "Cairnwatch"
const PIER := "Driftlight"
const FORGE := "Cinderstep"
const TILES := {
	"Tideglass":[Color("246a7f"),Color("174568"),GLASS],
	"Suncrest":[Color("ffcb79"),Color("c27046"),EARTH],
	"Mossbell":[Color("627c60"),Color("3b5755"),Color("f7be54")],
	"Cinderstep":[Color("4a455a"),IRON,COPPER],
	"Cairnwatch":[Color("70697c"),Color("a0959c"),Color("ae3940")],
	"Crownmere":[Color("efceaa"),Color("bd886c"),Color("643955")],
	"Driftlight":[Color("277374"),Color("ee8235"),BUTTER]
}

const GRATE := .981
const RIM := 1.433
const POT_DEPTH := .554
const BOWL := Vector3(0,RIM,POT_DEPTH)
const POT := {
	"Tideglass":[Color("16767d"),BUTTER,Color("68b977")],
	"Mossbell":[Color("834548"),Color("dfad61"),Color("a4402f")],
	"Cinderstep":[Color("45405a"),Color("b32d23"),Color("eda046")],
	"Cairnwatch":[Color("373249"),Color("a43b22"),Color("85ae5b")],
	"Driftlight":[Color("c76939"),BUTTER,Color("ffb32e")]
}
const VENT := Vector3(0,RIM+.031,.702)
const BAKE := ["Suncrest","Crownmere"]

var fire:MeshInstance3D
var cooking:Node3D
var cover:Node3D
var steam:Array[Node3D] = []
var heat := 1.

# These meshes are reusable. Steam, lids and the local flame height
# stay independent even if two friends are eating in different towns.
func pattern(root:Node3D,parts:Joinery) -> void:
	if parts.masonry:
		return
	var piece := k.group(root,"Stone pattern")
	k.box(piece,Vector3(0,1.89,-.34),Vector3(3.16,3.86,.916),BRICK,.06)
	k.box(piece,Vector3(0,1.09,.12),Vector3(2.65,2.11,.063),IRON)
	for i in 4:
		k.rod(piece,Vector3(-.99,.202+i*.044,.316),Vector3(.99,.252+i*.044,.632),.117,PINE,8)
	k.box(piece,Vector3(0,.105,.22),Vector3(3.36,.184,1.39),ASH,.067)
	for side:float in [-1.,1.]:
		lantern(piece,Vector3(side*1.314,2.579,.497),.86,true)
	parts.masonry = k.town_mesh(piece)
	# Fold the orange tips over a low bed of yellow coals. Keep the
	# tallest part below the cook's iron bars, even at full flicker.
	var flame := k.mat(HOT,0.,.53)
	var glow := k.mat(FLAME,0.,.83)
	for i in 9:
		var p := Vector3((i-4)*.198,.12,.062*cos(i*1.7))
		var h := .645+.208*cos(i*2.87)+.177*sin(i*1.48)
		k.ball(piece,p,Vector3(.232,.231,.183),flame,8)
		k.cyl(piece,p+Vector3.UP*h*.429,.217,0.,h,flame,7).rotation.z = .18*sin(i*2.2)
		k.cyl(piece,p+Vector3(0,h*.142,.146),.157,0.,h*.71,glow,7).rotation.z = -.27*cos(i*2.2)
	parts.coals = k.town_mesh(piece)
	piece.free()

# Each pair shares one locally built surround. The lintel still leaves
# a clear span for the pot, a raised lid and the little cloud of steam.
func surround(root:Node3D,parts:Joinery,city:String) -> void:
	if parts.surrounds.has(city):
		return
	var frame := k.group(root,"Hearth surround")
	var paint:Array = TILES[city]
	for side:float in [-1.,1.]:
		var base := Vector3.RIGHT*1.339*side
		match city:
			"Crownmere":
				k.cyl(frame,base+Vector3(0,1.,.425),.268,.214,1.83,BUTTER)
				for height in [.251,1.977]:
					k.box(frame,base+Vector3(0,height,.431),Vector3(.569,.129,.771),paint[0],.021)
				for height in [.389,1.863]:
					k.box(frame,base+Vector3(0,height,.431),Vector3(.569,.129,.771),GOLD,.021)
			FORGE:
				k.box(frame,base+Vector3(0,1.12,.432),Vector3(.637,1.912,.773),IRON,.083)
				for dx in [-.222,.222]:
					k.box(frame,base+Vector3(dx,1.12,.829),Vector3(.081,1.889,.057),COPPER,.014)
				for i in 4:
					k.box(frame,base+Vector3(0,.317+i*.525,.844),Vector3(.531,.144,.048),ASH,.018)
					k.ball(frame,base+Vector3(0,.317+i*.525,.879),Vector3.ONE*.065,COPPER,7)
			PIER:
				k.cyl(frame,base+Vector3(0,1.1,.469),.318,.281,1.975,paint[0],9)
				for i in 7:
					k.cyl(frame,base+Vector3(0,.312+i*.28,.469),.322,.332,.125,paint[1+i%2],9)
			_:
				var courses := 4 if city==MOUNTAIN else 6
				var lift := (SILLS-.173)/courses
				for i in courses:
					var width := .642 if i%2 else .682
					k.box(frame,base+Vector3(0,.173+lift*(i+.5),.411),
						Vector3(width,lift-.009,.788),paint[i%2],.049)
		if city in ["Mossbell","Suncrest","Tideglass"]:
			var centre := base+Vector3(0,1.161,.836)
			k.box(frame,centre,Vector3(.353,.353,.065),paint[2],.023).rotation.z = PI*.25
			if city=="Mossbell":
				k.rod(frame,centre+Vector3.DOWN*.689,centre+Vector3.UP*.689,.041,paint[2])
				for i in 4:
					k.ball(frame,centre+Vector3(.115*side*(1. if i%2 else -1.),(i-1.5)*.386,.024),Vector3(.096,.193,.051),paint[0],7).rotation.z = side*(.733 if i%2 else -.733)
			else:
				k.star(frame,centre+Vector3.BACK*.046,.171,paint[0])
		if city in [MOUNTAIN,"Mossbell","Suncrest","Tideglass","Crownmere"]:
			# Stone shoulders, a rounder opening on the forest road.
			var trim:Color = paint[0] if city!=MOUNTAIN else ASH
			var stone := Vector3(side*.944,1.857,.494)
			k.box(frame,stone,Vector3(.235,.677,.736),trim,.027).rotation.z = side*.868
	k.box(frame,Vector3(0,2.158,.128),Vector3(3.406,.226,1.544),PINE,.043)
	k.box(frame,Vector3(0,2.154,.9),Vector3(3.363,.101,.033),paint[2],.017)
	parts.surrounds[city] = k.town_mesh(frame)
	frame.free()

func build(piece:Node3D,parts:Joinery,city:String,kitchen:bool,artist) -> void:
	k._piece(piece,Vector3.ZERO,parts.masonry,null)
	k._piece(piece,Vector3.ZERO,parts.surrounds[city],null)
	fire = k._piece(piece,COALS,parts.coals,null)
	fire.set_meta(&"animated",true)
	if not kitchen:
		_fender(piece,city)
		if artist and artist.has_method("roster"):
			artist.roster(piece)
		else:
			shield(piece,Vector3(0,3.17,.368),.628)
		return
	cooking = k.group(piece,"Day's cooking")
	cover = k.group(piece,"Banked for the night")
	if city in BAKE:
		_fender(piece,city)
		artist.hearth(piece,cooking)
		_shutter(city)
	else:
		_kettle(piece,city)
		if city==MOUNTAIN:
			artist.hearth(piece)
		else:
			board(piece,Vector3(0,3.095,.2),artist.fire_sign if artist else "TODAY’S CATCH",2.44,.535)
	for group:Node3D in [cooking,cover]:
		k.batch_town(group)
		group.set_meta(&"animated",true)
	# The menu applies today's heat and lid before the room opens.

func _fender(piece:Node3D,city:String) -> void:
	var trim:Color = TILES[city][2]
	for x in [-.914,.914]:
		k.cyl(piece,Vector3(x,.427,.823),.063,.047,.514,IRON,7)
		k.ball(piece,Vector3(x,.713,.823),Vector3.ONE*.077,trim,7)
	for y in [.234,.441]:
		k.rod(piece,Vector3(-.928,y,.823),Vector3(.928,y,.823),.039,IRON,7)

# Wood-fired ovens keep their warm brickwork after the shutters close.
func _shutter(city:String) -> void:
	var bakery := city=="Suncrest"
	var p := Vector3(0,2.655 if bakery else 2.692,.771)
	var radius := .555 if bakery else .781
	k.cyl(cover,p,radius,radius,.066,IRON,16).rotation.x = PI*.5
	k.box(cover,p-Vector3.UP*.197,Vector3(2*radius,.406,.077),IRON)
	for y in [-.19,.21]:
		k.box(cover,p+Vector3(0,y,.047),Vector3(radius*1.923,.079,.076),COPPER,.021)
	k.box(cover,p+Vector3.BACK*.107,Vector3(.382,.071,.077),GOLD,.018)

func _kettle(piece:Node3D,city:String) -> void:
	var colors:Array = POT[city]
	var rim := BRONZE if city==PIER else GOLD
	var enamel:Color = colors[0]
	# The two rails support the dish. Only the contents and the lid
	# change at closing. Both fit inside the fixed stone footprint.
	for z in [.322,.731]:
		k.rod(piece,Vector3(-1.08,GRATE-.044,z),Vector3(1.08,GRATE-.044,z),.055,IRON,8)
	for side:float in [-1.,1.]:
		var at := BOWL+Vector3(side*.746,-.138,0)
		k.rod(piece,at,at+Vector3.RIGHT*side*.169,.061,rim,8)
		k.box(piece,at+Vector3.RIGHT*side*.138,Vector3(.141,.14,.255),IRON,.042)
	var tall := RIM-GRATE
	var foot := .642 if city==PIER else .49
	k.cyl(piece,BOWL-Vector3.UP*tall*.5,foot,.726,tall,enamel).scale.z = .49
	for dy in ([-.337,-.201,-.088] if city==PIER else [-.142]):
		var r := lerpf(.726,foot,-dy/tall)+.017
		k.cyl(piece,BOWL+Vector3.UP*dy,r,r,.04,rim).scale.z = .494
	k.cyl(piece,BOWL,.77,.77,.074,rim).scale.z = .49
	k.cyl(cooking,BOWL+Vector3.UP*.039,.711,.695,.029,colors[1]).scale.z = .486
	for i in 10:
		var food := BOWL+Vector3(.558*sin(2.134*i),.066,.232*cos(i*2.731))
		if city=="Mossbell":
			k.ball(cooking,food,Vector3(.087,.066,.078),colors[2],7)
		else:
			k.box(cooking,food,Vector3(.121,.073,.121),colors[2] if i%2 else BUTTER,.018).rotation.y = i*.7
	k.cyl(cover,BOWL+Vector3.UP*.087,.771,.38,.156,enamel).scale.z = .492
	k.ball(cover,BOWL+Vector3.UP*.19,Vector3(.148,.107,.114),rim,8)
	for i in 4:
		var puff := k.group(cooking,"Steam",VENT)
		puff.set_meta(&"animated",true)
		k.ball(puff,Vector3.ZERO,Vector3(.083,.097,.074),BUTTER,7)
		steam.append(puff)

func set_supper(packed:bool) -> void:
	cooking.visible = not packed
	cover.visible = packed
	heat = DAMPED if packed else (SIMMER if not steam.is_empty() else 1.)
	advance(0.)

func advance(seconds:float) -> void:
	fire.scale.y = heat*(1.+.084*sin(seconds*7.5)+.053*sin(seconds*11.1))
	if steam.is_empty() or not cooking.visible:
		return
	for i in steam.size():
		var phase := fmod(seconds*.69+float(i)/steam.size(),1.)
		var puff := steam[i]
		puff.position.y = lerpf(VENT.y,SILLS-.05,phase)
		puff.position.x = (i-1.5)*.173+.071*sin(seconds*2.+i)
		puff.scale = Vector3.ONE*maxf(.01,sin(phase*PI))
