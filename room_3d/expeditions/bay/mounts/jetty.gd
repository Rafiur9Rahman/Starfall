extends Node3D
## Orchard Stables' tide landing. Leave a low, open edge for mounting.
const UP=Vector3.UP
const DECK=.49
const WOOD=["9d5845","ad624a","b66c4e","b96b4a","ac6144","b46548"]
const TAR=Color("462b39")
const BRASS=Color("e4a245")
const LINE=Color("f6ba75")
const TEAL=Color("147378")
var k
var shade
var hooves
var pennants=[]

func build(g):
	k=g.k
	var timber=k.group(self,"Tide landing")
	var centre=-3.20
	for i in 27:
		var z=-2.85+.37*i
		var seam=-4.21+.59*((i*7)%5)
		for j in 2:
			var x0=-6.41 if j==0 else seam
			var x1=seam if j==0 else -.085+.023*sin(i*4.)
			var y=DECK+.002*sin(i*44.)
			k.box(timber,Vector3((x0+x1)*.5,y-.092,z),Vector3(x1-x0-.016,.184,.358),Color(WOOD[(7*i+2*j)%6]),.015)
			for x in [x0+.115,x1-.115]:
				k.cyl(timber,Vector3(x,y+.002,z),.026,.021,.008,TAR,7)
			var sample=Vector3(lerpf(x0,x1,.54+sin(23*i+j)*.162),y+.002,z+.086*cos(i*6.))
			k.box(timber,sample,Vector3(.32+.2*sin(i*.73),.003,.01),Color("8e5040"))
	# Trim and loading marks along the waterline.
	for x in [-6.16,-3.07,-.28]:
		k.box(timber,Vector3(x,.17,1.1),Vector3(.28,.32,8.22),TAR,.017)
	for j in 15:
		var z=-2.6+j*.48
		k.box(timber,Vector3(-.337,.5,z),Vector3(.045,.014,.376),LINE).rotation.y=.34
	k.box(timber,Vector3(centre,.18,-2.93),Vector3(6.61,.47,.22),Color("6e3936"),.018)
	var prev
	for pt in [Vector3(-5.8,0,-2.8),Vector3(-3.13,0,-2.8),Vector3(-.23,0,-2.8),Vector3(-.23,0,2.95)]:
		var high=1.09 if pt.z<0 else .68
		_pile(timber,pt,high)
		if prev!=null and pt.z<0:
			var p=prev+UP*.95
			for j in 12:
				var t=(j+1.)/12.
				var q=prev.lerp(pt,t)+UP*(.95-.26*sin(t*PI))
				k.rod(timber,p,q,.022,LINE)
				p=q
		prev=pt
	for pair in [[-4.34,-1.91,1.],[-4.97,-1.24,.79],[-4.64,1.03,1.05]]:
		_barrel(timber,Vector3(pair[0],DECK,pair[1]),pair[2])
	for j in 36:
		var a=j*PI/6.
		var b=a+PI/6.
		var p=Vector3(-.87,DECK+.04+.0016*j,1.78)
		var r=.145+.004*j
		k.rod(timber,p+r*Vector3(cos(a),.0,sin(a)),p+(r+.004)*Vector3(cos(b),.006,sin(b)),.023,LINE,6)
	var lamp=Vector3(-.23,1.09,-2.8)
	k.cyl(timber,lamp+UP*.118,.051,.042,.27,TAR)
	k.cyl(timber,lamp+UP*.205,.19,.15,.092,BRASS,6)
	k.cyl(timber,lamp+UP*.391,.117,.149,.29,k.mat(Color("ffdf95"),.1,.49),6)
	k.cyl(timber,lamp+UP*.624,.23,.051,.19,TEAL,6)
	k.ball(timber,lamp+UP*.771,Vector3.ONE*.061,BRASS)
	for j in 6:
		var d=Vector3(cos(j*TAU/6.),0,sin(j*TAU/6.))
		k.rod(timber,lamp+UP*.24+d*.119,lamp+UP*.53+d*.152,.014,TAR)
	# A small run of harbour flags leads the eye back to the bell.
	var base=Vector3(-4.53,0.,-2.81)
	k.cyl(timber,base+UP*1.81,.076,.043,3.8,TAR)
	k.ball(timber,base+UP*3.73,Vector3.ONE*.098,BRASS)
	var anchor=base+UP*3.44
	var last=anchor
	for j in 11:
		var q=(j+1.)/11.
		var pin=anchor.lerp(lamp+UP*.74,q)-UP*.27*sin(q*PI)
		k.rod(timber,last,pin,.013,LINE)
		if j>0 and j<10:
			var flag=k.group(self,"Gale",pin)
			var c=[TEAL,Color("f0914c"),Color("ffe597")][j%3]
			k.box(flag,Vector3(0.,-.099,0.),Vector3(.236,.198,.028),c)
			k.box(flag,Vector3(.0,-.197,0.),Vector3(.167,.167,.025),c).rotation.z=PI*.25
			pennants.append(flag)
		last=pin
	k.batch(timber)
	shade=g.stage._shade(self,.55)
	shade.position=Vector3(-.96,DECK+.012,.19)
	hooves=g.stage._shade(self,1.01)
	hooves.position=Vector3(-2.92,DECK+.012,-.27)
	hooves.scale=Vector3(.64,1.,1.39)

func _pile(n,p,height):
	k.cyl(n,p+UP*(height-.75)*.5,.193,.146,height+.75,Color("67403b"),10)
	for level in [.14,height-.11,height-.047]:
		k.cyl(n,p+UP*level,.162,.161,.039,LINE if level>.2 else TAR,10)
	k.cyl(n,p+UP*height,.151,.136,.025,Color("dc9656"),10)
	k.cyl(n,p+UP*(height+.014),.068,.065,.012,Color("945644"),10)

func _barrel(n,v,s):
	var body=k.group(n,"Cask",v)
	body.scale=Vector3.ONE*s
	for i in 2:
		k.cyl(body,UP*(.223+.44*i),.41 if i else .327,.327 if i else .41,.445,Color("945238"),12)
	for j in 12:
		var d=Vector3(cos(j*PI/6.),0,sin(j*PI/6.))
		for y in [0.,.88]:k.rod(body,d*.321+UP*y,d*.409+UP*.442,.012,Color("63372a"),6)
	for y in [.088,.44,.80]:
		var r=.424 if y==.44 else .366
		k.cyl(body,UP*y,r,r,.065,TAR,12)
	k.cyl(body,UP*.893,.307,.307,.024,Color("d89259"))
	k.cyl(body,UP*.915+Vector3.RIGHT*.138,.04,.036,.035,BRASS,8)

func tick(t):
	for j in pennants.size():
		pennants[j].rotation.x=.22+.19*sin(t*3.+j*.75)
		pennants[j].rotation.z=-.07+.036*sin(t*3.74+j)
