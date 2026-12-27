extends CanvasLayer
## Local 3D HUD. Currency, journal and conversation all read the same story.
const Story := preload("res://room_3d/market_story.gd")
const Minimap := preload("res://room_3d/minimap.gd")
const RoadGuide := preload("res://room_3d/road_guide.gd")
const DANGER := Color("ffb483")
const SERIF := preload("res://data/theme/shop_serif.tres")
const PAPER := Color("fff1cf")
const GOLD := Color("ffcf78")
const MINT := Color("90e4d0")
const INK := Color("19132af5")
const BORDER := Color("ad7448")
const EDGE := 19
const Hints := preload("res://room_3d/hints.gd")
const TEXT_SIZE := 17
const SPEECH_SIZE := 23
const REPLY_SIZE := 20
const REPLY_RADIUS := 20
const CHOICE_GUTTER := 54
const BADGE_SIZE := 27
const COMPACT_VIEW := 1080
const PLACE_SIZE := 21
const COMPACT_PLACE := 17
const WALLET_GAP := 9
const NOTICE_TIME := 3.4
const SAVE_LAYER := 10 # Just above the map and payment sheets.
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
var _guide := RoadGuide.new()
const NORMAL_BALANCE := 20
const LONG_BALANCE := 15
const WIDE_MONEY := 100000000
var balance := Label.new()
var compass := Control.new()
var minimap := Minimap.new()
var floorplan := preload("res://room_3d/deep_chart.gd").new()
var distance := Label.new()
var panel := PanelContainer.new()
var cloth := preload("res://room_3d/apron_view.gd").new()
var sky_dial := preload("res://room_3d/star_wheel.gd").new()
var papers := preload("res://room_3d/notice_board.gd").new()
var replies := VBoxContainer.new()
var hearth := preload("res://room_3d/hearthside.gd").new()
var nameplate := Label.new()
var role := Label.new()
var speech := Label.new()
var options := VBoxContainer.new()
var wallet := PanelContainer.new()
var bag_hint := Label.new()
var coin_rule := ColorRect.new()
var _pad := false
var _cancel_label := ""
var save_warning := Label.new()
var toast := Label.new()
var toast_time := 0.0
var direction := 0.0
var guiding := false
var choices: Array[Button] = []
var cancel := Button.new()
var shop := Button.new()
var coin_icon := Control.new()
var food := preload("res://room_3d/food_meter.gd").new()
var day_label := Label.new()
var clock_label := Label.new()
var weather_label := Label.new()
var weather_icon := Control.new()
var _night := false
var fade := ColorRect.new()
var reveal_tween:Tween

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
	_label(stack,location,PLACE_SIZE,GOLD,true)
	_label(stack,goal,TEXT_SIZE,PAPER)
	_label(row,distance,TEXT_SIZE,MINT)
	add_child(minimap)
	minimap.build(EDGE)
	add_child(floorplan)
	floorplan.build(get_parent())
	var right := HBoxContainer.new()
	add_child(right)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	right.offset_right = -EDGE
	right.offset_top = EDGE
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.alignment = BoxContainer.ALIGNMENT_END
	_panel(right,wallet,15,9)
	var money := HBoxContainer.new()
	wallet.add_child(money)
	money.add_theme_constant_override("separation",WALLET_GAP)
	_label(money,day_label,TEXT_SIZE,MINT)
	_label(money,clock_label,17,PAPER)
	# Keep the day and clock still when Cloudy changes to Rain.
	clock_label.custom_minimum_size.x = CLOCK_WIDTH
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	money.add_child(weather_icon)
	weather_icon.custom_minimum_size = Vector2.ONE*WEATHER_ICON_SIZE
	weather_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather_icon.draw.connect(_weather_symbol)
	_label(money,weather_label,TEXT_SIZE,PAPER)
	weather_label.custom_minimum_size.x = WEATHER_WIDTH
	money.add_child(coin_rule)
	coin_rule.custom_minimum_size = Vector2(1,20)
	coin_rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_rule.color = BORDER
	coin_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	money.add_child(coin_icon)
	coin_icon.custom_minimum_size = Vector2(28,28)
	coin_icon.draw.connect(_coin)
	_label(money,balance,NORMAL_BALANCE,GOLD,true)
	_label(money,bag_hint,TEXT_SIZE,MINT)
	add_child(food)
	food.build(EDGE)
	var notices := CenterContainer.new()
	add_child(notices)
	notices.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	notices.offset_bottom = -95
	notices.grow_vertical = Control.GROW_DIRECTION_BEGIN
	notices.offset_top = -144
	notices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(notices,toast,TEXT_SIZE,PAPER)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_stylebox_override("normal",_frame(INK,BORDER,20,9))
	toast.hide()
	_save_strip()
	_dialogue()
	var hints: Hints = get_parent().hints
	hints.device_changed.connect(_device)
	_device(hints.using_pad)
	# A container expands on its own but does not shrink after switching
	# to a shorter name or the compact type size.
	top.minimum_size_changed.connect(top.reset_size)
	top.minimum_size_changed.connect(_fit_day)
	wallet.minimum_size_changed.connect(_fit_day)
	get_viewport().size_changed.connect(_resize)
	_resize()
	fade.color = Color("130d22")
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.hide()

# A sale or lease can finish in memory while the disk write fails.
# Keep this visible across new receipts, menus and subsequent toasts.
func _save_strip() -> void:
	var alerts := CanvasLayer.new()
	alerts.layer = SAVE_LAYER
	add_child(alerts)
	var edge := CenterContainer.new()
	alerts.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	edge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(edge,save_warning,TEXT_SIZE,PAPER)
	save_warning.add_theme_stylebox_override("normal",_frame(Color("721e35"),DANGER,14,3))
	save_warning.hide()

func save_status(failed: bool, guest := false) -> void:
	save_warning.text = "Host couldn’t save   ·   Progress in memory only" if guest else "Save failed   ·   Progress in memory only"
	save_warning.visible = failed

func _resize() -> void:
	if cloth.visible:
		cloth.resize_to_fit()
	if sky_dial.visible:
		sky_dial.resize_to_fit()
	if papers.visible:
		papers.resize_to_fit()
	var compact := get_viewport().get_visible_rect().size.x < COMPACT_VIEW
	# Wider fallback serif fonts (notably DejaVu) need room for both the
	# lodge name and the room number beside the full Copper balance.
	var place_size := COMPACT_PLACE if compact else PLACE_SIZE
	if location.get_theme_font_size("font_size")!=place_size:
		location.add_theme_font_size_override("font_size",place_size)
	# Keep one stable price reference across exploration and conversations.
	# Only the wallet survives the switch to a dialogue or a checkout.
	var exploring := not panel.visible
	food.visible = exploring
	clock_label.visible = exploring
	weather_icon.visible = exploring
	coin_rule.visible = exploring
	weather_label.visible = exploring and not compact
	bag_hint.visible = exploring and not compact
	_fit_day()
	if toast.visible:
		Hints.fit_line(toast,42)

func set_wallet(copper: int) -> void:
	balance.text = Story.Money.wallet(copper)
	balance.add_theme_font_size_override("font_size",LONG_BALANCE if copper>=WIDE_MONEY else NORMAL_BALANCE)
	balance.tooltip_text = Story.Money.amount(copper)+"\n"+Story.Money.RULE
	_resize()

func _fit_day() -> void:
	# Always budget for the day, even when hidden. Otherwise the row can
	# repeatedly expand and contract when the wallet has ten digits.
	var width := wallet.get_combined_minimum_size().x + top.get_combined_minimum_size().x
	if not day_label.visible:
		width += day_label.get_combined_minimum_size().x + WALLET_GAP
	# One inset at each edge and a matching gap between panels.
	day_label.visible = not panel.visible and width+3*EDGE <= get_viewport().get_visible_rect().size.x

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
	button.add_theme_font_size_override("font_size",TEXT_SIZE if small else REPLY_SIZE)
	button.add_theme_color_override("font_color",PAPER)
	button.add_theme_color_override("font_focus_color",INK)
	button.add_theme_color_override("font_hover_color",INK)
	button.add_theme_color_override("font_pressed_color",INK)
	button.add_theme_color_override("font_disabled_color",Color("bdb4cc"))
	if not small:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 48
	for state in ["normal","hover","pressed","focus","disabled"]:
		var lit: bool = state in ["hover","focus","pressed"]
		var bg := Color("ffe5ab") if lit else Color("291b34f5")
		if state=="disabled":
			bg = Color("211c31")
		var box := _frame(bg,Color("fff3d4") if lit else BORDER,18,8 if small else 9,REPLY_RADIUS)
		box.shadow_size = 4
		if not small:
			box.content_margin_left = CHOICE_GUTTER
		if state=="focus":
			box.set_border_width_all(2)
		button.add_theme_stylebox_override(state,box)

func _dialogue() -> void:
	hearth.build(self)
	add_child(panel)
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var rows := replies
	panel.add_child(rows)
	papers.build(self)
	sky_dial.build(self)
	cloth.build(self)
	wallet.z_index = 1
	rows.add_theme_constant_override("separation",10)
	rows.add_child(options)
	options.add_theme_constant_override("separation",7)
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	actions.add_theme_constant_override("separation",12)
	actions.add_child(cancel)
	_button(cancel,"",true)
	cancel.pressed.connect(func(): chosen.emit(""))
	actions.add_child(shop)
	_button(shop,"",true)
	shop.pressed.connect(shop_requested.emit)
	panel.hide()
	panel.visibility_changed.connect(_dialogue_visibility)

func _dialogue_visibility() -> void:
	if not panel.visible:
		papers.put_away()
		sky_dial.put_away()
		cloth.put_away()
		replies.show()
	top.visible = not panel.visible
	hearth.hide()
	_resize()
	if panel.visible:
		toast.hide()
		minimap.hide()

# Button contents and focus stay in place when the input device changes.
func _device(gamepad: bool) -> void:
	_pad = gamepad
	papers.device(_pad)
	sky_dial.device(_pad)
	cloth.device(_pad)
	bag_hint.text = "   Y  Item Box   View  Map" if _pad else "   I  Item Box   M  Map"
	shop.text = "Y   Shop" if _pad else "I   Shop"
	cancel.text = ("B" if _pad else "Esc")+"   "+(_cancel_label if _cancel_label else "Leave" if options.visible else "Close")
	for i in choices.size():
		_update_badge(choices[i],i)

func _update_badge(button: Button, index: int) -> void:
	var badge := button.get_node("Shortcut") as Label
	badge.text = "A" if _pad else str(index+1)
	badge.visible = not _pad or button.has_focus()
	var circle: StyleBoxFlat = badge.get_theme_stylebox("normal")
	circle.bg_color = Color("15554e") if button.has_focus() else Color("523852")
	badge.add_theme_color_override("font_color",PAPER)
	badge.modulate.a = 1.0 if button.has_focus() else .86

func _add_choice(choice: Array) -> void:
	var button := Button.new()
	options.add_child(button)
	_button(button,choice[1])
	button.disabled = choice.size()>=3 and not choice[2]
	button.set_meta("action",choice[0])
	button.pressed.connect(chosen.emit.bind(choice[0]))
	var mark := Label.new()
	mark.name = "Shortcut"
	_label(button,mark,TEXT_SIZE,INK)
	mark.anchor_top = .5
	mark.anchor_bottom = .5
	mark.offset_left = (CHOICE_GUTTER-BADGE_SIZE)*.5
	mark.offset_right = mark.offset_left+BADGE_SIZE
	mark.offset_top = -BADGE_SIZE*.5
	mark.offset_bottom = BADGE_SIZE*.5
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var circle := StyleBoxFlat.new()
	circle.bg_color = PAPER
	circle.set_corner_radius_all(14)
	circle.corner_detail = 8
	mark.add_theme_stylebox_override("normal",circle)
	button.focus_entered.connect(_update_badge.bind(button,choices.size()))
	button.focus_exited.connect(_update_badge.bind(button,choices.size()))
	choices.append(button)

func show_board(guild: bool, suncrest:=false) -> void:
	choices.clear()
	replies.hide()
	papers.pin_up(guild,suncrest)

func show_page(who: String, page: Dictionary) -> void:
	nameplate.text = Story.NAMES[who]
	role.text = Story.ROLES[who]
	shop.visible = who in [Story.MARA,Story.TOMA]
	_cancel_label = page.get("cancel","")
	speech.text = page.line
	choices.clear()
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()
	for choice in page.options:
		_add_choice(choice)
	options.visible = not choices.is_empty()
	panel.show()
	_device(_pad)
	var enabled := choices.filter(func(button: Button): return not button.disabled)
	if enabled.is_empty():
		cancel.grab_focus()
		return
	# Keep the reply list navigable when a purchase is unavailable.
	for i in enabled.size():
		var button: Button = enabled[i]
		button.focus_neighbor_top = button.get_path_to(enabled[i-1])
		button.focus_neighbor_bottom = button.get_path_to(enabled[(i+1)%enabled.size()])
	enabled[0].grab_focus()

func key(event: InputEvent) -> void:
	if cloth.visible:
		cloth.handle(event)
		return
	if sky_dial.visible:
		sky_dial.handle(event)
		return
	if papers.visible:
		papers.handle(event)
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B):
		chosen.emit("")
	elif event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_9:
		var i: int = event.keycode-KEY_1
		if i<choices.size() and not choices[i].disabled:
			chosen.emit(choices[i].get_meta("action"))
	elif event.is_action_pressed("interact"):
		var current := get_viewport().gui_get_focus_owner()
		if current in choices:
			chosen.emit(current.get_meta("action"))
		elif current==shop and shop.visible:
			shop_requested.emit()
		else:
			chosen.emit("")

func _underground(room,key:int) -> void:
	const Survey := preload("res://room_3d/deep_survey.gd")
	var cave = room.depths
	var stage = cave.active.get(key)
	minimap.hide()
	floorplan.visible = stage!=null and not panel.visible
	if not stage:
		return
	floorplan.queue_redraw()
	var m:Survey = stage.map
	var p := m.from_here(room.actor.position)
	var lamps:int = cave.book.lit(key)
	var foes:Array = cave.book.health(key)
	var section := m.zone(p)
	var place := "%s   ·   F%d"%[Survey.TITLES[m.site],m.level]
	var objective := m.next_goal(p,foes,lamps)
	var tone := MINT
	var text := "Find the side galleries"
	if not cave.book.at_front(key):
		text = "Vault cleared   ·   Take the lift" if m.level==Survey.MAX_DEPTH else "Descend or take the lift"
		if room.story.finds.held:
			text = "Collect your share at the chest"
			objective = Survey.CACHE
		elif m.level==Survey.MAX_DEPTH:
			objective = Survey.HOIST
	elif lamps==Survey.SEALS:
		text = "Vault open   ·   Head north"
		if section==Survey.GUARD:
			text = "Defeat the keeper"
			tone = DANGER
			objective = stage.enemies[section].point
	elif section>=0 and section<Survey.GUARD and not lamps & (1<<section):
		text = ("Guarded" if foes[section] else "Ring the bell")+"   ·   "+Survey.WINGS[section]+" gallery"
		if foes[section]:
			tone = DANGER
			objective = stage.enemies[section].point
	elif lamps:
		text = ("West" if lamps==2 else "East")+" bell remaining"
	if location.text!=place or goal.text!=text:
		location.text = place
		goal.text = text
		top.reset_size()
	if location.get_theme_color("font_color")!=tone:
		location.add_theme_color_override("font_color",tone)
	var toward := (objective-p).rotated(room.orbit.yaw)
	guiding = toward.length()>Survey.REACH
	distance.visible = guiding
	distance.text = "%d m"%ceili(toward.length())
	direction = atan2(toward.x,-toward.y)
	compass.queue_redraw()

func guide(room) -> void:
	var outside: bool = room.outside
	if outside and room.depths.room:
		var key:int = room.depths.local()
		if key>=0:
			_underground(room,key)
			return
	if floorplan.visible:
		floorplan.forget()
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
	if not outside and room.dining.seat(room):
		var meal: int = room.dining.code(room.occupied)
		mission = "Enjoy your meal" if meal>0 else ("Order on its way" if meal<0 else "Table service")
	if outside and town.target=="toma" and town.schedule.indoors:
		mission = "Toma is inside The Starling"
	if outside and town.target=="mara" and town.bakery.inside:
		mission = "Find Mara inside Honey Loaf"
	var waypoint := Vector2.INF
	if outside and town.north.route:
		waypoint = town.north.waypoint(room.actor.position)
		if waypoint.is_finite():
			mission = town.north.mission()
	elif outside and room.story.evening.pinned and not room.story.flour.carrying():
		waypoint = town.north.evening_turn(room.actor.position,town.target)
	var route = room.atlas.routes
	var pinned := false
	if outside and route.goal.is_finite():
		var next: Vector2 = route.follow(Vector2(room.actor.position.x,room.actor.position.z))
		if next.is_finite():
			waypoint = next
			if route.label!="Sleeping Stag" or not room.story.flour.carrying():
				mission = route.label
			pinned = true
		var arrival: String = route.take_arrival()
		if arrival:
			notify("Arrived at "+arrival if arrival!="My waypoint" else "Waypoint reached")
	var by_door: bool = room.passage.opening and room.passage.in_reach(room)
	if by_door:
		mission = "Walk through to the lodge" if outside else "Walk through to Lantern Market"
	const Sites := preload("res://room_3d/wild_sites.gd")
	var site := Sites.zone(room.actor.position) if outside else Sites.NONE
	var field_guide:bool = outside and site==Sites.NONE and room.training.eligible(room)
	var here := Vector2(room.actor.position.x,room.actor.position.z)
	var touring := outside and not RoadGuide.Region.CAPITAL.has_point(here) and not field_guide
	var exploring:bool = touring and not waypoint.is_finite() and not room.story.flour.carrying() and not room.story.order.active()
	var caution := false
	if touring:
		_guide.locate(here,place)
		place = _guide.title
		caution = _guide.danger
		if exploring:
			mission = _guide.caption
		elif caution:
			place = "Danger   ·   "+place
	if site!=Sites.NONE:
		place = Sites.TITLES[site]
		caution = true
		if not pinned:
			var count:int = room.training.field.wildlife.groups[site].living()
			var kind:String = Sites.SPECIES[Sites.KIND[site]]
			mission = "%d %s%s   ·   Danger"%[count,kind,"" if count==1 else "s"]
			if room.depths.book.shafts[site].floor>0 and (not count or not Sites.within(site,room.actor.position)):
				mission = room.Cavern.TITLES[site]+"   ·   F%d"%room.depths.book.shafts[site].floor
				caution = false
			elif not count:
				mission = "The clearing is quiet"
				caution = false
			if room.ride.mounted:
				mission = "Dismount to explore"
	elif field_guide:
		place = "North Bridge"
		mission = "Training yard   ·   Free loaners"
	var watch = room.story.order.book.escort
	var following := false
	if outside and watch.who and not watch.ready and not caution and not by_door and room.living.actors.has(watch.who):
		var traveller:Vector3 = room.living.actors[watch.who].npc.position
		if traveller.distance_to(room.actor.position)<Story.Order.Records.Escort.GUIDE_RADIUS:
			mission = watch.guide(room,traveller)
			following = true
			waypoint = Vector2(traveller.x,traveller.z)
	var ink := DANGER if caution else GOLD
	if location.get_theme_color("font_color")!=ink:
		location.add_theme_color_override("font_color",ink)
	if location.text != place or goal.text != mission:
		location.text = place
		goal.text = mission
		top.reset_size()
	var destination: String = town.target if outside else "door"
	if following:
		destination = "escort"
	elif exploring or (site!=Sites.NONE and not pinned):
		destination = ""
	elif outside and by_door:
		destination = "door"
		waypoint = Vector2.INF
	elif pinned:
		destination = "pin"
	elif waypoint.is_finite() and town.north.route:
		destination = town.north.route
	minimap.visible = outside and not panel.visible
	if minimap.visible:
		minimap.trail(route,pinned)
		minimap.follow(town,room.actor,room.orbit.yaw,destination,route.goal if destination=="pin" else waypoint)
	# A seated visitor or a sleeping guest has already arrived. The
	# navigation target here belongs to the next walk, not to the meal.
	guiding = not field_guide and not destination.is_empty() and not room.occupied and room.rest_left<=0
	distance.visible = guiding
	if guiding:
		var point: Vector3
		if waypoint.is_finite():
			point = Vector3(waypoint.x,0,waypoint.y)
		else:
			point = town.marker(destination) if outside else indoor[2]
		var delta: Vector3 = (point-room.actor.position).rotated(Vector3.UP,-room.orbit.yaw)
		distance.text = "%d m"%ceili(route.meters if destination=="pin" else delta.length())
		direction = atan2(delta.x,-delta.z)
	compass.queue_redraw()

func notify(message: String) -> void:
	toast.text = message
	Hints.fit_line(toast,42)
	toast.reset_size()
	toast.show()
	toast_time = NOTICE_TIME

func _process(delta: float) -> void:
	if toast.visible:
		toast_time -= delta
		if toast_time <= 0:
			toast.hide()

func cover() -> void:
	if reveal_tween and reveal_tween.is_valid():
		reveal_tween.kill()
	fade.show()
	fade.modulate.a = 1

func reveal(duration:=.3) -> void:
	cover()
	if Settings.reduced_motion:
		fade.hide()
		return
	reveal_tween = create_tween()
	reveal_tween.tween_property(fade,"modulate:a",0.,duration)
	reveal_tween.tween_callback(fade.hide)
