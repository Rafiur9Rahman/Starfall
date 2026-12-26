extends RefCounted
## Leave traces of the settlement in the rock. Every prop is outside
## the walking surface, batched into the same stone meshes as the rail.
const Map := preload("res://room_3d/deep_survey.gd")
const AIR := [Color("3d445d"), Color("72443a"), Color("335d57"), Color("62374a"),
	Color("3d5477"), Color("56354b"), Color("215269"), Color("563864")]
const DYE := [Color("51658a"), Color("985735"), Color("4e8068"), Color("835261"),
	Color("668cca"), Color("a0506a"), Color("28759a"), Color("84537c")]
const HIDE := Color("532938")
const WOOD := Color("944933")
const BARK := Color("623537")
const BRASS := Color("f5b65d")
const TIN := Color("d2c5bb")
const STEEL := Color("393552")
const SKY := Color("e6fdff")
const GREEN := Color("85b648")
const LEMON := Color("ffe775")
const BERRY := Color("e94548")
const EMBER := Color("ff7436")
const INKS := [Color("8d2f38"),Color("294775"),Color("27756b"),Color("bb7e37"),Color("6e4367")]
const CLEARANCE := 2.3
const BERTH := 1.87
const PLINTH_Y := .54
var marks:Array[Vector2] = []
var source
var pos:Vector3
var turn:float
var axis:Basis
var light:Color

func dress(stone,m:Map) -> Array[Vector2]:
	source = stone
	light = Map.PAINT[m.site]
	var methods := [_haul,_pump,_library,_organ,_frost,_bastion,_wharf,_stage]
	for side in [-1,1]:
		var room := m.rooms[Map.LEFT if side<0 else Map.RIGHT]
		var x := float(room.position.x if side<0 else room.end.x)*Map.TILE
		var along := Vector2(x+side*BERTH,room.get_center().y*Map.TILE)
		var start := Vector2(side*(Map.START.size.x+BERTH),25.)
		_moor(start,-side*PI*.5,methods[m.site])
		_moor(along+Vector2.UP*4.55,-side*PI*.5,methods[m.site])
		_moor(along+Vector2.DOWN*4.55,-side*PI*.5,methods[m.site])
		_moor(Vector2(side*8.,m.rooms[Map.GUARD].position.y*Map.TILE-BERTH),0.,methods[m.site])
		# On the inside of the turn, use the longer exposed rail.
		if room.position.y>0:
			_moor(Vector2(side*(Map.HUB.size.x+BERTH),-3.9),-side*PI*.5,methods[m.site])
	source = null
	return marks

func _moor(p:Vector2,angle:float,make:Callable) -> void:
	marks.append(p)
	turn = angle
	axis = Basis(Vector3.UP,angle)
	pos = Vector3(p.x,PLINTH_Y,p.y)
	_add("plinth",0,-2.,0,3.64,4.,2.05,STEEL)
	_add("plinth",0,-.12,0,3.8,.26,2.18,source.EDGE)
	_add("box",0,-.18,1.105,3.66,.036,.025,BRASS)
	make.call()

func _add(kind:String,x:float,y:float,z:float,w:float,h:float,d:float,paint:Color,tilt:=0.,glow:=false) -> void:
	source._put(kind,pos+axis*Vector3(x,y,z),Vector3(w,h,d),paint,turn,tilt,glow)

func _haul() -> void:
	for z in [-.7,.64]:
		_add("box",0,.08,z,3.72,.12,.15,BRASS)
	for side in [-1.,1.]:
		for i in 8:
			var a := TAU*i/8.
			_add("box",1.06*side+cos(a)*.378,.555+sin(a)*.378,.76,.127,.339,.245,STEEL,a)
			if i<4:
				_add("box",1.06*side,.555,.82,.78,.066,.082,BRASS,a)
		_add("box",1.06*side,.555,.84,.233,.233,.14,WOOD,.79)
		_add("box",1.34*side,1.17,.79,.24,1.22,.11,BRASS)
	for i in 3:
		_add("box",0,.8+i*.37,0,3.12,.33,1.5,WOOD.lightened(.07*i))
	_add("box",0,1.81,0,3.35,.13,1.69,BARK)
	for i in 7:
		var x := (i-3)*.43
		var h:float = [.44,.98,.62,1.3,1.1,.52,.78][i]
		_add("point",x,1.82+h*.38,-.12,.72,h*1.47,.74,light,-x*.38,true)
		_add("column",x,1.99,.58,.42,.37,.4,BERRY if i%2 else EMBER)
		_add("box",x+.08,2.209,.58,.19,.083,.126,GREEN,.39)
	_add("box",0,1.18,.84,.59,.59,.057,BRASS,PI*.25)
	_add("box",0,1.18,.891,.43,.43,.06,STEEL,PI*.25)
	_add("box",0,1.18,.94,.26,.26,.06,light,PI*.25,true)

func _pump() -> void:
	_add("box",0,.35,0,3.45,.67,1.72,STEEL)
	for i in 3:
		var x := (i-1)*1.08
		var h := 3.4-absf(x)*1.18
		_add("column",x,h*.5,0,.74,h,.74,WOOD)
		for f in [.34,.86,.99]:
			_add("column",x,h*f,0,.98,.184,.98,BRASS)
		_add("column",x,h*.63,0,.77,.28,.77,light,0.,true)
		_add("column",x,h+.12,0,.54,.103,.54,STEEL)
	_add("box",0,1.26,.58,3.2,.41,.34,WOOD)
	for i in 8:
		var a := TAU*i*.125
		_add("box",cos(a)*.54,1.38+sin(a)*.54,.82,.52,.108,.14,BERRY,a+PI*.5)
		_add("box",0.,1.38,.82,1.12,.062,.12,BRASS,a)
	_add("box",0,1.38,.92,.3,.3,.15,light,PI*.25,true)

func _library() -> void:
	_add("box",0,1.519,-.51,3.54,3.04,.14,HIDE)
	for i in 4:
		_add("box",0,.13+.97*i,0,3.62,.12,1.05,WOOD)
		_add("box",0,.119+.97*i,.535,3.61,.042,.042,BRASS)
	for i in 3:
		for j in 9:
			var x := (j-4)*.34
			var h := .81-.076*((3*i+5*j)%4)
			_add("box",x,.20+i*.97+h*.5,0,.31,h,.85,INKS[(j+i)%5])
			_add("box",x,.20+i*.97+h*.75,.428,.318,.056,.036,BRASS if j!=3 else light,0.,j==3)
	for side in [-1.,1.]:
		_add("column",1.64*side,1.68,0,.32,3.33,.46,BARK)
		for i in 6:
			_add("medal",side*(1.56-.15*sin(i)),3.11-i*.35,.58,.43,.59,.34,GREEN,side*(.05 if i%2==0 else .94))
		_add("hat",side*1.59,3.35,.18,.52,.28,.55,light,0.,true)

func _organ() -> void:
	_add("plinth",0,.6,-.07,3.52,1.19,1.7,HIDE)
	for i in 9:
		var x := (i-4)*.362
		var h := 1.63+1.27*absf(x)
		_add("column",x,1.1+h*.5,-.29,.33,h,.34,BRASS)
		_add("column",x,.95+h,-.29,.364,.2,.36,WOOD)
		_add("box",x,1.78,-.11,.21,.318,.045,HIDE)
		_add("box",x,.62,.82,.214,.629,.08,EMBER,0.,true)
	for side in [-1.,1.]:
		_add("hat",side*1.25,1.28,.55,.74,.52,.7,STEEL,PI)
		for j in range(-1,2):
			_add("point",1.25*side+j*.17,1.91-absf(j)*.11,.58,.338,1.-.26*absf(j),.36,LEMON if j==0 else EMBER,-j*.21,true)

func _frost() -> void:
	for j in range(-2,3):
		var h := 1.1+.93*(2-absf(j))
		var lean := -j*.35
		var x := j*.45
		_add("column",x,h*.5,0,.727,h,.77,light.darkened(.28),lean)
		_add("point",x-sin(lean)*h*.68,.5*h+cos(lean)*h*.68,0,.727,.39*h,.77,light,lean,true)
		_add("hat",j*.65,.39,.61,.72,.78,.59,SKY)
	for arm in 6:
		var a := TAU*arm/6.
		var dx := cos(a)
		var dy := sin(a)
		_add("box",dx*.51,1.88+dy*.51,.938,1.05,.077,.065,SKY,a,true)
		for side in [-1.,1.]:
			_add("box",dx*.71+dy*.14*side,1.88+dy*.71-dx*.14*side,.938,.407,.065,.06,SKY,a-side*.68,true)

func _bastion() -> void:
	_add("box",0,.88,-.23,3.47,1.74,1.39,STEEL)
	for j in range(-2,3):
		_add("box",j*.74,1.9,-.23,.45,.48,1.39,source.EDGE)
		_add("box",j*.74,1.26,.49,.12,.44,.07,light,0.,true)
	for n in [-1.,1.]:
		_add("box",n*.85,2.39,.02,.082,2.77,.14,BRASS)
		_add("point",n*.85,3.92,.02,.28,.45,.24,BRASS)
		_add("box",n*1.36,3.23,.02,1.,.71,.097,BERRY)
		_add("box",n*1.22,3.23,.08,.32,.32,.045,BRASS,.785)
	_add("box",0,1.01,.62,1.06,1.06,.23,HIDE,PI*.25)
	for n in [-1,0,1]:
		_add("point",n*.29,1.23,.831,.49,.636,.32,BRASS,-n*.27)
	_add("box",0,.92,.82,1.03,.22,.23,BRASS)
	_add("box",0,.926,.956,.18,.18,.1,light,PI*.25,true)

func _wharf() -> void:
	for side in [-1.,1.]:
		_add("box",1.41*side,1.69,0,.19,3.38,.19,BARK)
		_add("box",1.41*side,3.3,0,.26,.28,.26,BRASS)
	_add("box",0,3.06,0,3.68,.24,.28,BARK)
	for j in range(-1,2):
		var y := 1.52+.53*absf(j)
		var tint := light if j else LEMON
		_add("stem",j*.94,(y+3.)*.5,0,.081,3.-y,.09,BRASS)
		_add("column",j*.94,y,0,.736,1.14,.736,tint,0.,true)
		for i in range(-2,3):
			_add("column",j*.94,y+.25*i,0,.777,.056 if absi(i)<2 else .16,.777,BARK)
		_add("box",j*.94,y-.78,0,.078,.39,.08,EMBER)

func _stage() -> void:
	_add("box",0,1.574,-.4,3.15,3.15,.16,STEEL)
	for i in 12:
		var x := (i-5.5)*.26
		_add("box",x,.39,.11,.23,.75,1.22,SKY)
		if i%7 not in [2,6]:
			_add("box",x+.13,.54,-.13,.15,.71,.83,STEEL)
		_add("column",x,2.95+absf(x)*.153,0,.335,.47,.41,HIDE)
	for side in [-1.,1.]:
		for i in 4:
			_add("column",side*(1.19+.155*i),1.69,0,.39,3.23,.36,BERRY if i%2 else HIDE,side*.061*i)
		_add("box",side*1.302,1.71,0,.71,.16,.61,BRASS)
		var y:float = 1.43+side*.21
		_add("medal",side*.449,y,0,.66,.41,.24,light,.317,true)
		_add("box",side*.449+.25,y+.5,0,.075,1.01,.1,light,0.,true)
	_add("box",.25,2.43,0,1.043,.17,.16,light,.418,true)
