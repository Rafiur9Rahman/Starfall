extends RefCounted
## A shaped leather seat over a woven pad. The girth and the articulated
## rider use the same shoulder width. The back of the pad trails the current.
const SEAT=.535
const UP=Vector3.UP
const GOLD=Color("edb957")
const INK=Color("51203b")
const TACK=Color("8f4130")
const WEAVE=[Color("196677"),Color("884475"),Color("153f72")]
var k
var cloth=[]
var root
var rider_at=Vector3(0.,SEAT+.119,0.)
func build(parent,kit,id):
	k=kit
	root=k.group(parent,"Girth and travelling rug")
	var fixed=k.group(root,"Saddlery")
	var color=WEAVE[id]
	for j in 2:
		var z=-.199 if j==0 else .153
		var width=[.376,.408][j] if id==0 else .406
		var height=[.395,.415][j] if id==0 else .427
		var lift=[.074,.070][j] if id==0 else .05
		var prev=Vector3(0.,height+lift,z)
		for n in 1+18:
			var angle=TAU*n/18.
			var here=Vector3(width*sin(angle),height*cos(angle)+lift,z)
			if n>0:k.rod(fixed,prev,here,.029,TACK,6)
			prev=here
	for s in [-1.,1.]:
		for row in 8:
			var a=row*.174
			var p=Vector3(s*(.417*sin(a)),.453*cos(a)+.06,-.034)
			var item=k.box(fixed,p,Vector3(.099,.051,.64+.123*sin(a)),color,.014)
			item.rotation.z=-s*a
			for n in [-1.,1.]:
				k.box(fixed,p+Vector3(.0,.018,n*(.301+.06*sin(a))),Vector3(.098,.027,.038),GOLD).rotation.z=-s*a
		var tab=Vector3(.416*s,.184,-.266)
		k.ball(fixed,tab,Vector3(.047,.067,.067),GOLD,9)
		k.ball(fixed,tab+Vector3(.023*s,.0,.0),Vector3(.029,.043,.041),INK,9)
		var top=Vector3(.247*s,.459,.256)
		k.rod(fixed,top,Vector3(.11*s,.593,.258),.028,GOLD,7)
		var ribbon=k.group(root,"Silk",Vector3(.247*s,.42,-.339))
		for n in 3:
			var knot=k.box(ribbon,Vector3(.0,.0,-.103-.167*n),Vector3(.089,.023,.188),GOLD if n==1 else color,.009)
			knot.rotation.z=.08*n*s
		cloth.append(ribbon)
	k.ball(fixed,UP*.491,Vector3(.304,.063,.304),TACK,16)
	k.box(fixed,Vector3(0.,.582,.255),Vector3(.271,.056,.063),INK,.022)
	k.box(fixed,Vector3(0.,.551,-.258),Vector3(.422,.105,.106),TACK,.049)
	k.batch_town(fixed)
func flow(phase:float,pace:float):
	for n in 2:
		cloth[n].rotation=Vector3(-.28+.264*pace+.096*sin(phase+n),(.11+.13*pace)*(1.-n*2.),.128*sin(phase*.81+n))
