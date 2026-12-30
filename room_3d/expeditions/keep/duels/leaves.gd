extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
const R=preload("res://room_3d/expeditions/keep/roster.gd")
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const Y=Vector3.UP

static func play(b):
	var t=b.age
	var fx=b.fx
	var d=b.data
	match b.index:
		0:
			b.aim(b.floor_pos)
			# Circle the player, bank through the glide and release a row of tomes.
			var radial=(b.floor_pos-b.pos).normalized()
			var drift=radial.cross(Y)*cos(.671*t+.51)*2.575
			b.pos=(b.pos+(drift+radial*clampf((b.gap.length()-6.)*.42,-1.6,1.92))*b.dt).limit_length(9.951)
			b.phase=fposmod(t+.17,1.435)/1.435
			for j in 5:
				var at=.188+j*1.435
				var a=t-at
				if a<0 or a>1.69:continue
				if a<.828 or not d.has(j):
					var dir=(b.floor_pos-b.pos).normalized()
					if dir.length_squared()<.6:dir=R.direction(b.heading)
					# Catch a predictable walk. The last third of a second is
					# committed, so a direction change or sidestep still wins.
					var lead=R.flat(b.hero.velocity).limit_length(6.)*(.28 if j%2==0 else .15)
					d[j]=[(b.floor_pos+lead).limit_length(11.73),dir,b.pos]
				var dir=d[j][1]
				var side=dir.cross(Y)
				if b.passed(at+.828):b.game.cue("paper",1.188)
				for i in [-1,0,1]:
					var target=(d[j][0]+side*i*1.913).limit_length(12.073)
					var start=d[j][2]+side*i*2.755+Y*(3.99+.547*cos(a*5.159+i))
					var u=clampf((a-.828)/.408,0,1)
					var p=start.lerp(target,u*u)+Y*(sin(u*PI)*.936)
					if a<1.236:
						if b.coaching:fx.target(target,1.33,a/1.236,E.ROSE if a>=.828 else E.GOLD)
						fx.prop("book" if i==0 else "page",p,1.391*smoothstep(0.,.26,a),R.yaw(dir),.39*sin(5.3*a+i),-.493+u*1.36)
						fx.glow(p,.877,Color(E.GOLD,.34))
						for signum in [-1.,1.]:
							var edge=p+side*.504*signum
							fx.spark(edge,.109,E.FLARE)
							if a>.828:fx.line(edge,edge.lerp(start,.389),.047,E.FLARE)
					if b.passed(at+1.236):
						if i==0:b.game.cue("snap",1.469)
						if target.distance_to(b.floor_pos)<1.536:b.hero.hit(22.,start,true,1.577)
					if a>=1.236:
						var q=(a-1.236)/.454
						fx.arc(target+Y*.071,.36+q*1.436,.148*(1.-q),E.ROSE,0.,TAU,20)
						if fx.enabled:
							pages(fx,target,q,i)
		1:
			for j in 2:
				var a=t-2.874*j
				if a<0 or a>=2.874:continue
				b.phase=clampf(a/2.7,0.,1.)
				b.lunge=smoothstep(1.16,1.619,a)*(1.-smoothstep(2.023,2.39,a))
				b.wings=1.+.79*smoothstep(0.,1.18,a)*(1.-smoothstep(2.03,2.841,a))
				if not d.has(j):
					d[j]={source=b.pos,dir=Vector3.BACK,target=b.floor_pos}
				var dash=d[j]
				if a<1.092:
					b.aim(b.floor_pos,13.)
					var vec=b.floor_pos-dash.source
					dash.dir=vec.normalized() if vec.length()>.21 else R.direction(b.heading)
					dash.target=(b.floor_pos+dash.dir*7.344).limit_length(10.886)
				var start=dash.source
				var finish=dash.target
				if b.coaching and a<1.398:fx.lane(start,finish,3.321,E.WARNING,a/1.49)
				if b.passed(j*2.874+1.49):b.game.cue("slash",.8)
				var prev=b.pos
				b.slide(finish,j*2.874+1.49,j*2.874+1.926,.406,start)
				if a>=1.49 and a<1.944:
					var cross=(finish-start).normalized().cross(Y)
					fx.line(b.pos+Y*1.076-cross*3.26,b.pos+Y*1.076+cross*3.26,.129,E.FLARE)
					for s in [-1.,1.]:
						var edge=b.pos+Y*1.075+cross*s*3.3
						var tail=prev+Y*1.071+cross*s*3.3-dash.dir*2.902
						var spine=[edge,edge.lerp(tail,.58)+Y*.16,tail+Y*.44]
						fx.aura(spine,.49,Color(E.ROSE,.536),.86)
						fx.filament(spine,.153,E.GOLD)
						fx.filament(spine,.064,E.FLARE)
					b.path_damage(b.pos-cross*3.301,b.pos+cross*3.301,.665,29.,true)
		2:
			b.aim(b.floor_pos)
			b.phase=fposmod(t,1.045)/1.045
			for j in 5:
				var start=.202+j*.959
				var a=t-start
				if a<0. or a>1.452:continue
				if not d.has(j) or a<.537:d[j]=(b.floor_pos+R.flat(b.hero.velocity)*.136).limit_length(11.713)
				var p=d[j]
				var u=clampf(a/.913,0,1)
				if u<1.:
					if b.coaching:
						fx.target(p,2.,u,E.ROSE)
						fx.arc(p+Y*.106,1.236,.059,E.FLARE,j*.79,TAU,6)
					fx.prop("mark",p+Y*(4.661*(1.-pow(u,5.))+.12),1.771*smoothstep(0.,.28,a),a*.816)
				else:
					if b.passed(start+.913): b.blast(p,2.,24.,E.ROSE,false,2.)
					fx.disc(p+Y*.076,1.834,Color(E.ROSE,.59*(1.-smoothstep(1.075,1.44,a))),12)
					fx.arc(p+Y*.084,1.51,.093,E.FLARE,0,TAU,12)
					fx.arc(p+Y*.087,.94,.093,E.FLARE,0,TAU,4)

static func pages(fx,origin,q,seed_angle):
	var age=clampf(q,0.,1.)
	if age>=.976:return
	var rise=sin(PI*age)
	fx.glow(origin+Y*.141,1.47*(1.-age*age),Color(E.ROSE,.673*(1.-age)),true)
	# Little folded leaves open and tumble away from the point of impact.
	for i in (4 if TrialPrefs.reduced_motion else 10):
		var phase=2.39996*i+seed_angle
		var dir=R.direction(phase+.54*age)
		var p=origin+dir*(.11+age*(1.381+.399*cos(phase*2.73)))+Y*(.145+rise*(.84+.481*cos(i*2.061)))
		var size=.171*(1.-smoothstep(.537,.976,age))
		var right=dir.cross(Y).rotated(dir,phase+4.27*age)*size
		var up=dir.rotated(right.normalized(),rise*2.24+phase)*size*.749
		var fold=up.cross(right)*1.71
		var light=E.WHITE if i%2 else E.FLARE
		var shadow=Color("fff1ae") if i%2 else E.GOLD
		fx.quad(p-right-up,p-up+fold,p+up+fold,p-right+up,shadow)
		fx.quad(p-up+fold,p+right-up,p+right+up,p+up+fold,light)
		if i%3==0:fx.line(p+up*.61,p+up*.61+right*.77,.021,Color(E.ROSE,1.-age))
