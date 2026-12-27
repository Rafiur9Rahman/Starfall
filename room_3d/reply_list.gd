extends RefCounted
## The buttons remain live for the entire page. Only their layout changes
## when the camera, interface scale or control scheme changes.
const PLUM := Color("1a142b")
const SELECTED := Color("ffedc2")
const BORDER := Color("ad7448")
const GREEN := Color("21694c")
const DISABLED := Color("b9afbf")
const TOP := 6
const LEFT := 47
const RIGHT := 12
const BADGE := 25
const SCROLLBAR := 18.
const WIDTH := 298.
const MAX_WIDTH := 486.
const SMALL_WIDTH := 254.
const ROW_HEIGHT := 47.
const SMALL_ROW := 41.
const PIXELS := 18
const COMPACT := 16
const WRAP := TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
var hud
var sheet := PanelContainer.new()
var scroll := ScrollContainer.new()
var actions := HBoxContainer.new()
var _small := false
var _longest := SMALL_ROW

func build(owner_hud) -> void:
	hud = owner_hud
	hud.panel.add_child(hud.replies)
	hud.replies.add_theme_constant_override("separation",6)
	hud.replies.add_child(sheet)
	sheet.add_theme_stylebox_override("panel",hud._frame(PLUM,BORDER,TOP,TOP,13))
	sheet.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.add_child(hud.options)
	hud.options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.options.add_theme_constant_override("separation",0)
	hud.replies.add_child(actions)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation",9)
	for button in [hud.cancel,hud.shop]:
		actions.add_child(button)
		_style(button,true)
	hud.cancel.pressed.connect(func():hud.chosen.emit(""))
	hud.shop.pressed.connect(hud.shop_requested.emit)
	Settings.high_contrast_changed.connect(_contrast)
	_contrast(Settings.high_contrast)

func _contrast(enabled:bool) -> void:
	var frame := sheet.get_theme_stylebox("panel") as StyleBoxFlat
	frame.border_color = hud.GOLD if enabled else BORDER
	frame.set_border_width_all(2 if enabled else 1)
	for button in [hud.cancel,hud.shop]+hud.choices:
		_focus_style(button,enabled)

func _focus_style(button:Button,enabled:bool) -> void:
	var small:bool = button==hud.cancel or button==hud.shop
	var box := button.get_theme_stylebox("focus") as StyleBoxFlat
	box.set_border_width_all(2 if enabled else 1 if small else 0)
	box.border_color = Color.WHITE if enabled else BORDER

func _style(button:Button,small:=false) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size",16 if small else PIXELS)
	button.add_theme_color_override("font_color",hud.PAPER)
	button.add_theme_color_override("font_focus_color",PLUM)
	button.add_theme_color_override("font_hover_color",PLUM)
	button.add_theme_color_override("font_pressed_color",PLUM)
	button.add_theme_color_override("font_disabled_color",DISABLED)
	button.custom_minimum_size.y = 37. if small else ROW_HEIGHT
	if not small:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.clip_text = true
		button.gui_input.connect(_point.bind(button))
	for state in ["normal","hover","pressed","focus","disabled"]:
		var lit:bool = state in ["hover","focus","pressed"]
		var fill:Color = SELECTED if lit else (PLUM if small else Color.TRANSPARENT)
		var box:StyleBoxFlat = hud._frame(fill,BORDER if small else fill,15,5,12 if small else 8)
		if not small:
			box.content_margin_left = LEFT
			box.content_margin_right = RIGHT
			box.shadow_size = 0
			box.set_border_width_all(0)
		button.add_theme_stylebox_override(state,box)
	_focus_style(button,Settings.high_contrast)

func _point(event:InputEvent,button:Button) -> void:
	# Opening a page under a stationary pointer must not steal pad focus.
	if event is InputEventMouseMotion and not button.disabled and not button.has_focus() and (
			event.screen_relative.length()>hud.Hints.MOUSE_THRESHOLD or not hud._pad and event.relative!=Vector2.ZERO):
		button.grab_focus()

func badge(button:Button,index:int) -> void:
	var label := button.get_node("Shortcut") as Label
	var active := button.has_focus()
	# A parked pointer can still hover the old answer after pressing Down.
	# Only the actual selection gets the cream fill and dark lettering.
	button.add_theme_stylebox_override("hover",button.get_theme_stylebox("focus" if active else "normal"))
	button.add_theme_color_override("font_hover_color",PLUM if active else hud.PAPER)
	if index>=9 and not hud._pad:
		label.text = "↵"
		label.visible = active
	else:
		label.text = "A" if hud._pad else str(index+1)
		label.visible = not hud._pad or active
	var box := label.get_theme_stylebox("normal") as StyleBoxFlat
	box.bg_color = GREEN if active else Color("554360")
	label.modulate.a = .63 if button.disabled else 1.
	if active and scroll.is_visible_in_tree():
		scroll.ensure_control_visible(button)

func _choice(option:Array) -> void:
	var button := Button.new()
	hud.options.add_child(button)
	button.text = option[1]
	_style(button)
	button.disabled = option.size()>=3 and not option[2]
	if button.disabled:
		button.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
	button.set_meta("action",option[0])
	button.pressed.connect(hud.chosen.emit.bind(option[0]))
	var mark := Label.new()
	mark.name = "Shortcut"
	hud._label(button,mark,16,hud.PAPER)
	mark.anchor_top = .5
	mark.anchor_bottom = .5
	mark.offset_left = (LEFT-BADGE)*.5
	mark.offset_right = mark.offset_left+BADGE
	mark.offset_top = -BADGE*.5
	mark.offset_bottom = BADGE*.5
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var circle := StyleBoxFlat.new()
	circle.set_corner_radius_all(13)
	circle.corner_detail = 10
	mark.add_theme_stylebox_override("normal",circle)
	button.focus_entered.connect(badge.bind(button,hud.choices.size()))
	button.focus_exited.connect(badge.bind(button,hud.choices.size()))
	hud.choices.append(button)

func set_options(choices:Array) -> void:
	hud.choices.clear()
	for child in hud.options.get_children():
		hud.options.remove_child(child)
		child.queue_free()
	for option in choices:
		_choice(option)
	sheet.visible = not choices.is_empty()
	hud.options.visible = sheet.visible
	scroll.scroll_vertical = 0
	hud.panel.show()
	var enabled:Array = hud.choices.filter(func(b):return not b.disabled)
	if enabled.is_empty():
		hud.cancel.grab_focus()
		return
	for i in enabled.size():
		var button:Button = enabled[i]
		button.focus_neighbor_top = button.get_path_to(enabled[i-1])
		button.focus_neighbor_bottom = button.get_path_to(enabled[(i+1)%enabled.size()])
	enabled.front().grab_focus()

func preferred(view:Vector2) -> float:
	_small = view.x<1024. or view.y<600.
	var width := SMALL_WIDTH if _small else WIDTH
	var px := COMPACT if _small else PIXELS
	var font := sheet.get_theme_default_font()
	for button:Button in hud.choices:
		var natural := font.get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		width = maxf(width,natural+LEFT+RIGHT+2.*TOP+3.)
	return ceilf(minf(width,minf(MAX_WIDTH,view.x*.43)))

func _rows(width:float) -> float:
	var total := 0.
	_longest = SMALL_ROW
	var px := COMPACT if _small else PIXELS
	var font := sheet.get_theme_default_font()
	for button:Button in hud.choices:
		var words := font.get_multiline_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,
				width-LEFT-RIGHT-3.,px,-1,WRAP)
		var height := maxf(SMALL_ROW if _small else ROW_HEIGHT,ceilf(words.y)+13.)
		button.add_theme_font_size_override("font_size",px)
		button.custom_minimum_size.y = height
		_longest = maxf(_longest,height)
		total += height
	return total

func fit(width:float,limit:float) -> void:
	var action_height := maxf(37.,actions.get_combined_minimum_size().y)
	var height := action_height
	width = maxf(ceilf(actions.get_combined_minimum_size().x),floorf(width))
	if sheet.visible:
		height += 2*TOP+6.
		var natural := _rows(width-2*TOP)
		var available := maxf(SMALL_ROW,floorf(limit-height))
		# A scrollbar left over from a narrower page can make a short
		# reply wrap and keep the scrollbar alive indefinitely. Decide
		# from the full width before measuring a genuinely scrolling list.
		if natural>available:
			scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
			natural = _rows(width-2*TOP-maxf(SCROLLBAR,scroll.get_v_scroll_bar().get_combined_minimum_size().x))
		else:
			scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
			scroll.scroll_vertical = 0
		# Keep a whole wrapped answer visible even in a very tight shot.
		scroll.custom_minimum_size.y = minf(maxf(available,_longest),natural)
		height += scroll.custom_minimum_size.y
	hud.panel.size = Vector2(width,height)
	# A page can begin with several unaffordable options. Once the
	# containers settle, reveal the actual selection rather than row one.
	var tree := sheet.get_tree()
	if not tree.process_frame.is_connected(_after_layout):
		tree.process_frame.connect(_after_layout,CONNECT_ONE_SHOT)

func _after_layout() -> void:
	if not is_instance_valid(sheet) or not sheet.is_visible_in_tree():
		return
	var focus := sheet.get_viewport().gui_get_focus_owner()
	if focus in hud.choices:
		scroll.ensure_control_visible(focus)
