extends RefCounted
## Starfall watch design in the XY plane. The back, flying watches and arena
## share the same geometry vocabulary. Roman numerals are strokes, not fonts.
const NIGHT=Color("151333")
const BRONZE=Color("b87547")
const GOLD=Color("ffc867")
const SKY=Color("65dafe")
const FACE=Color("28224f")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const ROMAN=["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"]

static func plate(k,parent,r,z,depth,shade,n):
	var item=k.cyl(parent,Z*z,r,r,depth,shade,n)
	item.rotation.x=PI*.5
	return item

static func numeral(k,root,word,h,ink):
	var spacing=h*.668
	var width=h*.086
	for i in word.length():
		var center=X*(i-(word.length()-1)*.5)*spacing
		var along=Y*h*.5
		var w=X*h*.225
		match word[i]:
			"I":
				k.rod(root,center-along,center+along,width,ink,5)
				for s in [-1.,1.]:k.rod(root,center+along*s-w*.544,center+along*s+w*.544,width*.713,ink,5)
			"X":
				for s in [-1.,1.]:k.rod(root,center-along+s*w,center+along-s*w,width,ink,5)
			"V":
				for s in [-1.,1.]:k.rod(root,center-along,center+along+s*w,width,ink,5)

static func face(k,root,grand=false,mini=false):
	var glass=k.mat(SKY,.06,.49)
	var lit=k.mat(GOLD,.09,.61)
	var paper=k.mat(Color("fff0ce"),.0,.34)
	var face_parts=k.group(root,"Bezel")
	var hours=[]
	var sides=96 if grand else (16 if mini else 40)
	plate(k,face_parts,1.,0.,.013 if grand else .082,lit,sides)
	plate(k,face_parts,.967,.013 if grand else .046,.018 if grand else .039,NIGHT,sides)
	plate(k,face_parts,.694 if grand else .672,.026 if grand else .073,.018,FACE,sides)
	var z=.039 if grand else .089
	var count=12 if mini else 60
	for j in count:
		var a=j*TAU/count
		var dir=Vector3(sin(a),cos(a),0.)
		var radial=k.group(face_parts,"Mark",Z*z)
		radial.rotation.z=-a
		var heavy=mini or j%5==0
		var broad=(.047 if mini else .015) if heavy else .005
		var height=(.148 if mini else .068) if heavy else .027
		k.box(radial,Y*.914,Vector3(broad,height,.009),lit if heavy else glass)
		if heavy and not mini:
			var numbers=k.group(root if grand else face_parts,"Hours",dir*.79+Z*(z+.004))
			numbers.rotation.z=-a+(PI if j>=20 and j<=40 else 0.)
			numeral(k,numbers,ROMAN[j/5],.126 if grand else .15,paper)
			if grand:
				k.batch_town(numbers)
				hours.append(numbers)
			if j%15==0:k.box(radial,Y*.973+Z*.016,Vector3(.053,.053,.017),glass).rotation.z=PI/4.
	if grand:
		# The arena face sits just above its tiles. Leave the hands clear.
		for j in 12:
			var a=TAU*j/12
			var radial=k.group(face_parts,"Star")
			radial.rotation.z=a
			k.box(radial,Y*.618+Z*.04,Vector3(.012,.012,.007),glass).rotation.z=PI/4.
	if mini:
		k.cyl(face_parts,Y*1.03,.141,.152,.205,BRONZE,7)
		k.ball(face_parts,Y*1.217,Vector3(.122,.139,.097),lit,6)
	k.batch_town(face_parts)
	if grand:
		root.set_meta("hours",hours)
		clockwork(k,root)
	if not grand:
		for i in 2:
			var arm=k.group(root,"Minute" if i==0 else "Hour",Z*(.124+i*.052))
			var span=.766 if not i else .548
			var thickness=(.119 if mini else .054) if i==0 else (.147 if mini else .072)
			var col=lit if i==0 else glass
			k.box(arm,Y*(span*.43),Vector3(thickness,span+.159,.053),col)
			k.box(arm,Y*span,Vector3(thickness*1.58,thickness*1.58,.03),col).rotation.z=PI/4.
		plate(k,root,.107,.237,.064,paper,10)

static func move_hands(root,t,rate=1.):
	root.get_node("Minute").rotation.z=-1.142-t*rate
	root.get_node("Hour").rotation.z=1.453-t*rate*.259
static func cog(k,parent,p,r,n,bronze,edge):
	var mount=k.group(parent,"Pinion",p)
	plate(k,mount,r*.944,0.,.017,bronze,n*2)
	plate(k,mount,r*.823,.018,.019,edge,n*2)
	plate(k,mount,r*.712,.029,.011,Color("241d40"),n*2)
	for i in n:
		var t=i*TAU/n
		var dot=Vector3(sin(t),cos(t),0.)
		var tooth=k.box(mount,dot*r*.96,Vector3(r*3.307/n,r*.244,.033),bronze)
		tooth.rotation.z=-t
		if i%2==0:
			var rivet=k.cyl(mount,dot*r*.774+Z*.032,r*.039,r*.037,.015,Color("ddac66"),6)
			rivet.rotation.x=PI*.5
	for j in 6:
		var t=j*TAU/6.
		var beam=k.box(mount,Vector3(sin(t),cos(t),0.)*.491*r+Z*.041,Vector3(r*.121,r*.492,.006),bronze)
		beam.rotation.z=-t
	plate(k,mount,r*.281,.043,.025,edge,14)
	plate(k,mount,r*.189,.059,.022,bronze,14)
	plate(k,mount,r*.127,.076,.024,Color("5fc5ed"),8)
	k.batch_town(mount)
	return mount

static func clockwork(k,root):
	var edge=Color("8a5d55")
	var wheel=Color("bb8048")
	var bronze=Color("be8852")
	var cogs=[]
	# Different tooth counts, a common rate at the edge of each wheel.
	for spec in [[-.327,.111,.232,24],[-.071,.387,.146,16],[.226,.376,.146,16],[.39,.068,.198,20],[.252,-.291,.192,20],[-.074,-.445,.163,16],[-.316,-.242,.111,12]]:
		var c=cog(k,root,Vector3(spec[0],spec[1],.071),spec[2],spec[3],wheel,edge)
		c.set_meta("teeth",spec[3])
		cogs.append(c)
	root.set_meta("cogs",cogs)
	var crystal=StandardMaterial3D.new()
	crystal.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	crystal.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	crystal.albedo_color=Color("1c184e65")
	crystal.render_priority=-1
	var glass=plate(k,root,.658,.16,.014,crystal,80)
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim=k.group(root,"MilledEdge")
	var teal=k.mat(Color("48bbcd"),.26,.224)
	var gold=k.mat(GOLD,.339,.243)
	for j in 96:
		var t=TAU*j/96.
		var unit=Vector3(sin(t),cos(t),0.)
		var detail=k.box(rim,unit*.989,Vector3(.059,.031,.138),gold if j%2==0 else bronze)
		detail.rotation.z=-t
		var inner=k.box(rim,unit*.673-Z*.063,Vector3(.045,.016,.044),bronze if j%4 else teal)
		inner.rotation.z=-t
		if j%8==0:
			k.box(rim,unit*.983+Z*.069,Vector3(.042,.042,.023),teal).rotation.z=-t+PI*.25
			k.box(rim,unit*.683+Z*.046,Vector3(.023,.023,.024),gold).rotation.z=-t+PI*.25
	k.batch_town(rim)
	root.set_meta("rim",rim)
	var stem=k.group(root,"Spindle")
	plate(k,stem,.144,.031,.153,bronze,32)
	plate(k,stem,.129,.194,.314,gold,32)
	plate(k,stem,.114,.463,.248,NIGHT,32)
	plate(k,stem,.079,.617,.157,teal,20)
	plate(k,stem,.061,.718,.101,gold,20)
	k.batch_town(stem)
	root.set_meta("stem",stem)

static func assemble(root,t,grow):
	var clocks=root.get_meta("cogs")
	for j in clocks.size():
		var c=clocks[j]
		c.rotation.z=(1. if j%2==1 else -1.)*t*6.541/float(c.get_meta("teeth"))
	var rim=root.get_meta("rim")
	rim.position.z=lerpf(-.671,.172,grow)
	rim.rotation.z=(1.-grow)*PI*.33
	var numerals=root.get_meta("hours")
	for j in numerals.size():
		var rise=smoothstep(.345+.049*j,.698+.049*j,t)*(1.-smoothstep(8.093,8.51,t))
		numerals[j].position.z=-.371+.537*rise
	root.get_meta("stem").position.z=-.931+.964*smoothstep(.617,1.27,t)*grow
