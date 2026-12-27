extends Control
## A local reading panel, available from either menu. Nothing here reads
## a character or a Party record, or changes the clock, story or objectives.
signal closed
signal navigation_changed

enum Leaf { WELCOME, CREATOR, TOGETHER }
const SERIF := preload("res://data/theme/shop_serif.tres")
const INK := Color("2d1e35")
const TEAL := Color("115958")
const BROWN := Color("80502f")
const BRASS := Color("bd8351")
const CREAM := Color("fff0cb")
const PLUM := Color("201731")
const WELCOME := "Welcome to Starfall"
const OPTIONAL := "The main story is entirely optional."
const STILL := "The full story is still in development."
const LIFE := "Make a home, open a shop, explore the Underways or spend an evening with friends."
const PACE := "When it’s ready, follow it at your own pace, set it aside or leave it untouched."
const CREATOR := "From the creator"
const NOTE := "I imagined a world where my friends and I could lead different lives and still meet for supper. This is my first version of Starfall. I designed and playtested it, and used AI to help build it in Godot."
const MORE := "We’re working on more places to explore, people to meet and ways to play."
const EARLY := "Some buildings are closed and conversations can be brief. You may notice rough animations, bugs or slowdowns. Updates may affect saves."
const TOGETHER := "Playing together"
const PLAY := "Play solo or share a town with up to three friends. Solo saves stay separate."
const NETWORK := "Everyone needs the same game version and a trusted network. Use the same LAN, or an already connected private network for different households."
const HOST := "Choose Host a game. Open the game menu with F2 or Start and share the private host address with your friends."
const JOIN := "Friends choose Join a game and enter that address. Choose Other host to change it."
const RETURN := "The host keeps the game open and saves the shared world. When the host stops, the world pauses. Next time, the host chooses Continue hosting. Friends use Rejoin last host with the same profiles."
const PRIVATE := "There’s no public matchmaking or always-on server."
const HIDE := "Don’t show this again"
const MAX_WIDTH := 678.
const FOOT := 44.
const INSET := 32.
const TIGHT := 20.
const MIN_FONT := 15
const WRAP := TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE

var leaf := Leaf.WELCOME
var opt_out:Button
var read:Button
var author:Button
var previous:Button
var items:Array[Button] = []
var paragraphs:Array[Label] = []
var _area := Rect2()
var _modal := false
var _compact := false
var _error := false
var _inset := INSET
var _rules:Array[float] = []
var _numbered:Array[Vector2] = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	Settings.high_contrast_changed.connect(_contrast)

func _contrast(_enabled:bool) -> void:
	_compose()

func locate(space:Rect2,modal:bool) -> void:
	if space==_area and _modal==modal:
		return
	_area = space
	_modal = modal
	_compose()

func _lines(compact:bool) -> Array:
	if leaf==Leaf.TOGETHER:
		return [["title",TOGETHER],["lead",PLAY],["step",NETWORK],["step",HOST],
				["step",JOIN],["step",RETURN],["small",PRIVATE]]
	if leaf==Leaf.CREATOR:
		return [["title",CREATOR],["text",NOTE],["text",MORE],["lead",OPTIONAL],["text",STILL+" "+PACE]]
	var lines := [["title",WELCOME],["lead",OPTIONAL],["text",STILL+" "+LIFE]]
	if not compact:
		lines[2][1] += " "+PACE
		lines.append(["label",CREATOR])
		lines.append(["text",NOTE+" "+MORE])
	lines.append(["small",EARLY])
	return lines

func _specs(lines:Array,base:int,width:float,tight:bool) -> Array:
	var result := []
	var y := _inset
	for line in lines:
		var kind:String = line[0]
		var title := kind=="title"
		var serif := kind in ["title","lead","label"] and not (tight and leaf==Leaf.TOGETHER)
		var font:Font = SERIF if serif else get_theme_default_font()
		var pixels := base
		var colour := INK
		var before := 8. if tight else 12.
		var x := _inset
		var right := x
		match kind:
			"title":
				pixels += 7 if tight else 13
				before = 0.
				right += 38.
			"lead":
				pixels += 0 if tight else 3
				colour = TEAL
			"label":
				pixels += 1
				colour = BROWN
				before += 11.
			"step":
				x += 33.
			"small":
				pixels = maxi(MIN_FONT,base-2)
				colour = Color("584339")
				before += 3.
		var span := width-x-right
		if title:
			while font.get_string_size(line[1],HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>span and pixels>18:
				pixels -= 1
		var extent := font.get_multiline_string_size(line[1],HORIZONTAL_ALIGNMENT_LEFT,span-3.,pixels,-1,WRAP)
		y += ceilf(before)
		var height := ceilf(extent.y)+3.
		result.append({kind=kind,box=Rect2(x,y,span,height),text=line[1],font=font,px=pixels,
				tint=INK if Settings.high_contrast and colour!=TEAL else colour})
		y += height
	return result

func _compose() -> void:
	if not is_inside_tree() or not _area.has_area():
		return
	var focus := get_viewport().gui_get_focus_owner()
	var focused := items.find(focus)
	var width := floorf(minf(MAX_WIDTH,_area.size.x))
	var content:Array
	var bottom := 0.
	var footer := FOOT
	_compact = width<525. or _area.size.y<520.
	# Fit actual system font metrics. The small view keeps the invitation,
	# status and caveats in sight and gives the creator a dedicated page.
	for attempt in 2:
		_inset = TIGHT if _compact else INSET
		var lines := _lines(_compact)
		footer = FOOT + (FOOT+7. if _compact and leaf==Leaf.WELCOME else 0.)
		for px in range(18,MIN_FONT-1,-1):
			content = _specs(lines,px,width,_compact)
			bottom = content.back().box.end.y+_inset+footer+16.
			if bottom<=_area.size.y:
				break
		if bottom<=_area.size.y or _compact:
			break
		_compact = true
	_clear_page()
	size = Vector2(width,bottom)
	# Large font overrides can outgrow even the shorter text.
	scale = Vector2.ONE*minf(1.,_area.size.y/bottom)
	position = (_area.get_center()-size*scale*.5).round()
	for spec in content:
		_paragraph(spec)
	_actions()
	_links()
	if focused>=0:
		items[mini(focused,items.size()-1)].grab_focus()
	navigation_changed.emit()
	queue_redraw()

func _clear_page() -> void:
	for child in get_children():
		child.hide()
		child.queue_free()
	items.clear()
	paragraphs.clear()
	_rules.clear()
	_numbered.clear()
	read = null
	author = null
	previous = null
	opt_out = null

func _paragraph(spec:Dictionary) -> void:
	var label := Label.new()
	add_child(label)
	paragraphs.append(label)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	# Give the label its width before enabling wrapping. Otherwise its
	# first minimum height assumes only one letter fits on a line.
	label.size = spec.box.size
	label.text = spec.text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color",spec.tint)
	label.add_theme_font_override("font",spec.font)
	label.add_theme_font_size_override("font_size",spec.px)
	label.add_theme_constant_override("line_spacing",0)
	label.position = spec.box.position
	label.size = spec.box.size
	if spec.kind=="label":
		_rules.append(label.position.y-11.)
	if spec.kind=="step":
		_numbered.append(label.position+Vector2(-20,11))

func _style(fill:Color,edge:Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(10)
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_content_margin_all(3.)
	return box

func _action(words:String,rect:Rect2,action:Callable,check:=false) -> Button:
	var control := Button.new()
	add_child(control)
	control.text = words
	control.position = rect.position.round()
	control.size = rect.size.floor()
	control.toggle_mode = check
	control.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	control.add_theme_font_size_override("font_size",15 if _compact else 16)
	for style in ["normal","hover","pressed","hover_pressed","focus"]:
		var ring:bool = style=="focus"
		var warm:bool = style in ["hover","hover_pressed"]
		var edge := TEAL if ring else (Color("cfaa71") if check else PLUM)
		var fill := (Color("f9dfaa") if warm else Color("ffefcc")) if check else (TEAL if warm else PLUM)
		var box := _style(fill,edge)
		if ring:
			box.draw_center = false
			box.set_border_width_all(3)
			box.set_expand_margin_all(3.)
		control.add_theme_stylebox_override(style,box)
	for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		control.add_theme_color_override(state,INK if check else CREAM)
	control.gui_input.connect(_accept.bind(control))
	if check:
		control.button_pressed = Settings.welcome_hidden
		control.toggled.connect(action)
		control.draw.connect(_draw_check.bind(control))
		control.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in ["normal","hover","pressed","hover_pressed"]:
			control.get_theme_stylebox(state).content_margin_left = 43.
	else:
		control.pressed.connect(action)
	items.append(control)
	return control

func _accept(event:InputEvent,button:Button) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_A:
		button.accept_event()
		if button.toggle_mode:
			button.button_pressed = not button.button_pressed
		else:
			button.pressed.emit()

func _actions() -> void:
	const GAP := 10.
	const BACK := 86.
	const COOP := 184.
	var w := size.x-_inset*2.
	var y := size.y-_inset-FOOT
	var x := _inset
	if leaf!=Leaf.WELCOME:
		previous = _action("Back",Rect2(x,y,112,FOOT),back)
		return
	if _compact:
		var check_width := w-BACK-GAP if _modal else w
		opt_out = _action(HIDE,Rect2(x,y-FOOT-7,check_width,FOOT),_toggle,true)
		var half := floorf((w-GAP)*.5)
		author = _action("Creator’s note",Rect2(x,y,half,FOOT),_show.bind(Leaf.CREATOR))
		read = _action(TOGETHER,Rect2(x+half+GAP,y,half,FOOT),_show.bind(Leaf.TOGETHER))
		y -= FOOT+7
	else:
		var check_width := minf(265.,w-COOP-GAP-(BACK+GAP if _modal else 0.))
		opt_out = _action(HIDE,Rect2(x,y,check_width,FOOT),_toggle,true)
		read = _action(TOGETHER,Rect2(x+check_width+GAP,y,COOP,FOOT),_show.bind(Leaf.TOGETHER))
	if _modal:
		previous = _action("Back",Rect2(x+w-BACK,y,BACK,FOOT),back)
	_feedback()

func _draw_check(button:Button) -> void:
	var square := Rect2(13,floorf((button.size.y-20.)*.5),20,20)
	button.draw_rect(square,TEAL if button.button_pressed else CREAM)
	button.draw_rect(square,TEAL,false,2.)
	if button.button_pressed:
		var p := square.position
		button.draw_polyline(PackedVector2Array([p+Vector2(4,10),p+Vector2(8,14),p+Vector2(16,5)]),CREAM,2.5,true)

func _toggle(hidden:bool) -> void:
	_error = Settings.set_welcome_hidden(hidden)!=OK
	opt_out.set_pressed_no_signal(Settings.welcome_hidden)
	_feedback()

func _feedback() -> void:
	opt_out.text = "Couldn’t save setting" if _error else HIDE
	opt_out.tooltip_text = "Try again. The previous setting is still in use." if _error else "Keep About Starfall in both menus."
	opt_out.queue_redraw()

func _links() -> void:
	for i in items.size():
		var item := items[i]
		var prev := item.get_path_to(items[posmod(i-1,items.size())])
		var next := item.get_path_to(items[(i+1)%items.size()])
		item.focus_neighbor_left = prev
		item.focus_neighbor_top = prev
		item.focus_neighbor_right = next
		item.focus_neighbor_bottom = next
		if _modal:
			item.focus_previous = prev
			item.focus_next = next
	if author and _modal:
		opt_out.focus_neighbor_bottom = opt_out.get_path_to(author)
		opt_out.focus_neighbor_right = opt_out.get_path_to(previous)
		previous.focus_neighbor_left = previous.get_path_to(opt_out)
		previous.focus_neighbor_bottom = previous.get_path_to(read)
		read.focus_neighbor_top = read.get_path_to(previous)

func _show(target:Leaf) -> void:
	var old := leaf
	leaf = target
	_compose()
	if target!=Leaf.WELCOME:
		previous.grab_focus()
	elif old==Leaf.CREATOR and author:
		author.grab_focus()
	else:
		read.grab_focus()

func back() -> void:
	if leaf!=Leaf.WELCOME:
		_show(Leaf.WELCOME)
	else:
		closed.emit()

func _draw() -> void:
	var frame := _style(Color("fff1d2"),INK)
	frame.set_corner_radius_all(19)
	frame.set_border_width_all(2)
	frame.shadow_size = 12
	frame.shadow_offset = Vector2(1,6)
	frame.shadow_color = Color("10092168")
	draw_style_box(frame,Rect2(Vector2.ZERO,size))
	var inset := _style(Color.TRANSPARENT,BRASS)
	inset.set_corner_radius_all(14)
	draw_style_box(inset,Rect2(Vector2.ZERO,size).grow(-6.))
	for y in _rules:
		draw_line(Vector2(_inset,y),Vector2(size.x-_inset,y),Color("deb27a"))
	var centre := Vector2(size.x-_inset-15.,_inset+15.)
	var seal := PackedVector2Array()
	for i in 8:
		seal.append(centre+Vector2.UP.rotated(i*TAU/8.)*(4. if i%2 else 15.))
	draw_colored_polygon(seal,BRASS)
	draw_circle(centre,2.,CREAM,true,-1,true)
	for i in _numbered.size():
		var at := _numbered[i]
		draw_circle(at,12.,TEAL,true,-1,true)
		draw_string(get_theme_default_font(),at+Vector2(-12,5),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,24,15,CREAM)
