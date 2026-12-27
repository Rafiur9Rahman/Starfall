extends CanvasLayer
const INTRO_TIME := 8.0
# Nonbreaking spaces keep a key and its verb on the same line.
const HELP := "WASD\u00a0Move    Shift\u00a0Run    Mouse\u00a0Look    Wheel\u00a0Zoom    E\u00a0Interact    I\u00a0Item\u00a0Box    M\u00a0Map    F11\u00a0Fullscreen    Esc\u00a0Cursor"
const PAD_HELP := "Left\u00a0stick\u00a0Move    Right\u00a0stick\u00a0Look    B\u00a0Run    A\u00a0Interact    LB\u00a0/\u00a0RB\u00a0Zoom    R3\u00a0Recenter    Y\u00a0Item\u00a0Box    View\u00a0Map"
const STICK_THRESHOLD := .20
const MOUSE_THRESHOLD := 2.0
const MARGIN := 22
const PROMPT_HEIGHT := 51
const CLEARANCE := 10
const PAD_X := 34
const TEXT_SIZE := 18
const MAP_RESERVE := 212
const BADGE_SIZE := 28
signal device_changed(gamepad: bool)
var dock := CenterContainer.new()
var _left := Rect2()
var _right := Rect2()
var _party := Rect2()
var keycap := Label.new()
var bar := PanelContainer.new()
var text := Label.new()
var pinned := false
var intro := true
var using_pad := false:
	set(value):
		if value!=using_pad:
			using_pad = value
			device_changed.emit(value)
var pad_seen := false

func build() -> void:
	add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_top = -MARGIN-PROMPT_HEIGHT
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock.offset_bottom = -MARGIN
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(bar)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("19132af7")
	style.border_color = Color("ad7448")
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	style.shadow_size = 5
	style.shadow_color = Color("10091a55")
	bar.custom_minimum_size.y = PROMPT_HEIGHT
	style.content_margin_left = 12
	style.content_margin_right = 20
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	bar.add_theme_stylebox_override("panel",style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	bar.add_child(row)
	row.add_child(keycap)
	keycap.custom_minimum_size = Vector2.ONE*BADGE_SIZE
	keycap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keycap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	keycap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	keycap.add_theme_color_override("font_color",Color("211930"))
	keycap.add_theme_font_size_override("font_size",17)
	var badge := StyleBoxFlat.new()
	badge.bg_color = Color("ffe1ab")
	badge.set_corner_radius_all(BADGE_SIZE/2)
	badge.corner_detail = 8
	keycap.add_theme_stylebox_override("normal",badge)
	row.add_child(text)
	text.add_theme_font_size_override("font_size",TEXT_SIZE)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	get_viewport().size_changed.connect(_fit)
	text.add_theme_color_override("font_color",Color("ffebbc"))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	using_pad = not Input.get_connected_joypads().is_empty()
	pad_seen = using_pad
	update_hint(false,false)
	get_tree().create_timer(INTRO_TIME).timeout.connect(_end_intro)

func _input(event: InputEvent) -> void:
	# Ignore stick drift, cursor jitter and releases from the previous device.
	if event is InputEventJoypadMotion:
		if event.axis > JOY_AXIS_RIGHT_Y or absf(event.axis_value) < STICK_THRESHOLD:
			return
	elif event is InputEventJoypadButton:
		if not event.pressed:
			return
	else:
		if event is InputEventKey and event.pressed and event.keycode != KEY_F1:
			using_pad = false
		elif event is InputEventMouseButton and event.pressed:
			using_pad = false
		elif event is InputEventMouseMotion and event.screen_relative.length() > MOUSE_THRESHOLD:
			using_pad = false
		return
	using_pad = true
	# A controller connected after the intro still gets its controls guide.
	if not pad_seen and not intro and not pinned:
		intro = true
		get_tree().create_timer(INTRO_TIME).timeout.connect(_end_intro)
	pad_seen = true

func _end_intro() -> void:
	intro = false

func toggle() -> void:
	pinned = not (pinned or intro)
	intro = false

# Leave the map clear on both sides of a centred action or announcement.
static func fit_line(line: Label, padding: int) -> void:
	var font := line.get_theme_font("font")
	var width := font.get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,
			line.get_theme_font_size("font_size")).x
	line.custom_minimum_size.x = minf(ceilf(width)+padding,line.get_viewport_rect().size.x-2*MAP_RESERVE)

func reserve(left:Rect2,right:Rect2,party:Rect2) -> void:
	if _left==left and _right==right and _party==party:
		return
	_left = left
	_right = right
	_party = party
	if dock.is_inside_tree():
		_fit()

func _fit() -> void:
	if not dock.is_inside_tree():
		return
	if not _left.has_area():
		fit_line(text,2)
		return
	var screen := get_viewport().get_visible_rect().size
	var font := text.get_theme_font("font")
	var line := ceilf(font.get_string_size(text.text,HORIZONTAL_ALIGNMENT_LEFT,-1,TEXT_SIZE).x)+2.
	var padding := PAD_X+(BADGE_SIZE+12 if keycap.visible else 0)
	var band := Vector2(_left.end.x+CLEARANCE,_right.position.x-CLEARANCE)
	var bottom := screen.y-_right.end.y
	# The everyday Talk pill fits between the two panels. A long combined
	# action or the navigation guide gets a separate row clear of both.
	if line+padding>band.y-band.x:
		band = Vector2(MAP_RESERVE,screen.x-MAP_RESERVE)
		if _party.has_area():
			band.y = minf(band.y,_party.position.x-CLEARANCE)
		bottom = screen.y-minf(_left.position.y,_right.position.y)+CLEARANCE
	elif line+padding<=2.*minf(screen.x*.5-band.x,band.y-screen.x*.5):
		var margin := maxf(band.x,screen.x-band.y)
		band = Vector2(margin,screen.x-margin)
	var available := maxf(1.,floorf(band.y-band.x-padding))
	text.custom_minimum_size.x = minf(line,available)
	dock.offset_left = band.x
	dock.offset_right = band.y-screen.x
	dock.offset_top = -bottom-PROMPT_HEIGHT
	dock.offset_bottom = -bottom

func update_hint(seated: bool, near: bool, action := "") -> void:
	var message := ""
	var guide := PAD_HELP if using_pad else HELP
	var was_action := keycap.visible
	keycap.visible = not pinned and (seated or near or not action.is_empty())
	if keycap.visible:
		var cap := "A" if using_pad else "E"
		if keycap.text!=cap:
			keycap.text = cap
			var badge := keycap.get_theme_stylebox("normal") as StyleBoxFlat
			badge.bg_color = Color("247354") if using_pad else Color("ffe1ab")
			keycap.add_theme_color_override("font_color",Color("fff4dc") if using_pad else Color("211930"))
	if pinned:
		message = guide
	elif seated:
		message = "Stand up" if not action else (action if action.begins_with("Cancel ") else "Stand up    ·    "+action)
	elif action:
		message = action.replace("I / Y","Y" if using_pad else "I")
		if message.begins_with("Talk to "):
			var action_start := message.find("·")
			message = "Talk" if action_start<0 else "Talk   "+message.substr(action_start)
	elif near:
		message = "Sit down"
	elif intro:
		message = guide
	elif not using_pad and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		message = "Click to look around     ·     F1   Controls"
	bar.visible = not message.is_empty()
	if text.text != message or was_action!=keycap.visible:
		text.text = message
		_fit()
