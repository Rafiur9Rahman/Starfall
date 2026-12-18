extends Control
## Spoken text belongs to a person. The tail is attached to their projected
## face, even if the camera is on the other side of a counter. A journal
## or a book uses the same typography without pretending it is a person.
const INK := Color("35202e")
const LINEN := Color("fff0cb")
const LEATHER := Color("302038")
const BRASS := Color("da9d56")
const PRINT := Color("674339")
const SERIF := preload("res://data/theme/shop_serif.tres")
const INSET := 26.0
const LINE_TOP := 29.0
const LINE_BOTTOM := 21.0
const ABOVE_NAME := 18.0
const TAIL := 23.0
const TAIL_WIDTH := 12.0
const SAFE := 24.0
const FILL := 0
const LEFT := 1
const RIGHT := 2
const BELOW := 3
const AT_TABLE := 4
const CHAT_SIZE := Vector2(43,23)
const CHAT_POINT := 8.

var nameplate: Label
var role: Label
var speech: Label
var _badge := PanelContainer.new()
var _box: StyleBoxFlat
var _tip := Vector2.ZERO
var _side := FILL
var _ambient := false
var _type := 0

func build(hud, title: Label, trade: Label, words: Label, ambient := false) -> void:
	_ambient = ambient
	mouse_filter = MOUSE_FILTER_IGNORE
	_box = hud._frame(LINEN,Color("9b603f"),0,0,16)
	_box.set_border_width_all(2)
	_box.shadow_size = 8
	_box.shadow_color = Color("14092066")
	_box.shadow_offset = Vector2(1,4)
	nameplate = title
	role = trade
	speech = words
	add_child(_badge)
	_badge.mouse_filter = MOUSE_FILTER_IGNORE
	_badge.add_theme_stylebox_override("panel",hud._frame(LEATHER,BRASS,16,5,10))
	var row := HBoxContainer.new()
	_badge.add_child(row)
	row.add_theme_constant_override("separation",12)
	hud._label(row,nameplate,21,hud.GOLD,true)
	hud._label(row,role,16,Color("fae8d2"))
	role.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud._label(self,speech,23,INK,true)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_constant_override("line_spacing",3)
	speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hide()

func measure(width: float, font_size: int) -> void:
	if _type!=font_size:
		_type = font_size
		speech.add_theme_font_size_override("font_size",font_size)
		nameplate.add_theme_font_size_override("font_size",clampi(font_size-1,17,22))
		_badge.reset_size()
	var inner := width-2*INSET
	role.visible = not _ambient and not role.text.is_empty() and (
		nameplate.get_minimum_size().x+role.get_minimum_size().x+70.0<=width)
	_badge.position = Vector2(18,-ABOVE_NAME)
	_badge.reset_size()
	speech.position = Vector2(INSET,LINE_TOP)
	speech.size = Vector2(inner,0)
	var height := speech.get_minimum_size().y
	speech.size.y = height
	size = Vector2(width,LINE_TOP+height+LINE_BOTTOM)

func set_place(at: Vector2, side := FILL, tip := Vector2.ZERO) -> void:
	position = at.round()
	var end := tip.round()
	if _side!=side or _tip!=end:
		_side = side
		_tip = end
		queue_redraw()
	show()

func point_from(anchor: Vector2, at: Vector2) -> void:
	var right := at.x+size.x<anchor.x
	var y := clampf(anchor.y-at.y,32.0,size.y-28.0)
	var x := size.x if right else 0.0
	set_place(at,RIGHT if right else LEFT,Vector2(x,y))

func above(anchor: Vector2, view: Vector2) -> void:
	var x := clampf(anchor.x-size.x*.5,SAFE,view.x-size.x-SAFE)
	var y := anchor.y-TAIL-size.y
	set_place(Vector2(x,y),BELOW,Vector2(clampf(anchor.x-x,32.0,size.x-32.0),size.y))

# A long tail across a supper table would point through another guest.
# Give the actual speaker a small matching speech mark above their head.
func at_table(anchor: Vector2, at: Vector2) -> void:
	var point := Vector2(anchor.x,maxf(CHAT_SIZE.y+CHAT_POINT+SAFE,anchor.y))
	set_place(at,AT_TABLE,point-at)

func _chat_mark() -> void:
	var centre := _tip-Vector2.DOWN*(CHAT_POINT+CHAT_SIZE.y*.5)
	var stem := PackedVector2Array([_tip+Vector2(-7,-CHAT_POINT-2),_tip,_tip+Vector2(7,-CHAT_POINT-2)])
	draw_style_box(_box,Rect2(centre-CHAT_SIZE*.5,CHAT_SIZE))
	draw_colored_polygon(stem,LINEN)
	draw_polyline(stem,_box.border_color,2.,true)
	for i in [-1,0,1]:
		draw_circle(centre+Vector2.RIGHT*9*i,2.3,INK,true,-1,true)

func _draw() -> void:
	if not _box:
		return
	draw_style_box(_box,Rect2(Vector2.ZERO,size))
	if _side==AT_TABLE:
		_chat_mark()
	elif _side!=FILL:
		var d := Vector2.DOWN if _side==BELOW else Vector2.LEFT if _side==LEFT else Vector2.RIGHT
		var edge := d.orthogonal()*TAIL_WIDTH
		var tri := PackedVector2Array([_tip-edge-d*3,_tip+d*TAIL,_tip+edge-d*3])
		draw_colored_polygon(tri,LINEN)
		draw_polyline(tri,_box.border_color,2.,true)
	# Small gilt corners echo the star on the lodge key.
	var spot := Vector2(size.x-15,size.y-15)
	draw_colored_polygon(PackedVector2Array([spot+Vector2.UP*5,spot+Vector2.RIGHT*3,spot+Vector2.DOWN*5,spot+Vector2.LEFT*3]),BRASS)
