extends Control
## Small vector illustrations in a 100-unit square. Reuse them in stock,
## the player's bag and the two sides of the trade receipt.
const INK := Color("392437")
const GOLD := Color("ffd378")
const PAPER := Color("fff2ce")
const GREEN := Color("84c784")
const BRASS := Color("b66b32")
var item: String
var grade := 0

static func place(parent: Control, id: String, rect: Rect2) -> Control:
	var icon := new()
	parent.add_child(icon)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.item = id
	icon.position = rect.position
	icon.size = rect.size
	return icon

func _disc(at: Vector2, radius: float, colour: Color) -> void:
	draw_circle(at,radius,colour,true,-1,true)

func _oval(at: Vector2, radius: Vector2, colour: Color, angle := 0.0) -> void:
	var points := PackedVector2Array()
	for i in 40:
		points.append(at+(Vector2.RIGHT.rotated(i*TAU/40)*radius).rotated(angle))
	draw_colored_polygon(points,colour)

func _line(a: Vector2, b: Vector2, colour: Color, width := 3.0) -> void:
	draw_line(a,b,colour,width,true)

func _rect(rect: Rect2, colour: Color, radius := 5) -> void:
	var shape := StyleBoxFlat.new()
	shape.bg_color = colour
	shape.set_corner_radius_all(radius)
	draw_style_box(shape,rect)

func _star(at: Vector2, radius: float, tint: Color) -> void:
	var p := PackedVector2Array()
	for i in 8:
		p.append(at+Vector2.UP.rotated(i*PI/4)*radius*(.34 if i%2 else 1.0))
	draw_colored_polygon(p,tint)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,size/100.)
	_oval(Vector2(50,88),Vector2(31,5),Color("140c2755"))
	match item:
		"glowcap":
			_oval(Vector2(50,66),Vector2(16,24),INK)
			_oval(Vector2(50,66),Vector2(11,19),PAPER)
			_oval(Vector2(50,41),Vector2(39,26),INK)
			_oval(Vector2(50,41),Vector2(34,21),Color("198683"))
			_oval(Vector2(50,36),Vector2(29,17),Color("60e5d2"))
			for p in [Vector2(35,32),Vector2(48,42),Vector2(64,28)]:
				_disc(p,5,PAPER)
			_star(Vector2(79,16),10,GOLD)
		"bell_brass":
			_disc(Vector2(50,21),13,INK)
			_disc(Vector2(50,21),8,GOLD)
			_disc(Vector2(50,75),14,INK)
			_disc(Vector2(50,75),10,BRASS)
			_oval(Vector2(50,48),Vector2(31,31),INK)
			_oval(Vector2(50,48),Vector2(26,26),GOLD)
			_rect(Rect2(10,58,80,20),INK,7)
			_rect(Rect2(15,62,70,11),BRASS,5)
			_star(Vector2(42,37),12,PAPER)
		"moth_silk":
			_rect(Rect2(26,17,48,68),INK,8)
			_rect(Rect2(30,20,40,62),BRASS,6)
			for y in range(29,75,7):
				_line(Vector2(21,y),Vector2(79,y-4),INK,11)
				_line(Vector2(23,y),Vector2(77,y-4),Color("cea9f4"),7)
			_star(Vector2(70,32),14,PAPER)
		"rank":
			const Rank := preload("res://room_3d/guild_standing.gd")
			var centre := Vector2(50,43)
			var accent := Color(Rank.COLOURS[grade])
			for i in [-1,1]:
				draw_colored_polygon(PackedVector2Array([Vector2(50,70),Vector2(50+i*13,94),Vector2(50+i*19,84),Vector2(50+i*32,86),Vector2(50+i*20,54)]),accent.darkened(.35))
			_disc(centre,38,INK)
			_disc(centre,34,accent)
			_disc(centre,29,GOLD)
			_disc(centre,26,INK)
			for j in 8:
				_disc(centre+Vector2.UP.rotated(j*TAU/8)*31.,2.,PAPER if j<=grade else INK)
			draw_string(get_theme_default_font(),Vector2(25,53),Rank.RANKS[grade],HORIZONTAL_ALIGNMENT_CENTER,50,27,PAPER)
		"bellhorn":
			_rect(Rect2(9,26,82,60),INK,11)
			_rect(Rect2(13,30,74,52),Color("267d76"),8)
			_rect(Rect2(9,23,82,32),INK,9)
			_rect(Rect2(12,26,76,24),Color("5fb9a8"),7)
			for x in [23,69]:
				_rect(Rect2(x,24,9,60),GOLD,2)
				_rect(Rect2(x+1,50,8,32),Color("d19a59"),2)
			_disc(Vector2(50,52),16,INK)
			_disc(Vector2(50,52),13,Color("c03c45"))
			_star(Vector2(50,52),10,PAPER)
			_star(Vector2(72,16),11,GOLD)
			_star(Vector2(37,10),6,PAPER)
		"game_meat":
			_oval(Vector2(49,50),Vector2(29,43),INK,.91)
			_oval(Vector2(48,50),Vector2(26,40),Color("894638"),.91)
			for i in 3:
				var x := 36+12*i
				var y := 61-9*i
				_oval(Vector2(x,y),Vector2(24,18),GOLD,.83)
				_oval(Vector2(x,y),Vector2(20,15),Color("b24e47"),.83)
				_oval(Vector2(x,y-2),Vector2(10,5),Color("e78e70"),.91)
			for i in 3:
				_oval(Vector2(22,24),Vector2(5,13),GREEN,i-.81)
		"hide":
			var p := PackedVector2Array([Vector2(12,26),Vector2(27,11),Vector2(44,22),Vector2(62,22),
				Vector2(77,10),Vector2(90,25),Vector2(78,39),Vector2(77,56),Vector2(93,68),
				Vector2(76,84),Vector2(60,77),Vector2(50,90),Vector2(36,76),Vector2(22,84),
				Vector2(8,70),Vector2(23,55),Vector2(24,37)])
			draw_colored_polygon(p,Color("c47d48"))
			p.append(p[0])
			draw_polyline(p,INK,4,true)
			for i in 3:
				_disc(Vector2(35,34+14*i),4,GOLD)
				_disc(Vector2(65,34+14*i),4,GOLD)
			_star(Vector2(50,48),14,PAPER)
		"horn":
			var p := PackedVector2Array([Vector2(12,69),Vector2(18,55),Vector2(48,51),Vector2(68,41),
				Vector2(79,25),Vector2(83,8),Vector2(88,34),Vector2(81,56),Vector2(61,76),Vector2(37,86),Vector2(22,82)])
			draw_colored_polygon(p,Color("7dd2ce"))
			p.append(p[0])
			draw_polyline(p,INK,4,true)
			_line(Vector2(38,59),Vector2(59,52),PAPER,5)
			_oval(Vector2(27,70),Vector2(16,21),INK,-.53)
			_oval(Vector2(27,70),Vector2(13,18),GOLD,-.53)
			_oval(Vector2(26,71),Vector2(9,14),Color("5c5c80"),-.53)
			_star(Vector2(51,23),14,GOLD)
			_star(Vector2(31,33),7,PAPER)
		"coach_wheel":
			var hub := Vector2(50,47)
			for i in 10:
				var edge := hub+Vector2.UP.rotated(i*TAU/10)*35.
				_line(hub,edge,INK,7)
				_line(hub,edge,Color("c78445"),4)
			draw_arc(hub,35,0,TAU,56,INK,12,true)
			draw_arc(hub,34,0,TAU,56,BRASS,8,true)
			draw_arc(hub,38,0,TAU,56,GOLD,2,true)
			_disc(hub,15,INK)
			_disc(hub,12,Color("329e95"))
			_star(hub,10,PAPER)
		"sun_shield":
			_disc(Vector2(50,47),40,INK)
			_disc(Vector2(50,47),36,GOLD)
			_disc(Vector2(50,47),30,Color("a13437"))
			_star(Vector2(50,47),25,GOLD)
			for i in 8:
				_disc(Vector2(50,47)+Vector2.UP.rotated(i*PI*.25)*32.7,1.6,INK)
			_disc(Vector2(50,47),7,BRASS)
			_disc(Vector2(50,47),5,PAPER)
		"wood_blade":
			for style in [[INK,19.],[BRASS,13.],[PAPER,3.]]:
				_line(Vector2(16,81),Vector2(73,24),style[0],style[1])
			_line(Vector2(64,33),Vector2(85,12),INK,13)
			_line(Vector2(64,33),Vector2(85,12),Color("509995"),7)
			_line(Vector2(48,18),Vector2(79,49),INK,12)
			_line(Vector2(48,18),Vector2(79,49),GOLD,7)
			_disc(Vector2(84,13),6,GOLD)
		"moonbell":
			_line(Vector2(58,35),Vector2(33,86),INK,9)
			_line(Vector2(58,35),Vector2(33,86),GREEN,5)
			_oval(Vector2(29,68),Vector2(7,18),GREEN,-.97)
			_oval(Vector2(56,74),Vector2(7,18),Color("53a878"),1.22)
			for i in 5:
				var a := i*TAU/5.
				var p := Vector2(57,39)+Vector2.UP.rotated(a)*17.
				_oval(p,Vector2(14,22),INK,a)
				_oval(p,Vector2(11,19),Color("7ae4d5"),a)
				_oval(p,Vector2(6,14),PAPER,a)
			_disc(Vector2(57,39),11,BRASS)
			_star(Vector2(57,39),12,GOLD)
		"ember_badge":
			for side in [-1,1]:
				_line(Vector2(50,58),Vector2(50+side*19,88),INK,24)
				_line(Vector2(50,58),Vector2(50+side*19,88),Color("c54034"),17)
			_disc(Vector2(50,42),36,INK)
			_disc(Vector2(50,42),32,BRASS)
			_disc(Vector2(50,42),28,Color("823437"))
			for i in 8:
				var spoke := Vector2.UP.rotated(i*TAU/8)
				_line(Vector2(50,42)+spoke*15,Vector2(50,42)+spoke*24,GOLD,5)
			_disc(Vector2(50,42),10,GOLD)
			_disc(Vector2(47,39),4,PAPER)
		"iron_pan":
			_line(Vector2(49,54),Vector2(85,15),INK,15)
			_line(Vector2(49,54),Vector2(85,15),BRASS,9)
			_disc(Vector2(39,57),34,INK)
			_disc(Vector2(39,57),31,GOLD)
			_disc(Vector2(39,57),27,Color("525675"))
			draw_arc(Vector2(39,57),21,PI,PI*1.6,12,Color("a3c5dd"),3,true)
		"parcel":
			_rect(Rect2(13,32,74,51),INK)
			_rect(Rect2(16,34,68,45),Color("c17849"))
			_rect(Rect2(12,30,76,17),INK)
			_rect(Rect2(15,33,70,11),Color("e69660"))
			_rect(Rect2(44,32,12,47),GOLD,1)
			_rect(Rect2(16,52,68,6),GOLD,1)
			for side in [-1,1]:
				_oval(Vector2(50+side*12,24),Vector2(15,8),GOLD,-side*.43)
				_oval(Vector2(50+side*12,24),Vector2(10,4),BRASS,-side*.43)
			_disc(Vector2(50,30),7,GOLD)
			_star(Vector2(50,57),10,PAPER)
		"shoe":
			var radius := 27.
			var c := Vector2(50,50)
			draw_arc(c,radius,-.72,PI+.72,48,INK,19,true)
			draw_arc(c,radius,-.72,PI+.72,48,BRASS,14,true)
			draw_arc(c,radius-5.,-.65,PI+.65,48,GOLD,2,true)
			for side in [-1,1]:
				_rect(Rect2(40+side*20,21,20,17),INK,3)
				_rect(Rect2(42+side*20,23,16,11),GOLD,2)
			for i in 7:
				_disc(c+Vector2.RIGHT.rotated(-.22+i*(PI+.44)/6.)*27,2.5,INK)
			_star(c,13,Color("22645c"))
		"cup":
			draw_arc(Vector2(72,57),14,-.54*PI,.54*PI,22,INK,10,true)
			draw_arc(Vector2(72,57),14,-.54*PI,.54*PI,22,BRASS,5,true)
			_oval(Vector2(48,79),Vector2(38,7),INK)
			_oval(Vector2(48,77),Vector2(37,6),GOLD)
			_rect(Rect2(18,37,56,41),INK,14)
			_rect(Rect2(21,39,50,36),Color("347e7b"),12)
			_oval(Vector2(46,38),Vector2(28,8),PAPER)
			_oval(Vector2(46,39),Vector2(23,5),Color("8e442b"))
			_star(Vector2(46,59),10,GOLD)
			for i in 2:
				var x := 38+16*i
				draw_polyline(PackedVector2Array([Vector2(x,26),Vector2(x-3,21),Vector2(x+2,16),Vector2(x,10)]),Color("957459"),3.,true)
		"chart":
			_disc(Vector2(50,50),38,INK)
			_disc(Vector2(50,50),35,BRASS)
			_disc(Vector2(50,50),31,Color("363567"))
			for a in [18.,28.]:
				draw_arc(Vector2(50,50),a,0,TAU,48,Color("8ea5cf"),1.2,true)
			var path := PackedVector2Array([Vector2(27,54),Vector2(46,38),Vector2(58,62),Vector2(72,48)])
			draw_polyline(path,GOLD,1.8,true)
			for p in path:
				_star(p,7,PAPER)
			_star(Vector2(72,16),10,GOLD)
		"lantern":
			draw_arc(Vector2(50,25),13,-PI,0,22,INK,4,true)
			_rect(Rect2(27,33,46,50),INK,7)
			_rect(Rect2(31,38,38,37),BRASS,5)
			_rect(Rect2(35,40,30,33),GOLD,5)
			_star(Vector2(50,56),14,PAPER)
			draw_colored_polygon(PackedVector2Array([Vector2(18,37),Vector2(50,17),Vector2(82,37)]),Color("175c67"))
			_rect(Rect2(21,77,58,7),INK)
			_disc(Vector2(50,20),5,BRASS)
		"drum":
			_oval(Vector2(50,72),Vector2(32,12),INK)
			_rect(Rect2(18,37,64,35),Color("b55443"),2)
			_oval(Vector2(50,37),Vector2(32,13),INK)
			_oval(Vector2(50,37),Vector2(29,10),PAPER)
			for i in 6:
				var a := Vector2(19+i*10,49 if i%2==0 else 71)
				var b := Vector2(29+i*10,71 if i%2==0 else 49)
				_line(a,b,GOLD,3.)
			for side in [-1,1]:
				var tip := Vector2(50+6*side,33)
				_line(Vector2(50+33*side,12),tip,INK,4.)
				_disc(tip,5,BRASS)
		"rings":
			for p in [Vector2(32,35),Vector2(66,46),Vector2(43,67)]:
				_disc(p,24,INK)
				_disc(p,21,Color("dc6543"))
				_disc(p,18,GOLD)
				_disc(p,9,BRASS)
				_disc(p,6,INK)
				draw_arc(p,14,PI,PI*1.45,14,PAPER,3,true)
			_oval(Vector2(77,17),Vector2(13,6),GREEN,-.41)
		"apple":
			_line(Vector2(49,40),Vector2(55,12),BRASS,6)
			_oval(Vector2(66,19),Vector2(15,7),GREEN,-.4)
			for s in [-1,1]:
				var centre := Vector2(50+s*11,56)
				_oval(centre,Vector2(24,30),Color("aa3847"),s*.33)
				_oval(centre+Vector2.UP*4,Vector2(23,26),Color("fa6257"),s*.33)
			_oval(Vector2(32,40),Vector2(9,4),Color("ffd799"),-.74)
			_star(Vector2(24,52),4,PAPER)
		"pear":
			_line(Vector2(50,32),Vector2(42,10),BRASS,5)
			_oval(Vector2(59,16),Vector2(15,7),GREEN,-.36)
			_oval(Vector2(50,45),Vector2(19,24),Color("c3df45"))
			_oval(Vector2(50,66),Vector2(29,24),Color("799e37"))
			_oval(Vector2(50,62),Vector2(29,24),Color("cfec55"))
			_oval(Vector2(36,57),Vector2(8,4),PAPER,-.78)
			for p in [Vector2(62,65),Vector2(56,71),Vector2(66,69)]:
				_disc(p,1.6,BRASS)
		"orange":
			_disc(Vector2(50,55),34,Color("c65c27"))
			_disc(Vector2(50,51),33,Color("ffa323"))
			_oval(Vector2(37,17),Vector2(18,8),GREEN,.34)
			_line(Vector2(50,23),Vector2(57,12),GREEN,4)
			_oval(Vector2(34,38),Vector2(10,5),Color("ffe393"),-.68)
			for p in [Vector2(58,34),Vector2(65,40),Vector2(61,63),Vector2(67,60),Vector2(64,68)]:
				_disc(p,1.8,Color("e57328"))
		"lavender":
			for s in [-1,1,0]:
				var a := Vector2(50-s*6,88)
				var b := Vector2(50+s*24,14+abs(s)*11)
				_line(a,b,GREEN,4)
				_oval(a.lerp(b,.33)+Vector2(s*8,0),Vector2(5,14),GREEN,s*.82)
				for i in 6:
					var at := a.lerp(b,.52+i*.095)
					_oval(at+Vector2(4 if i%2 else -4,0),Vector2(6,8),Color("8652c9").lerp(Color("e9bdff"),i*.18),.6 if i%2==0 else -.6)
			_line(Vector2(39,72),Vector2(60,69),GOLD,6)
		"shell":
			_oval(Vector2(50,77),Vector2(21,8),Color("ee986e"))
			for i in [-3,3,-2,2,-1,1,0]:
				var ray := Vector2.UP.rotated(i*.27)
				_oval(Vector2(50,78)+ray*31,Vector2(12,31),Color("c16962"),i*.27)
				_oval(Vector2(50,76)+ray*31,Vector2(10,30),Color("ffc38e") if i%2 else Color("ffe1b4"),i*.27)
			_disc(Vector2(50,72),10,Color("f18a74"))
			_disc(Vector2(50,69),8,PAPER)
			_star(Vector2(72,23),9,Color.WHITE)
		"biscuit":
			_disc(Vector2(50,55),34,BRASS)
			_disc(Vector2(50,50),34,GOLD)
			_disc(Vector2(50,50),29,Color("eda654"))
			for i in 8:
				var ray := Vector2.UP.rotated(i*PI/4)
				_disc(Vector2(50,50)+ray*22,3,BRASS)
			_star(Vector2(50,50),16,PAPER)
		"journal":
			_rect(Rect2(20,14,60,74),INK)
			_rect(Rect2(22,19,55,65),PAPER)
			_rect(Rect2(19,10,60,66),Color("508ea3"))
			_rect(Rect2(19,10,12,66),Color("315676"))
			_line(Vector2(36,11),Vector2(36,75),GOLD,2)
			_rect(Rect2(60,76,8,15),Color("d85252"),1)
			_star(Vector2(56,43),16,GOLD)
			_star(Vector2(65,26),5,PAPER)
		"pin":
			for i in 12:
				var angle := i*TAU/12
				var ray := Vector2.UP.rotated(angle)
				_oval(Vector2(50,50)+ray*23,Vector2(9,16),Color("ffa735") if i%2 else GOLD,angle)
			_disc(Vector2(50,50),20,BRASS)
			_disc(Vector2(50,50),16,INK)
			_star(Vector2(50,50),10,PAPER)
		"posy":
			for i in [-1,0,1]:
				var bud := Vector2(50+i*23,22+abs(i)*15)
				_line(Vector2(50,85),bud,GREEN,5)
				for j in 6:
					_disc(bud+Vector2.UP.rotated(TAU*j/6)*9,7,Color("ff7eaf") if i else Color("a993ff"))
				_disc(bud,6,GOLD)
			draw_colored_polygon(PackedVector2Array([Vector2(18,48),Vector2(82,48),Vector2(50,89)]),Color("258b79"))
			_line(Vector2(31,66),Vector2(69,66),GOLD,6)
		"clasp":
			for side in [-1,1]:
				draw_arc(Vector2(50+side*19,50),21,0,TAU,28,BRASS,12,true)
				draw_arc(Vector2(50+side*19,48),21,0,TAU,28,GOLD,6,true)
			_disc(Vector2(50,49),19,BRASS)
			_disc(Vector2(50,49),14,Color("91e6e2"))
			_star(Vector2(50,46),10,PAPER)
		"print":
			_rect(Rect2(15,8,70,80),BRASS)
			_rect(Rect2(19,12,62,72),PAPER)
			_rect(Rect2(24,17,52,62),Color("185663"))
			_line(Vector2(49,71),Vector2(49,38),GREEN,4)
			_oval(Vector2(56,59),Vector2(13,5),GREEN,-.6)
			for i in 6:
				_disc(Vector2(49,38)+Vector2.UP.rotated(i*TAU/6)*11,7,Color("ffa0a5"))
			_disc(Vector2(49,38),6,GOLD)
		"satchel":
			draw_arc(Vector2(50,37),22,PI,TAU,32,Color("a55c44"),8,true)
			_rect(Rect2(15,30,70,56),Color("854639"),10)
			_rect(Rect2(18,38,64,44),Color("b66142"),8)
			_rect(Rect2(13,27,74,33),Color("e48b50"),10)
			_line(Vector2(23,55),Vector2(77,55),GOLD,2)
			_rect(Rect2(41,43,18,26),Color("743c33"))
			_rect(Rect2(43,50,14,13),GOLD,3)
			_disc(Vector2(50,56),3,BRASS)
		"loaf":
			_oval(Vector2(50,63),Vector2(43,21),INK)
			_rect(Rect2(12,41,76,38),Color("a95532"),14)
			_oval(Vector2(50,44),Vector2(40,25),Color("df9046"))
			for i in 3:
				var v := Vector2(25+20*i,32-i*2)
				_line(v,v+Vector2(9,17),BRASS,9)
				_line(v,v+Vector2(9,17),PAPER,5)
			for v in [Vector2(25,61),Vector2(58,59),Vector2(72,65),Vector2(42,70)]:
				_disc(v,4,Color("733947"))
		"nuts":
			draw_colored_polygon(PackedVector2Array([Vector2(9,34),Vector2(88,37),Vector2(47,94)]),BRASS)
			for v in [Vector2(30,35),Vector2(51,22),Vector2(70,37),Vector2(46,42)]:
				_disc(v,15,INK)
				_disc(v,12,Color("bb7042"))
				_oval(v-Vector2(3,4),Vector2(6,4),GOLD,-.4)
			draw_colored_polygon(PackedVector2Array([Vector2(12,36),Vector2(80,49),Vector2(47,92)]),PAPER)
			draw_colored_polygon(PackedVector2Array([Vector2(21,51),Vector2(88,35),Vector2(47,92)]),Color("e0ae69"))
			_star(Vector2(50,58),11,Color("3a7771"))
		"roll":
			_oval(Vector2(50,57),Vector2(39,26),BRASS,-.49)
			_oval(Vector2(48,49),Vector2(39,26),Color("f4af4d"),-.49)
			for i in 3:
				var at := Vector2(25+14*i,46-7*i)
				_line(at,at+Vector2(10,14),PAPER,5)
		"coin":
			_disc(Vector2(50,54),37,BRASS)
			_disc(Vector2(50,49),37,GOLD)
			_disc(Vector2(50,49),30,Color("e59432"))
			_star(Vector2(50,49),24,PAPER)
