extends RefCounted
## Vector artwork for the shared notice and its small guild-card stamp.
## The artist's coordinate space is a 200 x 152 enamel tin with a brass rim.
const BRASS := Color("edb35b")
const FOIL := Color("ffe1a1")
const SEAM := Color("764529")
const NIGHT := Color("241c30")
const GLINT := Color("fff4cf")

static func _path(v:PackedVector2Array) -> PackedVector2Array:
	return v

static func _face(c:Control,points:PackedVector2Array,fill:Color,edge:=NIGHT,width:=2.) -> void:
	c.draw_colored_polygon(points,fill)
	points.append(points[0])
	c.draw_polyline(points,edge,width,true)

static func _line(c:Control,p:PackedVector2Array,colour:Color,w:=1.5) -> void:
	c.draw_polyline(p,colour,w,true)

static func star(c:Control,p:Vector2,r:float,col:Color) -> void:
	var poly := PackedVector2Array()
	for i in 8:
		var k := r if i%2==0 else r*.297
		poly.append(p+Vector2.UP.rotated(i*PI*.25)*Vector2(.78,1.)*k)
	c.draw_colored_polygon(poly,col)

static func crest(c:Control,centre:Vector2) -> void:
	c.draw_set_transform(centre)
	_face(c,[Vector2(0,-21),Vector2(18,-14),Vector2(15,5),Vector2(10,14),Vector2(0,22),
		Vector2(-10,14),Vector2(-15,5),Vector2(-18,-14)],NIGHT,BRASS)
	_line(c,[Vector2(-14,-12),Vector2(-11,4),Vector2(-8,11),Vector2(0,17),Vector2(8,11),Vector2(11,4),Vector2(14,-12)],FOIL,1.)
	star(c,Vector2(0,-2),14.,FOIL)
	c.draw_line(Vector2(-9,-10),Vector2(9,6),BRASS,1.,true)
	c.draw_line(Vector2(-9,6),Vector2(9,-10),BRASS,1.,true)
	c.draw_set_transform(Vector2.ZERO)

static func tin(c:Control,centre:Vector2,factor:float,halo:=true) -> void:
	c.draw_set_transform(centre-Vector2(100,76)*factor,0,Vector2.ONE*factor)
	if halo:
		var dim := Color("deb06583")
		c.draw_arc(Vector2(100,76),72,0,TAU,104,dim,.75,true)
		for i in 72:
			var d := Vector2.UP.rotated(i*TAU/72.)
			c.draw_line(Vector2(100,76)+d*68,Vector2(100,76)+d*(78 if i%6==0 else 71),dim,.8,true)
		for s in [Vector3(21,44,7),Vector3(39,23,3),Vector3(168,107,6),Vector3(119,8,4),Vector3(178,93,3),Vector3(47,123,4)]:
			star(c,Vector2(s.x,s.y),s.z,BRASS)
		c.draw_set_transform(centre+Vector2(2,43)*factor,.037,Vector2(2.3,.36)*factor)
		c.draw_circle(Vector2.ZERO,32,Color("180f2768"),true,-1,true)
		c.draw_set_transform(centre-Vector2(100,76)*factor,0,Vector2.ONE*factor)
	_face(c,[Vector2(19,69),Vector2(126,95),Vector2(117,128),Vector2(28,103)],Color("235384"))
	_face(c,[Vector2(126,95),Vector2(180,56),Vector2(171,92),Vector2(117,128)],Color("142e55"))
	_face(c,[Vector2(24,76),Vector2(121,99),Vector2(116,120),Vector2(30,98)],Color("3374ad"),Color("244e78"),1.)
	_line(c,[Vector2(30,99),Vector2(115,122)],Color("7ebbe6"),1.)
	_line(c,[Vector2(131,98),Vector2(173,68)],Color("366695"),1.)
	# Rolled lip and the two inner walls, then the reflection inside the pan.
	var rim := _path([Vector2(15,69),Vector2(15,64),Vector2(73,23),Vector2(82,22),
		Vector2(181,46),Vector2(184,53),Vector2(128,97),Vector2(120,98),Vector2(16,72)])
	_face(c,rim,BRASS,SEAM,2.4)
	_face(c,[Vector2(23,65),Vector2(78,26),Vector2(178,51),Vector2(124,92)],Color("18385e"),SEAM,1.)
	_face(c,[Vector2(78,26),Vector2(178,51),Vector2(156,67),Vector2(79,47)],Color("285884"),Color("213959"),1.)
	_face(c,[Vector2(38,68),Vector2(79,47),Vector2(156,67),Vector2(124,92)],Color("538fc0"),Color("254d76"),1.)
	_face(c,[Vector2(43,66),Vector2(79,49),Vector2(154,67),Vector2(117,70),Vector2(81,59)],Color("7db8d7"),Color("7db8d7"),.4)
	_line(c,[Vector2(16,66),Vector2(74,23),Vector2(82,22),Vector2(180,46)],FOIL,1.6)
	_line(c,[Vector2(25,68),Vector2(121,94),Vector2(127,94),Vector2(179,53)],GLINT,1.8)
	_line(c,[Vector2(27,59),Vector2(11,66),Vector2(9,70),Vector2(30,77),Vector2(40,71)],SEAM,4.)
	_line(c,[Vector2(25,59),Vector2(11,66),Vector2(10,69),Vector2(31,75),Vector2(40,71)],BRASS,1.9)
	_line(c,[Vector2(159,43),Vector2(171,37),Vector2(192,42),Vector2(192,46),Vector2(178,55)],SEAM,5.)
	_line(c,[Vector2(159,43),Vector2(171,37),Vector2(192,42),Vector2(192,46),Vector2(178,55)],BRASS,2.6)
	star(c,Vector2(73,99),7.,FOIL)
	for side in [-1,1]:
		var stem := Vector2(73,103)
		var dir := Vector2(side,-.34+.26*side)
		c.draw_line(stem,stem+dir*21,FOIL,1.,true)
		for i in 4:
			var at:Vector2 = stem+dir*(7+i*4)
			c.draw_line(at,at+Vector2(2.2*side,-4.2),FOIL,1.85,true)
		c.draw_circle(stem+dir*30+Vector2.UP*3,1.4,FOIL,true,-1,true)
	c.draw_arc(Vector2(164,56),11.,-PI*.8,PI*1.33,26,FOIL,1.35,true)
	_line(c,[Vector2(173,49),Vector2(159,72),Vector2(155,85)],BRASS,1.9)
	c.draw_set_transform(centre+Vector2(61,24)*factor,.395,Vector2.ONE*factor)
	_face(c,[Vector2(-14,-16),Vector2(-6,-24),Vector2(6,-24),Vector2(14,-16),Vector2(14,20),Vector2(-14,20)],FOIL,SEAM,1.4)
	c.draw_circle(Vector2(0,-19),2.25,SEAM,true,-1,true)
	for line in 3:
		c.draw_line(Vector2(-9,-11+line*3),Vector2(9-line*2,-11+line*3),SEAM,1.,true)
	c.draw_circle(Vector2(2,8),6.6,Color("8f3631"),true,-1,true)
	c.draw_circle(Vector2(2,7),5.,Color("c04d3b"),true,-1,true)
	star(c,Vector2(2,7),3.4,FOIL)
	c.draw_set_transform(Vector2.ZERO)

static func halt(c:Control,at:Vector2,place:int,colour:Color) -> void:
	c.draw_set_transform(at)
	c.draw_line(Vector2(-16,12),Vector2(16,12),colour,1.6,true)
	match place:
		0:
			_line(c,[Vector2(-13,11),Vector2(-13,4),Vector2(-10,1),Vector2(-2,1),Vector2(2,4),Vector2(2,11)],colour)
			_line(c,[Vector2(-6,6),Vector2(9,-11),Vector2(17,-14),Vector2(13,-5),Vector2(7,-3),Vector2(9,-1),Vector2(1,0)],colour)
		1:
			_line(c,[Vector2(-2,12),Vector2(-3,-1),Vector2(-1,-10),Vector2(4,-13),Vector2(9,-10),Vector2(9,-6)],colour)
			_line(c,[Vector2(3,-4),Vector2(6,-8),Vector2(10,-7),Vector2(14,-2),Vector2(9,0),Vector2(3,-4)],colour)
			_line(c,[Vector2(-3,9),Vector2(-14,0),Vector2(-7,1),Vector2(-2,7),Vector2(8,3),Vector2(12,3),Vector2(-2,12)],colour)
		2:
			for r in [13,8]:
				c.draw_arc(Vector2(0,7),r,PI,TAU,26,colour,1.6,true)
				for side in [-1,1]:
					c.draw_line(Vector2(side*r,7),Vector2(side*r,12),colour,1.6,true)
			star(c,Vector2(0,6),4.,colour)
	c.draw_set_transform(Vector2.ZERO)
