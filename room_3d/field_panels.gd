extends RefCounted
## Reserve the two lower corners as a pair. All coordinates here are
## logical canvas units. The map and the action prompt use the measured
## edges, including wrapped directions and ten-digit Gold balances.
const EDGE := 20.
const FOOT := 22.
const GUTTER := 12.
const GAP := 8.
const TIGHT := 1000.
const COMPACT_EDGE := 12.
const COMPASS := 44.
const LABEL_X := 64.
const GUIDE_WIDTH := 296.
const GUIDE_HEIGHT := 62.
const GUIDE_FRACTION := .41
const TITLE := 18
const SMALL := 15
const METERS := 16
const WEATHER := 24.
const CLOCK := 16
const DAY := 15
const CASH := 15
const COIN := 15.
const WALLET_WIDTH := 248.
const WALLET_HEIGHT := 70.
const DIVIDER := 34.
const MAP_GAP := 7.
const MAP_SCALE := .86
const SMALL_MAP_SCALE := .71
const MIN_PROMPT := 130.
const WRAP := TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
var hud
var _left := Control.new()
var _right := Control.new()
var _hints
var _party:Label
var _last_place := ""
var _last_target := ""
var _last_metres := ""
var _last_day := ""
var _last_balance := ""
var _guided := false
var _dirty := true
var bottom := FOOT

func build(owner_hud) -> void:
	hud = owner_hud
	_hints = hud.get_parent().hints
	_corner(hud.top,_left,Control.PRESET_BOTTOM_LEFT)
	_corner(hud.wallet,_right,Control.PRESET_BOTTOM_RIGHT)
	_left.add_child(hud.compass)
	hud.compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.compass.draw.connect(hud._compass)
	_words(_left,hud.location,TITLE,hud.GOLD,true)
	_words(_left,hud.goal,SMALL,hud.PAPER,true)
	_words(_left,hud.distance,METERS,hud.MINT)
	_right.add_child(hud.weather_icon)
	hud.weather_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.weather_icon.draw.connect(hud._weather_symbol)
	_words(_right,hud.clock_label,CLOCK,hud.PAPER)
	_words(_right,hud.day_label,DAY,hud.MINT)
	_right.add_child(hud.coin_icon)
	hud.coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.coin_icon.draw.connect(hud._coin)
	_words(_right,hud.balance,CASH,hud.GOLD)
	_right.add_child(hud.coin_rule)
	hud.coin_rule.color = Color(hud.BORDER,.8)
	hud.coin_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_child(hud.food)
	hud.food.build()
	hud.food.urgency_changed.connect(layout)
	# The weather name is also read by the lodge window. The icon has
	# that spoken name, without duplicating the legend in the field.
	_right.add_child(hud.weather_label)
	hud.weather_label.hide()

func add_party_chip(chip:Label) -> void:
	_party = chip
	_right.add_child(chip)
	chip.visibility_changed.connect(_reserve)
	chip.item_rect_changed.connect(_reserve)

func party_rect() -> Rect2:
	return _party.get_global_rect() if _party and _party.is_visible_in_tree() else Rect2()

func _reserve() -> void:
	if _right.is_inside_tree():
		_hints.reserve(hud.top.get_global_rect(),hud.wallet.get_global_rect(),party_rect())

func _corner(frame:PanelContainer,content:Control,preset:Control.LayoutPreset) -> void:
	hud.add_child(frame)
	frame.set_anchors_and_offsets_preset(preset)
	frame.add_theme_stylebox_override("panel",hud._frame(hud.INK,hud.BORDER,0,0,11))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(content)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _words(parent:Control,label:Label,px:int,ink:Color,wrap:=false) -> void:
	hud._label(parent,label,px,ink,label==hud.location)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("line_spacing",0)
	if wrap:
		label.clip_text = true
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _width(label:Label,s:="") -> float:
	var text := label.text if s.is_empty() else s
	return ceilf(label.get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,
			label.get_theme_font_size("font_size")).x)+1.

func _height(label:Label,width:float) -> float:
	return ceilf(label.get_theme_font("font").get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,
			width,label.get_theme_font_size("font_size"),-1,WRAP).y)

func _place(control:Control,rect:Rect2) -> void:
	control.position = rect.position.round()
	control.size = rect.size.floor()

func _money() -> float:
	var hour := maxf(45.,_width(hud.clock_label,"00:00"))
	var day := _width(hud.day_label)
	var value := _width(hud.balance)
	var natural := WEATHER+hour+day+COIN+value+GAP*3.+4.
	var width := maxf(WALLET_WIDTH,maxf(hud.food.needed(),natural)+GUTTER*2.)
	var x := GUTTER
	var spacing := (width-GUTTER*2.-natural)/3.+GAP
	_place(hud.weather_icon,Rect2(x,6,WEATHER,WEATHER))
	x += WEATHER+spacing
	_place(hud.clock_label,Rect2(x,4,hour,28))
	x += hour+spacing
	_place(hud.day_label,Rect2(x,4,day,28))
	x += day+spacing
	_place(hud.coin_icon,Rect2(x,11,COIN,COIN))
	x += COIN+4.
	_place(hud.balance,Rect2(x,4,value,28))
	_place(hud.coin_rule,Rect2(GUTTER,DIVIDER,width-GUTTER*2.,1.))
	_place(hud.food,Rect2(GUTTER,DIVIDER+1,width-GUTTER*2.,WALLET_HEIGHT-DIVIDER-3.))
	return width

func _route(max_width:float) -> Vector2:
	var distance := _width(hud.distance)+GAP if _guided else 0.
	var line := _width(hud.goal)+distance
	var width := minf(max_width,maxf(GUIDE_WIDTH,LABEL_X+maxf(line,_width(hud.location))+GUTTER))
	var words := width-LABEL_X-GUTTER
	var title_h := maxf(22.,_height(hud.location,words))
	var goal_h := maxf(21.,_height(hud.goal,words-distance))
	var height := maxf(GUIDE_HEIGHT,title_h+goal_h+12.)
	var y := floorf((height-title_h-goal_h)*.5)
	_place(hud.compass,Rect2(9,(height-COMPASS)*.5,COMPASS,COMPASS))
	_place(hud.location,Rect2(LABEL_X,y,words,title_h))
	_place(hud.goal,Rect2(LABEL_X,y+title_h,words-distance,goal_h))
	if _guided:
		_place(hud.distance,Rect2(LABEL_X+minf(_width(hud.goal),words-distance)+GAP,
				y+title_h,distance-GAP,goal_h))
	return Vector2(width,height)

func _map(rect:Rect2,small:bool) -> void:
	var scale := SMALL_MAP_SCALE if small else MAP_SCALE
	var mini:Control = hud.minimap
	mini.scale = Vector2.ONE*scale
	mini.position = rect.position-Vector2(0,roundf(mini.size.y*scale)+MAP_GAP)
	var chart:Control = hud.floorplan
	chart.scale = mini.scale
	chart.position = mini.position

func layout(force:=true) -> void:
	if not _left.is_inside_tree():
		return
	if not force and not _dirty and hud.location.text==_last_place and hud.goal.text==_last_target and (
			hud.distance.text==_last_metres and hud.guiding==_guided and hud.day_label.text==_last_day
			and hud.balance.text==_last_balance):
		return
	_last_place = hud.location.text
	_last_target = hud.goal.text
	_last_metres = hud.distance.text
	_guided = hud.guiding
	_last_day = hud.day_label.text
	_last_balance = hud.balance.text
	_dirty = false
	var view:Vector2 = hud.get_viewport().get_visible_rect().size.floor()
	var small := view.x<TIGHT
	var edge := COMPACT_EDGE if small else EDGE
	bottom = COMPACT_EDGE if small else FOOT
	if hud.save_warning.visible:
		bottom = maxf(bottom,hud.alert_height()+GAP)
	var money := _money()
	var budget := view.x-2.*edge-money-2.*GAP-MIN_PROMPT
	var road := _route(floorf(minf(view.x*GUIDE_FRACTION,budget)))
	var left := Rect2(Vector2(edge,view.y-bottom-road.y),road)
	var right := Rect2(view.x-edge-money,view.y-bottom-WALLET_HEIGHT,money,WALLET_HEIGHT)
	_place(hud.top,left)
	_place(hud.wallet,right)
	_map(left,small)
	_reserve()
