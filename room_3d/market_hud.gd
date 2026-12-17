extends CanvasLayer
## Local 3D HUD. Currency, journal and conversation all read the same story.
const Story := preload("res://room_3d/market_story.gd")
const Minimap := preload("res://room_3d/minimap.gd")
const SERIF := preload("res://data/theme/shop_serif.tres")
const PAPER := Color("fff1cf")
const GOLD := Color("ffcf78")
const MINT := Color("90e4d0")
const INK := Color("19132af5")
const BORDER := Color("ad7448")
const EDGE := 19
const TALK_WIDTH := 856
const NOTICE_TIME := 3.4
const SUNRISE_HOUR := 6.0
const SUNSET_HOUR := 18.0
const MINUTES_PER_HOUR := 60
const MINUTE_ROUNDOFF := 1e-9
const WEATHER_ICON_SIZE := 26
const CLOCK_WIDTH := 52
const WEATHER_WIDTH := 54

signal chosen(action: String)
signal shop_requested
var location := Label.new()
var top := PanelContainer.new()
var goal := Label.new()
var balance := Label.new()
var compass := Control.new()
var minimap := Minimap.new()
var distance := Label.new()
var panel := PanelContainer.new()
var nameplate := Label.new()
var role := Label.new()
var speech := Label.new()
var options := HBoxContainer.new()
var toast := Label.new()
var toast_time := 0.0
var direction := 0.0
var guiding := false
var choices: Array[Button] = []
var cancel := Button.new()
var shop := Button.new()
var coin_icon := Control.new()
var day_label := Label.new()
var clock_label := Label.new()
var weather_label := Label.new()
var weather_icon := Control.new()
var _night := false
var fade := ColorRect.new()

func _frame(bg: Color, border: Color, margin: int, height: int, radius := 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(1)
	box.content_margin_left = margin
	box.content_margin_right = margin
	box.content_margin_top = height
	box.content_margin_bottom = height
	box.shadow_color = Color("0c061943")
	box.shadow_size = 5
	box.shadow_offset = Vector2(0,3)
	return box

func _panel(parent: Node, node: PanelContainer, horizontal: int, vertical: int) -> void:
	parent.add_child(node)
	node.add_theme_stylebox_override("panel",_frame(INK,BORDER,horizontal,vertical))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _label(parent: Control, node: Label, size: int, tint: Color, serif := false) -> void:
	parent.add_child(node)
	node.add_theme_color_override("font_color",tint)
	node.add_theme_font_size_override("font_size",size)
	if serif:
		node.add_theme_font_override("font",SERIF)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func build() -> void:
	layer = 4
	_panel(self,top,14,9)
	top.position = Vector2(EDGE,EDGE)
	var row := HBoxContainer.new()
	top.add_child(row)
	row.add_theme_constant_override("separation",12)
	row.add_child(compass)
	compass.custom_minimum_size = Vector2(43,44)
	compass.draw.connect(_compass)
	var stack := VBoxContainer.new()
	row.add_child(stack)
	stack.add_theme_constant_override("separation",0)
	_label(stack,location,19,GOLD,true)
	_label(stack,goal,15,PAPER)
	_label(row,distance,15,MINT)
	add_child(minimap)
	minimap.build(EDGE)
	var wallet := PanelContainer.new()
	_panel(self,wallet,15,9)
	wallet.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	wallet.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	wallet.offset_right = -EDGE
	wallet.offset_left = -EDGE
	wallet.offset_top = EDGE
	var money := HBoxContainer.new()
	wallet.add_child(money)
	money.add_theme_constant_override("separation",9)
	_label(money,day_label,15,MINT)
	_label(money,clock_label,17,PAPER)
	# Keep the day and clock still when Cloudy changes to Rain.
	clock_label.custom_minimum_size.x = CLOCK_WIDTH
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	money.add_child(weather_icon)
	weather_icon.custom_minimum_size = Vector2.ONE*WEATHER_ICON_SIZE
	weather_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather_icon.draw.connect(_weather_symbol)
	_label(money,weather_label,15,PAPER)
	weather_label.custom_minimum_size.x = WEATHER_WIDTH
	var rule := ColorRect.new()
	money.add_child(rule)
	rule.custom_minimum_size = Vector2(1,20)
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.color = BORDER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	money.add_child(coin_icon)
	coin_icon.custom_minimum_size = Vector2(28,28)
	coin_icon.draw.connect(_coin)
	_label(money,balance,20,GOLD,true)
	var bag_hint := Label.new()
	_label(money,bag_hint,14,MINT)
	bag_hint.text = "   I / Y   Bag"
	var notices := CenterContainer.new()
	add_child(notices)
	notices.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	notices.offset_bottom = -95
	notices.offset_top = -144
	notices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(notices,toast,17,PAPER)
	toast.add_theme_stylebox_override("normal",_frame(INK,BORDER,20,9))
	toast.hide()
	_dialogue()
	fade.color = Color("130d22")
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.hide()

func set_world_time(day: int, hour: float, weather: String) -> void:
	day_label.text = "Day %d"%day
	# Exact minutes can land just below the tick when converted to fractional hours.
	var minutes := (hour-floorf(hour))*MINUTES_PER_HOUR
	var minute := mini(floori(minutes+MINUTE_ROUNDOFF),MINUTES_PER_HOUR-1)
	clock_label.text = "%02d:%02d"%[floori(hour),minute]
	var at_night := hour < SUNRISE_HOUR or hour >= SUNSET_HOUR
	if weather_label.text != weather or _night != at_night:
		weather_label.text = weather
		_night = at_night
		weather_icon.queue_redraw()

func _weather_symbol() -> void:
	var icon := weather_icon
	var c := icon.size*.5
	var rain := weather_label.text == "Rain"
	if rain or weather_label.text == "Cloudy":
		var base := c+Vector2(0,-2 if rain else 2)
		icon.draw_rect(Rect2(base+Vector2(-7,0),Vector2(14,5)),PAPER)
		icon.draw_circle(base+Vector2(-7,0),5,PAPER,true,-1,true)
		icon.draw_circle(base+Vector2(0,-3),7,PAPER,true,-1,true)
		icon.draw_circle(base+Vector2(7,0),5,PAPER,true,-1,true)
		if rain:
			for x in [-6,0,6]:
				icon.draw_line(base+Vector2(x+1,7),base+Vector2(x-1,11),MINT,2,true)
	elif _night:
		icon.draw_circle(c,10,PAPER,true,-1,true)
		icon.draw_circle(c+Vector2(4,-4),9,INK,true,-1,true)
		_spark(icon,c+Vector2(7,-6),4,GOLD)
	else:
		icon.draw_circle(c,6,GOLD,true,-1,true)
		for i in 8:
			var ray := Vector2.UP.rotated(i*TAU/8.)
			icon.draw_line(c+ray*8,c+ray*12,GOLD,2,true)

func _spark(icon: Control, centre: Vector2, radius: float, shade: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(centre+Vector2.UP.rotated(i*TAU/8.)*radius*(.36 if i%2 else 1.0))
	icon.draw_colored_polygon(points,shade)

func _coin() -> void:
	var c := coin_icon.size*.5
	coin_icon.draw_circle(c+Vector2.DOWN,13,Color("a34f27"))
	coin_icon.draw_circle(c,12.5,Color("ffe792"))
	coin_icon.draw_circle(c,10.5,Color("c36a21"))
	coin_icon.draw_circle(c,8.5,Color("ef9c29"))
	_spark(coin_icon,c,8,Color("fff4b7"))

func _compass() -> void:
	var c := compass.size*.5
	compass.draw_circle(c,18,Color("31264d"))
	compass.draw_arc(c,18,0,TAU,48,GOLD,1.3,true)
	for i in 8:
		var spoke := Vector2.UP.rotated(i*TAU/8.)
		compass.draw_line(c+spoke*16,c+spoke*(21 if i%2==0 else 18),GOLD,1.5,true)
	if not guiding:
		_spark(compass,c,12,GOLD)
		return
	var tip := Vector2.UP.rotated(direction)
	var wing := tip.orthogonal()
	compass.draw_colored_polygon(PackedVector2Array([c+tip*14,c-tip*9-wing*7,c-tip*5,c-tip*9+wing*7]),MINT)

func _button(button: Button, msg: String, small := false) -> void:
	button.text = msg
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size",15 if small else 16)
	button.add_theme_color_override("font_color",PAPER)
	button.add_theme_color_override("font_focus_color",GOLD)
	button.add_theme_color_override("font_hover_color",GOLD)
	button.add_theme_color_override("font_disabled_color",Color("988e9f"))
	for state in ["normal","hover","pressed","focus","disabled"]:
		var lit: bool = state in ["hover","focus","pressed"]
		var bg := Color("403152") if lit else Color("29223d")
		if state=="focus":
			bg = Color.TRANSPARENT
		var box := _frame(bg,GOLD if lit else Color("664866"),10,6 if small else 11,7)
		box.shadow_size = 0
		button.add_theme_stylebox_override(state,box)

func _dialogue() -> void:
	var dock := VBoxContainer.new()
	add_child(dock)
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dock.offset_bottom = -32
	dock.alignment = BoxContainer.ALIGNMENT_END
	_panel(dock,panel,24,18)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.custom_minimum_size.x = TALK_WIDTH
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	rows.add_theme_constant_override("separation",11)
	var title := HBoxContainer.new()
	rows.add_child(title)
	title.add_theme_constant_override("separation",14)
	_label(title,nameplate,26,GOLD,true)
	_label(title,role,16,MINT)
	role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(shop)
	_button(shop,"Shop   I / Y",true)
	shop.pressed.connect(shop_requested.emit)
	title.add_child(cancel)
	_button(cancel,"Leave   Esc",true)
	cancel.pressed.connect(func(): chosen.emit(""))
	_label(rows,speech,19,PAPER)
	speech.custom_minimum_size.x = TALK_WIDTH-48
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_constant_override("line_spacing",4)
	rows.add_child(options)
	options.add_theme_constant_override("separation",10)
	panel.hide()

func show_page(who: String, page: Dictionary) -> void:
	minimap.hide()
	nameplate.text = Story.NAMES[who]
	role.text = Story.ROLES[who]
	shop.visible = who in [Story.MARA,Story.TOMA]
	speech.text = page.line
	choices.clear()
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()
	var i := 0
	for choice in page.options:
		i += 1
		var button := Button.new()
		options.add_child(button)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_button(button,"%d    %s"%[i,choice[1]])
		button.disabled = choice.size()>=3 and not choice[2]
		button.set_meta("action",choice[0])
		button.pressed.connect(chosen.emit.bind(choice[0]))
		choices.append(button)
	options.visible = not choices.is_empty()
	cancel.text = "Leave   Esc" if options.visible else "Close   E"
	toast.hide()
	panel.show()
	cancel.grab_focus()
	for choice in choices:
		if not choice.disabled:
			choice.grab_focus()
			break

func key(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		chosen.emit("")
	elif event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		var i: int = event.keycode-KEY_1
		if i<choices.size() and not choices[i].disabled:
			chosen.emit(choices[i].get_meta("action"))
	elif event.is_action_pressed("interact"):
		var current := get_viewport().gui_get_focus_owner()
		if current in choices:
			chosen.emit(current.get_meta("action"))
		else:
			chosen.emit("")

func guide(room) -> void:
	var outside: bool = room.outside
	var town = room.town
	var indoor: Array = []
	if room.shop_id:
		indoor = room.shops.guide(room)
	elif room.in_tavern:
		indoor = room.tavern.guide(room.story)
	elif room.in_guild:
		indoor = room.guild.guide(room.story)
	elif not outside:
		indoor = room.lodge.guide(room.story,room.actor.position)
	var place: String = town.district() if outside else indoor[0]
	var mission: String = room.story.objective() if outside else indoor[1]
	if outside and town.target=="toma" and town.schedule.indoors:
		mission = "Toma is inside The Starling"
	var waypoint := Vector2.INF
	if outside and town.north.route:
		waypoint = town.north.waypoint(room.actor.position)
		if waypoint.is_finite():
			mission = town.north.mission()
	var by_door: bool = room.passage.opening and room.passage.in_reach(room)
	if by_door:
		mission = "Walk through to the lodge" if outside else "Walk through to Lantern Market"
	if location.text != place or goal.text != mission:
		location.text = place
		goal.text = mission
		top.reset_size()
	var destination: String = town.target if outside else "door"
	if outside and by_door:
		destination = "door"
		waypoint = Vector2.INF
	elif waypoint.is_finite():
		destination = town.north.route
	minimap.visible = outside and not panel.visible
	if minimap.visible:
		minimap.follow(town,room.actor,room.orbit.yaw,destination,waypoint)
	guiding = not destination.is_empty()
	distance.visible = guiding
	if guiding:
		var point: Vector3
		if waypoint.is_finite():
			point = Vector3(waypoint.x,0,waypoint.y)
		else:
			point = town.marker(destination) if outside else indoor[2]
		var delta: Vector3 = (point-room.actor.position).rotated(Vector3.UP,-room.orbit.yaw)
		distance.text = "%d m"%ceili(delta.length())
		direction = atan2(delta.x,-delta.z)
	compass.queue_redraw()

func notify(message: String) -> void:
	toast.text = message
	toast.reset_size()
	toast.show()
	toast_time = NOTICE_TIME

func _process(delta: float) -> void:
	if toast.visible:
		toast_time -= delta
		if toast_time <= 0:
			toast.hide()

func reveal() -> void:
	if Settings.reduced_motion:
		return
	fade.show()
	fade.modulate.a = 1
	var tween := create_tween()
	tween.tween_property(fade,"modulate:a",0.,.3)
	tween.tween_callback(fade.hide)
