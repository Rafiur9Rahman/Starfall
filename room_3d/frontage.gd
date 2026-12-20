extends RefCounted
## A two-storey house in metres. Origin at the centre of the ground floor,
## front facing +Z. The trim fits the 8 m spacing of the terraced houses.
## The owner batches the building and adds the sign lettering and collision.
const WIDTH := 7.8
const DEPTH := 6.0
const LOT_WIDTH := 8.0
const TRIM_LIMIT := LOT_WIDTH-0.02
const MAX_TRIM_DEPTH := 0.26
const ROOF_BARGE_WIDTH := 0.145
const LEDGE := 3.52
const EAVES := 5.91
const BAY := 2.45
const DOOR_HEIGHT := 2.66
const Entry := preload("res://room_3d/architecture.gd")
const ORACLE_LINTEL := 2.54
const SIGN := Vector3(0, 3.08, 3.5)
const VALANCE_STRIPES := 7
const ROOF_OVERHANG := 0.27
const TILE_ROWS := 9
const MAIN_POST := 0.18
const OAK := Color("713c3b")
const GUILD_TEAL := Color("167476")
const FRAME := {"guild":Color("683732"),"oracle": Color("4a322a"), "bakery": Color("98482c"), "scribe": Color("244351"), "inn": Color("562330")}
const INK := Color("291934")
const COPPER := Color("bf6845")
const BUTTER := Color("ffdc93")
const SLATE := Color("776075")
const LEAVES := Color("32816b")
const BLOOM := Color("ff6881")
const WARM_GLASS := Color("ff9a41")
const PALE_GLASS := Color("ffce70")
const SHADED_GLASS := Color("54476e")
const WINDOW_GLOW := 0.8
const LANTERN_GLOW := 2.0

# The second fabric colour also picks out the wooden shutters.
# Each row is [plaster, tiled roof, dark fabric, light fabric, roof rise].
const STYLES := {
	"hospital": [Color("fff1c9"),Color("397073"),Color("127766"),Color("e2f8c6"),1.65],
	"florist":[Color("ffdfab"),Color("366f63"),Color("cc486f"),Color("ffebbe"),2.17],
	"smith":[Color("af8a76"),Color("39405a"),Color("ab422d"),Color("ffb148"),2.42],
	"tailor":[Color("ffcdba"),Color("694283"),Color("7d468d"),Color("ffbb81"),2.19],
	"guild": [Color("ffe0a8"),Color("343161"),GUILD_TEAL,Color("ffcb6c"),3.12],
	"oracle": [Color("ebc995"),Color("577244"),Color("354a30"),Color("859842"),2.52],
	"bakery": [Color("ffd090"),Color("ac3b41"),Color("d34b45"),Color("ffe89d"),1.88],
	"scribe": [Color("a3c4b6"),Color("205575"),Color("156263"),Color("66c7a2"),2.77],
	"inn": [Color("e6a088"),Color("673052"),Color("8e2546"),Color("ea973b"),2.37],
}
const HOMES := [
	[Color("da9978"),Color("843c48"),Color("783446"),Color("b56352"),2.30],
	[Color("b0b5ce"),Color("3c486e"),Color("354673"),Color("60889b"),1.89],
	[Color("dfad83"),Color("255668"),Color("236568"),Color("66a788"),2.64],
	[Color("b8829d"),Color("51315f"),Color("59275c"),Color("945284"),2.12],
]

var k
var timber: Color
var plaster: Color
var tiles: Color
var fabric: Color
var stripe: Color
var rise: float
var amber: StandardMaterial3D
var honey: StandardMaterial3D
var gold: StandardMaterial3D
var public_arch: Entry
var door_hinge: Node3D
var door_spill: OmniLight3D

func build(kit, parent: Node3D, kind: String, variant: int) -> void:
	k = kit
	var style: Array = STYLES.get(kind, HOMES[posmod(variant, HOMES.size())])
	plaster = style[0]
	tiles = style[1]
	fabric = style[2]
	timber = FRAME.get(kind, fabric.darkened(0.42))
	stripe = style[3]
	rise = style[4]
	amber = k.lantern(WARM_GLASS,WINDOW_GLOW,true)
	honey = k.lantern(PALE_GLASS,WINDOW_GLOW,true)
	gold = k.mat(k.GOLD, 0.18, 0.34)
	public_arch = null
	var opening := ORACLE_LINTEL if kind!="home" else 0.0
	Entry.wall_course(k,parent,Vector3.UP*EAVES*.5,Vector3(WIDTH,EAVES,DEPTH),plaster,opening)
	if opening>0:
		# Fill the far end of the building behind the recessed entrance.
		var back := Vector3(0,opening*.5,-Entry.PASSAGE_DEPTH*.5)
		k.box(parent,back,Vector3(Entry.DOOR_HALF_WIDTH*2,opening,DEPTH-Entry.PASSAGE_DEPTH),plaster)
	for level in [[0.18, 0.36, 0.06, SLATE], [0.41, 0.12, 0.09, timber],
			[LEDGE, 0.26, 0.24, timber], [LEDGE+0.08, 0.042, MAX_TRIM_DEPTH, COPPER],
			[EAVES-0.08, 0.2, MAX_TRIM_DEPTH, timber]]:
		var trim_width := lerpf(WIDTH,TRIM_LIMIT,level[2]/MAX_TRIM_DEPTH)
		Entry.wall_course(k,parent,Vector3.UP*level[0],Vector3(trim_width,level[1],DEPTH+level[2]),level[3],opening)
	for side in 4:
		var direction := side * PI * 0.5
		var distance := (DEPTH if side % 2 == 0 else WIDTH) * 0.5
		var wall: Node3D = k.group(parent, "Wall", Vector3.BACK.rotated(Vector3.UP, direction) * distance)
		wall.rotation.y = direction
		_wall(wall, side, kind, variant)
	_roof(parent, kind, variant)

func _wall(wall: Node3D, side: int, kind: String, variant: int) -> void:
	var width := WIDTH if side % 2 == 0 else DEPTH
	var shop := side == 0 and kind != "home"
	var upper := (EAVES + LEDGE) * 0.5
	var offset := BAY if side % 2 == 0 else DEPTH * 0.25
	for sign_x in [-1, 1]:
		var edge: float = (width - MAIN_POST) * 0.5 * sign_x
		k.box(wall, Vector3(edge, EAVES*0.5, 0.02), Vector3(MAIN_POST,EAVES,0.15), timber)
		for y in [0.50, LEDGE-0.22, EAVES-0.25]:
			k.box(wall, Vector3(edge,y,0.04), Vector3(0.236,0.14,0.16), OAK)
		var x: float = sign_x * offset
		var upper_lit: bool = shop or posmod(variant + side + sign_x, 3) != 0
		_window(wall, Vector3(x, upper, 0), 1.02, 1.48, upper_lit, true)
		var post: float = sign_x * (offset - 1.16)
		k.box(wall, Vector3(post, upper, 0.02), Vector3(0.13,EAVES-LEDGE,0.14), timber)
		k.box(wall, Vector3(post, LEDGE*0.5, 0.01), Vector3(0.16, LEDGE, 0.12), timber)
		# Braces tie the projecting upstairs sill to the lower posts.
		for base in [edge, post]:
			var inward := 1.0 if base < x else -1.0
			_brace(wall, Vector3(base,LEDGE-0.78,0.032), Vector3(base+inward*0.59,LEDGE-0.08,0.032),0.12)
		if shop:
			_window(wall, Vector3(x,1.55,0), 1.93, 1.78, true, false)
			if kind == "guild":
				_guild_banner(wall,x)
			else:
				_canopy(wall, x, kind)
				_display(wall, x, kind)
		else:
			_window(wall, Vector3(x,1.66,0), 1.25, 1.71, not upper_lit or side == 0, true)
		if side == 0:
			_lantern(wall, sign_x * 1.13)
			_sill(wall, x, kind, variant)
	if side == 0:
		_door(wall, kind, variant)
		if shop:
			_shop_sign(wall)
			_crest(wall, kind, upper)
			return
	if side % 2 == 0:
		for y in [upper,1.65]:
			if y == upper or side != 0:
				_window(wall, Vector3(0,y,0), 1.03, 1.48, y == upper, true)
	else:
		# Visible end gables cast a clean silhouette from the side alleys.
		var apex := Vector3(0,EAVES+rise,0.05)
		k.box(wall, Vector3(0,EAVES+rise*0.5,0.05), Vector3(0.16,rise,0.105), timber)
		for s in [-1,1]:
			_brace(wall,Vector3(s*DEPTH*0.5,EAVES,0.05),apex,0.17)
			k.box(wall,Vector3(s*1.45,EAVES+rise*0.25,0.05),Vector3(0.12,rise*0.5,0.115),timber)
		_disk(wall,Vector3(0,EAVES+rise*0.42,0.17),0.46,timber)
		_disk(wall,Vector3(0,EAVES+rise*0.42,0.225),0.34,amber)
		k.star(wall,Vector3(0,EAVES+rise*0.42,0.29),0.4,OAK)

func _brace(wall: Node3D, a: Vector3, b: Vector3, thickness: float) -> void:
	var beam: Node3D = k.box(wall,(a+b)*0.5,Vector3(a.distance_to(b),thickness,0.11),timber)
	beam.rotation.z = atan2(b.y-a.y,b.x-a.x)

func _disk(wall: Node3D, pos: Vector3, radius: float, paint) -> void:
	k.cyl(wall,pos,radius,radius,0.07,paint,16).rotation.x = PI*0.5

func _window(wall: Node3D, centre: Vector3, width: float, height: float, lit: bool, shutters: bool) -> void:
	k.box(wall,centre+Vector3.BACK*0.044,Vector3(width+0.17,height+0.18,0.14),timber)
	k.box(wall,centre+Vector3.BACK*0.12,Vector3(width,height,0.036),amber if lit else SHADED_GLASS)
	if lit:
		k.box(wall,centre+Vector3(0,-height*0.22,0.135),Vector3(width,height*0.56,0.025),honey)
	k.box(wall,centre+Vector3(0,0.06*height,0.15),Vector3(width+0.04,0.075,0.059),OAK)
	for i in ([-1,0,1] if not shutters else [0]):
		k.box(wall,centre+Vector3(width*i*0.25,0,0.17),Vector3(0.06,height+0.07,0.061),timber)
	k.box(wall,centre+Vector3(0,-height*0.5-0.055,0.12),Vector3(width+0.34,0.12,0.33),OAK)
	if shutters:
		for s in [-1,1]:
			var shutter := centre+Vector3((width*0.5+0.28)*s,0,0.11)
			k.box(wall,shutter,Vector3(0.34,height+0.09,0.08),fabric)
			for y in [-height*0.38,height*0.38]:
				k.box(wall,shutter+Vector3(0,y,0.06),Vector3(0.37,0.092,0.07),stripe)

func set_door_open(amount: float) -> void:
	door_hinge.rotation.y = amount*Entry.OPEN_ANGLE
	door_spill.light_energy = amount*Entry.DOOR_LIGHT

func _door(wall: Node3D, kind: String, variant: int) -> void:
	var leaf := wall
	var jamb := .953
	if kind=="oracle":
		jamb = Entry.DOOR_HALF_WIDTH+.085
		door_spill = Entry.passage(k,wall,ORACLE_LINTEL,true)
		door_hinge = k.group(wall,"Door hinge",Entry.HINGE)
		door_hinge.set_meta(&"animated",true)
		leaf = k.group(door_hinge,"Indigo leaf",-Entry.HINGE)
		k.box(wall,Vector3(0,2.61,.12),Vector3(2.2,.14,.24),timber,.025)
		k.box(leaf,Vector3(0,1.28,Entry.LEAF_Z),Vector3(1.83,2.49,Entry.LEAF_THICKNESS),fabric,.018)
	elif kind!="home":
		public_arch = Entry.new()
		public_arch.door_spill = Entry.passage(k,wall,ORACLE_LINTEL,true)
		public_arch.door_hinge = k.group(wall,"Shop hinge",Entry.HINGE)
		public_arch.door_hinge.set_meta(&"animated",true)
		leaf = k.group(public_arch.door_hinge,"Shop leaf",-Entry.HINGE)
		k.box(leaf,Vector3(0,1.27,.064),Vector3(1.82,2.54,.15),timber,.022)
		k.box(leaf,Vector3(0,1.27,.15),Vector3(1.72,2.49,.066),fabric)
	else:
		k.box(wall,Vector3(0,DOOR_HEIGHT*0.5,0.062),Vector3(2.02,DOOR_HEIGHT,0.18),timber,0.035)
		k.box(wall,Vector3(0,1.27,0.15),Vector3(1.72,2.54,0.066),fabric)
	for s in [-1,1]:
		var inset := Vector3(0.43*s,0.51,.226 if kind=="oracle" else .185)
		k.box(leaf,inset,Vector3(0.72,0.77,0.072),timber,0.031)
		k.box(leaf,inset+Vector3.BACK*0.043,Vector3(0.56,0.59,0.034),fabric)
		k.box(wall,Vector3(jamb*s,1.32,0.18),Vector3(0.13,2.63,0.14),OAK)
		for y in [0.15,2.5]:
			k.box(wall,Vector3(jamb*s,y,0.19),Vector3(0.17,0.085,0.156),k.BRASS)
	var eye := Vector3(0,1.75,0.204)
	match kind:
		"oracle":
			eye.z = .226
			k.box(leaf,eye,Vector3(0.94,0.94,0.032),gold,0.014).rotation.z=PI*0.25
			k.box(leaf,eye+Vector3.BACK*0.018,Vector3(0.826,0.826,0.025),INK).rotation.z=PI*0.25
			k.star(leaf,eye+Vector3.BACK*0.04,0.428,honey,8)
		"guild":
			for side in [-1,1]:
				k.box(leaf,eye+Vector3(side*.42,0,0),Vector3(.68,1.26,.07),timber)
				k.box(leaf,eye+Vector3(side*.42,0,.045),Vector3(.55,1.09,.04),fabric)
			# A posted note with a red wax seal, readable from the pavement.
			var note := eye+Vector3(0,-.08,.12)
			k.box(leaf,note,Vector3(.77,.92,.035),Color("fff1c2"),.015)
			k.ball(leaf,note+Vector3(0,.4,.03),Vector3.ONE*.042,gold)
			for i in 4:
				k.box(leaf,note+Vector3(0,.22-.10*i,.023),Vector3(.51 if i<3 else .33,.026,.012),OAK)
			_disk(leaf,note+Vector3(0,-.29,.05),.107,Color("bc3446"))
		"hospital":
			_disk(leaf,eye,.62,gold)
			_disk(leaf,eye+Vector3.BACK*.044,.56,fabric)
			_linden(leaf,eye+Vector3.BACK*.1,.78)
		"bakery":
			# Round oven window with a sheaf of wheat painted in gold.
			_disk(leaf,eye,0.61,BUTTER)
			_disk(leaf,eye+Vector3.BACK*0.044,0.532,timber)
			for s in [-1,1]:
				k.rod(leaf,eye+Vector3(-0.09*s,-0.36,0.089),eye+Vector3(0.225*s,0.31,0.089),0.019,gold)
				for i in 3:
					var grain := eye+Vector3(s*(0.107+i*0.073),0.042+i*0.148,0.096)
					k.ball(leaf,grain+Vector3.RIGHT*s*0.074,Vector3(0.053,0.109,0.027),gold,6).rotation.z=-s*1.07
					k.ball(leaf,grain+Vector3(-s*0.047,0.066,0),Vector3(0.058,0.108,0.027),BUTTER,6)
		"scribe":
			for i in [-1,0,1]:
				var pane := eye+Vector3(0.399*i,0.124,0)
				k.box(leaf,pane,Vector3(0.387,0.99,0.053),timber)
				k.box(leaf,pane+Vector3.BACK*0.031,Vector3(0.302,0.89,0.03),honey)
				for s in [-1,1]:
					k.box(leaf,pane+Vector3(0,0.267*s,0.055),Vector3(0.372,0.045,0.025),timber)
			k.box(leaf,Vector3(0,1.132,0.202),Vector3(0.658,0.182,0.077),gold,0.027)
			k.box(leaf,Vector3(0,1.132,0.249),Vector3(0.53,0.062,0.021),INK)
		"inn":
			k.box(leaf,Vector3(0,1.27,0.195),Vector3(0.069,2.54,0.054),timber)
			for s in [-1,1]:
				var pane := eye+Vector3(0.421*s,0.025,0)
				k.box(leaf,pane,Vector3(0.619,1.096,0.068),timber,0.022)
				k.box(leaf,pane+Vector3.BACK*0.042,Vector3(0.495,0.985,0.038),amber)
				for t in [-1,1]:
					k.box(leaf,pane+Vector3.BACK*(0.079+0.006*t),Vector3(0.047,1.173,0.029),timber).rotation.z=t*0.454
		_:
			for s in [-1,1]:
				var panel := eye+Vector3(0.394*s,0.023,0)
				k.box(leaf,panel,Vector3(0.642,1.179,0.063),timber)
				k.box(leaf,panel+Vector3.BACK*0.023,Vector3(0.523,1.018,0.044),amber if variant%2 else fabric)
				k.box(leaf,panel+Vector3.BACK*0.059,Vector3(0.597,0.077,0.04),timber)
			var lintel := Vector3(0,2.827,0.249)
			k.box(wall,lintel,Vector3(2.48,0.116,0.71),tiles).rotation.x=0.23
			k.box(wall,lintel+Vector3(0,-0.101,0.348),Vector3(2.499,0.124,0.104),timber)
	k.box(leaf,Vector3(-0.645,1.13,0.203),Vector3(0.16,0.31,0.078),k.BRASS,0.023)
	k.ball(leaf,Vector3(-0.645,1.13,0.278),Vector3.ONE*0.093,gold,8)
	if kind=="oracle":
		k.batch(door_hinge)
	elif public_arch:
		k.batch(public_arch.door_hinge)

func _shop_sign(wall: Node3D) -> void:
	var sign_centre := SIGN-Vector3.BACK*(DEPTH*0.5)
	for side in [-1,1]:
		k.box(wall,sign_centre+Vector3(side*0.88,0.335,-0.26),Vector3(0.069,0.067,0.47),k.BRASS)
	k.box(wall,sign_centre+Vector3.FORWARD*0.097,Vector3(2.66,0.68,0.136),timber,0.055)
	k.box(wall,sign_centre+Vector3.FORWARD*0.044,Vector3(2.57,0.594,0.064),gold,0.027)
	k.box(wall,sign_centre+Vector3.FORWARD*0.014,Vector3(2.50,0.53,0.028),INK,0.013)
	for side in [-1,1]:
		k.star(wall,sign_centre+Vector3(side*1.155,0,0.018),0.084,gold)

func _lantern(wall: Node3D, x: float) -> void:
	var hook := Vector3(x,2.23,0.4)
	k.box(wall, hook+Vector3(0,0.39,-0.15),Vector3(0.065,0.075,0.45),timber)
	k.cyl(wall,hook,0.127,0.155,0.37,k.lantern(PALE_GLASS,LANTERN_GLOW),6)
	k.cyl(wall,hook+Vector3.UP*0.269,0.214,0.034,0.19,k.BRASS,6)
	k.cyl(wall,hook+Vector3.DOWN*0.237,0.051,0.176,0.107,OAK,6)
	for y in [-0.176,0.176]:
		k.cyl(wall,hook+Vector3.UP*y,0.173,0.173,0.037,gold,6)

func _sill(wall: Node3D, x: float, kind: String, variant: int) -> void:
	if kind in ["bakery","guild","florist","hospital"] or (kind == "home" and variant%3 == 1):
		_flowers(wall,x,0.46 if kind=="bakery" else 0.62)
	elif kind == "home":
		# Some houses have juliet balconies, others just small potted herbs.
		if variant%3 == 2:
			var sill := Vector3(x,4.235,0.387)
			for i in range(-4,5):
				k.box(wall,sill+Vector3.RIGHT*(i*0.162),Vector3(0.037,0.591,0.044),timber)
			for y in [-0.31,0.31]:
				k.box(wall,sill+Vector3(0,y,-0.176),Vector3(1.61,0.077,0.449),timber)
		for i in [-1,1]:
			var p := Vector3(x+i*0.41,0.924,0.205)
			k.cyl(wall,p,0.099,0.136,0.225,COPPER,7)
			k.ball(wall,p+Vector3.UP*0.183,Vector3(0.16,0.183,0.161),LEAVES,7)
	else:
		k.box(wall,Vector3(x,0.335,0.076),Vector3(2.113,0.47,0.137),timber)
		for i in [-1,0,1]:
			var panel := Vector3(x+0.668*i,0.328,0.146)
			k.box(wall,panel,Vector3(0.607,0.374,0.05),fabric,0.024)
			if kind == "oracle":
				k.star(wall,panel+Vector3.BACK*0.033,0.149,gold)
			elif kind == "scribe":
				k.box(wall,panel+Vector3.BACK*0.034,Vector3(0.211,0.096,0.037),gold)
				k.ball(wall,panel+Vector3.BACK*0.072,Vector3.ONE*0.038,timber,6)

func _flowers(wall: Node3D, x: float, y: float) -> void:
	var pot := Vector3(x,y,0.17)
	k.box(wall,pot,Vector3(1.8,0.26,0.34),OAK,0.026)
	k.box(wall,pot+Vector3.UP*0.102,Vector3(1.86,0.065,0.37),COPPER)
	for i in range(-2,3):
		var point := pot+Vector3(i*0.35,0.18,0.09)
		k.ball(wall,point,Vector3(0.226,0.124,0.141),LEAVES,6)
		k.ball(wall,point+Vector3(0.024,0.08,0.097),Vector3.ONE*0.086,BLOOM if i%2 else BUTTER,6)

func _canopy(wall: Node3D, x: float, kind: String) -> void:
	const WIDTH_M := 2.42
	const DROP := 0.55
	const PROJECTION := 1.05
	const EDGE_Y := 2.54
	var width := WIDTH_M/VALANCE_STRIPES
	var length := Vector2(DROP,PROJECTION).length()
	var lip := Vector3(x,EDGE_Y,PROJECTION+0.05)
	for i in VALANCE_STRIPES:
		var color := stripe if i%2 else fabric
		var front := lip+Vector3.RIGHT*width*(i+0.5-VALANCE_STRIPES*0.5)
		var middle := front+Vector3(0,DROP*0.5,-PROJECTION*0.5)
		k.box(wall,middle,Vector3(width,0.06,length),color).rotation.x = atan2(DROP,PROJECTION)
		k.box(wall,front+Vector3.DOWN*0.064,Vector3(width,0.16,0.054),color)
		if kind in ["oracle","bakery"]:
			k.cyl(wall,front+Vector3.DOWN*0.135,width*0.499,width*0.499,0.061,color,10).rotation.x=PI*0.5
		else:
			k.box(wall,front+Vector3.DOWN*0.154,Vector3(width*0.7,width*0.7,0.061),color).rotation.z=PI*0.25
		if kind=="oracle" and i%2==0:
			k.star(wall,front+Vector3(0,-0.154,0.041),0.091,gold)
	k.box(wall,lip+Vector3.BACK*0.029,Vector3(WIDTH_M+0.08,0.048,0.045),gold)
	for s in [-1,1]:
		var tip: Vector3 = lip+Vector3.RIGHT*s*WIDTH_M*0.5
		k.rod(wall,tip,tip+Vector3(0,-0.55,-1.06),0.041,OAK,6)
		k.ball(wall,tip,Vector3.ONE*0.073,gold,6)

func _display(wall: Node3D, x: float, kind: String) -> void:
	const CRUST := Color("e77c2b")
	const BINDINGS := [Color("ac3443"), Color("2f3a78"), Color("854230"), Color("155f65")]
	var base := Vector3(x,1.12,0.236)
	k.box(wall,base,Vector3(2.05,0.079,0.244),OAK)
	for i in range(-2,3):
		var p := base+Vector3.RIGHT*i*0.36
		var h := 0.09 * posmod(i,3)
		match kind:
			"hospital":
				k.cyl(wall,p+Vector3.UP*(.19+h*.5),.108,.117,.3+h,stripe if i%2 else fabric)
				k.cyl(wall,p+Vector3.UP*(.35+h),.091,.091,.1,gold)
				k.cyl(wall,p+Vector3.UP*.21,.114,.119,.08,BUTTER)
			"florist":
				k.cyl(wall,p+Vector3.UP*.16,.083,.13,.29,COPPER)
				k.cyl(wall,p+Vector3.UP*.36,.019,.019,.31,LEAVES)
				k.star(wall,p+Vector3.UP*(.5+h*.6),.22,BLOOM if i%2 else BUTTER,7)
				k.ball(wall,p+Vector3(0,.5+h*.6,.043),Vector3.ONE*.057,gold,6)
			"smith":
				k.cyl(wall,p+Vector3.UP*.17,.026,.026,.22,OAK)
				k.box(wall,p+Vector3.UP*.26,Vector3(.34,.048,.09),gold)
				k.box(wall,p+Vector3.UP*(.55+h*.5),Vector3(.114,.56+h,.08),Color("bbd8e9"),.016)
			"tailor":
				var bolt: Color = BINDINGS[posmod(i,BINDINGS.size())]
				k.cyl(wall,p+Vector3.UP*(.35+h*.5),.157,.157,.61+h,bolt)
				k.cyl(wall,p+Vector3.UP*.29,.163,.163,.061,gold)
			"oracle":
				var stand := 0.16 if i%2 else 0.09
				k.cyl(wall,p+Vector3.UP*(0.04+stand*0.5),0.088,0.115,stand,k.BRASS,6)
				var centre := p+Vector3.UP*(0.125+stand)
				k.ball(wall,centre,Vector3.ONE*0.137,k.mat(stripe,0.1,0.48),8)
				if i%2:
					k.cyl(wall,centre+Vector3.UP*0.154,0.071,0.064,0.16,fabric,6)
					k.cyl(wall,centre+Vector3.UP*0.24,0.079,0.085,0.059,gold,6)
				k.star(wall,centre+Vector3.BACK*0.138,0.068,honey)
			"bakery":
				var long_loaf: bool = (x<0 and i<=0) or (x>0 and i>0)
				if long_loaf:
					k.ball(wall,p+Vector3.UP*0.314,Vector3(0.119,0.297,0.112),CRUST,8).rotation.z=-0.36
					for slice in range(-1,2):
						var cut := p+Vector3(slice*0.044,0.311+slice*0.124,0.099)
						k.ball(wall,cut,Vector3(0.094,0.028,0.021),BUTTER,6).rotation.z=0.178
				else:
					k.ball(wall,p+Vector3.UP*0.156,Vector3(0.172,0.12,0.121),CRUST,8)
					for s in [-1,1]:
						var cut := p+Vector3(s*0.052,0.209,0.088)
						k.ball(wall,cut,Vector3(0.027,0.068,0.027),BUTTER,6).rotation.z=-0.42
			"scribe":
				for n in 2:
					var colour: Color = BINDINGS[posmod(i+n, BINDINGS.size())]
					var spine := p+Vector3(0.163*n-0.081,0.26+h*0.5,0)
					k.box(wall,spine,Vector3(0.141,0.45+h,0.19),colour)
					for s in [-1,1]:
						k.box(wall,spine+Vector3(0,s*(0.15+h*0.5),0.096),Vector3(0.144,0.028,0.018),gold)
			"inn":
				var glass := LEAVES if i%2 else fabric
				k.cyl(wall,p+Vector3.UP*0.21,0.115,0.107,0.336,glass,8)
				k.cyl(wall,p+Vector3.UP*0.213,0.119,0.119,0.128,BUTTER,8)
				k.cyl(wall,p+Vector3.UP*0.433,0.054,0.054,0.172,glass,8)
				k.cyl(wall,p+Vector3.UP*0.517,0.067,0.067,0.053,gold,8)

func _guild_banner(wall: Node3D, x: float) -> void:
	var cloth: Node3D = k.group(wall,"Guild colours",Vector3(x,3.05,.45))
	k.rod(cloth,Vector3(-.84,1.44,0),Vector3(.84,1.44,0),.046,gold)
	k.box(cloth,Vector3.UP*.31,Vector3(1.22,2.26,.055),fabric)
	for s in [-1,1]:
		k.ball(cloth,Vector3(.85*s,1.44,0),Vector3.ONE*.093,gold)
		k.rod(cloth,Vector3(.56*s,1.44,0),Vector3(.56*s,1.44,-.44),.047,OAK)
		k.box(cloth,Vector3(.56*s,.31,.035),Vector3(.048,2.26,.018),gold)
		k.box(cloth,Vector3(.305*s,-.82,0),Vector3(.43,.43,.055),fabric).rotation.z=PI*.25
	k.star(cloth,Vector3(0,.32,.057),.45,gold).scale.y=1.5

func _linden(parent: Node3D, p: Vector3, size: float) -> void:
	k.rod(parent,p+Vector3.DOWN*.54*size,p+Vector3.UP*.36*size,.034*size,gold)
	for side in [-1,1]:
		k.ball(parent,p+Vector3(side*.249,-.103,0)*size,Vector3(.154,.344,.059)*size,stripe,10).rotation.z = -.86*side
	k.ball(parent,p+Vector3.UP*.345*size,Vector3(.176,.26,.06)*size,gold,12)

func _crest(wall: Node3D, kind: String, upper: float) -> void:
	var disc := Vector3(0,upper,0.21)
	_disk(wall,disc,0.99,timber)
	_disk(wall,disc+Vector3.BACK*0.061,0.902,gold)
	_disk(wall,disc+Vector3.BACK*0.096,0.838,fabric)
	var motif := disc+Vector3.BACK*0.178
	match kind:
		"hospital":
			_linden(wall,motif,1.1)
		"florist":
			for i in 8:
				var a := i*TAU/8
				k.ball(wall,motif+Vector3(sin(a),cos(a),0)*.42,Vector3(.14,.28,.09),BUTTER,8).rotation.z = -a
			_disk(wall,motif+Vector3.BACK*.1,.24,gold)
		"smith":
			k.rod(wall,motif+Vector3(-.39,-.49,0),motif+Vector3(.25,.32,0),.09,gold)
			k.box(wall,motif+Vector3(.21,.29,.06),Vector3(1.02,.42,.21),BUTTER,.05).rotation.z = -.67
			k.star(wall,motif+Vector3(-.47,.22,0),.32,gold)
		"tailor":
			# A tunic, cuffs and a V collar are recognisable from the square.
			k.box(wall,motif+Vector3.DOWN*.027,Vector3(.77,1.11,.114),gold,.056)
			k.box(wall,motif+Vector3(0,-.434,.069),Vector3(.76,.084,.039),fabric)
			for side in [-1,1]:
				k.box(wall,motif+Vector3(side*.472,.233,0),Vector3(.337,.54,.102),gold,.044).rotation.z = side*.55
				k.rod(wall,motif+Vector3(side*.231,.524,.082),motif+Vector3(0,.286,.082),.046,fabric)
			_disk(wall,motif+Vector3(0,.49,.086),.151,fabric)
			k.star(wall,motif+Vector3(0,-.034,.085),.214,fabric)
		"guild":
			k.star(wall,motif,.75,gold).rotation.z=PI*.25
			k.star(wall,motif+Vector3.BACK*.07,1.04,k.mat(Color("ffda7b"),.12,.44))
			_disk(wall,motif+Vector3.BACK*.16,.14,gold)
		"oracle":
			_disk(wall,motif,0.625,gold)
			_disk(wall,motif+Vector3(0.167,0.149,0.047),0.568,fabric)
			k.star(wall,motif+Vector3(0.164,0.132,0.111),0.389,honey,8)
		"bakery":
			k.ball(wall,motif,Vector3(0.698,0.387,0.203),gold).rotation.z=0.31
			for i in [-1,0,1]:
				var cut := motif+Vector3(i*0.27,i*0.087,0.183-absf(i)*0.016)
				k.ball(wall,cut,Vector3(0.045,0.196,0.035),OAK,8).rotation.z=0.703
		"scribe":
			for s in [-1,1]:
				var page := motif+Vector3(s*0.303,-0.079,0.03)
				k.box(wall,page,Vector3(0.615,0.781,0.104),BUTTER,0.05).rotation.z=s*0.18
				for i in 3:
					k.box(wall,page+Vector3(0,0.09-i*0.14,0.061),Vector3(0.34,0.031,0.028),timber).rotation.z=s*0.18
			k.ball(wall,motif+Vector3(0.362,0.339,0.128),Vector3(0.135,0.43,0.039),gold).rotation.z=-0.643
			k.rod(wall,motif+Vector3(0,-0.119,0.174),motif+Vector3(0.59,0.654,0.174),0.024,OAK)
		"inn":
			_disk(wall,motif+Vector3.RIGHT*0.391,0.294,gold)
			_disk(wall,motif+Vector3(0.391,0,0.038),0.171,fabric)
			k.box(wall,motif+Vector3(-0.083,-0.063,0.093),Vector3(0.798,0.89,0.112),gold,0.055)
			for i in [-1,0,1]:
				k.ball(wall,motif+Vector3(i*0.3-0.083,0.37,0.159),Vector3(0.238,0.178,0.096),BUTTER,8)

func _roof(parent: Node3D, kind: String, variant: int) -> void:
	_gable(parent, Vector3.UP*(EAVES+rise*0.5), Vector3(DEPTH,rise,WIDTH), PI*0.5)
	var ridge_y := EAVES+rise
	var run := DEPTH*0.5+ROOF_OVERHANG
	var span := TRIM_LIMIT-ROOF_BARGE_WIDTH
	var pitch := atan2(rise, DEPTH*0.5)
	var length := run/cos(pitch)
	# Boards overlap like courses of shingles. All offsets follow the
	# pitched frame, so changing the attic height preserves the tile spacing.
	for s in [-1,1]:
		var roof: Node3D = k.group(parent,"Roof",Vector3.UP*ridge_y)
		roof.rotation.y = PI if s<0 else 0.0
		roof.rotation.x = pitch
		k.box(roof,Vector3(0,0,length*0.5),Vector3(span,0.18,length),INK)
		var course := length/TILE_ROWS
		for row in TILE_ROWS:
			var tile := Vector3(0,0.125,course*(row+0.5))
			k.box(roof,tile,Vector3(span-0.08,0.089,course+0.025),tiles).rotation.x=-0.122
		for i in range(-3,4):
			k.box(roof,Vector3(span*i/8,0.186,length*0.5),Vector3(0.049,0.053,length),tiles)
		for end in [-1,1]:
			k.box(roof,Vector3(end*span*0.5,0.071,length*0.5),Vector3(ROOF_BARGE_WIDTH,0.298,length+0.14),timber)
		k.box(roof,Vector3(0,0.017,length),Vector3(TRIM_LIMIT,0.27,0.177),OAK)
		k.box(roof,Vector3(0,0.099,length+0.09),Vector3(TRIM_LIMIT,0.065,0.038),COPPER)
	k.rod(parent,Vector3(-TRIM_LIMIT*0.5,ridge_y+0.127,0),Vector3(TRIM_LIMIT*0.5,ridge_y+0.127,0),0.219,tiles)
	var flip := -1.0 if variant%2 else 1.0
	_chimney(parent,Vector3(2.77*flip,ridge_y+0.48,-0.67))
	match kind:
		"guild":
			# A street-facing gable in the same footprint as its neighbours.
			var half := 2.18
			var peak := ridge_y+.34
			var base := EAVES-.22
			var depth := DEPTH*.5+.52
			_gable(parent,Vector3(0,(peak+base)*.5,depth*.5),Vector3(half*2,peak-base,depth),0)
			for s in [-1,1]:
				var roof: Node3D = k.group(parent,"Guild gable",Vector3(0,peak,0))
				var slope := Vector2(half*s,base-peak)
				roof.rotation.z = slope.angle()
				k.box(roof,Vector3(slope.length()*.5,0,depth*.5),Vector3(slope.length()+.3,.18,depth),tiles)
				k.box(roof,Vector3(slope.length()*.5,0,depth),Vector3(slope.length()+.36,.25,.18),timber)
			k.box(parent,Vector3(0,base,depth),Vector3(half*2,.21,.18),timber)
			k.box(parent,Vector3(0,(peak+base)*.5,depth),Vector3(.18,peak-base,.14),timber)
			k.star(parent,Vector3(0,base+.99,depth+.13),.64,gold)
		"oracle": _turret(parent,Vector3(-2.23*flip,ridge_y+0.15,0.51))
		"bakery":
			_chimney(parent,Vector3(1.99*flip,ridge_y+0.13,-0.67))
			_dormer(parent,-1.65*flip)
		"scribe": _turret(parent,Vector3(0,ridge_y+0.11,0),0.71)
		"inn":
			_chimney(parent,Vector3(-2.54*flip,ridge_y+0.23,0.43))
			for x in [-2.18,0.0,2.18]:
				_dormer(parent,x)
		"home":
			if variant%3==0:
				_turret(parent,Vector3(-2.32*flip,ridge_y+0.04,0),0.66)
			elif variant%3==1:
				for x in [-1.58,1.58]:
					_dormer(parent,x)

func _gable(parent: Node3D, at: Vector3, dimensions: Vector3, yaw: float) -> void:
	var attic := PrismMesh.new()
	attic.size = dimensions
	var gable := MeshInstance3D.new()
	gable.mesh = attic
	gable.material_override = k.mat(plaster)
	gable.rotation.y = yaw
	gable.position = at
	parent.add_child(gable)

func _dormer(parent: Node3D, x: float) -> void:
	# Seat the dormer sill on the local pitch. The back of its gable
	# disappears into the main roof before reaching the ridge.
	const FRONT := 2.58
	const RIDGE := 1.35
	const CAP_PITCH := 0.56
	var height := EAVES + rise*(1.0-FRONT/(DEPTH*0.5))
	var box: Node3D = k.group(parent,"Dormer",Vector3(x,height,FRONT))
	k.box(box,Vector3(0,0.46,-FRONT*0.5),Vector3(1.36,0.92,FRONT),timber)
	_window(box,Vector3(0,0.568,0),0.867,0.553,true,false)
	_gable(box,Vector3(0,1.132,-FRONT*0.5),Vector3(1.36,0.43,FRONT),0)
	for s in [-1,1]:
		var centre := Vector3(0.4*s,RIDGE-0.214,-FRONT*0.5+0.078)
		k.box(box,centre,Vector3(0.98,0.128,FRONT+0.23),fabric).rotation.z=-s*CAP_PITCH
		k.box(box,centre+Vector3.BACK*(FRONT*0.5+0.11),Vector3(0.99,0.146,0.096),OAK).rotation.z=-s*CAP_PITCH
	k.star(box,Vector3(0,1.069,0.103),0.142,gold)

func _chimney(parent: Node3D, top: Vector3) -> void:
	k.box(parent,top+Vector3.DOWN*0.96,Vector3(0.63,1.92,0.73),OAK)
	for i in 3:
		k.box(parent,top+Vector3(0.121 if i%2 else -0.13,-i*0.241-0.23,0.367),Vector3(0.274,0.155,0.026),COPPER)
	k.box(parent,top,Vector3(0.745,0.202,0.84),timber,0.038)
	k.cyl(parent,top+Vector3.UP*0.266,0.27,0.198,0.42,COPPER,8)
	k.cyl(parent,top+Vector3.UP*0.484,0.24,0.24,0.088,OAK,8)
	k.cyl(parent,top+Vector3.UP*0.522,0.174,0.174,0.027,INK,8)

func _turret(parent: Node3D, base: Vector3, size := 1.0) -> void:
	var tower: Node3D = k.group(parent,"Observatory",base)
	tower.scale = Vector3.ONE*size
	k.cyl(tower,Vector3.DOWN*0.6,0.83,0.83,2.37,timber,8)
	k.cyl(tower,Vector3.UP*0.209,0.842,0.842,0.47,amber,8)
	for i in 8:
		var angle := TAU*i/8
		k.cyl(tower,Vector3(0.83*sin(angle),0.207,0.83*cos(angle)),0.105,0.085,0.58,OAK,6)
	k.cyl(tower,Vector3.UP*0.642,1.18,0.665,0.385,tiles,8)
	k.cyl(tower,Vector3.UP*1.377,0.674,0.044,1.113,tiles,8)
	for band in [Vector2(0.46,1.185),Vector2(0.809,0.741),Vector2(1.478,0.32)]:
		k.cyl(tower,Vector3.UP*band.x,band.y,band.y,0.056,gold,8)
	k.ball(tower,Vector3.UP*1.96,Vector3.ONE*0.118,gold,8)
	k.star(tower,Vector3.UP*2.28,0.287,honey)
