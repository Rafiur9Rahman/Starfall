extends Control
const Meals := preload("res://room_3d/meal_plan.gd")
const FONT := preload("res://data/theme/shop_serif.tres")
const SIZE := Vector2(229,62)
const MOON := Color("a6c6ff")
const GOLD := Color("ffe29b")
const HOT := Color("f88166")
const MINT := Color("84ecbd")
const LINE := Color("785571")
const PAPER := Color("fff3da")
const BG := Color("1b152bf2")
var level := -1
var rest := -1
var remaining := 0

func build(edge: int) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	offset_left = -edge-SIZE.x
	offset_right = -edge
	offset_top = edge+54
	offset_bottom = offset_top+SIZE.y

func sync(story) -> void:
	var next := Meals.percent(story)
	var energy := Meals.rest_percent(story)
	var grace: int = Meals.GRACE-story.hungry_seconds if story.satiety==0 else 0
	if next!=level or rest!=energy or grace!=remaining:
		rest = energy
		remaining = grace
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
	var food := "Starving" if level==0 else ("Hungry" if low else "Fullness")
	draw_string(FONT,Vector2(38,22),food,HORIZONTAL_ALIGNMENT_LEFT,75,14,PAPER)
	if level==0:
		var minutes := floori(float(remaining)/60)
		draw_string(get_theme_default_font(),Vector2(118,22),"Eat in %d:%02d"%[minutes,remaining%60],HORIZONTAL_ALIGNMENT_RIGHT,101,14,HOT)
	else:
		_bar(13,level,HOT if low else MINT,c)
	var tired := rest<=floori(100.0*Meals.TIRED/Meals.REST_CAP)
	centre.y += 28
	draw_circle(centre,8,HOT if tired else MOON,true,-1,true)
	draw_circle(centre+Vector2(3,-3),7,BG,true,-1,true)
	draw_circle(centre+Vector2(6,-5),1.6,PAPER)
	draw_string(FONT,Vector2(38,50),"Tired" if tired else "Rest",HORIZONTAL_ALIGNMENT_LEFT,70,14,PAPER)
	_bar(41,rest,HOT if tired else MOON,HOT if tired else MOON)

func _bar(y: int, amount: int, tint: Color, text_tint: Color) -> void:
	for i in 5:
		var rect := Rect2(113+i*13,y,11,9)
		draw_rect(rect,LINE)
		rect.size.x *= clampf(amount*.05-i,0,1)
		draw_rect(rect,tint)
	draw_string(get_theme_default_font(),Vector2(177,y+9),"%d%%"%amount,HORIZONTAL_ALIGNMENT_RIGHT,42,14,text_tint)
