extends Node
## Frames at 60 Hz are authored once, sampled at subframe precision. AnimationPlayer
## owns the gesture tracks. The puppet solves the wrists and feet after each seek.
const FPS := 60.
const SWORD := 0
const BOW := 1
const STAFF := 2
const NAMES := [&"crosscut", &"willow_shot", &"starbolt"]
const SUMMON:=&"willow_call"
const LENGTH := [180.,270.,162.]
const TITLES := ["Crosscut","Willow shot","Starbolt"]
const ARMS := ["Cinderbell sword","Willowbank shortbow","Nightfall staff"]
const CUES := [
	[[0.,"Point forward"],[17.,"Load right"],[31.,"Right to left"],[40.,"First cut"],[51.,"Lift on the left"],[65.,"Load left"],[70.,"Left to right"],[76.,"Second cut"],[87.,"Lift overhead"],[104.,"High guard"],[111.,"Overhead cut"],[117.,"Third cut"],[125.,"Follow through"],[135.,"Recover"],[164.,"Point forward"]],
	[[0.,"Slung"],[12.,"Unclip"],[44.,"Low carry"],[72.,"Raise"],[95.,"Nock"],[110.,"Draw"],[130.,"Aim"],[150.,"Release"],[165.,"Impact"],[179.,"Lower"],[204.,"Low carry"],[224.,"Stow"],[255.,"Slung"]],
	[[0.,"Ready"],[18.,"Gather"],[30.,"Trace circle"],[51.,"Charge"],[65.,"Focus"],[74.,"Release"],[90.,"Impact"],[103.,"Recover"],[138.,"Ready"]]
]
const CONTACTS := [[40.,76.,117.],[165.],[90.]]
const BOW_RELEASE := 150.
const ARROW_FREE := 153.
const CAST := 74.
const CRYSTAL := Vector3(0.,.867,0.)
# Keys store the frame, centre of gravity, torso pitch/yaw/roll in degrees,
# primary palm target in torso space and weapon yaw/elevation/twist in degrees.
# Short plateaus on the sword contacts keep the impact local to this actor.
const SLASH := [
	[0,0,.605,0, .8,5.56,0, -.394,-.012,.102, -26,29,56],
	[17,0,.605,0, .8,5.56,0, -.394,-.012,.102, -26,29,56],
	[22,-.031,.558,-.03, 6,-10,-3, -.455,.061,.069, -41,28,21],
	[28,-.058,.555,-.046, 3,-32,-8, -.484,.267,-.036, -91,48,46],
	[31,-.05,.556,-.022, 4,-27,-6, -.505,.291,.047, -88,51,51],
	[35,-.029,.539,.069, 10,-5,1, -.396,.258,.265, -55,43,57],
	[40,.007,.514,.157, 15,21,7, -.17,.194,.352, 2,20,64],
	[42,.018,.512,.163, 15.6,25,7, -.141,.188,.346, 14,15,64],
	[47,.049,.505,.166, 17,42,10, -.045,.157,.303, 71,-8,64],
	[51,.057,.513,.142, 14,54,8, -.017,.131,.286, 96,-14,67],
	[56,.055,.529,.113, 9,61,6, -.029,.156,.303, 105,-9,41],
	[62,.043,.548,.074, 2,65,2, -.043,.269,.327, 104,21,-15],
	[67,.036,.557,.062, -3,66,-2, -.054,.301,.357, 90,50,-56],
	[70,.028,.553,.08, 1,56,-4, -.059,.303,.357, 80,49,-60],
	[73,.017,.528,.125, 6,36,-5, -.091,.285,.356, 46,36,-62],
	[76,.004,.517,.155, 9,14,-5, -.162,.209,.351, 4,17,-62],
	[78,-.011,.511,.157, 10,6,-4, -.21,.178,.351, -7,12,-62],
	[83,-.039,.511,.123, 11,-19,-2, -.397,.14,.267, -63,-8,-59],
	[87,-.054,.526,.082, 9,-33,-1, -.495,.104,.117, -93,-17,-57],
	[92,-.056,.54,.053, 7,-36,1, -.483,.114,.017, -105,-14,-34],
	[98,-.035,.553,.037, -1,-29,-5, -.491,.312,.052, -90,45,-6],
	[104,-.017,.574,.016, -8,-19,-8, -.469,.477,.187, -42,94,5],
	[108,-.008,.571,.021, -9,-12,-9, -.476,.501,.214, 1,109,7],
	[111,.001,.554,.042, -6,-4,-6, -.444,.48,.27, 5,101,5],
	[114,.007,.513,.123, 5,10,-1, -.325,.395,.344, 7,64,7],
	[117,.006,.483,.17, 17,19,2, -.222,.251,.365, 5,23,6],
	[119,.008,.48,.174, 19,21,3, -.217,.226,.327, 3,13,4],
	[124,.015,.465,.166, 22,21,4, -.254,.177,.285, 1,-12,1],
	[130,.011,.478,.154, 19,17,4, -.261,.174,.273, -4,-13,1],
	[135,.003,.49,.134, 15,11,3, -.283,.163,.275, -9,-10,-1],
	[142,-.021,.526,.074, 8,3,-1, -.349,.104,.266, -22,-7,-6],
	[151,-.014,.568,.025, 2,-1,-1, -.402,.059,.158, -25,11,-9],
	[158,-.004,.603,.005, 1,5,0, -.381,-.011,.113, -10,12,-1],
	[164,0,.605,0, .8,5.56,0, -.394,-.012,.102, -26,29,56],
	[180,0,.605,0, .8,5.56,0, -.394,-.012,.102, -26,29,56]
]
# Branches share the key following the input deadline so the interpolation
# tangent at the join is identical. A released chain has its own way home.
const RETURNS := [
	[[62,.036,.54,.095, 6,47,4, -.16,.156,.335, 83,17,56],
	[69,.008,.542,.079, 5,25,3, -.322,.195,.315, 31,46,33],
	[78,-.017,.561,.037, 4,10,1, -.403,.085,.195, -14,26,13],
	[86,-.005,.6,.004, 1,5,0, -.38,-.015,.111, -9,9,2],
	[92,0,.605,0, .8,5.56,0, -.394,-.012,.102, -26,29,56],
	[106,0,.605,0, .8,5.56,0, -.394,-.012,.102, -26,29,56]],
	[[99,-.037,.54,.049, 6,-25,1, -.485,.102,.105, -81,-7,-26],
	[107,-.022,.547,.028, 4,-8,-1, -.434,.046,.174, -42,14,-11],
	[116,-.006,.593,.006, 2,4,0, -.381,-.011,.122, -10,12,-2],
	[123,0,.605,0, .8,5.56,0, -.394,-.012,.102, -26,29,56],
	[138,0,.605,0, .8,5.56,0, -.394,-.012,.102, -26,29,56]]
]
const CUT_NAMES:=[&"single_cut",&"twin_cut",&"crosscut"]
const JOIN:=[51.,87.]
const READY:=[92.,123.,164.]
const STEP_BACK:=[60.,94.,136.]
const PLANTED:=[82.,115.,157.]
const RECOVERY:=[56.,92.,135.]
const CUT_LENGTH:=[106.,138.,180.]

static func duration(k:int,steps:int) -> float:
	return CUT_LENGTH[steps-1] if k==SWORD else LENGTH[k]

func _cuts(count:int) -> Array:
	if count==3:return SLASH
	var keys:=[]
	for row in SLASH:
		keys.append(row)
		if row[0]>JOIN[count-1]:break
	keys.append_array(RETURNS[count-1])
	return keys
# The bow moves on its own curved path as the hand swings away from the clip.
const SHOT := [
	[0,0,.62,0,  0,0,0],
	[12,0,.62,0, 0,0,0],
	[25,-.026,.583,-.022, 6,15,-7],
	[32,-.029,.575,-.014, 5,22,-5],
	[40,.012,.593,.005, 2,1.5,2],
	[47,0,.606,0, .6,-7.28,0],
	[71,0,.606,0, .6,-7.28,0],
	[85,.031,.562,.057, 9,-38,6],
	[99,.043,.546,.045, 6,-65,4],
	[112,.022,.547,.016, 2,-71,1],
	[130,0,.56,-.007, -2,-80,0],
	[148,0,.56,-.007, -2,-80,0],
	[153,-.006,.566,-.027, -4,-82,-2],
	[159,-.02,.573,-.036, -5,-86,-4],
	[173,-.008,.566,-.017, -2,-79,-1],
	[182,.013,.549,.017, 4,-66,2],
	[194,.031,.568,.036, 7,-32,4],
	[205,0,.606,0, .6,-7.28,0],
	[224,0,.606,0, .6,-7.28,0],
	[239,-.029,.575,-.014, 5,22,-5],
	[246,-.026,.583,-.022, 6,15,-7],
	[259,0,.62,0, 0,0,0],
	[270,0,.62,0, 0,0,0]
]
# Here palm drives the free (right) hand, while the left hand counterbalances
# the body around a fixed grip. The crystal and the foot of the staff stay put.
const SPELL := [
	[0,0,.62,0, 0,0,0, -.307,-.062,.064, 101,73.96,0],
	[18,0,.62,0, 0,0,0, -.307,-.062,.064, 101,73.96,0],
	[27,.018,.586,-.018, 4,-6,2, -.369,.035,.176, 101,73.96,0],
	[36,.032,.571,-.014, 3,-4,3, -.317,.195,.282, 101,73.96,0],
	[47,.013,.565,.042, 5,7,1, -.214,.309,.322, 101,73.96,0],
	[54,-.011,.568,.061, 3,10,-1, -.143,.259,.318, 101,73.96,0],
	[59,-.017,.573,.065, 1,9,-2, -.141,.24,.304, 101,73.96,0],
	[64,-.012,.565,.051, 1,6,-1, -.159,.219,.27, 101,73.96,0],
	[70,-.024,.55,.102, 6,14,-4, -.17,.27,.364, 101,73.96,0],
	[74,-.029,.542,.138, 10,19,-6, -.183,.303,.401, 101,73.96,0],
	[77,-.026,.546,.135, 9,18,-6, -.186,.301,.396, 101,73.96,0],
	[84,-.008,.569,.073, 1,8,-2, -.194,.292,.328, 101,73.96,0],
	[95,-.019,.571,.087, 4,11,-2, -.205,.265,.327, 101,73.96,0],
	[105,-.012,.565,.061, 6,8,-1, -.243,.201,.294, 101,73.96,0],
	[115,.012,.565,.017, 6,1,2, -.338,.075,.221, 101,73.96,0],
	[128,.006,.609,-.009, 1,-3,1, -.334,-.05,.048, 101,73.96,0],
	[137,0,.62,0, 0,0,0, -.307,-.062,.064, 101,73.96,0],
	[162,0,.62,0, 0,0,0, -.307,-.062,.064, 101,73.96,0]
]
var pelvis:=Vector3.ZERO
var torso:=Vector3.ZERO
var palm:=Vector3.ZERO
var angles:=Vector3.ZERO
var playing:=-1
@onready var player:AnimationPlayer=$AnimationPlayer

func _ready() -> void:
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var lib:=AnimationLibrary.new()
	for slot in 6:
		var k:=SWORD if slot>=4 else (BOW if slot==3 else slot)
		var steps:=slot-3 if slot>=4 else 3
		var frames:=duration(k,steps)
		var clip:=Animation.new()
		clip.length=frames/FPS
		var keys:Array=_call_keys() if slot==3 else [_cuts(steps),SHOT,SPELL][k]
		for i in (2 if k==BOW else 4):
			var tr:=clip.add_track(Animation.TYPE_VALUE)
			clip.track_set_path(tr,NodePath(".:"+["pelvis","torso","palm","angles"][i]))
			var channel:=1+i*3
			# Monotone tangents keep the grip within each authored limit at speed.
			for tick in (int(frames)*2+1):
				var f:=tick*.5
				clip.track_insert_key(tr,f/FPS,Vector3(curve(keys,channel,f),curve(keys,channel+1,f),curve(keys,channel+2,f)))
		for event in (CALL_CUES if slot==3 else CUES[k]):
			if slot>=4 and event[0]>=JOIN[steps-1]:break
			clip.add_marker(str(event[0])+" "+event[1],event[0]/FPS)
		if slot>=4:
			clip.add_marker("Recover",RECOVERY[steps-1]/FPS)
			clip.add_marker("Point forward",READY[steps-1]/FPS)
		lib.add_animation(CUT_NAMES[steps-1] if k==SWORD else (SUMMON if slot==3 else NAMES[k]),clip)
	player.add_animation_library(&"",lib)

static func slope(keys:Array,ch:int,i:int) -> float:
	if i==0 or i==keys.size()-1:
		return 0.
	var a:float=(float(keys[i][ch])-keys[i-1][ch])/(keys[i][0]-keys[i-1][0])
	var b:float=(float(keys[i+1][ch])-keys[i][ch])/(keys[i+1][0]-keys[i][0])
	return 2.*a*b/(a+b) if a*b>0. else 0.

static func curve(keys:Array,ch:int,f:float) -> float:
	if f<=keys[0][0]:
		return keys[0][ch]
	for i in (keys.size()-1):
		if f<=keys[i+1][0]:
			var d:float=keys[i+1][0]-keys[i][0]
			var u:float=(f-keys[i][0])/d
			var v:=1.-u
			return lerpf(keys[i][ch],keys[i+1][ch],u*u*(3.-2.*u))+d*u*v*(v*slope(keys,ch,i)-u*slope(keys,ch,i+1))
	return keys[-1][ch]

func seek(k:int,f:float,from_box:=false,steps:=3) -> void:
	var slot:=steps+3 if k==SWORD and steps<3 else (3 if k==BOW and from_box else k)
	if playing!=slot:
		player.play(CUT_NAMES[steps-1] if k==SWORD else (SUMMON if slot==3 else NAMES[k]))
		playing=slot
	player.seek(clampf(f,0.,duration(k,steps))/FPS,true)

const CALL_CUES:=[
	[0.,"Stored"],[10.,"Reach out"],[21.,"Call bow"],[36.,"Form string"],
	[46.,"Low carry"],[72.,"Raise"],[95.,"Nock"],[110.,"Draw"],[130.,"Aim"],
	[150.,"Release"],[165.,"Impact"],[179.,"Lower"],[204.,"Low carry"],
	[224.,"Return to Item Box"],[253.,"Stored"]
]

func _call_keys() -> Array:
	var enter:=[[0,0,.62,0,0,0,0],[10,0,.62,0,0,0,0],[17,-.018,.603,-.006,3,2,2],
		[24,-.025,.586,-.007,3,5,4],[31,-.017,.591,0,1,4,3],[37,-.008,.597,0,0,1,2],
		[46,0,.606,0,.6,-7.28,0]]
	var values:=enter.duplicate(true)
	for row in SHOT:
		if row[0]>47 and row[0]<224:values.append(row)
	for i in range(enter.size()-1,0,-1):
		var mirrored:Array=enter[i].duplicate()
		mirrored[0]=271-mirrored[0]
		values.append(mirrored)
	values.append([270,0,.62,0,0,0,0])
	return values

static func phase(k:int,f:float,from_box:=false,steps:=3) -> String:
	if k==SWORD and steps<3 and f>=JOIN[steps-1]:
		return "Point forward" if f>=READY[steps-1] else "Recover"
	var text: String=CUES[k][0][1]
	for p in (CALL_CUES if from_box and k==BOW else CUES[k]):
		if f>=p[0]:
			text=p[1]
	return text
