extends RefCounted
## The Azure Drake. The saddle at (0, .48, 0) stays with the rider while the
## throat, tail and ray-finned wings deform the same continuous painted skin.
const Carver := preload("res://room_3d/expeditions/bay/reefjaw/sculpt.gd")
const UP := Vector3.UP
const SIDE := Vector3.RIGHT
const FRONT := Vector3.BACK
const SIDES := [-1., 1.]
const THROAT := Vector3(0,.425,.84)
const HEAD := Vector3(0,.924,1.176)
const CHEST := Vector3(0,.347,.629)
const HINGE := Vector3(0,-.069,.189)
const LIP := Vector3(0,-.04,.692)
const INK := Color("141535")
const INDIGO := Color("20265c")
const COBALT := Color("2042a2")
const ROYAL := Color("1862ce")
const AZURE := Color("188fe5")
const SURF := Color("1ac8f0")
const AQUA := Color("57f1ff")
const ICE := Color("bcfffb")
const FOAM := Color("eefcf4")
const LILAC := Color("93b4ff")
const BRASS := Color("bc6434")
const GOLD := Color("ffa736")
const HONEY := Color("ffd767")
const PEARL := Color("fff2bf")
const MOUTH := Color("48173c")
const CORAL := Color("fc7680")

class Hide extends "res://room_3d/expeditions/bay/mounts/skin.gd":
	const NECK := 4
	var nape: int
	var weights: Dictionary[Vector3,float] = {}

	func attach(parent: Node3D, throat: Vector3) -> void:
		setup(parent)
		rig.name = "Azure Drake"
		nape = _bone("Throat",0,throat,throat)
		# Wing roots are high on the shoulders, with the first ray bent
		# forward. The tail keeps the standard waterline hinge.
		for side in [LEFT,RIGHT]:
			var o := Vector3(0,.21,.57)
			for j in SPAN.size():
				var id: int = joints[side][j]
				var bind := skin.get_bind_pose(id)
				bind.origin -= o
				skin.set_bind_pose(id,bind)
				if j == 0:
					rig.set_bone_rest(id,bind.affine_inverse())
		rig.reset_bone_poses()

	func _point(p: Vector3) -> void:
		if follow != NECK:
			super._point(p)
			return
		var weight: float = weights.get(p,smoothstep(.31,.772,p.y))
		builder.set_bones(PackedInt32Array([0,nape,0,0]))
		builder.set_weights(PackedFloat32Array([1.-weight,weight,0.,0.]))
		builder.add_vertex(p)

	# A folded blade with a raised keel, defined by its two edges.
	func vane(edges: Array, axis: Vector3, thickness: float, palette: Array) -> void:
		var prev := PackedVector3Array()
		for i in edges.size():
			var a: Vector3 = edges[i][0]
			var b: Vector3 = edges[i][1]
			var spine := a.lerp(b,.41)
			var offset := axis*minf(thickness,a.distance_to(b)*.33)
			var row := PackedVector3Array([a,spine+offset,b,spine-offset])
			if i > 0:
				var mid := (prev[1]+prev[3]+row[1]+row[3])*.25
				for j in 4:
					var v := (j+1)%4
					var color: Color = palette[mini(i-1,palette.size()-1)]
					if j in [0,3]:
						color = color.lightened(.22)
					panel(prev[j],prev[v],row[v],row[j],(prev[v]+row[j])*.5-mid,color)
			prev = row

var hide := Hide.new()
var cut
var kit
var skull: Node3D
var jaw: Node3D
var eyelids: Array[Node3D] = []
var ears: Array[Node3D] = []
var paws: Array[Node3D] = []
var feet: Array[Node3D] = []
var glow: StandardMaterial3D
var duck := 0.
var lean := 0.
var guard := Vector2.ZERO
var air_guard := Vector2.ZERO
var flight := 0.
var wing_phase := 0.
var climb_rate := 0.

func build(parent: Node3D, k) -> void:
	kit = k
	cut = Carver.new(k)
	hide.attach(parent,THROAT)
	glow = k.mat(AQUA,.04,.36).duplicate()
	skull = k.group(parent,"Pearl crown",HEAD)
	jaw = k.group(skull,"Chin",HINGE)
	_body()
	_face()
	for j in SIDES.size():
		var s: float = SIDES[j]
		_wing(j+1,s)
		_eye(s)
		_ear(s)
		_leg(s,true,parent)
		_leg(s,false,parent)
	var mantle := hide.finish("Mantle and sail",Color("378bdc"),.042)
	mantle.custom_aabb = AABB(Vector3(-4.25,-3.55,-4.),Vector3(8.5,7.35,7.))
	cut = null
	kit = null
	animate(0.,0.,0.,0.,0.,0.,0.)

func muzzle() -> Vector3:
	# Halfway between the lips, a little in front of the two ivory fangs.
	return skull.to_global(LIP.lerp(jaw.transform*(LIP-HINGE),.50)+FRONT*.032)

func _body() -> void:
	# [Z, height, half-width, depth, tangent angle]. The section turns up
	# through the chest so the ivory belly continues all the way to the jaw.
	var rows := [
		[-2.08,.114,.012,.018,-.02],[-1.91,.122,.086,.092,-.02],
		[-1.73,.113,.089,.089,-.048],[-1.53,.076,.11,.114,-.14],
		[-1.32,.045,.144,.148,-.09],[-1.11,.038,.18,.177,-.016],
		[-.905,.038,.24,.235,.01],[-.69,.04,.317,.302,.041],
		[-.46,.05,.388,.37,.072],[-.24,.048,.396,.423,.068],
		[0.,.0495,.395,.4305,.0],[.24,.054,.41,.439,.03],
		[.425,.091,.431,.442,.114],[.63,.191,.426,.415,.354],
		[.792,.325,.381,.37,.672],[.897,.508,.299,.30,1.02],
		[.984,.698,.245,.244,1.16],[1.073,.862,.241,.228,1.018],
		[1.201,.947,.203,.18,.52]]
	var bands := [COBALT,ROYAL,ROYAL,AZURE,AZURE,SURF,ICE,FOAM,FOAM,FOAM]
	var prev := PackedVector3Array()
	var prev_center := Vector3.ZERO
	var neck := [0.,0.,0.,.153,.49,.813,1.,1.]
	for i in rows.size():
		var row: Array = rows[i]
		var p := Vector3(0,row[1],row[0])
		var up := Vector3(0,cos(row[4]),-sin(row[4]))
		var ring := PackedVector3Array()
		for j in 20:
			var a := j*PI/10.
			ring.append(p+SIDE*(row[2]*sin(a))+up*(row[3]*cos(a)))
		hide.follow = Hide.TAIL if i < 11 else Hide.NECK
		if i >= 10:
			for v in ring:
				hide.weights[v] = neck[maxi(i-11,0)]
		for j in 20:
			var q := (j+1)%20
			var band := mini(j,19-j)
			if i == 0 or i == rows.size()-1:
				hide.tri(p,ring[j],ring[q],-FRONT if i == 0 else FRONT,bands[band])
			if i == 0:
				continue
			var out := (prev[j]+ring[q]-p-prev_center)*.5
			var color: Color = bands[band]
			if i < 9 and band < 2 and i%2:
				color = COBALT if band == 1 else INDIGO
			if i > 12 and band >= 7 and i%2 == 1:
				color = Color("c4e8f9")
			hide.panel(prev[j],prev[q],ring[q],ring[j],out,color)
			# A little constellation wraps each side of the tail.
			if band == 3 and i in [2,4,6,8,14,15]:
				var mid := (prev[j]+prev[q]+ring[j]+ring[q])*.25 + out.normalized()*.008
				var long := (prev[j]+prev[q]-ring[j]-ring[q])*.16
				var high := (prev[j]+ring[j]-prev[q]-ring[q])*.20
				hide.panel(mid-long,mid-high,mid+long,mid+high,out,ICE if i != 8 else HONEY)
		prev = ring
		prev_center = p
	hide.weights.clear()
	_tail()
	hide.follow = Hide.NECK
	for s in SIDES:
		# Two tiers of gill covers below the ear fins.
		for i in 2:
			var base := Vector3(s*(.204+.034*i),.747-.135*i,1.068-.036*i)
			var tip := base + Vector3(.141*s,-.155,-.435+.055*i)
			hide.vane([[base+UP*.07,base-UP*.128],
				[base+Vector3(s*.109,.017,-.141),base+Vector3(s*.106,-.192,-.187)],
				[base+Vector3(s*.123,-.049,-.314),base+Vector3(s*.131,-.168,-.341)],
				[tip,tip]],SIDE,.041,[COBALT,ROYAL,SURF] if i else [ROYAL,SURF,AQUA])
	# The short crest stops before the pommel.
	hide.vane([[Vector3(0,.86,.933),Vector3(0,.53,.748)],
		[Vector3(0,.939,.76),Vector3(0,.543,.615)],
		[Vector3(0,.901,.573),Vector3(0,.681,.532)],
		[Vector3(0,.855,.498),Vector3(0,.855,.498)]],SIDE,.069,[COBALT,AZURE,AQUA])

func _tail() -> void:
	hide.follow = Hide.TAIL
	# Back-combed scales taper into a ribbon before the two caudal lobes.
	for r in [[-.67,.302,.244,.42],[-.984,.22,.209,.363],[-1.241,.16,.166,.323],
			[-1.468,.151,.124,.256],[-1.646,.168,.097,.184]]:
		var o := Vector3(0,r[1]-.025,r[0])
		var v: Vector3 = UP*(r[2]+.025)
		var d: Vector3 = FRONT*r[3]
		var tip := o+v-d*.74
		hide.vane([[o+d*.29,o-d*.4],[o+v*.51+d*.054,o+v*.227-d*.62],
			[o+v*.863-d*.38,o+v*.56-d*.586],[tip,tip]],SIDE,.056,[COBALT,SURF,AQUA])
	for s in SIDES:
		var tip := Vector3(s*.483,.258,-2.372)
		hide.vane([[Vector3(s*.004,.154,-1.738),Vector3(s*.017,.106,-2.037)],
			[Vector3(s*.165,.177,-1.902),Vector3(s*.181,.094,-2.212)],
			[Vector3(s*.341,.225,-2.033),Vector3(s*.309,.134,-2.21)],
			[tip,tip]],UP,.049,[ROYAL,AZURE,AQUA])
		hide.strand([[s*.018,.166,-1.782,.061],[s*.174,.192,-1.893,.054],
			[s*.334,.233,-2.046,.048],[s*.433,.25,-2.198,.027],
			[s*.483,.258,-2.372,.002]],SURF,UP,.96)
		hide.strand([[s*.024,.178,-1.845,.028],[s*.193,.212,-2.036,.02],
			[s*.32,.219,-2.139,.001]],ICE,UP,.95,6)
		var ribbon := Vector3(s*.147,.158,-2.413)
		hide.vane([[Vector3(s*.085,.121,-1.935),Vector3(0,.097,-1.983)],
			[Vector3(s*.214,.122,-2.14),Vector3(s*.071,.093,-2.158)],
			[ribbon,ribbon]],UP,.033,[COBALT,AQUA])


func _wing(chain: int, s: float) -> void:
	hide.follow = chain
	# Each pair is a knuckle and the trailing point of its membrane.
	# The notch between adjacent points cups air on the downstroke.
	var rays := [
		[Vector3(s*.378,.178,.535),Vector3(s*.436,.17,.296)],
		[Vector3(s*.691,.287,.667),Vector3(s*1.014,.207,-.51)],
		[Vector3(s*.955,.374,.786),Vector3(s*1.354,.211,-.738)],
		[Vector3(s*1.103,.406,.74),Vector3(s*1.826,.278,-.543)],
		[Vector3(s*1.449,.397,.591),Vector3(s*2.148,.302,-.312)],
		[Vector3(s*1.833,.37,.351),Vector3(s*2.414,.39,-.087)]]
	var previous := []
	for i in rays.size():
		var a: Vector3 = rays[i][0]
		var b: Vector3 = rays[i][1]
		var rib := _web(a,b,.055)
		if i > 0:
			var center: Vector3 = a.lerp(rays[i-1][0],.5)
			var notch: Vector3 = b.lerp(rays[i-1][1],.5).lerp(center,.183)
			var valley := _web(center,notch,0.)
			var colors := [COBALT,ROYAL,AZURE,SURF,AQUA]
			var pearl := i in [2,3,4]
			for n in 5:
				if pearl and n in [1,2]:
					continue
				hide.panel(previous[n],valley[n],valley[n+1],previous[n+1],UP,colors[n])
				hide.panel(valley[n],rib[n],rib[n+1],valley[n+1],UP,colors[n].lightened(.12))
			if pearl:
				_wing_star(previous,valley,rib,i==3)
			var r: Vector3 = rib[2]
			var f: Vector3 = rib[4]
			hide.strand([[a.x,a.y,a.z,.048],[r.x,r.y,r.z,.027],[f.x,f.y,f.z,.017],
				[b.x,b.y,b.z,.002]],ROYAL,UP,.96,6)
		previous = rib
	# A cobalt leading edge, tipped with a bright hooked thumb.
	hide.strand([[s*.252,.172,.485,.13],[s*.484,.219,.595,.131],
		[s*.69,.284,.676,.102],[s*.964,.37,.777,.089],[s*1.13,.391,.753,.085],
		[s*1.451,.396,.597,.073],[s*1.836,.369,.36,.056],
		[s*2.132,.379,.157,.035],[s*2.414,.39,-.087,.002]],COBALT,UP,1.23,8)
	hide.strand([[s*.393,.277,.629,.06],[s*.717,.357,.723,.053],
		[s*.969,.43,.817,.05],[s*1.165,.449,.781,.041],
		[s*1.534,.45,.571,.024],[s*1.844,.413,.364,.005]],SURF,UP,1.,6)
	hide.strand([[s*.948,.389,.79,.069],[s*1.059,.49,.852,.053],
		[s*1.223,.558,.826,.001]],HONEY,UP,1.01,7)
	hide.strand([[s*1.451,.388,.647,.035],[s*1.837,.382,.424,.032],
		[s*2.134,.39,.199,.027],[s*2.414,.39,-.087,.002]],AQUA,UP,.88,6)

# Cut the stars into the membrane. Both surfaces catch the light and the
# points follow the same five bones as the ribs, even on a tight upstroke.
func _wing_star(left: Array, seam: Array, right: Array, crown: bool) -> void:
	var center: Vector3 = seam[2]
	var edge := [seam[1],right[1],right[2],right[3],seam[3],left[3],left[2],left[1]]
	var shape := [.78,.154,.615,.182,.94,.182,.615,.154]
	var star := PackedVector3Array()
	for i in 8:
		star.append(center.lerp(edge[i],shape[i]*(1. if crown else .72)))
	var flash := [PEARL,HONEY,PEARL,FOAM] if crown else [ICE,AQUA,ICE,FOAM]
	for i in 8:
		var j := (i+1)%8
		var tint := ROYAL if i in [0,1,6,7] else AZURE
		hide.panel(edge[i],edge[j],star[j],star[i],UP,tint.lightened(.12) if i<4 else tint)
		hide.tri(star[i],star[j],center+UP*.008,UP,flash[i%4])

func _web(root: Vector3, tip: Vector3, rise: float) -> Array:
	var strip := []
	for t in [0.,.195,.443,.698,.871,1.]:
		strip.append(root.lerp(tip,t)+UP*(rise*sin(t*PI)))
	return strip


func _face() -> void:
	cut.begin(skull)
	# A broad brow, a waist at the bridge, then an upturned soft nose.
	cut.hull([[-.319,.109,.146,-.119],[-.233,.246,.244,-.19],
		[-.092,.316,.305,-.2],[.065,.343,.313,-.173],[.175,.319,.29,-.109],
		[.298,.242,.209,-.055],[.391,.188,.142,-.06],
		[.529,.206,.118,-.059],[.603,.203,.131,-.057],
		[.663,.169,.116,-.045],[.691,.114,.085,-.028],[.702,.058,.057,-.022]],
		[ROYAL,AZURE,AZURE,AZURE,SURF,SURF,ICE,ICE],.72)
	cut.hull([[.116,.273,-.044,-.168],[.202,.293,-.012,-.108],[.298,.248,-.026,-.087],
		[.496,.19,-.044,-.082],[.644,.18,-.036,-.069],[.687,.122,-.025,-.055]],
		[MOUTH,MOUTH,INK,INK,MOUTH],.63)
	# Blue crown and a swept, two-tone wave crest.
	cut.hull([[-.291,.089,.189,.05],[-.136,.163,.322,.204],[.049,.187,.356,.231],
		[.177,.143,.324,.218],[.306,.079,.252,.16],[.417,.008,.143,.135]],
		[AZURE,ROYAL,COBALT,COBALT],.83)
	cut.sweep([[Vector3(0,.248,.103),.142,.069],[Vector3(0,.36,-.031),.163,.078],
		[Vector3(0,.407,-.197),.129,.063],[Vector3(0,.43,-.336),.074,.047],
		[Vector3(0,.495,-.437),.002,.002]],SIDE,[COBALT,SURF,AQUA,ICE])
	cut.sweep([[Vector3(0,.123,-.157),.134,.085],[Vector3(0,.256,-.284),.12,.07],
		[Vector3(0,.271,-.428),.069,.041],[Vector3(0,.334,-.54),.003,.002]],SIDE,[ROYAL,AZURE,AQUA])
	for s in SIDES:
		_horn(s)
		# Raised brows frame the amber eyes, thinning to an ice-blue tip.
		cut.sweep([[Vector3(s*.109,.173,.364),.013,.014],
			[Vector3(s*.182,.211,.304),.045,.047],[Vector3(s*.256,.245,.204),.06,.056],
			[Vector3(s*.313,.225,.081),.048,.051],[Vector3(s*.377,.251,-.034),.002,.002]],
			UP,[COBALT,COBALT,ROYAL,AZURE])
		cut.sweep([[Vector3(s*.131,.222,.332),.005,.009],
			[Vector3(s*.226,.278,.235),.029,.027],[Vector3(s*.302,.277,.111),.023,.026],
			[Vector3(s*.38,.25,-.039),.001,.001]],UP,[ICE,AQUA,SURF])
		# The mouth corners curl toward the short cheek fins.
		cut.sweep([[Vector3(s*.182,-.047,.548),.008,.01],
			[Vector3(s*.217,-.052,.39),.013,.012],[Vector3(s*.282,-.025,.244),.02,.013],
			[Vector3(s*.333,.019,.118),.018,.016],[Vector3(s*.342,.045,.084),.002,.002]],
			SIDE,[INK,INK,INDIGO,COBALT])
		cut.sweep([[Vector3(s*.295,-.022,.14),.082,.05],
			[Vector3(s*.359,.008,.021),.101,.065],[Vector3(s*.447,.047,-.123),.07,.047],
			[Vector3(s*.52,.118,-.255),.002,.002]],SIDE,[ROYAL,AZURE,AQUA])
		cut.sweep([[Vector3(s*.254,-.086,.129),.072,.043],
			[Vector3(s*.351,-.093,-.031),.082,.047],[Vector3(s*.408,-.059,-.168),.046,.034],
			[Vector3(s*.451,-.008,-.317),.003,.003]],SIDE,[COBALT,SURF,ICE])
		# Nostrils set into the upper side of the snout.
		cut.sweep([[Vector3(s*.079,.086,.677),.004,.003],
			[Vector3(s*.116,.106,.653),.023,.016],[Vector3(s*.151,.109,.621),.009,.006]],
			UP,[INK,INDIGO])
		var tooth := Vector3(s*.18,-.038,.566)
		cut.spike(tooth,tooth+Vector3(s*.006,-.041,.005),tooth+Vector3(-s*.004,-.087,-.022),
			.032,FOAM,PEARL,SIDE)
	cut.finish()
	# A high-contrast compass star on the forehead.
	var star: Node3D = kit.star(skull,Vector3(0,.266,.296),.094,kit.mat(GOLD,.17,.16))
	star.rotation.x = -.751
	var gem: Node3D = kit.star(skull,Vector3(0,.277,.307),.061,glow)
	gem.rotation.x = star.rotation.x
	cut.begin(jaw)
	cut.hull([[-.167,.248,-.004,-.147],[-.066,.29,.024,-.158],
		[.038,.276,.02,-.15],[.153,.219,-.006,-.133],
		[.32,.185,-.008,-.119],[.425,.176,.012,-.09],[.479,.145,.023,-.068],
		[.501,.104,.011,-.042]], [MOUTH,MOUTH,ICE,FOAM,FOAM,ICE],.72)
	cut.sweep([[Vector3(-.167,-.04,.435),.007,.004],[Vector3(-.104,-.016,.491),.028,.014],
		[Vector3(0,-.014,.505),.028,.016],[Vector3(.104,-.016,.491),.028,.014],
		[Vector3(.167,-.04,.435),.007,.004]],FRONT,[FOAM])
	cut.hull([[.031,.133,.004,-.051],[.138,.16,.013,-.056],[.31,.14,.003,-.039],
		[.391,.094,.001,-.031]],[CORAL,CORAL,MOUTH,MOUTH])
	cut.finish()

func _horn(s: float) -> void:
	var root := Vector3(s*.188,.209,.044)
	var fork := Vector3(s*.267,.418,-.174)
	cut.sweep([[root,.1,.086],[Vector3(s*.233,.308,-.048),.089,.075],
		[Vector3(s*.252,.345,-.091),.082,.074],[fork,.064,.053],
		[Vector3(s*.281,.49,-.329),.047,.041],
		[Vector3(s*.324,.592,-.469),.002,.002]],SIDE,[BRASS,HONEY,GOLD,HONEY,PEARL],8)
	cut.sweep([[fork-UP*.04,.045,.035],[Vector3(s*.339,.455,-.199),.04,.034],
		[Vector3(s*.404,.508,-.264),.002,.002]],FRONT,[GOLD,PEARL],7)
	cut.sweep([[root,.123,.09],[Vector3(s*.219,.282,-.025),.107,.104],
		[Vector3(s*.229,.299,-.047),.093,.093]],SIDE,[COBALT,AQUA],8)

func _eye(s: float) -> void:
	var eye: Node3D = kit.group(skull,"Amber eye",Vector3(s*.25,.111,.258))
	eye.rotation.y = s*.801
	eyelids.append(eye)
	# One curved iris surface keeps the gold rim and pupil together when
	# the eye blinks. The pupil looks a little forward along the muzzle.
	cut.begin(eye)
	var rows := [[.14,.14,0.,0.,-.057],[.123,.131,0.,0.,.013],
		[.113,.116,0.,-.002,.023],[.097,.109,-.007,.001,.033],
		[.059,.084,-.019,.009,.052],[0.,0.,-.019,.009,.061]]
	var prev := PackedVector3Array()
	for i in rows.size():
		var r: Array = rows[i]
		var ring := PackedVector3Array()
		for n in 20:
			var a := n*PI/10.
			ring.append(Vector3(s*r[2]+r[0]*cos(a),r[3]+r[1]*sin(a),r[4]))
		if i > 0:
			for n in 20:
				var tones := [INK,INK,INK,PEARL,HONEY if n > 10 else GOLD,INK]
				cut._face(prev[n-1],prev[n],ring[n],FRONT,tones[i])
				cut._face(prev[n-1],ring[n],ring[n-1],FRONT,tones[i])
		prev = ring
	cut.finish()
	kit.ball(eye,Vector3(-.019*s-.019,.045,.056),Vector3(.025,.024,.009),kit.mat(FOAM,0.,.79),10)
	kit.ball(eye,Vector3(-.019*s+.026,-.036,.055),Vector3(.011,.011,.006),ICE,8)

func _ear(s: float) -> void:
	var ear: Node3D = kit.group(skull,"Ear fin",Vector3(s*.263,.13,-.048))
	ears.append(ear)
	cut.begin(ear)
	cut.sweep([[Vector3(-s*.039,0,.013),.087,.047],[Vector3(s*.083,.044,-.044),.108,.069],
		[Vector3(s*.185,.12,-.139),.094,.052],[Vector3(s*.279,.192,-.265),.036,.033],
		[Vector3(s*.33,.259,-.329),.002,.002]],FRONT,[COBALT,ROYAL,SURF,AQUA])
	cut.sweep([[Vector3(s*.029,.017,.033),.011,.009],[Vector3(s*.121,.083,-.013),.061,.028],
		[Vector3(s*.184,.12,-.072),.045,.024],[Vector3(s*.262,.186,-.193),.002,.002]],
		FRONT,[LILAC,ICE,AQUA])
	cut.finish()


func _leg(s: float, front: bool, parent: Node3D) -> void:
	var hip := Vector3(s*.312,.113,.643) if front else Vector3(s*.303,.055,-.553)
	var upper: Node3D = kit.group(parent,"Foreleg" if front else "Haunch",hip)
	paws.append(upper)
	var elbow := Vector3(s*.185,-.262,-.126 if front else .072)
	var lower: Node3D = kit.group(upper,"Webbed paw",elbow)
	feet.append(lower)
	cut.begin(upper)
	cut.sweep([[Vector3(-s*.122,.058,0),.14,.131],[Vector3(s*.028,.03,.033),.182,.148],
		[Vector3(s*.125,-.073,.015),.161,.133],[elbow,.111,.094],
		[elbow+Vector3(s*.01,-.043,-.048),.085,.061]],SIDE,[ROYAL,AZURE,AZURE,ROYAL])
	cut.finish()
	cut.begin(lower)
	var palm := Vector3(s*.068,-.151,-.222)
	cut.sweep([[UP*.053,.089,.09],[Vector3.ZERO,.113,.11],
		[Vector3(s*.047,-.097,-.115),.09,.08],[palm,.08,.07],
		[palm+Vector3(s*.024,-.017,-.084),.126,.059],
		[palm+Vector3(s*.042,-.008,-.15),.109,.044]],UP,[ROYAL,ROYAL,COBALT,AZURE,SURF])
	cut.sweep([[Vector3(s*.075,-.034,-.074),.066,.035],
		[Vector3(s*.123,-.048,-.176),.052,.033],
		[Vector3(s*.144,-.013,-.313),.003,.003]],SIDE,[SURF,AQUA])
	for n in [-1,0,1]:
		var knuckle := palm+Vector3(s*(.035+.074*n),-.013,-.124)
		var tip := knuckle+Vector3(s*(.017+.038*n),-.012,-.107+.038*absf(n))
		cut.sweep([[knuckle+FRONT*.023,.043,.038],[knuckle.lerp(tip,.66),.033,.031],[tip,.006,.006]],
			UP,[SURF,PEARL],6)
	cut.finish()

## Set before animate(). One turn of phase is one full wingbeat.
## The flight controller owns altitude, banking and the rider's heave.
func flight_pose(blend: float = 0., phase_radians: float = 0., climb: float = 0.) -> void:
	flight = smoothstep(0.,1.,blend)
	wing_phase = phase_radians
	climb_rate = clampf(climb,-1.,1.)

## The loose hand is to the rider's left. When the arrow sweeps across the
## neck, dip into the water, then rise on the other side of the bow.
func aim_pose(yaw: float, drawing: bool, dt: float, casting: bool = false) -> void:
	var arc := wrapf(yaw-.407,-PI,PI)
	var approach := (1.-smoothstep(.66,1.25,absf(arc))) if drawing else 0.
	var low := approach*(1.-.72*smoothstep(.293+.092*flight,.573+.07*flight,absf(arc)))
	var aside := -approach*sin(clampf(arc*4.,-PI*.5,PI*.5))
	duck = lerpf(duck,low,1.-exp(-dt*(22. if low > duck else 9.)))
	lean = lerpf(lean,aside,1.-exp(-dt*14.))
	for j in 2:
		var down := smoothstep(.04,.54,SIDES[j]*sin(arc)) if drawing else 0.
		guard[j] = lerpf(guard[j],down,1.-exp(-dt*16.))
		# Keep both wings working on a straight shot. The extended wrist
		# folds down only as the rider aims out over the side.
		var over := smoothstep(.112,.577,SIDES[j]*sin(yaw-.11)) if drawing else 0.
		if casting:
			# The seal appears forward and to the right of the staff.
			over = smoothstep(.46,.79,SIDES[j]*sin(yaw-.415))
		air_guard[j] = lerpf(air_guard[j],over,1.-exp(-dt*22.))

func animate(t: float, phase: float, pace: float, bank: float, pitch: float, soar: float, power: float) -> void:
	var lift := maxf(smoothstep(.015,.91,soar),flight)
	var breath := sin(t*2.35)
	var wave := sin(phase)*(1.-.94*flight)
	# Phase zero is the gust at mid-downstroke. The wings push below the
	# rider as the saddle rises, then fold through a slower recovery.
	var cycle := wing_phase+PI+.172*sin(wing_phase)
	var recovery := .5+.5*cos(cycle)
	var drive := 1.+.14*climb_rate
	var angle := Vector3(-.029*breath-.043*pitch-.076*power*(1.-duck)+.019*pace*wave,
		-.128*bank+.038*wave*(1.-power),-.035*bank)
	var gaze := Basis.from_euler(angle)
	var bow := Basis.from_euler(Vector3((1.076+.165*lift)*duck,.361*lean,0.))
	var tilt := bow*gaze
	var dip := .135*lift+.15*flight*maxf(0.,pitch)
	var anchor := CHEST+bow*(THROAT-CHEST)+(FRONT*.125-UP*dip)*duck
	# The crest stretches forward under the lower limb of the bow.
	anchor += FRONT*flight*(.136*absf(lean)+.126*guard.y)
	hide.rig.set_bone_pose_position(hide.nape,anchor)
	hide.rig.set_bone_pose_rotation(hide.nape,tilt.get_rotation_quaternion())
	skull.position = anchor+tilt*(HEAD-THROAT)
	skull.basis = gaze*Basis.from_euler(Vector3(.034-.129*duck-.046*power+.031*cos(phase-.55)*(1.-.9*flight),
		-.093*bank*(1.-power)+.164*lean,-.045*wave*(1.-pace)-.097*lean))
	jaw.rotation.x = .002+.009*breath+.472*power
	glow.emission_energy_multiplier = .29+.08*breath+power*1.43
	for i in 5:
		var ripple := phase-i*.889
		var force := (.084+.124*pace+.029*i)*(1.-.432*lift)
		var scull := Vector3((.029+.018*pace)*cos(ripple)-lift*.026,
			force*sin(ripple)+bank*(.089 if i < 3 else .038),.045*cos(ripple))
		# The belly sinks into a trailing S and the fluke works as a rudder.
		var lag := cycle-.86*i-.47
		var curl := -.126*cos(.864*i)-.036*climb_rate*cos(.575*i)
		var stream := Vector3(curl+(.045+.019*i)*drive*sin(lag),
			.032*sin(ripple)+bank*(.106-.02*i),.052*cos(lag)-.049*bank)
		hide.bend(Hide.TAIL,i,scull.lerp(stream,flight))
	var blink_t := fposmod(t,4.21)
	var blink := smoothstep(3.872,3.956,blink_t)-smoothstep(3.997,4.103,blink_t)
	for j in 2:
		var s: float = SIDES[j]
		var beat := phase+.322*s
		eyelids[j].scale.y = 1.-.932*blink-.117*power
		ears[j].rotation = Vector3(.077*cos(beat),s*(.087*wave+.202*pace-.128*power),
			s*(.086*breath+.138*power))
		ears[j].rotation += flight*Vector3(.061*sin(cycle-.7),s*.174,s*.073)
		var chain := j+1
		var stroke := t*8.77-.12*s
		var sweep := lerpf(.871+.106*pace+.048*cos(beat),-.042+.044*cos(stroke),lift)
		sweep += .366*guard[j]*lift
		var flap := lerpf(.023+.085*sin(beat),.134+.335*sin(stroke),lift)
		flap -= guard[j]*lift*(.465+.237*sin(stroke))
		# Keep the wrist behind the bow when the rider draws across a wing.
		var clear := air_guard[j]
		var brace := maxf(air_guard.x,air_guard.y)
		var span := Vector3(1.655-.133*recovery,1.,1.365-.127*recovery)
		var fold := Vector3(1.,1.,lerpf(.286,1.,lift))
		hide.rig.set_bone_pose_scale(hide.joints[chain][0],fold.lerp(span,flight))
		var reach := -.078+.21*recovery+.328*clear+.067*s*bank
		var crest := .135+(.615-.124*brace)*drive*sin(cycle)
		crest -= clear*(.487+.204*maxf(0.,s*bank)+(.463-.124*brace)*drive*sin(cycle))
		var shoulder := Vector3(.069+.073*cos(cycle)-.056*climb_rate-.202*clear,s*reach,s*crest+.096*bank)
		hide.bend(chain,0,Vector3(.015,s*sweep,s*flap+.073*bank).lerp(shoulder,flight))
		for i in range(1,5):
			var ray := Vector3(.024*sin(beat-.47*i),
				s*.018*cos(beat-.46*i),s*lerpf(.027*sin(beat-.53*i),.119*sin(stroke-.527*i),lift))
			# Each joint adds a local bend. The tip trails the elbow and
			# rolls over at the top of the stroke, like the end of a fan.
			var lag := cycle-.555*i
			var roll := .133*drive*sin(lag)-.057*cos(lag)+.014
			var wrist := Vector3(.059*cos(lag),s*(.061*cos(lag)-.005),
				s*lerpf(roll,roll*.41-.023,clear))
			hide.bend(chain,i,ray.lerp(wrist,flight))
		for n in 2:
			var swim := phase+PI*j+1.748*n
			var kick := (.134+.226*pace)*(1.-lift)
			var idx := j*2+n
			var stride := Vector3(-.079+.354*lift+.146*pace+kick*sin(swim),
				s*(.054-.124*bank),s*(.104+.139*cos(swim)-.293*lift))
			var paddle := Vector3(-.062+.608*kick*cos(swim-.244)-.108*lift,
				s*(.096+.128*sin(swim)),s*.126*cos(swim))
			var follow := cycle-.45-.77*n+.175*s
			var relax := maxf(-climb_rate,0.)
			var tuck := Vector3(.49+.37*n-.27*relax+.084*sin(follow),
				s*(.075-.089*bank),s*(-.21+.096*relax+.042*cos(follow)))
			var toes := Vector3(-.45+.131*n-.14*relax+.117*sin(follow-.7),
				s*(.09+.057*cos(follow)),s*(.16-.05*n))
			paws[idx].rotation = stride.lerp(tuck,flight)
			feet[idx].rotation = paddle.lerp(toes,flight)
