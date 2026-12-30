extends RefCounted
## A continuous loop with no need to open a tutorial or a map. Crossing
## from either side counts, so missing a gate can be corrected in place.
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const UP=Vector3.UP
const POINTS=[
	Vector3(0.,0.,.6),Vector3(0.,0.,-9.5),
	Vector3(-8.,0.,-15.),Vector3(-17.,0.,-5.3),
	Vector3(-11.,0.,7.9),Vector3(1.,0.,16.),Vector3(15.,0.,7.2),Vector3(10.,0.,-4.)
]
const KIND=[0,1,2,0,2,1,0,1]
const NAMES=["Swim through","Leap through","Dive under"]
const COLORS=[Color("85fff0"),Color("ffce70"),Color("8ed8ff")]
const RANGE=2.11
var game
var index=0
var laps=0
var lap_start=.0
var record=INF
var last
var reject_time=.0
var target:Vector3:
	get:return POINTS[index]
var kind:int:
	get:return KIND[index]
func reset(v:Vector3):
	index=0
	laps=0
	lap_start=.0
	reject_time=.0
	last=R.flat(v)

func tick(dt):
	var hero=game.hero
	var here=R.flat(hero.position)
	var close=Geometry3D.get_closest_point_to_segment(target,last,here)
	last=here
	reject_time-=dt
	if close.distance_squared_to(target)<=RANGE*RANGE:
		var clear=(kind==0 or (kind==1 and hero.air>=.84) or (kind==2 and hero.motion.depth>.88))
		if clear:
			var tint=COLORS[kind]
			game.fx.puff(target+UP*.46,tint,1.42)
			game.pad.vibration(.15,.08)
			index+=1
			game.cue("chime",1.07+index*.059)
			if index==POINTS.size():
				index=0
				laps+=1
				var lap=game.elapsed-lap_start
				var best=lap<record
				record=minf(lap,record)
				lap_start=game.elapsed
				game.message(("Best lap" if best else "Lap complete")+"   ·   %.1f s"%lap,2.)
				game.cue("win")
		elif reject_time<=.0 and here.distance_to(target)<.89:
			reject_time=1.
			game.message("Leap here" if kind==1 else "Dive here",.5)
	if game.fx.enabled:draw_gate()

func draw_gate():
	var fx=game.fx
	var t=game.time
	var center=target+UP*.075
	var color=COLORS[kind]
	var from=POINTS[(index+POINTS.size()-1)%POINTS.size()] if index!=0 else Vector3(0,0,7.1)
	var axis=(from-target).normalized()
	var side=UP.cross(axis)
	var y=[.36,2.23,.02][kind]
	var origin=center+UP*y
	var radius=2.36 if kind==1 else 1.96
	# Paired gold binding, opposing travel arrows and a white star at the crown.
	for j in 3:
		var r=radius+(j-1)*.109
		var prev=origin-side*r
		var c=Color(color,.34) if j!=1 else color
		for n in 38:
			var a=PI*(n+1.)/38.
			var end=origin+r*(-side*cos(a)+UP*sin(a))
			if kind==1 or kind==0 or n<=7 or n>=30:
				fx.line(prev,end,[.125,.083,.036][j],c)
			prev=end
		if kind==1:
			fx.arc(origin,r,[.125,.083,.036][j],c,.0,TAU,56,axis)
		for sign_ in [1.,-1.]:
			var post=center+side*r*sign_
			fx.line(post,post+UP*y,.064,c)
			if j==1:
				fx.arc(post,.33+.05*cos(t*5.),.058,c,.0,TAU,20)
				fx.glyph(post+UP*(.26+.072*sin(t*2.)),.18,Color("ffe7af"))
	if kind!=2:fx.spark(origin+UP*radius,.26,color)
	for j in 3:
		fx.arc(center,2.12,.063,Color(color,.73),.65*t+TAU*j/3.,1.8,22)
	if kind!=0:
		# Don't paint arrows across the rider when the camera is looking
		# through a gate. Keep the physical posts to mark its width.
		var focal=game.hero.position+UP*1.02
		var eye=game.cam.global_position
		var guide=center+UP*(1.28 if kind==2 else 2.37)
		var beam=Geometry3D.get_closest_point_to_segment(guide,eye,focal)
		var contrast=smoothstep(1.06,2.04,guide.distance_to(beam))
		if contrast<.015:return
		color.a=contrast
		for j in 2:
			var tip=center+UP*((.93 if kind==2 else 2.17)+.23*sin(t*3.12)+j*.47)
			var arm=UP*(.31 if kind==2 else -.31)
			for s in [-1.,1.]:fx.line(tip+arm+side*.43*s,tip,.104,color)
