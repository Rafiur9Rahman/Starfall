extends CanvasLayer
const INTRO_TIME := 8.0
const HELP := "WASD Move    Shift Run    Mouse Look    Wheel Zoom    E Interact    F11 Fullscreen    Esc Cursor"
const PAD_HELP := "Left stick Move    Right stick Look    B Run    A Interact    LB / RB Zoom    R3 Recenter"
const STICK_THRESHOLD := .20
const MOUSE_THRESHOLD := 2.0
const MARGIN := 22
const PROMPT_HEIGHT := 62
const TEXT_SIZE := 18
const MAP_RESERVE := 212
const BADGE_SIZE := 28
signal device_changed(gamepad: bool)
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
	var dock := CenterContainer.new()
	add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_top = -MARGIN-PROMPT_HEIGHT
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock.offset_bottom = -MARGIN
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(bar)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1c182ef7")
	style.border_color = Color("c28b53")
	style.set_border_width_all(1)
	style.set_corner_radius_all(13)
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

func _fit() -> void:
	fit_line(text,2)

func update_hint(seated: bool, near: bool, action := "") -> void:
	var message := ""
	var guide := PAD_HELP if using_pad else HELP
	keycap.visible = not pinned and (seated or near or not action.is_empty())
	if keycap.visible:
		keycap.text = "A" if using_pad else "E"
	if pinned:
		message = guide
	elif seated:
		message = "Stand up" if not action else (action if action.begins_with("Cancel ") else "Stand up    ·    "+action)
	elif action:
		message = action.replace("I / Y","Y" if using_pad else "I")
	elif near:
		message = "Sit down"
	elif intro:
		message = guide
	elif not using_pad and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		message = "Click to look around     ·     F1   Controls"
	bar.visible = not message.is_empty()
	if text.text != message:
		text.text = message
		_fit()
