extends Control
## The lower row shares the wallet's brass rule. Empty stomachs get a
## wider panel for the exact grace time. This never changes the meal clock.
const Meals := preload("res://room_3d/meal_plan.gd")
const MOON := Color("b1ceff")
const GOLD := Color("ffe29b")
const HOT := Color("ff9579")
const MINT := Color("93e7cd")
const PAPER := Color("fff0ce")
const BG := Color("19132a")
const TYPE := 15
const LABEL_GAP := 5.
const GROUP_GAP := 9.
const SYMBOL := 22.
const TICK := 60
signal urgency_changed
var level := -1
var rest := -1
var remaining := 0

func build() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func sync(story) -> void:
	var next := Meals.percent(story)
	var energy := Meals.rest_percent(story)
	var grace: int = Meals.GRACE-story.hungry_seconds if story.satiety==0 else 0
	if next!=level or rest!=energy or grace!=remaining:
		var urgent := (next==0)!=(level==0) or (next==100)!=(level==100) or (energy==100)!=(rest==100)
		rest = energy
		remaining = grace
		level = next
		accessibility_name = "Fullness %d percent. Rest %d percent."%[level,rest]
		if urgent:
			urgency_changed.emit()
		queue_redraw()

func _width(words:String) -> float:
	return ceilf(get_theme_default_font().get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,TYPE).x)

func _number(value:int) -> float:
	return _width("100%" if value==100 else "99%")

func _rest_span() -> float:
	# Tired only appears for low, at most two-digit values.
	return LABEL_GAP+maxf(_width("Tired")+_number(0),_width("Rest")+_number(rest))

func needed() -> float:
	var first := _width("Eat in 99:59") if level==0 else _width("Fullness")+LABEL_GAP+_number(level)
	return SYMBOL*2.+first+GROUP_GAP+_rest_span()

func _label(text:String,x:float,colour:Color) -> void:
	draw_string(get_theme_default_font(),Vector2(roundf(x),roundf(size.y*.5)+5.),text,HORIZONTAL_ALIGNMENT_LEFT,-1,TYPE,colour)

func _draw() -> void:
	var low := level*Meals.POINT<=Meals.LOW
	var c := HOT if low else GOLD
	var centre := Vector2(10,roundf(size.y*.5))
	draw_arc(centre,7.5,0,PI,24,c,2.6,true)
	draw_line(centre-Vector2.RIGHT*9,centre+Vector2.RIGHT*9,c,1.8,true)
	for i in range(-1,2):
		var a := centre+Vector2(i*4,-3)
		draw_polyline(PackedVector2Array([a,a+Vector2(1,-2),a+Vector2(0,-5-i%2)]),c,1.3,true)
	var split := size.x-SYMBOL-_rest_span()
	var slack := maxf(0.,size.x-needed())
	split -= floorf(slack*.42)
	if level==0:
		var minutes := floori(float(remaining)/TICK)
		_label("Eat in %d:%02d"%[minutes,remaining%TICK],SYMBOL,HOT)
	else:
		_label("Hungry" if low else "Fullness",SYMBOL,HOT if low else PAPER)
		_label("%d%%"%level,split-GROUP_GAP-_width("%d%%"%level),HOT if low else MINT)
	var tired := rest<=floori(100.0*Meals.TIRED/Meals.REST_CAP)
	centre.x = split+9.
	draw_circle(centre,8,HOT if tired else MOON,true,-1,true)
	draw_circle(centre+Vector2(3,-3),7,BG,true,-1,true)
	draw_circle(centre+Vector2(6,-5),1.6,PAPER)
	_label("Tired" if tired else "Rest",split+SYMBOL,HOT if tired else PAPER)
	_label("%d%%"%rest,size.x-_width("%d%%"%rest),HOT if tired else MOON)
