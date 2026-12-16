extends CanvasLayer
const INTRO_TIME := 8.0
const HELP := "WASD   Walk     Shift   Run     Mouse   Look     Wheel   Zoom     E   Interact     F11   Fullscreen     Esc   Cursor"
const PAD_HELP := "Left stick   Move     Right stick   Look     B   Run     A   Interact     LB   Zoom out     RB   Zoom in     R3   Recenter"
const STICK_THRESHOLD := .20
const MOUSE_THRESHOLD := 2.0
const MARGIN := 20
var bar := PanelContainer.new()
var text := Label.new()
var pinned := false
var intro := true
var using_pad := false
var pad_seen := false

func build() -> void:
	var dock := CenterContainer.new()
	add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_top = -82
	dock.offset_bottom = -MARGIN
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(bar)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("180f29e8")
	style.border_color = Color("c28b53")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	bar.add_theme_stylebox_override("panel",style)
	bar.add_child(text)
	text.add_theme_font_size_override("font_size",15)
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

func update_hint(seated: bool, near: bool, action := "") -> void:
	var message := ""
	var guide := PAD_HELP if using_pad else HELP
	var interact := "A    " if using_pad else "E    "
	if pinned:
		message = guide
	elif seated:
		message = interact+"Stand up"
	elif action:
		message = interact+action+("" if using_pad else "      ·      F1   Controls")
	elif near:
		message = interact+"Sit down"
	elif intro:
		message = guide
	elif not using_pad and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		message = "Click to look around     ·     F1   Controls"
	bar.visible = not message.is_empty()
	if text.text != message:
		text.text = message
