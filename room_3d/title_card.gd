extends Control
## Native type and a falling star drawn from the game's crest. The movie,
## the still and the loading screen all use the same safe area.
const SERIF := preload("res://data/theme/shop_serif.tres")
const GOLD := Color("ffcf78")
const LIGHT := Color("fff4cd")
const MINT := Color("94f1d9")
const INK := Color("19132a")
const EDGE := Color("3e2130")
const SKY := Color("130e2b")
const WIDTH := 542.
const HEIGHT := 524.
const TITLE := "Starfall"
const PROMISE := "A world of your own."
const OPTIONAL := "The main story is entirely optional."
const START := "Press to start"
const LOADING := "Opening Starfall…"
const SAFE := 24.
var button := "Enter"
var loading := false
var _invite := Label.new()
var _hint := Label.new()
var _world := Label.new()
var _story := Label.new()
var _name := Label.new()
var _badge := Label.new()
var _centre:Vector2
var _scale := 1.
var _pill := Rect2()
var _button := Rect2()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_make_label(_name,TITLE,LIGHT,true)
	_make_label(_world,PROMISE,LIGHT,true)
	_make_label(_story,OPTIONAL,MINT)
	_make_label(_invite,START,LIGHT)
	_make_label(_badge,button,LIGHT)
	_make_label(_hint,"",LIGHT)
	resized.connect(_layout)
	Settings.high_contrast_changed.connect(_layout.unbind(1))
	_layout()

func _make_label(label:Label,words:String,colour:Color,serif:=false) -> void:
	add_child(label)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if serif:
		label.add_theme_font_override("font",SERIF)
	label.add_theme_color_override("font_color",colour)
	label.add_theme_color_override("font_shadow_color",Color("160c2aef"))
	label.add_theme_constant_override("shadow_offset_y",2)
	label.add_theme_constant_override("shadow_offset_x",0)
	label.add_theme_constant_override("shadow_outline_size",4)

func _position(label:Label,x:float,y:float,height:float) -> void:
	var pixels := roundi(height*_scale)
	label.add_theme_font_size_override("font_size",pixels)
	label.reset_size()
	label.position = (_centre+Vector2(x,y)*_scale-label.size*.5).round()

func device(key:String) -> void:
	if button!=key and not loading:
		button = key
		_layout()

func wait_for_room() -> void:
	loading = true
	show()
	_layout()

func _layout() -> void:
	var narrow := size.x/size.y<1.28
	_scale = minf(minf((size.y-SAFE*2.)/HEIGHT,(size.x-SAFE*2.)/WIDTH),1.22)
	_centre = Vector2(size.x*.5 if narrow or loading else maxf(WIDTH*_scale*.5+SAFE,size.x*.242),size.y*.504)
	_name.add_theme_constant_override("outline_size",roundi(3.*_scale))
	_name.add_theme_color_override("font_outline_color",EDGE)
	_name.add_theme_color_override("font_shadow_color",Color("110723f0"))
	_name.add_theme_constant_override("shadow_offset_y",roundi(5.*_scale))
	_name.add_theme_constant_override("shadow_outline_size",roundi(8.*_scale))
	_position(_name,0.,-76.,96.)
	_position(_world,0.,23.,25.)
	_position(_story,0.,63.,19.)
	_badge.visible = not loading
	_badge.text = button
	_hint.text = ""
	if not loading:
		match button:
			"Enter": _hint.text = "Space or click"
			"Click": _hint.text = "Enter or Space"
			_: _hint.text = "Enter, Space or click"
	_invite.text = LOADING if loading else START
	var controller := button in ["A","×"]
	var key_width := 36. if controller else 65.
	_pill = Rect2(_centre+Vector2(-124.,131.)*_scale,Vector2(248.,60.)*_scale)
	_button = Rect2(_pill.position+Vector2(15.,12.)*_scale,Vector2(key_width,36.)*_scale)
	_position(_badge,-109.+key_width*.5,161.,21. if controller else 16.)
	_position(_invite,0. if loading else (key_width*.50+7.),161.,21.)
	_position(_hint,0.,222.,16.)
	queue_redraw()

func _star(at:Vector2,radius:float,tint:Color,points:=4) -> void:
	var path := PackedVector2Array()
	for i in points*2:
		var r := .29 if i%2 else (.65 if points==8 and i%4 else 1.)
		path.append(at+Vector2.UP.rotated(i*PI/points)*radius*r)
	draw_colored_polygon(path,tint)
	path.append(path[0])
	draw_polyline(path,tint,1.,true)

func _panel(rect:Rect2,fill:Color,border:Color,radius:float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2 if Settings.high_contrast else 1)
	style.set_corner_radius_all(roundi(radius*_scale))
	style.shadow_size = roundi(7.*_scale)
	style.shadow_color = Color("120e2768")
	draw_style_box(style,rect)

func _shade() -> void:
	# Keep the sun, the walker and the mill clear of the dark side.
	var alpha := .96 if Settings.high_contrast or loading else .81
	if _centre.x>=size.x*.48:
		draw_rect(Rect2(Vector2.ZERO,size),Color(SKY,alpha*.84))
		return
	var edge := _centre.x+WIDTH*.24*_scale
	var end := maxf(edge+1.,_centre.x+WIDTH*.83*_scale)
	draw_rect(Rect2(0,0,edge,size.y),Color(SKY,alpha))
	draw_polygon(PackedVector2Array([Vector2(edge,0),Vector2(end,0),Vector2(end,size.y),Vector2(edge,size.y)]),
			PackedColorArray([Color(SKY,alpha),Color(SKY,0.),Color(SKY,0.),Color(SKY,alpha)]))

func _draw() -> void:
	_shade()
	var star := _centre+Vector2(-12.,-173.)*_scale
	for i in 3:
		var from := star+Vector2(10.,i*6.-16.)*_scale
		var to := star+Vector2(115.-i*13.,-56.+i*10.)*_scale
		var base := from+Vector2(3.,(8.-i*2.)*_scale)
		draw_colored_polygon(PackedVector2Array([from,to,base]),[Color("ed967b"),GOLD,LIGHT][i])
	_star(star,34.*_scale,GOLD,8)
	_star(star,19.*_scale,LIGHT)
	_star(star+Vector2(-54.,-23.)*_scale,6.*_scale,MINT)
	_star(star+Vector2(62.,-.5)*_scale,5.*_scale,MINT)
	_star(star+Vector2(100.,-12.)*_scale,2.*_scale,LIGHT)
	for side in [-1.,1.]:
		var line := Vector2(side,0.)*_scale
		var centre := _centre+Vector2.UP*11.*_scale
		draw_line(centre+line*14.,centre+line*153.,Color(GOLD,.79),1.,true)
		_star(centre+line*159.,3.*_scale,GOLD)
	_star(_centre+Vector2.UP*11.*_scale,6.*_scale,GOLD)
	_panel(_pill,Color(INK,.96),GOLD,30.)
	if not loading:
		var pad := button in ["A","×"]
		_panel(_button,Color("11605e") if pad else Color("342945"),MINT if pad else Color("cc945a"),18. if pad else 7.)
