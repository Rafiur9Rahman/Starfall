extends Control
const Meals := preload("res://room_3d/meal_plan.gd")
const FONT := preload("res://data/theme/shop_serif.tres")
const SIZE := Vector2(229,34)
const GOLD := Color("ffe29b")
const HOT := Color("f88166")
const MINT := Color("84ecbd")
const LINE := Color("785571")
const PAPER := Color("fff3da")
const BG := Color("1b152bf2")
var level := -1

func build(edge: int) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	offset_left = -edge-SIZE.x
	offset_right = -edge
	offset_top = edge+54
	offset_bottom = offset_top+SIZE.y

func sync(story) -> void:
	var next := Meals.percent(story)
	if next!=level:
		level = next
		queue_redraw()

func _draw() -> void:
	var bar := StyleBoxFlat.new()
	bar.bg_color = BG
	bar.border_color = Color("aa754d")
	bar.set_border_width_all(1)
	bar.set_corner_radius_all(10)
	draw_style_box(bar,Rect2(Vector2.ZERO,SIZE))
	var low := level*Meals.POINT<=Meals.LOW
	var c := HOT if low else GOLD
	# A steaming bowl remains distinct from the gold coin immediately above.
	var centre := Vector2(20,17)
	draw_arc(centre,8,0,PI,24,c,2.8,true)
	draw_line(centre-Vector2.RIGHT*10,centre+Vector2.RIGHT*10,c,1.8,true)
	for i in range(-1,2):
		var a := centre+Vector2(i*4,-3)
		draw_polyline(PackedVector2Array([a,a+Vector2(1,-2),a+Vector2(0,-5-i%2)]),c,1.3,true)
	draw_string(FONT,Vector2(38,22),"Hungry" if low else "Fullness",HORIZONTAL_ALIGNMENT_LEFT,70,14,PAPER)
	for i in 5:
		var rect := Rect2(113+i*13,13,11,9)
		draw_rect(rect,LINE)
		rect.size.x *= clampf(level*.05-i,0,1)
		draw_rect(rect,HOT if low else MINT)
	draw_string(get_theme_default_font(),Vector2(177,22),"%d%%"%level,HORIZONTAL_ALIGNMENT_RIGHT,42,14,c)
