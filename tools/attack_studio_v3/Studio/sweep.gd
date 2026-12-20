extends RefCounted
const Score=preload("res://score.gd")
const Puppet=preload("res://performer.gd")
var lowest:Dictionary
var index:Dictionary
var label:Dictionary
var hood:Vector3
var legs:Array
var tick:float
var range_id:=0
var debug:=false

func record(key:String,v:float,loc:String) -> void:
	if not lowest.has(key) or lowest[key]>v:
		lowest[key]=v
		index[key]=tick
		label[key]=loc

func line(a:Vector3,b:Vector3,r:float,loc:String) -> void:
	record("floor",minf(a.y,b.y)-r,loc)
	var head:=Geometry3D.get_closest_point_to_segment(hood,a,b)
	record("head",head.distance_to(hood)-r,loc)
	for i in legs.size():
		var pair=legs[i]
		var nearest:=Geometry3D.get_closest_points_between_segments(a,b,pair[0],pair[1])
		record("leg",nearest[0].distance_to(nearest[1])-r,loc)

func fmt() -> String:
	var out:=""
	for key in ["floor","head","leg","reach"]:
		out+=str(key," ",snappedf(lowest[key],.001)," ",label[key],"   ")
	return out

func inspect(actor:Puppet) -> void:
	lowest={}
	index={}
	label={}
	var m:=actor.m
	var last:=Vector3.ZERO
	var prev:=Vector3.ZERO
	var maxspeed:=0.
	var start:Transform3D
	var times:int=int(Score.duration(actor.kind,actor.strikes)*2)
	for j in times+1:
		tick=j*.5
		if debug and actor.kind>0 and j%24==0 and j>0:
			print(tick-12.,"- ",tick,"   ",fmt())
			lowest.clear()
		actor.pose(tick)
		var w:=actor.weapon.global_transform
		hood=m._head.to_global(Vector3.UP*.33)
		legs=[]
		for i in 2:
			var knee:=m._shins[i].global_position
			var boot:=m._boots[i].global_position
			legs.append([m._thighs[i].global_position,knee])
			legs.append([knee,boot])
			legs.append([boot,m._boots[i].to_global(Vector3(0,-.032,.12))])
		var check:=actor.tip
		if actor.kind==0:
			line(w*Vector3(0,-.192,0),actor.tip,.05,"sword")
			var striking:=false
			for hit in actor.strikes:
				if absf(tick-Score.CONTACTS[0][hit])<=7.:striking=true
			if not striking:
				var pad:=Vector3(0.,.953,1.48)
				record("guard",pad.distance_to(Geometry3D.get_closest_point_to_segment(pad,w.origin,actor.tip)),"pad")
			var off:=m._elbows[Puppet.LEFT].to_global(Vector3.DOWN*Puppet.Model.WRIST)
			record("other hand",off.distance_to(Geometry3D.get_closest_point_to_segment(off,w.origin,actor.tip)),"palm")
		elif actor.kind==1 and not actor.weapon.visible:
			# The bow remains in the Item Box. Only the hand is present.
			pass
		elif actor.kind==1:
			var b:=actor.bow
			var n:=w*b.nock
			for i in 2:
				var side:=w*b.limbs[i].transform
				var t:=side*Vector3(b.tip.x,b.tip.y,0)
				var mid:=side*Vector3(-.068,.317,0)
				line(n,t,.005,"cord"+str(i))
				line(t,mid,.028,"limb"+str(i))
				line(mid,w.origin,.034,"handle"+str(i))
				line(t,side*Vector3(.143,.67,0),.023,"horn"+str(i))
			if actor.arrows>.001:
				line(n,n-w.basis.x*Puppet.ARROW_END*actor.arrows,.015,"shaft")
			record("tension",-b.tension_error,"bow")
		else:
			line(w*Vector3(0.,-.786,0),actor.tip,.044,"rod")
			line(w*Vector3(0.,.673,0),w*Vector3(0.,1.056,0),.19,"crescent")
		record("reach",-maxf(actor.reach_error,actor.draw_error),"wrist")
		record("feet",-actor.step_error,"ankle")
		if j>0:
			record("max tip speed", -check.distance_to(last)*2.,"hand")
			record("max hand speed",-actor.anchor.distance_to(prev)*2.,"grip")
		else:
			start=w
		last=check
		prev=actor.anchor
	print("SCAN ", actor.kind,"  steps ",actor.strikes," loop= ",snappedf(actor.weapon.global_position.distance_to(start.origin),.00001))
	for key in lowest:
		print("  ",key,"  ",snappedf(lowest[key],.00001),"  ",label[key],"  @ ",index[key])
