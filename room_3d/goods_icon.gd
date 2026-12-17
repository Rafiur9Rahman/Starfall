extends Control
## Small vector illustrations in a 100-unit square. Reuse them in stock,
## the player's bag and the two sides of the trade receipt.
const INK := Color("392437")
const GOLD := Color("ffd378")
const PAPER := Color("fff2ce")
const GREEN := Color("84c784")
const BRASS := Color("b66b32")
var item: String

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
		"apple":
			_line(Vector2(49,40),Vector2(55,12),BRASS,6)
			_oval(Vector2(66,19),Vector2(15,7),GREEN,-.4)
			for s in [-1,1]:
				var centre := Vector2(50+s*11,56)
				_oval(centre,Vector2(24,30),Color("aa3847"),s*.33)
				_oval(centre+Vector2.UP*4,Vector2(23,26),Color("fa6257"),s*.33)
			_oval(Vector2(32,40),Vector2(9,4),Color("ffd799"),-.74)
			_star(Vector2(24,52),4,PAPER)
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
