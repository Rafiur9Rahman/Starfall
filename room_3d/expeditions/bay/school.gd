extends Node3D
## Cohesive schools with distinct beats. Only the local habitat is stepped.
const R=preload("res://room_3d/expeditions/bay/roster.gd")
const Species=preload("res://room_3d/expeditions/bay/shoals/species.gd")
const PER_SCHOOL=8
const SPECIES_PER_SITE=3
const TOTAL=PER_SCHOOL*SPECIES_PER_SITE
const LENGTHS=[.70,.87,.82,.81,1.06,.68]
const WATERLINE=-.47
var game
var active=[]
var gallery:bool
var clock=0.

func build(g):
	game=g
	for j in TOTAL:
		var body=g.k.group(self,"Ocean fish")
		var animal=Species.new()
		var kind=j%3
		animal.build(body,g.k,kind)
		var scale_=LENGTHS[kind]*(1.-.03*(j/3))*(1.+.09*sin(j*4.1))
		body.scale=Vector3.ONE*scale_
		active.append({body=body,animal=animal,idx=j,phase=j*5.289,drift=Vector3.ZERO,dir=0.,flee=Vector3.ZERO,pace=.34})

func configure(menu:bool):
	gallery=menu
	clock=0.
	for item in active:
		item.flee=Vector3.ZERO
		item.drift=Vector3.ZERO
		item.pace=.36
		var q=_place(item,.0)
		item.body.position=q
		item.dir=R.yaw(_place(item,.033)-q)
		item.body.rotation=Vector3(.0,item.dir,0.)
		item.animal.swim(item.phase,.23)
	reset_physics_interpolation()

func _place(item,t:float)->Vector3:
	var j:int=item.idx
	var s:int=j%3
	var m:int=j/3
	var phase:float=item.phase
	var h=WATERLINE-.195*m*.38+.069*sin(1.24*t+phase)
	h-=.83+.24*m+.48*sin(t*.49+s)
	var q=Vector3.ZERO
	if gallery:
		var off=1.
		var a=t*.19+TAU*s/3.+phase*.012
		var radius=5.1+.22*m+off*.69
		return Vector3(sin(a)*radius,h,cos(a)*(3.81+off)+.36*sin(phase)-2.44)
	# Each leader swims a slow ellipse. Followers form a staggered, breathing V.
	var orbit=[.31,.253,.197][s]
	var a=1.1+s*2.08+t*orbit-.268*m+.045*sin(phase+t*.62)
	var base=[5.33,9.87,14.2][s]
	var off=(.34+.125*m)*(-1 if m%2 else 1) if m else 0.
	var radius=base+off+.37*sin(phase+t*.54)+.35*cos(a*3.)
	q=Vector3(radius*sin(a),h,radius*(.86+.06*s)*cos(a))
	return q

func advance(dt):
	clock+=dt
	for item in active:
		var j=item.idx
		var goal=_place(item,clock)
		var contact=Vector3.ZERO
		if not gallery:
			if game.boss.visible:contact=_evade(item.body.position,game.boss.pos,5.15)
			if game.hero.visible:contact+=_evade(item.body.position,game.hero.position,2.3)
		var nearby=Vector3.ZERO
		if not gallery:
			for peer in active:
				if peer.idx==j or not peer.body.visible:continue
				var v:Vector3=R.flat(item.body.position-peer.body.position)
				var d=v.length_squared()
				if d>0. and d<.54: nearby+=v.normalized()*(.54-d)*1.46
		item.flee=item.flee.lerp(contact,1.-exp(-dt*4.1))
		item.drift=item.drift.lerp(nearby,1.-exp(-dt*4.))
		goal+=item.flee+item.drift
		var prior:Vector3=item.body.position
		var pace=1.+item.flee.length()*.8
		item.body.position=prior.move_toward(prior.lerp(goal,1.-exp(-dt*(2.64+pace))),dt*minf(8.1,3.52+item.flee.length()*2.))
		var delta:Vector3=R.flat(item.body.position-prior)
		var orient:float=item.dir
		if delta.length_squared()>.000001:orient=R.yaw(delta)
		var bank=clampf(angle_difference(item.dir,orient),-.41,.41)
		item.dir=lerp_angle(item.dir,orient,1.-exp(-dt*5.6))
		item.pace=lerpf(item.pace,clampf(delta.length()/maxf(.0001,dt)*.24,.13,1.),1.-exp(-dt*5.))
		item.body.rotation=Vector3(.041*sin(clock*2.11+item.phase),item.dir,.38*bank+.07*sin(item.phase+clock*2.9))
		item.animal.swim(clock+item.phase,item.pace)


func _evade(origin:Vector3,threat:Vector3,r:float)->Vector3:
	var away=R.flat(origin-threat)
	return away.normalized()*(1.-smoothstep(.18,r,away.length()))*r*1.47
